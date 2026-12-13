class_name WorldStake
extends RefCounted
## The stake you can read (WP 28.2, LEARNINGS §169): before a player signs a Code, what their roll can take on the board
## around this QING's centre, and why. Pure; the war table feeds it the reads it already has, each at its block.
##
## WORLD.Code takes a cell when Charge (Su's roll) ≥ the cell's value (Bun), within ±Yeo (Beat's reach) of the centre
## (WorldRules). Charge is modExp(QI, MAI, Fomalhaute on your LAU): a roll in [0, ceiling) that changes every block; exactly
## 1 when you hold none of this QING's token on your LAU; 0 with no Fomalhaute on the LAU (LEARNINGS §4). So:
##   empty   a cell of value 0: any roll above 0 takes it
##   now     value ≤ this block's roll: a Code in this block would take it (the next block rolls again)
##   ever    value < the ceiling (a "roll"), or value ≤ 1 (a roll fixed at 1): some block's roll can take it
## How often a block's roll clears a value is `WorldRules.roll_share`, our assumption that rolls spread evenly, never a
## chain fact. An unread cell counts in none of these ("—").

## Pure. cells: "di,dj" → PackedInt64Array (Bun) or null (unread); yeo, charge, ceiling: BigInt or null (unread);
## beat_ok: Beat does not panic here. → {kind, reach, beyond, in_reach, unread, empty, now, ever, easiest, easiest_share,
## lines: [String], fixes: [String]} where kind = none | one | roll | "" (the roll is unread).
static func summary(cells: Dictionary, yeo, charge, ceiling, beat_ok: bool) -> Dictionary:
	var out := {"kind": "", "reach": 0, "beyond": false, "in_reach": 0, "unread": 0, "empty": 0, "now": 0, "ever": 0,
		"easiest": null, "easiest_share": -1.0, "lines": [], "fixes": []}
	if not beat_ok:
		out["lines"] = ["Beat fails here, so a Code would revert: no cell can be taken."]
		out["fixes"] = ["Fix the wagon: Beat needs all four holdings (Fomalhaute and Fornax on your LAU, some Tethys, some qZů)."]
		return out
	if yeo == null:
		out["lines"] = ["Your reach is unread (—)."]
		return out
	var r := WorldRules.reach_on_board(yeo)
	out["reach"] = int(r["cells"])
	out["beyond"] = bool(r["beyond"])
	var kind := WorldRules.charge_kind(charge) if charge != null else ""
	out["kind"] = kind
	var rc := int(r["cells"])
	for di in range(-rc, rc + 1):
		for dj in range(-rc, rc + 1):
			_count(out, cells.get(WorldCells.key(di, dj)), kind, charge, ceiling)
	if out["easiest"] != null and kind == "roll" and ceiling != null:
		out["easiest_share"] = WorldRules.roll_share(ceiling, out["easiest"])
	out["lines"] = _lines(out)
	out["fixes"] = _fixes(out)
	return out


## One cell in reach (v = its value, or null when unread or never read).
static func _count(out: Dictionary, v, kind: String, charge, ceiling) -> void:
	var one := BigInt.from_int(1)
	out["in_reach"] += 1
	if v == null:
		out["unread"] += 1
		return
	var val := BigInt.coerce(v)
	var empty := BigInt.is_zero(val)
	if empty:
		out["empty"] += 1
	if kind != "" and kind != "none" and BigInt.cmp(val, BigInt.coerce(charge)) <= 0:
		out["now"] += 1
	var ever := false
	if kind == "one":
		ever = BigInt.cmp(val, one) <= 0
	elif kind == "roll" and ceiling != null:
		ever = BigInt.cmp(val, BigInt.coerce(ceiling)) < 0
	if ever:
		out["ever"] += 1
		if not empty and (out["easiest"] == null or BigInt.cmp(val, out["easiest"]) < 0):
			out["easiest"] = val


static func _plural(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


static func _lines(s: Dictionary) -> Array:
	var where := ("the %d×%d cells round the centre" % [2 * int(s["reach"]) + 1, 2 * int(s["reach"]) + 1]) if int(s["reach"]) > 0 \
		else "the centre cell (your reach is 0)"
	var out: Array = ["In reach: %s%s%s." % [where, " (your reach goes past this board)" if bool(s["beyond"]) else "",
		(", %d unread (—)" % int(s["unread"])) if int(s["unread"]) > 0 else ""]]
	match String(s["kind"]):
		"none":
			out.append("Your roll is 0 (no Fomalhaute on your LAU): a Code here takes nothing and only spends gas.")
		"one":
			out.append("Your roll is always 1 (none of this QING's token on your LAU): you can take only empty cells: %s in reach."
				% _plural(int(s["empty"]), "cell"))
		"roll":
			out.append("This block's roll takes %s; some block's roll could take %s (below your ceiling)." % [_plural(int(s["now"]), "cell"),
				_plural(int(s["ever"]), "cell")])
			if s["easiest"] != null:
				var sh := float(s["easiest_share"])
				out.append("The easiest held cell needs a roll of %s%s." % [TokenFormat.group(BigInt.to_decimal(s["easiest"])),
					(": about %s of blocks, if rolls spread evenly (our assumption)" % _pct(sh)) if sh >= 0.0 else ""])
		_:
			out.append("Your roll is unread (—): it waits for Su's simulation.")
	if String(s["kind"]) == "roll" and int(s["empty"]) > 0:
		out.append("%s in reach still empty: the first take is open." % _plural(int(s["empty"]), "cell"))
	return out


static func _fixes(s: Dictionary) -> Array:
	match String(s["kind"]):
		"none":
			return ["Put Fomalhaute on your LAU (Where to keep it): it is your roll's ceiling."]
		"one":
			return ["Put some of this QING's token on your LAU to roll for real, up to your Fomalhaute ceiling.",
				"More Fomalhaute on your LAU raises that ceiling."]
		"roll":
			return ["More Fomalhaute on your LAU raises your ceiling; your Hypobar here is what a take banks into the cell."]
	return []


static func _pct(f: float) -> String:
	if f >= 0.995:
		return "every block"
	if f < 0.001:
		return "fewer than 1 in 1,000"
	return "%d %%" % roundi(f * 100.0) if f >= 0.01 else "1 in %s" % TokenFormat.group(str(roundi(1.0 / f)))


## Pure: the NOW line's land goal (WP 28.5) from a summary: {text, sub} when a Code here could take something, else {}.
## A real roll that takes cells this block leads; else empty cells your roll (1 or real) can take. Nothing for a roll of 0,
## a failed Beat or an unread roll: no goal is made up.
static func goal_for(s: Dictionary) -> Dictionary:
	var kind := String(s.get("kind", ""))
	if kind == "roll" and int(s.get("now", 0)) > 0:
		return {"text": "◆ Claim land: this block's roll takes %s here" % _plural(int(s["now"]), "cell"),
			"sub": "click: the war table · a Code runs a Su too: the town rises with it"}
	if kind in ["one", "roll"] and int(s.get("empty", 0)) > 0:
		return {"text": "◆ Claim land: %s in reach still empty here" % _plural(int(s["empty"]), "cell"),
			"sub": "click: the war table · a Code runs a Su too: the town rises with it"}
	return {}

