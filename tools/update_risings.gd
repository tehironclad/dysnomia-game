extends SceneTree
## Writes assets/data/risings.json (LEARNINGS §135): every measured town's risings, found the way the town finds them
## (RisingRead: halving the block range on the known players' total, then the block's Su). The plaque then shows a
## town's history at once; the town's own read still fills any tier crossed since. Read-only on the chain.
##   godot --headless --path . -s res://tools/update_risings.gd [-- --only=0x…,0x… --out=<abs json>]
## Towns: DevelopmentSnapshot's (the measured ones). Reads at past blocks need an archive node: before each try the
## client goes back to Contracts.DEFAULT_RPC (a 503 there fails it over to a node that may not keep old state), and a
## failed town is tried again after a pause (TRIES). Mined history never changes: a town that fails keeps the rows the
## file already had; it is listed under "failed" only when it has none. Nothing half-found is written.
const BOOK := "user://update_risings_tmp.cfg"
const TRIES := 3
const PAUSE_S := 20.0
var _only: Array = []
var _out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			for q in a.substr(7).split(",", false):
				_only.append(q.strip_edges().to_lower())
		elif a.begins_with("--out="):
			_out = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	var reader = load("res://scripts/state/rising_read.gd")
	var risings = load("res://scripts/state/risings.gd")
	var snap = load("res://scripts/state/development_snapshot.gd")
	var mc = load("res://scripts/chain/multicall.gd")
	var chain = root.get_node("/root/Chain")
	var players: Array = root.get_node("/root/Players").all()
	var head: int = await chain.refresh_head()
	if head <= 0 or players.is_empty():
		print("no head block or no known players")
		quit(1)
		return
	var towns: Array = _only if not _only.is_empty() else snap.addresses()
	print("%d towns · %d known players · head %d" % [towns.size(), players.size(), head])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	var path := _out if _out != "" else ProjectSettings.globalize_path(risings.SHIPPED)
	var before: Dictionary = risings.parse_shipped(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")
	var out := {}  # every town the file already had stays (--only re-reads a few; mined history never changes)
	for q in before:
		out[q] = _rows(before[q])
	var failed := {}
	var t0 := Time.get_ticks_msec()
	for q in towns:
		q = String(q).to_lower()
		var calls: Array = []
		for p in players:
			calls.append(mc.make_call(String(p["yue"]), "Bar(address)", [q]))
		var book := {}
		var why := ""
		for attempt in TRIES:
			if attempt > 0:
				await create_timer(PAUSE_S).timeout
			chain.rpc.endpoint = load("res://scripts/chain/contracts.gd").DEFAULT_RPC  # the archive node: old blocks' state
			book = {}
			var total = await reader.total_at(calls, head)
			if total == null:
				why = "the total at block %d could not be read" % head
				continue
			var r: Dictionary = await reader.fill(q, total, head, players, book, risings.LOW_BLOCK, BOOK)
			why = "" if r["ok"] else String(r["why"])
			if why == "":
				break
		if why != "":
			if before.has(q):
				print("  %s: failed (%s): kept the %d risings already in the file" % [q, why, before[q].size()])
			else:
				failed[q] = why
				print("  %s: failed: %s" % [q, why])
			continue
		if book.is_empty():
			continue  # Wild: nothing risen
		out[q] = _rows(book)
		print("  %s: %d risings (%d ms so far)" % [q, book.size(), Time.get_ticks_msec() - t0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	var doc := {"block": head, "players": players.size(),
		"source": "RisingRead: the first block where Σ YUE.Bar(QING) over the known players reached each tier (halving), and that block's Su",
		"towns": out, "failed": failed}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("cannot write %s" % path)
		quit(1)
		return
	f.store_string(JSON.stringify(doc, "\t", true) + "\n")
	f.close()
	print("wrote %s: %d towns with risings, %d failed, block %d, %d ms" % [path, out.size(), failed.size(), head,
		Time.get_ticks_msec() - t0])
	quit(0)


static func _rows(book: Dictionary) -> Dictionary:
	var rows := {}
	for t in book:
		var b: Dictionary = book[t]
		rows[str(int(t))] = {"tier": int(b["tier"]), "block": int(b["block"]), "by": String(b["by"]), "tx": String(b["tx"]),
			"others": int(b.get("others", 0))}
	return rows
