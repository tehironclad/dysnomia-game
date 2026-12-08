extends SceneTree
## Read-only (WP 17.3, LEARNINGS §104): her tournament against the live chain. Draws a bracket at a QING now (the given
## wallets' YUE.Bar(QING) at the head block + its hash; her Court with the shipped snapshot's cards), prints it and its room
## line, then replays that line from the chain alone (the codes matched to known wallets, the bars re-read at the line's
## block) and checks the replay crowns the same bear. Nothing is signed or posted.
##   godot --headless --path . -s res://tools/live_tournament.gd [-- --qing=0x… --wallets=0x…,0x…]
const DEFAULT_QING := "0xa43f71ac277022a547c56706fbbc5d93f88c3467"
const DEFAULT_WALLETS := ["0x18f621662d6a1f23700ea32d146b32195dc33111"]


func _initialize() -> void:
	_run.call_deferred()


func _wait(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while not cond.call() and t < max_s:
		await create_timer(0.25).timeout
		t += 0.25
	return cond.call()


func _run() -> void:
	var qing := DEFAULT_QING
	var wallets: Array = DEFAULT_WALLETS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			qing = a.substr(7).to_lower()
		elif a.begins_with("--wallets="):
			wallets = Array(a.substr(10).to_lower().split(","))
	var reg = root.get_node("Registry")
	await _wait(func(): return reg.has_territory(qing), 60.0)
	var q: Dictionary = reg.get_territory(qing)
	var TR = load("res://scripts/games/tournament/tournament_read.gd")
	var BT = load("res://scripts/games/tournament/bear_tournament.gd")
	var TP = load("res://scripts/ui/tournament_panel.gd")
	print("\nHer tournament at %s (%s)" % [String(q.get("name", "?")), qing])
	var h: Dictionary = TR.house()
	print("house: her Court with the snapshot of block %d (%d bears)" % [int(h["block"]), h["bears"].size()])
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = await TR.draw_now(qing, String(q.get("name", "")), wallets, {})
	print("draw: %s in %d ms" % ["ok" if r["ok"] else "NOT DRAWN: " + String(r["why"]), Time.get_ticks_msec() - t0])
	for o in r.get("out", []):
		print("  out: %s · %s" % [o["wallet"], o["why"]])
	if not bool(r["ok"]):
		quit(1)
		return
	for e in r["field"]:
		print("  %-14s %s" % [String(e["name"]).left(14), TP.card_text(e["card"])])
	var by_id := {}
	for e in r["field"]:
		by_id[String(e["id"])] = e
	var t: Dictionary = r["t"]
	for i in t["rounds"].size():
		print("  %s" % BT.round_name(i, t["rounds"].size()))
		for bt in t["rounds"][i]:
			print("    " + BT.bout_text(bt, by_id))
	var line: String = TP.line_of(r)
	print("line (%d chars): %s" % [line.length(), line])
	t0 = Time.get_ticks_msec()
	var rp: Dictionary = await TR.replay_line(line, qing, String(q.get("name", "")), TR.known_wallets(wallets), {}, int(r["block"]) + 1)
	print("replay: %s in %d ms" % ["the same champion ✓" if bool(rp.get("champion_ok", false)) else "✗ " + String(rp.get("why", "")),
		Time.get_ticks_msec() - t0])
	var early: Dictionary = await TR.replay_line(line, qing, "", TR.known_wallets(wallets), {}, int(r["block"]))
	print("a line mined in its own draw block: %s" % String(early.get("why", "")))
	quit(0 if bool(rp.get("champion_ok", false)) else 1)
