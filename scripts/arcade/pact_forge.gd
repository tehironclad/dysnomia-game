extends ArcadeGame
## Pact Forge: forge a pact's seal, base^signal mod the Motzkin prime, one bit at a time.
##
## From the author's guardianship engine (2026 emails; Phase 9 WP 9.5, LOCAL: it claims nothing about
## the chain). A pact is (order 0–3, guard 0–87, base, signal) and its seal is
## base^signal mod P, P = 953467954114363. You build it left to right by square-and-multiply: read the
## signal's bits from the top; for a 0 press UP (square), for a 1 press FIRE (square, then × base).
## The accumulator is live on screen. A right press scores; a wrong one jams the forge back to 1 (the
## pact stays, the clock keeps running). Let the clock run out and the pact breaks: one of three lives.
## Every fourth pact is a Wheatstone bridge: you forge the YUE arm and the bridge balances,
## LAU·GWAT ≡ YUE·QING (mod P), its GWAT arm set with a modular inverse.
##
## Every product goes through BigInt (products of two values below P overflow 64 bits). No floats
## touch a pact value; the floats here are the clock and the drawing only.

const P := Contracts.MOTZKIN_PRIME
const ORDERS := ["LAU", "QING", "YUE", "GWAT"]
const ORDER_COLORS := [MAGENTA, ICE, GOLD, Color("#9dff7a")]
const GUARDS := 88
const JAM_TIME := 0.55
const SEALED_TIME := 1.1

var pact_n := 0
var order := 0
var guard := 0
var base := 2
var signal_exp := 1
var bits: PackedByteArray = []  ## the signal's bits, most significant first
var target := 1  ## base^signal mod P
var acc := 1  ## the forge's accumulator
var idx := 0  ## the next bit to forge
var clock := 10.0
var clock_max := 10.0
var jam := 0.0
var sealed := 0.0
var streak := 0
var flash := 0.0
var flash_c := ICE
var msg := ""
var bridge := {}  ## Wheatstone round: {lau, gwat, qing}; the YUE arm is the target
var balanced := false
var _ai_wait := 0.4


func title() -> String:
	return "Pact Forge"


func blurb() -> String:
	return "Forge base^signal mod P bit by bit. Up: square · Fire: square × base."


# ── pure arithmetic (the unit tests pin these) ───────────────────────────────


## a·b mod P, exact: the product goes through BigInt.
static func mulmod(a: int, b: int) -> int:
	return BigInt.mod_int(BigInt.mul(BigInt.from_int(a % P), BigInt.from_int(b % P)), P)


## base^e mod P (right-to-left, as the author's tsfi_taichi_modexp_motzkin).
static func powmod(b: int, e: int) -> int:
	var result := 1
	var cur := b % P
	while e > 0:
		if e & 1:
			result = mulmod(result, cur)
		cur = mulmod(cur, cur)
		e >>= 1
	return result


## The inverse mod P (P is prime): a^(P-2). 0 has none; returns 0.
static func inverse(a: int) -> int:
	if a % P == 0:
		return 0
	return powmod(a, P - 2)


## The signal's bits, most significant first.
static func bits_of(e: int) -> PackedByteArray:
	var out := PackedByteArray()
	while e > 0:
		out.insert(0, e & 1)
		e >>= 1
	return out


## One forge step: square, and × base when the bit is 1.
static func forge(acc_v: int, b: int, bit: int) -> int:
	var sq := mulmod(acc_v, acc_v)
	return mulmod(sq, b) if bit == 1 else sq


## The Wheatstone check: LAU·GWAT ≡ YUE·QING (mod P).
static func balances(lau: int, gwat: int, yue: int, qing: int) -> bool:
	return mulmod(lau, gwat) == mulmod(yue, qing)


## Pick the GWAT arm that balances the bridge for the given YUE arm.
static func balancing_gwat(lau: int, yue: int, qing: int) -> int:
	return mulmod(mulmod(yue, qing), inverse(lau))


# ── the run ──────────────────────────────────────────────────────────────────


func _reset() -> void:
	pact_n = 0
	streak = 0
	flash = 0.0
	msg = ""
	_new_pact()


func _new_pact() -> void:
	pact_n += 1
	order = rng.randi_range(0, 3)
	guard = rng.randi_range(0, GUARDS - 1)
	base = rng.randi_range(2, 65537)
	var nbits := mini(3 + pact_n, 22)
	signal_exp = (1 << (nbits - 1)) | rng.randi_range(0, (1 << (nbits - 1)) - 1)
	bits = bits_of(signal_exp)
	target = powmod(base, signal_exp)
	acc = 1
	idx = 0
	jam = 0.0
	sealed = 0.0
	balanced = false
	bridge = {}
	if pact_n % 4 == 0:
		var lau := rng.randi_range(2, 1 << 30)
		var qing := rng.randi_range(2, 1 << 30)
		bridge = {"lau": lau, "qing": qing, "gwat": balancing_gwat(lau, target, qing)}
	clock_max = maxf(3.0, 3.0 + 1.1 * nbits - 0.08 * pact_n)
	clock = clock_max
	_ai_wait = 0.4


func _tick(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 2.5)
	if sealed > 0.0:
		sealed -= dt
		if sealed <= 0.0:
			_new_pact()
		return
	clock -= dt
	if clock <= 0.0:
		streak = 0
		msg = "THE PACT BREAKS"
		_flash(MAGENTA)
		if lose_life():
			return
		_new_pact()
		return
	if jam > 0.0:
		jam -= dt
		return
	var op := -1
	if pressed & IN_FIRE:
		op = 1
	elif pressed & IN_UP:
		op = 0
	if op < 0:
		return
	if op == int(bits[idx]):
		acc = forge(acc, base, op)
		idx += 1
		score += 10 * (order + 1)
		msg = ""
		if idx >= bits.size():
			_seal()
		else:
			_flash(ICE)
	else:
		streak = 0
		acc = 1
		idx = 0
		jam = JAM_TIME
		msg = "JAMMED · BACK TO 1"
		_flash(MAGENTA)


func _seal() -> void:
	# acc == target by construction; checked anyway so a bug can never seal a wrong pact.
	if acc != target:
		msg = "FORGE FAULT"
		acc = 1
		idx = 0
		return
	streak += 1
	var bonus := 25 * bits.size() * (order + 1) + 50 * mini(streak, 10)
	if not bridge.is_empty():
		balanced = balances(int(bridge["lau"]), int(bridge["gwat"]), acc, int(bridge["qing"]))
		if balanced:
			bonus += 500
	score += bonus
	msg = ("BRIDGE BALANCED +%d" if balanced else "SEALED +%d") % bonus
	_flash(GOLD)
	sealed = SEALED_TIME


func _flash(c: Color) -> void:
	flash = 1.0
	flash_c = c


func _demo_input() -> int:
	if sealed > 0.0 or jam > 0.0:
		return 0
	_ai_wait -= DT
	if _ai_wait > 0.0:
		return 0
	_ai_wait = ai_rng.randf_range(0.22, 0.55)
	var bit := int(bits[idx])
	if ai_rng.randf() < 0.05:
		bit = 1 - bit  # the demo player fumbles now and then
	return IN_FIRE if bit == 1 else IN_UP


# ── drawing ──────────────────────────────────────────────────────────────────


func _draw_game() -> void:
	var oc: Color = ORDER_COLORS[order]
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), Color(flash_c, 0.10 * flash))
	text_centered(30, "PACT %d · ORDER %s · GUARD %d" % [pact_n, ORDERS[order], guard], 10, oc)
	text_centered(46, "%d ^ %d  mod P" % [base, signal_exp], 11, INK)
	# The signal's bits: done (lit), next (cursor), to come (dim).
	var n := bits.size()
	var cell := minf(13.0, 280.0 / n)
	var x0 := 160.0 - cell * n * 0.5
	for i in n:
		var r := Rect2(x0 + i * cell + 1, 56, cell - 2, 16)
		var c := DIM
		if i < idx:
			c = GOLD if bits[i] == 1 else ICE
		elif i == idx and sealed <= 0.0:
			c = INK if int(t * 6.0) % 2 == 0 or jam > 0.0 else MUTED
		draw_rect(r, Color(c, 0.18 if i > idx else 0.35))
		draw_rect(r, c, false, 1.0)
		text_centered(68, str(bits[i]), 9, c, r.position.x, r.size.x)
	# The forge.
	text(Vector2(28, 98), "FORGE", 9, MUTED)
	text_centered(100, str(acc), 16, MAGENTA if jam > 0.0 else (GOLD if sealed > 0.0 else ICE), 60, 230)
	text(Vector2(28, 122), "SEAL", 9, MUTED)
	text_centered(124, str(target), 12, Color(GOLD, 0.8), 60, 230)
	# The clock.
	var f := clampf(clock / clock_max, 0.0, 1.0)
	draw_rect(Rect2(28, 134, 264, 4), Color(DIM, 0.4))
	draw_rect(Rect2(28, 134, 264 * f, 4), MAGENTA if f < 0.25 else oc)
	if not bridge.is_empty():
		_draw_bridge()
	else:
		var nxt := "" if sealed > 0.0 or idx >= n else ("FIRE  ·  square × base" if bits[idx] == 1 else "UP  ·  square")
		text_centered(160, "next bit %s" % ("" if idx >= n else str(bits[idx])), 9, MUTED)
		text_centered(176, nxt, 11, INK)
	if msg != "":
		text_centered(212, msg, 11, GOLD if sealed > 0.0 else MAGENTA)
	text_centered(232, "P = %d · local puzzle, not chain data" % P, 7, DIM)


## The Wheatstone bridge: four arms on a diamond; the YUE arm is what you are forging.
func _draw_bridge() -> void:
	var c := Vector2(160, 178)
	var top := c + Vector2(0, -24)
	var bot := c + Vector2(0, 24)
	var lft := c + Vector2(-70, 0)
	var rgt := c + Vector2(70, 0)
	var col := GOLD if balanced else ICE
	glow_poly(PackedVector2Array([top, rgt, bot, lft]), col, 1.0)
	glow_line(lft, rgt, Color(col, 0.5) if balanced else Color(DIM, 0.6), 1.0)
	text(top + Vector2(-112, 6), "LAU %d" % int(bridge["lau"]), 8, MAGENTA)
	text(top + Vector2(18, 6), "GWAT %d" % int(bridge["gwat"]), 8, Color("#9dff7a"))
	text(bot + Vector2(-112, 2), "YUE " + (str(acc) if idx > 0 else "?"), 8, GOLD)
	text(bot + Vector2(18, 2), "QING %d" % int(bridge["qing"]), 8, ICE)
	text_centered(c.y + 4, "BALANCED" if balanced else "LAU·GWAT ≡ YUE·QING ?", 8, col, c.x - 60, 120)
