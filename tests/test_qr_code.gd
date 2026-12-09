extends TestCase
## The printed plate's mark (WP 18.5): QrCode against an independent encoder (node qrcode, read back by jsQR:
## tests/golden/qr.json from tools/golden/qr.js), and its own way back.


func _golden() -> Array:
	var f := FileAccess.open("res://tests/golden/qr.json", FileAccess.READ)
	return (JSON.parse_string(f.get_as_text()) as Dictionary)["cases"]


func test_the_modules_match_an_independent_encoder() -> void:
	for c in _golden():
		var text := String(c["text"])
		var m := QrCode.encode(text.to_utf8_buffer(), String(c["ecc"]), int(c["mask"]), int(c["version"]))
		check(not m.is_empty(), "encodes %s" % text.left(20))
		eq(Array(QrCode.rows(m)), Array(c["rows"]), "%s v%d-%s mask %d" % [text.left(20), int(c["version"]), c["ecc"], int(c["mask"])])


func test_every_golden_reads_back() -> void:
	for c in _golden():
		var rows: Array = c["rows"]
		var size := rows.size()
		var mods := PackedByteArray()
		for r in rows:
			for ch in String(r):
				mods.append(1 if ch == "#" else 0)
		var d := QrCode.decode({"size": size, "modules": mods})
		check(bool(d["ok"]), String(d.get("why", "")))
		eq(String(d.get("text", "")), String(c["text"]))
		eq(String(d.get("ecc", "")), String(c["ecc"]))
		eq(int(d.get("mask", -1)), int(c["mask"]))


func test_the_chosen_mask_is_the_lowest_penalty() -> void:
	var text := "dysnomia plate v1\nchain 369\nblock 1\n"
	var m := QrCode.encode_text(text)
	eq(int(m["version"]), QrCode.version_for(text.to_utf8_buffer().size(), "M"), "the smallest version")
	var p: int = QrCode.penalty(m["modules"], int(m["size"]))
	for k in 8:
		var o := QrCode.encode_text(text, "M", k)
		check(QrCode.penalty(o["modules"], int(o["size"])) >= p, "mask %d is not lower" % k)
	eq(String(QrCode.decode(m)["text"]), text)


func test_sizes_and_limits() -> void:
	eq(QrCode.size_of(1), 21)
	eq(QrCode.size_of(10), 57)
	eq(QrCode.capacity(1, "M"), 14)
	eq(QrCode.capacity(9, "M"), 180)
	eq(QrCode.capacity(10, "L"), 271)
	eq(QrCode.version_for(181, "M"), 10)
	eq(QrCode.version_for(300, "L"), 0, "past version 10: none")
	eq(QrCode.encode(PackedByteArray(), "Z"), {}, "no such level")
	var too_big := PackedByteArray()
	too_big.resize(400)
	eq(QrCode.encode(too_big), {})


func test_a_damaged_mark_does_not_read() -> void:
	var m := QrCode.encode_text("a keepsake, never money")
	var mods: PackedByteArray = (m["modules"] as PackedByteArray).duplicate()
	var size := int(m["size"])
	mods[(size - 1) * size + size - 1] ^= 1  # a data module, bottom right
	var d := QrCode.decode({"size": size, "modules": mods})
	check(not bool(d["ok"]), "a flipped module is caught by its error correction")
	var f := (m["modules"] as PackedByteArray).duplicate()
	f[8 * size + 0] ^= 1  # a format bit
	check(not bool(QrCode.decode({"size": size, "modules": f})["ok"]), "the format copies must agree")
	eq(QrCode.decode({"size": 22, "modules": PackedByteArray()})["ok"], false)
