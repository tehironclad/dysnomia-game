extends TestCase
## The weather across every QING this window (WeatherBoard, pure).

const H := "0x8f3a1c5b2d4e6f70819a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f70"


func _territories(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"address": "0x%040x" % (i * 7919 + 11), "name": "QING %d" % i})
	return out


func test_events_cover_the_window_and_sort() -> void:
	var start := WeatherForecast.WINDOW_BLOCKS * 500
	var ts := _territories(300)
	var evs := WeatherBoard.events(H, start, start + 5, ts)
	check(evs.size() > 30 and evs.size() < 250, "about half the QINGs have weather: %d" % evs.size())
	for e in evs:
		check(e["kind"] != "clear" and e["phase"] != "after")
	# Later in the window some are raining, some passed; "during" come first, then by soonest.
	var mid := WeatherBoard.events(H, start, start + 90, ts)
	var seen_before := false
	for e in mid:
		if e["phase"] == "before":
			seen_before = true
		elif seen_before:
			fail("a 'during' event after a 'before' one")
	check(mid.size() < evs.size(), "passed events drop out")
	eq(WeatherBoard.events("", start, start + 5, ts), [], "no hash, no claims")
	eq(WeatherBoard.events(H, start, -1, ts), [], "no head, no claims")


func test_mine_first_and_lines() -> void:
	var start := WeatherForecast.WINDOW_BLOCKS * 500
	var ts := _territories(200)
	var all := WeatherBoard.events(H, start, start + 5, ts)
	var last: Dictionary = all[-1]
	var evs := WeatherBoard.events(H, start, start + 5, ts, {last["address"]: true})
	eq(evs[0]["address"], last["address"], "my QING comes first in its group")
	check(bool(evs[0]["mine"]))
	var l := WeatherBoard.line({"name": "RatKing QING", "kind": "meteors", "phase": "before", "blocks_until": 42, "start": 90042, "blocks_left": -1})
	eq(l, "RatKing QING · meteor shower in ~7 min (block 90042)")
	var d := WeatherBoard.line({"name": "X", "kind": "storm", "phase": "during", "blocks_until": 0, "start": 1, "blocks_left": 6})
	eq(d, "X · dust storm now, ~60 s left")
	eq(WeatherBoard.short_line({"name": "A very long territory name indeed", "kind": "storm", "phase": "before", "blocks_until": 6, "start": 1, "blocks_left": -1}), "A very long territory…" + " · storm in ~60 s")
