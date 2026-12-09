class_name FourOrders
extends RefCounted
## Her four orders on your card (WP 21.9, LEARNINGS §141). Her TaiChi bond graphs (vol. 1–4) and her lore note name
## four orders (docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md §1): ORDER 1 GUARDIANS = the LAU, "the effort source";
## ORDER 2 SKILLS = the QING, capacitance; ORDER 3 MOTIVATIONS = the YUE, inertia; ORDER 4 REGIMES = the GWAT, the
## discharge (not deployed). Her own words pair the bars: Hypobar = Motivation, Epibar = Skill (TSVOS Vol. 5, Plate VI).
## Pure: four lines from reads the card already holds. Unread is "—", never 0. Nothing here is a reward or a rank:
## each line says what the order holds of yours now and what it does in play.

const HEAD := "orders her four (her TaiChi bond graphs)"
const ROWS := [
	["I", "Guardian"],
	["II", "Skill"],
	["III", "Motivation"],
	["IV", "Regimes"],
]
const INDENT := "                    "  # under the order's words (" III  Motivation    " is 20 wide)


## facts: {lau: "" | address (read), lau_name: String, lau_read: bool,
##   bars: {qing: [hypobar, epibar]} (Session.bars), bars_block: int (≤ 0 = unread),
##   fomal: PackedInt64Array (Fomalhaute on your LAU), fomal_read: bool, block: int (the player read's block)}
static func lines(f: Dictionary) -> Array:
	var out: Array = [HEAD]
	out.append(_row(0, guardian(f)))
	var s := sums(f)
	out.append(_row(1, skill(s)))
	out.append(_row(2, motivation(s)))
	var rg := regimes(f)
	out.append(_row(3, String(rg[0])))
	if String(rg[1]) != "":
		out.append(INDENT + String(rg[1]))
	return out


static func _row(i: int, text: String) -> String:
	return (" %s %s" % [String(ROWS[i][0]).rpad(4), String(ROWS[i][1]).rpad(14)]) + text


## ORDER 1: the LAU you play through. Every Su, Beat and room line is signed through it.
static func guardian(f: Dictionary) -> String:
	if not bool(f.get("lau_read", false)):
		return "—"
	var lau := String(f.get("lau", ""))
	if lau == "":
		return "none yet: the beginning forges your LAU"
	var nm := String(f.get("lau_name", ""))
	return "your LAU %s: the effort source" % (nm if nm != "" else AccessGates.short(lau))


## Σ over your bars: {hypo, epi, qings, block}, or {} unread.
static func sums(f: Dictionary) -> Dictionary:
	var blk := int(f.get("bars_block", -1))
	if blk <= 0:
		return {}
	var h := BigInt.from_int(0)
	var e := BigInt.from_int(0)
	var bars: Dictionary = f.get("bars", {})
	for q in bars:
		var v: Array = bars[q]
		h = BigInt.add(h, v[0])
		e = BigInt.add(e, v[1])
	return {"hypo": h, "epi": e, "qings": bars.size(), "block": blk}


## ORDER 2: her Skill is the Epibar (your Fornax ÷ your entropy, a Su at a time).
static func skill(s: Dictionary) -> String:
	if s.is_empty():
		return "Σ Epibar —"
	if int(s["qings"]) == 0:
		return "Σ Epibar 0: no bars yet (a Su gives both)"
	return "Σ Epibar %s in %d QING%s (block %d)" % [TokenFormat.group(BigInt.to_decimal(s["epi"])), int(s["qings"]),
		"" if int(s["qings"]) == 1 else "s", int(s["block"])]


## ORDER 3: her Motivation is the Hypobar, the bar that raises towns and runs the season.
static func motivation(s: Dictionary) -> String:
	if s.is_empty():
		return "Σ Hypobar —"
	if int(s["qings"]) == 0:
		return "Σ Hypobar 0: a Su raises a town and your bar"
	return "Σ Hypobar %s: it raises towns" % TokenFormat.group(BigInt.to_decimal(s["hypo"]))


## ORDER 4: GWAT and WORLD are not deployed. What would matter there now: a WORLD Charge rolls below the Fomalhaute on
## your LAU (WorldRules: 0 without it). [line, second line or ""].
static func regimes(f: Dictionary) -> Array:
	var first := "not deployed (GWAT, WORLD)"
	if not bool(f.get("lau_read", false)):
		return [first, "Fomalhaute on your LAU —"]
	if String(f.get("lau", "")) == "":
		return [first, "no LAU to hold Fomalhaute: a Charge needs one"]
	if not bool(f.get("fomal_read", false)):
		return [first, "Fomalhaute on your LAU — (a Charge rolls below it)"]
	var fm: PackedInt64Array = f.get("fomal", PackedInt64Array())
	if BigInt.is_zero(fm):
		return [first, "0 Fomalhaute on your LAU: a Charge would be 0 (block %d)" % int(f.get("block", 0))]
	return [first, "a Charge would roll below %s Fomalhaute (your LAU, block %d)" % [TokenFormat.wei_to_tokens(fm),
		int(f.get("block", 0))]]


## The facts from a PlayerState and the session's bars.
static func facts_of(ps, bars: Dictionary, bars_block: int) -> Dictionary:
	if ps == null:
		return {"lau_read": false, "bars": bars, "bars_block": bars_block}
	var rd: Dictionary = ps.holdings_read.get("fomalhaute", {})
	return {"lau_read": bool(ps.ok), "lau": String(ps.lau) if ps.has_lau() else "", "lau_name": String(ps.username),
		"bars": bars, "bars_block": bars_block, "fomal": ps.balance("fomalhaute", "lau"),
		"fomal_read": bool(rd.get("lau", false)), "block": int(ps.block)}
