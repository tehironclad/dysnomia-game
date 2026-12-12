extends SceneTree
## Listen to her Growl Teacher (WP 25.1) without the game: each lesson's target (2.5 s) then its growl at the target's own
## sliders (3 s), in her order, one WAV.
##   godot --headless --path . -s res://tools/growl_wav.gd -- --out=<abs .wav> [--lesson=purr]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--lesson="):
			only = a.substr(9)
	if out == "":
		print("give --out=<abs .wav>")
		quit()
		return
	var GL = load("res://scripts/games/her/growl_lessons.gd")
	var GV = load("res://scripts/games/her/growl_voice.gd")
	var pcm := PackedByteArray()
	var rate: float = GV.RATE
	for i in GL.LESSONS.size():
		if only != "" and String(GL.LESSONS[i]["id"]) != only:
			continue
		var t = GV.new()
		t.start_target(i)
		var g = GV.new()
		g.rng.seed = 7 + i
		g.p = GL.target(i)
		g.start_growl()
		var frames: PackedVector2Array = t.fill(int(rate * 2.7))
		frames.append_array(g.fill(int(rate * 3.0)))
		g.stop()
		frames.append_array(g.fill(int(rate * 0.4)))
		for f in frames:
			var s := clampi(int(f.x * 32767.0), -32768, 32767)
			pcm.append(s & 0xFF)
			pcm.append((s >> 8) & 0xFF)
		print("%d. %s: target 2.5 s, then its growl 3 s" % [i + 1, GL.LESSONS[i]["title"]])
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(rate)
	w.stereo = false
	w.data = pcm
	print("save %s: %s" % [out, error_string(w.save_to_wav(out))])
	quit()
