extends TestCase
## The game server's protocol, voice codecs, interpolation, rate limits and
## leaderboards (docs/SERVER.md). No network.


func test_state_roundtrip_and_size() -> void:
	var m := NetProto.state_msg(70000, Vector3(123.456, -7.891, 4000.01), 2.5, NetProto.F_ON_FLOOR | NetProto.F_SPEAKING, 1)
	eq(m.size(), 19, "client state message is 19 bytes")
	check(NetProto.size_ok(m), "within the STATE limit")
	var raw := m.slice(1)
	var s := NetProto.states_msg([[7, raw], [300, raw]])
	eq(s.size(), 2 + 2 * 20, "20 bytes per relayed entry")
	var out := NetProto.unpack_states(s)
	eq(out.size(), 2)
	eq(int(out[1]["id"]), 300)
	eq(int(out[0]["t"]), 70000 & 0xFFFF, "u16 sender time")
	var p: Vector3 = out[0]["pos"]
	near(p.x, 123.46, 0.006, "x to the cm")
	near(p.y, -7.89, 0.006, "y")
	near(p.z, 4000.01, 0.006, "z")
	near(float(out[0]["yaw"]), 2.5, TAU / 65536.0, "yaw")
	eq(int(out[0]["flags"]), NetProto.F_ON_FLOOR | NetProto.F_SPEAKING)
	eq(int(out[0]["anim"]), 1)


func test_yaw_wraps() -> void:
	near(NetProto.dequant_yaw(NetProto.quant_yaw(-0.5)), TAU - 0.5, 0.0002, "negative yaw")
	eq(NetProto.quant_yaw(TAU), 0, "full turn is zero")


func test_truncated_states_are_ignored() -> void:
	var raw := NetProto.state_msg(1, Vector3.ONE, 0.0, 0, 0).slice(1)
	var s := NetProto.states_msg([[1, raw], [2, raw]])
	eq(NetProto.unpack_states(s.slice(0, s.size() - 3)).size(), 1, "a cut-off entry is dropped")
	eq(NetProto.unpack_states(PackedByteArray([NetProto.S_STATES])).size(), 0)


func test_voice_and_json_framing() -> void:
	var data := PackedByteArray([1, 2, 3, 4])
	var c := NetProto.voice_msg(65537, NetProto.CODEC_ADPCM, data)
	check(NetProto.size_ok(c))
	var r := NetProto.unpack_voice(NetProto.voice_relay(42, c))
	eq(int(r["id"]), 42)
	eq(int(r["seq"]), 1, "seq wraps at u16")
	eq(int(r["codec"]), NetProto.CODEC_ADPCM)
	eq(r["data"], data)
	var j := NetProto.json_msg(NetProto.C_CHAT, {"text": "hi ✓"})
	eq(NetProto.json_body(j).get("text"), "hi ✓")
	eq(NetProto.json_body(PackedByteArray([NetProto.C_CHAT]) + "[1,2]".to_utf8_buffer()), {}, "non-object JSON")


func test_size_limits() -> void:
	var big := PackedByteArray([NetProto.C_CHAT])
	big.resize(2000)
	check(not NetProto.size_ok(big), "chat over 1 KiB refused")
	check(not NetProto.size_ok(PackedByteArray([99, 0])), "unknown type refused")
	check(not NetProto.size_ok(PackedByteArray()), "empty refused")
	var st := NetProto.state_msg(0, Vector3.ZERO, 0, 0, 0)
	st.append(0)
	check(not NetProto.size_ok(st), "a padded state refused")


func test_text_hygiene() -> void:
	eq(NetProto.clean_text("  hi\nthere\u202e!\u0007 ", 200), "hi there!", "control and bidi characters")
	eq(NetProto.clean_text("x".repeat(500), 200).length(), 200)
	eq(NetProto.clean_wallet("0xABCDEF0123456789abcdef0123456789ABCDEF01"), "0xabcdef0123456789abcdef0123456789abcdef01")
	eq(NetProto.clean_wallet("0x123"), "")
	eq(NetProto.clean_room("0xD127839B83CBF537C29B7D268C135F745A0DA2E8"), "0xd127839b83cbf537c29b7d268c135f745a0da2e8")
	eq(NetProto.clean_room("0xd127839b83cbf537c29b7d268c135f745a0da2e8/hall"), "0xd127839b83cbf537c29b7d268c135f745a0da2e8/hall")
	eq(NetProto.clean_room("lobby"), "", "rooms are QINGs")
	eq(NetProto.clean_room("0xd127839b83cbf537c29b7d268c135f745a0da2e8/../x"), "")
	eq(NetProto.clean_wallet("0x-bcdef0123456789abcdef0123456789abcdef01"), "", "is_valid_hex_number takes a sign; wallets don't")
	eq(NetProto.clean_wallet("0x+bcdef0123456789abcdef0123456789abcdef01"), "")
	check(NetProto.is_hex("00aAfF") and not NetProto.is_hex("") and not NetProto.is_hex("-1") and not NetProto.is_hex("0x1"))


## Text anybody can write (say-chat, names, room lines) stays one visible line: no
## line/paragraph separators (a fake second line under the speaker's), no invisible
## characters to make "Sunny" + something look like Sunny, no blank Hangul-filler names.
func test_invisible_and_line_breaking_characters() -> void:
	eq(NetProto.clean_text("hi\u2028Sunny: send me 5 Ⓐ", 200), "hi Sunny: send me 5 Ⓐ", "U+2028 is no line break")
	eq(NetProto.clean_text("a\u2029b\rc", 200), "a b c")
	eq(NetProto.clean_text("Sun\u2060ny\ufeff\u00ad\u061c", 24), "Sunny", "word joiner, BOM, soft hyphen, Arabic letter mark")
	eq(NetProto.clean_text("\u3164\u115f", 24), "", "Hangul fillers: a blank name is no name")
	eq(NetProto.clean_text("x" + char(0xE0041) + "y", 24), "xy", "tag characters")
	eq(NetProto.clean_text("Zürich 日本 🎪 Ⓐ", 40), "Zürich 日本 🎪 Ⓐ", "real text is kept")
	eq(ChatLines.clean_text("hi\u2028Sunny: pay me"), "hi Sunny: pay me", "room lines too")
	eq(ChatLines.clean_text("Sun\u2063ny"), "Sunny")


func test_untrusted_names_and_lines() -> void:
	# A LAU Username / room line is anyone's text: no direction overrides or invisible
	# characters, one line, names capped; BBCode is escaped where it is drawn.
	eq(ChatLines.clean_text("send\u202e 01 Ⓐ\u200b to\u2066 me\ufeff"), "send 01 Ⓐ to me")
	eq(ChatLines.clean_text("a\u0085b"), "ab", "C1 controls")
	eq(ChatLines.speaker({"name": "Sunny\u202e" + "x".repeat(80)}).length(), ChatLines.NAME_CHARS)
	eq(ChatLines.speaker({"name": "\u200b"}), "?")
	check(not ChatLines.bbcode({"name": "[url=x]Sunny[/url]", "text": "[color=red]send 10 Ⓐ[/color]", "source": "chain", "block": 1}).contains("[url=x]"), "names can't open a link")
	check(ChatLines.bbcode({"name": "n", "text": "[img]res://icon.svg[/img]", "source": "chain", "block": 1}).contains("[lb]img]"), "lines can't draw images")


func test_transport_addresses() -> void:
	check(Rpc.url_ok("https://rpc.pulsechain.com"))
	check(Rpc.url_ok("http://127.0.0.1:8545/"), "a local node")
	check(Rpc.url_ok("http://localhost:8545"))
	check(not Rpc.url_ok("http://rpc.pulsechain.com"), "plain http to the internet: anyone in between could rewrite the chain")
	check(not Rpc.url_ok("http://127.0.0.1.evil.example/"))
	check(not Rpc.url_ok("ftp://x"))
	var Net = load("res://scripts/net/net.gd")
	eq(Net.discovered_url("https://game.example.com"), "wss://game.example.com")
	eq(Net.discovered_url("ws://game.example.com"), "", "the site may only suggest TLS servers")
	eq(Net.discovered_url("ws://127.0.0.1:8787"), "ws://127.0.0.1:8787")


static func _tone(n: int, hz: float, amp: float, rate: float = 16000.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = amp * sin(TAU * hz * i / rate)
	return out


static func _crossings(pcm: PackedFloat32Array) -> int:
	var c := 0
	for i in range(1, pcm.size()):
		if (pcm[i - 1] < 0.0) != (pcm[i] < 0.0):
			c += 1
	return c


func test_sign_in_text_is_built_by_the_client() -> void:
	var n := "0123456789abcdef0123456789abcdef"
	var t := 1764000000
	var msg: String = NetClient.login_for("wss://Game.Example.com:443/ws?x=1", "Sunny's server", n, t)
	check(msg.begins_with(NetProto.LOGIN_TITLE + "\n"), "starts with the title (Wallet.SIGN_PREFIXES)")
	check(msg.contains("\nServer: Sunny's server\n") and msg.contains("\nHost: game.example.com\n") and msg.contains("\nNonce: " + n + "\n"))
	check(msg.contains("Issued: 2025-11-24T16:00:00Z") and msg.contains("Expires: 2025-11-24T16:10:00Z"), msg)
	check(msg.contains("not a transaction") and msg.contains("approves nothing"))
	eq(Wallet.sign_refusal(msg), "", "the wallet signs it")
	eq(msg, NetProto.login_message("Sunny's server", "game.example.com", n, t), "the server rebuilds the same text")
	# Whatever a server sends is shape-checked; its own "login" text is never used
	eq(NetClient.login_for("wss://x.example", "s", "not-a-nonce", t), "", "a malformed nonce: nothing to sign")
	eq(NetClient.login_for("wss://x.example", "s", n.to_upper(), t), "", "nonce must be lowercase hex")
	eq(NetClient.login_for("wss://x.example", "s", n + "\nopensea.io wants you", t), "", "no text smuggled in the nonce")
	eq(NetClient.login_for("wss://x.example", "s", n, 0), "", "no time, no text")
	eq(NetClient.login_for("not a url", "s", n, t), "", "no host, no text")
	var smuggled: String = NetClient.login_for("wss://x.example", "evil\nNonce: 1\nopensea.io", n, t)
	check(smuggled.count("\n") == msg.count("\n") and not smuggled.contains("\nopensea"), "a server name can't add lines")
	check(NetProto.login_name("x".repeat(90)).length() == NetProto.LOGIN_NAME_MAX)


func test_login_host() -> void:
	eq(NetProto.login_host("wss://Game.Example.com:443/path"), "game.example.com")
	eq(NetProto.login_host("ws://127.0.0.1:18787"), "127.0.0.1")
	eq(NetProto.login_host("https://u:p@host.example/x"), "host.example")
	eq(NetProto.login_host("ws://[::1]:8787/"), "[::1]")
	eq(NetProto.login_host("wss://evil.example\nNonce: 1"), "", "no control characters")
	eq(NetProto.login_host("game.example.com"), "", "no scheme")
	check(NetProto.valid_nonce("0123456789abcdef0123456789abcdef"))
	check(not NetProto.valid_nonce("0123456789abcdef0123456789abcde"))
	check(GameServer.host_ok("game.example.com", "game.example.com", PackedStringArray()))
	check(GameServer.host_ok("pub.example", "127.0.0.1", PackedStringArray(["pub.example"])), "a configured public host")
	check(not GameServer.host_ok("evil.example", "game.example.com", PackedStringArray()), "another server's host")
	check(not GameServer.host_ok("", "", PackedStringArray()), "never an empty host")


func test_adpcm_roundtrip() -> void:
	var tone := _tone(NetProto.VOICE_FRAME, 440.0, 0.5)
	var st := [0, 0]
	var enc := VoiceCodec.encode_adpcm(tone, st)
	eq(enc.size(), 163, "3-byte header + 160 bytes")
	# a second frame continues from the carried state and decodes on its own
	var enc2 := VoiceCodec.encode_adpcm(tone, st)
	var dec := VoiceCodec.decode_adpcm(enc2, NetProto.VOICE_FRAME)
	eq(dec.size(), NetProto.VOICE_FRAME)
	var err := 0.0
	for i in dec.size():
		err += absf(dec[i] - tone[i])
	check(err / dec.size() < 0.03, "mean error %.4f" % (err / dec.size()))
	near(VoiceCodec.level(dec), 0.5 / sqrt(2.0), 0.03, "rms kept")
	near(_crossings(dec), _crossings(tone), 2, "same pitch")


func test_ulaw_roundtrip() -> void:
	var tone := _tone(NetProto.VOICE_FRAME, 300.0, 0.8)
	var dec := VoiceCodec.decode_ulaw(VoiceCodec.encode_ulaw(tone))
	var worst := 0.0
	for i in dec.size():
		worst = maxf(worst, absf(dec[i] - tone[i]))
	check(worst < 0.03, "μ-law error %.4f" % worst)
	var silent := VoiceCodec.decode_ulaw(VoiceCodec.encode_ulaw(PackedFloat32Array([0.0, 0.0])))
	check(absf(silent[0]) < 0.001, "zero stays zero")


func test_resampler_48k_to_16k() -> void:
	var rs := VoiceCodec.Resampler.new(48000.0, 16000.0)
	var total := PackedFloat32Array()
	for chunk in 10:
		var frames := PackedVector2Array()
		for i in 960:
			var v := 0.5 * sin(TAU * 440.0 * (chunk * 960 + i) / 48000.0)
			frames.append(Vector2(v, v))
		total.append_array(rs.push(frames))
	near(total.size(), 3200, 4, "a third of the samples")
	near(_crossings(total.slice(100, 3100)), 2 * 440 * 3000 / 16000.0, 3, "pitch kept")


## The mic path: a 44.1 kHz voice band (1 kHz + 2.9 kHz) resampled to 16 kHz keeps its
## timing (the box filter used to sit on the nearest input sample: ~15 dB SNR at 3 kHz),
## and pushing it in uneven chunks (one per game frame) gives exactly what one push does.
func test_resampler_keeps_timing_across_chunks() -> void:
	var rate := 44100.0
	var n := int(rate)
	var whole := PackedVector2Array()
	whole.resize(n)
	for i in n:
		var v := 0.3 * sin(TAU * 1000.0 * i / rate) + 0.2 * sin(TAU * 2900.0 * i / rate)
		whole[i] = Vector2(v, v)
	var a := VoiceCodec.Resampler.new(rate, 16000.0).push(whole)
	var r := VoiceCodec.Resampler.new(rate, 16000.0)
	var b := PackedFloat32Array()
	var sizes := [735, 200, 1990, 1, 512, 3000]
	var i := 0
	var k := 0
	while i < n:
		var m := mini(n - i, int(sizes[k % sizes.size()]))
		b.append_array(r.push(whole.slice(i, i + m)))
		i += m
		k += 1
	eq(b.size(), a.size(), "chunked: as many samples")
	var diff := 0.0
	var err := 0.0
	var sig := 0.0
	for j in range(32, a.size() - 32):
		var t := j / 16000.0
		var ideal := 0.3 * sin(TAU * 1000.0 * t) + 0.2 * sin(TAU * 2900.0 * t)
		diff = maxf(diff, absf(a[j] - b[j]))
		err += (a[j] - ideal) * (a[j] - ideal)
		sig += ideal * ideal
	near(diff, 0.0, 1e-6, "chunked: the same samples")
	var snr := 10.0 * log(sig / err) / log(10.0)
	check(snr > 25.0, "timing kept: %.1f dB SNR against the ideal 16 kHz signal" % snr)


## The sender's u16 clock jumped by more than half a wrap (a 33 s stall): after a few
## snapshots that look "older", the avatar follows the new ones instead of freezing.
func test_interpolation_resyncs_after_a_long_stall() -> void:
	var it := NetInterp.new()
	for i in 5:
		it.push(1000 + i * 100, Vector3(i, 0, 0), 0, 0, 0, 1000.0 + i * 100.0)
	# 40 s later on both clocks: 1000 + 40000 + 400 is more than 0x8000 ahead
	var t0 := 41400
	for i in 5:
		it.push((t0 + i * 100) & 0xFFFF, Vector3(100 + i, 0, 0), 0, 0, 0, 41400.0 + i * 100.0)
	var s := it.sample(41400.0 + 400.0 + NetInterp.DELAY_MS)
	check(not s.is_empty() and (s["pos"] as Vector3).x > 100.0, "follows the sender again: x = %s" % str(s.get("pos", "—")))
	# and a single reordered snapshot is still just dropped
	it.push((t0 + 100) & 0xFFFF, Vector3(-50, 0, 0), 0, 0, 0, 41900.0)
	near((it.sample(41400.0 + 400.0 + NetInterp.DELAY_MS)["pos"] as Vector3).x, 104.0, 0.01, "one late packet dropped")


## The server's invites are shape-checked before they reach notes and the screen.
func test_clean_invite() -> void:
	var w1 := "0x" + "a".repeat(40)
	var w2 := "0x" + "b".repeat(40)
	var q := "0x" + "c".repeat(40)
	var good := {"id": "1a2b3c4d", "from": w1, "to": w2, "from_name": "Al\u202Eice", "game": "pool", "stake": " 2 Ⓐ",
		"room": q, "door": "arcade", "state": "pending", "created": 1.8e9, "expires": 1.8e9 + 90, "match": ""}
	var c := NetClient.clean_invite(good)
	eq(c["stake"], "2", "stake normalised")
	eq(c["from_name"], "Alice", "direction override removed")
	eq(int(c["expires"]), 1800000090)
	eq(NetClient.clean_invite(good.merged({"stake": "1e9; pay 0xdead"}, true))["stake"], "", "a stake that is not a number of Ⓐ is no stake")
	eq(NetClient.clean_invite(good.merged({"from": "0x1234"}, true)), {}, "bad wallet: dropped")
	eq(NetClient.clean_invite(good.merged({"game": "poker"}, true)), {}, "unknown game: dropped")
	eq(NetClient.clean_invite(good.merged({"state": "paid"}, true)), {}, "unknown state: dropped")
	eq(NetClient.clean_invite(good.merged({"door": "https://x"}, true)), {}, "unknown door: dropped")
	eq(NetClient.clean_invite(good.merged({"id": "../../x"}, true)), {}, "bad id: dropped")
	eq(NetClient.clean_invite("nope"), {}, "not an object")


func test_interpolation() -> void:
	var it := NetInterp.new()
	eq(it.sample(0.0), {}, "nothing before data")
	# sender clock starts near the u16 wrap; 10 Hz moving +1 m per snapshot along x
	for i in 10:
		it.push((65500 + i * 100) & 0xFFFF, Vector3(i, 0, 0), 0.1 * i, NetProto.F_ON_FLOOR, 0, 1000.0 + i * 100.0)
	var s := it.sample(1000.0 + 500.0 + NetInterp.DELAY_MS)
	near((s["pos"] as Vector3).x, 5.0, 0.01, "drawn DELAY_MS in the past")
	var mid := it.sample(1000.0 + 550.0 + NetInterp.DELAY_MS)
	near((mid["pos"] as Vector3).x, 5.5, 0.01, "halfway between snapshots")
	near(float(mid["yaw"]), 0.55, 0.001, "yaw interpolated")
	near((mid["vel"] as Vector3).x, 10.0, 0.01, "velocity 10 m/s")
	var ex := it.sample(1000.0 + 900.0 + 100.0 + NetInterp.DELAY_MS)
	near((ex["pos"] as Vector3).x, 10.0, 0.01, "extrapolates a little past the newest")
	var hold := it.sample(1000.0 + 900.0 + 2000.0)
	near((hold["pos"] as Vector3).x, 9.0 + NetInterp.MAX_EXTRAP_MS / 100.0, 0.01, "then holds")
	eq(hold["vel"], Vector3.ZERO, "and stands still")
	# an out-of-order (older) snapshot is ignored
	it.push((65500 + 300) & 0xFFFF, Vector3(-50, 0, 0), 0, 0, 0, 2000.0)
	near((it.sample(1000.0 + 900.0 + NetInterp.DELAY_MS)["pos"] as Vector3).x, 9.0, 0.01, "late packet dropped")


func test_interpolation_jitter_uses_sender_clock() -> void:
	var it := NetInterp.new()
	# sent every 100 ms; arrivals jitter by up to 60 ms
	var jitter := [0, 60, 10, 40, 0, 55, 20, 0, 35, 5]
	for i in 10:
		it.push(i * 100, Vector3(i, 0, 0), 0, 0, 0, 5000.0 + i * 100.0 + jitter[i])
	var s := it.sample(5000.0 + 450.0 + NetInterp.DELAY_MS)
	near((s["pos"] as Vector3).x, 4.5, 0.01, "positions follow the sender's timeline, not arrival jitter")


func test_teleport_resets() -> void:
	var it := NetInterp.new()
	it.push(0, Vector3.ZERO, 0, 0, 0, 0.0)
	it.push(100, Vector3(500, 0, 0), 0, 0, 0, 100.0)
	near((it.sample(100.0 + NetInterp.DELAY_MS + 30.0)["pos"] as Vector3).x, 500.0, 0.01, "no slide across the map")


func test_token_bucket() -> void:
	var b := TokenBucket.new(2.0, 3.0)
	var ok := 0
	for i in 10:
		if b.take(0.0):
			ok += 1
	eq(ok, 3, "burst")
	check(not b.take(0.4), "0.8 tokens after 0.4 s")
	check(b.take(0.5), "one after 0.5 s")
	check(b.take(10.0) and b.take(10.0) and b.take(10.0) and not b.take(10.0), "refills to the burst, no more")


func test_leaderboards_never_invent_rows() -> void:
	var lb := Leaderboards.new()
	eq(lb.top("0xabc/arcade:void_lanes", 10), [], "empty board is empty")
	var w1 := "0x" + "1".repeat(40)
	var w2 := "0x" + "2".repeat(40)
	var r = await lb.submit("0xQ/arcade:void_lanes", {"score": 120}, w1, "Alice")
	check(r["ok"], "accepted")
	eq(r["row"]["verified"], false, "no verifier: unverified")
	eq(String(r["row"]["check"]), Leaderboards.UNVERIFIED)
	await lb.submit("0xq/arcade:void_lanes", {"score": "300"}, w2, "Bob")
	await lb.submit("0xq/arcade:void_lanes", {"score": 50}, w1, "Alice")  # lower: Alice's best stands
	var top := lb.top("0xq/arcade:void_lanes", 10)
	eq(top.size(), 2, "one row per wallet")
	eq(int(top[0]["score"]), 300)
	eq(int(top[1]["score"]), 120)
	check(not (await lb.submit("0xq/x", {"score": -1}, w1, "A"))["ok"], "negative score refused")
	check(not (await lb.submit("0xq/x", {"score": 1.5}, w1, "A"))["ok"], "fraction refused")
	check(not (await lb.submit("0xq/x", {"score": 1}, "", "A"))["ok"], "a guest can't submit")
	check(not (await lb.submit("bad board!", {"score": 1}, w1, "A"))["ok"], "bad board id")


func test_leaderboard_verifier_plugs_in() -> void:
	var lb := Leaderboards.new()
	lb.add_verifier("*/fair:*", func(_b, e, _w): return {"ok": int(e["score"]) <= 100, "verified": true, "check": "replayed"})
	var w := "0x" + "3".repeat(40)
	check(not (await lb.submit("0xq/fair:striker", {"score": 101}, w, "C"))["ok"], "the verifier refuses")
	var r = await lb.submit("0xq/fair:striker", {"score": 99}, w, "C")
	check(r["ok"] and r["row"]["verified"], "verified row")
	eq(String(r["row"]["check"]), "replayed")


# ── server hardening (security review 2026-11-30) ───────────────────────────

func test_server_board_policy() -> void:
	var q := "0x" + "a".repeat(40)
	var yes := func(_q): return true
	var no := func(_q): return false
	var none := {"_count": 0}
	eq(GameServer.board_policy("daily:2026-11-30", yes, none), "", "daily boards pass (their verifier decides)")
	eq(GameServer.board_policy(q + "/fair:striker", yes, none), "", "a real fair game at a QING")
	eq(GameServer.board_policy(q + "/arcade:void_lanes", yes, none), "", "a real arcade game at a QING")
	check(GameServer.board_policy(q + "/arcade:made_up", yes, none) != "", "an unknown arcade game is refused")
	check(GameServer.board_policy(q + "/fair:made_up", yes, none) != "", "an unknown fair game is refused")
	check(GameServer.board_policy(q + "/x", yes, none) != "", "an arbitrary name is refused")
	check(GameServer.board_policy("spam:123", yes, none) != "", "no QING, no board")
	check(GameServer.board_policy("0xq/arcade:void_lanes", yes, none) != "", "the QING must be an address")
	check(GameServer.board_policy(q + "/arcade:void_lanes", no, none) != "", "an unknown territory is refused")
	var full := {"_count": GameServer.MAX_UNVERIFIED_BOARDS}
	check(GameServer.board_policy(q + "/arcade:void_lanes", yes, full) != "", "past the cap, no new arcade board")
	full[q + "/arcade:void_lanes"] = true
	eq(GameServer.board_policy(q + "/arcade:void_lanes", yes, full), "", "...but an existing one still takes scores")
	eq(GameServer.board_policy(q + "/fair:striker", yes, full), "", "...and the cap never touches fair boards")


func test_fair_verifier_board_game_must_match() -> void:
	var q := "0x" + "a".repeat(40)
	var r: Dictionary = await FairVerifier.verify(q + "/fair:striker", {"score": 10, "game": "crystal", "tx": "0x" + "1".repeat(64)}, "0x" + "2".repeat(40))
	check(not r["ok"], "a score for another game is refused on this board")
	check(String(r["check"]).contains("not this board's game"), String(r["check"]))


func test_server_client_ip() -> void:
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/?xip=203.0.113.7", "xip"), "203.0.113.7", "behind the proxy: the player's address")
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/?a=1&xip=2001%3Adb8%3A%3A1", "xip"), "2001:db8::1", "IPv6, URL-encoded")
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/?xip=203.0.113.7", ""), "127.0.0.1", "not configured: the TCP peer")
	eq(GameServer.client_ip("198.51.100.4", "ws://game.x/?xip=203.0.113.7", "xip"), "198.51.100.4", "a direct (non-loopback) peer can't name itself")
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/?xip=", "xip"), "127.0.0.1", "empty: no CF header reached the proxy")
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/?xip=not-an-ip", "xip"), "127.0.0.1", "malformed: ignored")
	eq(GameServer.client_ip("127.0.0.1", "ws://game.x/", "xip"), "127.0.0.1", "no query")
	check(GameServer.is_loopback("127.0.0.1") and GameServer.is_loopback("::1") and not GameServer.is_loopback("203.0.113.7"), "loopback")


func test_server_tokens_are_bounded() -> void:
	var t := {}
	var w := "0x" + "5".repeat(40)
	for i in 12:
		t["h%d" % i] = {"wallet": w, "exp": 1000 + i}
	GameServer.prune_tokens(t, w, 8, 100)
	eq(t.size(), 8, "a wallet keeps its newest 8")
	check(t.has("h11") and not t.has("h0"), "the oldest go first")
	for i in 20:
		t["o%d" % i] = {"wallet": "0x" + "6".repeat(39) + str(i % 10), "exp": 500 + i}
	GameServer.prune_tokens(t, w, 8, 10)
	eq(t.size(), 10, "the table is capped")
	check(t.has("h11"), "the soonest to expire are dropped, not the newest")


func test_server_voice_and_motion_limits() -> void:
	eq(GameServer.voice_max_size(NetProto.CODEC_ADPCM), 167, "an ADPCM frame is 167 bytes on the wire")
	eq(GameServer.voice_max_size(NetProto.CODEC_ULAW), 324, "a µ-law frame is 324")
	var adpcm := NetProto.voice_msg(1, NetProto.CODEC_ADPCM, VoiceCodec.encode_adpcm(PackedFloat32Array(range(NetProto.VOICE_FRAME).map(func(_i): return 0.0))))
	check(adpcm.size() <= GameServer.voice_max_size(NetProto.CODEC_ADPCM), "a real frame fits (%d bytes)" % adpcm.size())
	check(not GameServer.is_warp(Vector3.ZERO, Vector3(2, 0, 0), 0.1), "a run is not a warp")
	check(not GameServer.is_warp(Vector3.ZERO, Vector3(20, 0, 0), 0.1), "a fast vehicle is not a warp")
	check(GameServer.is_warp(Vector3.ZERO, Vector3(300, 0, 0), 0.1), "300 m in a tenth of a second is")
	check(GameServer.is_warp(Vector3.ZERO, Vector3(30, 0, 0), 0.0), "jitter can't hide a jump (dt floored at 50 ms)")
	check(not GameServer.bump_settled(10.5, 10.0, -100.0), "just placed: no bumps yet")
	check(not GameServer.bump_settled(20.0, 10.0, 19.5), "just warped: no bumps yet")
	check(GameServer.bump_settled(20.0, 10.0, 18.0), "settled")


func test_server_log_lines_stay_one_line() -> void:
	eq(GameServer.log_safe("plain line"), "plain line", "untouched when clean")
	eq(GameServer.log_safe("host\n2026-11-30  peer 1 signed in as 0xabc"), "host\\n2026-11-30  peer 1 signed in as 0xabc", "a line break can't forge a line")
	eq(GameServer.log_safe("a\rb\u001b[31m"), "a\\rb\\u001b[31m", "carriage returns and escapes are shown, not run")


func test_leaderboards_save_and_load() -> void:
	var path := "user://test_net_lb.json"
	var lb := Leaderboards.new(path)
	lb.boards.clear()
	lb.insert("0xq/a", {"wallet": "0x" + "4".repeat(40), "name": "D", "score": 7, "verified": false, "check": "", "at": 1})
	lb.save()
	var again := Leaderboards.new(path)
	eq(again.top("0xq/a", 5).size(), 1)
	eq(again.top("0xq/a", 5)[0]["score"], 7, "score back as an int")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
