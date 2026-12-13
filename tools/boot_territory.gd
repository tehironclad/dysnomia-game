extends SceneTree
## Headless runtime check: load a real territory from the chain (read-only),
## enter the world scene, run a few hundred frames, report HUD card state.
##   godot --headless --path . -s res://tools/boot_territory.gd [-- --qing=0x… --sync]   (a keep's address works too: WP 30.1)
## The world builds in stages, as in the game (--sync: in one go, as other tools do).

var _qing := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			_qing = a.substr(7)
	_run.call_deferred()


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--sync"):
		load("res://scripts/world/territory_v2.gd").force_staged = true
	if root.get_node("Registry").get_territory(_qing).is_empty():
		# WP 30.1: not a MAP QING: maybe a keep (eGWAT's), found once World watch reads WORLD live
		var world = root.get_node("World")
		await world.check()
		for i in 120:
			if world.is_live():
				break
			await create_timer(0.5).timeout
		await load("res://scripts/state/keep_read.gd").read()
		print("keep: %s" % str(root.get_node("Registry").is_keep(_qing)))
	print("territory load: ok=%s err=" % root.get_node("Registry").has_territory(_qing))
	load("res://scripts/core/travel.gd").go(self, _qing)
	for i in 300:
		await process_frame
	var scene = current_scene
	if scene == null or not bool(scene.get("is_built")):
		print("FAIL the territory didn't finish building in 300 frames")
		quit(1)
		return
	var card = _find(root, "TerritoryCard")
	if card == null:
		print("FAIL no TerritoryCard in the HUD")
		quit(1)
		return
	print("card: %s | %s | entropy %s | map %s" % [card._name.text, card._rarity.text, card._entropy.text, card._coords.text])
	print("inspector entries: %s" % str(root.get_node("Inspector").visible_entries().map(func(e): return e["title"])))
	quit(0)


func _find(n: Node, cls: String) -> Node:
	if n.get_script() != null and n.get_script().get_global_name() == cls:
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null
