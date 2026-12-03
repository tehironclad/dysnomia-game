extends TestCase
## Phase 11 (plates): her specimen plate (PlateDraw → SpecimenPlate), checked against lib/qfn.js svg()'s layout
## maths, and the artifacts drawn as packages from known addresses only.

const OFFSET := QfnPackage.OFFSET
const A1 := "0x7ae73c498a308247be73688c09c96b3fd06ddb84"
const A2 := "0xf6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7"


## Records draw calls the way a CanvasItem receives them, and checks each one is drawable.
class Recorder extends RefCounted:
	var calls := {}
	var bad: PackedStringArray = []

	func _n(name: String) -> void:
		calls[name] = int(calls.get(name, 0)) + 1

	func _pts_ok(pts: PackedVector2Array, what: String) -> void:
		for p in pts:
			if not (is_finite(p.x) and is_finite(p.y)):
				bad.append("%s: a point is not finite" % what)
				return

	func draw_polygon(pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array, tex) -> void:
		_n("draw_polygon")
		_pts_ok(pts, "polygon")
		if Geometry2D.triangulate_polygon(pts).is_empty():
			bad.append("polygon does not triangulate (%d points)" % pts.size())
		if uvs.size() != pts.size() or tex == null:
			bad.append("gradient polygon without uvs/texture")

	func draw_colored_polygon(pts: PackedVector2Array, _c: Color) -> void:
		_n("draw_colored_polygon")
		_pts_ok(pts, "fill")
		if Geometry2D.triangulate_polygon(pts).is_empty():
			bad.append("fill does not triangulate (%d points)" % pts.size())

	func draw_polyline(pts: PackedVector2Array, _c: Color, w: float, _aa: bool) -> void:
		_n("draw_polyline")
		_pts_ok(pts, "polyline")
		if pts.size() < 2 or w <= 0.0:
			bad.append("polyline of %d points, width %s" % [pts.size(), w])

	func draw_polyline_colors(pts: PackedVector2Array, cols: PackedColorArray, w: float, _aa: bool) -> void:
		_n("draw_polyline_colors")
		_pts_ok(pts, "gradient polyline")
		if cols.size() != pts.size() or w <= 0.0:
			bad.append("gradient polyline colours %d for %d points" % [cols.size(), pts.size()])

	func draw_circle(c: Vector2, r: float, _col: Color, _f: bool = true, _w: float = -1.0, _aa: bool = false) -> void:
		_n("draw_circle")
		if not (is_finite(c.x) and r > 0.0):
			bad.append("circle r %s" % r)

	func draw_arc(c: Vector2, r: float, _a0: float, _a1: float, n: int, _col: Color, w: float, _aa: bool) -> void:
		_n("draw_arc")
		if not (is_finite(c.x) and r > 0.0 and n >= 3 and w > 0.0):
			bad.append("arc r %s n %d w %s" % [r, n, w])

	func draw_string(_f: Font, _p: Vector2, text: String, _al: int, _w: float, fs: int, _c: Color) -> void:
		_n("draw_string")
		if text == "" or fs < DeepFieldTheme.FS_MIN:
			bad.append("text '%s' at %d px (floor %d)" % [text, fs, DeepFieldTheme.FS_MIN])

	func draw_set_transform(_p: Vector2, _r: float, _s: Vector2) -> void:
		_n("draw_set_transform")

	func draw_set_transform_matrix(_t: Transform2D) -> void:
		_n("draw_set_transform_matrix")


static func _q(entropy: String, waat = null, address: String = A1, creator: String = A2) -> Dictionary:
	var q := {"entropy": entropy, "address": address}
	if waat != null:
		q["waat"] = waat
	if creator != "":
		q["creator"] = creator
	return q


static func _tagged(ops: Array, tags: Array) -> Array:
	return ops.filter(func(o): return tags.has(String(o.tag)))


static func _bbox(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


func test_pad_order_and_positions_match_svg() -> void:
	var ops := PlateDraw.build(Qingdom.of(_q("1234567", str(OFFSET * 7))), 512.0)
	var pads := _tagged(ops, ["pad", "pad_outline", "pad_hollow"])
	eq(pads.size(), 16, "sixteen pads")
	var pins := []
	for p in pads:
		pins.append(int(p.pin))
	eq(pins, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16], "her pin order")
	# svg(): t = 100 + 25.3·(i − 1.5); north x = t − 6, y = B0 − OUT; east x = B1 + OUT − PS; south mirrored; west mirrored
	for p in pads:
		var i := int(p.i)
		var t := 100.0 + 25.3 * (i - 1.5)
		var want := Rect2()
		match String(p.side):
			"north": want = Rect2(t - 6.0, 29.6, 12, 12)
			"east": want = Rect2(158.4, t - 6.0, 12, 12)
			"south": want = Rect2(200.0 - t - 6.0, 158.4, 12, 12)
			"west": want = Rect2(29.6, 200.0 - t - 6.0, 12, 12)
		var got := _bbox(p.pts)
		if String(p.tag) != "pad":
			got = got.grow(0.6)
		check(got.position.distance_to(want.position) < 1e-3 and got.size.distance_to(want.size) < 1e-3,
			"pin %d at %s, svg() puts it at %s" % [int(p.pin), got, want])
	eq(PlateDraw.pad_geometry("north", 0).rect.position, Vector2(56.05, 29.6), "pin 1")
	eq(PlateDraw.pad_geometry("south", 0).rect.position, Vector2(131.95, 158.4), "pin 9: right → left")
	eq(PlateDraw.pad_geometry("west", 0).rect.position, Vector2(29.6, 131.95), "pin 13: bottom → top")


func test_level_lights_the_pad_as_svg() -> void:
	var q := _q("1234567", str(OFFSET * 7))
	var d := QfnPackage.of(q)
	var ops := PlateDraw.build(Qingdom.of(q), 512.0)
	var lit := _tagged(ops, ["pad"])
	check(lit.size() >= 12, "the east, south and west banks are lit")
	for p in lit:
		var lvl: int = int(p.level)
		near((p.fill as Color).a, 0.22 + 0.26 * lvl, 1e-3, "pin %d fill-opacity" % int(p.pin))
		var want_l: int = 0
		for b in d.banks:
			if b.side == p.side:
				want_l = int(b.levels[int(p.i)])
		eq(lvl, want_l, "pin %d level from QfnPackage" % int(p.pin))
	eq(_tagged(ops, ["wire"]).size(), lit.size(), "one wire per lit pad (rich)")
	eq(_tagged(PlateDraw.build(Qingdom.of(q), 96.0), ["wire"]).size(), 0, "no wires under 110 px (her rich rule)")


func test_unread_banks_are_outlines_and_north_is_dashed() -> void:
	# no founder: the west bank has no number; Waat a whole multiple of Offset: GWAT false, the north bank dashed
	var ops := PlateDraw.build(Qingdom.of(_q("1234567", str(OFFSET * 3), A1, "")), 512.0)
	var outl := _tagged(ops, ["pad_outline"])
	eq(outl.size(), 4, "four outlines")
	for p in outl:
		eq(String(p.side), "west")
		check(not p.has("fill"), "an outline has no fill")
		eq(p.stroke, PlateDraw.THEMES.neon.pinDim, "her pinDim")
	var hol := _tagged(ops, ["pad_hollow"])
	eq(hol.size(), 4, "the north bank hollow")
	for p in hol:
		check(p.has("dash"), "dashed")
	# no Waat at all: the north bank is an outline too
	var ops2 := PlateDraw.build(Qingdom.of(_q("1234567")), 512.0)
	eq(_tagged(ops2, ["pad_outline"]).filter(func(o): return o.side == "north").size(), 4, "north unread")


func test_foil_rim_on_foil_packages() -> void:
	var foil := PlateDraw.build(Qingdom.of(_q("47", str(OFFSET * 5))), 512.0)  # 47: Myxobolus, Foil#1 West
	var rim: Dictionary = _tagged(foil, ["rim"])[0]
	check(rim.has("stroke_grad"), "the ruby holo rim")
	near(float(rim.w), 2.4, 1e-6, "foil rim width")
	var mine := _tagged(foil, ["pad"]).filter(func(o): return o.get("foil", false))
	check(not mine.is_empty(), "its own bank wears the foil")
	for p in mine:
		eq(String(p.side), "west", "Myxobolus: Foil#1 West")
		check(p.has("stroke_grad"))
	eq(String(_tagged(foil, ["paddle"])[0].material), "platinum", "999 platinum die")
	check(not _tagged(foil, ["holo"]).is_empty(), "the prismatic sheen")
	var stock := PlateDraw.build(Qingdom.of(_q("2", str(OFFSET * 5))), 512.0)  # Velella
	var srim: Dictionary = _tagged(stock, ["rim"])[0]
	check(not srim.has("stroke_grad"), "stock: a plain rim")
	near(float(srim.w), 1.3, 1e-6)
	eq(srim.stroke, PlateDraw.THEMES.neon.edge, "Dysnomia cyan")
	check(_tagged(stock, ["holo"]).is_empty())


func test_every_motif_draws() -> void:
	for k in range(0, 19):
		var ops := PlateDraw.die(k, PlateDraw.THEMES.neon.die)
		check(not ops.is_empty(), "die %d has a motif" % k)
		for op in ops:
			eq(String(op.tag), "motif")
		var rec := Recorder.new()
		SpecimenPlate.paint(rec, ops, Vector2.ZERO, 0.5)
		SpecimenPlate.paint(rec, ops, Vector2(3, 4), 5.12)
		eq(rec.bad, PackedStringArray(), "die %d paints cleanly" % k)
	# each organism's whole plate paints, both themes, small and large
	var ents := ["1", "2", "3", "5", "7", "11", "13", "17", "19", "23", "29", "31", "37", "41", "43", "47", "53", "59", "61"]
	var seen := {}
	for e in ents:
		var kq := Qingdom.of(_q(e, str(OFFSET * 9)))
		seen[int(kq.pkg.get("k", 0))] = true
		for th in ["neon", "ink"]:
			for px in [48.0, 112.0, 1024.0]:
				var rec := Recorder.new()
				SpecimenPlate.paint(rec, PlateDraw.build(kq, px, {"theme": th}), Vector2.ZERO, px / 200.0)
				eq(rec.bad, PackedStringArray(), "%s %s %d px" % [kq.id, th, int(px)])
			var rec2 := Recorder.new()
			SpecimenPlate.paint(rec2, PlateDraw.banner_ops(kq, 1024.0, {"theme": th}), Vector2.ZERO, 5.12)
			eq(rec2.bad, PackedStringArray(), "%s banner %s" % [kq.id, th])
	eq(seen.size(), 19, "all 18 organisms and ORIGO")


func test_plates_are_deterministic() -> void:
	var q := _q("987654321987", str(OFFSET * 11))
	var a := var_to_str(PlateDraw.build(Qingdom.of(q), 300.0))
	eq(a, var_to_str(PlateDraw.build(Qingdom.of(q.duplicate()), 300.0)), "same input, same plate")
	check(a != var_to_str(PlateDraw.build(Qingdom.of(_q("987654321989", str(OFFSET * 11))), 300.0)), "another number, another plate")
	eq(PlateTextures.key_of(Qingdom.of(q), {}, 512, "plate"), PlateTextures.key_of(Qingdom.of(q.duplicate()), {}, 512, "plate"), "one texture per plate")


func test_text_never_under_the_floor() -> void:
	var kq := Qingdom.of(_q("23", str(OFFSET * 2)))
	eq(_tagged(PlateDraw.build(kq, 112.0), ["slug_text", "slug_name", "title", "pin_number", "bank_label", "sigil_note"]).size(), 0, "no text at 112 px")
	check(not _tagged(PlateDraw.build(kq, 112.0), ["motif"]).is_empty(), "the die motif stands in (ours)")
	var big := PlateDraw.build(kq, 1024.0)
	var texts := big.filter(func(o): return o.k == "text")
	check(texts.size() > 20, "a 1024 px plate carries her labels")
	for t in texts:
		check(float(t.fs) * 1024.0 / 200.0 >= DeepFieldTheme.FS_MIN, "'%s' reads" % t.text)
	eq(_tagged(big, ["pin_number"]).size(), 16, "her pin numbers")
	check(_tagged(big, ["motif"]).is_empty() and not _tagged(big, ["yu"]).is_empty(), "large: her 유 and slug text, faithful")
	eq(_tagged(PlateDraw.build(kq, 1024.0, {"labels": false}), ["pin_number"]).size(), 0, "labels off")


func test_sigils_on_the_banks() -> void:
	var kq := Qingdom.of(_q("1234567", str(OFFSET * 7)))
	var sig := _tagged(PlateDraw.build(kq, 200.0), ["sigil"])
	var kinds := {}
	for s in sig:
		kinds[s.side] = s.kingdom
		check(_bbox(s.pts).get_center().distance_to(PlateDraw.sigil_at(s.side)) < 4.5, "on its bank's edge")
	eq(kinds, {"north": "plant", "east": "machine", "south": "animal", "west": "fungal"}, "Qingdom.BANK_KINGDOM")
	# between pads 2 and 3, clear of both
	var gap: float = (PlateDraw.pad_geometry("north", 1).rect as Rect2).end.x
	check(gap < 100.0 - 4.2 and (PlateDraw.pad_geometry("north", 2).rect as Rect2).position.x > 100.0 + 4.2, "the sigil sits in the gap")


func test_unread_reactor_and_nothing() -> void:
	var r := QfnReactor.build({})
	eq(r.measured, false)
	var ops := PlateDraw.build(r, 200.0)
	check(not _tagged(ops, ["paddle_unread"]).is_empty() and _tagged(ops, ["paddle"]).is_empty(), "no laminate before a read")
	eq(_tagged(ops, ["pad"]).size(), 0, "no lit pads")
	var none := PlateDraw.build(null, 200.0)
	eq(none.size(), 2, "the empty plate")
	eq(String(none[0].tag), "empty")
	eq(SpecimenPlate.short_line(null), "—")


func test_wire_is_her_verlet_discharge() -> void:
	var w := PlateDraw.wire(Vector2(10, 10), Vector2(10, 40), 2.0)
	eq(w.size(), 15, "N = 14")
	eq(w[0], Vector2(10, 10))
	check(w[14].distance_to(Vector2(10, 40)) < 1e-6, "ends on the die")
	# step 0: vel = −1.6·0.45 = −0.72, pos = 1 − 0.72·0.45 = 0.676; at u = 1/14 the offset is 2·0.676·sin(π/14) along
	# (−dy, dx)/len = (−1, 0)
	near(w[1].x, 10.0 - 2.0 * 0.676 * sin(PI / 14.0), 1e-5, "offset of the first step")
	var flat := PlateDraw.wire(Vector2(0, 0), Vector2(30, 0), 0.0)
	for p in flat:
		near(p.y, 0.0, 1e-12, "nx 0 is straight")


func test_artifacts_use_known_addresses() -> void:
	var known := [Contracts.FOMALHAUTE, Contracts.FORNAX, Contracts.TETHYS, Contracts.PHOBOS_QING]
	eq(IdentityCard.ARTIFACTS.size(), 4, "the four bodies")
	for key in IdentityCard.ARTIFACTS:
		var a: String = IdentityCard.ARTIFACTS[key]
		check(known.has(a), "%s from Contracts" % key)
		var kq = Qingdom.contract(a)
		check(kq != null and String(kq.id) != "", "%s has a package" % key)
	eq(IdentityCard.ARTIFACTS.fomalhaute, Contracts.FOMALHAUTE)
	eq(IdentityCard.ARTIFACTS.qzu, Contracts.PHOBOS_QING, "Phobos is the Zürich QING's own token, never the asset")
	# no address literal in the card: every artifact address comes from Contracts
	var src := FileAccess.get_file_as_string("res://scripts/ui/identity_card.gd")
	var re := RegEx.create_from_string("0x[0-9a-fA-F]{40}")
	check(re.search(src) == null, "identity_card.gd holds no address literal")


func test_field_files_each_qing_by_her_organism() -> void:
	var ts := []
	for e in ["2", "3", "47", "1", ""]:
		var q := _q(e, str(OFFSET * 3))
		q["name"] = "Q" + e
		q["block"] = 10
		if e == "":
			q.erase("entropy")
		ts.append(q)
	var rows := FieldIndex.build(ts, func(_a): return {}, 50)
	var ks := rows.map(func(r): return int(r.organism))
	eq(ks, [1, 2, 15, 0, -1], "Velella, Cranchiid, Myxobolus, ORIGO, no Entropy")
	eq(String(rows[2].material), "platinum", "a foil package")
	eq(String(rows[4].material), "", "no Entropy, no laminate")
	eq(FieldIndex.query(rows, "", {"organism": 2}).map(func(r): return r.name), ["Q3"], "the organism filter")
	eq(FieldIndex.organism_counts(rows), {1: 1, 2: 1, 15: 1, 0: 1})
	eq(FieldIndex.organism_name(1), "QFN-01 Velella")
	eq(FieldIndex.organism_name(0), "ORIGO")


func test_field_brief_is_qfn_package_of() -> void:
	# FieldIndex.package_brief is QfnPackage.of's rule made fast; it must agree on every registry QING
	var n := 0
	for q in Registry.all():
		var e := String(q.get("entropy", ""))
		if e == "":
			continue
		var d := QfnPackage.of(q)
		var b := FieldIndex.package_brief(q, BigInt.from_decimal(e))
		if int(b.organism) != int(d.pkg.get("k", 0)) or String(b.material) != String(d.material):
			fail("%s: brief %s, QfnPackage.of %s %s" % [q.address, b, d.id, d.material])
			return
		n += 1
	check(n > 900, "every registry QING (%d)" % n)
	# a Waat that leaves a remainder: GWAT true, the north bank counts in the rotor
	for w in [str(OFFSET * 3 + 255), str(OFFSET * 3 + 1), "0x" + "ff".repeat(20)]:
		var q := _q("1234567", w)
		var d := QfnPackage.of(q)
		eq(FieldIndex.package_brief(q, BigInt.from_decimal("1234567")).material, d.material, "waat %s" % w)
