extends TestCase
## Levels (WP 12.1): the beginning ladder reads only chain facts; unknown is never "locked"; the territories open
## with a LAU, a YUE and a QING of your own; locked players keep one demo territory.


class FakePS:
	extends RefCounted
	var ok := true
	var lau := ""
	var yue := ""
	var username := ""
	func has_lau() -> bool:
		return lau != ""
	func has_yue() -> bool:
		return yue != ""


func _ps(lau: String, yue: String, name: String = "") -> FakePS:
	var p := FakePS.new()
	p.lau = lau
	p.yue = yue
	p.username = name
	return p


func test_no_wallet() -> void:
	var f := Levels.facts_from("", null, "", "", {}, -1)
	eq(f["connect"], false)
	eq(Levels.unlocked(f), false)
	var lad := Levels.ladder(f)
	eq(lad[0]["state"], "current", "level 1 is Connect")
	eq(Levels.progress(f), [0, 6], "six required levels (naming is optional)")


func test_new_wallet_walks_the_ladder() -> void:
	var f := Levels.facts_from("0xabc", _ps("", ""), "", "", {}, 100)
	eq(Levels.ladder(f)[1]["state"], "current", "level 2: create your person")
	eq(Levels.unlocked(f), false)
	f = Levels.facts_from("0xabc", _ps("", ""), "0xlau", "", {}, 100)
	eq(f["forge"], true, "forged but not bound yet")
	eq(Levels.ladder(f)[2]["state"], "current", "level 3: make it yours")
	f = Levels.facts_from("0xabc", _ps("0xlau", ""), "", "", {}, 100)
	eq(Levels.ladder(f)[3]["state"], "optional", "naming never blocks")
	eq(Levels.ladder(f)[4]["state"], "current", "level 5: wake your YUE")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {}, 100)
	eq(f["play"], true)
	eq(Levels.ladder(f)[6]["state"], "current", "level 7: join a QING")
	eq(Levels.unlocked(f), false, "no bar anywhere yet")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue", "alek"), "", "ready", {"0xq": [PackedInt64Array([1]), PackedInt64Array()]}, 100)
	eq(Levels.unlocked(f), true, "LAU + YUE + a QING of your own")
	eq(Levels.progress(f), [6, 6])


func test_unknown_is_never_locked() -> void:
	var notread := _ps("", "")
	notread.ok = false
	var f := Levels.facts_from("0xabc", notread, "", "", {}, -1)
	eq(f["bind"], null)
	eq(Levels.unlocked(f), null)
	eq(Levels.may_go(f, "0xq2", "0xq1")["ok"], true, "the chain has not answered: not held back")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {}, -1)
	eq(f["join"], null, "bars not read yet")
	eq(Levels.ladder(f)[6]["state"], "unknown")


func test_demo_territory() -> void:
	var f := Levels.facts_from("", null, "", "", {}, -1)
	var r := Levels.may_go(f, "0xAAA", "")
	check(r["ok"] and r["demo"] == "0xaaa", "the first trip is the look-only tour")
	eq(Levels.may_go(f, "0xaaa", "0xaaa")["ok"], true, "back to the same one")
	eq(Levels.may_go(f, "0xbbb", "0xaaa")["ok"], false, "anywhere else waits for the levels")
	var done := Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {"0xq": []}, 100)
	eq(Levels.may_go(done, "0xbbb", "0xaaa")["ok"], true, "unlocked: everywhere")
