extends TestCase
## The ground must be a pure function of the territory's numbers: her specimen in relief (QingdomLand, Phase 11),
## sampled on a grid, with its ink field.

const ILLINOIS := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
## Pinned at n=33. If the land changes on purpose, bump JuliaHeightfield.VERSION (invalidates caches) and update this.
## v5 (2026-12-03): the qingdom land replaces the Julia set (QingdomLand v1, matched to the site's lib/qingdom-land.js).
const PINNED := {"0xd127839b83cbf537c29b7d268c135f745a0da2e8": -487399483541141537}  # v7: her trigrams' ranges


func _q(addr: String) -> Dictionary:
	return Registry.get_territory(addr)


func test_deterministic() -> void:
	var q := _q(ILLINOIS)
	var a := JuliaHeightfield.compute(q, 33)
	var b := JuliaHeightfield.compute(q, 33)
	eq(a.fingerprint(), b.fingerprint(), "same input, same ground")
	eq(a.heights.size(), 33 * 33)
	eq(a.ink, b.ink, "same ink")
	eq(a.ink_n, 33, "ink at the grid's size below 512")


func test_pinned_fingerprint() -> void:
	var a := JuliaHeightfield.compute(_q(ILLINOIS), 33)
	if PINNED[ILLINOIS] == 0:
		fail("pin me: fingerprint = %d" % a.fingerprint())
		return
	eq(a.fingerprint(), PINNED[ILLINOIS], "land changed without a VERSION bump?")


func test_grid_is_the_kernel() -> void:
	# Every stored height is QingdomLand.height() at its grid point (the threads and bins change nothing).
	var q := _q(ILLINOIS)
	var hf := JuliaHeightfield.compute(q, 65)
	var sp := JuliaHeightfield.sample_spacing(65)
	var worst := 0.0
	for r in range(0, 65, 4):
		for c in range(0, 65, 3):
			var x := -JuliaHeightfield.SIZE_M * 0.5 + c * sp
			var z := -JuliaHeightfield.SIZE_M * 0.5 + r * sp
			worst = maxf(worst, absf(hf.heights[r * 65 + c] - QingdomLand.height(hf.plan, x, z)))
	check(worst < 1e-5, "grid = kernel (worst %s m)" % str(worst))
	eq(hf.plan.id, Qingdom.of(q).id, "the organism is Qingdom's")


func test_core_is_flat_on_the_plain() -> void:
	var hf := JuliaHeightfield.compute(_q(ILLINOIS), 65)
	near(hf.height_at(0.0, 0.0), hf.core_height, 1e-4, "centre")
	near(hf.height_at(10.0, -12.0), hf.core_height, 1e-4, "inside the core disc")
	near(hf.height_at(-70.0, 80.0), hf.core_height, 1e-4, "the plain reaches 120 m")
	near(hf.core_height, JuliaHeightfield.PLATEAU_M, 1e-6, "the Core sits on the plain's height")


func test_different_territories_differ() -> void:
	var all: Array = Registry.all()
	var ha := JuliaHeightfield.compute(all[0], 33)
	var hb := JuliaHeightfield.compute(all[1], 33)
	check(ha.fingerprint() != hb.fingerprint(), "two territories, two grounds")


func test_cache_roundtrip() -> void:
	var q := _q(ILLINOIS)
	var path := JuliaHeightfield.cache_path(ILLINOIS, 33)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var fresh := JuliaHeightfield.for_territory(q, 33)
	check(FileAccess.file_exists(path), "cached to disk")
	var cached := JuliaHeightfield.for_territory(q, 33)
	eq(cached.fingerprint(), fresh.fingerprint(), "cache returns identical heights")
	eq(cached.ink, fresh.ink, "and the same ink")
	eq(cached.plan.id, fresh.plan.id, "and its plan")


func test_ground_has_real_relief_and_meets_the_border() -> void:
	# Several territories: the forms rise over the Core's plain, cuts stay above 0 m, the Core stays on the
	# plain, and every border sits at 0 m.
	var all: Array = Registry.all()
	for a in [ILLINOIS, all[1]["address"], all[7]["address"], all[200]["address"]]:
		var q := _q(a)
		var hf := JuliaHeightfield.compute(q, 65)
		var lo := INF
		var hi := -INF
		for h in hf.heights:
			lo = minf(lo, h)
			hi = maxf(hi, h)
		check(hi - hf.core_height >= 4.0, "%s: forms rise %.1f m over the Core" % [q["name"], hi - hf.core_height])
		check(hi <= JuliaHeightfield.PLATEAU_M + 80.0, "%s: bounded (%.1f m; her trigrams' ranges stand up to ~65 m over the plain)" % [q["name"], hi])
		check(lo >= 0.0, "%s: no pit under the border's level (%.1f m)" % [q["name"], lo])
		for i in hf.n:
			near(hf.heights[i], 0.0, 1e-6, "north border at 0 m")
			near(hf.heights[(hf.n - 1) * hf.n + i], 0.0, 1e-6, "south border at 0 m")
			near(hf.heights[i * hf.n], 0.0, 1e-6, "west border at 0 m")
			near(hf.heights[i * hf.n + hf.n - 1], 0.0, 1e-6, "east border at 0 m")


func test_walkable_at_full_resolution() -> void:
	# 1 m samples, as the collider: the slopes stay walkable (only terrace risers are steep, on purpose).
	for a in [ILLINOIS, "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"]:
		var hf := JuliaHeightfield.compute(_q(a), 363)
		var st := hf.slope_stats()
		check(float(st["p95"]) < 42.0, "%s: p95 %.1f° (ranges since v3: most of the land still under 45°)" % [a, float(st["p95"])])
		check(float(st["max"]) < 72.0, "%s: max %.1f°" % [a, float(st["max"])])
		check(float(st["steep_pct"]) < 6.0, "%s: %.2f%% over 40° (a range's steep faces; its ridges climb)" % [a, float(st["steep_pct"])])


func test_inside_marks_the_raised_forms() -> void:
	var hf := JuliaHeightfield.compute(_q(ILLINOIS), 65)
	var on := 0
	for k in hf.inside.size():
		on += hf.inside[k]
		if hf.inside[k] == 1:
			check(hf.heights[k] > 0.5, "a raised form stands above the border's level")
	check(on > 0 and on < hf.inside.size() / 2, "the forms cover part of the land (%d of %d)" % [on, hf.inside.size()])
	var c := 32 * 65 + 32
	eq(hf.inside[c], 0, "the Core plain is not a form")


func test_ink_field() -> void:
	var hf := JuliaHeightfield.compute(_q(ILLINOIS), 129)
	eq(hf.ink.size(), 129 * 129 * 3)
	var img := hf.ink_image()
	check(img != null and img.get_width() == 129, "an RGB image for the shader")
	var near_o := 0
	var near_s := 0
	for k in 129 * 129:
		if hf.ink[k * 3] < 40:
			near_o += 1
		if hf.ink[k * 3 + 1] < 40:
			near_s += 1
			check(hf.ink[k * 3 + 2] > 0, "segment ink carries its unit's level")
	check(near_o > 50, "the organism's outlines are drawn (%d texels)" % near_o)
	check(near_s > 50, "the segments' outlines are drawn (%d texels)" % near_s)


func test_progress_clears_when_done() -> void:
	var q := _q(ILLINOIS)
	eq(JuliaHeightfield.progress_of(ILLINOIS, 65), -1.0, "nothing running")
	var hf := JuliaHeightfield.compute(q, 65)
	eq(JuliaHeightfield.progress_of(ILLINOIS, 65), -1.0, "cleared when the compute returns")
	eq(hf.fingerprint(), JuliaHeightfield.compute(q, 65).fingerprint(), "progress tracking leaves the result alone")


func test_loading_bar_overall() -> void:
	near(Warp.overall(0.5, false, 0, 0), 0.5, 1e-6, "no neighbours: the ground is the bar")
	near(Warp.overall(-1.0, true, 0, 4), 0.8, 1e-6, "ground done, neighbours to go")
	near(Warp.overall(-1.0, true, 2, 4), 0.9, 1e-6, "half the neighbours")
	near(Warp.overall(1.0, false, 4, 4), 1.0, 1e-6, "all done")
	near(Warp.overall(-1.0, false, 0, 4), 0.0, 1e-6, "not started")


func test_legible_label_scale() -> void:
	near(LegibleLabels.scale_for(0.5, 10.0, 620.0), 1.0, 1e-6, "near: its own size")
	var s := LegibleLabels.scale_for(0.5, 30.0, 620.0)
	near(0.5 * s * 620.0 / 30.0, LegibleLabels.MIN_PX, 1e-3, "farther: grown to the minimum on-screen size")
	near(LegibleLabels.scale_for(0.5, 5000.0, 620.0), LegibleLabels.MAX_SCALE, 1e-6, "capped")
	var far := LegibleLabels.far_for(0.5)
	near(0.5 * LegibleLabels.MAX_SCALE * LegibleLabels.FOCAL_REF / far, LegibleLabels.MIN_PX, 1e-3, "ends where even the cap is too small")
