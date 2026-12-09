extends SceneTree
## Renders her instruments for a territory to a WAV you can listen to (WP 20.3, LEARNINGS §122): `--turns` turns of her
## Doncamatic grid as its awake Srung-ma play it (a step per pad, only lit pads sound), then a confirmed Beat (her kettle
## drum and cymbal on her Bessel roots, her Plein Jeu), all tuned to the land's EDO-22 detent. Mono, unpositioned.
##   godot --headless --path . -s res://tools/her_instruments_wav.gd -- --out=<abs .wav> [--qing=0x…] [--turns=2]
## Prints each guardian's plate line. Nothing is read from the chain (the registry's snapshot).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var addr := ""
	var turns := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--qing="):
			addr = a.substr(7)
		elif a.begins_with("--turns="):
			turns = maxi(1, int(a.substr(8)))
	if out == "":
		print("usage: -- --out=<abs .wav> [--qing=0x…] [--turns=2]")
		quit(1)
		return
	var registry: Node = root.get_node("Registry")
	var territory: Dictionary = registry.get_territory(addr) if addr != "" else (registry.all()[0] if registry.count() > 0 else {})
	var HI = load("res://scripts/audio/her_instruments.gd")
	var pkg: Dictionary = load("res://scripts/qfn/qfn_package.gd").of(territory)
	var detent = pkg.get("edo")
	var tonic: float = load("res://scripts/audio/edo22.gd").tonic(detent)
	print("%s · detent %s · tonic %.2f Hz" % [territory.get("name", "(none)"), str(detent), tonic])
	for k in 8:
		print("  ", String(HI.plate_line(pkg, k)).replace("\n", "  "))
	var rate: int = HI.RATE
	var step_n := int(rate / HI.STEPS_PER_S)
	var total := step_n * 16 * turns + rate * 3
	var mix := PackedFloat32Array()
	mix.resize(total)
	var streams := {}
	for t in 16 * turns:
		for k in 8:
			var r: Dictionary = HI.at_step(pkg, k, t % 16)
			if not bool(r["sound"]):
				continue
			if not streams.has(k):
				streams[k] = HI.track_stream(k, tonic)
			_add(mix, streams[k], t * step_n, pow(10.0, (-21.0 + 3.0 * int(r["level"])) / 20.0) * 2.0)  # as GuardianVoices, +6 dB (no distance)
	var beat_at := step_n * 16 * turns
	_add(mix, HI.beat_stream(tonic), beat_at, pow(10.0, -5.0 / 20.0))  # as ScoreLife
	_add(mix, HI.plein_jeu_stream(tonic), beat_at, pow(10.0, -7.0 / 20.0))
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in total:
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.save_to_wav(out)
	print("wrote %s (%.1f s)" % [out, float(total) / rate])
	quit(0)


func _add(mix: PackedFloat32Array, s: AudioStreamWAV, at: int, gain: float) -> void:
	var n := s.data.size() / 2
	for i in mini(n, mix.size() - at):
		mix[at + i] += float(s.data.decode_s16(i * 2)) / 28000.0 * gain
