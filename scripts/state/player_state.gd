class_name PlayerState
extends RefCounted
## A wallet's Dysnomia identity and holdings (WP 4.2), read in one Multicall
## pinned to one block. The connected wallet is the identity root:
## wallet → CHO.GetUserTokenAddress → LAU → Username, Saat(0..2) (Pole, Soul,
## Aura) ; wallet → CHAN.Yan → YUE. Holdings of the four Beat tokens, CROWS
## and WITHOUT on wallet, LAU and YUE; her contracts' own tokens on the wallet (SYSTEM).

const ONE := "1000000000000000000"

var wallet := ""
var block := -1
var ok := false
var error := ""
var lau := ""  # "" = none registered
var yue := ""
var username := ""
var lau_name := ""  # LAU name() (ERC-20, fixed at New)
var lau_symbol := ""  # LAU symbol()
var pole := ""  # Saat(0): the same for every LAU
var soul := ""  # Saat(1)
var aura := ""  # Saat(2) = uint160(wallet) % MotzkinPrime
var pls := PackedInt64Array()
var pls_ok := false  ## the balance was read (an empty pls is also a zero balance)
## token key → {wallet, lau, yue}: PackedInt64Array balances (wei)
var holdings := {}
var holdings_read := {}  ## token → holder → true when that balance was read
## Basilica.Minters(your LAU) at `block` (LEARNINGS §103): 1 = its one ΒΑΣΙΛΙΚΗ was minted, 0 = not yet,
## -1 = unread (no LAU, or the read failed): never a guessed "not yet".
var basilica_minted := -1

const TOKENS := {
	"fomalhaute": Contracts.FOMALHAUTE, "fornax": Contracts.FORNAX, "tethys": Contracts.TETHYS,
	"qzu": Contracts.PHOBOS_QING, "crows": Contracts.CROWS, "without": Contracts.WITHOUT,
	"affection": Contracts.AFFECTION,  # for the holdings panel (HoldingsMoves); not a readiness holding
	"basilica": Contracts.BASILICA, "do": Contracts.DO,  # LEARNINGS §103: shown, never a readiness holding
}

## Her contracts' own tokens (WP 20.15, LEARNINGS §121): each of her CHATLOG and Dysnomia contracts is an ERC-20 (18
## decimals), and players hold them on their WALLET (a survey of real players, 2026-12-09: none on a LAU). Read in the
## same Multicall at the same block as everything else; the pack shows them "from her contracts", never moved here.
## [symbol(), address, name()] as the chain answered (CHO's own token, Tethys, is in TOKENS).
const SYSTEM := [
	["VOID", Contracts.VOID, "CHATLOG Void"], ["SIU", Contracts.SIU, "CHATLOG Siu"], ["YI", Contracts.YI, "CHATLOG Yi"],
	["ZHOU", Contracts.ZHOU, "CHATLOG Zhou"], ["YANG", Contracts.YANG, "CHATLOG Yang"], ["ZHENG", Contracts.ZHENG, "CHATLOG Zheng"],
	["YAU", Contracts.YAU, "CHATLOG Yau"], ["MAP", Contracts.MAP, "Dysnomia Map"], ["HECKE", Contracts.HECKE, "Dysnomia Hecke"],
	["CHAN", Contracts.CHAN, "Dysnomia Chan"], ["CHOA", Contracts.CHOA, "Dysnomia Chao"], ["SEI", Contracts.SEI, "Dysnomia Sei"],
	["CHEON", Contracts.CHEON, "Dysnomia Cheon"], ["META", Contracts.META, "Dysnomia Meta"], ["RING", Contracts.RING, "Dysnomia Ring"],
	["PANG", Contracts.PANG, "Dysnomia Pang"], ["ZI", Contracts.ZI, "Dysnomia Zi"], ["XIE", Contracts.XIE, "Dysnomia Xie"],
	["XIA", Contracts.XIA, "Dysnomia Xia"], ["MAI", Contracts.MAI, "Dysnomia MAI"], ["QI", Contracts.QI, "DYSNOMIA Qi"],
]
var system := {}  ## symbol → PackedInt64Array: the wallet's balance (wei) at `block`
var system_read := {}  ## symbol → true when that balance was read (an empty balance is also a zero one)


func has_lau() -> bool:
	return lau != ""


func has_yue() -> bool:
	return yue != ""


func balance(token: String, where: String) -> PackedInt64Array:
	return holdings.get(token, {}).get(where, PackedInt64Array())


func total(token: String) -> PackedInt64Array:
	var t := PackedInt64Array()
	for w in ["wallet", "lau", "yue"]:
		t = BigInt.add(t, balance(token, w))
	return t


## Yuan(X) = wallet + 10·LAU + 40·YUE (CHOA.Yuan's weighting).
func yuan(token: String) -> PackedInt64Array:
	return BigInt.add(BigInt.add(balance(token, "wallet"), BigInt.mul_small(balance(token, "lau"), 10)),
		BigInt.mul_small(balance(token, "yue"), 40))


func is_bouncer() -> bool:
	return BigInt.cmp(total("crows"), BigInt.mul_small(BigInt.from_decimal(ONE), 25)) >= 0


## The avatar head this LAU's own on-chain text asks for (AvatarHeads rules).
func head_kind() -> String:
	return AvatarHeads.kind_for(username, lau_name, lau_symbol)


func is_banned() -> bool:
	return not BigInt.is_zero(total("without"))


static func _addr(v) -> String:
	if v == null:
		return ""
	var a := String(v[0])
	return "" if a == "0x0000000000000000000000000000000000000000" else a


## Reads everything for `wallet`. Two Multicall rounds (identity, then
## holdings that need the LAU/YUE addresses), both pinned to the same block.
static func read(p_wallet: String) -> PlayerState:
	var st := PlayerState.new()
	st.wallet = p_wallet.to_lower()
	var head: int = await Chain.refresh_head()
	if head < 0:
		st.error = "chain head unavailable"
		return st
	st.block = head
	var r1: Array = await Chain.multicall.run([
		Multicall.make_call(Contracts.CHO, "GetUserTokenAddress(address)", [st.wallet]),
		Multicall.make_call(Contracts.CHAN, "Yan(address)", [st.wallet]),
	], st.wallet, head)
	st.lau = _addr(Multicall.value(r1[0], ["address"]))
	st.yue = _addr(Multicall.value(r1[1], ["address"]))
	# A failed read is not "no LAU": say so, never show an empty identity as a fact.
	if not r1[0].get("ok", false):
		var ce: Dictionary = r1[0].get("chunk_error", {})
		st.error = "CHO.GetUserTokenAddress could not be read (%s)" % String(ce.get("message", ce.get("error", "RPC failed")))
		return st
	var calls: Array = []
	if st.has_lau():
		calls.append(Multicall.make_call(st.lau, "Username()"))
		for i in 3:
			calls.append(Multicall.make_call(st.lau, "Saat(uint256)", [i]))
		calls.append(Multicall.make_call(st.lau, "name()"))
		calls.append(Multicall.make_call(st.lau, "symbol()"))
		calls.append(Multicall.make_call(Contracts.BASILICA, "Minters(address)", [st.lau]))
	var holders := {"wallet": st.wallet}
	if st.has_lau():
		holders["lau"] = st.lau
	if st.has_yue():
		holders["yue"] = st.yue
	var order: Array = []
	for tk in TOKENS:
		for w in holders:
			calls.append(Multicall.make_call(TOKENS[tk], "balanceOf(address)", [holders[w]]))
			order.append([tk, w])
	for sy in SYSTEM:
		calls.append(Multicall.make_call(String(sy[1]), "balanceOf(address)", [st.wallet]))
	var r2: Array = await Chain.multicall.run(calls, st.wallet, head)
	var k := 0
	if st.has_lau():
		var un = Multicall.value(r2[0], ["string"])
		st.username = String(un[0]) if un != null else ""
		var saat: Array = []
		for i in 3:
			var v = Multicall.value(r2[1 + i], ["uint256"])
			saat.append(BigInt.to_decimal(BigInt.from_hex(v[0])) if v != null else "")
		st.pole = saat[0]
		st.soul = saat[1]
		st.aura = saat[2]
		var nm = Multicall.value(r2[4], ["string"])
		var sy = Multicall.value(r2[5], ["string"])
		st.lau_name = String(nm[0]) if nm != null else ""
		st.lau_symbol = String(sy[0]) if sy != null else ""
		var mi = Multicall.value(r2[6], ["uint256"])
		st.basilica_minted = (0 if BigInt.is_zero(BigInt.from_hex(mi[0])) else 1) if mi != null else -1
		k = 7
	for o in order:
		var v = Multicall.value(r2[k], ["uint256"])
		if not st.holdings.has(o[0]):
			st.holdings[o[0]] = {}
		st.holdings[o[0]][o[1]] = BigInt.from_hex(v[0]) if v != null else PackedInt64Array()
		if not st.holdings_read.has(o[0]):
			st.holdings_read[o[0]] = {}
		st.holdings_read[o[0]][o[1]] = v != null  # an empty balance is also a zero one: this says which
		k += 1
	for sy in SYSTEM:
		var v = Multicall.value(r2[k], ["uint256"])
		st.system[sy[0]] = BigInt.from_hex(v[0]) if v != null else PackedInt64Array()
		st.system_read[sy[0]] = v != null
		k += 1
	var bal := await Chain.rpc.request("eth_getBalance", [st.wallet, Rpc.block_param(head)])
	if bal["ok"]:
		st.pls = BigInt.from_hex(bal["result"])
		st.pls_ok = true
	st.ok = true
	return st
