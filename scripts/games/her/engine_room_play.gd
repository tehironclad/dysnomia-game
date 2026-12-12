class_name EngineRoomPlay
extends CanvasLayer
## Running the engine inside its house (WP 26.3, LEARNINGS §155). The camera settles inside the door (TableSeat's glide)
## and the run is EnginePanel's, as before (EngineSim at 10 Hz, practice or a paid run with its ledger and its room
## line), its card shrunk to a strip (`compact`); the house's machinery draws the run (EngineHouse.show_sim): the dials of
## her three interlocks, the sight glass, the firebox, the throttle lever, the inflow wheel, the bypass handle, the work
## board, the trip lamp, the flywheel outside. W/S throttle, A/D inflow, Space bypass; Esc leaves.

signal closed(score: int)

var house: EngineHouse
var panel: EnginePanel
var hide_layers: Array = []
var seat: TableSeat
var _leaving := false


func _ready() -> void:
	layer = 24
	seat = TableSeat.new()
	seat.name = "EngineSeat"
	house.add_child(seat)
	panel.compact = true
	add_child(panel)
	panel.closed.connect(_on_closed)
	seat.title.text = "ENGINE HOUSE · " + String(EngineSim.ENGINES[panel.engine_i].name).to_upper()
	seat.enter(house.room_view(), 62.0, null, hide_layers)
	seat.set_badge("PAID RUN · its ledger is posted with your score as one room line" if panel.paid else
		"PRACTICE · on this computer only: nothing is posted. A paid run is bought at the furnace's desk by the door.", panel.paid)


func _process(_d: float) -> void:
	if panel and is_instance_valid(panel) and panel.sim:
		house.show_sim(panel.sim)
		seat.stats.text = "%d s left\nledger %d / %d" % [(EngineSim.TICKS - panel.sim.t) / 10, panel.sim.ledger_left(), EngineSim.MAX_EVENTS] \
			if panel.paid else "%d s left" % ((EngineSim.TICKS - panel.sim.t) / 10)


func _on_closed(score: int) -> void:
	if _leaving:
		return
	_leaving = true
	house.show_sim(null)
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(score)
	queue_free()
