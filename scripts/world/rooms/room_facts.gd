class_name RoomFacts
extends RefCounted
## look, exits and who (WP 17.2, LEARNINGS §99): her MUD room's three words, from real state only. Pure: a snapshot in,
## lines out, each {text, source, block} (block -1 = not a chain read). Unread is "—" with the read it waits on;
## nothing is filled in. BearVoice drops any line without a source before it shows.
##
## snapshot: {place, name,
##   tier:    {text, source, block}        the Hypobar total's tier (TerritoryState), {} unread
##   board:   {count, last_block, head}    the room's lines (ChatFeed's RoomFeed), {} unread
##   weather: {text, source, block}        SkyWeather's window, {} unread
##   players: {names: [...], online: bool} the game server's room (Net), online false = not connected
##   exits:   [{name, m}]                  the compass's places (territory) or the room's doors
##   cels:    {found, total}               TownFinds here (this computer), {} = no town
##   things:  "the console, … and the DJ booth"  what stands in a place (PlaceObjects), "" = none
##   party:   {unseen, told, of, words}   WP 18.6: what none of your party has looked at (the game server), {} none
##   unseen:  int                          objects here you haven't looked at (this computer), -1 = none}

const NONE := "—"


static func _l(text: String, source: String, block: int = -1) -> Dictionary:
	return {"text": text, "source": source, "block": block}


static func look(s: Dictionary) -> Array:
	var out: Array = []
	var nm := String(s.get("name", ""))
	var tier: Dictionary = s.get("tier", {})
	if not tier.is_empty():
		out.append(_l("%s: %s." % [nm if nm != "" else "Here", String(tier["text"])], String(tier["source"]), int(tier.get("block", -1))))
	elif String(s.get("place", "")) == "territory":
		out.append(_l("%s: tier %s (the bars here not read yet)." % [nm if nm != "" else "Here", NONE], "Σ YUE.Bar(QING).Hypobar"))
	var b: Dictionary = s.get("board", {})
	if b.is_empty():
		out.append(_l("The room's board: %s (not read yet)." % NONE, "QING room lines (LogEvent)"))
	elif int(b.get("count", 0)) == 0:
		out.append(_l("The room's board is quiet: no lines since it was read.", "QING room lines (LogEvent)", int(b.get("head", -1))))
	else:
		out.append(_l("The room's board: %d lines, the last at block %s." % [int(b["count"]), BearVoice._commas(int(b.get("last_block", -1)))],
			"QING room lines (LogEvent)", int(b.get("head", -1))))
	var w: Dictionary = s.get("weather", {})
	if not w.is_empty():
		out.append(_l(String(w["text"]), String(w["source"]), int(w.get("block", -1))))
	var th := String(s.get("things", ""))
	if th != "":
		out.append(_l("Here: %s." % th, "this room"))  # WP 18.4: the things inside a place
	var c: Dictionary = s.get("cels", {})
	if not c.is_empty():
		out.append(_l("Her cels found here: %d of %d." % [int(c.get("found", 0)), int(c.get("total", TownFinds.COUNT))], "this computer"))
	var pa: Dictionary = s.get("party", {})
	if not pa.is_empty():  # WP 18.6: the party's pull, from what its members told the game server
		var pu := int(pa.get("unseen", 0))
		var told := "" if int(pa.get("told", 0)) >= int(pa.get("of", 0)) else " (%d of %d have said)" % [int(pa["told"]), int(pa["of"])]
		out.append(_l(("Your party: %d thing%s here none of you has looked at (lit gold)%s." % [pu, "" if pu == 1 else "s", told]) if pu > 0
			else "Your party has looked at everything here%s." % told, "your party (the game server)"))
		for pw in pa.get("words", []):
			out.append(_l(String(pw) + ".", "your party (the game server)"))
	var u := int(s.get("unseen", -1))
	if u > 0:
		out.append(_l("%d thing%s here you haven't looked at (faintly lit)." % [u, "" if u == 1 else "s"], "this computer"))
	return out


static func exits(s: Dictionary) -> Array:
	var ex: Array = s.get("exits", [])
	if ex.is_empty():
		return [_l("No way out but the way you came.", "this room's doors")]
	var parts: Array = []
	for e in ex:
		var m := float(e.get("m", -1.0))
		parts.append("%s%s" % [String(e["name"]), (" %d m" % int(round(m))) if m >= 0.0 else ""])
	return [_l("Exits: " + ", ".join(parts) + ".", "the town's plan" if String(s.get("place", "")) == "territory" else "this room's doors")]


static func who(s: Dictionary) -> Array:
	var p: Dictionary = s.get("players", {})
	if not bool(p.get("online", false)):
		return [_l("Who else is here: %s (the game server isn't answering)." % NONE, "the game server")]
	var names: Array = p.get("names", [])
	if names.is_empty():
		return [_l("Nobody else is here right now.", "the game server")]
	return [_l("Here with you: %s." % ", ".join(names), "the game server")]


static func lines_for(verb: String, s: Dictionary) -> Array:
	match verb:
		"look": return look(s)
		"exits": return exits(s)
		"who": return who(s)
	return []


## A chain Fact as a line: "<label>: <value>" with its source and block; "—" (and why) when it isn't read. fmt turns
## the value into words (default str()).
static func from_fact(f: Fact, label: String, fmt: Callable = Callable()) -> Dictionary:
	if f == null:
		return {}
	if not f.has_value() and f.state != Fact.State.EMPTY:
		var why := "not read yet" if f.state == Fact.State.LOADING else (f.note if f.note != "" else "the read failed")
		return _l("%s: %s (%s)." % [label, NONE, why], f.source)
	var v := "none" if f.state == Fact.State.EMPTY else (String(fmt.call(f.value)) if fmt.is_valid() else str(f.value))
	return _l("%s: %s%s." % [label, "≥ " if f.state == Fact.State.FLOOR else "", v], f.source, f.block)
