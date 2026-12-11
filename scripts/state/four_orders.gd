class_name FourOrders
extends RefCounted
## Her four orders on your card (WP 21.9, LEARNINGS §141). Her TaiChi bond graphs (vol. 1–4) and her lore note name
## four orders (docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md §1): ORDER 1 GUARDIANS = the LAU, "the effort source";
## ORDER 2 SKILLS = the QING, capacitance; ORDER 3 MOTIVATIONS = the YUE, inertia; ORDER 4 REGIMES = the GWAT, the
## discharge (not deployed). Her own words pair the bars: Hypobar = Motivation, Epibar = Skill (TSVOS Vol. 5, Plate VI).
## Pure: four lines from reads the card already holds. Unread is "—", never 0. Nothing here is a reward or a rank:
## each line says what the order holds of yours now and what it does in play.

const HEAD := "orders (the TaiChi bond graphs)"
const ROWS := [
	["I", "Guardian"],
	["II", "Skill"],
	["III", "Motivation"],
	["IV", "Regimes"],
]
## The card's column is ~34 mono characters wide (the front door's right column): each order is wrapped here, its
## next lines hung under its words, so no line wraps in the Label and loses its place. NB (a no-break space in the
## texts below) keeps a number with its name; it is written out as a plain space.
const WIDTH := 34
const HANG := "     "
const NB := "\u00a0"


## facts: {lau: "" | address (read), lau_name: String, lau_read: bool,
##   bars: {qing: [hypobar, epibar]} (Session.bars), bars_block: int (≤ 0 = unread),
##   fomal: PackedInt64Array (Fomalhaute on your LAU), fomal_read: bool, block: int (the player read's block)}
static func lines(f: Dictionary) -> Array:
	var out: Array = [HEAD]
	out.append_array(_row(0, guardian(f)))
	var s := sums(f)
	out.append_array(_row(1, skill(s)))
	out.append_array(_row(2, motivation(s)))
	var rg := regimes(f)
	out.append_array(_row(3, String(rg[0])))
	if String(rg[1]) != "":
		out.append_array(hang(HANG.substr(1), String(rg[1])))
	return out


static func _row(i: int, text: String) -> Array:
	return hang(" %s%s:" % [String(ROWS[i][0]).rpad(4), String(ROWS[i][1])], text)


## head + text's words to WIDTH, the next lines hung at HANG. A word longer than a line keeps its own line.
static func hang(head: String, text: String, width: int = WIDTH) -> Array:
	var out: Array = []
	var line := head
	for unit in text.split(" ", false):
		var u := String(unit).replace(NB, " ")
		if line.length() + 1 + u.length() <= width or line.strip_edges() == "":
			line += " " + u
		else:
			out.append(line)
			line = HANG + u
	out.append(line)
	return out


## ORDER 1: the LAU you play through. Every Su, Beat and room line is signed through it.
static func guardian(f: Dictionary) -> String:
	if not bool(f.get("lau_read", false)):
		return "—"
	var lau := String(f.get("lau", ""))
	if lau == "":
		return "none yet: the beginning forges your LAU"
	var nm := String(f.get("lau_name", ""))
	return ("your" + NB + "LAU" + NB + "%s: the effort source") % (nm if nm != "" else AccessGates.short(lau))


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
		return "Σ" + NB + "Epibar" + NB + "—"
	if int(s["qings"]) == 0:
		return "Σ" + NB + "Epibar" + NB + "0: no bars yet (a" + NB + "Su gives both)"
	return ("Σ" + NB + "Epibar" + NB + "%s in" + NB + "%d" + NB + "QING%s (block" + NB + "%d)") % [TokenFormat.group(BigInt.to_decimal(s["epi"])), int(s["qings"]),
		"" if int(s["qings"]) == 1 else "s", int(s["block"])]


## ORDER 3: her Motivation is the Hypobar, the bar that raises towns and runs the season.
static func motivation(s: Dictionary) -> String:
	if s.is_empty():
		return "Σ" + NB + "Hypobar" + NB + "—"
	if int(s["qings"]) == 0:
		return "Σ" + NB + "Hypobar" + NB + "0: a" + NB + "Su raises a town and your bar"
	return ("Σ" + NB + "Hypobar" + NB + "%s: it" + NB + "raises" + NB + "towns") % TokenFormat.group(BigInt.to_decimal(s["hypo"]))


## ORDER 4: GWAT and WORLD are not deployed. What would matter there now: a WORLD Charge rolls below the Fomalhaute on
## your LAU (WorldRules: 0 without it). [line, second line or ""].
static func regimes(f: Dictionary) -> Array:
	var first := "not deployed (GWAT)"
	if not bool(f.get("lau_read", false)):
		return [first, "Fomalhaute on your LAU —"]
	if String(f.get("lau", "")) == "":
		return [first, "no LAU to hold Fomalhaute: a WORLD Charge needs one"]
	if not bool(f.get("fomal_read", false)):
		return [first, "Fomalhaute on your LAU — (a WORLD Charge rolls below it)"]
	var fm: PackedInt64Array = f.get("fomal", PackedInt64Array())
	if BigInt.is_zero(fm):
		return [first, ("your LAU holds no Fomalhaute: a WORLD Charge would be 0 (block" + NB + "%d)") % int(f.get("block", 0))]
	return [first, ("a WORLD Charge rolls below your" + NB + "LAU's" + NB + "Fomalhaute: %s (block" + NB + "%d)") % [TokenFormat.wei_to_tokens(fm),
		int(f.get("block", 0))]]


## The facts from a PlayerState and the session's bars.
static func facts_of(ps, bars: Dictionary, bars_block: int) -> Dictionary:
	if ps == null:
		return {"lau_read": false, "bars": bars, "bars_block": bars_block}
	var rd: Dictionary = ps.holdings_read.get("fomalhaute", {})
	return {"lau_read": bool(ps.ok), "lau": String(ps.lau) if ps.has_lau() else "", "lau_name": String(ps.username),
		"bars": bars, "bars_block": bars_block, "fomal": ps.balance("fomalhaute", "lau"),
		"fomal_read": bool(rd.get("lau", false)), "block": int(ps.block)}
