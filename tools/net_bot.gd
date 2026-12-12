extends SceneTree
## A scripted remote player for tests and screenshots (docs/SERVER.md): signs in
## with a throwaway test key, joins a QING room, walks up to the first other
## player it sees (stopping a few metres in front of them, facing them), and
## says a line in free chat. Never touches the chain's write side.
##   godot --headless --path . -s res://tools/net_bot.gd -- --url=ws://127.0.0.1:8787
##       [--qing=0x…] [--name=Bob] [--head=fox] [--say="…"] [--seconds=60] [--key=0x…]
## Games (invites, docs/SERVER.md §8b):
##       [--invite=0x<wallet> --game=pool|cards|bars|ssang|dust --stake=2 --invite-delay=S]  invite that wallet once it is online
##       [--accept]   accept the first invite it gets
##       [--play]     play its turns: confirm the stake, sit, pool shots at the nearest ball, Twenty-One
##                    hits below --hit-below=15 then stands (cards read their blocks from the chain)
##       [--concede-after=N]  concede after N of its own game moves (0 = never)
##                    Ssang for two (--game=ssang, WP 23.4): plays its role with her demo's keys over the lockstep
##                    (SsangNetRun, NetSsang), posts its "final", prints both ends; [--ssang-mute] sends no keys (a stall);
##                    it posts the match's season (the first block at or after it opened, WP 23.5) and, with
##                    [--ladder], prints that season's Ssang ladder after each match ([--ladder-only]: print it and stop)
## It replays each game with NetMatch, like the game, and reports its result to the server.
## Names and the activity feed (NetEvents):
##       [--guest]          stay a guest (no sign-in): others must see "guest"
##       [--place=arcade]   say it walked into that place of its QING (players there see it)
##       [--claim=rocket]   send a claim (receivers check it on the chain; a test key's claim fails that check)
##       [--join-me=0x…]    ask that wallet to join it (at --join-door=""|room|arcade)
##       [--accept-join]    accept a join request (reports it; a bot does not travel)
##       [--start-delay=S]  wait S seconds before connecting (a later "came online")
##       [--after-peer]     place / claim / join-me only once it sees another player in the room
## Load and voice checks (docs/AUDIT_NET_2026-11-26.md):
##       [--wander=R]       walk a circle of radius R m (3 m/s) around --at=x,y,z (or the first player it
##                          sees) instead of walking up to them; sends its pose at 10 Hz whoever is there
##       [--talk=tone:440 | --talk=wav:/abs/file.wav]  push-to-talk the whole time (real-time 20 ms frames,
##                          the game's encoder: VoiceCodec.encode_adpcm); a WAV loops (16-bit PCM, any rate)
##       [--talk-after=S]   start talking S seconds after joining
##       [--record=/abs/out.wav]  write every voice frame it receives, decoded, to a 16 kHz WAV, and a
##                          .csv beside it (arrival unix ms, sender id, seq) for latency / loss / jitter
##       [--stats]          print its byte counters every 10 s and at the end
## Spectators (NetWatch, docs/SERVER.md §8g):
##       [--watch]          ask for this QING's live tables every 3 s and watch the first game it sees (prints its moves;
##                          a Ssang match: replays both players' keys from step 0 and prints where it ends)
##       [--queue=pool|cards]  wait in that table's line (prints its place and any offer of the seat)
##       [--take-offer]     on an offer, invite the first player it names (an ordinary invite)
## The party's pull (NetParty C_PARTY_FINDS, docs/SERVER.md §8f):
##       [--finds=heart,pylon[:cels]]  once in a party, tell it which TownObjects it has looked at (and a cel count)
## The daily challenge (NetDaily, docs/SERVER.md §8d):
##       [--daily=N]        play N scored tries of today's game on the day's real seed (the first block
##                          ≥ 00:00 UTC, read from the chain), each with a scripted input pattern (varied by
##                          the key), waiting out the run's length, then send the input log for the server to
##                          replay; prints each result and the board. Needs a server that lists "daily".
## Telegram (a server with the bridge, docs/SERVER.md §8d):
##       [--tg-say="…"]     after signing in, send one line to the server's Telegram group (C_TG)
##       [--tg-delay=S]     …S seconds after joining (default 1); it prints every Telegram line it gets
## Growls aloud (NetGrowl, WP 26.7, docs/SERVER.md §8l):
##       [--growl=purr]     once joined, stand at --at=x,y,z and growl that lesson with its target's sliders (a pass), after
##                          [--growl-at=S] seconds (default 3); prints every growl it hears and any duet. The Void's room is
##                          --qing=<VOID address>/void.
## Ghost partners (NetGhost, WP 27.1, docs/SERVER.md §8m):
##       [--ghost=engine2|moniac2|dance2 --ghost-v=N]  once signed in, list the halves kept for that game and variant (the
##                          engine / the EDO step / 0), fetch the first, play the other half against it with the demo's hands
##                          (as fast as it can: nobody waits on a ghost), hand its half in and print the server's word.
##                          Its runs for two (--game=engine2|moniac2|dance2 --play) send the "variant" move to such a server.
## The open seat (NetWatch, WP 27.3, docs/SERVER.md §8o):
##       [--wait=engine2|moniac2|dance2|pool|…]  once in its QING, wait for a partner at that game (prints who waits here and
##                          any pairing); with --accept it takes the pairing's invite, with --play it plays the match.
## It prints every event it gets ("[bot] event: …", in the feed's words) and every peer's
## name tag as this game would draw it ("[bot] tag: …"): the chain's LAU name for the
## verified wallet (read-only), the short wallet, or "guest".

const DEFAULT_QING := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const DEFAULT_KEY := "0x2f6c8e1a3b5d7f9e0c2a4b6d8f1e3c5a7b9d0e2f4a6c8b1d3e5f7a9c0b2d4e6f"

var c: Node
var nms := {}  # match id → NetMatch
var replaying := {}
var reported := {}
var my_moves := 0
var play := false
var hit_below := 15
var concede_after := 0
var ssang_runs := {}  # match id → its SsangNetRun (WP 23.4)
var ssang_mute := false
var ladder_print := false
var ladder_only := false
var acting := {}
var stake_sent := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	var url := "ws://127.0.0.1:8787"
	var qing := DEFAULT_QING
	var nm := "Bob"
	var head := "fox"
	var line := "Hello from the laptop server! Free chat, not on chain."
	var secs := 60.0
	var key := DEFAULT_KEY
	var invite_to := ""
	var game := "pool"
	var stake := ""
	var invite_delay := 0.0
	var accept := false
	var guest := false
	var place := ""
	var claim := ""
	var join_me := ""
	var join_door := "arcade"
	var accept_join := false
	var start_delay := 0.0
	var after_peer := false
	var wander := 0.0
	var growl := ""
	var growl_at := 3.0
	var ghost := ""
	var ghost_v := 0
	var wait_game := ""
	var at := Vector3.INF
	var talk := ""
	var talk_after := 0.0
	var record := ""
	var stats := false
	var daily := 0
	var tg_say := ""
	var tg_delay := 1.0
	var watch := false
	var queue := ""
	var take_offer := false
	var finds := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		var v := kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"url": url = v
			"qing": qing = v
			"name": nm = v
			"head": head = v
			"say": line = v
			"seconds": secs = float(v)
			"key": key = v
			"invite": invite_to = v.to_lower()
			"game": game = v
			"stake": stake = v
			"invite-delay": invite_delay = float(v)
			"accept": accept = true
			"play": play = true
			"ssang-mute": ssang_mute = true
			"ladder": ladder_print = true
			"ladder-only": ladder_only = true
			"hit-below": hit_below = int(v)
			"concede-after": concede_after = int(v)
			"guest": guest = true
			"place": place = v
			"claim": claim = v
			"join-me": join_me = v.to_lower()
			"join-door": join_door = v
			"accept-join": accept_join = true
			"start-delay": start_delay = float(v)
			"after-peer": after_peer = true
			"wander": wander = float(v)
			"growl": growl = v.to_lower()
			"growl-at": growl_at = float(v)
			"ghost": ghost = v
			"wait": wait_game = v
			"ghost-v": ghost_v = int(v)
			"at":
				var xyz := v.split(",")
				if xyz.size() == 3:
					at = Vector3(float(xyz[0]), float(xyz[1]), float(xyz[2]))
			"talk": talk = v
			"talk-after": talk_after = float(v)
			"record": record = v
			"stats": stats = true
			"daily": daily = clampi(int(v), 1, 3)
			"tg-say": tg_say = v
			"tg-delay": tg_delay = float(v)
			"watch": watch = true
			"queue": queue = v
			"take-offer": take_offer = true
			"finds": finds = v
	c = load("res://scripts/net/net_client.gd").new()
	root.add_child(c)
	c.signer_wallet = EthSign.address_of_private(key)
	c.signer = func(m: String) -> String: return EthSign.sign_personal(m, key)
	if start_delay > 0.0:
		await create_timer(start_delay).timeout
	var t0 := Time.get_ticks_msec()
	c.connect_to(url)
	while not c.is_online() and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	if not c.is_online():
		print("[bot] no server at ", url)
		quit(1)
		return
	c.event.connect(_on_event)
	c.peer_joined.connect(_on_peer)
	if record != "":
		c.voice.connect(_on_voice)
	if guest:
		print("[bot] staying a guest (no signature)")
	else:
		c.sign_in()
		while c.wallet == "" and Time.get_ticks_msec() - t0 < 15000:
			await process_frame
		print("[bot] signed in as ", c.wallet)
	c.join(qing, {"name": nm if not guest else "", "head": head, "acc": [], "body": "male"})
	if ladder_only:
		await _print_ladder()
		quit()
		return
	if daily > 0:
		await _daily(daily, key)
	if after_peer:
		while c.peers.is_empty() and Time.get_ticks_msec() - t0 < secs * 1000.0:
			await process_frame
		print("[bot] a player is here: acting")
	if growl != "":
		_growl_bot.call_deferred(growl, growl_at, at)
	if ghost != "":
		_ghost_bot.call_deferred(ghost, ghost_v)
	if wait_game != "":
		c.watch_update.connect(func(d):
			if d.has("open"):
				print("[bot] open seats in %s: %s" % [NetProto.short_wallet(String(d["open"]["room"])), str((d["open"]["rows"] as Array).map(
					func(r): return "%s at %s" % [NetProto.short_wallet(String(r["w"])), r["game"]]))])
			if d.has("paired"):
				print("[bot] paired (%s) with %s at %s, invite %s" % [d["paired"]["role"], NetProto.short_wallet(String(d["paired"]["with"]["w"])),
					d["paired"]["game"], d["paired"]["invite"]])
			if d.has("error"):
				print("[bot] watch error: ", d["error"]))
		await create_timer(1.0).timeout
		print("[bot] waits for a partner at %s: %s" % [wait_game, "sent" if c.send_watch("queue", {"room": qing, "game": wait_game}) else "not sent"])
	if tg_say != "":
		c.tg_status.connect(func(d): print("[bot] telegram %s: %s" % [d["what"], "ok" if d["ok"] else d["error"]]))
		c.tg_line.connect(func(l): print("[bot] telegram line: %s: %s" % [NetTg.speaker(l), l["text"]]))
		await create_timer(tg_delay).timeout
		print("[bot] telegram: %s" % ("sent" if c.send_tg(tg_say) else "not sent (a server without the Telegram bridge)"))
	if place != "" or claim != "":
		await create_timer(1.5).timeout
		if place != "":
			print("[bot] place %s: %s" % [place, "sent" if c.send_place(place, qing) else "not sent (guest, or a server without events)"])
		if claim != "":
			print("[bot] claim %s: %s" % [claim, "sent" if c.send_claim(claim, qing) else "not sent"])
	var online := [false]
	c.online_list.connect(func(ok, rows, _e):
		if ok and rows.any(func(r): return r["wallet"] == invite_to):
			online[0] = true)
	c.invite_update.connect(func(inv):
		print("[bot] invite %s %s: %s → %s %s stake '%s'" % [inv["id"], inv["state"], inv["from"], inv["to"], inv["game"], inv["stake"]])
		var is_join: bool = inv["game"] == InviteBook.JOIN
		if inv["state"] == "pending" and inv["to"] == c.wallet and ((accept and not is_join) or (accept_join and is_join)):
			c.answer_invite(inv["id"], "accept"))
	c.match_update.connect(_on_match)
	c.match_move.connect(func(mid, mv):
		var n: NetMatch = nms.get(mid)
		if n and int(mv["seq"]) == (n.rec["log"] as Array).size() + 1:
			n.rec["log"].append(mv)
			_replay(mid))
	c.refused.connect(func(what, err): print("[bot] refused %s: %s" % [what, err]))
	var watching := [""]
	c.watch_update.connect(func(d):
		print("[bot] watch: ", JSON.stringify(d))
		if watch and watching[0] == "" and d.has("tables"):
			for r in d["tables"]["rows"]:
				if not (r["players"] as Array).has(c.wallet):
					watching[0] = String(r["id"])
					c.send_watch("watch", {"match": r["id"]})
					print("[bot] watching %s: %s vs %s" % [r["id"], r["names"][0], r["names"][1]])
					break
		if take_offer and d.has("offer"):
			var o: Dictionary = d["offer"]
			print("[bot] the table is free: inviting %s to %s" % [o["against"][0]["w"], o["game"]])
			c.invite(String(o["against"][0]["w"]), String(o["game"]), "", String(o["room"])))
	if queue != "":
		await create_timer(1.0).timeout
		print("[bot] queue %s: %s" % [queue, "sent" if c.send_watch("queue", {"room": qing, "game": queue}) else "not sent (guest, or a server without \"watch\")"])
	if finds != "":
		var fc := finds.split(":")
		var told := [false]
		c.party_changed.connect(func(pt):
			print("[bot] party: ", JSON.stringify(pt))
			if not told[0] and not pt.is_empty():
				told[0] = true
				var ids := Array(fc[0].split(",", false))
				var cels := int(fc[1]) if fc.size() > 1 else 0
				print("[bot] finds %s (+%d cels): %s" % [ids, cels, "sent" if c.send_party_finds(ids, cels) else "not sent (guest, or a server without \"pull\")"]))
	var tables_at := -100000
	var invited := invite_to == ""
	if join_me != "":
		await create_timer(1.0).timeout
		print("[bot] asking %s to join it (door '%s')" % [join_me, join_door])
		c.invite(join_me, InviteBook.JOIN, "", qing, join_door)
	var asked_at := -100000
	var said := false
	var said_at := -100000
	var pos := Vector3.ZERO
	var yaw := 0.0
	var talk_pcm := _talk_source(talk)
	var talk_t0 := -1.0
	var talk_sent := 0
	var talk_pos := 0
	var adpcm := [0, 0]
	var joined_ms := Time.get_ticks_msec()
	var stats_at := Time.get_ticks_msec()
	var phase := randf() * TAU
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if stats and Time.get_ticks_msec() - stats_at > 10000:
			stats_at = Time.get_ticks_msec()
			_print_stats(t0)
		if wander > 0.0:
			if at == Vector3.INF:
				for id in c.peers:
					var s0: Dictionary = c.peer_pose(id, Time.get_ticks_msec())
					if not s0.is_empty():
						at = s0["pos"]
						break
			var ctr := at if at != Vector3.INF else Vector3.ZERO
			var ang := phase + Time.get_ticks_msec() / 1000.0 * 3.0 / wander
			pos = ctr + Vector3(cos(ang), 0.0, sin(ang)) * wander
			yaw = -ang
			c.send_state(pos, yaw, NetProto.F_ON_FLOOR | (NetProto.F_SPEAKING if talk_t0 >= 0.0 else 0), 0)
		if not talk_pcm.is_empty() and Time.get_ticks_msec() - joined_ms >= talk_after * 1000.0:
			if talk_t0 < 0.0:
				talk_t0 = Time.get_ticks_msec()
				if wander <= 0.0:
					c.send_state(pos, yaw, NetProto.F_ON_FLOOR | NetProto.F_SPEAKING, 0, true)  # voice needs a position
				print("[bot] talking (%s), %d samples a loop" % [talk, talk_pcm.size()])
			# real time: as many 20 ms frames as the clock says, like the mic would give
			var due := int((Time.get_ticks_msec() - talk_t0) / 20.0)
			while talk_sent < due:
				var frame := PackedFloat32Array()
				frame.resize(NetProto.VOICE_FRAME)
				for i in NetProto.VOICE_FRAME:
					frame[i] = talk_pcm[talk_pos]
					talk_pos = (talk_pos + 1) % talk_pcm.size()
				c.send_voice(talk_sent & 0xFFFF, NetProto.CODEC_ADPCM, VoiceCodec.encode_adpcm(frame, adpcm))
				_talk_log.append([int(Time.get_unix_time_from_system() * 1000.0), talk_sent])
				talk_sent += 1
		if watch and watching[0] == "" and Time.get_ticks_msec() - tables_at > 3000:
			tables_at = Time.get_ticks_msec()
			c.send_watch("tables", {"room": qing})
		if not invited and Time.get_ticks_msec() - t0 > invite_delay * 1000.0:
			if online[0]:
				invited = true
				c.invite(invite_to, game, stake, qing, String(InviteBook.GAMES.get(game, {}).get("door", "arcade")))
				print("[bot] invited %s to %s%s" % [invite_to, game, (" stake " + stake) if stake != "" else ""])
			elif Time.get_ticks_msec() - asked_at > 2000:
				asked_at = Time.get_ticks_msec()
				c.request_online()
		var target := {}
		for id in (c.peers if wander <= 0.0 else {}):
			var s: Dictionary = c.peer_pose(id, Time.get_ticks_msec())
			if not s.is_empty():
				target = s
				break
		if not target.is_empty():
			var ty: float = target["yaw"]
			var fwd := Vector3(sin(ty), 0.0, cos(ty))
			var right := Vector3(fwd.z, 0.0, -fwd.x)
			pos = target["pos"] + fwd * 4.5 + right * 1.2
			yaw = ty + PI
			c.send_state(pos, yaw, NetProto.F_ON_FLOOR | (NetProto.F_SPEAKING if said else 0), 0)
			if line != "" and Time.get_ticks_msec() - said_at > 12000 and c.send_chat(line):  # again every 12 s
				said_at = Time.get_ticks_msec()
				if not said:
					print("[bot] standing at %s, said: %s" % [pos, line])
				said = true
		await process_frame
	if stats:
		_print_stats(t0)
	if talk_t0 >= 0.0:
		print("[bot] talked %d frames (%.1f s)" % [talk_sent, talk_sent * 0.02])
		_write_csv(record.get_basename() + ".sent.csv" if record != "" else "", _talk_log)
	if record != "":
		_write_record(record)
	c.close()
	quit(0)


# --- load and voice checks --------------------------------------------------------

var _talk_log: Array = []      # [unix ms, seq] per frame sent
var _rec_pcm := PackedFloat32Array()
var _rec_log: Array = []       # [unix ms, sender id, seq] per frame received


## Mono floats at 16 kHz: "tone:440" (0.5 amplitude, 2 s) or "wav:/abs/path.wav" (16-bit PCM).
## Plays `n` scored tries of today's challenge (real seed, scripted inputs) and submits them.
func _daily(n: int, key: String) -> void:
	var dc = load("res://scripts/games/daily/daily_challenge.gd")
	var ds = load("res://scripts/games/daily/daily_seed.gd")
	ds.use_file = false
	var day: String = dc.day_of(int(Time.get_unix_time_from_system()))
	var sd: Dictionary = await ds.find(day)
	if sd.get("state", "") != "ok":
		print("[bot] daily: the seed block could not be read: — (%s)" % sd.get("error", ""))
		return
	var gid: String = dc.game_for(day)
	print("[bot] daily %s: %s, seed block %d" % [day, gid, int(sd["block"])])
	var salt := key.hash()
	for k in n:
		var st: Dictionary = await c.daily_start(day)
		if not st.get("ok", false):
			print("[bot] daily: no try: ", st.get("error", "—"))
			return
		var g = load(dc.script_of(gid)).new()
		g.recording = true
		g.scripted_input = 0
		g.start(int(sd["seed"]))
		var period := 40 + absi(salt + k * 7) % 50
		for i in 600:  # at most 10 s of play
			if not g.playing:
				break
			g.scripted_input = (16 if i % period < period / 3 else 0) | (1 if (i / (period + 20)) % 2 == 0 else 2)
			g.step(1.0 / 60.0)
		if g.playing:
			g.end_game()
		var steps: int = g.rec_steps.size()
		var log_text: String = dc.encode_log(g.rec_start, g.rec_steps)
		var score: int = g.score
		g.free()
		await create_timer(steps / 60.0 + 0.5).timeout  # a run can't arrive before it could have been played
		var r: Dictionary = await c.daily_submit(day, int(st["attempt"]), score, log_text)
		print("[bot] daily try %d: %d → %s" % [int(st["attempt"]), score, ("rank %d · %s" % [int(r.get("rank", 0)), r.get("check", "")]) if r.get("ok", false) else "refused: %s" % r.get("error", "")])
	var b: Dictionary = await c.daily_board(day)
	for row in b.get("rows", []):
		print("[bot] board: %s %d %s" % [row["wallet"], int(row["score"]), "✓" if row["verified"] else ""])


func _talk_source(spec: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if spec.begins_with("tone:"):
		var hz := float(spec.substr(5))
		out.resize(NetProto.VOICE_RATE * 2)
		for i in out.size():
			out[i] = 0.5 * sin(TAU * hz * i / NetProto.VOICE_RATE)
	elif spec.begins_with("wav:"):
		out = read_wav_16k(spec.substr(4))
		if out.is_empty():
			print("[bot] can't read ", spec.substr(4))
	return out


## A 16-bit PCM WAV (any rate, mono or stereo) as mono floats at 16 kHz.
static func read_wav_16k(path: String) -> PackedFloat32Array:
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 44 or b.slice(0, 4).get_string_from_ascii() != "RIFF":
		return PackedFloat32Array()
	var ch := 1
	var rate := 16000
	var off := 12
	while off + 8 <= b.size():
		var id := b.slice(off, off + 4).get_string_from_ascii()
		var n := b.decode_u32(off + 4)
		if id == "fmt ":
			ch = b.decode_u16(off + 10)
			rate = b.decode_u32(off + 12)
		elif id == "data":
			var frames := PackedVector2Array()
			var count := n / (2 * ch)
			frames.resize(count)
			for i in count:
				var l := b.decode_s16(off + 8 + i * 2 * ch) / 32768.0
				var r := b.decode_s16(off + 8 + i * 2 * ch + 2 * (ch - 1)) / 32768.0
				frames[i] = Vector2(l, r)
			return VoiceCodec.Resampler.new(rate, NetProto.VOICE_RATE).push(frames)
		off += 8 + n + (n & 1)
	return PackedFloat32Array()


func _on_voice(id: int, codec: int, data: PackedByteArray) -> void:
	_rec_pcm.append_array(VoiceCodec.decode(codec, data))
	_rec_log.append([int(Time.get_unix_time_from_system() * 1000.0), id, c.last_voice_seq])


func _write_record(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("[bot] can't write ", path)
		return
	var n := _rec_pcm.size()
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + n * 2)
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(NetProto.VOICE_RATE)
	f.store_32(NetProto.VOICE_RATE * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(n * 2)
	for v in _rec_pcm:
		f.store_16(clampi(int(round(v * 32767.0)), -32768, 32767) & 0xFFFF)
	f.close()
	_write_csv(path.get_basename() + ".csv", _rec_log)
	print("[bot] recorded %d voice frames (%.1f s) → %s" % [_rec_log.size(), n / float(NetProto.VOICE_RATE), path])


static func _write_csv(path: String, rows: Array) -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		for r in rows:
			f.store_line(",".join(r.map(func(x): return str(x))))


func _print_stats(t0: int) -> void:
	var s := maxf(0.001, (Time.get_ticks_msec() - t0) / 1000.0)
	print("[bot] stats %.0f s: in %.0f B/s (states %.0f, voice %.0f), out %.0f B/s, %d peers, rtt %d ms" % [s,
		c.counters["bytes_in"] / s, c.counters["state_bytes_in"] / s, c.counters["voice_bytes_in"] / s,
		c.counters["bytes_out"] / s, c.peers.size(), c.rtt_ms])


func _on_match(rec: Dictionary) -> void:
	var id := String(rec["id"])
	var n: NetMatch = nms.get(id)
	if n == null:
		n = NetMatch.new(rec.duplicate(true))
		nms[id] = n
		print("[bot] match %s: %s %s vs %s, stake '%s'" % [id, rec["game"], rec["players"][0], rec["players"][1], rec["stake"]])
		if play and n.index_of(c.wallet) >= 0:  # a game it only watches: no moves
			c.send_move(id, "sit")
			if String(rec["game"]) == "ssang":
				_play_ssang(id, n.index_of(c.wallet))
			elif String(rec["game"]) == "dust":
				_play_dust(id, n.index_of(c.wallet))
			elif String(rec["game"]) == "engine2":
				_play_engine2(id, n.index_of(c.wallet))
			elif String(rec["game"]) == "moniac2":
				_play_moniac2(id, n.index_of(c.wallet))
			elif String(rec["game"]) == "dance2":
				_play_dance2(id, n.index_of(c.wallet))
		elif n.index_of(c.wallet) < 0 and String(rec["game"]) == "ssang":
			_watch_ssang(id)  # WP 23.6: a Ssang match it watches: replay both players' keys from step 0
	else:
		var mine: Array = n.rec["log"]
		var theirs: Array = rec.get("log", [])
		for i in range(mine.size(), theirs.size()):
			mine.append(theirs[i])
		if rec.get("status") != "live":
			print("[bot] match %s: %s %s" % [id, rec["status"], JSON.stringify(rec.get("result", {}))])
	_replay(id)


func _replay(id: String) -> void:
	if replaying.get(id, false):
		return
	replaying[id] = true
	var n: NetMatch = nms[id]
	var bc = load("res://scripts/net/block_clock.gd")
	while true:
		if n.needs_block() >= 0:
			var b: Dictionary = await bc.first_at(n.needs_block())
			if not b.get("ok", false):
				print("[bot] %s: the deal's block can't be read: —" % id)
				break
			n.deal(b)
			print("[bot] %s dealt from block %d" % [id, b["number"]])
			continue
		if n.needs_decks() >= 0:  # bars: both players' bars at the deal block (a test key has none: no contest)
			var dr: Dictionary = await load("res://scripts/games/cards/bars_read.gd").decks_at(n.m["players"], n.needs_decks())
			if not dr.get("ok", false):
				print("[bot] %s: the decks can't be read: %s" % [id, dr.get("error", "—")])
				break
			n.give_decks(dr["decks"][0], dr["decks"][1])
			print("[bot] %s decks at block %d: %d and %d cards" % [id, n.m["deal_block"], dr["decks"][0].size(), dr["decks"][1].size()])
			continue
		var lg: Array = n.rec["log"]
		if n.applied >= lg.size():
			break
		var e: Dictionary = lg[n.applied]
		var blk := {}
		var anchor := n.hash_anchor(e)
		if anchor >= 0:
			blk = await bc.first_at(anchor)
		var r := n.apply(e, blk)
		if r["ok"] and e["op"] in ["shot", "hit", "stand", "pick", "concede", "final"]:
			print("[bot] %s · %s" % [id, String(n.m["events"][-1]) if not n.m["events"].is_empty() else e["op"]])
	replaying[id] = false
	if n.over() and not reported.has(id):
		reported[id] = true
		c.send_result(id, n.winner_index(), n.digest())
		print("[bot] %s over: winner %d, digest %s" % [id, n.winner_index(), n.digest().left(12)])
	elif play:
		_act(id)


## Plays the bot's side: stake, then its turns (a short think first, so a viewer sees it).
func _act(id: String) -> void:
	var n: NetMatch = nms[id]
	var me := n.index_of(c.wallet)
	if me < 0 or acting.get(id, false) or n.over():
		return
	acting[id] = true
	await create_timer(1.2).timeout
	acting[id] = false
	if n.over() or n.applied < (n.rec["log"] as Array).size():
		return  # more moves arrived meanwhile: the replay calls again
	var m := n.m
	if m["status"] == "confirm":
		if not m["stake_ok"][me] and not stake_sent.has(id):
			stake_sent[id] = true  # once: the replay marks it when the server's log has it
			c.send_move(id, "stake_ok")
		return
	if not m["seated"][1 - me]:
		return  # waits for the other player to sit down at the table (their "sit" move)
	if NetMatch.turn_of(m) != me or n.needs_block() >= 0 or n.needs_decks() >= 0:
		return
	if concede_after > 0 and my_moves >= concede_after:
		c.send_move(id, "concede")
		print("[bot] %s: conceding" % id)
		return
	my_moves += 1
	if m["kind"] == "pool":
		var sim: PoolSim = (m["game"] as EightBall).sim
		var snap := sim.snapshot()
		var cx: int = snap[0]
		var cy: int = snap[1]
		var best := -1
		var best_d := 1 << 62
		for b in range(1, 16):
			if snap[b * 3 + 2] != 0:
				continue
			var d: int = (snap[b * 3] - cx) * (snap[b * 3] - cx) + (snap[b * 3 + 1] - cy) * (snap[b * 3 + 1] - cy)
			if d < best_d:
				best_d = d
				best = b
		var dx := 10000
		var dy := 0
		if best > 0:
			var vx := float(snap[best * 3] - cx)
			var vy := float(snap[best * 3 + 1] - cy)
			var l := sqrt(vx * vx + vy * vy)
			dx = int(round(vx / l * 10000.0))
			dy = int(round(vy / l * 10000.0))
		var power := 1000 if (m["game"] as EightBall).shots == 0 else 650
		c.send_move(id, "shot", [dx, dy, power])
		print("[bot] %s: shot at the %d ball (%d, %d, %d)" % [id, best, dx, dy, power])
	elif m["kind"] == "bars":
		var g: BarsMatch = m["game"]
		var cd := g.card_of(me)
		var k := 0 if cd.is_empty() or int(cd["floors"][0]) >= int(cd["floors"][1]) else 1
		c.send_move(id, "pick", [k])
		print("[bot] %s: picks %s with %s" % [id, BarDeck.STATS[k], String(cd.get("name", "—"))])
	else:
		var d: Duel21 = m["game"]
		var op := "hit" if Duel21.total(d.hands[me]) < hit_below else "stand"
		c.send_move(id, op)
		print("[bot] %s: %s on %d" % [id, op, Duel21.total(d.hands[me])])



## The match's season: the first block at or after it opened (as the game's Invites._post_season), posted as a move.
func _post_season(id: String) -> void:
	var n: NetMatch = nms.get(id)
	if n == null:
		return
	var b: Dictionary = await load("res://scripts/net/block_clock.gd").first_at(NetMatch.anchor_of(int(n.rec.get("created", 0))))
	if not b.get("ok", false):
		print("[bot] %s: the season's block can't be read: — (no ladder for this match)" % id)
		return
	var blk := int(b["number"])
	var args: Array = load("res://scripts/net/ssang_ladder.gd").season_args(blk)
	c.send_move(id, "season", args)
	print("[bot] %s: season %d (block %d)" % [id, args[0], blk])


## Prints this season's Ssang ladder (C_LB_TOP "ssang:<season>"): the head block's season.
func _print_ladder() -> void:
	var head: Dictionary = await load("res://scripts/net/block_clock.gd").first_at(int(Time.get_unix_time_from_system()) - 30)
	if not head.get("ok", false):
		print("[bot] ladder: the head can't be read: —")
		return
	var season := int(head["number"]) / 100000
	var r: Dictionary = await c.lb_top("ssang:%d" % season, 10)
	if not r.get("ok", false):
		print("[bot] ladder season %d: %s" % [season, r.get("error", "—")])
		return
	print("[bot] ladder season %d: %d players, %d ranked (after %d matches)" % [season, int(r.get("players", 0)), int(r.get("ranked", 0)), int(r.get("min", 0))])
	for row in r.get("rows", []):
		print("[bot]   %s %s · %d · %d–%d–%d (%d)" % [("%d." % int(row["rank"])) if int(row["rank"]) > 0 else "—", String(row["wallet"]),
			int(row["rating"]), int(row["w"]), int(row["d"]), int(row["l"]), int(row["matches"])])
	if r.get("you") is Dictionary and not (r["you"] as Dictionary).is_empty():
		print("[bot]   you: rank %d, rating %d" % [int(r["you"]["rank"]), int(r["you"]["rating"])])


## Watching a Ssang match: a watcher's SsangNetRun fed the server's catch-up and then the live keys; prints its end.
func _watch_ssang(id: String) -> void:
	var run = load("res://scripts/arcade/ssang_net_run.gd").new(id, -1)
	var got := [0]
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			got[0] += String(b["bits"]).length()
			run.receive(b))
	print("[bot] %s: watching Ssang for two" % id)
	var last := Time.get_ticks_usec()
	var told_caught := false
	var t0 := Time.get_ticks_msec()
	while not run.finished and Time.get_ticks_msec() - t0 < 600000:
		await process_frame
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, func(): return false, func(_b): pass)
		last = now
		if not told_caught and run.ls.step > 0 and not run.catching_up():
			told_caught = true
			print("[bot] %s: caught up at step %d (%d keys received so far)" % [id, run.ls.step, got[0]])
	var mt = run.game.match_
	print("[bot] %s: watched to step %d: %s · catches %d · pts %s · watch drift %d" % [id, run.ls.step, mt.verdict(), mt.log.size(),
		str(mt.pts), run.ls.watch_drift])


## Ssang for two over the game server: this bot's machine, her demo at its key, in lockstep with the other player's.
func _play_ssang(id: String, me: int) -> void:
	var run = load("res://scripts/arcade/ssang_net_run.gd").new(id, me)  # by path: its game's class reads autoloads
	ssang_runs[id] = run
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			run.receive(b))
	print("[bot] %s: Ssang for two, player %d (leg 1: %s)" % [id, me + 1, run.role()])
	_post_season(id)
	var last := Time.get_ticks_usec()
	var leg := -1
	var told_stall := false
	while not run.finished:
		await process_frame
		var n: NetMatch = nms.get(id)
		if n != null and n.over():
			print("[bot] %s: the match ended before this machine's game did" % id)
			return
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, run.demo_key, func(b):
			if not ssang_mute:
				c.send_ssang(id, b))
		last = now
		if int(run.game.match_.leg) != leg and not run.game.match_.over():
			leg = int(run.game.match_.leg)
			print("[bot] %s: leg %d, %s (step %d)" % [id, leg + 1, run.role(), run.ls.step])
		if run.stalled() and not told_stall and run.stalled_s > 3.0:
			told_stall = true
			print("[bot] %s: waiting for the other machine's keys at step %d" % [id, run.ls.step])
	var mt = run.game.match_
	print("[bot] %s: its game ended at step %d: %s · catches %d · final %s" % [id, run.ls.step, mt.verdict(), mt.log.size(), str(run.final_args)])
	c.send_move(id, "final", run.final_args)
	if ladder_print:
		await create_timer(3.0).timeout  # both results in: the server has put it on the ladder
		await _print_ladder()


## WP 26.3b: the engine house for two: its half of the controls with the demo's steady hand (the territory's engine:
## YI # mod 7, read from the snapshot's record of the match's room).
func _play_engine2(id: String, me: int) -> void:
	var n: NetMatch = nms.get(id)
	var room := String(n.m.get("room", "")) if n else ""
	var reg := root.get_node("Registry")
	var yi = load("res://scripts/qfn/qfn_package.gd").of(reg.get_territory(room)).get("hexagram") if reg.has_territory(room) else null
	var engine_i: int = load("res://scripts/games/her/engine_sim.gd").engine_for(yi)
	var run = load("res://scripts/games/her/engine_net_run.gd").new(id, me, engine_i)
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			run.receive(b))
	print("[bot] %s: the engine house for two, the %s, engine %d" % [id, ["driver", "stoker"][me], engine_i])
	if c.features.has("ghost"):
		c.send_move(id, "variant", [engine_i])  # WP 27.1
	var last := Time.get_ticks_usec()
	while not run.finished:
		await process_frame
		if n.over():
			print("[bot] %s: the match ended before this machine's run did" % id)
			return
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, run.demo_code, func(b): c.send_ssang(id, b))
		last = now
	print("[bot] %s: its engine stopped at tick %d: %s mJ, %d stars, final %s" % [id, run.sim.t, run.sim.score_mj(), run.sim.stars(), str(run.final_args)])
	c.send_move(id, "final", run.final_args)


## WP 26.5: the Court's dance for two: its two lanes, the demo's feet, in lockstep (the song's tempo is the room's EDO).
func _play_dance2(id: String, me: int) -> void:
	var n: NetMatch = nms.get(id)
	var room := String(n.m.get("room", "")) if n else ""
	var reg := root.get_node("Registry")
	var edo = load("res://scripts/qfn/qfn_package.gd").of(reg.get_territory(room)).get("edo") if reg.has_territory(room) else null
	var run = load("res://scripts/games/her/dance_net_run.gd").new(id, me, edo)
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			run.receive(b))
	print("[bot] %s: the Court's dance for two, the %s lanes, %d beats a minute" % [id, ["left", "right"][me], int(run.sim.bpm)])
	if c.features.has("ghost"):
		c.send_move(id, "variant", [clampi(int(edo), 0, 21) if edo != null else 5])  # WP 27.1 (GhostBook.dance_variant)
	var last := Time.get_ticks_usec()
	while not run.finished:
		await process_frame
		if n.over():
			print("[bot] %s: the match ended before this machine's dance did" % id)
			return
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, run.demo_code, func(b): c.send_ssang(id, b))
		last = now
	print("[bot] %s: its dance ended: %d points, %s, final %s" % [id, run.sim.score(), str(run.sim.counts), str(run.final_args)])
	c.send_move(id, "final", run.final_args)


## WP 26.4: the MONIAC for two: its half of the valves, the demo's hands, in lockstep.
func _play_moniac2(id: String, me: int) -> void:
	var n: NetMatch = nms.get(id)
	var run = load("res://scripts/games/her/moniac_net_run.gd").new(id, me)
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			run.receive(b))
	print("[bot] %s: the MONIAC for two, holding %s" % [id, run.ROLES[me]])
	if c.features.has("ghost"):
		c.send_move(id, "variant", [0])  # WP 27.1
	var last := Time.get_ticks_usec()
	while not run.finished:
		await process_frame
		if n.over():
			print("[bot] %s: the match ended before this machine's run did" % id)
			return
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, run.demo_code, func(b): c.send_ssang(id, b))
		last = now
	print("[bot] %s: its run ended at tick %d: held %d s, score %d, final %s" % [id, run.sim.t, run.sim.held / 10, run.sim.score(), str(run.final_args)])
	c.send_move(id, "final", run.final_args)


## WP 26.2: the Dust Arena for two. As player 0 it names the parents: the two newest lines of the Void's board (read from
## the chain); either way it finds the named lines in its own read and plays DustNetRun with the demo's hands.
func _play_dust(id: String, me: int) -> void:
	var head: int = await root.get_node("Chain").refresh_head()
	var h: Dictionary = await load("res://scripts/state/chat_log.gd").void_history(head, 100)
	var lines: Array = h.get("lines", [])
	if lines.size() < 2:
		print("[bot] %s: the Void's board can't be read here: —" % id)
		return
	var Run = load("res://scripts/games/her/dust_net_run.gd")
	if me == 0:
		var args: Array = Run.parents_args(lines[-1], lines[-2])
		c.send_move(id, "parents", args)
		print("[bot] %s: named the parents %s" % [id, str(args)])
	var n: NetMatch = nms.get(id)
	while n != null and int(n.m.get("cyan", -1)) < 0 and not n.over():  # the parents and the block that sets the sides
		await process_frame
	if n == null or n.over():
		return
	var pa: Array = n.m["parents"]
	var la: Dictionary = Run.find_line(lines, int(pa[0]), int(pa[1]))
	var lb: Dictionary = Run.find_line(lines, int(pa[2]), int(pa[3]))
	if la.is_empty() or lb.is_empty():
		print("[bot] %s: the named lines aren't in its read: —" % id)
		return
	var seed := maxi(int(la["block"]), int(lb["block"]))
	var run = Run.new(id, me, String(la["text"]), String(lb["text"]), seed, int(n.m["cyan"]))
	c.ssang_keys.connect(func(b):
		if String(b["match"]) == id:
			run.receive(b))
	print("[bot] %s: the Dust Arena for two, player %d (%s), parents '%s' × '%s', seed %d" % [id, me + 1, "cyan" if run.team == 0 else "magenta",
		String(la["text"]).left(30), String(lb["text"]).left(30), seed])
	var last := Time.get_ticks_usec()
	while not run.finished:
		await process_frame
		if n.over():
			print("[bot] %s: the match ended before this machine's battle did" % id)
			return
		var now := Time.get_ticks_usec()
		run.tick((now - last) / 1000000.0, run.demo_bits, func(b): c.send_ssang(id, b))
		last = now
	print("[bot] %s: its battle ended at step %d: %s · cyan %d · magenta %d · final %s" % [id, run.ls.step, run.arena.winner,
		run.arena.count_a, run.arena.count_b, str(run.final_args)])
	c.send_move(id, "final", run.final_args)


func _names() -> Node:
	var net := root.get_node_or_null("Net")
	return net.names if net else null


func _on_event(ev: Dictionary) -> void:
	var n := _names()
	var ctx := {"me": c.wallet}
	if n:
		ctx["name"] = func(w, _claimed): return n.display(w)
	print("[bot] event: %s   %s" % [NetEvents.format(ev, ctx), JSON.stringify(ev)])


var _tagged := {}


## The tag this game draws over that peer: the chain's name for its verified wallet.
func _on_peer(id: int, info: Dictionary) -> void:
	var w := String(info.get("wallet", ""))
	var guest: bool = info.get("guest", true) or w == ""
	var n := _names()
	if guest or n == null:
		print("[bot] tag: peer %d '%s' (claimed name '%s')" % [id, NetNames.tag(w, guest, {}), info.get("name", "")])
		return
	n.record(w)
	var t0 := Time.get_ticks_msec()
	while String(n.record(w).get("state", "reading")) == "reading" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	var rec: Dictionary = n.record(w)
	print("[bot] tag: peer %d '%s' (chain read: %s, block %s; claimed name '%s')" % [id, NetNames.tag(w, false, rec), rec.get("state", "—"),
		rec.get("block", "—"), info.get("name", "")])


## WP 27.1: plays the other half against the first ghost kept for (game, v) and hands its half in.
func _ghost_bot(game: String, v: int) -> void:
	var gb = load("res://scripts/net/ghost_book.gd")
	var got := {}
	c.ghost_list.connect(func(d): got["list"] = d)
	c.ghost_got.connect(func(d): got["ghost"] = d)
	c.ghost_result.connect(func(d): got["result"] = d)
	if not c.send_ghost(NetGhost.list_msg(game, v)):
		print("[bot] ghost: not asked (a server without ghosts)")
		return
	var t0 := Time.get_ticks_msec()
	while not got.has("list") and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	var rows: Array = got.get("list", {}).get("rows", [])
	print("[bot] ghost: %d halves kept for %s v%d: %s" % [rows.size(), game, v, str(rows.map(func(r): return "%s role %d %s score %d (%s, plays %d)" % [
		r.id, r.role, NetProto.short_wallet(r.w), r.score, r.src, r.plays]))])
	if rows.is_empty():
		return
	c.send_ghost(NetGhost.get_msg(String(rows[0].id)))
	while not got.has("ghost") and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	var g: Dictionary = got.get("ghost", {}).get("ghost", {})
	if g.is_empty():
		print("[bot] ghost: not fetched: %s" % str(got.get("ghost", {})))
		return
	var run = gb.ghost_run(g)
	print("[bot] ghost: playing the %s half against %s's (%d steps of keys)" % [["first", "second"][run.me], NetProto.short_wallet(g.w), gb.decode(g["keys"]).size()])
	var guard := 0
	while not run.finished and guard < 100000:
		guard += 1
		run.tick(1.0 / 60.0, run.demo_code, func(_b): pass)
	print("[bot] ghost: its run ended at step %d: final %s" % [run.ls.step, str(run.final_args)])
	c.send_ghost(NetGhost.run_msg(String(g.id), gb.encode(gb.my_half(run)), run.final_args))
	while not got.has("result") and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	print("[bot] ghost result: %s" % str(got.get("result", "no answer")))


## WP 26.7: stands at `at` and growls `lesson` once (its target's sliders: a pass), printing what it hears.
func _growl_bot(lesson: String, after: float, at: Vector3) -> void:
	var gl = load("res://scripts/games/her/growl_lessons.gd")
	var i: int = gl.index_of(lesson)
	if i < 0:
		print("[bot] no lesson '%s'" % lesson)
		return
	c.growl_heard.connect(func(d):
		var du: Dictionary = d.get("duet", {})
		print("[bot] growl heard: id %d %s %s %d %%%s" % [int(d["id"]), NetProto.short_wallet(String(d["w"])), d["lesson"], int(d["acc"]),
			(" · DUET with %s (%d %%)" % [NetProto.short_wallet(String(du["w"])), int(du["acc"])]) if not du.is_empty() else ""]))
	var spot := at if at != Vector3.INF else Vector3.ZERO
	var t_end := Time.get_ticks_msec() + int(after * 1000.0)
	while Time.get_ticks_msec() < t_end:
		c.send_state(spot, 0.0, NetProto.F_ON_FLOOR, 0)
		await create_timer(0.2).timeout
	print("[bot] growls the %s at %s: %s" % [lesson, str(spot), "sent" if c.send_growl(lesson, gl.target(i)) else "not sent (no growl feature)"])
	for k in 50:  # keep standing there
		c.send_state(spot, 0.0, NetProto.F_ON_FLOOR, 0)
		await create_timer(0.2).timeout

