class_name GhostPartner
extends RefCounted
## A run with a ghost partner on this machine (WP 27.1, LEARNINGS §164): the place's play (EngineRoomPlay, MoniacRoomPlay,
## DanceFloorPlay) runs its game for two with the ghost's half as the other player's keys (GhostBook.ghost_run: all known
## at the start, so nothing waits on anyone), and when it ends hands your half to the game server (`hand_in`), whose own
## replay decides whether it counts and keeps it as a ghost for the next player. Offline, or not signed in: the run is
## yours alone, said so.
##
## `choose` is the place's Use: with ghosts kept here (the server lists them for this game and variant) a choice opens
## (alone · practice, or one of the halves: the best and the newest of each role); with none, or no server, practice as
## before, at once.

const ASK_S := 2.5

var ghost: Dictionary
var run
var sent := ""             ## "" = not handed in; "sent"; else why it wasn't
var result := {}           ## the server's word (NetGhost.clean_result)


func _init(g: Dictionary) -> void:
	ghost = g
	run = GhostBook.ghost_run(g)


func ok() -> bool:
	return run != null


## The ghost's name as shown: the chain's for its wallet (Net.names), else the short wallet.
func who() -> String:
	var n := String(ghost.get("n", ""))
	return n if n != "" else NetMatch.short(String(ghost.get("w", "")))


## Your role's words and the ghost's: ["drive", "stokes"].
func roles() -> Array:
	var r := int(ghost.get("role", 0))
	var g := String(ghost.get("game", ""))
	return [GhostBook.VERBS.get(g, ["play", "play"])[1 - r], GhostBook.ROLES.get(g, ["plays", "plays"])[r]]


## Once the run has ended: your half to the server (once).
func hand_in(tree: SceneTree) -> void:
	if sent != "" or run == null or not run.finished:
		return
	var net := tree.root.get_node_or_null("Net")
	if net == null:
		sent = "Not online: your run stays on your computer."
		return
	net.ghost_result.connect(_on_result, CONNECT_ONE_SHOT)
	var why: String = net.ghost_hand_in(String(ghost["id"]), GhostBook.encode(GhostBook.my_half(run)), run.final_args)
	sent = "sent" if why == "" else why
	if why != "" and net.ghost_result.is_connected(_on_result):
		net.ghost_result.disconnect(_on_result)


func _on_result(d: Dictionary) -> void:
	result = d


## The run's end in words, for the place's strip.
func verdict() -> String:
	if run == null or not run.finished:
		return ""
	var g := String(ghost["game"])
	var head := "with %s's ghost: %s" % [who(), GhostBook.score_words(g, int(run.final_args[0]))]
	if sent == "" or (sent == "sent" and result.is_empty()):
		return head + " · the game server is replaying it…"
	if sent != "sent":
		return head + " · " + sent
	if not result.get("ok", false):
		return head + " · " + String(result.get("why", "not counted"))
	var rank := int(result.get("rank", 0))
	var sr := int(result.get("season_rank", 0))
	var season := "" if sr <= 0 else " · #%d this season with a ghost%s" % [sr, " (a new best)" if sr == 1 else ""]
	return head + " · replayed by the game server ✓%s · your half is kept%s for the next player" % [season,
		(" (#%d among the best here)" % rank) if rank > 0 else ""]


## The place's Use: practice at once, or a choice of the ghosts kept for (game, variant). `practice` takes nothing;
## `play` takes the chosen ghost (with its keys).
static func choose(host: Node, game: String, v: int, title: String, practice: Callable, play: Callable) -> void:
	var net := host.get_tree().root.get_node_or_null("Net")
	if net == null or not net.ghosts_here():
		practice.call()
		return
	var got := {}
	var cb := func(d: Dictionary):
		if String(d.get("game", "")) == game and int(d.get("v", -1)) == v:
			got["d"] = d
	net.ghost_list.connect(cb)
	if not net.ghost_ask(game, v):
		net.ghost_list.disconnect(cb)
		practice.call()
		return
	var t0 := Time.get_ticks_msec()
	while not got.has("d") and Time.get_ticks_msec() - t0 < int(ASK_S * 1000.0) and is_instance_valid(host):
		await host.get_tree().process_frame
	if net.ghost_list.is_connected(cb):
		net.ghost_list.disconnect(cb)
	if not is_instance_valid(host):
		return
	var rows: Array = got.get("d", {}).get("rows", [])
	if rows.is_empty():
		practice.call()
		return
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	var options: Array = [{"text": "Alone · practice", "note": "As before: nothing is sent.", "do": practice}]
	for r in rows.slice(0, 6):
		var row: Dictionary = r
		var from := "From a run for two with %s." % row.with_n if row.src == "pair" and String(row.with_n) != "" else \
			("From a run with %s's ghost." % row.with_n if String(row.with_n) != "" else "")
		var plays := int(row.get("plays", 0))
		options.append({"text": NetGhost.offer_words(row, String(row.n), now),
			"note": (from + (" Played with once." if plays == 1 else (" Played with %d times." % plays if plays > 1 else ""))).strip_edges(),
			"do": func(): _fetch_then(host, String(row.id), practice, play)})
	TicketChoice.popup(host, title.to_upper() + " · WITH A GHOST?",
		"A ghost is another player's half of a run, kept by the game server: it plays what it played and doesn't see you. "
		+ "Signed in, your half is kept too, for the next player." + await _best_line(host, game, v), options)


## WP 27.2: " This season's best with a ghost here: Cy & Ann's ghost · 7,577 mJ." ("" when nothing is known).
static func _best_line(host: Node, game: String, v: int) -> String:
	var net := host.get_tree().root.get_node_or_null("Net")
	if net == null or not net.client.features.has("pairs") or Chain.head_block <= 0:
		return ""
	var ans: Dictionary = await net.top(PairRecords.board_id(game, v, Season.index(Chain.head_block)), 1)
	var c := PairRecords.clean_answer(ans) if ans.get("ok", false) else {}
	var rows: Array = c.get("ghost", [])
	if rows.is_empty():
		return " Nobody has set this season's best with a ghost here yet."
	var line := PairRecords.row_words(game, rows[0], func(w): return String(net.names.display(w)))
	return " This season's best with a ghost here: %s." % line.substr(line.find(" ") + 1)


static func _fetch_then(host: Node, id: String, practice: Callable, play: Callable) -> void:
	var net := host.get_tree().root.get_node_or_null("Net")
	if net == null:
		return
	var got := {}
	var cb := func(d: Dictionary):
		if String(d.get("ghost", {}).get("id", d.get("id", ""))) == id:
			got["d"] = d
	net.ghost_got.connect(cb)
	net.ghost_fetch(id)
	var t0 := Time.get_ticks_msec()
	while not got.has("d") and Time.get_ticks_msec() - t0 < int(ASK_S * 1000.0) and is_instance_valid(host):
		await host.get_tree().process_frame
	if net.ghost_got.is_connected(cb):
		net.ghost_got.disconnect(cb)
	if not is_instance_valid(host):
		return
	var d: Dictionary = got.get("d", {})
	if not d.has("ghost"):
		TicketChoice.popup(host, "THAT GHOST ISN'T HERE", String(d.get("error", "The game server didn't answer.")),
			[{"text": "Alone · practice", "do": practice}])
		return
	play.call(d["ghost"])
