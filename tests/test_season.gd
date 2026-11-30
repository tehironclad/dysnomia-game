extends TestCase
## Seasons (pure) and the streak flame rule.

const H := "0x8f3a1c5b2d4e6f70819a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f70"


func test_season_index_and_name() -> void:
	eq(Season.index(0), 0)
	eq(Season.index(Season.SEASON_BLOCKS - 1), 0)
	eq(Season.index(28_185_515), 281)
	eq(Season.start(28_185_515), 28_100_000)
	eq(Season.blocks_left(28_185_515), 14_485)
	var n := Season.name_of(H)
	eq(n, Season.name_of(H), "deterministic")
	var parts := n.split(" ")
	eq(parts.size(), 2)
	check(Season.FIRST.has(parts[0]) and Season.SECOND.has(parts[1]), "two words from the lists: %s" % n)
	eq(Season.name_of("nope"), "")
	eq(Season.label(28_185_515, "nope"), "season 281", "unread hash: the number alone")
	check(Season.label(28_185_515, H).begins_with("season 281 · "))
	var seen := {}
	for i in 200:
		seen[Season.name_of("0x%064x" % (i * 7919 + 3))] = true
	check(seen.size() > 60, "names vary: %d of 200" % seen.size())


func test_flame_rule() -> void:
	check(not BarColumns.flame_for(0) and not BarColumns.flame_for(2))
	check(BarColumns.flame_for(3) and BarColumns.flame_for(30))
