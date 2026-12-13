class_name AuncientCourt
extends Node3D
## Her Auncient Court in the Void: "the five clockwork stuffed bears sit in their solemn semi-circle" (her lore, "The
## Baseline Testing State of the Auncient Court"). The five are hers: twinning_dashboard.html's LAU_BEARS, each a LAU
## address with its role, colour, tone and pan (Judge Bear, Witness A, Witness B, Juror 1, Juror 2). Each sits as her plush
## teddy bear (TeddyBear) with a clockwork key in its back: a plain plush in her colour for it, and, once that LAU's curve
## is read (QfnReader → Tardigrade.design, read-only, one block), the bear grown from the curve. The plate says what was
## read: the curve's numbers and block, "—", or, when eth_getCode finds no contract there, that (on 2026-12-05 only
## Witness B was a LAU on PulseChain; the other four are likely her local dev fork's). They hum: her tones (220, 310, 440, 180, 290 Hz) over her
## lore's 33 Hz tonewheel, one bear leading at a time as her dashboard's "active stream driver" does (the turn is ours:
## every 6 s). The crescent of glass and where it floats are ours.

const BEARS := [
	{"role": "JUDGE BEAR", "lau": "0xad4e198623a5e2723e19e4d4a6ecf72b1d19fe4b", "color": "#ef4444", "freq": 220.0, "pan": 0.0},
	{"role": "WITNESS A", "lau": "0xd07b9f3df4e9634ebaa0cbf079816925b2c474ce", "color": "#d97706", "freq": 310.0, "pan": -0.6},
	{"role": "WITNESS B", "lau": "0xd32c39fee49391c7952d1b30b15921b0d3b42e69", "color": "#3b82f6", "freq": 440.0, "pan": 0.6},
	{"role": "JUROR 1", "lau": "0xed343c0f99c89ed7c3c934a88f90261fd6a9a68b", "color": "#10b981", "freq": 180.0, "pan": -0.8},
	{"role": "JUROR 2", "lau": "0x3e10ed242ecb3951151e7a07e0a8f43d4f150c0e", "color": "#8b5cf6", "freq": 290.0, "pan": 0.8},
]
## Her seating: the Judge in the middle, the Witnesses either side, the Jurors at the ends (ours, from her pans).
const ORDER := [3, 1, 0, 2, 4]
const ARC_DEG := 110.0
const RADIUS := 3.4
const HUM_HZ := 33.0
const TURN_S := 6.0
const RATE := 22050.0

var seats: Array = []  ## [{avatar, label, stool, design, state, key, need}] in BEARS order
## Wound by your Beat holdings (LEARNINGS §65, ReactorMoves.SINGERS): a singer whose holding fails sits still and silent;
## the Judge is always wound. Personal: it shows the viewer's own holdings, as read (CourtDesk / void_place).
var wound := [true, true, true, true, true]
var _pulse := [0.0, 0.0, 0.0, 0.0, 0.0]  ## WP 26.5: a dancer struck this bear's note: it bobs and winds
var _chorus := 0.0  ## a confirmed Beat: every wound bear sings at once, keys spinning (celebrate())
var speaker := 0
var _t := 0.0
var _player: AudioStreamPlayer3D
var _gen: AudioStreamGeneratorPlayback
var _phase := PackedFloat64Array()
var _quiet := false  ## tools: no audio


## Pure: where seat i of the crescent stands (local x, z) and which way it faces (towards the platform, +z).
static func seat_at(i: int) -> Vector2:
	var a := deg_to_rad(lerpf(-ARC_DEG * 0.5, ARC_DEG * 0.5, float(i) / float(BEARS.size() - 1)))
	return Vector2(sin(a) * RADIUS, -cos(a) * RADIUS)


## Pure: who leads at time t (seconds): her dashboard's active speaker, turning in her order.
static func speaker_at(t: float) -> int:
	return int(floor(t / TURN_S)) % BEARS.size()


## Pure: a plate's words for a bear and its read ({} / state: reading | failed | absent, with the block it was read at):
## four short lines (the role, the LAU, what was read, the block), narrow enough that neighbours' plates never touch.
static func plate_text(b: Dictionary, des: Dictionary, state: String, block: int = -1) -> String:
	var lau := String(b["lau"])
	var short := "%s…%s" % [lau.left(6), lau.right(4)]
	if not des.is_empty():
		return "%s\nLAU %s\nR %d · r %d · d %d\nblock %d" % [b["role"], short, int(des["R"]), int(des["r"]), int(des["d"]), int(des["block"])]
	match state:
		"reading":
			return "%s\nLAU %s\nreading its curve…" % [b["role"], short]
		"absent":
			return "%s\nLAU %s\nnot on PulseChain\nblock %d (eth_getCode)" % [b["role"], short, block]
	return "%s\nLAU %s\n—" % [b["role"], short]


func build(quiet: bool = false) -> void:
	_quiet = quiet
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.5, 0.95, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.45, 0.38, 0.95)
	glass.emission_energy_multiplier = 0.35
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var crescent := MeshInstance3D.new()
	crescent.name = "Crescent"
	crescent.mesh = _sector_mesh(RADIUS - 1.0, RADIUS + 1.0, ARC_DEG + 24.0, 0.12)
	crescent.material_override = glass
	add_child(crescent)
	var edge := MeshInstance3D.new()
	edge.mesh = _sector_mesh(RADIUS + 0.96, RADIUS + 1.04, ARC_DEG + 24.0, 0.14)
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(0.75, 0.68, 1.0)
	em.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge.material_override = em
	add_child(edge)
	var title := Label3D.new()
	title.text = "THE AUNCIENT COURT\nfive clockwork stuffed bears"
	title.font = DeepFieldTheme.display_font()
	title.font_size = 40
	title.pixel_size = 0.009
	title.modulate = Color("#c9b8ea")
	title.outline_size = 10
	title.outline_modulate = Color(0, 0, 0, 0.85)
	title.position = Vector3(0, 3.95, -RADIUS - 0.4)  # above the raised plates
	add_child(title)
	for i in BEARS.size():
		var b: Dictionary = BEARS[i]
		var slot := ORDER.find(i)
		var at := seat_at(slot)
		var stool := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.3
		cm.bottom_radius = 0.34
		cm.height = 0.45
		stool.mesh = cm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(b["color"]).darkened(0.55)
		sm.emission_enabled = true
		sm.emission = Color(b["color"])
		sm.emission_energy_multiplier = 0.25
		stool.material_override = sm
		stool.position = Vector3(at.x, 0.06 + 0.225, at.y)
		add_child(stool)
		var av := HumanAvatar.new()
		av.chip = true
		av.civilian = true
		av.hold_clip = "Sitting_Idle"
		av.hold_speed = 0.8 + 0.08 * i
		av.position = Vector3(at.x, 0.06, at.y + 0.1)
		av.rotation.y = atan2(-at.x, -at.y)  # faces the crescent's centre, and the platform beyond it
		add_child(av)
		av.set_tardigrade(TeddyBear.plain(Color(b["color"])))  # her plush in her colour for it, until its curve is read
		var key := _clock_key(av, i)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.font = DeepFieldTheme.mono_font()
		lab.font_size = 26
		lab.pixel_size = 0.0055
		lab.outline_size = 8
		lab.outline_modulate = Color(0, 0, 0, 0.85)
		lab.modulate = Color(b["color"]).lerp(Color.WHITE, 0.35)
		lab.position = Vector3(at.x, 2.05 + (0.62 if slot % 2 == 1 else 0.0), at.y)  # staggered: neighbours' plates never overlap
		lab.text = plate_text(b, {}, "reading")
		add_child(lab)
		var need: Label3D = null
		if ReactorMoves.SINGERS.has(i):  # what winds this singer: its Beat holding (set_wound)
			need = Label3D.new()
			need.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			need.font = DeepFieldTheme.mono_font()
			need.font_size = 24
			need.pixel_size = 0.005
			need.outline_size = 8
			need.outline_modulate = Color(0, 0, 0, 0.85)
			need.position = Vector3(at.x * 0.8, 0.75, at.y * 0.8)
			need.text = "%s\n—" % String(ReactorMoves.NAMES[ReactorMoves.SINGERS[i]]).to_upper()
			need.modulate = Color(0.7, 0.72, 0.8)
			add_child(need)
		seats.append({"avatar": av, "label": lab, "stool": sm, "design": {}, "state": "reading", "key": key, "need": need})
	if not _quiet:
		_start_hum()
	_read_all()


func _read_all() -> void:
	for i in BEARS.size():
		_read(i)


func _read(i: int) -> void:
	var b: Dictionary = BEARS[i]
	var r: Dictionary = await QfnReader.read(String(b["lau"]))
	if not is_instance_valid(self):
		return
	var des := Tardigrade.design(r)
	var s: Dictionary = seats[i]
	s["design"] = des
	s["state"] = "ok" if not des.is_empty() else "failed"
	var block := int(r.get("block", -1))
	if des.is_empty() and block >= 0:
		# Four of her five have no contract on PulseChain (2026-12-05): say so when the chain says so, never guess.
		var chain := get_node_or_null("/root/Chain")
		if chain:
			var rpc_client: Object = chain.get("rpc")  # Chain's Rpc (not Node.rpc)
			var cr: Dictionary = await rpc_client.get_code(String(b["lau"]), block)
			if not is_instance_valid(self):
				return
			if bool(cr.get("ok", false)) and String(cr.get("result", "")) in ["0x", ""]:
				s["state"] = "absent"
	(s["label"] as Label3D).text = plate_text(b, des, s["state"], block)
	var av: HumanAvatar = s["avatar"]
	if not des.is_empty():
		av.set_tardigrade(des)  # the bear grown from this LAU's own curve


## A singer wound or not by its Beat holding: `verdict` is Readiness's ("ok", "missing", "wrong-place", …, or "" unread).
func set_wound(i: int, verdict: String, detail: String) -> void:
	if i < 0 or i >= seats.size() or not ReactorMoves.SINGERS.has(i):
		return
	wound[i] = verdict == "ok" or verdict == ""  # unread never stills a bear
	var need: Label3D = seats[i].get("need")
	if need == null:
		return
	var key := String(ReactorMoves.SINGERS[i])
	var nm := String(ReactorMoves.NAMES[key]).to_upper()
	if verdict == "":
		need.text = "%s\n—" % nm
		need.modulate = Color(0.7, 0.72, 0.8)
	elif verdict == "ok":
		need.text = "%s ✓\nwound" % nm
		need.modulate = Color("#7dffb0")
	else:
		need.text = "%s ✗\n%s" % [nm, detail if detail.length() <= 34 else ReactorMoves.WHERE[key]]
		need.modulate = Color("#ffb070")


## WP 26.5: a dancer struck bear `i`'s note on the Court's floor (CourtFloor): it bobs, its stool flares, its key spins.
func strike(i: int) -> void:
	if i >= 0 and i < _pulse.size():
		_pulse[i] = 1.0


## A confirmed Beat: the whole Court sings for a few seconds.
func celebrate() -> void:
	_chorus = 5.0


func _process(delta: float) -> void:
	_t += delta
	_chorus = maxf(0.0, _chorus - delta)
	var sp := speaker_at(_t)
	if sp != speaker:
		speaker = sp
	for i in seats.size():
		var s: Dictionary = seats[i]
		var on: bool = wound[i]
		var p: float = _pulse[i]
		_pulse[i] = maxf(0.0, p - delta * 3.0)
		(s["stool"] as StandardMaterial3D).emission_energy_multiplier = ((1.4 if i == speaker or _chorus > 0.0 else 0.25) if on else 0.06) + 3.0 * p
		var av: Node3D = s.get("avatar")
		if av:
			av.scale = Vector3.ONE * (1.0 + 0.07 * sin(p * PI))  # a struck note: the bear bobs
		var k: Node3D = s.get("key")
		if k and is_instance_valid(k) and (on or p > 0.0):
			k.rotation.z += delta * (9.0 if _chorus > 0.0 or p > 0.0 else (2.4 if i == speaker else 0.6))  # the clockwork winds; faster while it speaks
	_fill_hum()


## A clockwork key in the bear's back (her "clockwork stuffed bears"): a brass shaft and a two-loop bow, on spine_02.
func _clock_key(av: HumanAvatar, i: int) -> Node3D:
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.78, 0.6, 0.3)
	brass.metallic = 0.85
	brass.roughness = 0.3
	brass.emission_enabled = true
	brass.emission = Color(BEARS[i]["color"])
	brass.emission_energy_multiplier = 0.15
	var at: BoneAttachment3D = av._attach("spine_02", Vector3(0, 1.12, -TeddyBear.BODY_D - 0.02) - av._rest_origin("spine_02"))
	var spin := Node3D.new()
	spin.name = "ClockKey"
	at.get_node("Holder").add_child(spin)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.016
	cm.bottom_radius = 0.016
	cm.height = 0.12
	shaft.mesh = cm
	shaft.rotation.x = PI * 0.5
	shaft.position.z = -0.06
	shaft.material_override = brass
	spin.add_child(shaft)
	for sx in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.035
		tm.outer_radius = 0.055
		loop.mesh = tm
		loop.rotation.x = PI * 0.5
		loop.position = Vector3(sx * 0.055, 0, -0.13)
		loop.material_override = brass
		spin.add_child(loop)
	return spin


# --- her hum: five tones over a 33 Hz tonewheel, the speaker louder ------------------------------------------------

func _start_hum() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.25
	_player = AudioStreamPlayer3D.new()
	_player.stream = gen
	_player.unit_size = 4.0
	_player.max_distance = 24.0
	_player.volume_db = -20.0
	_player.position = Vector3(0, 1.2, 0)
	_player.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	add_child(_player)
	_player.play()
	_gen = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_phase.resize(BEARS.size() + 1)


func _fill_hum() -> void:
	if _gen == null:
		return
	var n := _gen.get_frames_available()
	for f in n:
		var l := 0.0
		var r := 0.0
		_phase[0] = fmod(_phase[0] + HUM_HZ / RATE, 1.0)
		var hum := sin(_phase[0] * TAU) * 0.5
		l += hum
		r += hum
		for i in BEARS.size():
			if seats.is_empty() or (seats[i]["design"] as Dictionary).is_empty() or not wound[i]:
				continue  # an empty seat is silent, and so is a bear its holding has not wound
			_phase[i + 1] = fmod(_phase[i + 1] + float(BEARS[i]["freq"]) / RATE, 1.0)
			var v := sin(_phase[i + 1] * TAU) * (0.12 if i == speaker or _chorus > 0.0 else 0.03)
			var pan := float(BEARS[i]["pan"])
			l += v * (1.0 - maxf(0.0, pan))
			r += v * (1.0 + minf(0.0, pan))
		_gen.push_frame(Vector2(l, r) * 0.5)


## A flat sector of an annulus (inner, outer radius; arc in degrees centred on −z), `thick` metres deep.
static func _sector_mesh(r0: float, r1: float, arc_deg: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 36
	for k in steps:
		var a0 := deg_to_rad(lerpf(-arc_deg * 0.5, arc_deg * 0.5, float(k) / steps))
		var a1 := deg_to_rad(lerpf(-arc_deg * 0.5, arc_deg * 0.5, float(k + 1) / steps))
		var p := [Vector3(sin(a0) * r0, thick, -cos(a0) * r0), Vector3(sin(a0) * r1, thick, -cos(a0) * r1),
			Vector3(sin(a1) * r1, thick, -cos(a1) * r1), Vector3(sin(a1) * r0, thick, -cos(a1) * r0)]
		for tri in [[0, 2, 1], [0, 3, 2]]:
			for j in tri:
				st.set_normal(Vector3.UP)
				st.add_vertex(p[j])
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for j in tri:
				st.set_normal(Vector3.DOWN)
				st.add_vertex(p[j] - Vector3(0, thick, 0))
	return st.commit()
