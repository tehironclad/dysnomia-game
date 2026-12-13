class_name LandPaint
extends RefCounted
## Paint the land (WP 31.2, LEARNINGS §185): walk over WORLD's empty tiles to paint them, then one keypress claims them all
## (ClaimRun: Claim ×N in one signature). Pure. Painting is only a plan on this computer, drawn only for the painter: nothing
## is held until the receipt proves each take. The rules are ClaimBatch's: empty cells (read as 0), in your reach, not
## yours, at most ClaimBatch.MAX. Held cells are contested one Code at a time (the war table on that cell).

## ready: {ok, reach (cells each way), why} from the town's Beat and Su read from your wallet (territory_v2._land_ready).


## Pure: "" when `cell` may be painted now; else why not, in words. cells: "di,dj" → value (BigInt; absent/null unread).
static func why_not(cell: Vector2i, cells: Dictionary, painted: Array, ready: Dictionary) -> String:
	if not bool(ready.get("ok", false)):
		return String(ready.get("why", "your roll here is not read yet (—)"))
	var k := WorldCells.key(cell.x, cell.y)
	if not cells.has(k) or cells[k] == null:
		return "this cell is not read yet (—)"
	if not BigInt.is_zero(BigInt.coerce(cells[k])):
		return "held"
	var r := int(ready.get("reach", -1))
	if absi(cell.x) > r or absi(cell.y) > r:
		return "outside your reach here (±%d)" % r
	if painted.has(cell):
		return "painted"
	if painted.size() >= ClaimBatch.MAX:
		return "full: %d cells is one claim's most" % ClaimBatch.MAX
	return ""


## Pure: the painting with `cell` added when it may be painted (else unchanged).
static func add(painted: Array, cell: Vector2i, cells: Dictionary, ready: Dictionary) -> Array:
	if why_not(cell, cells, painted, ready) != "":
		return painted
	var out := painted.duplicate()
	out.append(cell)
	return out


## Pure: the painting less any cell that is no longer empty (someone took it while you walked) and any out of reach.
static func prune(painted: Array, cells: Dictionary, ready: Dictionary) -> Array:
	var out: Array = []
	for c in painted:
		if why_not(c, cells, out, ready) == "":
			out.append(c)
	return out


## Pure: the prompt's words. key: the Use key's name; cancel: the clear key's name; here: why_not of the tile under you
## ("" paintable), or null off the board.
static func prompt(painted: Array, here, key: String, cancel: String) -> String:
	var n := painted.size()
	if n > 0:
		var more := " (full)" if n >= ClaimBatch.MAX else " · walk to add more"
		return "%s  claim %d cell%s, one signature%s · %s clear" % [key, n, "" if n == 1 else "s", more, cancel]
	if here == null:
		return ""
	if String(here) == "":
		return "%s  paint this cell · walk to add more · %s again claims them" % [key, key]
	return ""
