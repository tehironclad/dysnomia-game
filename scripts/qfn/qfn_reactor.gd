class_name QfnReactor
extends RefCounted
## A reactor pair (SHIO: Rod + Cone) read as the author's QFN-16 package: a faithful port of the site's
## lib/qfn-reactor.js (`lanes()`, `build()`; entropy-ai-pulse), checked against tests/golden/qfn_reactor.json
## (`node tools/golden/qfn_reactor.js <entropy-ai-pulse>`). LEARNINGS §37; docs/QFN_ROOT_DESIGN.md §2 there.
##
## Her table (QFN.md §5.1) binds each bank to one SHA operation; a SHIO fills the sixteen pads exactly, each
## bank's four pins in the order Rod in, Rod out, Cone in, Cone out:
##
##   north rsm GWAT  pins 1–4   Signal · Channel     Channel  = Base^Signal mod P      (Tune)
##   east  mtr YUE   pins 5–8   Element · Dynamo     Dynamo   = Base^Signal mod Element (Bond; Element 0 fails)
##   south mrt QING  pins 9–12  Chin · Monopole      Monopole = Chin^Identity mod P
##   west  msr LAU   pins 13–16 Secret · Coordinate  Pole     = Base^Secret mod P      (Polarize) when Pole ≠ 0;
##                                                   else Coordinate = (Base^Secret_other)^Secret_self mod P
##   Pin 0 (centre)  Base · Identity · Foundation   Foundation = Base^Identity mod P
##   + Form: Base = Contour_other^Secret_self mod P; Saturate: Charge, Chin and Element from the other pole's
##     Channel and Foundation; the balance: Rod and Cone hold the same Base, Element, Coordinate, Charge
##
## A pole's state comes from its own Pole: Bond() zeroes it (bonded: Dynamo = Base^Signal mod Element). Before Bond
## the pole is as SHIO.Generate() left it (saturated): Saturate made Dynamo = Channel_other^Signal_self mod P.
##
## Each check has a Rod side and a Cone side, {ok, want, got}; a lane's ok is true / false / null. A number
## not read is null and a check on it is null (not checked), never true. Pad level = that pad's own number & 3.
## The die: rotor = mean level of the north + east pads read, stator = south + west, exactly in 24ths
## (an int when whole, else the same float the site's Number gives); nothing read → no die (`measured` false).
## Organism: the first of her 18 primes dividing (LAU address mod P), as /identity draws it; with no LAU, the
## SHIO's address mod P. Pure: nothing here reads the chain or invents a number.

const P := 953467954114363  ## MotzkinPrime = M₃₆, the 36th Motzkin number (prime)
const FA := ["Base", "Secret", "Signal", "Channel", "Contour", "Pole", "Identity", "Foundation",
	"Element", "Coordinate", "Charge", "Chin", "Monopole"]  ## SHA.View(): 13 uint64 words, in this order
## What Rod and Cone hold in common on every pair read (2026-12-03: 72 players' pairs, Fornax, Fomalhaute, Eris);
## Identity and Foundation are shared once bonded, and before Bond the Rod's Identity is the owner's Aura.
const SHARED := ["Base", "Element", "Coordinate", "Charge"]
## The site's lane keys and names, in its order.
const LANES := [["north", "Tune"], ["east", "Bond"], ["south", "Monopole"], ["west", "Polarize"],
	["centre", "Foundation"], ["form", "Form"], ["saturate", "Saturate"], ["balance", "Balance"]]
const IO := {"north": ["Signal", "Channel"], "east": ["Element", "Dynamo"], "south": ["Chin", "Monopole"],
	"west": ["Secret", "Coordinate"]}
const CENTRE := ["Base", "Identity", "Foundation"]
const FORMULA := {
	"north": "Channel = Base^Signal mod P",
	"east": "Dynamo = Base^Signal mod Element (Bond)",
	"south": "Monopole = Chin^Identity mod P",
	"west": "Pole = Base^Secret mod P; bonded (Pole 0): Coordinate = (Base^Secret_other)^Secret_self mod P",
	"centre": "Foundation = Base^Identity mod P",
	"form": "Base = Contour_other^Secret_self mod P",
	"saturate": "Charge = Channel_o^Identity + Foundation_o^Signal; Chin = Foundation_o^Identity + Foundation_o^Signal; Element = Chin + Channel_o^Identity (each term mod P)",
}
const EAST_SATURATE := "Dynamo = Channel_other^Signal_self mod P (Saturate, before Bond)"
## Her SHA.Fa steps (her TSVOS packaging book §18, the QFN-44 canon's Prion LISP doc §8): Seed / Form / Fuse set Base,
## Secret, Signal; then Tune, Polarize, Conify (Foundation), Saturate (Element, Chin, Monopole) and Bond (Dynamo, Pole ← 0).
## The step that writes the value each check reads; Balance is ours. Same table as the site's lib/qfn-reactor.js STEPS.
const STEPS := {"north": "Tune", "east": "Bond", "south": "Saturate", "west": "Polarize", "centre": "Conify",
	"form": "Form", "saturate": "Saturate", "balance": null}
## Her sixteen pins as Newtonian letters (her QFN_MOTRIX_TRIPARTITE.md §5.1), two a bank, each with its SHA step; Pin 0
## is O. The site's lib/qfn-reactor.js PIN_LETTERS. (Her notes hold another, conflicting pin scheme; this one agrees
## with QFN.md's banks and the lanes.)
const PIN_LETTERS := [
	{"pins": [1, 2], "side": "north", "letter": "A", "name": "Actio", "step": "Seed / Fuse (Signal)"},
	{"pins": [3, 4], "side": "north", "letter": "F", "name": "Vis Motrix", "step": "Tune: Channel = Base^Signal mod P"},
	{"pins": [5, 6], "side": "east", "letter": "S", "name": "Spatium", "step": "Saturate: Element = Beta + Charge"},
	{"pins": [7, 8], "side": "east", "letter": "M", "name": "Massa", "step": "Bond: Dynamo = Base^Signal mod Element"},
	{"pins": [9, 10], "side": "south", "letter": "P", "name": "Pondus", "step": "−Y Monopole (Chin)"},
	{"pins": [11, 12], "side": "south", "letter": "R", "name": "Resistentia", "step": "Monopole = Chin^Identity mod P"},
	{"pins": [13, 14], "side": "west", "letter": "C", "name": "Celeritas", "step": "Polarize: Pole = Base^Secret mod P"},
	{"pins": [15, 16], "side": "west", "letter": "Q", "name": "Quantitas Motus", "step": "Form: Base = Chi^Secret mod P"},
	{"pins": [0], "side": "centre", "letter": "O", "name": "ORIGO", "step": "Conify: Foundation = Base^Identity mod P"},
]


## Her step for a lane (by key and its name; a saturated east lane's Dynamo came from Saturate), or "".
static func step_of(key: String, name: String) -> String:
	if key == "east" and name == "Dynamo":
		return "Saturate"
	var s = STEPS.get(key)
	return "" if s == null else String(s)


## a·b mod m, exact for 0 < m < 2^63 and 0 ≤ a, b. Below 2^55 it stays in plain ints (Horner over b's bytes:
## r < 2^55, so r << 8 < 2^63, and a·byte < 2^63 once a < m); above, BigInt.
static func mulmod(a: int, b: int, m: int) -> int:
	assert(m > 0, "QfnReactor.mulmod: modulus must be positive")
	a %= m
	b %= m
	if m < (1 << 55):
		var r := 0
		for shift: int in [48, 40, 32, 24, 16, 8, 0]:
			var byte: int = (b >> shift) & 0xFF
			r = (r << 8) % m
			r = (r + (a * byte) % m) % m
		return r
	var prod := BigInt.mul(BigInt.from_int(a), BigInt.from_int(b))
	var qr: Array = BigInt.divmod(prod, BigInt.from_int(m))
	return BigInt.to_int(qr[1])


## b^e mod m (the site's modpow). m must be > 0.
static func powmod(b: int, e: int, m: int) -> int:
	assert(m > 0, "QfnReactor.powmod: modulus must be positive")
	if m == 1:
		return 0
	var result := 1
	var cur := b % m
	while e > 0:
		if e & 1:
			result = mulmod(result, cur, m)
		cur = mulmod(cur, cur, m)
		e >>= 1
	return result


## A number from the chain layer: int, decimal string or "0x…" hex; null for nothing or anything that does
## not fit a non-negative int64 (the read is then unusable, and says so, rather than rounded).
static func num(v):
	if v == null:
		return null
	if v is int:
		return v if v >= 0 else null
	if v is String:
		var s := (v as String).strip_edges()
		if s == "":
			return null
		var big = BigInt.coerce(s)
		if big != null and BigInt.fits_int(big) and BigInt.to_int(big) >= 0:
			return BigInt.to_int(big)
	return null


## SHA.View()'s 13 words (ints or strings, in FA order) → {Base … Monopole}, or null.
static func parse_view(words) -> Variant:
	if not (words is Array) or (words as Array).size() < FA.size():
		return null
	var o := {}
	for i in FA.size():
		var n = num(words[i])
		if n == null:
			return null
		o[FA[i]] = n
	return o


static func _cmp(want, got) -> Dictionary:
	if want == null or got == null:
		return {"ok": null, "want": want, "got": got}
	return {"ok": want == got, "want": want, "got": got}


static func _both(rod: Dictionary, cone: Dictionary):
	if rod.ok == null or cone.ok == null:
		return null
	return rod.ok and cone.ok


static func _has(x, ks: Array) -> bool:
	if x == null:
		return false
	for k in ks:
		if (x as Dictionary).get(k) == null:
			return false
	return true


static func _field(x, k):
	return null if x == null else (x as Dictionary).get(k)


static func _tune(x) -> Dictionary:
	return _cmp(powmod(x.Base, x.Signal, P) if _has(x, ["Base", "Signal"]) else null, _field(x, "Channel"))


## A pole's state from its own Pole: "bonded" (Bond() zeroed it), "saturated" (as Generate() left it), or null.
static func state(x):
	if x == null or (x as Dictionary).get("Pole") == null:
		return null
	return "bonded" if x.Pole == 0 else "saturated"


## East: bonded, Dynamo = Base^Signal mod Element; before Bond, Saturate's Dynamo = Channel_other^Signal_self mod P.
static func _east(x, y, d) -> Dictionary:
	var st = state(x)
	var c: Dictionary
	if st == "saturated":
		c = _cmp(powmod(y.Channel, x.Signal, P) if _has(x, ["Signal"]) and _has(y, ["Channel"]) else null, d)
		c["via"] = "Saturate"
		return c
	if not _has(x, ["Base", "Signal", "Element"]) or d == null or st == null:
		c = _cmp(null, d)
		if st == "bonded":
			c["via"] = "Bond"
		return c
	if x.Element <= 0:
		return {"ok": false, "want": null, "got": d, "error": "Element is 0", "via": "Bond"}
	c = _cmp(powmod(x.Base, x.Signal, x.Element), d)
	c["via"] = "Bond"
	return c


## Form: each pole's Base from the other's Contour, Base = Contour_other^Secret_self mod P.
static func _form(x, y) -> Dictionary:
	return _cmp(powmod(y.Contour, x.Secret, P) if _has(x, ["Secret"]) and _has(y, ["Contour"]) else null, _field(x, "Base"))


## Saturate(·, Foundation_other, Channel_other): Beta = Fo^Id, Rho = Co^Id, Eta = Fo^Sig (mod P), then
## Charge = Rho + Eta, Chin = Beta + Eta, Element = Beta + Charge; all three must match. Sums < 3P < 2^63.
static func _sat(x, y) -> Dictionary:
	if not _has(x, ["Identity", "Signal", "Charge", "Chin", "Element"]) or not _has(y, ["Foundation", "Channel"]):
		return _cmp(null, null)
	var beta := powmod(y.Foundation, x.Identity, P)
	var rho := powmod(y.Channel, x.Identity, P)
	var eta := powmod(y.Foundation, x.Signal, P)
	var want := [rho + eta, beta + eta, beta + rho + eta]
	var got := [x.Charge, x.Chin, x.Element]
	var wrong := []
	for i in 3:
		if want[i] != got[i]:
			wrong.append(["Charge", "Chin", "Element"][i])
	return {"ok": wrong.is_empty(), "want": want[2], "got": got[2], "wrong": wrong}


static func _mono(x) -> Dictionary:
	return _cmp(powmod(x.Chin, x.Identity, P) if _has(x, ["Chin", "Identity"]) else null, _field(x, "Monopole"))


static func _found(x) -> Dictionary:
	return _cmp(powmod(x.Base, x.Identity, P) if _has(x, ["Base", "Identity"]) else null, _field(x, "Foundation"))


## West: Pole when it is set; on a paired SHIO it reads 0, so the key both poles share.
static func _west(x, y) -> Dictionary:
	if not _has(x, ["Base", "Secret", "Pole"]):
		return _cmp(null, null)
	var c: Dictionary
	if x.Pole != 0:
		c = _cmp(powmod(x.Base, x.Secret, P), x.Pole)
		c["via"] = "Pole"
		return c
	if not _has(y, ["Secret"]) or _field(x, "Coordinate") == null:
		c = _cmp(null, _field(x, "Coordinate"))
	else:
		c = _cmp(powmod(powmod(x.Base, y.Secret, P), x.Secret, P), x.Coordinate)
	c["via"] = "shared key"
	return c


## The eight checks. `r`, `c`: parsed View()s (or null); `dyn`: {rod, cone} Dynamo() answers (int or null).
static func lanes(r, c, dyn: Dictionary = {}) -> Array:
	var dr = num(dyn.get("rod"))
	var dc = num(dyn.get("cone"))
	var sides := {
		"north": [_tune(r), _tune(c)],
		"east": [_east(r, c, dr), _east(c, r, dc)],
		"south": [_mono(r), _mono(c)],
		"west": [_west(r, c), _west(c, r)],
		"centre": [_found(r), _found(c)],
		"form": [_form(r, c), _form(c, r)],
		"saturate": [_sat(r, c), _sat(c, r)],
	}
	var out := []
	for l in LANES:
		var key: String = l[0]
		if key == "balance":
			var diff := []
			for k in SHARED:
				if r == null or c == null or _field(r, k) == null or _field(c, k) == null or r[k] != c[k]:
					diff.append(k)
			out.append({"key": key, "name": l[1], "formula": "Rod and Cone share " + ", ".join(SHARED),
				"ok": diff.is_empty() if r != null and c != null else null, "diff": diff})
		else:
			var s: Array = sides[key]
			var name: String = l[1]
			var formula: String = FORMULA[key]
			if key == "east":
				var vias := []
				for x in s:
					if x.get("via") != null:
						vias.append(x.via)
				var all_sat: bool = not vias.is_empty() and vias.count("Saturate") == vias.size()
				if all_sat:
					name = "Dynamo"
					formula = EAST_SATURATE
				elif vias.has("Saturate"):
					name = "Bond / Dynamo"
					formula = FORMULA.east + "; before Bond: " + EAST_SATURATE
			out.append({"key": key, "name": name, "formula": formula, "rod": s[0], "cone": s[1], "ok": _both(s[0], s[1])})
	return out


## Mean pad level × 24 over the given sides' pads read; null when none was read. Exact: an int when whole,
## else the float the site's `sum * 24 / n` gives (both are IEEE doubles of small integers).
static func _mean24(pins: Array, sides: Array):
	var sum := 0
	var n := 0
	for p in pins:
		if sides.has(p.side) and p.level != null:
			sum += p.level
			n += 1
	if n == 0:
		return null
	return sum * 24 / n if (sum * 24) % n == 0 else float(sum * 24) / n


## The package. `read`: {kind, lau, shio, R, C, dynamo: {rod, cone}, block} as the reader returns it; R and C
## may be word arrays or parsed views; any of it may be null. The shape of the site's build().
static func build(read: Dictionary) -> Dictionary:
	var r = read.get("R")
	var c = read.get("C")
	if r is Array:
		r = parse_view(r)
	if c is Array:
		c = parse_view(c)
	var dyn: Dictionary = read.get("dynamo") if read.get("dynamo") is Dictionary else {}
	var dyns := {"rod": num(dyn.get("rod")), "cone": num(dyn.get("cone"))}
	# The organism: the LAU's address mod P when there is a LAU (as /identity draws it), else the SHIO's.
	var anchor = read.get("lau") if read.get("lau") else read.get("shio")
	var ent = null
	if anchor is String and (anchor as String).length() == 42:
		ent = str(BigInt.mod_int(BigInt.from_hex(anchor), P))
	var base := QfnPackage.of({"entropy": ent, "address": anchor})
	var pins := []
	var banks := []
	var views := {"Rod": r, "Cone": c}
	for b in QfnPackage.BANKS:
		var side: String = b.side
		var io: Array = IO[side]
		var vals := []
		var names := [["Rod", io[0]], ["Rod", io[1]], ["Cone", io[0]], ["Cone", io[1]]]
		for nm in names:
			if side == "east" and nm[1] == "Dynamo":
				vals.append(dyns[String(nm[0]).to_lower()])
			else:
				vals.append(_field(views[nm[0]], nm[1]))
		var levels := []
		for i in 4:
			var v = vals[i]
			levels.append(null if v == null else (v as int) & 3)
			pins.append({"pin": b.pins[i], "side": side, "pole": names[i][0], "field": names[i][1],
				"dir": "out" if i % 2 else "in", "value": v, "level": levels[i]})
		var any := false
		for v in vals:
			if v != null:
				any = true
		banks.append({"side": side, "bank": b.proc, "pins": b.pins, "akiko": b.akiko, "role": b.role, "family": b.family,
			"verb": b.verb, "call": b.call, "her_call": String(b.get("her_call", "")), "formula": FORMULA[side], "levels": levels, "values": vals,
			"value": "read" if any else null})
	var rotor = _mean24(pins, ["north", "east"])
	var stator = _mean24(pins, ["south", "west"])
	var material = null
	if rotor != null and stator != null:
		material = "platinum" if base.pkg.get("foil", false) else ("gold" if rotor > stator else "copper")
	var l := lanes(r, c, dyns)
	var passed := 0
	var checked := 0
	for x in l:
		if x.ok == true:
			passed += 1
		if x.ok != null:
			checked += 1
	var centre := []
	for f in CENTRE:
		centre.append({"field": f, "rod": _field(r, f), "cone": _field(c, f)})
	var sr = state(r)
	var sc = state(c)
	var st = null if sr == null or sc == null else (sr if sr == sc else "mixed")
	return {
		"material": material if material != null else "copper", "measured": material != null,
		"balance": {"rotor": rotor if rotor != null else 0, "stator": stator if stator != null else 0},
		"anchor": base.anchor, "pkg": base.pkg, "id": base.id, "hexagram": base.hexagram, "edo": null, "gwat": true,
		"banks": banks, "pins": pins, "lanes": l, "centre": centre, "passed": passed, "checked": checked,
		"state": st, "states": {"rod": sr, "cone": sc},
		"all_pass": checked == l.size() and passed == checked,
		"block": read.get("block"), "kind": read.get("kind"), "lau": read.get("lau"), "shio": read.get("shio"),
	}


## A lane by key ("north" … "balance").
static func lane(d: Dictionary, key: String) -> Dictionary:
	for x in d.lanes:
		if x.key == key:
			return x
	return {}
