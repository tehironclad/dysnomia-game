class_name HexagramInlay
extends Node3D
## Her 64 (WP 20.12, LEARNINGS §132). Her Vol. I: "each of the 64 micro-balls maps 1-to-1 to a canonical YI Hexagram".
## On the Room's floor, under the Heart where her six lines grow (HexagramLines), an 8 × 8 inlay of micro-balls in the
## territory's laminate; this land's own hexagram (QING.Entropy() mod 64, QfnPackage "hexagram") is the one ball lit.
##
## Hers: the 64 balls, one a hexagram, and the trigrams' order (her FET table, the Fu Xi order: Qian, Dui, Li, Zhen, Xun,
## Kan, Gen, Kun). Ours: the grid's layout (a row per upper trigram, north to south; a column per lower trigram, west to
## east; so #0, Qian over Qian, is the north-west ball and #63, Kun over Kun, the south-east), the place and the look.
## Unread entropy: no ball lit, "—". Territory state only, the same for every viewer.

const N := 8
const PITCH := 0.34   ## m between ball centres
const BALL_R := 0.085


## Pure: hexagram yi's cell, Vector2i(column = lower trigram, row = upper trigram); (-1, -1) when unread or out of range.
static func cell_of(yi) -> Vector2i:
	if yi == null:
		return Vector2i(-1, -1)
	var n := int(yi)
	if n < 0 or n > 63:
		return Vector2i(-1, -1)
	return Vector2i(n & 7, n >> 3)


## Pure: a cell's place on the inlay (x east, y = z south), centred on the Room.
static func at(c: Vector2i) -> Vector2:
	var h := (N - 1) * 0.5
	return Vector2((c.x - h) * PITCH, (c.y - h) * PITCH)


## Pure: the inlay's words for the Inspector and its label; "—" unread.
static func words(yi) -> String:
	var c := cell_of(yi)
	if c.x < 0:
		return "Her 64: this land's hexagram is unread (—), so no ball is lit."
	var tg := QingdomLand.trigrams(int(yi))
	return "Her 64: #%d, %s over %s, lit (row %d of the upper trigrams, column %d of the lower)." % [int(yi),
		HexagramLines.trigram_word(String(tg["upper"])), HexagramLines.trigram_word(String(tg["lower"])), c.y + 1, c.x + 1]


## Builds the inlay for one territory: `pkg` = QfnPackage.of(territory) ({} unread), `tint` its light.
func build(pkg: Dictionary, tint: Color) -> void:
	var yi = pkg.get("hexagram") if not pkg.is_empty() else null
	var lam := PlayerSpecimen.metal_color(String(pkg.get("material", "gold"))) if not pkg.is_empty() else Color(0.55, 0.55, 0.58)
	var plate := MeshInstance3D.new()
	plate.name = "Plate"
	var bx := BoxMesh.new()
	bx.size = Vector3(N * PITCH + 0.3, 0.03, N * PITCH + 0.3)
	plate.mesh = bx
	plate.material_override = CoreDressing.dark_metal()
	plate.position.y = 0.015
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	var lit := cell_of(yi)
	var s := SphereMesh.new()
	s.radius = BALL_R
	s.height = BALL_R * 2.0
	s.radial_segments = 10
	s.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = N * N - (1 if lit.x >= 0 else 0)
	var k := 0
	for row in N:
		for col in N:
			if Vector2i(col, row) == lit:
				continue
			var p := at(Vector2i(col, row))
			mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(1.0, 0.5, 1.0)), Vector3(p.x, 0.03, p.y)))
			k += 1
	var m := StandardMaterial3D.new()
	m.albedo_color = lam
	m.metallic = 0.6
	m.roughness = 0.3
	var balls := MultiMeshInstance3D.new()
	balls.name = "Balls"
	balls.multimesh = mm
	balls.material_override = m
	balls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(balls)
	if lit.x >= 0:
		var one := MeshInstance3D.new()
		one.name = "Lit"
		one.mesh = s
		one.material_override = CoreDressing.glow(tint.lerp(Color.WHITE, 0.45), 3.0)
		var p := at(lit)
		one.position = Vector3(p.x, 0.04, p.y)
		one.scale = Vector3(1.15, 0.7, 1.15)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
	var l := Label3D.new()
	l.name = "Label"
	l.text = ("HER 64 · #%d" % int(yi)) if lit.x >= 0 else "HER 64 · —"
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 28
	l.pixel_size = 0.006
	l.modulate = lam.lightened(0.3)
	l.outline_size = 6
	l.outline_modulate = Color(0.01, 0.015, 0.03, 0.85)
	l.rotation_degrees.x = -90.0  # lies on the floor, read from the door (south)
	l.position = Vector3(0.0, 0.04, N * PITCH * 0.5 + 0.32)
	NearLabel.near(l, 14.0)
	add_child(l)
	Inspector.register(self, "Her 64", words(yi) + " Hers: the 64 micro-balls, one a YI hexagram (her Vol. I), and the trigrams' order. Ours: the layout (a row per upper trigram, a column per lower), the place under the Heart and the look.")
