extends SceneTree
## Phase 11 (plates): a sheet of her specimen plates, to look at without starting the game.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1600x1000x24" \
##     godot --path . --resolution 1600x1000 -s res://tools/preview_plates.gd -- --out=<abs png> [--qing=0x…,0x…] [--big]
## Rows: a few real territories (the first registry QINGs and every organism's first) in neon and ink at
## 48 / 112 / 240 px; with --big, one territory's plate at 900 px with her labels, and its die banner;
## with --banner, the die banner alone at 960 px (as the Core's Cone shows it).

var _out := ""
var _qings: Array = []
var _big := false
var _banner := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--qing="):
			_qings = Array(a.substr(7).split(",", false))
		elif a == "--big":
			_big = true
		elif a == "--banner":
			_banner = true
	_run.call_deferred()


func _run() -> void:
	var reg = root.get_node("Registry")
	var all: Array = reg.all()
	var picks: Array = []
	for a in _qings:
		var q: Dictionary = reg.get_territory(String(a))
		if not q.is_empty():
			picks.append(q)
	if picks.is_empty():
		var seen := {}
		for q in all:
			var k := int(QfnPackage.organism_of(q.get("entropy")).get("k", 0))
			if not seen.has(k):
				seen[k] = true
				picks.append(q)
			if picks.size() >= 7:
				break
	var bg := ColorRect.new()
	bg.color = Color("#05060a")
	bg.size = Vector2(root.size)
	root.add_child(bg)
	if _banner:
		var bb := SpecimenPlate.new()
		bb.mode = "banner"
		bb.position = Vector2(10, 10)
		bb.size = Vector2(960, 960)
		bb.apply(Qingdom.of(picks[0]), {"theme": "ink"})
		root.add_child(bb)
	elif _big:
		var q: Dictionary = picks[0]
		var kq := Qingdom.of(q)
		var p := SpecimenPlate.new()
		p.position = Vector2(20, 40)
		p.size = Vector2(900, 900)
		p.apply(kq, {"ground": true})
		root.add_child(p)
		var b := SpecimenPlate.new()
		b.mode = "banner"
		b.position = Vector2(940, 40)
		b.size = Vector2(640, 640)
		b.apply(kq, {"theme": "ink"})
		root.add_child(b)
		_caption(Vector2(20, 8), "%s · %s" % [String(q.get("name", "")), SpecimenPlate.short_line(kq)])
	else:
		var y := 10.0
		for q in picks:
			var kq := Qingdom.of(q)
			var x := 10.0
			for th in ["neon", "ink"]:
				for px in [48.0, 112.0, 240.0]:
					var p := SpecimenPlate.new()
					p.position = Vector2(x, y)
					p.size = Vector2(px, px)
					p.apply(kq, {"theme": th})
					root.add_child(p)
					x += px + 8.0
			_caption(Vector2(x + 6, y + 4), "%s\n%s\n%s" % [String(q.get("name", "")).left(28), SpecimenPlate.short_line(kq), SpecimenPlate.quarters_line(kq)])
			y += 248.0
			if y > root.size.y - 240:
				break
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if _out != "" and img != null:
		img.save_png(_out)
		print("wrote ", _out)
	quit()


func _caption(at: Vector2, text: String) -> void:
	var l := Label.new()
	l.position = at
	l.text = text
	l.add_theme_font_override("font", DeepFieldTheme.mono_font())
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.add_theme_color_override("font_color", DeepFieldTheme.INK)
	root.add_child(l)
