extends TestCase
## QfnReader (WP 10.5): the chain side of "your package". The answers are built with Abi.encode from live reads
## (PulseChain, 2026-12-03): the LAU.On() of a real LAU (test_lau_sigil.gd) and Fornax's Rod and Cone SHA.View() /
## SHA.Dynamo() (the site's api/tests/qfn-reactor.test.js fixtures). No network.

const ON_HEX := "0x00000000000000000000000095b1c6b45b293739d3337575fcf1862d48ad3454000000000000000000000000c73754c0f36a4c28ac1dfe3392a92f759df4689a00000000000000000000000000000000000000000000000000003cecb0145146000000000000000000000000000000000000000000000000000000000000000000000000000000000000000095b1c6b45b293739d3337575fcf1862d48ad345400000000000000000000000000000000000000000000000000020a9f1e8692800000000000000000000000000000000000000000000000000000c0d1b46599d800000000000000000000000000000000000000000000000000019eaf6d61771a"
const SHIO := "0x95b1c6b45b293739d3337575fcf1862d48ad3454"
const ROD := "0xe933f32bc3250c18a69f77775652e5c473c77f23"
const CONE := "0x6db334e06ce501df6f5f2c4f94bf74cfccc65c89"
const BARN := 101714949815872
const R := [19029859543390, 274902141101654, 62952655653620, 940542432552592, 549456986003078, 0, 153338595901865,
	741424998676738, 824741897086056, 506366151077134, 233834251502080, 765817648636867, 16676320037461]
const C := [19029859543390, 247901504373546, 433653073363119, 791078485829458, 424554871533723, 0, 153338595901865,
	741424998676738, 824741897086056, 506366151077134, 233834251502080, 649831894033165, 914096132790245]
const DYN_ROD := 407618200662352
const DYN_CONE := 491291126593624


func _ok(data: String) -> Dictionary:
	return {"ok": true, "data": data}


func _view_hex(words: Array) -> String:
	var types := []
	for i in words.size():
		types.append("uint64")
	return "0x" + Abi.encode(types, words)


func _rho_hex() -> String:
	return "0x" + Abi.encode(["address", "address", "uint64"], [ROD, CONE, BARN])


func test_shio_from_on() -> void:
	eq(QfnReader.shio_of(_ok(ON_HEX)), SHIO, "LAU.On()'s fifth word is the Shio")
	eq(QfnReader.shio_of({"ok": false, "data": ""}), "", "a failed On() gives no Shio")
	eq(QfnReader.shio_of(_ok("0x" + Abi.encode(QfnReader.ON_TYPES, [SHIO, SHIO, 0, 0,
		"0x0000000000000000000000000000000000000000", 0, 0, 0]))), "", "the zero address is no Shio")


func test_rho_is_exactly_rod_cone_barn() -> void:
	var rho := QfnReader.rho_of(_ok(_rho_hex()))
	eq(rho.size(), 3)
	eq(rho[0], ROD, "Rod")
	eq(rho[1], CONE, "Cone")
	eq(QfnReactor.num(rho[2]), BARN, "Barn")
	# YANG.Rho() answers Rho() too, with three 8-word structs: not a SHIO
	var long := _rho_hex() + "00".repeat(32 * 21)
	eq(QfnReader.rho_of(_ok(long)), [], "a 24-word Rho() is not a SHIO's")
	eq(QfnReader.rho_of({"ok": false, "data": ""}), [], "a reverted Rho() gives nothing")


func _fornax_read(views_ok: bool = true) -> Dictionary:
	var out := QfnReader.empty("0xd32c39fee49391c7952d1b30b15921b0d3b42e69")
	out["block"] = 28209794
	out["shio"] = "0xf6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7"
	out["rod"] = ROD
	out["cone"] = CONE
	var res := [_ok(_view_hex(R)) if views_ok else {"ok": false, "data": ""}, _ok(_view_hex(C)),
		_ok("0x" + Abi.encode(["uint64"], [DYN_ROD])), _ok("0x" + Abi.encode(["uint64"], [DYN_CONE]))]
	return QfnReader.fold_poles(out, res)


func test_poles_fold_into_a_package_that_passes() -> void:
	var read := _fornax_read()
	eq(read["error"], "", "no error on a full read")
	var d := QfnReactor.build(read)
	eq(d.passed, 8, "all eight checks pass on Fornax's numbers")
	check(d.all_pass, "all_pass")
	check(d.measured, "a die once read")
	eq(d.pins.size(), 16)
	eq(d.pins[5].value, DYN_ROD, "pin 6 is the Rod's Dynamo()")
	eq(d.pins[0].value, R[2], "pin 1 is the Rod's Signal")
	eq(d.block, 28209794, "the block travels with the package")
	var line := QfnReader.lanes_line(d)
	check(line.contains("✓ Tune") and line.contains("(8 / 8, block 28209794)"), line)


func test_a_failed_view_never_passes() -> void:
	var read := _fornax_read(false)
	check(String(read["error"]) != "", "the failure is named")
	var d := QfnReactor.build(read)
	for p in d.pins:
		if p.pole == "Rod" and p.field != "Dynamo":
			eq(p.value, null, "pin %d (Rod %s) stays unread" % [p.pin, p.field])
			eq(p.level, null)
	for l in d.lanes:
		check(l.ok != true, "%s is not passed without a read" % l.key)
	eq(QfnReader.lanes_line({}), "—", "nothing read: —")


func test_a_tampered_dynamo_fails_its_lane() -> void:
	var read := _fornax_read()
	read["dynamo"]["cone"] = "0x1"
	var d := QfnReactor.build(read)
	eq(QfnReactor.lane(d, "east").ok, false, "Bond fails")
	eq(QfnReactor.lane(d, "north").ok, true, "Tune still passes")
	check(QfnReader.lanes_line(d).contains("✗ Bond"))


func test_is_addr() -> void:
	check(QfnReader.is_addr(SHIO))
	check(not QfnReader.is_addr("0x1234"))
	check(not QfnReader.is_addr("0xzz5b1c6b45b293739d3337575fcf1862d48ad3454"))
