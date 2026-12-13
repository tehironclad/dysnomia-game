class_name WorldLattice
extends Node3D
## WORLD around a territory (WP 6.2). Map adjacency means nothing on-chain and
## a range of ±Yeo raw units is microscopic at degree scale, so WORLD is drawn
## as a local lattice around the territory's own centre cell (its Compliment
## words), log-scaled, as the site's world.html does.
##
## - The lattice and the centre cell are territory state: faint while WORLD is
##   latent, lit when World watch verifies a wired WORLD on-chain.
## - The plinth behind the Room opens the range preview.
## - The range square is the viewer's own (±Yeo from their Beat here), so it
##   is an overlay shown only when they ask for it, like the HUD.
## - The board in the world (WP 14.6, LEARNINGS §81): once World watch verifies a wired WORLD, the 9 × 9 cells round the
##   centre are read (WorldCells, territory state only: no YUE, so no viewer's credit) and every cell WORLD holds a value
##   for stands a pillar: a lit hairline rod, its height log-scaled from the banked Hypobar (Bun), a gold ring at its foot
##   where a take is confirmed by its receipt. A cell read as 0 or not read stands nothing. GWAT keeps stand as bone
##   pillars round the lattice, only for registry QINGs that read GWAT() = true and carry this QING's keep name and
##   symbol (her listing: "<user>'s <asset> GWAT", 骨<SYMBOL>; OPEN until a keep exists). Walk-through: light, not walls.
##   Before launch nothing is read, so nothing stands. Read again every REFRESH_S while live.

const CELL := 3.0
const EXTENT := 21.0
const PLINTH_AT := Vector3(0.0, 0.0, -11.5)
const PLINTH_H := 2.4
const PILLAR_MAX := 14.0
const KEEP_R := EXTENT + 3.5
const KEEPS_MAX := 8
const REFRESH_S := 120.0
const GOLD := Color("#ffd27a")
const BONE := Color("#e8dcc0")

var territory: Dictionary = {}  ## the territory record (address, lat_word, lon_word): set by territory_v2
var cells: WorldCells = null    ## the last board read (null = not read)
var preview := false            ## a screenshot's PREVIEW board (never read, never shown as a fact)
var _pillars: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _keeps: Node3D
var _timer: Timer
var _reading := false

var lattice_mat: StandardMaterial3D
var centre_mat: StandardMaterial3D
var plinth_label: Label3D
var _range: MeshInstance3D
var _range_label: Label3D


func build(tint: Color) -> void:
	lattice_mat = _line_mat(tint, 0.10)
	centre_mat = _line_mat(Color("#ffd27a"), 0.55)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, lattice_mat)
	var n := int(EXTENT / CELL)
	for i in range(-n, n + 1):
		var v := i * CELL + CELL * 0.5
		if absf(v) > EXTENT:
			continue
		for e in [[Vector3(v, 0.04, -EXTENT), Vector3(v, 0.04, EXTENT)], [Vector3(-EXTENT, 0.04, v), Vector3(EXTENT, 0.04, v)]]:
			im.surface_add_vertex(e[0])
			im.surface_add_vertex(e[1])
	im.surface_end()
	var grid := MeshInstance3D.new()
	grid.name = "Lattice"
	grid.mesh = im
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grid)
	add_child(_square("CentreCell", CELL * 0.5, centre_mat, 0.06))
	# The plinth.
	var root := Node3D.new()
	root.name = "Plinth"
	root.position = PLINTH_AT
	add_child(root)
	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.2, 2.4, 1.2)
	body.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.02, 0.022, 0.03)
	bm.metallic = 0.7
	bm.roughness = 0.2
	bm.emission_enabled = true
	bm.emission = Color("#ffd27a") * 0.15
	body.material_override = bm
	body.position.y = 1.2
	root.add_child(body)
	Solid.box(root, Vector3(1.0, 2.4, 1.0), Vector3(0.0, 1.2, 0.0))
	CoreDressing.base_under(root, 1.2, 1.2, Color("#ffd27a"))
	plinth_label = Label3D.new()
	plinth_label.font = DeepFieldTheme.mono_font()
	plinth_label.font_size = 40
	plinth_label.pixel_size = 0.01
	plinth_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	plinth_label.modulate = Color("#ffd27a")
	plinth_label.position.y = 3.2
	plinth_label.text = "WORLD\nchecking…"
	root.add_child(plinth_label)
	_range = _square("MyRange", 4.0, _line_mat(DeepFieldTheme.ICE, 0.9), 0.1)
	_range.visible = false
	add_child(_range)
	_range_label = Label3D.new()
	_range_label.font = DeepFieldTheme.mono_font()
	_range_label.font_size = 32
	_range_label.pixel_size = 0.01
	_range_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_range_label.modulate = DeepFieldTheme.ICE
	_range_label.visible = false
	add_child(_range_label)
	_pillars = _multi("CellPillars", _rod_mesh(), _glow_mat(GOLD, 2.2))
	_rings = _multi("CellTakes", _ring_mesh(), _glow_mat(GOLD, 3.0))
	_keeps = Node3D.new()
	_keeps.name = "GwatKeeps"
	add_child(_keeps)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_S
	_timer.timeout.connect(refresh)
	add_child(_timer)
	set_status(World.status, World.headline())
	World.changed.connect(func(): set_status(World.status, World.headline()))


static func _line_mat(c: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c, alpha)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.6
	return m


static func _square(nm: String, half: float, mat: Material, y: float) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	for p in [Vector3(-half, y, -half), Vector3(half, y, -half), Vector3(half, y, half), Vector3(-half, y, half), Vector3(-half, y, -half)]:
		im.surface_add_vertex(p)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Lit only when WORLD is verified live; otherwise faint.
func set_status(status: String, headline: String) -> void:
	var live := status == "live"
	lattice_mat.albedo_color.a = 0.35 if live else 0.10
	lattice_mat.emission_energy_multiplier = 2.0 if live else 0.6
	if preview:
		return
	plinth_label.text = "WORLD\n%s" % ({"latent": "not deployed", "stirring": "deployer moved", "unverified": "unverified code",
		"live": "LIVE", "unknown": "—"}.get(status, status))
	if live and _timer != null and _timer.is_stopped() and is_inside_tree():
		_timer.start()
		refresh()
	elif not live and _timer != null:
		_timer.stop()
		show_board(null, [])


## Pure: the half-size of the range square for a Yeo (raw units), log-scaled
## onto the lattice: Yeo 0 = the centre cell only.
static func range_half(yeo: PackedInt64Array) -> float:
	if BigInt.is_zero(yeo):
		return CELL * 0.5
	return clampf(CELL * 0.5 + 0.8 * BigInt.log10(yeo), CELL * 0.5, EXTENT)


func show_range(yeo: PackedInt64Array, on: bool) -> void:
	_range.visible = on
	_range_label.visible = on
	if not on:
		return
	var h := range_half(yeo)
	_range.scale = Vector3(h / 4.0, 1.0, h / 4.0)
	_range_label.position = Vector3(h, 1.2, h)
	_range_label.text = "your range here: ±%s raw units\n(log scale; 0 = centre cell only)" % TokenFormat.group(BigInt.to_decimal(yeo))


func range_visible() -> bool:
	return _range.visible


# --- The board in the world (WP 14.6) ----------------------------------------------------------------------------------

## Pure: a board cell's place on the lattice (di along word0 → east, dj → north = −Z, as the war table draws it).
static func cell_pos(di: int, dj: int) -> Vector3:
	return Vector3(di * CELL, 0.0, -dj * CELL)


## Pure: a pillar's height for a cell's value (log-scaled; 0 = none).
static func pillar_height(bun: PackedInt64Array) -> float:
	if BigInt.is_zero(bun):
		return 0.0
	return clampf(0.6 + 0.9 * BigInt.log10(bun), 0.6, PILLAR_MAX)


## Pure: the pillars to stand from a board read: only cells read with a value > 0. cells: "di,dj" → Bun; captures:
## "di,dj" → a receipt-verified take. → [{di, dj, h, taken, base}] (base: the plinth's top where it stands on the cell).
static func pillars(cell_values: Dictionary, captures: Dictionary) -> Array:
	var out: Array = []
	var h := WorldRules.BOARD_HALF
	for di in range(-h, h + 1):
		for dj in range(-h, h + 1):
			var k := WorldCells.key(di, dj)
			if not cell_values.has(k):
				continue
			var ht := pillar_height(BigInt.coerce(cell_values[k]))
			if ht <= 0.0:
				continue
			var p := cell_pos(di, dj)
			var on_plinth := Vector2(p.x, p.z).distance_to(Vector2(PLINTH_AT.x, PLINTH_AT.z)) < 1.0
			out.append({"di": di, "dj": dj, "h": ht, "taken": captures.has(k), "base": PLINTH_H if on_plinth else 0.0})
	return out


## Pure: the GWAT keeps of this QING among registry records: GWAT() read true, and the name and symbol her listing
## gives a keep of this QING's asset ("<user>'s <asset> GWAT", 骨<SYMBOL>). OPEN until a keep exists to confirm it.
static func keeps(records: Array, asset_name: String, asset_symbol: String) -> Array:
	var out: Array = []
	if asset_name == "" or asset_symbol == "":
		return out
	var tail := "'s %s GWAT" % asset_name
	for r in records:
		if not bool(r.get("gwat", false)):
			continue
		var nm := String(r.get("name", ""))
		if nm.ends_with(tail) and String(r.get("symbol", "")) == "骨" + asset_symbol:
			out.append({"address": String(r.get("address", "")).to_lower(), "name": nm})
		if out.size() >= KEEPS_MAX:
			break
	return out


## Reads the board (territory state only) and the keeps, then shows them. Only while World watch reads WORLD live.
func refresh() -> void:
	if preview or _reading or not World.is_live() or territory.is_empty():
		return
	_reading = true
	var vitus := String(World.found.get("WORLD", {}).get("points", {}).get("vitus", ""))
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var q := String(territory.get("address", "")).to_lower()
	var c: WorldCells = await WorldCells.read(World.address_of("WORLD"), vitus, q, lat_w, lon_w, "")
	var found: Array = []
	var a := String(territory.get("asset", ""))
	if a != "":
		var res: Array = await Chain.multicall.run([Multicall.make_call(a, "name()"), Multicall.make_call(a, "symbol()")], "", "latest")
		var nm = Multicall.value(res[0], ["string"]) if res.size() > 0 else null
		var sy = Multicall.value(res[1], ["string"]) if res.size() > 1 else null
		if nm != null and sy != null:
			# WP 28.4: eGWAT's keeps never reach MAP's registry; KeepRead finds them in eGWAT's own NewQing logs
			var kr: Dictionary = await KeepRead.read()
			var spawned: Array = KeepBook.records(KeepBook.of_parent(kr.get("keeps", []), q)) if bool(kr.get("ok", false)) else []
			found = keeps(Registry.all() + spawned, String(nm[0]), String(sy[0]))
	_reading = false
	if not is_instance_valid(self):
		return
	if c.ok:
		show_board(c, found)
		plinth_label.text = "WORLD\nLIVE · %d cells held\nread at block %s" % [pillars(c.cells, c.captures).size(), TokenFormat.group(str(c.block))]
		if not c.hill.is_empty():  # WP 6.3: the last take on the most cells (WorldClaims, the chain's own index)
			plinth_label.text += "\nhill: %s · %d" % [NetProto.short_wallet(String(c.hill[0]["wallet"])), int(c.hill[0]["cells"])]


## Stands the pillars of a board (null = none) and the keeps.
func show_board(c: WorldCells, keep_list: Array) -> void:
	cells = c
	var ps: Array = pillars(c.cells, c.captures) if c != null else []
	var mm := _pillars.multimesh
	mm.instance_count = ps.size()
	var taken := ps.filter(func(p): return p["taken"])
	var rm := _rings.multimesh
	rm.instance_count = taken.size()
	for i in ps.size():
		var p: Dictionary = ps[i]
		var at := cell_pos(p["di"], p["dj"]) + Vector3(0, float(p["base"]), 0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, p["h"], 1)), at + Vector3(0, p["h"] * 0.5, 0)))
	for i in taken.size():
		var p: Dictionary = taken[i]
		rm.set_instance_transform(i, Transform3D(Basis(), cell_pos(p["di"], p["dj"]) + Vector3(0, float(p["base"]) + 0.05, 0)))
	for k in _keeps.get_children():
		k.queue_free()
	for i in keep_list.size():
		_keeps.add_child(_keep(keep_list[i], i, keep_list.size()))


## A PREVIEW board for screenshots (--world-board): drawn as a read board would be, labelled PREVIEW on the plinth.
func show_preview(c: WorldCells, keep_list: Array = []) -> void:
	preview = true
	show_board(c, keep_list)
	plinth_label.text = "WORLD\nPREVIEW\nnot read: no WORLD yet"


func _keep(k: Dictionary, i: int, n: int) -> Node3D:
	var a := PI * 0.25 + TAU * float(i) / float(maxi(n, 1))  # the first south-east, the way in from the arrival road
	var root := Node3D.new()
	root.name = "Keep%d" % i
	root.position = Vector3(cos(a) * KEEP_R, 0, sin(a) * KEEP_R)
	for j in 3:  # her bone pillars round a GWAT core
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.16
		cm.height = 2.2 + 0.5 * j
		b.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.albedo_color = BONE
		bm.roughness = 0.8
		bm.emission_enabled = true
		bm.emission = BONE * 0.12
		b.material_override = bm
		var aj := TAU * j / 3.0
		b.position = Vector3(cos(aj) * 0.55, cm.height * 0.5, sin(aj) * 0.55)
		root.add_child(b)
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 32
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.modulate = BONE
	l.position.y = 3.6
	l.text = "%s\n骨 keep · GWAT() true" % String(k["name"])
	root.add_child(l)
	return root


func _multi(nm: String, mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _rod_mesh() -> Mesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 1.0, 0.12)  # a hairline of light, scaled to its height
	return b


static func _ring_mesh() -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.62
	t.rings = 24
	t.ring_segments = 6
	return t


static func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m
