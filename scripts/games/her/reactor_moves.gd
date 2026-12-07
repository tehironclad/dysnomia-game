class_name ReactorMoves
extends RefCounted
## Getting and placing her reactor tokens (LEARNINGS §65), shared by her furnace and her Court. Nothing here writes: it
## opens the game's own flows (the Swap Hall's SwapPanel: PulseX, quoted, simulated, signed by you, the receipt read;
## HoldingsPanel: wallet → LAU through the token's own transfer, its Transfer log checked), preset to the token at hand.
##
## The facts behind it (LEARNINGS §4, §19, §35): Beat needs four holdings: Fomalhaute on your LAU, Fornax on your LAU
## (more than dust), some Tethys and some qZů anywhere. Your Epibar per Su = Fornax on your LAU ÷ your entropy, which CHO
## rewrites on every call. Every one of them (and AFFECTION) has a WPLS pool on PulseX.

## Her Court's four singing bears and the Beat holding each one stands for (AuncientCourt.BEARS index → Readiness key).
## Which bear stands for which holding is ours.
const SINGERS := {1: "fomalhaute", 2: "fornax", 3: "tethys", 4: "qzu"}
const NAMES := {"fomalhaute": "Fomalhaute", "fornax": "Fornax", "tethys": "Tethys", "qzu": "qZů (Phobos)", "affection": "AFFECTION"}
## Where each must be held for Beat (Readiness.verdicts).
const WHERE := {"fomalhaute": "on your LAU", "fornax": "on your LAU, more than dust", "tethys": "anywhere", "qzu": "anywhere"}
const ON_LAU := ["fomalhaute", "fornax"]


static func address_of(key: String) -> String:
	return String(PlayerState.TOKENS.get(key, "")).to_lower()


## Pure: what fixes a holding's verdict (Readiness.verdicts): [] when it passes, else some of "buy" / "place".
static func fix_for(key: String, verdict: String) -> Array:
	match verdict:
		"ok":
			return []
		"wrong-place":
			return ["place"]
		"round":
			return ["buy"]  # a little more makes the total no longer round
		"missing", "low", "thin":
			return ["buy", "place"] if ON_LAU.has(key) else ["buy"]
	return ["buy"]


## Pure: your flywheel in words: the Fornax that feeds your Epibar, where it sits, and the rule. `ps` may be null.
static func flywheel_lines(ps: PlayerState) -> PackedStringArray:
	var out: PackedStringArray = []
	if ps == null or ps.wallet == "":
		out.append("Your flywheel: — (connect a wallet: it is the Fornax on your LAU).")
		return out
	var read: Dictionary = ps.holdings_read.get("fornax", {})
	var lau_read := bool(read.get("lau", false))
	out.append("Your flywheel: %s Fornax on your LAU · %s in your wallet · block %d." % [
		HerDesk.tokens_or_dash(ps.balance("fornax", "lau"), lau_read and ps.has_lau()),
		HerDesk.tokens_or_dash(ps.balance("fornax", "wallet"), bool(read.get("wallet", false))), ps.block])
	out.append("Each Su adds Fornax on your LAU ÷ your entropy to your Epibar (CHO rewrites your entropy on every call, so each stoke draws its own amount). Fornax in your wallet does not count.")
	return out


## The Swap Hall's panel over whatever is open, the token at hand selected. `exchanges` (a territory's) is used when
## there is one, so the player pauses as it does at the hall (returns null); else a panel of its own (the Void, the front
## door), returned so its host can pause its player until `closed`.
static func open_swap(host: Node, token_key: String, exchanges = null) -> SwapPanel:
	var addr := address_of(token_key)
	if exchanges != null and is_instance_valid(exchanges) and exchanges.swap_panel != null:
		exchanges.swap_panel.prefer = addr
		exchanges.open_swap()
		return null
	var layer := CanvasLayer.new()
	layer.layer = 97
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var sp := SwapPanel.new()
	sp.prefer = addr
	center.add_child(sp)
	host.get_tree().root.add_child(layer)
	sp.setup("", "her reactors", "")
	sp.closed.connect(func():
		layer.queue_free()
		Session.refresh())
	sp.open()
	return sp


## "Where to keep it" (HoldingsPanel) on its own, preset to the token and wallet → LAU. Returns a layer whose
## `closed(score)` fires when it is closed (HerGameSpots / the places pause the player on it).
static func open_holdings(host: Node, token_key: String) -> CanvasLayer:
	var layer := HoldingsLayer.new()
	host.get_tree().root.add_child(layer)
	layer.panel.preset(token_key, 0)
	return layer
