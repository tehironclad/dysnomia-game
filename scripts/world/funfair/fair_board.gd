class_name FairBoard
extends RefCounted
## The fair's shared leaderboards: one per stall per QING, read from the QING's room lines
## (CHOA.Chat) and checked by every reader. Nothing is trusted that the chain can't show.
##
## A score line (≤ MAX_LEN characters; the room's line limit is 280):
##   🎪 <game> <score> <ticket tx hash>[#<play>] v2:<compact input log>
##   🎪 motzkin 700 0x9f3c…5678 v2:1k2bxz.u2c3d…        a single ticket
##   🎪 crystal 950 0x77aa…01b2#3 v2:k2bxz.u2c3d…       play 3 (0-based) of a ticket strip
## A line counts when
##   (a) the ticket's receipt (read from the chain) has AFFECTION Transfer(signer → this QING)
##       whose amount (TicketCode) is a ticket for this game: a single ticket (no #), or a strip
##       for this game or for any fair game with 0 ≤ play < its size; paid in full (Prices.covers).
##       The signer is the line's own tx.from; and
##   (b) MidwaySim.replay(game, seed, log) gives exactly the claimed score, seed =
##       MidwayGame.seed_from_tx(TicketCode.seed_tx(ticket, play)) (the ticket's hash for a single).
## One play counts once: the first valid line naming ticket#play, across all the stalls (an
## any-game strip's play can't be posted at two stalls). Lines failing a check are dropped and
## counted as "unverified". Rows carry the line's block and the ticket's block.
## Galactic Golf (the sky deck) posts "🎪 golf …" lines the same way: its ticket is TicketCode.GOLF
## (no strips) and its sim is GolfSim (its own version and log). Its second lane on the arcade's roof (WP 16.4) posts
## "🎪 dark …": its own ticket, TicketCode.GOLF_DARK, replayed by GolfSim on lane DARK; its own board. Her engine house (LEARNINGS §65) posts
## "🎪 engine <mJ> <ticket> v1:<her ledger>": TicketCode.ENGINE (no strips), EngineSim.replay, and the ledger's engine
## must be the one that stands in this territory (EngineSim.engine_for its YI).

const MARK := "🎪"
const MAX_LEN := 280
const TOP := 10
const FROM_BLOCK := FairProgress.FROM_BLOCK  ## the line format starts here

static var _re: RegEx
static var _state := {}     ## qing → {rows: Array, scanned_to: int, ok: bool, error}
static var _receipts := {}  ## ticket tx → receipt (immutable once mined)
static var _reading := {}   ## qing → true while a read runs (a second reader waits for it)


## The room line for a finished paid round (index: the strip play, -1 for a single ticket).
static func line_text(game: String, score: int, ticket: String, log: Array, index: int = -1) -> String:
	return "%s %s %d %s%s v%d:%s" % [MARK, game, score, ticket.to_lower(), ("#%d" % index) if index >= 0 else "",
		version_of(game), GolfSim.encode_log(log) if GolfSim.lane_of(game) >= 0 else MidwaySim.encode_log(game, log)]


## Her engine house's line: the score in mJ, the ticket, her ledger (the engine's digit + the controls).
static func engine_line_text(score_mj: int, ticket: String, engine_i: int, events: Array) -> String:
	return "%s engine %d %s v%d:%s" % [MARK, score_mj, ticket.to_lower(), EngineSim.VERSION, EngineSim.encode_log(engine_i, events)]


static func version_of(game: String) -> int:
	if game == "engine":
		return EngineSim.VERSION
	return GolfSim.VERSION if GolfSim.lane_of(game) >= 0 else MidwaySim.VERSION


static func code_of_game(game: String) -> int:
	if game == "engine":
		return EngineSim.CODE
	return GolfSim.code_of(GolfSim.lane_of(game)) if GolfSim.lane_of(game) >= 0 else MidwaySim.code(game)


static func title_of(game: String) -> String:
	if game == "engine":
		return "HER ENGINE HOUSE"
	return GolfSim.title_of(GolfSim.lane_of(game)) if GolfSim.lane_of(game) >= 0 else MidwayGame.title(game)


## {} if the text isn't a score line; else {game, score, ticket, index, version, log_text, log, log_ok}.
static func parse(text: String) -> Dictionary:
	if _re == null:
		_re = RegEx.create_from_string("^🎪 (striker|entropy|regolith|crystal|motzkin|waat|saat|golf|dark|engine) ([0-9]{1,6}) (0x[0-9a-fA-F]{64})(?:#([0-9]{1,2}))? v([0-9]+):([0-9a-zA-Z.]*)\\s*$")  # golf logs are base 62; the fair's base 36 (upper case fails their decode)
	var m := _re.search(text.strip_edges())
	if m == null:
		return {}
	var game := m.get_string(1)
	var d: Dictionary
	if game == "engine":
		d = EngineSim.decode_log(m.get_string(6))
	else:
		d = GolfSim.decode_log(m.get_string(6)) if GolfSim.lane_of(game) >= 0 else MidwaySim.decode_log(game, m.get_string(6))
	return {"game": game, "score": int(m.get_string(2)), "ticket": m.get_string(3).to_lower(),
		"index": int(m.get_string(4)) if m.get_string(4) != "" else -1,
		"version": int(m.get_string(5)), "log_text": m.get_string(6), "log": d["log"], "log_ok": d["ok"],
		"engine": int(d.get("engine", -1))}


## (a): the ticket's receipt (with its call's input attached: ticket_receipt) is this QING's ticket from the
## signer for this game: a mint ticket (MintTicket: AFFECTION.Upsilon with this QING's code) or an older
## transfer ticket (Transfer(signer → QING), TicketCode in the amount); for a strip, the play index is one
## of its plays. Pure. {ok, why, block, plays, item, kind "mint"|"transfer"}
static func ticket_check(receipt: Dictionary, signer: String, qing: String, game: String, index: int = -1) -> Dictionary:
	var t := MintTicket.of(receipt, signer, qing)  # a mint ticket (Upsilon) or an older transfer ticket
	if not t["ok"]:
		return {"ok": false, "why": String(t["why"])}
	var d: Dictionary = t["d"]
	var item := int(d["item"])
	var block := int(t["block"])
	if game == "engine":  # her engine house: its own ticket, no strips
		if not d["ok"] or item != TicketCode.ENGINE or d["strip"]:
			return {"ok": false, "why": "not a ticket for her engine house"}
		if not Prices.covers(d):
			return {"ok": false, "why": "the ticket paid less than its price"}
		if index != -1:
			return {"ok": false, "why": "a single ticket has no play number"}
		return {"ok": true, "why": "", "block": block, "plays": 1, "item": item, "kind": t["kind"]}
	if not d["ok"] or not TicketCode.is_fair(item) or (item == TicketCode.FAIR_ANY and not d["strip"]):
		return {"ok": false, "why": "not a coded fair ticket"}
	var lane := GolfSim.lane_of(game)
	if lane >= 0 and (item != GolfSim.code_of(lane) or d["strip"]):
		if item == GolfSim.code_of(1 - lane):
			return {"ok": false, "why": "a ticket for the other lane"}
		return {"ok": false, "why": "not a Galactic Golf ticket" if lane == 0 else "not a ticket for the Dark Side"}
	if lane < 0 and not TicketCode.fits_game(item, MidwaySim.code(game)):
		return {"ok": false, "why": "the ticket was for another stall"}
	if not Prices.covers(d):
		return {"ok": false, "why": "the ticket paid less than its price"}
	if not TicketCode.index_ok(int(d["plays"]), index):
		return {"ok": false, "why": ("play #%d is not one of the strip's %d" % [index, int(d["plays"])]) if d["strip"] else "a single ticket has no play number"}
	return {"ok": true, "why": "", "block": block, "plays": int(d["plays"]), "item": item, "kind": t["kind"]}


## The seed a line's round was played from: the ticket's hash, or its strip play's derived hash.
static func seed_of(p: Dictionary) -> int:
	return MidwayGame.seed_from_tx(TicketCode.seed_tx(String(p["ticket"]), int(p.get("index", -1))))


## (b): the claimed score replays from the ticket's seed. Pure.
static func replay_check(p: Dictionary) -> Dictionary:
	var game := String(p["game"])
	if int(p.get("version", 0)) != version_of(game):
		return {"ok": false, "why": "sim version v%d is not this game's v%d" % [int(p.get("version", 0)), version_of(game)]}
	if not p.get("log_ok", false):
		return {"ok": false, "why": "malformed input log"}
	var s: int
	if game == "engine":
		s = EngineSim.replay(seed_of(p), int(p.get("engine", -1)), p["log"])
	else:
		s = GolfSim.replay(seed_of(p), p["log"], GolfSim.lane_of(game)) if GolfSim.lane_of(game) >= 0 else MidwaySim.replay(game, seed_of(p), p["log"])
	if s < 0:
		return {"ok": false, "why": "the log does not replay"}
	if s != int(p["score"]):
		return {"ok": false, "why": "replays to %d, not %d" % [s, int(p["score"])]}
	return {"ok": true, "why": ""}


## A room line (with from = tx.from) + its ticket's receipt → a row with its verdict. Pure.
static func verify(line: Dictionary, receipt: Dictionary, qing: String) -> Dictionary:
	var p := parse(String(line.get("text", "")))
	if p.is_empty():
		return {}
	var row := {"game": p["game"], "score": int(p["score"]), "ticket": p["ticket"], "index": int(p["index"]),
		"play": TicketCode.play_key(p["ticket"], int(p["index"])), "wallet": String(line.get("from", "")),
		"name": String(line.get("name", "")), "line_block": int(line.get("block", 0)), "line_tx": String(line.get("tx", "")),
		"log_index": int(line.get("log_index", 0)), "verified": false, "why": ""}
	if row["wallet"] == "":
		row["why"] = "signer unreadable"
		return row
	var a := ticket_check(receipt, row["wallet"], qing, p["game"], int(p["index"]))
	if not a["ok"]:
		row["why"] = a["why"]
		return row
	row["ticket_block"] = int(a["block"])
	row["plays"] = int(a["plays"])
	if p["game"] == "engine":  # the engine that stands here (her engine house: the territory's YI mod 7)
		var here := EngineSim.engine_for(QfnPackage.of(Registry.get_territory(qing)).get("hexagram"))
		if int(p.get("engine", -1)) != here:
			row["why"] = "her ledger names another engine than the one that stands here"
			return row
	var b := replay_check(p)
	if not b["ok"]:
		row["why"] = b["why"]
		return row
	row["verified"] = true
	return row


## Rows in chain order with each play's later lines marked: one play counts once, its first valid
## line, whatever stall it was posted at. Pure.
static func dedupe(rows: Array) -> Array:
	var seen := {}
	var out: Array = []
	for r in rows:
		var x: Dictionary = r.duplicate()
		if x.get("verified", false):
			var key := String(x.get("play", TicketCode.play_key(String(x.get("ticket", "")), int(x.get("index", -1)))))
			if seen.has(key):
				x["verified"] = false
				x["why"] = "that play was already posted"
			seen[key] = true
		out.append(x)
	return out


## One stall's board from verified rows (chain order in): one play counts once (its first valid
## line), best first (ties: the earlier line). {top, verified, unverified}.
static func compile(rows: Array, game: String, top: int = TOP) -> Dictionary:
	var good: Array = []
	var bad := 0
	for r in dedupe(rows):
		if String(r.get("game", "")) != game:
			continue
		if not r.get("verified", false):
			bad += 1
			continue
		good.append(r)
	good.sort_custom(func(x, y):
		if int(x["score"]) != int(y["score"]):
			return int(x["score"]) > int(y["score"])
		return int(x["line_block"]) < int(y["line_block"]) or (int(x["line_block"]) == int(y["line_block"]) and int(x["log_index"]) < int(y["log_index"])))
	return {"top": good.slice(0, top), "verified": good.size(), "unverified": bad}


## Board rows as text: "1    1,200  Name (0x12ab…cd34)  block 28,140,001".
static func lines(top: Array, n: int = TOP) -> PackedStringArray:
	var out := PackedStringArray()
	for i in mini(n, top.size()):
		var r: Dictionary = top[i]
		var who := ArcadeScores.short(String(r["wallet"]))
		if String(r.get("name", "")) != "":
			who = "%s %s" % [String(r["name"]).left(12), who]
		out.append("%2d %7s  %s  block %s" % [i + 1, ArcadeScores.grouped(int(r["score"])), who, ArcadeScores.grouped(int(r["line_block"]))])
	return out


## Where the numbers come from, for a board's footer.
static func source_text(st: Dictionary, board: Dictionary) -> String:
	if not st.get("ok", false) and st.get("rows", []).is_empty():
		return "Room board: — (the room's lines could not be read%s)" % (": " + String(st.get("error", "")) if String(st.get("error", "")) != "" else "")
	var s := "Room board: this QING's room lines, blocks %s–%s · each replayed from its ticket" % [
		ArcadeScores.grouped(FROM_BLOCK), ArcadeScores.grouped(int(st.get("scanned_to", 0)))]
	if int(board.get("unverified", 0)) > 0:
		s += " · %d unverified line%s dropped" % [int(board["unverified"]), "" if int(board["unverified"]) == 1 else "s"]
	if not st.get("ok", false):
		s += " · the last read failed: —"
	return s


# --- Reading the chain ------------------------------------------------------------------------

## Every QING's last read (qing → state), for SeasonBoard.best_of.
static func states() -> Dictionary:
	return _state


## The last read of a QING's score lines ({} before the first read).
static func state_of(qing: String) -> Dictionary:
	return _state.get(qing.to_lower(), {})


## Reads the newer room lines of `qing`, keeps the score lines and checks each one (signer,
## ticket receipt, replay). Earlier rows stay (past logs never change); a failed read is
## reported, not cached. Returns the QING's state {ok, rows, scanned_to, error}.
static func read(qing: String) -> Dictionary:
	qing = qing.to_lower()
	if _reading.get(qing, false):
		# Another reader (the fair, the golf) is on it: wait, then hand back what it read
		while _reading.get(qing, false):
			await Engine.get_main_loop().process_frame
		return _state.get(qing, {})
	_reading[qing] = true
	var st: Dictionary = await _read(qing)
	_reading.erase(qing)
	return st


static func _read(qing: String) -> Dictionary:
	var st: Dictionary = _state.get(qing, {"rows": [], "scanned_to": FROM_BLOCK - 1, "ok": false, "error": "", "pending": []})
	_state[qing] = st
	var head: int = await Chain.refresh_head()
	if head < 0:
		st["ok"] = false
		st["error"] = "the chain head could not be read"
		return st
	var r: Dictionary = await ChatLog.tail(qing, true, int(st["scanned_to"]), head)
	if not r["ok"]:
		st["ok"] = false
		st["error"] = "eth_getLogs failed"
		return st
	var todo: Array = st["pending"]
	st["pending"] = []
	for l in r["lines"]:
		if not parse(String(l.get("text", ""))).is_empty():
			todo.append(l)
	var all_read := true
	for l in todo:
		var from := await TableBook.tx_from(String(l["tx"]))
		var p := parse(String(l["text"]))
		var rc := await receipt(String(p["ticket"]))
		var unread_call := String(rc.get("to", "")).to_lower() == Contracts.AFFECTION and not rc.has("input")  # a mint's code unread
		if from == "" or unread_call or (rc.is_empty() and not _receipts.has(String(p["ticket"]))):
			st["pending"].append(l)  # retried on the next read; not shown meanwhile
			all_read = false
			continue
		var line: Dictionary = l.duplicate()
		line["from"] = from
		st["rows"].append(verify(line, rc, qing))
	st["rows"].sort_custom(func(x, y): return int(x["line_block"]) < int(y["line_block"]) or (int(x["line_block"]) == int(y["line_block"]) and int(x["log_index"]) < int(y["log_index"])))
	st["scanned_to"] = head
	st["ok"] = true
	st["error"] = "" if all_read else "some lines are still being checked"
	return st


## A ticket's receipt ({} when it can't be read; a missing receipt — never mined — is cached as {}).
static func receipt(tx: String) -> Dictionary:
	if _receipts.has(tx):
		return _receipts[tx]
	var r := await ticket_receipt(tx)
	if not r["ok"]:
		return {}
	var rc = r["result"]
	if rc is Dictionary and String(rc.get("to", "")).to_lower() == Contracts.AFFECTION and not rc.has("input"):
		return rc  # the call couldn't be read: not cached, so the next refresh asks again
	_receipts[tx] = rc if rc is Dictionary else {}
	return _receipts[tx]


## A ticket's receipt read from the chain, with its transaction's input attached as "input" when it went to
## AFFECTION (a mint ticket's code is in its calldata: MintTicket). {ok, result (Dictionary or null)}; ok false
## when the receipt couldn't be read. The input missing (read failed) leaves the receipt without "input".
static func ticket_receipt(tx: String) -> Dictionary:
	var r: Dictionary = await Chain.rpc.get_receipt(tx)
	if not r["ok"]:
		return {"ok": false, "result": null}
	var rc = r["result"]
	if rc is Dictionary and String(rc.get("to", "")).to_lower() == Contracts.AFFECTION:
		var t: Dictionary = await Chain.rpc.request("eth_getTransactionByHash", [tx])
		if t["ok"] and t["result"] is Dictionary:
			var src: Dictionary = t["result"]
			if String(src.get("from", "")).to_lower() == String(rc.get("from", "")).to_lower():
				rc = (rc as Dictionary).duplicate()
				rc["input"] = String(src.get("input", "")).to_lower()
	return {"ok": true, "result": rc}


## The text of a stall's 3D board (top 10, or "—" when the room couldn't be read).
static func sign_text(game: String, st: Dictionary) -> String:
	var head := "ROOM BOARD · %s\nverified: room lines replayed from tickets\n" % title_of(game)
	if st.is_empty():
		return head + "\nreading this QING's room lines…"
	if not st.get("ok", false) and st.get("rows", []).is_empty():
		return head + "\n—\n(the room's lines could not be read)"
	var b := compile(st.get("rows", []), game)
	var rows := lines(b["top"], SeasonBoard.TOP)
	var body := "\n".join(rows) if not rows.is_empty() else "no verified scores yet\nplay a paid round, then post it"
	var to := int(st.get("scanned_to", 0))
	var foot := "\nblocks %s–%s" % [ArcadeScores.grouped(FROM_BLOCK), ArcadeScores.grouped(to)]
	if int(b["unverified"]) > 0:
		foot += " · %d unverified dropped" % int(b["unverified"])
	# This season's best rounds under the all-time five (WP 15.8): 16 lines in all, the sign's face
	return head + "\n" + body + "\n\n" + SeasonBoard.sign_part(game, st) + foot
