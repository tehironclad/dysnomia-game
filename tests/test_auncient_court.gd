extends TestCase
## Her Auncient Court in the Void (AuncientCourt): her five LAU bears from twinning_dashboard.html, their seats, the
## turn of the speaker, and the plates ("—" until a curve is read). No network here.

func test_her_five() -> void:
	eq(AuncientCourt.BEARS.size(), 5)
	var roles := []
	for b in AuncientCourt.BEARS:
		roles.append(b["role"])
		check(String(b["lau"]).length() == 42 and String(b["lau"]) == String(b["lau"]).to_lower(), "a LAU address: %s" % b["lau"])
	eq(roles, ["JUDGE BEAR", "WITNESS A", "WITNESS B", "JUROR 1", "JUROR 2"])
	eq(float(AuncientCourt.BEARS[0]["freq"]), 220.0, "her Judge Bear's tone")
	eq(AuncientCourt.ORDER.size(), 5)
	eq(AuncientCourt.ORDER[2], 0, "the Judge sits in the middle")


func test_seats_and_turns() -> void:
	var mid := AuncientCourt.seat_at(2)
	check(absf(mid.x) < 1e-6 and absf(mid.y + AuncientCourt.RADIUS) < 1e-6, "the middle seat is straight back")
	check(AuncientCourt.seat_at(0).x < 0.0 and AuncientCourt.seat_at(4).x > 0.0, "a semicircle, left to right")
	eq(AuncientCourt.speaker_at(0.0), 0)
	eq(AuncientCourt.speaker_at(AuncientCourt.TURN_S * 1.5), 1)
	eq(AuncientCourt.speaker_at(AuncientCourt.TURN_S * 5.2), 0, "round again")


func test_plates() -> void:
	var b: Dictionary = AuncientCourt.BEARS[0]
	var t := AuncientCourt.plate_text(b, {}, "reading")
	check(t.begins_with("JUDGE BEAR") and t.contains("reading its curve"), t)
	check(AuncientCourt.plate_text(b, {}, "failed").ends_with("—"), "a failed read: —")
	var d := {"R": 140, "r": 33, "d": 71, "block": 28230000}
	check(AuncientCourt.plate_text(b, d, "ok").contains("R 140 · r 33 · d 71 · block 28230000"), "the curve's numbers and block")
	var gone := AuncientCourt.plate_text(b, {}, "absent", 28230000)
	check(gone.contains("no contract here on PulseChain") and gone.contains("block 28230000"), gone)
