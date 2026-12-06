class_name RallyPlan
extends RefCounted
## Regolith Rally (2026-12-06, the owner: "more gameplay … sooner or later I'm just walking around the map"): a
## checkpoint rally round the whole territory in the pad's vehicles. The course is the territory's own: out to each
## quarter's far land (where her segment chains lie, so a rally fills the Specimen Book's quarters too) and past its
## places (the fair, the swap hall, the landmark), in order clockwise round the Core from the start arch, and home
## through the arch. Same course for everyone; your times are yours (user://rally.cfg, this machine). Pure.

const QUARTER_M := 200.0     ## a quarter's checkpoint: out on its land, past SpecimenBook.QUARTER_FROM_M
const BORDER_KEEP := 30.0    ## no checkpoint closer than this to the border
const PASS_M := 13.0         ## how close counts as through a checkpoint
const EDGE_M := 10.0         ## a place's checkpoint stands this far outside its footprint
const FILE := "user://rally.cfg"

static var path := FILE


## The checkpoints, Core-relative (x, z): the four quarters and each place (`places`: [{name, at, r}] Core-relative; with a
## footprint r the checkpoint stands just outside it, on the Core's side),
## clockwise from `start` (the arch), the arch last. [{name, at}].
static func course(start: Vector2, places: Array) -> Array:
	var pts: Array = [{"name": "NORTH LAND", "at": Vector2(0, -QUARTER_M)}, {"name": "EAST LAND", "at": Vector2(QUARTER_M, 0)},
		{"name": "SOUTH LAND", "at": Vector2(0, QUARTER_M)}, {"name": "WEST LAND", "at": Vector2(-QUARTER_M, 0)}]
	var lim := JuliaHeightfield.SIZE_M * 0.5 - BORDER_KEEP
	for p in places:
		var at: Vector2 = p["at"]
		if at.length() < 40.0:
			continue  # the Core's own: the rally goes out
		# At the place's edge on the Core's side, never in the middle of its rides or inside its hall.
		var r := float(p.get("r", 0.0))
		if r > 0.0:
			var inner := at - at.normalized() * (r + EDGE_M)
			at = inner if inner.length() > 60.0 and at.dot(inner) > 0.0 else at + at.normalized() * (r + EDGE_M)  # else its far side
		pts.append({"name": String(p["name"]).to_upper(), "at": Vector2(clampf(at.x, -lim, lim), clampf(at.y, -lim, lim))})
	var a0 := _bearing(start)
	pts.sort_custom(func(a, b): return fposmod(_bearing(a["at"]) - a0, 360.0) < fposmod(_bearing(b["at"]) - a0, 360.0))
	# Two checkpoints within a pass of each other are one.
	var out: Array = []
	for p in pts:
		var dup := false
		for o in out:
			if (o["at"] as Vector2).distance_to(p["at"]) < PASS_M * 2.0:
				dup = true
		if not dup and (p["at"] as Vector2).distance_to(start) > PASS_M * 2.0:
			out.append(p)
	out.append({"name": "FINISH", "at": start})
	return out


## Pure: a compass bearing (0 north = −z, clockwise) of a Core-relative point.
static func _bearing(v: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(v.x, -v.y)), 360.0)


## Pure: the course's length (m) from the start, straight lines.
static func length_m(start: Vector2, cps: Array) -> float:
	var s := 0.0
	var at := start
	for c in cps:
		s += at.distance_to(c["at"])
		at = c["at"]
	return s


## Pure: "1:23.45" (or "—" for none).
static func time_text(ms: int) -> String:
	if ms < 0:
		return "—"
	return "%d:%02d.%02d" % [ms / 60000, (ms / 1000) % 60, (ms % 1000) / 10]


## Your best on this territory in this vehicle (ms; -1 none). Kept on this machine.
static func best(qing: String, kind: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return -1
	return int(cfg.get_value(qing.to_lower(), kind, -1))


## Records a finished run; true when it beats the best.
static func record(qing: String, kind: String, ms: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var was := int(cfg.get_value(qing.to_lower(), kind, -1))
	if was >= 0 and ms >= was:
		return false
	cfg.set_value(qing.to_lower(), kind, ms)
	cfg.save(path)
	return true
