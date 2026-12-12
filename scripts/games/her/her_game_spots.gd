class_name HerGameSpots
extends Node
## Where her mini-games are played from, in a territory: a spot (world x, z), its reach, its prompt and the panel it
## opens (HerGamePanel). One prompt at a time (the nearest), Use opens it, the player waits while it is open.

var spots: Array = []     ## [{id, at: Vector2 (world), reach, prompt, open: Callable → HerGamePanel}]
var _hud
var _player: Node3D
var _near := -1
var _panel: CanvasLayer  ## the open game or desk (HerGamePanel, HerDesk, HoldingsLayer: each has closed(score))


func setup(hud, player: Node3D) -> void:
	name = "HerGameSpots"
	_hud = hud
	_player = player


func add(id: String, at: Vector2, reach: float, prompt: String, open: Callable) -> void:
	spots.append({"id": id, "at": at, "reach": reach, "prompt": prompt, "open": open})


func is_open() -> bool:
	return _panel != null and is_instance_valid(_panel)


func _process(_d: float) -> void:
	if _player == null or _hud == null or is_open() or not _player.is_visible_in_tree():
		return
	var p := Vector2(_player.global_position.x, _player.global_position.z)
	var best := -1
	var bd := INF
	for i in spots.size():
		var d := p.distance_to(spots[i].at)
		if d < float(spots[i].reach) and d < bd:
			bd = d
			best = i
	if best != _near:
		_near = best
		if best >= 0:
			_hud.show_prompt("%s  %s" % [ControlsHelp.key_of("interact"), spots[best].prompt])
		else:
			_hud.hide_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _near < 0 or is_open() or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	open_spot(String(spots[_near].id))


## Opens a spot's game or desk (tools call it by id for their stills). Spots whose `reach` is 0 are opened only this
## way (a desk's "practice" opens its game).
func open_spot(id: String) -> CanvasLayer:
	for s in spots:
		if String(s.id) == id:
			var p: CanvasLayer = (s.open as Callable).call()
			if p == null:
				return null  # WP 27.1: the spot asked first (a choice); it shows its overlay later (show_panel)
			get_tree().root.add_child(p)
			hold_player(p)
			return p
	return null


## Shows an overlay made elsewhere (a paid run made at a desk) and holds the player until it closes.
func show_panel(p: CanvasLayer) -> void:
	get_tree().root.add_child(p)
	hold_player(p)


## The player waits while an overlay (already in the tree) is open: until its closed(score).
func hold_player(p: CanvasLayer) -> void:
	_panel = p
	if _hud:
		_hud.hide_prompt()
	_near = -1
	if _player:
		_player.process_mode = Node.PROCESS_MODE_DISABLED
		p.closed.connect(func(_s): if _player and not (is_open() and _panel != p): _player.process_mode = Node.PROCESS_MODE_INHERIT)
