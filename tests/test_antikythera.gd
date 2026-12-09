extends TestCase
## Her Antikythera (Antikythera, AntikytheraMachine's rules): her nine parts and teeth, the tooth a number sets, the
## readings from a cascade read ("—" for a hop that failed), the melody's order, the bells' pitches, the layout. No network.


func test_her_nine_parts() -> void:
	eq(Antikythera.PARTS.size(), 9)
	var teeth := []
	var k := []
	for p in Antikythera.PARTS:
		teeth.append(int(p["teeth"]))
		k.append(int(p["k"]))
	eq(teeth, [224, 28, 36, 56, 51, 19, 223, 60, 22], "her teeth (TSVOS V5 ch. 20)")
	eq(k, [4, 9, 20, 21, 19, 12, 21, 15, 2], "her EDO-22 kinks (V5 ch. 21)")
	eq(String(Antikythera.PARTS[0]["code"]), "U+0531")
	eq(String(Antikythera.PARTS[8]["code"]), "U+0539")
	eq(224, 7 * 32, "her b1 = 7 × 32")
	eq(224, 8 * 28, "= 8 × 28")
	eq(Antikythera.NOT_DEPLOYED, ["WAR", "VITUS", "WORLD"])


func test_teeth_from_big_numbers() -> void:
	eq(Antikythera.tooth_of("0", 224), 0)
	eq(Antikythera.tooth_of("225", 224), 1)
	# A 240-bit number never becomes a float: checked against the same sum done in BigInt by hand (2^240 mod 223).
	var big := BigInt.to_decimal(BigInt.pow2(240))
	var want := 1
	for i in 240:
		want = (want * 2) % 223
	eq(Antikythera.tooth_of(big, 223), want)
	eq(Antikythera.travel(5, 5, 28), 28, "a full turn even when the number did not move")
	eq(Antikythera.travel(27, 2, 28), 28 + 3)


func _res() -> Dictionary:
	return {"ok": true, "block": 28230001, "waat": "45", "hops": [
		{"key": "qi_soul", "ok": true, "values": [["Qi", "7"]]},
		{"key": "qi_waat", "ok": true, "values": [["Qi", "29"]]},
		{"key": "mai", "ok": true, "values": [["Mai", "3"]]},
		{"key": "xia", "ok": true, "values": [["Charge", "1000"]]},
		{"key": "xie", "ok": true, "values": [["Charge", "1"], ["Omicron", "57"], ["Omega", "2"]]},
		{"key": "zi", "ok": false, "values": [], "error": "reverted: no"},
		{"key": "pang", "ok": true, "values": [["Iota", "20"], ["Omicron", "1"], ["Eta", "1"], ["Omega", "1"], ["Charge", "1"]]},
		{"key": "beat", "ok": true, "values": [["Dione", "61"], ["Charge", "1"], ["Deimos", "23"], ["Yeo", "4"]]},
		{"key": "moments", "ok": true, "values": [["Moments", "224"]]},
	]}


func test_readings_from_a_cascade() -> void:
	var r := Antikythera.readings(_res())
	eq(r.size(), 9)
	eq(int(r[0]["tooth"]), 28230001 % 224, "Ա: the block")
	eq(int(r[1]["tooth"]), 1, "Բ: QI.ReactWaat 29 mod 28")
	eq(int(r[2]["tooth"]), 1000 % 36)
	eq(int(r[3]["tooth"]), 1, "Դ: XIE.Power's Omicron 57 mod 56")
	check(not r[4]["ok"] and String(r[4]["error"]).contains("reverted"), "Ե: its hop failed, its gear stays")
	eq(int(r[5]["tooth"]), 1, "Զ: PANG.Push Iota 20 mod 19")
	eq(int(r[6]["tooth"]), 1, "Է: RING.Moments 224 mod 223")
	eq(int(r[7]["tooth"]), 1, "Ը: META.Beat Dione 61 mod 60")
	eq(int(r[8]["tooth"]), 1, "Թ: META.Beat Deimos 23 mod 22")
	var none := Antikythera.readings({"ok": false, "error": "no LAU"})
	check(none.all(func(x): return not x["ok"] and x["error"] == "no LAU"), "nothing read: every gear still, and why")


func test_the_melody() -> void:
	var reads := Antikythera.readings(_res())
	var m := Antikythera.melody(reads, [])
	eq(m.size(), 8, "eight of nine read (Ե failed: silent)")
	for i in range(1, m.size()):
		check(float(m[i][1]) >= float(m[i - 1][1]), "in time order")
	eq(int(m[0][0]), 5, "Զ (19 teeth, one on) settles first")
	check(absf(float(m[0][1]) - 20.0 / Antikythera.TEETH_PER_S) < 1e-6, "a full turn and one tooth")
	eq(Antikythera.detent_of(_res()), 45 % 22)
	eq(Antikythera.detent_of({}), null)
	var a := Antikythera.hz(8, 1)
	var b := Antikythera.hz(0, 1)
	check(absf(b / a - pow(2.0, 2.0 / 22.0)) < 1e-6, "her kinks are steps of 22: Ա (k 4) two steps over Թ (k 2)")


func test_plates() -> void:
	var t := Antikythera.plate_text(1, {})
	check(t.begins_with("BEN (U+0532) · 28 teeth") and t.contains("turn the crank") and t.contains("600 mm"), t)
	var bad := Antikythera.plate_text(4, {"ok": false, "error": "reverted: no"})
	check(bad.contains("ZI.Spin: —"), bad)
	var good := Antikythera.plate_text(3, {"ok": true, "value": "57", "tooth": 1}, 28230001)
	check(good.contains("XIE.Power Omicron 57 mod 56 = 1 · block 28,230,001"), good)


func test_the_layout_holds_together() -> void:
	# Built headless: the wheels, their chambers and the lift stand clear of one another, and inside the deck.
	var m := AntikytheraMachine.new()
	m.build()
	var n := Antikythera.PARTS.size()
	for i in n:
		var ri := Antikythera.radius(int(Antikythera.PARTS[i]["teeth"])) + Antikythera.MODULE
		var ci: Vector2 = m.centres[i]
		check(ci.length() + ri < AntikytheraMachine.DECK_R, "%s stands over the deck" % Antikythera.PARTS[i]["name"])
		for j in range(i + 1, n):
			var rj := Antikythera.radius(int(Antikythera.PARTS[j]["teeth"])) + Antikythera.MODULE
			check(ci.distance_to(m.centres[j]) > ri + rj, "%s and %s do not cut into each other" % [Antikythera.PARTS[i]["name"], Antikythera.PARTS[j]["name"]])
		var lc := m.lift_centre()
		check(ci.distance_to(Vector2(lc.x, lc.z)) > ri + AntikytheraMachine.LIFT_PAD_R + 0.2, "the lift passes %s" % Antikythera.PARTS[i]["name"])
	var hub_r := Antikythera.radius(224)
	var saros_r := Antikythera.radius(223)
	var gap: float = (m.centres[0] as Vector2).distance_to(m.centres[6]) - hub_r - saros_r
	check(gap > 2.0 * Antikythera.MODULE and gap < 0.5, "her 224 and 223 nearly touch: %.2f m" % gap)
	var hx := m.lift.inner.x * 0.5 + 0.22
	check(Vector2(hx, hx).length() <= AntikytheraMachine.LIFT_PAD_R, "LIFT_PAD_R reaches the shaft's corners")
	m.free()


func test_short_plates() -> void:
	eq(Antikythera.plate_short(1, {}), "BEN · 28 teeth")
	eq(Antikythera.plate_short(1, {"ok": true, "tooth": 26}), "BEN · 26 / 28")
	eq(Antikythera.plate_short(4, {"ok": false}), "YECH · —")
