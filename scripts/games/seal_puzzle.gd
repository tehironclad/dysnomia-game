class_name SealPuzzle
extends RefCounted
## The seal: pick three of nine (Phase 9 WP 9.4, LOCAL: a puzzle, it claims nothing about the chain).
##
## After the author's sketch (2026-05-28) of a relief with nine symbols round an ouroboros where
## only the right three open it. The symbols here are our own: each is a ring of k marks, k = 1..9,
## placed round the serpent in an order seeded by the place. The inscription is a riddle naming a
## set of three counts (the first primes, the squares, …); press the three symbols with those counts.
## The wrong three jam it and it resets. The seed is the place's own id, so the same place always
## has the same seal, on every machine. Pure: the panel and the tests share it.

const SLOTS := 9
const PICK := 3
const RIDDLES := [
	{"counts": [2, 3, 5], "text": "Open me with the three smallest primes."},
	{"counts": [1, 4, 9], "text": "Open me with the three that are a number times itself."},
	{"counts": [1, 3, 6], "text": "Open me with the three you can stack as a triangle."},
	{"counts": [2, 4, 8], "text": "Open me with the powers of two above one."},
	{"counts": [3, 6, 9], "text": "Open me with the three that three divides."},
	{"counts": [1, 2, 4], "text": "Open me with the Motzkin numbers below five."},
	{"counts": [5, 7, 9], "text": "Open me with the three largest odd ones."},
]


## FNV-1a over the id's bytes (64-bit, wrapping): the place's seed. Pure, the same everywhere.
static func seed_of(place_id: String) -> int:
	var h := -3750763034362895579  # 0xcbf29ce484222325 as a signed 64-bit int
	for b in place_id.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	return h


## The seal for a place: {counts: the marks on each of the 9 slots, riddle, solution: 3 slot indices}.
static func for_place(place_id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of(place_id)
	var counts: Array = []
	for k in range(1, SLOTS + 1):
		counts.append(k)
	for i in range(SLOTS - 1, 0, -1):  # Fisher–Yates with the place's dice
		var j := rng.randi_range(0, i)
		var t = counts[i]
		counts[i] = counts[j]
		counts[j] = t
	var riddle: Dictionary = RIDDLES[rng.randi_range(0, RIDDLES.size() - 1)]
	var solution: Array = []
	for c in riddle["counts"]:
		solution.append(counts.find(c))
	solution.sort()
	return {"place": place_id, "counts": counts, "riddle": riddle, "solution": solution}


## Pure: the verdict on three picks ("open" | "jam"); fewer than three is "wait".
static func judge(seal: Dictionary, picks: Array) -> String:
	if picks.size() < PICK:
		return "wait"
	var p := picks.duplicate()
	p.sort()
	return "open" if p == seal["solution"] else "jam"
