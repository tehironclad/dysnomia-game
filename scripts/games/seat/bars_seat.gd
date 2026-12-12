class_name BarsSeat
extends Node
## The Bars Duel seated (WP 26.9, LEARNINGS §163): played at the arcade's card table in first person, as Twenty-One is.
## You sit on your stool; both cards lie on the felt (BarCardFace drawn into the table: your card face up when it is your
## pick, theirs face down until the block after the pick draws it), the two plates in front of you are RAVEN and EAGLE,
## your hearts and rounds on your seat's plate, the block that drew the last card on the dealer's sign.
##
## Three modes, as Twenty-One's:
## - play: your Bars Duel here over the game server (BarsMatch replayed from NetMatch); a pick is the move "pick" (free).
## - watch: the one you sat down to watch (NetWatch); the table's line is the hit key.
## - practice: your deck (your bars, Session's last read) against Dysnomia's (the development snapshot) on this computer.
##   The house's card comes from the first block mined after your pick, read from the chain, as a match's does; the house
##   picks its own card's longer tower. Nothing is posted. No deck read, no head read: no cards ("—"), never a made-up one.

const HOUSE_PAUSE := 1.4
const REVEAL_S := 2.6
const VIEW := Vector2i(300, 386)

var place: Node          ## GamesPlace
var table: CardTable3D
var seat: TableSeat
var mode := "practice"   ## play | wait | watch | practice
var match_id := ""
var my_seat := 0
var practice: BarsMatch
var practice_block := -1
var practice_why := ""   ## why practice can't deal ("" = it can)
var _busy := false
var _hover := ""
var _faces: Array = []   ## per seat: {vp: SubViewport, face: BarCardFace, mesh: MeshInstance3D}
var _shown_rounds := 0
var _reveal_until := 0
var _result_said := ""


## Pure: whose card shows face up for seat `who` (the viewer is `me`, −1 watching): {card, up, note, mark, stat}.
static func face_for(g: BarsMatch, who: int, me: int, revealing: bool) -> Dictionary:
	if g == null or not g.dealt:
		return {"card": {}, "up": false, "note": "the decks are read at the deal block", "mark": "", "stat": -1}
	var h: Dictionary = g.history[-1] if not g.history.is_empty() else {}
	if (revealing or g.over()) and not h.is_empty():
		var slot := 0 if int(h["picker"]) == who else 1
		var c := {}
		for x in g.decks[who]:
			if String(x["qing"]) == String(h["qings"][slot]):
				c = x
		return {"card": c, "up": true, "note": "", "mark": "win" if int(h["result"]) == who else ("" if int(h["result"]) < 0 else "lose"),
			"stat": int(h["k"])}
	var mine := g.card_of(who)
	if not mine.is_empty():
		return {"card": mine, "up": true, "note": "", "mark": "", "stat": -1}
	if g.over():
		return {"card": {}, "up": false, "note": "—", "mark": "", "stat": -1}
	return {"card": {}, "up": false, "note": "drawn by the first block after the pick", "mark": "", "stat": -1}


## Both cards stand on little easels in front of the viewer's seat, facing it: the viewer's own on the left, the other on
## the right (each machine draws its own view; watching, player 0's seat). Card `who`, viewer at seat `view`.
static func card_xf(who: int, view: int) -> Transform3D:
	var b := CardTable3D.seat_basis(view)
	var x := -0.17 if who == view else 0.17
	return Transform3D(b * Basis(Vector3.RIGHT, -0.62), b * Vector3(x, CardTable3D.TOP + 0.16, CardTable3D.HAND_R - 0.14))


func _place_card(mi: MeshInstance3D, who: int, view: int) -> void:
	mi.transform = card_xf(who, view)


## Pure: the house's pick in practice: its own card's longer tower (RAVEN on a tie).
static func house_pick(c: Dictionary) -> int:
	if c.is_empty():
		return 0
	return 1 if int(c["floors"][1]) > int(c["floors"][0]) else 0


## Pure: "♥♥♡ · 4 rounds".
static func lives_line(g: BarsMatch, who: int) -> String:
	if g == null:
		return "—"
	return "%s · %d round%s" % ["♥".repeat(BarsMatch.LIVES - int(g.wounds[who])) + "♡".repeat(int(g.wounds[who])), int(g.won[who]),
		"" if int(g.won[who]) == 1 else "s"]


func setup(p_place: Node, p_table: CardTable3D, p_seat: TableSeat) -> void:
	place = p_place
	table = p_table
	seat = p_seat
	for i in 2:
		var vp := SubViewport.new()
		vp.size = VIEW
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var face := BarCardFace.new()
		vp.add_child(face)
		add_child(vp)
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.3, 0.3 * VIEW.y / VIEW.x)
		mi.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = vp.get_texture()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		_place_card(mi, i, 0)
		mi.visible = false
		table.add_child(mi)
		_faces.append({"vp": vp, "face": face, "mesh": mi})


func is_active() -> bool:
	return seat.is_active() and seat.get_meta("owner", null) == self


func sit() -> void:
	seat.set_meta("owner", self)
	_pick_mode()
	_result_said = ""
	table.show_caption(false)
	table.set_button_words({"hit": "RAVEN", "stand": "EAGLE"})
	if not Invites.match_changed.is_connected(_on_match):
		Invites.match_changed.connect(_on_match)
	seat.title.text = "BARS DUEL · %s" % String(place.territory.get("name", "")).to_upper()
	for f in _faces:
		(f["mesh"] as MeshInstance3D).visible = true
	_show()
	var eye := table.global_transform * CardTable3D.seat_eye(my_seat)
	seat.enter(eye, 54.0, place.player.get_node_or_null("PlayerModel"), [place.hud_layer])
	seat.howto.setup(howto_spec())
	seat.howto.open_card(GameHowto.Mode.KEY)
	await seat.entered
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if mode == "practice" and (practice == null or practice.over()):
		await _practice_deal()
	_show()


func howto_spec() -> Dictionary:
	var rules := PackedStringArray(["Your bars are your deck: one card a QING where you have bars, RAVEN = your Hypobar there as tower floors, EAGLE = your Epibar.",
		"The picker sees their own card and picks RAVEN or EAGLE; the other card is drawn by the first block after the pick, so nobody knows it first. The longer tower takes the round.",
		"Losing by %d floors or more is a wound: three wounds and you're out. After %d rounds the most rounds taken wins." % [BarsMatch.WOUND, BarsMatch.ROUNDS]])
	match mode:
		"practice": rules.append("Practice: your deck against Dysnomia's, on this computer; nothing is posted. A live duel: invite a player online (%s → Bars)." % ControlsHelp.key_of("notifications"))
		"watch": rules.append("You are watching #%s over the game server. %s puts you in line for the table." % [match_id, ControlsHelp.key_of("table_hit")])
		_: rules.append("Duel #%s over the game server: a pick goes to the server (free, not a transaction); the decks were read at the deal block." % match_id)
	return {"title": "Bars Duel", "tag": String(place.territory.get("name", "")), "rules": rules, "controls": controls(),
		"accent": BarCardFace.GOLD, "verb": "watch" if mode == "watch" else "play", "esc": "stand up"}


func controls() -> Array:
	var rows: Array = []
	if mode == "watch":
		rows.append([ControlsHelp.key_of("table_hit"), "wait for the table (play next)"])
	elif mode == "practice" and (practice == null or practice.over()):
		rows.append([ControlsHelp.key_of("table_hit"), "deal again"])
	else:
		rows.append([ControlsHelp.key_of("table_hit"), "RAVEN"])
		rows.append([ControlsHelp.key_of("table_stand"), "EAGLE"])
		rows.append(["Click", "the plates on the table"])
	rows.append([ControlsHelp.key_of("notifications"), "invite a player online"])
	rows.append(["Esc", "stand up"])
	return rows


func stand() -> void:
	if Invites.match_changed.is_connected(_on_match):
		Invites.match_changed.disconnect(_on_match)
	table.show_buttons(-1)
	table.set_button_words({})
	table.show_caption(true)
	for f in _faces:
		(f["mesh"] as MeshInstance3D).visible = false
	seat.leave()
	await seat.exited
	seat.remove_meta("owner")


func _pick_mode() -> void:
	var me := Invites.me()
	var m: Dictionary = Invites.table_match(place.qing, "bars", Session.wallet if Session.wallet != "" else me)
	match_id = ""
	mode = "practice"
	my_seat = 0
	if m.is_empty():
		m = Invites.watched_match(place.qing, "bars")
		if not m.is_empty():
			match_id = String(m["id"])
			mode = "watch"
		return
	match_id = String(m["id"])
	var nm := _nm()
	my_seat = maxi(0, nm.index_of(me)) if nm else 0
	Invites.sat_down(match_id)
	mode = "play"


func _nm() -> NetMatch:
	return Invites.matches.get(match_id) if match_id != "" else null


func _game() -> BarsMatch:
	if mode == "practice":
		return practice
	var nm := _nm()
	return nm.m["game"] if nm else null


func _on_match(id: String) -> void:
	if id == match_id and is_active():
		_show()


func _my_pick() -> bool:
	var g := _game()
	if g == null or not g.dealt or g.over() or g.turn != my_seat or _busy or Time.get_ticks_msec() < _reveal_until:
		return false
	if mode == "practice":
		return true
	var nm := _nm()
	return mode == "play" and nm != null and String(nm.m.get("status", "")) == "playing" and String(nm.m.get("waiting", "")) == ""


## Draws the table from the game as it stands: the two cards, the plates, the seats' plates, the dealer's sign, the words.
func _show() -> void:
	var g := _game()
	if g != null and g.history.size() > _shown_rounds:
		_shown_rounds = g.history.size()
		_reveal_until = Time.get_ticks_msec() + int(REVEAL_S * 1000.0)
		var h: Dictionary = g.history[-1]
		seat.call_out(BarsMatch.round_text(h, _names()), BarCardFace.GOLD, REVEAL_S)
		get_tree().create_timer(REVEAL_S + 0.05).timeout.connect(func(): if is_active(): _show())
	var revealing := Time.get_ticks_msec() < _reveal_until
	var me := my_seat if mode != "watch" else -1
	var names := _names()
	for who in 2:
		var f := face_for(g, who, me, revealing)
		var card_face: BarCardFace = _faces[who]["face"]
		card_face.owner_line = "%s%s" % [names[who], " (you)" if who == me and mode != "practice" else ""]
		_place_card(_faces[who]["mesh"], who, my_seat if mode != "watch" else 0)
		card_face.stat = int(f["stat"])
		card_face.mark = String(f["mark"])
		card_face.set_card(f["card"], "", bool(f["up"]), String(f["note"]))  # as the overlay: a drawn card is face up
		(_faces[who]["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	table.show_buttons(my_seat if mode != "watch" else -1, _my_pick())
	var seats: Array = []
	for i in 2:
		seats.append({"name": "%s  %s" % [names[i], lives_line(g, i) if g else "—"], "total": -1, "turn": g != null and g.dealt and not g.over() and g.turn == i})
	table.set_seats(seats)
	var block := -1
	if g != null and not g.history.is_empty():
		block = int(g.history[-1].get("block", -1))
	elif g != null:
		block = g.deck_block
	table.set_dealer(("DRAWN BY THE CHAIN\nblock %s" % ArcadeScores.grouped(block)) if block >= 0 else "DRAWN BY THE CHAIN")
	seat.stats.text = _stats_text(g)
	seat.set_badge(_badge(), mode != "practice")
	seat.set_controls(controls())
	if g != null and g.over() and _result_said != "%s|%d" % [match_id, g.round_n]:
		_result_said = "%s|%d" % [match_id, g.round_n]
		seat.show_toast(_end_words(g, names), 8.0)


func _names() -> Array:
	if mode == "practice":
		return ["your deck", "Dysnomia's deck"]
	var nm := _nm()
	return [nm.name_of(0), nm.name_of(1)] if nm else ["—", "—"]


func _stats_text(g: BarsMatch) -> String:
	if g == null:
		return practice_why if mode == "practice" and practice_why != "" else "—"
	if not g.dealt:
		return "the deal: both decks read at one block"
	if g.over():
		return "OVER · " + g.why.get_slice(":", 0)  # the whole reason is the end's toast
	return "ROUND %d OF %d · %s" % [mini(g.round_n + 1, BarsMatch.ROUNDS), BarsMatch.ROUNDS,
		"your pick" if g.turn == my_seat and mode != "watch" else "%s picks" % _names()[g.turn]]


func _badge() -> String:
	match mode:
		"practice": return "PRACTICE · your deck against Dysnomia's, on this computer: nothing is posted"
		"watch": return "WATCHING #%s over the game server" % match_id
	return "LIVE DUEL #%s over the game server · a pick is free; the cards come from blocks" % match_id


func _end_words(g: BarsMatch, names: Array) -> String:
	if g.winner == 2:
		return "A push: %s." % g.why
	return "%s won (%s)." % [names[g.winner] if g.winner < names.size() else "—", g.why]


# --- Input ----------------------------------------------------------------------

func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var k := _button_under(event.position)
		if k != _hover:
			_hover = k
			table.hover_button(k)
		return false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var k := _button_under(event.position)
		if k != "":
			_act(0 if k == "hit" else 1)
			return true
		return false
	if event.is_action_pressed("table_hit"):
		if mode == "watch":
			var err := Invites.toggle_line(place.qing, "bars")
			if err != "":
				seat.show_toast(err)
			return true
		_act(0)
		return true
	if event.is_action_pressed("table_stand"):
		_act(1)
		return true
	return false


func _button_under(pos: Vector2) -> String:
	if seat.cam == null or not seat.is_inside():
		return ""
	var inv := table.global_transform.affine_inverse()
	var o := inv * seat.cam.project_ray_origin(pos)
	var d := inv.basis * seat.cam.project_ray_normal(pos)
	if d.y >= -0.001:
		return ""
	var t := (CardTable3D.TOP - o.y) / d.y
	return CardTable3D.button_at(my_seat, o + d * t)


func _act(k: int) -> void:
	if not seat.is_inside() or _busy:
		return
	if mode == "practice":
		if practice == null or practice.over():
			if k == 0:
				await _practice_deal()
			return
		if not _my_pick():
			return
		await _practice_pick(0, k)
		return
	if not _my_pick():
		return
	_busy = true
	if not Invites.send_move(match_id, "pick", [k]):
		seat.show_toast("Not sent: the game server isn't answering. —")
	else:
		seat.call_out("%s · the next block draws their card…" % BarDeck.STATS[k], BarCardFace.GOLD, 1.6)
	_show()
	await get_tree().create_timer(1.0).timeout
	_busy = false
	_show()


# --- Practice: your deck against Dysnomia's, the cards from blocks read from the chain -------------------------------

func _practice_decks() -> Array:
	var s := get_node_or_null("/root/Session")
	var mine: Array = []
	if s != null and String(s.wallet) != "" and int(s.bars_block) >= 0:
		mine = BarDeck.of_bars(s.bars, int(s.bars_block), _qnames(s.bars.keys()))
	var recs := {}
	for a in DevelopmentSnapshot.addresses():
		recs[a] = DevelopmentSnapshot.lookup(a)
	return [mine, BarDeck.of_snapshot(recs, _qnames(recs.keys()))]


func _qnames(addrs: Array) -> Dictionary:
	var out := {}
	for a in addrs:
		var t: Dictionary = Registry.get_territory(String(a))
		if not t.is_empty():
			out[String(a).to_lower()] = String(t.get("name", ""))
	return out


## The newest block after `after` (−1: any), read from the chain: {number, hash} or {} when the node doesn't answer.
func _block_after(after: int) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while is_inside_tree() and Time.get_ticks_msec() - t0 < 40000:
		var r: Dictionary = await Chain.rpc.get_block("latest")
		var b = r.get("result") if r.get("ok", false) else null
		if b is Dictionary and String(b.get("hash", "")).length() == 66:
			var n := String(b.get("number", "0x0")).hex_to_int()
			if n > after:
				return {"number": n, "hash": String(b["hash"])}
		await get_tree().create_timer(2.0).timeout
	return {}


func _practice_deal() -> void:
	_busy = true
	var d := _practice_decks()
	practice_why = ""
	if (d[0] as Array).is_empty():
		practice_why = "your deck: — (no bars read)"
		practice = null
	else:
		seat.call_out("dealing from the next block…", BarCardFace.GOLD, 2.0)
		var blk := await _block_after(practice_block)
		if blk.is_empty():
			practice_why = "the head: — (no block, no cards)"
			practice = null
		else:
			practice = BarsMatch.new()
			practice.deal(String(blk["hash"]), int(blk["number"]), d[0], d[1])
			practice_block = int(blk["number"])
			_shown_rounds = 0
	_busy = false
	if is_active():
		_show()


func _practice_pick(who: int, k: int) -> void:
	_busy = true
	seat.call_out("%s · the next block draws the other card…" % BarDeck.STATS[k], BarCardFace.GOLD, 1.6)
	_show()
	var blk := await _block_after(practice_block)
	if blk.is_empty():
		seat.show_toast("The chain's head: — (no new block read): the card waits.")
		_busy = false
		_show()
		return
	practice_block = int(blk["number"])
	practice.pick(who, k, String(blk["hash"]), practice_block)
	_busy = false
	if not is_active():
		return
	_show()
	if not practice.over() and practice.turn == 1:  # the house's pick: its own card's longer tower, after the reveal
		await get_tree().create_timer(REVEAL_S + HOUSE_PAUSE).timeout
		if is_active() and practice != null and not practice.over() and practice.turn == 1:
			await _practice_pick(1, house_pick(practice.card_of(1)))


## Tools (screenshot.gd --seat=bars --seat-phase=seated|reveal): practice from the --session wallet's bars, read from the
## chain (≤ 30 s), dealt from the head block; "reveal" picks RAVEN once and holds the reveal. Nothing is posted.
func preview(phase: String) -> void:
	seat.howto.close_card(false)
	var s := get_node_or_null("/root/Session")
	var t0 := Time.get_ticks_msec()
	while s != null and String(s.wallet) != "" and int(s.bars_block) < 0 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	if mode == "practice" and practice == null:
		await _practice_deal()
	if phase == "reveal" and practice != null and not practice.over() and practice.turn == 0:
		await _practice_pick(0, 0)
		_reveal_until = Time.get_ticks_msec() + 600000
		_show()

