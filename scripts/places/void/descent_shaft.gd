class_name DescentShaft
extends Node3D
## Her descent, drawn (WP 20.6; the rules in Descent): under the Void's deck, below her machine's glass lift, a shaft of
## eight landings (Descent.LANDING_M apart). Each is a ring with a plaque that stays dark until its hop is read: lit
## ice for an answer, dim "—" where the lift stopped. At the bottom: her six numbers as six lights in a row (their
## colours ours: Descent.light_color), and two strings, your Rod (left) and your Cone (right), that ring when struck
## (a plucked string at a step of her 22). Built and driven by the Void place.

const RING_R := 2.0
const PLAQUE_R := 2.9
const ROD := Color("#b98cff")
const CONE := Color("#5fe6ff")
const DIM := Color(0.3, 0.33, 0.4)

var centre := Vector3.ZERO      ## the lift's axis (x, z); y unused
var inward := Vector3.FORWARD   ## from the lift toward the deck's middle (flat)
var plaques: Array = []         ## Label3D per landing
var rings: Array = []           ## MeshInstance3D per landing
var swatches: Array = []        ## MeshInstance3D per light
var swatch_labels: Array = []   ## Label3D per light
var strings: Array = []         ## [rod, cone] Node3D (the string's holder)
var tonic := Edo22.A1
var _pluck := [0.0, 0.0]
var _t := 0.0
var _ring_mat: StandardMaterial3D
var _lit_mat: StandardMaterial3D
var _dark_mat: StandardMaterial3D


static func landing_y(k: int) -> float:
	return AntikytheraMachine.DECK_Y - float(k + 1) * Descent.LANDING_M


static func bottom_y() -> float:
	return landing_y(Descent.HOPS.size() - 1)


func build(lift_at: Vector3, p_tonic: float) -> void:
	name = "DescentShaft"
	centre = Vector3(lift_at.x, 0.0, lift_at.z)
	tonic = p_tonic
	inward = Vector3(-lift_at.x, 0.0, -lift_at.z).normalized()
	var side := inward.cross(Vector3.UP).normalized()
	_ring_mat = _unshaded(DIM, 0.55)
	_lit_mat = _unshaded(DeepFieldTheme.ICE, 0.9)
	_dark_mat = _unshaded(Color(0.5, 0.36, 0.36), 0.6)
	# Two bronze rails on down from the deck, either side of the car.
	var top := AntikytheraMachine.DECK_Y - 0.3
	var bot := bottom_y() - 1.2
	for sx in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.05
		cm.height = top - bot
		cm.radial_segments = 8
		rail.mesh = cm
		rail.material_override = _metal(AntikytheraMachine.BRONZE_DARK)
		rail.position = centre + side * sx * (AntikytheraMachine.LIFT_PAD_R + 0.15) + Vector3(0, (top + bot) * 0.5, 0)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rail)
	for k in Descent.HOPS.size():
		var y := landing_y(k)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = RING_R - 0.03
		tm.outer_radius = RING_R
		tm.rings = 48
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = _ring_mat
		ring.position = centre + Vector3(0, y, 0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		rings.append(ring)
		var lab := Label3D.new()
		lab.text = "%s\n·" % String(Descent.HOPS[k]["to"])
		lab.font_size = 44
		lab.outline_size = 10
		lab.pixel_size = 0.0045
		lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lab.modulate = DIM
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.width = 820.0
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.position = centre + inward * PLAQUE_R + Vector3(0, y + 1.7, 0)
		add_child(lab)
		plaques.append(lab)
	# The bottom: her six lights on a bronze bar beyond the car, and your two strings either side of it.
	var by := bottom_y()
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.3, 0.08, 0.12)
	bar.mesh = bm
	bar.material_override = _metal(AntikytheraMachine.BRONZE)
	var bar_at := centre + inward * (PLAQUE_R + 0.6) + Vector3(0, by + 0.95, 0)
	bar.transform = Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), bar_at)  # its length along `side`
	add_child(bar)
	for i in Descent.LIGHTS.size():
		var sw := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		sw.mesh = sm
		sw.material_override = _unshaded(Descent.light_color(null), 1.0)
		sw.position = bar_at + side * (float(i) - 2.5) * 0.55 + Vector3(0, 0.2, 0)
		add_child(sw)
		swatches.append(sw)
		var sl := Label3D.new()
		sl.text = String(Descent.LIGHTS[i])
		sl.font_size = 28
		sl.outline_size = 8
		sl.pixel_size = 0.0035
		sl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sl.modulate = DIM
		sl.position = sw.position + Vector3(0, -0.38, 0)
		add_child(sl)
		swatch_labels.append(sl)
	for j in 2:
		var holder := Node3D.new()
		holder.position = centre + side * (1.0 if j == 0 else -1.0) * 1.05 + inward * 0.9 + Vector3(0, by + 1.4, 0)
		add_child(holder)
		var s := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.014
		sc.bottom_radius = 0.014
		sc.height = 2.2
		sc.radial_segments = 6
		s.mesh = sc
		s.material_override = _unshaded(ROD if j == 0 else CONE, 0.95)
		holder.add_child(s)
		for e in [-1.12, 1.12]:
			var peg := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.12, 0.06, 0.12)
			peg.mesh = pm
			peg.material_override = _metal(AntikytheraMachine.BRONZE)
			peg.position = Vector3(0, e, 0)
			holder.add_child(peg)
		var tag := Label3D.new()
		tag.text = "YOUR ROD" if j == 0 else "YOUR CONE"
		tag.font_size = 30
		tag.outline_size = 8
		tag.pixel_size = 0.0035
		tag.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		tag.modulate = ROD if j == 0 else CONE
		tag.position = Vector3(0, 1.35, 0)
		holder.add_child(tag)
		strings.append(holder)


## Landing k's plaque (Descent.plaque's lines) and its ring: lit for an answer, dim red for "—", dark unread.
func show_hop(k: int, lines: Array, state: String) -> void:
	if k < 0 or k >= plaques.size():
		return
	var lab: Label3D = plaques[k]
	lab.text = "\n".join(lines)
	lab.modulate = DeepFieldTheme.ICE if state == "ok" else (Color(0.85, 0.55, 0.55) if state == "none" else DIM)
	(rings[k] as MeshInstance3D).material_override = _lit_mat if state == "ok" else (_dark_mat if state == "none" else _ring_mat)


func reset() -> void:
	for k in plaques.size():
		show_hop(k, [String(Descent.HOPS[k]["to"]), "·"], "")


## Her six numbers lit (null = unread: dim).
func show_lights(ns: Array) -> void:
	for i in swatches.size():
		var n = ns[i] if i < ns.size() else null
		(swatches[i] as MeshInstance3D).material_override = _unshaded(Descent.light_color(n), 1.0)
		(swatch_labels[i] as Label3D).modulate = DeepFieldTheme.ICE if n != null else DIM


## A strike: the string shivers and rings at its step of her 22.
func pluck(which: int, step: int) -> void:
	_pluck[clampi(which, 0, 1)] = 1.0
	if DisplayServer.get_name() == "headless" or strings.size() < 2:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = string_wav(Edo22.hz(tonic * 4.0, step))
	p.bus = "SFX"
	p.unit_size = 5.0
	p.volume_db = -6.0
	(strings[clampi(which, 0, 1)] as Node3D).add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _process(delta: float) -> void:
	_t += delta
	for j in strings.size():
		var a: float = _pluck[j]
		if a <= 0.0:
			continue
		_pluck[j] = maxf(0.0, a - delta * 0.7)
		var s := (strings[j] as Node3D).get_child(0) as Node3D
		s.position.x = sin(_t * 70.0) * 0.04 * a
		s.scale = Vector3(1.0 + 2.5 * a, 1.0, 1.0 + 2.5 * a)


## A plucked string (Karplus–Strong, ours) at hz, 1.6 s.
static func string_wav(hz: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.6)
	var period := maxi(2, int(round(rate / maxf(hz, 20.0))))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz * 1000.0)
	var line := PackedFloat32Array()
	line.resize(period)
	for i in period:
		line[i] = rng.randf_range(-1.0, 1.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var at := 0
	for i in n:
		var nxt := (at + 1) % period
		var v := 0.5 * (line[at] + line[nxt]) * 0.996
		buf[i] = line[at]
		line[at] = v
		at = nxt
	return BearWake._wav(buf)


static func _unshaded(c: Color, strength: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * strength
	m.albedo_color.a = 1.0
	return m


static func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = 0.38
	return m
