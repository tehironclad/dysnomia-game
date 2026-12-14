extends Node
## Autoload "Alerts": "while you were away" and the alerts that bring you back.
##
## While you were away (AwayDiff, AwayRead, AwayStore): once a wallet is known and
## Session has read it, the baseline this computer stored at your last visit is
## compared with the chain now, and one card lists only what really changed, each
## with its block or tx: new lines in your rooms, lines naming your LAU, your QINGs'
## Hypobar/tier and leads, your bars, new QINGs. The front door shows it (right
## column), the notification panel keeps it, and on arrival a compact copy shows for
## a while unless you saw it already. First visit: no card, only the baseline. The
## baseline is kept current during the visit (bars, rooms read, the registry, the
## boards every 10 min) and saved at least once a minute and on quit.
##
## Alerts (AlertGate merges repeats and paces them; AlertPrefs = the player's choices,
## F2 · Online & voice): a toast (AlertOverlay), a note under the bell (Invites.notes)
## and a short sound when
##   - a room line names you: the current room's live feed (ChatFeed) and ONE
##     eth_getLogs every WATCH_S over every room you belong to (address list);
##   - someone invites you or asks you to join them (Invites' notes, the game server);
##   - someone arrives in one of your QINGs (the server's "arrive" events, Net.activity);
##   - you lose a crown (Session.lead_changed: the board of known players);
##   - WORLD is deployed: World watch verified it on-chain (World.launched; once per WORLD
##     address on this computer, WarReady.launch_alert words it);
##   - (WP 16.2) someone sends your LAU AFFECTION or Fornax: the same WATCH_S look reads the gift tokens'
##     Transfer logs to your LAU (Gift.incoming), and a "🎁 gift" line over the server that its receipt
##     proves (NetActivity → gift_proven) alerts at once; each tx once.
## Your own lines never alert (same Aura). An unfocused window also asks the OS for
## attention (taskbar flash: DisplayServer.window_request_attention); Godot has no
## native OS notification, so none is faked.

signal away_changed
signal raised(toast: Dictionary)
signal meetings_changed
signal raid_events(raids: Array)  ## WP 29.6: struck raids since the last look (RaidLog rows + text)
signal land_events(evs: Array)  ## WP 29.1: new proven takes since the last look, oldest first (LandWatch events + text, off)
signal land_crowned(crown: Dictionary)  ## WP 30.2: a season closed and its land crown is decided (LandRush.crowns)

const WATCH_S := 30.0
const TOTALS_S := 600.0
const SAVE_S := 60.0
const ARRIVAL_CARD_S := 30.0
const SEEN_AFTER_S := 4.0  # a card on screen this long counts as seen (the arrival card then stays away)
const FRONT_DOOR := "res://scenes/ui/front_door.tscn"
const MEET_EVERY_S := 5.0
const PLACE_SCENES := [Travel.TERRITORY_SCENE, Travel.HALL_SCENE, Travel.ARCADE_SCENE, Travel.PUB_SCENE, Travel.VOID_SCENE]
const CUES := {"mention": "mention", "invite": "alert", "arrive": "alert", "crown": "crown", "world": "crown", "meeting": "alert", "gift": "gift", "land": "crown"}

var prefs := AlertPrefs.new()
var gate := AlertGate.new()
var overlay: AlertOverlay
var away_state := "hidden"  # hidden | reading | ready
var away_card: Dictionary = {}
var away_dismissed := false
var away_seen := false
var away_preview := -1      # --away-since=<block>: the baseline read from the chain at that block (never saved)
var rooms: Array = []       # your rooms (AwayRead.rooms_for), watched for mentions
var my_qings := {}
var pending_line: Dictionary = {}
var pending_war := ""  # WP 15.1: open the war table on arrival in this QING
var pending_war_cell := {}  # WP 29.1: …at this cell ({lat, lon}: Code's two arguments)
const LAND_S := 60.0
const LAND_PATH := "user://land_watch.cfg"
var _land_t := LAND_S - 15.0  # the first look ~15 s in (World watch checks first)
var _land_reading := false
var _crown_seen := -1  # WP 30.2: the last season whose land crown was announced (user://land_watch.cfg "crown"); -1 = never looked
var _raid_cursor := {}  # WP 29.6: one cursor for struck raids (not per wallet: a raid takes nothing from anyone)
var _land_cursor := {}  # wallet → {block, index} (LandWatch.cursor_of): saved per wallet, never by a tool run or a view

var _server := false
var _away_for := ""
var _base: Dictionary = {}
var _base_wallet := ""
var _no_save := false
var _read_only := false     # a tool run (-s) or a read-only view of a wallet (--session=): the baseline is never written
var _dirty := false
var _save_t := 0.0
var _watch_t := 0.0
var _totals_t := 0.0
var _watch_after := -1
var _watching := false
var _gift_after := -1    # WP 16.2: your LAU's Transfer logs read to this block
var _gift_lau := ""
var _gift_seen := {}     # tx → true: each gift alerts once
var _seen_keys := {}
## WP 15.2: meetings called in rooms you read (Meeting.from_line), key → meeting + {place}; past ones dropped.
var meetings := {}
var _meet_alerted := {}
var _meet_t := 0.0
var _meet_scanned := ""  # the wallet whose rooms had their first look back
var _feed: RoomFeed
var _primed := {}
var _scene: Node
var _seen_t := 0.0
var _arrival_done := false
var _tick := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.has("--server") or args.has("--alerts-off"):
		_server = true
		return
	for a in args:
		if a.begins_with("--away-since="):
			away_preview = int(a.substr(13))
		elif a.begins_with("--session="):
			_read_only = true
	var all_args := OS.get_cmdline_args()
	if all_args.has("-s") or all_args.has("--script"):
		_read_only = true
	prefs.load_prefs()
	Session.changed.connect(_on_session)
	Session.lead_changed.connect(_on_leads)
	Registry.updated.connect(func(_n): _on_registry())
	_bind.call_deferred()


func _bind() -> void:
	overlay = AlertOverlay.new()
	add_child(overlay)
	Invites.note_added.connect(_on_note)
	ChatFeed.current_changed.connect(_bind_feed)
	if ChatFeed.current != null:
		_bind_feed(ChatFeed.current)
	var net := get_node_or_null("/root/Net")
	if net != null and net.get("activity") != null:
		net.activity.added.connect(_on_activity)
	World.launched.connect(_on_world_launched)
	if World.is_live():
		_on_world_launched({"WORLD": World.address_of("WORLD")})


func _exit_tree() -> void:
	save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func _process(delta: float) -> void:
	if _server:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for t in gate.release(now):
		if overlay:
			overlay.show_toast(t)
	if _card_on_screen():
		_seen_t += delta
		if _seen_t >= SEEN_AFTER_S:
			away_seen = true
	_tick += delta
	if _tick < 0.5:
		return
	var dt := _tick
	_tick = 0.0
	var s := get_tree().current_scene
	if s != _scene:
		_scene = s
		if overlay:
			overlay.place(s != null and s.scene_file_path == FRONT_DOOR)
	_maybe_arrival_card()
	_maybe_open_line()
	_maybe_open_war()
	_meet_t += dt
	if _meet_t >= MEET_EVERY_S:
		_meet_t = 0.0
		_meet_tick()
	_land_t += dt
	if _land_t >= LAND_S:
		_land_t = 0.0
		land_poll()
	_watch_t += dt
	_totals_t += dt
	_save_t += dt
	if _watch_t >= WATCH_S:
		_watch_t = 0.0
		_watch()
	if _totals_t >= TOTALS_S:
		_totals_t = 0.0
		_refresh_totals()
	if _save_t >= SAVE_S:
		_save_t = 0.0
		if _dirty:
			save()


func _card_on_screen() -> bool:
	if overlay and overlay.card_visible():
		return true
	var s := get_tree().current_scene
	if s and s.scene_file_path == FRONT_DOOR and away_state == "ready" and not away_dismissed:
		return true  # the front door's own card (right column)
	return false


# --- While you were away ------------------------------------------------------------------

func _on_session() -> void:
	var w := Session.wallet
	if w == "":
		_reset()
		return
	var ps: PlayerState = Session.player
	if ps == null or ps.wallet != w or not ps.ok:
		return
	if ps.has_yue() and Session.bars_block != ps.block:
		return  # wait for this read's bars
	if not _primed.has(w):
		_primed[w] = true  # from now on a lead change is live news (the card covers the ones before)
	if _away_for != w:
		save()  # the previous wallet's visit, before this one's card replaces it
		_away_for = w
		away_dismissed = false
		away_seen = false
		_arrival_done = false
		_run_away(w)
		return
	if _base_wallet == w and ps.has_yue() and Session.bars_block > 0:
		var before := int(_base.get("bars_block", -1))
		_base = AwayDiff.with_bars(_base, AwayDiff.bars_dec(Session.bars), Session.bars_block)
		if int(_base.get("bars_block", -1)) != before:
			_dirty = true


func _reset() -> void:
	save()
	_away_for = ""
	_base = {}
	_base_wallet = ""
	rooms = []
	my_qings = {}
	_watch_after = -1
	_gift_after = -1
	_gift_lau = ""
	away_state = "hidden"
	away_card = {}
	away_dismissed = false
	away_seen = false
	_arrival_done = false
	if overlay:
		overlay.hide_card()
	away_changed.emit()


func _run_away(w: String) -> void:
	var prev := AwayStore.load_for(w)
	var opts := {"player": Session.player}
	if Session.player != null and Session.player.has_yue() and Session.bars_block == Session.player.block:
		opts["bars"] = Session.bars
		opts["bars_block"] = Session.bars_block
	_no_save = false
	if away_preview > 0:
		var pv := await AwayRead.at_block(w, away_preview, opts)
		if not pv.is_empty():
			prev = pv
			_no_save = true
	if not prev.is_empty():
		away_state = "reading"
		away_card = {"since": int(prev["block"]), "preview": bool(prev.get("preview", false))}
		away_changed.emit()
	var now := await AwayRead.read(w, prev, opts)
	if Session.wallet != w:
		return  # switched wallets meanwhile
	var card := AwayDiff.compute(prev, now, AwayDiff.me_of(Session.player, w), names_for(now))
	_base = AwayDiff.next_baseline(prev, now, int(Time.get_unix_time_from_system()))
	_base_wallet = w
	rooms = now.get("rooms_list", [])
	my_qings = {}
	for q in rooms:
		my_qings[q] = true
	_watch_after = int(now["rooms_to"]) if bool(now.get("rooms_ok", false)) else int(now.get("block", -1))
	_gift_lau = String(now.get("lau", "")).to_lower()
	_gift_after = int(now.get("gifts_to", -1))
	for x in now.get("gifts", []):
		_gift_seen[String(x["tx"])] = true  # on the card already
	_dirty = true
	save()
	away_card = card
	_scan_meetings.call_deferred(w)
	away_state = "hidden" if bool(card.get("first", false)) else "ready"
	for line in AwayDiff.lines(card):
		print("[Away] ", line)
	away_changed.emit()


## Every QING a read mentions → its name (else the short address).
static func names_for(now: Dictionary) -> Dictionary:
	var out := {}
	var add := func(q: String) -> void:
		var t: Dictionary = Registry.get_territory(q)
		if not t.is_empty():
			out[q] = String(t.get("name", ""))
	for q in now.get("rooms_list", []):
		add.call(String(q))
	for q in now.get("bars", {}):
		add.call(String(q))
	for q in now.get("qings", {}):
		add.call(String(q))
	return out


## The notification panel opened (true) or closed: while it is open the toasts and the
## arrival card step aside (it lists them), and the card counts as seen.
func panel_shown(on: bool) -> void:
	if on:
		away_seen = true
	if overlay:
		overlay.set_hidden(on)


func dismiss_away() -> void:
	away_dismissed = true
	away_seen = true
	if overlay:
		overlay.hide_card()
	away_changed.emit()


func _maybe_arrival_card() -> void:
	if _arrival_done or away_state != "ready" or away_dismissed or away_seen or overlay == null:
		return
	var s := get_tree().current_scene
	if s == null or not (s.scene_file_path in PLACE_SCENES):
		return
	if s.get("is_built") == false:
		return
	_arrival_done = true
	overlay.show_card(away_card, ARRIVAL_CARD_S)


## Writes the baseline (at most once a minute, and on quit). Never in a preview.
func save() -> void:
	_dirty = false
	if _no_save or _read_only or _base_wallet == "" or _base.is_empty():
		return
	AwayStore.save_for(_base_wallet, _base)


func _on_registry() -> void:
	if _base.is_empty() or Registry.catching_up or Registry.last_error != "":
		return
	_base = AwayDiff.with_registry(_base, Registry.count(), Registry.cursor_block)
	_dirty = true


func _refresh_totals() -> void:
	if _base_wallet == "" or rooms.is_empty():
		return
	var w := _base_wallet
	var head := await Chain.refresh_head()
	if head < 0 or w != _base_wallet:
		return
	var ps: PlayerState = Session.player
	var tmp := {"qings": {}, "qings_failed": []}
	await AwayRead.totals(tmp, rooms.slice(0, AwayRead.QINGS_MAX), head, w, ps.yue if ps != null and ps.has_yue() else "")
	if w == _base_wallet:
		_base = AwayDiff.with_qings(_base, tmp["qings"])
		_dirty = true


# --- Mentions in your rooms ------------------------------------------------------------------

## One eth_getLogs over every room you belong to, for the blocks since the last look (and one over the gift tokens).
func _watch() -> void:
	if _watching or _base_wallet == "":
		return
	_watching = true
	var head := await Chain.refresh_head()
	await _watch_gifts(head)
	if not rooms.is_empty() and _watch_after > 0 and head > _watch_after:
		var r: Dictionary = await Chain.logs.scan(rooms, [Contracts.TOPIC_ROOM_CHAT], _watch_after + 1, head)
		if r["ok"]:
			var by := AwayRead.split_lines(r["logs"], rooms, {"block": _watch_after})
			var all: Array = []
			for q in by:
				for l in by[q]:
					all.append(l)
					_on_line(l, q)
			_watch_after = head
			_base = AwayDiff.with_rooms_seen(_base, rooms, head, all)
			_dirty = true
	_watching = false


func _bind_feed(f: RoomFeed) -> void:
	if _feed != null and is_instance_valid(_feed) and _feed.arrived.is_connected(_on_feed_arrived):
		_feed.arrived.disconnect(_on_feed_arrived)
	_feed = f
	if f != null and not f.arrived.is_connected(_on_feed_arrived):
		f.arrived.connect(_on_feed_arrived)
	if f != null:
		for l in f.lines:  # the room you are in: its read lines may call a meeting
			if String(l.get("source", "chain")) != "say":
				_meet_line(l, f.qing)


func _on_feed_arrived(fresh: Array) -> void:
	if _feed == null or not is_instance_valid(_feed):
		return
	for l in fresh:
		_on_line(l, _feed.qing)


## A new room line from any source: alerts once if it names you (never your own).
## `replay` (screenshots and checks): a real line from the chain, passed through again.
func _on_line(l: Dictionary, qing: String, replay: bool = false) -> bool:
	if String(l.get("source", "chain")) == "say" or int(l.get("block", -1)) <= 0:
		return false  # only room lines (chain truth) name you
	_meet_line(l, qing)
	var k := ChatLines.key(l)
	if _seen_keys.has(k) and not replay:
		return false
	_seen_keys[k] = true
	var me := AwayDiff.me_of(Session.player, Session.wallet)
	if not AwayDiff.names_you(l, me):
		return false
	var place := String(Registry.get_territory(qing).get("name", NetProto.short_wallet(qing)))
	var here := _feed != null and is_instance_valid(_feed) and _feed.qing == qing and ChatFeed.feed_visible()
	raise("mention", "mention|" + qing, {"who": ChatLines.speaker(l), "place": place, "text": ChatLines.clean_text(String(l.get("text", "")), 90),
		"ref": k, "go": {"to": "line", "qing": qing, "key": k, "block": int(l["block"])},
		"note": ("replayed · block %s" % TokenFormat.group(str(int(l["block"])))) if replay else "block %s" % TokenFormat.group(str(int(l["block"]))),
		"quiet_sound": here and _focused()})  # the dock chimes for its own room
	return true


## Screenshots and checks: the newest `n` real lines of the current room, through the
## mention path again (a line that names the session's LAU alerts; others don't).
func replay_lines(n: int) -> int:
	if _feed == null or not is_instance_valid(_feed):
		return 0
	var hits := 0
	for l in _feed.lines.slice(maxi(0, _feed.lines.size() - n)):
		if _on_line(l, _feed.qing, true):
			hits += 1
	return hits


# --- Gifts to your LAU (WP 16.2) -------------------------------------------------------------------

## The gift tokens' Transfer logs to your LAU since the last look: each new one alerts (named by the chain).
func _watch_gifts(head: int) -> void:
	var w := _base_wallet
	var ps: PlayerState = Session.player
	if ps == null or ps.wallet != w or not ps.has_lau() or _gift_after <= 0 or head <= _gift_after:
		return
	var lau := String(ps.lau).to_lower()
	if lau != _gift_lau:  # a LAU switch: from now on, the new one
		_gift_lau = lau
		_gift_after = head
		return
	var r: Dictionary = await Chain.logs.scan(Gift.token_addresses(), Gift.topics_to(lau), _gift_after + 1, head)
	if w != _base_wallet:
		return
	var kept: Dictionary = await AwayRead.people_only(Gift.incoming(r["logs"], lau, w), head)
	if w != _base_wallet:
		return
	var fresh: Array = kept["gifts"].filter(func(x): return not _gift_seen.has(String(x["tx"])))
	var to := head if r["ok"] else int(r.get("scanned_to", -1))
	if int(kept["held_from"]) > 0:
		to = mini(to, int(kept["held_from"]) - 1)  # an unchecked sender: read again next time
	_gift_after = maxi(_gift_after, to)
	_base = AwayDiff.with_gifts_seen(_base, _gift_after)
	_dirty = true
	if fresh.is_empty():
		return
	var froms: Array = []
	for x in fresh:
		if not froms.has(x["from"]):
			froms.append(x["from"])
	var names: Dictionary = await AwayRead.givers(froms, head)
	for x in fresh:
		_raise_gift(String(x["tx"]), String(x["from"]), String(names.get(x["from"], NetProto.short_wallet(String(x["from"])))),
			String(x["token"]), AwayDiff.dec(String(x["wei"])), int(x["block"]))


## A "🎁 gift <tx>" line over the server whose receipt proved a gift to YOUR LAU (NetActivity, Gift.proof): the alert
## at once, without waiting for the next look (which then skips it). `giver` = the chain's name for the sender.
func gift_proven(pr: Dictionary, tx: String, giver: String) -> void:
	_raise_gift(tx.to_lower(), String(pr["from"]), giver, String(pr["token"]), pr["wei"], int(pr["block"]))


func _raise_gift(tx: String, from: String, giver: String, token: String, wei: PackedInt64Array, block: int) -> void:
	if tx == "" or _gift_seen.has(tx):
		return
	_gift_seen[tx] = true
	var blk := TokenFormat.group(str(block))
	raise("gift", "gift", {"who": giver, "text": "%s sent your LAU %s · block %s" % [giver, Gift.amount_text(token, wei), blk],
		"ref": tx, "go": {"to": "holdings", "token": token}, "note": "%s Transfer log · block %s" % [String(Gift.TOKENS.get(token, {}).get("name", "")), blk]})


# --- Invites, arrivals, crowns ---------------------------------------------------------------

func _on_note(x: Dictionary) -> void:
	if x.get("alerts", false):
		return  # one of ours (a mention, an arrival, a crown)
	if String(x.get("kind", "")) == "invite":
		raise("invite", "invite", {"text": String(x["text"]), "ref": String(x.get("ref", "")), "go": {"to": "invite", "id": String(x.get("ref", ""))}}, false)
		return
	# Other game notes (accepted, declined, results, refusals): a toast as before, no sound.
	var t := gate.push({"kind": "game", "group": "game", "text": String(x["text"]), "go": {"to": "invite", "id": String(x.get("ref", ""))}}, Time.get_ticks_msec() / 1000.0)
	if overlay and String(t["action"]) != "held":
		overlay.show_toast(t["toast"])


func _on_activity(item: Dictionary) -> void:
	var ev: Dictionary = item.get("ev", {})
	if String(ev.get("k", "")) != "arrive":
		return
	var room := String(ev.get("room", "")).get_slice("/", 0)
	var w := String(ev.get("w", ""))
	if not my_qings.has(room) or w == "" or w == Session.wallet:
		return
	var net := get_node_or_null("/root/Net")
	var who: String = net.names.display(w) if net and net.names else NetProto.short_wallet(w)
	raise("arrive", "arrive|" + room, {"who": who, "place": String(Registry.get_territory(room).get("name", NetProto.short_wallet(room))),
		"text": String(item.get("text", "")), "ref": w, "go": {"to": "qing", "qing": room}, "note": "game server"})


func _on_leads(lost: Array, _gained: Array, block: int) -> void:
	if not _primed.has(Session.wallet):
		return  # the first read of this launch: since the last visit, the card's business
	for a in lost:
		var place := String(Registry.get_territory(a).get("name", NetProto.short_wallet(a)))
		raise("crown", "crown", {"place": place, "text": "Lead lost at %s · someone passed you (YUE.Bar of known players, block %s)" % [place, TokenFormat.group(str(block))],
			"ref": String(a), "go": {"to": "qing", "qing": String(a)}, "note": "block %s" % TokenFormat.group(str(block))})


func _on_world_launched(addrs: Dictionary) -> void:
	if _read_only:
		return  # tool runs and --session= views announce nothing and remember nothing
	var a := WarReady.launch_alert(String(addrs.get("WORLD", "")), World.block, prefs.world_seen)
	if a.is_empty():
		return
	prefs.world_seen = String(a["ref"])
	prefs.save_prefs()
	raise("world", "world", a)


# --- Meetings (WP 15.2) -------------------------------------------------------------------------

## A chain room line that calls a meeting (Meeting.from_line) joins the list; the same meeting twice keeps the first line.
func _meet_line(l: Dictionary, qing: String) -> void:
	var m := Meeting.from_line(l, qing)
	if m.is_empty() or meetings.has(m["key"]):
		return
	if Meeting.state(m, Chain.head_block) == "past":
		return
	m["place"] = String(Registry.get_territory(qing).get("name", NetProto.short_wallet(qing)))
	meetings[m["key"]] = m
	meetings_changed.emit()


## Once per wallet, after the away read: one eth_getLogs over your rooms for the last Meeting.LOOKBACK blocks (meetings
## called before this launch). Later lines come through the tail (_watch) and the room feed.
func _scan_meetings(w: String) -> void:
	if _meet_scanned == w or rooms.is_empty():
		return
	_meet_scanned = w
	var head := await Chain.refresh_head()
	if head <= 0 or w != _base_wallet:
		return
	var to := _watch_after if _watch_after > 0 else head
	var r: Dictionary = await Chain.logs.scan(rooms, [Contracts.TOPIC_ROOM_CHAT], maxi(1, head - Meeting.LOOKBACK), to)
	var by := AwayRead.split_lines(r.get("logs", []), rooms, {})
	for q in by:
		for l in by[q]:
			_meet_line(l, q)
	if not r["ok"]:
		print("[Meet] the look back stopped at block %d: meetings before it may be missing" % int(r.get("scanned_to", -1)))


## Every few seconds: the alert at ~10 min (once per meeting), "now" news, and past ones dropped.
func _meet_tick() -> void:
	var head := Chain.head_block
	if head <= 0 or meetings.is_empty():
		return
	var changed := false
	for k in meetings.keys():
		var m: Dictionary = meetings[k]
		var st := Meeting.state(m, head)
		if st == "past":
			meetings.erase(k)
			changed = true
			continue
		if st in ["soon", "now"] and not _meet_alerted.has(k):
			_meet_alerted[k] = true
			var words := String(m["words"]) if String(m["words"]) != "" else "a meeting"
			raise("meeting", "meeting|" + String(k), {"place": m["place"], "who": m["by"],
				"text": "%s at %s, called by %s · block %s · %s" % [words, m["place"], m["by"], TokenFormat.group(str(int(m["block"]))), Meeting.when_text(m, head)],
				"ref": k, "go": {"to": "qing", "qing": m["qing"]}, "note": "block %s" % TokenFormat.group(str(int(m["block"])))})
	if changed:
		meetings_changed.emit()


## The meetings worth showing now (Meeting.upcoming over the list).
func meetings_now(n: int = Meeting.MAX_LIST) -> Array:
	return Meeting.upcoming(meetings.values(), Chain.head_block, n)


# --- Raising one ----------------------------------------------------------------------------

## An alert of `kind` (AlertGate.KINDS): merged/paced by the gate, a toast, a note under
## the bell (unless the note exists already), the sound, and the taskbar flash when the
## window is not focused. Off kinds do nothing.
func raise(kind: String, group: String, a: Dictionary, add_note: bool = true) -> Dictionary:
	if _server or not prefs.on(kind):
		return {}
	a["kind"] = kind
	a["group"] = group
	var now := Time.get_ticks_msec() / 1000.0
	var res := gate.push(a, now)
	if add_note:
		var one := {"kind": kind, "count": 1, "who": a.get("who", ""), "place": a.get("place", ""), "text": a.get("text", "")}
		Invites.add_note(kind, AlertGate.text_of(one), String(a.get("ref", "")), {"alerts": true, "go": a.get("go", {}), "place": a.get("place", "")})
	if overlay and String(res["action"]) != "held":
		overlay.show_toast(res["toast"])
	if prefs.sound and not a.get("quiet_sound", false) and gate.sound_ok(now):
		Cues.play(self, String(CUES.get(kind, "alert")))
	if prefs.flash and not _focused() and gate.attention_ok(now):
		DisplayServer.window_request_attention()
	raised.emit(res["toast"])
	return res


static func _focused() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	return DisplayServer.window_is_focused()


# --- Going there -------------------------------------------------------------------------------

## WP 15.1: the context NoteAction needs, from where you are now.
func note_ctx() -> Dictionary:
	var s := get_tree().current_scene
	var here := GameManager.territory_address.to_lower() if s and s.scene_file_path == Travel.TERRITORY_SCENE else ""
	var front := s != null and s.scene_file_path == FRONT_DOOR
	var wq := NoteAction.war_qing(here, Session.bars)
	return {"here": here, "opps": here != "" or front, "war_qing": wq,
		"war_name": String(Registry.get_territory(wq).get("name", "")) if wq != "" else ""}


## A note's (or a toast's) one button, here and now: NoteAction.of with note_ctx().
func action_for(note: Dictionary) -> Dictionary:
	return NoteAction.of(note, note_ctx())


## A card line or a toast was clicked: {to: "qing"|"line"|"invite"|"chat"|"opps"|"war", qing, key, block, id}.
func go(target: Dictionary) -> void:
	var s := get_tree().current_scene
	for p in (s.find_children("NotificationPanel", "", true, false) if s else []):
		if p.has_method("close"):
			p.close()
	match String(target.get("to", "")):
		"qing":
			var q := String(target.get("qing", ""))
			if q != "" and not (s and s.scene_file_path == Travel.TERRITORY_SCENE and GameManager.territory_address == q):
				Warp.to(get_tree(), q)
		"line":
			pending_line = target.duplicate()
			var q := String(target.get("qing", ""))
			if not (s and s.scene_file_path == Travel.TERRITORY_SCENE and GameManager.territory_address == q):
				Warp.to(get_tree(), q)
			_maybe_open_line()
		"invite":
			var p = s.find_child("NotificationPanel", true, false) if s else null
			if p and p.has_method("open"):
				p.open()
		"chat":
			if ChatFeed.hud and ChatFeed.bar_allowed():
				ChatFeed.hud.bar.open()
		"holdings":  # WP 16.2: "Where to keep it", here (the front door's card unfolds it; elsewhere its own overlay)
			if s and s.scene_file_path == FRONT_DOOR and s.has_method("open_panel"):
				s.open_panel("holdings")
			else:
				var tk := String(target.get("token", ""))
				ReactorMoves.open_holdings(self, tk if tk != "" else "affection")
		"opps":
			if s and s.has_method("open_opportunities"):
				s.open_opportunities()  # a territory
			elif s and s.scene_file_path == FRONT_DOOR and s.has_method("open_panel"):
				s.open_panel("opps")
			else:
				go({"to": "qing", "qing": target.get("qing", "")})
		"war":
			var q := String(target.get("qing", ""))
			if q == "":
				return
			pending_war = q
			pending_war_cell = {"lat": String(target["lat"]), "lon": String(target["lon"])} if target.has("lat") and target.has("lon") else {}
			if not (s and s.scene_file_path == Travel.TERRITORY_SCENE and GameManager.territory_address.to_lower() == q.to_lower()):
				Warp.to(get_tree(), q)
			_maybe_open_war()


## After a "war" click: once built in that territory, the war table opens (CoreActions.open_war).
func _maybe_open_war() -> void:
	if pending_war == "":
		return
	var s := get_tree().current_scene
	if s == null or s.scene_file_path != Travel.TERRITORY_SCENE or GameManager.territory_address.to_lower() != pending_war.to_lower():
		return
	if s.get("is_built") == false or not s.has_method("open_war_table"):
		return
	pending_war = ""
	var cell := pending_war_cell
	pending_war_cell = {}
	s.open_war_table(cell)


## After a "line" click: once in that territory with its room read, the history opens at the line.
func _maybe_open_line() -> void:
	if pending_line.is_empty():
		return
	var s := get_tree().current_scene
	var q := String(pending_line.get("qing", ""))
	if s == null or s.scene_file_path != Travel.TERRITORY_SCENE or GameManager.territory_address != q or s.get("is_built") == false:
		return
	var f: RoomFeed = ChatFeed.current
	if f == null or f.qing != q or not f.is_loaded():
		return
	var panel = ChatFeed.hud.get("feed") if ChatFeed.hud else null
	if panel == null or not panel.has_method("open_history_at"):
		return
	var target := pending_line
	pending_line = {}
	panel.open_history_at(String(target.get("key", "")), int(target.get("block", -1)))


# --- The land watch (WP 29.1, LEARNINGS §174) -----------------------------------------------------

## Looks for new proven takes (WorldClaims: the chain's own index) since the last look, this wallet's cursor. Your losses
## raise a "land" alert (its button: Win it back); every take goes to the activity feed; `land_events` lets the town show
## it. The first look for a wallet only sets the cursor. Called every LAND_S, and soon after your own Code (WarTable).
func land_poll() -> void:
	if _server or _land_reading or not World.is_live():
		return
	var world := String(World.address_of("WORLD"))
	var vitus := String(World.point("WORLD", "vitus"))
	if world == "" or vitus == "":
		return
	_land_reading = true
	var ix: Dictionary = await WorldClaims.refresh(world, vitus, World.deployed_block())
	await _raid_poll()
	_land_reading = false
	if not bool(ix.get("ok", false)):
		return
	var w := String(Session.wallet).to_lower()
	if _land_cursor.is_empty():
		_land_load()
	if bool(ix.get("partial", false)):
		# WP 30.4: the index is still catching up (it reads oldest first): nothing is news, and no crown is named, until it
		# has read every take; the next pass comes in a few seconds instead of a minute
		_land_t = LAND_S - 4.0
		return
	_crown_poll(int(ix.get("scanned_to", -1)))
	var since: Dictionary = _land_cursor.get(w, {})
	var got := LandWatch.events(WorldClaims.rows(), since, w)
	if not (got["cursor"] as Dictionary).is_empty():
		_land_cursor[w] = got["cursor"]
		if not _read_only and w != "":
			_land_save()
	var evs: Array = got["events"]
	if evs.is_empty():
		return
	LandRushRead.invalidate()
	SideRead.invalidate()  # WP 32.1: a take moves the war
	var net := get_node_or_null("/root/Net")
	var name_of := func(x: String) -> String: return String(net.names.display(x)) if net and net.names else ""
	var town_of := func(q: String) -> String: return String(Registry.get_territory(q).get("name", NetProto.short_wallet(q)))
	for e in evs:
		var r: Dictionary = e["row"]
		e["off"] = land_offset(String(r["qing"]), String(r["lat"]), String(r["lon"]))
		var off: Dictionary = e["off"]
		e["text"] = LandWatch.line(e, name_of, town_of, LandWatch.offset_text(int(off["di"]), int(off["dj"])) if not off.is_empty() else "")
		if net != null and net.get("activity") != null:
			var ev := {"k": "land", "w": String(r["wallet"]), "room": String(r["qing"]), "block": int(r["block"]), "kind": String(e["kind"]),
				"cell": LandWatch.offset_text(int(off["di"]), int(off["dj"])) if not off.is_empty() else ""}
			if String(e["prev"]) != "":
				ev["w2"] = String(e["prev"])
			net.activity.add_local(ev)
		if String(e["kind"]) == "lost" and not _read_only:
			var q := String(r["qing"])
			raise("land", "land", {"text": String(e["text"]), "place": town_of.call(q), "ref": q,
				"go": {"to": "war", "qing": q, "lat": String(r["lat"]), "lon": String(r["lon"])},
				"note": "VITUS mint, block %s" % TokenFormat.group(str(int(r["block"])))})
	land_events.emit(evs)


## WP 29.6: struck raids (RaidLog, H2O's mints in Faa transactions) since the last look → the feed and `raid_events`.
func _raid_poll() -> void:
	var war := String(World.address_of("WAR"))
	var h2o := String(World.point("WAR", "h2o"))
	if war == "" or h2o == "":
		return
	var ix: Dictionary = await RaidLog.refresh(war, h2o, World.deployed_block())
	if not bool(ix.get("ok", false)) or bool(ix.get("partial", false)):
		return  # WP 30.4: a partial index announces nothing (the next land pass reads on)
	if _land_cursor.is_empty():
		_land_load()
	var got := RaidLog.since(RaidLog.rows(), _raid_cursor)
	if not (got["cursor"] as Dictionary).is_empty() and got["cursor"] != _raid_cursor:
		_raid_cursor = got["cursor"]
		if not _read_only:
			_land_save()
	var raids: Array = got["raids"]
	if raids.is_empty():
		return
	var net := get_node_or_null("/root/Net")
	var name_of := func(x: String) -> String: return String(net.names.display(x)) if net and net.names else ""
	var town_of := func(q: String) -> String: return String(Registry.get_territory(q).get("name", NetProto.short_wallet(q)))
	for r in raids:
		r["text"] = RaidLog.line(r, name_of, town_of, String(Session.wallet))
		if net != null and net.get("activity") != null:
			net.activity.add_local({"k": "raid", "w": String(r["wallet"]), "room": String(r["qing"]), "block": int(r["block"]),
				"pos": int(r["pos"]), "amount": TokenFormat.wei_to_tokens(BigInt.from_hex(String(r["h2o"])))})
	raid_events.emit(raids)


## WP 30.2: a season closed since the last look: its land crown to the feed and `land_crowned` (the town celebrates the
## winner's own). The first look only remembers the newest closed season.
func _crown_poll(head: int) -> void:
	var cs := LandRush.crowns(WorldClaims.rows(), head)
	if cs.is_empty():
		return
	var newest := int(cs[-1]["season"])
	if _crown_seen < 0:
		_crown_seen = newest
		if not _read_only:
			_land_save()
		return
	if newest <= _crown_seen:
		return
	_crown_seen = newest
	if not _read_only:
		_land_save()
	var c: Dictionary = cs[-1]
	var net := get_node_or_null("/root/Net")
	if net != null and net.get("activity") != null:
		net.activity.add_local({"k": "land_crown", "w": String(c["wallet"]), "season": int(c["season"]), "cells": int(c["cells"]),
			"towns": int(c["towns"]), "block": (int(c["season"]) + 1) * Season.SEASON_BLOCKS})
	land_crowned.emit(c)
	# WP 32.1: the side crown of the same season (the holders' sides read at its last block; none when unread or level)
	var sr: Dictionary = await SideRead.read(true)
	for sc in sr.get("crowns", []):
		if int(sc.get("season", -1)) == int(c["season"]) and String(sc.get("side", "")) != "" and net != null and net.get("activity") != null:
			net.activity.add_local({"k": "side_crown", "side": String(sc["side"]), "season": int(sc["season"]),
				"text": SideWar.crown_line(sc), "block": int(sc["block"]) + 1})  # WP 33.1: the line names a house too


## A take's board offset at its QING ({di, dj}; {} when the QING is unknown or the cell is off its 17 × 17 board).
static func land_offset(qing: String, lat: String, lon: String) -> Dictionary:
	var t: Dictionary = Registry.get_territory(qing)
	if t.is_empty() or String(t.get("lat_word", "")) == "":
		return {}
	var c := LaunchSmoke.centre_args(String(WorldRules.LAUNCH.get("order", "")), BigInt.word_to_signed_hex(String(t["lat_word"])),
		BigInt.word_to_signed_hex(String(t["lon_word"])))
	return WorldCells.offset_of(c, lat, lon)


## Soon after your own Code: a short wait for the node to serve the mint log, then a look.
func land_poll_soon(after_s: float = 6.0) -> void:
	await get_tree().create_timer(after_s).timeout
	land_poll()


func _land_load() -> void:
	var c := ConfigFile.new()
	if c.load(LAND_PATH) != OK:
		return
	_crown_seen = int(c.get_value("crown", "season", _crown_seen))
	var rc := String(c.get_value("raid", "cursor", ""))
	if rc.contains(":"):
		_raid_cursor = {"block": int(rc.get_slice(":", 0)), "index": int(rc.get_slice(":", 1))}
	for w in c.get_section_keys("cursor") if c.has_section("cursor") else []:
		var v := String(c.get_value("cursor", w, ""))
		if v.contains(":"):
			_land_cursor[w] = {"block": int(v.get_slice(":", 0)), "index": int(v.get_slice(":", 1))}


func _land_save() -> void:
	var c := ConfigFile.new()
	for w in _land_cursor:
		var k: Dictionary = _land_cursor[w]
		if String(w) != "" and not k.is_empty():
			c.set_value("cursor", String(w), "%d:%d" % [int(k["block"]), int(k["index"])])
	if _crown_seen >= 0:
		c.set_value("crown", "season", _crown_seen)
	if not _raid_cursor.is_empty():
		c.set_value("raid", "cursor", "%d:%d" % [int(_raid_cursor["block"]), int(_raid_cursor["index"])])
	c.save(LAND_PATH)
