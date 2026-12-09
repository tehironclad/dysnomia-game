class_name Pack
extends RefCounted
## Your pack (WP 17.1, LEARNINGS §98): what you hold, as her inventory. Two kinds, never mixed:
##  - from the chain: each token on your wallet, LAU and YUE as read in ONE Multicall at one block (Session.player,
##    PlayerState), "—" where unread (no LAU/YUE to hold it, or the read failed), never a guessed 0;
##  - from play: what this computer kept of your runs and walks (BasinRecord's items, the Specimen Book's finds, the fair's
##    prizes), labelled "this computer": your own record, not a chain fact, never shown to anyone else as one.
## Her contracts' own tokens (VOID … QI, WP 20.15) are a third list, "from her contracts", on the wallet, shown only.
## Pure apart from `read_finds` (the three files on this machine). The verbs are PackParser's; a move opens HoldingsPanel.

const THIS_COMPUTER := "this computer"
## Every chain item: key → its name. MOVABLE (HoldingsMoves) are moved by the panel; CROWS and WITHOUT are shown only.
## Basilica and DO (LEARNINGS §103) are shown here; their one move each is a mint to your LAU (LauMints), not a transfer.
const SHOWN_ONLY := {"crows": "CROWS", "without": "WITHOUT", "basilica": "Basilica", "do": "DO"}
## Extra words a player may type for an item (its key and lower-case name are always taken).
const ALIASES := {"qzu": ["qzu", "qzů", "phobos"], "affection": ["aff", "affection", "Ⓐ"], "fomalhaute": ["foma"],
	"fornax": ["fx"], "tethys": ["teth"], "crows": ["crow"], "without": [],
	"basilica": ["βασιλικη", "βασιλική", "basil"], "do": ["搞", "gao", "gǎo"]}


static func chain_keys() -> Array:
	var out: Array = HoldingsMoves.MOVABLE.keys()
	out.append_array(SHOWN_ONLY.keys())
	return out


static func name_of(key: String) -> String:
	return String(HoldingsMoves.MOVABLE.get(key, SHOWN_ONLY.get(key, key)))


static func movable(key: String) -> bool:
	return HoldingsMoves.MOVABLE.has(key)


## The chain side: [{key, name, movable, wallet, lau, yue (token text or "—"), block (-1 unread), held: bool}], in
## chain_keys order. `held` = some read balance is above zero (only those count as "in your pack"; the rest show greyed).
static func chain(ps: PlayerState) -> Array:
	var out: Array = []
	if ps == null:
		return out
	for k in chain_keys():
		var row := {"key": k, "name": name_of(k), "movable": movable(k), "block": ps.block if ps.ok else -1, "held": false}
		for p in HoldingsMoves.PLACES:
			var have: bool = ps.ok and ps.holdings.has(k) and ps.holdings[k].has(p) and bool(ps.holdings_read.get(k, {}).get(p, true))
			row[p] = TokenFormat.wei_to_tokens(ps.balance(k, p)) if have else "—"
			if have and not BigInt.is_zero(ps.balance(k, p)):
				row["held"] = true
		out.append(row)
	return out


## Her contracts' own tokens (WP 20.15, PlayerState.SYSTEM): [{sym, name, address, wallet (token text or "—"), held, block}],
## read with the rest at one block, on the wallet only. Shown, never moved here.
static func system(ps: PlayerState) -> Array:
	var out: Array = []
	for sy in PlayerState.SYSTEM:
		var sym := String(sy[0])
		var have: bool = ps != null and ps.ok and bool(ps.system_read.get(sym, false))
		var bal: PackedInt64Array = ps.system.get(sym, PackedInt64Array()) if have else PackedInt64Array()
		out.append({"sym": sym, "name": String(sy[2]), "address": String(sy[1]), "wallet": TokenFormat.wei_to_tokens(bal) if have else "—",
			"held": have and not BigInt.is_zero(bal), "block": ps.block if have else -1})
	return out


## Pure: her tokens in one wrapped line: the held ones with their amounts, then how many are at 0 or unread.
static func system_line(ps: PlayerState) -> String:
	if ps == null or not ps.ok:
		return "—"
	var held: Array = []
	var zero := 0
	var unread := 0
	for r in system(ps):
		if String(r["wallet"]) == "—":
			unread += 1
		elif r["held"]:
			held.append("%s\u00a0%s" % [r["sym"], r["wallet"]])  # no break inside a pair
		else:
			zero += 1
	var parts: Array = []
	parts.append(" · ".join(held) if not held.is_empty() else "none held")
	if zero > 0:
		parts.append("%d at 0" % zero)
	if unread > 0:
		parts.append("%d unread (—)" % unread)
	return "; ".join(parts)


## A typed word → her token's symbol ("" none): its symbol or its on-chain name, any case.
static func system_key(word: String) -> String:
	var w := word.strip_edges().to_lower()
	if w == "":
		return ""
	for sy in PlayerState.SYSTEM:
		if w == String(sy[0]).to_lower() or w == String(sy[2]).to_lower():
			return String(sy[0])
	return ""


## The play side from what `read_finds` gathered: [{key, name, what, where: THIS_COMPUTER, block, tx}].
##   finds = {basins: BasinRecord.kept(w), book: SpecimenBook.found(w), prizes: {qing: FairPrizes.won(qing)}}
static func local(finds: Dictionary) -> Array:
	var out: Array = []
	var basins: Dictionary = finds.get("basins", {})
	var bs: Array = basins.keys()
	bs.sort()
	for b in bs:
		var r: Dictionary = basins[b]
		var info: Dictionary = BasinGame.BASINS[int(b)] if int(b) >= 0 and int(b) < BasinGame.BASINS.size() else {}
		out.append({"key": "basin_%d" % int(b), "name": "Item #%d · %s" % [int(r.get("item", 225 + int(b))), String(info.get("name", "basin %d" % int(b)))],
			"what": "Her basin %s (%s) cleared on a paid run, score %d" % [String(info.get("name", "?")), String(info.get("test", "?")), int(r.get("score", 0))],
			"where": THIS_COMPUTER, "block": int(r.get("block", -1)), "tx": String(r.get("tx", ""))})
	var book: Dictionary = finds.get("book", {})
	if not book.is_empty():
		for page in SpecimenBook.PAGES:
			var pr := SpecimenBook.page_progress(book, page)
			if int(pr[0]) > 0:
				out.append({"key": "book_" + page, "name": "%s · %d of %d" % [String(SpecimenBook.PAGE_TITLES.get(page, page)), int(pr[0]), int(pr[1])],
					"what": "Found walking her land: %s" % ", ".join(_found_names(book, page)), "where": THIS_COMPUTER, "block": _last_block(book, page), "tx": ""})
		var met := 0
		for id in book:
			if String(id).begins_with("meteorite:"):
				met += 1
		if met > 0:
			out.append({"key": "book_meteorites", "name": "Meteorites · %d" % met, "what": "Picked up in the craters of showers the chain rolled",
				"where": THIS_COMPUTER, "block": -1, "tx": ""})
	# WP 17.2: her twelve cels a town (TownFinds), one row a town: [{qing, n, name}] + names {qing: town name}.
	var towns := {}
	for c in finds.get("cels", []):
		var q := String(c.get("qing", ""))
		if not towns.has(q):
			towns[q] = []
		towns[q].append(c)
	var tq: Array = towns.keys()
	tq.sort()
	for q in tq:
		var cs: Array = towns[q]
		cs.sort_custom(func(a, b): return int(a["n"]) < int(b["n"]))
		var town := String((finds.get("town_names", {}) as Dictionary).get(q, ""))
		var left: Array = finds.get("left", [])  # WP 20.11: a cel put down lies where you left it, out of your hands
		var said: Array = []
		for cel in cs:
			var e := CelDrop.is_left(left, q, int(cel["n"]))
			said.append(String(cel["name"]) + ("" if e.is_empty() else " (put down in %s)" % CelDrop.where_words(e)))
		out.append({"key": "cels_" + q, "name": "Her cels · %s · %d of %d" % [town if town != "" else NetProto.short_wallet(q), cs.size(), TownFinds.COUNT],
			"what": "Found searching the town: %s" % ", ".join(said), "where": THIS_COMPUTER, "block": -1, "tx": ""})
	var count := {}
	var prizes: Dictionary = finds.get("prizes", {})
	for q in prizes:
		for w in prizes[q]:
			var k := String(w.get("kind", ""))
			if k != "":
				count[k] = int(count.get(k, 0)) + 1
	for k in FairPrizes.KINDS:
		if count.has(k):
			out.append({"key": "prize_" + k, "name": "%s ×%d" % [String(FairPrizes.NAMES[k]), int(count[k])],
				"what": "Won at the Affection Fair's stalls on paid rounds", "where": THIS_COMPUTER, "block": -1, "tx": ""})
	out.append_array(WordBook.pack_rows(finds.get("words", {})))  # WP 20.7: kept lines, the word book
	return out


static func _found_names(book: Dictionary, page: String) -> Array:
	var out: Array = []
	for e in SpecimenBook.catalogue():
		if e.page == page and book.has(e.id):
			out.append(String(e.name))
	return out


static func _last_block(book: Dictionary, page: String) -> int:
	var best := -1
	for e in SpecimenBook.catalogue():
		if e.page == page and book.has(e.id):
			best = maxi(best, int(book[e.id].get("block", -1)))
	return best


## A typed word → the item's key: exact key, name or alias first, else the one item whose name starts with it (≥ 3
## letters). "" when nothing or more than one matches.
static func resolve(word: String, local_items: Array = []) -> String:
	var w := word.strip_edges().to_lower()
	if w == "":
		return ""
	for k in chain_keys():
		if w == k or w == name_of(k).to_lower() or w in ALIASES.get(k, []):
			return k
	for it in local_items:
		if w == String(it["key"]) or w == String(it["name"]).to_lower():
			return String(it["key"])
	if w.length() < 3:
		return ""
	var hits: Array = []
	for k in chain_keys():
		if name_of(k).to_lower().begins_with(w) or k.begins_with(w):
			hits.append(k)
	for it in local_items:
		if String(it["name"]).to_lower().begins_with(w) or String(it["name"]).to_lower().contains(" " + w):
			hits.append(String(it["key"]))
	return String(hits[0]) if hits.size() == 1 else ""


## "x <item>": one line about it, with where it was read.
static func examine(word: String, ps: PlayerState, local_items: Array) -> String:
	var k := resolve(word, local_items)
	if k == "" and system_key(word) != "":
		for r in system(ps):
			if String(r["sym"]) == system_key(word):
				if int(r["block"]) < 0:
					return "%s (%s, her contract %s): — (not read%s). Her contract's own token: shown, not moved here." % [
						r["sym"], r["name"], AccessGates.short(String(r["address"])), ": connect a wallet" if ps == null else ""]
				return "%s (%s, her contract %s): %s on your wallet, read at block %d with the rest (one Multicall). Her contract's own token: shown, not moved here." % [
					r["sym"], r["name"], AccessGates.short(String(r["address"])), r["wallet"], int(r["block"])]
	if k == "":
		return "No “%s” in your pack. %s" % [word, contents_line(ps, local_items)]
	for it in local_items:
		if String(it["key"]) == k:
			var tail := ""
			if int(it["block"]) >= 0:
				tail = " · block %d" % int(it["block"])
			if String(it["tx"]) != "":
				tail += " · tx %s" % AccessGates.short(String(it["tx"]))
			return "%s: %s. Kept on %s, your own record, not a chain fact%s." % [it["name"], it["what"], THIS_COMPUTER, tail]
	for row in chain(ps):
		if String(row["key"]) == k:
			var how := "Moves: put/take with your LAU, drop in your YUE (one way)." if row["movable"] else "Shown, not moved here."
			if int(row["block"]) < 0:
				return "%s: — (not read%s). %s" % [row["name"], ": connect a wallet" if ps == null else "", how]
			return "%s: wallet %s · LAU %s · YUE %s, read at block %d (one Multicall). Yuan counts them ×1 · ×10 · ×40. %s" % [
				row["name"], row["wallet"], row["lau"], row["yue"], int(row["block"]), how]
	return "%s: — (not read: connect a wallet)." % name_of(k)


## "i" in one line: what is held, then the count of finds.
static func contents_line(ps: PlayerState, local_items: Array) -> String:
	var held: Array = []
	for row in chain(ps):
		if row["held"]:
			held.append(String(row["name"]))
	var chain_part := ("You hold " + ", ".join(held)) if not held.is_empty() else (
		"Nothing read from the chain yet (—)" if ps == null or not ps.ok else "No tokens on your wallet, LAU or YUE")
	if local_items.is_empty():
		return chain_part + "."
	return "%s; %d kept from play on %s." % [chain_part, local_items.size(), THIS_COMPUTER]


## The three files on this machine for `wallet` ("" = guest: the book only, nothing paid). Not pure.
static func read_finds(wallet: String) -> Dictionary:
	var prizes := {}
	var c := ConfigFile.new()
	if wallet != "" and c.load(FairPrizes.PATH) == OK:
		for q in c.get_sections():
			prizes[q] = c.get_value(q, "won", [])
	var cels := TownFinds.all_found(wallet)
	var names := {}
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry") if Engine.get_main_loop() is SceneTree else null
	for cel in cels:
		var q := String(cel["qing"])
		if reg != null and not names.has(q):
			names[q] = String((reg.call("get_territory", q) as Dictionary).get("name", ""))
	return {"basins": BasinRecord.kept(wallet) if wallet != "" else {}, "book": SpecimenBook.found(wallet), "prizes": prizes,
		"cels": cels, "town_names": names, "words": WordBook.load_for(wallet), "left": CelDrop.load_left(wallet)}
