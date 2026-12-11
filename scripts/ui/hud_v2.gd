class_name HudV2
extends CanvasLayer
## The v2 HUD (Deep Field). Every chain number is a FactLabel with its source.
## Layout (HudLayout): WHERE YOU ARE top-left (the territory card in the
## QING's colours, its few facts), WHO YOU ARE top-right (your face and name,
## the notification slot, the block clock) with WHAT TO DO HERE under it (the
## act tracker), the room's chat dock bottom-left (ChatHud), the keys
## bottom-right, the ticker top-centre, the prompt bottom-centre.

var card: TerritoryCard
var prompt: Label          # the prompt's text (the key, if any, sits in prompt_key)
var prompt_key: Label
var prompt_box: PanelContainer
var tracker: ActTracker    # the acts here and your goals (ActLoop fills it)
var activity: ActivityFeed  # online players' actions (Net.activity), under the territory card
var you_name: Label
var you_sub: Label
var you_face: HeadBadge
var notify_slot: HBoxContainer  # empty: for a notification bell/badge (the top-right corner)
var _banner: VBoxContainer
var clock: Label
var hint: HBoxContainer
var ticker_box: VBoxContainer
var verbs: Label            # this room's verbs, over the key row (RoomVerbs)
var compass: CompassStrip   # the places by bearing and distance (HudLayout "compass")
var season := ""            # "season 281 · Quiet Lattice" (Season; SkyWeather reads its block)
var where_box: PanelContainer
var _facts := {}  # key → FactLabel
var _fact_labels := {}  # key → its caption label (compact mode hides rows)
var _how: HBoxContainer
var _state: TerritoryState
var _sky: DeepFieldSky
var _root: Control
var _tint := DeepFieldTheme.ICE


const COMPACT_HIDDEN := ["epi", "reactors", "door"]
## WP 22.1 (2026-12-10, the owner: "to many menus"): the card shows three rows (the tier with the Su to the next, the
## season, you here); the other numbers fold behind one line, open or shut kept in user://hud.cfg. Still read, still sourced.
const CARD_FIRST := ["dev", "season", "you"]
var numbers_open := false
var _numbers_fold: Label
var verbs_text := ""  ## this room's verbs (RoomVerbs.line): off the HUD since WP 22.1, kept for the menu and the radial


## Pure: which card rows show. `open`: every number; `compact`: the compact HUD's first facts only.
static func card_rows(open: bool, compact: bool) -> Array:
	var all := ["omega", "hypo", "epi", "reactors", "door", "dev", "season", "you", "sides"]
	var out: Array = []
	for k in all:
		if k in COMPACT_HIDDEN:
			continue
		if compact:
			if k in COMPACT_KEEP:
				out.append(k)
		elif open or k in CARD_FIRST:
			out.append(k)
	return out


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = DeepFieldTheme.get_theme()
	add_child(_root)
	_build_where()
	activity = ActivityFeed.new()  # online players' actions, under the territory card (HudLayout "activity")
	_root.add_child(activity)
	activity.follow(where_box)
	_build_who()
	_build_middle()
	_build_keys()
	add_to_group("hud")
	_apply_compact()
	Config.applied.connect(_apply_compact)
	_build_tour()
	Session.changed.connect(_refresh_tour)
	_refresh_tour()
	radar = Radar.new()  # WP 12.2: the radar key cycles off → here → Dysnomia
	_root.add_child(radar)


## The look-only tour (WP 12.1): until the beginning levels are done, one line under the compass says so and which
## level is next; the levels key opens them. Gone once the chain says the levels are done (or has not answered).
var _tour: Label
var radar: Radar


func _build_tour() -> void:
	_tour = Label.new()
	_tour.theme_type_variation = "MonoLabel"
	_tour.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_tour.add_theme_color_override("font_color", Color("#f9a8d4"))
	_tour.add_theme_stylebox_override("normal", DeepFieldTheme.backing_style(0.8))
	_tour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tour.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tour.offset_left = -HudLayout.TICKER_W * 0.5
	_tour.offset_right = HudLayout.TICKER_W * 0.5
	_tour.offset_top = HudLayout.TICKER_TOP  # the ticker moves down a line while it shows
	_tour.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tour.visible = false
	_root.add_child(_tour)


func _refresh_tour() -> void:
	if _tour == null:
		return
	var f := Levels.facts_now()
	if Levels.unlocked(f) != false:
		_tour.visible = false
		ticker_box.offset_top = HudLayout.TICKER_TOP
		return
	_tour.text = "LOOK-ONLY TOUR · %s · %s your path" % [PlayPath.line(PlayPath.of(f, {})), ControlsHelp.key_of("levels")]
	_tour.visible = true
	ticker_box.offset_top = HudLayout.TICKER_TOP + 26


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("radar") and radar:
		get_viewport().set_input_as_handled()
		radar.cycle()
		return
	if event.is_action_pressed("levels") and not LevelsPanel.is_open():
		get_viewport().set_input_as_handled()
		LevelsPanel.open(get_tree().root)
		return
	for a in FirstHour.HIDDEN:  # the first hour (FirstHour): these keys say when they come instead
		if event.is_action_pressed(a) and not FirstHour.allows(a):
			get_viewport().set_input_as_handled()
			ticker(FirstHour.hint(a, ControlsHelp.key_of(a)), DeepFieldTheme.ICE, 10.0)
			return
	if event.is_action_pressed("specimen_book") and not SpecimenBookPanel.is_open():
		get_viewport().set_input_as_handled()
		SpecimenBookPanel.open(get_tree().root)
		return
	if event.is_action_pressed("journey") and not JourneyPanel.is_open():
		get_viewport().set_input_as_handled()
		JourneyPanel.open(get_tree().root)
		return
	if event.is_action_pressed("report_card") and not ReportCardPanel.is_open():
		get_viewport().set_input_as_handled()
		ReportCardPanel.open(get_tree().root)
		return
	if event.is_action_pressed("pack") and not PackPanel.is_open():
		get_viewport().set_input_as_handled()
		PackPanel.open(get_tree().root)


## Settings: a compact HUD keeps the card's first fact (the tier and the Su to the next), the compass and the acts.
const COMPACT_KEEP := ["dev"]


func _apply_compact() -> void:
	var on: bool = Config.compact_hud or OS.get_cmdline_user_args().has("--compact")  # tools: --compact
	var rows := card_rows(numbers_open, on)
	for k in _facts:
		var shown: bool = k in rows
		(_facts[k] as Control).visible = shown
		(_fact_labels[k] as Control).visible = shown
	if _how:
		_how.visible = not on
	if _numbers_fold:
		_numbers_fold.text = "▾ fewer numbers" if numbers_open else "▸ all the numbers (Ω per Su, Hypobar, sides)"
	if activity:
		activity.visible = not on
	if tracker and tracker.has_method("set_compact"):
		tracker.set_compact(on)


## Top-left: the territory card and its facts, one panel in the QING's colour.
func _build_where() -> void:
	where_box = PanelContainer.new()
	where_box.name = "Where"
	where_box.position = Vector2(HudLayout.MARGIN, HudLayout.MARGIN)
	where_box.custom_minimum_size = Vector2(HudLayout.COL_W, 0)
	where_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where_box.add_theme_stylebox_override("panel", DeepFieldTheme.accent_style(_tint, 0.72))
	_root.add_child(where_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DeepFieldTheme.SPACE)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where_box.add_child(col)
	card = TerritoryCard.new()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.custom_minimum_size = Vector2(0, 0)
	card.set_compact(true)
	col.add_child(card)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	col.add_child(grid)
	for row in [["omega", "Ω PER SU"], ["hypo", "HYPOBAR"], ["epi", "EPIBAR HERE"],
			["reactors", "REACTORS"], ["door", "COVER CHARGE"], ["dev", "TIER"], ["season", "SEASON"], ["you", "YOU HERE"], ["sides", "SIDES HERE"]]:
		# Less clutter: Epibar, reactors and the cover live in the Inspector (H) and
		# the act tracker; the facts are still read and kept current.
		var shown: bool = row[0] in card_rows(false, false)
		var l := Label.new()
		l.visible = shown
		l.theme_type_variation = "MutedLabel"
		l.text = row[1]
		l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.add_child(l)
		var f := FactLabel.new()
		f.theme_type_variation = "MonoLabel"
		f.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.custom_minimum_size = Vector2(HudLayout.COL_W - 150, 0)  # the rest of the panel: values wrap less
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.set_fact(Fact.loading("…"))
		f.visible = shown
		grid.add_child(f)
		_facts[row[0]] = f
		_fact_labels[row[0]] = l
	_numbers_fold = Label.new()  # WP 22.1: the rest of the numbers, one click away
	_numbers_fold.theme_type_variation = "MutedLabel"
	_numbers_fold.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_numbers_fold.mouse_filter = Control.MOUSE_FILTER_STOP
	_numbers_fold.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_numbers_fold.text = "▸ all the numbers (Ω per Su, Hypobar, sides)"
	_numbers_fold.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			set_numbers_open(not numbers_open)
			_numbers_fold.accept_event())
	col.add_child(_numbers_fold)
	var nc := ConfigFile.new()
	numbers_open = nc.load(TerritoryCard.FOLD_PATH) == OK and bool(nc.get_value("card", "numbers_open", false))
	# Every number above has a source: the H chip beside them says so (IDEAS §1).
	var how := HBoxContainer.new()
	_how = how
	how.add_theme_constant_override("separation", 8)
	how.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(how)
	how.add_child(DeepFieldTheme.key_chip(ControlsHelp.key_of("inspect")))
	var hl := Label.new()
	hl.theme_type_variation = "MutedLabel"
	hl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	hl.text = "how is this drawn: each number's source and block"
	how.add_child(hl)


## Top-right: who you are (face, name, the notification slot), the clock, and
## what to do here (the act tracker).
func _build_who() -> void:
	var col := VBoxContainer.new()
	col.name = "Who"
	col.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_left = -HudLayout.MARGIN - HudLayout.COL_W
	col.offset_right = -HudLayout.MARGIN
	col.offset_top = HudLayout.MARGIN
	col.add_theme_constant_override("separation", HudLayout.GAP)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(col)
	var strip := PanelContainer.new()
	strip.name = "You"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ss := DeepFieldTheme.panel_style()
	ss.content_margin_top = 8
	ss.content_margin_bottom = 8
	strip.add_theme_stylebox_override("panel", ss)
	col.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(names)
	you_name = Label.new()
	you_name.theme_type_variation = "DisplayLabel"
	you_name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	you_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	you_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	you_name.clip_text = true
	names.add_child(you_name)
	you_sub = Label.new()
	you_sub.theme_type_variation = "MutedLabel"
	you_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	you_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	you_sub.clip_text = true
	names.add_child(you_sub)
	you_face = HeadBadge.new("human", DeepFieldTheme.ICE, 52.0)
	row.add_child(you_face)
	notify_slot = HBoxContainer.new()
	notify_slot.name = HudLayout.NOTIFY_SLOT  # a notification bell/badge goes here (the corner itself)
	notify_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notify_slot.add_theme_constant_override("separation", 6)
	row.add_child(notify_slot)
	clock = Label.new()
	clock.theme_type_variation = "MonoLabel"
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	clock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	clock.add_theme_constant_override("outline_size", 5)
	col.add_child(clock)
	tracker = ActTracker.new()
	col.add_child(tracker)
	Session.changed.connect(_refresh_you)
	_refresh_you()


## The middle: the ticker under the wallet chip, the celebration banner, the prompt.
func _build_middle() -> void:
	# The prompt: one style everywhere: [KEY] what it does (glass, centred).
	prompt_box = PanelContainer.new()
	prompt_box.add_theme_stylebox_override("panel", DeepFieldTheme.panel_style(Color(DeepFieldTheme.ICE, 0.35)))
	prompt_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_box.offset_left = 0.0
	prompt_box.offset_right = 0.0
	prompt_box.offset_top = -HudLayout.PROMPT_BOTTOM
	prompt_box.offset_bottom = -HudLayout.PROMPT_BOTTOM
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_box.visible = false
	_root.add_child(prompt_box)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 12)
	prompt_box.add_child(pr)
	prompt_key = DeepFieldTheme.key_chip("", DeepFieldTheme.FS_LEAD)
	pr.add_child(prompt_key)
	prompt = Label.new()
	prompt.theme_type_variation = "MonoLabel"
	prompt.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	prompt.add_theme_color_override("font_color", DeepFieldTheme.INK)
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pr.add_child(prompt)
	_banner = VBoxContainer.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.position = Vector2(0, HudLayout.BANNER_TOP)
	_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner)
	compass = CompassStrip.new()
	compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass.offset_left = -HudLayout.COMPASS_W * 0.5
	compass.offset_right = HudLayout.COMPASS_W * 0.5
	compass.offset_top = HudLayout.COMPASS_TOP
	compass.offset_bottom = HudLayout.COMPASS_TOP + HudLayout.COMPASS_H
	_root.add_child(compass)
	ticker_box = VBoxContainer.new()
	ticker_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ticker_box.offset_left = -HudLayout.TICKER_W * 0.5
	ticker_box.offset_right = HudLayout.TICKER_W * 0.5
	ticker_box.offset_top = HudLayout.TICKER_TOP
	ticker_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	ticker_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker_box.add_theme_constant_override("separation", 2)
	_root.add_child(ticker_box)


## Bottom-right: the main keys, each as a chip.
func _build_keys() -> void:
	hint = HBoxContainer.new()
	hint.name = "Keys"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -HudLayout.MARGIN
	hint.offset_bottom = -HudLayout.MARGIN
	hint.offset_left = -HudLayout.MARGIN
	hint.offset_top = -HudLayout.MARGIN
	hint.alignment = BoxContainer.ALIGNMENT_END
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_constant_override("separation", 6)
	_root.add_child(hint)
	var hints := key_hints()
	for i in hints.size():
		hint.add_child(DeepFieldTheme.key_chip(String(hints[i][0])))
		var l := Label.new()
		l.text = String(hints[i][1]) + ("" if i == hints.size() - 1 else "   ")
		l.theme_type_variation = "MutedLabel"
		l.add_theme_color_override("font_color", DeepFieldTheme.INK.lerp(DeepFieldTheme.MUTED, 0.4))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))  # readable over bright regolith
		l.add_theme_constant_override("outline_size", 6)
		hint.add_child(l)
	verbs = Label.new()  # this room's verbs (RoomVerbs, WP 13.5): set_verbs
	verbs.name = "Verbs"
	verbs.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	verbs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	verbs.grow_vertical = Control.GROW_DIRECTION_BEGIN
	verbs.offset_right = -HudLayout.MARGIN - Radar.SIZE - HudLayout.GAP  # left of the radar and its caption
	verbs.offset_bottom = -HudLayout.MARGIN - HudLayout.KEYS_H
	verbs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	verbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verbs.theme_type_variation = "MutedLabel"
	verbs.add_theme_color_override("font_color", Color("#ffd27a").lerp(DeepFieldTheme.MUTED, 0.35))
	verbs.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	verbs.add_theme_constant_override("outline_size", 6)
	_root.add_child(verbs)
	var notes := NotificationPanel.new()  # invites, stakes, wagers (its own layer: scripts/ui/notify/)
	notes.dock_bell(notify_slot)  # the bell sits in the top-right corner
	add_child(notes)


## This room's verbs (RoomVerbs.line), and how to type them. WP 22.1: no longer drawn over the key row (the menu's
## HERE page and the radial carry them); `verbs` stays, hidden, for tools that read it.
func set_verbs(place: String) -> void:
	var l := RoomVerbs.line(place, Callable(ControlsHelp, "key_of"))
	verbs_text = (l + "   ·   or /verb in the chat bar") if l != "" else ""
	if verbs:
		verbs.text = verbs_text
		verbs.visible = false


## WP 22.1: open or fold the card's other numbers (kept on this computer).
func set_numbers_open(on: bool, save: bool = true) -> void:
	numbers_open = on
	_apply_compact()
	if save:
		var cfg := ConfigFile.new()
		cfg.load(TerritoryCard.FOLD_PATH)
		cfg.set_value("card", "numbers_open", on)
		cfg.save(TerritoryCard.FOLD_PATH)


## [[key, words]] of the HUD's key row (bound keys, read from the InputMap). WP 22.1: four, the ones a player needs
## to get anywhere; the rest (how it is drawn, controls, settings…) are in the menu, which names each key.
static func key_hints() -> Array:
	return [[ControlsHelp.key_of("interact"), "use"], [ControlsHelp.key_of("chat"), "talk"],
		[ControlsHelp.key_of("open_field"), "map"], [PauseMenu._key_for("ui_cancel"), "menu"]]


## Who you are, as the chain says (a visitor until a wallet is connected).
func _refresh_you() -> void:
	var t := you_text(Session.wallet, Session.player)
	you_name.text = t["name"]
	you_sub.text = t["sub"]
	var ps: PlayerState = Session.player
	var kind := "human"
	if Session.wallet != "" and ps != null and ps.ok and ps.has_lau():
		var pick := AvatarHeads.local_choice(Session.wallet)
		kind = pick if pick != "" else ps.head_kind()
	you_face.set_face(kind, _tint if kind == "human" else HeadIcons.color_of(kind))


## Pure: the identity strip's two lines.
static func you_text(wallet: String, ps: PlayerState) -> Dictionary:
	if wallet == "":
		return {"name": "VISITOR", "sub": "looking is free · a wallet to play"}
	var short := "%s…%s" % [wallet.left(6), wallet.right(4)]
	if ps == null or not ps.ok:
		return {"name": short, "sub": "reading your identity…"}
	if not ps.has_lau():
		return {"name": short, "sub": "no LAU yet: the Void, at the front door"}
	var nm := ps.username if ps.username != "" else ps.lau_name
	return {"name": nm.to_upper() if nm != "" else short,
		"sub": "%s%s" % [(ps.lau_symbol + " · ") if ps.lau_symbol != "" else "", short]}


func bind(address: String, state: TerritoryState, sky: DeepFieldSky) -> void:
	if radar:
		radar.qing = address.to_lower()
	card.show_territory(address)
	_tint = ChatFeedPanel.room_tint(Registry.get_territory(address))
	var ws := where_box.get_theme_stylebox("panel") as StyleBoxFlat
	if ws:
		ws.border_color = Color(_tint, 0.55)
	_refresh_you()
	_state = state
	_sky = sky
	state.changed.connect(_on_state)
	_on_state()


func _on_state() -> void:
	var dec := func(v): return TokenFormat.group(BigInt.to_decimal(BigInt.coerce(v)))
	var tok := func(v): return TokenFormat.wei_to_tokens(BigInt.coerce(v))
	_facts["omega"].set_fact(_state.omega, dec)
	_facts["hypo"].set_fact(_state.total_hypobar, dec)
	_facts["epi"].set_fact(_state.total_epibar, dec)
	_facts["reactors"].set_fact(_state.reactors)
	_facts["door"].set_fact(_state.cover_charge, func(v): return "none — door open" if BigInt.is_zero(BigInt.coerce(v)) else tok.call(v) + " (asset)")
	_facts["you"].set_fact(you_fact(_state, Session.wallet))
	_facts["sides"].set_fact(sides_fact(_state))
	_facts["dev"].set_fact(dev_fact(_state))
	if _state.block > 0 and _state.block != _read_block:
		_read_block = _state.block
		_pulse_where()


var _read_block := -1


## The territory panel's edge brightens and settles when a new read of the
## territory lands (a real block), like a heartbeat of the land.
func _pulse_where() -> void:
	var ws := where_box.get_theme_stylebox("panel") as StyleBoxFlat
	if ws == null or not where_box.is_inside_tree():
		return
	var tw := where_box.create_tween()
	ws.border_color = Color(_tint, 1.0)
	ws.shadow_color = Color(_tint, 0.3)
	ws.shadow_size = 8
	tw.tween_property(ws, "border_color", Color(_tint, 0.55), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ws, "shadow_color", Color(_tint, 0.0), 1.4)


## Your place on this territory's board (known players: a floor), with the
## gap to the leader or to the next one above.
static func you_fact(st: TerritoryState, wallet: String) -> Fact:
	if wallet == "":
		return Fact.ok("no wallet connected", "your rank here needs a wallet (the chip at the top)")
	if not st.total_hypobar.has_value():
		return Fact.loading("YUE.Bar(QING)")
	var rows: Array = st.board
	for i in rows.size():
		if rows[i]["wallet"] == wallet:
			var mine: PackedInt64Array = rows[i]["hypobar"]
			var txt := "#%d · %s Hypobar" % [i + 1, TokenFormat.group(BigInt.to_decimal(mine))]
			var side := Moiety.side(mine, rows[i]["epibar"])
			if side != "":
				txt += " · " + Moiety.label(side)
			if i > 0:
				var gap := BigInt.sub(rows[i - 1]["hypobar"], mine)
				txt += " · %s behind #%d" % [TokenFormat.group(BigInt.to_decimal(gap)), i]
			else:
				txt += " · leading" + ("" if rows.size() < 2 else " by %s" % TokenFormat.group(BigInt.to_decimal(BigInt.sub(mine, rows[1]["hypobar"]))))
			return Fact.floor_of(txt, "YUE.Bar(QING) vs known players", "rank among %d known players" % Players.count(), st.block)
	return Fact.floor_of("no bars here yet", "YUE.Bar(QING)", "known players only", st.block)


## Her two moieties on this board (Moiety): each known player's side by their two bars here (territory state).
static func sides_fact(st: TerritoryState) -> Fact:
	if not st.total_hypobar.has_value():
		return Fact.loading("YUE.Bar(QING)")
	var t := Moiety.tally(st.board)
	if st.board.is_empty():
		return Fact.floor_of("nobody on the board yet", "YUE.Bar(QING)", "known players only", st.block)
	var txt := "■ Raven %d · ◆ Eagle %d%s" % [t.raven, t.eagle, (" · even %d" % t.even) if t.even > 0 else ""]
	return Fact.floor_of(txt, "YUE.Bar(QING): Hypobar vs Epibar", "the moieties: more Hypobar = ■ communal, more Epibar = ◆ personal; known players only", st.block)


## The territory's development tier, from its Hypobar total (a floor).
## WP 21.8: the season's line on the card (the town's Motivation this season, its rank, days left): from the race's rows.
func set_season(f: Fact) -> void:
	if _facts.has("season"):
		_facts["season"].set_fact(f)


## Pure: the season row's fact for `here` from a SeasonRaceRead result ("+0 here · ≈ 4.0 days left", "#1 · +4,378,170 ·
## ≈ 4.0 days left"); unavailable when the race wasn't read.
static func season_fact(r: Dictionary, here: String) -> Fact:
	if not bool(r.get("ok", false)):
		return Fact.unavailable("Σ YUE.Bar(QING).Hypobar now − at the season's first block (known players)", String(r.get("error", "not read")))
	var row := SeasonRace.of_town(r["now"], here)
	var left := "≈ %.1f days left" % (Season.blocks_left(int(r["head"])) * 10.0 / 86400.0)
	var src := "Σ YUE.Bar(QING).Hypobar at block %d − at the season's first block %d (known players, a floor); season %d" % [
		int(r["head"]), int(r["start"]), Season.index(int(r["head"]))]
	if row.is_empty() or row["gained"] == null:
		return Fact.unavailable(src, "this town was not read")
	var g := "+" + TokenFormat.group(BigInt.to_decimal(row["gained"]))
	return Fact.ok(("#%d · %s · %s" % [int(row["rank"]), g, left]) if int(row["rank"]) > 0 else ("%s here · %s" % [g, left]), src, int(r["head"]))


static func dev_fact(st: TerritoryState) -> Fact:
	if not st.total_hypobar.has_value():
		return st.total_hypobar
	var r := TownRise.of(BigInt.coerce(st.total_hypobar.value), BigInt.coerce(st.omega.value) if st.omega.has_value() else null)
	var t := int(r["tier"])
	var su := ""
	if String(r["state"]) == "ok":  # the same maths as the rising (WP 21.1)
		su = " · %s to %s" % [TownRise.su_words(int(r["su"])), Development.tier_name(int(r["next"]))]
	elif String(r["state"]) == "no_fuel":
		su = " · Ω = 0 here: Su adds no Hypobar"
	return Fact.floor_of("%s%s" % [Development.tier_name(t), su],
		"tier of Σ YUE.Bar(QING).Hypobar", "known players only", st.block)


## A phenomenon line (each carries its block), top-centre under the wallet chip.
## WP 22.5 (2026-12-10, "one sign at a time"): ONE line shows; the others wait their turn (at most TICK_WAIT of them,
## the oldest waiting dropped, a line already shown or waiting never twice). A line holds for `ttl`, cut to
## TICK_SHARE seconds once another is waiting. It sits on a glass backing so the world's own signs never read through it.
const TICK_SHARE := 6.0
const TICK_WAIT := 4
var _tick_queue: Array = []   ## [[text, color, ttl]]
var _tick_on: Label = null
var _tick_tw: Tween = null
var _tick_at := 0


func ticker(text: String, color: Color = DeepFieldTheme.ICE, ttl: float = 24.0) -> void:
	if _tick_on != null and is_instance_valid(_tick_on) and _tick_on.text == text:
		return
	for q in _tick_queue:
		if String(q[0]) == text:
			return
	_tick_queue.append([text, color, ttl])
	while _tick_queue.size() > TICK_WAIT:
		_tick_queue.pop_front()
	if _tick_on == null or not is_instance_valid(_tick_on):
		_tick_next()
	else:
		var shown := (Time.get_ticks_msec() - _tick_at) / 1000.0
		if shown >= TICK_SHARE:
			_tick_cut()
		elif is_inside_tree():
			get_tree().create_timer(TICK_SHARE - shown).timeout.connect(_tick_cut)


## Pure: how long a line holds: its ttl, or its share when another waits.
static func tick_hold(ttl: float, waiting: int) -> float:
	return minf(ttl, TICK_SHARE) if waiting > 0 else ttl


func _tick_next() -> void:
	_tick_on = null
	if _tick_queue.is_empty() or ticker_box == null:
		return
	var q: Array = _tick_queue.pop_front()
	var l := Label.new()
	l.theme_type_variation = "MonoLabel"
	l.add_theme_color_override("font_color", q[1])
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_stylebox_override("normal", DeepFieldTheme.backing_style(0.72))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(HudLayout.TICKER_W, 0)
	l.text = String(q[0])
	for c in ticker_box.get_children():
		c.free()
	ticker_box.add_child(l)
	_tick_on = l
	_tick_at = Time.get_ticks_msec()
	l.modulate.a = 0.0
	_tick_tw = l.create_tween()
	_tick_tw.tween_property(l, "modulate:a", 1.0, 0.3)
	_tick_tw.tween_interval(tick_hold(float(q[2]), _tick_queue.size()))
	_tick_tw.tween_property(l, "modulate:a", 0.0, 0.8)
	_tick_tw.tween_callback(_tick_done.bind(l))


func _tick_done(l: Label) -> void:
	if is_instance_valid(l):
		l.queue_free()
	if l == _tick_on:
		_tick_next()


## Another line waits and this one has had its share: fade it now.
func _tick_cut() -> void:
	if _tick_queue.is_empty() or _tick_on == null or not is_instance_valid(_tick_on):
		return
	if (Time.get_ticks_msec() - _tick_at) / 1000.0 < TICK_SHARE - 0.05:
		return
	if _tick_tw != null and _tick_tw.is_valid():
		_tick_tw.kill()
	var l := _tick_on
	_tick_tw = l.create_tween()
	_tick_tw.tween_property(l, "modulate:a", 0.0, 0.6)
	_tick_tw.tween_callback(_tick_done.bind(l))


## Prompts from every place share one look: "<key>  what it does" puts the key
## in a chip; anything else is shown as plain text in the same glass box.
func show_prompt(text: String) -> void:
	if text == "":
		hide_prompt()
		return
	var parts := split_prompt(text)
	var same: bool = prompt_box.visible and prompt.text == parts[1] and prompt_key.text == parts[0]
	prompt_key.text = parts[0]
	prompt_key.visible = parts[0] != ""
	prompt.text = parts[1]
	prompt_box.reset_size()  # grows both ways from the centre (offsets 0, 0)
	if same and not prompt_box.get_meta("fading_out", false):
		return
	_fade_prompt(true)


func hide_prompt() -> void:
	if not prompt_box.visible or prompt_box.get_meta("fading_out", false):
		return
	_fade_prompt(false)


## Prompts ease in and out (PromptFade's timings) instead of blinking at a zone's edge.
func _fade_prompt(show: bool) -> void:
	var tw: Tween = prompt_box.get_meta("fade_tw") if prompt_box.has_meta("fade_tw") else null
	if tw != null and tw.is_valid():
		tw.kill()
	prompt_box.set_meta("fading_out", not show)
	if not prompt_box.is_inside_tree():
		prompt_box.visible = show
		prompt_box.modulate.a = 1.0 if show else 0.0
		return
	tw = prompt_box.create_tween()
	if show:
		if not prompt_box.visible:
			prompt_box.modulate.a = 0.0
		prompt_box.visible = true
		tw.tween_property(prompt_box, "modulate:a", 1.0, PromptFade.FADE_IN)
	else:
		tw.tween_interval(PromptFade.LINGER)
		tw.tween_property(prompt_box, "modulate:a", 0.0, PromptFade.FADE_OUT)
		tw.tween_callback(func() -> void:
			prompt_box.visible = false
			prompt.text = "")
	prompt_box.set_meta("fade_tw", tw)


## Pure: ["E", "Steward: …"] from "E  Steward: …"; ["", text] when no key leads.
## A key is a short token (≤ 12 chars, e.g. "E" or "E / Mouse 1") before two spaces.
static func split_prompt(text: String) -> Array:
	var i := text.find("  ")
	if i > 0 and i <= 12 and not text.left(i).contains("·") and not text.left(i).contains(":"):
		var rest := text.substr(i).strip_edges()
		return [text.left(i), rest.left(1).to_upper() + rest.substr(1)]
	return ["", text]


## A confirmed move, celebrated with its measured change (the caller passes
## numbers read back from the chain, never the wallet page's word).
func celebrate(title: String, line: String, color: Color = DeepFieldTheme.ICE) -> void:
	for c in _banner.get_children():
		c.queue_free()
	var t := Label.new()
	t.text = title
	t.theme_type_variation = "DisplayLabel"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_DISPLAY)
	t.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.3))
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	t.add_theme_constant_override("outline_size", 8)
	_banner.add_child(t)
	var l := Label.new()
	l.text = line
	l.theme_type_variation = "MonoLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	l.add_theme_color_override("font_color", DeepFieldTheme.INK)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	_banner.add_child(l)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.9, 0.9)
	var tw := _banner.create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.2)
	ticker("%s · %s" % [title, line], color, 60.0)


var _clock_t := 0.0


## The right column ends above the radar (or the key row when the radar is off): the act tracker is given what is left
## (ActTracker.fit) so nothing runs into anything (2026-12-06, the owner: "these overlap").
func _fit_right() -> void:
	if tracker == null or not tracker.is_inside_tree():
		return
	var limit := get_viewport().get_visible_rect().size.y - HudLayout.MARGIN - HudLayout.KEYS_H - HudLayout.GAP
	if radar and radar.visible:
		limit = radar.get_global_rect().position.y - HudLayout.GAP
	tracker.fit(limit - tracker.get_global_rect().position.y)


func _process(delta: float) -> void:
	FirstHour.tick(delta)  # the first hour's clock (play time on this machine)
	if _sky == null:
		return
	_clock_t -= delta
	if _clock_t > 0.0:
		return
	_clock_t = 0.25  # the clock text is rebuilt 4×/s, not every frame
	_fit_right()
	var t := _sky.now_unix()
	clock.text = (("block %s · %s" % [TokenFormat.group(str(Chain.head_block)), DysnomiaTime.format(t)]) if t >= 0 else "block — · time unknown") \
		+ (("\n" + season) if season != "" and Config.season_on_clock else "") \
		+ "\nWORLD " + {"latent": "not deployed yet", "stirring": "· deployer moved", "unverified": "· unverified code", "live": "LIVE", "unknown": "—"}.get(World.status, "—")
