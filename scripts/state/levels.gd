class_name Levels
extends RefCounted
## The beginning levels (WP 12.1, 2026-12-05): a new wallet climbs seven levels, each a real wallet action, and the
## territories (the qingdom) open once it has a LAU, a YUE and a QING of its own. Until then, and with no wallet at
## all, a player gets a look-only tour: the Field, and one demo territory (the first one they warp to).
##
##   1 Connect your wallet          (the wallet window, PulseChain)
##   2 Create your person           LAUFactory.New(name, symbol)  → your LAU, a contract you own
##   3 Make it yours                CHO.Enter(LAU)                → every contract finds it from your wallet
##   4 Name it (optional)           LAU.Username(name)
##   5 Wake your YUE                SEI.Start(LAU, name, symbol)  → your scoreboard
##   6 Play                         CHOA.Play(LAU)                → your first YUE; ZeroHoldings stops blocking you
##   7 Join a QING                  CHEON.Su(QING)                → your first bar there: your tower on its skyline
##
## Every level is done only when the chain says so (Session's reads). Why level 7 is a Su: only 14 rooms charge a
## cover, and every other room already reads Admitted(LAU) = true, so QING.Join changes nothing there; a first Su is
## what makes a QING yours (YUE.Bar(QING) > 0, the bar the territory's skyline draws as your tower). A covered room
## also wants its Join for its room lines (the room's own door says so).
## Unknown is not "no": while the chain has not answered (or failed), the gate stays open and the ladder shows "—".

const LEVELS := [
	{"id": "connect", "title": "Connect your wallet", "call": "the wallet window · PulseChain (369)",
		"plain": "Your wallet is who you are here. A small window opens in your browser (MetaMask, Rabby…); nothing is signed yet."},
	{"id": "forge", "title": "Create your person", "call": "LAUFactory.New(name, symbol)",
		"plain": "Your LAU: your identity contract, with its own Soul. Your character is drawn from it."},
	{"id": "bind", "title": "Make it yours", "call": "CHO.Enter(LAU)",
		"plain": "Tells CHO this LAU is yours, so every contract can find it from your wallet."},
	{"id": "name", "title": "Name your person (optional)", "call": "LAU.Username(name)",
		"plain": "Your display name, up to 12 characters. Names are not unique; your LAU address is you.", "optional": true},
	{"id": "wake", "title": "Wake your YUE", "call": "SEI.Start(LAU, name, symbol)",
		"plain": "Your YUE is your scoreboard: it holds your Hypobar and Epibar at every territory."},
	{"id": "play", "title": "Play", "call": "CHOA.Play(LAU)",
		"plain": "Activates you and mints your first YUE, so your moves stop reverting with ZeroHoldings."},
	{"id": "join", "title": "Join a QING", "call": "CHEON.Su(QING)",
		"plain": "Pick a territory and make your first Su there: you get a bar in it, and a tower on its skyline. Then every territory opens."},
]
## What opens the territories (the player's choice, 2026-12-05): a LAU, a YUE and a QING of your own.
const UNLOCK := ["bind", "wake", "join"]

## Past the beginning (WP 12.6, 2026-12-05): seven more levels, each a count of real moves the chain already shows
## (Session's reads: YUE.Bar over every QING, the boards you lead among known players, the site's Hypobar ladder, and
## your YUE mints by DysnomiaTime day, PlayerRecord). Each names the move that earns it and what it lights in the world
## (Gear's spark, halo, ring and crown; the streak flame on your tower: BarColumns). Nothing is granted here: a level is
## done when the chain says so, and an unread fact is "—", never "no".
const MOVES := [
	{"id": "second", "title": "A second QING", "call": "CHEON.Su at another QING", "need": {"bars": 2},
		"plain": "Su at a second territory's pylon: a bar there, and your tower on a second skyline."},
	{"id": "streak3", "title": "Three days running", "call": "a Su (or CHOA.Play) a day", "need": {"streak": 3},
		"plain": "A move that mints your YUE on three DysnomiaTime days in a row: a flame on your tower while it lasts."},
	{"id": "three", "title": "Three QINGs", "call": "CHEON.Su at three QINGs", "need": {"bars": 3},
		"plain": "Bars in three territories: the spark that circles over you."},
	{"id": "lead", "title": "Lead a board", "call": "the most Hypobar at one QING", "need": {"lead": 1},
		"plain": "More Hypobar at one QING than any player the game knows: the halo."},
	{"id": "week", "title": "Seven days running", "call": "a Su a day for a week", "need": {"streak": 7},
		"plain": "Seven DysnomiaTime days in a row with a move that mints your YUE."},
	{"id": "ten", "title": "Ten QINGs", "call": "CHEON.Su at ten QINGs", "need": {"bars": 10},
		"plain": "Bars in ten territories: the ring round you."},
	{"id": "first", "title": "First on Dysnomia", "call": "the top of the Hypobar ladder", "need": {"rank": 1},
		"plain": "The most Hypobar of anyone on the site's ladder: the crown."},
]


## Pure: the past-the-beginning facts. `bars_n` -1 = unread; `streak_best` -1 = unread, with `streak_complete` false a
## floor (more may exist); `leads` -1 = unread; `rank` the ladder place (-1 = not on it) with `rank_ok` = it answered.
static func moves_facts(bars_n: int, streak_best: int, streak_complete: bool, leads: int, rank: int, rank_ok: bool) -> Dictionary:
	var f := {}
	for L in MOVES:
		var need: Dictionary = L["need"]
		var v = null
		if need.has("bars"):
			v = null if bars_n < 0 else bars_n >= int(need["bars"])
		elif need.has("streak"):
			if streak_best >= int(need["streak"]):
				v = true
			elif streak_best >= 0 and streak_complete:
				v = false
		elif need.has("lead"):
			v = null if leads < 0 else leads >= int(need["lead"])
		elif need.has("rank"):
			if rank >= 1:
				v = rank <= int(need["rank"])
			elif rank_ok:
				v = false
		f[L["id"]] = v
	return f


## Pure: how far along each one is, for its row ("3 of 5 QINGs"); "" when unread.
static func moves_have(bars_n: int, streak_best: int, leads: int, rank: int) -> Dictionary:
	var h := {}
	for L in MOVES:
		var need: Dictionary = L["need"]
		var s := ""
		if need.has("bars") and bars_n >= 0:
			s = "%d of %d" % [mini(bars_n, int(need["bars"])), int(need["bars"])]
		elif need.has("streak") and streak_best >= 0:
			s = "best %d" % streak_best
		elif need.has("lead") and leads >= 0:
			s = "%d led" % leads
		elif need.has("rank") and rank >= 1:
			s = "#%d" % rank
		h[L["id"]] = s
	return h


## Pure: the moves ladder (numbered on from the beginning's seven), states as ladder().
static func moves_ladder(facts: Dictionary, have: Dictionary = {}) -> Array:
	var out: Array = []
	var current_set := false
	for i in MOVES.size():
		var L: Dictionary = MOVES[i]
		var v = facts.get(L["id"])
		var st := "todo"
		if v == true:
			st = "done"
		elif v == null:
			st = "unknown"
		elif not current_set:
			st = "current"
			current_set = true
		out.append({"n": LEVELS.size() + i + 1, "id": L["id"], "title": L["title"], "call": L["call"], "plain": L["plain"],
			"state": st, "have": String(have.get(L["id"], ""))})
	return out


## The past-the-beginning facts from Session now.
static func moves_now() -> Dictionary:
	var r: PlayerRecord = Session.record
	var rec_ok := r != null and r.ok
	var bars_n := Session.bars.size() if Session.bars_block > 0 else -1
	var leads := Session.leading.size() if Session.bars_block > 0 else -1
	return {
		"facts": moves_facts(bars_n, r.best if rec_ok else -1, r.complete if rec_ok else false, leads, Session.ladder_rank, Session.ladder_ok),
		"have": moves_have(bars_n, r.best if rec_ok else -1, leads, Session.ladder_rank),
	}


## Pure: the level you stand at, 0…14: the beginning's required levels done, then each move level done in order.
static func level_of(facts: Dictionary, moves: Dictionary) -> int:
	var n := 0
	for L in LEVELS:
		if L.get("optional", false):
			continue
		if facts.get(L["id"]) != true:
			return n
		n += 1
	for L in MOVES:
		if moves.get(L["id"]) != true:
			return n
		n += 1
	return n


## The look-only tour's territory for this run of the game: the first one warped to while locked.
static var demo := ""


## Pure: the facts the ladder reads, from Session's state. Each fact is true / false / null (not read yet, or the read
## failed: never taken as "no").
static func facts_from(wallet: String, ps, forged: String, readiness_state: String, bars, bars_block: int) -> Dictionary:
	var f := {"connect": wallet != ""}
	if wallet == "":
		for id in ["forge", "bind", "name", "wake", "play", "join"]:
			f[id] = false
		return f
	var read: bool = ps != null and bool(ps.ok)
	f["forge"] = (true if ps.has_lau() or forged != "" else false) if read else (true if forged != "" else null)
	f["bind"] = ps.has_lau() if read else null
	f["name"] = (ps.username != "") if read else null
	f["wake"] = ps.has_yue() if read else null
	if not read:
		f["play"] = null
	elif not ps.has_yue():
		f["play"] = false
	else:
		f["play"] = null if readiness_state in ["", "unknown"] else readiness_state not in ["blocked", "not-started"]
	if read and not ps.has_yue():
		f["join"] = false  # no YUE, no bar anywhere
	elif bars is Dictionary and bars_block > 0:
		f["join"] = not (bars as Dictionary).is_empty()
	else:
		f["join"] = null
	return f


## Pure: each level with its state: "done", "current" (the next required one), "todo", "optional" or "unknown".
static func ladder(facts: Dictionary) -> Array:
	var out: Array = []
	var current_set := false
	for i in LEVELS.size():
		var L: Dictionary = LEVELS[i]
		var id: String = L["id"]
		var v = facts.get(id)
		var st := "todo"
		if v == true:
			st = "done"
		elif v == null:
			st = "unknown"
		elif L.get("optional", false):
			st = "optional"
		elif not current_set:
			st = "current"
			current_set = true
		out.append({"n": i + 1, "id": id, "title": L["title"], "call": L["call"], "plain": L["plain"], "state": st})
	return out


## Pure: done / total among the required levels.
static func progress(facts: Dictionary) -> Array:
	var done := 0
	var total := 0
	for L in LEVELS:
		if L.get("optional", false):
			continue
		total += 1
		if facts.get(L["id"]) == true:
			done += 1
	return [done, total]


## Pure: true when the territories are open; null when the chain has not said (unknown is never "locked").
static func unlocked(facts: Dictionary):
	if facts.get("connect") != true:
		return false
	var unknown := false
	for id in UNLOCK:
		var v = facts.get(id)
		if v == false:
			return false
		if v == null:
			unknown = true
	return null if unknown else true


## Pure: may a warp go to `address`? {ok, demo, why}. Locked players keep one demo territory (the first they go to).
static func may_go(facts: Dictionary, address: String, p_demo: String) -> Dictionary:
	var u = unlocked(facts)
	var a := address.to_lower()
	if u == true:
		return {"ok": true, "demo": p_demo, "why": ""}
	if u == null:
		return {"ok": true, "demo": p_demo, "why": "the chain has not answered yet: not holding you back"}
	if p_demo == "" or p_demo == a:
		return {"ok": true, "demo": a, "why": "look-only tour"}
	return {"ok": false, "demo": p_demo, "why": "Finish the beginning levels to travel to more territories."}


## The current facts from Session.
static func facts_now() -> Dictionary:
	var rs := ""
	if Session.readiness != null:
		rs = String(Session.readiness.state)
	return facts_from(Session.wallet, Session.player, Session.forged_lau, rs, Session.bars, Session.bars_block)


## Tool runs (-s scripts: screenshots, probes) are never gated.
static func tool_run() -> bool:
	var args := OS.get_cmdline_args()
	return args.has("-s") or args.has("--script")


## The gate every trip passes (Warp.to). True: go. False: the levels panel is shown instead.
static func gate(tree: SceneTree, address: String) -> bool:
	if tool_run():
		return true
	var r := may_go(facts_now(), address, demo)
	demo = String(r["demo"])
	if r["ok"]:
		return true
	var to_name := String(Registry.get_territory(address).get("name", address)) if address != "" else "there"
	var demo_name := String(Registry.get_territory(demo).get("name", demo)) if demo != "" else ""
	LevelsPanel.open(tree.root, "%s Your look-only tour is %s; %s opens once you have a LAU, a YUE and a QING of your own." % [
		String(r["why"]), demo_name if demo_name != "" else "—", to_name])
	return false
