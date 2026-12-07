extends TestCase
## The town dressed in its token (WP 13.8): TownDress reads a QING's own name and symbol (real registry records), never
## upper-cases, never invents a mark; the banners and blades hang what it reads and nothing for an unread name.


func test_picture_from_the_mark_first() -> void:
	var d := TownDress.of({"name": "MrStu QING", "symbol": "q🕊️"})
	eq([d["title"], d["glyph"], d["picture"]], ["MrStu", "🕊️", true], "the dove, with its variation selector kept")
	d = TownDress.of({"name": "Heavenly Dragon QING", "symbol": "q天龍 🐉"})
	eq(d["glyph"], "🐉", "a picture before a letter")
	eq(d["script"], "Han")
	d = TownDress.of({"name": "🦝 QING", "symbol": "q🦝"})
	eq([d["title"], d["glyph"], d["script"]], ["🦝", "🦝", "emoji"])


func test_letters_of_their_own_script() -> void:
	var d := TownDress.of({"name": "שלום QING", "symbol": "qשלום"})
	eq([d["script"], d["rtl"], d["picture"]], ["Hebrew", true, false])
	check(TownDress.script_of_char(d["glyph"].unicode_at(0)) == "Hebrew", "a Hebrew letter: " + d["glyph"])
	d = TownDress.of({"name": "ꦧꦺꦴ QING", "symbol": "qꦧꦿꦛꦼꦏꦶꦃ꧇"})
	eq(d["script"], "Javanese")
	d = TownDress.of({"name": "𐐒𐐬𐐿𐐨𐑍𐐸𐐰𐑋 QING", "symbol": "q𐐒𐐄𐐗"})
	eq(d["script"], "Deseret")
	eq(d["glyph"], "𐐒", "a letter beyond the BMP is one character")
	d = TownDress.of({"name": "ΣΕΙΡΗΝ QING", "symbol": "qSIRIN"})
	eq([d["script"], d["glyph"]], ["Greek", "Σ"])


func test_latin_names_take_their_initials_as_written() -> void:
	var d := TownDress.of({"name": "Illinois Coin QING", "symbol": "qILLINOIS"})
	eq([d["title"], d["mark"], d["glyph"], d["script"], d["picture"]], ["Illinois Coin", "ILLINOIS", "IC", "Latin", false])
	eq(TownDress.of({"name": "a​b QING", "symbol": "qa​b"})["glyph"], "a", "never upper-cased")
	eq(TownDress.of({"name": "Zürich QING", "symbol": "qZů"})["script"], "Latin")


func test_graphemes_keep_clusters_whole() -> void:
	var g := TownDress.graphemes("👨🏻‍⚕️ x")
	eq(g.size(), 2, str(g))
	eq(g[1], "x")
	eq(TownDress.graphemes("a b"), ["a", "b"], "spaces are dropped")


func test_unread_hangs_nothing() -> void:
	eq(TownDress.of({}), {})
	eq(TownDress.of({"name": "  "}), {})
	check(TownDress.explain({}).contains("—"))
	var b := TownBanners.new()
	b.build({}, Color.CYAN)
	eq(b.get_child_count(), 0, "no banner for an unread name")
	b.free()
	check(TownBanners.blade(Node3D.new(), Vector3.ZERO, {}, Color.CYAN) == null)


func test_banners_on_every_lamp() -> void:
	var b := TownBanners.new()
	b.build(TownDress.of({"name": "MrStu QING", "symbol": "q🕊️"}), Color.CYAN)
	var labels := b.get_children().filter(func(n): return n is Label3D)
	eq(labels.size(), PlazaProps.LAMP_ANGLES.size() * 3, "front: sign + name; back: the sign")
	eq(labels.filter(func(l): return l.text == "🕊️").size(), PlazaProps.LAMP_ANGLES.size() * 2)
	b.free()


func test_every_registry_name_reads() -> void:
	var f := FileAccess.open("res://assets/data/territories.json", FileAccess.READ)
	var rows: Array = JSON.parse_string(f.get_as_text())["territories"]
	var pictures := 0
	for r in rows:
		var d := TownDress.of(r)
		check(not d.is_empty() and String(d["glyph"]) != "", "a sign for %s" % r["name"])
		if d["picture"]:
			pictures += 1
	check(pictures > rows.size() / 4, "most marks carry a picture (%d of %d)" % [pictures, rows.size()])
