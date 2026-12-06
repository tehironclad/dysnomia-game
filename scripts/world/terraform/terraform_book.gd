class_name TerraformBook
extends RefCounted
## Terraforming, together (2026-12-06, the owner: "terraforming activities … more on chain things … more from Maria's
## files"). Her roadmap names three steps, terra → firma → life (LEARNINGS §25, described in her notes, not live in any
## contract); the rules here are ours, and so is the record: the QING's own room lines (CHOA.Chat), so every reader
## sees the same sites, nobody (not the server, not this machine) can add one without a transaction, and every site
## says who staked it, who firmed it and who brought it to life, with their blocks. AFFECTION's "terraform" calls mint
## into its own reserve and change no land (LEARNINGS §13): nothing here claims they do.
##
## The lines (≤ 280 characters, a room's limit):
##   🌱 terra <x> <z>     stake a site at Core-relative whole metres (x east, z south)
##   🌱 firma <id>        firm it up: <id> = the first 10 characters of the terra line's transaction hash (0x + 8 hex)
##   🌱 life <id>         bring it to life
## A line counts when (in chain order, the first that fits wins):
##   terra: out on the land (QUARTER_FROM_M ≤ distance from the Core, and within LAND_M on both axes), at least SITE_GAP_M
##          from every site already counted, its signer (tx.from) has fewer than PER_WALLET sites here, and the
##          territory has fewer than MAX_SITES;
##   firma: names a site still at terra, at least STAGE_BLOCKS after its terra line (anyone may: it is shared work);
##   life:  names a site at firma, at least STAGE_BLOCKS after its firma line.
## The rest are counted as not counted, with the reason. What grows is her quarter's kingdom (Qingdom: north ❖ Plant,
## east ◈ Machine, south ▲ Animal, west ✦ Fungal); how much, by blocks since its life line. Pure.

const MARK := "🌱"
const FROM_BLOCK := 28240000     ## the line format starts here (2026-12-06)
const QUARTER_FROM_M := 130.0    ## the land, past the Core plain (SpecimenBook.QUARTER_FROM_M)
const LAND_M := 330.0            ## both axes: inside the border's bevel
const SITE_GAP_M := 24.0
const PER_WALLET := 3
const MAX_SITES := 64
const STAGE_BLOCKS := 360        ## ~1 hour between steps
const STAGES := ["terra", "firma", "life"]
const STAGE_WORDS := {"terra": "staked", "firma": "firmed up", "life": "brought to life"}

static var _re: RegEx


## Pure: {op: terra|firma|life, x, z (terra) | id (firma, life)} or {} for anything else.
static func parse(text: String) -> Dictionary:
	if _re == null:
		_re = RegEx.new()
		_re.compile("^🌱 (terra) (-?\\d{1,3}) (-?\\d{1,3})$|^🌱 (firma|life) (0x[0-9a-f]{8})$")
	var m := _re.search(text.strip_edges())
	if m == null:
		return {}
	if m.get_string(1) == "terra":
		return {"op": "terra", "x": int(m.get_string(2)), "z": int(m.get_string(3))}
	return {"op": m.get_string(4), "id": m.get_string(5)}


static func line_terra(x: int, z: int) -> String:
	return "%s terra %d %d" % [MARK, x, z]


static func line_step(op: String, id: String) -> String:
	return "%s %s %s" % [MARK, op, id]


## Pure: a site's id from its terra line's transaction hash.
static func id_of(tx: String) -> String:
	return tx.to_lower().substr(0, 10)


## Pure: is a Core-relative point out on the land (where a site may stand)?
static func on_land(x: float, z: float) -> bool:
	return Vector2(x, z).length() >= QUARTER_FROM_M and absf(x) <= LAND_M and absf(z) <= LAND_M


## Pure: the sites from resolved room lines [{text, tx, block, log_index, from}] in any order. Returns
## {sites: [{id, x, z, quarter, stage, by: {stage: wallet}, at: {stage: block}, tx}], dropped: [{tx, why}]}.
static func compile(lines: Array) -> Dictionary:
	var ls := lines.duplicate()
	ls.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a.get("log_index", 0)) < int(b.get("log_index", 0))))
	var sites: Array = []
	var by_id := {}
	var per := {}
	var dropped: Array = []
	for l in ls:
		var p := parse(String(l.get("text", "")))
		if p.is_empty():
			continue
		var from := String(l.get("from", "")).to_lower()
		var blk := int(l.get("block", -1))
		var tx := String(l.get("tx", "")).to_lower()
		if from == "" or blk < FROM_BLOCK:
			dropped.append({"tx": tx, "why": "before the format began" if blk < FROM_BLOCK else "signer unread"})
			continue
		if p.op == "terra":
			var why := ""
			if not on_land(p.x, p.z):
				why = "not out on the land"
			elif sites.size() >= MAX_SITES:
				why = "the territory has %d sites" % MAX_SITES
			elif int(per.get(from, 0)) >= PER_WALLET:
				why = "its signer has %d sites here" % PER_WALLET
			else:
				for s in sites:
					if Vector2(s.x, s.z).distance_to(Vector2(p.x, p.z)) < SITE_GAP_M:
						why = "within %d m of site %s" % [int(SITE_GAP_M), s.id]
						break
			if why != "":
				dropped.append({"tx": tx, "why": why})
				continue
			var s := {"id": id_of(tx), "x": int(p.x), "z": int(p.z), "quarter": SpecimenBook.quarter_at(Vector2(p.x, p.z)),
				"stage": "terra", "by": {"terra": from}, "at": {"terra": blk}, "tx": tx}
			sites.append(s)
			by_id[s.id] = s
			per[from] = int(per.get(from, 0)) + 1
			continue
		var site: Dictionary = by_id.get(String(p.id), {})
		var want := "terra" if p.op == "firma" else "firma"
		if site.is_empty():
			dropped.append({"tx": tx, "why": "no site %s" % p.id})
		elif String(site.stage) != want:
			dropped.append({"tx": tx, "why": "site %s is at %s" % [p.id, site.stage]})
		elif blk < int(site.at[want]) + STAGE_BLOCKS:
			dropped.append({"tx": tx, "why": "too soon: %s from block %d" % [p.op, int(site.at[want]) + STAGE_BLOCKS]})
		else:
			site.stage = p.op
			site.by[p.op] = from
			site.at[p.op] = blk
	return {"sites": sites, "dropped": dropped}


## Pure: the next step a site can take and from which block: {op, from} or {} once it lives.
static func next_step(site: Dictionary) -> Dictionary:
	match String(site.get("stage", "")):
		"terra":
			return {"op": "firma", "from": int(site.at.terra) + STAGE_BLOCKS}
		"firma":
			return {"op": "life", "from": int(site.at.firma) + STAGE_BLOCKS}
	return {}


## Pure: how grown a living site is at `head`, 0..1 (a day ≈ 0.6, four days full; 0 before life or unread).
static func growth(site: Dictionary, head: int) -> float:
	if String(site.get("stage", "")) != "life" or head < 0:
		return 0.0
	var b := float(maxi(0, head - int(site.at.life)))
	return clampf(0.15 + 0.85 * log(1.0 + b / float(STAGE_BLOCKS)) / log(1.0 + 4.0 * 8640.0 / float(STAGE_BLOCKS)), 0.0, 1.0)


## Pure: the kingdom that grows on a site (its quarter's; ours: Qingdom.BANK_KINGDOM).
static func kingdom_of(site: Dictionary) -> String:
	var q := String(site.get("quarter", ""))
	return String(Qingdom.BANK_KINGDOM.get(q, "plant"))


## Pure: a wallet's sites here (how many of PER_WALLET it has used).
static func count_of(sites: Array, wallet: String) -> int:
	var n := 0
	for s in sites:
		if String(s.by.get("terra", "")) == wallet.to_lower():
			n += 1
	return n


## Pure: can a new site be staked at (x, z) by `wallet`, given the counted sites? "" = yes, else why not (the same
## rules compile() applies, so a line posted on a yes counts unless someone else's lands first).
static func stake_check(sites: Array, wallet: String, x: float, z: float) -> String:
	if not on_land(x, z):
		return "out on the land only (%d m or more from the Core)" % int(QUARTER_FROM_M)
	if sites.size() >= MAX_SITES:
		return "this territory has its %d sites" % MAX_SITES
	if wallet != "" and count_of(sites, wallet) >= PER_WALLET:
		return "you have %d sites here already" % PER_WALLET
	for s in sites:
		if Vector2(s.x, s.z).distance_to(Vector2(x, z)) < SITE_GAP_M:
			return "too near site %s (%d m apart at least)" % [s.id, int(SITE_GAP_M)]
	return ""
