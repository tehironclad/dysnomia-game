extends SceneTree
## Read-only (WP 37.1): the houses and their halls, from the chain. HousesRead (every town's ⚑ room lines), then each standing
## house's members' towns (CHAN.Yan → YUE.Bar at every QING, one block) → HouseHalls.halls.
##   godot --headless --path . -s res://tools/live_halls.gd
## Nothing is signed or sent.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var reg = root.get_node("Registry")
	for i in 60:
		if reg.count() > 0:
			break
		await create_timer(0.5).timeout
	var HR = load("res://scripts/state/houses_read.gd")
	var hr: Dictionary = await HR.read()
	if not bool(hr.get("ok", false)):
		print("houses: — (%s)" % String(hr.get("error", "—")))
		quit()
		return
	var H = load("res://scripts/state/houses.gd")
	var rows: Array = H.rows(hr["result"])
	print("houses: %d (read to block %d%s)" % [rows.size(), int(hr.get("head", 0)), ", partial" if bool(hr.get("partial", false)) else ""])
	for h in rows:
		print("  %s · %d member(s) · %s" % [h["name"], int(h["members"]), "stands" if h["stands"] else "does not stand yet"])
	var HL = load("res://scripts/state/halls_read.gd")
	var r: Dictionary = await HL.read(true)
	if not bool(r.get("ok", false)):
		print("halls: — (%s)" % String(r.get("error", "—")))
	else:
		print("halls: %d at block %d%s" % [(r["halls"] as Array).size(), int(r.get("block", -1)), " (partial)" if bool(r.get("partial", false)) else ""])
		for h in r["halls"]:
			print("  %s · hall of %s · %d of %d members' towers" % [String(reg.get_territory(String(h["qing"])).get("name", h["qing"])),
				h["name"], int(h["count"]), int(h["of"])])
	quit()
