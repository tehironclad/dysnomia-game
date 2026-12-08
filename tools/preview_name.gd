extends SceneTree
## WP 17.8: renders NameTurtle's plate for any text to a PNG on the CPU (no GPU): the pen-down runs as the turtle
## walked them (redrawn from κ/τ), the leaps faint, the six stalks' starts ticked. A font check for TurtleFont;
## the game draws only a LAU's Username read from the chain (NameTurtleTile).
##   godot --headless --path . -s res://tools/preview_name.gd -- --out=<abs png> [--text="Maria|kr0wZ|…"] [--w=1600]

func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var out := String(args.get("out", ""))
	if out == "":
		printerr("--out=<abs png> needed")
		quit(1)
		return
	var NT = load("res://scripts/qfn/name_turtle.gd")
	var lines := String(args.get("text", "ABCDEFGHIJKLM|NOPQRSTUVWXYZ|abcdefghijklm|nopqrstuvwxyz|0123456789 .,:;!?'\"|-_+=/\\|()[]<>*#%^~@&$|kr0wZ Maria 🐻")).split("|")
	var w := int(args.get("w", "1600"))
	var row_h := int(w * 0.42)
	var img := Image.create(w, row_h * lines.size(), false, Image.FORMAT_RGB8)
	img.fill(Color("#0b0d14"))
	for li in lines.size():
		var m: Dictionary = NT.of(lines[li])
		if m.is_empty():
			continue
		var v: PackedFloat64Array = NT.redraw(m)
		var oy := li * row_h + row_h * 0.5
		var k := w * 0.5 / 1.0
		var n := v.size() / 3
		for i in n:
			var x := w * 0.5 + v[i * 3] * k * 0.98
			var y := oy - (v[i * 3 + 1] + v[i * 3 + 2] * 0.35) * k * 0.98
			var down: bool = NT.pen_down(v, i)
			var r := 3 if down else 1
			var c := Color("#3d7bff") if down else Color("#6b5a2a")
			if i % NT.CELLS == 0:
				c = Color("#d4af37")
				r = 6
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					if dx * dx + dy * dy <= r * r:
						var px := int(x) + dx
						var py := int(y) + dy
						if px >= 0 and py >= 0 and px < w and py < img.get_height():
							img.set_pixel(px, py, c)
		print("%s: %d vertices, ds %.5f, %d strokes, %d not in the font, transform %s" % [lines[li], int(m["n"]),
			float(m["ds"]), int(m["strokes"]), int(m["missing"]), m["transform"]])
	img.save_png(out)
	print("wrote ", out)
	quit()
