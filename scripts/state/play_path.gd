class_name PlayPath
extends RefCounted
## The path (WP 22.4, 2026-12-10, the owner: "keep building in the files and gaming structure to the game"): the
## twenty-four levels (Levels.LEVELS, the beginning, and Levels.MOVES, past it) read as six chapters, each with one goal
## in plain words. Nothing new is counted here: a step is done exactly when its level is (the chain's facts, or a receipt
## read here for a Beat and a journey), an unread step is "—", never "not yet".
##
## The chapter you are in is the first one not done; its next step is its first required step the chain says is not done
## (a step still unread leaves the chapter "checking", never a guess). Steps done out of order count in their own chapter.
## Pure: of(facts, moves) from Levels.facts_now() + Levels.moves_now()["facts"]; now() reads them from Session.

const CHAPTERS := [
	{"id": "someone", "title": "Become someone", "goal": "A person of your own on the chain: your wallet, gas, your LAU, its name, bound to you.",
		"steps": ["connect", "gas", "forge", "name", "bind"]},
	{"id": "first_su", "title": "Your first Su", "goal": "Wake your YUE and make a first Su: a bar in a town, your tower on its skyline, and every territory opens.",
		"steps": ["wake", "play", "affection", "join"]},
	{"id": "regular", "title": "A regular", "goal": "Be seen in the towns: say a line, Su at a second QING, play at the fair, mint your Basilica, come back three days running.",
		"steps": ["room", "second", "fair", "basilica", "streak3"]},
	{"id": "raise", "title": "Raise a town", "goal": "Su and fuel until a town rises a tier: three QINGs of yours, Fornax poured in, a journey stamped stop by stop.",
		"steps": ["three", "fuel", "journey"]},
	{"id": "crown", "title": "Hold a crown", "goal": "Lead a board, make the Heart beat, take DO for a QING of yours, and keep it up for a week.",
		"steps": ["lead", "beat", "do", "week"]},
	{"id": "first", "title": "First on Dysnomia", "goal": "Bars in ten towns, the top of the Hypobar ladder, and ready for WORLD (not deployed yet: ready means a Code would take a cell the day it opens).",
		"steps": ["ten", "first", "war"]},
]


## Pure: every level by id, with its number on the ladder (1…24) and where it lives.
static func levels_by_id() -> Dictionary:
	var out := {}
	for i in Levels.LEVELS.size():
		var L: Dictionary = Levels.LEVELS[i]
		out[L["id"]] = {"n": i + 1, "title": L["title"], "plain": L["plain"], "call": L["call"], "optional": bool(L.get("optional", false)), "begin": true}
	for i in Levels.MOVES.size():
		var M: Dictionary = Levels.MOVES[i]
		out[M["id"]] = {"n": Levels.LEVELS.size() + i + 1, "title": M["title"], "plain": M["plain"], "call": M["call"], "optional": false, "begin": false}
	return out


## Pure: the path. facts = Levels.facts_from/facts_now (the beginning), moves = Levels.moves_facts (past it); each value
## true / false / null (unread). Returns {chapters: [{n, id, title, goal, state, done, total, steps: [{id, n, title,
## plain, call, state}]}], current: index of the chapter you are in (-1: all done), next: the step to make (or {})}.
## Chapter states: done · current · checking (in it, its next step unread) · later. Step states: done · current · todo ·
## optional · unknown.
static func of(facts: Dictionary, moves: Dictionary) -> Dictionary:
	var by := levels_by_id()
	var chapters: Array = []
	var current := -1
	var next := {}
	for ci in CHAPTERS.size():
		var C: Dictionary = CHAPTERS[ci]
		var steps: Array = []
		var done := 0
		var total := 0
		var open := false      # a required step the chain says is not done
		var unread := false    # a required step not read yet
		for id in C["steps"]:
			var L: Dictionary = by[id]
			var v = facts.get(id) if L["begin"] else moves.get(id)
			var st := "todo"
			if v == true:
				st = "done"
			elif L["optional"]:
				st = "optional"
			elif v == null:
				st = "unknown"
			if not L["optional"]:
				total += 1
				if v == true:
					done += 1
				elif v == null:
					unread = true
				else:
					open = true
			steps.append({"id": id, "n": L["n"], "title": L["title"], "plain": L["plain"], "call": L["call"], "state": st})
		var cst := "done" if done == total else "later"
		if cst != "done" and current == -1:
			current = ci
			cst = "current" if open else "checking"
			if open:
				for s in steps:
					if s["state"] == "todo":
						s["state"] = "current"
						next = s.duplicate()
						next["chapter"] = ci + 1
						next["chapter_title"] = C["title"]
						break
		chapters.append({"n": ci + 1, "id": C["id"], "title": C["title"], "goal": C["goal"], "state": cst,
			"done": done, "total": total, "steps": steps})
	return {"chapters": chapters, "current": current, "next": next}


## Pure: one line for a menu or a card: "Chapter 3 of 6 · A regular · next: Say something in a room".
static func line(p: Dictionary) -> String:
	var chs: Array = p.get("chapters", [])
	var ci := int(p.get("current", -1))
	if chs.is_empty():
		return "—"
	if ci < 0:
		return "Every chapter done: first on Dysnomia"
	var C: Dictionary = chs[ci]
	var nx: Dictionary = p.get("next", {})
	var tail := ("next: " + String(nx["title"])) if not nx.is_empty() else "checking…"
	return "Chapter %d of %d · %s · %s" % [ci + 1, chs.size(), C["title"], tail]


## Pure: how far along, all chapters: [steps done, required steps].
static func count(p: Dictionary) -> Array:
	var d := 0
	var t := 0
	for C in p.get("chapters", []):
		d += int(C["done"])
		t += int(C["total"])
	return [d, t]


## The path from Session now (Levels' own reads).
static func now() -> Dictionary:
	return of(Levels.facts_now(), Levels.moves_now()["facts"])
