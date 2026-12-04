extends TestCase
## Where Explore lands (LivelyPick) and the look picker's pure parts.

const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const C := "0x3333333333333333333333333333333333333333"

var all := [{"address": A, "name": "Alpha"}, {"address": B, "name": "Beta"}, {"address": C, "name": "Gamma"}]


func test_counts_sum_places_into_their_qing_and_ignore_unknown() -> void:
	var known := {A: 0, B: 1}
	var c := LivelyPick.counts([{"room": A, "players": 2}, {"room": A + "/arcade", "players": 3},
		{"room": B, "players": 4}, {"room": "0xdead", "players": 9}, {"room": C + "/pub", "players": 7}, "junk"], known)
	eq(c, {A: 5, B: 4})


func test_pick_prefers_the_most_players() -> void:
	var p := LivelyPick.pick([{"room": B, "players": 1}, {"room": A + "/arcade", "players": 2}, {"room": A, "players": 1}], all, [], 3)
	eq(p["address"], A)
	eq(p["players"], 3)
	eq(p["why"], "3 players online now")
	eq(p["name"], "Alpha")
	var one := LivelyPick.pick([{"room": B.to_upper(), "players": 1}], all, [], 0)
	eq(one["address"], B, "room keys compare lowercase")
	eq(one["why"], "1 player online now")


func test_pick_falls_back_to_developed_then_any() -> void:
	var dev := [{"i": 2, "tier": 3, "address": C}]
	var p := LivelyPick.pick([], all, dev, 5)
	eq(p["address"], C)
	eq(p["players"], 0)
	check(String(p["why"]).begins_with("developed · "), p["why"])
	var q := LivelyPick.pick([{"room": "0xunknown", "players": 50}], all, [], 1)
	eq(q["address"], B, "rng 1 of 3: any")
	eq(q["why"], "a QING at random")
	eq(LivelyPick.pick([], [], [], 0), {})


func test_look_swatches() -> void:
	for k in Outfits.KINDS:
		var sw := LookPicker.swatches(k)
		eq(sw.size(), 3, k)
		for c in sw:
			check(c is Color, "a colour")
	eq(LookPicker.VISITOR, "visitor")
	check(LookPicker.key() == "visitor" or LookPicker.key().begins_with("0x"), "the key is the wallet or the visitor")
