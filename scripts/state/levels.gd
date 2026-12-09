class_name Levels
extends RefCounted
## The beginning levels (WP 12.1, 2026-12-05): a new wallet climbs seven levels, each a real wallet action, and the
## territories (the qingdom) open once it has a LAU, a YUE and a QING of its own. Until then, and with no wallet at
## all, a player gets a look-only tour: the Field, and one demo territory (the first one they warp to).
##
##   1 Connect your wallet          (the wallet window, PulseChain)
##   2 Get PLS for gas              eth_getBalance(wallet) > 0    → every step after this is a transaction
##   3 Create your person           LAUFactory.New(name, symbol)  → your LAU, a contract you own
##   4 Name your person             LAU.Username(name)            → ≤ 12 bytes; CHO.Enter reads it, so it comes first
##   5 Make it yours                CHO.Enter(LAU)                → every contract finds it from your wallet
## (4 before 5 since 2026-12-07: Enter reverts 0x94c60c4a "Username" on a LAU with no username, simulated live.)
##   6 Wake your YUE                SEI.Start(LAU, name, symbol)  → your scoreboard
##   7 Play                         CHOA.Play(LAU)                → your first YUE; ZeroHoldings stops blocking you
##   8 Get some AFFECTION (optional) PLS → Ⓐ at the Swap Hall      → what the arcade, fair, pub and golf take
##   9 Join a QING                  CHEON.Su(QING)                → your first bar there: your tower on its skyline
## (2 and 8 added 2026-12-05 at the player's ask: a step for the PLS every move needs, and one for AFFECTION.)
##
## Every level is done only when the chain says so (Session's reads). Why level 7 is a Su: only 14 rooms charge a
## cover, and every other room already reads Admitted(LAU) = true, so QING.Join changes nothing there; a first Su is
## what makes a QING yours (YUE.Bar(QING) > 0, the bar the territory's skyline draws as your tower). A covered room
## also wants its Join for its room lines (the room's own door says so).
## Unknown is not "no": while the chain has not answered (or failed), the gate stays open and the ladder shows "—".

const LEVELS := [
	{"id": "connect", "title": "Connect your wallet", "call": "the wallet window · PulseChain (369)",
		"plain": "Your wallet is who you are here. A small window opens in your browser (MetaMask, Rabby…); nothing is signed yet."},
	{"id": "gas", "title": "Get PLS for gas", "call": "eth_getBalance(wallet)",
		"plain": "Every step from here is a transaction, and PulseChain takes a little PLS for each (the gas). Buy PLS on an exchange, or bridge it to PulseChain, and send it to this wallet."},
	{"id": "forge", "title": "Create your person", "call": "LAUFactory.New(name, symbol)",
		"plain": "Your LAU: your identity contract, with its own Soul. Your character is drawn from it."},
	{"id": "name", "title": "Name your person", "call": "LAU.Username(name)",
		"plain": "Your display name, up to 12 bytes (a letter is 1, an emoji 4). CHO reads it when you bind, so it comes first. Names are not unique; your LAU is you."},
	{"id": "bind", "title": "Make it yours", "call": "CHO.Enter(LAU)",
		"plain": "Tells CHO this LAU is yours, so every contract can find it from your wallet."},
	{"id": "wake", "title": "Wake your YUE", "call": "SEI.Start(LAU, name, symbol)",
		"plain": "Your YUE is your scoreboard: it holds your Hypobar and Epibar at every territory."},
	{"id": "play", "title": "Play", "call": "CHOA.Play(LAU)",
		"plain": "Activates you and mints your first YUE, so your moves stop reverting with ZeroHoldings."},
	{"id": "affection", "title": "Get some AFFECTION (optional)", "call": "PulseX: PLS → AFFECTION (Ⓐ)",
		"plain": "Ⓐ is the coin you give: a round for the house, a tip, a gift, a wager. Plays cost none: each is a mint call that adds Ⓐ to AFFECTION. The Swap Hall in every territory swaps PLS for it; so does the button below.", "optional": true},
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
## WP 13.13 (2026-12-07, LEARNINGS §80) added five: a room line, a fair round and Fuel (read per wallet from their logs:
## MoveLog), a first journey and a Beat (a Beat leaves no log; both count from what this machine verified, or a Beat's tx
## the player gives). WP 14.5 (2026-12-08, LEARNINGS §81) added "Ready for WORLD": a state read now (WarReady.probe,
## Su + Beat from your wallet at your top QINGs), not a move made; it can go back to "not yet". 2026-12-08 (LEARNINGS §103)
## added two at the user's word: your LAU's Basilica (Basilica.Minters(LAU), with its mint log) and DO for a QING of yours
## (a 搞 mint to your current LAU in DO's logs). Fifteen in all.
const MOVES := [
	{"id": "second", "title": "A second QING", "call": "CHEON.Su at another QING", "need": {"bars": 2},
		"plain": "Su at a second territory's pylon: a bar there, and your tower on a second skyline."},
	{"id": "room", "title": "Say something in a room", "call": "CHOA.Chat(QING, line)", "need": {"move": "room"},
		"plain": "A line in a QING's room (T): it is written on the chain for good, and it counts like a Su there."},
	{"id": "basilica", "title": "Your LAU's Basilica", "call": "Basilica.Mint()", "need": {"move": "basilica"},
		"plain": "Every LAU may mint one ΒΑΣΙΛΙΚΗ, once: it lands in your LAU (your card's \"Basilica & DO…\")."},
	{"id": "fair", "title": "A round at the fair", "call": "a midway ticket (Ⓐ)", "need": {"move": "fair"},
		"plain": "Mint a ticket at one of the fair's seven stalls and play it: the first lamp toward the rocket."},
	{"id": "streak3", "title": "Three days running", "call": "a Su (or CHOA.Play) a day", "need": {"streak": 3},
		"plain": "A move that mints your YUE on three DysnomiaTime days in a row: a flame on your tower while it lasts."},
	{"id": "three", "title": "Three QINGs", "call": "CHEON.Su at three QINGs", "need": {"bars": 3},
		"plain": "Bars in three territories: the spark that circles over you."},
	{"id": "fuel", "title": "Fuel a QING", "call": "Fornax → a QING", "need": {"move": "fuel"},
		"plain": "Pour Fornax into a territory at its well: every player's Su there earns more, yours included."},
	{"id": "journey", "title": "A first journey", "call": "a Su at every stop (F8)", "need": {"move": "journey"},
		"plain": "Plan a road of 3 to 6 QINGs and stamp every stop with a Su: your trail, kept on this machine."},
	{"id": "lead", "title": "Lead a board", "call": "the most Hypobar at one QING", "need": {"lead": 1},
		"plain": "More Hypobar at one QING than any player the game knows: the halo."},
	{"id": "beat", "title": "Make the Heart beat", "call": "META.Beat(Waat)", "need": {"move": "beat"},
		"plain": "Beat at the Heart once your four holdings are in place. A Beat leaves no log, so it counts from a receipt read here, or a tx you give."},
	{"id": "do", "title": "DO for a QING of yours", "call": "DO.Take(QING)", "need": {"move": "do"},
		"plain": "A QING made over a LAU you own earns one 搞 at DO, once per QING: Take it from your card's \"Basilica & DO…\"."},
	{"id": "war", "title": "Ready for WORLD", "call": "CHEON.Su + META.Beat, as WORLD.Code calls them", "need": {"move": "war"},
		"plain": "At one of your QINGs, Beat passes and your roll is 1 or more: on the day WORLD opens, a Code there takes an empty cell. Checked now, from your wallet; nothing is sent."},
	{"id": "week", "title": "Seven days running", "call": "a Su a day for a week", "need": {"streak": 7},
		"plain": "Seven DysnomiaTime days in a row with a move that mints your YUE."},
	{"id": "ten", "title": "Ten QINGs", "call": "CHEON.Su at ten QINGs", "need": {"bars": 10},
		"plain": "Bars in ten territories: the ring round you."},
	{"id": "first", "title": "First on Dysnomia", "call": "the top of the Hypobar ladder", "need": {"rank": 1},
		"plain": "The most Hypobar of anyone on the site's ladder: the crown."},
]


## Pure: the past-the-beginning facts. `bars_n` -1 = unread; `streak_best` -1 = unread, with `streak_complete` false a
## floor (more may exist); `leads` -1 = unread; `rank` the ladder place (-1 = not on it) with `rank_ok` = it answered;
## `moves` the later moves (MoveLog.facts(): room/fuel/fair true/false/null, beat/journey true/null).
static func moves_facts(bars_n: int, streak_best: int, streak_complete: bool, leads: int, rank: int, rank_ok: bool, moves: Dictionary = {}) -> Dictionary:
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
		elif need.has("move"):
			v = moves.get(String(need["move"]))
		f[L["id"]] = v
	return f


## Pure: how far along each one is, for its row ("3 of 5 QINGs"); "" when unread.
## `notes`: a found move's line (MoveLog.note), or the way to it.
static func moves_have(bars_n: int, streak_best: int, leads: int, rank: int, notes: Dictionary = {}) -> Dictionary:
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
		elif need.has("move"):
			s = String(notes.get(String(need["move"]), ""))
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
	var ml: MoveLog = Session.moves if Session.moves != null else (MoveLog.of_cache(Session.wallet) if Session.wallet != "" else MoveLog.new())
	if Session.wallet != "":  # a journey finishes on this machine at any time: read its book each time (a small file)
		ml.journey = MoveLog.journey_in([JourneyBook.current(Session.wallet)] + JourneyBook.past(Session.wallet))
	var mf := ml.facts()
	mf["war"] = Session.war_ready.get("ready") if not Session.war_ready.is_empty() else null
	var ps: PlayerState = Session.player
	mf["basilica"] = basilica_fact(ps.basilica_minted if ps != null and ps.ok else -1, mf.get("basilica"))
	var notes := move_notes(ml)
	notes["war"] = String(Session.war_ready.get("note", "")) if not Session.war_ready.is_empty() else "checked once your bars are read"
	return {
		"facts": moves_facts(bars_n, r.best if rec_ok else -1, r.complete if rec_ok else false, leads, Session.ladder_rank, Session.ladder_ok, mf),
		"have": moves_have(bars_n, r.best if rec_ok else -1, leads, Session.ladder_rank, notes),
	}


## Pure: your LAU's Basilica as a level. Basilica.Minters(LAU) (1 / 0 / -1 unread, PlayerState) decides; the mint log
## (MoveLog) only adds where and when. A mint seen in the log with Minters unread still counts.
static func basilica_fact(minters: int, logged):
	if minters == 1 or logged == true:
		return true
	if minters == 0:
		return false
	return null


## The later moves' row notes: where and when a found one was made; for the two kept on this machine, how to get one.
static func move_notes(ml: MoveLog) -> Dictionary:
	var names := {}
	for k in ["room", "fuel", "fair", "do_take"]:
		var v = ml.get(k)
		if v is Dictionary and v.has("qing"):
			names[String(v["qing"])] = String(Registry.get_territory(String(v["qing"])).get("name", ""))
	for q in names.keys():
		if String(names[q]) == "":
			names.erase(q)
	var out := {}
	for k in ["room", "fuel", "fair"]:
		out[k] = MoveLog.note(ml.get(k), names)
	out["basilica"] = ("block %s" % ArcadeScores.grouped(int(ml.basilica["block"]))) if ml.basilica is Dictionary and not (ml.basilica as Dictionary).is_empty() \
		else "your card's Basilica & DO…"
	out["do"] = MoveLog.note(ml.do_take, names) if ml.do_take is Dictionary and not (ml.do_take as Dictionary).is_empty() \
		else "a QING over a LAU you own, then Take"
	out["beat"] = ("tx %s… · block %s" % [String(ml.beat["tx"]).left(10), ArcadeScores.grouped(int(ml.beat["block"]))]) if ml.beat is Dictionary \
		else "no log: Beat here, or give its tx"
	out["journey"] = ("%d stops · ended block %s" % [int(ml.journey["stops"]), ArcadeScores.grouped(int(ml.journey["block"]))]) if ml.journey is Dictionary \
		else "none on this machine yet"
	return out


## Pure: the level you stand at, 0…23 (eight required + fifteen moves): the beginning's required levels done, then each move level done in order.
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
static func facts_from(wallet: String, ps, forged: String, readiness_state: String, bars, bars_block: int, forged_named = null) -> Dictionary:
	var f := {"connect": wallet != ""}
	if wallet == "":
		for id in ["gas", "forge", "bind", "name", "wake", "play", "affection", "join"]:
			f[id] = false
		return f
	var read: bool = ps != null and bool(ps.ok)
	f["gas"] = gas_fact(ps.pls, ps.pls_ok, ps.has_lau()) if read else (true if forged != "" else null)
	f["affection"] = affection_fact(ps.holdings, ps.holdings_read) if read else null
	f["forge"] = (true if ps.has_lau() or forged != "" else false) if read else (true if forged != "" else null)
	f["bind"] = ps.has_lau() if read else null
	if not read:
		f["name"] = null
	elif ps.has_lau():
		f["name"] = true  # bound: CHO.Enter only takes a LAU that has its username
	elif forged != "":
		f["name"] = forged_named  # the forged LAU's own Username(), read by Session (null: not read)
	else:
		f["name"] = false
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


## Pure: has this wallet the PLS a move needs? Any PLS, or a LAU already made (it had gas then); not read = null.
static func gas_fact(pls: PackedInt64Array, read: bool, has_lau: bool):
	if has_lau:
		return true
	if not read:
		return null
	return not BigInt.is_zero(pls)


## Pure: does the wallet hold at least one play's Ⓐ (Prices.PLAY)? PlayerState.holdings / holdings_read; unread = null.
static func affection_fact(holdings: Dictionary, read: Dictionary):
	if not bool(read.get("affection", {}).get("wallet", false)):
		return null
	var a: PackedInt64Array = holdings.get("affection", {}).get("wallet", PackedInt64Array())
	return BigInt.cmp(a, BigInt.from_decimal(Prices.wei(Prices.PLAY))) >= 0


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
	return facts_from(Session.wallet, Session.player, Session.forged_lau, rs, Session.bars, Session.bars_block, Session.forged_named)


## Pure: does this wallet check out as a new player? Connected, its identity read, and the beginning not done. Unknown
## (not read yet) is not new: The Nothing is only for a wallet the chain has answered for.
static func is_new(facts: Dictionary) -> bool:
	if facts.get("connect") != true:
		return false
	for id in UNLOCK:
		if facts.get(id) == null:
			return false
	return unlocked(facts) == false


## The beginning, wherever it is asked for: a new wallet walks it in The Nothing; anyone else gets the list.
static func open_beginning(tree: SceneTree, note: String = "") -> void:
	if is_new(facts_now()) and not tool_run():
		Travel.nothing(tree)
	else:
		LevelsPanel.open(tree.root, note)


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
