class_name NetGrowl
extends RefCounted
## Growls aloud over the game server (WP 26.7, LEARNINGS §161, SERVER.md §8l). A signed-in player's bear growls one of
## the Growl Teacher's lessons with its own sliders; the server checks the numbers (snapped to the sliders' ranges),
## scores them against the lesson (GrowlLessons.accuracy: the same pure rule on every machine) and relays them to the
## room the player stands in; every machine there renders the growl itself (GrowlVoice) at that player's bear, in 3-D, so
## the near hear it loud and the far faintly. Only numbers go over the server: no sound is streamed.
## A duet: two different signed-in players growl the SAME lesson within DUET_S of each other and DUET_M of each other,
## both at a pass (≥ GrowlLessons.PASS): two growls against one target. The server marks it on the second growl and puts
## it in the activity feed. Nothing touches the chain. Its own message numbers. Pure: the server, the client, the tests.
##
##   C_GROWL (client → server) [84]  json {lesson, p: {pitch, lfo, depth, cutoff, shape, zener, shear}}
##   S_GROWL (server → room)   [125] json {id, w, n, lesson, p, acc, t, duet: {} | {w, n, acc}}

const C_GROWL := 84
const S_GROWL := 125
const FEATURES := ["growl"]
const SIZES := {C_GROWL: 400}
const KEYS := ["pitch", "lfo", "depth", "cutoff", "shape", "zener", "shear"]
const SENDER_RATE := 1.0 / 3.0    ## one growl every 3 s a connection…
const SENDER_BURST := 2.0         ## …two at once (a duet's partner answers fast)
const DUET_S := 5.0
const DUET_M := 12.0
const HEAR_M := 45.0              ## a growl fades out by this distance (AudioStreamPlayer3D)


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() >= 2 and msg.size() <= int(SIZES[int(msg[0])])


## The sliders that go over the server, as the Growl Teacher keeps them (each snapped to its range and step), or {}.
static func clean_params(p) -> Dictionary:
	if not (p is Dictionary):
		return {}
	var out := {}
	for k in KEYS:
		var v = p.get(k)
		if not (v is int or v is float) or is_nan(float(v)) or is_inf(float(v)):
			return {}
		out[k] = int(clampi(int(v), 0, 2)) if k == "shape" else GrowlLessons.snap(k, float(v))
	return out


static func growl_msg(lesson: String, p: Dictionary) -> PackedByteArray:
	return NetProto.json_msg(C_GROWL, {"lesson": lesson, "p": clean_params(p)})


## The server's check of C_GROWL: {lesson, i, p} or {}.
static func parse(msg: PackedByteArray) -> Dictionary:
	if not size_ok(msg) or int(msg[0]) != C_GROWL:
		return {}
	var b := NetProto.json_body(msg)
	var lesson := NetProto.str_of(b.get("lesson", "")).to_lower()
	var i := GrowlLessons.index_of(lesson)
	var p := clean_params(b.get("p"))
	if i < 0 or p.is_empty():
		return {}
	return {"lesson": lesson, "i": i, "p": p}


## Pure: is `now` a duet with `prev` (the room's last growl)? Each {w, lesson, acc, t (s), pos: Vector2 (x, z)}.
static func duet(prev: Dictionary, now: Dictionary) -> bool:
	if prev.is_empty() or now.is_empty():
		return false
	if String(prev.get("w", "")) == "" or String(prev["w"]) == String(now.get("w", "")):
		return false
	if String(prev.get("lesson", "")) != String(now.get("lesson", "")):
		return false
	if absf(float(now.get("t", 0.0)) - float(prev.get("t", 0.0))) > DUET_S:
		return false
	if (prev.get("pos", Vector2.INF) as Vector2).distance_to(now.get("pos", Vector2.INF)) > DUET_M:
		return false
	return int(prev.get("acc", 0)) >= GrowlLessons.PASS and int(now.get("acc", 0)) >= GrowlLessons.PASS


static func event_msg(id: int, w: String, n: String, lesson: String, p: Dictionary, acc: int, partner: Dictionary) -> PackedByteArray:
	return NetProto.json_msg(S_GROWL, {"id": id, "w": w, "n": n, "lesson": lesson, "p": p, "acc": acc,
		"t": int(Time.get_unix_time_from_system()), "duet": partner})


## Client side: a relayed growl, cleaned (the server is somebody's laptop): a real wallet, a lesson, the numbers in
## range, the match recomputed here (never the server's word). {} when it is not one.
static func clean(d) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var w := NetProto.clean_wallet(String(d.get("w", "")))
	var lesson := String(d.get("lesson", "")).to_lower()
	var i := GrowlLessons.index_of(lesson)
	var p := clean_params(d.get("p"))
	if w == "" or i < 0 or p.is_empty():
		return {}
	var out := {"id": NetProto.int_of(d.get("id", -1)), "w": w, "lesson": lesson, "p": p, "acc": GrowlLessons.accuracy(p, i), "duet": {}}
	var du = d.get("duet")
	if du is Dictionary and not du.is_empty():
		var w2 := NetProto.clean_wallet(String(du.get("w", "")))
		if w2 != "" and w2 != w:
			out["duet"] = {"w": w2, "acc": clampi(NetProto.int_of(du.get("acc", 0)), 0, 100)}
	return out


## "the Auncient Purr" (the lesson's title).
static func title(lesson: String) -> String:
	var i := GrowlLessons.index_of(lesson)
	return String(GrowlLessons.LESSONS[i]["title"]) if i >= 0 else lesson
