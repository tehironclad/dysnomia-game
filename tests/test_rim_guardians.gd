extends TestCase
## Her eight Srung-ma on the rim (RimGuardians): her pairs and strokes, where they stand, the waking rule (both pins lit;
## unread pins never guessed; a hollow north bank), the loop. No network.


func test_her_eight() -> void:
	eq(RimGuardians.GUARDIANS.size(), 8)
	var strokes := RimGuardians.GUARDIANS.map(func(g): return g["stroke"])
	eq(strokes, ["Gzhi", "Skor", "Bkag", "Gcud", "Khyil", "Gul", "Phye", "Khor"])
	var jp := RimGuardians.GUARDIANS.map(func(g): return g["jp"])
	eq(jp, ["Sue", "Mawa", "Tome", "Yori", "Maki", "Furi", "Ake", "Megu"])
	eq(RimGuardians.pins_of(0), [1, 2])
	eq(RimGuardians.pins_of(7), [15, 16])
	eq(RimGuardians.side_of(2), "east", "pins 5 & 6")
	eq(RimGuardians.side_of(6), "west", "pins 13 & 14")


func test_where_they_stand() -> void:
	for k in 8:
		var s := RimGuardians.spot_of(k)
		check(absf(s.length() - Vector2(QfnBody.PAD_C, 25.3 * QfnBody.U).length()) < 0.01, "between two pads, on the rim")
		eq(QfnQuarters.quarter_of(s), RimGuardians.side_of(k), "in its own bank's quarter")
		for g in [GarageSite.AT, Vector2.ZERO, LedgerFront.AT, ArcadeFront.AT]:
			check(s.distance_to(g) > 20.0, "clear of the Core's buildings")
	eq(RimGuardians.keep_out().size(), 8)


func _pkg(levels: Dictionary, gwat := true) -> Dictionary:
	var banks: Array = []
	for side in ["north", "east", "south", "west"]:
		banks.append({"side": side, "levels": levels.get(side)})
	return {"banks": banks, "gwat": gwat}


func test_waking() -> void:
	var p := _pkg({"north": [1, 2, 0, 3], "east": [3, 3, 1, 0], "south": null, "west": [2, 1, 1, 1]})
	eq(String(RimGuardians.wake(p, 0)["state"]), "awake", "pins 1 & 2 both lit")
	eq(String(RimGuardians.wake(p, 1)["state"]), "asleep", "pin 3 at level 0")
	check(String(RimGuardians.wake(p, 1)["why"]).contains("pin 3"), RimGuardians.wake(p, 1)["why"])
	eq(String(RimGuardians.wake(p, 3)["state"]), "asleep", "pin 8 at 0")
	eq(String(RimGuardians.wake(p, 4)["state"]), "unread", "the south bank was not read: never guessed")
	check(String(RimGuardians.wake(p, 4)["why"]).contains("—"), "says —")
	eq(String(RimGuardians.wake(_pkg({"north": [3, 3, 3, 3]}, false), 0)["state"]), "hollow", "GWAT() 0: the north bank is hollow")
	check(RimGuardians.plate(0, RimGuardians.wake(p, 0)).begins_with("GZHI · Sue (Set · Seat)"), RimGuardians.plate(0, RimGuardians.wake(p, 0)))


func test_the_loop() -> void:
	var o: Array = []
	var closed := false
	for k in [3, 1, 0, 2, 4, 5, 6, 7]:
		var r := RimGuardians.after_stroke(o, k)
		o = r["order"]
		closed = r["closed"]
	check(closed, "all eight, ending at Khor: closed")
	var r2 := RimGuardians.after_stroke([0, 1, 2, 3, 4, 5, 7], 6)
	check(not r2["closed"], "all eight but ending at Phye: not yet")
	var r3 := RimGuardians.after_stroke(r2["order"], 7)
	check(r3["closed"], "then Khor again: closed")
	eq(RimGuardians.after_stroke([1, 2], 1)["order"], [2, 1], "a repeat moves to the end, no duplicates")
