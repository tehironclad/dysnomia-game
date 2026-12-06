class_name Crater
extends Node3D
## A meteor's crater (SkyWeather aftermath): a scorched disc on the ground with
## an ember that cools over a few minutes, kept until the weather window ends.
## Where it lies is the forecast's (WeatherForecast.strikes): everyone sees the
## same craters. Detail only; nothing is read from it.

static var _scorch_mat: StandardMaterial3D


static func make(parent: Node, at: Vector3, radius: float, fresh: bool) -> Crater:
	var c := Crater.new()
	c.name = "Crater"
	parent.add_child(c)
	c.global_position = at + Vector3(0.0, 0.16, 0.0)  # over the ground and any road/plaza slab
	var disc := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	disc.mesh = q
	disc.rotation.x = -PI * 0.5
	disc.material_override = _scorch()
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(disc)
	var rim := MeshInstance3D.new()  # a low ring of thrown regolith
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.72
	t.outer_radius = radius * 0.98
	t.rings = 24
	t.ring_segments = 6
	rim.mesh = t
	rim.scale = Vector3(1.0, 0.18, 1.0)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.36, 0.33, 0.29)
	rm.roughness = 1.0
	rim.material_override = rm
	c.add_child(rim)
	# The meteorite itself (her Specimen Book, LEARNINGS §60): a dark stone in the middle with a slow glint, so a crater
	# reads as something to walk into. BookWatch puts the glint out once it is in your book.
	var met := MeshInstance3D.new()
	met.name = "Meteorite"
	var ms := SphereMesh.new()
	ms.radius = 0.32
	ms.height = 0.44
	ms.radial_segments = 7
	ms.rings = 4
	met.mesh = ms
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.1, 0.09, 0.09)
	mm.metallic = 0.7
	mm.roughness = 0.35
	mm.emission_enabled = true
	mm.emission = Color("#ffb46b")
	mm.emission_energy_multiplier = 0.6
	met.material_override = mm
	met.position = Vector3(0.0, 0.12, 0.0)
	met.rotation = Vector3(0.4, 0.9, 0.2)
	c.add_child(met)
	var glint := OmniLight3D.new()
	glint.name = "Glint"
	glint.light_color = Color("#ffb46b")
	glint.light_energy = 0.8
	glint.omni_range = 3.5
	glint.position = Vector3(0.0, 0.7, 0.0)
	c.add_child(glint)
	var gt := c.create_tween().set_loops()
	gt.tween_property(mm, "emission_energy_multiplier", 1.6, 1.2).set_trans(Tween.TRANS_SINE)
	gt.tween_property(mm, "emission_energy_multiplier", 0.4, 1.2).set_trans(Tween.TRANS_SINE)
	if fresh:
		var ember := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = radius * 0.3
		sp.height = radius * 0.3
		ember.mesh = sp
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color("#ff9a50")
		em.emission_enabled = true
		em.emission = Color("#ff9a50")
		em.emission_energy_multiplier = 3.0
		ember.material_override = em
		ember.position = Vector3(0.0, -radius * 0.08, 0.0)
		c.add_child(ember)
		var light := OmniLight3D.new()
		light.light_color = Color("#ff9a50")
		light.light_energy = 1.6
		light.omni_range = radius * 5.0
		light.shadow_enabled = false
		light.position = Vector3(0.0, 0.6, 0.0)
		c.add_child(light)
		var tw := c.create_tween()
		tw.set_parallel(true)
		tw.tween_property(em, "emission_energy_multiplier", 0.0, 150.0)
		tw.tween_property(light, "light_energy", 0.0, 150.0)
		tw.set_parallel(false)
		tw.tween_callback(func():
			light.queue_free()
			ember.queue_free())
	return c


## The meteorite is in someone's book: the stone stays, its glint goes out (null-safe; idempotent).
static func take_meteorite(c: Node) -> void:
	if c == null or not is_instance_valid(c):
		return
	var g := c.get_node_or_null("Glint")
	if g:
		g.queue_free()
	var m := c.get_node_or_null("Meteorite") as MeshInstance3D
	if m and m.material_override is StandardMaterial3D and (m.material_override as StandardMaterial3D).emission_enabled:
		(m.material_override as StandardMaterial3D).emission_enabled = false


static func _scorch() -> StandardMaterial3D:
	if _scorch_mat == null:
		_scorch_mat = StandardMaterial3D.new()
		_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_scorch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_scorch_mat.roughness = 1.0
		var g := Gradient.new()
		g.set_color(0, Color(0.04, 0.035, 0.03, 0.95))
		g.add_point(0.55, Color(0.12, 0.1, 0.09, 0.8))
		g.set_color(g.get_point_count() - 1, Color(0.3, 0.27, 0.24, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		_scorch_mat.albedo_texture = tex
	return _scorch_mat
