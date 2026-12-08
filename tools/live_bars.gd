extends SceneTree
## Read-only (WP 17.4, LEARNINGS §105): the Bars Duel across the table against the live chain. Reads two wallets' decks at
## one block (BarsRead: CHAN.Yan → YUE.Bar over every QING founded by then), plays a whole match the way NetMatch does
## (the deal block's hash draws the first card, each pick's card comes from a LATER real block; each picker plays its
## card's higher stat), prints every round, then writes the first wallet's deck as a room line and checks that line
## against a fresh read at its block. Nothing is signed, posted or sent to a server.
##   godot --headless --path . -s res://tools/live_bars.gd [-- --a=0x… --b=0x… --block=N]
const DEFAULT_A := "0x18f621662d6a1f23700ea32d146b32195dc33111"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := DEFAULT_A
	var b := ""
	var block := -1
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--a="):
			a = x.substr(4).to_lower()
		elif x.begins_with("--b="):
			b = x.substr(4).to_lower()
		elif x.begins_with("--block="):
			block = int(x.substr(8))
	var chain = root.get_node("Chain")
	var reg = root.get_node("Registry")
	if b == "":
		for p in root.get_node("Players").all():  # the strongest known player who isn't A
			if String(p["wallet"]) != a:
				b = String(p["wallet"])
				break
	if block < 0:
		block = await chain.refresh_head() - 30  # far enough back that 30 later blocks exist to draw from
	var BR = load("res://scripts/games/cards/bars_read.gd")
	var BM = load("res://scripts/games/cards/bars_match.gd")
	var DL = load("res://scripts/games/cards/deck_line.gd")
	var BC = load("res://scripts/net/block_clock.gd")
	print("\nThe Bars Duel across the table, at block %d (%d territories known to block %d)" % [block, reg.count(), reg.cursor_block])
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = await BR.decks_at([a, b], block)
	print("decks: %s in %d ms" % ["read" if r["ok"] else "NOT READ: " + String(r["error"]), Time.get_ticks_msec() - t0])
	if not bool(r["ok"]):
		quit(1)
		return
	var names := ["A " + a.left(10), "B " + b.left(10)]
	for i in 2:
		var d: Array = r["decks"][i]
		print("  %s: %d card%s%s" % [names[i], d.size(), "" if d.size() == 1 else "s", " (no YUE)" if r["no_yue"][i] else ""])
		for c in d.slice(0, 5):
			print("      %-22s RAVEN %2d · EAGLE %2d   %s · %s" % [String(c["name"]).left(22), c["floors"][0], c["floors"][1],
				load("res://scripts/games/cards/bar_deck.gd").exact_text(c, 0), load("res://scripts/games/cards/bar_deck.gd").exact_text(c, 1)])
	var h0: Dictionary = await BC.read(block)
	var g = BM.new()
	g.deal(String(h0["hash"]), block, r["decks"][0], r["decks"][1])
	var n := block
	while not g.over():
		n += 2
		var hb: Dictionary = await BC.read(n)
		if not hb.get("ok", true) or String(hb.get("hash", "")) == "":
			print("block %d: — (stopping)" % n)
			break
		var mine: Dictionary = g.card_of(g.turn)
		var k := 0 if int(mine["floors"][0]) >= int(mine["floors"][1]) else 1
		g.pick(g.turn, k, String(hb["hash"]), n)
		print("  round %2d · block %d · %s" % [g.round_n, n, BM.round_text(g.history[-1], names)])
	print("result: %s · %s · wounds %s · rounds %s" % [("winner " + names[g.winner]) if g.winner < 2 else "push / no contest", g.why, g.wounds, g.won])
	var line: String = DL.line(r["decks"][0], block)
	print("A's deck line (%d chars): %s" % [line.length(), line])
	var again: Dictionary = await BR.deck_of(a, block)
	var ck: Dictionary = DL.check(DL.parse(line), again["deck"], block + 1)
	print("checked against a fresh read at block %d: %s" % [block, "✓ every card and the count" if ck["ok"] else "✗ " + str(ck)])
	var other: Dictionary = await BR.deck_of(b, block)
	var wrong: Dictionary = DL.check(DL.parse(line), other["deck"], block + 1)
	print("the same line checked as if B had posted it: %s" % ("✓ (B's deck is the same?)" if wrong["ok"] else "✗ as it should be"))
	quit(0 if ck["ok"] else 1)
