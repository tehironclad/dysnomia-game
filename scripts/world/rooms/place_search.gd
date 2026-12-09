class_name PlaceSearch
extends Node3D
## The things inside the places you can search (WP 18.4, LEARNINGS §111): her rooms (TSVOS Vol 2 §3.1) indoors, as
## TownSearch is outdoors. PlaceObjects lists them; the place names where they stand (`search_anchors()`: {id:
## Vector3, the mote's height as y}). The one you face is in focus (its EDO-22 note sounds); what you haven't looked at
## is faintly lit (one MultiMesh of motes); the ring (held right button / RT) turns into her verbs on it, and a typed
## "> look at the tally wall" in the chat bar runs here. Use looks at it only where the place offers nothing else
## (the place's own prompt always comes first). A verb says a read's line through your bear (BearVoice: only what a
## read backs, with its source), or walks you up and does what Use does there. Nothing here signs, pays or claims, and
## nothing indoors hides a cel (her twelve are the town's).
##
## Owned by PlaceBase (`place_search`); `host` is the place.

signal said(text: String)

const FILE := "user://place_search.cfg"  ## what you have looked at, per wallet and room (this computer)
const MOTE_SIZE := 0.42
const TONE_S := 0.9

var host: Node
var place := ""
var qing := ""                ## the QING this place belongs to (the errand's town, WP 20.11)
var room := ""                ## the record's key: "<qing>/<place>" (the Void: one room for everyone)
var spots: Array = []         ## [{id, idx, at: Vector2 (x, z), y}]
var focus := -1
var rec := {"found": {}, "seen": {}}
var wallet := ""
var _mm: MultiMeshInstance3D
var _label: Label
var _tonic := Edo22.A1


func setup(p_host: Node, p_place: String, p_qing: String, anchors: Dictionary) -> void:
	name = "PlaceSearch"
	host = p_host
	place = p_place
	qing = p_qing.to_lower()
	room = ("void" if place == "void" else qing) + "/" + place
	spots = PlaceObjects.spots(place, anchors)
	var t = host.get("territory") if host else null
	if t is Dictionary and (t as Dictionary).get("entropy") != null:
		_tonic = Edo22.tonic(QfnPackage.of(t).get("edo"))
	reload_record()
	_build_motes()
	_build_label()


func reload_record() -> void:
	wallet = Session.wallet
	rec = TownFinds.load_record(wallet, room, FILE)
	_paint_motes()


func present_ids() -> Array:
	return spots.map(func(s): return String(s["id"]))


func unseen() -> int:
	return present_ids().filter(func(id): return not (rec["seen"] as Dictionary).has(id)).size()


func focused() -> Dictionary:
	return spots[focus] if focus >= 0 and focus < spots.size() else {}


func focused_name() -> String:
	var s := focused()
	return String(PlaceObjects.entry(place, String(s["id"])).get("name", "")) if not s.is_empty() else ""


# --- Motes and the focus ---------------------------------------------------------------------------------------------

func _build_motes() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		var at: Vector2 = spots[i]["at"]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * MOTE_SIZE), Vector3(at.x, float(spots[i]["y"]), at.y)))
	_mm = MultiMeshInstance3D.new()
	_mm.name = "SearchMotes"
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/search_mote.gdshader")
	mat.set_shader_parameter("tint", DeepFieldTheme.ICE)
	mat.set_shader_parameter("strength", 0.55)
	_mm.material_override = mat
	_mm.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 50, 80))
	add_child(_mm)
	_paint_motes()


func _paint_motes() -> void:
	if _mm == null:
		return
	var seen: Dictionary = rec["seen"]
	for i in spots.size():
		var on := 0.0 if seen.has(String(spots[i]["id"])) else 1.0
		_mm.multimesh.set_instance_custom_data(i, Color(on, 1.0 if i == focus else 0.0, fmod(i * 0.618, 1.0), 0.0))


## One line under the place's prompt: what you face and the ring's verbs on it.
func _build_label() -> void:
	var layer: CanvasLayer = host.get("hud_layer") if host else null
	if layer == null or layer.get_child_count() == 0:
		return
	_label = Label.new()
	_label.name = "SearchLine"
	_label.theme_type_variation = "MonoLabel"
	_label.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_label.add_theme_color_override("font_color", DeepFieldTheme.ICE.lerp(DeepFieldTheme.MUTED, 0.35))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.position = Vector2(-400, -80)
	_label.size = Vector2(800, 26)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.get_child(0).add_child(_label)


## Each frame from the place: your position and facing (x, z). Returns the focus (-1 none).
func update_focus(me: Vector2, facing: Vector2, place_prompt_up: bool) -> int:
	var f := TownObjects.focus(spots, me, facing.normalized() if facing.length() > 0.01 else Vector2(0, -1), PlaceObjects.REACH_M)
	if f != focus:
		focus = f
		_paint_motes()
		if f >= 0:
			_sound(f)
	if _label:
		_label.text = line_text(place_prompt_up)
	return focus


## "E  look at the tally wall  ·  RMB  her verbs" (the place's own prompt up: the ring's part only).
func line_text(place_prompt_up: bool) -> String:
	var nm := focused_name()
	if nm == "":
		return ""
	if place_prompt_up:
		return "%s  her verbs on %s" % [ControlsHelp.key_of("radial"), nm]
	return "%s  look at %s  ·  %s  her verbs" % [ControlsHelp.key_of("interact"), nm, ControlsHelp.key_of("radial")]


func set_line_visible(on: bool) -> void:
	if _label:
		_label.visible = on


## The ring's slots for the focus (RadialMenu): her verbs on it, as typed lines.
func ring_slots() -> Array:
	var s := focused()
	if s.is_empty():
		return []
	var o := PlaceObjects.entry(place, String(s["id"]))
	var out: Array = []
	for v in PlaceObjects.verbs(place, String(s["id"])):
		out.append({"id": "her_" + v, "words": HerVerbs.words(v), "action": "", "verb": "", "line": "> %s %s" % [
			HerVerbs.words(v).to_lower(), String(o["nouns"][0])]})
	return out


func _sound(i: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hz := Edo22.hz(_tonic * 8.0, PlaceObjects.step_of(place, String(spots[i]["id"])))
	var n := int(GearBells.RATE * TONE_S)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for k in n:
		var t := float(k) / GearBells.RATE
		var env := minf(1.0, t / 0.008) * exp(-t * 4.2)
		buf[k] = env * (sin(TAU * hz * t) + 0.32 * sin(TAU * hz * 2.0 * t) * exp(-t * 3.0))
	var probe := Node3D.new()
	add_child(probe)
	var at: Vector2 = spots[i]["at"]
	probe.position = Vector3(at.x, float(spots[i]["y"]), at.y)
	GearBells.play(probe, GearBells._wav(buf, 0.36), -10.0)
	get_tree().create_timer(TONE_S + 0.3).timeout.connect(probe.queue_free)


# --- Verbs -----------------------------------------------------------------------------------------------------------

## A parsed line (HerVerbs.parse) on a thing here. Returns what the chat bar shows ("" = the bear said it, or done).
func run(hv: Dictionary) -> String:
	var id := PlaceObjects.resolve(place, String(hv.get("noun", "")))
	var i := present_ids().find(id)
	if id == "" or i < 0:
		return "Nothing here answers to “%s”. Here: %s." % [String(hv.get("noun", "")), PlaceObjects.names(place, present_ids())]
	if String(hv.get("with", "")) != "":
		return "Her cels belong to the town's things: nothing in here takes one."
	return do_verb(String(hv.get("verb", "")), i)


func do_verb(verb: String, i: int) -> String:
	var id := String(spots[i]["id"])
	if not HerVerbs.has(PlaceObjects.mask(place, id), verb):
		return PlaceObjects.refuse(place, id, verb)
	var a := PlaceObjects.action(place, id, verb)
	var lk := _errand_lock(id, verb)
	if lk.has("stop"):
		say([{"text": String(lk["stop"]), "source": "your party (the game server)"}])
		return ""
	if lk.has("said"):
		say(lk["said"])
	_mark_seen(id)
	match String(a["kind"]):
		"walk":
			var at: Vector2 = spots[i]["at"]
			if host and host.has_method("walk_then"):
				host.walk_then(Vector3(at.x, 0.0, at.y), 1.4, Callable(), String(PlaceObjects.entry(place, id)["name"]))
			return ""
		"act":
			return String(host.call("place_act", String(a["key"]))) if host and host.has_method("place_act") else "Not here."
		"door":
			if host and host.has_method("library_leave"):
				host.library_leave()
			return ""
		"fact":
			say([fact(String(a["key"]))])
			return ""
	return PlaceObjects.refuse(place, id, verb)


## WP 20.11: the errand's lock. {} = not the lock (or not yours); {stop: why it stays shut}; {said: lines} = it opened.
func _errand_lock(id: String, verb: String) -> Dictionary:
	var net := get_node_or_null("/root/Net") if is_inside_tree() else null
	if net == null or not net.has_method("errand_plan") or String(net.errand_role(qing)) != "lock":
		return {}
	var p: Dictionary = net.errand_plan(qing)
	var lk: Dictionary = p.get("lock", {})
	if String(lk.get("place", "")) != place or String(lk.get("id", "")) != id or String(lk.get("verb", "")) != verb:
		return {}
	var g := Errand.progress(net.errand_ops())
	if String(g["lock"]) != "":
		return {}
	if String(g["key"]) == "":
		return {"stop": "Locked: the errand's key, cel %d, isn't in yet. Your party's key holder is finding it (/errand)." % int(p["key_cel"])}
	var why: String = net.errand_step(qing, "lock")
	return {"said": [{"text": "The lock opens: %s, yours." % String(PlaceObjects.entry(place, id).get("name", "")) if why == "" else "The lock: %s." % why,
		"source": "your party (the game server)"}]}


func say(lines: Array) -> void:
	var text := BearVoice.say(lines)
	if text == "":
		return
	said.emit(text)
	ChatFeed.bear_say(lines)


func _mark_seen(id: String) -> void:
	if (rec["seen"] as Dictionary).has(id):
		return
	rec["seen"][id] = true
	_paint_motes()
	if Levels.tool_run():
		return  # tools' runs (screenshots, probes) never write your record
	TownFinds.save_record(wallet, room, rec, FILE)


# --- Facts: every line a read with its source and block; unread "—" -------------------------------------------------

func fact(key: String) -> Dictionary:
	if host and host.has_method("place_fact"):
		var own: Dictionary = host.call("place_fact", key)
		if not own.is_empty():
			return own
	var head := key.get_slice(":", 0)
	var arg := key.substr(head.length() + 1)
	match head:
		"console":
			var n := GameLibrary.entries().size()
			return {"text": "The console: %d games in this town's library, each with where it stands and what it costs. Use it to browse; Go walks you there." % n,
				"source": "GameLibrary (this game's catalogue)"}
		"prices":
			return {"text": "The credits counter: %s; each %s, checked on chain before the run." % [Prices.menu_line(), Prices.mint_note()],
				"source": "Prices (the game's one price table)"}
		"menu":
			var names: Array = BarTab.DRINKS.map(func(d): return String(d["name"]))
			return {"text": "Sunny's menu: %s; each drink is its own call, gas only (the AFFECTION ones mint into its reserve). A round for the house is %s to this QING." % [
				", ".join(names.slice(0, 4)) + (", …" if names.size() > 4 else ""), Prices.text(Prices.ROUND)], "source": "Prices + BarTab.DRINKS"}
		"table":
			return _table_fact(arg)
		"dj":
			return _dj_fact()
		"tv":
			var nt := _net()
			if nt == null or not nt.has_method("telegram_available") or not nt.telegram_available():
				return {"text": "The TV is dark: no game server here bridges the pub's Telegram.", "source": "the game server (NetTg)"}
			return {"text": "The TV: %d line%s from the pub's Telegram (free, not on chain; a Telegram name is never a LAU)." % [
				(nt.tg_lines as Array).size(), "" if (nt.tg_lines as Array).size() == 1 else "s"], "source": "the game server's Telegram bridge"}
		"board", "board_last":
			return _board_fact(head == "board_last")
		"cipher":
			return {"text": "The cipher computer: a decode puzzle, a line of lore encoded with a base from this QING's address and an exponent from its Waat. The author says it is breakable; it is a puzzle, never privacy.",
				"source": "RoomCipher (the author's design; nothing posted)"}
		"out":
			return {"text": "The door back to %s." % (String(GameManager.territory_name) if String(GameManager.territory_name) != "" else "the territory"),
				"source": "this room's doors"}
		"story":
			return {"text": "Her Seven Colours: a parser story at the terminal (the site's /void plays the same one). Its windows show only what was read.",
				"source": "her story (SevenColours)"}
		"seal":
			return {"text": "The seal: nine symbols round an ouroboros. Press three in, and it opens or jams.", "source": "the seal (nothing read or written)"}
		"wheels":
			return {"text": "Her nine wheels, lettered by name: 224, 28, 36, 56, 51, 19, 223, 60 and 22 teeth. The crank turns each to its number of the cascade, mod its teeth.",
				"source": "her TSVOS V5 (Antikythera)"}
		"court":
			return {"text": "Her Court: five clockwork stuffed bears. Their singers are Beat's four holdings; the Judge is a real Beat.",
				"source": "her Court (AuncientCourt, ReactorMoves.SINGERS)"}
	return {}


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


func _table_fact(kind: String) -> Dictionary:
	var word := "pool table" if kind == "pool" else "card table"
	var nt := _net()
	if nt == null or not nt.has_method("is_online") or not bool(nt.call("is_online")):
		return {"text": "Who plays at the %s: — (the game server isn't answering). Sit down to practise." % word, "source": "the game server"}
	var hq := String(host.get("qing")) if host and host.get("qing") != null else ""
	var rows: Array = []
	for g in (["cards", "bars"] if kind == "cards" else ["pool"]):
		var r: Dictionary = Invites.watch_row(hq, g)
		if not r.is_empty():
			rows.append(r)
	if rows.is_empty():
		return {"text": "Nobody's game at the %s right now: sit down, or ask someone with Join me." % word, "source": "the game server's tables here"}
	var r0: Dictionary = rows[0]
	return {"text": "At the %s: %s." % [word, NetWatch.watch_words(r0, [Invites.name_of(r0["players"][0]), Invites.name_of(r0["players"][1])])],
		"source": "the game server's tables here"}


func _dj_fact() -> Dictionary:
	var booth := String(NetJukebox.BOOTH_OF_PLACE.get(place, ""))
	var nt := _net()
	var house := "The booth plays the house set, synthesised here (RaveTrack)." if place == "arcade" else "Nobody's at the booth."
	if nt == null or not nt.has_method("is_online") or not bool(nt.call("is_online")):
		return {"text": house + " Who plays here: — (the game server isn't answering).", "source": "RaveStyle (this territory) · the game server"}
	var d: Dictionary = (nt.get("dj") as Dictionary).get(booth, {}) if nt.get("dj") is Dictionary else {}
	if d.is_empty() or String(d.get("link", "")) == "":
		return {"text": house + " /dj <link> plays your song here for everyone listening.", "source": "the game server (NetJukebox)"}
	return {"text": "The DJ: %s plays “%s”." % [String(d.get("n", "")) if String(d.get("n", "")) != "" else NetProto.short_wallet(String(d.get("w", ""))),
		String(d.get("title", "")) if String(d.get("title", "")) != "" else "a link"], "source": "the game server (NetJukebox)"}


func _board_fact(last: bool) -> Dictionary:
	var f: RoomFeed = host.room_feed() if host != null and host.has_method("room_feed") else ChatFeed.current
	if f == null or not f.is_loaded():
		return {"text": "The board: — (this room's lines not read yet).", "source": "QING room lines (LogEvent)"}
	var l: Dictionary = f.last_chain_line()
	if l.is_empty():
		return {"text": "The board is quiet: no lines read.", "source": "QING room lines (LogEvent)", "block": f.head_seen}
	if last:
		return {"text": "The board's last line: “%s”." % String(l.get("text", "")).left(80), "source": "QING room lines (LogEvent)", "block": int(l.get("block", -1))}
	return {"text": "The board: %d lines of this room's own logs, the last at block %s." % [f.chain_count(), BearVoice._commas(int(l.get("block", -1)))],
		"source": "QING room lines (LogEvent)", "block": f.head_seen}
