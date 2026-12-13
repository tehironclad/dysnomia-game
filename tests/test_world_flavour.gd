extends TestCase
## WP 14.7 (LEARNINGS §167): either launch path. Which WORLD (Maria's or the launch kit's Entropy World), the reviewed
## build's code hashes, who is minted to and credited, the pin.

const W := "0x5555555555555555555555555555555555555555"
const YUE := "0x3333333333333333333333333333333333333333"


func test_types_and_rules() -> void:
	eq(WorldFlavour.of_type("WORLD"), WorldFlavour.OFFICIAL)
	eq(WorldFlavour.of_type("EWORLD"), WorldFlavour.ENTROPY)
	eq(WorldFlavour.of_type("Dysnomia World"), "", "a name is not a Type")
	eq(WorldFlavour.mint_targets(WorldFlavour.ENTROPY, W, YUE), [W], "Entropy World: the wallet only")
	eq(WorldFlavour.mint_targets(WorldFlavour.OFFICIAL, W, YUE), [W, YUE], "Maria's: published (YUE) or the kit's fix (wallet)")
	eq(WorldFlavour.coder(WorldFlavour.ENTROPY, W, YUE), W, "Entropy World keys land credit by the wallet")
	eq(WorldFlavour.coder(WorldFlavour.OFFICIAL, W, YUE), YUE, "Maria's by the YUE")
	check(WorldFlavour.label(WorldFlavour.ENTROPY).contains("not Maria's"), "the game says whose it is")


func test_the_reviewed_build() -> void:
	for k in WorldFlavour.ENTROPY_RUNTIME:
		var h := String(WorldFlavour.ENTROPY_RUNTIME[k])
		check(h.begins_with("0x") and h.length() == 66, "%s: a keccak256" % k)
	check(not WorldFlavour.code_ok("WORLD", "0x"), "no code")
	check(not WorldFlavour.code_ok("WORLD", "0x6080604052"), "other code")
	check(not WorldFlavour.code_ok("VITUS", "0x6080"), "a kind with no reviewed hash")
	# the check is keccak256 of the code's bytes: a code whose hash is pinned passes
	var code := "0x60806040"
	var h2 := Keccak.hash_hex("60806040".hex_decode())
	check(h2 != String(WorldFlavour.ENTROPY_RUNTIME["WORLD"]), "a made-up code isn't the build")
	eq(Keccak.hash_hex(PackedByteArray()), "0xc5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470", "keccak256 of nothing (the known value)")
	check(not WorldFlavour.code_ok("WORLD", code))


func test_the_pin() -> void:
	# The shipped pin: Entropy World as deployed 2026-12-13 and checked on chain (reviewed code, wired; LEARNINGS §167).
	var p := WorldFlavour.load_pin()
	eq(p["world"], "0xa2f32e5f58c7e5f1a6f66ed043712da0c9dfaa9e", "the deployed eWORLD")
	eq(p["war"], "0xdcbd03ed473f296551e4249c861ef3b44a90775f", "the deployed eWAR")
	eq(p["gwat"], "0xb3af83afc4dd9cb0ea20e0a3d36950d42b6c032e", "the deployed eGWAT")
	eq(p["by"], "0x1fbe0eb70e174cad7b98ad0c1a120b6063e27e89", "the deployer")
	eq(int(p["block"]), 28293607, "eWORLD's creation block: the claims index starts there")
	var c := WorldFlavour.clean_pin({"world": "0x" + "Ab".repeat(20), "war": "nope", "block": 28300000})
	eq(c["world"], "0x" + "ab".repeat(20), "lower-cased")
	eq(c["war"], "", "a malformed address is no address")
	eq(int(c["block"]), 28300000)
	eq(WorldFlavour.clean_pin("x")["world"], "")
