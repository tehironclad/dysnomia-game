class_name Journal
extends RefCounted
## Your journal (WP 20.14, LEARNINGS §120): every line your own contracts wrote about you. Your LAU's SHIO (LAU.On().Shio)
## emits `LogEvent(uint64 Soul, uint64 Aura, string)` (the Void's topic, Contracts.TOPIC_VOID_CHAT, but from the SHIO's own
## address) when her contracts act on you: "Added to Yi.Nu" and "Cone Installed In Zheng Sigma" at its birth, "Username set
## to …", "Alias[…] set to …", "Withdraw Of <wei> <token> To <wallet>", "Left Play". Its owner (your wallet) may add a line
## of its own: SHIO.Log(Soul, Aura, line) (0xdaeee482, ≈ 33k gas; anyone else reverts OwnableUnauthorizedAccount). Such a
## line is public on chain for good, and the panel says so before you sign. Pure: parsing, kinds, the write and its proof.

const MAX_BYTES := 140  ## ours: a journal line is a line (the contract takes any string)
const WRITE_LABEL := "Write a line in your journal"

## Her contracts' own lines, by their opening words → a kind and plain words (ours). Anything else is a line someone wrote.
const KINDS := [
	["Added to Yi.Nu", "born", "your SHIO was made (YI's Nu)"],
	["Cone Installed In", "born", "its Cone was installed"],
	["Username set to ", "name", "your username was set"],
	["Alias[", "alias", "an alias was set"],
	["Withdraw Of ", "withdraw", "tokens came out of your LAU"],
	["Left Play", "left", "you left play"],
]


## One SHIO log → {block, log_index, tx, soul, aura, text, kind, gloss}, or {} if it is not this SHIO's LogEvent.
static func parse(log: Dictionary, shio: String) -> Dictionary:
	if String(log.get("address", "")).to_lower() != shio.to_lower():
		return {}
	var ts: Array = log.get("topics", [])
	if ts.is_empty() or String(ts[0]).to_lower() != Contracts.TOPIC_VOID_CHAT:
		return {}
	var data := String(log.get("data", ""))
	if Abi.strip0x(data).length() < 192:
		return {}
	var v := Abi.decode(["uint64", "uint64", "string"], data)
	var text := String(v[2])
	var k := kind_of(text)
	return {"block": String(log.get("blockNumber", "0x0")).hex_to_int(), "log_index": String(log.get("logIndex", "0x0")).hex_to_int(),
		"tx": String(log.get("transactionHash", "")), "soul": BigInt.to_decimal(BigInt.from_hex(v[0])),
		"aura": BigInt.to_decimal(BigInt.from_hex(v[1])), "text": text, "kind": k[0], "gloss": k[1]}


## [kind, plain words]: hers by its opening words, else "own" (a line written with SHIO.Log).
static func kind_of(text: String) -> Array:
	for k in KINDS:
		if text.begins_with(String(k[0])):
			return [String(k[1]), String(k[2])]
	return ["own", "a line written in it"]


## The SHIO's lines in chain order, de-duplicated.
static func lines(logs: Array, shio: String) -> Array:
	var out: Array = []
	var seen := {}
	for lg in logs:
		var k := LogScanner.log_key(lg)
		if seen.has(k):
			continue
		seen[k] = true
		var l := parse(lg, shio)
		if not l.is_empty():
			out.append(l)
	out.sort_custom(func(a, b): return a["block"] < b["block"] or (a["block"] == b["block"] and a["log_index"] < b["log_index"]))
	return out


## Her text as shown: long addresses shortened (the tooltip keeps the whole line).
static func shown(text: String) -> String:
	var re := RegEx.create_from_string("0x[0-9a-fA-F]{40}")
	var out := text
	for m in re.search_all(text):
		out = out.replace(m.get_string(), AccessGates.short(m.get_string()))
	return out


## The identity card's line: "journal  14 lines · newest: Withdraw Of … (block N)" / "—".
static func card_line(read: Dictionary) -> String:
	if read.is_empty():
		return "journal  reading your SHIO…"
	if not bool(read.get("ok", false)):
		return "journal  — (%s)" % String(read.get("error", "not read"))
	var ls: Array = read.get("lines", [])
	if ls.is_empty():
		return "journal  no line yet (SHIO %s, read at block %d)" % [AccessGates.short(String(read["shio"])), int(read["block"])]
	var last: Dictionary = ls[ls.size() - 1]
	return "journal  %d line%s · newest: %s (block %d)" % [ls.size(), "" if ls.size() == 1 else "s", shown(String(last["text"])).left(48), int(last["block"])]


## The write as a call: SHIO.Log(your Soul, your Aura, line). Soul and Aura are your own as read (never typed).
static func write_plan(shio: String, soul: String, aura: String, text: String) -> Dictionary:
	var t := text.strip_edges()
	if shio == "":
		return {"ok": false, "error": "Your SHIO was not read: nothing is sent on a guess."}
	if soul == "" or aura == "":
		return {"ok": false, "error": "Your Soul and Aura were not read: nothing is sent on a guess."}
	if t == "":
		return {"ok": false, "error": "Write something first."}
	if t.to_utf8_buffer().size() > MAX_BYTES:
		return {"ok": false, "error": "A journal line is at most %d bytes (this is %d)." % [MAX_BYTES, t.to_utf8_buffer().size()]}
	return {"ok": true, "error": "", "label": WRITE_LABEL, "to": shio.to_lower(), "sig": "Log(uint64,uint64,string)", "args": [soul, aura, t]}


## The receipt carries your SHIO's LogEvent with exactly this line.
static func verify_write(receipt: Dictionary, shio: String, text: String) -> Dictionary:
	for lg in receipt.get("logs", []):
		var l := parse(lg, shio)
		if not l.is_empty() and String(l["text"]) == text.strip_edges():
			return {"ok": true, "line": l, "message": ""}
	return {"ok": false, "line": {}, "message": "the receipt carries no line from your SHIO with these words"}
