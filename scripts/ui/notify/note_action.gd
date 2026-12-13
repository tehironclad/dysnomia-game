class_name NoteAction
extends RefCounted
## Pure (WP 15.1): the one button a note under the bell (and its toast) carries. Invites and games keep
## their own row (NotificationPanel._actions: Accept / Decline / Cancel / Sit down); this is every other note.
##
##   of(note, ctx) → {}                                   no button (an invite, a game note, nothing to do)
##                 → {label, go, tip, disabled: bool}      the button; `go` is Alerts.go's target
##
## note: an Invites note ({kind, text, ref, go, place}); ctx (all optional):
##   here      the territory you stand in ("" on the front door or in a place)
##   opps      true where an Opportunities panel opens (a territory, the front door)
##   war_qing  where the war table would open (here, else your top QING by Hypobar; "" none)
##   war_name  that QING's name
##
## What each kind does (Alerts.go carries it out):
##   mention  open the room's history at the line (going there first when it is another QING's room)
##   arrive   go to that QING; already there: say hello (the chat bar)
##   crown    "Win it back": Opportunities (leads within reach: the Su it takes to pass, at one block);
##            where no panel opens, go to that QING
##   world    the war table (at war_qing); with no QING of yours: disabled, with why
##   meeting  (15.2) go to that QING
##   gift     (16.2) "Where to keep it" (HoldingsPanel), preset to the gift's token, wallet ← LAU or on to your YUE
##   land     (29.1) "Win it back": the war table at that QING, the lost cell picked (go carries Code's two arguments)

const KINDS := ["mention", "arrive", "crown", "world", "meeting", "gift", "land"]


static func of(note: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var kind := String(note.get("kind", ""))
	if not KINDS.has(kind):
		return {}
	var go: Dictionary = note.get("go", {})
	var here := String(ctx.get("here", "")).to_lower()
	var q := String(go.get("qing", "")).to_lower()
	var place := String(note.get("place", ""))
	if place == "":
		place = _short(q)
	match kind:
		"mention":
			if q == "" or String(go.get("key", "")) == "":
				return {}
			if q == here:
				return _btn("Open at the line", go, "The room's history, scrolled to this line (block %s)" % _block(go))
			return _btn("Go and read it", go, "Travel to %s; the room's history opens at the line once it is read" % place)
		"arrive":
			if q == "":
				return {}
			if q == here:
				return _btn("Say hello", {"to": "chat", "qing": q}, "Opens the chat bar here")
			return _btn("Go to %s" % place, {"to": "qing", "qing": q}, "Travel to %s, where they arrived" % place)
		"crown":
			if q == "":
				return {}
			if bool(ctx.get("opps", false)):
				return _btn("Win it back", {"to": "opps", "qing": q}, "What's worth doing: leads within reach, the Su it takes to pass (one block's numbers; they can react too)")
			return _btn("Go to %s" % place, {"to": "qing", "qing": q}, "Travel to %s, where you lost the lead" % place)
		"world":
			var wq := String(ctx.get("war_qing", "")).to_lower()
			if wq == "":
				var b := _btn("Open the war table", {}, "The war table stands at the World plinth of a QING of yours: join a QING first (a Su there)")
				b["disabled"] = true
				return b
			var nm := String(ctx.get("war_name", "")) if String(ctx.get("war_name", "")) != "" else _short(wq)
			var label := "Open the war table" if wq == here else "Open the war table at %s" % nm
			return _btn(label, {"to": "war", "qing": wq}, "Your sheet and the board, read from the chain; nothing is sent")
		"meeting":
			if q == "":
				return {}
			if q == here:
				return {}
			return _btn("Go to %s" % place, {"to": "qing", "qing": q}, "Travel to %s for the meeting" % place)
		"land":
			if q == "":
				return {}
			var at := "" if q == here else " at %s" % place
			return _btn("Win it back" + at, go, "The war table%s with the cell picked: your sheet, the roll against what was banked there; nothing is sent until you Code" % at)
		"gift":
			return _btn("Where to keep it", {"to": "holdings", "token": String(go.get("token", ""))},
				"Your tokens on your wallet, your LAU and your YUE; a move is yours to make (each one checked and signed)")
	return {}


## The QING the war table opens at: the one you stand in, else your top QING by Hypobar (WarReady.pick), else "".
static func war_qing(here: String, bars: Dictionary) -> String:
	if here != "":
		return here.to_lower()
	var top: Array = WarReady.pick(bars, 1)
	return String(top[0]).to_lower() if not top.is_empty() else ""


static func _btn(label: String, go: Dictionary, tip: String) -> Dictionary:
	return {"label": label, "go": go, "tip": tip, "disabled": false}


static func _block(go: Dictionary) -> String:
	var b := int(go.get("block", -1))
	return TokenFormat.group(str(b)) if b > 0 else "—"


static func _short(a: String) -> String:
	return NetProto.short_wallet(a) if a.length() >= 10 else (a if a != "" else "—")
