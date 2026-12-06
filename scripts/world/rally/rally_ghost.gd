class_name RallyGhost
extends RefCounted
## Your best rally, driven again beside you (2026-12-06, the owner: "something to keep players engaged"): every run of
## the Regolith Rally records the vehicle's path, ten samples a second (Core-relative position, heading, pitch and roll);
## the run that sets your best on a territory in a vehicle is kept, and the next run there in that vehicle shows it as a
## see-through ghost from the green light, with your split against it at each checkpoint (−1.23 s ahead, +0.80 behind).
## Yours alone, on this machine (user://rally/<territory>_<vehicle>.ghost); never a chain fact, never sent anywhere.
## The course it was driven on is kept with it (RallyGhost.course_key): a ghost of another course is not shown.

const DIR := "user://rally"
const STRIDE := 7            ## floats a sample: t (ms), x, y, z, yaw, pitch, roll
const EVERY_MS := 100.0      ## a sample every tenth of a second
const MAX_SAMPLES := 9000    ## 15 minutes: a longer run keeps no ghost

static var dir := DIR        ## tests point this elsewhere


## Pure: the course's fingerprint (its checkpoints, to the metre): a ghost belongs to one course.
static func course_key(cps: Array) -> String:
	var parts := PackedStringArray()
	for c in cps:
		var at: Vector2 = c["at"]
		parts.append("%d,%d" % [roundi(at.x), roundi(at.y)])
	return ";".join(parts).sha256_text().substr(0, 16)


## Adds a sample when at least EVERY_MS has passed since the last (the first always). True when added.
static func push(samples: PackedFloat32Array, t_ms: float, rel: Vector3, yaw: float, pitch: float, roll: float) -> bool:
	var n := samples.size() / STRIDE
	if n >= MAX_SAMPLES:
		return false
	if n > 0 and t_ms - samples[(n - 1) * STRIDE] < EVERY_MS:
		return false
	samples.append_array(PackedFloat32Array([t_ms, rel.x, rel.y, rel.z, yaw, pitch, roll]))
	return true


## Pure: the ghost at time t_ms (Core-relative), interpolated between its samples: {at, yaw, pitch, roll, done}.
## Before the first sample it waits at the start; past the last it stands at the finish (done = true).
static func sample(samples: PackedFloat32Array, t_ms: float) -> Dictionary:
	var n := samples.size() / STRIDE
	if n == 0:
		return {}
	if t_ms <= samples[0]:
		return _at(samples, 0, 0, 0.0, false)
	if t_ms >= samples[(n - 1) * STRIDE]:
		return _at(samples, n - 1, n - 1, 0.0, true)
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:  # the last sample at or before t
		var mid := (lo + hi) / 2
		if samples[mid * STRIDE] <= t_ms:
			lo = mid
		else:
			hi = mid
	var t0 := samples[lo * STRIDE]
	var t1 := samples[hi * STRIDE]
	return _at(samples, lo, hi, (t_ms - t0) / maxf(t1 - t0, 0.001), false)


static func _at(s: PackedFloat32Array, a: int, b: int, f: float, done: bool) -> Dictionary:
	var i := a * STRIDE
	var j := b * STRIDE
	return {"at": Vector3(s[i + 1], s[i + 2], s[i + 3]).lerp(Vector3(s[j + 1], s[j + 2], s[j + 3]), f),
		"yaw": lerp_angle(s[i + 4], s[j + 4], f), "pitch": lerpf(s[i + 5], s[j + 5], f), "roll": lerpf(s[i + 6], s[j + 6], f),
		"done": done}


## Pure: a split against the ghost: "−1.23" (ahead), "+0.80" (behind), "±0.00"; "" with no ghost split there.
static func split_text(now_ms: int, ghost_splits: Array, i: int) -> String:
	if i < 0 or i >= ghost_splits.size():
		return ""
	var d := now_ms - int(ghost_splits[i])
	if d == 0:
		return "±0.00"
	return "%s%d.%02d" % ["−" if d < 0 else "+", absi(d) / 1000, (absi(d) % 1000) / 10]


static func _file(qing: String, kind: String) -> String:
	return "%s/%s_%s.ghost" % [dir, qing.to_lower(), kind]


## The kept ghost for a territory and vehicle on this course, or {} (none, or one of another course).
static func load_ghost(qing: String, kind: String, course: String) -> Dictionary:
	var f := FileAccess.open(_file(qing, kind), FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var(false)
	if not (d is Dictionary) or String(d.get("course", "")) != course or not (d.get("samples") is PackedFloat32Array):
		return {}
	if (d.samples as PackedFloat32Array).size() < STRIDE * 2 or (d.samples as PackedFloat32Array).size() % STRIDE != 0:
		return {}
	return d


## Keeps a run as the ghost: {course, ms, splits, samples, kind}.
static func save_ghost(qing: String, kind: String, course: String, ms: int, splits: Array, samples: PackedFloat32Array) -> bool:
	if samples.size() < STRIDE * 2:
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(_file(qing, kind), FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"course": course, "ms": ms, "splits": splits.duplicate(), "samples": samples, "kind": kind}, false)
	return true


## Pure: should this finished run be kept as the ghost? A new best, or the first run on a course with no ghost yet.
static func keeps(new_best: bool, ghost: Dictionary, ms: int) -> bool:
	return new_best or ghost.is_empty() or ms < int(ghost.get("ms", 1 << 30))
