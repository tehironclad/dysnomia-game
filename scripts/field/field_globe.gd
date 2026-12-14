class_name FieldGlobe
extends Node3D
## The moon Dysnomia with every QING at its chain coordinates (HECKE.Compliment(Waat),
## projected as the site does). Shared by the Field and the front door's backdrop.
##
## - dots: one per QING, coloured by the caller (rarity, heat, age…); a developed
##   QING's dot is bigger (×1 + 0.45·tier) and carries a warm halo as bright as its
##   tier (city lights; DevelopmentSnapshot, with its block). Unmeasured = no halo.
## - your QINGs (founded or with your bars): an ice ring;
## - where you are: a larger white ring that breathes, and "YOU ARE HERE".
## - dies (Phase 11): under each dot, its organism's die (her package: the first of her 18 tally-stick
##   primes dividing its Entropy; PlateDraw.die, the site's drawing of the die she describes), tinted by its
##   laminate (her gold, copper-rose, or the RED FOIL of a platinum package). A QING with no Entropy has none.
## Everything drawn is a real number: a dot's place is its Compliment, its halo its
## Hypobar total's tier. Nothing is placed or sized by the viewer.

const RADIUS := 1.0
const POINT_SIZE := 0.0075
const HALO := Color("#ffd27a")
const MINE := Color("#a8e6ff")
const DIE_SIZE := POINT_SIZE * 8.5  ## a die billboard's side (the dot's diameter is 2 × POINT_SIZE): the die is the mark
const DIE_SHADER := preload("res://assets/shaders/field_die.gdshader")
const ATLAS_GRID := Vector2i(5, 4)  ## 19 cells: ORIGO (0) and her 18 organisms, in her order
const ATLAS_CELL := 128
## Her laminates as marker tints (QfnPackage.FOIL's light stops; a foil package's platinum die wears her RED FOIL).
const LAMINATE_TINT := {"gold": Color("#f7de7a"), "copper": Color("#f09c8b"), "platinum": Color("#db2e5c")}

var territories: Array = []
var rows: Array = []
var dots: MultiMeshInstance3D
var halos: MultiMeshInstance3D
var rings: MultiMeshInstance3D
var dies: MultiMeshInstance3D  ## Phase 11: each QING's die (its organism), tinted by its laminate
var keep_marks: MultiMeshInstance3D  ## WP 28.4: keeps (QINGs spawned through GWAT, KeepRead) at their own Compliment, bone-white rings
const KEEP := Color("#efe6d2")  ## bone: a keep's mark (her 骨)
## WP 34.1: the war on the moon: each town where land is held raises a spire of light in its side's colour (SideWar.color_of),
## as tall as 1 + ½√cells (in SPIRE_UNITs), over a glow that breathes; a contested town's spire is white. Territory state only (the chain's land and
## the holders' sides), the same for every viewer.
var war_spires: MultiMeshInstance3D
var war_glows: MultiMeshInstance3D
var _war: Array = []  ## [{i (territory index), color, cells, seat}]
var war_flashes: MultiMeshInstance3D  ## WP 36.1: a ring at each take of the war's replay
var _flashes: Array = []
var _war_said := -1  ## [{i, t0, color}]
const SPIRE_UNIT := POINT_SIZE * 20.0
var die_strength := 1.0  ## how strongly the dies show (the front door keeps them quiet)
var moon: MeshInstance3D
var here_label: Label3D
var _here_i := -1
var _t := 0.0


func _init() -> void:
	moon = MeshInstance3D.new()
	moon.name = "Moon"
	var sm := SphereMesh.new()
	sm.radius = RADIUS * 0.995
	sm.height = RADIUS * 1.99
	sm.radial_segments = 96
	sm.rings = 48
	moon.mesh = sm
	var mat := StandardMaterial3D.new()
	var tex_path := "res://assets/textures/polyhaven/moon_meteor_01/moon_meteor_01_diff_1k.jpg"
	var nor_path := "res://assets/textures/polyhaven/moon_meteor_01/moon_meteor_01_nor_gl_1k.jpg"
	if ResourceLoader.exists(tex_path):
		mat.albedo_texture = load(tex_path)
		mat.uv1_triplanar = true
		mat.uv1_triplanar_sharpness = 2.0
		mat.uv1_scale = Vector3(1.3, 1.3, 1.3)
		if ResourceLoader.exists(nor_path):
			mat.normal_enabled = true
			mat.normal_texture = load(nor_path)
			mat.normal_scale = 1.4
		mat.albedo_color = Color(0.16, 0.17, 0.2)
	else:
		mat.albedo_color = Color(0.09, 0.1, 0.13)
	mat.roughness = 0.97
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.rim_tint = 0.2
	moon.material_override = mat
	add_child(moon)
	dots = _multi("Dots", _dot_mesh())
	halos = _multi("Halos", _billboard(_radial(false), true))
	rings = _multi("Rings", _billboard(_radial(true), true))
	dies = _multi("Dies", _die_mesh())
	dies.multimesh.use_custom_data = true
	dies.visible = false  # until the atlas is drawn (never, headless)
	keep_marks = _multi("Keeps", _billboard(_radial(true), true))
	war_glows = _multi("WarGlows", _billboard(_radial(false), true))
	war_spires = _multi("WarSpires", _spire_mesh())
	war_flashes = _multi("WarFlashes", _billboard(_radial(true), true))
	war_spires.material_override = (war_spires.multimesh.mesh as PrimitiveMesh).material  # the instance colours reach it this way
	here_label = Label3D.new()
	here_label.text = "YOU ARE HERE"
	here_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	here_label.pixel_size = 0.0009
	here_label.font_size = 40
	here_label.outline_size = 10
	here_label.modulate = Color.WHITE
	here_label.no_depth_test = false
	here_label.visible = false
	var df := DeepFieldTheme.display_font()
	if df:
		here_label.font = df
	add_child(here_label)


func _multi(n: String, mesh: Mesh) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	if n == "Dies":
		mm.use_custom_data = true
	mm.mesh = mesh
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _dot_mesh() -> Mesh:
	var dot := SphereMesh.new()
	dot.radius = POINT_SIZE
	dot.height = POINT_SIZE * 2.0
	dot.radial_segments = 8
	dot.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	dot.material = mat
	return dot


static func _radial(ring: bool) -> Texture2D:
	var g := Gradient.new()
	if ring:
		g.offsets = PackedFloat32Array([0.0, 0.62, 0.74, 0.86, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	else:
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _billboard(tex: Texture2D, additive: bool) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.no_depth_test = false
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material = mat
	return q


func _die_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = DIE_SHADER
	mat.set_shader_parameter("grid", Vector2(ATLAS_GRID))
	q.material = mat
	return q


## Draws her 19 dies into one atlas (once), then hands it to the die markers as a mipmapped texture. Headless (no
## renderer) there is no image and the dies stay hidden.
func _draw_atlas() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = ATLAS_GRID * ATLAS_CELL
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := DieAtlas.new()
	sheet.size = Vector2(vp.size)
	vp.add_child(sheet)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	(dies.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("atlas", tex)
	dies.visible = true


## The atlas: each cell her die for one package (PlateDraw.die), in white on a faint paddle, to be tinted.
class DieAtlas extends Control:
	func _draw() -> void:
		var cell := float(FieldGlobe.ATLAS_CELL)
		for k in 19:
			var g := FieldGlobe.ATLAS_GRID.x
			var at := Vector2(k % g, floorf(float(k) / g)) * cell
			var paddle := PlateDraw.rrect(Rect2(16, 16, 168, 168), 14.0)
			var pts := PackedVector2Array()
			for p in paddle:
				pts.append(at + p * cell / 200.0)
			draw_colored_polygon(pts, Color(1, 1, 1, 0.06))
			pts.append(pts[0])
			draw_polyline(pts, Color(1, 1, 1, 0.3), 3.0, true)  # a faint paddle: her die's own shape is the mark
			var ops := PlateDraw.die(k, Color.WHITE, Vector2(100, 100), 3.0)
			for op in ops:  # bolder than on a plate: each die is seen a few pixels wide
				if op.has("w"):
					op.w = float(op.w) * 3.0
			SpecimenPlate.paint(self, ops, at, cell / 200.0)


## How light the regolith reads (albedo multiplier): dim on the Field, so the dots
## lead; brighter under the front door's low sun.
func set_moon_tone(v: float) -> void:
	var mat: StandardMaterial3D = moon.material_override
	if mat.albedo_texture != null:
		mat.albedo_color = Color(v, v * 1.03, v * 1.12)


## Registry records and their FieldIndex rows (same order).
func setup(p_territories: Array, p_rows: Array) -> void:
	territories = p_territories
	rows = p_rows
	var n := territories.size()
	dots.multimesh.instance_count = n
	halos.multimesh.instance_count = n
	rings.multimesh.instance_count = n
	dies.multimesh.instance_count = n
	for i in n:
		dots.multimesh.set_instance_transform(i, Transform3D(Basis(), pos(i)))
		var r: Dictionary = rows[i] if i < rows.size() else {}
		var k := int(r.get("organism", -1))
		dies.multimesh.set_instance_custom_data(i, Color(float(maxi(k, 0)), 0, 0, 0))
		dies.multimesh.set_instance_color(i, LAMINATE_TINT.get(String(r.get("material", "")), Color(1, 1, 1, 0)))
	if dies.multimesh.mesh.surface_get_material(0).get_shader_parameter("atlas") == null:
		_draw_atlas.call_deferred()


## WP 28.4: draws the keeps ({lat, lon} each, from KeepRead) as bone rings at their own place on the moon. A keep without
## a read place is not drawn. Its parent's dot is where its land draws its energy; the keep stands at its own Compliment.
func set_keeps(keeps: Array) -> void:
	var placed := keeps.filter(func(k): return k.has("lat") and k.has("lon"))
	keep_marks.multimesh.instance_count = placed.size()
	for i in placed.size():
		var at := Coords.to_sphere(float(placed[i]["lat"]), float(placed[i]["lon"])) * (RADIUS + POINT_SIZE * 0.8)
		keep_marks.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * POINT_SIZE * 11.0), at))
		keep_marks.multimesh.set_instance_color(i, KEEP)


## WP 34.1: a thin beam along +Y from 0 to 1 (scaled per town), unshaded, additive, fading toward its tip.
func _spire_mesh() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # mixed, not added: an added colour washes to white over the bright moon
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material = m
	return c


## Pure: a spire's height for a town's held cells (√cells: 1 cell ≈ 1 unit, 167 ≈ 13).
static func spire_height(cells: int) -> float:
	return SPIRE_UNIT * (1.0 + 0.5 * sqrt(maxf(0.0, float(cells))))


## WP 34.1: the war: towns = [{qing, color: Color, cells: int}] (towns where land is held; unread towns are left out).
func set_war(towns: Array) -> void:
	var at := {}
	for i in rows.size():
		at[String(rows[i]["address"]).to_lower()] = i
	_war = []
	for t in towns:
		var i := int(at.get(String(t["qing"]).to_lower(), -1))
		if i >= 0:
			_war.append({"i": i, "color": t["color"], "cells": int(t["cells"])})
	if _war.size() != _war_said:
		_war_said = _war.size()
		print("[Globe] the war: %d town(s) with land" % _war.size())
	war_spires.multimesh.instance_count = _war.size()
	war_glows.multimesh.instance_count = _war.size()
	_draw_war(0.0)


func _draw_war(t: float) -> void:
	for k in _war.size():
		var w: Dictionary = _war[k]
		var base := pos(int(w["i"]), 0.2)
		var up := base.normalized()
		var h := spire_height(int(w["cells"]))
		var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var fwd := side.cross(up)
		var r := POINT_SIZE * (2.2 + 0.18 * sqrt(float(w["cells"])))
		var b := Basis(side * r, up * h, fwd * r)
		war_spires.multimesh.set_instance_transform(k, Transform3D(b, base + up * h * 0.5))
		var col: Color = w["color"]
		war_spires.multimesh.set_instance_color(k, Color(col.r, col.g, col.b, 0.85))
		var breathe := 1.0 + 0.16 * sin(t * 1.7 + float(k) * 1.3)
		var g := POINT_SIZE * (9.0 + 3.0 * sqrt(float(w["cells"]))) * breathe
		war_glows.multimesh.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * g), base + up * POINT_SIZE))
		war_glows.multimesh.set_instance_color(k, Color(col.r, col.g, col.b, 0.75))


## WP 36.1: a ring that runs out from a town and fades (a take in the war's replay).
func flash(qing: String, color: Color) -> void:
	var i := index_of(qing)
	if i >= 0:
		_flashes.append({"i": i, "t0": _t, "color": color})


func _draw_flashes() -> void:
	_flashes = _flashes.filter(func(f): return _t - float(f["t0"]) < 1.0)
	war_flashes.multimesh.instance_count = _flashes.size()
	for k in _flashes.size():
		var f: Dictionary = _flashes[k]
		var age := (_t - float(f["t0"])) / 1.0
		var col: Color = f["color"]
		war_flashes.multimesh.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * POINT_SIZE * (8.0 + 34.0 * age)), pos(int(f["i"]), 1.0)))
		war_flashes.multimesh.set_instance_color(k, Color(col.r, col.g, col.b, 1.0 - age))


func index_of(qing: String) -> int:
	var q := qing.to_lower()
	for i in rows.size():
		if String(rows[i]["address"]).to_lower() == q:
			return i
	return -1


## WP 36.1: the turn that brings a town to face `toward` (a direction from the globe's centre, in its parent's space).
func face_quat(qing: String, toward: Vector3) -> Quaternion:
	var i := index_of(qing)
	if i < 0:
		return quaternion
	return Quaternion(pos(i).normalized(), toward.normalized())


func pos(i: int, lift: float = 0.5) -> Vector3:
	var q: Dictionary = territories[i]
	return Coords.to_sphere(float(q.get("lat", 0.0)), float(q.get("lon", 0.0))) * (RADIUS + POINT_SIZE * lift)


func dev_scale(i: int) -> float:
	var t := int(rows[i]["tier"]) if i < rows.size() else -1
	return 1.0 + 0.45 * maxf(0.0, float(t))


## Draws every QING. colors: one per QING; visible: 1 shown / 0 filtered out;
## mine: {address: true}; here: the address you stand in ("" = none).
func paint(colors: PackedColorArray, visible_mask: PackedByteArray, selected: int, hovered: int, mine: Dictionary, here: String) -> void:
	var n := territories.size()
	_here_i = -1
	for i in n:
		var shown := visible_mask.is_empty() or visible_mask[i] == 1
		var a := String(rows[i]["address"]) if i < rows.size() else ""
		var c := colors[i] if i < colors.size() else DeepFieldTheme.MUTED
		var s := dev_scale(i)
		if not shown:
			c = Color(0.08, 0.09, 0.12)
			s = 0.8
		if i == selected:
			c = Color.WHITE
			s = maxf(s, 2.2) * 1.15
		elif i == hovered:
			s *= 1.5
		dots.multimesh.set_instance_color(i, c)
		# the dot (the colour mode) sits small at the die's centre; the die (her organism) is the mark
		var has_die0 := i < rows.size() and int(rows[i].get("organism", -1)) >= 0
		dots.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s * (0.7 if has_die0 and i != selected else 1.0)), pos(i)))
		var has_die := i < rows.size() and int(rows[i].get("organism", -1)) >= 0
		var ds := DIE_SIZE * (1.0 + 0.25 * maxf(0.0, float(int(rows[i]["tier"]) if i < rows.size() else 0))) if shown and has_die else 0.0
		dies.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * ds), pos(i, 0.3)))
		var t := int(rows[i]["tier"]) if i < rows.size() else -1
		var hp := pos(i, 3.0)
		if t >= 1 and shown:
			var hs := POINT_SIZE * (7.0 + 4.5 * t)
			var hc := HALO
			hc.a = 0.35 + 0.13 * t
			halos.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * hs), hp))
			halos.multimesh.set_instance_color(i, hc)
		else:
			halos.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), hp))
		var is_here := here != "" and a == here
		if is_here:
			_here_i = i
		if (mine.has(a) or is_here) and (shown or is_here):
			var rs := POINT_SIZE * (9.0 if not is_here else 15.0) * (1.0 + 0.15 * maxf(0.0, t))
			rings.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rs), hp))
			rings.multimesh.set_instance_color(i, Color(1, 1, 1, 0.95) if is_here else MINE)
		else:
			rings.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), hp))
	here_label.visible = _here_i >= 0
	if _here_i >= 0:
		here_label.position = pos(_here_i, 1.0) * 1.0 + pos(_here_i).normalized() * 0.06


## How strongly the dies show (1 on the Field; the front door keeps them quiet).
func set_die_strength(v: float) -> void:
	die_strength = v
	(dies.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("strength", v)


func _process(delta: float) -> void:
	_t += delta
	if not _war.is_empty():
		_draw_war(_t)
	if not _flashes.is_empty():
		_draw_flashes()
	if _here_i < 0:
		return
	# The "you are here" ring breathes (display only; its place and size are the chain's).
	var t := int(rows[_here_i]["tier"]) if _here_i < rows.size() else 0
	var rs := POINT_SIZE * 15.0 * (1.0 + 0.15 * maxf(0.0, t)) * (1.0 + 0.18 * sin(_t * 3.0))
	rings.multimesh.set_instance_transform(_here_i, Transform3D(Basis().scaled(Vector3.ONE * rs), pos(_here_i, 3.0)))
