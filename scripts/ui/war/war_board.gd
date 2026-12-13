class_name WarBoard
extends Control
## The war table's board (Phase 14.2, LEARNINGS §81): the 17 × 17 WORLD cells round a QING's centre cell (its Compliment
## words), your reach (±Yeo, a square, as WORLD.Code checks it) and the cell you picked. A cell is one raw unit on each
## word. Cells carry no owner on chain: before launch every cell is empty (WORLD has no state yet), so they are drawn
## empty; after launch a cell's value comes from WORLD.Bun, never from here.

signal picked(di: int, dj: int)

const GOLD := Color("#ffd27a")
const ICE := Color("#9be7ff")
const MUSTER := Color("#ff9ad5")  ## the party's mark: a pennant, never a claim (NetParty, WP 14.5)

var reach := -1  ## cells covered each way (-1 = unread)
var beyond := false
var sel := Vector2i(0, 0)
var live := false
var values := {}  ## "di,dj" → Bun (WorldCells, once WORLD is live); empty before launch
var taken := {}  ## "di,dj" → a capture confirmed by its receipt
var me := ""  ## WP 30.5: your wallet: your cells' dots are ice, everyone else's magenta
const THEIRS := Color("#ff6fb5")
var note := ""  ## shown under the board when the reach is unread (e.g. Beat fails here)
var muster := Vector2i.ZERO  ## the party's marked cell (an offset), shown only when `mustered`
var mustered := false


func _init() -> void:
	custom_minimum_size = Vector2(400, 400)
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_reach(cells: int, past: bool) -> void:
	reach = cells
	beyond = past
	queue_redraw()


func _cell_px() -> float:
	return minf(size.x, size.y - 60.0) / float(WorldRules.BOARD_HALF * 2 + 1)


func _origin() -> Vector2:
	var s := _cell_px() * (WorldRules.BOARD_HALF * 2 + 1)
	return Vector2((size.x - s) * 0.5, 0.0)  # top-aligned: the words go under the board


func _rect(di: int, dj: int) -> Rect2:
	var c := _cell_px()
	return Rect2(_origin() + Vector2((di + WorldRules.BOARD_HALF) * c, (WorldRules.BOARD_HALF - dj) * c), Vector2(c, c))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _cell_px()
		var p: Vector2 = (event.position - _origin()) / c
		var di := int(floor(p.x)) - WorldRules.BOARD_HALF
		var dj := WorldRules.BOARD_HALF - int(floor(p.y))
		if absi(di) <= WorldRules.BOARD_HALF and absi(dj) <= WorldRules.BOARD_HALF:
			sel = Vector2i(di, dj)
			queue_redraw()
			picked.emit(di, dj)
			accept_event()


func _draw() -> void:
	var h := WorldRules.BOARD_HALF
	var font := DeepFieldTheme.mono_font()
	var fs := DeepFieldTheme.FS_MIN
	for di in range(-h, h + 1):
		for dj in range(-h, h + 1):
			var r := _rect(di, dj).grow(-1.5)
			var inside := reach >= 0 and absi(di) <= reach and absi(dj) <= reach
			var fill := Color(0.05, 0.06, 0.09, 0.95)
			if inside:
				fill = Color(ICE.r, ICE.g, ICE.b, 0.12)
			var k := WorldCells.key(di, dj)
			if live and values.has(k) and not BigInt.is_zero(values[k]):
				fill = fill.lerp(GOLD, 0.25)  # a cell with banked bars
			draw_rect(r, fill)
			draw_rect(r, Color(1, 1, 1, 0.08 if not live else 0.18), false, 1.0)
			if live and not values.has(k):
				draw_string(font, r.position + Vector2(3, r.size.y - 4), "—", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#9aa3b5"))
			if taken.has(k):
				var mine := me != "" and String(taken[k].get("wallet", "")) == me
				draw_circle(r.get_center(), r.size.x * 0.18, ICE if mine else THEIRS)
	# The centre cell: the QING's own (its Compliment words).
	draw_rect(_rect(0, 0).grow(-3), GOLD, false, 2.0)
	draw_string(font, _rect(0, 0).position + Vector2(4, fs + 2), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	# Your reach.
	if reach >= 0:
		var a := _rect(-reach, reach).position
		var b := _rect(reach, -reach).end
		draw_rect(Rect2(a, b - a).grow(1), ICE, false, 2.0)
		if beyond:
			draw_string(font, _origin() + Vector2(0, _cell_px() * (h * 2 + 1) + 2 * fs + 8), "your reach goes past this board", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ICE)
	# The party's mark: a pennant in the cell's top-right corner (coordination, not a claim).
	if mustered:
		var mr := _rect(muster.x, muster.y).grow(-4)
		var pole := Vector2(mr.end.x - mr.size.x * 0.22, mr.position.y + 2)
		var hgt := mr.size.y * 0.62
		draw_line(pole, pole + Vector2(0, hgt), MUSTER, 2.0)
		draw_colored_polygon(PackedVector2Array([pole, pole + Vector2(-mr.size.x * 0.4, hgt * 0.22), pole + Vector2(0, hgt * 0.44)]), MUSTER)
	# The picked cell.
	draw_rect(_rect(sel.x, sel.y).grow(-1), Color.WHITE, false, 3.0)
	# Axis words.
	var o := _origin()
	var s := _cell_px() * (h * 2 + 1)
	if note != "" and reach < 0:
		draw_string(font, o + Vector2(0, s + 2 * fs + 8), note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ff8a7a"))
	draw_string(font, o + Vector2(0, s + fs + 4), "word0 →  (−%d … +%d from the centre)" % [h, h], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#9aa3b5"))
