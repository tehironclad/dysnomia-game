class_name SeekRead
extends RefCounted
## Praxis (WP 20.7, LEARNINGS §127; rules in Seek): reads a room's history for a word, one ChatLog window at a time (eth_getLogs
## on the room's own address and topic, newest first, no batches), from the head back to the room's first block (its
## NewQing block; the Void's from Contracts.VOID_CHAT_FROM_BLOCK). `stepped` carries the state after each window; a failed
## window stops it (partial: "the rest —"). `cancel()` stops it between windows.

signal stepped(state: Dictionary)

var cancelled := false
var state: Dictionary = {}


## Where a feed's history begins: the QING's NewQing block (the registry's), the Void's first block, else -1 (unknown).
static func first_block(feed_mode: String, territory: Dictionary) -> int:
	if feed_mode == "void":
		return Contracts.VOID_CHAT_FROM_BLOCK
	var b := int(territory.get("block", -1))
	return b if b > 0 else -1


func cancel() -> void:
	cancelled = true


## Runs the search; returns the last state. `emitter` = the room's QING (or Fomalhaute), `room` = a QING room (else the Void).
func run(word: String, emitter: String, room: bool, from_block: int, to_block: int) -> Dictionary:
	state = Seek.start(word, from_block, to_block)
	stepped.emit(state)
	if from_block < 0 or to_block < 0:
		state["failed"] = true
		state["done"] = true
		stepped.emit(state)
		return state
	var topic := Contracts.TOPIC_ROOM_CHAT if room else Contracts.TOPIC_VOID_CHAT
	for w in Seek.windows(from_block, to_block, ChatLog.WINDOW):
		if cancelled:
			break
		var r: Dictionary = await Chain.logs.scan(emitter, [topic], int(w[0]), int(w[1]))
		if cancelled:
			break
		var lines := ChatLog.parse_logs(r.get("logs", []), emitter, room) if bool(r.get("ok", false)) else []
		state = Seek.take(state, int(w[0]), lines, bool(r.get("ok", false)))
		stepped.emit(state)
		if bool(state["done"]):
			break
	return state
