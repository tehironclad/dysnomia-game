extends Node
## Autoload "Session": who is playing. The connected wallet is the identity
## root (wallet → LAU → YUE). Holds the latest PlayerState and Readiness and
## refreshes them on connect, after every confirmed write, and every 60 s.

signal changed
## Leads won or lost since this wallet was last seen (known players; a floor).
signal lead_changed(lost: Array, gained: Array, block: int)

const REFRESH_S := 60.0
const LOCAL_PATH := "user://identity.cfg"

var wallet := ""
var player: PlayerState = null
var readiness: Readiness = null
var refreshing := false
## Bars across every territory (YUE.Bar(QING) for all of them, one Multicall):
## address → [hypobar, epibar] (PackedInt64Array), only where non-zero.
var bars := {}
var bars_block := -1
## Territories this player leads among known players (a floor: known players only).
var leading: Array = []
## Your crowns (WP 21.6): address → {mine, runner (the best other known player's Hypobar; null when a read failed),
## runner_wallet}, at bars_block. Crowns.rows turns them into threats with each town's Ω.
var crowns := {}
## Global ladder rank from the site accelerator (-1 = unknown; never guessed).
var ladder_rank := -1
## The site's Hypobar ladder answered (ladder_rank -1 then means "not in its top 100", not "unread").
var ladder_ok := false
## A LAU this wallet forged but has not yet bound with CHO.Enter (between steps): remembered per wallet on this machine,
## kept only while the chain says this wallet owns it; if none is remembered, the wallet's own LAUs are looked up once
## (LauFinder: one made on the site or another machine). Its username decides the name step, which must come BEFORE
## bind: CHO.Enter reads the LAU's Username and reverts while it has none (0x94c60c4a "Username", simulated 2026-12-07).
var forged_lau := ""
var forged_username := ""   ## its LAU.Username(), "" when it has none
var forged_named = null     ## true / false / null (not read): is the forged LAU named yet?
var _forged := {}           ## wallet → forged LAU (identity.cfg [forged])
var _legacy_forged := ""    ## a LAU remembered before 0.9.10 without its wallet: kept for a wallet that owns it
var _looked_up := {}        ## wallets whose LAUs were looked up this run
## Streak, reactions and days from the wallet's YUE mint logs (PlayerRecord).
var record: PlayerRecord = null
## The later moves (WP 13.13): a room line, Fuel, a fair round from their logs; a Beat and a journey kept on this machine.
var moves: MoveLog = null
## Ready for WORLD (WP 14.5): WarReady.probe at your top QINGs ({} = not asked yet; ready true/false/null).
var war_ready := {}
var _record_at := -1000000
var _record_stale := true
var _timer: Timer


func _ready() -> void:
	_load_local()
	Wallet.connected.connect(func(addr): set_wallet(addr))
	Wallet.disconnected.connect(func(): set_wallet(""))
	Wallet.tx_stage.connect(func(_l, stage, _i): if stage == "confirmed": _record_stale = true)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_S
	_timer.timeout.connect(func(): if wallet != "": refresh())
	add_child(_timer)
	_timer.start()


func set_wallet(addr: String) -> void:
	addr = addr.strip_edges().to_lower()
	if addr != "" and not (addr.begins_with("0x") and addr.length() == 42 and addr.substr(2).is_valid_hex_number()):
		push_warning("[Session] ignoring malformed address %s" % addr)
		return
	wallet = addr
	player = null
	readiness = null
	record = null
	moves = MoveLog.of_cache(addr) if addr != "" else null
	war_ready = {}
	forged_lau = String(_forged.get(addr, _legacy_forged)) if addr != "" else ""
	forged_username = ""
	forged_named = null
	_record_stale = true
	changed.emit()
	if wallet != "":
		refresh()


func refresh() -> void:
	if refreshing or wallet == "":
		return
	refreshing = true
	var ps: PlayerState = await PlayerState.read(wallet)
	var rd: Readiness = await Readiness.evaluate(ps)
	player = ps
	readiness = rd
	if ps.has_yue():
		Players.add_player(wallet, ps.yue)
		await _read_bars(ps)
		_compare_leads(ps.block)
		if _record_stale or Time.get_ticks_msec() - _record_at > 300000:
			_record_stale = false
			_record_at = Time.get_ticks_msec()
			refreshing = false
			changed.emit()
			refreshing = true
			record = await PlayerRecord.read(wallet, ps.yue)
			moves = await MoveLog.read(wallet, ps.lau, ps.yue, known_qings())
			war_ready = await WarReady.probe(wallet, bars)
	if ps.has_lau() and forged_lau != "":
		forged_lau = ""  # registered now
		forged_named = null
		_forged.erase(wallet)
		_save_local()
	elif ps.ok and not ps.has_lau():
		await _check_forged()
	refreshing = false
	changed.emit()


## Every known QING's address (the registry), for the move log's filters.
func known_qings() -> Dictionary:
	var out := {}
	for t in Registry.all():
		out[String(t.get("address", "")).to_lower()] = true
	out.erase("")
	return out


func remember_forged(lau: String) -> void:
	forged_lau = lau.to_lower()
	if wallet != "":
		_forged[wallet] = forged_lau
	_save_local()


## The forged LAU, checked: still this wallet's (else forgotten; none remembered → this wallet's newest LAU, looked up
## once), and whether it has its username yet (LAU.Username(): a revert is "none"; an RPC failure is null).
func _check_forged() -> void:
	if forged_lau == "" and not _looked_up.has(wallet):
		_looked_up[wallet] = true
		var f: Dictionary = await LauFinder.find(wallet)
		var laus: Array = f.get("laus", []) if f.get("ok", false) else []
		if not laus.is_empty():
			forged_lau = String(laus[-1].get("address", "")).to_lower()  # the newest it owns
	if forged_lau == "":
		forged_named = false
		return
	var own: Dictionary = await Chain.rpc.call_decoded(forged_lau, "owner(address)", [wallet], ["bool"])
	if own["ok"] and not bool(own["values"][0]):
		print("[Session] the remembered LAU %s is not this wallet's: forgotten" % forged_lau)
		forged_lau = ""
		forged_named = false
		_forged.erase(wallet)
		_save_local()
		return
	if own["ok"] and not _forged.has(wallet):
		_forged[wallet] = forged_lau
		_save_local()
	var u: Dictionary = await Chain.rpc.call_decoded(forged_lau, "Username()", [], ["string"])
	if u["ok"]:
		forged_username = String(u["values"][0])
		forged_named = forged_username != ""
	elif String(u.get("kind", "")) == "revert":
		forged_username = ""
		forged_named = false
	else:
		forged_named = null


func _load_local() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LOCAL_PATH) == OK:
		_legacy_forged = String(cfg.get_value("identity", "forged_lau", "")).to_lower()
		for w in (cfg.get_section_keys("forged") if cfg.has_section("forged") else PackedStringArray()):
			_forged[String(w)] = String(cfg.get_value("forged", w, ""))


func _save_local() -> void:
	var cfg := ConfigFile.new()
	cfg.load(LOCAL_PATH)  # keep the other sections (head and body picks, leads)
	cfg.set_value("identity", "forged_lau", "")  # the old machine-wide key: per wallet now
	_legacy_forged = ""
	if cfg.has_section("forged"):
		cfg.erase_section("forged")
	for w in _forged:
		if String(_forged[w]) != "":
			cfg.set_value("forged", w, String(_forged[w]))
	cfg.save(LOCAL_PATH)


## Leads gained/lost since the last time this wallet was read on this machine.
func _compare_leads(block: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(LOCAL_PATH)
	var prev: Array = cfg.get_value("leads", wallet, [])
	var lost: Array = prev.filter(func(a): return not leading.has(a))
	var gained: Array = leading.filter(func(a): return not prev.has(a))
	cfg.set_value("leads", wallet, leading.duplicate())
	cfg.save(LOCAL_PATH)
	if cfg.has_section_key("leads_seen", wallet) and (not lost.is_empty() or not gained.is_empty()):
		lead_changed.emit(lost, gained, block)
	cfg.set_value("leads_seen", wallet, true)
	cfg.save(LOCAL_PATH)


func _read_bars(ps: PlayerState) -> void:
	var all: Array = Registry.all()
	var calls: Array = []
	for q in all:
		calls.append(Multicall.make_call(ps.yue, "Bar(address)", [q["address"]]))
	var res: Array = await Chain.multicall.run(calls, "", ps.block)
	var found := {}
	for i in all.size():
		var v = Multicall.value(res[i], ["uint256", "uint256"])
		if v == null:
			continue
		var hb := BigInt.from_hex(v[0])
		var eb := BigInt.from_hex(v[1])
		if not BigInt.is_zero(hb) or not BigInt.is_zero(eb):
			found[String(all[i]["address"])] = [hb, eb]
	bars = found
	bars_block = ps.block
	# Leading: compare with every known player's Hypobar at each of these (cap 25).
	var lead: Array = []
	var crowned := {}
	var targets: Array = found.keys().slice(0, 25)
	var others: Array = Players.all().filter(func(p): return p["wallet"] != wallet)
	if not targets.is_empty() and not others.is_empty():
		var c2: Array = []
		for t in targets:
			for o in others:
				c2.append(Multicall.make_call(o["yue"], "Bar(address)", [t]))
		var r2: Array = await Chain.multicall.run(c2, "", ps.block)
		for ti in targets.size():
			var mine: PackedInt64Array = found[targets[ti]][0]
			var best := true
			var runner = PackedInt64Array()  # the runner-up's Hypobar (WP 21.6); null when any read failed
			var runner_w := ""
			for oi in others.size():
				var v2 = Multicall.value(r2[ti * others.size() + oi], ["uint256", "uint256"])
				if v2 == null:
					runner = null
					continue
				var ob := BigInt.from_hex(v2[0])
				if BigInt.cmp(ob, mine) > 0:
					best = false
					break
				if runner != null and BigInt.cmp(ob, runner) > 0:
					runner = ob
					runner_w = String(others[oi]["wallet"])
			if best and not BigInt.is_zero(mine):
				lead.append(targets[ti])
				crowned[targets[ti]] = {"mine": mine, "runner": runner, "runner_wallet": runner_w if runner != null else ""}
	leading = lead
	crowns = crowned
	ladder_rank = -1
	ladder_ok = false
	var lr: Dictionary = await Chain.site.leaders("hypobar", 100)
	if lr.get("ok", false) and lr["data"] is Array:
		ladder_ok = true
		for i in lr["data"].size():
			if String(lr["data"][i].get("address", "")).to_lower() == wallet:
				ladder_rank = i + 1
				break
