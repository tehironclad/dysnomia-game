extends SceneTree
## Read-only (WP 38): the war's orders from the chain: every ⚔ call to arms and 💰 bounty room line since Houses.FROM_BLOCK,
## checked against the claims index's proven takes (answered / claimed), the payments read (paid), the posters' balances
## (backed), and WAR's CO2.   godot --headless --path . -s res://tools/live_orders.gd
## Nothing is signed or sent.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world = root.get_node("World")
	await world.check()
	for i in 120:
		if world.is_live():
			break
		await create_timer(0.5).timeout
	if not world.is_live():
		print("WORLD: %s" % world.headline())
		quit()
		return
	var R = load("res://scripts/state/war_orders_read.gd")
	var r: Dictionary = await R.read(true)
	print(R.summary(r))
	if bool(r.get("ok", false)):
		var reg = root.get_node("Registry")
		var WC = load("res://scripts/state/war_calls.gd")
		var B = load("res://scripts/state/bounties.gd")
		for c in r["calls"]:
			print("  " + WC.line(c, String(reg.get_territory(String(c["qing"])).get("name", c["qing"])), int(r["block"])))
		var backed: Dictionary = r["backed"]
		for i in (r["bounties"] as Array).size():
			var o: Dictionary = r["bounties"][i]
			print("  " + B.line(o, String(reg.get_territory(String(o["qing"])).get("name", o["qing"])), int(r["block"]), backed.get(i)))
	quit()
