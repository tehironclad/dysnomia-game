extends TestCase
## Life by your contracts (WP 20.8): her instar ladder on the wagon (Instars), her brood #28–#35 (Brood) and her mineral
## cabinet (MineralCabinet). RING.Eta() as the node answered it from three wallets (tests/golden/instars.json).

var fx := {}


func _init() -> void:
	var f := FileAccess.open("res://tests/golden/instars.json", FileAccess.READ)
	fx = JSON.parse_string(f.get_as_text())


func _eta(key: String) -> Dictionary:
	return Instars.eta_of(Rpc.classify(HTTPRequest.RESULT_SUCCESS, 200, String(fx[key]["body"]).to_utf8_buffer()))


func _wagon(states: Array, st := "stuck") -> Dictionary:
	var ws: Array = []
	for i in 4:
		ws.append({"key": Wagon.KEYS[i], "name": Wagon.SHORT[Wagon.KEYS[i]], "state": states[i]})
	return {"state": st, "wheels": ws, "block": 28264275}


func test_eta_as_the_node_answered() -> void:
	var a := _eta("test_wallet")
	eq(a["state"], "answers")
	eq(a["phoebe"], "14")
	eq(a["iota"], "650033594608286909")
	eq(a["chao"], "18916093888260111307", "past 2^63: never a float")
	eq(a["charge"], "8335878263494029772")
	var b := _eta("pp4000_owner")
	eq(b["state"], "answers")
	eq([b["iota"], b["chao"], b["charge"]], ["8635206191383425", "1", "1"])
	var c := _eta("no_lau")
	eq(c["state"], "reverts")
	eq(c["why"], "NotStarted")
	eq(Instars.eta_of({})["state"], "unread")
	eq(Instars.eta_of(Rpc.classify(HTTPRequest.RESULT_SUCCESS, 503, PackedByteArray()))["state"], "unread", "no answer is never a revert")
	var z := Instars.eta_of({"ok": true, "result": "0x" + "0".repeat(63) + "e" + "0".repeat(64) + "0".repeat(63) + "1" + "0".repeat(63) + "1"})
	eq(z["state"], "zero")
	check(String(z["why"]).contains("Iota is 0"), z["why"])


func test_her_ladder() -> void:
	eq(Instars.RATIO, 1.26)
	check(absf(pow(Instars.RATIO, 3) - 2.0) < 0.001, "1.26³ ≈ 2: the volume doubles")
	var none := Instars.of({"state": "no-wallet", "wheels": []}, {}, null)
	eq(none["stage"], -1)
	var two := Instars.of(_wagon(["sound", "cracked", "sound", "off"]), {}, null)
	eq(two["stage"], 2)
	eq(two["floor"], false)
	eq((two["shells"] as Array).map(func(s): return s["shell"]), ["moulted", "split", "moulted", "bare"])
	eq((two["shells"] as Array).map(func(s): return s["hers"]), ["Fomalhaute", "Fornax", "Tethys", "Eris"], "she names Eris where the game has qZů")
	check(String(two["line"]).begins_with("Your insect: L2 · ×1.59 (2 moults at her 1.26)"), two["line"])
	check(String(two["line"]).contains("split shell: Fornax"), two["line"])
	var grey := Instars.of(_wagon(["sound", "grey", "sound", "sound"]), {}, null)
	eq([grey["stage"], grey["floor"]], [3, true])
	check(String(grey["line"]).begins_with("Your insect: at least L3"), grey["line"])
	# All four sound: the chrysalis only with Eta's answer; the imago only with a proven Beat.
	var four := _wagon(["sound", "sound", "sound", "sound"], "ready")
	eq(Instars.of(four, {}, null)["stage"], 4)
	check(String(Instars.of(four, {}, null)["line"]).contains("chrysalis: — (RING.Eta() not read"))
	eq(Instars.of(four, _eta("no_lau"), null)["stage"], 4)
	check(String(Instars.of(four, _eta("no_lau"), null)["line"]).contains("reverts (NotStarted)"))
	var ch := Instars.of(four, _eta("test_wallet"), null)
	eq([ch["stage"], ch["name"]], [5, "L5 · chrysalis"])
	var im := Instars.of(four, _eta("test_wallet"), {"tx": "0xabcdef0123456789", "block": 28000000})
	eq([im["stage"], im["name"]], [6, "L6 · imago"])
	check(String(im["line"]).contains("GWAT.Gwat() is not deployed"), im["line"])
	eq(Instars.of(_wagon(["sound", "sound", "off", "sound"]), _eta("test_wallet"), {"tx": "0x1"})["stage"], 3, "no chrysalis without all four")


func test_her_brood() -> void:
	eq((Brood.MEMBERS as Array).map(func(m): return int(m["n"])), [28, 29, 30, 31, 32, 33, 34, 35])
	eq((Brood.MEMBERS as Array).map(func(m): return String(m["contract"])), ["LAU", "YUE", "QING", "GWAT", "LAU", "YUE", "QING", ""])
	eq(Brood.PERMILLE, [180, 380, 620, 820, 950, 1000])
	eq(Brood.stage_of(null, Brood.FOURFOLD), -1, "unread is no stage, never E0")
	eq(Brood.stage_of(0, Brood.FOURFOLD), 0)
	eq(Brood.stage_of(17, Brood.FOURFOLD), 3)
	eq(Brood.stage_of(300, Brood.FOURFOLD), 5)
	eq(Brood.stage_of(3, Brood.DOUBLING), 2)
	# Nothing read: every living member "—", the nymph dark, no crown.
	var b0 := Brood.of({})
	eq(b0["alive"], 0)
	eq(b0["crown"], false)
	for e in b0["members"]:
		if int(e["n"]) == 31:
			eq(e["dark"], true)
			check(Brood.row_line(e).contains("dark: GWAT is not deployed"))
		elif int(e["n"]) != 35:
			eq(e["stage"], -1)
			check(Brood.row_line(e).contains("— ("), Brood.row_line(e))
	# Real-shaped facts: a LAU, a YUE, three QINGs' bars, 17 mints over 5 days, a best run of 3, 2 of her tokens.
	var f := {"has_lau": true, "has_yue": true, "firsts": {"room": true, "fuel": false, "fair": null, "basilica": true, "do": false},
		"moves_block": 28264000, "mints": 17, "days": 5, "streak": 3, "complete": false, "record_block": 28264100,
		"bars": 3, "bars_block": 28264200, "her_tokens": 2, "tokens_partial": false, "tokens_block": 28264275}
	var b := Brood.of(f)
	var by := {}
	for e in b["members"]:
		by[int(e["n"])] = e
	eq([by[28]["stage"], by[28]["floor"]], [2, true], "two firsts found, one unread: at least E2")
	eq([by[29]["stage"], by[29]["floor"]], [2, true], "5 days on the fourfold steps; the scan stopped early")
	eq(by[30]["stage"], 2)
	eq(by[32]["stage"], 2)
	eq(by[33]["stage"], 3)
	eq(by[33]["stage"], Larva.stage_for(17, true), "#33 is the larva: the same stage")
	eq(by[34]["stage"], 2)
	eq(by[30]["permille"], 620)
	eq(Brood.row_line(by[30]), "#30 silkworm · QING · E2 (620‰) · 3 QINGs · YUE.Bar(QING), block 28,264,200")
	eq(b["alive"], 6)
	eq(b["crown"], false)
	# The crown: the six living members read and all at E5 (no floor).
	var top := {"has_lau": true, "has_yue": true, "firsts": {"room": true, "fuel": true, "fair": true, "basilica": true, "do": true},
		"mints": 256, "days": 300, "streak": 16, "complete": true, "bars": 16, "bars_block": 1, "her_tokens": 16, "tokens_block": 1}
	var c := Brood.of(top)
	eq(c["crown"], true)
	eq(c["members"][7]["stage"], 5)
	top["complete"] = false
	eq(Brood.of(top)["crown"], false, "a floor is not E5")


func test_her_cabinet() -> void:
	var none := MineralCabinet.of(null, {}, -1)
	eq(none.map(func(d): return d["state"]), ["unread", "unread", "unread", "dark"])
	var ps := PlayerState.new()
	ps.wallet = "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"
	ps.lau = "0x5e3f81d3e6b0f04bbb1e4ba1d6f2b8b3d0e0c001"
	ps.yue = ""
	ps.block = 28264275
	var d := MineralCabinet.of(ps, {"0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634": {}}, 28264200,
		{"0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634": "TEST QING"})
	eq(d.map(func(x): return x["state"]), ["lit", "shut", "lit", "dark"], "a LAU, no YUE yet, a bar, GWAT")
	check(MineralCabinet.line_of(d[2]).begins_with("3 · QING · Kupfer-Vitriol (#19238971, Z 29 Cu, 36 % water) · your bar at TEST QING (1 QING)"), MineralCabinet.line_of(d[2]))
	eq(MineralCabinet.line_of(d[3]), "4 · 骨GWAT · Eisen-Vitriol (#19238972, Z 26 Fe, 45.4 % water) · GWAT not deployed")
	eq(MineralCabinet.of(ps, {}, 28264200)[2]["state"], "shut")
