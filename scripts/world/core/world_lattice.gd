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
## - The board in the world (WP 14.6, LEARNINGS §81): once World watch verifies a wired WORLD, the 17 × 17 cells round the
##   centre are read (WorldCells, territory state only: no YUE, so no viewer's credit) and every cell WORLD holds a value
##   for stands a pillar: a lit hairline rod, its height log-scaled from the banked Hypobar (Bun), a gold ring at its foot
##   where a take is confirmed by its receipt. A cell read as 0 or not read stands nothing. GWAT keeps stand as bone
##   pillars round the lattice, only for registry QINGs that read GWAT() = true and carry this QING's keep name and
##   symbol (her listing: "<user>'s <asset> GWAT", 骨<SYMBOL>; OPEN until a keep exists). Walk-through: light, not walls.
##   Before launch nothing is read, so nothing stands. Read again every REFRESH_S while live.
## - Land changing hands (WP 29.2, LEARNINGS §175): `flare` marks a proven take at its cell (a hairline beam into the sky,
##   a ring running out over the lattice, the cell's square lit, the words rising), only for takes the chain's own index
##   proved (Alerts.land_events). `cell_near` finds the pillar you stand on (WP 29.3): Use there opens the war table on it.

const CELL := 3.0
const EXTENT := 25.5  ## ±8 cells of 3 m and half a cell (WP 30.5: the 17 × 17 board)
const PLINTH_AT := Vector3(0.0, 0.0, -11.5)
const PLINTH_H := 2.4
const PILLAR_MAX := 7.0  ## WP 31.1: halved: the tiles say who holds a cell, the pillar only how much it banks
const KEEP_R := EXTENT + 3.5
const KEEPS_MAX := 8
const REFRESH_S := 120.0
const GOLD := Color("#ffd27a")
const BONE := Color("#e8dcc0")
const FLARE_S := 9.0
const STAND_R := 1.25  ## how near a pillar's foot counts as standing on its cell (WP 29.3)
const LOST := Color("#ff7a6b")
const SEAT_Y := 14.2  ## the seat's crown floats over the Heart (WP 29.4)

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
var land_tiles: LandTiles  ## WP 31.1: the board as tiles on the plaza
var painted: Array = []    ## WP 31.2: the cells you have painted (LandPaint), drawn only for you
var hover = null           ## WP 31.2: the cell under your feet (Vector2i) or null
var _seat: Node3D          ## WP 29.4: the crown over the Heart (the centre cell, the town's seat)
var _seat_label: Label3D
var _seat_mat: StandardMaterial3D
var sides: Dictionary = {}       ## WP 32.1: holder wallet → "raven" | "eagle" (SideRead; their bars: territory state)
var town_war: Dictionary = {}    ## WP 32.1: this town's row of SideWar.tally ({} none or unread)
var war: Dictionary = {}         ## WP 32.1: the whole moon's SideWar.tally ({} unread)
var _standards: Node3D           ## WP 32.1: the town's side, on banners at the board's four corners
var _pillar_rows: Array = []     ## WP 32.1: the pillars as last stood (`pillars`), for their side colours
var _war_beam: MeshInstance3D    ## WP 35.1: the town's side to the sky: a column of light in its colour over the Heart
var _holo: Node3D                ## WP 35.1: the town side's coat of arms, turning over the seat
var _orders_node: Node3D         ## WP 38: this town's open calls (beams) and bounties (coins) at their cells
var orders_preview := false      ## a screenshot's PREVIEW orders: the reads leave them standing

## WP 35.1: the sides were read (SideRead's result): the town's border raises its neighbours' beams from it.
signal war_read(r: Dictionary)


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
	# WP 32.1: each pillar wears its holder's side (an instance colour: ruby ◆ Eagle, platinum ■ Raven), gold when no side
	# is read; unshaded, so the colour IS its brightness and the glow comes from the screen's bloom
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar_mat.vertex_color_use_as_albedo = true
	pillar_mat.albedo_color = Color.WHITE
	# WP 31.2: players now walk among the pillars (painting the tiles): a pillar near the camera fades out instead of
	# filling the view with glare
	pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pillar_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	pillar_mat.distance_fade_min_distance = 2.0
	pillar_mat.distance_fade_max_distance = 9.0
	_pillars = _multi("CellPillars", _rod_mesh(), pillar_mat)
	_pillars.multimesh.use_colors = true
	_rings = _multi("CellTakes", _ring_mesh(), _glow_mat(GOLD, 3.0))
	_keeps = Node3D.new()
	_keeps.name = "GwatKeeps"
	add_child(_keeps)
	_build_seat()
	_build_standards()
	land_tiles = LandTiles.new()
	land_tiles.name = "LandTiles"
	add_child(land_tiles)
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
		read_sides()
		read_orders()


## WP 32.1: the holders' sides (SideRead), then the tiles, the seat and the standards in their colours. A failed read leaves
## the last sides drawn (each with its block); none read = holders' own hues and no standards.
func read_sides() -> void:
	var r: Dictionary = await SideRead.read()
	if not is_instance_valid(self) or preview or not bool(r.get("ok", false)):
		return
	show_sides(r)


## Shows a SideRead result (or a PREVIEW one): sides of holders, this town's row and the whole war.
func show_sides(r: Dictionary) -> void:
	sides = {}
	for w in r.get("sides", {}):
		var sd = r["sides"][w]
		if sd is Dictionary and String(sd.get("side", "")) != "":
			sides[String(w)] = String(sd["side"])
	war = r.get("tally", {})
	town_war = war.get("towns", {}).get(String(territory.get("address", "")).to_lower(), {})
	redraw_tiles()
	show_seat(cells)
	_show_standards()
	_colour_pillars()
	_show_town_beam()
	war_read.emit(r)


## WP 38: this town's open orders (WarOrdersRead): a called cell raises a thin beam in the caller's side colour, a bounty a
## turning gold coin, each with its words. A failed read leaves the last ones drawn.
func read_orders() -> void:
	var r: Dictionary = await WarOrdersRead.read()
	if not is_instance_valid(self) or preview or orders_preview or not bool(r.get("ok", false)):
		return
	show_orders(r)


## Pure: the open orders of one town: {calls: [...], bounties: [...]} (WarCalls / Bounties rows).
static func orders_here(r: Dictionary, q: String) -> Dictionary:
	var ql := q.to_lower()
	return {"calls": WarCalls.open(r.get("calls", [])).filter(func(c): return String(c["qing"]) == ql),
		"bounties": (r.get("bounties", []) as Array).filter(func(o): return String(o["qing"]) == ql and String(o["status"]) == "open")}


## Pure: the words over a call ("CALL TO ARMS\nRAVEN · ≈ 4 h 10 min") and over a bounty ("BOUNTY\n0.5 H2O").
static func call_words(c: Dictionary, head: int) -> String:
	var sd := String(c["side"])
	return "CALL TO ARMS\n%s · %s" % [SideWar.title_of(sd).to_upper() if SideWar.is_side(sd) else "NO SIDE", WarCalls.left_text(int(c["until"]) - head)]


static func bounty_words(o: Dictionary) -> String:
	return "BOUNTY\n%s" % Bounties.worth(o["wei"], String(o["token"]))


func show_orders(r: Dictionary) -> void:
	if _orders_node != null and is_instance_valid(_orders_node):
		_orders_node.queue_free()
	_orders_node = Node3D.new()
	_orders_node.name = "WarOrders"
	add_child(_orders_node)
	var here := orders_here(r, String(territory.get("address", "")))
	var head := int(r.get("block", 0))
	for c in here["calls"]:
		var sd := String(c["side"])
		var col := SideWar.color_of(sd) if SideWar.is_side(sd) else Color(0.93, 0.94, 0.97)
		var at := cell_pos(int(c["di"]), int(c["dj"]))
		var beam := war_beam(col, 70.0, 0.55)
		beam.position = at + Vector3(0, 35.0, 0)
		_orders_node.add_child(beam)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.05
		tm.outer_radius = 1.3
		ring.mesh = tm
		ring.material_override = _glow_mat(col, 2.4)
		ring.position = at + Vector3(0, 0.12, 0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_orders_node.add_child(ring)
		var pulse := ring.create_tween().set_loops()
		pulse.tween_property(ring, "scale", Vector3(1.35, 1, 1.35), 0.9).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(ring, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_SINE)
		_orders_node.add_child(_order_label(call_words(c, head), col, at + Vector3(3.2, 4.6, 0)))  # beside its beam
	var gold := Color("#ffcf5a")
	for o in here["bounties"]:
		var at := cell_pos(int(o["di"]), int(o["dj"]))
		var coin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.15
		cm.bottom_radius = 1.15
		cm.height = 0.2
		coin.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = gold
		m.metallic = 1.0
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = gold
		m.emission_energy_multiplier = 0.6
		coin.material_override = m
		coin.position = at + Vector3(0, 3.0, 0)
		coin.rotation.x = PI * 0.5  # stood on its edge
		_orders_node.add_child(coin)
		var spin := coin.create_tween().set_loops()
		spin.tween_property(coin, "rotation:y", TAU, 4.0).as_relative()
		var shine := war_beam(gold, 24.0, 0.35)  # a faint gold column: a bounty is seen from across the plaza
		shine.position = at + Vector3(0, 12.0, 0)
		_orders_node.add_child(shine)
		_orders_node.add_child(_order_label(bounty_words(o), gold, at + Vector3(2.8, 4.2, 0)))  # beside its column, not over it
	if not (here["calls"] as Array).is_empty() or not (here["bounties"] as Array).is_empty():
		print("[Orders] here: %d call(s), %d bount%s at block %d" % [(here["calls"] as Array).size(), (here["bounties"] as Array).size(),
			"y" if (here["bounties"] as Array).size() == 1 else "ies", head])


func _order_label(text: String, col: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 56  # LegibleLabels ends a label past a range set by its letters' size: an order is read across the plaza
	l.pixel_size = 0.016
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col.lerp(Color.WHITE, 0.3)
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.text = text
	l.position = at
	return l


## Pure: a pillar's colour: its holder's side when read, else gold.
static func pillar_colour(holder: String, side_by: Dictionary) -> Color:
	var sd := String(side_by.get(holder.to_lower(), "")) if holder != "" else ""
	return SideWar.color_of(sd) if SideWar.is_side(sd) else GOLD


func _colour_pillars() -> void:
	var mm := _pillars.multimesh
	if mm.instance_count != _pillar_rows.size():
		return
	for i in _pillar_rows.size():
		var p: Dictionary = _pillar_rows[i]
		var w := ""
		if cells != null:
			w = String(cells.captures.get(WorldCells.key(int(p["di"]), int(p["dj"])), {}).get("wallet", ""))
		mm.set_instance_color(i, pillar_colour(w, sides))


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
	_pillar_rows = ps
	_colour_pillars()
	for i in taken.size():
		var p: Dictionary = taken[i]
		rm.set_instance_transform(i, Transform3D(Basis(), cell_pos(p["di"], p["dj"]) + Vector3(0, float(p["base"]) + 0.05, 0)))
	for k in _keeps.get_children():
		k.queue_free()
	for i in keep_list.size():
		_keeps.add_child(_keep(keep_list[i], i, keep_list.size()))
	show_seat(c)
	redraw_tiles()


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
	root.set_meta("keep", String(k.get("address", "")))  # WP 30.1: Use here visits it
	root.set_meta("keep_name", String(k.get("name", "")))
	root.add_to_group("keep_pillar")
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


# --- Land changing hands (WP 29.2–29.3) -----------------------------------------------------------

## The pillar you stand on: {di, dj, value (Bun), cap (its receipt-proven last take, {} none)}; {} when you stand on no held
## cell (an empty or unread cell offers nothing: the plinth's war table covers those). local: relative to the lattice.
func cell_near(local: Vector3) -> Dictionary:
	if cells == null or not cells.ok:
		return {}
	var di := roundi(local.x / CELL)
	var dj := roundi(-local.z / CELL)
	if absi(di) > WorldRules.BOARD_HALF or absi(dj) > WorldRules.BOARD_HALF:
		return {}
	if Vector2(local.x, local.z).distance_to(Vector2(di * CELL, -dj * CELL)) > STAND_R:
		return {}
	var k := WorldCells.key(di, dj)
	if not cells.cells.has(k) or pillar_height(BigInt.coerce(cells.cells[k])) <= 0.0:
		return {}
	return {"di": di, "dj": dj, "value": cells.cells[k], "cap": cells.captures.get(k, {})}


## Pure: the prompt's words for a held cell. holder: the chain's name of its last taker ("" unknown; "you" yours).
static func cell_words(c: Dictionary, holder: String) -> String:
	var off := LandWatch.offset_text(int(c["di"]), int(c["dj"]))
	var banked := TokenFormat.group(BigInt.to_decimal(BigInt.coerce(c["value"])))
	if holder == "you":
		return "your WORLD cell %s · %s banked · the war table: bank more" % [off, banked]
	if holder != "":
		return "WORLD cell %s · held by %s · %s banked · the war table: contest it" % [off, holder, banked]
	return "WORLD cell %s · %s banked · the war table: contest it" % [off, banked]


## Pure: the words over a flare: "(+1, −2)\nENTEH TOOK IT", "(+1, −2)\nYOU TOOK IT", "(+1, −2)\nTAKEN FROM YOU".
static func flare_words(kind: String, di: int, dj: int, taker: String) -> String:
	var at := LandWatch.offset_text(di, dj)
	if kind == "lost":
		return "%s\nTAKEN FROM YOU" % at
	var who := "YOU" if kind in ["mine", "won", "again"] else (taker.to_upper() if taker != "" else "SOMEONE")
	return "%s\n%s %s" % [at, who, "BANKED MORE" if kind == "again" else "TOOK IT"]


## A proven take, shown where it happened: kind = LandWatch's (lost reds it; yours and first claims gold; others ice).
func flare(di: int, dj: int, text: String, kind: String) -> void:
	var col := LOST if kind == "lost" else (GOLD if kind in ["mine", "won", "again", "first"] else DeepFieldTheme.ICE)
	var root := Node3D.new()
	root.name = "Flare"
	root.position = cell_pos(di, dj)
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = col
	mat.no_depth_test = false
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 60.0, 0.3)  # a line of light into the sky, seen from the plaza's edge
	beam.mesh = bm
	beam.position.y = 30.0
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var halo := MeshInstance3D.new()  # a faint sheath round the line, so it reads at a distance
	var hm := CylinderMesh.new()
	hm.top_radius = 0.9
	hm.bottom_radius = 0.9
	hm.height = 60.0
	hm.radial_segments = 16
	hm.cap_top = false
	hm.cap_bottom = false
	halo.mesh = hm
	halo.position.y = 30.0
	var hmat: StandardMaterial3D = mat.duplicate()
	hmat.albedo_color = Color(col, 0.18)
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.96
	rm.outer_radius = 1.0
	rm.rings = 48
	rm.ring_segments = 4
	ring.mesh = rm
	ring.position.y = 0.08
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var sq := _square("FlareCell", CELL * 0.5, mat, 0.09)
	root.add_child(sq)
	var lbl := Label3D.new()
	lbl.font = DeepFieldTheme.mono_font()
	lbl.font_size = 56
	lbl.pixel_size = 0.02  # ~1.1 m letters: read from the plaza's edge
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true  # a moment: drawn over the pylons and towers while it lasts
	lbl.modulate = col
	lbl.outline_size = 10
	lbl.text = text
	lbl.position.y = 3.0
	root.add_child(lbl)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(9.0, 1.0, 9.0), FLARE_S * 0.6).from(Vector3(0.6, 1.0, 0.6)).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", 7.5, FLARE_S).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, FLARE_S).from(1.0).set_ease(Tween.EASE_IN)
	tw.tween_property(hmat, "albedo_color:a", 0.0, FLARE_S).from(0.18).set_ease(Tween.EASE_IN)
	tw.tween_property(lbl, "modulate:a", 0.0, FLARE_S * 0.4).set_delay(FLARE_S * 0.6)
	tw.chain().tween_callback(root.queue_free)


# --- The seat (WP 29.4, LEARNINGS §177) ------------------------------------------------------------

## The town's seat is its centre cell: the one cell every reach covers (±Yeo ≥ 0), so anyone ready for WORLD can contest
## it. Ours: a name for a chain fact (who made the last proven take on the centre). The crown floats over the Heart.
func _build_seat() -> void:
	_seat = Node3D.new()
	_seat.name = "Seat"
	_seat.position.y = SEAT_Y
	_seat.visible = false
	add_child(_seat)
	_seat_mat = _glow_mat(GOLD, 0.9)
	var band := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.45
	t.outer_radius = 1.6
	t.rings = 40
	t.ring_segments = 8
	band.mesh = t
	band.material_override = _seat_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seat.add_child(band)
	for i in 6:  # the crown's points
		var a := TAU * float(i) / 6.0
		var pt := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.36, 0.9, 0.12)
		pt.mesh = pm
		pt.material_override = _seat_mat
		pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pt.position = Vector3(cos(a) * 1.52, 0.5, sin(a) * 1.52)
		pt.rotation.y = -a + PI * 0.5
		_seat.add_child(pt)
	_seat_label = Label3D.new()
	_seat_label.font = DeepFieldTheme.mono_font()
	_seat_label.font_size = 48
	_seat_label.pixel_size = 0.016
	_seat_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seat_label.modulate = GOLD
	_seat_label.outline_size = 8
	_seat_label.position.y = 1.7
	_seat.add_child(_seat_label)
	var tw := _seat.create_tween().set_loops()
	tw.tween_property(_seat, "rotation:y", TAU, 24.0).from(0.0)


## Pure: the seat's words. town: its name; cap: the centre cell's proven last take ({} none); holder: the chain's name of
## its taker ("you" for yours); banked: the centre's value as text ("" unread).
static func seat_words(town: String, cap: Dictionary, holder: String, banked: String) -> String:
	var head := "SEAT OF %s" % town.to_upper()
	if cap.is_empty():
		return "%s\nempty: the first Code here takes it" % head
	var who := "YOURS" if holder == "you" else ("held by %s" % holder if holder != "" else "held")
	return "%s\n%s · since block %s%s" % [head, who, TokenFormat.group(str(int(cap.get("block", 0)))),
		("\n%s banked" % banked) if banked != "" else ""]


## Shows the seat from a board read (null or not read = hidden: never a guess).
func show_seat(c: WorldCells) -> void:
	if _seat == null:
		return
	if c == null or not c.ok:
		_seat.visible = false
		return
	var k := WorldCells.key(0, 0)
	var cap: Dictionary = c.captures.get(k, {})
	var w := String(cap.get("wallet", "")).to_lower()
	var holder := ""
	if w != "":
		if w == String(Session.wallet).to_lower():
			holder = "you"
		else:
			var net := get_node_or_null("/root/Net")
			holder = String(net.names.display(w)) if net and net.names else ""
			if holder == "":
				holder = NetProto.short_wallet(w)
	var banked := TokenFormat.group(BigInt.to_decimal(BigInt.coerce(c.cells[k]))) if c.cells.has(k) else ""
	_seat_label.text = seat_words(String(territory.get("name", "this town")), cap, holder, banked)
	_seat_mat.emission_energy_multiplier = 0.9 if not cap.is_empty() else 0.3
	_seat_label.modulate = GOLD if not cap.is_empty() else Color(GOLD, 0.7)
	# WP 32.1: a seat held by a side wears its colour
	var sd := String(sides.get(w, ""))
	var col: Color = SideWar.color_of(sd) if SideWar.is_side(sd) else GOLD
	_seat_mat.emission = col
	_seat_mat.albedo_color = col * 0.4
	if SideWar.is_side(sd):
		_seat_label.modulate = col.lightened(0.35)
		_seat_label.text += "\nfor %s" % SideWar.label(sd).to_upper()
	_seat.visible = true


# --- Raids (WP 29.6, LEARNINGS §178) -------------------------------------------------------------

## A struck raid at this QING (RaidLog: H2O minted in its Faa transaction): water bursts from the plinth (WAR's side of the
## board), the words rising. Only for raids the chain's own mint proves.
func geyser(text: String) -> void:
	var root := Node3D.new()
	root.name = "Geyser"
	root.position = PLINTH_AT + Vector3(0, PLINTH_H, 0)
	add_child(root)
	var water := Color("#7fd4ff")
	var p := CPUParticles3D.new()
	p.amount = maxi(24, Config.particles(160))
	p.lifetime = 2.2
	p.one_shot = false
	p.explosiveness = 0.0
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 14.0
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.18
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(water, 0.4)  # additive: brighter blooms into one blob
	qm.material = mat
	p.mesh = qm
	p.emitting = true
	root.add_child(p)
	var lbl := Label3D.new()
	lbl.font = DeepFieldTheme.mono_font()
	lbl.font_size = 56
	lbl.pixel_size = 0.016
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = water
	lbl.outline_size = 10
	lbl.text = text
	lbl.position.y = 4.0
	root.add_child(lbl)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", 9.0, FLARE_S).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, FLARE_S * 0.4).set_delay(FLARE_S * 0.6)
	tw.tween_callback(func(): p.emitting = false).set_delay(FLARE_S * 0.5)
	tw.chain().tween_callback(root.queue_free)


## Pure: the words over a geyser ("STRUCK · PLACE 1\nENTEH +0.45 H2O").
static func geyser_words(who: String, pos: int, amount: String) -> String:
	return "STRUCK · PLACE %d\n%s +%s H2O" % [pos, who.to_upper() if who != "" else "SOMEONE", amount]


## WP 30.1: the keep pillar you stand by ({address, name}; {} none or a PREVIEW keep): Use visits the keep. local: relative to
## the lattice.
func keep_near(local: Vector3, reach: float = 2.6) -> Dictionary:
	for k in _keeps.get_children():
		var a := String(k.get_meta("keep", ""))
		if a == "" or k.is_queued_for_deletion():
			continue
		if Vector2(local.x, local.z).distance_to(Vector2(k.position.x, k.position.z)) <= reach:
			return {"address": a, "name": String(k.get_meta("keep_name", ""))}
	return {}


## WP 31.1: the tiles from the last board read, with your painting and the tile under you as overlays. Nothing before a read.
func redraw_tiles() -> void:
	if land_tiles == null:
		return
	if cells == null or not cells.ok:
		land_tiles.draw_tiles([])
		return
	land_tiles.draw_tiles(LandTiles.tiles(cells.cells, cells.captures, painted, hover, sides))


## WP 31.2: the board cell under a lattice-local point (Vector2i), or null off the board. Pure on the lattice's geometry.
static func cell_at(local: Vector3):
	var di := roundi(local.x / CELL)
	var dj := roundi(-local.z / CELL)
	if absi(di) > WorldRules.BOARD_HALF or absi(dj) > WorldRules.BOARD_HALF:
		return null
	return Vector2i(di, dj)


# --- Raven against Eagle (WP 32.1, LEARNINGS §186) -------------------------------------------------

const STANDARD_AT := EXTENT - 1.5  ## the standards stand on the board's corner cells (inside the plaza, clear of buildings)
const STANDARD_H := 9.0

## Four standards, one at each corner of the board: a pole and a hanging banner with the side's glyph. Hidden until a town's
## side is read; a contested town flies both sides' colours, corner by corner.
func _build_standards() -> void:
	_standards = Node3D.new()
	_standards.name = "SideStandards"
	_standards.visible = false
	add_child(_standards)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.05, 0.055, 0.07)
	pole_mat.metallic = 0.8
	pole_mat.roughness = 0.3
	var i := 0
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var root := Node3D.new()
		root.name = "Standard%d" % i
		root.position = Vector3(c.x * STANDARD_AT, 0.0, c.y * STANDARD_AT)
		root.rotation.y = atan2(-c.x, -c.y)  # the banner faces the Heart
		_standards.add_child(root)
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.1
		cm.height = STANDARD_H
		pole.mesh = cm
		pole.material_override = pole_mat
		pole.position.y = STANDARD_H * 0.5
		root.add_child(pole)
		Solid.cylinder(root, 0.12, STANDARD_H, Vector3.ZERO)
		var bar := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(2.6, 0.08, 0.08)
		bar.mesh = bx
		bar.material_override = pole_mat
		bar.position = Vector3(1.3, STANDARD_H - 0.15, 0.0)
		root.add_child(bar)
		var hang := Node3D.new()  # the banner swings from the crossbar, beside the pole
		hang.name = "Hang"
		hang.position = Vector3(1.4, STANDARD_H - 0.2, 0.0)
		root.add_child(hang)
		var cloth := MeshInstance3D.new()
		cloth.name = "Cloth"
		var q := QuadMesh.new()
		q.size = Vector2(2.3, 4.2)
		cloth.mesh = q
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.1, 0.1, 0.12)
		m.emission_enabled = true
		m.emission_energy_multiplier = 0.55
		m.roughness = 0.9
		cloth.material_override = m
		cloth.position.y = -2.1
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang.add_child(cloth)
		var ink := StandardMaterial3D.new()  # the side's mark, drawn as a shape (◆ is missing from the mono font)
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color(0.03, 0.03, 0.05)
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mark := MeshInstance3D.new()
		mark.name = "Mark"
		var mq := QuadMesh.new()
		mq.size = Vector2(1.15, 1.15)
		mark.mesh = mq
		mark.material_override = ink
		mark.position = Vector3(0, -1.55, 0.03)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang.add_child(mark)
		var mark_b := mark.duplicate()
		mark_b.name = "MarkB"
		mark_b.position.z = -0.03
		hang.add_child(mark_b)
		var ring := MeshInstance3D.new()  # WP 33.1: a house's mark
		ring.name = "Ring"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.34
		tm.outer_radius = 0.5
		tm.rings = 32
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = ink
		ring.rotation.x = PI * 0.5
		ring.scale = Vector3(1, 0.08, 1)
		ring.position = Vector3(0, -1.55, 0.04)
		ring.visible = false
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang.add_child(ring)
		var ring_b := ring.duplicate()
		ring_b.name = "RingB"
		ring_b.position.z = -0.04
		hang.add_child(ring_b)
		for back in [false, true]:  # WP 34.2: the side's coat of arms (CrestTextures), both faces
			var crest := MeshInstance3D.new()
			crest.name = "Crest" + ("B" if back else "")
			var cq := QuadMesh.new()
			cq.size = Vector2(1.5, 1.8)
			crest.mesh = cq
			crest.position = Vector3(0, -1.6, -0.035 if back else 0.035)
			crest.rotation.y = PI if back else 0.0
			crest.visible = false
			crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hang.add_child(crest)
		for back in [false, true]:  # the words on both faces of the cloth
			var word := Label3D.new()
			word.name = "Word" + ("B" if back else "")
			word.font = DeepFieldTheme.mono_font()
			word.font_size = 40
			word.pixel_size = 0.01
			word.position = Vector3(0, -3.2, -0.03 if back else 0.03)
			word.width = 210.0  # a house's name wraps to the cloth (2.1 m at 0.01 m a pixel)
			word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			word.rotation.y = PI if back else 0.0
			word.outline_size = 0
			word.modulate = Color(0.03, 0.03, 0.05)
			hang.add_child(word)
		var tw := hang.create_tween().set_loops()  # a slow sway, out of step corner by corner
		tw.tween_property(hang, "rotation:x", 0.06, 2.6 + i * 0.37).set_trans(Tween.TRANS_SINE)
		tw.tween_property(hang, "rotation:x", -0.04, 2.6 + i * 0.37).set_trans(Tween.TRANS_SINE)
		i += 1


## Pure: the four standards' sides for a town's row: all its side's when it leans, its two leading sides corner by corner when
## contested (by cells held), none ([]) when no land is held or nothing is read.
static func standard_sides(tw: Dictionary) -> Array:
	if tw.is_empty() or int(tw.get("cells", 0)) == 0:
		return []
	var s := String(tw.get("side", ""))
	if s != "":
		return [s, s, s, s]
	var c: Dictionary = tw.get("count", {})
	var ks: Array = c.keys().filter(func(k): return int(c[k]) > 0)
	ks.sort_custom(func(a, b): return int(c[a]) > int(c[b]) or (int(c[a]) == int(c[b]) and String(a) < String(b)))
	if ks.size() >= 2:
		return [ks[0], ks[1], ks[0], ks[1]]
	return []


## Pure: the word on a standard ("RAVEN\n4–0", "EAGLE\n167–4": the side's own count, then its strongest rival's here).
static func standard_word(side: String, tw: Dictionary) -> String:
	var best := 0
	for k in tw.get("count", {}):
		if String(k) != side:
			best = maxi(best, int(tw["count"][k]))
	return "%s\n%d–%d" % [SideWar.title_of(side).to_upper(), SideWar.count_in(tw, side), best]


func _show_standards() -> void:
	if _standards == null:
		return
	var ss := standard_sides(town_war)
	_standards.visible = not ss.is_empty()
	if ss.is_empty():
		return
	for i in 4:
		var hang: Node3D = _standards.get_child(i).get_node("Hang")
		var sd := String(ss[i])
		var col: Color = SideWar.color_of(sd)
		var m: StandardMaterial3D = (hang.get_node("Cloth") as MeshInstance3D).material_override
		m.albedo_color = col * 0.5
		m.emission = col
		# WP 34.2: every side's coat of arms (Crest; Raven's ■ and Eagle's ◆ on their shields), drawn once and shared
		var tex := CrestTextures.texture(sd)
		for nm in ["Crest", "CrestB"]:
			var cm: MeshInstance3D = hang.get_node(nm)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_texture = tex
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.4
			cm.material_override = mat
			cm.visible = true
		for nm in ["Mark", "MarkB", "Ring", "RingB"]:
			hang.get_node(nm).visible = false
		for nm in ["Word", "WordB"]:
			(hang.get_node(nm) as Label3D).text = standard_word(sd, town_war)


# --- The town's colours to the sky (WP 35.1, LEARNINGS §189) ---------------------------------------

const BEAM_H := 420.0
const BEAM_FROM := SEAT_Y + 22.0
const HOLO_Y := SEAT_Y + 11.0
const SHAFT := preload("res://assets/shaders/light_shaft.gdshader")


## A column of light in a side's colour (the Heart's shaft shader): a town's own, or a neighbour's (BorderRing). Pure build.
static func war_beam(color: Color, height: float = BEAM_H, radius: float = 2.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.6
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 16
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = SHAFT
	m.set_shader_parameter("color", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter("intensity", 1.1)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("fade_power", 1.2)
	m.set_shader_parameter("band_rate", 0.35)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A side's coat of arms as a hologram: two faces of one quad (CrestTextures), unshaded.
static func crest_holo(side: String, size: float) -> Node3D:
	var root := Node3D.new()
	var tex := CrestTextures.texture(side)
	for back in [false, true]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(size, size * Crest.H)
		q.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		q.material_override = mat
		q.rotation.y = PI if back else 0.0
		q.position.z = -0.02 if back else 0.02
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(q)
	return root


## The town's side to the sky: when one side holds the town (SideWar.town_side), its beam rises over the Heart and its arms
## turn above the seat. Contested or unread: none (the standards show the contest). Territory state only.
func _show_town_beam() -> void:
	var sd := String(town_war.get("side", ""))
	for n in [_war_beam, _holo]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_war_beam = null
	_holo = null
	if not SideWar.is_side(sd) or preview:
		return
	_war_beam = war_beam(SideWar.color_of(sd))
	_war_beam.name = "WarBeam"
	_war_beam.position.y = BEAM_FROM + BEAM_H * 0.5
	add_child(_war_beam)
	_holo = crest_holo(sd, 6.5)
	_holo.name = "WarCrest"
	_holo.position.y = HOLO_Y
	add_child(_holo)
	var tw := _holo.create_tween().set_loops()
	tw.tween_property(_holo, "rotation:y", TAU, 18.0).from(0.0)
