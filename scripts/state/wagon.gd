class_name Wagon
extends RefCounted
## Your wagon (Phase 13.2, LEARNINGS §68; the spine, docs/DESIGN_SPINE_2026-12-07.md §3.3). Pure. The wagon is ours: the
## four holdings META.Beat needs (LEARNINGS §4) drawn as its four wheels, so "can I Beat?" reads as "are my wheels on?".
##   Fomalhaute on your LAU · Fornax on your LAU (more than dust) · some Tethys anywhere · some qZů anywhere.
## A wheel is one of:
##   sound   the holding passes (Readiness.verdicts "ok")
##   cracked held, but thin or round: Beat can fail in some blocks (verdicts "thin" / "round")
##   off     missing, only dust, or held in the wrong place: Beat panics (0x12) (verdicts "missing" / "low" / "wrong-place")
##   grey    not read: no readiness yet, or a balance it depends on failed to read. Never shown as off.
## The wagon rolls only when the readiness probe passes (Readiness.state ready / fragile), which is the chain's word; the
## wheels say why it doesn't. Everything carries the probe's block. Nothing here reads or writes.

const KEYS := ["fomalhaute", "fornax", "tethys", "qzu"]
const SHORT := {"fomalhaute": "Fomalhaute", "fornax": "Fornax", "tethys": "Tethys", "qzu": "qZů"}
## The holders a wheel's verdict depends on (PlayerState.holdings_read): the two on the LAU need the LAU read; the two
## "anywhere" need every holder read before a short total can be called short.
const DEPENDS := {"fomalhaute": ["lau"], "fornax": ["lau"], "tethys": ["wallet", "lau", "yue"], "qzu": ["wallet", "lau", "yue"]}


## Pure: the wheel for a verdict. `read` = PlayerState.holdings_read[key] (holder → bool; an absent holder is a true zero:
## no LAU or no YUE yet). A verdict that isn't a pass becomes grey when a balance behind it failed to read.
static func wheel_state(key: String, verdict: String, read: Dictionary) -> String:
	if verdict == "":
		return "grey"
	if verdict == "ok":
		return "sound"
	for h in DEPENDS.get(key, []):
		if read.has(h) and not bool(read[h]):
			return "grey"
	match verdict:
		"thin", "round":
			return "cracked"
		"missing", "low", "wrong-place":
			return "off"
	return "grey"


## Pure: the four wheels. `rd` a Readiness or null; `ps` a PlayerState or null (only its read flags and wallet balances
## are used, to say what fixes a wheel).
static func wheels(rd, ps) -> Array:
	var out: Array = []
	var usable: bool = rd != null and String(rd.state) != "unknown"
	for key in KEYS:
		var v: Dictionary = rd.holdings.get(key, {}) if usable else {}
		var verdict := String(v.get("verdict", ""))
		var read: Dictionary = ps.holdings_read.get(key, {}) if ps != null else {}
		var st := wheel_state(key, verdict, read)
		var fix := ""
		if st == "off" or st == "cracked":
			var f := ReactorMoves.fix_for(key, verdict)
			var in_wallet: bool = ps != null and not BigInt.is_zero(ps.balance(key, "wallet"))
			var has_lau: bool = ps != null and ps.has_lau()
			fix = "place" if f.has("place") and in_wallet and has_lau else ("buy" if f.has("buy") or f.has("place") else "")
		out.append({"key": key, "name": SHORT[key], "where": ReactorMoves.WHERE[key], "state": st, "verdict": verdict,
			"detail": String(v.get("detail", "")) if st != "grey" else "—", "fix": fix})
	return out


## Pure: the whole wagon. state: no-wallet | reading | unknown | no-lau | no-yue | blocked | stuck | rolls | fragile.
static func of(rd, ps, wallet: String) -> Dictionary:
	var w := {"wheels": wheels(rd, ps), "block": -1, "rolls": false}
	if wallet == "":
		w["state"] = "no-wallet"
		w["headline"] = "Your wagon: — (connect a wallet: its wheels are read from it, its LAU and its YUE)."
		return w
	if rd == null:
		w["state"] = "reading"
		w["headline"] = "Your wagon: reading your four holdings…"
		return w
	w["block"] = int(rd.block)
	var n := count(w["wheels"])
	var at := " · block %d" % rd.block if rd.block >= 0 else ""
	match String(rd.state):
		"unknown":
			w["state"] = "unknown"
			w["headline"] = "Your wagon: — (%s)." % rd.reason
		"no-account":
			w["state"] = "no-lau"
			w["headline"] = "No wagon yet: it needs a LAU to stand on (the Void makes one)%s." % at
		"not-started":
			w["state"] = "no-yue"
			w["headline"] = "No wagon yet: your LAU has no YUE (SEI.Start), and Beat says NotStarted%s." % at
		"blocked":
			w["state"] = "blocked"
			w["headline"] = "The wagon is chocked: %s%s" % [rd.reason, at]
		"ready", "fragile":
			w["state"] = "ready" if rd.state == "ready" else "fragile"
			w["rolls"] = true
			w["headline"] = ("The wagon rolls: Beat passes from your wallet%s." if rd.state == "ready"
				else "The wagon rolls, but it wobbles: Beat passes in the probe's order only%s.") % at
		_:
			w["state"] = "stuck"
			w["headline"] = "The wagon is stuck: %d of 4 wheels on%s%s." % [n["sound"], at,
				(" (%d unread)" % n["grey"]) if n["grey"] > 0 else ""]
	return w


static func count(ws: Array) -> Dictionary:
	var n := {"sound": 0, "cracked": 0, "off": 0, "grey": 0}
	for wh in ws:
		n[wh["state"]] = int(n[wh["state"]]) + 1
	return n


## Pure: one short line for the HUD tracker: the wheels that are off or cracked, by name ("" when nothing to say).
static func short(w: Dictionary) -> String:
	var off: PackedStringArray = []
	var cracked: PackedStringArray = []
	var grey := 0
	for wh in w.get("wheels", []):
		match String(wh["state"]):
			"off": off.append(String(wh["name"]))
			"cracked": cracked.append(String(wh["name"]))
			"grey": grey += 1
	var n := count(w.get("wheels", []))
	var parts: PackedStringArray = ["wheels %d/4" % n["sound"]]
	if not off.is_empty():
		parts.append("off: " + ", ".join(off))
	if not cracked.is_empty():
		parts.append("cracked: " + ", ".join(cracked))
	if grey > 0:
		parts.append("%d unread" % grey)
	return " · ".join(parts)


## Pure: the wagon in words (the panel's text, and the Heart's when it can't be drawn).
static func lines(w: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = [String(w.get("headline", ""))]
	for wh in w.get("wheels", []):
		var mark: String = {"sound": "✓", "cracked": "~", "off": "✗", "grey": "—"}.get(String(wh["state"]), "—")
		var fix_words := ""
		match String(wh["fix"]):
			"buy": fix_words = "  → buy some (PulseX)%s" % (", then put it on your LAU" if ReactorMoves.ON_LAU.has(wh["key"]) else "")
			"place": fix_words = "  → move it from your wallet to your LAU"
		out.append("%s %s · %s%s%s" % [mark, wh["name"], wh["where"], "" if wh["state"] == "sound" else " · " + String(wh["detail"]), fix_words])
	return out
