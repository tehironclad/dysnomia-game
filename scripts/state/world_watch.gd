extends Node
## Autoload "World" (WP 6.1): is WORLD deployed? Read from the chain only.
##
## Every Dysnomia core contract came from one EOA, the deployer. A contract an
## EOA creates lands at keccak256(rlp([sender, nonce])), so its next addresses
## are known in advance (assets/data/deployer_creates.json, made with the
## site's keccak by tools/golden/creates.js). Each check, pinned to one block:
##   1. the deployer's nonce; 712 = nothing new since 2026-10-15;
##   2. for each nonce used past the baseline: code at that CREATE address?
##   3. code → classified by its dispatcher's PUSH4 selectors (WORLD needs
##      Code(int256,int256,address) + Vitus(); WAR Faa + Water(); GWAT Gwat + War());
##   4. a WORLD is "wired" only if Cheon()/Meta()/Map() return the real CHEON,
##      META and MAP. Only then does the status read "live".
## The site's /api/world-watch is shown beside it as corroboration, never as proof.
## WP 14.7 (LEARNINGS §167): WORLD may instead be the launch kit's own copy, Entropy World (WorldFlavour), which any wallet
## can deploy: with no WORLD from the deployer, the addresses pinned in assets/data/world_launch.json are read, and each
## is believed only if its runtime code is exactly the reviewed build (WorldFlavour.code_ok) and it is wired (WORLD to
## CHEON/META/MAP, WAR to that WORLD, GWAT to that WAR). Every WORLD's Type() names its flavour ("WORLD" | "EWORLD").
##
## status: "unknown" | "latent" | "stirring" (the deployer moved, no WORLD code)
##         | "unverified" (WORLD-shaped code that is not wired to the system) | "live"

signal changed
signal launched(addresses: Dictionary)

const CHECK_S := 600.0
const CREATES_PATH := "res://assets/data/deployer_creates.json"
const KINDS := {
	"WORLD": ["Code(int256,int256,address)", "Vitus()"],
	"WAR": ["Faa(address,uint256)", "Water()"],
	"GWAT": ["Gwat(address,uint256)", "War()"],
}

var status := "unknown"
var flavour := ""            ## WorldFlavour.OFFICIAL | ENTROPY of the WORLD found ("" none)
var nonce: Fact = Fact.loading("eth_getTransactionCount(deployer)")
var site: Fact = Fact.loading("site /api/world-watch")
var block := -1
## kind → {address, nonce, wired: bool|null, points: {}} verified on-chain.
var found := {}
var evidence: PackedStringArray = []
var checking := false
var _creates := {}
var _table_to := -1


var _timer: Timer


func _ready() -> void:
	_load_creates()


## Starts watching (the front door and territories call this; autoloads do no
## network on their own, so tests and tools stay offline).
func start() -> void:
	if _timer != null:
		return
	_timer = Timer.new()
	_timer.wait_time = CHECK_S
	_timer.timeout.connect(check)
	add_child(_timer)
	_timer.start()
	check()


func _load_creates() -> void:
	var f := FileAccess.open(CREATES_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		_creates = d.get("creates", {})
		_table_to = int(d.get("to", -1))


func is_live() -> bool:
	return status == "live"


## The verified address of a kind ("" unless found on-chain and, for WORLD and WAR, wired: WORLD to CHEON/META/MAP,
## WAR's World() to that WORLD).
func address_of(kind: String) -> String:
	if not found.has(kind):
		return ""
	if (kind == "WORLD" or kind == "WAR") and found[kind].get("wired") != true:
		return ""
	if found[kind].get("pinned", false) and (found[kind].get("code") != true or found[kind].get("wired") != true):
		return ""  # a pinned contract counts only as the reviewed build, wired (GWAT to its WAR too)
	return String(found[kind]["address"])


## The block the pinned Entropy World was created at (the claims index starts there); -1 unknown.
func deployed_block() -> int:
	return int(found.get("WORLD", {}).get("block", -1)) if found.get("WORLD", {}).get("pinned", false) else -1


## Pure: which WORLD-family class a runtime bytecode is ("" if none).
static func classify(code_hex: String) -> String:
	var hex := code_hex.to_lower()
	if hex.length() <= 2:
		return ""
	for kind in KINDS:
		var all := true
		for sig in KINDS[kind]:
			if not hex.contains("63" + Contracts.selector(sig).substr(2)):
				all = false
				break
		if all:
			return kind
	return ""


func check() -> void:
	if checking:
		return
	checking = true
	var was_live := is_live()
	var head := await Chain.refresh_head()
	if head < 0:
		_finish("unknown", ["the chain head could not be read"], was_live)
		return
	block = head
	var nr := await Chain.rpc.get_transaction_count(Contracts.DYSNOMIA_DEPLOYER, head)
	if not nr["ok"]:
		nonce = Fact.unavailable(nonce.source, "read failed")
		_finish("unknown", ["the deployer's nonce could not be read"], was_live)
		await _read_site()
		return
	var n := String(nr["result"]).hex_to_int()
	nonce = Fact.ok(n, "eth_getTransactionCount(%s)" % Contracts.DYSNOMIA_DEPLOYER, head)
	var ev: PackedStringArray = ["Deployer %s nonce %d at block %d (baseline %d)." % [Contracts.DYSNOMIA_DEPLOYER, n, head, Contracts.DEPLOYER_NONCE_BASELINE]]
	var new_found := {}
	var unread := 0
	for k in range(Contracts.DEPLOYER_NONCE_BASELINE, n):
		var addr := String(_creates.get(str(k), ""))
		if addr == "":
			ev.append("Nonce %d is beyond the shipped CREATE table (to %d): regenerate it (tools/golden/creates.js)." % [k, _table_to])
			unread += 1
			continue
		var cr := await Chain.rpc.get_code(addr, head)
		if not cr["ok"]:
			ev.append("Nonce %d → %s: code unreadable (retry next check)." % [k, addr])
			unread += 1
			continue
		var code := String(cr["result"])
		if code.length() <= 2:
			ev.append("Nonce %d → %s: no code (a plain transaction)." % [k, addr])
			continue
		var kind := classify(code)
		ev.append("Nonce %d → %s: contract, %s." % [k, addr, ("classified " + kind) if kind != "" else "not WORLD-family"])
		if kind != "" and not new_found.has(kind):
			new_found[kind] = {"address": addr, "nonce": k, "wired": null, "points": {}}
	if not new_found.has("WORLD"):
		await _inspect_pinned(new_found, head, ev)  # WP 14.7: the launch kit's copy, if one is pinned
	else:
		await _inspect_world(new_found["WORLD"], head)
		ev.append("WORLD Cheon/Meta/Map → %s" % ("the real CHEON, META, MAP (wired)" if new_found["WORLD"]["wired"] == true else "NOT the live system (unverified)"))
		if new_found.has("WAR"):
			await _inspect_war(new_found["WAR"], String(new_found["WORLD"]["address"]), head)
			ev.append("WAR World() → %s; Water() (H2O) %s" % ["this WORLD (wired)" if new_found["WAR"]["wired"] == true else "not this WORLD (unverified)",
				String(new_found["WAR"]["points"].get("h2o", "")) if String(new_found["WAR"]["points"].get("h2o", "")) != "" else "—"])
	found = new_found
	flavour = String(found.get("WORLD", {}).get("flavour", ""))
	var st := "latent"
	if n > Contracts.DEPLOYER_NONCE_BASELINE:
		st = "stirring"
	if found.has("WORLD"):
		var w: Dictionary = found["WORLD"]
		st = "live" if w["wired"] == true and (not w.get("pinned", false) or w.get("code") == true) else "unverified"
	elif unread > 0 and n > Contracts.DEPLOYER_NONCE_BASELINE:
		st = "unknown"
	await _read_site()
	_finish(st, ev, was_live)


func _inspect_world(w: Dictionary, head: int) -> void:
	var a: String = w["address"]
	var res: Array = await Chain.multicall.run([
		Multicall.make_call(a, "Cheon()"), Multicall.make_call(a, "Meta()"),
		Multicall.make_call(a, "Map()"), Multicall.make_call(a, "Vitus()"), Multicall.make_call(a, "Type()")], "", head)
	var pts := {}
	var keys := ["cheon", "meta", "map", "vitus"]
	for i in 4:
		var v = Multicall.value(res[i], ["address"]) if i < res.size() else null
		pts[keys[i]] = String(v[0]).to_lower() if v != null else ""
	w["points"] = pts
	var ty = Multicall.value(res[4], ["string"]) if res.size() > 4 else null
	var fl := WorldFlavour.of_type(String(ty[0])) if ty != null else ""
	if fl != "":
		w["flavour"] = fl
	elif not w.has("flavour"):
		w["flavour"] = WorldFlavour.OFFICIAL  # Maria's published WORLD names no Type(); the deployer's is hers
	if pts["cheon"] == "" or pts["meta"] == "" or pts["map"] == "":
		w["wired"] = null
	else:
		w["wired"] = pts["cheon"] == Contracts.CHEON and pts["meta"] == Contracts.META and pts["map"] == Contracts.MAP


## WAR (WP 6.3): World() must be the wired WORLD; Water() is the H2O a raid mints. points: {world, h2o}.
func _inspect_war(w: Dictionary, world: String, head: int) -> void:
	var a: String = w["address"]
	var res: Array = await Chain.multicall.run([Multicall.make_call(a, "World()"), Multicall.make_call(a, "Water()")], "", head)
	var pts := {}
	var keys := ["world", "h2o"]
	for i in 2:
		var v = Multicall.value(res[i], ["address"]) if i < res.size() else null
		pts[keys[i]] = String(v[0]).to_lower() if v != null else ""
	w["points"] = pts
	w["wired"] = null if pts["world"] == "" else pts["world"] == world.to_lower()


## WP 14.7: the launch kit's copy at the pinned addresses. Each counts only as the reviewed build (code hash) and wired.
func _inspect_pinned(new_found: Dictionary, head: int, ev: PackedStringArray) -> void:
	var pin := WorldFlavour.load_pin()
	if pin["world"] == "":
		return
	for kind in ["WORLD", "WAR", "GWAT"]:
		var a := String(pin[kind.to_lower()])
		if a == "":
			continue
		var cr := await Chain.rpc.get_code(a, head)
		if not cr["ok"]:
			ev.append("Pinned %s %s: code unreadable (retry next check)." % [kind, a])
			continue
		var ok := WorldFlavour.code_ok(kind, String(cr["result"]))
		ev.append("Pinned %s %s: %s." % [kind, a, "the reviewed Entropy build (code hash matches)" if ok else "NOT the reviewed build: not trusted"])
		new_found[kind] = {"address": a, "nonce": -1, "wired": null if ok else false, "points": {}, "code": ok,
			"flavour": WorldFlavour.ENTROPY, "pinned": true, "block": int(pin["block"])}
	if new_found.has("WORLD") and new_found["WORLD"]["code"] == true:
		await _inspect_world(new_found["WORLD"], head)
		if String(new_found["WORLD"].get("flavour", "")) != WorldFlavour.ENTROPY:
			new_found["WORLD"]["wired"] = false  # the reviewed build names itself EWORLD; anything else is not it
		ev.append("Entropy World Cheon/Meta/Map → %s" % ("the real CHEON, META, MAP (wired)" if new_found["WORLD"]["wired"] == true else "NOT the live system (unverified)"))
		if new_found.has("WAR") and new_found["WAR"]["code"] == true:
			await _inspect_war(new_found["WAR"], String(new_found["WORLD"]["address"]), head)
			ev.append("eWAR World() → %s" % ("this eWORLD (wired)" if new_found["WAR"]["wired"] == true else "not this eWORLD (unverified)"))
		if new_found.has("GWAT") and new_found["GWAT"]["code"] == true and new_found.has("WAR"):
			var res: Array = await Chain.multicall.run([Multicall.make_call(String(new_found["GWAT"]["address"]), "War()")], "", head)
			var v = Multicall.value(res[0], ["address"]) if not res.is_empty() else null
			new_found["GWAT"]["wired"] = null if v == null else String(v[0]).to_lower() == String(new_found["WAR"]["address"])
			ev.append("eGWAT War() → %s" % ("this eWAR (wired)" if new_found["GWAT"]["wired"] == true else "not this eWAR (unverified)"))


## The address a WORLD-family contract named at a point (WORLD: cheon, meta, map, vitus; WAR: world, h2o); "" unknown.
func point(kind: String, key: String) -> String:
	if address_of(kind) == "":
		return ""
	return String(found[kind].get("points", {}).get(key, ""))


func _read_site() -> void:
	var r: Dictionary = await Chain.site.world_watch()
	if r["ok"]:
		site = Fact.ok(String(r["data"].get("status", "?")), "site /api/world-watch (corroboration only)")
	else:
		site = Fact.unavailable(site.source, String(r.get("error", "")))


func _finish(st: String, ev: PackedStringArray, was_live: bool) -> void:
	status = st
	evidence = ev
	checking = false
	changed.emit()
	if is_live() and not was_live:
		launched.emit({"WORLD": address_of("WORLD"), "WAR": address_of("WAR"), "GWAT": address_of("GWAT")})


func headline() -> String:
	match status:
		"latent": return "WORLD: not deployed (deployer nonce %s, block %d)" % [nonce.display(), block]
		"stirring": return "WORLD: the deployer moved (nonce %s) but no WORLD code yet (block %d)" % [nonce.display(), block]
		"unverified":
			if found["WORLD"].get("pinned", false):
				return "The pinned Entropy World at %s is not the reviewed build wired to CHEON/META/MAP: not trusted" % found["WORLD"]["address"]
			return "WORLD-shaped code at %s, NOT wired to CHEON/META/MAP: not trusted" % found["WORLD"]["address"]
		"live":
			if flavour == WorldFlavour.ENTROPY:
				return "ENTROPY WORLD (eWORLD) LIVE at %s: the launch kit's copy, not Maria's WORLD (reviewed code, wired; block %d)" % [address_of("WORLD"), block]
			return "WORLD LIVE at %s (verified on-chain at block %d)" % [address_of("WORLD"), block]
	return "WORLD: unknown (—)"
