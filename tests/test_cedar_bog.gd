extends TestCase
## Her Cedar Bog Lake (WP 12.10): the GASP IV port against the site's lib/gasp4.js (tests/golden/gasp4.json,
## `node tools/golden/gasp4.js <entropy-ai-pulse>`), and the lake each territory runs on the season's clock.

const GOLDEN := "res://tests/golden/gasp4.json"


func _golden() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))


func _close(a: Array, b: Array, what: String, rel := 1e-9) -> void:
	eq(a.size(), b.size(), what + " size")
	for i in a.size():
		var d := absf(float(a[i]) - float(b[i]))
		check(d <= rel * maxf(1.0, absf(float(b[i]))), "%s[%d]: %s vs the site's %s" % [what, i, str(a[i]), str(b[i])])


func test_one_step() -> void:
	var g := _golden()
	var s: Dictionary = g["step"]
	var r := Gasp4.rkf45(Gasp4.cedar_bog, float(s["t"]), Gasp4.START, float(s["h"]))
	_close(r["y"], s["y"], "y4")
	_close(r["d"], s["d"], "d", 1e-6)


func test_runs_match_the_site() -> void:
	for c in _golden()["runs"]:
		var opts := {"t0": float(c["t0"]), "t1": float(c["t1"])}
		if c["tol"] != null:
			opts["tol"] = float(c["tol"])
		if bool(c["hers"]):
			var ev := Gasp4.her_events()
			opts["every"] = ev["every"]
			opts["when"] = ev["when"]
		var r := Gasp4.run(opts)
		var nm := String(c["name"])
		eq(int(r["stats"]["steps"]), int(c["steps"]), nm + ": steps")
		eq(int(r["stats"]["shrinks"]), int(c["shrinks"]), nm + ": shrinks")
		eq(int(r["stats"]["grows"]), int(c["grows"]), nm + ": grows")
		eq(int(r["stats"]["bisections"]), int(c["bisections"]), nm + ": bisections")
		eq((r["samples"] as Array).size(), int(c["samples"]), nm + ": samples")
		_close(r["y"], c["y"], nm + ": y", 1e-8)
		eq((r["events"] as Array).size(), (c["events"] as Array).size(), nm + ": events")
		for i in mini((r["events"] as Array).size(), (c["events"] as Array).size()):
			eq(String(r["events"][i]["name"]), String(c["events"][i]["name"]), nm + ": event %d" % i)
			check(absf(float(r["events"][i]["t"]) - float(c["events"][i]["t"])) < 1e-9, nm + ": event %d time" % i)


func test_the_lake_on_the_season() -> void:
	eq(CedarBog.at(-1, "0x0000000000000000000000000000000000000001"), {}, "no head: no lake")
	eq(CedarBog.YEAR_BLOCKS, Season.SEASON_BLOCKS, "one model year a season")
	var a := "0x000000000000000000000000000000000000c000"
	eq(CedarBog.phase(a), 0.75)
	var l := CedarBog.at(2800000, a)
	eq(int(l["season"]), 28)
	eq(float(l["t"]), 0.0, "a season's first block: her start")
	eq(l["y"], Gasp4.START)
	var m := CedarBog.at(2850000, a)
	_close(m["y"], Gasp4.run({"t0": 0.75, "t1": 1.25})["y"], "half a season in")
	var c := CedarBog.counts(m["y"])
	check(c[0] > 20 and c[1] > 5 and c[2] > 3 and c[4] > 0, "plants, herbivores, carnivores and ooze in the land %s" % [c])
	eq(CedarBog.counts([1000.0, 1000.0, 1000.0, 0.0, -5.0]), [80, 32, 16, 0, 0], "capped, never negative")
	check(CedarBog.describe({}).contains("—"), "an unread lake says so")
	check(CedarBog.describe(m).contains("her GASP IV model"), "labelled as her model")


func test_meadows_and_stages() -> void:
	var n := BogFauna.patch_at(Vector2(0, -1), [])
	check(n.y < 0.0 and n.length() >= BogFauna.CORE_KEEP + BogFauna.PATCH_R, "north meadow out past the plain %s" % n)
	var blocked := BogFauna.patch_at(Vector2(0, -1), [{"at": n, "r": 30.0}])
	check(blocked != n and blocked.distance_to(n) >= 30.0 + BogFauna.PATCH_R, "clear of a place standing there")
	check(TerritoryLayout.inside(blocked, BogFauna.PATCH_R), "inside the border keep")
	eq([0, 1, 2, 3, 4, 5].map(func(t): return DeepFieldTerrain.engrave_for(t)), [0, 0, 1, 1, 2, 3], "her four stages by tier")
	eq(DeepFieldTerrain.ENGRAVE_STROKES, [48, 96, 144, 184], "her stroke counts")
