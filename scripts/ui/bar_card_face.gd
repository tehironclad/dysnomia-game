class_name BarCardFace
extends Control
## One Bars Duel card as the table shows it (WP 17.4): a QING, its two bars as the towers they would build (RAVEN =
## Hypobar floors, EAGLE = Epibar floors, 1..16), the exact bar under each, the block it was read at, and its owner.
## Face down: the back, with what will draw it. Ink: the card's moiety (Raven's when its Hypobar leads, Eagle's when its
## Epibar does). Nothing is drawn from an empty card but "—".

const SIZE := Vector2(300, 352)
const GOLD := Color("#e8b04a")

var card := {}
var face_up := false
var back_note := ""
var owner_line := ""
var stat := -1     ## the stat played this round (-1 none): its tower is lit
var mark := ""     ## "win" | "lose" | ""


func _init() -> void:
	custom_minimum_size = SIZE + Vector2(0, 34)  # the owner's name under the card
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_card(c: Dictionary, _unused: String, up: bool, note: String) -> void:
	card = c
	face_up = up and not c.is_empty()
	back_note = note
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	var body := DeepFieldTheme.body_font()
	var disp := DeepFieldTheme.display_font()
	var mono := DeepFieldTheme.mono_font()
	var fs_c := DeepFieldTheme.FS_CAPTION
	if not face_up:
		draw_style_box(_box(Color(0.06, 0.05, 0.08), Color(GOLD, 0.45)), r)
		var step := 16.0
		var x := -SIZE.y
		while x < SIZE.x:
			draw_line(Vector2(maxf(x, 0), maxf(0, -x)), Vector2(minf(x + SIZE.y, SIZE.x), minf(SIZE.y, SIZE.x - x)), Color(GOLD, 0.07), 1.0)
			x += step
		draw_string(disp, Vector2(0, 150), "?" if back_note != "—" else "—", HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 72, Color(GOLD, 0.55))
		draw_multiline_string(body, Vector2(18, 214), back_note, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 36, fs_c, 4, DeepFieldTheme.MUTED)
		_owner(body, fs_c)
		return
	var ink := Moiety.color(Moiety.side(card["hypo"], card["epi"])).darkened(0.6)
	var edge := GOLD if mark == "win" else (Color("#ff6b7a") if mark == "lose" else Color(GOLD, 0.6))
	draw_style_box(_box(ink, edge, 3 if mark != "" else 2), r)
	var nm := BarsMatch._short_name(card)
	draw_string(disp, Vector2(16, 40), _fit(disp, nm, DeepFieldTheme.FS_LEAD, SIZE.x - 32), HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 32,
		DeepFieldTheme.FS_LEAD, DeepFieldTheme.INK)
	draw_line(Vector2(16, 52), Vector2(SIZE.x - 16, 52), Color(GOLD, 0.35), 1.0)
	# The two towers.
	for k in 2:
		var cx := 82.0 + k * 136.0
		var f := int(card["floors"][k])
		var lit := stat == k
		var col := Color("#c9b8ff") if k == 0 else Color("#ffd18a")
		var base_y := 236.0
		for i in 16:
			var y := base_y - (i + 1) * 10.0
			var on := i < f
			draw_rect(Rect2(cx - 26, y + 1, 52, 8), Color(col, (0.95 if lit else 0.75) if on else 0.07), true)
		if lit:
			draw_rect(Rect2(cx - 31, base_y - 166, 62, 170), Color(GOLD, 0.9), false, 2.0)
		draw_string(disp, Vector2(cx - 60, 270), "%d" % f, HORIZONTAL_ALIGNMENT_CENTER, 120, DeepFieldTheme.FS_TITLE, DeepFieldTheme.INK)
		draw_string(body, Vector2(cx - 60, 292), BarDeck.STATS[k], HORIZONTAL_ALIGNMENT_CENTER, 120, fs_c, col)
	var ex := "%s · %s" % [BarDeck.exact_text(card, 0), BarDeck.exact_text(card, 1)]
	draw_string(mono, Vector2(14, 318), _fit(mono, ex, fs_c, SIZE.x - 28), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 28, fs_c, DeepFieldTheme.MUTED)
	var blk := int(card.get("block", -1))
	draw_string(body, Vector2(14, 342), "block %s" % (TokenFormat.group(str(blk)) if blk > 0 else "—"), HORIZONTAL_ALIGNMENT_CENTER,
		SIZE.x - 28, fs_c, DeepFieldTheme.DIM)
	_owner(body, fs_c)


func _owner(font: Font, fs: int) -> void:
	if owner_line != "":
		draw_string(font, Vector2(0, SIZE.y + 24), _fit(font, owner_line, fs, SIZE.x), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, fs, GOLD)


## `s` as it fits in `w` px at `fs`, else cut with an ellipsis (the exact text stays in the log and tooltips).
static func _fit(font: Font, s: String, fs: int, w: float) -> String:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
		return s
	var t := s
	while t.length() > 1 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		t = t.left(t.length() - 1)
	return t + "…"


static func _box(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(12)
	return sb
