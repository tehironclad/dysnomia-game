extends SceneTree
## Read-only: what the game makes of a ticket transaction (LEARNINGS §115). Reads the tx and its receipt from the chain,
## attaches the input as FairBoard.ticket_receipt does, and prints MintTicket.of / check and the credit it would record.
##   godot --headless --path . -s res://tools/check_ticket.gd -- --tx=0x… [--qing=0x…] [--claim]
## --claim also runs ArcadePay.claim as the game does (/ticket 0x…): the minting wallet's credit in THIS machine's ledger.
## With no --qing the QING is found from the code's tag in the registry snapshot.

var _tx := ""
var _qing := ""
var _claim := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tx="):
			_tx = a.substr(5).strip_edges().to_lower()
		elif a.begins_with("--qing="):
			_qing = a.substr(7).strip_edges().to_lower()
		elif a == "--claim":
			_claim = true
	_run.call_deferred()


func _run() -> void:
	if _tx.length() != 66:
		print("usage: -- --tx=0x<64 hex> [--qing=0x…]")
		quit(2)
		return
	var FB = load("res://scripts/world/funfair/fair_board.gd")
	var MT = load("res://scripts/games/mint_ticket.gd")
	var r: Dictionary = await FB.ticket_receipt(_tx)
	if not r.get("ok", false):
		print("receipt: — (%s)" % r)
		quit(1)
		return
	var rc: Dictionary = r["result"]
	print("receipt: status %s · from %s · to %s · block %s · input %s" % [rc.get("status"), rc.get("from"), rc.get("to"),
		rc.get("blockNumber"), String(rc.get("input", "(not attached)")).left(80)])
	var code: int = MT.code_in(String(rc.get("input", "")))
	print("code %d · decode %s" % [code, MT.decode(code)])
	if _qing == "":
		_qing = _qing_of_tag(int(MT.decode(code).get("tag", 0)))
	print("qing %s · tag %08x" % [_qing if _qing != "" else "—", MT.tag_of(_qing)])
	var signer := String(rc.get("from", ""))
	print("check: %s" % MT.check(rc, signer, _qing))
	print("of:    %s" % MT.of(rc, signer, _qing))
	if _claim:
		var AP = load("res://scripts/games/arcade_pay.gd")
		var t: Dictionary = await AP.claim(_tx, signer.to_lower(), _qing)
		print("claim: %s" % t)
		print("held at %s: %s" % [_qing, AP.strips(signer.to_lower(), _qing, range(0, 100))])
	quit(0)


func _qing_of_tag(tag: int) -> String:
	var f := FileAccess.open("res://assets/data/territories.json", FileAccess.READ)
	if f == null:
		return ""
	var d = JSON.parse_string(f.get_as_text())
	var rows: Array = d.get("territories", []) if d is Dictionary else []
	for t in rows:
		var a := String(t.get("address", "")).to_lower()
		if a.length() == 42 and a.substr(2, 8).hex_to_int() == tag:
			return a
	return ""
