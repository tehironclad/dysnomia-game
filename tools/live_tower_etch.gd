extends SceneTree
## Read-only (WP 15.6): what each tower at a QING would etch, from the live chain: its floors (BarColumns.floors_for)
## and its wallet's latest Su HERE (TowerEtch.read: one eth_getLogs over the towers' YUEs, then a few transactions'
## calldata). Nothing is signed.
##   godot --headless --path . -s res://tools/live_tower_etch.gd [-- --qing=0x…,0x…]
const DEFAULT_QINGS := ["0xd127839b83cbf537c29b7d268c135f745a0da2e8", "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"]


func _initialize() -> void:
	_run.call_deferred()


func _wait(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while not cond.call() and t < max_s:
		await create_timer(0.25).timeout
		t += 0.25
	return cond.call()


func _run() -> void:
	var qings: Array = DEFAULT_QINGS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			qings = Array(a.substr(7).to_lower().split(","))
	var reg = root.get_node("Registry")
	await _wait(func(): return reg.has_territory(qings[0]), 60.0)
	var TE = load("res://scripts/world/core/tower_etch.gd")
	var BC = load("res://scripts/world/core/bar_columns.gd")
	for qing in qings:
		var q: Dictionary = reg.get_territory(qing)
		if q.is_empty():
			print("\n%s: not in the registry" % qing)
			continue
		var st = load("res://scripts/state/territory_state.gd").new()
		root.add_child(st)
		st.setup(q)
		await _wait(func(): return st.block > 0 and st.total_hypobar.state != 0 and not st.board.is_empty(), 90.0)
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = await TE.read(qing, st.board.slice(0, BC.MAX_COLUMNS))
		print("\n== %s (%s) · board at block %d · %d towers · Su read %s in %d ms (head %s, from %s) ==" % [q.get("name", "?"), qing,
			st.block, mini(st.board.size(), BC.MAX_COLUMNS), "ok" if r.get("ok", false) else "— (%s)" % r.get("error", ""),
			Time.get_ticks_msec() - t0, str(r.get("head", "—")), str(r.get("from", "—"))])
		var by: Dictionary = r.get("by", {})
		for i in mini(st.board.size(), BC.MAX_COLUMNS):
			var row: Dictionary = st.board[i]
			var w := String(row["wallet"]).to_lower()
			var f: int = BC.floors_for(row["hypobar"])
			var d: Dictionary = by.get(w, {})
			print("  #%d %s · %d floor%s · etch \"%s\" · %s" % [i + 1, w, f, "" if f == 1 else "s",
				TE.text_of(f if f >= 2 else 0, int(d.get("block", -1))), TE.directory_line(d) if not d.is_empty() else "Su here: — (unknown)"])
		st.queue_free()
	quit(0)
