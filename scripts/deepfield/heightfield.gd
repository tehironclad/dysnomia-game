class_name JuliaHeightfield
extends RefCounted
## A territory's ground: her specimen in relief (Phase 11, docs/phase11/land.md). The heights are QingdomLand's,
## the port of the site's lib/qingdom-land.js (golden-checked), sampled on a grid: the Core plain, the organism's die
## as the large form, a chain of four segment units on each quarter's axis sized by its pin levels, the body's edge
## falling to 0 m at the border. Deterministic: 64-bit doubles on the CPU, the same heights on every machine and on
## the site's chart; the GPU only adds light.
##
## The class keeps its old name: until Phase 11 this was the filled Julia set of the territory's Deep Field numbers
## (retired with the fractals; LEARNINGS §11 "Relief" describes the old model). About twenty scripts read it through
## this API (heights, inside, n, core_height, height_at, for_territory, sample_spacing, …), so the name stays until
## a mechanical rename.
##
## Besides the heights it carries the plate's ink: for each texel of an ink_n² field, the distance to the nearest
## outline of the organism's form and of the segments' forms, and the pin level of that segment's unit (the ground
## shader draws them as her ink lines).

const SIZE_M := QingdomLand.SIZE_M  ## territory edge (m), 724 since 2026-11-24
const PLATEAU_M := QingdomLand.CORE_H  ## the Core plain's height (m)
const PLAIN_IN_M := QingdomLand.PLAIN_IN_M  ## the forms fade in from here…
const PLAIN_OUT_M := QingdomLand.PLAIN_OUT_M  ## …and are whole from here
const EDGE_BLEND_M := QingdomLand.BEVEL_M  ## the land falls to 0 m over the border's outer metres
const MAX_ITER := 140  ## probe() only (DeepField's emblem framing)
const BIN_M := 16.0  ## the primitive bins' cell (m)
const INK_TEX := 725  ## ink texels per side at most (≈ 1 m at the territory's 724 m, as the heights)
const CACHE_DIR := "user://cache/terrain"
## Bump when the land changes (invalidates caches). 3: SIZE_M 512 → 724; 4: the Core plain 120/190 m;
## 5: the qingdom land (QingdomLand v1) replaces the Julia set, with the ink field.
const VERSION := 7  ## 6: her organism–segment pairs in the land (QingdomLand v2); 7: her trigrams' ranges (v3)

## Progress of computes in flight, for a loading screen (Warp): cache path → 0..1. Written by
## the compute's own threads under the lock; read with progress_of(). No effect on the result.
static var _plock := Mutex.new()
static var _progress := {}

var n := 257  ## samples per side
var heights := PackedFloat32Array()  ## row-major (z rows, x columns), n*n, metres
var inside := PackedByteArray()  ## 1 where the sample stands on one of the specimen's raised forms (> 0.75 m)
var core_height := 0.0
var plan: Dictionary = {}  ## QingdomLand.plan() of the territory
var address := ""
var ink := PackedByteArray()  ## ink_n² × RGB: organism outline distance, segment outline distance (0..INK_M → 0..255), unit level
var ink_n := 0


static func sample_spacing(samples: int) -> float:
	return SIZE_M / float(samples - 1)


## Escape data of the Julia set z ↦ z^D + c at one complex point: [inside(bool), trap, de, nu, iterations, log|z|].
## No longer the ground: DeepField uses it to frame its emblems.
static func probe(p: Dictionary, zx: float, zy: float, max_iter: int = MAX_ITER) -> Array:
	var c: Array = p["c"]
	var c0: float = c[0]
	var c1: float = c[1]
	var d: int = p["power"]
	var dx := 1.0
	var dy := 0.0
	var m := 0.0
	var trap := 1e9
	var i := 0
	while i < max_iter:
		var px1 := 1.0
		var py1 := 0.0
		for e in range(1, d):
			var t1 := px1 * zx - py1 * zy
			py1 = px1 * zy + py1 * zx
			px1 = t1
		var ndx := d * (px1 * dx - py1 * dy)
		dy = d * (px1 * dy + py1 * dx)
		dx = ndx
		var nzx := px1 * zx - py1 * zy + c0
		zy = px1 * zy + py1 * zx + c1
		zx = nzx
		m = zx * zx + zy * zy
		trap = minf(trap, m)
		if m > 1e4:
			break
		i += 1
	if i >= max_iter:
		return [true, trap, 0.0, float(max_iter), 0, 0.0]
	var rr := sqrt(m)
	var de := 0.5 * rr * log(rr) / maxf(1e-300, sqrt(dx * dx + dy * dy))
	var nu := i + 1 - log(log(rr)) / log(float(d))
	return [false, trap, de, nu, i + 1, log(rr)]


## Computes the ground (blocking) from a territory record {entropy, waat, address, creator}. `samples` − 1 should be
## even (the ground mesh takes every 2nd sample); SIZE_M + 1 gives 1 m spacing.
static func compute(q: Dictionary, samples: int = 257) -> JuliaHeightfield:
	var hf := JuliaHeightfield.new()
	var addr := String(q.get("address", "")).to_lower()
	hf.n = samples
	hf.address = addr
	hf.plan = QingdomLand.plan(q)
	var P: PackedFloat64Array = hf.plan.prims
	var key := cache_path(addr, samples)
	_set_progress(key, 0.0)
	var rb := QingdomLand.bins(hf.plan, BIN_M, false)
	var ib := QingdomLand.bins(hf.plan, BIN_M, true)
	hf.ink_n = mini(samples, INK_TEX)
	var count := samples * samples
	# Rows split over a few threads: every sample is independent, so the result is the same however it is split
	# (64-bit doubles, no shared state: each thread gets its own copies). Plain Threads: a WorkerThreadPool version
	# stalled in headless runs.
	var parts := clampi(OS.get_processor_count() - 1, 1, 6) if count >= 65536 else 1
	var hargs := []
	for t in parts:
		hargs.append([P.duplicate(), _copy(rb), samples, samples * t / parts, samples * (t + 1) / parts, key])
	var hs := PackedFloat32Array()
	var ins := PackedByteArray()
	for r in _split(_height_part, hargs):
		hs.append_array(r[0])
		ins.append_array(r[1])
	var tn := hf.ink_n
	var iparts := parts if tn * tn >= 65536 else 1
	var iargs := []
	for t in iparts:
		iargs.append([P.duplicate(), _copy(ib), tn, tn * t / iparts, tn * (t + 1) / iparts, key])
	var ink := PackedByteArray()
	for r in _split(_ink_part, iargs):
		ink.append_array(r)
	hf.heights = hs
	hf.inside = ins
	hf.ink = ink
	hf.core_height = hs[(samples / 2) * samples + samples / 2] if samples % 2 == 1 else QingdomLand.CORE_H
	_plock.lock()
	_progress.erase(key)  # done: nothing running (the caller caches it)
	_plock.unlock()
	return hf


const HEIGHT_SHARE := 0.75  ## the heights are most of a compute's time; the ink the rest


static func _copy(b: Dictionary) -> Dictionary:
	return {"cell": b.cell, "cells": b.cells, "start": (b.start as PackedInt32Array).duplicate(), "items": (b.items as PackedInt32Array).duplicate()}


## Runs fn with each of `arglists` (on threads when there are several); the results in order.
static func _split(fn: Callable, arglists: Array) -> Array:
	if arglists.size() <= 1:
		return [fn.callv(arglists[0])]
	var threads: Array = []
	for args in arglists:
		var th := Thread.new()
		th.start(fn.bindv(args))
		threads.append(th)
	var out: Array = []
	for th in threads:
		out.append(th.wait_to_finish())
	return out


## Heights and the raised-forms mask for rows [r0, r1), in chunks of 16 rows (progress between chunks).
static func _height_part(P: PackedFloat64Array, b: Dictionary, samples: int, r0: int, r1: int, key: String) -> Array:
	var hs := PackedFloat32Array()
	var ins := PackedByteArray()
	var r := r0
	while r < r1:
		var e := mini(r + 16, r1)
		var part := QingdomLand.grid_rows(P, b, samples, r, e)
		hs.append_array(part[0])
		ins.append_array(part[1])
		_add_progress(key, HEIGHT_SHARE * float(e - r) / samples)
		r = e
	return [hs, ins]


static func _ink_part(P: PackedFloat64Array, b: Dictionary, tn: int, r0: int, r1: int, key: String) -> PackedByteArray:
	var out := PackedByteArray()
	var r := r0
	while r < r1:
		var e := mini(r + 16, r1)
		out.append_array(QingdomLand.ink_rows(P, b, tn, r, e))
		_add_progress(key, (1.0 - HEIGHT_SHARE) * float(e - r) / tn)
		r = e
	return out


## A running compute's progress (0..1), or -1 when none is running for this territory and size.
static func progress_of(addr: String, samples: int) -> float:
	_plock.lock()
	var v: float = _progress.get(cache_path(addr, samples), -1.0)
	_plock.unlock()
	return v


static func _set_progress(key: String, v: float) -> void:
	_plock.lock()
	_progress[key] = v
	_plock.unlock()


static func _add_progress(key: String, dv: float) -> void:
	if key == "":
		return
	_plock.lock()
	_progress[key] = minf(0.99, float(_progress.get(key, 0.0)) + dv)
	_plock.unlock()


## Bilinear height at a world position (metres, centred on the territory).
func height_at(x: float, zw: float) -> float:
	var half := SIZE_M * 0.5
	var fx := clampf((x + half) / sample_spacing(n), 0.0, n - 1.001)
	var fz := clampf((zw + half) / sample_spacing(n), 0.0, n - 1.001)
	var x0 := int(fx)
	var z0 := int(fz)
	var tx := fx - x0
	var tz := fz - z0
	var h00 := heights[z0 * n + x0]
	var h10 := heights[z0 * n + x0 + 1]
	var h01 := heights[(z0 + 1) * n + x0]
	var h11 := heights[(z0 + 1) * n + x0 + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## Integer fingerprint of the heights (millimetres) for determinism tests.
func fingerprint() -> int:
	var h := 1469598103934665603
	for v in heights:
		h = (h ^ int(roundf(v * 1000.0))) * 1099511628211
	return h


## The ink field as an image (RGB8, ink_n²): R organism outline, G segment outline (0 on the line … 255 at INK_M or
## more), B the segment unit's pin level ((L + 1) × 64 − 1; 0 where no segment is near).
func ink_image() -> Image:
	if ink_n <= 0 or ink.size() != ink_n * ink_n * 3:
		return null
	return Image.create_from_data(ink_n, ink_n, false, Image.FORMAT_RGB8, ink)


# --- Cache -------------------------------------------------------------------------

static func cache_path(addr: String, samples: int) -> String:
	return "%s/v%d_%s_%d.bin" % [CACHE_DIR, VERSION, addr.to_lower(), samples]


## Loads from the on-disk cache or computes (and caches) the ground.
static func for_territory(q: Dictionary, samples: int = 257) -> JuliaHeightfield:
	var addr := String(q["address"]).to_lower()
	var path := cache_path(addr, samples)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var data = f.get_var() if f else null
		if data is Dictionary and data.get("n", 0) == samples and (data.get("heights") as PackedFloat32Array).size() == samples * samples \
				and int(data.get("ink_n", 0)) > 0 and (data.get("ink") as PackedByteArray).size() == int(data["ink_n"]) * int(data["ink_n"]) * 3:
			var hf := JuliaHeightfield.new()
			hf.n = samples
			hf.plan = QingdomLand.plan(q)
			hf.address = addr
			hf.heights = data["heights"]
			hf.inside = data["inside"]
			hf.core_height = data["core_height"]
			hf.ink = data["ink"]
			hf.ink_n = data["ink_n"]
			return hf
	var fresh := compute(q, samples)
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var w := FileAccess.open(path, FileAccess.WRITE)
	if w:
		w.store_var({"n": samples, "heights": fresh.heights, "inside": fresh.inside, "core_height": fresh.core_height,
			"ink": fresh.ink, "ink_n": fresh.ink_n})
	return fresh


# --- Previews ----------------------------------------------------------------------

## Slope statistics in degrees: {p50, p95, max, steep_pct (> 40°)}.
func slope_stats() -> Dictionary:
	var sp := sample_spacing(n)
	var angles := PackedFloat32Array()
	for r in range(1, n - 1):
		for c in range(1, n - 1):
			var gx := (heights[r * n + c + 1] - heights[r * n + c - 1]) / (2.0 * sp)
			var gz := (heights[(r + 1) * n + c] - heights[(r - 1) * n + c]) / (2.0 * sp)
			angles.append(rad_to_deg(atan(sqrt(gx * gx + gz * gz))))
	angles.sort()
	var steep := 0
	for a in angles:
		if a > 40.0:
			steep += 1
	return {"p50": angles[angles.size() / 2], "p95": angles[int(angles.size() * 0.95)],
		"max": angles[angles.size() - 1], "steep_pct": 100.0 * steep / angles.size()}


## Relief preview for reviewing landforms: height tinted (0 m dark blue, the plain slate, the forms pale),
## hillshaded, a contour every terrace step.
func relief_image() -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var light := Vector3(-0.6, 0.75, -0.3).normalized()
	var sp := sample_spacing(n)
	var low := Color("#0a1430")
	var mid := Color("#46506a")
	var top := Color("#e8e2d0")
	for r in n:
		for c in n:
			var hl := heights[r * n + maxi(c - 1, 0)]
			var hr := heights[r * n + mini(c + 1, n - 1)]
			var hu := heights[maxi(r - 1, 0) * n + c]
			var hd := heights[mini(r + 1, n - 1) * n + c]
			var nrm := Vector3(hl - hr, 2.0 * sp, hu - hd).normalized()
			var shade := 0.3 + 0.7 * clampf(nrm.dot(light), 0.0, 1.0)
			var h := heights[r * n + c]
			var base := low.lerp(mid, clampf(h / PLATEAU_M, 0.0, 1.0)) if h < PLATEAU_M \
				else mid.lerp(top, clampf((h - PLATEAU_M) / 16.0, 0.0, 1.0))
			var f := absf(fposmod(h, QingdomLand.TERRACE) - QingdomLand.TERRACE * 0.5)
			if f > QingdomLand.TERRACE * 0.47:
				base = base * 0.8
			img.set_pixel(c, r, base * shade)
	return img


## Preview in her plate's look (a stand-in for the GPU shader): the night body, each quarter faintly in its kingdom's
## night tint, the organism's outlines in her gold and the segments' in their kingdom's colour, lit by their level.
func preview_image() -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var light := Vector3(-0.6, 0.7, -0.4).normalized()
	var sp := sample_spacing(n)
	var night := Color("#0e0520")
	var body := Color("#2e1065")
	var gold := Color("#edc44c")
	for r in n:
		for c in n:
			var hl := heights[r * n + maxi(c - 1, 0)]
			var hr := heights[r * n + mini(c + 1, n - 1)]
			var hu := heights[maxi(r - 1, 0) * n + c]
			var hd := heights[mini(r + 1, n - 1) * n + c]
			var nrm := Vector3(hl - hr, 2.0 * sp, hu - hd).normalized()
			var shade := clampf(nrm.dot(light), 0.0, 1.0)
			var x := -SIZE_M * 0.5 + c * sp
			var z := -SIZE_M * 0.5 + r * sp
			var h := heights[r * n + c]
			var base := night.lerp(body, clampf(h / (PLATEAU_M + 12.0), 0.0, 1.0)) * (0.45 + 0.55 * shade)
			var side := QingdomLand.quarter_of(x, z)
			if side != "":
				var kc: Color = Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]].night
				base = base.lerp(kc * 0.5, 0.10)
				if ink_n > 0:
					var ti := clampi(int((z + SIZE_M * 0.5) / SIZE_M * ink_n), 0, ink_n - 1) * ink_n \
						+ clampi(int((x + SIZE_M * 0.5) / SIZE_M * ink_n), 0, ink_n - 1)
					var io := 1.0 - ink[ti * 3] / 255.0 * QingdomLand.INK_M / 2.4
					var isg := 1.0 - ink[ti * 3 + 1] / 255.0 * QingdomLand.INK_M / 2.0
					var lit := 0.45 + 0.55 * clampf((ink[ti * 3 + 2] + 1) / 256.0, 0.0, 1.0)
					base = base.lerp(gold, clampf(io, 0.0, 1.0) * 0.9)
					base = base.lerp(kc, clampf(isg, 0.0, 1.0) * lit)
			img.set_pixel(c, r, Color(minf(base.r, 1.0), minf(base.g, 1.0), minf(base.b, 1.0)))
	return img
