class_name CedarBog
extends RefCounted
## Her Cedar Bog Lake in every territory (WP 12.10; study item 4). Pure.
##
## Hers: the model and its start (Gasp4, her GASP IV proof p. 7, after Pritsker) and its four chips (Sun with rays,
## Plant with green blades, Herbivore, Carnivore with a red triangle). Ours, and labelled so:
## - one model year is one Season (100,000 blocks), so the lake runs on the chain's clock, the same for everyone; it
##   starts again from her start each season;
## - each territory's lake begins its season at its own point of her year (`phase`, from the address), so neighbours
##   are not in step;
## - where the kinds live: her plants in the north quarter (❖ Plant), her herbivores and carnivores in the south (▲
##   Animal), the ooze (the bottom, the decomposers' share) in the west (✦ Fungal), her Sun chip in the east (◈ Machine:
##   the model's one input);
## - how many of each stand in the land (`counts`), from the model's cal/cm².
## Nothing here is chain data except the block number it is read at; an unread head (-1) is no lake ({}).

const YEAR_BLOCKS := 100000  ## = Season.SEASON_BLOCKS (copied: tools parse this class)
## Critters per cal/cm² (ours): plants 12–32 → 24–64 tufts; herbivores 0.34–0.84 → 10–25; carnivores 0.40–0.78 → 6–12;
## ooze 0–30 over a season → 0–14 mounds.
const PER := [2.0, 30.0, 15.0, 0.0, 0.5]
const MAX := [80, 32, 16, 0, 14]


## Pure: where in her year this territory's lake starts each season (0..1): the address's last 16 bits.
static func phase(address: String) -> float:
	var a := address.strip_edges().to_lower()
	if a.length() < 6 or not a.substr(a.length() - 4).is_valid_hex_number():
		return 0.0
	return float(a.substr(a.length() - 4).hex_to_int()) / 65536.0


## Pure: the lake at a block: {season, t (years into this season), t0 (her year at the season's start), y [5], sun,
## steps}; {} for an unread head.
static func at(block: int, address: String) -> Dictionary:
	if block < 0:
		return {}
	var season := block / YEAR_BLOCKS
	var into := float(block - season * YEAR_BLOCKS) / YEAR_BLOCKS
	var t0 := phase(address)
	var r := Gasp4.run({"t0": t0, "t1": t0 + into})
	return {"season": season, "t": into, "t0": t0, "y": r["y"], "sun": Gasp4.sun(t0 + into), "steps": r["stats"]["steps"],
		"block": block}


## Pure: how many of each kind stand in the land, from the model's values: [plants, herbivores, carnivores, 0, ooze].
static func counts(y: Array) -> Array:
	var out: Array = []
	for i in 5:
		out.append(clampi(roundi(maxf(0.0, float(y[i])) * PER[i]), 0, MAX[i]))
	return out


## Pure: the station's lines (labelled as her model, never as chain data).
static func describe(lake: Dictionary) -> String:
	if lake.is_empty():
		return "CEDAR BOG LAKE\nher GASP IV model · —"
	var y: Array = lake["y"]
	return "CEDAR BOG LAKE · her GASP IV model (Pritsker)\nseason %d · %.2f yr in · block %d\nsun %.1f · plants %.2f · herbivores %.3f\ncarnivores %.3f · organic %.1f · ooze %.1f cal/cm²" % [
		lake["season"], lake["t"], lake["block"], lake["sun"], y[0], y[1], y[2], y[3], y[4]]
