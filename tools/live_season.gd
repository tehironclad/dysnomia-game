extends SceneTree
## Read-only (WP 15.8): a QING's season boards from the live chain: its room's 🎪 lines replayed (FairBoard.read), cut by
## Season (SeasonBoard): this season's best per game, and every ended season's winners (their towers' pennants).
## Nothing is signed.
##   godot --headless --path . -s res://tools/live_season.gd [-- --qing=0x…,0x…]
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
	var FB = load("res://scripts/world/funfair/fair_board.gd")
	var SB = load("res://scripts/world/funfair/season_board.gd")
	var SE = load("res://scripts/state/season.gd")
	for qing in qings:
		var q: Dictionary = reg.get_territory(qing)
		var t0 := Time.get_ticks_msec()
		var st: Dictionary = await FB.read(qing)
		var rows: Array = st.get("rows", [])
		var to := int(st.get("scanned_to", 0))
		var good := rows.filter(func(r): return r.get("verified", false))
		print("\n== %s (%s) · room lines read %s in %d ms · blocks %d–%d · %d score line(s), %d verified · %s ==" % [
			q.get("name", "?"), qing, "ok" if st.get("ok", false) else "— (%s)" % st.get("error", ""), Time.get_ticks_msec() - t0,
			FB.FROM_BLOCK, to, rows.size(), good.size(), SE.label_known(to)])
		for g in SB.games():
			var b: Dictionary = SB.board(rows, g, SE.index(to))
			if not (b["top"] as Array).is_empty():
				print("  this season · %s · %d round(s)" % [g, b["rounds"]])
				for ln in FB.lines(b["top"], SB.TOP):
					print("    " + ln)
		var w: Array = SB.winners(rows, SB.games(), to)
		print("  ended seasons' winners (pennants here): %s" % ("none" if w.is_empty() else ""))
		for x in w:
			print("    season %d · %s · %s · %d (block %d)" % [x["season"], x["game"], x["wallet"], x["score"], x["line_block"]])
		var seasons := {}
		for r in good:
			seasons[SB.season_of(r)] = int(seasons.get(SB.season_of(r), 0)) + 1
		print("  verified rounds by season (-1: bought in one season, posted in the next): %s" % str(seasons))
	quit(0)
