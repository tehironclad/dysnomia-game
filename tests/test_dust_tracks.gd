extends TestCase
## Tracks in the dust (WP 15.7, DustTracks.advance): footprints alternate a stride apart, treads come in pairs, a warp
## or a door never prints the gap.


func _walk(kind: String, from: Vector2, to: Vector2, steps: int, half: float = 0.0) -> Array:
	var st := {}
	var out: Array = []
	for i in steps + 1:
		out.append_array(DustTracks.advance(st, from.lerp(to, float(i) / steps), kind, half))
	return out


func test_feet_alternate_a_stride_apart() -> void:
	var s := _walk("foot", Vector2.ZERO, Vector2(0.0, 7.3), 40)
	eq(s.size(), 10, "7.3 m at 0.72 m a step")
	for i in s.size():
		eq(s[i]["kind"], "foot_r" if i % 2 == 0 else "foot_l", "left, right, left…")
		check(absf(float(s[i]["yaw"])) < 1e-4, "facing +Z, the way walked")
		check(absf(absf((s[i]["at"] as Vector2).x) - DustTracks.FOOT_SIDE) < 1e-4, "each foot off the line")
	check(absf((s[2]["at"] as Vector2).y - (s[0]["at"] as Vector2).y - 2.0 * DustTracks.FOOT_STEP) < 1e-3, "a stride apart")
	check((s[0]["at"] as Vector2).x < 0.0 and (s[1]["at"] as Vector2).x > 0.0, "right foot on the right (facing +Z: −X), then the left")


func test_treads_come_in_pairs() -> void:
	var s := _walk("tread", Vector2.ZERO, Vector2(5.6, 0.0), 20, 0.85)
	eq(s.size(), 20, "5.6 m at 0.55 m a stamp, two wheels")
	for i in range(0, s.size(), 2):
		eq(s[i]["kind"], "tread")
		var a: Vector2 = s[i]["at"]
		var b: Vector2 = s[i + 1]["at"]
		check(absf(a.distance_to(b) - 1.7) < 1e-4, "the track's width apart")
		check(absf(a.x - b.x) < 1e-4, "side by side, across the way driven")
	check(absf(float(s[0]["yaw"]) - PI * 0.5) < 1e-4, "facing +X")


func test_a_jump_prints_no_gap() -> void:
	var st := {}
	eq(DustTracks.advance(st, Vector2.ZERO, "foot"), [], "the first position only starts the path")
	eq(DustTracks.advance(st, Vector2(0.0, 0.5), "foot").size(), 0, "under a step: nothing yet")
	eq(DustTracks.advance(st, Vector2(0.0, 40.0), "foot").size(), 0, "a warp or a door: no prints across it")
	eq(DustTracks.advance(st, Vector2(0.0, 40.4), "foot").size(), 0, "the path restarted where it landed")
	eq(DustTracks.advance(st, Vector2(0.0, 40.8), "foot").size(), 1, "then a step")
	eq(DustTracks.advance(st, Vector2(0.0, 40.8), "foot").size(), 0, "standing still prints nothing")
