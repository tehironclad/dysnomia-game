extends SceneTree
## WP 17.6: your printed plate (LEARNINGS §107). Reads a LAU's reactor pair and Username at one block (read-only),
## prints the seal, and with a renderer (xvfb + lavapipe) writes the page as PNG + the read as .txt.
##   godot --headless --path . -s res://tools/print_plate.gd [-- --lau=0x… --wallet=0x…]            (the read + seal)
##   xvfb-run … godot --path . -s res://tools/print_plate.gd -- --lau=0x… --out=<abs dir>          (+ the page)
##   godot --headless --path . -s res://tools/print_plate.gd -- --check=<abs .txt> [--wallet=0x…]  (re-read at its block)
var _lau := "0xd32c39fee49391c7952d1b30b15921b0d3b42e69"
var _wallet := ""
var _out := ""
var _check := ""
var _block := -1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lau="):
			_lau = a.substr(6).to_lower()
		elif a.begins_with("--wallet="):
			_wallet = a.substr(9)
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--check="):
			_check = a.substr(8)
		elif a.begins_with("--block="):
			_block = int(a.substr(8))
	_run.call_deferred()


func _run() -> void:
	var pp = load("res://scripts/qfn/printed_plate.gd")
	var pr = load("res://scripts/qfn/plate_read.gd")
	if _check != "":
		var fa := FileAccess.open(_check, FileAccess.READ)
		if fa == null:
			print("cannot read ", _check)
			quit(2)
			return
		var text := fa.get_as_text()
		var p: Dictionary = pp.parse(text)
		if p.is_empty():
			print("not a v1 plate")
			quit(2)
			return
		print("plate: LAU %s at block %s · seal %s" % [p["lau"], p["block"], text.sha256_text()])
		var again: Dictionary = await pr.read(String(p["lau"]), _wallet, int(p["block"]))
		if not bool(again["facts"]["ok"]):
			print("re-read: — (%s)" % again["facts"]["why"])
			quit(1)
			return
		var diff: PackedStringArray = pp.differ(text, String(again["facts"]["text"]))
		print("re-read at block %s: seal %s · %s" % [p["block"], again["facts"]["seal"], "the same ✓" if diff.is_empty() else "differs ✗ in " + ", ".join(diff)])
		quit(0 if diff.is_empty() else 1)
		return
	var t0 := Time.get_ticks_msec()
	var got: Dictionary = await pr.read(_lau, _wallet, _block)
	var f: Dictionary = got["facts"]
	if not bool(f["ok"]):
		print("no plate: ", f["why"])
		quit(1)
		return
	var d: Dictionary = got["build"]
	print("LAU %s · Username “%s” · block %d · %s %s · %s · checks %d of %d · %d ms" % [f["lau"], f["username"], f["block"],
		d["id"], d["pkg"]["name"], d["material"], d["passed"], d["lanes"].size(), Time.get_ticks_msec() - t0])
	print("seal sha256 ", f["seal"])
	if _out == "":
		print(f["text"])
		quit(0)
		return
	var printer = load("res://scripts/ui/plates/plate_print.gd")
	var img = await printer.render(root, got)
	if img == null:
		print("no page: this run draws nothing (run it under xvfb without --headless)")
		quit(1)
		return
	var saved: Dictionary = printer.save(img, f, _out)
	print("page %s (%dx%d) · read %s" % [saved.get("png", "—"), img.get_width(), img.get_height(), saved.get("txt", "—")])
	quit(0 if bool(saved["ok"]) else 1)
