extends SceneTree
## CPU preview of LAU sigils (no GPU): rasterises LauSigil's three strokes into a PNG.
##   godot --headless --path . -s res://tools/preview_sigil.gd -- --out=/abs/file.png [--size=320] \
##       [--shio=0x… --rod=0x… --cone=0x…]
## Without addresses it draws the LAU pinned in tests/test_lau_sigil.gd.


func _initialize() -> void:
	_run.call_deferred()  # after the first idle, like preview_emblems.gd


func _run() -> void:
	var out := ""
	var size := 320
	var addr := {"shio": "0x95b1c6b45b293739d3337575fcf1862d48ad3454", "rod": "0xc73754c0f36a4c28ac1dfe3392a92f759df4689a",
		"cone": "0x583515138d168f267e6806a3e81311fa201070b9"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--size="):
			size = int(a.substr(7))
		else:
			for k in addr:
				if a.begins_with("--%s=" % k):
					addr[k] = a.substr(k.length() + 3)
	if out == "":
		push_error("pass --out=/absolute/file.png")
		quit(2)
		return
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	img.fill(Color(0.02, 0.025, 0.04))
	var p := LauSigil.params(addr["shio"], addr["rod"], addr["cone"])
	var colors := {"shio": LauSigil.SHIO_COLOR, "rod": LauSigil.ROD_COLOR, "cone": LauSigil.CONE_COLOR}
	var st := LauSigil.strokes(p, size, 240)
	for k in ["shio", "rod", "cone"]:
		var pts: PackedVector2Array = st[k]
		for i in pts.size() - 1:
			_line(img, pts[i], pts[i + 1], colors[k])
		print("%-5s R %d r %d d %d  %s" % [k.to_upper(), p[k]["R"], p[k]["r"], p[k]["d"], addr[k]])
	img.save_png(out)
	print("wrote ", out)
	quit()


func _line(img: Image, a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(ceil(a.distance_to(b) * 2.0)) + 1
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		var x := int(q.x)
		var y := int(q.y)
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, col)
