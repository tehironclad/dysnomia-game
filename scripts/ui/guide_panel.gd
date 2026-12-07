class_name GuidePanel
extends PanelContainer
## The Guide (WP 7.1), three pages:
## - "acts": the acts, ticked only by chain predicates (or a local flag set after a
##   chain-verified event). The current level is expanded with its codex entry: the
##   call it is about, then plain words, then where to do it.
## - "money": how money works here, for newcomers (the site's /money in the game's
##   words). Prices come from `Prices`, tier names from `Development`: no literals.
## - "cascade" (WP 9.1): one Su → Beat as charge travelling QI → … → RING, every hop an eth_call
##   from your wallet at this territory, all at one block (Cascade). Read when the page opens.
## - "notes" (WP 9.13, 9.14): Codex notes on contracts beside the core, each with how we know it.
## In a territory G cycles: the acts → Money → the cascade → the notes → closed (`cycle`). The front door shows
## the pages as tabs (`set_page`).

const PAGES := ["acts", "money", "cascade", "notes"]
const CASCADE_FRESH_S := 20.0  ## re-read the cascade when the page opens after this long
const MONEY_URL := "enterdysnomia.com/money"

var page := "acts"
var _title: Label
var _tabs: Dictionary = {}
var _list: RichTextLabel
var _cascade_view: CascadeView
var _scroll: ScrollContainer
var _cascade: Dictionary = {}
var _cascade_key := ""
var _cascade_at := -1000.0
var _cascade_busy := false


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.94
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(520, 0)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var tabs := HBoxContainer.new()  # the tabs on their own row: title + four tabs on one ran past a 1280 px screen
	tabs.add_theme_constant_override("separation", 6)
	col.add_child(tabs)
	for p in PAGES:
		var b := Button.new()
		b.text = {"acts": "The acts", "money": "Money", "cascade": "Cascade", "notes": "Notes"}[p]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		b.pressed.connect(set_page.bind(p))
		tabs.add_child(b)
		_tabs[p] = b
	# The pages' body: grows to fit (the front door's column scrolls itself) until `fit_screen`
	# gives the panel a height, then it scrolls inside it.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	_cascade_view = CascadeView.new()
	_cascade_view.visible = false
	body.add_child(_cascade_view)
	_list = RichTextLabel.new()
	_list.bbcode_enabled = true
	_list.fit_content = true
	_list.scroll_active = false
	_list.custom_minimum_size = Vector2(500, 0)
	_list.add_theme_font_override("normal_font", DeepFieldTheme.body_font())
	_list.add_theme_font_override("bold_font", DeepFieldTheme._font(DeepFieldTheme.FONT_BODY_PATH, 650))
	_list.add_theme_font_override("mono_font", DeepFieldTheme.mono_font())
	_list.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_CAPTION)
	_list.add_theme_font_size_override("bold_font_size", DeepFieldTheme.FS_CAPTION)
	_list.add_theme_font_size_override("mono_font_size", DeepFieldTheme.FS_CAPTION)
	body.add_child(_list)


func _ready() -> void:
	Session.changed.connect(refresh)


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


## The territory's G: closed → the acts → Money → closed.
func cycle() -> void:
	if not visible:
		page = "acts"
		visible = true
	elif page == "acts":
		page = "money"
	elif page == "money":
		page = "cascade"
	elif page == "cascade":
		page = "notes"
	else:
		visible = false
		return
	_scroll.scroll_vertical = 0
	refresh()


func set_page(p: String) -> void:
	page = p if p in PAGES else "acts"
	_scroll.scroll_vertical = 0
	refresh()


## Over the world: the panel keeps the height its host gives it and its pages scroll
## (a long page, the cascade's eight steps, ran off the bottom of a 720 px screen).
func fit_screen() -> void:
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL


func refresh() -> void:
	for p in _tabs:
		_tabs[p].set_pressed_no_signal(p == page)
	_cascade_view.visible = visible and page == "cascade"
	if not visible:
		return
	if page == "cascade":
		_title.text = "GUIDE · the cascade"
		_cascade_page()
		return
	if page == "notes":
		_title.text = "GUIDE · codex notes"
		_list.text = CodexNotes.text() + "[color=#8e97a9]G again: close[/color]"
		return
	if page == "money":
		_title.text = "GUIDE · money"
		_list.text = money_text()
		return
	_title.text = "GUIDE · the acts"
	var flags := Acts.flags_for(Session.wallet)
	var done := Acts.evaluate(Session.player, Session.readiness, Session.bars, flags, Session.forged_lau != "")
	var cur := Acts.current(done)
	var act := ""
	var t := ""
	if Session.wallet == "":
		t += "[color=#ffd27a]No wallet connected: only the Prologue can be checked.[/color]\n"
	for l in Acts.LEVELS:
		if l["act"] != act:
			act = l["act"]
			t += "\n[color=#8e97a9]%s[/color]\n" % act.to_upper()
		var ok: bool = done.get(l["key"], false)
		var mark := "[color=#64e3a8]✓[/color]" if ok else ("[color=#a8e6ff]▸[/color]" if l["key"] == cur else "[color=#5d6578]○[/color]")
		t += "%s  %s\n" % [mark, l["title"] if l["key"] != cur else "[b]%s[/b]" % l["title"]]
		if l["key"] == cur:
			if l["code"] != "—":
				t += "    [code]%s[/code]\n" % l["code"]
			t += "    %s\n    [color=#8e97a9]%s[/color]\n" % [l["plain"], l["how"]]
	t += "\n" + SkillCodex.summary(done)
	t += "\n[color=#8e97a9]G again: Money[/color]"
	_list.text = t


## "1–2 Ⓐ": the cheapest and dearest drink in the price table.
static func drink_range() -> String:
	var lo := 1 << 30
	var hi := 0
	for id in Prices.DRINKS:
		lo = mini(lo, int(Prices.DRINKS[id]))
		hi = maxi(hi, int(Prices.DRINKS[id]))
	if hi == 0:
		return "—"
	return Prices.text(lo) if lo == hi else "%d–%s" % [lo, Prices.text(hi)]


## "Wild → Outpost → … → Capital"
static func tier_ladder() -> String:
	var names: Array[String] = []
	for t in Development.TIERS:
		names.append(String(t["name"]))
	return " → ".join(names)


## The Money page (pure: prices from Prices, tiers from Development).
static func money_text() -> String:
	const PLS := "#ffd59a"
	const AFF := "#ff8fd0"
	const GROW := "#64e3a8"
	const YUE := "#c7a6ff"
	const DIM := "#8e97a9"
	var a := Prices.SYMBOL
	var pts: Array[String] = [
		"[color=%s][b]PLS pays gas.[/b][/color] Every move you sign, a Su, a room line or a payment, costs a little PLS. Swap %s for PLS at the Swap Hall." % [PLS, a],
		"[color=%s][b]%s AFFECTION is the everyday money:[/b][/color] what you spend here, gift to friends and trade." % [AFF, a],
		"[color=%s][b]Prices here:[/b][/color] a play, ride, vehicle or jump %s · %d plays for %s (one approval, gas once) · drinks %s · the rocket %s. You pay [b]this QING[/b] (its own balance); a play counts once its receipt is read." % [AFF, Prices.play_text(), Prices.STRIP_PLAYS, Prices.strip_text(), drink_range(), Prices.text(Prices.ROCKET)],
		"[color=%s][b]What grows this territory:[/b][/color] a Su, or a line in the Room, adds this QING's Ω to your bar here. Bars only grow. The tier, %s, comes from them, and the world builds from it." % [GROW, tier_ladder()],
		"[color=%s][b]Plainly:[/b][/color] holding %s, or paying it here, raises no bar and no tier. Moves grow territories; %s pays for fun." % [GROW, a, a],
		"[color=%s][b]Ω[/b][/color] = the Fornax this QING holds ÷ its Entropy, the same for everyone. Anyone who sends it Fornax raises Ω for all." % GROW,
		"[color=%s][b]YUE:[/b][/color] +1 per Su, your score here. At the YUE Exchange it is also a desk: Hong buys a QING's token, Hung sells it." % YUE,
		"[color=%s][b]Four holdings[/b][/color] (Fomalhaute and Fornax on your LAU, Tethys, qZů) make Beat work. [color=%s]Not live yet: WORLD · WAR · GWAT · VITUS · H2O.[/color]" % [YUE, DIM],
	]
	var t := ""
	for i in pts.size():
		t += "[color=%s]%d[/color]  %s\n" % [DIM, i + 1, pts[i]]
	t += "\n[color=%s]More, with live figures: [/color][color=#a8e6ff]%s[/color]\n[color=%s]G again: the cascade[/color]" % [DIM, MONEY_URL, DIM]
	return t


## The cascade page: the territory you stand in, read from your wallet (a fresh read when stale).
func _cascade_page() -> void:
	var qing := GameManager.territory_address
	var ps: PlayerState = Session.player
	if qing == "":
		_cascade = {"ok": false, "error": "stand in a territory: the cascade runs at its QING"}
	elif Session.wallet == "" or ps == null or not ps.has_lau():
		_cascade = {"ok": false, "error": "connect a wallet with a LAU: the cascade starts from your Soul"}
	else:
		var key := "%s|%s" % [Session.wallet, qing]
		var now := Time.get_ticks_msec() / 1000.0
		if (key != _cascade_key or now - _cascade_at > CASCADE_FRESH_S) and not _cascade_busy:
			_read_cascade(key, ps.lau, qing)
			if key != _cascade_key:
				_cascade = {"ok": false, "error": "reading…"}
	_cascade_view.apply(_cascade)
	_list.text = Cascade.text(_cascade) + "\n[color=#8e97a9]G again: the notes[/color]"


func _read_cascade(key: String, lau: String, qing: String) -> void:
	_cascade_busy = true
	var got: Dictionary = await Cascade.read(Session.wallet, lau, qing)
	_cascade_busy = false
	_cascade_key = key
	_cascade_at = Time.get_ticks_msec() / 1000.0
	_cascade = got
	if visible and page == "cascade":
		_cascade_view.apply(_cascade)
		_list.text = Cascade.text(_cascade) + "\n[color=#8e97a9]G again: the notes[/color]"
