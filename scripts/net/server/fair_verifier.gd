class_name FairVerifier
extends RefCounted
## The leaderboard verifier for Affection Fair boards ("<qing>/fair:<game>").
## A fair round is seeded by its ticket's tx hash (a strip's play i: TicketCode.seed_tx(tx, i)), so
## a score can be checked by replaying (seed, input log):
##   1. entry {score, game, tx, inputs?}: the game must exist and the score be
##      within MidwayGame.max_score(game);
##   2. the input log (MidwaySim's v1 text) replayed from the ticket's seed must
##      give exactly the claimed score (MidwaySim.replay): "verified: replayed";
##   3. the ticket: its receipt read from the chain (with its call's input, FairBoard.ticket_receipt) must
##      show status 0x1, `from` = the signed-in wallet, and this QING's ticket for this game: a mint ticket
##      (MintTicket) or an older transfer ticket. Unreachable chain → kept "unverified".
## Anything not checked is labelled so; nothing is assumed.

const MIDWAY := "res://scripts/world/funfair/midway_game.gd"


static func verify(board: String, entry: Dictionary, wallet: String) -> Dictionary:
	# The board names its game; the entry may only repeat it. Taking the entry's word
	# let a run replayed (truly) on one game — the easiest, with the highest maximum —
	# be posted, "verified", on another game's board.
	var board_game := board.get_slice("fair:", 1) if board.contains("fair:") else ""
	var game := NetProto.str_of(entry.get("game", board_game))
	if board_game != "" and game != board_game:
		return {"ok": false, "check": "that score is for '%s', not this board's game '%s'" % [game.left(32), board_game]}
	var tx := NetProto.str_of(entry.get("tx", "")).to_lower()
	var score := Leaderboards.score_of(entry.get("score"))
	var midway: GDScript = load(MIDWAY)
	if midway == null or not midway.call("has_game", game):
		return {"ok": false, "check": "unknown fair game '%s'" % game}
	if score > MidwaySim.max_score(game):
		return {"ok": false, "check": "score above the game's maximum"}
	if not (tx.begins_with("0x") and tx.length() == 66 and NetProto.is_hex(tx.substr(2))):
		return {"ok": false, "check": "a fair score needs its ticket's tx hash"}
	var notes: PackedStringArray = []
	var verified := true
	# The input log is the fair's own v1 text (MidwaySim.encode_log), as in the room's 🎪 lines
	var log_text := NetProto.str_of(entry.get("log", entry.get("inputs", "")))
	var dec: Dictionary = MidwaySim.decode_log(game, log_text)
	if not dec.get("ok", false):
		return {"ok": false, "check": "malformed input log"}
	var index := NetProto.int_of(entry.get("index", -1), -1)  # a ticket strip's play (TicketCode), -1 for a single ticket
	var replayed := MidwaySim.replay(game, MidwayGame.seed_from_tx(TicketCode.seed_tx(tx, index)), dec["log"])
	if replayed != score:
		return {"ok": false, "check": "replay of the input log scores %d, not %d" % [replayed, score]}
	notes.append("replayed")
	var rec: Dictionary = await FairBoard.ticket_receipt(tx)
	if rec.get("ok", false) and rec.get("result") is Dictionary:
		var r: Dictionary = rec["result"]
		if String(r.get("status", "")) != "0x1":
			return {"ok": false, "check": "the ticket's transaction reverted"}
		if String(r.get("from", "")).to_lower() != wallet:
			return {"ok": false, "check": "the ticket was bought by another wallet"}
		var qing := board.get_slice("/", 0) if board.contains("/") else ""
		if qing.begins_with("0x"):
			# The same check as the room boards: this QING's mint ticket for this stall (or an older transfer ticket)
			var t: Dictionary = FairBoard.ticket_check(r, wallet, qing, game, index)
			if not t.get("ok", false):
				return {"ok": false, "check": String(t.get("why", "ticket check failed"))}
		notes.append("ticket receipt checked (block %d)" % String(r.get("blockNumber", "0x0")).hex_to_int())
	else:
		verified = false
		notes.append("ticket not checked (chain unreachable)")
	return {"ok": true, "verified": verified, "check": ("verified: " if verified else "unverified: ") + ", ".join(notes)}
