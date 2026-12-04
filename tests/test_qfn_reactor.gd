extends TestCase
## QfnReactor: the author's QFN-16 pin map on real reactor pairs (LEARNINGS §37), against the site's own
## lib/qfn-reactor.js build() (tests/golden/qfn_reactor.json, `node tools/golden/qfn_reactor.js
## <entropy-ai-pulse>`). The fixtures are live SHA.View() / SHA.Dynamo() reads (PulseChain, 2026-12-03):
## Fornax (YI.Psi), the Shio on the author's own LAU, Fomalhaute and Eris (YANG.Rho()).

const QR := preload("res://scripts/qfn/qfn_reactor.gd")
const GOLDEN := "res://tests/golden/qfn_reactor.json"


func _golden() -> Array:
	var g = load_json(GOLDEN)
	return g.cases if g != null else []


func _case(label: String) -> Dictionary:
	for c in _golden():
		if c.label == label:
			return c
	fail("no golden case " + label)
	return {}


## A golden number (decimal string, null, or a JSON float for small ones) next to ours.
static func _same(ours, want) -> bool:
	if want == null or ours == null:
		return want == null and ours == null
	if want is String:
		return ours is int and str(ours) == want
	return float(ours) == float(want)


func _side_eq(ours: Dictionary, want: Dictionary, tag: String) -> void:
	check(ours.ok == want.ok, "%s ok %s vs %s" % [tag, str(ours.ok), str(want.ok)])
	check(_same(ours.want, want.want), "%s want %s vs %s" % [tag, str(ours.want), str(want.want)])
	check(_same(ours.got, want.got), "%s got %s vs %s" % [tag, str(ours.got), str(want.got)])
	eq(ours.get("via"), want.get("via"), tag + " via")
	eq(ours.has("error"), want.has("error"), tag + " error")
	eq(ours.get("wrong", []), want.get("wrong", []), tag + " wrong")


func test_matches_site_golden_exactly() -> void:
	var cases := _golden()
	check(cases.size() >= 14, "golden has its cases (%d)" % cases.size())
	for c in cases:
		var i: Dictionary = c["in"]
		var w: Dictionary = c.out
		var tag: String = c.label
		var d: Dictionary = QR.build({"kind": i.kind, "lau": i.get("lau"), "shio": i.shio, "R": i.R, "C": i.C, "dynamo": i.dynamo})
		eq(d.id, w.id, tag + " id")
		eq(d.pkg.name, w.name, tag + " organism")
		eq(d.material, w.material, tag + " material")
		eq(d.measured, w.measured, tag + " measured")
		check(_same(d.balance.rotor, w.rotor), "%s rotor %s vs %s" % [tag, str(d.balance.rotor), str(w.rotor)])
		check(_same(d.balance.stator, w.stator), "%s stator %s vs %s" % [tag, str(d.balance.stator), str(w.stator)])
		eq(d.anchor, w.anchor, tag + " anchor")
		check(_same(d.hexagram, w.hexagram), tag + " hexagram")
		eq(d.passed, int(w.passed), tag + " passed")
		eq(d.checked, int(w.checked), tag + " checked")
		eq(d.state, w.state, tag + " state")
		eq(d.states, w.states, tag + " states")
		eq(d.pins.size(), 16, tag + " sixteen pins")
		for k in 16:
			var p: Dictionary = d.pins[k]
			var wp: Dictionary = w.pins[k]
			eq(p.pin, int(wp.pin), tag + " pin order")
			eq("%s %s %s %s" % [p.side, p.pole, p.field, p.dir], "%s %s %s %s" % [wp.side, wp.pole, wp.field, wp.dir], tag + " pin map")
			check(_same(p.value, wp.value), "%s pin %d value" % [tag, p.pin])
			check(_same(p.level, wp.level), "%s pin %d level" % [tag, p.pin])
		eq(d.lanes.size(), w.lanes.size(), tag + " eight checks")
		for k in d.lanes.size():
			var l: Dictionary = d.lanes[k]
			var wl: Dictionary = w.lanes[k]
			eq(l.key, wl.key, tag + " lane order")
			eq(l.name, wl.name, tag + " lane name")
			check(l.ok == wl.ok, "%s lane %s ok %s vs %s" % [tag, l.key, str(l.ok), str(wl.ok)])
			if wl.has("rod"):
				_side_eq(l.rod, wl.rod, "%s %s rod" % [tag, l.key])
				_side_eq(l.cone, wl.cone, "%s %s cone" % [tag, l.key])
			if wl.has("diff"):
				eq(l.diff, wl.diff, tag + " balance diff")
		for k in 3:
			eq(d.centre[k].field, w.centre[k].field)
			check(_same(d.centre[k].rod, w.centre[k].rod), tag + " centre")


func test_live_reactors_pass_every_check() -> void:
	for label in ["fornax", "her_lau", "fomalhaute", "eris"]:
		var i: Dictionary = _case(label)["in"]
		var d: Dictionary = QR.build(i)
		eq(d.passed, 8, label + ": all eight checks pass")
		check(d.all_pass, label)
		eq(d.state, "bonded", label + " is bonded")
		eq(QR.lane(d, "west").rod.via, "shared key", label + ": Bond zeroes Pole, so the shared key")
		eq(QR.lane(d, "east").rod.via, "Bond", label)
	var sat: Dictionary = QR.build(_case("saturated")["in"])
	eq(sat.state, "saturated", "a player's pair before Bond")
	eq(sat.passed, 8, "all eight checks pass before Bond too")
	eq(QR.lane(sat, "east").name, "Dynamo", "the east lane checks Saturate's Dynamo")
	eq(QR.lane(sat, "east").rod.via, "Saturate")
	eq(QR.lane(sat, "west").rod.via, "Pole", "Pole is set before Bond")
	var deg: Dictionary = QR.build(_case("degenerate")["in"])
	eq(QR.lane(deg, "centre").ok, false, "a degenerate pair on chain (Base 1) fails Foundation")
	eq(deg.state, "mixed")
	var her: Dictionary = QR.build(_case("her_lau")["in"])
	eq(her.id + " " + her.pkg.name + " " + her.material, "QFN-04 Coscinodiscus copper", "her LAU's package (as /identity)")
	eq(her.pins[5].value, 681454955760012, "pin 6 = Rod.Dynamo")
	check(her.pins[4].value > QR.P, "her Element exceeds P: a modulus of its own")


func test_mulmod_exact() -> void:
	var p: int = QR.P
	eq(QR.mulmod(p - 1, p - 1, p), 1, "(P-1)^2 ≡ 1")
	eq(QR.mulmod(123456789012345, 987654321098765, p), 386315817640999, "against Python")
	var big_m := (1 << 61) - 1  # above 2^55: the BigInt path
	eq(QR.mulmod(big_m - 1, big_m - 1, big_m), 1, "(m-1)^2 ≡ 1 for m = 2^61-1")
	eq(QR.powmod(4, 13, 497), 445, "the site's modpow test")
	eq(QR.powmod(2, 10, 1), 0)
	eq(QR.powmod(5, 0, p), 1)


func test_tampered_value_fails_only_its_lane() -> void:
	var i: Dictionary = _case("fornax")["in"]
	var r: Array = (i.R as Array).duplicate()
	r[12] = str(int(r[12]) + 1)  # Rod.Monopole
	var d: Dictionary = QR.build({"shio": i.shio, "R": r, "C": i.C, "dynamo": i.dynamo})
	var south := QR.lane(d, "south")
	eq(south.ok, false, "a wrong Monopole fails the south lane")
	eq(south.rod.ok, false)
	eq(south.cone.ok, true, "the Cone side still holds")
	for k in ["north", "east", "west", "centre", "form", "saturate", "balance"]:
		eq(QR.lane(d, k).ok, true, "and only that lane: " + k)
	check(not d.all_pass)


func test_unread_is_never_a_pass() -> void:
	var i: Dictionary = _case("fornax")["in"]
	var d: Dictionary = QR.build({"shio": i.shio, "R": i.R, "C": i.C, "dynamo": {"rod": null, "cone": null}})
	eq(QR.lane(d, "east").ok, null, "no Dynamo read: the east lane is not checked, not passed")
	eq(d.checked, 7)
	check(not d.all_pass)
	eq(d.pins[5].level, null, "an unread pad has no level")
	var none: Dictionary = QR.build({})
	eq(none.measured, false, "nothing read: no die")
	eq(none.passed, 0)
	for l in none.lanes:
		check(l.ok != true, "nothing read: %s is not true" % l.key)
	eq(QR.parse_view([1, 2, 3]), null, "a short View() is unusable")
	eq(QR.parse_view(["0x" + "f".repeat(17)] + (i.R as Array).slice(1)), null, "a word past int64 is unusable, not rounded")


func test_her_letters_and_steps() -> void:
	# the site's lib/qfn-reactor.js tables: sixteen pins and Pin 0 once each, two letters a bank; our Foundation is her Conify
	var seen := []
	for r in QfnReactor.PIN_LETTERS:
		seen.append_array(r.pins)
	seen.sort()
	var want := []
	for i in 17:
		want.append(i)
	eq(seen, want)
	var letters := ""
	for r in QfnReactor.PIN_LETTERS:
		letters += String(r.letter)
	eq(letters, "AFSMPRCQO")
	eq(QfnReactor.step_of("centre", "Foundation"), "Conify")
	eq(QfnReactor.step_of("east", "Dynamo"), "Saturate", "a saturated east lane: Dynamo from Saturate")
	eq(QfnReactor.step_of("balance", "Balance"), "", "Balance is ours")
