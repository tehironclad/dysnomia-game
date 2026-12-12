extends SceneTree
## The launch-day smoke (Phase 14.4, LEARNINGS §81). READ-ONLY: every step is an eth_call from a ready wallet (tx.origin
## matters), so nothing is signed or sent. Run it when the deployer's nonce moves past 712 and World watch reads "live":
##   godot --headless --path . -s res://tools/world_launch_smoke.gd [-- --wallet=0x… --qing=0x… --out=<abs json>
##        --world=0x… --war=0x…]
##   … -- --check-override   (today: the one-call sequence keeps state (Bar, Su, Bar), and the noop step's state override on META.Beat at Phobos: the node must take
##                            overrides and the LAU's Fomalhaute slot must be right, so Beat must turn into Panic 0x12)
## --world/--war are for an address World watch has not reached yet; the tool still checks its wiring (Cheon/Meta/Map, and
## WAR.World()) and stops if it is not wired to the real system. It answers WorldRules' open points (LaunchSmoke):
##   order (from an OutOfRange revert), push (Code then Bun/Buzz/Tail in ONE Multicall3 call), mark (Code then Faa ×3 with
##   H2O between), noop (Code with Fomalhaute's storage emptied by a state override, so the LAU holds 0). The answers go into WorldRules.LAUNCH by hand,
##   with this run's block, after a person has read them.
## Before launch it prints World watch's headline and exits 0: nothing to smoke.
## WP 14.7: it reads the WORLD's Type() (Maria's "WORLD" or the launch kit's "EWORLD", believed only as the reviewed build),
## then reads VITUS/H2O where that flavour mints them (wallet and/or YUE) and land credit under its coder (YUE or wallet);
## ladder positions count from 1.

var _w := "0x18f621662d6a1f23700ea32d146b32195dc33111"  # all four wheels on (LEARNINGS §81 live sample)
var _q := ""
var _out := ""
var _world := ""
var _war := ""
var _check_override := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wallet="):
			_w = a.substr(9).to_lower()
		elif a.begins_with("--qing="):
			_q = a.substr(7).to_lower()
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--world="):
			_world = a.substr(8).to_lower()
		elif a.begins_with("--war="):
			_war = a.substr(6).to_lower()
		elif a == "--check-override":
			_check_override = true
	_run.call_deferred()


func _addr(res: Dictionary):
	var v = load("res://scripts/chain/multicall.gd").value(res, ["address"])
	return String(v[0]).to_lower() if v != null else ""


func _uint(res: Dictionary):
	var v = load("res://scripts/chain/multicall.gd").value(res, ["uint256"])
	return String(v[0]) if v != null else null


## One eth_call of Multicall3.aggregate3: the calls run in order in one EVM call, so each sees the last one's state.
func _sequence(calls: Array, block: int) -> Array:
	var mc = load("res://scripts/chain/multicall.gd")
	var chain = root.get_node("Chain")
	var r: Dictionary = await chain.rpc.eth_call(load("res://scripts/chain/contracts.gd").MULTICALL3, mc.encode(calls), _w, block)
	if not r["ok"]:
		return []
	return mc.decode(r["result"])


func _run() -> void:
	var C = load("res://scripts/chain/contracts.gd")
	var mc = load("res://scripts/chain/multicall.gd")
	var abi = load("res://scripts/chain/abi.gd")
	var bi = load("res://scripts/chain/bigint.gd")
	var LS = load("res://scripts/state/launch_smoke.gd")
	var chain = root.get_node("Chain")
	if _check_override:
		await _override_check()
		return
	var world_watch = root.get_node("World")
	await world_watch.check()
	print(world_watch.headline())
	if _world == "":
		_world = world_watch.address_of("WORLD")
	if _war == "":
		_war = world_watch.address_of("WAR")
	if _world == "":
		print("Nothing to smoke: no wired WORLD (pass --world=0x… once one exists).")
		quit(0)
		return
	var head: int = await chain.refresh_head()
	var report := {"block": head, "world": _world, "war": _war, "wallet": _w}
	# Wiring, read from the addresses themselves.
	var wire: Array = await chain.multicall.run([mc.make_call(_world, "Cheon()"), mc.make_call(_world, "Meta()"),
		mc.make_call(_world, "Map()"), mc.make_call(_world, "Vitus()")] + ([mc.make_call(_war, "World()"), mc.make_call(_war, "Water()")] if _war != "" else [])
		+ [mc.make_call(_world, "Type()")], "", head)
	var wired: bool = _addr(wire[0]) == C.CHEON and _addr(wire[1]) == C.META and _addr(wire[2]) == C.MAP
	var vitus := String(_addr(wire[3]))
	var water := String(_addr(wire[5])) if _war != "" else ""
	print("wiring  Cheon %s · Meta %s · Map %s  → %s; VITUS %s" % [_addr(wire[0]), _addr(wire[1]), _addr(wire[2]), "wired" if wired else "NOT WIRED", vitus])
	if not wired:
		print("Stop: this WORLD is not wired to CHEON/META/MAP. Nothing more is read.")
		quit(1)
		return
	# WP 14.7: which WORLD this is. "EWORLD" = the launch kit's copy, believed only as the reviewed build.
	var WF = load("res://scripts/state/world_flavour.gd")
	var ty = mc.value(wire[wire.size() - 1], ["string"])
	var flavour: String = WF.of_type(String(ty[0])) if ty != null else ""
	if flavour == "":
		flavour = WF.OFFICIAL
	if flavour == WF.ENTROPY:
		var code: Dictionary = await chain.rpc.get_code(_world, head)
		if not code.get("ok", false) or not WF.code_ok("WORLD", String(code["result"])):
			print("Stop: this WORLD names itself EWORLD but its code is not the reviewed build. Nothing more is read.")
			quit(1)
			return
	report["flavour"] = flavour
	print("flavour %s · %s" % [flavour, WF.label(flavour)])
	if _war != "" and _addr(wire[4]) != _world:
		print("WAR.World() is %s, not this WORLD: the raid steps are skipped." % _addr(wire[4]))
		_war = ""
	# The player and the QING.
	var ps = await load("res://scripts/state/player_state.gd").read(_w)
	if not ps.ok or ps.yue == "":
		print("The wallet has no YUE (or could not be read): pass a ready wallet with --wallet=.")
		quit(1)
		return
	var reg = root.get_node("Registry")
	if reg.count() == 0:
		await reg.catch_up()
	if _q == "":
		_q = C.PHOBOS_QING
	var t: Dictionary = reg.get_territory(_q)
	if t.is_empty():
		print("Unknown QING %s." % _q)
		quit(1)
		return
	var lat_w: String = bi.word_to_signed_hex(String(t.get("lat_word", "")))
	var lon_w: String = bi.word_to_signed_hex(String(t.get("lon_word", "")))
	print("wallet %s · YUE %s · QING %s (%s) at block %d" % [_w, ps.yue, t.get("name", "—"), _q, head])
	# 1. order: a far cell reverts OutOfRange with the contract's own centre.
	var far: Dictionary = await chain.rpc.eth_call(_world, abi.encode_call("Code(int256,int256,address)", ["0x0", "0x0", _q]), _w, head)
	var rev: Dictionary = far.get("revert", {}) if not far["ok"] else {"name": "", "message": "the far Code did not revert"}
	var order: Dictionary = LS.order(rev, lat_w, lon_w)
	report["order"] = order
	print("order   %s  · %s" % [order["answer"] if order["answer"] != "" else "—", order["why"]])
	var c: Array = LS.centre_args(String(order["answer"]), lat_w, lon_w)
	# 2. push: Code at the centre, then the ledger, in one call. WP 14.7: VITUS may land in the wallet or the YUE (the
	# holder whose balance moved is the one read), credit is keyed by the flavour's coder, the ladder starts at 1.
	var holders: Array = WF.holders(flavour, _w, ps.yue)
	var coder: String = WF.coder(flavour, _w, ps.yue)
	var nh := holders.size()
	var steps: Array = holders.map(func(h): return mc.make_call(vitus, "balanceOf(address)", [h])) + [
		mc.make_call(_world, "Code(int256,int256,address)", [c[0], c[1], _q]),
		mc.make_call(_world, "Bun(int256,int256,address)", [c[0], c[1], _q]),
		mc.make_call(_world, "Buzz(int256,address,address)", [c[0], coder, _q]),
		mc.make_call(_world, "Tail(address,uint256)", [_q, "0x1"]),
	] + holders.map(func(h): return mc.make_call(vitus, "balanceOf(address)", [h]))
	var seq: Array = await _sequence(steps, head)
	var push: Dictionary
	if seq.size() < steps.size():
		push = {"answer": "", "why": "the sequence did not run (RPC)"}
	elif not seq[nh]["ok"]:
		push = LS.push({"ok": false, "why": abi.decode_revert(seq[nh]["data"])["message"]})
	else:
		var hi := 0
		for k in nh:
			if _uint(seq[k]) != _uint(seq[nh + 4 + k]):
				hi = k
		report["vitus_to"] = holders[hi]
		push = LS.push({"ok": true, "vitus_before": _uint(seq[hi]), "bun": _uint(seq[nh + 1]), "buzz": _uint(seq[nh + 2]),
			"tail0": _uint(seq[nh + 3]), "vitus_after": _uint(seq[nh + 4 + hi])})
		print("vitus   minted to %s (%s)" % [holders[hi], "your wallet" if holders[hi] == _w else "your YUE"])
	report["push"] = push
	print("push    %s  · %s" % [push["answer"] if push["answer"] != "" else "—", push["why"]])
	# 3. mark: Code (a creator at position 0), then Faa three times with H2O between.
	if _war != "" and water != "":
		var hold: String = String(report.get("vitus_to", holders[0]))  # H2O goes where VITUS went (the same flavour's rule)
		var calls: Array = [mc.make_call(_world, "Code(int256,int256,address)", [c[0], c[1], _q]), mc.make_call(water, "balanceOf(address)", [hold])]
		for i in 3:
			calls.append(mc.make_call(_war, "Faa(address,uint256)", [_q, "0x1"]))
			calls.append(mc.make_call(water, "balanceOf(address)", [hold]))
		var s2: Array = await _sequence(calls, head)
		var waats: Array = []
		var h2o: Array = []
		if s2.size() == calls.size():
			h2o.append(_uint(s2[1]))
			for i in 3:
				waats.append(_uint(s2[2 + i * 2]))
				h2o.append(_uint(s2[3 + i * 2]))
		var mark: Dictionary = LS.mark(waats if not waats.has(null) else [], h2o if not h2o.has(null) else [])
		report["mark"] = mark
		print("mark    %s  · %s" % [mark["answer"] if mark["answer"] != "" else "—", mark["why"]])
	else:
		print("mark    —  · no wired WAR")
	# 4. noop: the same Code with Fomalhaute's storage emptied for the call (so the LAU holds 0; nothing changes on chain).
	# The public node will not set one slot to 0 through stateDiff (it rejects a 32-byte value with leading zero
	# digits), so the whole storage is replaced by {} for this call: every Fomalhaute balance reads 0.
	var over := {C.FOMALHAUTE: {"state": {}}}
	var tx := {"from": _w, "to": _world, "data": abi.encode_call("Code(int256,int256,address)", [c[0], c[1], _q])}
	var r0: Dictionary = await chain.rpc.request("eth_call", [tx, "0x%x" % head, over])
	var noop: Dictionary
	if r0.get("ok", false):
		noop = LS.noop(true, {})
	elif r0.get("kind") == "revert":
		noop = LS.noop(false, r0.get("revert", {}))
	else:
		noop = {"answer": "", "why": "the override call did not run (the node may not take state overrides): %s" % str(r0.get("error", r0))}
	report["noop"] = noop
	print("noop    %s  · %s" % [noop["answer"] if noop["answer"] != "" else "—", noop["why"]])
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
		print("written %s" % _out)
	# WP 6.3: the line to paste into scripts/state/world_rules.gd once a person has read the answers above. An answer
	# that is "—" stays "" (and an order other than registry/swapped keeps Code off: WorldMoves.gate).
	var launch_line := 'const LAUNCH := {"block": %d, "order": "%s", "push": "%s", "mark": "%s", "noop": "%s"}' % [head,
		String(report.get("order", {}).get("answer", "")), String(report.get("push", {}).get("answer", "")),
		String(report.get("mark", {}).get("answer", "")), String(report.get("noop", {}).get("answer", ""))]
	print("paste   " + launch_line)
	print("Read these, then set WorldRules.LAUNCH with this block (%d): the line above. Nothing was sent." % head)
	quit(0)


## Today's check of step 4's machinery: Beat at Phobos from the wallet, plain and with Fomalhaute's storage emptied.
func _override_check() -> void:
	var C = load("res://scripts/chain/contracts.gd")
	var abi = load("res://scripts/chain/abi.gd")
	var LS = load("res://scripts/state/launch_smoke.gd")
	var chain = root.get_node("Chain")
	var head: int = await chain.refresh_head()
	var ps = await load("res://scripts/state/player_state.gd").read(_w)
	if not ps.ok or ps.lau == "":
		print("The wallet has no LAU (or could not be read).")
		quit(1)
		return
	var tx := {"from": _w, "to": C.META, "data": abi.encode_call("Beat(uint256)", [C.PHOBOS_WAAT])}
	var plain: Dictionary = await chain.rpc.request("eth_call", [tx, "0x%x" % head])
	var over := {C.FOMALHAUTE: {"state": {}}}
	var zero: Dictionary = await chain.rpc.request("eth_call", [tx, "0x%x" % head, over])
	print("block %d · wallet %s · LAU %s" % [head, _w, ps.lau])
	print("Beat plain          %s" % ("ok" if plain.get("ok", false) else str(plain.get("revert", plain.get("error", {})).get("message", "—"))))
	print("Beat, Fomalhaute 0  %s" % ("ok" if zero.get("ok", false) else str(zero.get("revert", zero.get("error", {})).get("message", "—"))))
	var good: bool = plain.get("ok", false) and zero.get("kind", "") == "revert" and String(zero["revert"].get("name", "")) == "Panic"
	print("override machinery: %s" % ("works (the node takes the override; Beat panics without Fomalhaute)" if good else "NOT confirmed"))
	# Steps 2–3's machinery: one aggregate3 call keeps state between its calls (Bar, Su, Bar: the bars grow).
	var mc = load("res://scripts/chain/multicall.gd")
	var seq: Array = await _sequence([mc.make_call(ps.yue, "Bar(address)", [C.PHOBOS_QING]),
		mc.make_call(C.CHEON, "Su(address)", [C.PHOBOS_QING]), mc.make_call(ps.yue, "Bar(address)", [C.PHOBOS_QING])], head)
	var b0 = mc.value(seq[0], ["uint256", "uint256"]) if seq.size() == 3 else null
	var b1 = mc.value(seq[2], ["uint256", "uint256"]) if seq.size() == 3 else null
	var grew: bool = b0 != null and b1 != null and seq[1]["ok"] and load("res://scripts/chain/bigint.gd").cmp(
		load("res://scripts/chain/bigint.gd").from_hex(b1[0]), load("res://scripts/chain/bigint.gd").from_hex(b0[0])) > 0
	print("sequence machinery: %s" % (("works (Hypobar %s → %s inside one call)" % [b0[0], b1[0]]) if grew else "NOT confirmed"))
	quit(0 if good and grew else 1)
