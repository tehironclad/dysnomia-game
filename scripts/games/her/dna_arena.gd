class_name DnaArena
extends RefCounted
## Her procedural physics arena (WP 25.2, LEARNINGS §151; dna_breeder.html initParticles + animate): cyan dust (parent A)
## against magenta dust (parent B), pulled toward your attractor (the mouse; held = stronger), swirled, damped, bouncing
## off the walls. Two motes of different teams that touch fight: power = speed × size × strength, the stronger takes the
## other and grows 0.4 (a tie goes to the other). While it runs, A's share of the dust is the story's bias; when one team
## is gone, the child takes 85 % after the survivor (DnaBreeder.child with the winner).
##
## Hers: the counts (40 + byte 16 mod 30), sizes (2.5 + byte 20 mod 4), speeds (0.8 + (byte 8 mod 5) × 0.3) and strengths
## (1 + byte 24 mod 5) from each PARENT's DNA; the pull 0.06 (0.22 held), the swirl ± 0.12, the damping 0.96, the bounce,
## the fight rule, and her loop's order (newest first, a mote that wins keeps looking; her splices shift the indices and
## we keep that). Ours: the motes' starting places come from her LCG over the seed (hers were Math.random), the swirl's
## clock is the arena's own (steps ÷ 60; hers the wall clock), a fixed 60 steps a second, and where her loop could read
## past the end of the dust after a mote won twice in one frame (her page then stopped), we skip that index.

const STEP_HZ := 60
const PULL := 0.06
const PULL_HELD := 0.22
const SWIRL := 0.12
const DAMP := 0.96
const GROW := 0.4
## WP 26.2 (ours): the attractor steered by keys, one byte a step: its bits move it STEER units, HOLD pulls harder.
const AY_PLUS := 1     ## away from the camera (W)
const AY_MINUS := 2    ## toward it (S)
const AX_MINUS := 4    ## left (A)
const AX_PLUS := 8     ## right (D)
const HOLD := 16       ## pull harder (her mouse button held)
const STEER := 3.0     ## units a step (60 a second: 7.2 m/s on the Void's floor, at 4 cm a unit)
const GRID := 1.0 / 1024.0  ## quantised: every number snapped to it after each step (two machines, one battle)

var dust: Array = []          ## {x, y, vx, vy, size, speed, team (0 A / 1 B), hue, strength}
var steps := 0
var over := false
var winner := ""              ## "A" | "B" once over
var count_a := 0
var count_b := 0
var bias_a := 0.5             ## A's share at the last step (her biasA)
var kills: Array = []         ## this step's fights: {x, y, team (the loser's)}
var mx := DnaBreeder.W * 0.5  ## her mouseX/mouseY start (300, 160)
var my := DnaBreeder.H * 0.5
var held := false
var split := false            ## WP 26.2, ours: two players, each team pulled by its own player's attractor (mx2, my2)
var mx2 := DnaBreeder.W * 0.5
var my2 := DnaBreeder.H * 0.5
var held2 := false
var limit := 0                ## steps until the bell (0 = none, as hers); two players: BELL. Then the larger colour wins, level = "draw"
const BELL := 5400            ## 90 s at 60 steps a second
var quantised := false        ## two machines in lockstep: snapped numbers and a sine made of + − × ÷ only
var _rng := 0


func _init(dna_a: PackedByteArray = PackedByteArray(), dna_b: PackedByteArray = PackedByteArray(), seed: int = 0) -> void:
	if dna_a.size() == DnaBreeder.LEN and dna_b.size() == DnaBreeder.LEN:
		start(dna_a, dna_b, seed)


## Her initParticles.
func start(dna_a: PackedByteArray, dna_b: PackedByteArray, seed: int) -> void:
	dust.clear()
	steps = 0
	over = false
	winner = ""
	_rng = seed
	for team in 2:
		var d := dna_a if team == 0 else dna_b
		var n := 40 + d[16] % 30
		for i in n:
			var x := _r() * DnaBreeder.W * 0.35
			var y := _r() * DnaBreeder.H
			var vx := 1.5 + _r() * 2.0
			var vy := (_r() - 0.5) * 1.5
			dust.append({"x": x if team == 0 else DnaBreeder.W - x, "y": y, "vx": vx if team == 0 else -vx, "vy": vy,
				"size": 2.5 + d[20] % 4, "speed": 0.8 + (d[8] % 5) * 0.3, "team": team,
				"hue": 180.0 if team == 0 else 320.0, "strength": 1 + d[24] % 5})
	count_a = 40 + dna_a[16] % 30
	count_b = 40 + dna_b[16] % 30
	bias_a = float(count_a) / float(count_a + count_b)


func _r() -> float:
	_rng = DnaBreeder.lcg(_rng)
	return float(_rng) / float(DnaBreeder.MOD)


## One step of her animate (the arena part). Returns true on the step the battle ends.
func step() -> bool:
	kills.clear()
	var t := float(steps) / STEP_HZ
	steps += 1
	var ca := 0
	var cb := 0
	var i := dust.size() - 1
	while i >= 0:
		if i >= dust.size():
			i -= 1
			continue  # her loop would read past the end here (see the header)
		var p: Dictionary = dust[i]
		if p["team"] == 0:
			ca += 1
		else:
			cb += 1
		var two: bool = split and p["team"] == 1
		var force := PULL_HELD if (held2 if two else held) else PULL
		var dx: float = (mx2 if two else mx) - p["x"]
		var dy: float = (my2 if two else my) - p["y"]
		var dist := sqrt(dx * dx + dy * dy)
		if dist == 0.0:
			dist = 1.0
		p["vx"] += (dx / dist) * force + _sin(p["y"] * 0.05 + t) * SWIRL
		p["vy"] += (dy / dist) * force + _cos(p["x"] * 0.05 + t) * SWIRL
		p["vx"] *= DAMP
		p["vy"] *= DAMP
		p["x"] += p["vx"] * p["speed"]
		p["y"] += p["vy"] * p["speed"]
		if p["x"] < 0.0 or p["x"] > DnaBreeder.W:
			p["vx"] = -p["vx"]
		if p["y"] < 0.0 or p["y"] > DnaBreeder.H:
			p["vy"] = -p["vy"]
		var j := i - 1
		while j >= 0:
			var o: Dictionary = dust[j]
			if o["team"] != p["team"]:
				var cx: float = o["x"] - p["x"]
				var cy: float = o["y"] - p["y"]
				if sqrt(cx * cx + cy * cy) < p["size"] + o["size"] + 1.0:
					var pp: float = p["speed"] * p["size"] * p["strength"]
					var po: float = o["speed"] * o["size"] * o["strength"]
					if pp > po:
						kills.append({"x": o["x"], "y": o["y"], "team": o["team"]})
						dust.remove_at(j)
						p["size"] += GROW
						p["hue"] = (p["hue"] + o["hue"]) * 0.5
					else:
						kills.append({"x": p["x"], "y": p["y"], "team": p["team"]})
						if i < dust.size():
							dust.remove_at(i)  # her splice(i, 1): whatever stands at i now
						o["size"] += GROW
						o["hue"] = (o["hue"] + p["hue"]) * 0.5
						break
			j -= 1
		i -= 1
	if quantised:
		for d in dust:
			for k in ["x", "y", "vx", "vy", "size", "hue"]:
				d[k] = snappedf(d[k], GRID)
	count_a = ca
	count_b = cb
	bias_a = float(ca) / float(maxi(1, ca + cb))
	if (ca == 0 or cb == 0) and dust.size() > 0 and not over:
		over = true
		winner = "A" if ca > 0 else "B"
		return true
	if limit > 0 and steps >= limit and not over:
		over = true
		winner = "A" if ca > cb else ("B" if cb > ca else "draw")
		return true
	return false


## WP 26.2: a player's byte for this step moves their attractor (0 = player A / alone, 1 = player B).
func drive(who: int, bits: int) -> void:
	var dx := (STEER if bits & AX_PLUS else 0.0) - (STEER if bits & AX_MINUS else 0.0)
	var dy := (STEER if bits & AY_PLUS else 0.0) - (STEER if bits & AY_MINUS else 0.0)
	if who == 1:
		mx2 = clampf(mx2 + dx, 0.0, DnaBreeder.W)
		my2 = clampf(my2 + dy, 0.0, DnaBreeder.H)
		held2 = bits & HOLD != 0
	else:
		mx = clampf(mx + dx, 0.0, DnaBreeder.W)
		my = clampf(my + dy, 0.0, DnaBreeder.H)
		held = bits & HOLD != 0


## A number for the battle's state (two machines compare it: SsangLockstep's check).
func state_hash() -> int:
	var h := 2166136261
	for d in dust:
		for k in ["x", "y", "size"]:
			h = ((h ^ int(roundf(float(d[k]) * 1024.0))) * 16777619) & 0x7fffffff
	return (h ^ steps) & 0x7fffffff


## Her swirl's sine; quantised, Bhaskara's (+ − × ÷ only, the same on every machine; within 0.002 of sine).
func _sin(x: float) -> float:
	if not quantised:
		return sin(x)
	var a := fposmod(x, TAU)
	var sgn := 1.0
	if a > PI:
		a -= PI
		sgn = -1.0
	return sgn * 16.0 * a * (PI - a) / (5.0 * PI * PI - 4.0 * a * (PI - a))


func _cos(x: float) -> float:
	return cos(x) if not quantised else _sin(x + PI * 0.5)


## Where the dust stands (for her Life mode's seeding).
func points() -> Array:
	var out: Array = []
	for p in dust:
		out.append(Vector2(p["x"], p["y"]))
	return out
