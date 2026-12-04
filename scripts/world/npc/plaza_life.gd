class_name PlazaLife
extends Node3D
## Visitors with intent (IDEAS 2026-11-29 §2 #9): a few ambient visitors on the
## Core's plaza who walk to where the real activity is. Every REWEIGH_S the
## places are weighed from what the game already knows: the server's "place"
## events for this QING (who walked into the arcade, the pub, the hall), the
## room's recent lines (the door), and where players online stand now (people
## attract people). Each visitor then picks its next place by that weight, walks
## there and lingers. They are scenery, never a chain fact; the Inspector says so.

const REWEIGH_S := 20.0
const LINGER := Vector2(6.0, 16.0)
const BASE_W := 1.0
const EVENT_W := 3.0
const LINES_W := 3.0
const PLAYER_W := 4.0
const NEAR_M := 30.0
const RECENT_LINE_BLOCKS := 360   ## ~an hour

var qing := ""
var places: Array = []     ## [{name, key, at: Vector3 (parent-local, on the ground)}]
var weights := {}          ## key → float
var _npcs: Array = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _feed_lines: Callable   ## () -> Array of room lines
var _remotes: Callable      ## () -> Array of Node3D (players online here)
var _head: Callable         ## () -> int


## `places`: [{name, key, at}] where key ∈ hall|arcade|pub|fair|pad|swap|steward; `n` visitors.
func setup(p_qing: String, p_places: Array, n: int, feed_lines: Callable, remotes: Callable, head: Callable) -> void:
	qing = p_qing.to_lower()
	places = p_places
	_feed_lines = feed_lines
	_remotes = remotes
	_head = head
	_rng.seed = int(BigInt.mod_int(BigInt.from_hex(qing), 100003)) if qing.begins_with("0x") else 7
	for p in places:
		weights[String(p["key"])] = BASE_W
	if DisplayServer.get_name() == "headless" or places.is_empty():
		return
	for i in n:
		var npc := AmbientNPC.new()
		npc.name = "Visitor%d" % i
		var start: Dictionary = places[_rng.randi() % places.size()]
		npc.position = (start["at"] as Vector3) + Vector3(_rng.randf_range(-3.0, 3.0), 0.0, _rng.randf_range(-3.0, 3.0))
		add_child(npc)
		npc.setup(_rng.randi(), [], Vector3.FORWARD)
		_npcs.append({"npc": npc, "until": _rng.randf_range(2.0, 10.0), "key": String(start["key"])})
	_reweigh()
	Inspector.register(self, "Plaza visitors",
		"Scenery, not chain facts: %d ambient visitors. Where they walk follows real activity, reweighed every %d s: the game server's 'walked into' events for this QING (+%d each), the room's lines in the last ~hour (+%d at the door), and players online standing near a place (+%d each). No activity: an even wander." % [n, int(REWEIGH_S), int(EVENT_W), int(LINES_W), int(PLAYER_W)])


## Pure: the weight of each place from the facts. `events`: [{place, room}] server events;
## `recent_lines`: how many room lines in the last hour; `near_counts`: key → players standing near.
static func weigh(place_keys: Array, events: Array, recent_lines: int, near_counts: Dictionary) -> Dictionary:
	var w := {}
	for k in place_keys:
		w[k] = BASE_W
	for ev in events:
		var k := String(ev.get("place", ""))
		if k == "hall":
			k = "hall"
		if w.has(k):
			w[k] += EVENT_W
	if w.has("hall") and recent_lines > 0:
		w["hall"] += LINES_W * minf(float(recent_lines), 3.0)
	for k in near_counts:
		if w.has(k):
			w[k] += PLAYER_W * float(near_counts[k])
	return w


## Pure: a weighted pick (r in [0,1)), never the place the visitor is at when another exists.
static func pick(w: Dictionary, here: String, r: float) -> String:
	var keys: Array = []
	var total := 0.0
	for k in w:
		if k == here and w.size() > 1:
			continue
		keys.append(k)
		total += float(w[k])
	if keys.is_empty():
		return here
	var x := r * total
	for k in keys:
		x -= float(w[k])
		if x <= 0.0:
			return k
	return keys[-1]


func _reweigh() -> void:
	var events: Array = []
	var net := get_node_or_null("/root/Net")
	if net and net.get("activity") != null:
		for it in net.activity.items:
			var ev: Dictionary = it.get("ev", {})
			if String(ev.get("k", "")) == "place" and String(ev.get("room", "")).begins_with(qing):
				events.append(ev)
	var recent := 0
	if _feed_lines.is_valid() and _head.is_valid():
		var head := int(_head.call())
		for l in _feed_lines.call():
			if head > 0 and int(l.get("block", 0)) >= head - RECENT_LINE_BLOCKS:
				recent += 1
	var near := {}
	if _remotes.is_valid():
		for r in _remotes.call():
			if not (r is Node3D) or not r.visible:
				continue
			for p in places:
				if (r as Node3D).global_position.distance_to(to_global(p["at"])) < NEAR_M:
					near[p["key"]] = int(near.get(p["key"], 0)) + 1
	weights = weigh(places.map(func(p): return String(p["key"])), events, recent, near)


func _place(key: String) -> Dictionary:
	for p in places:
		if String(p["key"]) == key:
			return p
	return {}


func _process(delta: float) -> void:
	_t += delta
	if _t >= REWEIGH_S:
		_t = 0.0
		_reweigh()
	for v in _npcs:
		v["until"] -= delta
		if v["until"] > 0.0:
			continue
		var npc: AmbientNPC = v["npc"]
		if npc.has_method("is_down") and npc.is_down():
			v["until"] = 3.0
			continue
		var key := pick(weights, String(v["key"]), _rng.randf())
		var p := _place(key)
		if p.is_empty():
			v["until"] = 5.0
			continue
		var at: Vector3 = p["at"]
		at += Vector3(_rng.randf_range(-3.5, 3.5), 0.0, _rng.randf_range(-3.5, 3.5))
		var linger := _rng.randf_range(LINGER.x, LINGER.y)
		npc.go_to(at, linger)
		v["key"] = key
		v["until"] = npc.position.distance_to(at) / maxf(npc.walk_speed, 0.5) + linger
