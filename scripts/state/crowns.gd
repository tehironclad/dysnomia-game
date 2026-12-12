class_name Crowns
extends RefCounted
## Crowns up front (WP 21.6, docs/DESIGN_SEASONS_2026-12-09.md). Pure; every number is BigInt.
##
## A town's crown is the top Hypobar there among the known players (a floor: Players). What threatens it is the Su the
## runner-up needs to pass: ⌈(leader − runner-up + 1) ÷ Ω⌉ (Opportunities.su_to_pass), since a Su adds Ω to whoever
## sends it. Where Ω is 0 no Su can pass anyone, so the crown holds until the town is fuelled. With no runner-up the
## threat is a newcomer's (from 0). Unread is "—", never a guess. A crown is a fact about the town (the same for every
## viewer), so the crowned tower carries its line; your own crowns across the qingdom sit on the HUD.


## Pure: {state: "ok" | "no_fuel" | "unread", su} for a crown of `leader` over `runner` (null unread; empty = no one) at Ω.
static func threat(leader, runner, omega) -> Dictionary:
	if leader == null or runner == null or omega == null:
		return {"state": "unread", "su": -1}
	var om := BigInt.coerce(omega)
	if BigInt.is_zero(om):
		return {"state": "no_fuel", "su": -1}
	var n := Opportunities.su_to_pass(BigInt.coerce(leader), BigInt.coerce(runner), om)
	return {"state": "ok", "su": BigInt.to_int(n) if BigInt.fits_int(n) else 1 << 62}


## Pure: the line on the crowned tower: "♛ CROWN · a rival needs 4 Su" / "♛ CROWN · no Su passes it (Ω 0)" / "♛ CROWN".
static func tower_line(t: Dictionary) -> String:
	match String(t["state"]):
		"ok":
			return "♛ CROWN · a rival needs %s" % TownRise.su_words(int(t["su"]))
		"no_fuel":
			return "♛ CROWN · no Su passes it (Ω 0)"
	return "♛ CROWN"


## Pure: your crowns, the most threatened first. `crowns`: address → {mine, runner (null unread)} (Session.crowns);
## `omegas`: address → Ω or null; `names`: address → name. [{address, name, threat}].
static func rows(crowns: Dictionary, omegas: Dictionary, names: Dictionary) -> Array:
	var out: Array = []
	for a in crowns:
		var c: Dictionary = crowns[a]
		out.append({"address": String(a), "name": String(names.get(a, String(a).left(10))),
			"threat": threat(c.get("mine"), c.get("runner"), omegas.get(a))})
	out.sort_custom(func(x, y):
		var ox := _order(x["threat"])
		var oy := _order(y["threat"])
		return ox < oy if ox != oy else String(x["address"]) < String(y["address"]))
	return out


static func _order(t: Dictionary) -> int:
	match String(t["state"]):
		"ok":
			return mini(int(t["su"]), 1 << 40)
		"no_fuel":
			return (1 << 41)
	return 1 << 42


## Pure: the HUD's line: "♛ Your crown at Zürich: a rival needs 4 Su" (one) / "♛ 3 crowns · nearest threat: Zürich, 4 Su"
## (several; Ω 0 crowns say "no Su passes them"); "" with none.
static func hud_line(rws: Array) -> String:
	if rws.is_empty():
		return ""
	var t: Dictionary = rws[0]["threat"]
	var nm := String(rws[0]["name"])
	if rws.size() == 1:
		match String(t["state"]):
			"ok":
				return "♛ Your crown at %s: a rival needs %s" % [nm, TownRise.su_words(int(t["su"]))]
			"no_fuel":
				return "♛ Your crown at %s: no Su passes it (Ω 0)" % nm
		return "♛ Your crown at %s: —" % nm
	match String(t["state"]):
		"ok":
			return "♛ %d crowns · nearest threat: %s, %s" % [rws.size(), nm, TownRise.su_words(int(t["su"]))]
		"no_fuel":
			return "♛ %d crowns · no Su passes them (Ω 0)" % rws.size()
	return "♛ %d crowns · threats —" % rws.size()


## Pure: one crown for the tooltip: "Zürich QING · a rival needs 4 Su".
static func row_line(r: Dictionary) -> String:
	var t: Dictionary = r["threat"]
	var why := String({"ok": "a rival needs %s" % TownRise.su_words(int(t["su"])), "no_fuel": "no Su passes it (Ω 0)"}.get(String(t["state"]), "—"))
	return "%s · %s" % [String(r["name"]), why]
