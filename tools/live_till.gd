extends SceneTree
## Read-only (WP 20.10): a QING's till (TillRead: its Withdrawal logs, its balances at one block, Withdraw simulated from
## a wallet; nothing is sent) and that wallet's post box (PostBoxes.box_of).
##   godot --headless --path . -s res://tools/live_till.gd [-- --qing=0x… --wallet=0x…]
var _q := "0xd11f6892e2d7df8422fba01680ec8c7cd7d28457"
var _w := "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			_q = a.substr(7).to_lower()
		elif a.begins_with("--wallet="):
			_w = a.substr(9).to_lower()
	_run.call_deferred()


func _run() -> void:
	var reader = load("res://scripts/ledger/till_read.gd")
	var till = load("res://scripts/ledger/till.gd")
	var boxes = load("res://scripts/ledger/post_boxes.gd")
	var reg = root.get_node("/root/Registry")
	var t: Dictionary = reg.get_territory(_q)
	var r: Dictionary = await reader.read(_q, String(t.get("asset", "")), _w, true)
	print(till.board_text(r, String(t.get("name", _q))))
	if not r.get("ok", false):
		quit(1)
		return
	for h in r["holdings"]:
		print("  holds %s: %s · may withdraw: %s (%s)" % [till.name_of(String(h["token"]), r["meta"], _q),
			"—" if h["wei"] == null else String(h["wei"]), str(h["may"]), String(h["why"])])
	print("Withdraw for %s: %s" % [_w, till.why_not(r, _w) if till.why_not(r, _w) != "" else "offered"])
	print("post box of %s: %s" % [_w, boxes.label(boxes.box_of(_w))])
	quit(0)
