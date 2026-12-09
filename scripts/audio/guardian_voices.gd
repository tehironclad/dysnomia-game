class_name GuardianVoices
extends Node3D
## Her Doncamatic grid played on the rim (WP 20.3, LEARNINGS §122): each AWAKE Srung-ma plays its own row (HerInstruments.
## GRID), one step per pad in turn, sounding only when that pad is lit, in its own tube's voice, from where it stands.
## Asleep, hollow or unread: silent. Each track's sound is rendered once, off the main thread, then only played. Music bus
## (the player's music volume). Territory state only: the same for every visitor.

const UNIT := 9.0      ## heard near its guardian, faint across the plaza
const MAX_M := 140.0
const DB_BASE := -21.0  ## + 3 dB a pad level (1..3): four guardians at once stay under full scale

var pkg := {}
var tonic := 55.0
var _players: Array = []  ## AudioStreamPlayer3D per guardian (null: silent, never built)
var _t := 0.0
var _step := -1
var _task := -1
var _ready_streams: Array = []


func setup(guardians: RimGuardians, p_tonic: float) -> void:
	name = "GuardianVoices"
	pkg = guardians.package
	tonic = p_tonic
	_players.resize(RimGuardians.GUARDIANS.size())
	_ready_streams.resize(RimGuardians.GUARDIANS.size())
	if DisplayServer.get_name() == "headless":
		return
	var awake: Array = []
	for k in RimGuardians.GUARDIANS.size():
		if String(RimGuardians.wake(pkg, k)["state"]) != "awake":
			continue
		awake.append(k)
		var p := AudioStreamPlayer3D.new()
		p.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
		p.unit_size = UNIT
		p.max_distance = MAX_M
		p.max_polyphony = 2
		var at: Vector2 = guardians.spots[k]
		p.position = Vector3(at.x, 3.0, at.y)
		add_child(p)
		_players[k] = p
	if awake.is_empty():
		return
	var t := tonic
	_task = WorkerThreadPool.add_task(func():
		for k in awake:
			_ready_streams[k] = HerInstruments.track_stream(k, t))


func _process(delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		for k in _players.size():
			if _players[k] != null:
				(_players[k] as AudioStreamPlayer3D).stream = _ready_streams[k]
	_t += delta
	var s := HerInstruments.step_at(_t)
	if s == _step:
		return
	_step = s
	for k in _players.size():
		var p: AudioStreamPlayer3D = _players[k]
		if p == null or p.stream == null:
			continue
		var r := HerInstruments.at_step(pkg, k, s)
		if bool(r["sound"]):
			p.volume_db = DB_BASE + 3.0 * int(r["level"])
			p.play()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
