extends TestCase
## WP 37.1 (LEARNINGS §191): house halls. Addresses made up.

const A := "0xaaaa00000000000000000000000000000000000a"
const B := "0xbbbb00000000000000000000000000000000000b"
const C := "0xcccc00000000000000000000000000000000000c"
const D := "0xdddd00000000000000000000000000000000000d"
const E := "0xeeee00000000000000000000000000000000000e"
const F := "0xffff00000000000000000000000000000000000f"
const Q1 := "0x1111000000000000000000000000000000000001"
const Q2 := "0x2222000000000000000000000000000000000002"


func _ln(w: String, b: int, t: String) -> Dictionary:
	return {"wallet": w, "block": b, "log_index": 0, "text": t}


func _houses() -> Dictionary:
	# Night Owls stands (A, B, C); Moth Choir has two (D, E): it does not stand; F chose Raven
	return Houses.replay([_ln(A, 1, "⚑ house Night Owls"), _ln(B, 2, "⚑ join Night Owls"), _ln(C, 3, "⚑ join Night Owls"),
		_ln(D, 4, "⚑ house Moth Choir"), _ln(E, 5, "⚑ join Moth Choir"), _ln(F, 6, "⚑ join raven")])


func test_members_of_standing_houses_hang_their_arms() -> void:
	var r := _houses()
	var th := HouseHalls.tower_houses(r, [A, D, F, B])
	var nk := Houses.PREFIX + Houses.key_of("Night Owls")
	eq(th, {A: nk, B: nk}, "a house that does not stand hangs nothing; a moiety is no house")


func test_the_hall_is_the_house_with_most_members_here() -> void:
	var r := _houses()
	var h := HouseHalls.hall_of(r, [F, B, D, A])
	eq(h["key"], Houses.key_of("Night Owls"))
	eq(h["members"], [B, A], "in the board's order")
	eq(int(h["count"]), 2)
	eq(int(h["of"]), 3)
	eq(HouseHalls.sign(h), ["HALL OF NIGHT OWLS", "2 of its 3 members raise towers here"])
	eq(HouseHalls.hall_of(r, [A, D]), {}, "one member is a tower, not a hall")
	eq(HouseHalls.sign({}), ["", ""])


func test_a_tie_at_the_top_makes_no_hall() -> void:
	var r := Houses.replay([_ln(A, 1, "⚑ house Night Owls"), _ln(B, 2, "⚑ join Night Owls"), _ln(C, 3, "⚑ join Night Owls"),
		_ln(D, 4, "⚑ house Iron Tide"), _ln(E, 5, "⚑ join Iron Tide"), _ln(F, 6, "⚑ join Iron Tide")])
	eq(HouseHalls.hall_of(r, [A, B, D, E]), {}, "two and two: contested ground")
	eq(HouseHalls.hall_of(r, [A, B, C, D, E])["key"], Houses.key_of("Night Owls"))


func test_halls_over_the_moon() -> void:
	var r := _houses()
	var towns := {A: {Q1: true, Q2: true}, B: {Q1: true}, C: {Q2: true}, D: {Q1: true}}
	var hs := HouseHalls.halls(r, towns)
	eq(hs.map(func(h): return [h["qing"], int(h["count"])]), [[Q1, 2], [Q2, 2]])
	var nm := func(q): return "Q" + String(q).substr(2, 1)
	eq(HouseHalls.line_for(Houses.key_of("Night Owls"), hs, nm), "halls: Q1 (2), Q2 (2)")
	eq(HouseHalls.line_for(Houses.key_of("Moth Choir"), hs, nm), "")
