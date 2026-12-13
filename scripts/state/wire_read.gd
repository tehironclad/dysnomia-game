class_name WireRead
extends RefCounted
## Reads The Wire (WP 20.2): the head, then room lines over the last Wire.WINDOW blocks with NO address filter (two
## eth_getLogs of half the window each: every node caps the range, rpc.pulsechain.com took 60,480 at once), parsed by ChatLog.parse_room and kept for registry QINGs only (Wire.digest). One read is shared for
## FRESH_S by every reader (the front door, Explore, the radar). {ok, block, from, rows, ignored, lines, error}.

const FRESH_S := 120.0

static var _last: Dictionary = {}
static var _at_ms := -1
static var _reading := false


## The last read ({} = none yet), whatever its age.
static func cached() -> Dictionary:
	return _last


static func fresh() -> bool:
	return _at_ms >= 0 and Time.get_ticks_msec() - _at_ms < int(FRESH_S * 1000.0)


static func read(force: bool = false) -> Dictionary:
	if _reading or (fresh() and not force):
		return _last
	_reading = true
	var head: int = await Chain.refresh_head()
	var out := {"ok": false, "block": head, "from": -1, "rows": [], "ignored": 0, "lines": 0, "error": ""}
	if head < 0:
		out["error"] = "the chain's head block not read"
	else:
		var from := maxi(0, head - Wire.WINDOW + 1)
		out["from"] = from
		# Two direct calls, not LogScanner: a node that refuses an address-less read must not shrink the shared window.
		var r := {"ok": true, "logs": []}
		var mid := from + Wire.WINDOW / 2
		for span in [[from, mid - 1], [mid, head]]:
			if int(span[0]) > int(span[1]):
				continue
			var g: Dictionary = await Chain.rpc.get_logs(null, [Contracts.TOPIC_ROOM_CHAT], int(span[0]), int(span[1]))
			if not g["ok"]:
				r = {"ok": false, "error": refusal(String(g.get("error", {}).get("message", "no answer")), Chain.rpc.endpoint)}
				break
			r["logs"].append_array(g["result"])
		if not r["ok"]:
			out["error"] = String(r["error"])
		else:
			var names := {}
			var lines: Array = []
			var seen := {}
			for log in r["logs"]:
				var q := String(log.get("address", "")).to_lower()
				var k := LogScanner.log_key(log)
				if seen.has(k):
					continue
				seen[k] = true
				var t: Dictionary = Registry.get_territory(q)
				if not t.is_empty():
					names[q] = String(t.get("name", ""))
				var l := ChatLog.parse_room(log)
				if l.is_empty():
					continue
				lines.append(l)
			var d := Wire.digest(lines, names)
			out["ok"] = true
			out["rows"] = d["rows"]
			out["ignored"] = d["ignored"]
			out["lines"] = d["lines"]
	_reading = false
	if out["ok"]:
		print("[Wire] %d QING(s) spoke in blocks %d–%d (%d lines; %d from contracts not in the registry ignored)" % [
			(out["rows"] as Array).size(), int(out["from"]), head, int(out["lines"]), int(out["ignored"])])
	else:
		print("[Wire] — (%s)" % String(out["error"]))
	_last = out  # a failed read replaces an old one too: "—", never yesterday's rows as if now
	_at_ms = Time.get_ticks_msec()
	return out


## A node's refusal in plain words. publicnode (the backup) refuses any log read without an address, and lists of more
## than 10 (checked 2026-12-09): the read of every room at once needs the main node.
static func refusal(message: String, endpoint: String) -> String:
	if message.contains("address"):
		return "the node in use (%s) refuses a read of every room at once" % endpoint.trim_prefix("https://")
	return message
