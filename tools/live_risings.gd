extends SceneTree
## Read-only (WP 21.3): a town's risings from the chain (RisingRead: halving the block range on the known players'
## total, then the block's Su). Kept in a throwaway book, never the player's own.
##   godot --headless --path . -s res://tools/live_risings.gd [-- --qing=0x…]
var _q := "0x400b55bd0859954d673aba0f5e350d78d8a885ac"  # HoneyPot
const BOOK := "user://live_risings_check.cfg"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			_q = a.substr(7).to_lower()
	_run.call_deferred()


func _run() -> void:
	var reader = load("res://scripts/state/rising_read.gd")
	var risings = load("res://scripts/state/risings.gd")
	var chain = root.get_node("/root/Chain")
	var players: Array = root.get_node("/root/Players").all()
	var head: int = await chain.refresh_head()
	var calls: Array = []
	for p in players:
		calls.append(load("res://scripts/chain/multicall.gd").make_call(String(p["yue"]), "Bar(address)", [_q]))
	var total = await reader.total_at(calls, head)
	if total == null:
		print("total at block %d: — (read failed)" % head)
		quit(1)
		return
	print("%s: %s Hypobar over %d known players at block %d (%s)" % [_q, BigInt.to_decimal(total), players.size(), head,
		Development.tier_name(Development.tier_of(total))])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	var book := {}
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = await reader.fill(_q, total, head, players, book, risings.LOW_BLOCK, BOOK)
	print("filled in %d ms: ok %s %s" % [Time.get_ticks_msec() - t0, str(r["ok"]), String(r["why"])])
	var name_of := func(w: String) -> String: return w
	for f in r["found"]:
		print("  " + risings.line(f, name_of) + ("  tx " + String(f["tx"]) if String(f["tx"]) != "" else ""))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	quit(0 if r["ok"] else 1)
