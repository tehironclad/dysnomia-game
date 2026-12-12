class_name NymRead
extends RefCounted
## Reads for her acronym game (WP 20.16, `Nym`): a round's letters, `RandomAcronym(MAX_LENGTH)` as an eth_call AT the
## round's block (never sent), and her referee, `CheckAcronym(letters, phrase)` for every answer in one Multicall3 call
## at the head. Letters are cached per round (they never change); verdicts per (letters, phrase). An unread answer is
## not cached: the next read asks again. Not pure (Chain).

static var _letters := {}   ## round block → {state, letters?, why?}
static var _verdicts := {}  ## "LETTERS|phrase" → bool


static func cached_letters(rnd: int) -> Dictionary:
	return _letters.get(rnd, {})


## The round's letters: {state: "read", letters} | {state: "reverts", why} | {state: "unread"}.
static func letters(rnd: int) -> Dictionary:
	if rnd <= 0:
		return {"state": "unread"}
	if _letters.has(rnd):
		return _letters[rnd]
	var data := Abi.encode_call("RandomAcronym(uint8)", [Nym.MAX_LENGTH])
	var r: Dictionary = await Chain.rpc.eth_call(Contracts.STRINGS, data, "", "0x%x" % rnd)
	var out := Nym.letters_of(r)
	if String(out["state"]) != "unread":
		_letters[rnd] = out  # a block's answer never changes
	return out


static func verdict(letters_t: String, phrase: String):
	return _verdicts.get("%s|%s" % [letters_t, phrase], null)


## Her referee for each phrase: {phrase: true|false}; a phrase whose answer didn't come back is left out ("—").
static func referee(letters_t: String, phrases: Array) -> Dictionary:
	var out := {}
	var ask: Array = []
	for p in phrases:
		var v = verdict(letters_t, String(p))
		if v != null:
			out[String(p)] = v
		elif not String(p) in ask:
			ask.append(String(p))
	if ask.is_empty() or letters_t == "":
		return out
	var calls: Array = []
	for p in ask:
		calls.append(Multicall.make_call(Contracts.STRINGS, "CheckAcronym(string,string)", [letters_t, p]))
	var res: Array = await Chain.multicall.run(calls)
	for i in ask.size():
		if i >= res.size() or res[i] == null:
			continue
		var v = Multicall.value(res[i], ["bool"])
		if v != null:
			out[ask[i]] = bool(v[0])
			_verdicts["%s|%s" % [letters_t, ask[i]]] = bool(v[0])
	return out


## WP 26.8: the round as it stands now, for the panel and the plaza's sign alike: {head, rnd, letters, rows, covered}.
## `known` = what the caller already holds ({rnd, letters}): the letters are read again only for a new round.
## Not pure (Chain); a head that isn't read gives rnd −1 and letters unread ("—").
static func board_now(feed: RoomFeed, known: Dictionary = {}) -> Dictionary:
	var head: int = await Chain.refresh_head()
	var rnd := Nym.round_of(head)
	var lt: Dictionary = known.get("letters", {}) if int(known.get("rnd", -2)) == rnd else {}
	if lt.is_empty() or String(lt.get("state", "")) in ["", "reading", "unread"]:
		lt = await letters(rnd)
	var ans := Nym.answers(feed.lines if feed != null else [], rnd)
	var verdicts := {}
	if String(lt.get("state", "")) == "read" and not ans.is_empty():
		verdicts = await referee(String(lt["letters"]), ans.map(func(a): return String(a["phrase"])))
	var oldest := -1
	if feed != null:
		for l in feed.lines:
			var b := int(l.get("block", -1))
			if b >= 0 and (oldest < 0 or b < oldest):
				oldest = b
	return {"head": head, "rnd": rnd, "letters": lt, "rows": Nym.board(ans, verdicts),
		"covered": feed != null and Nym.covered(feed.loaded_limit > 0 and not feed.loading, feed.scanned_from, feed.capped, oldest, rnd)}

