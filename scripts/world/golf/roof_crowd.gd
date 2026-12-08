class_name RoofCrowd
extends Node3D
## Onlookers on the arcade's roof (WP 16.4, LEARNINGS §97): drawn only while the game server's place events say
## other players went up there ("roof", NetEvents; a client announces it as it rides the roof lift up). Scenery,
## never a chain fact: nobody here is a wallet, nothing is read or written, and with no server (or one that
## doesn't list the "place_roof" feature) the roof stays empty. They come up by the lift, stand along the roof's
## front, watch the lanes and cheer a hole-out (GolfSite.crowd); they go back down when the players have gone.
## Local frame = ArcadeRoof's, at the roof's height (y 0 = the roof).

const WINDOW_S := 300.0      ## a player counts as up there this long after the server said they went up
const MAX := 8
const TICK_S := 4.0
const SPOTS := [Vector3(-4.0, 0, -0.8), Vector3(-2.6, 0, -0.9), Vector3(-1.2, 0, -1.0), Vector3(0.4, 0, -0.9),
	Vector3(1.8, 0, -1.0), Vector3(3.0, 0, -1.2), Vector3(-3.4, 0, -2.0), Vector3(2.4, 0, -2.2)]

var crowd: FairCrowd
var up := {}                 ## wallet → when (seconds, this machine's clock) the server said they went up
var preview := -1            ## tools: --roof-crowd=N stands N onlookers (PREVIEW: nobody went up)
var _qing := ""
var _acc := 0.0
var _shown := 0


func setup(qing: String, entry: Vector3, focus: Vector3) -> void:
	_qing = qing.to_lower()
	crowd = FairCrowd.new()
	crowd.name = "Onlookers"
	crowd.spots = SPOTS
	crowd.entry = entry
	crowd.focus = focus
	add_child(crowd)
	var n := _net()
	if n and n.get("client") and n.client.has_signal("event"):
		n.client.event.connect(_on_event)
	set_process(true)


## Pure: `up` after one server event. A "place" event at the roof of this QING from someone else puts them up there;
## the same wallet anywhere else (another place, another room, an arrival elsewhere) or going offline takes them down.
static func after_event(p_up: Dictionary, ev: Dictionary, qing: String, me: String, now: float) -> Dictionary:
	var out := p_up.duplicate()
	var w := String(ev.get("w", "")).to_lower()
	if w == "" or w == me.to_lower():
		return out
	var k := String(ev.get("k", ""))
	var room := String(ev.get("room", "")).get_slice("/", 0).to_lower()
	if k == "place" and String(ev.get("place", "")) == "roof" and room == qing.to_lower() and qing != "":
		out[w] = now
	elif k == "offline" or (k in ["place", "arrive"] and out.has(w)):
		out.erase(w)
	return out


## Pure: how many players are up there now (each for WINDOW_S after they went up).
static func players_up(p_up: Dictionary, now: float) -> int:
	var c := 0
	for w in p_up:
		var t := float(p_up[w])
		if now >= t and now - t < WINDOW_S:
			c += 1
	return c


## Pure: onlookers for `players` up there: none for none, three for one, two more for each more, at most MAX.
static func onlookers(players: int) -> int:
	return 0 if players <= 0 else mini(MAX, 3 + 2 * (players - 1))


func _on_event(ev: Dictionary) -> void:
	up = after_event(up, ev, _qing, _me(), _now())
	_acc = TICK_S  # look again now


func _process(delta: float) -> void:
	_acc += delta
	if _acc < TICK_S:
		return
	_acc = 0.0
	var want := preview if preview >= 0 else onlookers(players_up(up, _now()))
	if want > 0:
		want = Shares.crowd(want, 1)  # the graphics level's share (Config.crowd), at least one
	if want == _shown:
		return
	if want > _shown:
		crowd.gather(want, int(_qing.right(6).hex_to_int()) + 7)
		if preview >= 0:
			crowd.settle()
	else:
		crowd.thin_to(want)
	_shown = crowd.count()
	for w in up.keys():  # forget the long gone
		if _now() - float(up[w]) > WINDOW_S * 2.0:
			up.erase(w)


## Tools: stand `n` onlookers now (PREVIEW).
func show_preview(n: int) -> void:
	preview = maxi(0, n)
	_acc = TICK_S
	_process(0.0)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree and tree.root else null


func _me() -> String:
	var n := _net()
	return String(n.client.wallet) if n and n.get("client") and n.client.get("wallet") != null else ""
