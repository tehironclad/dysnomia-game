extends TestCase
## WP 15.3: leave a mark: the arrival offer, the compass hint, the wall's moiety marks (LeaveMark).

const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0x00000000000000000000000000000000000003e8"  # 1000


func _line(name: String, aura: String, text: String = "hi") -> Dictionary:
	return {"name": name, "aura": aura, "soul": "1", "text": text, "block": 10, "tx": "0x1", "log_index": 0}


func test_aura_is_the_wallet_mod_motzkin() -> void:
	eq(LeaveMark.aura_of(B), "1000")
	# 0xaa…aa mod 953467954114363, checked against BigInt's own division
	eq(LeaveMark.aura_of(A), "394892867911059", "Python: int('aa'*20, 16) % 953467954114363")
	eq(LeaveMark.aura_of(A), BigInt.to_decimal(BigInt.divmod(BigInt.from_hex(A), BigInt.from_int(Contracts.MOTZKIN_PRIME))[1]))
	check(LeaveMark.aura_of(A).is_valid_int(), LeaveMark.aura_of(A))
	eq(LeaveMark.aura_of(""), "")


func test_the_wall_marks_by_this_qings_board() -> void:
	var board := [{"wallet": B, "hypobar": BigInt.from_int(9), "epibar": BigInt.from_int(2)},
		{"wallet": A, "hypobar": BigInt.from_int(1), "epibar": BigInt.from_int(5)}]
	var sides := LeaveMark.sides_by_aura(board)
	eq(LeaveMark.side_of(_line("bea", "1000"), sides), "raven", "more Hypobar here")
	eq(LeaveMark.side_of(_line("ann", LeaveMark.aura_of(A)), sides), "eagle")
	eq(LeaveMark.side_of(_line("who", "7"), sides), "", "not a known player here: no mark")
	eq(LeaveMark.side_of(_line("site", ""), sides), "", "no Aura and no wallet on the line")
	var site := _line("bea", "")
	site["wallet"] = B.to_upper().replace("0X", "0x")
	eq(LeaveMark.side_of(site, sides), "raven", "a site line: its tx.from wallet, any case")
	eq(LeaveMark.etch_text(_line("bea", "1000", "hello"), "raven"), "■ bea: hello")
	eq(LeaveMark.etch_text(_line("who", "7", "hello"), ""), "who: hello")
	eq(LeaveMark.sides_by_aura([]), {}, "board unread: no marks")


func test_the_offer() -> void:
	var me := {"name": "ann", "aura": "42", "soul": "9", "wallet": A}
	var others := [_line("bea", "1000"), _line("cy", "77")]
	check(LeaveMark.offer(others, true, me, true), "none of the read lines are yours")
	check(not LeaveMark.offer(others + [_line("ann", "42")], true, me, true), "one is yours")
	check(not LeaveMark.offer(others, false, me, true), "the room is not read yet")
	check(not LeaveMark.offer(others, true, me, false), "you can't post")
	check(not LeaveMark.offer(others, true, {"name": "", "aura": "", "soul": "", "wallet": ""}, true), "who you are is unread")
	check(LeaveMark.offer([], true, me, true), "an empty room: be the first")
	check(LeaveMark.offer_text("Ganymede", "T").contains("Ganymede"), "names the place")


func test_the_compass_hint_only_far_away() -> void:
	var places := [{"name": "CORE", "at": Vector2(0, -100), "far_hint": "T post", "far_m": LeaveMark.FAR_M}]
	var far: Array = CompassStrip.layout(places, Vector2(0, 0), 0.0, 800.0, 150.0)
	eq(far[0]["text"], "CORE 100 m · T post")
	var near: Array = CompassStrip.layout(places, Vector2(0, -60), 0.0, 800.0, 150.0)
	eq(near[0]["text"], "CORE 40 m", "close by: the room's door is right there")
	eq(near[0]["name"], "CORE", "the click still walks to the CORE")
