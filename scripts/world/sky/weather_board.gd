class_name WeatherBoard
extends RefCounted
## The weather across every QING, this window (IDEAS 2026-11-29 §4 #21). One
## window hash (the window's first block) and every territory's address give
## every territory's forecast at once (WeatherForecast.decide, pure), so the
## front door can say "a meteor shower at RatKing QING in ~7 min" and warp you
## there. Only the current window is knowable: the next window's first block
## does not exist yet, so nothing is promised beyond it.

## Pure: [{address, name, kind, start, end, phase, blocks_until, blocks_left, mine}] for every QING with
## weather this window, raining/blowing now first (least blocks left first), then the soonest; yours first
## within each group. `territories`: Registry rows ({address, name}); `mine`: {address: true}.
static func events(hash_hex: String, window_start: int, head: int, territories: Array, mine: Dictionary = {}) -> Array:
	var out: Array = []
	if hash_hex == "" or head < 0:
		return out
	for t in territories:
		var a := String(t.get("address", "")).to_lower()
		if a == "":
			continue
		var f := WeatherForecast.decide(hash_hex, a, window_start)
		if f["kind"] == "clear":
			continue
		var st := WeatherForecast.state_at(f, head)
		if st["phase"] == "after":
			continue
		out.append({"address": a, "name": String(t.get("name", a.left(10))), "kind": f["kind"], "start": f["start"], "end": f["end"],
			"phase": st["phase"], "blocks_until": st["blocks_until"], "blocks_left": st["blocks_left"], "mine": mine.has(a),
			"strength": f["strength"], "azimuth_deg": f["azimuth_deg"]})
	out.sort_custom(func(x, y):
		if x["phase"] != y["phase"]:
			return x["phase"] == "during"
		if x["mine"] != y["mine"]:
			return x["mine"]
		if x["phase"] == "during":
			return int(x["blocks_left"]) < int(y["blocks_left"])
		return int(x["blocks_until"]) < int(y["blocks_until"]))
	return out


## Pure: one line for an event: "RatKing QING · meteor shower now, ~2 min left" / "… dust storm in ~7 min".
static func line(ev: Dictionary) -> String:
	var what := "dust storm" if ev["kind"] == "storm" else "meteor shower"
	if ev["phase"] == "during":
		return "%s · %s now, ~%s left" % [ev["name"], what, WeatherForecast.minutes(int(ev["blocks_left"]))]
	return "%s · %s in ~%s (block %d)" % [ev["name"], what, WeatherForecast.minutes(int(ev["blocks_until"])), int(ev["start"])]


## Pure: the short form for a narrow card: "RatKing QING · shower in ~7 min".
static func short_line(ev: Dictionary) -> String:
	var what := "storm" if ev["kind"] == "storm" else "shower"
	var name := String(ev["name"])
	if name.length() > 22:
		name = name.left(21) + "…"
	if ev["phase"] == "during":
		return "%s · %s now, ~%s left" % [name, what, WeatherForecast.minutes(int(ev["blocks_left"]))]
	return "%s · %s in ~%s" % [name, what, WeatherForecast.minutes(int(ev["blocks_until"]))]
