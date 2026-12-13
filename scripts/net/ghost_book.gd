class_name GhostBook
extends RefCounted
## Ghost partners (WP 27.1, LEARNINGS §164, docs/SERVER.md §8m): the games for two that two players play TOGETHER (the
## engine house: driver + stoker; the MONIAC deck: income + return; the Court's dance floor: left + right lanes) are
## deterministic: one run = its seed + both players' keys, a step each (SsangLockstep). So one player's half of a finished
## run, kept, is a partner: a later player plays the other half live, against the kept keys, from the same seed. The ghost
## does not see them (it plays what it played): a recording, said so.
##
## Where halves come from (the game server keeps them, signed-in players only):
##   · a run for two both machines agreed on: the server has both players' keys (NetSsang.keep, for spectators); it
##     replays them (`replay`) with the run's variant (each machine's "variant" move) and keeps each half if the replay
##     ends where both machines said it ended;
##   · a run with a ghost: the player's machine sends its half, the ghost's id and where its run ended; the server replays
##     the two halves and keeps the new half only if they agree (never the player's word: the server's replay).
## Kept per (game, variant, role): the BEST best scores (one a wallet) and the RECENT newest. Nothing goes on chain.
## Ours: the keeping, the ghosts, the scores' board. The games under them are as before (several of them Maria's).
##
## A half's keys go as text: a DIGITS character a step, run-length coded (`encode`): each run = its key character, then
## (for a run of 2 or more) its length in capitals, base 26 (A = 0). "0BA" = 26 steps of no key.

const GAMES := ["engine2", "moniac2", "dance2"]
const ROLES := {"engine2": ["drives", "stokes"], "moniac2": ["holds income", "holds the return"], "dance2": ["left lanes", "right lanes"]}
const VERBS := {"engine2": ["drive", "stoke"], "moniac2": ["hold the income valves", "hold the return valves"], "dance2": ["dance the left lanes", "dance the right lanes"]}
const TITLES := {"engine2": "the engine house", "moniac2": "the MONIAC deck", "dance2": "the Court's dance floor"}
const UNITS := {"engine2": "mJ", "moniac2": "", "dance2": "points"}
const BEST := 5           ## best halves kept a (game, variant, role), one a wallet
const RECENT := 5         ## newest halves kept a (game, variant, role)
const LIST_BEST := 3      ## offered to a player: the best…
const LIST_RECENT := 2    ## …and the newest not among them
const MAX_STEPS := 9000   ## 150 s at 60 a second: longer than any of the three runs (engine 60 s, MONIAC 120 s, dance ≈ 62 s)
const KEYS_MAX := 9000    ## characters of encoded keys
const KEEP_MAX := 1200    ## halves kept in all (the oldest go first)
const SEED_MAX := 16

var ghosts := {}          ## id → ghost (see `clean_ghost`)
var path := ""
var dirty := false


func _init(p_path: String = "") -> void:
	path = p_path
	if path != "" and FileAccess.file_exists(path):
		from_json(FileAccess.get_file_as_string(path))


# ── the keys ─────────────────────────────────────────────────────────────────

## Pure: a half's keys (0…31 a step) as text.
static func encode(bits: PackedByteArray) -> String:
	var out := ""
	var i := 0
	while i < bits.size():
		var c := int(bits[i])
		var n := 1
		while i + n < bits.size() and int(bits[i + n]) == c:
			n += 1
		out += SsangLockstep.DIGITS[clampi(c, 0, 31)]
		if n >= 2:
			out += _caps(n)
		i += n
	return out


static func _caps(n: int) -> String:
	var s := ""
	while true:
		s = String.chr(65 + n % 26) + s
		n /= 26
		if n == 0:
			break
	return s


## Pure: the keys back, or an empty array for anything that isn't a half (junk, too long, keys in the first DELAY steps:
## nobody could have pressed anything for them).
static func decode(s: String, cap: int = MAX_STEPS) -> PackedByteArray:
	var out := PackedByteArray()
	if s == "" or s.length() > KEYS_MAX:
		return out
	var i := 0
	while i < s.length():
		var c := SsangLockstep.DIGITS.find(s[i])
		if c < 0:
			return PackedByteArray()
		i += 1
		var n := 0
		var caps := 0
		while i < s.length() and s.unicode_at(i) >= 65 and s.unicode_at(i) <= 90:
			n = n * 26 + (s.unicode_at(i) - 65)
			caps += 1
			i += 1
			if caps > 3:
				return PackedByteArray()
		if caps == 0:
			n = 1
		elif n < 2:
			return PackedByteArray()  # a run of one is written without a count
		if out.size() + n > cap:
			return PackedByteArray()
		for k in n:
			out.append(c)
	if out.size() < SsangLockstep.DELAY:
		return PackedByteArray()
	for k in SsangLockstep.DELAY:
		if out[k] != 0:
			return PackedByteArray()
	return out


# ── the runs ─────────────────────────────────────────────────────────────────

## Pure: the run's variant is one this game has (the engine house's engine; the dance's EDO-22 step; the MONIAC none).
static func variant_ok(game: String, v: int) -> bool:
	match game:
		"engine2":
			return v >= 0 and v < EngineSim.ENGINES.size()
		"dance2":
			return v >= 0 and v < 22
		"moniac2":
			return v == 0
	return false


## The variant of a dance run from the Void's EDO-22 step (null = unread: BearDance plays 5 then, so 5 is the same run).
static func dance_variant(edo) -> int:
	return clampi(int(edo), 0, 21) if edo != null else 5


## One machine's side of a run of `game` (player −1 = replaying both halves).
static func make_run(game: String, seed_id: String, player: int, v: int):
	match game:
		"engine2":
			return EngineNetRun.new(seed_id, player, clampi(v, 0, EngineSim.ENGINES.size() - 1))
		"moniac2":
			return MoniacNetRun.new(seed_id, player)
		"dance2":
			return DanceNetRun.new(seed_id, player, clampi(v, 0, 21))
	return null


## Pure: the run's end from both halves (the "final" move's arguments: [score, steps, input digest, stars]); [] when it
## can't be played (an unknown game, a half that isn't one, a run longer than MAX_STEPS). A half shorter than the run
## goes on with no keys (a ghost that stopped pressing); both machines and the server pad it the same way.
static func replay(game: String, seed_id: String, v: int, keys0: PackedByteArray, keys1: PackedByteArray) -> Array:
	if not variant_ok(game, v) or seed_id == "" or seed_id.length() > SEED_MAX or keys0.size() < SsangLockstep.DELAY \
			or keys1.size() < SsangLockstep.DELAY or keys0.size() > MAX_STEPS or keys1.size() > MAX_STEPS:
		return []
	var run = make_run(game, seed_id, -1, v)
	run.ls.bits[0] = pad(keys0)
	run.ls.bits[1] = pad(keys1)
	while not run.finished and run.ls.ready():
		run._play_one()
	return run.final_args if run.finished else []


## Pure: a half padded with no keys to MAX_STEPS + DELAY (what a ghost presses after its run ended).
static func pad(keys: PackedByteArray) -> PackedByteArray:
	var out := keys.duplicate()
	if out.size() < MAX_STEPS + SsangLockstep.DELAY:
		var n := out.size()
		out.resize(MAX_STEPS + SsangLockstep.DELAY)
		for i in range(n, out.size()):
			out[i] = 0
	return out


## A run with a ghost on this machine: `me` plays its role live; the ghost's half is the other player's keys, all of
## them known before the start (so the run never waits on it).
static func ghost_run(g: Dictionary):
	var keys := decode(String(g.get("keys", "")))
	var role := int(g.get("role", -1))
	if keys.is_empty() or (role != 0 and role != 1):
		return null
	var run = make_run(String(g["game"]), String(g["seed"]), 1 - role, int(g["v"]))
	if run != null:
		run.ls.bits[role] = pad(keys)
	return run


## Pure: the half this machine played in a finished run (its keys up to the step the run ended at).
static func my_half(run) -> PackedByteArray:
	return (run.ls.bits[run.me] as PackedByteArray).slice(0, run.ls.step)


# ── the book (the server's) ─────────────────────────────────────────────────

static func bucket(game: String, v: int, role: int) -> String:
	return "%s|%d|%d" % [game, v, role]


## Keeps a half (a ghost from `clean_ghost`). {kept, rank (1… among the best of its bucket; 0 = not among them)}.
func add(g: Dictionary) -> Dictionary:
	g = clean_ghost(g)
	if g.is_empty() or ghosts.has(g["id"]):
		return {"kept": false, "rank": 0}
	ghosts[g["id"]] = g
	dirty = true
	_trim(bucket(g["game"], g["v"], g["role"]))
	_trim_all()
	if not ghosts.has(g["id"]):
		return {"kept": false, "rank": 0}
	var best := _best(bucket(g["game"], g["v"], g["role"]))
	return {"kept": true, "rank": best.find(g["id"]) + 1}


## Ids of a bucket's best: the highest score a wallet (ties: the older first), BEST of them.
func _best(b: String) -> Array:
	var rows: Array = ghosts.values().filter(func(x): return bucket(x["game"], x["v"], x["role"]) == b)
	rows.sort_custom(func(x, y): return x["score"] > y["score"] or (x["score"] == y["score"] and x["at"] < y["at"]))
	var seen := {}
	var out: Array = []
	for r in rows:
		if seen.has(r["w"]):
			continue
		seen[r["w"]] = true
		out.append(r["id"])
		if out.size() >= BEST:
			break
	return out


func _newest(b: String, n: int) -> Array:
	var rows: Array = ghosts.values().filter(func(x): return bucket(x["game"], x["v"], x["role"]) == b)
	rows.sort_custom(func(x, y): return x["at"] > y["at"] or (x["at"] == y["at"] and String(x["id"]) < String(y["id"])))
	return rows.slice(0, n).map(func(x): return x["id"])


func _trim(b: String) -> void:
	var keep := {}
	for id in _best(b) + _newest(b, RECENT):
		keep[id] = true
	for id in ghosts.keys():
		var x: Dictionary = ghosts[id]
		if bucket(x["game"], x["v"], x["role"]) == b and not keep.has(id):
			ghosts.erase(id)


func _trim_all() -> void:
	if ghosts.size() <= KEEP_MAX:
		return
	var rows: Array = ghosts.values()
	rows.sort_custom(func(x, y): return x["at"] < y["at"])
	for i in rows.size() - KEEP_MAX:
		ghosts.erase(rows[i]["id"])


## What a player is offered at a place: the best and the newest halves of both roles, without their keys.
func rows(game: String, v: int) -> Array:
	var out: Array = []
	for role in 2:
		var b := bucket(game, v, role)
		var ids := _best(b).slice(0, LIST_BEST)
		for id in _newest(b, LIST_BEST + LIST_RECENT):
			if ids.size() >= LIST_BEST + LIST_RECENT:
				break
			if not ids.has(id):
				ids.append(id)
		for id in ids:
			out.append(row_of(ghosts[id]))
	return out


func get_ghost(id: String) -> Dictionary:
	return ghosts.get(id, {})


## Someone played with this half: counted (the half's player is told: the feed's "ghost").
func played(id: String) -> void:
	if ghosts.has(id):
		ghosts[id]["plays"] = int(ghosts[id].get("plays", 0)) + 1
		dirty = true


## Pure: a ghost on the wire without its keys.
static func row_of(g: Dictionary) -> Dictionary:
	var r := g.duplicate()
	r.erase("keys")
	return r


## Pure: a ghost (from the book's file, the wire or the server's own making), checked: {} when it isn't one.
##   {id, game, v, role, seed, keys?, steps, w, n, score, stars, at, src: "pair"|"ghost", with, with_n, plays}
static func clean_ghost(g) -> Dictionary:
	if not (g is Dictionary):
		return {}
	var id := NetProto.str_of(g.get("id", "")).left(16)
	var game := NetProto.str_of(g.get("game", ""))
	var v := NetProto.int_of(g.get("v", -1), -1)
	var role := NetProto.int_of(g.get("role", -1), -1)
	var seed := NetProto.str_of(g.get("seed", ""))
	var w := NetProto.clean_wallet(NetProto.str_of(g.get("w", "")))
	if id == "" or not GAMES.has(game) or not variant_ok(game, v) or (role != 0 and role != 1) or seed == "" \
			or seed.length() > SEED_MAX or w == "":
		return {}
	var src := NetProto.str_of(g.get("src", ""))
	var out := {"id": id, "game": game, "v": v, "role": role, "seed": seed, "w": w,
		"n": NetProto.clean_text(NetProto.str_of(g.get("n", "")), NetProto.NAME_MAX_CHARS),
		"score": clampi(NetProto.int_of(g.get("score", 0)), 0, 99999999), "stars": clampi(NetProto.int_of(g.get("stars", 0)), 0, 3),
		"steps": clampi(NetProto.int_of(g.get("steps", 0)), 0, MAX_STEPS), "at": maxi(0, NetProto.int_of(g.get("at", 0))),
		"src": src if src in ["pair", "ghost"] else "pair", "with": NetProto.str_of(g.get("with", "")).left(42),
		"with_n": NetProto.clean_text(NetProto.str_of(g.get("with_n", "")), NetProto.NAME_MAX_CHARS),
		"plays": maxi(0, NetProto.int_of(g.get("plays", 0)))}
	if g.has("keys"):
		var k := NetProto.str_of(g.get("keys", ""))
		if decode(k).is_empty():
			return {}
		out["keys"] = k
	return out


func to_json() -> String:
	return JSON.stringify({"v": 1, "ghosts": ghosts.values()})


func from_json(s: String) -> void:
	var j = JSON.parse_string(s)
	if not (j is Dictionary) or not (j.get("ghosts") is Array):
		return
	for g in j["ghosts"]:
		var c := clean_ghost(g)
		if not c.is_empty() and c.has("keys"):
			ghosts[c["id"]] = c
	_trim_all()


func save() -> void:
	if path == "" or not dirty:
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(to_json())
	f.close()
	DirAccess.rename_absolute(tmp, path)
	dirty = false


# ── words ────────────────────────────────────────────────────────────────────

## Pure: a score in its game's words ("5,200 mJ", "61 s held", "35,700 points").
static func score_words(game: String, score: int) -> String:
	if game == "moniac2":
		return "%d s held" % (score / 100)
	return "%s %s" % [TokenFormat.group(str(score)), UNITS.get(game, "")]


## Pure: "3 h ago" from two unix-ms times.
static func age_words(at_ms: int, now_ms: int) -> String:
	var s := maxi(0, (now_ms - at_ms) / 1000)
	if s < 120:
		return "just now"
	if s < 7200:
		return "%d min ago" % (s / 60)
	if s < 172800:
		return "%d h ago" % (s / 3600)
	return "%d days ago" % (s / 86400)
