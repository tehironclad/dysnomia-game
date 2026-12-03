extends SceneTree
## Read-only (WP 10.5): a LAU's reactor pair read live (QfnReader) and laid on her QFN-16 pin map (QfnReactor),
## the same as the identity panel shows it. LEARNINGS §26.
##   godot --headless --path . -s res://tools/live_package.gd [-- --lau=0x… --wallet=0x…]
var _lau := "0xd32c39fee49391c7952d1b30b15921b0d3b42e69"  ## the author's own LAU
var _wallet := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lau="):
			_lau = a.substr(6)
		elif a.begins_with("--wallet="):
			_wallet = a.substr(9)
	_run.call_deferred()


func _run() -> void:
	var reader = load("res://scripts/qfn/qfn_reader.gd")
	var reactor = load("res://scripts/qfn/qfn_reactor.gd")
	var r: Dictionary = await reader.read(_lau, _wallet)
	var d: Dictionary = reactor.build(r)
	print("LAU %s  Shio %s  Rod %s  Cone %s  block %s" % [_lau, r.shio, r.rod, r.cone, str(r.block)])
	if String(r.error) != "":
		print("error: ", r.error)
	print("%s %s · %s · rotor %s / stator %s (24ths)" % [d.id, d.pkg.name, d.material if d.measured else "—",
		str(d.balance.rotor), str(d.balance.stator)])
	for p in d.pins:
		print("  pin %2d  %-5s %-4s %-3s %-10s %s  level %s" % [p.pin, p.side, p.pole, p.dir, p.field, str(p.value), str(p.level)])
	print(reader.lanes_line(d))
	quit(0 if d.all_pass else 1)
