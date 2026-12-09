extends PlaceBase
## Her bear arena (WP 17.3, LEARNINGS §104): her tournament as a room of the town, behind the territory's ArenaFront.
##
## Hers: her `teddy_bear_tournament_3d.html`: "TOURNAMENT BRACKET · STAGE A", the bears two at a time in the ring
## ("Initiate Arena Match", "Next Tournament Stage"), her ARENA LOG; her five Court bears (AuncientCourt.BEARS), her plush
## (TeddyBear). Ours, and real: the bracket is BearTournament's (the bars here at one block, the block's hash, the Bars Duel's
## rule), drawn at the stage desk (TournamentPanel) from what the chain holds; the bouts are played out in the ring (the
## winner's floors beat the loser's: the punches are theatre, the result is the read); the posted brackets (🧸 room lines) are
## each replayed from the chain on the board by the door. Nothing is paid, minted or claimed.

const AMBER := Color("#f6a04d")
const CANVAS := Color("#e9dcc4")
const RED := Color("#ef4444")

const HALF_W := 10.0
const BACK_Z := -12.0
const FRONT_Z := 8.0
const HEIGHT := 7.0
const RING_C := Vector3(0.0, 0.0, -3.4)
const RING_W := 6.0
const RING_Y := 0.62
const SEAT_X := 5.0
const DESK_AT := Vector3(3.4, 0.0, 3.6)
const DESK_REACH := 2.0
const RULE := "──────────"  ## under a board's heading (Label3D drops blank lines)

var territory: Dictionary = {}
var qing := ""
var res := {}               ## the last draw (TournamentRead.draw_now)
var replays: Array = []     ## [{line, state, rp}] the room's 🧸 lines, oldest first
var bears := {}             ## entrant id → {avatar, tag, seat, card, kind, out}
var _boards := {}           ## column Label3Ds: "r0".."r3", "champ", "log", "posted", "head"
var _banner: Label3D
var _log: Array = []
var _panel: TournamentPanel
var _spot := ""
var _playing := false
var _replaying := false
var _seen := {}
var _auto := ""             ## --arena=draw|play|panel (tools/screenshot.gd)
var _ring_light: SpotLight3D
var _freeze := -1           ## --arena-freeze=N: hold the Nth bout (1-based) mid-punch (PREVIEW shots)
var _bout_n := 0


func _ready() -> void:
	floor_y = 0.0
	_load_territory()
	_environment()
	_hall()
	_ring()
	_desk()
	_build_boards()
	exit_at = Vector3(0.0, 0.0, FRONT_Z - 1.2)
	setup_player(Vector3(0.0, 0.1, FRONT_Z - 3.6), 0.0)
	add_door("slide", 2.0, 2.9, Vector3(0.0, 0.0, FRONT_Z - 0.05), AMBER)
	exit_radius = 1.8
	setup_hud("HER BEAR ARENA")
	info_label.text = "Her tournament: up to eight bears, one bracket, settled by the bars here. The stage desk draws it."
	setup_chat("room", territory)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--arena="):
			_auto = a.substr(8)
		elif a.begins_with("--arena-freeze="):
			_freeze = int(a.substr(15))
	_seat_house()
	_draw_boards()
	_apply_view()
	if _auto != "":
		_auto_run.call_deferred()


func _load_territory() -> void:
	var addr := GameManager.territory_address
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			addr = a.substr(7)
	territory = Registry.get_territory(addr)
	if territory.is_empty():
		territory = Registry.all()[0] if Registry.count() > 0 else {}
	qing = String(territory.get("address", "")).to_lower()
	GameManager.territory_address = qing
	GameManager.territory_name = String(territory.get("name", ""))


# --- The hall ----------------------------------------------------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.04, 0.025, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.7, 0.62)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-62, 30, 0)
	key.light_energy = 0.25
	add_child(key)
	Config.register_scene(e, key)
	_ring_light = SpotLight3D.new()  # the stage light straight down on the ring
	_ring_light.position = RING_C + Vector3(0.0, HEIGHT - 0.4, 0.0)
	_ring_light.rotation_degrees = Vector3(-90, 0, 0)
	_ring_light.spot_range = HEIGHT + 1.0
	_ring_light.spot_angle = 34.0
	_ring_light.light_energy = 6.0
	_ring_light.light_color = Color(1.0, 0.9, 0.75)
	add_child(_ring_light)
	for at in [Vector3(-6.5, HEIGHT - 0.6, -7.0), Vector3(6.5, HEIGHT - 0.6, -7.0), Vector3(-6.0, HEIGHT - 0.6, 3.5),
			Vector3(6.0, HEIGHT - 0.6, 3.5)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 11.0
		l.light_energy = 0.9
		l.light_color = Color(1.0, 0.82, 0.66)
		add_child(l)


func _hall() -> void:
	var depth := FRONT_Z - BACK_Z
	var mid_z := (FRONT_Z + BACK_Z) * 0.5
	GamesPlace.box(self, Vector3(HALF_W * 2.0, 0.2, depth), Vector3(0, -0.1, mid_z), GamesPlace.mat(Color(0.12, 0.07, 0.06), 0.55, 0.1), true)
	var wall := GamesPlace.mat(Color(0.2, 0.11, 0.09), 0.85)
	var wains := GamesPlace.mat(Color(0.32, 0.16, 0.1), 0.6, 0.15)
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(0.2, HEIGHT, depth), Vector3(sx * (HALF_W + 0.1), HEIGHT * 0.5, mid_z), wall, true)
		GamesPlace.box(self, Vector3(0.06, 1.2, depth), Vector3(sx * (HALF_W - 0.03), 0.6, mid_z), wains)
		GamesPlace.box(self, Vector3(0.05, 0.05, depth), Vector3(sx * (HALF_W - 0.05), 1.22, mid_z), GamesPlace.glow(AMBER, 1.0))
	GamesPlace.box(self, Vector3(HALF_W * 2.0, HEIGHT, 0.2), Vector3(0, HEIGHT * 0.5, BACK_Z - 0.1), wall, true)
	var side_w := HALF_W - 1.1
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(side_w, HEIGHT, 0.2), Vector3(sx * (1.1 + side_w * 0.5), HEIGHT * 0.5, FRONT_Z + 0.1), wall, true)
	GamesPlace.box(self, Vector3(2.2, HEIGHT - 3.0, 0.2), Vector3(0, 3.0 + (HEIGHT - 3.0) * 0.5, FRONT_Z + 0.1), wall, true)
	GamesPlace.box(self, Vector3(HALF_W * 2.0, 0.2, depth), Vector3(0, HEIGHT + 0.1, mid_z), GamesPlace.mat(Color(0.1, 0.06, 0.06), 0.9))
	# A lit lane from the door to the ring.
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(0.05, 0.012, FRONT_Z - (RING_C.z + RING_W * 0.5 + 0.6)), Vector3(sx * 1.1, 0.006,
			(FRONT_Z + RING_C.z + RING_W * 0.5 + 0.6) * 0.5), GamesPlace.glow(AMBER, 0.8))


## Her ring: an apron the bears hop onto (solid: the player watches from the floor), a canvas, four corner posts in her
## Court's colours, three red ropes a side, the Judge's red at the turnbuckles; her "STAGE A" on the apron's face.
func _ring() -> void:
	var c := RING_C
	GamesPlace.box(self, Vector3(RING_W + 0.8, RING_Y, RING_W + 0.8), c + Vector3(0, RING_Y * 0.5, 0), GamesPlace.mat(Color(0.18, 0.08, 0.06), 0.6, 0.1), true)
	GamesPlace.box(self, Vector3(RING_W, 0.05, RING_W), c + Vector3(0, RING_Y + 0.02, 0), GamesPlace.mat(CANVAS, 0.85))
	GamesPlace.box(self, Vector3(RING_W * 0.34, 0.012, RING_W * 0.34), c + Vector3(0, RING_Y + 0.05, 0), GamesPlace.glow(AMBER, 0.5))
	var h := RING_W * 0.5
	var corners := [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]
	for i in 4:
		var p: Vector2 = corners[i]
		var col := Color(String(AuncientCourt.BEARS[i]["color"]))
		GamesPlace.box(self, Vector3(0.16, 1.5, 0.16), c + Vector3(p.x, RING_Y + 0.75, p.y), GamesPlace.mat(col.darkened(0.3), 0.4, 0.4))
		GamesPlace.box(self, Vector3(0.22, 0.12, 0.22), c + Vector3(p.x, RING_Y + 1.52, p.y), GamesPlace.glow(col, 1.4))
	var rope := GamesPlace.glow(RED, 0.45)
	for k in 3:
		var y := RING_Y + 0.5 + 0.38 * k
		for s in 4:
			var a: Vector2 = corners[s]
			var b: Vector2 = corners[(s + 1) % 4]
			var mid := (a + b) * 0.5
			var horiz := absf(a.y - b.y) < 0.01
			GamesPlace.box(self, Vector3(RING_W if horiz else 0.03, 0.03, 0.03 if horiz else RING_W), c + Vector3(mid.x, y, mid.y), rope)
	var face := _label("STAGE A", 120, c + Vector3(0, RING_Y * 0.5, h + 0.42), AMBER.lerp(Color.WHITE, 0.3), true)
	face.pixel_size = 0.0026
	_banner = _label("", 54, c + Vector3(0, 2.95, 0), Color("#ffd9a8"), true)
	_banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_banner.pixel_size = 0.0046


## The stage desk by the lane: Use there opens the bracket (TournamentPanel).
func _desk() -> void:
	var wood := GamesPlace.mat(Color(0.26, 0.13, 0.08), 0.55, 0.1)
	GamesPlace.box(self, Vector3(1.6, 1.05, 0.7), DESK_AT + Vector3(0, 0.525, 0), wood, true)
	GamesPlace.box(self, Vector3(1.7, 0.06, 0.8), DESK_AT + Vector3(0, 1.08, 0), GamesPlace.mat(Color(0.1, 0.06, 0.05), 0.3, 0.4))
	GamesPlace.box(self, Vector3(1.5, 0.05, 0.05), DESK_AT + Vector3(0, 1.12, 0.36), GamesPlace.glow(AMBER, 1.6))
	var sign := _label("STAGE DESK\nthe bracket", 40, DESK_AT + Vector3(0, 1.55, 0.0), AMBER.lerp(Color.WHITE, 0.35), true)
	sign.pixel_size = 0.004
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _build_boards() -> void:
	# The back wall: her bracket, one column a round, and the champion.
	var dark := GamesPlace.mat(Color(0.06, 0.035, 0.035), 0.7)
	GamesPlace.box(self, Vector3(17.0, 4.6, 0.08), Vector3(0, 4.1, BACK_Z + 0.06), dark)
	GamesPlace.box(self, Vector3(17.1, 0.05, 0.1), Vector3(0, 6.42, BACK_Z + 0.08), GamesPlace.glow(AMBER, 1.4))
	GamesPlace.box(self, Vector3(17.1, 0.05, 0.1), Vector3(0, 1.78, BACK_Z + 0.08), GamesPlace.glow(AMBER, 1.4))
	_boards["head"] = _board_label(Vector3(-8.1, 6.3, BACK_Z + 0.12), 0.0, 40, AMBER.lerp(Color.WHITE, 0.3), true)
	for i in 4:
		_boards["r%d" % i] = _board_label(Vector3(-8.1 + i * 4.1, 5.95, BACK_Z + 0.12), 0.0, 38, Color("#f3e6d6"))
	# The right wall: her ARENA LOG. The left wall, by the door: the posted brackets, each replayed.
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(0.08, 3.6, 7.6), Vector3(sx * (HALF_W - 0.06), 3.5, -1.2), dark)
	# Turned to face the hall, a board's text runs toward the door (right wall) or toward the back (left wall).
	_boards["log"] = _board_label(Vector3(HALF_W - 0.14, 5.1, -4.75), -90.0, 28, Color("#ffd9a8"))
	_boards["posted"] = _board_label(Vector3(-HALF_W + 0.14, 5.1, 2.35), 90.0, 28, Color("#d9f0ff"))


## A board's text: a left-aligned Label3D starting at `at` (its top-left), turned `yaw` degrees.
func _board_label(at: Vector3, yaw: float, size: int, col: Color, display := false) -> Label3D:
	var l := _label("", size, at, col, display)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.pixel_size = 0.0058 if size < 34 else (0.006 if size <= 38 else 0.0062)
	l.rotation_degrees.y = yaw
	return l


func _label(text: String, size: int, at: Vector3, col: Color, display := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.display_font() if display else DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = col
	l.outline_size = 10
	l.outline_modulate = Color(0.05, 0.02, 0.02, 0.9)
	l.position = at
	add_child(l)
	return l


# --- The bears ---------------------------------------------------------------------------------------------------------

## Seat i of eight: four a side of the ring, facing it.
static func seat_at(i: int) -> Vector3:
	var side := -1.0 if i < 4 else 1.0
	return Vector3(side * SEAT_X, 0.0, RING_C.z - 2.7 + (i % 4) * 1.8)


## Before a draw: her Court in seats 0…4 with Dysnomia's cards (the shipped snapshot), or nobody when none ships.
func _seat_house() -> void:
	var h := TournamentRead.house()
	var field: Array = []
	for b in h["bears"]:
		field.append(b)
	_seat(field)


func _seat(field: Array) -> void:
	for id in bears:
		var b: Dictionary = bears[id]
		(b["avatar"] as Node).queue_free()
		(b["tag"] as Node).queue_free()
	bears = {}
	for i in field.size():
		var e: Dictionary = field[i]
		var av := HumanAvatar.new()
		av.chip = true
		av.civilian = true
		var at := seat_at(i)
		av.position = at
		av.rotation.y = PI * 0.5 if at.x < 0.0 else -PI * 0.5  # facing the ring
		add_child(av)
		if String(e.get("kind", "")) == "house":
			av.set_tardigrade(TeddyBear.plain(Color(String(e["color"]))))
		else:
			var w := String(e.get("wallet", e.get("id", "")))
			av.set_tardigrade(TeddyBear.plain(Color("#9b7b62")))  # her plush, until this wallet's LAU curve is read
			if w.length() == 42:
				av.want_tardigrade(w)
		var tag := _label("", 26, at + Vector3(0, 1.95 + (0.5 if i % 2 == 1 else 0.0), 0), Color(String(e.get("color", "#d9f0ff"))).lerp(Color.WHITE, 0.35))  # staggered: neighbours' tags never overlap
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.pixel_size = 0.0045
		tag.text = "%s\nRAVEN %d · EAGLE %d" % [String(e["name"]), int(e["card"]["floors"][0]), int(e["card"]["floors"][1])]
		bears[String(e["id"])] = {"avatar": av, "tag": tag, "seat": at, "card": e["card"], "kind": e.get("kind", ""), "out": false,
			"name": String(e["name"]), "tag_y": tag.position.y}


# --- Boards ------------------------------------------------------------------------------------------------------------

func _draw_boards() -> void:
	var cols := board_columns(res)
	(_boards["head"] as Label3D).text = String(cols["head"])
	for i in 4:
		(_boards["r%d" % i] as Label3D).text = String(cols["rounds"][i]) if i < cols["rounds"].size() else ""
	(_boards["log"] as Label3D).text = "ARENA LOG\n" + RULE + "\n" + ("\n".join(_log.slice(maxi(0, _log.size() - 12))) if not _log.is_empty() \
		else "No bout yet. The stage desk\ndraws the bracket.")
	(_boards["posted"] as Label3D).text = posted_board(replays)


## Pure: the back wall's text: a head line and one column a round (the last column the champion). Names cut to 16 chars.
static func board_columns(r: Dictionary) -> Dictionary:
	if not bool(r.get("ok", false)):
		var why := String(r.get("why", ""))
		return {"head": "TOURNAMENT BRACKET · STAGE A", "rounds": ["Not drawn yet.\n" + RULE + "\nThe stage desk reads the bars\nhere at one block; its hash\nseeds the draw." if why == ""
			else "Not drawn:\n" + _wrap(why, 30)]}
	var t: Dictionary = r["t"]
	var by_id := {}
	for e in r["field"]:
		by_id[String(e["id"])] = e
	var nm := func(id: String) -> String:
		if id == BearTournament.BYE:
			return "(bye)"
		return _cut(String(by_id[id]["name"]) if by_id.has(id) else BearTournament.short(id), 16)
	var rounds: Array = t["rounds"]
	var out: Array = []
	for i in rounds.size():
		var s := BearTournament.round_name(i, rounds.size()) + "\n" + RULE + "\n"  # Label3D drops blank lines: a rule, a dot
		for bt in rounds[i]:
			if String(bt["how"]) == "bye":
				s += "▶ %s · a bye\n·\n" % nm.call(String(bt["winner"]))
				continue
			var wa := "▶ " if String(bt["winner"]) == String(bt["a"]) else "  "
			var wb := "▶ " if String(bt["winner"]) == String(bt["b"]) else "  "
			s += "%s%s\n%s%s\n  %s %d–%d\n·\n" % [wa, nm.call(String(bt["a"])), wb, nm.call(String(bt["b"])),
				BarDeck.STATS[int(bt["stat"])], int(bt["fa"]), int(bt["fb"])]
		out.append(s.trim_suffix("·\n").strip_edges(false, true))
	if out.size() < 4:
		out.append("CHAMPION\n" + RULE + "\n" + String(nm.call(String(t["champion"]))))
	else:
		out[3] = String(out[3]) + "CHAMPION · " + String(nm.call(String(t["champion"])))
	return {"head": "TOURNAMENT BRACKET · STAGE A · block %s · hash %s…" % [TokenFormat.group(str(int(t["block"]))), String(t["hash"]).left(10)],
		"rounds": out}


## Pure: the door-side board, the room's posted brackets as this machine replayed them.
static func posted_board(rs: Array) -> String:
	var s := "POSTED HERE · replayed from the chain\n" + RULE + "\n"
	if rs.is_empty():
		return s + "No bracket posted in this room yet.\nDraw one at the stage desk and\npost it: anyone can replay it."
	for x in rs.slice(maxi(0, rs.size() - 7)):
		var l: Dictionary = x["line"]
		var p := BearTournament.parse(String(l.get("text", "")))
		var mark := "…"
		var why := "replaying"
		match String(x.get("state", "")):
			"ok":
				var ok := bool(x["rp"].get("champion_ok", false))
				mark = "✓" if ok else "✗"
				why = "the same champion" if ok else _cut(String(x["rp"].get("why", "")), 64)
			"failed":
				mark = "—"
				why = _cut(String(x["rp"].get("why", "—")), 64)
		s += "%s block %s · %d bears · %s\n   %s\n" % [mark, TokenFormat.group(str(int(l.get("block", -1)))), p.get("ids", []).size(),
			String(p.get("champion", "?")), why]
	return s


static func _cut(s: String, n: int) -> String:
	return s if s.length() <= n else s.left(n - 1) + "…"


static func _wrap(s: String, n: int) -> String:
	var out := ""
	var line := ""
	for w in s.split(" "):
		if line.length() + w.length() + 1 > n and line != "":
			out += line + "\n"
			line = ""
		line += ("" if line == "" else " ") + w
	return out + line


# --- The room's lines: every posted bracket replayed ---------------------------------------------------------------------

func on_lines(lines: Array, _fresh: Array) -> void:
	for l in lines:
		if not ChatLines.is_chain_shaped(l) or not String(l.get("text", "")).strip_edges().begins_with(BearTournament.MARK + " bears"):
			continue
		var k := ChatLines.key(l)
		if _seen.has(k):
			continue
		_seen[k] = true
		replays.append({"line": l, "state": "reading", "rp": {}})
	replays.sort_custom(func(a, b): return int(a["line"].get("block", -1)) < int(b["line"].get("block", -1)))
	_draw_boards()
	_replay_next()


func _replay_next() -> void:
	if _replaying:
		return
	for x in replays:
		if String(x["state"]) != "reading":
			continue
		_replaying = true
		var l: Dictionary = x["line"]
		var extra: Array = [String(l.get("wallet", ""))]
		var rp: Dictionary = await TournamentRead.replay_line(String(l.get("text", "")), qing, String(territory.get("name", "")),
			TournamentRead.known_wallets(extra), {}, int(l.get("block", -1)))
		_replaying = false
		if not is_inside_tree():
			return
		x["rp"] = rp
		x["state"] = "ok" if bool(rp.get("ok", false)) else "failed"
		_draw_boards()
		if _panel and is_instance_valid(_panel):
			_panel.refresh()
		_replay_next()
		return


# --- Playing a bracket out in the ring ---------------------------------------------------------------------------------

func _on_drawn(r: Dictionary) -> void:
	res = r
	_log = []
	if bool(r.get("ok", false)):
		_seat(r["field"])
		for o in r.get("out", []):
			_log.append("%s sits out: %s" % [BearTournament.short(String(o["wallet"])), _cut(String(o["why"]), 40)])
	_draw_boards()


func _play_out(r: Dictionary) -> void:
	if _playing or not bool(r.get("ok", false)):
		return
	if r != res:
		_on_drawn(r)
	_playing = true
	if _panel and is_instance_valid(_panel):
		_panel.close()
	_log = []
	for id in bears:
		_reset_bear(id)
	var t: Dictionary = r["t"]
	var by_id := {}
	for e in r["field"]:
		by_id[String(e["id"])] = e
	var rounds: Array = t["rounds"]
	for i in rounds.size():
		var rn := BearTournament.round_name(i, rounds.size())
		_log.append("— %s —" % rn)
		_draw_boards()
		for bt in rounds[i]:
			if not is_inside_tree():
				return
			await _bout(bt, by_id, rn)
			if _freeze > 0 and _bout_n >= _freeze:
				return  # PREVIEW: held mid-bout
	var champ := String(t["champion"])
	if bears.has(champ) and is_inside_tree():
		var av: HumanAvatar = bears[champ]["avatar"]
		await _walk(av, RING_C + Vector3(0, RING_Y, 0), 1.4)
		av.rotation.y = 0.0
		av.hold_clip = "Dance"
		_banner.text = "CHAMPION\n%s" % String(bears[champ]["name"])
		_log.append("CHAMPION · %s" % String(bears[champ]["name"]))
		_ring_light.light_color = Color(1.0, 0.82, 0.45)
		_draw_boards()
	_playing = false


## One bout: both walk into the ring, face off under the stat, the winner's jab, the loser's fall (the result is the
## bracket's: the higher floors, then the exact bars, then the other stat, then the hash), and back to their corners.
func _bout(bt: Dictionary, by_id: Dictionary, rn: String) -> void:
	var line := BearTournament.bout_text(bt, by_id)
	if String(bt["how"]) == "bye":
		_log.append(_cut(line, 68))
		_draw_boards()
		await get_tree().create_timer(0.6).timeout
		return
	var a := String(bt["a"])
	var b := String(bt["b"])
	if not (bears.has(a) and bears.has(b)):
		return
	var w := String(bt["winner"])
	var l := b if w == a else a
	var av_a: HumanAvatar = bears[a]["avatar"]
	var av_b: HumanAvatar = bears[b]["avatar"]
	var stat := String(BarDeck.STATS[int(bt["stat"])])
	_banner.text = "%s\n%s  vs  %s" % [rn, _cut(String(bears[a]["name"]), 14), _cut(String(bears[b]["name"]), 14)]
	_walk(av_a, RING_C + Vector3(-1.0, RING_Y, 0.0), 1.3)
	await _walk(av_b, RING_C + Vector3(1.0, RING_Y, 0.0), 1.3)
	av_a.rotation.y = PI * 0.5
	av_b.rotation.y = -PI * 0.5
	_banner.text = "%s\n%s %d  ·  %d %s" % [rn, stat, int(bt["fa"]), int(bt["fb"]), stat]
	await get_tree().create_timer(0.8).timeout
	var avw: HumanAvatar = bears[w]["avatar"]
	var avl: HumanAvatar = bears[l]["avatar"]
	avw.react("Punch_Jab", 1.2)
	await get_tree().create_timer(0.35).timeout
	avl.react("Hit_Chest", 1.2)
	_bout_n += 1
	if _bout_n == _freeze:  # PREVIEW: hold this moment for the shot
		return
	await get_tree().create_timer(0.55).timeout
	avw.react("Punch_Cross", 1.1)
	await get_tree().create_timer(0.3).timeout
	avl.react("Death01", 1.0)
	avw.react("")
	_banner.text = "%s\n%s · %s" % [rn, _cut(String(bears[w]["name"]), 16), String(BearTournament.HOW[String(bt["how"])])]
	_log.append(_cut(line, 68))
	_draw_boards()
	await get_tree().create_timer(1.5).timeout
	avl.react("")
	bears[l]["out"] = true
	avl.modulate_grey(true)
	_walk(avw, bears[w]["seat"], 1.3)
	await _walk(avl, bears[l]["seat"], 1.5)
	avl.hold_clip = "Sitting_Idle"
	_face_ring(w)
	_face_ring(l)


func _reset_bear(id: String) -> void:
	var b: Dictionary = bears[id]
	var av: HumanAvatar = b["avatar"]
	av.position = b["seat"]
	av.hold_clip = ""
	av.react("")
	av.modulate_grey(false)
	b["out"] = false
	_face_ring(id)
	_banner.text = ""
	_ring_light.light_color = Color(1.0, 0.9, 0.75)


func _face_ring(id: String) -> void:
	var av: HumanAvatar = bears[id]["avatar"]
	av.rotation.y = PI * 0.5 if float(bears[id]["seat"].x) < 0.0 else -PI * 0.5


## Walks `av` to `to` over `dur` seconds (the walk clip from its velocity); a hop up or down the apron on the way.
func _walk(av: HumanAvatar, to: Vector3, dur: float) -> void:
	var from := av.position
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if d.length() < 0.02:
		return
	av.hold_clip = ""
	av.rotation.y = atan2(d.x, d.z)
	var vel := d / dur
	var tw := create_tween()
	tw.tween_method(func(f: float):
		if not is_instance_valid(av):
			return
		var p := from.lerp(to, f)
		p.y = lerpf(from.y, to.y, clampf((f - 0.55) / 0.2, 0.0, 1.0)) if to.y > from.y else lerpf(from.y, to.y, clampf((f - 0.25) / 0.2, 0.0, 1.0))
		av.position = p
		av.update_movement(vel, true, false), 0.0, 1.0, dur)
	await tw.finished
	if is_instance_valid(av):
		av.update_movement(Vector3.ZERO, true, false)


# --- Use: the stage desk -----------------------------------------------------------------------------------------------

## The players here, their bears asked for ahead of the draw (WP 18.3): TardigradeBook reads each wallet's LAU curve
## (one Multicall each) while you walk to the desk, so a drawn bear wears its own curve from the start, not her plain
## plush until its read lands. Only wallets the game server says are here, and yours; nothing is guessed.
const PREFETCH_S := 8.0
var _prefetch_t := PREFETCH_S


func _prefetch_bears(delta: float) -> void:
	_prefetch_t += delta
	if _prefetch_t < PREFETCH_S:
		return
	_prefetch_t = 0.0
	for w in TournamentRead.present_wallets():
		TardigradeBook.request(String(w))  # reads only what it hasn't (or whose read has aged): its own cache decides


func _process(delta: float) -> void:
	super._process(delta)
	_prefetch_bears(delta)
	_offer_spot()
	for id in bears:  # each tag rides over its bear (into the ring and back)
		var b: Dictionary = bears[id]
		var av: Node3D = b["avatar"]
		if is_instance_valid(av):
			var tag: Label3D = b["tag"]
			tag.position = av.position + Vector3(0.0, float(b["tag_y"]), 0.0)
			tag.visible = av.position.y < RING_Y * 0.5  # up in the ring the banner names them


func _offer_spot() -> void:
	if player == null or _near_exit or chat_ctl == null or chat_ctl.is_open() or DoorSequence.active_in(self):
		_spot = "" if _near_exit else _spot
		return
	var p := player.global_position
	var s := "desk" if Vector2(p.x - DESK_AT.x, p.z - DESK_AT.z).length() < DESK_REACH else ""
	if s == _spot:
		return
	_spot = s
	PromptFade.set_text(prompt_label, ("%s  the stage desk: draw her bracket from the bars here, play it, post it" % ControlsHelp.key_of("interact")) if s != "" else "")


func panel_open() -> bool:
	return super.panel_open() or (_panel != null and is_instance_valid(_panel))


## The console (WP 17.5): the stage desk, where the bracket is drawn.
func library_spot(spot: String) -> Dictionary:
	if spot == "desk":
		return {"at": DESK_AT + Vector3(0, 0, 1.3), "near": 0.7, "act": open_desk}
	return {}


func open_desk() -> void:
	if _panel and is_instance_valid(_panel):
		return
	_panel = TournamentPanel.new()
	add_child(_panel)
	_panel.setup(qing, String(territory.get("name", "")), replays, res)
	_panel.play_requested.connect(func(r): _play_out(r))
	_panel.drawn.connect(_on_drawn)
	_panel.closed.connect(func():
		_panel = null
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		player.process_mode = Node.PROCESS_MODE_INHERIT)
	player.process_mode = Node.PROCESS_MODE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _spot == "desk" and not _near_exit and not panel_open() \
			and chat_ctl != null and not chat_ctl.is_open() and not DoorSequence.active_in(self):
		get_viewport().set_input_as_handled()
		open_desk()
		return
	super._unhandled_input(event)


## Typed verbs here (RoomVerbs "arena"): /draw opens the desk.
func _do_verb(verb: String, noun: String) -> String:
	if verb == "draw":
		open_desk()
		return ""
	return super._do_verb(verb, noun)


func room_verbs() -> String:
	return "arena"


# --- Tools (tools/screenshot.gd): --arena=draw|play|panel, --view=… ------------------------------------------------------

func _auto_run() -> void:
	await get_tree().create_timer(0.5).timeout
	var present := TournamentRead.present_wallets()
	var names := {}
	if Session.wallet != "":
		names[Session.wallet.to_lower()] = "you"
	var r: Dictionary = await TournamentRead.draw_now(qing, String(territory.get("name", "")), present, names)
	if not is_inside_tree():
		return
	_on_drawn(r)
	match _auto:
		"play":
			_play_out(r)
		"panel":
			open_desk()


const VIEWS := {
	"ring": [Vector3(0.0, 4.2, 5.4), Vector3(0.0, 0.8, -4.0)],
	"bout": [Vector3(-1.6, 2.5, 3.4), Vector3(0.0, 1.4, -3.4)],
	"bracket": [Vector3(0.0, 3.6, -1.0), Vector3(0.0, 4.1, -12.0)],
	"log": [Vector3(1.5, 4.3, -1.2), Vector3(10.0, 4.0, -1.2)],
	"posted": [Vector3(-1.5, 4.3, -1.2), Vector3(-10.0, 4.0, -1.2)],
	"desk": [Vector3(1.0, 2.2, 6.6), Vector3(3.4, 1.1, 3.6)],
}


func _apply_view() -> void:
	var view := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
	if not VIEWS.has(view):
		return
	var cam := Camera3D.new()
	cam.fov = 64.0
	add_child(cam)
	cam.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
	cam.current = true
