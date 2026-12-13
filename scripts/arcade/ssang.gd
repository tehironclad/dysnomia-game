extends ArcadeGame
## Ssang (WP 12.5, 2026-12-05): the site's /ssang, from her Joseon steam poem in The QFNs Book (vol. I, pp. 5–7): the
## supersonic Turtle darts through the nozzle and the Zorse opens its trap to catch it without spilling a drop. Her
## slots: Turtle 0x1849E3E9, Trap 0x1849E3EB; her keys: D (32) jets, A (30) opens the trap. Ported from the site's page
## (ssang.html) with its physics unchanged, in its own 960 × 440 units, drawn at a third of that.
##
##   The nozzle converges to a throat and diverges again (narrower every level). Steam drags the Turtle toward the
##   local flow speed (narrower → faster); the mist lets it sink. A jet kicks it up and on. A wall is a shock: water
##   lost. Near the Zorse, the open trap draws it in and calms it; it must arrive with the trap open, between the
##   trap's arms, and slower than the cushion takes (her 4,250 Pa against her throat's 4,850). Caught: the water kept
##   scores, and the next level's throat is narrower. The water spent ends the run.
##
## Keys: D (move_right), W or fire jet; hold A (move_left) or S to open the trap. Game stats only: nothing on chain.

const W := 960.0
const H := 440.0
const MG0 := 350000
const THROAT_PA := 4850
const CUSHION_PA := 4250
const SCALE := 1.0 / 3.0
const OY := 50.0  ## the playfield's top on the 320 × 240 screen
const NEXT_S := 1.6  ## a catch: the next level after this long (or a jet)

var level := 1
var total := 0  ## mg kept, every level
var throat := 67.0
var x := 70.0
var y := H / 2.0
var vx := 40.0
var vy := 0.0
var mg := MG0
var shock := 0.0
var msg := ""
var msg_t := 0.0
var caught := false
var caught_t := 0.0
var lt := 0.0  ## seconds into this level
var trap_y := H / 2.0
var jet := 0.0
var trap_open := false
var drops: Array = []  ## {x, y, vx, vy, t}: water lost, for show
var _ai_jet := 0.0
## Over the game server (SsangNetRun) two machines run this same physics step by step: the floats are snapped to a
## grid every step so a last-bit difference between two maths libraries (sin, pow) stays below it and can't grow.
var quantised := false
const GRID := 1.0 / 1024.0


func title() -> String:
	return "Ssang"


func blurb() -> String:
	return "Jet the Turtle through the nozzle; open the Zorse's trap. Spill nothing."


func _reset() -> void:
	total = 0  # (lives stay the base's: the water is this game's life, and the run ends when it is spent)
	_level(1)


func _level(n: int) -> void:
	level = n
	throat = maxf(34.0, 74.0 - n * 7.0)
	x = 70.0
	y = H / 2.0
	vx = 40.0
	vy = 0.0
	mg = MG0
	shock = 0.0
	msg = "D to jet · hold A to open the trap" if n == 1 else "Level %d — the throat narrows" % n
	msg_t = 2.6
	caught = false
	caught_t = 0.0
	lt = 0.0
	trap_y = H / 2.0
	jet = 0.0
	drops = []
	_ai_jet = 0.0


## Her nozzle: the half-width at x (narrowest at 42 %), its wandering midline, and the flow speed (continuity).
func half(px: float) -> float:
	var tt := px / W
	var c := 0.42
	var k := (c - tt) / c if tt < c else (tt - c) / (1.0 - c)
	return throat + (150.0 - throat) * pow(k, 1.35)


func mid(px: float) -> float:
	return H / 2.0 + sin(px / 140.0 + level) * 10.0 * mini(level - 1, 3)


func flow(px: float) -> float:
	return 70.0 * 150.0 / half(px)


func trap_x() -> float:
	return W - 96.0


func mach() -> float:
	return Vector2(vx, vy).length() / 120.0


func _lose(amount: int, why: String) -> void:
	mg = maxi(0, mg - amount)
	shock = 0.6
	msg = why
	msg_t = 1.4
	for i in 10:
		drops.append({"x": x, "y": y, "vx": (rng.randf() - 0.5) * 160.0, "vy": (rng.randf() - 0.8) * 160.0, "t": 0.9})
	if mg <= 0:
		msg = "The water is spent."
		msg_t = 99.0
		end_game()


func _tick(dt: float) -> void:
	lt += dt
	if msg_t > 0.0:
		msg_t -= dt
	if shock > 0.0:
		shock -= dt
	for p in drops:
		p.t -= dt
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.vy += 300.0 * dt
	drops = drops.filter(func(p): return p.t > 0.0)
	var jet_now := (pressed & (IN_RIGHT | IN_UP | IN_FIRE)) != 0
	trap_open = (held & (IN_LEFT | IN_DOWN)) != 0
	if caught:
		caught_t += dt
		if caught_t > NEXT_S or (jet_now and caught_t > 0.5):
			_level(level + 1)
		return
	var tx := trap_x()
	trap_y = mid(tx) + sin(lt * (0.8 + level * 0.15)) * minf(14.0 * level, 60.0)
	if quantised:
		trap_y = snappedf(trap_y, GRID)
	if jet_now:
		vy -= 150.0
		vx += 34.0
		jet = 0.25
	if jet > 0.0:
		jet -= dt
	# Steam drags the Turtle toward the local flow speed; the mist lets it sink.
	vx += (flow(x) - vx) * 0.9 * dt
	vy += 210.0 * dt
	# The open trap draws it in (the throat's suction) and calms it, near the Zorse.
	var near := maxf(0.0, 1.0 - (tx - x) / 260.0)
	if trap_open and near > 0.0:
		vy += (trap_y - y) * 6.0 * near * dt
		vx -= vx * 1.6 * near * dt
		vy -= vy * 2.0 * near * dt
	x += vx * dt
	y += vy * dt
	# The walls: a shock costs water.
	var hw := half(x)
	var m := mid(x)
	var r := 12.0
	if y - r < m - hw:
		y = m - hw + r
		vy = absf(vy) * 0.4
		if shock <= 0.0:
			_lose(12500, "Shock at the wall — water lost")
	if y + r > m + hw:
		y = m + hw - r
		vy = -absf(vy) * 0.4
		if shock <= 0.0:
			_lose(12500, "Shock at the wall — water lost")
	if not playing and not attract_mode:
		return
	# The trap.
	if x >= tx - 14.0:
		var pa := int(round(CUSHION_PA * Vector2(vx, vy).length() / 120.0))
		if not trap_open:
			x = tx - 16.0
			vx = -60.0
			_lose(25000, "The trap was shut — hold A as it arrives")
		elif absf(y - trap_y) > 34.0:
			x = tx - 16.0
			vx = -50.0
			_lose(20000, "Missed the trap's arms")
		elif pa > THROAT_PA:
			x = tx - 16.0
			vx = -90.0
			_lose(40000, "Too fast: %d Pa against the cushion" % pa)
		else:
			caught = true
			x = tx
			y = trap_y
			total += mg
			score = int(total / 1000.0)
			msg = ("ΔM = 0 — not a drop lost!" if mg == MG0 else "Caught, %d mg kept." % mg)
			msg_t = NEXT_S
	if x < 30.0:
		x = 30.0
		vx = absf(vx)
	if quantised:
		_snap()


func _snap() -> void:
	x = snappedf(x, GRID)
	y = snappedf(y, GRID)
	vx = snappedf(vx, GRID)
	vy = snappedf(vy, GRID)


## The demo: keep near the midline with jets, open the trap on the approach.
func _demo_input() -> int:
	var bits := 0
	if x > trap_x() - 230.0:
		bits |= IN_LEFT
	_ai_jet -= DT
	var aim := trap_y if x > trap_x() - 300.0 else mid(x)
	if y > aim + 10.0 and vy > -20.0 and _ai_jet <= 0.0 and vx < 260.0:
		bits |= IN_RIGHT
		_ai_jet = 0.3 + ai_rng.randf() * 0.15
	return bits


# ── drawing (her page's, at a third) ────────────────────────────────────────


func _p(px: float, py: float) -> Vector2:
	return Vector2(px * SCALE, OY + py * SCALE)


func _ellipse(c: Vector2, rx: float, ry: float, rot: float, col: Color, n: int = 14) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)


func _draw_game() -> void:
	var sx := sin(lt * 97.0) * 4.0 * shock / 0.6 * SCALE if shock > 0.0 else 0.0  # (no dice in drawing: replays)
	# Steam.
	for i in 70:
		var px := fmod(i * 137.0 + lt * flow(fmod(i * 137.0, W)) * 0.9, W)
		var py := mid(px) + (float((i * 61) % 200) - 100.0) * half(px) / 110.0
		draw_circle(_p(px, py) + Vector2(sx, 0), (2.0 + i % 3) * SCALE, Color(0.66, 0.9, 1.0, 0.05 + (i % 5) * 0.02))
	# The nozzle's walls.
	var top := PackedVector2Array([_p(0, -OY / SCALE)])
	var bot := PackedVector2Array([_p(0, H + 40.0)])
	var top_line := PackedVector2Array()
	var bot_line := PackedVector2Array()
	var step := 16.0
	var px := 0.0
	while px <= W + 0.1:
		var a := _p(px, mid(px) - half(px)) + Vector2(sx, 0)
		var b := _p(px, mid(px) + half(px)) + Vector2(sx, 0)
		top.append(a)
		bot.append(b)
		top_line.append(a)
		bot_line.append(b)
		px += step
	top.append(_p(W, -OY / SCALE))
	bot.append(_p(W, H + 40.0))
	draw_colored_polygon(top, Color("#1a1a1f"))
	draw_colored_polygon(bot, Color("#1a1a1f"))
	draw_polyline(top_line, Color("#bde6fc"), 1.0, true)
	draw_polyline(bot_line, Color("#bde6fc"), 1.0, true)
	var tx := trap_x()
	# The cushion under the trap, the Zorse, the Turtle, the spilt water.
	draw_rect(Rect2(_p(tx - 20.0, trap_y + 26.0), Vector2(80, 10) * SCALE), Color(0.4, 0.91, 0.98, 0.1))
	_zorse(_p(tx, trap_y) + Vector2(sx, 0), trap_open or caught)
	_turtle(_p(x, y) + Vector2(sx, 0), jet)
	for p in drops:
		draw_circle(_p(p.x, p.y), 2.2 * SCALE + 0.4, Color(0.5, 0.91, 1.0, clampf(p.t, 0.0, 1.0)))
	# The gauges: water and the throat's label.
	draw_rect(Rect2(6, 20, 110, 6), Color("#1a1a1f"))
	draw_rect(Rect2(6, 20, 110.0 * mg / MG0, 6), Color("#67e8f9") if mg == MG0 else Color("#edc44c"))
	text(Vector2(120, 26), "%s mg" % _thousands(mg), 9, INK)
	text(Vector2(232, 26), "LEVEL %d" % level, 9, MUTED)
	var thx := W * 0.42
	text(_p(thx, mid(thx) - half(thx) - 10.0) - Vector2(30, 0), "throat · 4,850 Pa", 7, Color("#bb97d8"))
	if msg_t > 0.0:
		text_centered(226, msg, 9, GOLD if caught else INK)


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Her Turtle: a QFN-16 body with its sixteen pads flush in the edge, four flippers at the corners, the exposed slug.
func _turtle(c: Vector2, jet_t: float) -> void:
	var k := SCALE
	if jet_t > 0.0:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -5) * k, c + Vector2(-44.0 - jet_t * 60.0, 0) * k, c + Vector2(-14, 5) * k]),
			Color(0.5, 0.91, 1.0, minf(1.0, jet_t * 2.4)))
	for f in [[-13, -13, -0.7], [13, -13, 0.7], [13, 13, 2.4], [-13, 13, -2.4]]:
		_ellipse(c + Vector2(f[0], f[1]) * k, 6.0 * k, 3.0 * k, f[2], Color("#008c73"), 8)
	var body := PackedVector2Array([c + Vector2(-10, -13) * k, c + Vector2(13, -13) * k, c + Vector2(13, 13) * k, c + Vector2(-13, 13) * k, c + Vector2(-13, -10) * k])
	draw_colored_polygon(body, Color("#008c73"))
	var ring := body.duplicate()
	ring.append(body[0])
	draw_polyline(ring, Color("#ccfceb"), 0.8, true)
	var pad := Color(0.8, 0.99, 0.92, 0.75)
	for i in 4:
		var t2 := -7.5 + i * 5.0
		for r in [Rect2(t2 - 1.4, -12.3, 2.8, 3.4), Rect2(t2 - 1.4, 8.9, 2.8, 3.4), Rect2(-12.3, t2 - 1.4, 3.4, 2.8), Rect2(8.9, t2 - 1.4, 3.4, 2.8)]:
			var rr: Rect2 = r
			draw_rect(Rect2(c + rr.position * k, rr.size * k), pad)
	draw_rect(Rect2(c + Vector2(-6, -6) * k, Vector2(12, 12) * k), Color("#ccfceb"))
	draw_circle(c + Vector2(18, -2) * k, 3.2 * k, Color("#ccfceb"))
	draw_circle(c + Vector2(18, -2.6) * k, 1.1 * k + 0.3, Color("#030408"))


## Her Zorse: a striped body, its ears pricked toward the Turtle, and the twin-armed trap.
func _zorse(c: Vector2, open: bool) -> void:
	var k := SCALE
	_ellipse(c + Vector2(46, 0) * k, 30.0 * k, 20.0 * k, 0.0, Color("#e6dfd3"), 16)
	for i in 5:
		var x0 := 26.0 + i * 10.0
		draw_polyline(PackedVector2Array([c + Vector2(x0, -18) * k, c + Vector2(x0 + 3.0, 0) * k, c + Vector2(x0, 18) * k]), Color("#1a1a1f"), 1.0, true)
	_ellipse(c + Vector2(18, -24) * k, 14.0 * k, 9.0 * k, -0.5, Color("#e6dfd3"), 12)
	draw_colored_polygon(PackedVector2Array([c + Vector2(22, -36) * k, c + Vector2(26, -52) * k, c + Vector2(30, -35) * k]), Color("#1a1a1f"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(14, -34) * k, c + Vector2(15, -50) * k, c + Vector2(21, -34) * k]), Color("#1a1a1f"))
	draw_circle(c + Vector2(8, -24) * k, 2.0 * k, Color("#1a1a1f"))
	var a := 0.95 if open else 0.15
	var col := Color("#edc44c") if open else Color("#7a8aad")
	draw_line(c + Vector2(0, -4) * k, c + Vector2(-30.0 * cos(a), -4.0 - 30.0 * sin(a)) * k, col, 1.2, true)
	draw_line(c + Vector2(0, 4) * k, c + Vector2(-30.0 * cos(a), 4.0 + 30.0 * sin(a)) * k, col, 1.2, true)
	draw_circle(c + Vector2(-6, 0) * k, 16.0 * k, Color(col, 0.16))


func _draw_hud() -> void:
	text(Vector2(6, 12), "%07d" % score, 11, INK)
	text(Vector2(250, 12), "MACH %.2f" % mach(), 9, MUTED)
