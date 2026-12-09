class_name FloorPlan
extends RefCounted
## A skyline tower's floors, set out (WP 19.2, LEARNINGS §117). Pure: the numbers the interior is built from, so a test
## can walk them without a scene. A tower is the player's Hypobar here (Development.floors_for: 1–16 storeys of 3 m);
## this decides how you get up it, and where each floor stands.
##
##   sections(f, w, stepped)  the tower's setbacks on floor lines (56 % · 29 % · 15 % of the storeys, ours), so a
##                            setback is always a floor: no storey is cut in two by a cornice.
##   plan(f, w, pw, stepped, chamfer)
##       levels   [{k, y, sec, inner, name}]: k 0 is the lobby in the podium (its floor at GROUND_Y, a doorstep over
##                the plaza: the root stands 0.5 m under the ground), k ≥ 1 the storeys at 3k + GROUND_Y (3 m apart, each
##                2.7 m clear under the slab above: a lift landing's header fits).
##       core     "lift": a lift at the back of the floor plate, doors to the front, a stop at every floor;
##                "stair": a walk-up (WALKUP storeys or fewer: low buildings are climbed, as real ones are) or a tower
##                too narrow for a lift and a floor beside it: one spiral stair from the lobby to a lookout on the roof,
##                a turn a storey, so every storey's way off is at a0, toward the door. Where a ring of floor ≥
##                STAIR_RING wide is left round the stairwell (`storeys`), every storey is a slab with a round hole
##                (`hole_r`) guarded but for the way off; else the storeys are only marked on the glass tube;
##                "none": one storey, the lobby is the tower.
##
## Coordinates: the tower root's own (x across, z away from the Core: the lobby's door is on −Z), metres.

const FLOOR_M := 3.0
const GROUND_Y := 0.56       ## the lobby floor's top: a doorstep (6 cm) over the land, never level with it (the two would fight)
const SLAB_T := 0.3          ## a floor slab's thickness (its top is the level's y)
const SHELL := 0.14          ## the inner curtain wall stands this far inside the tower's skin
const PODIUM_WALL := 0.2
const LIFT_MIN := 3.0        ## the narrowest inner plate that takes a lift and a floor in front of it
const WALKUP := 4            ## a tower of this many storeys or fewer is climbed by its stair (ours: low buildings are walk-ups)
const STAIR_RING := 0.9      ## the least floor round a stairwell that makes its storeys rooms
const CAR := 1.3             ## the lift car's inside (square)
const SHAFT_HALF := 0.87     ## LiftCar: car/2 + 0.22 (its posts)
const LANDING := 1.25        ## clear floor in front of the lift doors (sill, leaves, the call post, a person waiting)
const STAIR_R_IN := 0.15
const STAIR_R_MAX := 1.45
const ROOF_LIP := 0.32       ## the cornice's thickness over the top storey (the roof terrace's floor)


## Pure: the setbacks of a tower of `floors` storeys, `w` wide: [[base y, height, width], …] from the ground up, every
## boundary on a floor line. A narrow tower keeps a plate a person can stand in (no section under min(w, LIFT_MIN)).
static func sections(floors: int, w: float, stepped: bool = true) -> Array:
	if floors <= 0:
		return [[0.0, 0.15, w]]
	var h := floors * FLOOR_M
	if floors <= WALKUP or not stepped:  # a walk-up stands straight: its storeys keep their floor round the well
		return [[0.0, h, w]]
	var n1 := maxi(1, roundi(floors * 0.29))
	var n2 := maxi(1, floors - roundi(floors * 0.56) - n1)
	var n0 := floors - n1 - n2
	var floor_w := minf(w, LIFT_MIN + 2.0 * SHELL)
	var out: Array = []
	var y := 0
	for s in [[n0, 1.0], [n1, 0.84], [n2, 0.66]]:
		var n: int = s[0]
		out.append([y * FLOOR_M, n * FLOOR_M, maxf(w * float(s[1]), floor_w)])
		y += n
	return out


## Pure: which section a height (root-local y) stands in.
static func section_at(secs: Array, y: float) -> int:
	for i in secs.size():
		if y < float(secs[i][0]) + float(secs[i][1]) - 1e-3:
			return i
	return secs.size() - 1


## Pure: the plan of a tower's inside (see the header). {} for a tower of no floors.
static func plan(floors: int, w: float, pw: float, stepped: bool = true, chamfer: float = 0.07) -> Dictionary:
	if floors <= 0:
		return {}
	var secs := sections(floors, w, stepped)
	var levels: Array = [{"k": 0, "y": GROUND_Y, "sec": -1, "inner": pw - 2.0 * PODIUM_WALL, "name": "LOBBY"}]
	for k in range(1, floors):
		var y := k * FLOOR_M + GROUND_Y  # the slabs ride half a metre over the skin's floor lines: every storey clears 2.7 m
		var s := section_at(secs, y)
		levels.append({"k": k, "y": y, "sec": s, "inner": float(secs[s][2]) - 2.0 * SHELL, "name": "FLOOR %d" % k})
	var top_inner := float(secs[secs.size() - 1][2]) - 2.0 * SHELL
	var core := "none"
	if floors >= 2:
		core = "lift" if top_inner >= LIFT_MIN and floors > WALKUP else "stair"
	var out := {"floors": floors, "h": floors * FLOOR_M, "w": w, "pw": pw, "chamfer": chamfer, "sections": secs, "podium_h": podium_h(floors),
		"levels": levels, "core": core, "top_inner": top_inner, "roof_y": floors * FLOOR_M + ROOF_LIP}
	if core == "lift":
		var cz := top_inner * 0.5 - SHAFT_HALF - 0.04  # against the top storey's back glass
		var stops := PackedFloat32Array()
		for l in levels:
			stops.append(float(l["y"]))
		out["lift"] = {"centre": Vector2(0.0, cz), "stops": stops, "car": Vector2(CAR, CAR),
			"hole": Rect2(-SHAFT_HALF + 0.05, cz - CAR * 0.5 - 0.11, 2.0 * SHAFT_HALF - 0.1, CAR * 0.5 + 0.11 + SHAFT_HALF),
			"landing": Rect2(-0.9, cz - SHAFT_HALF - LANDING, 1.8, LANDING)}
	elif core == "stair":
		var r_out := minf(top_inner * 0.5 - 0.1, STAIR_R_MAX)
		var rise: float = float(out["roof_y"]) - GROUND_Y
		var sweep := TAU * rise / FLOOR_M
		var a0 := PI * 0.5  # the first tread points to −Z: you walk in from the door straight onto it
		var hole_r := r_out + 0.08
		var least := INF
		for l in levels.slice(1):
			least = minf(least, float(l["inner"]))
		out["stair"] = {"r_in": STAIR_R_IN, "r_out": r_out, "rise": rise, "sweep": sweep, "a0": a0, "a_end": a0 + sweep,
			"hatch": Rect2(-r_out - 0.06, -r_out - 0.06, 2.0 * r_out + 0.12, 2.0 * r_out + 0.12),
			"hole_r": hole_r, "storeys": least * 0.5 - hole_r >= STAIR_RING}
	return out


## Pure: the podium's height over the root: a storey (the lobby's ceiling slab is the first floor's) for a tower of
## two storeys or more; a one-storey tower's podium is its own height.
static func podium_h(floors: int) -> float:
	return FLOOR_M + GROUND_Y if floors >= 2 else FLOOR_M


## Pure: an octagonal plate `size` across with `chamfer` (TowerMesh.prism's fraction), counter-clockwise from above
## in (x, z).
static func outline(size: float, chamfer: float) -> PackedVector2Array:
	var h := size * 0.5
	var c := clampf(chamfer, 0.0, 0.45) * size
	if c < 0.01:
		return PackedVector2Array([Vector2(h, -h), Vector2(h, h), Vector2(-h, h), Vector2(-h, -h)])
	return PackedVector2Array([Vector2(h - c, -h), Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h),
		Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c), Vector2(-h + c, -h)])


## Pure: the storey a height is on (the highest level at or under `y` + a stride), for lighting and plaques.
static func level_at(p: Dictionary, y: float) -> int:
	var k := 0
	for l in p.get("levels", []):
		if y >= float(l["y"]) - 0.6:
			k = int(l["k"])
	return k


## Pure: does a circle (x, z, r) stand inside a plate outline, clear of every rect in `keep_out`?
static func fits(poly: PackedVector2Array, at: Vector2, r: float, keep_out: Array) -> bool:
	for k in 8:
		var a := TAU * float(k) / 8.0
		if not Geometry2D.is_point_in_polygon(at + Vector2(cos(a), sin(a)) * r, poly):
			return false
	for rr in keep_out:
		var g: Rect2 = (rr as Rect2).grow(r)
		if g.has_point(at):
			return false
	return true
