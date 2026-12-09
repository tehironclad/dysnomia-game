class_name TownSearch
extends Node3D
## Rooms you can search, in the town (WP 17.2, LEARNINGS §99). The objects of TownObjects stand at the town's own
## anchors; the one you face is in focus (its EDO-22 note sounds, the prompt offers "look at" on Use and her verbs on the
## ring), what you haven't looked at is faintly lit (one MultiMesh of motes), and a verb does what TownObjects says:
## a read's line said by your bear (BearVoice: only what a read backs, with its source), a move's own checked panel, a
## door, a lamp on this computer. Her twelve cels (TownFinds) turn up behind verbs and go in your pack ("this
## computer"). Nothing here signs, pays, mints or claims.
##
## Owned by territory_v2 (`town_search`), child of the Core. `host` is the territory: it opens the panels and doors.

signal said(text: String)  ## what the bear said (tools, tests)
signal found(n: int, name: String)

const MOTE_SIZE := 0.9
## How high an object's mote floats (m above its foot).
const MOTE_Y := {"heart": 4.6, "pylon": 7.2, "monolith": 10.2, "room": 4.2, "lamp": 6.1, "pad": 1.1, "stele": 6.4,
	"embryo": 3.2, "steward": 2.9, "arcade": 5.2, "post": 5.2, "plinth": 3.0, "fuel": 2.2, "cairn": 2.6, "arena": 5.2}
const TONE_S := 0.9

var host: Node
var qing := ""
var spots: Array = []        ## [{id, idx, at: Vector2 (Core-relative), y}]
var finds: Array = []
var rec := {"found": {}, "seen": {}}
var focus := -1
var lamps_on := true
var wallet := ""
var _mm: MultiMeshInstance3D
var _tones := {}
var _tonic := Edo22.A1
var _prompted := false


## anchors: TownObjects.spots' input (Core-relative Vector2s); height_fn(x, z): ground height, Core-relative.
func setup(p_host: Node, territory: Dictionary, anchors: Dictionary, height_fn: Callable) -> void:
	name = "TownSearch"
	host = p_host
	qing = String(territory.get("address", "")).to_lower()
	var pkg := QfnPackage.of(territory)
	_tonic = Edo22.tonic(pkg.get("edo"))
	spots = TownObjects.spots(anchors)
	var sides: Array = anchors.get("stele_sides", [])
	for s in spots:
		var at: Vector2 = s["at"]
		s["y"] = float(height_fn.call(at.x, at.y)) if height_fn.is_valid() else 0.0
		if String(s["id"]) == "stele" and int(s["idx"]) < sides.size():
			s["side"] = String(sides[int(s["idx"])])
	var present: Array = []
	for s in spots:
		if not String(s["id"]) in present:
			present.append(String(s["id"]))
	finds = TownFinds.of(qing, present)
	reload_record()
	_build_motes()
	var net := get_node_or_null("/root/Net")
	if net and net.has_signal("party_changed"):
		net.party_changed.connect(func(_pt): _paint_motes())  # WP 18.6: the party's pull
	_share()


func reload_record() -> void:
	wallet = Session.wallet
	rec = TownFinds.load_record(wallet, qing)
	_paint_motes()
	_share()


## WP 18.6: tell your party (if you are in one here) which objects you have looked at and how many cels you found.
func _share() -> void:
	var net := get_node_or_null("/root/Net") if is_inside_tree() else null
	if net and net.has_method("share_finds") and qing != "":
		net.share_finds(qing, (rec["seen"] as Dictionary).keys(), (rec["found"] as Dictionary).size())


## WP 18.6: the objects here nobody in your party has looked at (NetParty.pull); [] with no party, or until another
## member has said what they have seen.
func pull() -> Dictionary:
	var net := get_node_or_null("/root/Net") if is_inside_tree() else null
	var pt: Dictionary = net.get("party") if net and net.get("party") is Dictionary else {}
	if pt.is_empty() or String(pt.get("qing", "")) != qing:
		return {"ids": [], "told": 0, "of": 0}
	var me := String(net.client.wallet) if net.get("client") != null else String(Session.wallet)
	return NetParty.pull(pt, me, (rec["seen"] as Dictionary).keys(), present_ids())


func present_ids() -> Array:
	var out: Array = []
	for s in spots:
		if not String(s["id"]) in out:
			out.append(String(s["id"]))
	return out


func unseen() -> int:
	return present_ids().filter(func(id): return not (rec["seen"] as Dictionary).has(id)).size()


# --- The motes: what you haven't examined is faintly lit -------------------------------------------------------------

func _build_motes() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		var s: Dictionary = spots[i]
		var at: Vector2 = s["at"]
		var y := float(s["y"]) + float(MOTE_Y.get(String(s["id"]), 3.0))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * MOTE_SIZE), Vector3(at.x, y, at.y)))
	_mm = MultiMeshInstance3D.new()
	_mm.name = "SearchMotes"
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/search_mote.gdshader")
	mat.set_shader_parameter("tint", DeepFieldTheme.ICE)
	mat.set_shader_parameter("strength", 0.65)
	_mm.material_override = mat
	_mm.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(_mm)
	_paint_motes()


func _paint_motes() -> void:
	if _mm == null:
		return
	var seen: Dictionary = rec["seen"]
	var drawn: Array = pull()["ids"]
	for i in spots.size():
		var id := String(spots[i]["id"])
		var on := 0.0 if seen.has(id) else 1.0
		var lit := 1.0 if i == focus or _flash.has(i) else 0.0
		_mm.multimesh.set_instance_custom_data(i, Color(on, lit, fmod(i * 0.618, 1.0), 1.0 if id in drawn else 0.0))


# --- The echo (WP 20.4): your bear wakes and maps the room by sound; what you haven't looked at flashes nearest first --

var _echo: Array = []    ## [[index, delay_s]] (BearWake.echo)
var _echo_s := -1.0
var _flash := {}         ## indices lit now


## Starts the echo from `me` (Core-relative): each unread thing's mote flashes when the echo reaches it.
func echo_from(me: Vector2, at_s: float = 0.0) -> void:
	_echo = BearWake.echo(spots, rec["seen"], me)
	_echo_s = at_s
	set_process(true)
	_echo_step()


func _process(delta: float) -> void:
	if _echo_s < 0.0:
		set_process(false)
		return
	_echo_s += delta
	_echo_step()


func _echo_step() -> void:
	var now := {}
	var last := 0.0
	for e in _echo:
		var d := float(e[1])
		last = maxf(last, d)
		if _echo_s >= d and _echo_s < d + BearWake.FLASH_S:
			now[int(e[0])] = true
	if now.hash() != _flash.hash():
		_flash = now
		_paint_motes()
	if _echo_s > last + BearWake.FLASH_S:
		_echo_s = -1.0
		_flash = {}
		_paint_motes()


## Pure-ish: the nearest thing you haven't looked at within BearWake.REACH_M of `me` (Core-relative), -1 none.
func nearest_unread(me: Vector2) -> int:
	return BearWake.nearest_unread(spots, rec["seen"], me)


# --- Focus and the note --------------------------------------------------------------------------------------------

## Called by the territory each frame (Core-relative position and facing); returns the focus index (-1 none).
func update_focus(me: Vector2, facing: Vector2) -> int:
	_errand_route(me)
	var f := TownObjects.focus(spots, me, facing.normalized() if facing.length() > 0.01 else Vector2(0, -1))
	if f != focus:
		focus = f
		_paint_motes()
		if f >= 0:
			_sound(f)
	return focus


func focused() -> Dictionary:
	return spots[focus] if focus >= 0 and focus < spots.size() else {}


## The prompt for the focus: "E  look at the monolith · RMB  her verbs".
func prompt_text() -> String:
	var s := focused()
	if s.is_empty():
		return ""
	var o := TownObjects.entry(String(s["id"]))
	return "%s  look at %s  ·  %s  her verbs" % [ControlsHelp.key_of("interact"), String(o["name"]), ControlsHelp.key_of("radial")]


## The ring's slots for the focus (RadialMenu extra slots): her verbs on it, as typed lines.
func ring_slots() -> Array:
	var s := focused()
	if s.is_empty():
		return []
	var o := TownObjects.entry(String(s["id"]))
	var out: Array = []
	for v in TownObjects.verbs(String(s["id"])):
		if v == "use" and not (o["verbs"] as Dictionary).has("use"):
			continue  # "use <cel> on it" needs a cel named: typed, not a slot
		out.append({"id": "her_" + v, "words": HerVerbs.words(v), "action": "", "verb": "", "line": "> %s %s" % [
			HerVerbs.words(v).to_lower(), String(o["nouns"][0])]})
	return out


func tone(step: int) -> AudioStreamWAV:
	if _tones.has(step):
		return _tones[step]
	var hz := Edo22.hz(_tonic * 8.0, step)  # four octaves up from her tonic: a small bell's register
	var n := int(GearBells.RATE * TONE_S)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / GearBells.RATE
		var env := minf(1.0, t / 0.008) * exp(-t * 4.2)
		buf[i] = env * (sin(TAU * hz * t) + 0.32 * sin(TAU * hz * 2.0 * t) * exp(-t * 3.0) + 0.12 * sin(TAU * hz * 3.01 * t) * exp(-t * 7.0))
	var w := GearBells._wav(buf, 0.42)
	_tones[step] = w
	return w


func _sound(i: int) -> void:
	var s: Dictionary = spots[i]
	var at: Vector2 = s["at"]
	var probe := Node3D.new()
	add_child(probe)
	probe.position = Vector3(at.x, float(s["y"]) + 1.6, at.y)
	GearBells.play(probe, tone(TownObjects.step_of(String(s["id"]), int(s["idx"]))), -8.0)
	get_tree().create_timer(TONE_S + 0.3).timeout.connect(probe.queue_free)


# --- Verbs -----------------------------------------------------------------------------------------------------------

## The instance a typed noun means: the focus if it is that object, else the nearest of it.
func _spot_for(id: String, me: Vector2) -> int:
	if focus >= 0 and String(spots[focus]["id"]) == id:
		return focus
	var best := -1
	var bd := INF
	for i in spots.size():
		if String(spots[i]["id"]) != id:
			continue
		var d := me.distance_to(spots[i]["at"])
		if d < bd:
			bd = d
			best = i
	return best


## A parsed line (HerVerbs.parse) on a town object. Returns what the chat bar shows ("" = the bear said it).
func run(hv: Dictionary, me: Vector2) -> String:
	var verb := String(hv.get("verb", ""))
	var id := TownObjects.resolve(String(hv.get("noun", "")))
	if id == "":
		return "Nothing here answers to “%s”." % String(hv.get("noun", ""))
	var i := _spot_for(id, me)
	if i < 0:
		return "This town has no %s." % String(TownObjects.entry(id).get("name", id)).trim_prefix("the ").trim_prefix("a ")
	return do_verb(verb, i, String(hv.get("with", "")))


## A verb on spot i (the ring, Use, or a typed line). with_words = "cel 3" for "use cel 3 on …".
func do_verb(verb: String, i: int, with_words := "") -> String:
	var s: Dictionary = spots[i]
	var id := String(s["id"])
	var idx := int(s["idx"])
	if not HerVerbs.has(TownObjects.mask(id), verb):
		return TownObjects.refuse(id, verb)
	var cel := HerVerbs.cel_number(with_words) if with_words != "" else 0
	if cel != 0 and not CelDrop.is_left(CelDrop.load_left(wallet), qing, cel).is_empty():
		return "Cel %d lies where you left it: take it first (“> take cel %d” there)." % [cel, cel]
	if with_words != "" and cel == 0:
		return "Use what on %s? Name a cel you hold: “> use cel 3 on the %s”." % [String(TownObjects.entry(id)["name"]), String(TownObjects.entry(id)["nouns"][0])]
	if cel != 0 and not (rec["found"] as Dictionary).has(cel):
		return "You don't hold cel %d of this town yet (your pack: %s)." % [cel, ControlsHelp.key_of("pack")]
	var a := TownObjects.action(id, verb, idx)
	if cel != 0:
		a = {"kind": "use_with", "key": ""}
	var lines: Array = []
	var kind := String(a["kind"])
	match kind:
		"walk":
			if host and host.has_method("_walk_to"):
				var c := _core_xz()
				var at: Vector2 = s["at"]
				host._walk_to(String(TownObjects.entry(id)["name"]), c + at)
			return ""
		"move":
			_mark_seen(id)
			_open_move(String(a["key"]))
			return ""
		"door":
			_mark_seen(id)
			if host and host.has_method("_enter_door"):
				host._enter_door(String(a["key"]))
			return ""
		"fact":
			lines.append(fact(String(a["key"])))
		"note":
			_sound(i)
			lines.append(fact(String(a["key"])))
		"local":
			set_lamps(String(a["key"]) == "lamps_on")
			lines.append({"text": "The plaza lamps: %s." % ("on" if lamps_on else "off"), "source": "this computer"})
		"use_with":
			pass
	_mark_seen(id)
	var n := TownFinds.hit(finds, rec["found"], id, verb, cel)
	if n > 0:
		rec["found"][n] = true
		_save()
		_share()
		var f: Dictionary = finds[n - 1]
		lines.append({"text": "Found %s. %d of %d here; it's in your pack (%s)." % [String(f["name"]), (rec["found"] as Dictionary).size(),
			finds.size(), ControlsHelp.key_of("pack")], "source": "this computer"})
		found.emit(n, String(f["name"]))
		if host and host.get("hud") != null and DisplayServer.get_name() != "headless":
			GearBells.play(self, GearBells.bell(Edo22.hz(_tonic * 4.0, Edo22.MAJOR[(n - 1) % Edo22.MAJOR.size()])), -6.0)
	elif cel != 0:
		lines.append({"text": "Cel %d does nothing at %s." % [cel, String(TownObjects.entry(id)["name"])], "source": "this computer"})
	lines.append_array(_errand_key(id, verb))
	say(lines)
	return ""


# --- The errand (WP 20.11, Errand): the key's step on a verb, the route's on arrival ------------------------------------

var _route_sent := ""     ## the last route step sent, until the party's word shows it (no resend every frame)
var _route_sent_ms := 0
var _route_check_ms := 0


func _net() -> Node:
	return get_node_or_null("/root/Net") if is_inside_tree() else null


## The key: the verb on the object hiding cel k of this town (found now or before) is the key's step.
func _errand_key(id: String, verb: String) -> Array:
	var net := _net()
	if net == null or not net.has_method("errand_plan"):
		return []
	var p: Dictionary = net.errand_plan(qing)
	if p.is_empty() or String(net.errand_role(qing)) != "key":
		return []
	var k := int(p["key_cel"])
	if k < 1 or k > finds.size() or String(finds[k - 1]["obj"]) != id or String(finds[k - 1]["verb"]) != verb:
		return []
	if String(Errand.progress(net.errand_ops())["key"]) != "":
		return []
	var why: String = net.errand_step(qing, "key")
	if why != "":
		return [{"text": "The errand's key: %s." % why, "source": "your party (the game server)"}]
	return [{"text": "The key is in: cel %d. The lock's holder can %s now." % [k, Errand.lock_words(p)], "source": "your party (the game server)"}]


## The route: each stop in order within STOP_M; past ROUTE_S from the first, your steps go back and it starts again.
func _errand_route(me: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _route_check_ms < 250:
		return
	_route_check_ms = now
	var net := _net()
	if net == null or not net.has_method("errand_plan") or String(net.errand_role(qing)) != "route":
		return
	var p: Dictionary = net.errand_plan(qing)
	var mine: Array = (net.errand_ops() as Dictionary).get(String(net.errand_me()), [])
	var k := mine.filter(func(o): return String(o).begins_with("r")).size()
	if k >= 4:
		return
	if k >= 1 and not net.route_running():
		net.route_resume()  # steps from before this computer knew: the clock starts now
	elif k >= 1 and float(net.route_left_s()) <= 0.0:
		net.errand_undo(true)
		say([{"text": "The route ran out of time: start again at %s." % String(TownObjects.entry(String(p["route"][0]))["name"]),
			"source": "your party (the game server)"}])
		return
	var stop := String(p["route"][k])
	var op := "r%d" % (k + 1)
	if _route_sent == op and now - _route_sent_ms < 3000:
		return
	for sp in spots:
		if String(sp["id"]) != stop:
			continue
		var reach := Errand.STOP_M * (2.4 if stop in ["heart", "monolith", "cairn"] else 1.0)
		if me.distance_to(sp["at"]) > reach:
			continue
		var why: String = net.errand_step(qing, op)
		_route_sent = op
		_route_sent_ms = now
		var nxt := (" Next: %s, %d s left." % [String(TownObjects.entry(String(p["route"][k + 1]))["name"]), int(net.route_left_s())]) if k < 3 else " The route is walked."
		say([{"text": ("Stop %d of 4: %s.%s" % [k + 1, String(TownObjects.entry(stop)["name"]), nxt]) if why == "" else "The route: %s." % why,
			"source": "your party (the game server)"}])
		return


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
	_save()
	_paint_motes()
	_share()


func _save() -> void:
	if host and host.get("view_only") == true:
		return
	if Levels.tool_run():
		return  # tools' runs (screenshots, probes) never write your record
	TownFinds.save_record(wallet, qing, rec)


func set_lamps(on: bool) -> void:
	lamps_on = on
	var props: Node = host.get("plaza_props") if host else null
	if props == null:
		return
	for c in props.get_children():
		if c is OmniLight3D:
			(c as OmniLight3D).visible = on


func _open_move(key: String) -> void:
	if host == null:
		return
	match key:
		"su", "beat", "world":
			var actions = host.get("actions")
			if actions:
				actions.call("open_" + key)
		"fuel":
			var venue = host.get("venue")
			if venue:
				venue.open_fuel()
		"steward":
			var al = host.get("act_loop")
			if al and al.has_method("open_steward"):
				al.open_steward()


func _core_xz() -> Vector2:
	var core: Node3D = host.get("core") if host else null
	return Vector2(core.global_position.x, core.global_position.z) if core else Vector2.ZERO


# --- Facts: every line a read, with its source and block; unread = "—" -------------------------------------------

func fact(key: String) -> Dictionary:
	var t: Dictionary = host.get("territory") if host else {}
	var state: TerritoryState = host.get("state") if host else null
	var rb := int(t.get("block", -1))
	var head: String = key.get_slice(":", 0)
	var arg := key.substr(head.length() + 1)
	match head:
		"tier", "arcade":
			if state == null or not state.total_hypobar.has_value():
				return RoomFacts.from_fact(state.total_hypobar if state else Fact.loading("Σ YUE.Bar(QING).Hypobar"), "The Heart's tier")
			var tier := Development.tier_of(BigInt.coerce(state.total_hypobar.value))
			var floor_w := "at least " if state.total_hypobar.state == Fact.State.FLOOR else ""  # known players only
			if head == "arcade":
				return {"text": "The arcade stands as %s: the town is at %s%s." % ["a camp under its scaffold" if Development.is_camp(tier) else "a block",
					floor_w, Development.tier_name(tier)], "source": state.total_hypobar.source, "block": state.total_hypobar.block}
			return {"text": "The Heart: %stier %d · %s (its rings are the tier + 1)." % [floor_w, tier, Development.tier_name(tier)],
				"source": state.total_hypobar.source, "block": state.total_hypobar.block}
		"hypobar":
			return RoomFacts.from_fact(state.total_hypobar if state else null, "Σ Hypobar here", func(v): return _dec(v))
		"omega":
			return RoomFacts.from_fact(state.omega if state else null, "Ω at the pylons", func(v): return _dec(v) + " Ω")
		"fornax":
			return RoomFacts.from_fact(state.fornax if state else null, "Fornax held by this QING", func(v): return _tok(v))
		"cover":
			return RoomFacts.from_fact(state.cover_charge if state else null, "The Room's cover", func(v): return _tok(v))
		"board":
			return RoomFacts.from_fact(state.reactors if state else null, "Players with bars here")
		"organism", "steward":
			if t.get("entropy") == null:
				return {"text": "Its die: — (the QING's entropy not read).", "source": "QING.Entropy()"}
			var k := Qingdom.of(t)
			var org: Array = k["organism"]
			var line := ("The Steward wears this land's package, %s: %s." if head == "steward" else "The monolith's die is %s's: %s, %s.")
			return {"text": (line % [String(k["id"]), String(org[0])]) if head == "steward" else (line % [String(k["id"]), String(org[0]), String(org[1])]),
				"source": "QING.Entropy() → her organism (QfnPackage)", "block": rb}
		"organism_class":
			if t.get("entropy") == null:
				return {"text": "Her class: — (the QING's entropy not read).", "source": "QING.Entropy()"}
			return {"text": "Her class for it: %s." % OrganismClass.line_for(t), "source": "QING.Entropy() → OrganismClass", "block": rb}
		"banner":
			var d := TownDress.of(t)
			if d.is_empty():
				return {"text": "The banners: — (the QING's name not read).", "source": "QING.name() / symbol()"}
			return {"text": "The banners carry “%s” for %s." % [String(d["glyph"]), String(d["title"])], "source": "QING.name() / symbol()", "block": rb}
		"pin":
			var p := int(arg)
			var body = host.get("qfn_body")
			var pkg: Dictionary = body.package if body and not (body.package as Dictionary).is_empty() else QfnPackage.of(t)
			var b: Dictionary = (pkg.get("banks", []) as Array)[clampi(p / 4, 0, 3)] if (pkg.get("banks", []) as Array).size() == 4 else {}
			if b.is_empty() or b.get("levels") == null:
				return {"text": "Pad %d: — (its number not read)." % (p + 1), "source": "QfnPackage.of(QING)"}
			return {"text": "Pad %d, the %s bank's pin %d: level %d." % [p + 1, String(b["side"]), p % 4 + 1, int(b["levels"][p % 4])],
				"source": String(b.get("src", "QfnPackage.of(QING)")), "block": rb}
		"quarter":
			var sides := ["north", "east", "south", "west"]
			var side: String = sides[clampi(int(arg), 0, 3)]
			var sp := _stele_side(int(arg))
			if sp != "":
				side = sp
			var fq: Dictionary = SpecimenBook.finds_of(t).get("quarters", {})
			var fid := String(fq.get(side, ""))
			if fid == "":
				return {"text": "The %s stele: — (its number not read)." % side, "source": "Qingdom.of(QING)"}
			var q := Qingdom.quarter(Qingdom.of(t), side)
			return {"text": "The %s stele: her %s, %s (%s)." % [side, String(SpecimenBook.entry(fid).get("name", fid)), String(q.get("kingdom", "")),
				"her pair" if String(q.get("by", "")) == "pair" else "by its number"], "source": "Qingdom.of(QING): the %s number" % side, "block": rb}
		"embryo":
			var e = host.get("embryo")
			if e == null:
				return {}
			var body2 = host.get("qfn_body")
			var bal: Dictionary = body2.package.get("balance", {}) if body2 else {}
			return {"text": CoreEmbryo.plate_text(String(e.kingdom), int(e.stage), bal).replace("\n", ". ") + ".",
				"source": "the package's pins (rotor : stator) + Σ Hypobar's tier", "block": state.total_hypobar.block if state else -1}
		"daily":
			var day := DailyRun.today()
			return {"text": "Today's game (%s UTC): %s." % [day, DailyChallenge.title_of(DailyChallenge.game_for(day))], "source": "the UTC day (DailyChallenge)"}
		"room_last":
			var f: RoomFeed = ChatFeed.current
			if f == null or not f.is_loaded():
				return {"text": "The room's last line: — (the board not read yet).", "source": "QING room lines (LogEvent)"}
			var l: Dictionary = f.last_chain_line()
			if l.is_empty():
				return {"text": "The room's board is quiet: no lines read.", "source": "QING room lines (LogEvent)", "block": f.head_seen}
			return {"text": "The room's last line: “%s”." % String(l.get("text", "")).left(80), "source": "QING room lines (LogEvent)", "block": int(l.get("block", -1))}
		"arena":
			return {"text": "The arena: her clockwork bears play the bars here, up to eight a tournament; the house is her Court's five. Open it to play.",
				"source": "her Court (AuncientCourt.BEARS); the bracket is ours (BearTournament)"}
		"tournament":
			var tf: RoomFeed = ChatFeed.current
			if tf == null or not tf.is_loaded():
				return {"text": "The last tournament here: — (the board not read yet).", "source": "QING room lines (🧸 bears v1)"}
			for li in range(tf.lines.size() - 1, -1, -1):
				var bl: Dictionary = tf.lines[li]
				var bp := BearTournament.parse(String(bl.get("text", "")))
				if bp.is_empty():
					continue
				return {"text": "The last tournament here: %s won, %d bears, drawn at block %d (as posted: the arena replays it)." % [
					BearTournament.who(String(bp["champion"])), (bp["ids"] as Array).size(), int(bp["block"])],
					"source": "QING room lines (🧸 bears v1)", "block": int(bl.get("block", -1))}
			return {"text": "No tournament in the room's lines read so far.", "source": "QING room lines (🧸 bears v1)", "block": tf.head_seen}
		"world":
			if int(WorldRules.LAUNCH["block"]) < 0:
				return {"text": "WORLD isn't deployed: the war table shows a PREVIEW, nothing on it is a claim.", "source": "WorldRules.LAUNCH (no launch block set)"}
			return {"text": "WORLD launched at block %d." % int(WorldRules.LAUNCH["block"]), "source": "WorldRules.LAUNCH", "block": int(WorldRules.LAUNCH["block"])}
		"summit":
			var sm = host.get("summits")
			var k2 := int(arg)
			if sm == null or k2 >= (sm.tops as Array).size():
				return {}
			var top: Dictionary = sm.tops[k2]
			return {"text": "The cairn on the %s range: her trigram %s." % [String(top.get("wedge", "")), String(top["trigram"]).replace(":", " ")],
				"source": "her YI hexagram (QING.Entropy() mod 64, the FET table)", "block": rb}
	return {}


func _stele_side(idx: int) -> String:
	var sides: Array = []
	for s in spots:
		if String(s["id"]) == "stele":
			sides.append(String(s.get("side", "")))
	return String(sides[idx]) if idx < sides.size() else ""


static func _dec(v) -> String:
	return TokenFormat.group(BigInt.to_decimal(BigInt.coerce(v)))


static func _tok(v) -> String:
	return TokenFormat.wei_to_tokens(BigInt.coerce(v))
