class_name GrowlBook
extends RefCounted
## The growl lessons you passed (WP 25.1): on THIS computer, per wallet ("" = not connected), in `user://growls.cfg`.
## Her page kept a pass for the visit only (and logged it to a VM the deployed site doesn't have); keeping it is ours.
## Each pass keeps your own sliders at the moment you passed, so your bear growls the growl YOU tuned (`/growl <lesson>`).
## Tool runs never write it.

const PATH := "user://growls.cfg"


static func passed(wallet: String) -> Dictionary:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return {}
	var v = c.get_value("passed", _key(wallet), {})
	return v if v is Dictionary else {}


## Keeps a pass (the first one, or a better one). Returns true when it was new or better.
static func keep(wallet: String, id: String, accuracy: int, params: Dictionary) -> bool:
	if Levels.tool_run():
		return false
	var c := ConfigFile.new()
	c.load(PATH)
	var book: Dictionary = c.get_value("passed", _key(wallet), {})
	var old: Dictionary = book.get(id, {})
	if not old.is_empty() and int(old.get("accuracy", 0)) >= accuracy:
		return false
	var p := params.duplicate()
	book[id] = {"accuracy": accuracy, "at": int(Time.get_unix_time_from_system()), "params": p}
	c.set_value("passed", _key(wallet), book)
	c.save(PATH)
	return true


static func _key(wallet: String) -> String:
	return wallet.to_lower() if wallet != "" else "guest"


## "Purr ✓ 97 % · Snarl ✓ 92 %" or "none yet".
static func line(book: Dictionary) -> String:
	var out: Array = []
	for l in GrowlLessons.LESSONS:
		if book.has(l["id"]):
			out.append("%s ✓ %d %%" % [l["title"], int(book[l["id"]]["accuracy"])])
	return " · ".join(out) if not out.is_empty() else "none yet"
