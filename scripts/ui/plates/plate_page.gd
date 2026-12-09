class_name PlatePage
extends Control
## Your printed plate as one page (WP 17.6, LEARNINGS §107): A4 at 300 dpi (PrintedPlate.PAGE), drawn only from one
## block's read (PlateRead). Top to bottom: who it is (your LAU's Username as read, your organism, laminate and class),
## her specimen plate of your reactor pair (SpecimenPlate, her paper theme), your name drawn by her turtle
## (NameTurtleTile, the finished walk), her eight checks, the values read (so the seal can be recomputed by hand), and
## her colophon. Its finishes come from the chain only: the laminate rules round the page (gold / copper-rose, or
## platinum for a red-foil organism: QfnReactor.build), the lit pins on the plate. It is never drawn from a part read.

const M := 150.0                       ## the page's margin
const PAPER := Color("#f7f3ea")
const INK := Color("#1a2438")
const MUTED := Color("#5d6578")
const PASS := Color("#1f7a4f")
const FAIL := Color("#a3283b")
const PLATE_PX := 1240.0
const NAME_H := 390.0
const NAME_SCALE := 2.6
## The mark (WP 18.5): QrCode at level M beside the plate, MARK_PX a module (7 px at 300 dpi ≈ 0.59 mm), the standard's
## four-module quiet zone of paper round it.
const MARK_PX := 7
const MARK_QUIET := 4

var got: Dictionary = {}               ## PlateRead.read's answer
var _f: Dictionary = {}                ## its facts
var _d: Dictionary = {}                ## its build
var _name: Dictionary = {}             ## NameTurtle model ({} no name)
var _y_name := 0.0
var _y_cols := 0.0
var mark: Dictionary = {}              ## QrCode's matrix of PrintedPlate.mark_text ({} none)
var mark_at := Vector2.ZERO            ## its top-left module on the page (the quiet zone is outside it)


func _init() -> void:
	size = Vector2(PrintedPlate.PAGE)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_got: Dictionary) -> void:
	got = p_got
	_f = got.get("facts", {})
	_d = got.get("build", {})
	for c in get_children():
		c.queue_free()
	if not bool(_f.get("ok", false)):
		queue_redraw()
		return
	mark = QrCode.encode_text(PrintedPlate.mark_text(_f), "M")
	if not mark.is_empty():
		var side := float(int(mark["size"]) * MARK_PX)
		mark_at = Vector2(size.x - M - side - MARK_QUIET * MARK_PX + 30.0, 640.0).round()
	var plate := SpecimenPlate.new()
	plate.apply(_d, {"theme": "ink", "labels": true})
	plate.position = Vector2((size.x - PLATE_PX) * 0.5, 560.0)
	plate.size = Vector2(PLATE_PX, PLATE_PX)
	add_child(plate)
	_y_name = plate.position.y + PLATE_PX + 40.0
	var u := String(_f["username"])
	_name = NameTurtle.of(u, "your LAU's Username", int(_f["block"])) if u != "" else {}
	if not _name.is_empty():
		var tile := NameTurtleTile.new()
		tile.print_scale = NAME_SCALE
		tile.t_fixed = 1.0  # the finished walk
		tile.show_state = false
		tile.size_flags_horizontal = Control.SIZE_FILL
		tile.position = Vector2(M, _y_name)
		tile.size = Vector2(size.x - 2.0 * M, NAME_H)
		tile.custom_minimum_size = tile.size
		add_child(tile)
		tile.apply(_name)
	_y_cols = _y_name + (NAME_H if not _name.is_empty() else 70.0) + 110.0
	queue_redraw()


# ── drawing ──────────────────────────────────────────────────────────────────────────────────────────────────────────

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var body := DeepFieldTheme.body_font()
	var mono := DeepFieldTheme.mono_font()
	var disp := DeepFieldTheme.display_font()
	var w := size.x - 2.0 * M
	if not bool(_f.get("ok", false)):
		_text(disp, Vector2(M, 400), "No plate: %s." % String(_f.get("why", "not read")), 64, INK, w)
		_text(body, Vector2(M, 500), "A plate is drawn only from a whole read at one block; nothing is filled in.", 44, MUTED, w)
		return
	# the laminate's rules round the page: the finish the chain gave (gold / copper-rose / platinum)
	var foil: Array = QfnPackage.FOIL[String(_d.get("material", "copper"))]
	draw_rect(Rect2(Vector2(60, 60), size - Vector2(120, 120)), foil[0], false, 10.0)
	draw_rect(Rect2(Vector2(84, 84), size - Vector2(168, 168)), foil[2], false, 3.0)
	# who it is
	_text(mono, Vector2(M, 215), "DYSNOMIA · A SPECIMEN PLATE · PULSECHAIN %d · BLOCK %s" % [PrintedPlate.CHAIN, TokenFormat.group(str(int(_f["block"])))], 38, MUTED, w)
	var u := String(_f["username"])
	_text(disp, Vector2(M, 345), u if u != "" else "LAU %s" % AccessGates.short(String(_f["lau"])), 118, INK, w)
	var lam := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}.get(String(_d.get("material", "")), "—") as String
	var org := ("%s %s" % [_d.get("id", ""), _d["pkg"].get("name", "")]) if int(_d["pkg"].get("k", 0)) else "ORIGO, the bare die"
	var st := {"bonded": "bonded", "saturated": "before Bond", "mixed": "half bonded"}.get(_d.get("state"), "") as String
	var cls := OrganismClass.word(int(_d["pkg"].get("k", 0)))
	_text(body, Vector2(M, 425), "%s · %s laminate · %s%s" % [org, lam, cls, (" · " + st) if st != "" else ""], 52, INK, w)
	_text(mono, Vector2(M, 487), "LAU %s   Shio %s" % [String(_f["lau"]), String(_f["shio"])], 30, MUTED, w)
	_text(mono, Vector2(M, 529), "Rod %s   Cone %s" % [String(got["read"]["rod"]).to_lower(), String(got["read"]["cone"]).to_lower()], 30, MUTED, w)
	_draw_mark(body)
	# your name, drawn (or why not)
	if _name.is_empty():
		_text(body, Vector2(M, _y_name + 44), "Your LAU had no Username at this block: there is no name to draw.", 40, MUTED, w)
	else:
		_text(body, Vector2(M, _y_name + NAME_H + 44), "Your name, drawn by her S# turtle: METAFONT paths, tension 22/10, no shear; 2,352 vertices in 6 stalks × 392, redrawn from κ/τ.", 30, MUTED, w)
	# her eight checks · the read
	var y := _y_cols
	var col := 860.0
	_text(mono, Vector2(M, y), "HER EIGHT CHECKS", 34, INK, col)
	_text(mono, Vector2(M + col + 60, y), "THE READ · BLOCK %s" % TokenFormat.group(str(int(_f["block"]))), 34, INK, w - col - 60)
	draw_line(Vector2(M, y + 16), Vector2(M + col, y + 16), INK, 2.0)
	draw_line(Vector2(M + col + 60, y + 16), Vector2(M + w, y + 16), INK, 2.0)
	var ly := y + 70
	for l in _d.get("lanes", []):
		var ok = l.get("ok")
		var mark := "✓" if ok == true else ("✗" if ok == false else "·")
		_text(body, Vector2(M, ly), mark, 40, PASS if ok == true else (FAIL if ok == false else MUTED), 50)
		var step := QfnReactor.step_of(String(l.key), String(l.name))
		_text(body, Vector2(M + 52, ly), String(l.name) + ((" (her %s)" % step) if step != "" and not String(l.name).contains(step) else ""), 36, INK, col - 52)
		_text(mono, Vector2(M + 52, ly + 33), _formula(l), 23, MUTED, col - 52)
		ly += 72
	# the read: field · Rod · Cone, then the Barn and the Username's bytes
	var tx := M + col + 60
	var c1 := tx + 300.0
	var c2 := c1 + 400.0
	var ry := y + 62
	_text(mono, Vector2(tx, ry), "field", 28, MUTED, 290)
	_text(mono, Vector2(c1, ry), "Rod", 28, MUTED, 390)
	_text(mono, Vector2(c2, ry), "Cone", 28, MUTED, 390)
	var p := PrintedPlate.parse(String(_f["text"]))
	for fname in QfnReactor.FA + ["Dynamo"]:
		ry += 38
		_text(mono, Vector2(tx, ry), String(fname), 28, INK, 290)
		_text(mono, Vector2(c1, ry), String(p.get("rod." + fname, "—")), 28, INK, 390)
		_text(mono, Vector2(c2, ry), String(p.get("cone." + fname, "—")), 28, INK, 390)
	ry += 46
	_text(mono, Vector2(tx, ry), "Barn %s" % String(p.get("barn", "—")), 26, MUTED, w - col - 60)
	# her colophon: the block and the checks, the seal, Qed.
	var cy := maxf(ly, ry) + 64
	draw_line(Vector2(M + w * 0.3, cy - 48), Vector2(M + w * 0.7, cy - 48), foil[0], 3.0)
	var lines := PrintedPlate.colophon(_f, _d)
	_centred(body, cy, "%s   %s" % [lines[0], lines[1]], 38, INK)
	_centred(mono, cy + 56, "Seal (ours): sha256 %s" % String(_f["seal"]), 30, INK)
	_centred(disp, cy + 136, lines[3], 60, INK)
	_centred(body, cy + 196, PrintedPlate.KEEPSAKE, 30, INK)
	_wrap(body, Vector2(M, cy + 240), PrintedPlate.recipe() + " Her plate (lib/qfn.js), her pin map and checks, her name turtle and her colophon; the seal, the page and its type are ours.", 22, MUTED, w)


## A check's formula, short enough for its line (the first clause; Saturate's three in a word).
## The mark beside the plate: paper for its quiet zone, a dark square a module, whole pixels; and what it says.
func _draw_mark(body: Font) -> void:
	if mark.is_empty():
		return
	var n := int(mark["size"])
	var q := float(MARK_QUIET * MARK_PX)
	var side := float(n * MARK_PX)
	draw_rect(Rect2(mark_at - Vector2(q, q), Vector2(side + 2.0 * q, side + 2.0 * q)), Color.WHITE)
	for y in n:
		for x in n:
			if QrCode.dark(mark, x, y):
				draw_rect(Rect2(mark_at + Vector2(x * MARK_PX, y * MARK_PX), Vector2(MARK_PX, MARK_PX)), INK)
	_wrap(body, Vector2(mark_at.x - q, mark_at.y + side + q + 34.0),
		"Scan: the block, the LAU and the seal. Re-read the LAU at that block, write the read as below, and its SHA-256 must be the seal.",
		22, MUTED, side + 2.0 * q)


static func _formula(l: Dictionary) -> String:
	if String(l.get("key", "")) == "saturate":
		return "Charge, Chin, Element from the other pole"
	return String(l.get("formula", "")).split(";")[0]


func _text(font: Font, at: Vector2, t: String, fs: int, col: Color, width: float) -> void:
	var s := t
	if width > 0 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		while s.length() > 1 and font.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
			s = s.left(s.length() - 1)
		s += "…"
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _centred(font: Font, y: float, t: String, fs: int, col: Color) -> void:
	var wd := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2((size.x - wd) * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Words wrapped to `width`, from `at` downward (a line every 1.35 × fs).
func _wrap(font: Font, at: Vector2, t: String, fs: int, col: Color, width: float) -> void:
	draw_multiline_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, width, fs, -1, col)
