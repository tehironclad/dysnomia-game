class_name SuTicket
extends RefCounted
## "Su to play" (LEARNINGS §14 "Su to play"): a play's ticket can be the player's own CHEON.Su(this
## QING) instead of an AFFECTION transfer. The Su is the game's write rule like any move (simulate
## from the wallet → sign → receipt read from the chain), then the player's bars here are re-read
## at the receipt block − 1 and the receipt block, and the measured change is shown. Playing grows
## the territory: the player's Hypobar here (and so this QING's Hypobar total, its development tier
## and skyline) and +1 YUE to the player. Nothing is paid to anyone (CHEON is capped: Su pays 0).
##
## One Su = Prices.SU_PLAYS play(s), seeded by the Su's own tx hash, recorded in ArcadePay's ledger
## as item TicketCode.SU (never written in a transfer: the Su itself is the ticket). A play counts
## on a room board when check() passes on the Su's transaction and receipt, read from the chain:
##   status 1 · tx.from = the line's signer · tx.to = CHEON · input = exactly Su(this QING) ·
##   the receipt shows 1 YUE reaching the signer · mined at or after FROM_BLOCK.
## Any Su the player signs at this QING after FROM_BLOCK can be a play's ticket once (the House Su
## at the pub too): one play counts once (FairBoard.dedupe), whatever paid for it.
##
## Measured cost (2026-11-29, three real Su receipts, blocks 28,100,387–28,169,494): 628k–645k gas,
## at the node's gas price then (≈ 5.4·10¹⁴ wei) ≈ 340 PLS. The wallet window shows the real quote.

const SIG := "Su(address)"
const FROM_BLOCK := 28177000  ## Su tickets start here (a Su before this feature is not a play)
const ONE_YUE := "1000000000000000000"


## The exact calldata of CHEON.Su(qing). Pure.
static func calldata(qing: String) -> String:
	return Abi.encode_call(SIG, [qing.to_lower()]).to_lower()


## Is this receipt a direct call to CHEON (so maybe a Su ticket)? Pure.
static func is_cheon_call(receipt: Dictionary) -> bool:
	return String(receipt.get("to", "")).to_lower() == Contracts.CHEON


## A Su ticket's checks on its transaction and receipt (both read from the chain). Pure.
## {ok, why, block}
static func check(tx: Dictionary, receipt: Dictionary, signer: String, qing: String) -> Dictionary:
	if receipt.is_empty():
		return {"ok": false, "why": "no receipt for that ticket"}
	if String(receipt.get("status", "0x0")) != "0x1":
		return {"ok": false, "why": "ticket transaction reverted"}
	if tx.is_empty():
		return {"ok": false, "why": "the Su's transaction could not be read"}
	var h := String(receipt.get("transactionHash", "")).to_lower()
	if h != "" and String(tx.get("hash", h)).to_lower() != h:
		return {"ok": false, "why": "the transaction is not the receipt's"}
	var me := Abi.strip0x(signer).to_lower()
	if Abi.strip0x(String(tx.get("from", ""))).to_lower() != me:
		return {"ok": false, "why": "the Su was signed by another wallet"}
	if String(tx.get("to", "")).to_lower() != Contracts.CHEON:
		return {"ok": false, "why": "not a call to CHEON"}
	if String(tx.get("input", "")).to_lower() != calldata(qing):
		return {"ok": false, "why": "not a Su at this QING"}
	var block := String(receipt.get("blockNumber", "0x0")).hex_to_int()
	if block < FROM_BLOCK:
		return {"ok": false, "why": "a Su from before Su tickets (block %d)" % block}
	if not yue_to(receipt, signer):
		return {"ok": false, "why": "the receipt shows no YUE reaching the signer"}
	return {"ok": true, "why": "", "block": block}


## Does the receipt carry a Transfer of exactly 1 YUE to `wallet` (Su's +1 YUE)? Pure.
static func yue_to(receipt: Dictionary, wallet: String) -> bool:
	var me := Abi.strip0x(wallet).to_lower()
	var one := BigInt.from_decimal(ONE_YUE)
	for lg in receipt.get("logs", []):
		var t: Array = lg.get("topics", [])
		if t.size() < 3 or String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if String(t[2]).to_lower().right(40) != me:
			continue
		if BigInt.cmp(BigInt.from_hex(String(lg.get("data", "0x0"))), one) == 0:
			return true
	return false


## What blocks a Su here before anything is simulated: "" when nothing does. Su needs a LAU and a
## YUE (SEI.Start); AccessSteps' goal "su" shows the steps.
static func blocker() -> String:
	if Wallet.address == "":
		return "Connect a wallet to Su."
	var ps = Session.player
	if ps == null or not ps.has_lau():
		return "Su needs a LAU: Enter the Void at the front door."
	if not ps.has_yue():
		return "Su needs a YUE: wake it (SEI.Start) at the front door."
	return ""


## "+11 Hypobar here · block 28,180,001" from a buy() result, or "—" where the re-read failed. Pure.
static func growth_text(r: Dictionary) -> String:
	var a: Dictionary = r.get("after", {})
	var b: Dictionary = r.get("before", {})
	if not a.get("ok", false) or not b.get("ok", false):
		return "Hypobar here: — (the re-read failed) · block %d" % int(r.get("block", 0))
	var d := BigInt.sub(a["hypo"], b["hypo"]) if BigInt.cmp(a["hypo"], b["hypo"]) >= 0 else BigInt.zero()
	return "+%s Hypobar here · block %s" % [TokenFormat.group(BigInt.to_decimal(d)), TokenFormat.group(str(int(r.get("block", 0))))]


# --- Chain (async) ----------------------------------------------------------------------------

## Signs CHEON.Su(qing) through the write rule, re-reads the bars, records the play(s) in the
## ledger. {ok, hash, block, from, before, after, ticket: {tx, block, item, plays}} or the
## Wallet.send failure ({ok:false, stage, message}).
static func buy(qing: String, label: String) -> Dictionary:
	qing = qing.to_lower()
	var b := blocker()
	if b != "":
		return Wallet.report_failure(label, "precondition", b)
	var wallet := Wallet.address
	print("[Pay] %s · CHEON.Su(%s) from %s" % [label, qing, wallet])
	var res: Dictionary = await Wallet.send(label, Contracts.CHEON, calldata(qing))
	if not res["ok"]:
		return res
	var block: int = res["block"]
	var yue := String(Session.player.yue)
	var before := await BarTab.read_bars(yue, qing, block - 1)
	var after := await BarTab.read_bars(yue, qing, block)
	if not yue_to(res["receipt"], wallet):
		print("[Pay] %s · mined in block %d, but the receipt shows no YUE to the wallet" % [label, block])
	ArcadePay.add_credit(wallet, qing, res["hash"], block, TicketCode.SU, Prices.SU_PLAYS)
	var out := {"ok": true, "hash": res["hash"], "block": block, "from": wallet.to_lower(), "before": before, "after": after,
		"ticket": {"tx": res["hash"], "block": block, "item": TicketCode.SU, "plays": Prices.SU_PLAYS}}
	print("[Pay] %s · Su confirmed, %s (%s)" % [label, growth_text(out), res["hash"]])
	Session.refresh()
	return out
