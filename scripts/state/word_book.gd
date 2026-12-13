class_name WordBook
extends RefCounted
## The word book (WP 20.7, LEARNINGS §127), kept on this computer beside Seek. A word is CAUGHT when a seek finds it in a
## real room line (that line's QING, block and tx); WRITTEN when a line of your own that says it is read back from the
## chain after its receipt (ChatFeed.posted: the line's block and tx); CARRIED when it is written in another QING than
## the one it was caught in. A kept line (Seek's "Keep it") goes in your pack. Nothing here is on chain or shared; it is
## "this computer", one book per wallet ("guest" without one). Tool runs keep it in memory only. Pure apart from load/save.

const PATH := "user://word_book.cfg"
const KEPT_MAX := 40   ## ours: one line a landing of her 40
const WORDS_MAX := 200

static var _tool_book := {}  ## tool runs: the books, in memory only


static func empty() -> Dictionary:
	return {"words": {}, "kept": []}


## A seek found `word` in `line` (a room line: qing, name, block, tx): caught there, the first time only.
static func catch_word(book: Dictionary, word: String, line: Dictionary) -> Dictionary:
	var b := _norm(book)
	if word == "" or not Seek.says(line, word):
		return b
	var words: Dictionary = b["words"]
	if words.has(word) or words.size() >= WORDS_MAX:
		return b
	words[word] = {"caught": {"qing": String(line.get("qing", "")), "block": int(line.get("block", -1)), "tx": String(line.get("tx", "")),
		"speaker": String(line.get("name", ""))}, "written": [], "carried": []}
	return b


## Lines of yours, read back from the chain after their receipt (ChatFeed.posted): every caught word they say is written
## (once a tx), and carried when its QING is not where it was caught.
static func on_posted(book: Dictionary, lines: Array) -> Dictionary:
	var b := _norm(book)
	var words: Dictionary = b["words"]
	for w in words:
		var e: Dictionary = words[w]
		for l in lines:
			if not Seek.says(l, String(w)):
				continue
			var tx := String(l.get("tx", ""))
			if tx == "" or (e["written"] as Array).any(func(x): return String(x["tx"]) == tx):
				continue
			var q := String(l.get("qing", ""))
			e["written"].append({"qing": q, "block": int(l.get("block", -1)), "tx": tx})
			if q != "" and q != String(e["caught"]["qing"]) and not (e["carried"] as Array).has(q):
				e["carried"].append(q)
	return b


## Keep a found line (in your pack): once a line (tx + log index), at most KEPT_MAX, the oldest kept dropped.
static func keep(book: Dictionary, line: Dictionary, word: String) -> Dictionary:
	var b := _norm(book)
	var k := "%s#%d" % [String(line.get("tx", "")), int(line.get("log_index", -1))]
	for x in b["kept"]:
		if String(x["key"]) == k:
			return b
	b["kept"].append({"key": k, "qing": String(line.get("qing", "")), "name": String(line.get("name", "")),
		"text": String(line.get("text", "")), "block": int(line.get("block", -1)), "tx": String(line.get("tx", "")), "word": word})
	if (b["kept"] as Array).size() > KEPT_MAX:
		b["kept"] = (b["kept"] as Array).slice((b["kept"] as Array).size() - KEPT_MAX)
	return b


## The book's rows, most travelled first: "word · caught in <town> (block N) · written ×k · carried to m".
static func rows(book: Dictionary, names: Dictionary = {}) -> Array:
	var b := _norm(book)
	var out: Array = []
	for w in b["words"]:
		var e: Dictionary = b["words"][w]
		var q := String(e["caught"]["qing"])
		out.append({"word": String(w), "written": (e["written"] as Array).size(), "carried": (e["carried"] as Array).size(),
			"block": int(e["caught"]["block"]), "line": "%s · caught in %s (block %s) · written ×%d · carried to %d QING%s" % [
				String(w), String(names.get(q, NetProto.short_wallet(q))), TokenFormat.group(str(int(e["caught"]["block"]))),
				(e["written"] as Array).size(), (e["carried"] as Array).size(), "" if (e["carried"] as Array).size() == 1 else "s"]})
	out.sort_custom(func(a, b2): return a["carried"] > b2["carried"] or (a["carried"] == b2["carried"] and (a["written"] > b2["written"]
		or (a["written"] == b2["written"] and String(a["word"]) < String(b2["word"])))))
	return out


## The pack's rows for the kept lines and the book (Pack.local).
static func pack_rows(book: Dictionary) -> Array:
	var b := _norm(book)
	var out: Array = []
	var kept: Array = b["kept"]
	if not kept.is_empty():
		var last: Dictionary = kept[kept.size() - 1]
		out.append({"key": "kept_lines", "name": "Kept lines · %d" % kept.size(), "what": "Room lines you found seeking and kept; the newest: %s" % Seek.quote_of(last),
			"where": Pack.THIS_COMPUTER, "block": int(last["block"]), "tx": String(last["tx"])})
	var words: Dictionary = b["words"]
	if not words.is_empty():
		var carried := 0
		for w in words:
			if not (words[w]["carried"] as Array).is_empty():
				carried += 1
		out.append({"key": "word_book", "name": "Word book · %d word%s" % [words.size(), "" if words.size() == 1 else "s"],
			"what": "Words caught seeking room lines; %d carried to another QING in a line of yours" % carried, "where": Pack.THIS_COMPUTER,
			"block": -1, "tx": ""})
	return out


static func _norm(book: Dictionary) -> Dictionary:
	var b := book.duplicate(true)
	if not b.has("words") or not (b["words"] is Dictionary):
		b["words"] = {}
	if not b.has("kept") or not (b["kept"] is Array):
		b["kept"] = []
	return b


static func _who(wallet: String) -> String:
	return wallet.to_lower() if wallet != "" else "guest"


static func load_for(wallet: String) -> Dictionary:
	if Levels.tool_run():
		return _norm(_tool_book.get(_who(wallet), {}))
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return empty()
	return _norm(cf.get_value("books", _who(wallet), {}))


static func save_for(wallet: String, book: Dictionary) -> void:
	if Levels.tool_run():
		_tool_book[_who(wallet)] = _norm(book)
		return
	var cf := ConfigFile.new()
	cf.load(PATH)
	cf.set_value("books", _who(wallet), _norm(book))
	cf.save(PATH)
