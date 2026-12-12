class_name DnaBreeder
extends RefCounted
## Her DNA breeder (WP 25.2, LEARNINGS §151; entropy-ai-pulse `atropa/frontend/dna_breeder.html`, "ATROPA DNA ARENA ·
## Functional Story Genotype & Crossover Sandbox"). Pure: her DNA, her crossover, her word crossover, her traits, her
## bear, her sigil and her Life mode, ported as her code has them (line numbers in LEARNINGS §151). The dust battle is
## DnaArena's.
##
## Hers: a parent's DNA = the first 32 UTF-8 bytes of its text (padded with NULs); the crossover = her LCG
## (state × 1664525 + 1013904223 mod 2^32, roll = (state mod 100) ÷ 100, the child's byte from A when roll < bias);
## the story = the same LCG over the two texts' words (word i of each, cycled; cut to 250 characters); the traits (hue,
## grid, speed, frequency), the bear (fur, ears, nose, head, mouth, the mechanical line) and the sigil (axes, rings,
## radii, core, dashes) from fixed bytes; the battle's end at 85 % / 15 % with her seed 999; Life on 60 × 32, its DNA.
## Ours: the parents are two real room lines (hers were her rooms' texts on a Z-Machine contract that only ran on her
## own computer); the seed is the later line's block (hers a typed number); the child is kept on this computer and can
## be posted as your own line (hers was bound to Room 10 on that contract).

const LEN := 32
const LCG_A := 1664525
const LCG_C := 1013904223
const MOD := 4294967296
const STORY_MAX := 250          ## her substring(0, 250)
const SEED_DNA := 999           ## her `|| 999` (Breed) and the battle's end
const SEED_STORY := 12345       ## her `|| 12345` (breedNarrative)
const WIN_BIAS := 0.85          ## her finalBias: the winner's parent 85 %, the loser's 15 %
const LIFE_COLS := 60
const LIFE_ROWS := 32
const LIFE_MS := 180            ## her tick
const W := 600.0                ## her arena canvas
const H := 320.0
const CYAN := Color("#00f2fe")  ## her --neon-blue (team A)
const MAGENTA := Color("#ff007f")  ## her --neon-magenta (team B)


## Her LCG, one step.
static func lcg(state: int) -> int:
	return (state * LCG_A + LCG_C) % MOD


## Her parent DNA: toUtf8Bytes(text.padEnd(32, '\0')).slice(0, 32). padEnd counts UTF-16 units; each NUL is one byte.
static func dna_of(text: String) -> PackedByteArray:
	var b := text.to_utf8_buffer()
	var pad := LEN - utf16_len(text)
	for i in maxi(0, pad):
		b.append(0)
	if b.size() > LEN:
		b = b.slice(0, LEN)
	while b.size() < LEN:
		b.append(0)  # never reached for real text; keeps 32 bytes
	return b


## Her triggerCrossoverLocal(dnaA, dnaB, seed, bias).
static func crossover(a: PackedByteArray, b: PackedByteArray, seed: int, bias: float = 0.5) -> PackedByteArray:
	var child := PackedByteArray()
	child.resize(LEN)
	var state := seed
	for i in LEN:
		state = lcg(state)
		var roll := float(state % 100) / 100.0
		child[i] = a[i] if roll < bias else b[i]
	return child


## Her breedNarrative(bias): word i of each text (cycled), A's when the roll is under the bias; empty words skipped.
static func story(text_a: String, text_b: String, seed: int, bias: float = 0.5) -> String:
	var wa := text_a.split(" ", true)
	var wb := text_b.split(" ", true)
	var out: Array = []
	var state := seed if seed != 0 else SEED_STORY
	for i in maxi(wa.size(), wb.size()):
		state = lcg(state)
		var roll := float(state % 100) / 100.0
		var w: String = wa[i % wa.size()] if roll < bias else wb[i % wb.size()]
		if w != "":
			out.append(w)
	return cut16(" ".join(out), STORY_MAX)


## The breed as her Breed button makes it (bias 0.5), or as her battle ends it (winner "A"/"B": 85 % / 15 %, DNA seed 999).
static func child(text_a: String, text_b: String, seed: int, winner: String = "") -> Dictionary:
	var a := dna_of(text_a)
	var b := dna_of(text_b)
	var bias := 0.5
	var dseed := seed if seed != 0 else SEED_DNA
	if winner == "A" or winner == "B":
		bias = WIN_BIAS if winner == "A" else 1.0 - WIN_BIAS
		dseed = SEED_DNA
	return {"dna": crossover(a, b, dseed, bias), "text": story(text_a, text_b, seed, bias), "bias": bias, "winner": winner}


## Her HUD: hue, grid (cols × rows), attractor speed, frequency.
static func traits(d: PackedByteArray) -> Dictionary:
	var grid := 12 + floori(d[4] / 255.0 * 20.0)
	return {"hue": floori(d[0] / 255.0 * 360.0), "grid": grid, "grid_rows": floori(grid * 0.66),
		"speed": 0.5 + d[8] / 255.0 * 2.5, "osc": 10 + floori(d[12] / 255.0 * 80.0)}


static func traits_line(d: PackedByteArray) -> String:
	var t := traits(d)
	return "hue %d° · grid %d×%d · speed %.1f× · %d Hz" % [t["hue"], t["grid"], t["grid_rows"], t["speed"], t["osc"]]


## Her drawPhenotypeBear's numbers. Her eyes were meant cyan (byte 12 over 128) or magenta: her canvas was handed
## "var(--neon-…)", which a canvas cannot read, so her page drew them in the fur's colour; we draw what she meant.
static func bear(d: PackedByteArray) -> Dictionary:
	var h1 := floori(d[0] / 255.0 * 360.0)
	var h2 := floori(d[4] / 255.0 * 360.0)
	return {"fur": hsl(h1, 0.8, 0.4), "ear": hsl(h2, 0.8, 0.65), "snout": hsl(h2, 0.5, 0.8),
		"eye": CYAN if d[12] > 128 else MAGENTA, "ear_scale": 0.8 + (d[8] % 5) * 0.1, "nose_scale": 0.7 + (d[10] % 6) * 0.1,
		"head": 45 + (d[18] % 10), "mouth": (d[14] / 255.0 - 0.5) * 15.0, "mech": d[28] % 2 == 0}


## Her generateEmblem's numbers (her 100-unit viewBox).
static func sigil(d: PackedByteArray) -> Dictionary:
	var dash: Array = []
	for i in 3:
		dash.append((d[16 + i] % 8) + 2)
	return {"a": hsl(floori(d[0] / 255.0 * 360.0), 0.9, 0.5), "b": hsl(floori(d[4] / 255.0 * 360.0), 0.9, 0.5),
		"axes": 3 + (d[8] % 6), "rings": 1 + (d[10] % 3), "inner": 12 + (d[12] % 12), "outer": 32 + (d[14] % 16),
		"core": d[24] % 4, "dash": dash}


const CORES := ["circle", "diamond", "cross", "triangle"]


## Her Life: an empty 60 × 32 grid, then seeded from the dust where it stands.
static func life_grid() -> Array:
	var g: Array = []
	for r in LIFE_ROWS:
		var row := PackedByteArray()
		row.resize(LIFE_COLS)
		g.append(row)
	return g


static func life_seed(points: Array) -> Array:
	var g := life_grid()
	for pt in points:
		var c := floori(pt.x / W * LIFE_COLS)
		var r := floori(pt.y / H * LIFE_ROWS)
		if c >= 0 and c < LIFE_COLS and r >= 0 and r < LIFE_ROWS:
			g[r][c] = 1
	return g


## Her paintLifeCell: the cell, the one below and the one to its right.
static func life_paint(g: Array, x: float, y: float) -> void:
	var c := floori(x / W * LIFE_COLS)
	var r := floori(y / H * LIFE_ROWS)
	if c >= 0 and c < LIFE_COLS and r >= 0 and r < LIFE_ROWS:
		g[r][c] = 1
		if r + 1 < LIFE_ROWS:
			g[r + 1][c] = 1
		if c + 1 < LIFE_COLS:
			g[r][c + 1] = 1


## Her tick: B3/S23 on a bounded grid. Her "cosmic stasis" glider is written into the grid she is about to throw away,
## so it never lands; we keep that and only report the stasis.
static func life_step(g: Array) -> Dictionary:
	var nx: Array = []
	for row in g:
		nx.append(PackedByteArray(row))
	var live := 0
	var births := 0
	var deaths := 0
	for r in LIFE_ROWS:
		for c in LIFE_COLS:
			var n := 0
			for i in [-1, 0, 1]:
				for j in [-1, 0, 1]:
					if i == 0 and j == 0:
						continue
					var nr: int = r + i
					var nc: int = c + j
					if nr >= 0 and nr < LIFE_ROWS and nc >= 0 and nc < LIFE_COLS:
						n += g[nr][nc]
			if g[r][c] == 1:
				if n < 2 or n > 3:
					nx[r][c] = 0
					deaths += 1
				else:
					live += 1
			elif n == 3:
				nx[r][c] = 1
				births += 1
				live += 1
	return {"grid": nx, "live": live, "births": births, "deaths": deaths, "stasis": births == 0 and deaths == 0 and live < 10}


## Her DNA from the living grid: byte i = bits (i·8 … i·8 + 7) of the grid in reading order, XOR live × (i + 1).
static func life_dna(g: Array, live: int) -> PackedByteArray:
	var d := PackedByteArray()
	d.resize(LEN)
	for i in LEN:
		var v := 0
		for bit in 8:
			var idx := (i * 8 + bit) % (LIFE_ROWS * LIFE_COLS)
			v |= int(g[idx / LIFE_COLS][idx % LIFE_COLS]) << bit
		d[i] = (v ^ (live * (i + 1))) & 0xFF
	return d


## Her story bias in Life: the living share × 3.
static func life_bias(live: int) -> float:
	return float(live) / float(LIFE_ROWS * LIFE_COLS) * 3.0


static func hex(d: PackedByteArray) -> String:
	return "0x" + d.hex_encode()


## CSS hsl(h, s, l) → Color.
static func hsl(h: float, s: float, l: float) -> Color:
	var c := (1.0 - absf(2.0 * l - 1.0)) * s
	var hp := fposmod(h, 360.0) / 60.0
	var x := c * (1.0 - absf(fmod(hp, 2.0) - 1.0))
	var rgb := Vector3.ZERO
	if hp < 1.0:
		rgb = Vector3(c, x, 0)
	elif hp < 2.0:
		rgb = Vector3(x, c, 0)
	elif hp < 3.0:
		rgb = Vector3(0, c, x)
	elif hp < 4.0:
		rgb = Vector3(0, x, c)
	elif hp < 5.0:
		rgb = Vector3(x, 0, c)
	else:
		rgb = Vector3(c, 0, x)
	var m := l - c * 0.5
	return Color(rgb.x + m, rgb.y + m, rgb.z + m)


## Length in UTF-16 units (JavaScript's String.length).
static func utf16_len(s: String) -> int:
	var n := 0
	for i in s.length():
		n += 2 if s.unicode_at(i) > 0xFFFF else 1
	return n


## JavaScript's substring(0, n) on UTF-16 units; a character cut in half (a surrogate pair) is left out.
static func cut16(s: String, n: int) -> String:
	var used := 0
	for i in s.length():
		var w := 2 if s.unicode_at(i) > 0xFFFF else 1
		if used + w > n:
			return s.substr(0, i)
		used += w
	return s


## A room line as a parent: its text and where it stands on chain.
static func parent_of(line: Dictionary) -> Dictionary:
	return {"text": String(line.get("text", "")), "block": int(line.get("block", -1)), "tx": String(line.get("tx", "")),
		"log_index": int(line.get("log_index", 0)), "name": String(line.get("name", ""))}


## Ours: the seed is the later parent's block (her seed was a typed number); the same two lines always breed the same.
static func seed_of(a: Dictionary, b: Dictionary) -> int:
	return maxi(int(a.get("block", -1)), int(b.get("block", -1)))


## The line you may post for a child (the chat bar's own path: you sign it, or not).
static func say_line(child_text: String) -> String:
	return "🧬 " + child_text
