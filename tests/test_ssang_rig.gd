extends TestCase
## WP 26.1: the Ssang rig on the plaza: where it stands, and what Use plays there.


func test_it_stands_clear() -> void:
	var at := SsangRig.AT
	for b in [[ArcadeFront.AT, 10.0], [LedgerFront.AT, 9.0], [ArenaFront.AT, 9.0], [Vector2(-26.0, 18.0), 7.0], [GarageSite.AT, 14.0]]:
		check(at.distance_to(b[0]) >= SsangRig.KEEP_R + float(b[1]) - 2.0, "clear of %s (%.1f m)" % [str(b[0]), at.distance_to(b[0])])
	check(absf(absf(at.x) - absf(at.y)) / sqrt(2.0) > 12.0, "off the diagonal roads (x = ±z)")
	check(at.length() < TerritoryRoads.RING_R, "inside the ring road")


func test_use_plays_practice_without_a_match() -> void:
	var p := SsangRigPlay.new()
	p.qing = "0x0000000000000000000000000000000000000001"
	eq(p.pick_mode(), "solo", "no match, nothing to watch: practice alone")
	p.want = "duo"
	eq(p.pick_mode(), "duo", "the keeper's station: two at one keyboard")
	p.free()
