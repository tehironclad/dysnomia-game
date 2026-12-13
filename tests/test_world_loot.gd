extends TestCase
## WP 28.3 (LEARNINGS §170): WORLD's loot as ranks and vehicle routes, read from what the chain holds. Values made up.

const ME := "0x1234567890abcdef1234567890abcdef12345678"
const Q := "0xb0ba7d36b7f0505879179ece7401f24eb653c6e1"


func _n(i: int) -> PackedInt64Array:
	return BigInt.from_int(i)


func test_ranks_from_holdings_and_land() -> void:
	var none := WorldLoot.ranks({"vitus": _n(0), "h2o": _n(0), "cells": 0, "towns": 0, "keeps": 0, "crowns": 0})
	eq(none.map(func(r): return r["earned"]), [false, false, false, false, false, false])
	check(WorldLoot.line(none).begins_with("none yet · next: Surveyor"), "the next rank says how")
	var some := WorldLoot.ranks({"vitus": _n(14), "h2o": _n(0), "cells": 3, "towns": 1})
	eq(WorldLoot.line(some).left(20), "Surveyor · Claimant ", "14 wei of VITUS is a take; 3 cells held")
	var unread := WorldLoot.ranks({"vitus": null, "h2o": null})
	eq(unread.map(func(r): return r["earned"]), [null, null, null, null, null, null], "unread is null, never false")
	eq(WorldLoot.line(unread), "—")
	var all := WorldLoot.ranks({"vitus": _n(1), "h2o": _n(1), "cells": 9, "towns": 3, "keeps": 1, "crowns": 1})
	eq(WorldLoot.line(all), "Surveyor · Claimant · Landholder · Dowser · Keeper · Land-crowned")


func test_vehicle_routes() -> void:
	eq(WorldLoot.vehicle("crawler", {"land_here": 0}), {}, "no land here")
	check(String(WorldLoot.vehicle("crawler", {"land_here": 2})["why"]).contains("2 cells of WORLD land here"))
	eq(WorldLoot.vehicle("hopper", {"towns": 2}), {})
	check(not WorldLoot.vehicle("hopper", {"towns": 3}).is_empty(), "land in 3 towns")
	eq(WorldLoot.vehicle("skimmer", {"h2o": null}), {}, "unread H2O opens nothing")
	check(not WorldLoot.vehicle("skimmer", {"h2o": _n(5)}).is_empty(), "H2O from a raid")
	eq(WorldLoot.vehicle("rover", {"land_here": 9}), {}, "no route for the others")


func test_vehicle_unlocks_take_the_world_route() -> void:
	var f := {"wallet": ME, "qing": Q, "identity": "ok", "has_yue": true, "bars": {}, "bars_block": 100,
		"territories": 942, "board": [], "board_note": "…", "board_block": 100}
	eq(VehicleUnlocks.evaluate("crawler", f)["state"], VehicleUnlocks.State.LOCKED, "no tower, no WORLD facts: locked")
	check(not String(VehicleUnlocks.evaluate("crawler", f)["why"]).contains("WORLD"), "no WORLD hint before WORLD is live")
	f["world"] = {"land_here": 0, "towns": 0, "h2o": _n(0)}
	check(String(VehicleUnlocks.evaluate("crawler", f)["why"]).ends_with("or WORLD land here"), "locked says the other way in")
	f["world"] = {"land_here": 1, "towns": 1, "h2o": _n(3)}
	eq(VehicleUnlocks.evaluate("crawler", f)["state"], VehicleUnlocks.State.OPEN, "a cell held here opens the crawler")
	eq(VehicleUnlocks.evaluate("skimmer", f)["state"], VehicleUnlocks.State.OPEN, "H2O opens the skimmer")
	eq(VehicleUnlocks.evaluate("hopper", f)["state"], VehicleUnlocks.State.LOCKED, "land in one town is not three")
	f["wallet"] = ""
	eq(VehicleUnlocks.evaluate("crawler", f)["state"], VehicleUnlocks.State.LOCKED, "no wallet: no route")
