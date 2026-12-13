extends TestCase
## WP 30.1 (LEARNINGS §179): a keep as a place to visit. Facts from the first keep (enteh's Illinois Coin GWAT); words made up.

const K := "0x9b41a4087abedd55b77e255978b99c2cfd7e7053"
const P := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const ME := "0x18f621662d6a1f23700ea32d146b32195dc33111"


func _keep() -> Dictionary:
	return {"address": K, "parent": P, "waat": "14", "block": 28294138, "tx": "0xd89c", "name": "enteh's Illinois Coin GWAT",
		"symbol": "骨ILLINOIS", "spawner": ME}


func test_a_keep_as_a_registry_record() -> void:
	var r := KeepBook.registry_record(_keep(), ["0x5", "0x" + "f".repeat(64)], {"entropy": "66243847698460", "cover_charge": "0", "bouncer_divisor": "32"})
	eq([r["address"], r["asset"], r["keep_of"], r["waat"], r["entropy"], r["creator"], r["keep"], r["gwat"]],
		[K, P, P, "14", "66243847698460", ME, true, true])
	eq(r["lon_word"], "0".repeat(63) + "5", "words are 64 hex digits, no 0x, as the registry keeps them")
	eq(r["lat_word"], "f".repeat(64))
	check(r.has("lat") and r.has("lon"), "projected like any QING")
	var none := KeepBook.registry_record(_keep(), [], {})
	check(not none.has("lon_word") and none["entropy"] == "", "unread words and fields stay unread, never invented")


func test_the_registry_opens_a_keep_but_never_lists_it() -> void:
	var reg = Engine.get_main_loop().root.get_node("Registry")
	var n: int = reg.count()
	reg.add_keep(KeepBook.registry_record(_keep(), [], {}))
	check(reg.is_keep(K.to_upper().replace("0X", "0x")), "case-blind")
	eq(String(reg.get_territory(K)["name"]), "enteh's Illinois Coin GWAT", "Warp and the town scene find it")
	eq(reg.count(), n, "not in the MAP list: the Field, the season and the towns' lists stay MAP's")
	check(not reg.has_territory(K), "has_territory stays MAP's")
	reg._keeps.erase(K)


func test_the_words() -> void:
	var line := KeepBook.visit_line(KeepBook.registry_record(_keep(), [], {}), "Illinois Coin QING", "enteh")
	eq(line, "KEEP · enteh's Illinois Coin GWAT · spawned by enteh from Illinois Coin QING at block 28,294,138 · WORLD land: Code and raids run here, a plain Su reverts · /go back")
	check(KeepBook.SU_REVERTS.contains("reverts") and KeepBook.SU_REVERTS.contains("Code"), "the Su panel says why, and where land is taken")
	eq(RoomVerbs.parse("territory", "/go back"), {"verb": "go", "noun": "back", "why": ""})


func test_a_code_simulated_at_a_keep() -> void:
	eq(KeepBook.code_sim_words({}, 0, 0)["state"], "unread")
	eq(KeepBook.code_sim_words({"ok": false, "kind": "transport"}, 0, 0)["state"], "unread", "a failed read is not a revert")
	var run := KeepBook.code_sim_words({"ok": true, "block": 28296750}, 0, 1)
	eq(run["state"], "run")
	check(String(run["line"]).contains("cell (0, +1)") and String(run["line"]).contains("28,296,750"))
	var rv := KeepBook.code_sim_words({"ok": false, "kind": "revert", "revert": "OutOfRange"}, 2, 0)
	eq([rv["state"], rv["line"]], ["reverts", "A Code at cell (+2, 0), simulated from your wallet: it reverts (OutOfRange)."])
