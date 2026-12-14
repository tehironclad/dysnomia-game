class_name BarColumns
extends Node3D
## The skyline (WP 5.2, grown up): one tower per player with bars here, on two
## staggered rings behind the Core. The skyline IS the board: a tower's height
## is that player's Hypobar at this QING (log scale, 3 m floors; YUE.Bar over
## known players, so a floor), its lit windows follow the territory's energy
## (Epibar total), the leader's tower carries a crown beacon, and a tower that
## grew since the last read flashes. Same for every viewer; only the small
## "YOU" tag is personal.

const MAX_COLUMNS := 24
const RINGS := [36.0, 43.0]
const ARC_FROM := 200.0  # 270° is straight behind the Room (-Z)
const ARC_TO := 340.0
const FLOOR_M := 3.0
const TOWER_SHADER := preload("res://assets/shaders/tower.gdshader")
## A tower's form, picked by its wallet (ours; detail only, the height is the number).
const FORMS := [{"chamfer": 0.07, "stepped": true}, {"chamfer": 0.2929, "stepped": true}, {"chamfer": 0.16, "stepped": false}]

var _cols := {}  # wallet → {root, body, mat, label, crown, beacon, last, flash}
var _tint := Color("#7fd3ff")
var _height_at: Callable  # (x, z) → ground height in this node's space
var energy := 0.0
var _declutter: LabelDeclutter  # the names don't pile up on screen at mid range
var _pulse_t := -1.0  ## a new block's band climbing every tower (ChainLife); <0 none
const PULSE_S := 1.4


func _init() -> void:
	_declutter = LabelDeclutter.new()
	_declutter.name = "LabelDeclutter"
	add_child(_declutter)


func setup(tint: Color, height_at: Callable = Callable()) -> void:
	_tint = tint
	_height_at = height_at


## Floors for a Hypobar (1 floor ≈ every 0.7 of an order of magnitude).
static func floors_for(hypobar: PackedInt64Array) -> int:
	return Development.floors_for(hypobar)


static func height_for(hypobar: PackedInt64Array) -> float:
	var f := floors_for(hypobar)
	return 0.15 if f == 0 else f * FLOOR_M


## Pure: tower `i`'s width (m) when `n` stand on the arc: as wide as its neighbours on its side leave room for (2026-12-06:
## fixed 3.6 m towers read as toys from the plaza), the leader widest. A full board of 24 keeps them apart.
static func width_for(i: int, n: int) -> float:
	var per_side := ceilf(maxf(1.0, n - 1) / 2.0)
	var r: float = RINGS[0] if i % 2 == 0 or n <= 3 else RINGS[1]
	var gap := deg_to_rad((ARC_TO - ARC_FROM) * 0.5 / per_side) * r
	return clampf(gap * 0.5, 2.6, 7.0 if i == 0 else 5.6)


## Pure: the podium's width under a tower `w` wide (width_for already leaves room for it beside its neighbours).
static func podium_for(w: float) -> float:
	return w + clampf(w * 0.3, 0.8, 1.6)


static func short(wallet: String) -> String:
	return "%s…%s" % [wallet.left(6), wallet.right(4)]


func set_energy(e: float) -> void:
	energy = e
	for w in _cols:
		(_cols[w]["mat"] as ShaderMaterial).set_shader_parameter("energy", e)


## Rebuilds from the board ([{wallet, yue, hypobar, epibar}] sorted desc).
func update_board(board: Array, block: int, me: String = "") -> void:
	var rows: Array = board.slice(0, MAX_COLUMNS)
	var keep := {}
	# Her moieties: each tower's side by its two bars here (territory state); name tags read Moiety.here.
	Moiety.here.clear()
	for r in board:
		Moiety.here[String(r["wallet"]).to_lower()] = Moiety.side(r["hypobar"], r["epibar"])
	Moiety.version += 1
	var n := rows.size()
	for i in n:
		var row: Dictionary = rows[i]
		var w: String = row["wallet"]
		keep[w] = true
		var c: Dictionary = _cols.get(w, {})
		if c.is_empty():
			c = _make(w)
			_cols[w] = c
		# The leader stands straight behind the Room; the rest alternate outwards,
		# every other one on the outer ring.
		var slot := 0.5 + (0.5 if i % 2 == 1 else -0.5) * ceilf(i / 2.0) / ceilf(maxf(1.0, n - 1) / 2.0)
		var a := deg_to_rad(lerpf(ARC_FROM, ARC_TO, slot))
		var r: float = RINGS[0] if i % 2 == 0 or n <= 3 else RINGS[1]
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		at.y = _height_at.call(at.x, at.z) - 0.5 if _height_at.is_valid() else 0.0
		c["root"].position = at
		c["root"].rotation.y = -a + PI * 0.5
		var hb: PackedInt64Array = row["hypobar"]
		var h := height_for(hb)
		var width := width_for(i, n)
		_shape(c, h, width)
		var solid: StaticBody3D = c["solid"]
		((solid.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(width, h, width)
		var band: MeshInstance3D = c["root"].get_node("Band")
		var side := Moiety.side(hb, row.get("epibar", PackedInt64Array()))
		band.material_override = _band_mat(side)
		solid.position.y = h * 0.5
		var grew: bool = not (c["last"] as PackedInt64Array).is_empty() and BigInt.cmp(hb, c["last"]) > 0
		c["last"] = hb
		if grew:
			c["flash"] = 1.0
		var lab: Label3D = c["label"]
		lab.text = tower_label(i, w, hb, me != "" and w == me, side) + (("\n" + _crown_line) if i == 0 and _crown_line != "" else "")
		c["label_base"] = tower_label(i, w, hb, me != "" and w == me, side)
		if i == 0:
			_leader = w
		c["dir_args"] = [i, side]
		_etch(c, w, hb)
		_dress_house(c, w.to_lower())
		lab.position.y = h + 2.4
		# rank = priority (the tallest names win the space); yours is always next after #1
		_declutter.track(lab, i if not (me != "" and w == me) else mini(i, 1))
		var crown: Node3D = c["crown"]
		crown.visible = i == 0
		crown.position.y = h + 0.6
		var beacon: Node3D = c["beacon"]
		beacon.visible = i == 0
		beacon.position.y = h + 0.6
	for w in _cols.keys():
		if not keep.has(w):
			(_cols[w]["root"] as Node).queue_free()
			_cols.erase(w)
	_apply_flames()


## Pure: a tower's name tag. The podium (#1–#3) and your own tower say their
## Hypobar and floors; the rest just their rank and name (the board, the
## Inspector and the tracker carry the numbers), so the skyline reads at a glance.
static func tower_label(i: int, w: String, hb: PackedInt64Array, mine: bool, side: String = "") -> String:
	var head := "#%d %s%s" % [i + 1, short(w), (" " + Moiety.glyph(side)) if side != "" else ""]
	if i >= 3 and not mine:
		return head
	var f := floors_for(hb)
	return "%s\n%s Hypobar · %d floor%s%s" % [head, TokenFormat.group(BigInt.to_decimal(hb)), f, "" if f == 1 else "s", "\nYOU" if mine else ""]


## Pure: the lobby's directory: "#2 · 0xabcd…1234 · ■ · 42 FLOORS · 3,401,220 HYPOBAR" (everything from the bars read).
static func directory_text(i: int, w: String, hb: PackedInt64Array, side: String = "", su_line: String = "") -> String:
	var f := floors_for(hb)
	return "#%d · %s%s · %d FLOOR%s · %s HYPOBAR%s" % [i + 1, short(w), (" · " + Moiety.glyph(side)) if side != "" else "", f,
		"" if f == 1 else "S", TokenFormat.group(BigInt.to_decimal(hb)), (" · " + su_line) if su_line != "" else ""]


# --- The crown's line (WP 21.6, Crowns) ---------------------------------------------------------------------------------

var _crown_line := ""  ## Crowns.tower_line for the leader's tower ("" none)
var _leader := ""


## The crowned tower's line: what the runner-up needs to pass the leader here (from this board and the town's Ω: territory
## state, the same for every viewer).
func set_crown_line(text: String) -> void:
	_crown_line = text
	var c: Dictionary = _cols.get(_leader, {})
	if not c.is_empty() and c.has("label_base"):
		(c["label"] as Label3D).text = String(c["label_base"]) + (("\n" + text) if text != "" else "")


# --- Towers you can read (WP 15.6, TowerEtch) ----------------------------------------------------------------------------

var _su_here := {}  ## wallet → TowerEtch.decide(): {block} | {since} | {} (unread or unknown: nothing etched about Su)
var _etch_block := -1  ## the head block the Su read was made at (-1 none)


## The latest Su here of every tower (TowerEtch.read). Re-etches the towers standing.
func set_su_here(by: Dictionary, head: int) -> void:
	_su_here = by
	_etch_block = head
	for w in _cols:
		var c: Dictionary = _cols[w]
		var hb: PackedInt64Array = c["last"]
		if not hb.is_empty():
			_etch(c, w, hb)


func _etch(c: Dictionary, w: String, hb: PackedInt64Array) -> void:
	var r: Dictionary = _su_here.get(w.to_lower(), {})
	var text := TowerEtch.text_of(floors_for(hb) if c.get("h", 0.0) >= 3.0 + FLOOR_M else 0, int(r.get("block", -1)))
	var mat: ShaderMaterial = c["mat"]
	mat.set_shader_parameter("etch", TowerEtch.codes_of(text))
	mat.set_shader_parameter("etch_n", text.length())
	var a: Array = c.get("dir_args", [0, ""])
	var line := TowerEtch.directory_line(r)
	var won: Array = _pennants.get(w.to_lower(), [])
	if not won.is_empty():
		line += "%s★ %d SEASON WIN%s" % [" · " if line != "" else "", won.size(), "" if won.size() == 1 else "S"]
	(c["directory"] as Label3D).text = directory_text(int(a[0]), w, hb, String(a[1]), line)
	_place_pennants(c, won)


var _pennants := {}  ## wallet → [{season, game}]: a past season's best round here (SeasonBoard.pennants)
const PENNANTS_SHOWN := 3


## A season's best round (WP 15.8): every past season's winner here flies a pennant per win on their tower's mast.
## From this QING's room lines (FairBoard, replayed), the same for every viewer.
func set_pennants(by: Dictionary) -> void:
	_pennants = by
	for w in _cols:
		var c: Dictionary = _cols[w]
		var hb: PackedInt64Array = c["last"]
		if not hb.is_empty():
			_etch(c, w, hb)


func _place_pennants(c: Dictionary, won: Array) -> void:
	var holder: Node3D = c.get("pennants")
	if won.is_empty():
		if holder:
			holder.visible = false
		return
	if holder == null:
		holder = Node3D.new()
		holder.name = "Pennants"
		(c["root"] as Node3D).add_child(holder)
		c["pennants"] = holder
		for k in PENNANTS_SHOWN:
			var f := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.55, 1.0, 0.03)
			f.mesh = pm
			f.rotation.z = -PI * 0.5  # the point flies out sideways
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#ffcf5a") if k == 0 else Color("#ffcf5a").lerp(_tint, 0.45)
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.35
			m.roughness = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			f.material_override = m
			holder.add_child(f)
	holder.visible = true
	var h: float = c.get("h", 0.0)
	var mast: Node3D = c["mast"]
	var top := mast.position.y + mast.scale.y * 0.5 if mast.visible else h + 1.2
	holder.position = Vector3(mast.position.x, 0.0, mast.position.z) if mast.visible else Vector3.ZERO
	for k in holder.get_child_count():
		var f := holder.get_child(k) as Node3D
		f.visible = k < won.size()
		f.position = Vector3(0.52, top - 0.32 - k * 0.62, 0.0)


# --- House halls (WP 37.1, HouseHalls) ---------------------------------------------------------------------------------

var _houses := {}  ## wallet → side key (Houses.PREFIX + key): members of standing houses with towers here
var _hall := {}  ## HouseHalls.hall_of for this town ({} none)
var _holo_t := 0.0
const HOLO_TURN_S := 16.0


## Each member of a standing house hangs its arms down the face of its tower toward the Core, under a ring in its colour; the
## hall's members also raise the arms over their roofs, turning. From the houses' room lines and the bars here: the same for
## every viewer. {} (unread): nothing hung.
func set_houses(by: Dictionary, hall: Dictionary) -> void:
	_houses = by
	_hall = hall
	for w in _cols:
		_dress_house(_cols[w], String(w).to_lower())


func _dress_house(c: Dictionary, w: String) -> void:
	var side := String(_houses.get(w, ""))
	var cur: Node3D = c.get("house")
	if cur != null and is_instance_valid(cur) and String(cur.get_meta("side", "")) != side:
		cur.queue_free()
		cur = null
		c.erase("house")
	if side == "" or float(c.get("h", 0.0)) < 3.0:
		if cur != null:
			cur.visible = false
		return
	if cur == null:
		cur = Node3D.new()
		cur.name = "House"
		cur.set_meta("side", side)
		(c["root"] as Node3D).add_child(cur)
		c["house"] = cur
		var col := SideWar.color_of(side)
		var banner := MeshInstance3D.new()
		banner.name = "Arms"
		banner.mesh = QuadMesh.new()
		var bm := StandardMaterial3D.new()
		bm.albedo_texture = CrestTextures.texture(side)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bm.alpha_scissor_threshold = 0.4
		bm.emission_enabled = true  # lit from within at night, as the windows are
		bm.emission_texture = bm.albedo_texture
		bm.emission = Color(1, 1, 1)
		bm.emission_energy_multiplier = 0.35
		bm.roughness = 0.8
		banner.material_override = bm
		banner.rotation.y = PI  # faces the Core (−Z), as the lobby does
		banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur.add_child(banner)
		var ring := MeshInstance3D.new()
		ring.name = "Ring"
		ring.mesh = TowerMesh.frame(0.05)
		ring.material_override = CoreDressing.glow(col, 2.2)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur.add_child(ring)
	cur.visible = true
	var h: float = c["h"]
	var tw: float = float(c.get("top_w", c.get("w", 4.0)))
	var bw := clampf(tw * 0.88, 2.0, 5.0)
	var bh := bw * Crest.H
	var banner: MeshInstance3D = cur.get_node("Arms")
	(banner.mesh as QuadMesh).size = Vector2(bw, bh)
	banner.position = Vector3(0.0, h - 0.5 - bh * 0.5, -tw * 0.5 - 0.06)
	var ring: MeshInstance3D = cur.get_node("Ring")
	ring.scale = Vector3(tw + 0.5, 0.09, tw + 0.5)
	ring.position.y = h - 0.25
	var in_hall := not _hall.is_empty() and (_hall.get("members", []) as Array).has(w)
	var holo: Node3D = cur.get_node_or_null("Holo")
	if in_hall and holo == null:
		holo = WorldLattice.crest_holo(side, 3.2)
		holo.name = "Holo"
		cur.add_child(holo)
	if holo != null:
		holo.visible = in_hall
		var mast: Node3D = c["mast"]
		holo.position = Vector3(0.0, (mast.position.y + mast.scale.y * 0.5 if mast.visible else h) + 2.6, 0.0)


func _turn_holos(delta: float) -> void:
	if _hall.is_empty():
		return
	_holo_t += delta
	for w in _hall.get("members", []):
		var c: Dictionary = _cols.get(w, {})
		var hn: Node3D = c.get("house") if not c.is_empty() else null
		if hn != null and is_instance_valid(hn):
			var holo := hn.get_node_or_null("Holo") as Node3D
			if holo != null:
				holo.rotation.y = TAU * fmod(_holo_t / HOLO_TURN_S, 1.0)


## The podium band in its moiety's colour (her platinum for ■ Raven, her ruby for ◆ Eagle; even: the territory's tint).
var _bands := {}


func _band_mat(side: String) -> Material:
	if not _bands.has(side):
		_bands[side] = CoreDressing.glow(Moiety.color(side, _tint) if side != "" else _tint, 1.6)
	return _bands[side]


## A player's tower here: {root, height, width} (its root stands on the ground,
## +Z pointing away from the Core), or {} when they have no bars here.
func tower_of(wallet: String) -> Dictionary:
	var c: Dictionary = _cols.get(wallet.to_lower(), _cols.get(wallet, {}))
	if c.is_empty() or not is_instance_valid(c["root"]):
		return {}
	return {"root": c["root"], "height": float(c.get("h", 0.0)), "width": float(c.get("w", 0.0))}


func _make(wallet: String) -> Dictionary:
	var root := Node3D.new()
	root.name = "Tower_" + wallet.substr(2, 8)
	add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = TOWER_SHADER
	mat.set_shader_parameter("tint", _tint)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("night", _night)
	mat.set_shader_parameter("seed", float(BigInt.mod_int(BigInt.from_hex(wallet), 997)))
	# The tower (2026-12-06): up to three chamfered sections stepping back (TowerMesh), a lit cornice at each step, a cap
	# with a mast and its red light, a lobby at the foot. Detail only: the height is the number.
	# Its form, from the wallet (the same for everyone): FORMS[0] the slim chamfered block stepping back, [1] a glass
	# octagon stepping back, [2] a straight shaft.
	var form := BigInt.mod_int(BigInt.from_hex(wallet), FORMS.size())
	var cham: float = FORMS[form]["chamfer"]
	mat.set_shader_parameter("glass_corners", cham > 0.15)
	mat.set_shader_parameter("chamfer_k", cham)
	var sections: Array = []
	for k in 3:
		var sec := MeshInstance3D.new()
		sec.name = "Section%d" % k
		sec.mesh = TowerMesh.prism(cham)
		sec.material_override = mat
		root.add_child(sec)
		sections.append(sec)
	var body: MeshInstance3D = sections[0]
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.205, 0.22)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var cornices: Array = []
	for k in 3:
		var cn := MeshInstance3D.new()
		cn.mesh = TowerMesh.prism(cham)
		cn.material_override = steel
		cn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a slab: the sections' own shadows carry it (perf)
		root.add_child(cn)
		var lip := MeshInstance3D.new()
		lip.mesh = TowerMesh.prism(cham)
		var lc := _tint.lerp(Color.WHITE, 0.2)
		lip.material_override = CoreDressing.glow(Color(lc.r * 0.3, lc.g * 0.3, lc.b * 0.3), 0.6)  # unshaded: the colour is the brightness
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lip)
		cornices.append([cn, lip])
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.04
	mm.bottom_radius = 0.09
	mm.height = 1.0
	mast.mesh = mm
	mast.material_override = steel
	mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mast)
	var aviation := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 0.12
	am.height = 0.24
	aviation.mesh = am
	aviation.material_override = CoreDressing.glow(Color(1.0, 0.12, 0.08), 4.0)
	aviation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(aviation)
	var solid := Solid.box(root, Vector3.ONE, Vector3.ZERO)  # resized with the tower
	# The foot: a lobby of the same moulded body as the shops, its glass front facing the Core, and the lit band.
	var podium := MeshInstance3D.new()
	podium.name = "Podium"
	root.add_child(podium)
	var lobby := MeshInstance3D.new()
	lobby.name = "Lobby"
	var lm := ShaderMaterial.new()
	lm.shader = StorefrontKit.WINDOW_SHADER
	lm.set_shader_parameter("kind", 4)  # a lobby: stone, two lifts, a desk
	lm.set_shader_parameter("warm", Color(1.0, 0.93, 0.84))  # a lobby's neutral white, not a bar's amber
	lm.set_shader_parameter("tint", _tint)
	lm.set_shader_parameter("seed", float(BigInt.mod_int(BigInt.from_hex(wallet), 89)))
	lm.set_shader_parameter("depth", 4.0)
	lobby.material_override = lm
	lobby.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lobby)
	var band := MeshInstance3D.new()
	band.name = "Band"
	band.mesh = TowerMesh.frame(0.035)  # a lit edge round the podium's roof, not a lit slab over it
	band.material_override = CoreDressing.glow(_tint, 1.6)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)
	var lab := Label3D.new()
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 44
	lab.pixel_size = 0.012
	lab.modulate = DeepFieldTheme.INK
	lab.outline_size = 8
	lab.outline_modulate = Color(0, 0, 0, 0.8)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(lab)
	var crown := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.4
	tor.outer_radius = 1.65
	crown.mesh = tor
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color("#ffd27a")
	cm.emission_enabled = true
	cm.emission = Color("#ffd27a")
	cm.emission_energy_multiplier = 2.5
	crown.material_override = cm
	crown.visible = false
	root.add_child(crown)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color("#ffd27a")
	beacon.light_energy = 2.0
	beacon.omni_range = 14.0
	beacon.visible = false
	root.add_child(beacon)
	# The directory over the lobby glass (IDEAS #16, "towers with floors you can read"): whose it is, its floors and its
	# Hypobar, set into the podium's fascia facing the plaza; read up close only.
	var dir := Label3D.new()
	dir.name = "Directory"
	dir.font = DeepFieldTheme.mono_font()
	dir.font_size = 24
	dir.pixel_size = 0.0055
	dir.modulate = _tint.lerp(Color.WHITE, 0.7)
	dir.outline_size = 0
	dir.double_sided = false
	dir.rotation.y = PI  # faces the Core (−Z), as the lobby does
	dir.visibility_range_end = 55.0
	dir.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(dir)
	return {"root": root, "body": body, "sections": sections, "cornices": cornices, "mast": mast, "aviation": aviation,
		"podium": podium, "lobby": lobby, "solid": solid, "mat": mat, "label": lab, "crown": crown, "beacon": beacon, "directory": dir,
		"last": PackedInt64Array(), "flash": 0.0, "h": 0.0, "w": 0.0, "shaped": Vector2(-1, -1), "form": form}


## Shape a tower for height `h`, width `w`: its sections (TowerMesh.sections), a cornice at each step and the cap, the
## mast and its light, the lobby at the foot. Rebuilt only when the size changes.
func _shape(c: Dictionary, h: float, w: float) -> void:
	c["h"] = h
	c["w"] = w
	var root: Node3D = c["root"]
	(c["mat"] as ShaderMaterial).set_shader_parameter("base_y", root.global_position.y if root.is_inside_tree() else root.position.y)
	(c["mat"] as ShaderMaterial).set_shader_parameter("tower_h", h)
	if c["shaped"] == Vector2(h, w):
		return
	c["shaped"] = Vector2(h, w)
	var secs := TowerMesh.sections(h, w, bool(FORMS[int(c.get("form", 0))]["stepped"]))
	var sections: Array = c["sections"]
	var cornices: Array = c["cornices"]
	for k in 3:
		var sec: MeshInstance3D = sections[k]
		var cn: MeshInstance3D = cornices[k][0]
		var lip: MeshInstance3D = cornices[k][1]
		sec.visible = k < secs.size()
		cn.visible = sec.visible
		lip.visible = sec.visible
		if not sec.visible:
			continue
		var s: Array = secs[k]
		var y0: float = s[0]
		var sh: float = s[1]
		var sw: float = s[2]
		sec.scale = Vector3(sw, sh, sw)
		sec.position = Vector3(0, y0 + sh * 0.5, 0)
		# A cornice where this section ends (the step back to the next, or the cap on top), its edge lit.
		cn.scale = Vector3(sw + 0.3, 0.32, sw + 0.3)
		cn.position = Vector3(0, y0 + sh + 0.16, 0)
		lip.scale = Vector3(sw + 0.34, 0.06, sw + 0.34)
		lip.position = Vector3(0, y0 + sh + 0.05, 0)
	var top_w: float = secs[secs.size() - 1][2]
	c["top_w"] = top_w
	var mast: MeshInstance3D = c["mast"]
	var mast_h := 1.5 + top_w * 0.6
	mast.scale = Vector3(1, mast_h, 1)
	mast.position = Vector3(top_w * 0.2, h + 0.32 + mast_h * 0.5, -top_w * 0.2)
	(c["aviation"] as Node3D).position = Vector3(top_w * 0.2, h + 0.32 + mast_h + 0.08, -top_w * 0.2)
	(c["mast"] as Node3D).visible = h >= 3.0
	(c["aviation"] as Node3D).visible = h >= 3.0
	var pw := podium_for(w)
	var ph := 3.0 if h >= 3.0 else 0.4
	var podium: MeshInstance3D = c["podium"]
	var pm := BoxMesh.new()
	pm.size = Vector3(pw, ph, pw)
	podium.mesh = pm
	podium.material_override = StorefrontKit.wall_material(pm.size, Color(0.07, 0.075, 0.095), _tint.lerp(Color.WHITE, 0.6), float(int(pw * 13.0)))
	podium.position = Vector3(0, ph * 0.5, 0)
	var lobby: MeshInstance3D = c["lobby"]
	lobby.visible = h >= 3.0
	var q := QuadMesh.new()
	q.size = Vector2(pw - 1.0, 2.5)
	lobby.mesh = q
	(lobby.material_override as ShaderMaterial).set_shader_parameter("pane", q.size)
	lobby.position = Vector3(0, 1.35, -pw * 0.5 - 0.012)
	lobby.rotation.y = PI  # faces the Core (−Z)
	var dir: Label3D = c["directory"]
	dir.visible = h >= 3.0
	dir.position = Vector3(0, 2.78, -pw * 0.5 - 0.03)
	dir.width = maxf(40.0, (pw - 0.6) / dir.pixel_size)
	var band: MeshInstance3D = c["root"].get_node("Band")
	band.scale = Vector3(pw + 0.04, 0.06, pw + 0.04)
	band.position.y = ph + 0.02


## Pure: a tower carries a flame from this many days running (PlayerRecord's streak).
const FLAME_FROM_DAYS := 3


static func flame_for(days: int) -> bool:
	return days >= FLAME_FROM_DAYS


## Your own streak (PlayerRecord.current, from YUE mint logs): a flame on your tower from 3 days.
## Only yours: others' streaks would need their logs read.
func set_streak(wallet: String, days: int) -> void:
	_streaks[wallet.to_lower()] = days
	_apply_flames()


var _streaks := {}


func _apply_flames() -> void:
	for w in _cols:
		var c: Dictionary = _cols[w]
		var on := flame_for(int(_streaks.get(w, 0)))
		if on and not c.has("flame"):
			var f := CPUParticles3D.new()
			f.amount = Shares.particles(28)
			f.lifetime = 0.9
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			f.emission_sphere_radius = 0.35
			f.direction = Vector3.UP
			f.spread = 12.0
			f.initial_velocity_min = 1.2
			f.initial_velocity_max = 2.2
			f.gravity = Vector3(0.0, 1.5, 0.0)
			f.scale_amount_min = 0.3
			f.scale_amount_max = 0.7
			var g := Gradient.new()
			g.set_color(0, Color("#ffe29a"))
			g.add_point(0.4, Color("#ff9a3c"))
			g.set_color(g.get_point_count() - 1, Color(0.6, 0.1, 0.05, 0.0))
			f.color_ramp = g
			var q := QuadMesh.new()
			q.size = Vector2(0.5, 0.5)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.vertex_color_use_as_albedo = true
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			q.material = m
			f.mesh = q
			(c["root"] as Node3D).add_child(f)
			c["flame"] = f
		if c.has("flame"):
			var fl: CPUParticles3D = c["flame"]
			fl.emitting = on
			fl.visible = on
			fl.position.y = float(c.get("h", 0.0)) + 0.4


## Night (DeepFieldSky.night_changed): more windows lit after dark, fewer by day.
func set_night(n: float) -> void:
	_night = n
	for w in _cols:
		(_cols[w]["mat"] as ShaderMaterial).set_shader_parameter("night", n)


var _night := 1.0


## A new block: one band of light climbs every tower (the chain's heartbeat, seen).
func pulse() -> void:
	_pulse_t = 0.0


var _blink_t := 0.0


func _process(delta: float) -> void:
	_turn_holos(delta)
	_blink_t += delta
	var pulsing := _pulse_t >= 0.0
	if pulsing:
		_pulse_t += delta
	for w in _cols:
		var c: Dictionary = _cols[w]
		if c["flash"] > 0.0:
			c["flash"] = maxf(0.0, c["flash"] - delta * 0.6)
			(c["mat"] as ShaderMaterial).set_shader_parameter("flash", c["flash"])
		if pulsing:
			var m := c["mat"] as ShaderMaterial
			if _pulse_t >= PULSE_S:
				m.set_shader_parameter("pulse", -1.0)
			else:
				m.set_shader_parameter("tower_h", float(c.get("h", 1.0)))
				m.set_shader_parameter("pulse", _pulse_t / PULSE_S)
		(c["crown"] as Node3D).rotation.y += delta * 0.8
		var av: Node3D = c["aviation"]
		av.visible = float(c.get("h", 0.0)) >= 3.0 and fmod(_blink_t + float(c.get("w", 0.0)) * 0.37, 1.6) < 0.35  # the red light's blink
	if pulsing and _pulse_t >= PULSE_S:
		_pulse_t = -1.0
