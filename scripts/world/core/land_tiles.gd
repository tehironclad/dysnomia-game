class_name LandTiles
extends Node3D
## WORLD's land as tiles on the plaza (WP 31.1, LEARNINGS §184): the war board's 17 × 17 cells laid on the ground round
## the Heart, 3 m each (WorldLattice.CELL), one MultiMesh, `land_tile.gdshader`. A cell held by a proven take glows in
## its holder's own colour (`hue_of`: from the wallet, the same for every viewer: territory state); an empty cell is a
## faint outline. Two overlays only the viewer sees, as the range square is: the tiles you have painted and not yet
## claimed (LandPaint), and the tile under your feet. Unread cells draw nothing: never a guess.

const TILE := 0.92  ## of a cell: a gap between tiles
const Y := 0.07
## Holder colours: bright, apart, none of them the painting's gold. A wallet's colour is fixed by its address.
const HUES := [Color("#4fd8ff"), Color("#ff5fb0"), Color("#7cff6b"), Color("#b388ff"), Color("#3cc8ff"), Color("#3cffd0"),
	Color("#ff4f5e"), Color("#5f8bff"), Color("#e8ff4f"), Color("#ff7ae6")]
const EMPTY := Color("#9fb7d9")
const PAINT := Color("#ff9a1f")  ## deep amber: apart from every holder colour and from the bloom's white
const HOVER := Color("#ffffff")
## WP 32.1: Raven against Eagle. A holder whose side is read glows in their side's colour (a touch of their own hue to tell
## holders apart): ■ Raven platinum-blue (her stator foil, brightened to read on the night ground), ◆ Eagle ruby (her rotor foil).
const SIDE := {"raven": Color("#8fb8ff"), "eagle": Color("#ff3b6b")}
const OWN_HUE := 0.16  ## how much of the holder's own hue shows through their side's colour

enum State { EMPTY = 0, HELD = 1, PAINTED = 2, HOVER = 3 }

var _mm: MultiMesh
var _changed := {}   ## "di,dj" → the msec its holder last changed (the bloom)
var _holders := {}   ## "di,dj" → the holder last drawn
var _rows: Array = []
var _bloom_t := 0.0


## Pure: a wallet's colour (the same everywhere: the low bytes of its address pick the hue).
static func hue_of(wallet: String) -> Color:
	var w := wallet.to_lower().trim_prefix("0x")
	if w.length() < 8 or not w.is_valid_hex_number():
		return EMPTY
	return HUES[w.right(8).hex_to_int() % HUES.size()]


## Pure: every board cell's tile: [{di, dj, state, color, holder}] for cells read; unread cells are left out. cells:
## "di,dj" → value (BigInt; WorldCells.cells); captures: "di,dj" → {wallet, …} (receipt-proven takes); painted: [Vector2i];
## hover: the cell under you (Vector2i) or null. WP 32.1: sides (wallet → "raven"/"eagle"; SideRead) colours a held tile
## by its holder's side; a holder not in it (even, unread) keeps their own hue.
static func tiles(cells: Dictionary, captures: Dictionary, painted: Array, hover, sides: Dictionary = {}) -> Array:
	var h := WorldRules.BOARD_HALF
	var out: Array = []
	for di in range(-h, h + 1):
		for dj in range(-h, h + 1):
			var k := WorldCells.key(di, dj)
			if not cells.has(k) or cells[k] == null:
				continue
			var c := Vector2i(di, dj)
			var w := String(captures.get(k, {}).get("wallet", ""))
			var held := not BigInt.is_zero(BigInt.coerce(cells[k]))
			var t := {"di": di, "dj": dj, "state": State.EMPTY, "color": EMPTY, "holder": w if held else "", "side": ""}
			if held:
				t["state"] = State.HELD
				t["color"] = hue_of(w) if w != "" else EMPTY.lerp(Color.WHITE, 0.4)  # a value banked, its take not read here
				var sd := String(sides.get(w.to_lower(), ""))
				if SideWar.is_side(sd):  # WP 33.1: a house's colour too
					t["color"] = SideWar.color_of(sd).lerp(hue_of(w), OWN_HUE)
					t["side"] = sd
			if painted.has(c):
				t["state"] = State.PAINTED
				t["color"] = PAINT
			elif hover != null and c == hover:
				t["state"] = State.HOVER
				t["color"] = HOVER if not held else t["color"].lerp(HOVER, 0.5)
			out.append(t)
	return out


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(WorldLattice.CELL * TILE, WorldLattice.CELL * TILE)
	quad.orientation = PlaneMesh.FACE_Y
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mm.instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = "Tiles"
	mi.multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/land_tile.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _process(delta: float) -> void:
	# a flip's bloom fades over ~3 s: redraw a few times a second while one is fading, else never
	if _changed.is_empty():
		return
	_bloom_t += delta
	if _bloom_t < 0.1:
		return
	_bloom_t = 0.0
	var now := Time.get_ticks_msec()
	var live := false
	for k in _changed:
		if now - int(_changed[k]) < 3000:
			live = true
	if live:
		draw_tiles(_rows)
	else:
		_changed.clear()


## Draws a board (`tiles`' rows). A holder that changed since the last draw blooms for a moment.
func draw_tiles(rows: Array) -> void:
	if _mm == null:
		return
	_rows = rows
	var now := Time.get_ticks_msec()
	_mm.instance_count = rows.size()
	for i in rows.size():
		var t: Dictionary = rows[i]
		var k := WorldCells.key(int(t["di"]), int(t["dj"]))
		var holder := String(t["holder"])
		if _holders.has(k) and String(_holders[k]) != holder:
			_changed[k] = now
		_holders[k] = holder
		var since := (now - int(_changed.get(k, -100000))) / 1000.0
		_mm.set_instance_transform(i, Transform3D(Basis(), WorldLattice.cell_pos(int(t["di"]), int(t["dj"])) + Vector3(0, Y, 0)))
		_mm.set_instance_color(i, t["color"])
		var ph := float(absi(int(t["di"]) * 7 + int(t["dj"]) * 13) % 17) / 17.0
		_mm.set_instance_custom_data(i, Color(float(t["state"]), ph, minf(since, 99.0), 0.0))
