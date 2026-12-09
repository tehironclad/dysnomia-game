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
const RINGS := [36.0, 47.0]  ## the inner and outer rings (2026-12-09: 11 m apart, so the towers between them can be walked into)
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


## Pure: tower `i`'s place on the arc when `n` stand there: {a (radians), r (m)}. The leader stands straight behind the
## Room; the rest alternate outwards a slot at a time, odd slots on the outer ring (2026-12-09: the rings interleave, so
## neighbours on one ring are two slots apart and the ring between keeps the others apart: twice the room a tower had).
static func slot_of(i: int, n: int) -> Dictionary:
	var per_side := ceilf(maxf(1.0, n - 1) / 2.0)
	var j := int(ceilf(i / 2.0)) * (1 if i % 2 == 1 else -1)
	var a := deg_to_rad(lerpf(ARC_FROM, ARC_TO, 0.5 + 0.5 * float(j) / per_side))
	return {"a": a, "r": RINGS[0] if absi(j) % 2 == 0 or n <= 3 else RINGS[1]}


const WALK := 2.5  ## the least walk between two podiums (m)


## Pure: tower `i`'s width (m) when `n` stand on the arc: as wide as its neighbours leave room for (2026-12-06: fixed
## 3.6 m towers read as toys from the plaza; 2026-12-09: storeys you walk into need room), the leader widest. Its podium
## keeps WALK from the next tower on its own ring (two slots on) and, across the rings, from the one a slot away (the
## rings' 11 m apart do it, or the slot's width). A full board of 24 keeps every podium apart (tested).
static func width_for(i: int, n: int) -> float:
	var per_side := ceilf(maxf(1.0, n - 1) / 2.0)
	var slot := deg_to_rad((ARC_TO - ARC_FROM) * 0.5 / per_side) * float(RINGS[0])
	var pw := slot - WALK
	if n > 3:
		pw = minf(2.0 * slot - WALK, maxf(float(RINGS[1]) - float(RINGS[0]), slot) - WALK)
	return clampf(tower_of_podium(pw), 2.6, 8.5 if i == 0 else 7.0)


## Pure: the widest tower whose podium is `pw` (podium_for's inverse).
static func tower_of_podium(pw: float) -> float:
	if pw - 1.6 >= 1.6 / 0.3:
		return pw - 1.6
	if pw - 0.8 <= 0.8 / 0.3:
		return pw - 0.8
	return pw / 1.3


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
		# The leader stands straight behind the Room; the rest alternate outwards, odd slots on the outer ring
		var sl := slot_of(i, n)
		var a: float = sl["a"]
		var r: float = sl["r"]
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		at.y = _height_at.call(at.x, at.z) - 0.5 if _height_at.is_valid() else 0.0
		c["root"].position = at
		c["root"].rotation.y = -a + PI * 0.5
		var hb: PackedInt64Array = row["hypobar"]
		var h := height_for(hb)
		var width := width_for(i, n)
		if c.has("interior") and Vector2(h, width) != Vector2(c["h"], c["w"]):
			if _player_inside(c):
				c["reshape"] = Vector2(h, width)  # a new Su never moves the floors under someone inside: it reshapes when they leave
				h = c["h"]
				width = c["w"]
			else:
				_close(c)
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
		lab.text = tower_label(i, w, hb, me != "" and w == me, side)
		c["dir_args"] = [i, side]
		_etch(c, w, hb)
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
	var mast: MeshInstance3D = c["mast"]
	var mast_h := 1.5 + top_w * 0.6
	mast.scale = Vector3(1, mast_h, 1)
	mast.position = Vector3(top_w * 0.2, h + 0.32 + mast_h * 0.5, -top_w * 0.2)
	(c["aviation"] as Node3D).position = Vector3(top_w * 0.2, h + 0.32 + mast_h + 0.08, -top_w * 0.2)
	(c["mast"] as Node3D).visible = h >= 3.0
	(c["aviation"] as Node3D).visible = h >= 3.0
	var pw := podium_for(w)
	var ph := FloorPlan.podium_h(roundi(h / FLOOR_M)) if h >= 3.0 else 0.4  # a storey: the lobby you walk into (WP 19.2)
	var podium: MeshInstance3D = c["podium"]
	var pm := BoxMesh.new()
	pm.size = Vector3(pw, ph, pw)
	podium.mesh = pm
	podium.material_override = StorefrontKit.wall_material(pm.size, Color(0.07, 0.075, 0.095), _tint.lerp(Color.WHITE, 0.6), float(int(pw * 13.0)))
	podium.position = Vector3(0, ph * 0.5, 0)
	var lobby: MeshInstance3D = c["lobby"]
	lobby.visible = h >= 3.0
	var q := QuadMesh.new()
	q.size = Vector2(pw - 1.0, ph - 1.5)
	lobby.mesh = q
	(lobby.material_override as ShaderMaterial).set_shader_parameter("pane", q.size)
	lobby.position = Vector3(0, 0.55 + q.size.y * 0.5, -pw * 0.5 - 0.012)
	lobby.rotation.y = PI  # faces the Core (−Z)
	var dir: Label3D = c["directory"]
	dir.visible = h >= 3.0
	dir.position = Vector3(0, ph - 0.47, -pw * 0.5 - 0.03)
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
		if _cols[w].has("interior"):
			(_cols[w]["interior"] as TowerInterior).set_night(n)


var _night := 1.0


## A new block: one band of light climbs every tower (the chain's heartbeat, seen).
func pulse() -> void:
	_pulse_t = 0.0


var _blink_t := 0.0


func _process(delta: float) -> void:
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
	_open_t += delta
	if _open_t > 0.25:
		_open_t = 0.0
		_check_open()


# --- Towers you walk into (WP 19.2, LEARNINGS §117) ---------------------------------------------------------------------
# One tower at a time is opened: its skin stops drawing the lobby and the sections' caps (tower.gdshader open_below /
# open_caps), its one box collider goes, the setback cornices become rings, and a TowerInterior is built under its root
# (lobby, storeys, lift or stair, furnished). Walking away closes it again; the skyline is the board, unchanged.

const OPEN_R := 9.0     ## metres from the podium's edge at which its tower opens…
const CLOSE_R := 15.0   ## …and closes again (unless someone is inside)

var _hud: Node
var _player: Node3D
var _open_w := ""
var _open_t := 0.0
var pinned := false  ## views: the open tower stays open wherever the player is


## Who walks in (the territory's HUD and player): until bound, no tower opens.
func bind(hud: Node, player: Node3D) -> void:
	_hud = hud
	_player = player


func _check_open() -> void:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		return
	var pp := _player.global_position
	if _open_w != "":
		var c: Dictionary = _cols.get(_open_w, {})
		if c.is_empty() or not is_instance_valid(c.get("interior")):
			_open_w = ""
		else:
			var root: Node3D = c["root"]
			var d := Vector2(pp.x - root.global_position.x, pp.z - root.global_position.z).length() - podium_for(float(c["w"])) * 0.5
			if d > CLOSE_R and not _player_inside(c) and not pinned:
				_close(c)
			else:
				return
	var best := ""
	var best_d := OPEN_R
	for w in _cols:
		var c: Dictionary = _cols[w]
		if float(c.get("h", 0.0)) < FLOOR_M:
			continue
		var root: Node3D = c["root"]
		var d := Vector2(pp.x - root.global_position.x, pp.z - root.global_position.z).length() - podium_for(float(c["w"])) * 0.5
		if d < best_d:
			best_d = d
			best = w
	if best != "":
		open_tower(best)


func _player_inside(c: Dictionary) -> bool:
	var it = c.get("interior")
	return it != null and is_instance_valid(it) and _player != null and (it as TowerInterior).holds(_player.global_position)


## Opens a tower (by wallet, as the board has it): its interior built, its skin opened. Tools call it for views.
func open_tower(wallet: String) -> TowerInterior:
	var c: Dictionary = _cols.get(wallet, {})
	if c.is_empty():
		return null
	if c.has("interior") and is_instance_valid(c["interior"]):
		return c["interior"]
	if _open_w != "" and _open_w != wallet and _cols.has(_open_w):
		_close(_cols[_open_w])
	var floors := roundi(float(c["h"]) / FLOOR_M)
	if floors < 1:
		return null
	var form: Dictionary = FORMS[int(c.get("form", 0))]
	var w := float(c["w"])
	var pw := podium_for(w)
	var p := FloorPlan.plan(floors, w, pw, bool(form["stepped"]), float(form["chamfer"]))
	var mat: ShaderMaterial = c["mat"]
	mat.set_shader_parameter("open_below", float(p["podium_h"]))
	mat.set_shader_parameter("open_caps", true)
	(c["podium"] as Node3D).visible = false
	(c["lobby"] as Node3D).visible = false
	var solid: StaticBody3D = c["solid"]
	(solid.get_child(0) as CollisionShape3D).disabled = true
	# The setbacks' cornices become rings round the storeys going on up; a stair tower's roof is its lookout deck
	var secs: Array = p["sections"]
	var cornices: Array = c["cornices"]
	var cham: float = form["chamfer"]
	for k in secs.size():
		var sw := float(secs[k][2])
		var cn: MeshInstance3D = cornices[k][0]
		var lip: MeshInstance3D = cornices[k][1]
		lip.mesh = TowerMesh.ring(cham, sw / (sw + 0.34))
		if k < secs.size() - 1:
			cn.mesh = TowerMesh.ring(cham, (float(secs[k + 1][2]) - 2.0 * FloorPlan.SHELL) / (sw + 0.3))
		elif String(p["core"]) == "stair":
			cn.visible = false
	if String(p["core"]) == "stair":
		_mast_to_deck(c, p)
	var it := TowerInterior.new().setup(p, wallet, _tint, (c["directory"] as Label3D).text, _hud, _player)
	it.night = _night
	(c["root"] as Node3D).add_child(it)
	c["interior"] = it
	_open_w = wallet
	return it


## A stair tower's mast stands in the lookout's corner, clear of the hole the stair comes up through.
func _mast_to_deck(c: Dictionary, p: Dictionary) -> void:
	var S: Dictionary = p["stair"]
	var a := float(S["a_end"]) + PI * 0.25
	var dir := Vector2(cos(a), -sin(a))
	# the octagon's corner nearest that bearing
	var best := Vector2(1, 1)
	for cn in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		if cn.normalized().dot(dir) > best.normalized().dot(dir):
			best = cn
	var r := float(S["r_out"]) + 0.3
	var at := best.normalized() * r
	var mast: MeshInstance3D = c["mast"]
	mast.position = Vector3(at.x, mast.position.y, at.y)
	var av: Node3D = c["aviation"]
	av.position = Vector3(at.x, av.position.y, at.y)


func _close(c: Dictionary) -> void:
	var it = c.get("interior")
	if it != null and is_instance_valid(it):
		(it as Node).queue_free()
	c.erase("interior")
	var mat: ShaderMaterial = c["mat"]
	mat.set_shader_parameter("open_below", -1.0)
	mat.set_shader_parameter("open_caps", false)
	(c["podium"] as Node3D).visible = true
	(c["solid"].get_child(0) as CollisionShape3D).disabled = false
	var form: Dictionary = FORMS[int(c.get("form", 0))]
	for pair in c["cornices"]:
		(pair[0] as MeshInstance3D).mesh = TowerMesh.prism(float(form["chamfer"]))
		(pair[1] as MeshInstance3D).mesh = TowerMesh.prism(float(form["chamfer"]))
	c["shaped"] = Vector2(-1, -1)
	var hw: Vector2 = c.get("reshape", Vector2(float(c["h"]), float(c["w"])))  # a Su held while someone was inside
	c.erase("reshape")
	_shape(c, hw.x, hw.y)  # the lobby glass, the cornices' visibility and the mast, as they were
	(((c["solid"] as StaticBody3D).get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(hw.y, hw.x, hw.y)
	(c["solid"] as Node3D).position.y = hw.x * 0.5
	if _open_w != "" and _cols.has(_open_w) and is_same(_cols[_open_w], c):
		_open_w = ""
