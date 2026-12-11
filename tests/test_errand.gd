extends TestCase
## Three of you, one errand (WP 20.11): roles from the party, the key · the lock · the route, the server checking role and
## order, her "undo isolated", and her "pick stuff up in one room and put it down in another" (CelDrop).

const Q := "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"
const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
const C := "0xcccccccccccccccccccccccccccccccccccccccc"
const D := "0xdddddddddddddddddddddddddddddddddddddddd"
const TMP := "user://test_errands.cfg"
const TMP_LEFT := "user://test_cel_drops.cfg"


func _who(r: Dictionary, role: String) -> String:
	for w in r:
		if String(r[w]) == role:
			return String(w)
	return ""


func test_three_roles_the_same_for_every_member() -> void:
	var r := Errand.roles(Q, "p1", [C, A, B])
	eq(r.size(), 3)
	eq(r.values().duplicate().map(func(x): return String(x)).filter(func(x): return x in Errand.ROLES).size(), 3)
	var seen := {}
	for w in r:
		seen[String(r[w])] = true
	eq(seen.size(), 3, "each role once")
	eq(Errand.roles(Q, "p1", [B, C, A]), r, "the order the server lists them in changes nothing")
	eq(Errand.roles(Q, "p1", [{"w": A}, {"w": B}, {"w": C}]), r, "member rows or wallets")
	eq(Errand.roles(Q, "p1", [A, B]), {}, "two of you: no errand")
	eq(Errand.roles(Q, "p1", [A, B, C, D]), {}, "never four")
	eq(Errand.roles("", "p1", [A, B, C]), {})
	var other := 0
	for i in 12:
		if Errand.roles(Q, "p%d" % (i + 2), [A, B, C]) != r:
			other += 1
	check(other >= 6, "another party, another deal (%d of 12 differ)" % other)


func test_the_plan_stands_on_what_every_town_has() -> void:
	for i in 24:
		var p := Errand.plan(Q, "p%d" % i, [A, B, C])
		var k := int(p["key_cel"])
		check(k >= 1 and k <= TownFinds.PLAIN, "the key is a cel behind a plain verb")
		var lk: Dictionary = p["lock"]
		check([lk["place"], lk["id"], lk["verb"]] in Errand.LOCKS)
		check(String(lk["place"]) != "void", "never the Void: its room is VOID's, walking in would end the party")
		check(HerVerbs.has(PlaceObjects.mask(String(lk["place"]), String(lk["id"])), String(lk["verb"])), "the lock takes its verb")
		check(String(PlaceObjects.action(String(lk["place"]), String(lk["id"]), String(lk["verb"]))["kind"]) in ["act", "door"],
			"a lock is a thing that acts, never a fact")
		var route: Array = p["route"]
		eq(route.size(), 4)
		var u := {}
		for id in route:
			u[id] = true
			check(String(id) in Errand.ROUTE_POOL and not TownObjects.entry(String(id)).is_empty())
		eq(u.size(), 4, "four different stops")
	eq(Errand.plan(Q, "p1", [A, B, C]), Errand.plan(Q, "p1", [C, B, A]), "the same plan from the same party")
	eq(Errand.of_party({"id": "p1", "qing": Q, "members": [{"w": A}, {"w": B}, {"w": C}]}, Q), Errand.plan(Q, "p1", [A, B, C]))
	eq(Errand.of_party({"id": "p1", "qing": Q, "members": [{"w": A}, {"w": B}, {"w": C}]}, D), {}, "another town: none here")
	eq(Errand.of_party({}, Q), {})


func test_who_may_take_which_step() -> void:
	var r := Errand.roles(Q, "p1", [A, B, C])
	var key := _who(r, "key")
	var lock := _who(r, "lock")
	var route := _who(r, "route")
	eq(Errand.may(r, key, "key", {}), "")
	eq(Errand.may(r, lock, "key", {}), "that step is the key's", "your own steps only")
	eq(Errand.may(r, lock, "lock", {}), "locked: the key isn't in yet")
	eq(Errand.may(r, lock, "lock", {key: ["key"]}), "")
	eq(Errand.may(r, key, "key", {key: ["key"]}), "already done")
	eq(Errand.may(r, route, "r2", {}), "the route goes in order")
	eq(Errand.may(r, route, "r1", {}), "")
	eq(Errand.may(r, route, "r2", {route: ["r1"]}), "")
	eq(Errand.may(r, D, "key", {}), "not in this party")
	eq(Errand.may(r, key, "r9", {}), "no such step")
	eq(Errand.may({}, key, "key", {}), "no errand: it takes a party of three in one town")
	var g := Errand.progress({key: ["key"], lock: ["lock"], route: ["r1", "r2", "r3"]})
	eq([g["key"], g["lock"], g["route"], g["done"]], [key, lock, 3, false])
	eq(Errand.progress({key: ["key"], lock: ["lock"], route: ["r1", "r2", "r3", "r4"]})["done"], true)
	eq(Errand.progress({key: ["key"], lock: ["lock"], route: ["r2"]})["route"], 0, "a stop out of order counts for nothing")
	eq(Errand.undo(["r1", "r2"]), ["r1"])
	eq(Errand.undo([]), [])
	eq(Errand.body_of({"op": "lock"}), {"op": "lock"})
	eq(Errand.body_of({"undo": true, "op": "key"}), {"undo": true})
	eq(Errand.body_of({"op": "steal"}), {})
	eq(Errand.body_of("key"), {})


func _party3() -> NetParty:
	var bk := NetParty.new()
	bk.join(A, "a", Q, 0.0)
	bk.join(B, "b", Q, 10.0)
	bk.join(C, "c", Q + "/hall", 20.0)
	return bk


func test_the_server_keeps_each_members_steps_and_undo_is_isolated() -> void:
	var bk := _party3()
	var pid: String = bk.of[A]
	var r := Errand.roles(Q, pid, [A, B, C])
	var key := _who(r, "key")
	var lock := _who(r, "lock")
	var route := _who(r, "route")
	eq(bk.errand(lock, {"op": "lock"}, 30.0), [], "locked until the key is in")
	eq(bk.errand(lock, {"op": "key"}, 30.0), [], "the key's step is the key's")
	eq(bk.errand(key, {"op": "key"}, 31.0), [pid])
	eq(bk.errand(key, {"op": "key"}, 31.0), [], "once")
	eq(bk.errand(lock, {"op": "lock"}, 32.0), [pid])
	eq(bk.errand(route, {"op": "r2"}, 33.0), [], "in order")
	eq(bk.errand(route, {"op": "r1"}, 33.0), [pid])
	eq(bk.errand(D, {"op": "r2"}, 33.0), [], "no party")
	var n: Array = bk.notice(pid)
	var rows := {}
	for m in n[1]["party"]["members"]:
		rows[String(m["w"])] = m.get("ops", [])
	eq(rows[key], ["key"])
	eq(rows[lock], ["lock"])
	eq(rows[route], ["r1"])
	# her "undo isolated": the key's undo takes back the key alone; the lock stays open
	eq(bk.errand(key, {"undo": true}, 34.0), [pid])
	var ops := Errand.ops_of(NetParty.clean(bk.notice(pid)[1]))
	eq(ops[key], [])
	eq(ops[lock], ["lock"], "another's step is never touched")
	eq(ops[route], ["r1"])
	eq(bk.errand(key, {"undo": true}, 35.0), [], "nothing of yours to take back")
	eq(Errand.progress(ops)["done"], false, "the errand waits for the key again")
	# a member leaves: the roles change, so the errand starts over
	bk.leave(route, 40.0)
	eq((bk.parties[pid] as Dictionary).has("ops"), false)
	eq(bk.errand(key, {"op": "key"}, 41.0), [], "two of you: no errand")


func test_a_whole_errand_over_the_wire() -> void:
	var bk := _party3()
	var pid: String = bk.of[A]
	var r := Errand.roles(Q, pid, [A, B, C])
	for step in [["key", "key"], ["lock", "lock"], ["route", "r1"], ["route", "r2"], ["route", "r3"], ["route", "r4"]]:
		eq(bk.errand(_who(r, step[0]), {"op": step[1]}, 50.0), [pid], step[1])
	var body: Dictionary = bk.notice(pid)[1]
	body["party"]["members"][0]["ops"].append("steal")  # a stranger's word on the wire is dropped
	var pt := NetParty.clean(body)
	var ops := Errand.ops_of(pt)
	eq(Errand.progress(ops)["done"], true)
	var p := Errand.of_party(pt, Q)
	eq(Errand.status_line(p, ops, A), "◇ ERRAND DONE · the three of you")
	var names := {_who(r, "key"): "maria", _who(r, "lock"): "bea", _who(r, "route"): "cy", Q: "Illinois"}
	var note := Errand.done_note(p, ops, _who(r, "route"), names)
	check(note.begins_with("The errand is done in Illinois: maria found cel %d, bea opened " % int(p["key_cel"])), note)
	check(note.contains(", you walked the route."), note)
	var half := Errand.status_line(p, {_who(r, "key"): ["key"]}, _who(r, "lock"))
	eq(half, "◇ ERRAND · key ✓ · lock · · route 0/4 · you: the lock")
	var ls := Errand.lines(p, {}, A, names)
	eq(ls.size(), 5)
	check(String(ls[0]).contains("never a chain fact"))
	eq(Errand.lines({}, {}, A)[0], "No errand: it takes a party of three in one town (arrive together, or Join me).")
	eq(NetParty.errand_msg("r1")[0], NetParty.C_PARTY_ERRAND)
	check(NetParty.size_ok(NetParty.errand_msg("lock")) and NetParty.size_ok(NetParty.errand_msg("", true)))
	check("errand" in NetParty.FEATURES)


func test_kept_once_per_party() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var p := Errand.plan(Q, "p7", [A, B, C])
	var e := Errand.entry_of(p, A, 1765300000)
	eq(e["with"].size(), 2)
	eq(e["role"], String(p["roles"][A]))
	Errand.keep(A, e, TMP)
	Errand.keep(A, e, TMP)
	eq(Errand.kept(A, TMP).size(), 1, "once per party and town")
	eq(Errand.kept(B, TMP), [])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


func test_put_a_cel_down_and_take_it_up() -> void:
	eq(CelDrop.parse("> put cel 3 here"), {"op": "put", "n": 3})
	eq(CelDrop.parse("/drop cel 12"), {"op": "put", "n": 12})
	eq(CelDrop.parse("/put down cel 4"), {"op": "put", "n": 4})
	eq(CelDrop.parse("> take cel 3"), {"op": "take", "n": 3})
	eq(CelDrop.parse("/pick up cel 5"), {"op": "take", "n": 5})
	eq(CelDrop.parse("/take cel"), {"op": "take", "n": 0}, "the nearest")
	eq(CelDrop.parse("/put cel 13 here")["why"], "The cels are numbered 1 to 12.")
	eq(CelDrop.parse("> put 5 fornax in lau"), {}, "the pack's move, not a cel")
	eq(CelDrop.parse("/take fornax from lau"), {})
	eq(CelDrop.parse("/look"), {})
	var held := [{"qing": D, "n": 3, "name": "cel 3 · Velella"}, {"qing": Q, "n": 3, "name": "cel 3 · Chironex"}, {"qing": D, "n": 5, "name": "cel 5 · Nautilus"}]
	eq(CelDrop.pick(held, [], 3, Q)["town"], Q, "this town's cel 3 first")
	eq(CelDrop.pick(held, [], 3, C)["town"], D, "else the first held")
	check(String(CelDrop.pick(held, [], 7, Q)["why"]).begins_with("You don't hold a cel 7"))
	var left := CelDrop.put([], CelDrop.pick(held, [], 3, Q), Q, "arcade", Vector3(4.0, 0.2, -2.0), 1765300000)
	eq(left.size(), 1)
	eq([left[0]["town"], left[0]["place"], left[0]["x"], left[0]["z"]], [Q, "arcade", 4.0, -2.0])
	eq(CelDrop.pick(held, left, 3, Q)["town"], D, "a cel put down is out of your hands")
	eq(CelDrop.nearest(left, Q, "arcade", Vector2(5.0, -1.0)), left[0], "within reach")
	eq(CelDrop.nearest(left, Q, "arcade", Vector2(9.0, -2.0)), {}, "too far")
	eq(CelDrop.nearest(left, Q, "town", Vector2(4.0, -2.0)), {}, "another room")
	eq(CelDrop.nearest(left, Q, "arcade", Vector2(4.0, -2.0), 5), {}, "another number")
	eq(CelDrop.lying_in(left, Q, "arcade").size(), 1)
	eq(CelDrop.take(left, left[0]), [])
	eq(CelDrop.line_of(left[0]), "📦 left cel 3 · Chironex here")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_LEFT))
	CelDrop.save_left(A, left, TMP_LEFT)
	eq(CelDrop.load_left(A, TMP_LEFT).size(), 1)
	eq(CelDrop.load_left(B, TMP_LEFT), [])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_LEFT))
