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
	await _fresh_open(host)
	var seat := _seat_options(game)  # WP 27.3: the open seat (wait for a partner, join who waits, stop waiting)
	if net == null or (not net.ghosts_here() and seat.is_empty()):
		practice.call()
		return
	var rows: Array = []
	if net.ghosts_here():
		var got := {}
		var cb := func(d: Dictionary):
			if String(d.get("game", "")) == game and int(d.get("v", -1)) == v:
				got["d"] = d
		net.ghost_list.connect(cb)
		if net.ghost_ask(game, v):
			var t0 := Time.get_ticks_msec()
			while not got.has("d") and Time.get_ticks_msec() - t0 < int(ASK_S * 1000.0) and is_instance_valid(host):
				await host.get_tree().process_frame
		if net.ghost_list.is_connected(cb):
			net.ghost_list.disconnect(cb)
		if not is_instance_valid(host):
			return
		rows = got.get("d", {}).get("rows", [])
	if rows.is_empty() and seat.is_empty():
		practice.call()
		return
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	var options: Array = [{"text": "Alone · practice", "note": "As before: nothing is sent.", "do": practice}]
	options.append_array(seat)
	for r in rows.slice(0, 5):
		var row: Dictionary = r
		var from := "From a run for two with %s." % row.with_n if row.src == "pair" and String(row.with_n) != "" else \
			("From a run with %s's ghost." % row.with_n if String(row.with_n) != "" else "")
		var plays := int(row.get("plays", 0))
		options.append({"text": NetGhost.offer_words(row, String(row.n), now),
			"note": (from + (" Played with once." if plays == 1 else (" Played with %d times." % plays if plays > 1 else ""))).strip_edges(),
			"do": func(): _fetch_then(host, String(row.id), practice, play)})
	var sub := "Play alone, or with another player: one who waits here now, or a ghost (another player's half of a run, kept by " \
		+ "the game server: it plays what it played and doesn't see you)." if not rows.is_empty() else \
		("Play alone, or join the player who waits here: the game opens for you both." if String(seat[0]["text"]).begins_with("Join")
		else "Play alone, or wait here for a partner: anyone in this town sees that you wait, and when someone joins, the game opens for you both.")
	TicketChoice.popup(host, title.to_upper() + " · ALONE OR FOR TWO?", sub + (await _best_line(host, game, v) if not rows.is_empty() else ""), options)


## WP 27.3: who waits here, asked afresh (≤ 1 s; the server answers "tables" with the open seats).
static func _fresh_open(host: Node) -> void:
	var inv := host.get_tree().root.get_node_or_null("Invites")
	var here := String(GameManager.territory_address).to_lower()
	if inv == null or here == "" or not inv.open_seat_here() or not inv.ask_tables(here):
		return
	var got := {}
	var cb := func(r: String):
		if r == here:
			got["ok"] = true
	inv.open_changed.connect(cb)
	var t0 := Time.get_ticks_msec()
	while not got.has("ok") and Time.get_ticks_msec() - t0 < 1000 and is_instance_valid(host):
		await host.get_tree().process_frame
	if inv.open_changed.is_connected(cb):
		inv.open_changed.disconnect(cb)


## WP 27.3: the open seat's choices at a place for two here ([] when the server doesn't pair, or you aren't signed in).
static func _seat_options(game: String) -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var inv := tree.root.get_node_or_null("Invites") if tree else null
	var net := tree.root.get_node_or_null("Net") if tree else null
	var here := String(tree.root.get_node("GameManager").territory_address).to_lower() if tree else ""
	if inv == null or net == null or here == "" or not inv.open_seat_here() or not net.can_talk():
		return []
	var me := String(inv.me())
	if int(inv.line_place(here, game)) > 0:
		return [{"text": "Stop waiting for a partner here", "note": "Anyone in this town sees that you wait; when someone joins, the game opens for you both.",
			"do": func(): inv.stop_waiting(here, game)}]
	var them: Array = (inv.open_at(here, game) as Array).filter(func(r): return String(r["w"]) != me)
	if not them.is_empty():
		var who := String(inv.name_of(String(them[0]["w"])))
		return [{"text": "Join %s, who waits for a partner here" % who, "note": "%s · the game opens for you both (no stake)." % NetWatch.open_words(them[0], who),
			"do": func(): inv.wait_for_partner(here, game)}]
	return [{"text": "Wait here for a partner", "note": "Anyone in this town sees that you wait (and you can walk on: you keep your place in this town). No stake.",
		"do": func(): inv.wait_for_partner(here, game)}]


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
