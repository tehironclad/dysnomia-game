class_name GrowlAloud
extends RefCounted
## A bear growls where it stands (WP 26.7, LEARNINGS §161): GrowlVoice rendered into an AudioStreamPlayer3D on the bear
## (heard near, faint by NetGrowl.HEAR_M), for 1.8 s, with the lesson and its match floating over it. Your own growl plays
## at your avatar; a growl relayed by the game server plays at that player's avatar (NetPresence's RemotePlayer by id) in
## the scene you are in, and nowhere when they are not here. Every machine renders the sound from the same numbers.

const SECONDS := 1.8


## Plays a growl with `params` at `at` (a Node3D; null = not placed: a plain 2-D sound). `words` float over it.
static func play_at(tree: SceneTree, at: Node3D, params: Dictionary, words: String = "", quiet := false) -> void:
	var holder: Node = at if at != null and is_instance_valid(at) else tree.root
	if words != "" and at != null and is_instance_valid(at):
		var l := Label3D.new()
		l.text = words
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font = DeepFieldTheme.mono_font()
		l.font_size = 34
		l.pixel_size = 0.006
		l.outline_size = 8
		l.outline_modulate = Color(0, 0, 0, 0.85)
		l.modulate = GrowlPanel.ACCENT.lerp(Color.WHITE, 0.3)
		l.position = Vector3(0, 2.5, 0)
		at.add_child(l)
		tree.create_timer(SECONDS + 0.6).timeout.connect(func(): if is_instance_valid(l): l.queue_free())
	if quiet or DisplayServer.get_name() == "headless":
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = GrowlVoice.RATE
	gen.buffer_length = 0.2
	var node: Node
	if holder is Node3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = gen
		p3.unit_size = 6.0
		p3.max_distance = NetGrowl.HEAR_M
		p3.position = Vector3(0, 1.2, 0)
		p3.bus = "SFX"
		node = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = gen
		p2.bus = "SFX"
		node = p2
	holder.add_child(node)
	var vc := GrowlVoice.new()
	var pp: Dictionary = GrowlLessons.defaults()
	pp.merge(params, true)
	vc.p = pp
	vc.v = {"ag": 0.1, "pl": 0.9, "rp": 0.5}
	vc.start_growl()
	node.call("play")
	var pb := node.call("get_stream_playback") as AudioStreamGeneratorPlayback
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(node) and Time.get_ticks_msec() - t0 < int((SECONDS + 0.4) * 1000.0):
		if Time.get_ticks_msec() - t0 > int(SECONDS * 1000.0):
			vc.stop()
		if pb:
			var n := pb.get_frames_available()
			if n > 0:
				pb.push_buffer(vc.fill(n))
		await tree.process_frame
	if is_instance_valid(node):
		node.queue_free()


## The words over a bear: "Auncient Purr · 97 %".
static func words_of(lesson: String, acc: int) -> String:
	return "%s · %d %%" % [NetGrowl.title(lesson), acc]


## Your own bear (the player node of the scene you are in), or null.
static func my_bear(tree: SceneTree) -> Node3D:
	return tree.get_first_node_in_group("player") as Node3D


## Another player's bear here by their server id (NetPresence's RemotePlayer), or null (not in this scene).
static func bear_of(tree: SceneTree, id: int) -> Node3D:
	var sc := tree.current_scene
	if sc == null:
		return null
	var pres = sc.get("presence")
	if pres == null:
		pres = sc.get("_presence")
	if pres == null or not (pres is Object) or pres.get("remotes") == null:
		return null
	var r = (pres.get("remotes") as Dictionary).get(id)
	return r as Node3D if r != null and is_instance_valid(r) else null


## A growl the server relayed (Net.growl_heard): played at that bear; your own was played when you growled.
static func hear(tree: SceneTree, d: Dictionary) -> void:
	if bool(d.get("mine", false)):
		return
	var at := bear_of(tree, int(d["id"]))
	if at == null:
		return  # not in this scene: not near
	play_at(tree, at, d["p"], words_of(String(d["lesson"]), int(d["acc"])))
