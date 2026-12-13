class_name HumanAvatar
extends Node3D
## The avatar: a rigged person of regular proportions, dressed in an outfit
## (Outfits: garments from Quaternius' Modular Character Outfits – Fantasy,
## CC0, re-coloured for the Field and sewn into one skinned mesh by
## OutfitTailor), driven by motion-captured animations (Quaternius Universal
## Animation Library, CC0: the same 65-bone Universal rig), wearing the head
## the player's LAU asks for (AvatarHeads) on its neck.
##
## Who wears what: wear_identity(wallet) picks the outfit and colours from the
## wallet alone, so every viewer sees the same; set_outfit(kind, seed) wears a
## given design (a player's own pick, an NPC's, or one the network syncs).
##
## The specimen (Phase 11, Qingdoms): every outfit is printed with its wearer's
## QFN-16 package (PlayerSpecimen: her organism, laminate and sixteen pads):
## the chest plate (in the outfit mesh, rigid on spine_03), the back print, the
## sleeve stripes and bank-colour trims, the laminate as the metal. A player
## wears their WALLET's package (wear_identity / set_specimen), whatever design
## they picked; an NPC (civilian, never given one) wears the package of the seed
## it was first dressed with (PlayerSpecimen.for_npc); anyone else wears none
## (the plate shows an unread package). Only uniforms change per wearer.
##
## Chip creatures (WP 12.3, 2026-12-05; the default, Settings › "Characters"): every character is her QFN mascot
## instead (ChipCreature: the wearer's package standing up on gold pin legs, her face on its top, her plate on its
## underside), on the same rig and clips; no outfit, no creature head (accessories ride the package's top edge).
## `chip` is read from Config.characters when the avatar is made; set it before adding the avatar to the tree to
## force either form (tests, tools).
##
## Locomotion picks Idle / Walk / Jog / Sprint by speed, matching playback to
## the ground speed so the feet don't skate; Crouch, Jump (start, loop, land)
## and a swimming stroke for jetpack flight. Blends are crossfades.
##
## Interface used by the controller, Gear, NPCs and the territory scene:
## update_movement, set_head, set_body, set_outfit, wear_identity, set_specimen,
## set_suit_colors, apply_appearance, modulate_grey, set_crow, set_flying,
## set_territory_power, set_seated, set_air_pose, set_arm_patch.

const DIR := "res://assets/characters/quaternius/"
## The rig per body (regular proportions; the outfit is the visible body).
const BODIES := OutfitTailor.RIG
const ANIMS := DIR + "UAL1_Standard.glb"
const SHADER := "res://assets/shaders/outfit.gdshader"
const BADGE_SHADER := "res://assets/shaders/qfn_badge.gdshader"
const LOOPS := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump", "Swim_Fwd", "Swim_Idle",
	"Driving", "Sitting_Idle", "Sitting_Talking", "Idle_Talking", "Dance"]
## Ground speed (m/s) at which each clip plays at 1×.
const CLIP_SPEED := {"Walk": 1.7, "Jog_Fwd": 3.9, "Sprint": 6.2, "Crouch_Fwd": 1.3}
const HEAD_SCALE := 0.58
## Worn until someone says otherwise (the old suit's look: a flight suit).
const DEFAULT_OUTFIT := "flightsuit"
const XFADE := 0.22
## Below this ground speed the Walk clip plays, above it the run (Jog): the default walk is 2.2 m/s, DoorWalk's
## auto-walk tops out at 4 m/s, the run is 6 m/s.
const WALK_TOP := 4.2

static var _library: AnimationLibrary
static var _shader: Shader
static var _badge_shader: Shader

var body_kind := "male"
var head_kind := "bear"
## The outfit design (Outfits.KINDS) and the seed that picks its colours.
var outfit_kind := DEFAULT_OUTFIT
var outfit_seed := 0
## The package worn (PlayerSpecimen; {} = none) and where it came from: "wallet" or "given" (set_specimen),
## "npc" (an NPC's seed, decided once at its first dressing), "" (not decided yet).
var specimen: Dictionary = {}
var specimen_source := ""
var body: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var extras: AvatarExtras
var outfit_mesh: MeshInstance3D
var _head_attach: BoneAttachment3D
var _head: Node3D
var _accessories: Array = []
var _back: BoneAttachment3D
var _badge: BoneAttachment3D
var _sig: BoneAttachment3D  ## her organism's signature part (OrganismSignature): players and the Steward
var _anchors := {}
var _clip := ""
## A clip held regardless of movement (NPCs: "Sitting_Idle", "Idle_Talking"…); "" = follow movement.
var hold_clip := ""
var hold_speed := 1.0
## Set before adding to the tree: an off-duty NPC (no badge, patch or jetpack).
var civilian := false
## Her chip creature (ChipCreature) rather than a person in an outfit; from Config.characters at creation.
var chip := true
var _chip_mat: ShaderMaterial
var _chip_design := {}
## A player's LAU curve design (Tardigrade.design; TardigradeBook reads it), worn as her plush teddy bear grown from it
## (TeddyBear); {} until it is read. The name is kept from the tardigrade it first grew.
var tardigrade := {}
var lau_wallet := ""  ## whose LAU this avatar waits for (want_tardigrade)
var _eyes := -1.0
var _still := 0.0
var _vel := Vector3.ZERO
var _on_floor := true
var _flying := false
var _was_on_floor := true
var _fall_speed := 0.0
var _land_t := 0.0
var _air_t := 0.0  ## seconds off the ground: a step down a slope is not a jump
## Off the ground this long (and not rising) before the fall loop plays.
const AIR_GRACE := 0.14
var _bank := 0.0
var _last_yaw := 0.0
var _grey := false
var _fly_blend := 0.0
var _fly_speed := 0.0
var _fly_pitch := 0.0
var _seat_clip := ""  ## "" = on foot; else the clip held while seated (a vehicle: "Driving")
## Bumps (Stumble): a clip played over everything while set (react()), and a
## pose layered on the body (a lean, a sidestep, a turn), in this node's space.
var overlay := Transform3D.IDENTITY
var _react := ""
var air_pose := ""  ## base jumping: "" (jetpack) | freefall | wingsuit | canopy
var drink := 0.0  ## 0..1: the right hand raised to the mouth (a drink at Sunny's bar), over the clip
## WP 20.4 (BearWake): the right paw reaching for `paw_target` (from the right shoulder, skeleton axes) by paw_w, over
## the clip; the head tilted
## by head_tilt (radians, + toward the bear's left), eased; a pat (pat(), or hold_clip = BearWake.PAT_*: another's pat).
var paw_target := Vector3.ZERO
var paw_w := 0.0
var head_tilt := 0.0
var _tilt_now := 0.0
var _pat_kind := ""
var _pat_s := 0.0
var _outfit_mats: Array = []  # ShaderMaterial per outfit surface
var _skin_mat: StandardMaterial3D
var _colors := {}  # slot -> Color (Outfits.colors + set_suit_colors overrides)
var _overrides := {}
var _boot_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _trim_color := Color(0.45, 0.85, 1.0)
var _jet_mat: ShaderMaterial  # the jetpack's back panel: the specimen's plate (qfn_badge.gdshader)
## The AFFECTION token's symbol (AFFECTION.symbol() reads "Ⓐ"), worn on every suit's chest.
const AFFECTION_GLOW := Color(1.0, 0.56, 0.78)
var _patch_tex: Texture2D  # the player's Aura fractal, worn as a patch on the left arm
var _patch: Node3D
var _hand_r: Node3D
## A hold point in the right hand (the fair hands out snacks), made on first
## use. Squashed like the old glove was, which the fair's holder undoes.
var _glove_right: Node3D:
	get:
		if (_hand_r == null or not is_instance_valid(_hand_r)) and skeleton:
			var ba := _attach("hand_r", Vector3(-0.075, -0.035, 0.035))
			_hand_r = Node3D.new()
			_hand_r.basis = Basis(Vector3(0, 0, 1), deg_to_rad(-78.0)) * Basis.from_scale(Vector3(0.85, 0.65, 1.0))
			ba.get_node("Holder").add_child(_hand_r)
		return _hand_r


func _init() -> void:
	chip = chip_default()


## The form characters take on this machine: Config.characters ("chip", the default, or "people").
static func chip_default() -> bool:
	var ml := Engine.get_main_loop() as SceneTree
	var cfg: Node = ml.root.get_node_or_null("Config") if ml and ml.root else null
	if cfg == null:
		return true
	var v = cfg.get("characters")
	return v == null or String(v) != "people"


func _ready() -> void:
	extras = AvatarExtras.new()
	extras.name = "Extras"
	add_child(extras)
	_build(body_kind)
	if _head == null:
		set_head(head_kind, _accessories)


static func library() -> AnimationLibrary:
	if _library == null:
		var src: Node = load(ANIMS).instantiate()
		var ap: AnimationPlayer = src.get_node("AnimationPlayer")
		_library = ap.get_animation_library("").duplicate(true)
		src.free()
		for n in LOOPS:
			if _library.has_animation(n):
				_library.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return _library


func _build(kind: String) -> void:
	if body:
		_home_flames()
		body.free()
		_head_attach = null
		_head = null
		_back = null
		_badge = null
		_patch = null
		_jet_mat = null
		outfit_mesh = null
	body_kind = kind if BODIES.has(kind) else "male"
	body = OutfitTailor.rig(body_kind)
	body.name = "Body"
	add_child(body)
	skeleton = body.get_node("Armature/Skeleton3D")
	_chip_mat = null
	if chip:
		ChipCreature.shift_arms(skeleton)
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	body.add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", library())
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_clip = ""
	_play("Idle")
	anim.advance(0.0)
	_dress()
	if head_kind != "" and is_inside_tree():
		set_head(head_kind, _accessories)
	_self_layer()


## The flames live on the jetpack: bring them home before it goes.
func _home_flames() -> void:
	if extras == null:
		return
	for f in [extras._flame_left, extras._flame_right]:
		if f and f.get_parent() != extras:
			f.get_parent().remove_child(f)
			extras.add_child(f)


## Wears `kind` (Outfits.KINDS); `seed_value` picks its colours (-1 keeps the
## current seed). Called with the network's synced choice for remote players.
func set_outfit(kind: String, seed_value: int = -1) -> void:
	if not Outfits.DESIGNS.has(kind):
		kind = DEFAULT_OUTFIT
	if seed_value >= 0:
		outfit_seed = seed_value
	if kind == outfit_kind and (seed_value < 0 or seed_value == outfit_seed) and outfit_mesh != null:
		return
	outfit_kind = kind
	if skeleton and not chip:  # a chip creature wears no outfit
		_redress()


## The outfit an identity wears for every viewer: from the wallet address only
## (the design, its colours and the wallet's specimen).
func wear_identity(wallet: String) -> void:
	var o := Outfits.for_identity(wallet)
	set_specimen(o["specimen"])
	set_outfit(o["kind"], o["seed"])


## Wears `spec` (PlayerSpecimen.for_wallet / for_npc; {} = none) on whatever design is worn.
func set_specimen(spec: Dictionary) -> void:
	if chip and skeleton and spec == specimen and outfit_mesh != null:
		return  # Gear re-applies it on every Session change: a chip creature is rebuilt only for a new package
	specimen = spec
	specimen_source = "given" if spec.is_empty() else String(spec.get("source", "given"))
	if skeleton:
		if chip:
			_redress()  # the package shapes the creature (its pins), not only its colours
		else:
			_apply_colors()


func _redress() -> void:
	_home_flames()
	for n in [outfit_mesh, _back, _badge, _sig]:
		if n and is_instance_valid(n):
			n.free()
	_sig = null
	if _patch and is_instance_valid(_patch):
		_patch.get_parent().get_parent().free()
	outfit_mesh = null
	_back = null
	_badge = null
	_patch = null
	_jet_mat = null
	_dress()
	if _grey:
		_grey = false
		modulate_grey(true)
	_self_layer()


func _material(atlas: String) -> Material:
	if _shader == null:
		_shader = load(SHADER)
	if atlas == "skin":
		var sk := StandardMaterial3D.new()
		var g := "Female" if body_kind == "female" else "Male"
		sk.normal_enabled = true
		sk.normal_texture = load(OutfitTailor.DIR + "T_Regular_%s_Normal.png" % g)
		sk.roughness_texture = load(OutfitTailor.DIR + "T_Regular_%s_Roughness.png" % g)
		sk.roughness = 1.0
		_skin_mat = sk
		return sk
	var m := ShaderMaterial.new()
	m.shader = _shader
	if atlas == "tailored":
		m.set_shader_parameter("textured", false)
	else:
		m.set_shader_parameter("mask_tex", load(OutfitTailor.DIR + "T_%s_Mask.png" % atlas))
		m.set_shader_parameter("normal_tex", load(OutfitTailor.DIR + "T_%s_Normal.png" % atlas))
		m.set_shader_parameter("orm_tex", load(OutfitTailor.DIR + "T_%s_ORM.png" % atlas))
	_outfit_mats.append(m)
	return m


## The outfit: one skinned mesh (OutfitTailor) under the skeleton, its
## colours from Outfits.colors(kind, seed); plus, on duty, the Ⓐ badge.
func _dress() -> void:
	if chip and not tardigrade.is_empty():
		_dress_tardigrade()
		return
	if chip:
		_dress_chip()
		return
	var o := OutfitTailor.build(body_kind, outfit_kind)
	_anchors = o["anchors"]
	if specimen_source == "" and civilian:
		# An NPC nobody named: the package of the seed it is first dressed with (pure), kept through re-dressing.
		specimen = PlayerSpecimen.for_npc(outfit_seed)
		specimen_source = "npc"
	_outfit_mats.clear()
	_skin_mat = null
	outfit_mesh = MeshInstance3D.new()
	outfit_mesh.name = "Outfit"
	outfit_mesh.mesh = o["mesh"]
	outfit_mesh.skin = o["skin"]
	skeleton.add_child(outfit_mesh)
	outfit_mesh.skeleton = NodePath("..")
	var atlases: Array = o["atlases"]
	for i in atlases.size():
		outfit_mesh.set_surface_override_material(i, _material(atlases[i]))
	_colors = Outfits.colors(outfit_kind, outfit_seed)
	_apply_colors()
	_boot_mat = StandardMaterial3D.new()
	_boot_mat.albedo_color = Color(0.05, 0.05, 0.06)
	_boot_mat.metallic = 0.3
	_boot_mat.roughness = 0.45
	_trim_mat = StandardMaterial3D.new()
	_trim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trim_mat.albedo_color = _trim_color
	_trim_mat.emission_enabled = true
	_trim_mat.emission = _trim_color
	_trim_mat.emission_energy_multiplier = 1.8
	if civilian:
		return  # off duty: the outfit and the head only
	_affection_badge()
	_build_patch()
	_build_back()


## Her chip creature from the wearer's package (ChipCreature): one skinned mesh, one material.
func _dress_chip() -> void:
	if specimen_source == "" and civilian:
		specimen = PlayerSpecimen.for_npc(outfit_seed)
		specimen_source = "npc"
	_anchors = {}
	_outfit_mats.clear()
	_skin_mat = null
	_trim_mat = null
	_boot_mat = null
	_chip_design = ChipCreature.design(specimen)
	outfit_mesh = MeshInstance3D.new()
	outfit_mesh.name = "Chip"
	outfit_mesh.mesh = ChipCreature.mesh(skeleton, body_kind, _chip_design)
	skeleton.add_child(outfit_mesh)
	outfit_mesh.skeleton = NodePath("..")
	_chip_mat = ChipCreature.material(_chip_design, specimen)
	outfit_mesh.material_override = _chip_mat
	_eyes = -1.0
	_add_signature()
	if civilian:
		return
	# The jetpack's flames come out from under the package's back.
	var c := ChipCreature.centre(skeleton)
	_back = _attach("spine_03", Vector3(0.0, c.y - ChipCreature.SIDE * 0.5 + 0.02, c.z - ChipCreature.DEPTH * 0.5 - 0.03) - _rest_origin("spine_03"))
	var h: Node3D = _back.get_node("Holder")
	for f in [extras._flame_left, extras._flame_right]:
		if f:
			f.get_parent().remove_child(f)
			h.add_child(f)


## Her organism's signature part (OrganismSignature) on a named wearer's package: a player's (their wallet's organism)
## or the Steward's (its land's). Nameless NPCs carry none.
func _add_signature() -> void:
	if specimen_source not in ["wallet", "territory"]:
		return
	var m := OrganismSignature.mesh(int(specimen.get("k", 0)))
	if m == null:
		return  # ORIGO, the bare die
	var c := ChipCreature.centre(skeleton)
	_sig = _attach("spine_03", c - _rest_origin("spine_03"))
	_sig.name = "Signature"
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = OrganismSignature.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sig.get_node("Holder").add_child(mi)


func _apply_colors() -> void:
	if chip and not tardigrade.is_empty():
		if _chip_mat:
			TeddyBear.apply(_chip_mat, tardigrade, _grey)
		return
	if chip:
		if _chip_mat:
			ChipCreature.apply(_chip_mat, _chip_design, specimen, _grey)
		return
	var c := _colors.duplicate()
	c.merge(_overrides, true)
	var sp := PlayerSpecimen.shader_params(specimen)
	sp["motif_atlas"] = SpecimenMotif.atlas()
	sp["back_print"] = _anchors.get("print", Vector4(0.0, 1.31, OutfitTailor.PRINT_HALF, -0.03))
	sp["arm_band"] = _anchors.get("arm_band", Vector4(0.19, 0.44, 1.455, -0.07))
	if sp.has("col_metal"):
		c["metal"] = sp["col_metal"]  # the laminate is the metal, whatever else is overridden
	for m in _outfit_mats:
		var sm := m as ShaderMaterial
		for slot in Outfits.SLOTS:
			sm.set_shader_parameter("col_" + slot, c[slot])
		sm.set_shader_parameter("col_skin", c["skin"])
		sm.set_shader_parameter("col_trim", _trim_color)
		sm.set_shader_parameter("grey", 1.0 if _grey else 0.0)
		for k in sp:
			sm.set_shader_parameter(k, sp[k])
	if _jet_mat:
		for k in sp:
			_jet_mat.set_shader_parameter(k, sp[k])
		_jet_mat.set_shader_parameter("col_metal", c["metal"])
		_jet_mat.set_shader_parameter("grey", 1.0 if _grey else 0.0)
	if _skin_mat:
		var s: Color = c["skin"]
		if _grey:
			var l := s.get_luminance()
			s = Color(l, l, l * 1.05)
		_skin_mat.albedo_color = s


## The colours an outfit slot shows (Outfits.SLOTS + "skin").
func outfit_color(slot: String) -> Color:
	return _overrides.get(slot, _colors.get(slot, Color.GRAY))


## The Ⓐ: on the right chest, the plate's mirror image (the plate is the left chest's: OutfitTailor._badge).
func _affection_badge() -> void:
	var h := Node3D.new()
	h.scale = Vector3.ONE * 0.85
	var at: Vector3 = _anchors.get("chest", Vector3(0, 1.4, 0.13))
	var plate: Dictionary = _anchors.get("badge", {})
	if not plate.is_empty():
		var pc: Vector3 = plate["centre"]
		var pn: Vector3 = plate["normal"]
		at = Vector3(-pc.x, pc.y, pc.z - OutfitTailor.BADGE_THICK)
		h.basis = Basis(Quaternion(Vector3.BACK, Vector3(-pn.x, pn.y, pn.z).normalized()))
	_badge = _attach("spine_03", at - _rest_origin("spine_03"))
	_badge.get_node("Holder").add_child(h)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = AFFECTION_GLOW
	glow.emission_enabled = true
	glow.emission = AFFECTION_GLOW
	glow.emission_energy_multiplier = 2.2
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.05
	cm.height = 0.004
	cm.radial_segments = 32
	disc.mesh = cm
	disc.material_override = _boot_mat
	disc.rotation_degrees.x = 90.0
	h.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.039
	tm.outer_radius = 0.046
	tm.rings = 32
	ring.mesh = tm
	ring.material_override = glow
	ring.rotation_degrees.x = 90.0
	ring.scale = Vector3(1.0, 0.3, 1.0)
	ring.position.z = 0.003
	h.add_child(ring)
	var lean := rad_to_deg(atan2(0.021, 0.056))
	for side in [-1.0, 1.0]:  # the two legs of the A
		_badge_bar(h, Vector3(side * 0.0105, 0.0, 0.004), Vector3(0.008, 0.06, 0.004), side * lean, glow)
	_badge_bar(h, Vector3(0.0, -0.007, 0.004), Vector3(0.024, 0.007, 0.004), 0.0, glow)


func _badge_bar(parent: Node3D, at: Vector3, size: Vector3, roll_deg: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees.z = roll_deg
	parent.add_child(mi)


## Re-colours the outfit's main cloth (`fabric`) and its straps and fittings
## (`armour`): the bartender wears cream and brown. Survives set_outfit.
func set_suit_colors(fabric: Color, armour: Color) -> void:
	_overrides = {"main": fabric, "accent": fabric.lightened(0.15), "leather": armour, "metal": armour.lightened(0.3)}
	if skeleton:
		_apply_colors()


func _rest_origin(bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin


## The Aura patch on the outside of the left upper arm (Gear supplies the
## fractal). Its top points at the shoulder when the arm hangs down.
func set_arm_patch(tex: Texture2D) -> void:
	_patch_tex = tex
	if skeleton:
		_build_patch()
		_self_layer()


func _build_patch() -> void:
	if _patch and is_instance_valid(_patch):
		_patch.get_parent().get_parent().queue_free()
	_patch = null
	if _patch_tex == null or civilian:
		return
	var h: Node3D = _attach("upperarm_l", _anchors.get("arm", Vector3(0.3, 1.47, 0)) - _rest_origin("upperarm_l")).get_node("Holder")
	_patch = Node3D.new()
	# Face +Y (outward with the arm down), image-up toward the shoulder (-X), image-right toward the back.
	_patch.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	h.add_child(_patch)
	var edge := MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(0.088, 0.088)
	edge.mesh = eq
	edge.material_override = _trim_mat
	_patch.add_child(edge)
	var face := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.078, 0.078)
	face.mesh = fq
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_texture = _patch_tex
	face.material_override = fm
	face.position.z = 0.0015
	_patch.add_child(face)


## A node following `bone`, with its own axes realigned to the body's (Y up,
## Z forward) at rest, so attachments are authored in body space.
func _attach(bone: String, offset: Vector3) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skeleton.add_child(ba)
	var holder := Node3D.new()
	holder.name = "Holder"
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	holder.transform = Transform3D(rest.basis.inverse(), rest.basis.inverse() * offset)
	ba.add_child(holder)
	return ba


func _build_back() -> void:
	# A slim jetpack on the upper back; the flames come out of its two nozzles.
	_back = _attach("spine_03", _anchors.get("back", Vector3(0, 1.38, -0.12)) - _rest_origin("spine_03") + Vector3(0.0, 0.0, -0.05))
	var h: Node3D = _back.get_node("Holder")
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.22, 0.23, 0.27)
	metal.metallic = 0.8
	metal.roughness = 0.3
	var pack := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.26, 0.3, 0.1)
	pack.mesh = bx
	pack.material_override = metal
	h.add_child(pack)
	var trim := StandardMaterial3D.new()
	trim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trim.albedo_color = Color(0.45, 0.85, 1.0)
	trim.emission_enabled = true
	trim.emission = Color(0.45, 0.85, 1.0)
	trim.emission_energy_multiplier = 1.6
	var strip := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.18, 0.012, 0.012)
	strip.mesh = sb
	strip.material_override = trim
	strip.position = Vector3(0, 0.09, -0.052)
	h.add_child(strip)
	# Its back panel: the wearer's package (the back print is under the jetpack).
	if _badge_shader == null:
		_badge_shader = load(BADGE_SHADER)
	_jet_mat = ShaderMaterial.new()
	_jet_mat.shader = _badge_shader
	var panel := MeshInstance3D.new()
	panel.name = "SpecimenPanel"
	var pq := QuadMesh.new()
	pq.size = Vector2(0.19, 0.19)
	panel.mesh = pq
	panel.material_override = _jet_mat
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.position = Vector3(0, -0.018, -0.0512)
	panel.rotation_degrees.y = 180.0
	h.add_child(panel)
	_apply_colors()
	for sx in [-1.0, 1.0]:
		var noz := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.05
		c.height = 0.08
		noz.mesh = c
		noz.material_override = metal
		noz.position = Vector3(sx * 0.075, -0.18, 0.0)
		h.add_child(noz)
	for f in [extras._flame_left, extras._flame_right]:
		if f:
			f.get_parent().remove_child(f)
			h.add_child(f)
	if extras._flame_left:
		extras._flame_left.position = Vector3(-0.075, -0.24, 0.0)
		extras._flame_right.position = Vector3(0.075, -0.24, 0.0)


## Swaps the head. "human" shows the body's own head; anything else hides it

func set_head(kind: String, accessories: Array = []) -> void:
	if not (kind in AvatarHeads.KINDS):
		kind = "bear"
	head_kind = kind
	_accessories = accessories
	if _head_attach:
		_head_attach.queue_free()
		_head_attach = null
	if chip and not tardigrade.is_empty():
		# The bear has its own head: accessories (a crown, a halo…) ride on top of it, between the ears.
		_head_attach = _attach("Head", Vector3(0.0, TeddyBear.HEAD_C.y + TeddyBear.HEAD_R.y * TeddyBear.head_scale(tardigrade) + 0.02, TeddyBear.HEAD_C.z) - _rest_origin("Head"))
		_head = Node3D.new()
		_head.scale = Vector3.ONE * HEAD_SCALE * 1.5
		_head_attach.get_node("Holder").add_child(_head)
		for a in accessories:
			_head.add_child(AvatarHeads.accessory(a, 0.0))
		if _grey:
			_grey = false
			modulate_grey(true)
		_self_layer()
		return
	if chip:
		# No head: the package is the face. Accessories (a crown, a halo…) ride its top edge.
		var c := ChipCreature.centre(skeleton)
		_head_attach = _attach("spine_03", Vector3(0.0, c.y + ChipCreature.SIDE * 0.5, c.z) - _rest_origin("spine_03"))
		_head = Node3D.new()
		_head.scale = Vector3.ONE * HEAD_SCALE * 1.5
		_head_attach.get_node("Holder").add_child(_head)
		for a in accessories:
			_head.add_child(AvatarHeads.accessory(a, 0.0))
		if _grey:
			_grey = false
			modulate_grey(true)
		_self_layer()
		return
	var creature := kind != "human"
	# On the neck (the Head bone itself is collapsed when a creature head is worn).
	_head_attach = _attach("neck_01", Vector3(0.0, 0.045, 0.03))
	var holder: Node3D = _head_attach.get_node("Holder")
	var scaled := Node3D.new()
	scaled.scale = Vector3.ONE * HEAD_SCALE
	holder.add_child(scaled)
	if creature:
		_head = AvatarHeads.build(kind)
		scaled.add_child(_head)
	else:
		# "human": the suit covers the face, so wear it as a helmet with a visor.
		_head = Node3D.new()
		scaled.add_child(_head)
		var shell := StandardMaterial3D.new()
		shell.albedo_color = Color(0.16, 0.17, 0.2)
		shell.metallic = 0.85
		shell.roughness = 0.25
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.02, 0.03, 0.05)
		glass.metallic = 0.9
		glass.roughness = 0.05
		glass.emission_enabled = true
		glass.emission = _trim_color * 0.35
		AvatarHeads._sphere(_head, 0.22, shell, Vector3(0, 0.25, -0.01), Vector3(1.0, 1.05, 1.05))
		var visor := AvatarHeads._sphere(_head, 0.2, glass, Vector3(0, 0.25, 0.06), Vector3(0.92, 0.62, 0.9))
		visor.rotation_degrees.x = -6.0
	var top := 0.46 if kind != "alien" else 0.56
	if kind == "human":
		top = 0.38
	for a in accessories:
		scaled.add_child(AvatarHeads.accessory(a, top))
	if _grey:
		_grey = false
		modulate_grey(true)
	_self_layer()


## Every mesh of the avatar on render layer 2: the camera sees it, the player's
## own flashlight (light_cull_mask without layer 2) never lights it.
func _self_layer() -> void:
	for vi in find_children("*", "VisualInstance3D", true, false):
		(vi as VisualInstance3D).layers = 2


## Base jumping (BaseJump): the flying pose without the jetpack's flames, shaped
## for a belly-to-earth freefall, a wingsuit (arms and legs spread for the
## membranes) or hanging under a canopy (hands up on the toggles). "" = normal.
func set_air_pose(p: String) -> void:
	air_pose = p


func update_movement(vel: Vector3, on_floor: bool, flying: bool) -> void:
	_vel = vel
	_on_floor = on_floor
	_flying = flying
	if not on_floor:
		_fall_speed = minf(_fall_speed, vel.y)


func _play(clip: String, speed: float = 1.0) -> void:
	if not anim.has_animation(clip):
		clip = "Idle"
	if clip != _clip:
		anim.play(clip, XFADE)
		_clip = clip
	anim.speed_scale = speed


func _crouching() -> bool:
	var p := get_parent()
	return p != null and "is_crouching" in p and bool(p.get("is_crouching"))


func _process(delta: float) -> void:
	if anim == null:
		return
	var speed := Vector2(_vel.x, _vel.z).length()
	if _react != "":
		extras.set_flames(false, Vector3.ZERO, Vector3.ZERO)
		_fly_blend = 0.0
	elif _seat_clip != "":
		_play(_seat_clip)
		extras.set_flames(false, Vector3.ZERO, Vector3.ZERO)
		_fly_blend = 0.0
		speed = 0.0
	elif _flying:
		# Flying: the Idle clip keeps the torso alive; the arms and legs are posed
		# over it (_fly_pose) and the whole body pitches into the direction of travel.
		_play("Idle")
		_fly_blend = minf(1.0, _fly_blend + delta * 3.0)
		_fly_speed = speed
		if air_pose == "":
			extras.set_flames(true, Vector3.ZERO, Vector3.ZERO, 0.6 + clampf(speed / 30.0, 0.0, 0.4))
		else:
			extras.set_flames(false, Vector3.ZERO, Vector3.ZERO)
	else:
		extras.set_flames(false, Vector3.ZERO, Vector3.ZERO)
		_fly_blend = maxf(0.0, _fly_blend - delta * 4.0)
		if hold_clip != "":
			_play(hold_clip, hold_speed)
		elif not _on_floor and (_air_t > AIR_GRACE or _vel.y > 1.0 or _clip == "Jump_Start" or _clip == "Jump"):
			if _air_t <= delta * 1.5 and _vel.y > 1.0:
				_play("Jump_Start")
			elif _clip != "Jump_Start" or not anim.is_playing() or anim.current_animation_position > 0.25:
				_play("Jump")
		elif _on_floor and not _was_on_floor and _fall_speed < -5.0:
			# Soft landing: the knees take it; a harder fall holds the crouch longer.
			_land_t = lerpf(0.3, 0.55, clampf((-_fall_speed - 5.0) / 15.0, 0.0, 1.0))
			_play("Jump_Land", lerpf(1.3, 1.0, clampf((-_fall_speed - 5.0) / 15.0, 0.0, 1.0)))
		elif _on_floor and _land_t > 0.0 and speed > 2.5 and anim.current_animation_position > 0.12:
			_land_t = 0.0  # running on: straight back into the stride
			_play("Jog_Fwd" if speed >= WALK_TOP else "Walk", clampf(speed / CLIP_SPEED["Jog_Fwd" if speed >= WALK_TOP else "Walk"], 0.7, 2.4))
		elif _land_t > 0.0:
			_land_t -= delta
		elif _crouching():
			_play("Crouch_Fwd" if speed > 0.4 else "Crouch_Idle", maxf(0.6, speed / CLIP_SPEED["Crouch_Fwd"]) if speed > 0.4 else 1.0)
		elif speed < 0.4:
			_play("Idle")
		elif speed < WALK_TOP:  # the walk (2.2 m/s) and DoorWalk (≤ 4 m/s); the run (6 m/s) plays the run clip
			_play("Walk", clampf(speed / CLIP_SPEED["Walk"], 0.7, 2.0))
		elif speed < 10.0:
			_play("Jog_Fwd", clampf(speed / CLIP_SPEED["Jog_Fwd"], 0.8, 2.2))
		else:
			_play("Sprint", clampf(speed / CLIP_SPEED["Sprint"], 0.9, 2.4))
	_air_t = 0.0 if _on_floor else _air_t + delta
	if _chip_mat:
		# Her closed ^ ^ at rest; open eyes on the move (and a moment after).
		var moving := speed > 0.6 or _flying or _react != "" or not _on_floor
		_still = 0.0 if moving else _still + delta
		var want := 1.0 if _still < 0.9 else 0.0
		if want != _eyes:
			_eyes = want
			_chip_mat.set_shader_parameter("eyes", want)
	if _on_floor:
		_fall_speed = 0.0
	_was_on_floor = _on_floor
	anim.advance(delta)
	if chip:
		_chip_upright()
	if _fly_blend > 0.0:
		_fly_pose(delta)
	else:
		body.transform = Transform3D.IDENTITY
	if drink > 0.0:
		_drink_pose(drink)
	_bear_layer(delta)
	# Lean into turns (yaw rate × speed), like a runner banking.
	var yaw := global_rotation.y
	var rate := wrapf(yaw - _last_yaw, -PI, PI) / maxf(delta, 0.0001)
	_last_yaw = yaw
	_bank = lerpf(_bank, clampf(-rate * speed * 0.02, -0.25, 0.25), clampf(6.0 * delta, 0.0, 1.0))
	if _fly_blend <= 0.0:
		body.rotation.z = _bank
	if overlay != Transform3D.IDENTITY:
		body.transform = overlay * body.transform


## A chip creature stands straighter than a person: the package is one rigid slab on spine_03, so a person's lean
## reads twice as far on it. The clip's bend of the three spine bones is damped toward their rest.
const CHIP_UPRIGHT := 0.6
var _spine_ids := PackedInt32Array()


func _chip_upright() -> void:
	if _spine_ids.is_empty() or (_spine_ids.size() > 0 and _spine_ids[0] >= skeleton.get_bone_count()):
		_spine_ids = PackedInt32Array([skeleton.find_bone("spine_01"), skeleton.find_bone("spine_02"), skeleton.find_bone("spine_03")])
	for b in _spine_ids:
		if b < 0:
			continue
		var rest := skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(b, skeleton.get_bone_pose_rotation(b).slerp(rest, CHIP_UPRIGHT))


## The flying pose, layered over the clip: arms down along the sides and swept
## back (palms trailing), legs together and straight with a soft knee, the
## head lifted to look ahead, and the body pitched forward with speed about
## the hips. Rotations are in skeleton space relative to the T-pose rest.
const FLY_PIVOT := Vector3(0.0, 1.0, 0.0)


func _fly_pose(delta: float) -> void:
	var w := _fly_blend
	var sp := clampf(_fly_speed / 30.0, 0.0, 1.0)
	var climb := clampf(_vel.y / 10.0, -1.0, 1.0)
	var pitch_deg := lerpf(10.0, 78.0, sp) - climb * 25.0
	var spread_deg := lerpf(14.0, 6.0, sp)
	var elbow_deg := 8.0
	var leg_deg := 3.0
	var knee_deg := 14.0
	match air_pose:
		"freefall":
			pitch_deg = 86.0
			spread_deg = 68.0
			elbow_deg = 38.0
			leg_deg = 9.0
			knee_deg = 48.0
		"wingsuit":
			pitch_deg = 80.0 - climb * 10.0
			spread_deg = 46.0
			leg_deg = 12.0
			knee_deg = 4.0
		"canopy":
			pitch_deg = 6.0
			spread_deg = 140.0
			elbow_deg = 30.0
			knee_deg = 10.0
	_fly_pitch = lerpf(_fly_pitch, deg_to_rad(pitch_deg), clampf(4.0 * delta, 0.0, 1.0))
	var t := Time.get_ticks_msec() / 1000.0
	var sweep := deg_to_rad(lerpf(8.0, 28.0, sp)) if air_pose == "" else deg_to_rad(6.0)
	for side in [1.0, -1.0]:
		var l := "_l" if side > 0.0 else "_r"
		var down := Basis(Vector3.BACK, -side * deg_to_rad(78.0))  # T-pose arm → hanging at the side
		var back := Basis(Vector3.RIGHT, sweep + 0.04 * sin(t * 2.0 + side))
		var out := Basis(Vector3.BACK, side * deg_to_rad(spread_deg))
		var arm := back * out * down
		_set_global("upperarm" + l, arm, w)
		_set_global("lowerarm" + l, Basis(Vector3.RIGHT, deg_to_rad(elbow_deg)) * arm, w, "upperarm" + l, arm)
		var leg := Basis(Vector3.BACK, side * deg_to_rad(leg_deg)) * Basis(Vector3.RIGHT, deg_to_rad(4.0 + 3.0 * sin(t * 2.2 + side)))
		_set_global("thigh" + l, leg, w)
		_set_global("calf" + l, Basis(Vector3.RIGHT, deg_to_rad(knee_deg)) * leg, w, "thigh" + l, leg)
	# Look ahead: the neck counters most of the pitch.
	_set_global("neck_01", Basis(Vector3.RIGHT, _fly_pitch * 0.75 * w), w)
	# Pitch the whole body about the hips, banking into turns.
	var rot := Basis(Vector3.RIGHT, _fly_pitch * w) * Basis(Vector3.BACK, _bank * 1.5 * w)
	body.transform = Transform3D(rot, FLY_PIVOT - rot * FLY_PIVOT + Vector3(0.0, 0.15 * w, 0.0))


## A drink: the right upper arm forward and down, the forearm folded up so the hand (and what
## it holds, `right_hand()`) reaches the mouth. Over the clip, by w.
func _drink_pose(w: float) -> void:
	var up := Basis(Quaternion(Vector3.LEFT, Vector3(-0.3, -0.38, 0.87).normalized()))
	var fore := Basis(Quaternion(Vector3.LEFT, Vector3(0.5, 0.85, 0.05).normalized()))
	_set_global("upperarm_r", up, w)
	_set_global("lowerarm_r", fore, w, "upperarm_r", up)


## A pat (BearWake.PAT_BEAR on the bear in front, PAT_HEART on its own sewn heart): three pats of the right paw.
func pat(kind: String) -> void:
	_pat_kind = kind
	_pat_s = 0.0


func _bear_layer(delta: float) -> void:
	var held := hold_clip == BearWake.PAT_BEAR or hold_clip == BearWake.PAT_HEART  # another's pat (their anim byte)
	if held and _pat_kind != hold_clip:
		pat(hold_clip)
	if _pat_kind != "":
		_pat_s += delta
		if _pat_s >= BearWake.PAT_S:
			if held:
				_pat_s = 0.0
			else:
				_pat_kind = ""
		if _pat_kind != "":
			_reach_paw(BearWake.pat_point(_pat_kind, _pat_s), BearWake.pat_weight(_pat_s))
	if paw_w > 0.0:
		_reach_paw(paw_target, paw_w)
	_tilt_now = lerpf(_tilt_now, head_tilt, clampf(5.0 * delta, 0.0, 1.0))
	if absf(_tilt_now) > 1e-4:
		var hb := skeleton.find_bone("Head")
		if hb >= 0:
			var axis := (skeleton.get_bone_global_pose(hb).basis.orthonormalized().inverse() * Vector3.BACK).normalized()
			skeleton.set_bone_pose_rotation(hb, skeleton.get_bone_pose_rotation(hb) * Quaternion(axis, -_tilt_now))


## The right arm reaching for `t` (from the shoulder where the clip holds it, skeleton axes) by w: two bones, the elbow down and out (BearWake.two_bone), the paw's
## centre where TeddyBear puts it (0.38 of the forearm, and its ball).
func _reach_paw(t: Vector3, w: float) -> void:
	var ua := skeleton.find_bone("upperarm_r")
	var la := skeleton.find_bone("lowerarm_r")
	var hd := skeleton.find_bone("hand_r")
	if ua < 0 or la < 0 or hd < 0 or w <= 0.0:
		return
	var r_ua := skeleton.get_bone_global_rest(ua).origin
	var r_la := skeleton.get_bone_global_rest(la).origin
	var r_hd := skeleton.get_bone_global_rest(hd).origin
	var l1 := r_ua.distance_to(r_la)
	var l2 := r_la.distance_to(r_la.lerp(r_hd, 0.38)) + 0.06
	var sh := skeleton.get_bone_global_pose(ua).origin
	var ik := BearWake.two_bone(sh, sh + t, l1, l2, Vector3(-0.35, -1.0, -0.25))
	var e: Vector3 = ik["elbow"]
	var up := Basis(Quaternion((r_la - r_ua).normalized(), (e - sh).normalized()))
	var fore := Basis(Quaternion((r_hd - r_la).normalized(), ((ik["end"] as Vector3) - e).normalized()))
	_set_global("upperarm_r", up, w)
	_set_global("lowerarm_r", fore, w, "upperarm_r", up)


## The right hand's hold point (made on first use): props go here, e.g. a glass at the bar.
func right_hand() -> Node3D:
	return _glove_right


## Poses `bone` so its skeleton-space orientation is `delta * rest` (blended
## by w with the clip). `parent_delta` gives the parent's posed orientation
## when we posed the parent too.
func _set_global(bone: String, delta_basis: Basis, w: float, parent: String = "", parent_delta: Basis = Basis()) -> void:
	var b := skeleton.find_bone(bone)
	if b < 0:
		return
	var p := skeleton.get_bone_parent(b)
	var want := delta_basis * skeleton.get_bone_global_rest(b).basis
	var parent_global: Basis
	if parent != "":
		parent_global = parent_delta * skeleton.get_bone_global_rest(skeleton.find_bone(parent)).basis
	else:
		parent_global = skeleton.get_bone_global_pose(p).basis if p >= 0 else Basis()
	var local := (parent_global.orthonormalized().inverse() * want.orthonormalized()).get_rotation_quaternion()
	var cur := skeleton.get_bone_pose_rotation(b)
	skeleton.set_bone_pose_rotation(b, cur.slerp(local, w))



func apply_appearance(appearance: Dictionary) -> void:
	var h: float = appearance.get("height", 1.8)
	scale = Vector3.ONE * clampf(h / 1.8, 0.9, 1.1)
	# Trim glows in the wearer's accent colour (from their Soul).
	var accent: Color = appearance.get("accent_color", Color(0.45, 0.85, 1.0))
	_trim_color = accent.lerp(Color(0.45, 0.85, 1.0), 0.3)
	if _trim_mat and not _grey:
		_trim_mat.albedo_color = _trim_color
		_trim_mat.emission = _trim_color
	if skeleton:
		_apply_colors()


## No bars anywhere: drawn without colour (the site's avatar rule).
func modulate_grey(grey: bool) -> void:
	if grey == _grey:
		return
	_grey = grey
	if _trim_mat:
		var c := Color(0.55, 0.56, 0.6) if grey else _trim_color
		_trim_mat.albedo_color = c
		_trim_mat.emission = c
		_trim_mat.emission_energy_multiplier = 0.4 if grey else 1.8
	if _head:
		if _head is MeshInstance3D:  # a baked creature head: swap the shared material
			(_head as MeshInstance3D).material_override = AvatarHeads.head_material(grey)
		for mi in _head.find_children("*", "MeshInstance3D", true, false):
			var hm := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if hm:
				if not hm.has_meta("orig"):
					hm.set_meta("orig", hm.albedo_color)
				var o: Color = hm.get_meta("orig")
				var lum := o.get_luminance()
				hm.albedo_color = Color(lum, lum, lum * 1.05, o.a) if grey else o
	if skeleton:
		_apply_colors()


func set_crow(on: bool) -> void:
	extras.set_crow(on)


## Where a crow perches (AvatarExtras), in world space: on the package's top edge, over the wearer's right arm. null:
## a person's right shoulder.
func perch_point():
	if not chip or skeleton == null:
		return null
	var b := skeleton.find_bone("spine_03")
	var c := ChipCreature.centre(skeleton)
	var local := skeleton.get_bone_global_rest(b).affine_inverse() * Vector3(-0.17, c.y + ChipCreature.SIDE * 0.5 + 0.06, c.z)
	return skeleton.global_transform * skeleton.get_bone_global_pose(b) * local


## Seated in a vehicle (GarageSite): hold `clip` ("" = back on foot).
func set_seated(clip: String) -> void:
	_seat_clip = clip
	_vel = Vector3.ZERO
	_on_floor = true
	_was_on_floor = true


## Plays `clip` over everything (a stumble, a fall: Stumble), forwards or from
## its end backwards at `speed`; "" hands back to the usual clips.
func react(clip: String, speed: float = 1.0, backwards: bool = false) -> void:
	if anim == null:
		return
	if clip == "" or not anim.has_animation(clip):
		_react = ""
		_clip = ""  # the usual clip is picked again next frame (a crossfade)
		return
	_react = clip
	_clip = clip
	if backwards:
		anim.play_backwards(clip, XFADE)
	else:
		anim.play(clip, XFADE * 0.5)
	anim.speed_scale = speed


func set_flying(_on: bool) -> void:
	pass  # flight is read from update_movement


## Kept for the territory scene; the suit has no power lines to light.
func set_territory_power(_p: float) -> void:
	pass


## A player with a LAU becomes her plush teddy bear grown from its curve once TardigradeBook has read it (until then, and
## with no LAU, the avatar stays as it is). `wallet` "" stops waiting.
func want_tardigrade(wallet: String) -> void:
	var w := wallet.strip_edges().to_lower()
	if w == lau_wallet and (not tardigrade.is_empty() or w == ""):
		return
	lau_wallet = w
	if w == "":
		set_tardigrade({})
		return
	var des := TardigradeBook.request(w, self)
	if not des.is_empty():
		set_tardigrade(des)


func set_tardigrade(des: Dictionary) -> void:
	if des.get("key", "") == tardigrade.get("key", "") and (des.is_empty() == tardigrade.is_empty()):
		return
	tardigrade = des
	if skeleton and chip:
		_redress()
		set_head(head_kind, _accessories)


## The bear (TeddyBear): one skinned mesh grown from the LAU's curve, one material with its print.
func _dress_tardigrade() -> void:
	_anchors = {}
	_outfit_mats.clear()
	_skin_mat = null
	_trim_mat = null
	_boot_mat = null
	outfit_mesh = MeshInstance3D.new()
	outfit_mesh.name = "LauBear"
	outfit_mesh.mesh = TeddyBear.mesh(skeleton, body_kind, tardigrade)
	skeleton.add_child(outfit_mesh)
	outfit_mesh.skeleton = NodePath("..")
	_chip_mat = TeddyBear.material(tardigrade)
	outfit_mesh.material_override = _chip_mat
	_eyes = -1.0
	if civilian:
		return
	# The jetpack's flames come out from its back.
	_back = _attach("spine_02", Vector3(0.0, 1.2, -0.25) - _rest_origin("spine_02"))
	var h: Node3D = _back.get_node("Holder")
	for f in [extras._flame_left, extras._flame_right]:
		if f:
			f.get_parent().remove_child(f)
			h.add_child(f)


## The form, on the fly (the local player's pick in LookPicker): her chip creature or a person in an outfit.
func set_form(as_chip: bool) -> void:
	if as_chip == chip:
		return
	chip = as_chip
	if skeleton:
		_build(body_kind)


## A local body choice ("male"/"female"), like the head picker.
func set_body(kind: String) -> void:
	if kind != body_kind and BODIES.has(kind):
		_build(kind)
