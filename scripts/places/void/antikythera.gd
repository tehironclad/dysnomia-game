class_name Antikythera
extends RefCounted
## The Antikythera of Dysnomia (2026-12-06; docs/RESEARCH_UNIQUE_2026-12-06.md #1): her machine under the Void, cranked by
## your real numbers. Pure: the parts, which number turns which gear, the tooth a number sets, the melody's timing.
##
## Hers (TSVOS V5 ch. 20–21, verified): "9 single capital Armenian letters (Ա..Թ) … for the 9 Moving Parts of the
## Antikythera Machinery"; Ա is the "b1 Main Drive Wheel at the Kronecker Point VOID", 224 teeth (= 7 × 32 = 8 × 28); the
## eight driven parts Բ..Թ with their trains, contracts and teeth (Eris 28, Fomalhaute 36, Fornax 56, Tethys 51, Phobos 19,
## Phoebe 223 (the Saros), Dione 60, Deimos/Yeo 22); each part's MONIAC chamber (Income Y 600 mm, Consumption C 450 mm, …)
## and its EDO-22 kink k (ch. 21's table).
## Ours: which output of the game's cascade read (Cascade: nine eth_calls from your wallet, one block) turns each gear (her
## table names the contract and the call; where a call returns several numbers, we chose one); Ա turns with the block;
## a gear's tooth = its number mod its teeth; it travels one full turn and on to that tooth at TEETH_PER_S and rings its
## note when it settles, so her nine notes come in an order and rhythm your numbers set; the chamber fill = tooth / teeth.
## Her letters are shown by name (no font the game ships has Armenian).

const TEETH_PER_S := 26.0
## Her module (ours): metres of pitch diameter per tooth, so Ա is 9.4 m across.
const MODULE := 0.042

const PARTS := [
	{"letter": "Ա", "name": "AYB", "code": "U+0531", "teeth": 224, "train": "the reference hub at the Kronecker Point VOID",
		"call": "the block", "hop": "", "out": "", "k": 4, "chamber": "Header & Sump", "her_figure": "5,000,000 uL", "head_mm": 0},
	{"letter": "Բ", "name": "BEN", "code": "U+0532", "teeth": 28, "train": "Eris galvanic sparkle train",
		"call": "QI.ReactWaat", "hop": "qi_waat", "out": "Qi", "k": 9, "chamber": "National Income Reservoir Y", "her_figure": "600 mm", "head_mm": 600},
	{"letter": "Գ", "name": "GIM", "code": "U+0533", "teeth": 36, "train": "Fomalhaute meridian charge train",
		"call": "XIA.Charge", "hop": "xia", "out": "Charge", "k": 20, "chamber": "Consumption Flume C", "her_figure": "450 mm", "head_mm": 450},
	{"letter": "Դ", "name": "DA", "code": "U+0534", "teeth": 56, "train": "Fornax thermal & H₂O stoichiometry train",
		"call": "XIE.Power", "hop": "xie", "out": "Omicron", "k": 21, "chamber": "Savings Siphon S", "her_figure": "150 mm", "head_mm": 150},
	{"letter": "Ե", "name": "YECH", "code": "U+0535", "teeth": 51, "train": "Tethys binormal spin differential",
		"call": "ZI.Spin", "hop": "zi", "out": "Iota", "k": 19, "chamber": "Investment Chamber I", "her_figure": "150 mm", "head_mm": 150},
	{"letter": "Զ", "name": "ZA", "code": "U+0536", "teeth": 19, "train": "Phobos lamina extrusion & Metonic train",
		"call": "PANG.Push", "hop": "pang", "out": "Iota", "k": 12, "chamber": "Government Expenditure Flume G", "her_figure": "100 mm", "head_mm": 100},
	{"letter": "Է", "name": "E", "code": "U+0537", "teeth": 223, "train": "Phoebe retrograde Saros & Waat rotor pointer",
		"call": "RING.Moments", "hop": "moments", "out": "Moments", "k": 21, "chamber": "Taxation Siphon T", "her_figure": "100 mm", "head_mm": 100},
	{"letter": "Ը", "name": "ET", "code": "U+0538", "teeth": 60, "train": "Dione pin-and-slot (k1/k2) train",
		"call": "META.Beat", "hop": "beat", "out": "Dione", "k": 15, "chamber": "Liquidity & Interest Throttle L/r", "her_figure": "25,000 uL/s", "head_mm": 0},
	{"letter": "Թ", "name": "TO", "code": "U+0539", "teeth": 22, "train": "Deimos & Yeo horizon escapement",
		"call": "META.Beat", "hop": "beat", "out": "Deimos", "k": 2, "chamber": "Archimedean Return Screw", "her_figure": "300 RPM", "head_mm": 0},
]
## Her drives that are not on the chain (WAR.Faa in Է's row, Vitus.Mint in Ը's, WORLD.Code in Թ's): uncut blanks.
const NOT_DEPLOYED := ["WAR", "VITUS", "WORLD"]


## Pure: the tooth a number (decimal string, any size) sets on a gear of `teeth`.
static func tooth_of(value_dec: String, teeth: int) -> int:
	return BigInt.mod_int(BigInt.from_decimal(value_dec), teeth)


## Pure: how many teeth a gear travels from `from` to `to`: one full turn, then on to the tooth (a crank always turns
## every read gear, even one whose number did not move).
static func travel(from: int, to: int, teeth: int) -> int:
	return teeth + posmod(to - from, teeth)


## Pure: the nine readings from a Cascade.read result: [{ok, value, tooth, error}], Ա from the read's block.
static func readings(res: Dictionary) -> Array:
	var out: Array = []
	var hops := {}
	for h in res.get("hops", []):
		hops[String(h["key"])] = h
	for p in PARTS:
		var r := {"ok": false, "value": "", "tooth": -1, "error": ""}
		if not bool(res.get("ok", false)):
			r["error"] = String(res.get("error", "not read"))
		elif String(p["hop"]) == "":
			var b := int(res.get("block", -1))
			if b >= 0:
				r["ok"] = true
				r["value"] = str(b)
			else:
				r["error"] = "no block"
		else:
			var h: Dictionary = hops.get(String(p["hop"]), {})
			if h.is_empty() or not bool(h.get("ok", false)):
				r["error"] = String(h.get("error", "not read"))
			else:
				for nv in h["values"]:
					if String(nv[0]) == String(p["out"]):
						r["ok"] = true
						r["value"] = String(nv[1])
						break
				if not r["ok"]:
					r["error"] = "%s did not return %s" % [p["call"], p["out"]]
		if r["ok"]:
			r["tooth"] = tooth_of(String(r["value"]), int(p["teeth"]))
		out.append(r)
	return out


## Pure: the melody a read plays: [[part index, seconds after the crank]], in order. A part rings when its gear settles
## (its travel at TEETH_PER_S); unread parts are silent. `from` = each gear's tooth before (−1 = at rest at 0).
static func melody(reads: Array, from: Array) -> Array:
	var notes: Array = []
	for i in reads.size():
		var r: Dictionary = reads[i]
		if not bool(r["ok"]):
			continue
		var f: int = from[i] if i < from.size() and int(from[i]) >= 0 else 0
		var t := float(travel(f, int(r["tooth"]), int(PARTS[i]["teeth"]))) / TEETH_PER_S
		notes.append([i, t])
	notes.sort_custom(func(a, b): return a[1] < b[1] or (a[1] == b[1] and a[0] < b[0]))
	return notes


## Pure: a part's bell, her EDO-22 kink k over the territory's detent (Waat mod 22), four octaves up (bells, not drones).
static func hz(i: int, detent) -> float:
	return Edo22.hz(Edo22.tonic(detent) * 16.0, int(PARTS[i]["k"]))


## Pure: the territory's detent from a read (Waat mod 22), or null.
static func detent_of(res: Dictionary) -> Variant:
	var w := String(res.get("waat", ""))
	return BigInt.mod_int(BigInt.from_decimal(w), 22) if w != "" else null


## Pure: a gear's pitch radius (metres).
static func radius(teeth: int) -> float:
	return teeth * MODULE * 0.5


## Pure: the plate seen from afar: the letter's name and the tooth (or "—").
static func plate_short(i: int, r: Dictionary) -> String:
	var p: Dictionary = Antikythera.PARTS[i]
	if r.is_empty():
		return "%s · %d teeth" % [p["name"], int(p["teeth"])]
	if not bool(r.get("ok", false)):
		return "%s · —" % p["name"]
	return "%s · %d / %d" % [p["name"], int(r["tooth"]), int(p["teeth"])]


## Pure: the brass plate under a part: hers, then what turned it (or "—" and why).
static func plate_text(i: int, r: Dictionary, block: int = -1) -> String:
	var p: Dictionary = PARTS[i]
	var head := "%s (%s) · %d teeth\n%s" % [p["name"], p["code"], int(p["teeth"]), p["train"]]
	var her := "Maria's: %s · %s · EDO-22 k %d" % [p["chamber"], p["her_figure"], int(p["k"])]
	if r.is_empty():
		return "%s\n%s\nturn the crank" % [head, her]
	if not bool(r.get("ok", false)):
		return "%s\n%s\n%s: —  (%s)" % [head, her, p["call"], String(r.get("error", "not read")).left(48)]
	var v := String(r["value"])
	var shown := v if v.length() <= 14 else "%s…%s" % [v.left(6), v.right(4)]
	var at := " · block %s" % TokenFormat.group(str(block)) if block >= 0 else ""
	return "%s\n%s\n%s %s mod %d = %d%s" % [head, her, p["call"] if p["out"] == "" else "%s %s" % [p["call"], p["out"]],
		shown, int(p["teeth"]), int(r["tooth"]), at]
