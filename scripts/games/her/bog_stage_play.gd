class_name BogStagePlay
extends CanvasLayer
## The combined case played at the Sun station (WP 26.6, LEARNINGS §160): TableSeat's glide over the lever stand and the
## pond (BogStage); the case is BogCasePanel's as before (BogCase on the real Gasp4: W/S pick the lever, A/D throw it,
## Space runs the year, E puts the case back), its card a strip (`compact`), the year slowed to `RUN_TICKS_STAGED` so you
## watch it on the water; the console's screen draws the trace as it runs. Free; nothing is signed or posted.

signal closed(score: int)

const RUN_TICKS_STAGED := 120   ## twelve seconds a year on the water

var stage: BogStage
var console: BogConsole
var panel: BogCasePanel
var hide_layers: Array = []
var seat: TableSeat
var _leaving := false
var _last_prog := -1.0
var _last_alt := {}


func _ready() -> void:
	layer = 24
	seat = TableSeat.new()
	seat.name = "BogSeat"
	stage.add_child(seat)
	panel.compact = true
	panel.run_ticks = RUN_TICKS_STAGED
	add_child(panel)
	panel.closed.connect(_on_closed)
	if Levels.tool_run() and OS.get_cmdline_user_args().has("--her-play"):
		panel.prog = 0.55  # tools' still (PREVIEW): the lake mid-year, not the run's end
	seat.title.text = "THE SUN STATION · COMBINED CASE"
	seat.enter(stage.view(), 60.0, null, hide_layers)
	seat.set_badge("Throw the levers, run the year, watch the lake. Free: nothing is signed or posted.", false)


func _process(_d: float) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	stage.show_levers(panel.alt, panel.sel)
	if not panel.result.is_empty():
		stage.show_run(panel.result, panel.prog)
		if console and (panel.prog != _last_prog or panel.alt != _last_alt):
			_last_prog = panel.prog
			_last_alt = panel.alt.duplicate()
			console.set_trace(panel.result, panel.prog)
	var r: Dictionary = panel.result
	seat.stats.text = ("TNOW %.2f yr" % (panel.prog * BogCase.HORIZON)) + ("" if r.is_empty() or panel.prog < 1.0 else
		"\nassessment %d" % int(r["score"]))


func _on_closed(score: int) -> void:
	if _leaving:
		return
	_leaving = true
	if console:
		console.set_trace(BogCase.run(BogCase.HERS), 1.0)
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(score)
	queue_free()
