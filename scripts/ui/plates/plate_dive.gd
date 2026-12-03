class_name PlateDive
extends Control
## Phase 11 (plates): the warp's picture. A dive into the destination's specimen plate (her QFN-16 package for its
## numbers, Qingdom.of): the whole plate on her night ground, closing in on the die paddle, her slug PACKAGE YU.
## Drawn faithfully (motif off: her 유 and the slug's words), so her labels and the slug's text surface as the
## plate grows past the type floor; nothing is shrunk under it. Territory state only: everyone diving to the same
## QING sees the same plate.

var plate: SpecimenPlate
var _bg: ColorRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = ColorRect.new()
	_bg.color = QfnPackage.BODY[1].darkened(0.45)  # her night ground, deeper than the body
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	plate = SpecimenPlate.new()
	plate.custom_minimum_size = Vector2.ZERO
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)


func apply(k) -> void:
	plate.apply(k, {"motif": false})


## zoom 1: the whole plate in 72 % of the screen's short side; larger closes in on the paddle (≈ 4.2 fills the
## screen with it). angle: a turn about the paddle's centre, in radians.
func set_view(zoom: float, angle: float) -> void:
	var side := minf(size.x, size.y) * 0.72 * maxf(zoom, 0.05)
	plate.size = Vector2(side, side)
	plate.pivot_offset = plate.size * 0.5
	plate.position = size * 0.5 - plate.size * 0.5
	plate.rotation = angle
