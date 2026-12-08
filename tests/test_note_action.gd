extends TestCase
## WP 15.1: every note under the bell carries its one button (NoteAction), the same on its toast.

const Q := "0x1299bbac80f7038c19c20843f80608bd80c14a74"
const R := "0x2222222222222222222222222222222222222222"


func _mention(q: String) -> Dictionary:
	return {"kind": "mention", "place": "Ganymede", "go": {"to": "line", "qing": q, "key": "k1", "block": 1234567}}


func test_mention_opens_the_line() -> void:
	var a := NoteAction.of(_mention(Q), {"here": Q})
	eq(a["label"], "Open at the line")
	eq(a["go"]["to"], "line")
	check(String(a["tip"]).contains("1,234,567"), a["tip"])
	a = NoteAction.of(_mention(Q), {"here": R})
	eq(a["label"], "Go and read it", "another QING's room: travel, then the line")
	eq(a["go"]["qing"], Q)
	eq(NoteAction.of({"kind": "mention", "go": {"to": "line", "qing": Q}}, {}), {}, "no line key: no button")


func test_arrival_goes_or_says_hello() -> void:
	var n := {"kind": "arrive", "place": "Ganymede", "go": {"to": "qing", "qing": Q}}
	var a := NoteAction.of(n, {"here": ""})
	eq(a["label"], "Go to Ganymede")
	eq(a["go"], {"to": "qing", "qing": Q})
	a = NoteAction.of(n, {"here": Q.to_upper().replace("0X", "0x")})
	eq(a["label"], "Say hello", "already there (any case): the chat bar")
	eq(a["go"]["to"], "chat")


func test_crown_wins_it_back_where_it_can() -> void:
	var n := {"kind": "crown", "place": "", "go": {"to": "qing", "qing": Q}}
	var a := NoteAction.of(n, {"opps": true})
	eq(a["label"], "Win it back")
	eq(a["go"]["to"], "opps")
	a = NoteAction.of(n, {"opps": false})
	eq(a["label"], "Go to " + NetProto.short_wallet(Q), "no panel here: go there; no name read: the short address")
	eq(a["go"]["to"], "qing")


func test_world_opens_the_war_table() -> void:
	var n := {"kind": "world", "go": {}}
	var a := NoteAction.of(n, {"here": "", "war_qing": ""})
	check(bool(a["disabled"]), "no QING of yours: no war table to open")
	check(String(a["tip"]).contains("join a QING"), a["tip"])
	eq(AlertOverlay.hint_of(a), "", "a toast offers no disabled action")
	a = NoteAction.of(n, {"here": "", "war_qing": Q, "war_name": "Ganymede"})
	eq(a["label"], "Open the war table at Ganymede")
	eq(a["go"], {"to": "war", "qing": Q})
	eq(AlertOverlay.hint_of(a), "▸ Open the war table at Ganymede")
	a = NoteAction.of(n, {"here": Q, "war_qing": Q, "war_name": "Ganymede"})
	eq(a["label"], "Open the war table")


func test_war_qing_is_here_else_your_top() -> void:
	eq(NoteAction.war_qing(Q, {}), Q)
	var bars := {R: [BigInt.from_int(5), BigInt.from_int(0)], Q: [BigInt.from_int(9), BigInt.from_int(0)]}
	eq(NoteAction.war_qing("", bars), Q, "the most Hypobar")
	eq(NoteAction.war_qing("", {}), "")


func test_a_gift_opens_where_to_keep_it() -> void:
	var a := NoteAction.of({"kind": "gift", "go": {"to": "holdings", "token": "fornax"}}, {})
	eq(a["label"], "Where to keep it")
	eq(a["go"], {"to": "holdings", "token": "fornax"})
	check(not a["disabled"])


func test_games_keep_their_own_row() -> void:
	for k in ["invite", "accepted", "result", "joined", ""]:
		eq(NoteAction.of({"kind": k, "go": {"to": "qing", "qing": Q}}, {"opps": true}), {}, k)
