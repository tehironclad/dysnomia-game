class_name ConsoleGo
extends RefCounted
## The console's Go (WP 17.5, LEARNINGS §106): GameLibrary.route decides, this does it. Out in a territory or inside
## the row's own place, the scene walks you (`library_go`); from another place, out of its door first; from the front
## door or the Field, a warp first (to the QING you were last in, else your biggest bar, else the front door's pick).
## The rest of the way is GameLibrary.pending, taken by the next scene once it has arrived. Nothing here pays.


## Opens the console over the current scene. `target`: where a warp goes when you are in no territory ("" = guess).
static func open(tree: SceneTree, target: String = "") -> ConsolePanel:
	return ConsolePanel.open(tree.root, context(tree, target))


## {here, facts, go} for ConsolePanel.
static func context(tree: SceneTree, target: String = "") -> Dictionary:
	var cs := tree.current_scene
	var here := {}
	var facts := {}
	if cs != null and cs.has_method("library_here"):
		var h: Dictionary = cs.library_here()
		here = h.get("here", {})
		facts = h.get("facts", {})
	if here.is_empty():
		var t := target if target != "" else guess_target(tree)
		here = {"territory": false, "door": "", "qing": "", "target": t}
		if t != "":
			var reg := tree.root.get_node_or_null("Registry")
			var nm := String(reg.get_territory(t).get("name", "")) if reg else ""
			facts = GameLibrary.facts_for(t, tier_of(t), nm)
	var cands := candidates(tree)
	var hq := String(here.get("qing", "")) if String(here.get("qing", "")) != "" else String(here.get("target", ""))
	return {"here": here, "facts": facts, "go": func(e: Dictionary) -> String: return go(tree, e, here),
		"elsewhere": func(e: Dictionary) -> Dictionary: return GameLibrary.elsewhere(e, hq, cands),
		"go_to": func(e: Dictionary, qing: String) -> String: return go_to(tree, e, qing)}


## Where a row that isn't in this QING stands instead (WP 18.1), in order: your own QINGs (biggest bar first), then
## every measured QING, most developed first. Facts only: nothing is built or read here.
static func candidates(tree: SceneTree) -> Array:
	var reg := tree.root.get_node_or_null("Registry")
	if reg == null:
		return []
	var out: Array = []
	var seen := {}
	var s := tree.root.get_node_or_null("Session")
	if s:
		var mine: Array = []
		for a in s.bars:
			mine.append([String(a).to_lower(), s.bars[a][0]])
		mine.sort_custom(func(x, y): return BigInt.cmp(x[1], y[1]) > 0)
		for m in mine:
			var q := String(m[0])
			if reg.has_territory(q) and not seen.has(q):
				seen[q] = true
				var f := GameLibrary.facts_for(q, tier_of(q), String(reg.get_territory(q).get("name", "")))
				f["yours"] = true
				out.append(f)
	var rest: Array = []
	for a in DevelopmentSnapshot.addresses():
		var q := String(a).to_lower()
		if seen.has(q) or not reg.has_territory(q):
			continue
		var t := tier_of(q)
		if t >= 0:
			rest.append([t, q])
	rest.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and String(x[1]) < String(y[1])))
	for r in rest:
		out.append(GameLibrary.facts_for(r[1], r[0], String(reg.get_territory(r[1]).get("name", ""))))
	return out


## Go to a row in another QING: a warp there, then the territory walks you on (GameLibrary.pending). "" or why not.
static func go_to(tree: SceneTree, e: Dictionary, qing: String) -> String:
	var q := qing.to_lower()
	var reg := tree.root.get_node_or_null("Registry")
	if reg == null or not reg.has_territory(q):
		return "That QING is not in this game's territory list."
	var cs := tree.current_scene
	if cs != null and cs.has_method("library_can_leave"):
		var why := String(cs.library_can_leave())
		if why != "":
			return why
	GameLibrary.hold(q, String(e["id"]), Time.get_ticks_msec())
	Warp.to(tree, q)  # the beginning levels may show instead (Levels.gate): the Go then lapses
	return ""


## Does a row's Go from `here`: "" once on the way, else why not.
static func go(tree: SceneTree, e: Dictionary, here: Dictionary) -> String:
	var r := GameLibrary.route(e, here)
	var cs := tree.current_scene
	match String(r["step"]):
		"walk", "door", "inside":
			if cs == null or not cs.has_method("library_go"):
				return "Not from here."
			return String(cs.library_go(e))
		"out":
			if cs == null or not cs.has_method("library_leave"):
				return "Not from here."
			GameLibrary.hold(String(r["qing"]), String(e["id"]), Time.get_ticks_msec())
			cs.library_leave()
			return ""
		"warp":
			var q := String(r["qing"])
			var reg := tree.root.get_node_or_null("Registry")
			if reg == null or not reg.has_territory(q):
				return "That QING is not in this game's territory list."
			GameLibrary.hold(q, String(e["id"]), Time.get_ticks_msec())
			Warp.to(tree, q)  # the beginning levels may show instead (Levels.gate): the Go then lapses
			return ""
	return String(r.get("why", ""))


## Where a warp goes from outside a territory: the QING you were last in, else your biggest bar ("" = none).
static func guess_target(tree: SceneTree) -> String:
	var reg := tree.root.get_node_or_null("Registry")
	var gm := tree.root.get_node_or_null("GameManager")
	var last := String(gm.territory_address).to_lower() if gm else ""
	if last != "" and reg and reg.has_territory(last):
		return last
	var best := ""
	var best_v := PackedInt64Array()
	var s := tree.root.get_node_or_null("Session")
	if s:
		for a in s.bars:
			var hv: PackedInt64Array = s.bars[a][0]
			if best == "" or BigInt.cmp(hv, best_v) > 0:
				best = String(a).to_lower()
				best_v = hv
	return best


## A QING's Development tier from the measured snapshot (DevelopmentSnapshot), -1 when unmeasured.
static func tier_of(qing: String) -> int:
	var rec := DevelopmentSnapshot.lookup(qing)
	if rec.is_empty():
		return -1
	return int(DevelopmentSnapshot.apply(rec).get("tier", -1))
