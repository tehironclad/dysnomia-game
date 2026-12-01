extends TestCase
## The game's own Folklore cartridges (WP 9.11): Long Trail, an original trail journey. Each runs on
## our FK6502 exactly as on the site's CPU: the golden in ours.json was made by the site's
## lib/folklore-cpu.js (tools/carts/build_carts.js), with the same scripted frames as here.

const DIR := "res://assets/arcade/cartridges/"


func _run(cart: Dictionary) -> Dictionary:
	var cpu := FK6502.new()
	cpu.load_cartridge(cart)
	cpu.mem[0xE204] = 0x34
	cpu.mem[0xE205] = 0x12
	var frames := 0
	for f in 600:
		if cpu.halted or cpu.bad:
			break
		cpu.mem[0xE200] = 0x04 if f == 100 else (0x08 if f == 200 else 0)
		cpu.mem[0xE201] = (f + 1) & 0xFF
		var n := 0
		while n < 3000 and not cpu.halted and not cpu.bad:
			cpu.step()
			n += 1
		frames = f + 1
	var fb := cpu.framebuffer()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(fb)
	return {"frames": frames, "halted": cpu.halted, "bad": cpu.bad, "score": cpu.mem[0xE202] | (cpu.mem[0xE203] << 8),
		"fbSha": ctx.finish().hex_encode().substr(0, 16), "lit": cpu.lit_count()}


func test_long_trail_matches_the_site_cpu() -> void:
	var ours = load_json(DIR + "ours.json")
	check(ours != null and ours["cartridges"].size() >= 1, "ours.json lists our cartridges")
	for entry in ours["cartridges"]:
		var bytes := FileAccess.get_file_as_bytes(DIR + String(entry["file"]))
		eq(bytes.size(), int(entry["bytes"]), entry["id"] + " size")
		var cart := FK6502.parse_cartridge(bytes)
		eq(int(cart["type"]), 2, entry["id"] + " is a game cartridge")
		eq(int(cart["code_len"]), int(entry["codeLen"]))
		var got := _run(cart)
		var g: Dictionary = entry["golden"]
		eq(got["frames"], int(g["frames"]), entry["id"] + " frames to the end")
		eq(got["halted"], g["halted"])
		check(not got["bad"], entry["id"] + " never hits a bad opcode")
		eq(got["score"], int(g["score"]), entry["id"] + " miles")
		eq(got["fbSha"], g["fbSha"], entry["id"] + " framebuffer, byte for byte")
		eq(got["lit"], int(g["lit"]))


func test_ours_is_in_the_catalog_and_not_in_hers() -> void:
	var e := ArcadeCatalog.find("cart_long_trail")
	check(not e.is_empty() and e["playable"], "Long Trail is a playable cabinet")
	var hers = load_json(DIR + "manifest.json")
	for c in hers["cartridges"]:
		check(c["id"] != "long-trail", "the author's manifest stays hers")
	var g = load(e["script"]).new()
	check(g.load_cart(e["cart"]), "the cabinet loads it")
	eq(g.title(), "Long Trail")
	g.free()
