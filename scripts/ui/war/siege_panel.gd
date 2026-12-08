class_name SiegePanel
extends PanelContainer
## The siege (Phase 14.6, LEARNINGS §81): your party's turn order at its marked cell (Siege), over the war table. Each
## reported tx (NetParty turns, passed on by the game server) is read here, transaction and receipt, before it counts:
## from the member, to WORLD (Code at the mark) or WAR (Faa here), status 1. Before WORLD is deployed nothing can be
## checked, so every turn waits and reported hashes show as unchecked. Nothing is sent to the chain from this panel.

signal closed

const GOLD := Color("#ffd27a")
const GOOD := Color("#64e3a8")
const MUTED := Color("#9aa3b5")
const BAD := Color("#ff8a7a")

static var _ref: WeakRef = null

var territory: Dictionary = {}
var party: Dictionary = {}
var proven := {}  ## tx → Siege.prove() result (ok or why), cached for this panel
var preview_proofs: Array = []  ## --siege=N: PREVIEW proofs (screenshots only; never read, labelled)
var _title: Label
var _line: Label
var _rows: VBoxContainer
var _aside: Label
var _tx: LineEdit
var _send: Button
var _say: Label
var _queued := false


static func open(host: Node, p_territory: Dictionary) -> SiegePanel:
	if _ref != null and _ref.get_ref() != null:
		(_ref.get_ref() as SiegePanel).close()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "SiegeLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := SiegePanel.new()
	p.territory = p_territory
	center.add_child(p)
	host.add_child(layer)
	p.closed.connect(func(): layer.queue_free())
	_ref = weakref(p)
	return p


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(GOLD, 0.98)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(720, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var x := Button.new()
	x.text = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	_line = _label(box, GOLD, DeepFieldTheme.FS_CAPTION)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	box.add_child(_rows)
	_aside = _label(box, MUTED, DeepFieldTheme.FS_MIN)
	var rep := HBoxContainer.new()
	rep.add_theme_constant_override("separation", 8)
	box.add_child(rep)
	_tx = LineEdit.new()
	_tx.placeholder_text = "your turn's tx: Code or Faa (0x + 64 hex)"
	_tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep.add_child(_tx)
	_send = Button.new()
	_send.text = "Report my turn"
	_send.pressed.connect(_report)
	rep.add_child(_send)
	_say = _label(box, MUTED, DeepFieldTheme.FS_MIN)
	var foot := _label(box, MUTED, DeepFieldTheme.FS_MIN)
	foot.text = ("The turn order is ours: the party in arrival order takes at the mark, then raids. The game server only passes "
		+ "hashes on; this game reads every transaction and receipt itself before a turn counts. Code and Faa are not sent "
		+ "from here: WORLD and WAR are not deployed.")


func _label(parent: Node, c: Color, fs: int) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_size_override("font_size", fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(688, 0)
	parent.add_child(l)
	return l


func _ready() -> void:
	var net := get_node_or_null("/root/Net")
	if net != null and net.has_signal("party_changed"):
		net.party_changed.connect(_on_party)
	if party.is_empty() and net != null and net.get("party") is Dictionary:
		party = net.party
	refresh()


func _on_party(pt: Dictionary) -> void:
	party = pt
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## The proving context for a member (Siege.judge's ctx); world/war "" before launch.
func _ctx(member: String) -> Dictionary:
	var mk: Dictionary = party.get("mark", {})
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var c := LaunchSmoke.centre_args(String(WorldRules.LAUNCH["order"]), lat_w, lon_w)
	return {"qing": String(territory.get("address", "")), "member": member,
		"world": World.address_of("WORLD") if World.is_live() else "", "war": World.address_of("WAR") if World.is_live() else "",
		"vitus": String(World.found.get("WORLD", {}).get("points", {}).get("vitus", "")),
		"cell_args": WorldCells.cell_args(c, int(mk.get("di", 0)), int(mk.get("dj", 0)))}


func refresh() -> void:
	var here := String(territory.get("address", "")).to_lower()
	_title.text = "THE SIEGE · %s" % String(territory.get("name", "—"))
	for r in _rows.get_children():
		r.queue_free()
	if party.is_empty() or String(party.get("qing", "")).to_lower() != here:
		_line.text = "No party here: a siege is played by a party of two or three in its own QING."
		_aside.text = ""
		_send.disabled = true
		return
	if not party.has("mark"):
		_line.text = "No target yet: mark a cell on the war table first (the siege is at the party's mark)."
		_aside.text = ""
		_send.disabled = true
		return
	var mk: Dictionary = party["mark"]
	var words := NetParty.cell_words(int(mk["di"]), int(mk["dj"]))
	var proofs: Array = preview_proofs.duplicate()
	var unchecked: Array = []
	for t in party.get("turns", []):
		var tx := String(t["tx"])
		if not proven.has(tx):
			proven[tx] = {"ok": false, "why": "checking…"}
			_prove(tx, String(t["w"]))
		var pr: Dictionary = proven[tx]
		if pr.get("ok", false):
			proofs.append(pr)
		else:
			unchecked.append("tx %s… (%s): %s" % [tx.left(10), _name(String(t["w"])), String(pr["why"])])
	var st := Siege.state(party, proofs)
	_line.text = ("PREVIEW · " if not preview_proofs.is_empty() else "") + "target %s · %s" % [words, String(st["line"])]
	for t in st["turns"]:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.add_theme_color_override("font_color", {"done": GOOD, "now": GOLD}.get(String(t["state"]), MUTED))
		l.text = Siege.row_text(t, words)
		_rows.add_child(l)
	var aside: Array = []
	for p in st["out"]:
		aside.append("out of turn (real, not counted): %s · tx %s…" % [_name(String(p["w"])), String(p["tx"]).left(10)])
	aside.append_array(unchecked)
	_aside.text = "\n".join(aside) if not aside.is_empty() else ("Waiting for WORLD: no turn can be played or proven yet." if not World.is_live() else "")
	var net := get_node_or_null("/root/Net")
	_send.disabled = net == null or net.client == null or not net.client.has_siege()
	_send.tooltip_text = "Passes the hash to your party; each of their games reads its receipt." if not _send.disabled \
		else "This game server passes no siege turns (no \"siege\"), or you are offline."


func _prove(tx: String, member: String) -> void:
	var r: Dictionary = await Siege.prove(tx, _ctx(member))
	if not is_instance_valid(self):
		return
	proven[tx] = r
	if not _queued:
		_queued = true
		_refresh_later.call_deferred()  # never inside the refresh that asked (a proof can answer at once)


func _refresh_later() -> void:
	_queued = false
	refresh()


func _name(w: String) -> String:
	for m in party.get("members", []):
		if String(m["w"]) == w:
			return String(m["n"]) if String(m["n"]) != "" else NetProto.short_wallet(w)
	return NetProto.short_wallet(w)


func _report() -> void:
	var net := get_node_or_null("/root/Net")
	if net == null:
		return
	var why: String = net.report_turn(_tx.text.strip_edges())
	_say.text = why if why != "" else "Sent to your party: each of their games reads the receipt before it counts."
	if why == "":
		_tx.text = ""
