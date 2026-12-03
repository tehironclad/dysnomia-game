class_name QfnPackageView
extends SpecimenPlate
## WP 10.5: a reactor package (QfnReactor.build's result) drawn small. Since Phase 11 it is her specimen plate
## (SpecimenPlate, a port of lib/qfn.js svg()): the body, the sixteen pads in her pin order lit by each pad's own
## level, the wires, the pin-1 dot and the die paddle in its laminate. Before a read, or after a failed one: the
## empty plate or dim outlines and a dashed paddle ("—"). Nothing is drawn from a number that was not read.
## Kept as a name for callers of Phase 10.5; new code uses SpecimenPlate.


func _init() -> void:
	super._init()
	custom_minimum_size = Vector2(110, 110)


## Where pad `i` (0–3) of `side` sits in a box of side `s` (her layout, PlateDraw.pad_geometry), as a Rect2.
static func pad_rect(side: String, i: int, s: float) -> Rect2:
	var r: Rect2 = PlateDraw.pad_geometry(side, i).rect
	var k := s / PlateDraw.S
	return Rect2(r.position * k, r.size * k)
