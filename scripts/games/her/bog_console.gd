class_name BogConsole
extends Node3D
## Her GASP IV console at the Bog's Sun station (WP 17.9): a lectern whose screen shows her own case's GPLOT trace (her
## Cedar Bog Lake run by the real Gasp4 with her STOCK and SPRAY: BogCase.HERS), drawn once on the CPU. Use opens
## BogCasePanel. Scenery from her model, never chain data.

const SCREEN_PX := Vector2i(256, 128)

var screen: MeshInstance3D
var _screen_mat: StandardMaterial3D


## Stands the console at `at` (world), facing `face` (world, on the ground).
func build(at: Vector3, face: Vector3) -> void:
	name = "BogConsole"
	position = at
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 1.05, 0.5)
	body.mesh = bm
	body.position.y = 0.525
	var body_m := StandardMaterial3D.new()
	body_m.albedo_color = Color("#5a4a78")
	body_m.metallic = 0.2
	body_m.roughness = 0.55
	body.material_override = body_m
	add_child(body)
	var bezel := MeshInstance3D.new()
	var zm := BoxMesh.new()
	zm.size = Vector3(1.1, 0.62, 0.06)
	bezel.mesh = zm
	bezel.position = Vector3(0, 1.22, 0.02)
	bezel.rotation.x = -0.55
	bezel.material_override = body_m
	add_child(bezel)
	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.1, 0.012, 0.012)
	trim.mesh = tm
	trim.position = Vector3(0, 1.22 + 0.31 * cos(0.55), 0.02 - 0.31 * sin(0.55) + 0.035)
	var trim_m := StandardMaterial3D.new()
	trim_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trim_m.albedo_color = Color("#67e8f9")
	trim.material_override = trim_m
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trim)
	screen = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 0.5)
	screen.mesh = qm
	screen.position = Vector3(0, 1.22, 0.02) + Vector3(0, 0.035 * sin(0.55), 0.035 * cos(0.55))
	screen.rotation.x = -0.55
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = ImageTexture.create_from_image(trace_image(BogCase.run(BogCase.HERS)))
	_screen_mat = sm
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.material_override = sm
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	var glow := OmniLight3D.new()  # the screen's own light on the lectern and the ground before it
	glow.light_color = Color("#7cf0c8")
	glow.light_energy = 0.9
	glow.omni_range = 2.8
	glow.shadow_enabled = false
	glow.position = screen.position + Vector3(0, 0.1, 0.5)
	add_child(glow)
	var lab := Label3D.new()
	lab.text = "GASP IV · COMBINED CASE"
	lab.font_size = 34
	lab.pixel_size = 0.004
	lab.outline_size = 8
	lab.modulate = Color("#fff6c8")
	lab.position = Vector3(0, 1.72, 0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 40.0
	add_child(lab)
	var to := Vector3(face.x, at.y, face.z)
	if to.distance_to(at) > 0.1:
		look_at(to, Vector3.UP, true)


## WP 26.6: the screen draws a run up to `frac` of its year (the staged case, as it plays).
func set_trace(run: Dictionary, frac: float) -> void:
	if _screen_mat:
		_screen_mat.albedo_texture = ImageTexture.create_from_image(trace_image(run, frac))


## Her GPLOT on a dark phosphor screen: the three levels (fixed scales), STOCK ticks, SPRAY marks; up to `frac` of the year.
static func trace_image(run: Dictionary, frac: float = 1.0) -> Image:
	var img := Image.create(SCREEN_PX.x, SCREEN_PX.y, false, Image.FORMAT_RGB8)
	img.fill(Color("#04140c"))
	var w := SCREEN_PX.x
	var h := SCREEN_PX.y
	for g in 5:
		var gx := 8 + int((w - 16) * g / 4.0)
		for y in range(8, h - 14):
			if y % 3 == 0:
				img.set_pixel(gx, y, Color("#0d2a1c"))
	for x in range(8, w - 8):
		img.set_pixel(x, h - 14, Color("#2e5a44"))
	var cols := BogCasePanel.COLS
	for j in 3:
		var prev := Vector2i(-1, -1)
		for s in run["samples"]:
			if float(s["t"]) > frac * BogCase.HORIZON + 1e-9:
				break
			var p := Vector2i(8 + int((w - 16) * float(s["t"]) / BogCase.HORIZON),
				h - 14 - int((h - 24) * clampf(float(s["y"][j]) / BogCasePanel.SCALE[j], 0.0, 1.0)))
			if prev.x >= 0:
				_line(img, prev, p, cols[j])
			prev = p
	for e in run["events"]:
		if float(e["t"]) > frac * BogCase.HORIZON + 1e-9:
			continue
		var ex := 8 + int((w - 16) * float(e["t"]) / BogCase.HORIZON)
		var c := Color("#67e8f9") if String(e["name"]) == "STOCK" else Color("#ff5a5a")
		for y in range(h - 13, h - (8 if String(e["name"]) == "STOCK" else 4)):
			img.set_pixel(clampi(ex, 0, w - 1), clampi(y, 0, h - 1), c)
	return img


static func _line(img: Image, a: Vector2i, b: Vector2i, c: Color) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var u := float(i) / maxf(n, 1)
		var x := int(round(lerpf(a.x, b.x, u)))
		var y := int(round(lerpf(a.y, b.y, u)))
		for d in 2:
			if x >= 0 and x < img.get_width() and y + d >= 0 and y + d < img.get_height():
				img.set_pixel(x, y + d, c)
