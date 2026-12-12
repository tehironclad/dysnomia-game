class_name PostBoxes
extends RefCounted
## The town's post (WP 20.10, LEARNINGS §126): her HOUDINI MAIL wall in the post office. Hers (repro proof, Appendix A1,
## "HOUDINI MAIL 0x0770, 704 Boxes, 768 Reg"): Mailboxes = 704, Window Registry = 768, Scoreboard FUs = 64, Delivered = 64,
## Free = 640 (11 strata), 64-byte slots: 704 = 11 strata × 64. Ours: the wall is her 11 strata of 64 boxes; your box is
## your wallet mod 704 (as her Aura is a wallet mod MotzkinPrime); its letters are what the game already holds for you,
## each with its block: the away card's entries (AwayDiff, read from the chain) and the unread notes under the bell
## (Alerts' mentions, arrivals, crowns, gifts, meetings; invites from the game server). Nothing new is read for it.
## States: "unread" (no wallet, or the away card not read yet): dark, "—", never "empty"; "reading"; "first" (the first
## visit on this computer: nothing to compare yet, so no letters can be said to be missing); "quiet" (read, nothing since
## block N); "letters" (it glows). Other players' boxes are dark: their mail is theirs. Pure.

const BOXES := 704      ## hers: Mailboxes
const STRATA := 11      ## hers: 11 strata
const PER := 64         ## hers: 64 (Scoreboard FUs, Delivered, the slot width)
const REGISTRY := 768   ## hers: Window Registry (704 + 64)
const DELIVERED := 64   ## hers: "64/704 Delivered"
const LETTERS_MAX := 12 ## ours: the panel's list


## Your box: wallet mod 704, or -1 without a wallet.
static func box_of(wallet: String) -> int:
	var w := wallet.strip_edges().to_lower()
	if w.length() != 42 or not w.begins_with("0x"):
		return -1
	return BigInt.mod_int(BigInt.from_hex(w), BOXES)


## Where box n sits on her wall: stratum (row, 0 = top) and column (0…63).
static func cell(n: int) -> Vector2i:
	if n < 0 or n >= BOXES:
		return Vector2i(-1, -1)
	return Vector2i(n % PER, n / PER)


## "№ 630 · stratum 10, slot 54" (1-based as a post office numbers them).
static func label(n: int) -> String:
	if n < 0:
		return "—"
	var c := cell(n)
	return "№ %d · stratum %d, slot %d" % [n, c.y + 1, c.x + 1]


## The letters in your box: the away card's entries first (newest block first), then the unread notes.
##   away_state: Alerts.away_state (hidden | reading | ready); card: Alerts.away_card; notes: Invites.notes.
## → {state, box, letters: [{title, sub, block, tx, go, kind, from}], since, block}
static func open(wallet: String, away_state: String, card: Dictionary, notes: Array) -> Dictionary:
	var box := box_of(wallet)
	var out := {"state": "unread", "box": box, "letters": [], "since": -1, "block": -1}
	if box < 0:
		return out
	var letters: Array = []
	if away_state == "ready" and not card.is_empty() and not bool(card.get("first", false)):
		for e in card.get("entries", []):
			if String(e.get("kind", "")) == "more":
				letters.append({"title": String(e.get("title", "")), "sub": String(e.get("sub", "")), "block": -1, "tx": "", "go": e.get("go", {}),
					"kind": "more", "from": "the away card"})
				continue
			letters.append({"title": String(e.get("title", "")), "sub": String(e.get("sub", "")), "block": int(e.get("block", -1)),
				"tx": String(e.get("tx", "")), "go": e.get("go", {}), "kind": String(e.get("kind", "")), "from": "the chain"})
	letters.sort_custom(func(a, b): return int(a["block"]) > int(b["block"]))
	var noted: Array = []
	for i in range(notes.size() - 1, -1, -1):
		var x: Dictionary = notes[i]
		if bool(x.get("read", true)):
			continue
		var go: Dictionary = x.get("go", {})
		noted.append({"title": String(x.get("text", "")), "sub": "", "block": int(go.get("block", -1)), "tx": "",
			"go": go, "kind": String(x.get("kind", "")), "from": "the bell", "n": int(x.get("n", 0))})
	letters.append_array(noted)
	out["letters"] = letters.slice(0, LETTERS_MAX)
	out["more"] = maxi(letters.size() - LETTERS_MAX, 0)
	out["since"] = int(card.get("since", -1))
	out["block"] = int(card.get("block", -1))
	if not letters.is_empty():
		out["state"] = "letters"
	elif away_state == "reading":
		out["state"] = "reading"
	elif bool(card.get("first", false)):
		out["state"] = "first"  # Alerts hides a first visit's card (nothing to compare), but it was read
	elif away_state == "ready" and not card.is_empty():
		out["state"] = "quiet"
	return out


## A letter's line: "block 28,264,051 · 3 new lines in Zürich QING" / "the bell · an invite to pool" (its `sub` goes under it).
static func letter_line(l: Dictionary) -> String:
	var b := int(l.get("block", -1))
	var where := ("block %s" % TokenFormat.group(str(b))) if b >= 0 else String(l.get("from", ""))
	return "%s · %s" % [where, String(l.get("title", ""))]


## The box's one line (the wall's plaque, the prompt, the panel's head).
static func status_line(o: Dictionary) -> String:
	var box := int(o.get("box", -1))
	if box < 0:
		return "Your box: — (connect a wallet: your box is your wallet mod 704)"
	var n := (o.get("letters", []) as Array).size() + int(o.get("more", 0))
	match String(o.get("state", "unread")):
		"letters":
			return "Box %d: %d letter%s for you" % [box, n, "" if n == 1 else "s"]
		"reading":
			return "Box %d: reading what came since your last visit…" % box
		"first":
			return "Box %d: your first visit on this computer; letters start from now (block %s)" % [box, TokenFormat.group(str(o.get("block", -1)))]
		"quiet":
			return "Box %d: nothing new since block %s (read at block %s)" % [box, TokenFormat.group(str(o.get("since", -1))), TokenFormat.group(str(o.get("block", -1)))]
	return "Box %d: —" % box


## The wall's tint for a box: 0 = dark (not yours, or unread), 1 = yours, quiet/first/reading, 2 = yours, letters.
static func glow_of(n: int, o: Dictionary) -> int:
	if n != int(o.get("box", -1)) or n < 0:
		return 0
	return 2 if String(o.get("state", "")) == "letters" else (1 if String(o.get("state", "")) != "unread" else 0)
