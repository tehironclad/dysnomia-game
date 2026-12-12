class_name DustFloor
extends Node3D
## The Dust Arena (WP 26.2, LEARNINGS §153): the breeder's dust battle as a floor in the Void. A platform east of the deck
## (over a bridge through a gap in its rail), her arena's 600 × 320 units at 4 cm: 24 m across (z), 12.8 m deep (x). The
## dust is drawn where DnaArena says it is (one MultiMesh, each mote its hue and size); each attractor is a ring on the
## floor; her grid glows under it in the child's hue and frequency. A lectern on the bridge picks the parents; a pillar
## at the far side shows the child (its line, her bear and her sigil). This node only draws: DustPlay runs the battle.

const CENTRE := Vector3(21.0, 0.0, 0.0)  ## the Void place's local frame: the deck is r 9 m round the origin
const UNIT := 0.04                       ## metres a unit of her arena
const DEPTH := DnaBreeder.H * UNIT       ## 12.8 m (x)
const WIDTH := DnaBreeder.W * UNIT       ## 24 m (z)
const LECTERN_AT := Vector3(7.4, 0.0, -1.8)  ## on the deck, by the bridge
const LECTERN_REACH := 2.2
const PILLAR_AT := Vector3(CENTRE.x + DEPTH * 0.5 + 2.2, 0.0, 0.0)
const MAX_DUST := 160
const SPARKS := 48

var _dust: MultiMesh
var _rings: Array = []          ## two MeshInstance3D (attractor 0 = cyan side / alone, 1 = magenta side)
var _floor_mat: ShaderMaterial
var _sparks: MultiMesh
var _spark_life: PackedFloat32Array
var _spark_vel: Array = []
var _spark_next := 0
var _text: Label3D
var _hud: Label3D
var _portrait: SubViewport
var _portrait_c: Control
var _dna := PackedByteArray()
var _t := 0.0


func build(accent: Color) -> void:
	name = "DustFloor"
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.09, 0.08, 0.13)
	iron.metallic = 0.6
	iron.roughness = 0.5
	# The platform (its top at the deck's level), her grid on it, and the bridge from the deck.
	var slab := NothingStations._box(self, Vector3(DEPTH + 1.2, 0.4, WIDTH + 1.2), CENTRE + Vector3(0, -0.2, 0), iron)
	slab.name = "Slab"
	var grid := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(DEPTH, WIDTH)
	grid.mesh = pm
	grid.position = CENTRE + Vector3(0, 0.012, 0)
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = _grid_shader()
	_floor_mat.set_shader_parameter("tint", accent)
	grid.material_override = _floor_mat
	add_child(grid)
	var bridge_len := CENTRE.x - DEPTH * 0.5 - 0.6 - 8.6
	NothingStations._box(self, Vector3(bridge_len, 0.3, 2.0), Vector3(8.6 + bridge_len * 0.5, -0.15, 0), iron)
	for sz in [-1.0, 1.0]:
		NothingStations._box(self, Vector3(bridge_len, 0.05, 0.05), Vector3(8.6 + bridge_len * 0.5, 0.9, sz * 1.0), NothingStations.glow(accent, 1.0))
	# The edge, lit; bodies to stand on and a low rail (open at the bridge).
	for e in [[Vector3(DEPTH + 1.2, 0.06, 0.06), Vector3(0, 0.02, -WIDTH * 0.5 - 0.6)], [Vector3(DEPTH + 1.2, 0.06, 0.06), Vector3(0, 0.02, WIDTH * 0.5 + 0.6)],
			[Vector3(0.06, 0.06, WIDTH + 1.2), Vector3(DEPTH * 0.5 + 0.6, 0.02, 0)]]:
		NothingStations._box(self, e[0], CENTRE + e[1], NothingStations.glow(accent, 1.6))
	_bodies(bridge_len)
	# The dust: one sphere mesh, a colour and a scale a mote.
	_dust = MultiMesh.new()
	_dust.transform_format = MultiMesh.TRANSFORM_3D
	_dust.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	_dust.mesh = sm
	_dust.instance_count = MAX_DUST
	_dust.visible_instance_count = 0
	var dmi := MultiMeshInstance3D.new()
	dmi.multimesh = _dust
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.vertex_color_use_as_albedo = true
	dmi.material_override = dmat
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dmi)
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.use_colors = true
	var spm := SphereMesh.new()
	spm.radius = 0.05
	spm.height = 0.1
	spm.radial_segments = 6
	spm.rings = 3
	_sparks.mesh = spm
	_sparks.instance_count = SPARKS
	_spark_life.resize(SPARKS)
	for i in SPARKS:
		_spark_vel.append(Vector3.ZERO)
		_sparks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = _sparks
	smi.material_override = dmat
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smi)
	for i in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 1.0
		ring.mesh = tm
		ring.material_override = NothingStations.glow(DnaBreeder.CYAN if i == 0 else DnaBreeder.MAGENTA, 2.2)
		ring.visible = false
		add_child(ring)
		_rings.append(ring)
	_build_lectern(accent, iron)
	_build_pillar(accent, iron)


func _bodies(bridge_len: float) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var shapes := [[Vector3(DEPTH + 1.2, 0.4, WIDTH + 1.2), CENTRE + Vector3(0, -0.2, 0)], [Vector3(bridge_len + 0.8, 0.3, 2.0), Vector3(8.6 + bridge_len * 0.5, -0.15, 0)],
		# the rail: the far side and both ends, the near side either side of the bridge, the bridge's two sides
		[Vector3(0.2, 1.0, WIDTH + 1.2), CENTRE + Vector3(DEPTH * 0.5 + 0.7, 0.5, 0)],
		[Vector3(DEPTH + 1.2, 1.0, 0.2), CENTRE + Vector3(0, 0.5, -WIDTH * 0.5 - 0.7)],
		[Vector3(DEPTH + 1.2, 1.0, 0.2), CENTRE + Vector3(0, 0.5, WIDTH * 0.5 + 0.7)],
		[Vector3(0.2, 1.0, WIDTH * 0.5 - 0.4), CENTRE + Vector3(-DEPTH * 0.5 - 0.7, 0.5, -WIDTH * 0.25 - 0.8)],
		[Vector3(0.2, 1.0, WIDTH * 0.5 - 0.4), CENTRE + Vector3(-DEPTH * 0.5 - 0.7, 0.5, WIDTH * 0.25 + 0.8)],
		[Vector3(bridge_len, 1.0, 0.2), Vector3(8.6 + bridge_len * 0.5, 0.5, -1.1)],
		[Vector3(bridge_len, 1.0, 0.2), Vector3(8.6 + bridge_len * 0.5, 0.5, 1.1)]]
	for s in shapes:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = s[0]
		cs.shape = b
		cs.position = s[1]
		body.add_child(cs)


func _build_lectern(accent: Color, iron: Material) -> void:
	NothingStations._box(self, Vector3(0.6, 1.1, 0.5), LECTERN_AT + Vector3(0, 0.55, 0), iron)
	var top := NothingStations._box(self, Vector3(0.8, 0.05, 0.6), LECTERN_AT + Vector3(0, 1.15, 0), NothingStations.glow(accent, 1.4))
	top.rotation.z = 0.25
	var l := _label("DUST ARENA", 72, accent)
	l.position = LECTERN_AT + Vector3(0, 1.75, 0)
	var s := _label("pick two lines · fight for one", 30, DeepFieldTheme.MUTED)
	s.position = LECTERN_AT + Vector3(0, 1.5, 0)


func _build_pillar(accent: Color, iron: Material) -> void:
	NothingStations._box(self, Vector3(1.2, 4.6, 1.2), PILLAR_AT + Vector3(0, 2.3, 0), iron)
	_portrait = SubViewport.new()
	_portrait.size = Vector2i(260, 130)
	_portrait.transparent_bg = true
	_portrait.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_portrait)
	_portrait_c = Control.new()
	_portrait_c.size = Vector2(260, 130)
	_portrait_c.draw.connect(_draw_portrait)
	_portrait.add_child(_portrait_c)
	var sp := Sprite3D.new()
	sp.texture = _portrait.get_texture()
	sp.pixel_size = 0.028
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.position = PILLAR_AT + Vector3(0, 7.2, 0)
	add_child(sp)
	_text = _label("—", 110, DeepFieldTheme.INK)
	_text.width = 1500
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = PILLAR_AT + Vector3(0, 4.6, 0)
	_hud = _label("", 120, accent)
	_hud.position = PILLAR_AT + Vector3(0, 9.6, 0)


func _label(t: String, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = c
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(l)
	return l


func _draw_portrait() -> void:
	if _dna.size() != DnaBreeder.LEN:
		return
	_portrait_c.draw_set_transform(Vector2(5, 5), 0.0, Vector2.ONE)
	BreederPanel.draw_sigil(_portrait_c, _dna, _t)
	_portrait_c.draw_set_transform(Vector2(135, 5), 0.0, Vector2.ONE)
	BreederPanel.draw_bear(_portrait_c, _dna)
	_portrait_c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Arena units → this node's frame (x: her y, away from the deck; z: her x, left to right seen from the deck).
static func to_local3(ax: float, ay: float) -> Vector3:
	return Vector3(CENTRE.x - DEPTH * 0.5 + ay * UNIT, 0.0, CENTRE.z - WIDTH * 0.5 + ax * UNIT)


## Where the camera stands while you fight: over the deck's edge, high, the whole floor in view.
static func view_local() -> Transform3D:
	var eye := Vector3(CENTRE.x - 19.0, 15.0, 0.0)
	var at := CENTRE + Vector3(1.5, 0.0, 0.0)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)


## Draws the arena as it stands (null: the floor at rest).
func draw_arena(arena: DnaArena, dna: PackedByteArray) -> void:
	_dna = dna
	if dna.size() == DnaBreeder.LEN:
		var tr := DnaBreeder.traits(dna)
		_floor_mat.set_shader_parameter("tint", DnaBreeder.hsl(tr["hue"], 0.8, 0.5))
		_floor_mat.set_shader_parameter("cells", Vector2(float(tr["grid"]) * 0.66, float(tr["grid"])))
		_floor_mat.set_shader_parameter("freq", float(tr["osc"]))
	var n := 0
	if arena:
		for p in arena.dust:
			if n >= MAX_DUST:
				break
			var r: float = float(p["size"]) * UNIT
			var c := DnaBreeder.hsl(p["hue"], 0.95, 0.6)
			_dust.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * r), to_local3(p["x"], p["y"]) + Vector3(0, r + 0.02, 0)))
			_dust.set_instance_color(n, c)
			n += 1
		for k in arena.kills:
			_spark(to_local3(k["x"], k["y"]) + Vector3(0, 0.2, 0), DnaBreeder.CYAN if k["team"] == 0 else DnaBreeder.MAGENTA)
	_dust.visible_instance_count = n
	for i in 2:
		var ring: MeshInstance3D = _rings[i]
		ring.visible = arena != null and (i == 0 or arena.split)
		if ring.visible:
			var ax := arena.mx if i == 0 else arena.mx2
			var ay := arena.my if i == 0 else arena.my2
			var h := arena.held if i == 0 else arena.held2
			var s := 1.0 + sin(_t * 5.0) * 0.2
			ring.position = to_local3(ax, ay) + Vector3(0, 0.08, 0)
			ring.scale = Vector3(s, 1, s) * (1.3 if h else 1.0)
	_portrait_c.queue_redraw()


func set_child(text: String, prefix: String = "") -> void:
	_text.text = (prefix + text) if text != "" else "—"


func set_hud(text: String) -> void:
	_hud.text = text


func _spark(at: Vector3, c: Color) -> void:
	for k in 6:
		var i := _spark_next
		_spark_next = (_spark_next + 1) % SPARKS
		_spark_life[i] = 0.5
		_spark_vel[i] = Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2))
		_sparks.set_instance_transform(i, Transform3D(Basis(), at))
		_sparks.set_instance_color(i, c)


func _process(delta: float) -> void:
	_t += delta
	_floor_mat.set_shader_parameter("time", _t)
	for i in SPARKS:
		if _spark_life[i] <= 0.0:
			continue
		_spark_life[i] -= delta
		var xf := _sparks.get_instance_transform(i)
		_spark_vel[i] += Vector3(0, -6.0, 0) * delta
		var sc := maxf(0.0, _spark_life[i] / 0.5)
		_sparks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), xf.origin + _spark_vel[i] * delta))


## Her grid (spacing from byte 4, the hue from byte 0, a wave at her frequency), drawn by the floor.
static func _grid_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 tint : source_color = vec4(0.0, 0.95, 1.0, 1.0);
uniform vec2 cells = vec2(14.0, 20.0);
uniform float freq = 40.0;
uniform float time = 0.0;
void fragment() {
	vec2 uv = UV;
	float wave = sin(time * freq / 10.0) * 0.012;
	vec2 g = vec2(uv.x * cells.x + wave * (uv.y - 0.5) * 20.0, uv.y * cells.y - wave * 20.0);
	vec2 f = abs(fract(g) - 0.5);
	float line = 1.0 - smoothstep(0.0, 0.035, min(0.5 - f.x, 0.5 - f.y));
	ALBEDO = mix(vec3(0.015, 0.02, 0.05), tint.rgb, line * 0.55);
}
"""
	return sh
