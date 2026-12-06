class_name QfnQuarters
extends RefCounted
## Which quarter (bank) each place of a territory stands in (WP 10.4, LEARNINGS §37), against the
## quarters of docs/QFN_ROOT_DESIGN.md §6 in entropy-ai-pulse: west Enter, east Start, south Play,
## north Join. Pure: it records and reports; it moves nothing.
##
## A quarter is the bank whose side is nearest: north/south when |z| ≥ |x|, as the borders decide
## (Neighbours: "north: Δlat > 0 and |Δlat| ≥ |Δlon|"); north is −Z.

## The design's quarter for each place ("" = the design names none).
const DESIGN := {
	"room_door": {"name": "the Room's door", "bank": "north"},
	"void_monolith": {"name": "the Void monolith", "bank": "west"},
	"swap_hall": {"name": "the Swap Hall", "bank": "east"},
	"tower": {"name": "the skyline tower (the YUE Exchange's sky lobby)", "bank": "east"},
	"fair": {"name": "the Affection Fair", "bank": "south"},
	"arcade_door": {"name": "the arcade / pub door", "bank": "south"},
	"garage": {"name": "the vehicle pad", "bank": ""},
	"post_office": {"name": "the Post Office (the Ledger)", "bank": ""},
}
const ORDER := ["room_door", "void_monolith", "swap_hall", "tower", "fair", "arcade_door", "garage", "post_office"]

## Where the code puts them today (their preferred spots) and the design disagrees. Recorded, not moved:
## the Room's door opens south (+Z) onto the arrival; the arcade door mirrors the monolith east of the
## Room; the tower is north so that it stands ahead of you on arrival. See LEARNINGS §37.
const KNOWN_MISMATCH := ["room_door", "tower", "arcade_door"]


static func quarter_of(p: Vector2) -> String:
	if p == Vector2.ZERO:
		return ""
	if absf(p.y) >= absf(p.x):
		return "north" if p.y < 0.0 else "south"
	return "east" if p.x > 0.0 else "west"


## `sites`: id → Vector2 (x east, z south, relative to the Core). Rows in ORDER, for every id given.
static func audit(sites: Dictionary) -> Array:
	var rows := []
	for id in ORDER:
		if not sites.has(id):
			continue
		var at: Vector2 = sites[id]
		var want: String = DESIGN[id].bank
		var q := quarter_of(at)
		rows.append({"id": id, "name": DESIGN[id].name, "bank": want, "at": at, "quarter": q,
			"ok": want == "" or want == q})
	return rows


static func mismatches(rows: Array) -> Array:
	var out := []
	for r in rows:
		if not r.ok:
			out.append(r.id)
	return out


static func describe(rows: Array) -> String:
	var lines := PackedStringArray()
	for r in rows:
		lines.append("%-14s at (%6.1f, %6.1f) → %-5s  design %-5s %s" % [r.id, r.at.x, r.at.y, r.quarter,
			r.bank if r.bank != "" else "—", "ok" if r.ok else "DIFFERS"])
	return "\n".join(lines)
