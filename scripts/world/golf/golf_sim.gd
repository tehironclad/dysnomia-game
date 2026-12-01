class_name GolfSim
extends RefCounted
## GALACTIC GOLF (2026-12-01; LEARNINGS §36): six holes on the roof of the skyline landmark, as a pure,
## deterministic, integer simulation in the fair's mould (MidwaySim): fixed ticks (HZ), an xorshift32
## seeded by the ticket, the only input a log of putts [tick, ax, 0], so
##   replay(seed, log) == the score the player saw, on any machine
## and a posted room line can be checked by everyone (FairBoard, game "golf").
##
## THE RULES (made up here, honest in the sim):
##   1. One tee. On the moon the course moves, not the golfer: every hole the roof re-dresses itself
##      (the black hole, the planets, the asteroids and the wormhole come from the ticket).
##   2. The cup is a BLACK HOLE. It takes the ball at any speed. On the last hole it drifts.
##   3. Planets PULL (gravity, 1/d²) and are solid: brush one and you bounce off, slower. A close pass
##      without touching is a SLINGSHOT: +50 if that putt holes.
##   4. Asteroids bounce you. Hard.
##   5. From hole 3 a WORMHOLE pair: in one end, out the other, your speed kept. Not always a kindness.
##   6. The far edge is the roof's edge. Over it the ball is LOST TO THE VOID: the Void gives it back
##      to the tee, and the putt counts. The side rails and the rail behind the tee bounce.
##   7. Three putts a hole: in one = ACE (300, a SUPERNOVA), two = ORBITAL BIRDIE (150), three =
##      PAR-SEC (60). Out of putts = 0 (LOST IN SPACE; "SO CLOSE!" if it rests near the hole).
##   8. Holes in a row multiply (×2, ×3); hole 6 is THE FINAL FRONTIER (×2).
##   9. CADDIE-9000's tips come from the ticket and are not to be trusted.
## Units: mu = 0.1 mm on the lane (x across, z along, −z away from the tee). Ticks at HZ.

const VERSION := 1
const HZ := 60
const AIM := 640              ## ax in [-AIM, AIM] → ±AIM_DEG degrees off straight
const AIM_DEG := 60
const HOLES := 6
const STROKES := 3
const READY_LIMIT := 900      ## 15 s to putt, then the hole is lost ("too slow")
const MAX_TICKS := 14000
const SHOW_T := 40
const CAP := 3                ## the streak multiplier's cap
const CODE := 11              ## the ticket item (TicketCode.GOLF)
const PAR := 2400             ## the grand prize's score

# The lane (mu)
const HALF_W := 15000         ## ±1.5 m
const TEE_Z := 20000          ## the tee, 2 m toward the player
const NEAR_Z := 23000         ## the rail behind the tee
const FAR_Z := -25000         ## past it: off the roof
const BALL_R := 250
const CUP_R := 800
const G := 100000000          ## mu³/tick² per unit of mass: a mass-1 planet pulls 1 mu/tick² at 1 m, 6 at 0.4 m
const FRICTION := 13          ## per mille of speed lost a tick (at least 1 mu/tick): full power runs ~6 m
const STOP_V := 18
const ROLL_MAX := 480         ## 8 s a putt at most: the ball settles where it is
const V_MIN := 60
const V_MAX := 760
const HALO := 1800            ## a pass this close to a planet's skin without touching: a slingshot
const WORM_R := 1200
const WORM_COOL := 30
const METER_PERIOD := 76      ## ticks; shorter every hole
const NEAR_CUP := 3000        ## "SO CLOSE!"
const PTS := {"ace": 300, "birdie": 150, "par": 60, "assist": 50}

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
	"Keep your head down. The view is 300 m straight down.",
]

var seed_v := 0
var tick := 0
var score := 0
var hole := 0                 ## holes finished
var strokes := 0              ## putts used this hole
var phase := "ready"          ## ready | roll | show | done
var phase_t := 0
var done := false
var events: Array = []        ## [[tick, ax, 0], …]
var meter := 0                ## 0..1000 while ready
var power := 0
var ball := Vector2i(0, TEE_Z)
var vel := Vector2i()
var roll_t := 0
var assist := false           ## this putt passed through a planet's halo
var worm_cool := 0
var holed := false            ## the last result holed out
var layout := {}              ## {cup, cup_amp, cup_ph, planets: [[x, z, r, m]…], rocks: [[x, z, r]…], worm: [a, b] | []}
var last_points := 0
var last_text := ""
var last_tick := -1
var last_mult := 1
var last_good := false
var last_bonus := false
var last_near := false
var streak := 0
var best_streak := 0
var note := ""                ## a mid-putt moment for the stage ("WORMHOLE!", "OFF THE ROOF…")
var note_tick := -1
var last_event := ""          ## the physics event of the last tick ("bounce", "rail", "warp", …)

var _rng := 1
var _queued: Array = []


func _init(p_seed: int = 1) -> void:
	seed_v = p_seed & 0x7fffffff
	_rng = (seed_v ^ 0x9e3779b9 ^ (CODE * 0x45d9f3b)) & 0xffffffff
	if _rng == 0:
		_rng = 0x1234567
	for i in 4:
		_rand()
	_new_hole()


# --- Static facts -----------------------------------------------------------------------------

## The highest score the rules allow: an ace with a slingshot on every hole, at full streak and frenzy.
static func max_score() -> int:
	var total := 0
	for i in HOLES:
		total += (int(PTS["ace"]) + int(PTS["assist"])) * mini(i + 1, CAP) * (2 if i == HOLES - 1 else 1)
	return total


## The prize for a score (bragging rights; "" for 0).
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


## CADDIE-9000's tip for a hole (from the seed; a joke, never advice).
static func tip(p_seed: int, p_hole: int) -> String:
	var x := (p_seed ^ (p_hole * 7919 + 13)) & 0x7fffffff
	x = (x * 1103515245 + 12345) & 0x7fffffff
	return TIPS[x % TIPS.size()]


## The multiplier the next hole-out would score at.
func next_mult() -> int:
	return mini(streak + 1, CAP) * (2 if frenzy_now() else 1)


func frenzy_now() -> bool:
	return hole == HOLES - 1 and not done


func putts_left() -> int:
	return STROKES - strokes


# --- Integer helpers ---------------------------------------------------------------------------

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


static func dist(a: Vector2i, b: Vector2i) -> int:
	var dx := a.x - b.x
	var dz := a.y - b.y
	return MidwaySim.isqrt(dx * dx + dz * dz)


# --- The hole ------------------------------------------------------------------------------------

func _clear(p: Vector2i, r: int, lay: Dictionary, gap: int) -> bool:
	if dist(p, Vector2i(0, TEE_Z)) < r + 3000:
		return false
	if dist(p, lay["cup"]) < r + CUP_R + 2500:
		return false
	for q in lay["planets"]:
		if dist(p, Vector2i(q[0], q[1])) < r + int(q[2]) + gap:
			return false
	for q in lay["rocks"]:
		if dist(p, Vector2i(q[0], q[1])) < r + int(q[2]) + gap:
			return false
	for w in lay["worm"]:
		if dist(p, w) < r + WORM_R + gap:
			return false
	return true


func _new_hole() -> void:
	var lay := {"cup": Vector2i(_range(-9000, 9000), _range(-21000, -7000)), "cup_amp": 6000 if hole == HOLES - 1 else 0,
		"cup_ph": _range(0, 3599), "planets": [], "rocks": [], "worm": []}
	var n_planets := 1 + hole / 2
	for i in n_planets:
		for attempt in 24:
			var r := _range(1200, 2600)
			var p := Vector2i(_range(-10000, 10000), _range(-16000, 8000))
			if _clear(p, r, lay, 1500):
				lay["planets"].append([p.x, p.y, r, _range(1, 3)])
				break
	var n_rocks := (1 + hole % 2) if hole >= 1 else 0
	for i in n_rocks:
		for attempt in 24:
			var r := _range(600, 1000)
			var p := Vector2i(_range(-12000, 12000), _range(-18000, 10000))
			if _clear(p, r, lay, 1200):
				lay["rocks"].append([p.x, p.y, r])
				break
	if hole >= 2:
		for attempt in 24:
			var a := Vector2i(_range(-11000, 11000), _range(-4000, 12000))
			if _clear(a, WORM_R, lay, 1200):
				lay["worm"].append(a)
				break
		if not lay["worm"].is_empty():
			var ok := false
			for attempt in 24:
				var b := Vector2i(_range(-11000, 11000), _range(-20000, -8000))
				if _clear(b, WORM_R, lay, 1200):
					lay["worm"].append(b)
					ok = true
					break
			if not ok:
				lay["worm"] = []
	layout = lay
	ball = Vector2i(0, TEE_Z)
	vel = Vector2i()
	strokes = 0
	holed = false
	assist = false
	worm_cool = 0
	meter = 0
	_set_phase("ready")


## The cup's centre at tick t (it drifts on the last hole).
func cup_at(t: int) -> Vector2i:
	var c: Vector2i = layout["cup"]
	return Vector2i(c.x + MidwaySim.isin(int(layout["cup_ph"]) + t * 20) * int(layout["cup_amp"]) / 1000, c.y)


# --- Input ------------------------------------------------------------------------------------------

func accepts() -> bool:
	return not done and _queued.is_empty() and phase == "ready"


func press(ax: int = 0, _ay: int = 0) -> bool:
	if not accepts():
		return false
	_queued = [clampi(ax, -AIM, AIM), 0]
	return true


func step() -> void:
	if done:
		return
	last_event = ""
	if not _queued.is_empty():
		var q: Array = _queued
		_queued = []
		events.append([tick, q[0], 0])
		_on_press(int(q[0]))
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


## The putt: direction from the aim (±AIM_DEG°), speed from the meter.
static func launch(ax: int, p_power: int) -> Vector2i:
	var angle := ax * AIM_DEG * 10 / AIM
	var speed := V_MIN + p_power * (V_MAX - V_MIN) / 1000
	return Vector2i(speed * MidwaySim.isin(angle) / 1000, -speed * icos(angle) / 1000)


func _on_press(ax: int) -> void:
	power = meter
	vel = launch(ax, power)
	strokes += 1
	assist = false
	roll_t = 0
	_set_phase("roll")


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
			meter = MidwaySim.tri(phase_t, maxi(40, METER_PERIOD - 5 * hole))
			if phase_t >= READY_LIMIT:
				_result(0, false, "too slow")
		"roll":
			_roll()
		"show":
			if phase_t >= SHOW_T:
				hole += 1
				if hole >= HOLES:
					_finish()
				else:
					_new_hole()


func _roll() -> void:
	var st := {"x": ball.x, "z": ball.y, "vx": vel.x, "vz": vel.y, "cool": worm_cool, "assist": assist}
	var ev := step_ball(st, layout, tick)
	ball = Vector2i(int(st["x"]), int(st["z"]))
	vel = Vector2i(int(st["vx"]), int(st["vz"]))
	worm_cool = int(st["cool"])
	assist = bool(st["assist"])
	roll_t += 1
	last_event = ev
	match ev:
		"holed":
			holed = true
			var base: int
			var text: String
			match strokes:
				1:
					base = int(PTS["ace"])
					text = "ACE! SUPERNOVA"
				2:
					base = int(PTS["birdie"])
					text = "ORBITAL BIRDIE"
				_:
					base = int(PTS["par"])
					text = "PAR-SEC"
			if assist:
				base += int(PTS["assist"])
				text += " · SLINGSHOT"
			_result(base, true, text, strokes == 1)
		"void":
			ball = Vector2i(0, TEE_Z)
			vel = Vector2i()
			note = "OFF THE ROOF · the Void gives it back"
			note_tick = tick
			_after_putt(true)
		"warp":
			note = "WORMHOLE!"
			note_tick = tick
		"stop":
			_after_putt(false)
		_:
			if roll_t >= ROLL_MAX:
				vel = Vector2i()
				last_event = "stop"
				_after_putt(false)


func _after_putt(lost: bool) -> void:
	if strokes >= STROKES:
		var near := not lost and dist(ball, cup_at(tick)) <= NEAR_CUP
		_result(0, false, "SO CLOSE!" if near else ("LOST IN SPACE" if lost else "OUT OF PUTTS"), false, near)
		return
	meter = 0
	_set_phase("ready")


# --- The physics (static: the aim preview runs the same code) --------------------------------------

## One tick of the ball: st = {x, z, vx, vz, cool, assist} (ints, changed in place), lay the hole, t
## the tick (the cup drifts). Returns "" | "bounce" | "rail" | "warp" | "holed" | "void" | "stop".
static func step_ball(st: Dictionary, lay: Dictionary, t: int) -> String:
	var x := int(st["x"])
	var z := int(st["z"])
	var vx := int(st["vx"])
	var vz := int(st["vz"])
	var ev := ""
	var ax := 0
	var az := 0
	for p in lay["planets"]:
		var dx := int(p[0]) - x
		var dz := int(p[1]) - z
		var d2 := dx * dx + dz * dz
		var d := MidwaySim.isqrt(d2)
		var r := int(p[2]) + BALL_R
		if d <= r:
			# Solid: push out along the normal, reflect if moving in, lose speed
			d = maxi(d, 1)
			var dot := (vx * dx + vz * dz) / d
			if dot > 0:
				vx = (vx - 2 * dot * dx / d) * 6 / 10
				vz = (vz - 2 * dot * dz / d) * 6 / 10
			x = int(p[0]) - dx * (r + 20) / d
			z = int(p[1]) - dz * (r + 20) / d
			ev = "bounce"
		else:
			# a = G·m / d² toward the planet, split by direction in one division (less truncation)
			var gm := G * int(p[3])
			ax += gm * dx / (maxi(d2, 1) * d)
			az += gm * dz / (maxi(d2, 1) * d)
			if d < r + HALO:
				st["assist"] = true
	for q in lay["rocks"]:
		var dx2 := int(q[0]) - x
		var dz2 := int(q[1]) - z
		var d3 := MidwaySim.isqrt(dx2 * dx2 + dz2 * dz2)
		var r2 := int(q[2]) + BALL_R
		if d3 <= r2:
			d3 = maxi(d3, 1)
			var dot2 := (vx * dx2 + vz * dz2) / d3
			if dot2 > 0:
				vx = (vx - 2 * dot2 * dx2 / d3) * 9 / 10
				vz = (vz - 2 * dot2 * dz2 / d3) * 9 / 10
			x = int(q[0]) - dx2 * (r2 + 20) / d3
			z = int(q[1]) - dz2 * (r2 + 20) / d3
			ev = "bounce"
	vx += ax
	vz += az
	vx -= signi(vx) * maxi(1, absi(vx) * FRICTION / 1000)
	vz -= signi(vz) * maxi(1, absi(vz) * FRICTION / 1000)
	x += vx
	z += vz
	if x < -HALF_W + BALL_R:
		x = -HALF_W + BALL_R
		vx = -vx * 7 / 10
		ev = "rail"
	elif x > HALF_W - BALL_R:
		x = HALF_W - BALL_R
		vx = -vx * 7 / 10
		ev = "rail"
	if z > NEAR_Z - BALL_R:
		z = NEAR_Z - BALL_R
		vz = -vz * 7 / 10
		ev = "rail"
	st["x"] = x
	st["z"] = z
	st["vx"] = vx
	st["vz"] = vz
	if z < FAR_Z:
		return "void"
	var worm: Array = lay["worm"]
	if int(st["cool"]) > 0:
		st["cool"] = int(st["cool"]) - 1
	elif worm.size() == 2:
		for i in 2:
			var w: Vector2i = worm[i]
			if dist(Vector2i(x, z), w) < WORM_R:
				var o: Vector2i = worm[1 - i]
				var sp := maxi(1, MidwaySim.isqrt(vx * vx + vz * vz))
				st["x"] = o.x + vx * (WORM_R + BALL_R + 50) / sp
				st["z"] = o.y + vz * (WORM_R + BALL_R + 50) / sp
				st["cool"] = WORM_COOL
				return "warp"
	var c: Vector2i = lay["cup"]
	var cx := c.x + MidwaySim.isin(int(lay["cup_ph"]) + t * 20) * int(lay["cup_amp"]) / 1000
	if dist(Vector2i(x, z), Vector2i(cx, c.y)) < CUP_R:
		return "holed"
	if MidwaySim.isqrt(vx * vx + vz * vz) < STOP_V:
		st["vx"] = 0
		st["vz"] = 0
		return "stop"
	return ev


## The path a putt would take from the ball now with aim `ax` and meter `p_power` (0..1000): points
## (mu) every `every` ticks for up to `n` ticks, stopping at the hole, the edge or rest. The stage draws
## it while aiming: gravity shown, not guessed. (The real putt is the same code at the press's tick.)
func trace(ax: int, p_power: int, n: int = 300, every: int = 6) -> Array:
	var v := launch(ax, p_power)
	var st := {"x": ball.x, "z": ball.y, "vx": v.x, "vz": v.y, "cool": 0, "assist": false}
	var out: Array = []
	for i in n:
		var ev := step_ball(st, layout, tick + i)
		if i % every == 0 or ev in ["holed", "void", "stop", "warp"]:
			out.append([int(st["x"]), int(st["z"]), ev])
		if ev in ["holed", "void", "stop"]:
			break
	return out


## A skilled putter for previews and probes (never a paid round): once a putt, it reads the lane the
## way a sharp player does (the honest dots: `trace` over a grid of aims and powers) and takes the
## putt that holes, else the one that rests nearest the cup; then it waits for the meter.
var _auto_plan := {}


static func auto(s: GolfSim) -> Variant:
	if not s.accepts() or s.phase_t < 4:
		return null
	var key := "%d:%d" % [s.hole, s.strokes]
	if not s._auto_plan.has(key):
		s._auto_plan[key] = s._plan_putt()
	var plan: Array = s._auto_plan[key]
	var want_power := int(plan[1])
	if absi(s.meter - want_power) > 28 and s.phase_t < READY_LIMIT - 60:
		return null
	return [int(plan[0]), 0]


## [ax, power]: the grid search over the preview (pure).
func _plan_putt() -> Array:
	var best := [0, 500]
	var best_d := 1 << 40
	var holed_any := false
	for pw in range(100, 1001, 100):
		for ax in range(-AIM, AIM + 1, 80):
			var path := trace(ax, pw, 300, 8)
			if path.is_empty():
				continue
			var last: Array = path[-1]
			var ev := String(last[2])
			if ev == "holed":
				# Prefer the softest holing putt (the gentlest reading of the meter)
				var d := pw
				if not holed_any or d < best_d:
					holed_any = true
					best_d = d
					best = [ax, pw]
			elif not holed_any and ev != "void":
				var c := cup_at(tick + path.size() * 8)
				var d2 := dist(Vector2i(int(last[0]), int(last[1])), c)
				if d2 < best_d:
					best_d = d2
					best = [ax, pw]
	return best


# --- The log (one axis: tick delta in base 36, then ax + AIM as two base-36 digits) -----------------

static func encode_log(log: Array) -> String:
	var parts := PackedStringArray()
	var prev := 0
	for e in log:
		var s := MidwaySim._b36(int(e[0]) - prev) + MidwaySim._b36(int(e[1]) + AIM).lpad(2, "0")
		prev = int(e[0])
		parts.append(s)
	return ".".join(parts)


static func decode_log(text: String) -> Dictionary:
	var out: Array = []
	if text == "":
		return {"ok": true, "log": out}
	var prev := 0
	for part in text.split("."):
		if part.length() <= 2 or part.length() > 6:
			return {"ok": false, "log": []}
		var dt := MidwaySim._from36(part.left(part.length() - 2))
		var v := MidwaySim._from36(part.right(2))
		if dt < 0 or v < 0 or v > 2 * AIM:
			return {"ok": false, "log": []}
		prev += dt
		out.append([prev, v - AIM, 0])
	return {"ok": true, "log": out}


## Replays a log from the seed: the score, or -1 when the log isn't one the game could have taken.
static func replay(p_seed: int, log: Array) -> int:
	var s := GolfSim.new(p_seed)
	var i := 0
	while not s.done and s.tick < MAX_TICKS:
		if i < log.size():
			var e: Array = log[i]
			if int(e[0]) < s.tick:
				return -1
			if int(e[0]) == s.tick:
				if not s.press(int(e[1]), 0):
					return -1
				i += 1
		s.step()
	if i < log.size() or not s.done:
		return -1
	return s.score
