class_name ActTracker
extends PanelContainer
## The compact act tracker on the HUD: the top acts here (as PlayLoop ranks
## them, the same ones the beacons mark) and the personal goals, each goal
## from chain reads and saying so on hover. Unread values show "—".
## The last line is today's challenge (DailyRun: the day's game, your tries, time left; local facts).
## The first line, under the title, is the town's next rising (WP 21.1): what everyone here is building toward.

const SHOW_ACTS := 3
## Plain words first: what each act gives (the calls are in the tooltip and the Guide).
const REWARDS := "Su at a pylon: your bar here grows, +1 YUE · the Room: your words on the chain · Beat at the Heart: the land's heartbeat, yours"
const SHOW_GOALS := 2  # the rest: the Steward at the Core, and the guide
const RISE_COLOR := Color("#ffd27a")   # a town that a Su raises
const FUEL_COLOR := Color("#ff9e6b")   # a town that needs fuel first (Ω = 0)
const CROWN_COLOR := Color("#f5c2e7")  # your crowns (WP 21.6)

signal rise_pressed  ## WP 21.5: the rising line was clicked (the territory opens the stoke, or fuel)
signal land_pressed  ## WP 28.5: the land goal was clicked (the territory opens the war table)

var _acts: VBoxContainer
var _goals: VBoxContainer
var _foot: Label
var _daily: Label
var _daily_t := 0.0
var _exped: Label  ## Daily Expeditions (Expeditions; LEARNINGS §62)
var _meet: Label  ## WP 15.2: the soonest meeting called in your rooms (Alerts.meetings_now)
var _errand: Label  ## WP 20.11: your party's errand here (Errand.status_line)
var _rise: Label  ## WP 21.1: the town's next rising (TownRise.line), the top line; kept when folded or compact
var _crown: Label  ## WP 21.6: your crowns and the nearest threat (Crowns.hud_line); shown unfolded
var _now: Label  ## WP 22.1: the ONE thing to do now (NowLine.pick); the only line while folded
var _now_pick: Dictionary = {}
var _rise_goal: Dictionary = {}  ## the last "tier" goal (for NowLine)
var drive_suffix := ""  ## WP 24.1: the drive's company on the rising line (TownDrive.now_suffix: " · you and 2 others")
var drive_tip := ""     ## its board, for the tooltip
var _last_acts: Array = []  ## the last ranked acts (for NowLine)
var _why: Label
var _compact := false
var _head: Label
var _body: Array = []  ## everything under the title: hidden while folded
var folded := false
var max_h := 1.0e9   ## the room it has (HudV2.fit_right: from its top to above the radar); rows give way to fit
var trimmed := 0     ## optional rows left out to fit (the title says so)


## A compact HUD: the acts only (no rewards line, goals, foot or daily line).
func set_compact(on: bool) -> void:
	_compact = on
	if folded:
		return  # folded wins; unfolding re-applies the compact rules
	if _why:
		_why.visible = not on
	if _goals:
		_goals.visible = not on
		var sep := _goals.get_parent().get_child(_goals.get_index() - 1)
		if sep:
			sep.visible = not on and _goals.get_child_count() > 0
	if _foot:
		_foot.visible = not on
	if _daily:
		_daily.visible = not on
	if _exped:
		_exped.visible = not on
	if _meet:
		_meet.visible = _meet.text != ""  # a meeting shows even on the compact HUD
	if _errand:
		_errand.visible = _errand.text != "" and not on


## Fits it into `h` pixels (2026-12-06, the owner: "these overlap": it ran into the radar). The acts always stay;
## the optional rows give way, least needed first: the rewards line, the foot, the goals, today's challenge, the
## expeditions. Unfolding (F7) or more room brings them back.
func fit(h: float) -> void:
	if absf(h - max_h) < 2.0:
		return
	max_h = h
	_fit()


func _fit() -> void:
	if folded or _head == null:
		return
	_restore_rows()
	trimmed = 0
	for r in [_why, _foot, _goals, _daily, _exped]:  # a meeting (rare, timed) is never trimmed
		if get_combined_minimum_size().y <= max_h:
			break
		if r != null and (r as Control).visible:
			(r as Control).visible = false
			trimmed += 1
			if r == _goals:
				var sep := _goals.get_parent().get_child(_goals.get_index() - 1) as Control
				if sep:
					sep.visible = false
	_title()


## The rows the HUD's mode shows (compact or not), before fitting.
func _restore_rows() -> void:
	if _why:
		_why.visible = not _compact
	if _goals:
		_goals.visible = not _compact
		var sep := _goals.get_parent().get_child(_goals.get_index() - 1) as Control
		if sep:
			sep.visible = not _compact and _goals.get_child_count() > 0
	if _foot:
		_foot.visible = not _compact
	if _daily:
		_daily.visible = not _compact
	if _exped:
		_exped.visible = not _compact
	if _meet:
		_meet.visible = _meet.text != ""
	if _errand:
		_errand.visible = _errand.text != ""


func _title() -> void:
	if _head == null:
		return
	var k := ControlsHelp.key_of("act_tracker")
	_head.text = ("NOW  ·  %s for more" % k) if folded else ("WHAT TO DO HERE  ▾  %s%s" % [k, ("  +%d" % trimmed) if trimmed > 0 else ""])
	_head.tooltip_text = ("%d line%s left out to fit above the radar: a taller window, the radar off (%s) or the compact HUD shows the rest" % [trimmed,
		"" if trimmed == 1 else "s", ControlsHelp.key_of("radar")]) if trimmed > 0 and not folded else _head.tooltip_text


func _ready() -> void:
	custom_minimum_size = Vector2(HudLayout.COL_W, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var head := Label.new()
	_head = head
	head.theme_type_variation = "DisplayLabel"
	head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	head.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	head.mouse_filter = Control.MOUSE_FILTER_STOP  # a click on the title folds it
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			set_folded(not folded, true)
			accept_event())
	v.add_child(head)
	_rise = Label.new()
	_rise.name = "Rising"
	_rise.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_rise.add_theme_color_override("font_color", RISE_COLOR)
	_rise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rise.mouse_filter = Control.MOUSE_FILTER_STOP  # a click raises the town: the stoke, or fuel where Ω is 0 (WP 21.5)
	_rise.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rise.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			rise_pressed.emit()
			accept_event())
	_rise.visible = false
	v.add_child(_rise)
	_now = Label.new()  # WP 22.1: one line, the one thing to do (NowLine)
	_now.name = "Now"
	_now.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_now.add_theme_color_override("font_color", DeepFieldTheme.INK)
	_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_now.mouse_filter = Control.MOUSE_FILTER_STOP
	_now.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_now.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var kind := String(_now_pick.get("kind", ""))
			if kind == "rise" or kind == "fuel":
				rise_pressed.emit()
			elif kind == "motto":
				MottoPanel.open_for(get_tree())
			elif kind == "lamp":
				KeepingPanel.open_for(get_tree())
			elif kind == "land":
				land_pressed.emit()
			else:
				set_folded(false, true)
			accept_event())
	_now.visible = false
	v.add_child(_now)
	_crown = Label.new()  # WP 21.6: your crowns across the qingdom and the nearest threat (Crowns.hud_line)
	_crown.name = "Crowns"
	_crown.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_crown.add_theme_color_override("font_color", CROWN_COLOR)
	_crown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crown.mouse_filter = Control.MOUSE_FILTER_PASS
	_crown.visible = false
	v.add_child(_crown)
	_meet = Label.new()
	_meet.name = "Meeting"
	_meet.theme_type_variation = "MonoLabel"
	_meet.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_meet.add_theme_color_override("font_color", Color("#b8f28a"))
	_meet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meet.mouse_filter = Control.MOUSE_FILTER_PASS
	_meet.tooltip_text = "A meeting called in one of your rooms: a room line naming a block (📅 meet <block> …). The time is an estimate (≈, 10 s a block); the block is the fact. Call one: /meet in 30 … in the chat bar."
	_meet.visible = false
	v.add_child(_meet)
	_errand = Label.new()
	_errand.name = "Errand"
	_errand.theme_type_variation = "MonoLabel"
	_errand.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_errand.add_theme_color_override("font_color", Color("#ffd36b"))
	_errand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_errand.mouse_filter = Control.MOUSE_FILTER_PASS
	_errand.tooltip_text = "Three of you, one errand: the key, the lock and the route (/errand in the chat bar says it all). Drawn from your party and this QING; each step is a member's word over the game server, never a chain fact. /errand undo takes back your own last step."
	_errand.visible = false
	v.add_child(_errand)
	var net := get_node_or_null("/root/Net")
	if net and net.has_signal("party_changed"):
		net.party_changed.connect(func(_pt): _show_errand())
	var why := Label.new()  # the three rewards in plain words, before any number (IDEAS §1)
	_why = why
	why.theme_type_variation = "MutedLabel"
	why.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.text = REWARDS
	why.tooltip_text = "Su: CHEON.Su at this QING grows your Hypobar here and pays 1 YUE. The Room: CHOA.Chat, your line in this QING's log. Beat: META.Beat, gated by four holdings."
	why.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(why)
	_acts = VBoxContainer.new()
	_acts.add_theme_constant_override("separation", 3)
	v.add_child(_acts)
	var sep := HSeparator.new()
	v.add_child(sep)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override("separation", 1)
	v.add_child(_goals)
	_foot = Label.new()
	_foot.theme_type_variation = "MutedLabel"
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_foot)
	_daily = Label.new()
	_daily.theme_type_variation = "MonoLabel"
	_daily.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_daily.add_theme_color_override("font_color", Color("#ffd36b"))
	_daily.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_daily.mouse_filter = Control.MOUSE_FILTER_PASS
	_daily.tooltip_text = "Today's challenge: one arcade game a UTC day, free, the same seed for everyone (the first block after 00:00 UTC). In the arcade's ★ TODAY cabinet, or from the front door."
	v.add_child(_daily)
	_exped = Label.new()
	_exped.theme_type_variation = "MonoLabel"
	_exped.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_exped.add_theme_color_override("font_color", Color("#ffd36b"))
	_exped.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_exped.mouse_filter = Control.MOUSE_FILTER_PASS
	_exped.tooltip_text = "Daily Expeditions: three tasks a UTC day from the Specimen Book, the same for everyone (picked by the first block after 00:00 UTC). Done by going there today; days in a row are your streak."
	v.add_child(_exped)
	for c in v.get_children():
		if c != head and c != _rise and c != _crown and c != _now:  # these follow the fold themselves (_show_fold)
			_body.append(c)
	var cfg = get_node_or_null("/root/Config")
	set_folded(bool(cfg.get("acts_folded")) if cfg != null else true, false)
	_show_daily()


## Folds it to its title (and back). `remember` keeps the choice (Config.acts_folded) for the next launch.
func set_folded(on: bool, remember: bool = false) -> void:
	folded = on
	for c in _body:
		(c as Control).visible = not on
	if not on:
		set_compact(_compact)
		if _goals and _goals.get_child_count() == 0:
			var sep := _goals.get_parent().get_child(_goals.get_index() - 1)
			if sep:
				sep.visible = false
	_show_fold()
	var k := ControlsHelp.key_of("act_tracker")
	if not on:
		_fit()
	_title()
	_head.tooltip_text = "Show what to do here (%s, or click)" % k if on else "Fold it to this line (%s, or click)" % k
	if remember:
		var cfg = get_node_or_null("/root/Config")
		if cfg != null:
			cfg.set("acts_folded", on)
			cfg.call("save_settings")


## WP 22.1: folded = the title and the NOW line alone; unfolded = the rising and your crowns as before, no NOW line.
func _show_fold() -> void:
	if _now == null:
		return
	_now.visible = folded
	_rise.visible = not folded and _rise.text != ""
	_crown.visible = not folded and _crown.text != ""


## WP 22.2: the NOW line's words (for the menu's sub line); "" before anything is read.
func now_text() -> String:
	return String(_now_pick.get("text", ""))


## WP 22.1: re-picks the NOW line from what the tracker holds.
## WP 23.1: your motto here is not the one standing: what it needs, in a line ("" = none). Set by the territory.
var motto_goal := ""


func set_motto_goal(t: String) -> void:
	if t != motto_goal:
		motto_goal = t
		_refresh_now()


## WP 23.2: a keeping lamp of yours that is fading (KeepingLamps.goal_for, "" = none). Set by the territory.
var lamp_goal := ""


## WP 24.1: who is raising this town with you (TownDrive), on the ▲ line and the NOW line.
func set_drive(suffix: String, tip: String) -> void:
	if suffix == drive_suffix and tip == drive_tip:
		return
	drive_suffix = suffix
	drive_tip = tip
	_show_rise(_rise_goal)
	_refresh_now()


## The rising goal with the drive's company on its words (NowLine reads this).
func _rise_with_drive() -> Dictionary:
	if _rise_goal.is_empty() or drive_suffix == "":
		return _rise_goal
	var g := _rise_goal.duplicate()
	g["text"] = String(g.get("text", "")) + drive_suffix
	return g


## WP 28.5: the land WORLD lets you take here ({text, sub} from WorldStake.goal_for, {} none).
var land_goal := {}
func set_land_goal(g: Dictionary) -> void:
	if g != land_goal:
		land_goal = g
		_refresh_now()


func set_lamp_goal(t: String) -> void:
	if t != lamp_goal:
		lamp_goal = t
		_refresh_now()


func _refresh_now() -> void:
	if _now == null:
		return
	_now_pick = NowLine.pick({"meeting": _meet.text if _meet else "", "errand": _errand.text if _errand else "",
		"rise": _rise_with_drive(), "motto": motto_goal, "land": land_goal, "lamp": lamp_goal, "acts": _last_acts, "daily": _daily.text if _daily else ""})
	if _now_pick.is_empty():
		_now.text = "reading this territory…"
		_now.tooltip_text = ""
	else:
		var sub := String(_now_pick.get("sub", ""))
		_now.text = String(_now_pick["text"]) + (("\n" + sub) if sub != "" else "")
		_now.tooltip_text = _rise.tooltip_text if String(_now_pick["kind"]) in ["rise", "fuel"] else "Click or %s: everything to do here" % ControlsHelp.key_of("act_tracker")
	var kind := String(_now_pick.get("kind", ""))
	_now.add_theme_color_override("font_color", RISE_COLOR if kind == "rise" else (FUEL_COLOR if kind == "fuel" else DeepFieldTheme.INK))
	_show_fold()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("act_tracker") and not event.is_echo():
		get_viewport().set_input_as_handled()
		set_folded(not folded, true)


var _errand_t := 0.0


func _process(delta: float) -> void:
	_errand_t += delta
	if _errand_t >= 1.0:  # the route's clock
		_errand_t = 0.0
		_show_errand()
	_daily_t += delta
	if _daily_t >= 5.0:
		_daily_t = 0.0
		_show_daily()


## "★ TODAY · Void Lanes · 3/3 tries · 5 h 12 min left · arcade ★ cabinet"
func _show_daily() -> void:
	var st := DailyRun.status()
	var seed: Dictionary = st["seed"]
	var tries := "%d/%d tries" % [int(st["left"]), DailyChallenge.ATTEMPTS] if seed["state"] != "failed" else "seed —, practice"
	_daily.text = "★ TODAY · %s · %s · %s · the arcade's ★ cabinet" % [st["title"], tries, st["left_text"]]
	_show_expeditions()
	_show_meeting()
	_show_errand()
	_refresh_now()


## "◆ EXPEDITIONS 1/3 · next: Find her Chironex · streak 4 · F6"
func _show_expeditions() -> void:
	if _exped == null:
		return
	var s = get_node_or_null("/root/Session")
	var ex := Expeditions.today(String(s.get("wallet")) if s != null else "")
	var k := ControlsHelp.key_of("specimen_book")
	if ex.state != "ok":
		_exped.text = "◆ EXPEDITIONS · %s" % ("today's block not read yet (—)" if ex.state == "failed" else "reading today's block…")
		return
	var done: Dictionary = ex.done
	var next := ""
	for t in ex.tasks:
		if not done.has(String(t.id)):
			next = String(t.title)
			break
	var n := 0
	for t in ex.tasks:
		if done.has(String(t.id)):
			n += 1
	_exped.text = "◆ EXPEDITIONS %d/%d · %s%s · %s" % [n, ex.tasks.size(), ("next: " + next) if next != "" else "all done today",
		(" · streak %d" % int(ex.streak)) if int(ex.streak) > 0 else "", k]
	_fit.call_deferred()  # its length may have changed what fits


## "📅 tea at the Heart · Ganymede · block 25,123,456 · in ≈ 25 min" (WP 15.2), or nothing.
func _show_meeting() -> void:
	if _meet == null:
		return
	var al = get_node_or_null("/root/Alerts")
	var ch = get_node_or_null("/root/Chain")
	var ms: Array = al.call("meetings_now", 1) if al != null else []
	var t := "" if ms.is_empty() else Meeting.row_text(ms[0], String(ms[0]["place"]), int(ch.get("head_block")) if ch != null else -1)
	if t == _meet.text:
		return
	_meet.text = t
	_meet.visible = t != "" and not folded
	_fit.call_deferred()


## "◇ ERRAND · key ✓ · lock · · route 2/4 · you: the route · 3:12 left" (WP 20.11), or nothing without a party of three.
func _show_errand() -> void:
	if _errand == null:
		return
	var net := get_node_or_null("/root/Net")
	var t := ""
	if net and net.has_method("errand_plan"):
		var pt: Dictionary = net.get("party") if net.get("party") is Dictionary else {}
		var p: Dictionary = net.errand_plan(String(pt.get("qing", "")))
		t = Errand.status_line(p, net.errand_ops(), String(net.errand_me()))
		var left := float(net.route_left_s())
		if t != "" and net.route_running() and left > 0.0 and not t.begins_with("◇ ERRAND DONE"):
			t += " · %d:%02d left" % [int(left) / 60, int(left) % 60]
	if t == _errand.text:
		return
	_errand.text = t
	_errand.visible = t != "" and not folded
	_fit.call_deferred()


## The town's next rising (WP 21.1): PlayLoop's "tier" goal, {} hides it.
## WP 21.6: your crowns (Crowns.hud_line) and every crown in the tooltip; "" hides it.
func set_crowns(line: String, tip: String) -> void:
	if _crown == null:
		return
	_crown.text = line
	_crown.tooltip_text = tip
	_crown.visible = line != "" and not folded


func _show_rise(g: Dictionary) -> void:
	if _rise == null:
		return
	if g.is_empty():
		_rise.text = ""
		_rise.visible = false
		return
	var st := String(g.get("state", ""))
	_rise.text = "▲ " + String(g["text"]) + drive_suffix
	_rise.add_theme_color_override("font_color", RISE_COLOR if st == "ok" or st == "top" else (FUEL_COLOR if st == "no_fuel" else DeepFieldTheme.MUTED))
	_rise.tooltip_text = "%s\n%s\n%s" % [{"ok": "Click: stoke it (N Su in one signature).", "no_fuel": "Click: fuel it (what Fornax buys in Su)."}.get(st, ""),
		String(g.get("detail", "")), String(g.get("source", ""))] + "\n%sA Su here adds Ω to the town's Hypobar. Tiers: Outpost 1 · Settlement 10,000 · Town 1,000,000 · City 100,000,000 · Capital 1,000,000,000 Hypobar." % [
		String(g.get("gives", "")) + "\n" if String(g.get("gives", "")) != "" else ""] + ("\n\n" + drive_tip if drive_tip != "" else "")
	_rise.visible = not folded


static func _clear(box: Container) -> void:
	for c in box.get_children():
		c.queue_free()


func show_loop(acts: Array, goals: Array, block: int) -> void:
	_clear(_acts)
	_clear(_goals)
	goals = goals.duplicate()
	_show_rise({})
	_rise_goal = {}
	_last_acts = acts
	for i in goals.size():
		if String(goals[i]["key"]) == "tier":
			_rise_goal = goals[i]
			_show_rise(goals[i])
			goals.remove_at(i)
			break
	var n := 0
	for a in acts:
		if n >= SHOW_ACTS or a["kind"] == "well":
			continue
		n += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var dot := Label.new()
		dot.text = "◆"
		dot.add_theme_color_override("font_color", ActBeacon.color_of(a["kind"]) if a["doable"] else DeepFieldTheme.DIM)
		dot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		row.add_child(dot)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := Label.new()
		t.text = String(a["title"])
		t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		t.add_theme_color_override("font_color", DeepFieldTheme.INK if a["doable"] else DeepFieldTheme.MUTED)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
		var d := Label.new()
		d.theme_type_variation = "MutedLabel"
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.text = String(a.get("detail", "")) if a["doable"] or String(a.get("blocker", "")) == "" else String(a["blocker"])
		d.tooltip_text = String(a.get("call", ""))
		col.add_child(d)
		row.add_child(col)
		_acts.add_child(row)
	if n == 0:
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.text = "reading this territory…"
		_acts.add_child(l)
	for g in goals.slice(0, SHOW_GOALS):
		var l := Label.new()
		l.theme_type_variation = "MonoLabel"
		l.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = String(g["text"])
		l.tooltip_text = String(g["source"])
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_goals.add_child(l)
	_goals.get_parent().get_child(_goals.get_index() - 1).visible = not goals.is_empty() and not _compact and not folded  # the rule above the goals
	_goals.visible = not _compact and not folded
	var more := goals.size() - SHOW_GOALS
	_foot.text = ("block %s" % TokenFormat.group(str(block)) if block > 0 else "block —") + " · ◆ marks the spot · " + \
		("%d more goal%s with the Steward at the Core" % [more, "" if more == 1 else "s"] if more > 0 else "the Steward at the Core knows more")
	_refresh_now()
	_fit.call_deferred()
