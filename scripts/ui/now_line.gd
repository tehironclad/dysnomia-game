class_name NowLine
extends RefCounted
## WP 22.1 (2026-12-10, the owner: "to many menus makes it hard to see where a clear goal or instruction is"):
## the ONE thing to do now, picked from what the tracker already holds. The HUD shows this line alone until
## the player unfolds the tracker (F7 or a click); everything else stays one step away, never deleted.
##
## Order, most pressing first:
##   1. a meeting that is on now or soon (it has a time; missing it is the only loss here),
##   2. your party's errand (two other players are waiting on you),
##   2b. land WORLD lets you take here (WP 28.5, WorldStake.goal_for): a Code runs a Su too, so it also raises the town,
##   3. the town's next rising, when a Su raises it (the game's motive, Phase 21),
##   3b. your motto here, when another stands and what yours needs is read (WP 23.1),
##   4. the top act you can do here (Su, the Room, a Beat…),
##   5. the town's rising when it needs fuel first,
##   5b. a keeping lamp you lit that is fading (WP 23.2: nothing is lost, so it waits behind everything that is),
##   6. today's challenge.
## Nothing to show = {} (the tracker then says it is reading). Pure: no reads, no nodes.

const KINDS := ["meeting", "errand", "land", "rise", "motto", "act", "fuel", "lamp", "daily"]


## `c`: {meeting: String, errand: String, rise: Dictionary (PlayLoop's "tier" goal, {} unread), acts: Array
## (PlayLoop's acts, ranked), motto: String (Motto's "what yours needs" line, "" none), land: {text, sub} (WorldStake.goal_for,
## {} none), lamp: String (KeepingLamps.goal_for),
## daily: String}. Returns {kind, text, sub} or {}.
static func pick(c: Dictionary) -> Dictionary:
	var meet := String(c.get("meeting", "")).strip_edges()
	if meet != "":
		return {"kind": "meeting", "text": meet, "sub": ""}
	var errand := String(c.get("errand", "")).strip_edges()
	if errand != "":
		return {"kind": "errand", "text": errand, "sub": ""}
	var land: Dictionary = c.get("land", {})
	if String(land.get("text", "")) != "":
		return {"kind": "land", "text": String(land["text"]), "sub": String(land.get("sub", ""))}
	var rise: Dictionary = c.get("rise", {})
	var st := String(rise.get("state", ""))
	if st == "ok":
		return {"kind": "rise", "text": "▲ " + String(rise.get("text", "")), "sub": "click: stoke it (N Su in one signature)"}
	var motto := String(c.get("motto", "")).strip_edges()
	if motto != "":
		return {"kind": "motto", "text": motto, "sub": "click: the town's motto (/motto)"}
	for a in c.get("acts", []):
		if bool(a.get("doable", false)) and String(a.get("kind", "")) != "well":
			return {"kind": "act", "text": String(a.get("title", "")), "sub": String(a.get("detail", ""))}
	if st == "no_fuel":
		return {"kind": "fuel", "text": "▲ " + String(rise.get("text", "")), "sub": "click: fuel it (what Fornax buys in Su)"}
	var lamp := String(c.get("lamp", "")).strip_edges()
	if lamp != "":
		return {"kind": "lamp", "text": lamp, "sub": "click: your keeping lamps (/lamps)"}
	var daily := String(c.get("daily", "")).strip_edges()
	if daily != "":
		return {"kind": "daily", "text": daily, "sub": ""}
	return {}
