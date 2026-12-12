extends TestCase
## WP 21.6, crowns up front: what the runner-up needs to pass the leader, the tower's line, your crowns on the HUD.


func _b(n: String) -> PackedInt64Array:
	return BigInt.from_decimal(n)


func test_the_threat_is_the_runner_ups_su() -> void:
	# A crown of 444,789 over a runner-up at 380,000, Ω 63,372: ⌈(444,789 − 380,000 + 1) ÷ 63,372⌉ = 2.
	var t := Crowns.threat(_b("444789"), _b("380000"), _b("63372"))
	eq(String(t["state"]), "ok")
	eq(int(t["su"]), 2)
	eq(Crowns.tower_line(t), "♛ CROWN · a rival needs 2 Su")
	# No runner-up: a newcomer from 0 needs ⌈444,790 ÷ 63,372⌉ = 8.
	eq(int(Crowns.threat(_b("444789"), PackedInt64Array(), _b("63372"))["su"]), 8)


func test_at_omega_zero_no_su_passes_and_unread_is_a_dash() -> void:
	var t := Crowns.threat(_b("53167639"), _b("1"), PackedInt64Array())
	eq(String(t["state"]), "no_fuel")
	eq(Crowns.tower_line(t), "♛ CROWN · no Su passes it (Ω 0)")
	var u := Crowns.threat(_b("5"), null, _b("3"))
	eq(String(u["state"]), "unread", "a failed read of the runner-up is never a 0")
	eq(Crowns.tower_line(u), "♛ CROWN")


func test_your_crowns_most_threatened_first() -> void:
	var crowns := {"0x01": {"mine": _b("1000"), "runner": _b("10")}, "0x02": {"mine": _b("500"), "runner": _b("490")},
		"0x03": {"mine": _b("9"), "runner": _b("1")}, "0x04": {"mine": _b("9"), "runner": null}}
	var om := {"0x01": _b("100"), "0x02": _b("100"), "0x03": PackedInt64Array()}
	var names := {"0x01": "A QING", "0x02": "B QING", "0x03": "C QING", "0x04": "D QING"}
	var r := Crowns.rows(crowns, om, names)
	eq(r.map(func(x): return String(x["address"])), ["0x02", "0x01", "0x03", "0x04"], "1 Su, 10 Su, Ω 0, unread")
	eq(Crowns.hud_line(r), "♛ 4 crowns · nearest threat: B QING, 1 Su")
	eq(Crowns.hud_line([r[0]]), "♛ Your crown at B QING: a rival needs 1 Su")
	eq(Crowns.hud_line([r[2]]), "♛ Your crown at C QING: no Su passes it (Ω 0)")
	eq(Crowns.hud_line([r[3]]), "♛ Your crown at D QING: —")
	eq(Crowns.hud_line([]), "")
	eq(Crowns.row_line(r[3]), "D QING · —")
