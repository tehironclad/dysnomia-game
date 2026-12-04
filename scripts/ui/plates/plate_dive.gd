class_name PlateDive
extends Control
## Phase 11 (plates): the warp's picture. It opens on the destination's whole land from above (LandChart: her organism,
## the four quarters, her pair: the same map as its ground), falls to its QFN-16 body at the Core, and there becomes
## the destination's specimen plate (her QFN-16 package for its numbers, Qingdom.of), closing in on the die paddle,
## her slug PACKAGE YU.
## Drawn faithfully (motif off: her 유 and the slug's words), so her labels and the slug's text surface as the
## plate grows past the type floor; nothing is shrunk under it. Territory state only: everyone diving to the same
## QING sees the same plate.

var plate: SpecimenPlate
var land: LandChart  ## 2026-12-04: the dive opens on the destination's whole land, then falls into its package
var _bg: ColorRect

## The share of the dive spent over the land, down to its QFN-16 body; then the plate takes over, its body where the
## land's was, and closes on Pin 0. LAND_END..LAND_END + FADE crossfades the two.
const LAND_END := 0.48
const FADE := 0.12
## The land's zoom at which its body square (152 m of 724) is the plate's body (132 of 200 units) at plate zoom 1.
const BODY_ZOOM := (132.0 / 200.0) / (152.0 / 724.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = ColorRect.new()
	_bg.color = QfnPackage.BODY[1].darkened(0.45)  # her night ground, deeper than the body
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	land = LandChart.new()
	land.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(land)
	plate = SpecimenPlate.new()
	plate.custom_minimum_size = Vector2.ZERO
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)


func apply(k) -> void:
	plate.apply(k, {"motif": false})
	land.apply(k)


## The whole dive at p (0..1, eased): over the land to its body, then into the plate to Pin 0, turning by `angle`.
func set_dive(p: float, angle: float) -> void:
	var into := clampf((p - LAND_END) / (1.0 - LAND_END), 0.0, 1.0)
	var pz := lerpf(1.0, 4.2, into * into * (3.0 - 2.0 * into))
	var lz := lerpf(1.0, BODY_ZOOM, smoothstep(0.0, LAND_END, p)) if p < LAND_END else BODY_ZOOM * pz
	land.set_view(lz, angle)
	set_view(pz, angle)
	var x := smoothstep(LAND_END, LAND_END + FADE, p)
	plate.modulate.a = x
	land.modulate.a = 1.0 - x
	land.visible = x < 1.0
	plate.visible = x > 0.0


## zoom 1: the whole plate in 72 % of the screen's short side; larger closes in on the paddle (≈ 4.2 fills the
## screen with it). angle: a turn about the paddle's centre, in radians.
func set_view(zoom: float, angle: float) -> void:
	var side := minf(size.x, size.y) * 0.72 * maxf(zoom, 0.05)
	plate.size = Vector2(side, side)
	plate.pivot_offset = plate.size * 0.5
	plate.position = size * 0.5 - plate.size * 0.5
	plate.rotation = angle
