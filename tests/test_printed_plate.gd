extends TestCase
## Your printed plate (WP 17.6): the read written as one canonical text, its SHA-256 seal (recomputed here against a
## hash Python made from the same values: anyone can), what is refused, the parse back, her colophon. Pure; no network.

const LAU := "0x1111111111111111111111111111111111111111"
const ROD := "0x2222222222222222222222222222222222222222"
const CONE := "0x3333333333333333333333333333333333333333"
## sha256 of the text for the golden "fornax" pair with the addresses above, block 28,260,000, barn 1366083472237111
## and the username below, as Python's hashlib gives it.
const SEAL := "d3f8133681f7eb9335d53e6ef9b5090ab8daaf01a698500a8295545c38129d22"
const NAME := "Fornax\\ 🐻\nok"


func _read() -> Dictionary:
	var g: Dictionary = load_json("res://tests/golden/qfn_reactor.json")
	var c: Dictionary = g["cases"][0]["in"]
	return {"kind": "lau", "lau": LAU, "shio": String(c["shio"]).to_upper().replace("0X", "0x"), "rod": ROD, "cone": CONE,
		"barn": "0x4da721818a237", "R": c["R"].duplicate(), "C": c["C"].duplicate(), "dynamo": c["dynamo"].duplicate(),
		"block": 28260000, "error": ""}


func load_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func test_the_seal_is_the_sha256_of_the_read_as_text() -> void:
	var f := PrintedPlate.facts(_read(), NAME)
	check(bool(f["ok"]), String(f.get("why", "")))
	eq(String(f["seal"]), SEAL, "the same as Python's hashlib")
	eq(String(f["text"]).sha256_text(), String(f["seal"]))
	eq((f["lines"] as PackedStringArray).size(), 37, "format, chain, block, 4 addresses, barn, 2 × 14 words, username")
	check(String(f["text"]).ends_with("\n"), "every line ended")
	check(String(f["text"]).contains("\nshio 0x"), "addresses in lower case")
	eq(PrintedPlate.facts(_read(), NAME)["seal"], f["seal"], "the same read, the same seal")


func test_hex_or_decimal_the_same_text() -> void:
	var r := _read()
	var hexed := r.duplicate(true)
	for k in ["R", "C"]:
		var w: Array = hexed[k]
		for i in w.size():
			w[i] = "0x" + BigInt.to_hex(BigInt.coerce(String(w[i]))).trim_prefix("0x")
	hexed["barn"] = "1366083472237111"
	eq(PrintedPlate.facts(hexed, NAME)["seal"], SEAL, "numbers are written in decimal however they came")


func test_a_part_read_is_no_plate() -> void:
	var r := _read()
	eq(PrintedPlate.facts(r, null)["ok"], false, "the Username unread")
	check(String(PrintedPlate.facts(r, null)["why"]).contains("Username"))
	eq(PrintedPlate.facts(r, "")["ok"], true, "no Username is fine: the page says so")
	for k in ["R", "C", "block", "rod", "shio", "barn"]:
		var x := r.duplicate(true)
		x[k] = null
		eq(PrintedPlate.facts(x, NAME)["ok"], false, "%s missing" % k)
	var short := r.duplicate(true)
	(short["R"] as Array).pop_back()
	eq(PrintedPlate.facts(short, NAME)["ok"], false, "a short View()")
	var d := r.duplicate(true)
	d["dynamo"] = {"rod": null, "cone": "5"}
	eq(PrintedPlate.facts(d, NAME)["ok"], false, "a Dynamo() missing")
	var e := r.duplicate(true)
	e["error"] = "SHA.View() could not be read"
	eq(PrintedPlate.facts(e, NAME)["why"], "SHA.View() could not be read", "the reader's own reason")
	var neg := r.duplicate(true)
	(neg["R"] as Array)[0] = "-1"
	eq(PrintedPlate.facts(neg, NAME)["ok"], false, "no negative words")
	eq(PrintedPlate.facts({}, NAME)["ok"], false)


func test_parse_back_and_differ() -> void:
	var f := PrintedPlate.facts(_read(), NAME)
	var p := PrintedPlate.parse(String(f["text"]))
	eq(String(p["username"]), NAME, "the name comes back as read (line break and backslash)")
	eq(String(p["block"]), "28260000")
	eq(String(p["rod.Dynamo"]), "407618200662352")
	eq(PrintedPlate.differ(String(f["text"]), String(f["text"])).size(), 0)
	var other := _read()
	(other["C"] as Array)[3] = "1"
	var g := PrintedPlate.facts(other, NAME)
	eq(Array(PrintedPlate.differ(String(f["text"]), String(g["text"]))), ["cone.Channel"])
	eq(PrintedPlate.parse("not a plate\nblock 1\n"), {}, "not v1: nothing")


func test_escape_round_trip() -> void:
	for s in ["", "plain", "a\\b", "line\nbreak", "\\n literal", "🐻 \r\n"]:
		eq(PrintedPlate.unescape(PrintedPlate.escape(s)), s, s.c_escape())
	check(not PrintedPlate.escape("x\ny").contains("\n"), "one line")


func test_colophon_and_names() -> void:
	var r := _read()
	var f := PrintedPlate.facts(r, NAME)
	var d := QfnReactor.build(r)
	var c := PrintedPlate.colophon(f, d)
	eq(c.size(), 4)
	eq(c[0], "Drawn from block 28,260,000 of PulseChain (chain 369).")
	eq(c[1], "Checks passed: 8 of 8.", "the golden pair passes all eight")
	eq(c[2], "Seal: sha256 " + SEAL)
	eq(c[3], "Qed.")
	eq(Array(PrintedPlate.colophon({"ok": false}, d)), ["—"])
	eq(PrintedPlate.file_stem(f), "plate_0x11111111_28260000")
	var parts := PrintedPlate.seal_lines(SEAL)
	eq(parts.size(), 4)
	eq("".join(parts), SEAL)


func test_the_page_draws_nothing_from_a_part_read() -> void:
	var page := PlatePage.new()
	page.setup({"facts": {"ok": false, "why": "not read yet"}, "build": {}})
	eq(page.get_child_count(), 0, "no plate, no name")
	eq(page.size, Vector2(PrintedPlate.PAGE), "A4 at 300 dpi")
	var r := _read()
	page.setup({"read": r, "facts": PrintedPlate.facts(r, "abc"), "build": QfnReactor.build(r)})
	eq(page.get_child_count(), 2, "her plate and the name")
	page.free()


## WP 18.5: the mark says the format, chain, block, LAU and seal; it reads back; it stands clear of the plate, inside
## the page's rules; a part read has none.
func test_the_mark_reads_back_to_the_plate() -> void:
	var r := _read()
	var f := PrintedPlate.facts(r, NAME)
	var t := PrintedPlate.mark_text(f)
	eq(t, "dysnomia plate v1\nchain 369\nblock 28260000\nlau %s\nseal %s\n" % [LAU, SEAL])
	eq(PrintedPlate.parse_mark(t), {"block": 28260000, "lau": LAU, "seal": SEAL})
	eq(PrintedPlate.parse_mark("hello"), {})
	eq(PrintedPlate.mark_text({"ok": false}), "")
	var page := PlatePage.new()
	page.setup({"read": r, "facts": f, "build": QfnReactor.build(r)})
	var m: Dictionary = page.mark
	eq(int(m["version"]), 9, "160 bytes at level M")
	eq(String(QrCode.decode(m)["text"]), t)
	var q := float(PlatePage.MARK_QUIET * PlatePage.MARK_PX)
	var side := float(int(m["size"]) * PlatePage.MARK_PX)
	var plate_right := (page.size.x + PlatePage.PLATE_PX) * 0.5
	check(page.mark_at.x - q > plate_right, "clear of the plate")
	check(page.mark_at.x + side + q < page.size.x - 84.0, "inside the page's inner rule")
	page.setup({"facts": {"ok": false, "why": "not read yet"}, "build": {}})
	page.free()


## The drawn mark read back from pixels (PlatePrint.mark_back), the way the page is checked before it is kept.
func test_a_drawn_mark_reads_back_from_pixels() -> void:
	var t := PrintedPlate.mark_text(PrintedPlate.facts(_read(), NAME))
	var m := QrCode.encode_text(t)
	var n := int(m["size"])
	var px := PlatePage.MARK_PX
	var img := Image.create(n * px + 40, n * px + 40, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	var at := Vector2(20, 20)
	for y in n:
		for x in n:
			if QrCode.dark(m, x, y):
				img.fill_rect(Rect2i(20 + x * px, 20 + y * px, px, px), Color(0.1, 0.14, 0.22))
	eq(String(PlatePrint.mark_back(img, m, at)["text"]), t)
	img.fill_rect(Rect2i(20, 20, n * px, px * 3), Color.WHITE)  # the top three rows torn away
	check(not bool(PlatePrint.mark_back(img, m, at)["ok"]))
