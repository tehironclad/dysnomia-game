extends TestCase
## The building kit (WP 19.1, LEARNINGS §116): rounded boxes face outward and sit inside their size; a flight's plan
## keeps every riser under RISER_MAX and its slope under the walker's struggle angle; a lift's ride never accelerates
## past ACC_MAX, lands exactly on its floor, and its doorway and car tests agree with the car's size.


## Every triangle of a BevelMesh winds clockwise seen from outside (Godot's front face) and its normals point out.
func test_rounded_boxes_face_outward() -> void:
	for spec in [[Vector3(1.0, 0.4, 0.6), 0.05, 2], [Vector3(0.14, 3.0, 0.14), 0.03, 2], [Vector3(2.0, 0.12, 2.0), 0.04, 1], [Vector3(1.0, 1.0, 1.0), 0.0, 2]]:
		var m := BevelMesh.box(spec[0], spec[1], spec[2])
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx := PackedInt32Array(arr[Mesh.ARRAY_INDEX]) if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var bad := 0
		var outward := 0
		var tris := (idx.size() if idx.size() > 0 else v.size()) / 3
		for t in tris:
			var i0 := idx[t * 3] if idx.size() > 0 else t * 3
			var i1 := idx[t * 3 + 1] if idx.size() > 0 else t * 3 + 1
			var i2 := idx[t * 3 + 2] if idx.size() > 0 else t * 3 + 2
			var cross := (v[i1] - v[i0]).cross(v[i2] - v[i0])
			if cross.length() < 1e-9:
				continue
			# Clockwise from outside: the counter-clockwise normal points inward
			if cross.dot(n[i0] + n[i1] + n[i2]) > 0.0:
				bad += 1
			var c := (v[i0] + v[i1] + v[i2]) / 3.0
			if c.dot(n[i0]) < 0.0:
				outward += 1
		eq(bad, 0, "winding of %s r %.2f" % [spec[0], spec[1]])
		eq(outward, 0, "normals point out of %s" % spec[0])
		var aabb := m.get_aabb()
		check(aabb.size.is_equal_approx(spec[0]) or (aabb.size - spec[0]).length() < 1e-3, "%s fills its size (%s)" % [spec[0], aabb.size])


func test_a_rounded_box_is_cached_and_its_radius_kept_in_bounds() -> void:
	check(BevelMesh.box(Vector3(1, 1, 1), 0.05, 2) == BevelMesh.box(Vector3(1, 1, 1), 0.05, 2), "one mesh for the same size")
	var thin := BevelMesh.box(Vector3(0.02, 1.0, 1.0), 0.5, 2)  # a radius bigger than the slab: clamped, still 2 cm thick
	near(thin.get_aabb().size.x, 0.02, 1e-3)


func test_a_flight_is_planned_by_the_stride_rule() -> void:
	for rise in [0.62, 1.0, 2.8, 3.0, 4.5, 6.4]:
		var p := StairKit.plan(rise)
		check(float(p["riser"]) <= StairKit.RISER_MAX + 1e-6, "riser %.3f under %.2f for %.2f m" % [p["riser"], StairKit.RISER_MAX, rise])
		near(float(p["riser"]) * int(p["steps"]), rise, 1e-5, "the risers add up to the rise")
		check(float(p["tread"]) >= StairKit.TREAD_MIN - 1e-6 and float(p["tread"]) <= StairKit.TREAD_MAX + 1e-6)
		check(float(p["slope_deg"]) < 35.0, "%.1f° under the struggle angle" % p["slope_deg"])
		near(float(p["run"]), float(p["tread"]) * int(p["steps"]), 1e-6)
	var p3 := StairKit.plan(3.0)
	eq(int(p3["steps"]), 17)
	near(float(p3["riser"]), 3.0 / 17.0, 1e-6)
	var fitted := StairKit.plan(3.0, 5.1)  # fitted to a room: the treads share the run
	near(float(fitted["run"]), 5.1, 1e-6)
	near(float(fitted["tread"]), 0.3, 1e-6)


## The collider's profile is convex and runs along the nosings: the first at (0, riser), the last at the rise.
func test_the_collider_runs_along_the_nosings() -> void:
	var p := StairKit.plan(2.8)
	var poly := StairKit.profile(p)
	eq(poly.size(), 5)
	near(poly[1].y, float(p["riser"]), 1e-6)
	near(poly[2].y, 2.8, 1e-6)
	near(poly[3].x, -float(p["run"]), 1e-6)
	# Convex: every turn the same way
	var sign := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var c := poly[(i + 2) % poly.size()]
		var z := (b - a).cross(c - b)
		if absf(z) < 1e-9:
			continue
		if sign == 0.0:
			sign = signf(z)
		check(signf(z) == sign, "the profile turns one way at %d" % i)


func test_a_ride_keeps_feet_on_the_floor_and_lands_on_it() -> void:
	for h in [0.5, 4.5, 6.4, 9.0, 30.0]:
		var T := LiftCar.duration(h, 2.4)
		near(LiftCar.travel(T, h, 2.4), h, 1e-5, "%.1f m ends on the floor" % h)
		eq(LiftCar.travel(0.0, h, 2.4), 0.0)
		var dt := 1.0 / 120.0
		var prev := 0.0
		var prev_v := 0.0
		var worst_a := 0.0
		var t := dt
		while t <= T + 1e-9:
			var x := LiftCar.travel(t, h, 2.4)
			check(x >= prev - 1e-6, "never goes back")
			var v := (x - prev) / dt
			worst_a = maxf(worst_a, absf(v - prev_v) / dt)
			check(v <= 2.4 + 1e-3, "never past the cruise speed")
			prev = x
			prev_v = v
			t += dt
		check(worst_a <= LiftCar.ACC_MAX * 1.05 + 0.01, "%.1f m: %.2f m/s² ≤ %.1f" % [h, worst_a, LiftCar.ACC_MAX])
	check(LiftCar.ACC_MAX < 3.2, "slower than this moon's fall: a rider going down keeps their feet down")
	check(LiftCar.SAFE_ACC < 3.2 * 0.8, "an express still leaves its rider most of their weight")


func test_inside_the_car_and_its_doorway() -> void:
	var inner := Vector2(1.6, 1.6)
	check(LiftCar.inside(Vector3(0.0, 0.0, 0.0), inner))
	check(LiftCar.inside(Vector3(0.79, 1.0, -0.79), inner))
	check(not LiftCar.inside(Vector3(0.9, 0.0, 0.0), inner), "past the side wall")
	check(not LiftCar.inside(Vector3(0.0, 3.0, 0.0), inner), "above the ceiling")
	check(LiftCar.in_doorway(Vector3(0.0, 0.0, 0.8), inner, 1), "on the +Z threshold")
	check(LiftCar.in_doorway(Vector3(0.2, 0.0, -1.1), inner, -1), "just outside the −Z doors")
	check(not LiftCar.in_doorway(Vector3(0.0, 0.0, 0.8), inner, -1), "the other face's doorway is not this one")
	check(not LiftCar.in_doorway(Vector3(0.0, 0.0, 0.0), inner, 1), "the middle of the car is no doorway")
	# a tower's small car (1.3 m): a rider a little off the middle does not hold its doors open; the threshold still does
	var small := Vector2(1.3, 1.3)
	check(not LiftCar.in_doorway(Vector3(0.0, 0.0, -0.18), small, -1), "near the middle of a small car is no doorway")
	check(LiftCar.in_doorway(Vector3(0.0, 0.0, -0.5), small, -1), "on a small car's threshold")
	check(LiftCar.in_doorway(Vector3(0.0, 0.0, -1.0), small, -1), "just outside a small car's doors")


## A deck with a shaft through it: the pieces cover the disc less the hole, none overlaps it, none has a hole of its own.
func test_a_slab_is_cut_round_its_shaft() -> void:
	var r := 12.0
	var hole := Rect2(-2.15, 6.0 - 2.15, 4.3, 4.3)
	var pieces := SlabCut.disc_minus_rect(r, 48, hole)
	eq(pieces.size(), 2, "two halves, each with a notch")
	var disc_area := 0.5 * 48.0 * r * r * sin(TAU / 48.0)
	var total := 0.0
	for p in pieces:
		total += SlabCut.area(p)
		check(not Geometry2D.decompose_polygon_in_convex(p).is_empty(), "decomposes into prisms")
		check(not Geometry2D.is_point_in_polygon(hole.get_center(), p), "the shaft's middle is open")
	near(total, disc_area - hole.get_area(), 1e-3)
	var roof := SlabCut.rect_minus_rect(Rect2(-6.5, -4.0, 13.0, 10.5), Rect2(-2.15, -2.15, 4.3, 4.3))
	var roof_area := 0.0
	for p in roof:
		roof_area += SlabCut.area(p)
	near(roof_area, 13.0 * 10.5 - 4.3 * 4.3, 1e-3)
	eq(SlabCut.disc_minus_rect(3.0, 24, Rect2(10.0, 10.0, 1.0, 1.0)).size(), 1, "a hole off the disc leaves it whole")
