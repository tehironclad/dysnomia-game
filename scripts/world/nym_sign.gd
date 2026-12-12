class_name NymSign
extends Node3D
## Nym on the plaza (WP 26.8, LEARNINGS §162): the acronym game's round in the town. A sign on two posts carries the round's
## letters as lit tiles (libStrings' `RandomAcronym(7)` read AT the round's block, the same for everyone: `NymRead`), a bar
## of the blocks left, and beside it a board of the round's answers: each a room line "🔤 nym <round> <phrase>", judged by
## the libStrings' own `CheckAcronym` (✓ / ✗ / "—" unread), the first ✓ marked, newest at the bottom. Use opens the Nym
## panel to answer (the line goes through the chat bar's write path). Everything shown is read from the chain: unread is
## "—", never a guess. The sign, the tiles and where they stand are ours; the game's two functions are Maria's.

const AT := Vector2(-22.0, 44.0)   ## Core-relative: the Ssang rig's mirror, the vehicle pad between them
const REACH := 6.0
const REFRESH_S := 12.0
const SLOTS := Nym.LETTERS_MAX      ## up to six letters
const TILE := 1.15
const POST_H := 5.2
const ROWS := 6

var qing := ""
var now := {}                       ## NymRead.board_now: {head, rnd, letters, rows, covered}
var _tiles: Array = []              ## [{mesh, mat, label}]
var _info: Label3D
var _board: Label3D
var _bar: MeshInstance3D
var _bar_mat: StandardMaterial3D
var _t := REFRESH_S
var _busy := false
var _flash := 0.0
var _seen := 0
var preview := false                ## tools' stills: drawn from given values, nothing read


## Pure: the tiles' words for a round's letters ({state, letters?}): SLOTS strings, "" for a dark tile.
static func tile_text(letters: Dictionary) -> Array:
	var out: Array = []
	out.resize(SLOTS)
	out.fill("")
	var lt := String(letters.get("letters", "")) if String(letters.get("state", "")) == "read" else ""
	if lt == "":
		out[SLOTS / 2 - 1] = "—"
		return out
	var start := (SLOTS - lt.length()) / 2
	for i in lt.length():
		if start + i < SLOTS:
			out[start + i] = lt[i]
	return out


## Pure: the board's lines from Nym.board rows (the last ROWS; "—" when the room isn't read back to the round's start).
static func board_lines(rows: Array, covered: bool, letters_state: String) -> Array:
	if rows.is_empty():
		return ["None yet this round: be the first." if covered and letters_state == "read" else "— (the room's lines for this round aren't read yet)"]
	var out: Array = []
	for r in rows.slice(maxi(0, rows.size() - ROWS)):
		out.append("%s %s%s · %s" % [String(r["mark"]), "FIRST · " if bool(r["first"]) else "", String(r["phrase"]), String(r["who"])])
	return out


func build(height: float) -> void:
	name = "NymSign"
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#3a3346")
	iron.metallic = 0.6
	iron.roughness = 0.4
	var span := SLOTS * (TILE + 0.12) + 0.6
	for sx in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, POST_H, 0.24)
		post.mesh = pm
		post.material_override = iron
		post.position = Vector3(sx * span * 0.5, height + POST_H * 0.5, 0)
		add_child(post)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = pm.size
		cs.shape = bs
		cs.position = post.position
		body.add_child(cs)
		add_child(body)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span + 0.3, TILE + 0.5, 0.3)
	beam.mesh = bm
	beam.material_override = iron
	beam.position = Vector3(0, height + POST_H - 0.9, -0.05)
	add_child(beam)
	for i in SLOTS:
		var tile := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(TILE, TILE, 0.12)
		tile.mesh = tm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#1b1626")
		m.emission_enabled = true
		m.emission = NymPanel.GOLD
		m.emission_energy_multiplier = 0.0
		tile.material_override = m
		var x := (i - (SLOTS - 1) * 0.5) * (TILE + 0.12)
		tile.position = Vector3(x, height + POST_H - 0.9, 0.12)
		add_child(tile)
		var l := Label3D.new()
		l.font = DeepFieldTheme.display_font()
		l.font_size = 96
		l.pixel_size = 0.009
		l.outline_size = 12
		l.outline_modulate = Color(0, 0, 0, 0.9)
		l.modulate = Color("#fff3c4")
		l.position = Vector3(x, height + POST_H - 0.92, 0.2)
		add_child(l)
		_tiles.append({"mesh": tile, "mat": m, "label": l})
	var title := Label3D.new()
	title.font = DeepFieldTheme.display_font()
	title.font_size = 48
	title.pixel_size = 0.008
	title.outline_size = 10
	title.outline_modulate = Color(0, 0, 0, 0.85)
	title.modulate = NymPanel.GOLD
	title.text = "NYM · one word for each letter"
	title.position = Vector3(0, height + POST_H + 0.05, 0)
	add_child(title)
	_bar = MeshInstance3D.new()
	var barm := BoxMesh.new()
	barm.size = Vector3(1.0, 0.12, 0.06)
	_bar.mesh = barm
	_bar_mat = StandardMaterial3D.new()
	_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bar_mat.albedo_color = NymPanel.GOLD
	_bar.material_override = _bar_mat
	_bar.position = Vector3(0, height + POST_H - 1.75, 0.12)
	add_child(_bar)
	_info = Label3D.new()
	_info.font = DeepFieldTheme.mono_font()
	_info.font_size = 34
	_info.pixel_size = 0.0085
	_info.outline_size = 8
	_info.outline_modulate = Color(0, 0, 0, 0.85)
	_info.modulate = Color("#e8e2ff")
	_info.position = Vector3(0, height + POST_H - 2.1, 0.12)
	add_child(_info)
	# The board beside it: a slate on its own legs, the answers in a column.
	var slate := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(4.6, 2.6, 0.12)
	slate.mesh = sm
	var slate_m := StandardMaterial3D.new()
	slate_m.albedo_color = Color("#14111c")
	slate_m.emission_enabled = true
	slate_m.emission = Color("#2b2140")
	slate_m.emission_energy_multiplier = 0.5
	slate.material_override = slate_m
	var bx := span * 0.5 + 3.0
	slate.position = Vector3(bx, height + 2.2, 0.6)
	slate.rotation.y = -0.35
	add_child(slate)
	_board = Label3D.new()
	_board.font = DeepFieldTheme.mono_font()
	_board.font_size = 32
	_board.pixel_size = 0.0055
	_board.outline_size = 6
	_board.outline_modulate = Color(0, 0, 0, 0.85)
	_board.modulate = Color("#f4f0ff")
	_board.width = 760.0
	_board.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_board.position = slate.position + Vector3(-2.1, 1.1, 0.08).rotated(Vector3.UP, -0.35)  # a left/top label starts at its position
	_board.rotation.y = -0.35
	add_child(_board)
	show_now({})


## Draws a round ({} = nothing read yet).
func show_now(n: Dictionary) -> void:
	now = n
	var lt: Dictionary = n.get("letters", {})
	var words := tile_text(lt)
	for i in SLOTS:
		var t: Dictionary = _tiles[i]
		(t["label"] as Label3D).text = words[i]
		(t["mat"] as StandardMaterial3D).emission_energy_multiplier = 1.2 if words[i] != "" and words[i] != "—" else 0.05
	var rnd := int(n.get("rnd", -1))
	var head := int(n.get("head", -1))
	var left := Nym.blocks_left(rnd, head)
	_bar.scale.x = maxf(0.001, float(left) / Nym.ROUND_BLOCKS * (SLOTS * (TILE + 0.12)))
	match String(lt.get("state", "")):
		"read":
			_info.text = "round %s · %s" % [TokenFormat.group(str(rnd)), ("≈ %d min left" % maxi(1, left * 10 / 60)) if left > 0 else "over: new letters at block %s" % TokenFormat.group(str(rnd + Nym.ROUND_BLOCKS))]
		"reverts":
			_info.text = "the libStrings refused at block %s: no letters this round (—)" % TokenFormat.group(str(rnd))
		_:
			_info.text = "the round's letters: — (not read yet)" if rnd > 0 or n.is_empty() else "the chain's head isn't read: no round (—)"
	var rows: Array = n.get("rows", [])
	_board.text = "THE ROUND'S ANSWERS (room lines; the contract judges)\n" + "\n".join(board_lines(rows, bool(n.get("covered", false)), String(lt.get("state", ""))))
	if rows.size() > _seen and _seen > 0:
		_flash = 2.0  # a new answer came in
	_seen = rows.size()


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	for t in _tiles:
		var m: StandardMaterial3D = t["mat"]
		if m.emission_energy_multiplier > 0.1:
			m.emission_energy_multiplier = 1.2 + 1.5 * clampf(_flash, 0.0, 1.0) * (0.5 + 0.5 * sin(_flash * 14.0))
	if preview:
		return
	_t += delta
	if _t >= REFRESH_S and not _busy:
		_t = 0.0
		_read()


func _read() -> void:
	var feed: RoomFeed = ChatFeed.current if ChatFeed.current != null and ChatFeed.current.qing == qing else null
	if feed == null:
		return  # the town's room isn't open here: nothing to read its answers from
	_busy = true
	var n: Dictionary = await NymRead.board_now(feed, now)
	_busy = false
	if is_inside_tree():
		show_now(n)
