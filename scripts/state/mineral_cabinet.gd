class_name MineralCabinet
extends RefCounted
## Her mineral cabinet (WP 20.8, LEARNINGS §128). Pure.
## Hers (TSVOS Vol. 9, the Leonhard 1826 *Oryktognosie* table of levels): Level 1 (LAU) Gypsspath / Selenit #19238969, Z = 20
## Ca, 21 % water; Level 2 (YUE) Zink-Vitriol #19238970, Z = 30 Zn, 50 %; Level 3 (QING) Kupfer-Vitriol #19238971, Z = 29 Cu,
## 36 %; Level 4 (骨GWAT) Eisen-Vitriol #19238972, Z = 26 Fe, 45.4 %. Each level a Napier rod at k × 45°.
## Ours: the first three drawers light from your LAU, your YUE and your first bar (the QING it stands in, at the read's
## block); the fourth says "GWAT not deployed". Unread = "—", never shut.

const DRAWERS := [
	{"level": 1, "contract": "LAU", "mineral": "Gypsspath (Selenit)", "no": 19238969, "z": 20, "el": "Ca", "water": "21 %", "rod": 45,
		"tint": Color("#eae6d6")},
	{"level": 2, "contract": "YUE", "mineral": "Zink-Vitriol", "no": 19238970, "z": 30, "el": "Zn", "water": "50 %", "rod": 90,
		"tint": Color("#cfe9e4")},
	{"level": 3, "contract": "QING", "mineral": "Kupfer-Vitriol", "no": 19238971, "z": 29, "el": "Cu", "water": "36 %", "rod": 135,
		"tint": Color("#3fa7e0")},
	{"level": 4, "contract": "骨GWAT", "mineral": "Eisen-Vitriol", "no": 19238972, "z": 26, "el": "Fe", "water": "45.4 %", "rod": 180,
		"tint": Color("#8fc08a")},
]


## → [{…drawer, state: lit | shut | unread | dark, why, block}]. `ps` a PlayerState (or null), `bars` Session.bars, `names`
## qing → name for the first bar's line.
static func of(ps, bars, bars_block: int, names: Dictionary = {}) -> Array:
	var out: Array = []
	for d in DRAWERS:
		var e := (d as Dictionary).duplicate()
		e["block"] = -1
		match int(d["level"]):
			1:
				if ps == null:
					e["state"] = "unread"
					e["why"] = "—"
				else:
					e["state"] = "lit" if ps.has_lau() else "shut"
					e["why"] = ("your LAU %s" % AccessGates.short(ps.lau)) if ps.has_lau() else "no LAU yet (the Void makes one)"
					e["block"] = int(ps.block)
			2:
				if ps == null:
					e["state"] = "unread"
					e["why"] = "—"
				else:
					e["state"] = "lit" if ps.has_yue() else "shut"
					e["why"] = ("your YUE %s" % AccessGates.short(ps.yue)) if ps.has_yue() else "no YUE yet (CHAN makes it with your first Su)"
					e["block"] = int(ps.block)
			3:
				if not (bars is Dictionary) or bars_block < 0:
					e["state"] = "unread"
					e["why"] = "—"
				elif (bars as Dictionary).is_empty():
					e["state"] = "shut"
					e["why"] = "no bar yet (a Su at a QING gives one)"
					e["block"] = bars_block
				else:
					var q := String((bars as Dictionary).keys()[0])
					e["state"] = "lit"
					e["why"] = "your bar at %s (%d QING%s)" % [String(names.get(q, AccessGates.short(q))), (bars as Dictionary).size(),
						"" if (bars as Dictionary).size() == 1 else "s"]
					e["block"] = bars_block
			4:
				e["state"] = "dark"
				e["why"] = "GWAT not deployed"
		out.append(e)
	return out


static func line_of(e: Dictionary) -> String:
	return "%d · %s · %s (#%d, Z %d %s, %s water) · %s%s" % [int(e["level"]), String(e["contract"]), String(e["mineral"]), int(e["no"]),
		int(e["z"]), String(e["el"]), String(e["water"]), String(e["why"]),
		(" · block %s" % TokenFormat.group(str(int(e["block"])))) if int(e["block"]) >= 0 else ""]
