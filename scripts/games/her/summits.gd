class_name Summits
extends Node3D
## Her trigrams' summits (2026-12-06, "climb her trigrams"): each territory's four ranges (QingdomLand v3: the NE and SW
## wedges her upper trigram's, the SE and NW her lower's) each have a top, the highest ground of its wedge. A cairn
## stands on it with its trigram's name and a thin beam; standing on it puts that trigram's summit in your Specimen Book
## (SpecimenBook page "summits": her eight trigrams). Where the tops are comes from the land (the same for everyone).

const WEDGES := [[1, -1, "upper", "NE"], [1, 1, "lower", "SE"], [-1, 1, "upper", "SW"], [-1, -1, "lower", "NW"]]
const REACH_M := 9.0      ## how near the top counts as standing on it
const BELOW_M := 4.0      ## and no more than this under its height

var tops: Array = []      ## [{wedge, trigram, at: Vector2 (Core-relative), h (Core-relative)}]


## Pure: the top of each wedge's range: the highest ground on a 4 m lattice 190–320 m out along the diagonal and ±90 m
## across it. `h(x, z)` Core-relative; `t` = QingdomLand.trigrams(yi) ({} → none).
static func find(h: Callable, t: Dictionary) -> Array:
	var out: Array = []
	if t.is_empty():
		return out
	var s := sqrt(0.5)
	for w in WEDGES:
		var ax: float = w[0] * s
		var az: float = w[1] * s
		var best := -INF
		var at := Vector2.ZERO
		for u in range(190, 324, 4):
			for v in range(-90, 94, 4):
				var x := ax * u - az * v
				var z := az * u + ax * v
				var y := float(h.call(x, z))
				if y > best:
					best = y
					at = Vector2(x, z)
		out.append({"wedge": w[3], "trigram": String(t[w[2]]), "at": at, "h": best})
	return out


## Pure: which summit a Core-relative point (and height) stands on, or "".
static func standing_on(tops_: Array, rel: Vector2, y: float) -> String:
	for s in tops_:
		if rel.distance_to(s.at) < REACH_M and y > float(s.h) - BELOW_M:
			return String(s.trigram)
	return ""


func build(core: Node3D, h: Callable, t: Dictionary) -> void:
	name = "Summits"
	tops = find(h, t)
	var stone := NothingStations.stone(Color(0.2, 0.19, 0.22))
	for s in tops:
		var root := Node3D.new()
		root.name = "Cairn_" + String(s.wedge)
		add_child(root)
		root.global_position = core.global_position + Vector3(s.at.x, float(s.h) - 0.1, s.at.y)
		for k in 5:  # a cairn of stacked stones
			NothingStations._box(root, Vector3(1.4 - k * 0.22, 0.42, 1.2 - k * 0.18), Vector3(0, 0.21 + k * 0.4, 0), stone,
				Vector3(0, k * 0.5, 0))
		var tri := String(s.trigram)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lab.text = "%s SUMMIT\n%s" % [tri.get_slice(":", 1).to_upper(), tri]
		lab.font = DeepFieldTheme.display_font()
		lab.font_size = 44
		lab.pixel_size = 0.01
		lab.outline_size = 8
		lab.position.y = 3.0
		lab.modulate = Color("#ffe6a8")
		lab.visibility_range_end = 120.0
		root.add_child(lab)
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.22
		cm.height = 40.0
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam.material_override = StorefrontKit.cone_material(Color("#ffe6a8"), 0.2)
		beam.position.y = 22.0
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(beam)
