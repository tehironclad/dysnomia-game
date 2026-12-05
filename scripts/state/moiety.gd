class_name Moiety
extends RefCounted
## Raven and Eagle, her two moieties (WP 12.7, 2026-12-05). Her two constitutions in the tsfi/2 notebook (the Tlingit
## Yéil / Raven "Black" and Ch'áak' / Eagle "Red") and her glossary markers: ■ Raven, Black, is the communal stator
## (QING, XIE.Omega, YUE.Hypobar, "Group I BlackAct"); ◆ Eagle, Red, is the personal rotor (GWAT, XIE.Omicron,
## YUE.Epibar, "Group II RedDeuteronomy").
##
## A player's side is the one their own bars lean to (ours): more Hypobar than Epibar, ■ Raven; more Epibar, ◆ Eagle;
## equal, neither; unread, null (shown "—", never a side). Over every QING for the player themselves (Session.bars);
## at one QING for anyone on its board (its row's two bars here: territory state, the same for every viewer).
## Exact: BigInt compares, never floats.

const RAVEN := "raven"
const EAGLE := "eagle"
const GLYPH := {"raven": "■", "eagle": "◆"}
const TITLE := {"raven": "Raven", "eagle": "Eagle"}
const WHAT := {"raven": "communal · Hypobar", "eagle": "personal · Epibar"}
## Her colours: the platinum of her stator foil for Raven's black (black reads as nothing on a night ground), her
## ruby foil for Eagle's red.
const COLOR := {"raven": Color("#b8c4db"), "eagle": Color("#db2e5c")}

## The sides seen on this territory's board: wallet (lower case) → side. BarColumns fills it from its rows (territory
## state); name tags read it.
static var here: Dictionary = {}
static var version := 0  ## bumped whenever `here` is refilled


## Pure: the side two bars lean to: RAVEN, EAGLE or "" (equal; nothing on either).
static func side(hypo: PackedInt64Array, epi: PackedInt64Array) -> String:
	var c := BigInt.cmp(hypo, epi)
	if c > 0:
		return RAVEN
	if c < 0:
		return EAGLE
	return ""


## Pure: a player's side over all their bars ({qing: [Hypobar, Epibar]}, read at `block`); null when not read.
static func of_bars(bars: Dictionary, block: int):
	if block <= 0:
		return null
	var h := BigInt.from_int(0)
	var e := BigInt.from_int(0)
	for q in bars:
		var v: Array = bars[q]
		h = BigInt.add(h, v[0])
		e = BigInt.add(e, v[1])
	return {"side": side(h, e), "hypo": h, "epi": e, "block": block}


## "■ Raven" / "◆ Eagle" / "even" / "—".
static func label(s) -> String:
	if s == null:
		return "—"
	if String(s) == "":
		return "even"
	return "%s %s" % [GLYPH[s], TITLE[s]]


static func glyph(s) -> String:
	return String(GLYPH.get(String(s), "")) if s != null else ""


static func color(s, fallback: Color = Color(0.7, 0.72, 0.78)) -> Color:
	return COLOR.get(String(s), fallback) if s != null else fallback


## Pure: how many of each side stand on a board ([{hypobar, epibar}]): {raven, eagle, even}.
static func tally(board: Array) -> Dictionary:
	var t := {"raven": 0, "eagle": 0, "even": 0}
	for r in board:
		var s := side(r["hypobar"], r["epibar"])
		t[s if s != "" else "even"] += 1
	return t
