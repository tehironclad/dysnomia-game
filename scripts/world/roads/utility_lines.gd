class_name UtilityLines
extends Node3D
## Power out along the roads (2026-12-06, the owner: "better infrastructure to the buildings and details"): a line of
## poles beside every road from the Core's ring out to the places and the border gates, a crossarm with three
## insulators on each, and three conductors sagging between neighbours. Scenery that follows the roads (TerritoryRoads,
## the territory's own), the same for everyone; never a fact. One MultiMesh per part: four draw calls in all.

const EVERY_M := 44.0        ## between poles along a road
const OFFSET_M := 8.5        ## from the road's centre line (outside the lamps)
const POLE_H := 8.0
const ARM_W := 2.4
const SAG_M := 0.7
const SEGS := 6              ## straight pieces a span
const CORE_KEEP_M := 72.0    ## the ring road and inside are the Core's (no overhead lines on the plaza)


## Pure: the pole chains along each road: [[{at: Vector2, dir: Vector2}]], a chain broken wherever a pole is left out
## (near a place, inside the Core's keep, past the border) so no line runs through anything.
static func chains(lines: Array, places: Array, half: float) -> Array:
	var out: Array = []
	for l in lines:
		var cur: Array = []
		var carry := EVERY_M * 0.5
		for i in l.size() - 1:
			var a: Vector2 = l[i]
			var b: Vector2 = l[i + 1]
			var len := a.distance_to(b)
			if len < 1e-4:
				continue
			var dir := (b - a) / len
			var s := carry
			while s < len:
				var p := a + dir * s + Vector2(dir.y, -dir.x) * OFFSET_M
				var ok := p.length() > CORE_KEEP_M and maxf(absf(p.x), absf(p.y)) < half - 6.0
				for pl in places:
					if p.distance_to(pl["at"]) < float(pl["r"]) + 10.0:
						ok = false
				if ok:
					cur.append({"at": p, "dir": dir})
				elif cur.size() > 0:
					if cur.size() > 1:
						out.append(cur)
					cur = []
				s += EVERY_M
			carry = s - len
		if cur.size() > 1:
			out.append(cur)
	return out


func build(lines: Array, places: Array, height_fn: Callable) -> void:
	name = "UtilityLines"
	var ch := chains(lines, places, JuliaHeightfield.SIZE_M * 0.5)
	if ch.is_empty():
		return
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.21, 0.24)
	steel.metallic = 0.7
	steel.roughness = 0.45
	var pole := CylinderMesh.new()
	pole.top_radius = 0.09
	pole.bottom_radius = 0.16
	pole.height = POLE_H
	pole.radial_segments = 6
	pole.rings = 1
	pole.material = steel
	var arm := BoxMesh.new()
	arm.size = Vector3(ARM_W, 0.12, 0.14)
	arm.material = steel
	var ins := CylinderMesh.new()
	ins.top_radius = 0.05
	ins.bottom_radius = 0.07
	ins.height = 0.32
	ins.radial_segments = 6
	ins.rings = 1
	ins.material = CoreDressing.glow_dim(Color("#7fe3ff"), 0.55)  # glass insulators: a dotted line of light at night
	var wire := BoxMesh.new()
	wire.size = Vector3(1.0, 0.06, 0.06)
	wire.material = CoreDressing.glow_dim(Color("#a8d8ff"), 0.3)  # hairlines that read against the black sky
	var poles: Array = []
	var arms: Array = []
	var inss: Array = []
	var wires: Array = []
	for c in ch:
		var tops: Array = []  ## per pole: the three insulator tips (world)
		for p in c:
			var at: Vector2 = p.at
			var dir: Vector2 = p.dir
			var y := float(height_fn.call(at.x, at.y))
			poles.append(Transform3D(Basis.IDENTITY, Vector3(at.x, y + POLE_H * 0.5 - 0.1, at.y)))
			var b := Basis(Vector3.UP, atan2(dir.x, dir.y))  # the arm across the line
			var top := Vector3(at.x, y + POLE_H - 0.5, at.y)
			arms.append(Transform3D(b, top))
			var across := b * Vector3.RIGHT
			var tips: Array = []
			for k in [-1, 0, 1]:
				var o: Vector3 = top + across * (k * ARM_W * 0.42) + Vector3(0, 0.22, 0)
				inss.append(Transform3D(Basis.IDENTITY, o))
				tips.append(o + Vector3(0, 0.16, 0))
			tops.append(tips)
		for i in tops.size() - 1:
			for k in 3:
				_span(wires, tops[i][k], tops[i + 1][k])
	for part in [[pole, poles], [arm, arms], [ins, inss], [wire, wires]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = part[1].size()
		for i in part[1].size():
			mm.set_instance_transform(i, part[1][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part[0] == pole else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 420.0 if part[0] == pole else 260.0
		add_child(mi)


## One conductor between two insulator tips: SEGS straight pieces along a parabola sagging SAG_M at mid-span.
static func _span(out: Array, a: Vector3, b: Vector3) -> void:
	var prev := a
	for s in range(1, SEGS + 1):
		var t := float(s) / SEGS
		var p := a.lerp(b, t) - Vector3(0, 4.0 * SAG_M * t * (1.0 - t), 0)
		var d := p - prev
		var len := d.length()
		if len > 1e-4:
			var x := d / len
			var z := x.cross(Vector3.UP).normalized()
			if z.length() < 0.5:
				z = Vector3.FORWARD
			var y := z.cross(x).normalized()
			out.append(Transform3D(Basis(x * len, y, z), (prev + p) * 0.5))
		prev = p
