class_name CourtDesk
extends HerDesk
## Her Court's desk (LEARNINGS §65): her five clockwork bears (AuncientCourt) and the real Beat. The Judge keeps the
## Beat; her four singers are wound by the four holdings META.Beat needs (ReactorMoves.SINGERS, which bear stands for
## which is ours): Fomalhaute on your LAU, Fornax on your LAU (more than dust), some Tethys, some qZů. A singer whose
## holding fails sits still and silent; winding it is buying the token at the Swap Hall's panel (PulseX) and, for the two
## that must be on the LAU, putting it there (HoldingsPanel). When all four are wound, the Judge's Beat is offered:
## simulated from your wallet (Moves.beat_preview, its numbers shown), signed by you, the receipt read (status 1), then
## Session re-read; the Court sings. Readiness is Session.readiness (one probe, one block); unread is "—", never a pass.

signal beat_done(block: int)

var court: AuncientCourt
var waat := ""            ## the Waat Beat is sent for (decimal): this territory's, else Phobos's
var open_dance: Callable  ## the free dance (BearPanel)
var open_growl: Callable  ## her Growl Teacher (WP 25.1, GrowlPanel)
var open_breeder: Callable  ## her DNA breeder (WP 25.2, BreederPanel)
var hold: Callable        ## func(closed: Signal): the place pauses its player until an overlay this opens is closed
var _preview: Dictionary = {}
var _busy := false


func _init() -> void:
	title = "COURT · THE JUDGE'S BEAT"
	accent = Color("#ef4444")


func _ready() -> void:
	super._ready()
	if not Session.changed.is_connected(_on_session):
		Session.changed.connect(_on_session)


func _exit_tree() -> void:
	if Session.changed.is_connected(_on_session):
		Session.changed.disconnect(_on_session)


func _on_session() -> void:
	if not _busy and _preview.is_empty():
		refill()


func _fill() -> void:
	var rd: Readiness = Session.readiness
	if not _preview.is_empty():
		_fill_preview()
		return
	fact("The Judge keeps the Beat. The four singers are wound by the four holdings META.Beat needs; a bear whose holding fails sits still and silent.", true)
	if Session.wallet == "":
		fact("Your holdings: — (connect a wallet: they are read from it, its LAU and its YUE).")
	elif rd == null:
		fact("Your holdings: reading…")
	else:
		fact("Your Beat: %s · read at block %d." % [state_words(rd), rd.block], false,
			Color("#7dffb0") if rd.state == "ready" else (Color("#ffd27a") if rd.state == "fragile" else Color(0, 0, 0, 0)))
	var ps: PlayerState = Session.player
	for i in ReactorMoves.SINGERS:
		var key := String(ReactorMoves.SINGERS[i])
		var v: Dictionary = rd.holdings.get(key, {}) if rd else {}
		var verdict := String(v.get("verdict", ""))
		if court:
			court.set_wound(i, verdict, String(v.get("detail", "")))
		var who := String(AuncientCourt.BEARS[i]["role"])
		fact("%s · %s %s · %s" % [who, ReactorMoves.NAMES[key], ReactorMoves.WHERE[key],
			("✓ " if verdict == "ok" else "✗ ") + String(v.get("detail", "")) if verdict != "" else "—"])
		var fix := ReactorMoves.fix_for(key, verdict) if verdict != "" else []
		if fix.is_empty():
			continue
		var in_wallet := ps != null and not BigInt.is_zero(ps.balance(key, "wallet"))
		if fix.has("place") and in_wallet and ps.has_lau():
			move("WIND %s  ·  put %s on your LAU" % [who, ReactorMoves.NAMES[key]],
				"Move it from your wallet to your LAU (its own transfer, the Transfer log checked, then re-read).", _place.bind(key))
		else:
			move("WIND %s  ·  buy %s" % [who, ReactorMoves.NAMES[key]],
				"PLS → %s on PulseX at the Swap Hall's panel: a little is enough (≥ 0.001)%s." % [ReactorMoves.NAMES[key],
					", then put it on your LAU" if fix.has("place") else ""], _buy.bind(key))
	var ready := rd != null and (rd.state == "ready" or rd.state == "fragile")
	move("THE JUDGE'S BEAT  ·  META.Beat",
		"Simulated from your wallet first (Dione, Charge, Deimos, your range Yeo); you sign; the receipt is read. Beat reacts at Phobos: your bars there grow." if ready
			else "Wind all four singers first: Beat reverts (0x12) while a holding is missing.", _beat, ready and not _busy)
	if open_growl.is_valid():
		move("GROWL LESSONS  ·  free  ·  the Growl Teacher", "Nine lessons: hear each target, tune your growl until the match reaches 92 %%. %s" % (
			"Passed: " + GrowlBook.line(GrowlBook.passed(Session.wallet)) + "." if not GrowlBook.passed(Session.wallet).is_empty() else "A pass is kept here and your bear can growl it."), _growl)
	if open_breeder.is_valid():
		var n := LitterBook.load_for(Session.wallet).size()
		move("THE DUST ARENA  ·  free  ·  the DNA breeder", "Two lines said on the Void's board are the parents; fight for one on the floor east of the deck; the child gets the bear and the sigil. %s" % (
			("Your litter: %d (this computer)." % n) if n > 0 else "Keep a child here, or post it as your line."), _breeder)
	if open_dance.is_valid():
		move("DANCE WITH THEM  ·  free", "The four singers' lanes to the Judge's beat; wound bears sing twice as loud (double points). Nothing is signed.", _dance)


## Pure: Readiness in a few words.
static func state_words(rd: Readiness) -> String:
	match rd.state:
		"ready":
			return "READY: all four holdings in place"
		"fragile":
			return "READY, FRAGILE: " + rd.fragile_reason
		"unknown":
			return "—"
	return "NOT READY: " + rd.reason


func _fill_preview() -> void:
	fact("The Judge's Beat, simulated from your wallet at block %d:" % int(_preview["block"]), true)
	for l in _preview["lines"]:
		fact(String(l))
	var sb := signer_blocker()
	move("SIGN THE BEAT", sb if sb != "" else "Your wallet asks you to sign META.Beat; the receipt is then read from the chain.", _sign, sb == "" and not _busy)
	move("BACK", "To the Court.", func():
		_preview = {}
		refill())


## Can this session sign? (the same rule as CoreActions._signer_blocker)
static func signer_blocker() -> String:
	if Wallet.address == "":
		return "View only: connect this wallet to sign."
	if Wallet.address != Session.wallet:
		return "The connected wallet differs from the session's."
	if not Wallet.is_connected_to_chain():
		return "Switch the wallet to PulseChain (369)."
	return ""


func _beat() -> void:
	_busy = true
	say("Simulating META.Beat from your wallet…")
	var p: Dictionary = await Moves.beat_preview(Session.wallet, waat)
	_busy = false
	if not is_inside_tree():
		return
	if not p["ok"]:
		say(String(p["message"]), Color("#ffb070"))
		return
	_preview = p
	say("")
	refill()


func _sign() -> void:
	if _busy or _preview.is_empty():
		return
	_busy = true
	refill()
	say("Waiting for your wallet…")
	var res: Dictionary = await Wallet.send("The Judge's Beat (the Court)", _preview["to"], _preview["data"])
	_busy = false
	if not is_inside_tree():
		return
	if not res["ok"]:
		say("Not sent, or it failed (%s): nothing changed. %s" % [String(res.get("stage", "")), String(res.get("message", ""))], Color("#ffb070"))
		refill()
		return
	_preview = {}
	if court:
		court.celebrate()
	Cues.play(self, "beat")
	Acts.set_flag(Session.wallet, "beat")
	Session.refresh()
	refill()
	say("The Judge's Beat: mined in block %d, status 1. The Court sings." % int(res["block"]), Color("#7dffb0"))
	beat_done.emit(int(res["block"]))


func _buy(key: String) -> void:
	var host := get_tree().root
	close()
	var sp := ReactorMoves.open_swap(host, key)
	if sp and hold.is_valid():
		hold.call(sp.closed)


func _place(key: String) -> void:
	var host := get_tree().root
	close()
	var l := ReactorMoves.open_holdings(host, key)
	if hold.is_valid():
		hold.call(l.closed)


func _growl() -> void:
	close()
	open_growl.call()


func _breeder() -> void:
	close()
	open_breeder.call()


func _dance() -> void:
	close()
	open_dance.call()
