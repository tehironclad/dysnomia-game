class_name BreederPanel
extends CanvasLayer
## Her DNA breeder (WP 25.2, LEARNINGS §151; DnaBreeder her rules, DnaArena her dust battle). Two lines said in this
## room are the parents: their first 32 bytes are their DNA, the later line's block the seed. Breed mixes them evenly
## (her Breed); then fight for one of them in her arena: steer the attractor (move the mouse over the arena, hold the
## button to pull harder) until one colour's dust is gone. The child takes 85 % after the survivor: a story cut from
## both lines' words, her bear and her sigil from its DNA. Her Life mode turns the dust into cells (paint with the mouse).
## Keep a child (this computer: LitterBook) or post it as your own line ("🧬 …", the chat bar's own path). Free; nothing
## is signed unless you post it. Esc leaves.

signal closed

const ACCENT := Color("#00f2fe")
const ARENA := Vector2(600, 320)
const PREVIEW_A := "PREVIEW · not a room line · the Heart is warm tonight, who is stoking the town?"
const PREVIEW_B := "PREVIEW · not a room line · fuel the Void and the bears will dance at the next block"

var feed: RoomFeed
var wallet := ""
var preview := false          ## tools' stills: no sound, nothing kept
var post_to: Callable         ## a place with its own board (the Void): opens it with the line drafted; else the chat bar
var lines: Array = []         ## parents to pick from (newest first)
var fallback := false         ## the lines are the tools' labelled PREVIEW texts (the room's were not read yet)
var ia := 0
var ib := 1
var a := {}
var b := {}
var seed := 0
var dna := PackedByteArray()  ## the child's DNA as it stands (her currentDna)
var child_text := ""
var arena: DnaArena
var life := false
var grid: Array = []
var log_lines: Array = []
var kept := false
var _acc := 0.0
var _life_acc := 0.0
var _last_log_ms := -1000
var _t := 0.0
var _arena_c: Control
var _bear_c: Control
var _sigil_c: Control
var _pa: Label
var _pb: Label
var _seed_l: Label
var _child: Label
var _hex: Label
var _hud: Label
var _status: Label
var _life_b: Button
var _keep_b: Button
var _say_b: Button
var _breed_b: Button
var _player: AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _beeps := 0


static func open_for(tree: SceneTree, room: RoomFeed, still: bool = false) -> BreederPanel:
	var old := tree.root.get_node_or_null("BreederLayer")
	if old:
		old.queue_free()
	var p := BreederPanel.new()
	p.name = "BreederLayer"
	p.preview = still
	p.feed = room
	p.wallet = Session.wallet
	tree.root.add_child(p)
	return p


func _ready() -> void:
	layer = 96
	ChatInputGuard.suspend()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.02, 0.03, 0.07, 0.97)
	for side in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + side, 12)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v0 := VBoxContainer.new()
	v0.add_theme_constant_override("separation", 5)
	card.add_child(v0)
	var head := HBoxContainer.new()
	v0.add_child(head)
	var t := Label.new()
	t.text = "DNA BREEDER · TWO LINES OF THIS ROOM, ONE CHILD"
	t.theme_type_variation = "DisplayLabel"
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	t.add_theme_color_override("font_color", ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	GrowlPanel._button(head, "Close (%s)" % ControlsHelp.key_of("ui_cancel"), close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v0.add_child(row)
	# Left: the parents, the breed, the child.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(450, 0)
	left.add_theme_constant_override("separation", 4)
	row.add_child(left)
	_pa = _parent_row(left, "A", DnaBreeder.CYAN)
	_pb = _parent_row(left, "B", DnaBreeder.MAGENTA)
	_seed_l = GrowlPanel._label(left, DeepFieldTheme.FS_SMALL, DeepFieldTheme.MUTED)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	left.add_child(btns)
	_breed_b = GrowlPanel._button(btns, "🧬 Breed (and fight)", breed)
	_life_b = GrowlPanel._button(btns, "👾 Life mode", toggle_life)
	var ch := GrowlPanel._label(left, DeepFieldTheme.FS_SMALL, DnaBreeder.MAGENTA)
	ch.text = "THE CHILD"
	_child = GrowlPanel._label(left, DeepFieldTheme.FS_BODY, DeepFieldTheme.INK)
	_child.custom_minimum_size = Vector2(450, 64)
	_hex = GrowlPanel._label(left, DeepFieldTheme.FS_CAPTION, DnaBreeder.MAGENTA)
	_hex.custom_minimum_size = Vector2(450, 0)
	var kb := HBoxContainer.new()
	kb.add_theme_constant_override("separation", 6)
	left.add_child(kb)
	_keep_b = GrowlPanel._button(kb, "Keep it (this computer)", keep)
	_say_b = GrowlPanel._button(kb, "Post it as my line…", say)
	# Right: the arena, her HUD, the bear and the sigil, her log.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	row.add_child(right)
	_arena_c = Control.new()
	_arena_c.custom_minimum_size = ARENA
	_arena_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_arena_c.draw.connect(_draw_arena)
	_arena_c.gui_input.connect(_arena_input)
	right.add_child(_arena_c)
	_hud = GrowlPanel._label(right, DeepFieldTheme.FS_SMALL, DeepFieldTheme.ICE)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", 10)
	right.add_child(under)
	_sigil_c = Control.new()
	_sigil_c.custom_minimum_size = Vector2(120, 120)
	_sigil_c.draw.connect(_draw_sigil.bind(_sigil_c))
	under.add_child(_sigil_c)
	_bear_c = Control.new()
	_bear_c.custom_minimum_size = Vector2(120, 120)
	_bear_c.draw.connect(_draw_bear.bind(_bear_c))
	under.add_child(_bear_c)
	var logc := Control.new()
	logc.custom_minimum_size = Vector2(340, 120)
	logc.name = "Log"
	logc.draw.connect(func(): _draw_log(logc))
	under.add_child(logc)
	_status = GrowlPanel._label(v0, DeepFieldTheme.FS_SMALL, Color("#ffe3a3"))
	_status.custom_minimum_size = Vector2(1060, 0)
	var foot := GrowlPanel._label(v0, DeepFieldTheme.FS_CAPTION, DeepFieldTheme.MUTED)
	foot.custom_minimum_size = Vector2(1060, 0)
	foot.text = "From Maria's dna_breeder.html: DNA = a text's first 32 bytes, the crossover and word mixing, the traits, the bear and the sigil, " \
		+ "the dust battle and its 85 % to the survivor, Life. Ours: the parents are real lines of this room (Maria's were her rooms' texts on a contract " \
		+ "that only ran on her own computer), the seed is the later line's block, a child is kept on this computer or posted by you."
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = 0.1
	_player.stream = gen
	add_child(_player)
	if not preview and DisplayServer.get_name() != "headless":
		_player.play()
		_gen = _player.get_stream_playback()
	_gather()
	if feed and not feed.lines_changed.is_connected(_on_lines):
		feed.lines_changed.connect(_on_lines)
	_pick()


func _parent_row(parent: Control, which: String, col: Color) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	parent.add_child(h)
	var l := GrowlPanel._label(h, DeepFieldTheme.FS_SMALL, col)
	l.text = "PARENT " + which
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(80, 0)
	GrowlPanel._button(h, "◀", func(): _step(which, 1))
	GrowlPanel._button(h, "▶", func(): _step(which, -1))
	var body := GrowlPanel._label(parent, DeepFieldTheme.FS_SMALL, DeepFieldTheme.INK)
	body.custom_minimum_size = Vector2(450, 40)
	return body


## The room's lines the chain carries, newest first (a free "say" line has no block: never a parent).
func _gather() -> void:
	lines.clear()
	fallback = false
	if feed:
		for i in range(feed.lines.size() - 1, -1, -1):
			var l: Dictionary = feed.lines[i]
			if ChatLines.is_chain_shaped(l) and String(l.get("text", "")).strip_edges() != "":
				lines.append(l)
			if lines.size() >= 80:
				break
	if lines.size() < 2 and preview:
		fallback = true
		lines = [{"text": PREVIEW_A, "block": 0, "tx": "", "log_index": 0, "name": "PREVIEW"},
			{"text": PREVIEW_B, "block": 0, "tx": "", "log_index": 1, "name": "PREVIEW"}]


func _on_lines(_ls: Array) -> void:
	var had := lines.size() if not fallback else 0
	_gather()
	if had < 2 and lines.size() >= 2 and not fallback:
		_pick()


func _step(which: String, d: int) -> void:
	if lines.size() < 2:
		return
	if which == "A":
		ia = posmod(ia + d, lines.size())
	else:
		ib = posmod(ib + d, lines.size())
	_pick()


func _pick() -> void:
	arena = null
	life = false
	kept = false
	_life_b.text = "👾 Life mode"
	if lines.size() < 2:
		a = {}
		b = {}
		var why := "this room's lines are still being read" if feed and feed.loading else "fewer than two lines of this room were read"
		_pa.text = "—  (%s)" % why
		_pb.text = "—"
		_seed_l.text = "seed: —"
		_child.text = "—"
		_hex.text = ""
		dna = PackedByteArray()
		_buttons()
		_redraw()
		return
	ia = clampi(ia, 0, lines.size() - 1)
	ib = clampi(ib, 0, lines.size() - 1)
	a = DnaBreeder.parent_of(lines[ia])
	b = DnaBreeder.parent_of(lines[ib])
	_pa.text = _parent_text(a, ia)
	_pb.text = _parent_text(b, ib)
	seed = DnaBreeder.seed_of(a, b)
	_seed_l.text = "seed: %s  ·  DNA A %s…  ·  B %s…" % [("block %d (the later line's)" % seed) if seed > 0 else "— (PREVIEW)",
		DnaBreeder.dna_of(a["text"]).hex_encode().substr(0, 12), DnaBreeder.dna_of(b["text"]).hex_encode().substr(0, 12)]
	var c := DnaBreeder.child(a["text"], b["text"], seed)
	dna = c["dna"]
	child_text = c["text"]
	_show_child("")
	_status.text = "Breed mixes them evenly. Press Breed to fight for one of them: steer the dust over the arena, hold the button to pull harder." \
		if ia != ib else "Both parents are the same line: pick another with ◀ ▶."
	_buttons()
	_redraw()


func _parent_text(p: Dictionary, i: int) -> String:
	var who := String(p.get("name", ""))
	var at := ("block %d" % int(p["block"])) if int(p["block"]) > 0 else "PREVIEW"
	return "“%s”\n%d of %d · %s%s" % [DnaBreeder.cut16(String(p["text"]), 120), i + 1, lines.size(), at, (" · " + who) if who != "" else ""]


func _show_child(prefix: String) -> void:
	_child.text = prefix + child_text
	_hex.text = "DNA " + DnaBreeder.hex(dna)
	_hud.text = DnaBreeder.traits_line(dna) + ("  ·  cyan (A) %d %% · magenta (B) %d %%" % [roundi(arena.bias_a * 100.0), 100 - roundi(arena.bias_a * 100.0)] if arena else "")


## Her Breed: the even child, then her dust battle starts.
func breed() -> void:
	if a.is_empty() or ia == ib:
		return
	life = false
	_life_b.text = "👾 Life mode"
	var c := DnaBreeder.child(a["text"], b["text"], seed)
	dna = c["dna"]
	child_text = c["text"]
	arena = DnaArena.new(DnaBreeder.dna_of(a["text"]), DnaBreeder.dna_of(b["text"]), seed)
	kept = false
	_log("SEED %d · CYAN %d VS MAGENTA %d" % [seed, arena.count_a, arena.count_b])
	_status.text = "Fight: the child takes 85 % after the colour that survives. Cyan is A, magenta is B."
	_show_child("")
	_buttons()


func toggle_life() -> void:
	if a.is_empty():
		return
	life = not life
	if life:
		grid = DnaBreeder.life_seed(arena.points() if arena else [])
		_life_b.text = "👾 Life mode: ON"
		_log("CONWAY'S GAME OF LIFE ACTIVE. SEEDING GRID.")
		_status.text = "Life mode: the dust became cells. Paint with the mouse; the child's DNA is the living grid's."
	else:
		_life_b.text = "👾 Life mode"
		_log("LIFE MODE PAUSED. RETURNING TO PHYSICS DUST.")
		breed()  # her toggle re-seeds the dust (her Breed again)
	_buttons()


func _process(delta: float) -> void:
	_t += delta
	if preview:
		_redraw()  # tools' stills: the battle is run by preview_run, never by the clock
		return
	if life:
		_life_acc += delta * 1000.0
		if _life_acc >= DnaBreeder.LIFE_MS:
			_life_acc = 0.0
			_life_tick()
	elif arena:
		_acc += delta
		var n := 0
		while _acc >= 1.0 / DnaArena.STEP_HZ and n < 4:
			_acc -= 1.0 / DnaArena.STEP_HZ
			n += 1
			var ended := arena.step()
			for k in arena.kills:
				if Time.get_ticks_msec() - _last_log_ms > 150:
					_last_log_ms = Time.get_ticks_msec()
					_log("COLLISION: %s eliminated %s at (%d,%d)" % ["MAGENTA" if k["team"] == 0 else "CYAN", "CYAN" if k["team"] == 0 else "MAGENTA", int(k["x"]), int(k["y"])])
					_beep()
			if not arena.over:
				child_text = DnaBreeder.story(a["text"], b["text"], seed, arena.bias_a)
			if ended:
				var c := DnaBreeder.child(a["text"], b["text"], seed, arena.winner)
				dna = c["dna"]
				child_text = c["text"]
				_log("SURVIVOR: %s" % ("CYAN (A)" if arena.winner == "A" else "MAGENTA (B)"))
				_status.text = "The %s dust survived: the child takes 85 %% after parent %s. Keep it here, or post it as your line." % [
					"cyan" if arena.winner == "A" else "magenta", arena.winner]
				_buttons()
		_acc = minf(_acc, 0.1)
		_show_child("🔥 SURVIVOR: " if arena.over else "")
	_pump_audio()
	_redraw()


## Her Life tick: the grid steps, the child's DNA is the living grid's, the story's bias the living share × 3.
func _life_tick() -> void:
	var r := DnaBreeder.life_step(grid)
	grid = r["grid"]
	dna = DnaBreeder.life_dna(grid, r["live"])
	child_text = DnaBreeder.story(a["text"], b["text"], seed, DnaBreeder.life_bias(r["live"]))
	_log("LIFE TICK: %d cells alive, %d born, %d died." % [r["live"], r["births"], r["deaths"]])
	if r["stasis"]:
		_log("COSMIC STASIS DETECTED.")
	_beep()
	_show_child("👾 LIFE: ")
	_buttons()


func _redraw() -> void:
	if _arena_c:
		_arena_c.queue_redraw()
		_sigil_c.queue_redraw()
		_bear_c.queue_redraw()
	var lc := find_child("Log", true, false)
	if lc:
		lc.queue_redraw()


func _buttons() -> void:
	var have := not a.is_empty() and ia != ib
	_breed_b.disabled = not have
	_life_b.disabled = not have
	var done := have and ((arena != null and arena.over) or life)
	_keep_b.disabled = not done or kept or preview
	_say_b.disabled = not done or preview or not (post_to.is_valid() or (ChatFeed.hud != null and ChatFeed.bar_allowed()))


func _arena_input(e: InputEvent) -> void:
	if arena == null and not life:
		return
	var s := ARENA.x / maxf(1.0, _arena_c.size.x)
	if e is InputEventMouseMotion:
		var p: Vector2 = e.position * s
		if arena:
			arena.mx = p.x
			arena.my = p.y
		if life and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			DnaBreeder.life_paint(grid, p.x, p.y)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if arena:
			arena.held = e.pressed
		if life and e.pressed:
			var q: Vector2 = e.position * s
			DnaBreeder.life_paint(grid, q.x, q.y)


func keep() -> void:
	if preview or kept or a.is_empty():
		return
	var winner := arena.winner if arena and arena.over and not life else ""
	if LitterBook.keep(wallet, LitterBook.entry(a, b, seed, winner, child_text)):
		kept = true
		_status.text = "Kept on this computer: your litter holds %d." % LitterBook.load_for(wallet).size()
	else:
		_status.text = "Already in your litter."
	_buttons()


## The chat bar opens with "🧬 <child>": you post it, or not (simulate → sign → receipt → re-read).
func say() -> void:
	if child_text == "" or preview:
		return
	var line := DnaBreeder.say_line(child_text)
	if post_to.is_valid():
		close()
		post_to.call(line)
	elif ChatFeed.hud and ChatFeed.bar_allowed():
		close()
		ChatFeed.hud.bar.open(line)


func _log(s: String) -> void:
	log_lines.append(s)
	if log_lines.size() > 6:
		log_lines.pop_front()


func _beep() -> void:
	_beeps += 1


## Her KIM-1 beeper: 1,400 Hz, 8 ms, very quiet.
func _pump_audio() -> void:
	if _gen == null:
		return
	var n := _gen.get_frames_available()
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	if _beeps > 0:
		_beeps = 0
		for i in mini(n, 176):
			var s := sin(TAU * 1400.0 * i / 22050.0) * 0.06 * (1.0 - i / 176.0)
			buf[i] = Vector2(s, s)
	_gen.push_buffer(buf)


func _draw_arena() -> void:
	var c := _arena_c
	var k := c.size.x / ARENA.x
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#040612"))
	if dna.size() == DnaBreeder.LEN:
		var tr := DnaBreeder.traits(dna)
		var gc := DnaBreeder.hsl(tr["hue"], 0.8, 0.5)
		gc.a = 0.07
		var wave: float = sin(_t * (tr["osc"] / 10.0)) * 10.0 * k
		var sx: float = c.size.x / tr["grid"]
		var sy: float = c.size.y / (tr["grid"] * 0.66)
		var x := 0.0
		while x < c.size.x:
			c.draw_line(Vector2(x + wave, 0), Vector2(x - wave, c.size.y), gc, 1.0)
			x += sx
		var y := 0.0
		while y < c.size.y:
			c.draw_line(Vector2(0, y + wave), Vector2(c.size.x, y - wave), gc, 1.0)
			y += sy
	if life:
		var cw := c.size.x / DnaBreeder.LIFE_COLS
		var chh := c.size.y / DnaBreeder.LIFE_ROWS
		for r in DnaBreeder.LIFE_ROWS:
			for col in DnaBreeder.LIFE_COLS:
				if grid[r][col] == 1:
					c.draw_rect(Rect2(col * cw, r * chh, cw - 1, chh - 1), Color(1, 0.84, 0, 0.75))
		return
	if arena == null:
		HerGamePanel.text(c, Vector2(16, c.size.y * 0.5), "Pick two lines, then Breed: the dust fights here.", DeepFieldTheme.MUTED, DeepFieldTheme.FS_SMALL)
		return
	var hue := float(DnaBreeder.traits(dna)["hue"])
	var ring := Color("#ffd700") if arena.held else DnaBreeder.hsl(hue, 0.9, 0.5)
	c.draw_arc(Vector2(arena.mx, arena.my) * k, (25.0 + sin(_t * 5.0) * 5.0) * k, 0, TAU, 40, ring, 2.0, true)
	for p in arena.dust:
		var col := DnaBreeder.hsl(p["hue"], 0.95, 0.6)
		col.a = 0.85
		c.draw_circle(Vector2(p["x"], p["y"]) * k, p["size"] * k, col)
	HerGamePanel.text(c, Vector2(10, 18), "A (cyan) %d%%" % roundi(arena.bias_a * 100.0), Color.WHITE, DeepFieldTheme.FS_MIN)
	HerGamePanel.text(c, Vector2(10, 18), "B (magenta) %d%%" % (100 - roundi(arena.bias_a * 100.0)), Color.WHITE,
		DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_RIGHT, c.size.x - 20.0)
	if arena.over:
		var f := DnaBreeder.CYAN if arena.winner == "A" else DnaBreeder.MAGENTA
		f.a = 0.25
		c.draw_rect(Rect2(Vector2.ZERO, c.size), f)


func _draw_log(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.02, 0.02, 0.02))
	HerGamePanel.text(c, Vector2(6, 16), "KIM-1 DATA LOG", DnaBreeder.MAGENTA, DeepFieldTheme.FS_MIN)
	var rows: Array = []
	for l in log_lines:
		rows.append_array(_wrap(String(l), 28))
	var from := maxi(0, rows.size() - 5)
	for i in range(from, rows.size()):
		HerGamePanel.text(c, Vector2(6, 36 + (i - from) * 19), rows[i], Color("#ff6fb0"), DeepFieldTheme.FS_MIN)


static func _wrap(s: String, n: int) -> Array:
	var out: Array = []
	var cur := ""
	for w in s.split(" ", false):
		if cur != "" and cur.length() + 1 + w.length() > n:
			out.append(cur)
			cur = ""
		cur = w if cur == "" else cur + " " + w
	if cur != "":
		out.append(cur)
	return out


## Her drawPhenotypeBear on a 120-unit canvas.
func _draw_bear(c: Control) -> void:
	draw_bear(c, dna)


func _draw_sigil(c: Control) -> void:
	draw_sigil(c, dna, _t)


## The bear on a 120-unit square (also the Dust Arena's pillar, WP 26.2).
static func draw_bear(c: Control, dna: PackedByteArray) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0, 0, 0, 0.5))
	if dna.size() != DnaBreeder.LEN:
		return
	var br := DnaBreeder.bear(dna)
	var o := Vector2(60, 60)
	var es: float = br["ear_scale"]
	for sx in [-1.0, 1.0]:
		var ep := o + Vector2(22.0 * sx, -22.0)
		c.draw_circle(ep, 14.0 * es, br["fur"])
		c.draw_arc(ep, 14.0 * es, 0, TAU, 28, br["ear"], 2.0, true)
		c.draw_circle(ep, 7.0 * es, br["ear"])
	var hw: float = br["head"]
	c.draw_circle(o, hw - 10.0, br["fur"])
	c.draw_arc(o, hw - 10.0, 0, TAU, 40, Color(1, 1, 1, 0.2), 1.0, true)
	for sx in [-1.0, 1.0]:
		c.draw_circle(o + Vector2(14.0 * sx, -6), 5.0, br["eye"])
		c.draw_circle(o + Vector2(14.0 * sx, -6), 2.0, Color.WHITE)
	_ellipse(c, o + Vector2(0, 10), Vector2(16, 12), br["snout"])
	var ns: float = br["nose_scale"]
	_ellipse(c, o + Vector2(0, 6), Vector2(7.0 * ns, 5.0 * ns), Color.BLACK)
	var pts := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		var p0 := Vector2(-8, 12)
		var p1 := Vector2(0, 12.0 + float(br["mouth"]))
		var p2 := Vector2(8, 12)
		pts.append(o + p0.lerp(p1, u).lerp(p1.lerp(p2, u), u))
	c.draw_polyline(pts, Color.BLACK, 1.8, true)
	if br["mech"]:
		var m := Color(0, 0.94, 1, 0.6)
		c.draw_line(o + Vector2(-hw + 15, 0), o + Vector2(-18, 0), m, 1.0)
		c.draw_line(o + Vector2(18, 0), o + Vector2(hw - 15, 0), m, 1.0)


static func _ellipse(c: Control, at: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(at + Vector2(cos(t) * r.x, sin(t) * r.y))
	c.draw_colored_polygon(pts, col)


## Her generateEmblem (her 100-unit box, drawn at 1.2).
## The sigil on a 120-unit square, spinning with `t` seconds (also the Dust Arena's pillar).
static func draw_sigil(c: Control, dna: PackedByteArray, _t: float) -> void:
	c.draw_circle(Vector2(60, 60), 60, Color(0, 0, 0, 0.5))
	if dna.size() != DnaBreeder.LEN:
		return
	var s := DnaBreeder.sigil(dna)
	var k := 1.2
	var o := Vector2(60, 60)
	for i in int(s["rings"]):
		var col: Color = s["a"]
		col.a = 0.45 - i * 0.12
		var r := (float(s["outer"]) - i * 7.0) * k
		var dash: float = s["dash"][i] * k
		var steps := int(TAU * r / dash)
		for j in steps:
			if j % 2 == 0:
				c.draw_arc(o, r, TAU * j / steps, TAU * (j + 1) / steps, 3, col, 1.2, true)
	var spin := fmod(_t * 30.0, 360.0)
	var pulse := 1.0 + sin(_t * 5.0) * 0.15
	var poly := PackedVector2Array()
	var axes := int(s["axes"])
	for i in axes:
		var ang := deg_to_rad(spin) + i * TAU / axes - PI * 0.5
		var d := Vector2(cos(ang), sin(ang))
		var p2 := o + d * float(s["outer"]) * k
		c.draw_line(o + d * float(s["inner"]) * k, p2, s["a"].lerp(s["b"], 0.5), 1.5, true)
		poly.append(p2)
	poly.append(poly[0])
	c.draw_polyline(poly, s["b"], 1.2, true)
	var ca: Color = s["a"]
	ca.a = 0.85
	var cb: Color = s["b"]
	cb.a = 0.85
	match int(s["core"]):
		0:
			c.draw_circle(o, 8.0 * pulse * k, ca)
		1:
			var q := 7.0 * pulse * k * sqrt(2.0)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -q), o + Vector2(q, 0), o + Vector2(0, q), o + Vector2(-q, 0)]), ca)
		2:
			var a2 := 2.0 * pulse * k
			var b2 := 10.0 * pulse * k
			c.draw_rect(Rect2(o - Vector2(a2, b2), Vector2(a2 * 2, b2 * 2)), cb)
			c.draw_rect(Rect2(o - Vector2(b2, a2), Vector2(b2 * 2, a2 * 2)), cb)
		_:
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -10 * pulse * k), o + Vector2(8 * pulse * k, 5 * pulse * k),
				o + Vector2(-8 * pulse * k, 5 * pulse * k)]), ca)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if feed and feed.lines_changed.is_connected(_on_lines):
		feed.lines_changed.disconnect(_on_lines)
	ChatInputGuard.restore()
	closed.emit()
	queue_free()


## Tools: her Life mode for `ticks` ticks after a short battle.
func preview_life(ticks: int) -> void:
	preview_run(90, "A")
	toggle_life()
	for i in ticks:
		_life_tick()


## Tools: run the battle with the attractor parked on A's side (or B's) until it ends, or for `steps` steps.
func preview_run(steps: int, side: String = "A") -> void:
	if arena == null:
		breed()
	arena.mx = DnaBreeder.W * (0.25 if side == "A" else 0.75)
	arena.held = true
	for i in steps:
		var ended := arena.step()
		if not arena.over:
			child_text = DnaBreeder.story(a["text"], b["text"], seed, arena.bias_a)
		if ended:
			var c := DnaBreeder.child(a["text"], b["text"], seed, arena.winner)
			dna = c["dna"]
			child_text = c["text"]
			_log("SURVIVOR: %s" % ("CYAN (A)" if arena.winner == "A" else "MAGENTA (B)"))
			_status.text = "The %s dust survived: the child takes 85 %% after parent %s." % ["cyan" if arena.winner == "A" else "magenta", arena.winner]
			break
	_show_child("🔥 SURVIVOR: " if arena.over else "")
	_buttons()
