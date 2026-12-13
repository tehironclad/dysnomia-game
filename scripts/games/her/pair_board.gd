class_name PairBoard
extends Node3D
## A board on the wall of a game for two (WP 27.2, LEARNINGS §165): this season's best pairs at this game and variant
## (PairRecords, kept by the game server from results its own replays reached), live pairs and pairs with a ghost apart.
## Names are the chain's for each wallet (Net.names). States are said: offline or an older server = "—" with why; reading;
## "none yet this season". The season is Season.index of the head block this machine read. Read when it enters the tree,
## a minute apart while it is in view, and soon after a run here ends (group "pair_board": `refresh_soon`).

const PIX := 0.0048
const EVERY_S := 60.0
const ROWS := 3

var w := 3.0              ## the board's size (m)
var h := 2.4
var game := ""
var v := 0
var title := ""
var _text: Label3D
var _foot: Label3D
var _busy := false
var _at := -1e9
var state := {}           ## the last answer (PairRecords.clean_answer) or {error}


## A board for (game, variant), standing at `local` in `parent`, turned to face `eye` (both in the parent's space).
static func hang(parent: Node3D, p_game: String, p_v: int, p_title: String, local: Vector3, eye: Vector3,
		size := Vector2(3.0, 2.4)) -> PairBoard:
	var b := PairBoard.new()
	b.w = size.x
	b.h = size.y
	b.game = p_game
	b.v = p_v
	b.title = p_title
	b.position = local
	var d := Vector2(eye.x - local.x, eye.z - local.z)
	b.rotation.y = atan2(d.x, d.y)  # local +Z (the board's face) toward the eye, upright
	parent.add_child(b)
	return b


func _ready() -> void:
	add_to_group("pair_board")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.035, 0.05)
	dark.roughness = 0.6
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.55, 0.32, 0.18)
	frame.metallic = 0.85
	frame.roughness = 0.35
	NothingStations._box(self, Vector3(w + 0.16, h + 0.16, 0.05), Vector3(0, 0, -0.03), frame)
	NothingStations._box(self, Vector3(w, h, 0.06), Vector3.ZERO, dark)
	_text = _label(26, Color("#ffd27a"), Vector3(-w * 0.5 + 0.12, h * 0.5 - 0.12, 0.05))
	_foot = _label(17, Color(0.7, 0.75, 0.85), Vector3(-w * 0.5 + 0.12, -h * 0.5 + 0.3, 0.05))
	_show()
	refresh()


func _label(size: int, c: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = PIX
	l.modulate = c
	l.outline_size = 5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.position = at
	l.width = (w - 0.24) / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l


func _process(_d: float) -> void:
	if Time.get_ticks_msec() / 1000.0 - _at > EVERY_S and is_visible_in_tree():
		refresh()


func refresh_soon() -> void:
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree():
		refresh()


func refresh() -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	_at = Time.get_ticks_msec() / 1000.0
	var net := get_node_or_null("/root/Net")
	if net == null or not net.is_online():
		state = {"error": "offline: the records for two live on the game server"}
	elif not net.client.features.has("pairs"):
		state = {"error": "this game server keeps no records for two yet"}
	else:
		var head: int = Chain.head_block if Chain.head_block > 0 else await Chain.refresh_head()
		if head <= 0:
			state = {"error": "the chain's head couldn't be read (the season)"}
		else:
			var ans: Dictionary = await net.top(PairRecords.board_id(game, v, Season.index(head)), ROWS)
			var c := PairRecords.clean_answer(ans) if ans.get("ok", false) else {}
			state = c if not c.is_empty() else {"error": String(ans.get("error", "—"))}
	_busy = false
	if is_inside_tree():
		_show()


## Pure: the board's text from an answer (`name`: wallet → the name shown).
static func text_of(p_title: String, p_game: String, s: Dictionary, name: Callable) -> String:
	var out := "BEST PAIRS%s\n" % ((" · " + p_title) if p_title != "" else "")
	if s.is_empty():
		return out + "\nreading the game server…"
	if s.has("error"):
		return out + "\n—  " + String(s["error"])
	out = "BEST PAIRS · SEASON %d%s\n" % [int(s["season"]), (" · " + p_title) if p_title != "" else ""]
	for kind in PairRecords.KINDS:
		out += "\n" + ("TOGETHER" if kind == "live" else "WITH A GHOST") + "\n"
		var rows: Array = s.get(kind, [])
		if rows.is_empty():
			out += "  none yet this season\n"
		for r in rows.slice(0, ROWS):
			out += "  " + PairRecords.row_words(p_game, r, name) + "\n"
	return out


func _show() -> void:
	var net := get_node_or_null("/root/Net")
	var name := func(w: String) -> String:
		return String(net.names.display(w)) if net and net.names else NetMatch.short(w)
	_text.text = text_of(title.to_upper(), game, state, name)
	_foot.text = "The game server's word: runs its own replay reached. Nothing on chain." if not state.has("error") else ""
