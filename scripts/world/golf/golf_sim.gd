class_name GolfSim
extends RefCounted
## GALACTIC GOLF v2 (2026-12-01; LEARNINGS §36): real golf, on the moon, off a roof. A pure,
## deterministic, integer simulation in the fair's mould (MidwaySim): fixed ticks (HZ), an xorshift32
## seeded by the ticket, the only input a log of presses [tick, ax, ay], so
##   replay(seed, log) == the score the player saw, on any machine
## and a posted room line is checked by everyone (FairBoard, game "golf").
##
## THE COURSE: six holes projected from the roof's tee box as a hologram fairway (FAIRWAY_W wide,
## 70–260 m long, par 3/4/5 by length) ending in a green (GREEN_R) whose cup is a BLACK HOLE (it takes
## the ball at any speed; on hole 6 it drifts). Every hole is laid out from the ticket: planets on and
## around the green (gravity 1/d², solid: brush one and bounce, slower; a close pass is a SLINGSHOT,
## +50 when that stroke holes), DUST POOLS (land or roll in: drop at the last lie, +1), ASTEROID
## FIELDS (rough: slow, dead bounces), from hole 3 a WORMHOLE (in one end, out the other, speed
## kept), and the hologram's edge: over it the ball is LOST TO THE VOID (drop at the last lie, +1).
##
## THE SWING (three presses, the classic): press 1 at the lie: the aim (±AIM_DEG off the fairway's
## axis) and the club (CLUBS: speed at full power, loft); the backswing meter rises 0→1000 in BACK_T
## ticks. Press 2 sets the POWER (the meter then; none = 1000, an overswing). The meter sweeps back
## down (DOWN_T ticks from 1000 to 0) and on below zero: press 3 at ZERO for a straight shot; early
## (+) hooks, late (−) slices: a sideways curve while the ball flies (CURVE per 100 of miss); none by
## −MISS_MAX = a full slice. The ball flies under the game's own gravity (GRAV = the player's 3.2 m/s²:
## it hangs), no air, bounces (BOUNCE by surface), rolls (FRICTION by surface) and stops (STOP_V).
## Scoring per hole by strokes vs par: ACE 500 (a SUPERNOVA) · ALBATROSS 400 · EAGLE 300 · BIRDIE 200
## · PAR 100 · BOGEY 40 · DOUBLE 10; par or better keeps a streak (×2, ×3); hole 6 is THE FINAL
## FRONTIER (×2); at par + 3 the ball is PICKED UP (0). CADDIE-9000's tips (from the ticket) are jokes;
## its club suggestion (suggest) is honest maths. Units: u = 0.01 mm (M per metre); +z down the fairway.
##
## TWO LANES (WP 16.4, LEARNINGS §97): the arcade's roof has a second tee, THE DARK SIDE, that plays off the roof's other
## side. The same rules, the same swing, the same scoring; its own six holes from the same kind of ticket: its own ticket
## item (LANE_CODES: TicketCode.GOLF_DARK 13), which also salts the hole generator, so one ticket hash lays out different
## holes on each lane and a lane-1 ticket can never be posted as a lane-2 round. Its holes (LENGTHS_DARK) are longer and
## heavier: a MOON on the line from hole 2 (a planet mid-fairway that pulls every drive: carry it, skirt it or sling round
## it), one more planet about each green, dust pools from the first hole, asteroid fields from the second, the wormhole
## from the second, and the cup drifts on hole 3 as well as on 6. Its room board is its own (game "dark").
## Lane 1 (lane 0 here) is exactly the course it always was: every old round replays as it did.

const VERSION := 2
const HZ := 60
const AIM := 640
const AIM_DEG := 45
const HOLES := 6
const READY_LIMIT := 1200     ## 20 s to start a swing, then the hole is lost ("too slow")
const MAX_TICKS := 60000
const SHOW_T := 60
const CAP := 3
const CODE := 11              ## the ticket item (TicketCode.GOLF)
const DARK := 1               ## the second lane (THE DARK SIDE)
const LANE_CODES := [11, 13]  ## the ticket item of each lane (TicketCode.GOLF, TicketCode.GOLF_DARK)
const LANE_GAMES := ["golf", "dark"]   ## four letters each, so a long round fits a room line on either lane; each lane's room board (FairBoard game id; the line's word)
const LANE_NAMES := ["", "THE DARK SIDE"]
const PAR := 2000             ## the grand prize's score

const M := 100000             ## u per metre
const GRAV := 89              ## u/tick²: 3.2 m/s², the player's own gravity (PlayerController)
## [name, speed m/s at full power, loft degrees]. The putter rolls (no loft).
## Carries at full power under GRAV: 234, 200, 157, 131, 98, 59 m; the putt rolls ~11 m.
const CLUBS := [["DRIVER", 40, 14], ["3-WOOD", 33, 18], ["5-IRON", 26, 24], ["7-IRON", 22, 30], ["9-IRON", 18, 38], ["WEDGE", 14, 52], ["PUTTER", 8, 0]]
const PUTTER := 6
const BACK_T := 48            ## ticks of backswing: the meter 0 → 1000
const DOWN_T := 36            ## ticks for the meter to fall 1000 → 0 (and on, at the same rate)
const MISS_MAX := 400         ## the accuracy sweep ends here: a full slice
const CURVE := 30             ## u/tick² sideways per 100 of miss, while airborne
const FAIRWAY_W := 24 * M
const HALF_W := FAIRWAY_W / 2
const BEHIND := 4 * M         ## the hologram reaches this far behind the tee and past the green
const GREEN_R := 7 * M
const CUP_R := 35000          ## 0.35 m: a black hole, not a cup
const BALL_R := 5000          ## 5 cm (drawn; the physics is a point)
const BOUNCE := {"fairway": 30, "green": 25, "rough": 12}      ## % of the vertical speed kept
const FRICTION := {"fairway": 15, "green": 12, "rough": 45}    ## per mille of speed lost a tick, rolling
const BOUNCE_KEEP := 55       ## % of the horizontal speed kept at a bounce (a drive rolls ~40 m)
const ROLL_AT := 1500         ## u/tick: a bounce slower than this (0.9 m/s) is a roll
const STOP_V := 500           ## u/tick: 0.3 m/s
const ROLL_MAX := 900         ## 15 s a stroke at most: the ball settles where it is
const WORM_R := 2 * M
const WORM_H := 150000        ## 1.5 m: a wormhole takes a ball this low
const WORM_COOL := 40
const G_PLANET := 1100000000000  ## u³/tick² per unit of mass: a mass-1 planet pulls 28 u/tick² at 2 m (1 m/s a second)
const HALO := 2 * M
const PTS := {"ace": 500, "albatross": 400, "eagle": 300, "birdie": 200, "par": 100, "bogey": 40, "double": 10, "assist": 50}
const LENGTHS := [[70, 110], [130, 190], [90, 120], [200, 250], [150, 190], [220, 260]]  ## m, by hole
const LENGTHS_DARK := [[90, 112], [175, 198], [70, 95], [235, 260], [140, 190], [205, 250]]  ## the dark side's: par 3 4 3 5 4 5

const TIPS := [
	"Aim at the planet. Physics will sort it out.",
	"The black hole is more of a suggestion.",
	"Gravity is just the moon being friendly.",
	"Hit it hard. Hit it soft. One of those is right.",
	"I calculated the shot. I will not be sharing it.",
	"The wormhole goes somewhere. Probably.",
	"Fun fact: the ball doesn't know it's on a roof.",
	"Asteroids are the moon's way of saying hello.",
	"Lean into it. Not literally, you'd fall off.",
	"On Earth this would be a par 4. We're not on Earth.",
	"A straight line is the shortest path, which is why nobody uses it.",
	"Trust the slingshot. Distrust me.",
	"The cup drifts on the last hole. So does my attention.",
	"Keep your head down. The view is a long way down.",
	"Driver off the roof. What could go wrong.",
	"Dust pools are just sand traps with ambition.",
]

var seed_v := 0
var lane := 0                 ## 0 the first lane, DARK the second (its own holes, ticket and board)
var tick := 0
var score := 0
var hole := 0                 ## holes finished
var strokes := 0
var par := 3
var phase := "ready"          ## ready | back | down | fly | show | done
var phase_t := 0
var done := false
var events: Array = []        ## [[tick, ax, ay], …] (every press, for the live game)
var tokens: Array = []        ## one a stroke, the room line's log: [ax, club, d2, d3] (LOG below)
const NONE := 61              ## a token's d2/d3 when the sweep launched the ball itself
const SLOW := 3843            ## a token's ax for a hole lost to the clock (no press)
var meter := 0                ## the swing meter (−MISS_MAX … 1000)
var club := 0
var aim := 0
var power := 0
var miss := 0
var ball := Vector3i()        ## u: x across, y up, z down the fairway
var vel := Vector3i()
var lie := Vector3i()         ## where this stroke started (drops return here)
var air := false
var touched := false          ## the ball has landed at least once this stroke
var roll_t := 0
var assist := false
var worm_cool := 0
var holed := false
var layout := {}
var last_points := 0
var last_text := ""
var last_tick := -1
var last_mult := 1
var last_good := false
var last_bonus := false
var last_near := false
var streak := 0
var best_streak := 0
var note := ""
var note_tick := -1
var last_event := ""
var _lat := Vector2i()        ## the launch's sideways unit (×1000), for the curve
var _curve := 0               ## u/tick² sideways this flight
var _in_rough := false
var _rng := 1
var _queued: Array = []
var _auto_plan := {}


func _init(p_seed: int = 1, p_lane: int = 0) -> void:
	seed_v = p_seed & 0x7fffffff
	lane = clampi(p_lane, 0, DARK)
	_rng = (seed_v ^ 0x9e3779b9 ^ (code_of(lane) * 0x45d9f3b)) & 0xffffffff
	if _rng == 0:
		_rng = 0x1234567
	for i in 4:
		_rand()
	_new_hole()


# --- Static facts --------------------------------------------------------------------------------------

## A lane's ticket item (TicketCode.GOLF / GOLF_DARK), board (FairBoard game id) and title.
static func code_of(p_lane: int) -> int:
	return int(LANE_CODES[clampi(p_lane, 0, DARK)])


static func game_of(p_lane: int) -> String:
	return String(LANE_GAMES[clampi(p_lane, 0, DARK)])


## The lane a board's game id names (-1: not golf).
static func lane_of(game: String) -> int:
	return LANE_GAMES.find(game)


static func title_of(p_lane: int) -> String:
	return "GALACTIC GOLF" if p_lane != DARK else "GALACTIC GOLF · %s" % LANE_NAMES[DARK]


static func max_score() -> int:
	var total := 0
	for i in HOLES:
		total += (int(PTS["ace"]) + int(PTS["assist"])) * mini(i + 1, CAP) * (2 if i == HOLES - 1 else 1)
	return total


static func prize(s: int) -> String:
	if s <= 0:
		return ""
	if s >= PAR:
		return "GRAND PRIZE · the GOLDEN MOONBALL"
	if s >= PAR * 6 / 10:
		return "a silver comet"
	if s >= PAR * 3 / 10:
		return "a tin asteroid"
	return "a paper star"


static func tip(p_seed: int, p_hole: int) -> String:
	var x := (p_seed ^ (p_hole * 7919 + 13)) & 0x7fffffff
	x = (x * 1103515245 + 12345) & 0x7fffffff
	return TIPS[x % TIPS.size()]


static func club_name(i: int) -> String:
	return String(CLUBS[clampi(i, 0, CLUBS.size() - 1)][0])


## A club's speed at `p_power` (0..1000), u/tick.
static func club_speed(i: int, p_power: int) -> int:
	return int(CLUBS[clampi(i, 0, CLUBS.size() - 1)][1]) * M / HZ * p_power / 1000


## How far a full, straight shot with club `i` carries before its first bounce (u): v² sin(2·loft) / g.
static func carry(i: int, p_power: int = 1000) -> int:
	var v := club_speed(i, p_power)
	var loft := int(CLUBS[clampi(i, 0, CLUBS.size() - 1)][2])
	if loft == 0:
		return v * 1000 / FRICTION["green"]  # a putt: the roll
	return v * v / GRAV * MidwaySim.isin(2 * loft * 10) / 1000


static func par_of(length_u: int) -> int:
	if length_u < 115 * M:
		return 3
	if length_u < 200 * M:
		return 4
	return 5


## The honest club for a distance (u): the putter on the green, else the club whose full carry just
## covers it (the driver if nothing does).
static func suggest(dist_u: int, on_green: bool) -> int:
	if on_green:
		return PUTTER
	var best := 0
	for i in PUTTER:
		if carry(i) >= dist_u:
			best = i
	return best


func next_mult() -> int:
	return mini(streak + 1, CAP) * (2 if frenzy_now() else 1)


func frenzy_now() -> bool:
	return hole == HOLES - 1 and not done


func pick_up_at() -> int:
	return par + 3


# --- Integer helpers --------------------------------------------------------------------------------------

func _rand() -> int:
	var x := _rng
	x ^= (x << 13) & 0xffffffff
	x ^= x >> 17
	x ^= (x << 5) & 0xffffffff
	_rng = x & 0xffffffff
	return _rng


func _range(lo: int, hi: int) -> int:
	return lo + _rand() % (hi - lo + 1)


static func icos(deci: int) -> int:
	return MidwaySim.isin(deci + 900)


static func dist2(ax: int, az: int, bx: int, bz: int) -> int:
	var dx := ax - bx
	var dz := az - bz
	return MidwaySim.isqrt(dx * dx + dz * dz)


# --- The hole ----------------------------------------------------------------------------------------------

func _clear_of(x: int, z: int, r: int, lay: Dictionary, gap: int, cup_gap: int) -> bool:
	var c: Vector2i = lay["cup"]
	if dist2(x, z, c.x, c.y) < r + CUP_R + cup_gap:
		return false
	for q in lay["planets"]:
		if dist2(x, z, int(q[0]), int(q[1])) < r + int(q[2]) + gap:
			return false
	for q in lay["pools"]:
		if dist2(x, z, int(q[0]), int(q[1])) < r + int(q[2]) + gap:
			return false
	for w in lay["worm"]:
		if dist2(x, z, w.x, w.y) < r + WORM_R + gap:
			return false
	return true


func _new_hole() -> void:
	_begin_hole(_dark_layout() if lane == DARK else _first_layout())


func _first_layout() -> Dictionary:
	var lr: Array = LENGTHS[hole]
	var length := _range(int(lr[0]), int(lr[1])) * M
	var gx := _range(-6, 6) * M
	var green := Vector2i(gx, length)
	var lay := {"length": length, "green": green, "cup": green + Vector2i(_range(-35, 35) * M / 10, _range(-35, 35) * M / 10),
		"cup_amp": 25 * M / 10 if hole == HOLES - 1 else 0, "cup_ph": _range(0, 3599), "bearing": _range(-250, 250),
		"planets": [], "pools": [], "rough": [], "worm": []}
	for i in 1 + hole / 2:
		for attempt in 24:
			var r := _range(6, 16) * M / 10
			var a := _range(0, 3599)
			var d := _range(2 * M, GREEN_R + 2 * M)
			var px := green.x + icos(a) * d / 1000
			var pz := green.y + MidwaySim.isin(a) * d / 1000
			if _clear_of(px, pz, r, lay, 15 * M / 10, 15 * M / 10):
				lay["planets"].append([px, pz, r, _range(1, 3)])
				break
	if hole >= 1:
		for i in 1 + hole % 2:
			for attempt in 24:
				var r := _range(4, 7) * M
				var px := _range(-9, 9) * M
				var pz := length * _range(30, 85) / 100
				if dist2(px, pz, green.x, green.y) > r + GREEN_R + 3 * M and _clear_of(px, pz, r, lay, 2 * M, 0):
					lay["pools"].append([px, pz, r])
					break
	if hole >= 2:
		for attempt in 24:
			var r := _range(6, 9) * M
			var px := _range(-8, 8) * M
			var pz := length * _range(35, 80) / 100
			if dist2(px, pz, green.x, green.y) > r + GREEN_R and _clear_of(px, pz, r, lay, 2 * M, 0):
				lay["rough"].append([px, pz, r])
				break
	if hole >= 3:
		for attempt in 24:
			var a := Vector2i(_range(-8, 8) * M, length * _range(20, 40) / 100)
			if _clear_of(a.x, a.y, WORM_R, lay, 3 * M, 0):
				lay["worm"].append(a)
				break
		if not lay["worm"].is_empty():
			var ok := false
			for attempt in 24:
				var b := Vector2i(_range(-8, 8) * M, length * _range(60, 85) / 100)
				if _clear_of(b.x, b.y, WORM_R, lay, 3 * M, 0):
					lay["worm"].append(b)
					ok = true
					break
			if not ok:
				lay["worm"] = []
	return lay


## THE DARK SIDE's hole (the second lane): its lengths, a moon on the line from hole 2, one more planet about the green,
## pools from the first hole, asteroid fields from the second (two from hole 5), the wormhole from the second, and a
## drifting cup on holes 3 and 6. Drawn from the same generator, salted by its own ticket item.
func _dark_layout() -> Dictionary:
	var lr: Array = LENGTHS_DARK[hole]
	var length := _range(int(lr[0]), int(lr[1])) * M
	var gx := _range(-6, 6) * M
	var green := Vector2i(gx, length)
	var amp := 25 * M / 10 if hole == HOLES - 1 else (15 * M / 10 if hole == 2 else 0)
	var lay := {"length": length, "green": green, "cup": green + Vector2i(_range(-35, 35) * M / 10, _range(-35, 35) * M / 10),
		"cup_amp": amp, "cup_ph": _range(0, 3599), "bearing": _range(-150, 100),  # turned away from lane 1 (its tee already faces 40° off it)
		"planets": [], "pools": [], "rough": [], "worm": []}
	if hole >= 1:  # the moon on the line: heavy, mid-fairway, never on the green
		for attempt in 24:
			var r := _range(12, 22) * M / 10
			var px := gx * _range(35, 65) / 100 + _range(-3, 3) * M
			var pz := length * _range(40, 62) / 100
			if dist2(px, pz, green.x, green.y) > r + GREEN_R + 4 * M and pz - r > 12 * M and _clear_of(px, pz, r, lay, 3 * M, 4 * M):
				lay["planets"].append([px, pz, r, _range(2, 3)])
				break
	for i in 2 + hole / 2:
		for attempt in 24:
			var r := _range(6, 16) * M / 10
			var a := _range(0, 3599)
			var d := _range(2 * M, GREEN_R + 2 * M)
			var px := green.x + icos(a) * d / 1000
			var pz := green.y + MidwaySim.isin(a) * d / 1000
			if _clear_of(px, pz, r, lay, 15 * M / 10, 15 * M / 10):
				lay["planets"].append([px, pz, r, _range(1, 3)])
				break
	for i in 1 + (hole + 1) % 2:
		for attempt in 24:
			var r := _range(4, 7) * M
			var px := _range(-9, 9) * M
			var pz := length * _range(25, 85) / 100
			if dist2(px, pz, green.x, green.y) > r + GREEN_R + 3 * M and _clear_of(px, pz, r, lay, 2 * M, 0):
				lay["pools"].append([px, pz, r])
				break
	if hole >= 1:
		for i in 1 + (1 if hole >= 4 else 0):
			for attempt in 24:
				var r := _range(6, 9) * M
				var px := _range(-8, 8) * M
				var pz := length * _range(30, 85) / 100
				if dist2(px, pz, green.x, green.y) > r + GREEN_R and _clear_of(px, pz, r, lay, 2 * M, 0):
					lay["rough"].append([px, pz, r])
					break
	if hole >= 1:
		for attempt in 24:
			var a := Vector2i(_range(-8, 8) * M, length * _range(15, 35) / 100)
			if _clear_of(a.x, a.y, WORM_R, lay, 3 * M, 0):
				lay["worm"].append(a)
				break
		if not lay["worm"].is_empty():
			var ok := false
			for attempt in 24:
				var b := Vector2i(_range(-8, 8) * M, length * _range(65, 88) / 100)
				if _clear_of(b.x, b.y, WORM_R, lay, 3 * M, 0):
					lay["worm"].append(b)
					ok = true
					break
			if not ok:
				lay["worm"] = []
	return lay


func _begin_hole(lay: Dictionary) -> void:
	var length := int(lay["length"])
	layout = lay
	par = par_of(length)
	ball = Vector3i()
	lie = ball
	vel = Vector3i()
	strokes = 0
	holed = false
	assist = false
	air = false
	worm_cool = 0
	meter = 0
	club = suggest(length, false)
	_set_phase("ready")


## The cup at `t` ticks into a stroke: it drifts on the last hole while the ball is away (the stroke's
## own clock, so a replay never depends on when the swing began).
func cup_at(t: int) -> Vector2i:
	var c: Vector2i = layout["cup"]
	return Vector2i(c.x + MidwaySim.isin(int(layout["cup_ph"]) + t * 12) * int(layout["cup_amp"]) / 1000, c.y)


## The cup now: still while you aim, drifting while the ball is away.
func cup_now() -> Vector2i:
	return cup_at(roll_t if phase == "fly" else 0)


func on_green(x: int = ball.x, z: int = ball.z) -> bool:
	var g: Vector2i = layout["green"]
	return dist2(x, z, g.x, g.y) <= GREEN_R


func in_rough(x: int, z: int) -> bool:
	for q in layout["rough"]:
		if dist2(x, z, int(q[0]), int(q[1])) <= int(q[2]):
			return true
	return false


func in_pool(x: int, z: int) -> bool:
	for q in layout["pools"]:
		if dist2(x, z, int(q[0]), int(q[1])) <= int(q[2]):
			return true
	return false


func on_holo(x: int, z: int) -> bool:
	return absi(x) <= HALF_W and z >= -BEHIND and z <= int(layout["length"]) + GREEN_R + BEHIND


func surface(x: int, z: int) -> String:
	if on_green(x, z):
		return "green"
	if in_rough(x, z):
		return "rough"
	return "fairway"


## Metres from the ball to the cup (an honest HUD number).
func to_pin_m() -> int:
	var c := cup_now()
	return dist2(ball.x, ball.z, c.x, c.y) / M


# --- Input ------------------------------------------------------------------------------------------------------

func accepts() -> bool:
	return not done and _queued.is_empty() and phase in ["ready", "back", "down"]


## Press 1 (at the lie): ax the aim, ay the club. Presses 2 and 3: the power, the accuracy (ax, ay unused).
func press(ax: int = 0, ay: int = 0) -> bool:
	if not accepts():
		return false
	_queued = [clampi(ax, -AIM, AIM), clampi(ay, 0, CLUBS.size() - 1)]
	return true


func step() -> void:
	if done:
		return
	last_event = ""
	if not _queued.is_empty():
		var q: Array = _queued
		_queued = []
		events.append([tick, q[0], q[1]])
		_on_press(int(q[0]), int(q[1]))
	_advance()
	tick += 1
	phase_t += 1
	if tick >= MAX_TICKS and not done:
		_finish()


func _set_phase(p: String) -> void:
	phase = p
	phase_t = -1


func _finish() -> void:
	done = true
	phase = "done"


func _on_press(ax: int, ay: int) -> void:
	match phase:
		"ready":
			aim = ax
			club = ay
			meter = 0
			tokens.append([ax, ay, NONE, NONE])
			_set_phase("back")
		"back":
			power = maxi(meter, 60)
			tokens[-1][2] = phase_t
			_set_phase("down")
		"down":
			miss = meter
			tokens[-1][3] = phase_t
			_launch()


## The stroke: direction from the aim, speed and loft from the club, the curve from the miss.
func _launch() -> void:
	strokes += 1
	lie = ball
	var angle := aim * AIM_DEG * 10 / AIM
	var speed := club_speed(club, power)
	var loft := int(CLUBS[club][2]) * 10
	var h := speed * icos(loft) / 1000
	vel = Vector3i(h * MidwaySim.isin(angle) / 1000, speed * MidwaySim.isin(loft) / 1000, h * icos(angle) / 1000)
	_lat = Vector2i(icos(angle), -MidwaySim.isin(angle))
	_curve = miss * CURVE / 100
	air = loft > 0
	touched = not air
	assist = false
	roll_t = 0
	worm_cool = 0
	_in_rough = in_rough(ball.x, ball.z)
	_set_phase("fly")


func _score(base: int, good: bool, text: String, bonus: bool = false, near: bool = false) -> void:
	var fr := 2 if frenzy_now() else 1
	if good:
		streak += 1
		best_streak = maxi(best_streak, streak)
	else:
		streak = 0
	var m := (mini(streak, CAP) if good else 1) * fr
	var pts := base * m
	score = maxi(0, score + pts)
	last_points = pts
	last_mult = m
	last_good = good
	last_bonus = bonus
	last_near = near
	last_text = text
	if base != 0:
		last_text = "%s +%d" % [text, pts]
		if m > 1:
			last_text += " ×%d" % m
	last_tick = tick


func _result(base: int, good: bool, text: String, bonus: bool = false, near: bool = false) -> void:
	_score(base, good, text, bonus, near)
	_set_phase("show")


func _advance() -> void:
	match phase:
		"ready":
			if phase_t >= READY_LIMIT:
				tokens.append([SLOW, 0, NONE, NONE])
				_result(0, false, "too slow")
		"back":
			meter = mini(1000, phase_t * 1000 / BACK_T)
			if phase_t >= BACK_T:
				power = 1000  # an overswing: full power, the sweep starts
				_set_phase("down")
		"down":
			meter = power - phase_t * 1000 / DOWN_T
			if meter <= -MISS_MAX:
				miss = -MISS_MAX
				_launch()
		"fly":
			_fly()
		"show":
			if phase_t >= SHOW_T:
				hole += 1
				if hole >= HOLES:
					_finish()
				else:
					_new_hole()


func _fly() -> void:
	var st := {"x": ball.x, "y": ball.y, "z": ball.z, "vx": vel.x, "vy": vel.y, "vz": vel.z, "air": air, "touched": touched,
		"cool": worm_cool, "assist": assist, "latx": _lat.x, "latz": _lat.y, "curve": _curve}
	var ev := step_ball(st, layout, roll_t)
	ball = Vector3i(int(st["x"]), int(st["y"]), int(st["z"]))
	vel = Vector3i(int(st["vx"]), int(st["vy"]), int(st["vz"]))
	air = bool(st["air"])
	touched = bool(st["touched"])
	worm_cool = int(st["cool"])
	assist = bool(st["assist"])
	roll_t += 1
	last_event = ev
	if not air and not _in_rough and in_rough(ball.x, ball.z):
		_in_rough = true
		note = "ASTEROID FIELD"
		note_tick = tick
	match ev:
		"holed":
			holed = true
			var diff := strokes - par
			var base := 0
			var text := ""
			var good := diff <= 0
			if strokes == 1:
				base = int(PTS["ace"])
				text = "ACE! SUPERNOVA"
			elif diff <= -3:
				base = int(PTS["albatross"])
				text = "ALBATROSS"
			elif diff == -2:
				base = int(PTS["eagle"])
				text = "EAGLE"
			elif diff == -1:
				base = int(PTS["birdie"])
				text = "BIRDIE"
			elif diff == 0:
				base = int(PTS["par"])
				text = "PAR"
			elif diff == 1:
				base = int(PTS["bogey"])
				text = "BOGEY"
			elif diff == 2:
				base = int(PTS["double"])
				text = "DOUBLE BOGEY"
			else:
				text = "TRIPLE BOGEY"
			if assist and base > 0:
				base += int(PTS["assist"])
				text += " · SLINGSHOT"
			_result(base, good, text, strokes == 1 or diff <= -2)
		"void":
			_drop("LOST TO THE VOID · drop, +1")
		"pool":
			_drop("DUST POOL · drop, +1")
		"warp":
			note = "WORMHOLE!"
			note_tick = tick
		"stop":
			_after_stroke()
		_:
			if roll_t >= ROLL_MAX:
				vel = Vector3i()
				air = false
				ball.y = 0
				last_event = "stop"
				_after_stroke()


func _drop(why: String) -> void:
	ball = lie
	vel = Vector3i()
	air = false
	strokes += 1
	note = why
	note_tick = tick
	_after_stroke()


func _after_stroke() -> void:
	if strokes >= pick_up_at():
		var c := cup_at(roll_t)
		var near := dist2(ball.x, ball.z, c.x, c.y) <= 2 * M
		_result(0, false, "SO CLOSE!" if near else "PICKED UP", false, near)
		return
	meter = 0
	club = suggest(to_pin_m() * M, on_green())
	_set_phase("ready")


# --- The physics (static: the aim preview runs the same code) -------------------------------------------------

## One tick of the ball. st = {x, y, z, vx, vy, vz, air, touched, cool, assist, latx, latz, curve} (ints,
## changed in place), lay the hole, t the tick. Returns "" | "bounce" | "warp" | "holed" | "void" | "pool" | "stop".
static func step_ball(st: Dictionary, lay: Dictionary, t: int) -> String:
	var x := int(st["x"])
	var y := int(st["y"])
	var z := int(st["z"])
	var vx := int(st["vx"])
	var vy := int(st["vy"])
	var vz := int(st["vz"])
	var in_air := bool(st["air"])
	var ev := ""
	# Planets: pull across the ground (1/d²); solid to a rolling ball
	for p in lay["planets"]:
		var dx := int(p[0]) - x
		var dz := int(p[1]) - z
		var d2 := dx * dx + dz * dz
		var d := MidwaySim.isqrt(d2)
		var r := int(p[2])
		if d <= r and not in_air:
			d = maxi(d, 1)
			var dot := (vx * dx + vz * dz) / d
			if dot > 0:
				vx = (vx - 2 * dot * dx / d) * 6 / 10
				vz = (vz - 2 * dot * dz / d) * 6 / 10
			x = int(p[0]) - dx * (r + 200) / d
			z = int(p[1]) - dz * (r + 200) / d
			ev = "bounce"
		elif d > r:
			var a := G_PLANET * int(p[3]) / maxi(d2, 1)
			if a > 0:
				vx += a * dx / d
				vz += a * dz / d
			if d < r + HALO and y < 2 * M:
				st["assist"] = true
	if in_air:
		vy -= GRAV
		var c := int(st["curve"])
		if c != 0:
			vx += c * int(st["latx"]) / 1000
			vz += c * int(st["latz"]) / 1000
	else:
		var f: int = FRICTION["green"] if _on_green_s(x, z, lay) else (FRICTION["rough"] if _in_circles(x, z, lay["rough"]) else FRICTION["fairway"])
		vx -= signi(vx) * maxi(1, absi(vx) * f / 1000)
		vz -= signi(vz) * maxi(1, absi(vz) * f / 1000)
	x += vx
	y += vy
	z += vz
	# Landing: off the hologram or in a pool is a drop; else bounce or roll
	if in_air and y <= 0:
		y = 0
		if absi(x) > HALF_W or z < -BEHIND or z > int(lay["length"]) + GREEN_R + BEHIND:
			_write(st, x, y, z, 0, 0, 0, false)
			return "void"
		if _in_circles(x, z, lay["pools"]):
			_write(st, x, y, z, 0, 0, 0, false)
			return "pool"
		st["touched"] = true
		var srf := "green" if _on_green_s(x, z, lay) else ("rough" if _in_circles(x, z, lay["rough"]) else "fairway")
		var keep: int = BOUNCE[srf]
		vy = -vy * keep / 100
		vx = vx * BOUNCE_KEEP / 100
		vz = vz * BOUNCE_KEEP / 100
		ev = "bounce"
		if vy < ROLL_AT:
			vy = 0
			in_air = false
	elif not in_air:
		y = 0
		if absi(x) > HALF_W or z < -BEHIND or z > int(lay["length"]) + GREEN_R + BEHIND:
			_write(st, x, y, z, 0, 0, 0, false)
			return "void"
		if _in_circles(x, z, lay["pools"]):
			_write(st, x, y, z, 0, 0, 0, false)
			return "pool"
	_write(st, x, y, z, vx, vy, vz, in_air)
	# The wormhole: a low ball within reach goes through, its speed kept
	var worm: Array = lay["worm"]
	if int(st["cool"]) > 0:
		st["cool"] = int(st["cool"]) - 1
	elif worm.size() == 2 and y < WORM_H:
		for i in 2:
			var w: Vector2i = worm[i]
			if dist2(x, z, w.x, w.y) < WORM_R:
				var o: Vector2i = worm[1 - i]
				var sp := maxi(1, MidwaySim.isqrt(vx * vx + vz * vz))
				st["x"] = o.x + vx * (WORM_R + 20000) / sp
				st["z"] = o.y + vz * (WORM_R + 20000) / sp
				st["cool"] = WORM_COOL
				return "warp"
	# The black hole takes a ball on the ground at any speed
	if not in_air:
		var cc: Vector2i = lay["cup"]
		var cx := cc.x + MidwaySim.isin(int(lay["cup_ph"]) + t * 12) * int(lay["cup_amp"]) / 1000
		if dist2(x, z, cx, cc.y) < CUP_R:
			return "holed"
		if MidwaySim.isqrt(vx * vx + vz * vz) < STOP_V:
			st["vx"] = 0
			st["vz"] = 0
			return "stop"
	return ev


static func _write(st: Dictionary, x: int, y: int, z: int, vx: int, vy: int, vz: int, in_air: bool) -> void:
	st["x"] = x
	st["y"] = y
	st["z"] = z
	st["vx"] = vx
	st["vy"] = vy
	st["vz"] = vz
	st["air"] = in_air


static func _on_green_s(x: int, z: int, lay: Dictionary) -> bool:
	var g: Vector2i = lay["green"]
	return dist2(x, z, g.x, g.y) <= GREEN_R


static func _in_circles(x: int, z: int, circles: Array) -> bool:
	for q in circles:
		if dist2(x, z, int(q[0]), int(q[1])) <= int(q[2]):
			return true
	return false


## The path a stroke would take from the ball now (club, aim, power, a straight strike): points
## [x, y, z, event] every `every` ticks for up to `n` ticks, to the hole, a drop or rest. Honest: the
## same code as the stroke. The stage draws the full-power carry while aiming.
func trace(p_club: int, ax: int, p_power: int, n: int = 900, every: int = 6, p_miss: int = 0) -> Array:
	var angle := ax * AIM_DEG * 10 / AIM
	var speed := club_speed(p_club, p_power)
	var loft := int(CLUBS[clampi(p_club, 0, CLUBS.size() - 1)][2]) * 10
	var h := speed * icos(loft) / 1000
	var st := {"x": ball.x, "y": ball.y, "z": ball.z, "vx": h * MidwaySim.isin(angle) / 1000, "vy": speed * MidwaySim.isin(loft) / 1000,
		"vz": h * icos(angle) / 1000, "air": loft > 0, "touched": loft == 0, "cool": 0, "assist": false,
		"latx": icos(angle), "latz": -MidwaySim.isin(angle), "curve": p_miss * CURVE / 100}
	var out: Array = []
	for i in n:
		var ev := step_ball(st, layout, i)
		if i % every == 0 or ev != "":
			out.append([int(st["x"]), int(st["y"]), int(st["z"]), ev])
		if ev in ["holed", "void", "pool", "stop"]:
			break
	return out


## A skilled player for previews and probes (never a paid round): the honest club for the distance, a
## power that lands near the pin (a grid of traces), the aim at the cup, and the three presses on time.
static func auto(s: GolfSim) -> Variant:
	if not s.accepts():
		return null
	match s.phase:
		"ready":
			if s.phase_t < 6:
				return null
			var key := "%d:%d" % [s.hole, s.strokes]
			if not s._auto_plan.has(key):
				s._auto_plan[key] = s._plan_stroke()
			var plan: Array = s._auto_plan[key]
			return [int(plan[0]), int(plan[1])]
		"back":
			var plan2: Array = s._auto_plan.get("%d:%d" % [s.hole, s.strokes], [0, 0, 1000])
			return [0, 0] if s.meter >= int(plan2[2]) - 11 else null
		"down":
			return [0, 0] if s.meter <= 14 else null
	return null


## [ax, club, power]: the suggested club, and over a grid of aims about the cup and powers, the
## straight stroke that holes, else the one that rests nearest the cup (pure; the honest dots' maths).
func _plan_stroke() -> Array:
	var c := cup_at(0)
	var dx := c.x - ball.x
	var dz := c.y - ball.z
	var deci := int(round(rad_to_deg(atan2(float(dx), float(dz))) * 10.0))
	var ax0 := clampi(deci * AIM / (AIM_DEG * 10), -AIM, AIM)
	var d := dist2(ball.x, ball.z, c.x, c.y)
	var cl := suggest(d, on_green())
	var best := [ax0, cl, 1000]
	var best_d := 1 << 60
	var powers: Array = range(60, 1001, 40) if cl == PUTTER else range(300, 1001, 100)
	for off in [0, -30, 30, -60, 60, -100, 100]:
		var ax := clampi(ax0 + off, -AIM, AIM)
		for pw in powers:
			var path := trace(cl, ax, pw, ROLL_MAX, 30)
			if path.is_empty():
				continue
			var last: Array = path[-1]
			var ev := String(last[3])
			if ev == "holed":
				return [ax, cl, pw]
			if ev in ["void", "pool"]:
				continue
			var dd := dist2(int(last[0]), int(last[2]), c.x, c.y)
			if dd < best_d:
				best_d = dd
				best = [ax, cl, pw]
	return best


# --- The log: one 5-character token a stroke, base 62 ---------------------------------------------------------
## A room line holds 280 characters, so a stroke is one short token: ax + AIM (2 chars), the club (1),
## d2 (1: ticks into the backswing at the power press; Z = the overswing launched it), d3 (1: ticks into
## the sweep at the strike; Z = the sweep ran out). When the backswing began does not change the stroke
## (the cup drifts on the stroke's own clock), so it is not kept: a replay starts each swing at once. A
## hole lost to the clock is the token "ZZ0ZZ" (SLOW). A replay drives the sim by those phase ticks.

const B62 := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"


static func _b62(n: int, width: int) -> String:
	var out := ""
	for i in width:
		out = B62[n % 62] + out
		n /= 62
	return out


static func _from62(t: String) -> int:
	var n := 0
	for ch in t:
		var d := B62.find(ch)
		if d < 0:
			return -1
		n = n * 62 + d
	return n


static func encode_log(log: Array) -> String:
	var out := ""
	for t in log:
		var ax := int(t[0])
		out += _b62(SLOW if ax == SLOW else clampi(ax + AIM, 0, 3843), 2) + _b62(clampi(int(t[1]), 0, 61), 1) \
			+ _b62(clampi(int(t[2]), 0, 61), 1) + _b62(clampi(int(t[3]), 0, 61), 1)
	return out


static func decode_log(text: String) -> Dictionary:
	var out: Array = []
	if text == "":
		return {"ok": true, "log": out}
	if text.length() % 5 != 0:
		return {"ok": false, "log": []}
	for i in range(0, text.length(), 5):
		var a := _from62(text.substr(i, 2))
		var cl := _from62(text.substr(i + 2, 1))
		var d2 := _from62(text.substr(i + 3, 1))
		var d3 := _from62(text.substr(i + 4, 1))
		if a < 0 or cl < 0 or cl >= CLUBS.size() or d2 < 0 or d3 < 0:
			return {"ok": false, "log": []}
		if a != SLOW and a > 2 * AIM:
			return {"ok": false, "log": []}
		out.append([SLOW if a == SLOW else a - AIM, cl, d2, d3])
	return {"ok": true, "log": out}


## Replays a token log from the seed: the score, or -1 when the log isn't one the game could have taken
## (a press at a tick the phase never reached, tokens left over, never finished).
static func replay(p_seed: int, log: Array, p_lane: int = 0) -> int:
	var s := GolfSim.new(p_seed, p_lane)
	var i := 0
	var started := false   # this token's first press was applied
	var mark := Vector2i(-1, -1)  # (hole, strokes) when it was: the stroke is taken once the sim launches it
	while not s.done and s.tick < MAX_TICKS:
		# A launch moves the stroke count. (Watching for the flight instead missed a putt so soft that it launched,
		# stopped and was ready again within one tick: those rounds failed to replay. Fixed with WP 16.4.)
		if started and Vector2i(s.hole, s.strokes) != mark:
			started = false
			i += 1
		if i < log.size():
			var t: Array = log[i]
			if int(t[0]) == SLOW:
				if s.phase == "show" and s.last_text == "too slow":
					i += 1
				elif s.phase != "ready":
					return -1
			else:
				match s.phase:
					"ready":
						if started:
							return -1  # the stroke never launched
						if not s.press(int(t[0]), int(t[1])):
							return -1
						started = true
						mark = Vector2i(s.hole, s.strokes)
					"back":
						if not started:
							return -1
						if int(t[2]) != NONE:
							if s.phase_t == int(t[2]):
								s.press(0, 0)
							elif s.phase_t > int(t[2]):
								return -1
					"down":
						if int(t[3]) != NONE:
							if s.phase_t == int(t[3]):
								s.press(0, 0)
							elif s.phase_t > int(t[3]):
								return -1
		s.step()
	if i < log.size() or not s.done or s.tokens != log:
		return -1  # the round the log describes is not the round the sim played (a press that never came, a hole lost to the clock)
	return s.score
