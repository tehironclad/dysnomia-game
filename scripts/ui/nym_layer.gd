class_name NymLayer
extends CanvasLayer
## The Nym panel's layer (WP 26.8): built when it enters the tree, with `closed(score)` so a place's spots can hold the
## player while it is open (HerGameSpots) and let go when it closes. NymPanel.open_for makes one.

signal closed(score: int)

var panel: NymPanel


func _ready() -> void:
	layer = 96
	name = "NymLayer"
	panel = NymPanel.new()
	add_child(panel)
	panel.begin()
