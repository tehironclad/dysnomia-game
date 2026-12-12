class_name OpenSeatMark
extends Node3D
## Who waits for a partner here (WP 27.3, LEARNINGS §166): a lit ring on the floor and a line over it at a place for two,
## on every machine in the town, from the game server's open seats (Invites.open_seats: verified wallets; the name shown is
## the chain's). Hidden when nobody waits. "You wait for a partner here" when it is you.

var game := ""
var _ring: MeshInstance3D
var _label: Label3D


static func place(parent: Node3D, p_game: String, local: Vector3) -> OpenSeatMark:
	var m := OpenSeatMark.new()
	m.game = p_game
	m.position = local
	parent.add_child(m)
	return m


func _ready() -> void:
	_ring = NothingStations._ring(self, 0.55, 0.035, Vector3(0, 0.03, 0), NothingStations.glow(Color("#7cf2b0"), 1.8), Vector3.ZERO)
	_label = Label3D.new()
	_label.font = DeepFieldTheme.mono_font()
	_label.font_size = 24
	_label.pixel_size = 0.0042
	_label.outline_size = 7
	_label.modulate = Color("#9af5c4")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 1.15, 0)
	_label.width = 560
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)
	var inv := get_node_or_null("/root/Invites")
	if inv:
		inv.open_changed.connect(func(_r): _show())
		inv.tables_changed.connect(func(_r): _show())
	_show()


## Pure: the mark's line for the rows waiting at this game ("" = hidden).
static func line_of(rows: Array, me: String, name: Callable) -> String:
	if rows.is_empty():
		return ""
	if String(rows[0]["w"]) == me:
		return "You wait for a partner here\nUse: stop waiting"
	var more := " (+%d)" % (rows.size() - 1) if rows.size() > 1 else ""
	return "%s waits for a partner%s\nUse: join them" % [String(name.call(String(rows[0]["w"]))), more]


func _show() -> void:
	var inv := get_node_or_null("/root/Invites")
	var here := String(GameManager.territory_address).to_lower()
	var t := line_of(inv.open_at(here, game) if inv else [], String(inv.me()) if inv else "", func(w): return String(inv.name_of(w))) \
		if inv and here != "" else ""
	visible = t != ""
	_label.text = t
