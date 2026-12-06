class_name CoreEmbryo
extends Node3D
## Her embryo at the Core (2026-12-06; docs/RESEARCH_UNIQUE_2026-12-06.md #5): her organism grown from the plaza's ball
## grid (DevelopmentSite.ball_grid), in the kingdom the territory's own pins choose, at the stage its tier has reached.
##
## Hers (The QFNs Book vol III §XVII, verified; her table in Mongolian): an embryonic seed of "16 active center balls +
## 240 endosperm reserve balls" matures across "4 Developmental Stages (Stage 0: 16 balls -> Stage 1: 64 balls -> Stage 2:
## 144 balls -> Stage 3: 256 balls) into Plant (Plantae, ZORSE-Stator ~80%), Animal (Animalia, ZORSE-Rotor ~75%), or
## Fungal (Fungi, ZORSE-Bridge 50/50%)", guided stage by stage by her four Japanese applications (Scheuchzer's: 水位律動器,
## 蒸気調圧弁, 磁心再生機, 憲法反射鏡) and four Tibetan daemons (Chu-tshad, Rlangs-shugs, Rtsa-thig, Thig-le Srung-ma). Her
## stages: Plant: a seed whose trough drinks the first water; root and bud; a xylem sapling; the full tree that sets a new
## seed. Animal: blastula/gastrula; the larva, "Cardinal Scheuchzer's Andrias" with its gill siphon; the young metamorph;
## the imago, "Scheuchzer +1000" locked. Fungi: a basidiospore on a ~210 mV sensor; the first hypha along the X/Y lines; the
## mycelial net; the fruiting body whose ballistospore catapult launches a new embryo.
## Ours: the stage = the development tier − 1 (her 16/64/144/256 balls are the plaza's 4², 8², 12², 16² grids), the kingdom
## from the package's balance (rotor share ≥ 0.6 Animal, ≤ 0.4 Plant, between Fungus; no balance read: no organism), where
## it grows (the paddle's north-west), every shape, and its answers to a verified Beat (a pulse) and Su (a seed drops, a
## spore is launched). Territory state only.

const AT := Vector2(-15.5, -15.5)  ## Core-relative: the die paddle's north-west, clear of the Fornax well (7 m)
const GUIDES := [["Suii Ritsudō-ki", "Chu-tshad"], ["Jōki Chōatsu-ben", "Rlangs-shugs"], ["Jishin Saisei-ki", "Rtsa-thig"], ["Kenpō Hansha-kyō", "Thig-le"]]
const STAGE_NAMES := {
	"plant": ["the seed (its trough drinks the first water)", "root and bud", "the xylem sapling", "the full tree (it sets a new seed)"],
	"animal": ["the blastula", "the larva: Scheuchzer's Andrias, its gills", "the young metamorph", "the imago (Scheuchzer +1000)"],
	"fungus": ["the spore on its ~210 mV sensor", "the first hypha, along the X/Y lines", "the mycelial net", "the fruiting body (its catapult)"],
}
const BALLS := [16, 64, 144, 256]

var kingdom := ""   ## plant | animal | fungus | "" (no balance read)
var stage := -1     ## 0..3, −1 = no balls yet
var _t := 0.0
var _pulse := 0.0
var _parts: Array = []     # [node, kind]
var _spores: Array = []    # [node, t, from, to]
var _plate: Label3D
var _eye_mat: StandardMaterial3D


# --- Pure ---------------------------------------------------------------------------------------

## Pure: the kingdom her rule picks from the package's balance ({rotor, stator}, each 0..72); "" when nothing was read.
static func kingdom_of(balance: Dictionary) -> String:
	var r := int(balance.get("rotor", 0))
	var s := int(balance.get("stator", 0))
	if r + s <= 0:
		return ""
	var share := float(r) / float(r + s)
	if share >= 0.6:
		return "animal"
	if share <= 0.4:
		return "plant"
	return "fungus"


## Pure: the stage a development tier has reached (her 16/64/144/256 balls = Outpost/Settlement/Town/City); −1 below.
static func stage_of(tier: int) -> int:
	return clampi(tier - 1, -1, 3)


## Pure: the plate's words.
static func plate_text(k: String, s: int, balance: Dictionary) -> String:
	var r := int(balance.get("rotor", 0))
	var st := int(balance.get("stator", 0))
	var share := "rotor %d : stator %d" % [r, st]
	if k == "":
		return "HER EMBRYO\nkingdom: —  (the package's pins were not read)"
	var name := {"plant": "PLANT", "animal": "ANIMAL", "fungus": "FUNGUS"}[k] as String
	if s < 0:
		return "HER EMBRYO · %s (%s)\nno balls yet: it begins at Outpost, her 16" % [name, share]
	return "HER EMBRYO · %s (%s)\nstage %d of 4 · %d balls · %s\nguided by %s + %s Srung-ma" % [name, share, s + 1, BALLS[s],
		STAGE_NAMES[k][s], GUIDES[s][0], GUIDES[s][1]]


# --- Building -----------------------------------------------------------------------------------

## `preview` (tools only, "kingdom:stage"): that form, its plate saying PREVIEW.
func build(territory: Dictionary, tier: int, height_fn: Callable, preview := "") -> void:
	name = "Embryo"
	var y := float(height_fn.call(AT.x, AT.y)) if height_fn.is_valid() else 0.0
	position = Vector3(AT.x, y, AT.y)
	var pkg := QfnPackage.of(territory) if String(territory.get("entropy", "")) != "" else {}
	var balance: Dictionary = pkg.get("balance", {})
	kingdom = kingdom_of(balance)
	stage = stage_of(tier)
	if preview.contains(":"):
		kingdom = preview.get_slice(":", 0)
		stage = clampi(int(preview.get_slice(":", 1)), 0, 3)
	_plate = Label3D.new()
	_plate.font = DeepFieldTheme.mono_font()
	_plate.font_size = 30
	_plate.pixel_size = 0.0048
	_plate.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_plate.modulate = Color(0.85, 1.0, 0.9, 0.92)
	_plate.outline_size = 8
	_plate.outline_modulate = Color(0.02, 0.05, 0.03, 0.9)
	_plate.text = plate_text(kingdom, stage, balance) + ("\nPREVIEW: not this territory's" if preview != "" else "")
	NearLabel.near(_plate, 40.0)
	add_child(_plate)
	_plate.position = Vector3(0, [2.2, 3.6, 7.0, 14.0][maxi(stage, 0)], 0)
	if kingdom == "" or stage < 0:
		return
	var light := OmniLight3D.new()
	light.light_color = {"plant": Color("#9dffb0"), "animal": Color("#ff9fb3"), "fungus": Color("#cfefff")}[kingdom]
	light.omni_range = [3.0, 5.0, 9.0, 16.0][stage]
	light.light_energy = 1.4
	light.position = Vector3(2.0, [1.0, 2.0, 4.0, 7.0][stage], 2.0)
	add_child(light)
	match kingdom:
		"plant": _plant(stage)
		"animal": _animal(stage)
		"fungus": _fungus(stage)


func _mat(c: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.rim_enabled = true
	m.rim = 0.4
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = glow
	return m


func _clear(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	m.rim_enabled = true
	m.rim = 0.8
	m.emission_enabled = true
	m.emission = Color(c.r, c.g, c.b)
	m.emission_energy_multiplier = 0.4
	return m


func _ell(parent: Node3D, mat: Material, at: Vector3, radii: Vector3, segs := 20) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = segs
	s.rings = maxi(6, segs / 2)
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = mat
	mi.position = at
	mi.scale = radii
	parent.add_child(mi)
	return mi


func _rod(parent: Node3D, mat: Material, a: Vector3, b: Vector3, r0: float, r1 := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r0 if r1 < 0.0 else r1
	c.height = a.distance_to(b)
	c.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.1:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	parent.add_child(mi)
	return mi


## Plant: her seed in its trough; root and bud; the xylem sapling; the full tree.
func _plant(s: int) -> void:
	var bark := _mat(Color("#6b4a2e"), 0.85, 0.0, 0.12)
	var leaf := _mat(Color("#5fd47a"), 0.55, 0.0, 0.45)  # luminous under a black sky (her neon ground)
	var leaf2 := _mat(Color("#a8f5b8"), 0.5, 0.0, 0.6)
	var xylem := _mat(Color("#9dffb0"), 0.4, 0.0, 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x91a7
	match s:
		0:
			var trough := CylinderMesh.new()
			trough.top_radius = 0.7
			trough.bottom_radius = 0.55
			trough.height = 0.25
			var tm := MeshInstance3D.new()
			tm.mesh = trough
			tm.material_override = _mat(Color(0.3, 0.32, 0.36), 0.5, 0.6)
			tm.position.y = 0.12
			add_child(tm)
			_ell(self, _clear(Color(0.3, 0.7, 1.0, 0.6)), Vector3(0, 0.24, 0), Vector3(0.6, 0.02, 0.6))
			var seed := _ell(self, _mat(Color("#c8f07a"), 0.2, 0.3, 1.4), Vector3(0, 0.5, 0), Vector3(0.22, 0.3, 0.22), 4)
			_anim(seed, "spin")
		1:
			_rod(self, leaf, Vector3.ZERO, Vector3(0, 1.6, 0), 0.07, 0.05)
			for sx in [-1.0, 1.0]:
				var l := _ell(self, leaf, Vector3(sx * 0.35, 1.6, 0), Vector3(0.35, 0.06, 0.18))
				l.rotation.z = sx * 0.3
				_anim(l, "sway")
			# Her roots: the south root reaching out over the balls, the north ones short.
			for k in 7:
				var a := deg_to_rad(60.0 + k * 10.0) if k < 4 else deg_to_rad(250.0 + (k - 4) * 20.0)
				var len := 4.5 if k < 4 else 1.8
				_rod(self, xylem, Vector3(0, 0.05, 0), Vector3(cos(a) * len, 0.05, sin(a) * len), 0.04, 0.015)
		2:
			var h := 4.6
			_rod(self, bark, Vector3.ZERO, Vector3(0, h, 0), 0.28, 0.12)
			for k in 4:  # xylem lines up the trunk
				var a := TAU * k / 4.0
				_rod(self, xylem, Vector3(cos(a) * 0.27, 0.1, sin(a) * 0.27), Vector3(cos(a) * 0.12, h - 0.2, sin(a) * 0.12), 0.025)
			for k in 6:
				var a := TAU * k / 6.0 + 0.4
				var at := Vector3(0, 2.2 + k * 0.4, 0)
				var tip := at + Vector3(cos(a) * 1.6, 0.9, sin(a) * 1.6)
				_rod(self, bark, at, tip, 0.08, 0.04)
				_anim(_ell(self, leaf, tip, Vector3(0.9, 0.6, 0.9)), "sway")
			_anim(_ell(self, leaf, Vector3(0, h + 0.4, 0), Vector3(1.2, 0.9, 1.2)), "sway")
		3:
			var h := 9.0
			_rod(self, bark, Vector3.ZERO, Vector3(0, h * 0.7, 0), 0.75, 0.35)
			for k in 5:  # buttress roots over the balls
				var a := TAU * k / 5.0
				_rod(self, bark, Vector3(cos(a) * 0.4, 0.6, sin(a) * 0.4), Vector3(cos(a) * 2.4, 0.0, sin(a) * 2.4), 0.3, 0.08)
			for k in 6:
				var a := TAU * k / 6.0
				_rod(self, xylem, Vector3(cos(a) * 0.72, 0.3, sin(a) * 0.72), Vector3(cos(a) * 0.36, h * 0.68, sin(a) * 0.36), 0.04)
			var tips: Array = []
			for k in 8:
				var a := TAU * k / 8.0 + 0.2
				var at := Vector3(0, h * 0.55 + (k % 3) * 0.6, 0)
				var tip := at + Vector3(cos(a) * 3.6, 2.6 + rng.randf() * 1.2, sin(a) * 3.6)
				_rod(self, bark, at, tip, 0.22, 0.09)
				tips.append(tip)
			for tip in tips:  # each branch's crown: clusters of leaves, the light ones on top
				for c in 3:
					var off := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.0, 1.2), rng.randf_range(-1.2, 1.2))
					_anim(_ell(self, leaf if c < 2 else leaf2, tip + off, Vector3.ONE * rng.randf_range(0.9, 1.5)), "sway")
			for c in 5:
				var a := TAU * c / 5.0
				_anim(_ell(self, leaf2, Vector3(cos(a) * 1.4, h + 1.4, sin(a) * 1.4), Vector3.ONE * 1.4), "sway")
			for k in 10:  # her new seeds, hanging lit in the canopy
				var tip: Vector3 = tips[k % tips.size()]
				var sd := _ell(self, _mat(Color("#c8f07a"), 0.2, 0.3, 2.0), tip + Vector3(rng.randf_range(-1, 1), -0.4, rng.randf_range(-1, 1)), Vector3.ONE * 0.16, 6)
				sd.set_meta("seed", true)


## Animal: the blastula; the Andrias larva in its pool; the young metamorph; the imago.
func _animal(s: int) -> void:
	var skin := _mat(Color("#c8203c"), 0.42, 0.0, 0.3)
	skin.clearcoat_enabled = true
	skin.clearcoat = 0.4
	var gill := _mat(Color("#ff7fa8"), 0.5, 0.0, 0.8)
	_eye_mat = _mat(Color(0.1, 0.08, 0.05), 0.3, 0.0, 0.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color("#ffd36b")
	_eye_mat.emission_energy_multiplier = 0.8 if s < 3 else 2.4  # her imago: Scheuchzer's +1000, calm and lit
	match s:
		0:
			for k in 3:
				_ell(self, _clear(Color(1.0, 0.55, 0.6, 0.18 + k * 0.08)), Vector3(0, 0.8, 0), Vector3.ONE * (0.75 - k * 0.18))
			for i in 4:  # her central 2 × 2 core
				_ell(self, _mat(Color("#ff9fb3"), 0.3, 0.0, 1.2), Vector3((i % 2 - 0.5) * 0.22, 0.8 + (i / 2 - 0.5) * 0.22, 0), Vector3.ONE * 0.12)
			_anim(get_child(get_child_count() - 1) as Node3D, "pulse")
		1, 2, 3:
			var sc: float = [0.0, 0.6, 1.4, 3.2][s]
			if s == 1:  # the larva's pool
				var pool := CylinderMesh.new()
				pool.top_radius = 2.2
				pool.bottom_radius = 2.2
				pool.height = 0.1
				var pm := MeshInstance3D.new()
				pm.mesh = pool
				pm.material_override = _clear(Color(0.25, 0.6, 0.9, 0.55))
				pm.position.y = 0.05
				add_child(pm)
			var body := Node3D.new()
			body.name = "Andrias"
			body.scale = Vector3.ONE * sc
			body.position.y = 0.25 * sc
			add_child(body)
			# A giant salamander along +X: head, trunk segments, tail fin; four short legs.
			_ell(body, skin, Vector3(1.05, 0.05, 0), Vector3(0.36, 0.14, 0.42))  # the broad flat head
			for i in 5:
				_ell(body, skin, Vector3(0.6 - i * 0.32, 0.0, 0), Vector3(0.24, 0.17 - i * 0.012, 0.27 - i * 0.02))
			for i in 9:  # glowing spots down its back
				_ell(body, _mat(Color("#ffd36b"), 0.3, 0.0, 1.6), Vector3(0.75 - i * 0.22, 0.17 - absf(i - 4) * 0.004, (0.06 if i % 2 == 0 else -0.06)), Vector3.ONE * 0.035)
			for i in 6:
				var t := float(i) / 5.0
				_ell(body, skin, Vector3(-1.0 - t * 1.1, 0.02, 0), Vector3(0.2 - t * 0.12, 0.16 - t * 0.06, 0.06))
			for sx in [-1.0, 1.0]:
				_ell(body, _eye_mat, Vector3(1.2, 0.16, sx * 0.26), Vector3.ONE * 0.05)
				for lx in [0.5, -0.6]:
					_rod(body, skin, Vector3(lx, -0.05, sx * 0.22), Vector3(lx + 0.12, -0.2, sx * 0.45), 0.06)
				if s < 3:  # her gill siphon: feathery external gills, smaller as it changes
					for g in 3:
						var gl := _ell(body, gill, Vector3(0.82, 0.12 + g * 0.06, sx * (0.38 + g * 0.05)), Vector3(0.05, 0.12, 0.18) * (1.0 if s == 1 else 0.5))
						gl.rotation.x = sx * 0.6
			_anim(body, "swim" if s == 1 else "breathe")


## Fungus: the spore on its sensor; the first hypha along X and Y; the mycelial net; the fruiting body.
func _fungus(s: int) -> void:
	var thread := _mat(Color("#e8f3ff"), 0.4, 0.0, 1.8)
	var flesh := _mat(Color("#e6d8bd"), 0.7, 0.0, 0.2)
	var cap := _mat(Color("#b0603a"), 0.5, 0.0, 0.3)
	match s:
		0:
			var chip := BoxMesh.new()
			chip.size = Vector3(1.0, 0.12, 1.0)
			var cm := MeshInstance3D.new()
			cm.mesh = chip
			cm.material_override = _mat(Color(0.22, 0.24, 0.27), 0.4, 0.7)
			cm.position.y = 0.06
			add_child(cm)
			for k in 8:
				var pin := BoxMesh.new()
				pin.size = Vector3(0.08, 0.03, 0.2)
				var pi := MeshInstance3D.new()
				pi.mesh = pin
				pi.material_override = _mat(Color("#e7c36b"), 0.3, 0.9)
				var side := k / 4
				var off := -0.36 + (k % 4) * 0.24
				pi.position = Vector3(off, 0.02, 0.6 if side == 0 else -0.6)
				add_child(pi)
			var sp := _ell(self, _mat(Color("#e8f3ff"), 0.2, 0.0, 2.6), Vector3(0, 0.3, 0), Vector3(0.18, 0.12, 0.12), 12)
			_anim(sp, "pulse")
		1, 2:
			var reach := 6.0 if s == 1 else 9.0
			for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:  # her X/Y lines
				_rod(self, thread, Vector3(0, 0.05, 0), d * reach + Vector3(0, 0.05, 0), 0.035, 0.015)
				for b in 3:
					var at: Vector3 = d * reach * (0.3 + b * 0.22) + Vector3(0, 0.05, 0)
					var side: Vector3 = d.cross(Vector3.UP) * (1.4 if b % 2 == 0 else -1.4)
					_rod(self, thread, at, at + side + d * 0.6, 0.02, 0.01)
			if s == 2:  # the net: threads between the grid's nodes, and buttons where they meet
				for i in range(-2, 3):
					_rod(self, thread, Vector3(i * 2.2, 0.04, -4.4), Vector3(i * 2.2, 0.04, 4.4), 0.015)
					_rod(self, thread, Vector3(-4.4, 0.04, i * 2.2), Vector3(4.4, 0.04, i * 2.2), 0.015)
				for i in range(-2, 3):
					for j in range(-2, 3):
						if (i + j) % 2 == 0:
							var btn := Node3D.new()
							btn.position = Vector3(i * 2.2, 0, j * 2.2)
							add_child(btn)
							_rod(btn, flesh, Vector3.ZERO, Vector3(0, 0.3, 0), 0.05, 0.04)
							_ell(btn, cap, Vector3(0, 0.32, 0), Vector3(0.16, 0.1, 0.16))
		3:
			_rod(self, flesh, Vector3.ZERO, Vector3(0, 6.0, 0), 0.65, 0.45)
			var hood := Node3D.new()
			hood.position.y = 6.2
			add_child(hood)
			var dome := SphereMesh.new()
			dome.radius = 4.6
			dome.height = 3.0
			dome.is_hemisphere = true
			var dm := MeshInstance3D.new()
			dm.mesh = dome
			dm.material_override = cap
			hood.add_child(dm)
			for k in 36:  # the gills under the cap
				var a := TAU * k / 36.0
				_rod(hood, _mat(Color("#bff4ff"), 0.8, 0.0, 1.4), Vector3(cos(a) * 0.6, -0.05, sin(a) * 0.6), Vector3(cos(a) * 4.4, -0.05, sin(a) * 4.4), 0.035)
			for k in 14:  # pale spots, glowing
				var a := TAU * k / 14.0 + 0.3
				_ell(hood, _mat(Color("#fff2d8"), 0.6, 0.0, 1.2), Vector3(cos(a) * 2.8, 1.0 + (k % 3) * 0.2, sin(a) * 2.8), Vector3(0.35, 0.08, 0.35))
			for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				_rod(self, thread, Vector3(0, 0.05, 0), d * 9.0 + Vector3(0, 0.05, 0), 0.04, 0.015)
			_anim(hood, "breathe_small")


# --- Life ---------------------------------------------------------------------------------------

## A part that moves, with its own scale kept (the motions scale around it).
func _anim(n: Node3D, kind: String) -> void:
	n.set_meta("base", n.scale)
	_parts.append([n, kind])


func _process(delta: float) -> void:
	_t += delta
	_pulse = maxf(0.0, _pulse - delta * 0.8)
	for p in _parts:
		var n: Node3D = p[0]
		if not is_instance_valid(n):
			continue
		match String(p[1]):
			"spin": n.rotation.y += delta * 0.6
			"sway": n.rotation.z = sin(_t * 0.7 + n.position.x) * 0.04
			"pulse": n.scale = (n.get_meta("base") as Vector3) * (1.0 + 0.08 * sin(_t * 2.0) + 0.3 * _pulse)
			"swim":
				n.position = Vector3(cos(_t * 0.25) * 1.2, n.position.y, sin(_t * 0.25) * 1.2)
				n.rotation.y = -_t * 0.25 + PI * 0.5
			"breathe": n.scale = (n.get_meta("base") as Vector3) * (1.0 + 0.02 * sin(_t * 0.8) + 0.06 * _pulse)
			"breathe_small": n.scale = (n.get_meta("base") as Vector3) * (1.0 + 0.012 * sin(_t * 0.6) + 0.04 * _pulse)
	for sp in _spores.duplicate():
		var node: Node3D = sp[0]
		sp[1] = float(sp[1]) + delta
		var u: float = sp[1] / 2.4
		var from: Vector3 = sp[2]
		var to: Vector3 = sp[3]
		node.position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 9.0, 0)
		if u >= 1.0:
			node.queue_free()
			_spores.erase(sp)
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = (0.8 if stage < 3 else 2.4) + 3.0 * _pulse


## A verified Beat (CoreActions.beat_confirmed): the organism pulses.
func on_beat() -> void:
	_pulse = 1.0


## A verified Su (CoreActions.su_measured): her fruiting body launches a spore, her tree lets a seed fall.
func on_su() -> void:
	_pulse = 1.0
	if kingdom == "fungus" and stage == 3:
		_launch(Vector3(0, 6.6, 0), Vector3(randf_range(-30, 30), 0.5, randf_range(-30, 30)))
	elif kingdom == "plant" and stage == 3:
		for c in get_children():
			if c.has_meta("seed"):
				_launch((c as Node3D).position, (c as Node3D).position * Vector3(2.4, 0, 2.4))
				break


func _launch(from: Vector3, to: Vector3) -> void:
	var s := _ell(self, _mat(Color("#f4ffe8"), 0.2, 0.0, 3.0), from, Vector3.ONE * 0.22, 8)
	_spores.append([s, 0.0, from, to])
