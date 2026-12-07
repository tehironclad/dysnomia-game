class_name ReportCard
extends RefCounted
## Her three words, Iris, Thistle and Report Card (docs/DESIGN_SPINE_2026-12-07.md §3.5; WP 13.4, LEARNINGS §74). The words
## are hers; what fills them is ours, arranged from reads the game already makes. Pure: no reads, no scene (the panel
## gathers the facts).
##
## - Iris, the curriculum, pass or fail: the beginning levels (chain facts, Levels), her eight basins (a paid run over the
##   mark, BasinRecord) and the Seven Colours (all seven rooms solved, kept here). Each passed or not yet; nothing in between.
##   Unknown (the chain has not said) is "—", never a fail.
## - Thistle, how you speak: your room lines signed from this machine (the Ledger's verified writes: count, rooms, last block
##   and tx), always as yourself (tx.from is your wallet). Nothing scores what anyone says.
## - Report card, what you did: Su (PlayerRecord: YUE mints to your wallet, with its block; "at least" when the scan stopped
##   early), the streak, your bars as a deck, Beats (the Ledger's verified Beats), journeys finished (JourneyBook). Each row
##   says where it was read and at which block.

const COLOURS_FILE := "user://iris.cfg"

static var colours_path := COLOURS_FILE  ## tests point it elsewhere


# --- Iris -----------------------------------------------------------------------------------------------------------------

## The curriculum: [{id, title, passed: true | false | null, how}]. `ladder` = Levels.ladder(facts); `basins` =
## BasinRecord.kept(wallet); `colours` = colours_kept(wallet) ({} = not yet).
static func iris(ladder: Array, basins: Dictionary, colours: Dictionary) -> Array:
	var out: Array = []
	var lv = true
	var done := 0
	var total := 0
	for L in ladder:
		if String(L.get("state", "")) == "optional":
			continue
		total += 1
		match String(L["state"]):
			"done":
				done += 1
			"unknown":
				if lv == true:
					lv = null
			_:
				lv = false
	if ladder.is_empty():
		lv = null
	out.append({"id": "levels", "title": "The beginning levels", "passed": lv,
		"how": "%d of %d, read from the chain" % [done, total] if lv != null else "— (the chain has not said)"})
	for b in BasinGame.BASINS:
		var k: Dictionary = basins.get(int(b["n"]), {})
		out.append({"id": "basin_%d" % int(b["n"]), "title": "Her basin %s · %s" % [String(b["name"]).capitalize(), b["test"]],
			"passed": not k.is_empty(),
			"how": ("her item #%d · a paid run, block %d" % [int(k["item"]), int(k["block"])]) if not k.is_empty()
				else "not yet: a paid run over the mark at its cabinet"})
	out.append({"id": "colours", "title": "The Seven Colours", "passed": not colours.is_empty(),
		"how": ("all seven rooms, in %d moves" % int(colours["moves"])) if not colours.is_empty()
			else "not yet: the Void's terminal"})
	return out


static func iris_count(items: Array) -> Array:
	var n := 0
	for i in items:
		if i["passed"] == true:
			n += 1
	return [n, items.size()]


## Keeps the Seven Colours as passed for `wallet` (all seven solved). True when newly kept.
static func keep_colours(wallet: String, moves: int) -> bool:
	if wallet == "":
		return false
	var c := ConfigFile.new()
	c.load(colours_path)
	var sec := wallet.to_lower()
	if c.has_section_key(sec, "colours"):
		return false
	c.set_value(sec, "colours", {"moves": moves, "at": int(Time.get_unix_time_from_system())})
	c.save(colours_path)
	return true


static func colours_kept(wallet: String) -> Dictionary:
	var c := ConfigFile.new()
	if wallet == "" or c.load(colours_path) != OK:
		return {}
	var v = c.get_value(wallet.to_lower(), "colours", {})
	return v if v is Dictionary else {}


# --- Thistle --------------------------------------------------------------------------------------------------------------

## Your room lines from the Ledger's records (verified writes of this machine): {lines, rooms: {name: lines}, last_block,
## last_tx}. A batch of n lines counts n.
static func thistle(records: Array) -> Dictionary:
	var out := {"lines": 0, "rooms": {}, "last_block": -1, "last_tx": ""}
	var re := RegEx.create_from_string("^(?:Room line|(\\d+) room lines) at (.+?)(?: \\(one transaction\\))?$")
	for r in records:
		if not bool(r.get("ok", false)):
			continue
		var m := re.search(String(r.get("label", "")))
		if m == null:
			continue
		var n := int(m.get_string(1)) if m.get_string(1) != "" else 1
		var room := m.get_string(2)
		out["lines"] += n
		out["rooms"][room] = int(out["rooms"].get(room, 0)) + n
		if int(r.get("block", -1)) > int(out["last_block"]):
			out["last_block"] = int(r["block"])
			out["last_tx"] = String(r.get("hash", ""))
	return out


# --- Report card ----------------------------------------------------------------------------------------------------------

## Beats from the Ledger's verified writes: {count, last_block, rooms}.
static func beats(records: Array) -> Dictionary:
	var out := {"count": 0, "last_block": -1, "rooms": {}}
	for r in records:
		var lb := String(r.get("label", ""))
		if not bool(r.get("ok", false)) or not lb.begins_with("Beat at "):
			continue
		out["count"] += 1
		out["rooms"][lb.substr(8)] = true
		out["last_block"] = maxi(int(out["last_block"]), int(r.get("block", -1)))
	return out


## The report's rows: [{what, value, source}]. rec: {ok, reactions, complete, current, best, block} (PlayerRecord's fields;
## {} unread); deck: BarDeck.of_bars(…) or null (unread); bars_block; ledger: the Ledger's verified writes; journeys:
## JourneyBook.past(wallet).
static func report(rec: Dictionary, deck, bars_block: int, ledger: Array, journeys: Array) -> Array:
	var rows: Array = []
	var ok := bool(rec.get("ok", false))
	rows.append({"what": "Su", "value": ("%s%d" % ["" if bool(rec.get("complete", true)) else "at least ", int(rec["reactions"])]) if ok else "—",
		"source": "YUE mints to your wallet (Transfer logs), block %d" % int(rec["block"]) if ok else "your record is not read yet"})
	rows.append({"what": "Streak", "value": ("%d day%s · best %d" % [int(rec["current"]), "" if int(rec["current"]) == 1 else "s", int(rec["best"])]) if ok else "—",
		"source": "days with a Su (DysnomiaTime, 115,600 s), block %d" % int(rec["block"]) if ok else "—"})
	if deck == null:
		rows.append({"what": "Bars · deck", "value": "—", "source": "your bars are not read yet"})
	else:
		var floors := [0, 0]
		for c in deck:
			floors[0] += int(c["floors"][0])
			floors[1] += int(c["floors"][1])
		rows.append({"what": "Bars · deck", "value": ("%d card%s · RAVEN %d · EAGLE %d floors" % [deck.size(), "" if deck.size() == 1 else "s",
			floors[0], floors[1]]) if not deck.is_empty() else "no cards yet (a Su makes one)",
			"source": "YUE.Bar at each QING, block %d" % bars_block})
	var b := beats(ledger)
	rows.append({"what": "Beats", "value": ("%d" % b["count"]) + (" · last block %d" % b["last_block"] if b["last_block"] >= 0 else ""),
		"source": "verified receipts in the Ledger (this machine's last %d writes)" % Ledger.KEEP})
	var fin := 0
	var last := -1
	for j in journeys:
		if bool(j.get("abandoned", false)) or not Journey.done(j) or Journey.is_practice(j):  # practice: nothing of yours
			continue
		fin += 1
		last = maxi(last, int(j["stamps"][-1]["block"]))
	rows.append({"what": "Journeys", "value": ("%d finished" % fin) + (" · last block %d" % last if last >= 0 else ""),
		"source": "each stop a Su receipt (your journeys, this machine)"})
	return rows
