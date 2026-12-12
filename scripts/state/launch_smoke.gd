class_name LaunchSmoke
extends RefCounted
## The launch-day smoke (Phase 14.4, LEARNINGS §81). Pure verdicts on what tools/world_launch_smoke.gd reads from the
## real WORLD and WAR, all by eth_call (nothing is sent). They answer WorldRules' open points:
##   order  which registry word is Code's Latitude: read from an OutOfRange revert, which carries the contract's own
##          (QingLatitude, QingLongitude) for the QING.
##   push   whether one Code leaves the ledger as WorldRules.apply reads it: in ONE Multicall3 call from the wallet,
##          Code at the centre then Bun/Buzz/Tail: Bun = your Hypobar, Buzz(lat, coder, QING) = Tail(QING, 1) = Deimos (positions count from 1, WP 14.7).
##   mark   whether WAR.Faa stores a high-water mark: in one call, Code (so there is a creator at position 1) then Faa
##          three times with H2O.balanceOf(YUE) between; a mint on a roll not above an earlier roll = no store.
##   noop   what Code does at roll 0: the same Code with Fomalhaute's storage emptied by a state override (the public node
##          rejects a zero slot value through stateDiff, so the tool sends {state: {}}). Beat divides
##          by Chao, so it panics (the call reverts, gas only) unless WORLD guards it (then it returns silently).
## Each verdict: {answer: String ("" = not settled), why: String}.


static func _sig(v) -> Array:
	var p := BigInt.from_signed(v)
	var m: PackedInt64Array = p[1]
	return [bool(p[0]) and not BigInt.is_zero(m), m]


## Pure: do two signed values (int, "-0x…", "0x…", "123") hold the same number?
static func same_signed(a, b) -> bool:
	var x := _sig(a)
	var y := _sig(b)
	return x[0] == y[0] and BigInt.cmp(x[1], y[1]) == 0


## Pure: Code's argument order. revert = Abi.decode_revert of a far Code; lat_word/lon_word = the registry's words for
## the QING (signed hex, as CoreActions.code_call reads them).
##   "registry": Code(lat_word, lon_word)   "swapped": Code(lon_word, lat_word)
static func order(revert: Dictionary, lat_word: String, lon_word: String) -> Dictionary:
	if String(revert.get("name", "")) != "OutOfRange":
		return {"answer": "", "why": "the far Code did not revert OutOfRange (%s): order not settled" % String(revert.get("message", "—"))}
	var args: Array = revert.get("args", [])
	if args.size() < 2:
		return {"answer": "", "why": "OutOfRange without its arguments"}
	if same_signed(args[0], lat_word) and same_signed(args[1], lon_word):
		return {"answer": "registry", "why": "OutOfRange names (lat_word, lon_word): Code(lat_word, lon_word)"}
	if same_signed(args[0], lon_word) and same_signed(args[1], lat_word):
		return {"answer": "swapped", "why": "OutOfRange names (lon_word, lat_word): Code(lon_word, lat_word)"}
	return {"answer": "", "why": "OutOfRange names a centre that is neither order of the registry's words: re-read the Compliment"}


## Pure: the centre cell's arguments for an order ("" = unconfirmed: the order CoreActions.code_call has always used).
static func centre_args(order_answer: String, lat_word: String, lon_word: String) -> Array:
	if order_answer == "registry":
		return [lat_word, lon_word]
	return [lon_word, lat_word]


## Pure: the ledger after one Code. r: {ok: bool (Code ran), vitus_before, vitus_after, bun, buzz, tail0, hypobar, deimos}
## (BigInts or hex; hypobar/deimos from the Su/Beat simulated in the same block, may be absent).
static func push(r: Dictionary) -> Dictionary:
	if not bool(r.get("ok", false)):
		return {"answer": "", "why": "Code did not run: " + String(r.get("why", "—"))}
	var bun := BigInt.coerce(r.get("bun", "0x0"))
	if BigInt.is_zero(bun):
		return {"answer": "", "why": "the centre's Bun stayed 0: Code did not take it (roll 0, or a roll below it)"}
	var buzz := BigInt.coerce(r.get("buzz", "0x0"))
	var tail0 := BigInt.coerce(r.get("tail0", "0x0"))
	var lines: PackedStringArray = []
	var vb := BigInt.coerce(r.get("vitus_before", "0x0"))
	var va := BigInt.coerce(r.get("vitus_after", "0x0"))
	lines.append("VITUS +%s" % BigInt.to_decimal(BigInt.sub(va, vb)) if BigInt.cmp(va, vb) >= 0 else "VITUS fell")
	if BigInt.cmp(buzz, tail0) != 0:
		return {"answer": "differs", "why": "Tail(QING, 1) %s ≠ Buzz %s: the ladder is not as WorldRules reads it (%s)" % [
			BigInt.to_decimal(tail0), BigInt.to_decimal(buzz), ", ".join(lines)]}
	if r.has("deimos") and BigInt.cmp(buzz, BigInt.coerce(r["deimos"])) != 0:
		lines.append("Buzz %s ≠ the simulated Deimos %s (Beat ran again inside Code)" % [BigInt.to_decimal(buzz), BigInt.to_decimal(BigInt.coerce(r["deimos"]))])
	return {"answer": "as-read", "why": "Bun %s, Buzz = Tail(QING, 1) = %s; %s" % [BigInt.to_decimal(bun), BigInt.to_decimal(buzz), ", ".join(lines)]}


## Pure: does Faa keep a mark? waats = each Faa's returned Waat (BigInt/hex), h2o = H2O.balanceOf(YUE) before the first
## and after each Faa (one more than waats).
static func mark(waats: Array, h2o: Array) -> Dictionary:
	if waats.is_empty() or h2o.size() != waats.size() + 1:
		return {"answer": "", "why": "the Faa series did not run"}
	var best := PackedInt64Array()
	var any_mint := false
	for i in waats.size():
		var w := BigInt.coerce(waats[i])
		var minted := BigInt.cmp(BigInt.coerce(h2o[i + 1]), BigInt.coerce(h2o[i])) > 0
		any_mint = any_mint or minted
		if i > 0 and minted and BigInt.cmp(w, best) <= 0:
			return {"answer": "none", "why": "Faa %d struck with Waat %s, not above an earlier %s: no mark is stored" % [i + 1, BigInt.to_decimal(w), BigInt.to_decimal(best)]}
		if i > 0 and not minted and BigInt.cmp(w, best) <= 0 and any_mint:
			return {"answer": "high-water", "why": "Faa %d with Waat %s (not above %s) minted nothing after a strike: the mark is stored" % [i + 1, BigInt.to_decimal(w), BigInt.to_decimal(best)]}
		if BigInt.cmp(w, best) > 0:
			best = w
	if not any_mint:
		return {"answer": "", "why": "no Faa minted H2O (Iota 0, or no creator): mark not settled"}
	return {"answer": "", "why": "every roll rose: not settled (try again in another block)"}


## Pure: Code at roll 0 (the override run). ok = the call returned; revert = Abi.decode_revert when it didn't.
static func noop(ok: bool, revert: Dictionary) -> Dictionary:
	if ok:
		return {"answer": "silent", "why": "roll 0: Code returns without coding (gas spent, nothing taken)"}
	var nm := String(revert.get("name", ""))
	if nm == "Panic":
		return {"answer": "reverts", "why": "roll 0: Beat panics first (%s): the call reverts, never a silent no-op" % String(revert.get("message", ""))}
	return {"answer": "", "why": "roll 0 run reverted with %s: not settled" % String(revert.get("message", "—"))}


## Pure: the storage slot of an ERC-20 balance at mapping slot 1 (LEARNINGS §7): keccak(abi.encode(holder, 1)). For a
## nonzero override only: the public node refuses a stateDiff value with leading zero digits (so never 0 or a small value).
static func balance_slot(holder: String) -> String:
	var enc := Abi.strip0x(holder).to_lower().lpad(64, "0") + "1".lpad(64, "0")
	return "0x" + Keccak.hash_hex(enc.hex_decode()).trim_prefix("0x")
