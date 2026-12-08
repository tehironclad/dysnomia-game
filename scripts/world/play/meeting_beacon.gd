class_name MeetingBeacon
extends Node3D
## WP 15.2: while a meeting called in this QING's room is on (Meeting.state "now": within ±30 blocks of its block),
## a beacon stands on the plaza in front of the Room, opposite the Steward: "MEETING · tea at the Heart", the block and
## who called it up close. From the room's own lines (Alerts.meetings), so everyone reading this room sees the same one.
## Child of the Core; nothing before or after.

const AT := Vector3(-5.6, 0.0, 12.4)  # the Steward's mirror (ActLoop.STEWARD_AT)
const EVERY_S := 5.0

var qing := ""
var _beacon: ActBeacon
var _key := ""
var _t := EVERY_S


func setup(p_qing: String) -> void:
	qing = p_qing.to_lower()
	position = AT


func _process(delta: float) -> void:
	_t += delta
	if _t < EVERY_S:
		return
	_t = 0.0
	refresh()


func refresh() -> void:
	var head := Chain.head_block
	var on := {}
	for m in Alerts.meetings.values():
		if String(m["qing"]) == qing and Meeting.state(m, head) == "now":
			if on.is_empty() or int(m["block"]) < int(on["block"]):
				on = m
	if on.is_empty():
		if _beacon:
			_beacon.queue_free()
			_beacon = null
			_key = ""
		return
	if _beacon == null:
		_beacon = ActBeacon.new()
		_beacon.name = "MeetingBeacon"
		_beacon.build("meeting", 4.2)
		_beacon.always_label = true
		add_child(_beacon)
	if _key != String(on["key"]):
		_key = String(on["key"])
		_beacon.flare()
	var words := String(on["words"]) if String(on["words"]) != "" else "a meeting"
	_beacon.show_act({"key": "meeting", "title": "Meeting · " + words, "doable": true,
		"detail": "block %s · called by %s" % [TokenFormat.group(str(int(on["block"]))), on["by"]]})
