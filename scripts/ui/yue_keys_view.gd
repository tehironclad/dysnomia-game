class_name YueKeysView
extends VBoxContainer
## Keys to your YUE (WP 20.1, LEARNINGS §117), under "Where to keep it": which contracts may move game tokens out of
## your YUE (CHAN.OptedIn at one block, with each one's last opt-in log), and Stop = CHAN.OptIn(contract, false):
## simulate → sign → receipt (CHAN's own log for it checked) → re-read. There is no Allow: the game never gives a key
## (Wallet.call_refusal refuses it). Unread is "—", never "none".

signal stopped(contract: String, block: int)

var _summary: Label
var _list: VBoxContainer
var _status: Label
var _again: Button
var _read: Dictionary = {}
var _key := ""  ## wallet|yue last read
var _busy := false
var _armed := ""  ## the contract whose Stop was clicked once


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	add_child(head)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "WHO MAY DRAW FROM YOUR YUE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_again = Button.new()
	_again.text = "Read again"
	_again.pressed.connect(func(): reload(true))
	head.add_child(_again)
	_summary = _label(DeepFieldTheme.FS_CAPTION, "MutedLabel")
	add_child(_summary)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	add_child(_list)
	var note := _label(DeepFieldTheme.FS_CAPTION, "MutedLabel")
	note.text = ("A contract you have allowed (CHAN.OptIn) may move game tokens out of your YUE; any other is refused " +
		"(PlayerMustOptIn). Su needs no key. The game never asks you to give one, only to take one back.")
	add_child(note)
	_status = _label(DeepFieldTheme.FS_CAPTION, "MutedLabel")
	add_child(_status)


func _label(fs: int, variation: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	return l


func _ready() -> void:
	Session.changed.connect(func(): reload(false))
	reload(false)


## Reads again when the wallet or YUE changed (or `force`).
func reload(force: bool) -> void:
	var ps: PlayerState = Session.player
	if Session.wallet == "" or ps == null or not ps.ok:
		_read = {}
		_key = ""
		_summary.text = "Who may draw from your YUE: — (connect a wallet)." if Session.wallet == "" else "Who may draw from your YUE: reading…"
		_draw_rows([])
		return
	var key := "%s|%s" % [ps.wallet, ps.yue if ps.has_yue() else ""]
	if key == _key and not force:
		return
	_key = key
	_summary.text = "Who may draw from your YUE: reading CHAN…"
	_again.disabled = true
	var r: Dictionary = await YueKeysRead.read(ps.wallet, ps.yue if ps.has_yue() else "")
	_again.disabled = false
	if key != _key:
		return  # the session moved on while this read ran
	show_read(r, ps.wallet)


## Draws a read (YueKeysRead.read's result); tools and tests call it directly.
func show_read(r: Dictionary, wallet: String) -> void:
	_read = r
	var names := YueKeys.known()
	for c in r.get("last", {}):
		var t: Dictionary = Registry.get_territory(String(c))
		if not t.is_empty() and not names.has(c):
			names[c] = String(t.get("name", "a territory"))
	var rs: Array = YueKeys.rows(r.get("cands", []), r.get("now", {}), r.get("last", {}), wallet, names) if r.get("ok", false) else []
	_summary.text = YueKeys.summary(rs, r)
	var q := YueKeys.quiet(r.get("cands", []), r.get("now", {}), r.get("last", {}))
	if q > 0:
		_summary.text += " %d of the game's own contracts asked: none of them may." % q
	_draw_rows(rs)


func _draw_rows(rs: Array) -> void:
	for c in _list.get_children():
		c.queue_free()
	for r in rs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)
		var nl := Label.new()
		nl.theme_type_variation = "MonoLabel"
		nl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		nl.text = String(r["name"])
		nl.custom_minimum_size = Vector2(150, 0)
		nl.tooltip_text = String(r["contract"])
		nl.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(nl)
		var st := Label.new()
		st.theme_type_variation = "MonoLabel"
		st.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		st.text = String(r["state"]) + ((" · last %s at block %d%s" % [r["set"], r["block"],
			" (sent before you had a YUE: it binds none)" if bool(r.get("before_yue", false)) else ""]) if int(r["block"]) >= 0 else "")
		if bool(r.get("self", false)) and r["state"] == "allowed":
			st.text += " · lets you take game tokens out yourself (CHAN.YueWithdraw)"
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.tooltip_text = ("Its newest opt-in log: tx %s" % r["tx"]) if String(r["tx"]) != "" else "No opt-in log names it; asked because it is one of the game's contracts."
		st.mouse_filter = Control.MOUSE_FILTER_PASS
		st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		match String(r["state"]):
			"allowed":
				st.add_theme_color_override("font_color", Color("#ffd27a"))
			"—":
				st.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
		row.add_child(st)
		if r["state"] == "allowed" and not bool(r.get("self", false)):
			var stop := Button.new()
			stop.text = "Yes, stop it" if _armed == r["contract"] else "Stop"
			stop.disabled = _busy
			var c: String = r["contract"]
			stop.pressed.connect(func(): _on_stop(c, String(r["name"])))
			row.add_child(stop)


func _on_stop(contract: String, who: String) -> void:
	if _busy:
		return
	if Wallet.address == "" or Wallet.address != Session.wallet:
		_say("Connect the session's wallet to sign (the wallet chip).", Color("#ffd27a"))
		return
	if _armed != contract:
		_armed = contract
		_say("Stop %s from moving game tokens out of your YUE? Anything that relies on it (you allowed it once) will stop working until you allow it again yourself. Click again to sign CHAN.OptIn(%s, false)." % [
			who, AccessGates.short(contract)], Color("#ffd27a"))
		show_read(_read, Session.wallet)
		return
	_armed = ""
	_busy = true
	var call := YueKeys.stop_call(contract)
	var res: Dictionary = await Wallet.send(String(call["label"]), String(call["to"]), Abi.encode_call(String(call["sig"]), call["args"]))
	if not res["ok"]:
		_busy = false
		_say("%s: %s" % [String(res.get("stage", "failed")), String(res.get("message", ""))], Color("#ff8fa0"))
		show_read(_read, Session.wallet)
		return
	var v := YueKeys.verify_stop(res["receipt"], Session.wallet, contract)
	if not v["ok"]:
		_say("Mined in block %d, but: %s. Re-reading…" % [res["block"], v["message"]], Color("#ff8fa0"))
	else:
		_say("Confirmed in block %d: CHAN logged %s as stopped. Re-reading…" % [res["block"], who], Color("#64e3a8"))
		stopped.emit(contract, int(res["block"]))
	_busy = false
	await reload(true)
	var now: Dictionary = _read.get("now", {})
	if now.has(contract):
		_say(("Re-read at block %d: %s may no longer draw from your YUE." if not bool(now[contract]) else
			"Re-read at block %d: CHAN still says %s is allowed. Nothing more was sent.") % [int(_read.get("block", -1)), who],
			Color("#64e3a8") if not bool(now[contract]) else Color("#ff8fa0"))
	else:
		_say("Re-read: —, CHAN.OptedIn did not answer for %s. Read again in a moment." % who, DeepFieldTheme.MUTED)


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
