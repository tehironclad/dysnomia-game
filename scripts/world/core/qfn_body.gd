class_name QfnBody
extends Node3D
## The territory drawn as the author's QFN-16 package (WP 10.3, LEARNINGS §37): her body proof laid on the
## ground round the Core, from `QfnPackage.of(territory)` only (the same for every viewer).
##
##   body      a rounded square in her night-ground colours, its moulded rim in Dysnomia cyan (her ruby
##             for a foil organism); the ring road runs inside it
##   pads      sixteen square pads straddling the edge in the four bank colours (north 1–4 west→east,
##             east 5–8 north→south, south 9–12 east→west, west 13–16 south→north, as lib/qfn.js draws
##             them), lit by their pin level; a bank with no number shows empty outlines, a GWAT-false
##             north bank hollow ones, a foil organism's own bank a ruby frame
##   die       the Core plaza is the exposed die paddle (Pin 0): a frame in the package's laminate
##             (gold, copper-rose or platinum, her foil sweeps), diagonal tie-bars to the body corners,
##             the pin-1 dot (her HASP yellow) in the north-west corner
##   gates     one per bank where the ring road meets its quarter: bank, owner, verb, Akiko slope,
##             rotor/stator, and four lamps showing the bank's pin levels
##
## Proportions follow her 200-unit drawing at U metres a unit, except the paddle: the Core plaza is
## 22 m and stays where it is (nothing of the Core moves), so the paddle frame is fitted round it.
## North is −Z, as the borders (Neighbours.outward("n")). Cheap: two meshes (five surfaces), one
## MultiMesh for every pad, five labels; nothing casts a shadow; no collider (walk and drive over it).

const U := 1.15                    ## metres per unit of her drawing: the edge sits beyond the vehicle pad's terrace
const HALF := 66.0 * U             ## body half-size (her B1 − 100)
const RX := 9.0 * U                ## body corner radius
const PS := 12.0 * U               ## pad size
const OUT := 4.4 * U               ## how far a pad stands outside the edge
const PAD_C := HALF - (PS * 0.5 - OUT)  ## a pad's centre sits PS/2 − OUT inside the edge
const PADDLE := 23.4               ## the die paddle frame's half-size: just outside the Core plaza's kerb (22.3 m)
const PADDLE_W := 1.3
const RIM_W := 2.6                 ## the moulded rim band, inside the edge
const EDGE_W := 0.7                ## the cyan line on the edge
const TIE_W := 2.0 * U
const GATE_HALF := 6.0             ## a gate's half-width across its axis
const GATE_H := 7.6
const GATE_OUT := 6.0              ## gates stand this far outside the ring road
const STEP := 2.0                  ## ground strips follow the terrain every STEP metres
const PIN_DIM := Color("#73668f")  ## an unread pad's outline (lib/qfn.js pinDim)
const TIE := Color("#c28f29")      ## her tie-bar gold

var package: Dictionary = {}
var _h: Callable
var _quarters: Array = []


## `territory`: the registry record ({entropy, waat, address, creator, …}); `height_fn(x, z)`: ground height
## relative to this node (the Core), in its local x/z.
func build(territory: Dictionary, height_fn: Callable) -> void:
	_h = height_fn
	package = QfnPackage.of(territory)
	_build_body()
	_build_hubs()
	_build_pads()
	_build_gates()
	_build_name()
	_register()


## Pad centres for a bank, in pin order (lib/qfn.js svg(): t = 100 + 25.3·(i − 1.5)).
static func pad_centres(side: String) -> Array:
	var c := PAD_C
	var out := []
	for i in 4:
		var t := 25.3 * U * (i - 1.5)
		match side:
			"north": out.append(Vector2(t, -c))
			"east": out.append(Vector2(c, t))
			"south": out.append(Vector2(-t, c))
			_: out.append(Vector2(-c, -t))
	return out


## A bank's outward direction (north −Z, as Neighbours.outward).
static func outward(side: String) -> Vector2:
	return {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}[side]


static func gate_at(side: String) -> Vector2:
	return outward(side) * (TerritoryRoads.RING_R + GATE_OUT)


## The rounded square of half-size `h` and corner radius `r`, clockwise seen from above (x east, z south),
## from the north edge's west end. Loops built with the same counts correspond point for point.
static func rounded_square(h: float, r: float, n_edge: int, n_arc: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := h - r
	var corners := [Vector2(c, -c), Vector2(c, c), Vector2(-c, c), Vector2(-c, -c)]
	var edges := [[Vector2(-c, -h), Vector2(c, -h)], [Vector2(h, -c), Vector2(h, c)],
		[Vector2(c, h), Vector2(-c, h)], [Vector2(-h, c), Vector2(-h, -c)]]
	for k in 4:
		for i in n_edge:
			pts.append((edges[k][0] as Vector2).lerp(edges[k][1], float(i) / n_edge))
		var a0 := -90.0 + 90.0 * k
		for i in n_arc:
			var a := deg_to_rad(a0 + 90.0 * i / n_arc)
			pts.append(corners[k] + Vector2(cos(a), sin(a)) * r)
	return pts


func _y(p: Vector2, lift: float) -> float:
	return float(_h.call(p.x, p.y)) + lift


## A closed band between two corresponding loops.
func _band(st: SurfaceTool, inner: PackedVector2Array, outer: PackedVector2Array, lift: float, color: Callable) -> void:
	var n := inner.size()
	for i in n:
		var j := (i + 1) % n
		var a := Vector3(inner[i].x, _y(inner[i], lift), inner[i].y)
		var b := Vector3(outer[i].x, _y(outer[i], lift), outer[i].y)
		var c := Vector3(inner[j].x, _y(inner[j], lift), inner[j].y)
		var d := Vector3(outer[j].x, _y(outer[j], lift), outer[j].y)
		for v in [a, b, c, c, b, d]:
			st.set_color(color.call(Vector2(v.x, v.z)))
			st.set_normal(Vector3.UP)
			st.add_vertex(v)


## An open strip of width `w` from `a` to `b`, following the ground.
func _strip(st: SurfaceTool, a: Vector2, b: Vector2, w: float, lift: float, col: Color) -> void:
	var n := maxi(1, int(ceil(a.distance_to(b) / STEP)))
	var side := (b - a).normalized().orthogonal() * (w * 0.5)
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var q := [p0 - side, p0 + side, p1 - side, p1 + side]
		var v := []
		for p in q:
			v.append(Vector3(p.x, _y(p, lift), p.y))
		for k in [0, 1, 2, 2, 1, 3]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v[k])


func _disc(st: SurfaceTool, at: Vector2, r: float, lift: float, col: Color) -> void:
	var y := _y(at, lift)
	for i in 20:
		var a0 := TAU * i / 20.0
		var a1 := TAU * (i + 1) / 20.0
		for p in [at, at + Vector2(cos(a0), sin(a0)) * r, at + Vector2(cos(a1), sin(a1)) * r]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, y, p.y))


## The body (rim band), its edge line, the tie-bars, the pin-1 dot and the laminate paddle frame.
func _build_body() -> void:
	var foil: bool = package.pkg.get("foil", false)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := ArrayMesh.new()
	var ne := int(ceil(2.0 * (HALF - RX) / STEP))
	# 1. the moulded body: her night ground, light at the north edge to dark at the south (her gradient)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := func(p: Vector2) -> Color:
		var t := clampf((0.35 * p.x + p.y + HALF) / (2.0 * HALF), 0.0, 1.0)
		return (QfnPackage.BODY[0] as Color).lerp(QfnPackage.BODY[1], t)
	_band(st, rounded_square(HALF - RIM_W, RX - RIM_W, ne, 10), rounded_square(HALF, RX, ne, 10), 0.12, shade)
	var body_mat := StandardMaterial3D.new()
	body_mat.vertex_color_use_as_albedo = true
	body_mat.roughness = 0.55
	body_mat.metallic = 0.2
	body_mat.emission_enabled = true
	body_mat.emission = (QfnPackage.BODY[0] as Color) * 0.6
	st.commit(mesh)
	mesh.surface_set_material(0, body_mat)
	# 2. the glowing lines: the rim's edge, the tie-bars, the pin-1 dot
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_col: Color = QfnPackage.RUBY if foil else QfnPackage.EDGE
	_band(st, rounded_square(HALF - EDGE_W, RX - EDGE_W, ne, 10), rounded_square(HALF, RX, ne, 10), 0.17,
		func(_p): return edge_col)
	var p := PADDLE
	var ties := [[Vector2(-54, -54) * U, Vector2(-p, -p)], [Vector2(59, -59) * U, Vector2(p, -p)],
			[Vector2(59, 59) * U, Vector2(p, p)], [Vector2(-59, 59) * U, Vector2(-p, p)]]  # NW stops short of the pin-1 dot, as hers does
	for t in ties:
		_strip(st, t[0], t[1], 0.14, 0.13, TIE.lightened(0.25))  # a fine lit line down each bar's middle
	_disc(st, Vector2(-58.5, -58.5) * U, 2.4 * U, 0.16, QfnPackage.PIN1)
	st.commit(mesh)
	mesh.surface_set_material(1, _glow_mat())
	# 2b. the tie-bars themselves: gilded metal that takes the light (2026-12-06: flat unlit gold read as paint)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in ties:
		_strip(st, t[0], t[1], TIE_W, 0.1, TIE)
	st.commit(mesh)
	var tie_mat := StandardMaterial3D.new()
	tie_mat.vertex_color_use_as_albedo = true
	tie_mat.metallic = 0.9
	tie_mat.roughness = 0.32
	tie_mat.emission_enabled = true
	tie_mat.emission = TIE * 0.06
	mesh.surface_set_material(2, tie_mat)
	# 3. the die paddle frame in the package's laminate, her foil sweep along the diagonal
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sweep: Array = QfnPackage.FOIL[package.material]
	var foil_at := func(q: Vector2) -> Color:
		var t := clampf((q.x + q.y + 2.0 * p) / (4.0 * p), 0.0, 1.0) * (sweep.size() - 1)
		var k := mini(int(t), sweep.size() - 2)
		return (sweep[k] as Color).lerp(sweep[k + 1], t - k)
	var pn := int(ceil(2.0 * p / STEP))
	_band(st, rounded_square(p - PADDLE_W * 0.5, 2.0, pn, 4), rounded_square(p + PADDLE_W * 0.5, 2.0 + PADDLE_W, pn, 4), 0.14, foil_at)
	var lam := StandardMaterial3D.new()
	lam.vertex_color_use_as_albedo = true
	# Polished foil: mostly reflection (the lamps and the lit shops in it), a little of its own glow (2026-12-06: half
	# diffuse, the plaza lamps above it lit it into a glowing salmon strip).
	lam.metallic = 0.55
	lam.roughness = 0.6  # satin: the Eris-shine at a grazing angle glinted off it as a glowing strip
	lam.emission_enabled = true
	lam.emission = (sweep[0] as Color) * 0.1
	lam.albedo_color = Color(0.34, 0.34, 0.34)
	st.commit(mesh)
	mesh.surface_set_material(3, lam)
	mi.mesh = mesh
	add_child(mi)


## Her raised hubs + spot-UV (folio 163): sixteen glossy domes on the moulded rim, three a side between the pads (her
## pad gaps at 0 and ±25.3 units) and one at each corner, in the body's colour under a clear coat, each ringed in
## the rim's line colour. (Where on the rim is ours.) Pure: their centres (x, z).
static func hub_spots() -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := HALF - RIM_W * 0.5
	for t in [-25.3 * U, 0.0, 25.3 * U]:
		out.append_array([Vector2(t, -c), Vector2(c, t), Vector2(-t, c), Vector2(-c, -t)])
	var k := (HALF - RX) + (RX - RIM_W * 0.5) * 0.7071
	out.append_array([Vector2(-k, -k), Vector2(k, -k), Vector2(k, k), Vector2(-k, k)])
	return out


func _build_hubs() -> void:
	var foil: bool = package.pkg.get("foil", false)
	var spots := hub_spots()
	var dome := SphereMesh.new()
	dome.radius = 1.8
	dome.height = 3.6
	dome.radial_segments = 20
	dome.rings = 8
	var gloss := StandardMaterial3D.new()
	gloss.albedo_color = QfnPackage.BODY[0]
	gloss.roughness = 0.08
	gloss.metallic = 0.1
	gloss.clearcoat_enabled = true  # her spot-UV: a clear gloss over the moulding
	gloss.clearcoat = 1.0
	gloss.clearcoat_roughness = 0.05
	gloss.emission_enabled = true
	gloss.emission = (QfnPackage.BODY[0] as Color).lightened(0.25) * 0.9
	var ring := TorusMesh.new()
	ring.inner_radius = 1.75
	ring.outer_radius = 2.05
	ring.rings = 24
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = QfnPackage.RUBY if foil else QfnPackage.EDGE
	for pair in [[dome, gloss, Vector3(1.0, 0.32, 1.0), 0.14], [ring, line, Vector3(1.0, 0.4, 1.0), 0.16]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, Transform3D(Basis().scaled(pair[2]), Vector3(spots[i].x, pair[3], spots[i].y)))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Hubs" if pair[0] == dome else "HubRings"
		mmi.multimesh = mm
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


static func _glow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	return m


## A pad's fill on her night ground (lib/qfn.js THEMES.neon): the bank colour over the dark body at
## 0.22 + 0.26 × level (her fill-opacity), so level 0 is dim and level 3 the bank colour itself.
static func lit(side: String, level: int) -> Color:
	return (QfnPackage.BODY[0] as Color).lerp(QfnPackage.BANK_NEON[side], 0.22 + 0.26 * clampi(level, 0, 3))


## One MultiMesh: filled pads (lit), outlines (unread / GWAT-false), ruby frames (a foil organism's bank).
## Returns the instances as [centre Vector2, size Vector2, colour] for the tests/tools.
func pad_instances() -> Array:
	var out := []
	var foil_side: String = package.pkg.get("side", "") if package.pkg.get("foil", false) else ""
	for b in package.banks:
		var side: String = b.side
		var centres := pad_centres(side)
		var hollow: bool = side == "north" and not package.gwat
		for i in 4:
			var c: Vector2 = centres[i]
			if b.levels == null:
				out.append_array(_outline(c, PS, 0.45, PIN_DIM))
			elif hollow:
				out.append_array(_outline(c, PS, 0.55, (QfnPackage.BANK_NEON[side] as Color).darkened(0.25)))
			else:
				out.append([c, Vector2(PS, PS), lit(side, int(b.levels[i]))])
				# her stroke: the bank colour round every read pad (ruby on a foil organism's own bank)
				out.append_array(_outline(c, PS + 0.5, 0.5, QfnPackage.RUBY if side == foil_side else QfnPackage.BANK_NEON[side]))
	return out


static func _outline(c: Vector2, s: float, w: float, col: Color) -> Array:
	var h := s * 0.5 - w * 0.5
	return [[c + Vector2(0, -h), Vector2(s, w), col], [c + Vector2(0, h), Vector2(s, w), col],
		[c + Vector2(-h, 0), Vector2(w, s), col], [c + Vector2(h, 0), Vector2(w, s), col]]


func _build_pads() -> void:
	var items := pad_instances()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _glow_mat()
	mm.mesh = box
	mm.instance_count = items.size()
	for i in items.size():
		var c: Vector2 = items[i][0]
		var s: Vector2 = items[i][1]
		var lo := INF
		var hi := -INF
		for o in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
			var y := float(_h.call(c.x + o.x * s.x, c.y + o.y * s.y))
			lo = minf(lo, y)
			hi = maxf(hi, y)
		var top := hi + (0.27 if minf(s.x, s.y) < 1.0 else 0.22)  # rims a little above the fill they ring
		var bottom := lo - 0.35
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s.x, top - bottom, s.y)),
			Vector3(c.x, (top + bottom) * 0.5, c.y)))
		mm.set_instance_color(i, items[i][2])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pads"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _box(st: SurfaceTool, c: Vector3, size: Vector3, basis: Basis, col: Color) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3.UP, [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
		[Vector3.DOWN, [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]],
		[Vector3.FORWARD, [Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
		[Vector3.BACK, [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
		[Vector3.LEFT, [Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)]],
		[Vector3.RIGHT, [Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)]],
	]
	for f in faces:
		var n: Vector3 = basis * (f[0] as Vector3)
		var q: Array = f[1]
		var v := []
		for k in q:
			v.append(c + basis * ((k as Vector3) * h))
		# Godot's front faces wind clockwise as seen: (v1 − v0) × (v2 − v0) points away from the viewer.
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector3 = v[tri[0]]
			var b2: Vector3 = v[tri[1]]
			var c2: Vector3 = v[tri[2]]
			if (b2 - a).cross(c2 - a).dot(n) > 0.0:
				var t := b2
				b2 = c2
				c2 = t
			for w in [a, b2, c2]:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(w)


## Four gates where the ring road meets the quarters, and their labels.
func _build_gates() -> void:
	var frame := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in package.banks:
		var side: String = b.side
		var o := outward(side)
		var across := Vector2(-o.y, o.x)
		var g := gate_at(side)
		var xv := Vector3(across.x, 0, across.y)
		var basis := Basis(xv, Vector3.UP, xv.cross(Vector3.UP))
		var col: Color = QfnPackage.BANK_NEON[side]
		var base := INF
		for s: float in [-1.0, 1.0]:
			base = minf(base, float(_h.call(g.x + across.x * GATE_HALF * s, g.y + across.y * GATE_HALF * s)))
		var top := maxf(float(_h.call(g.x, g.y)), base) + GATE_H
		for s: float in [-1.0, 1.0]:
			var at := g + across * GATE_HALF * s
			var y0 := float(_h.call(at.x, at.y)) - 0.4
			_box(frame, Vector3(at.x, (y0 + top) * 0.5, at.y), Vector3(0.9, top - y0, 0.9), basis, (QfnPackage.BODY[0] as Color).lightened(0.12))
		_box(frame, Vector3(g.x, top + 0.4, g.y), Vector3(GATE_HALF * 2.0 + 0.9, 0.8, 0.9), basis, (QfnPackage.BODY[0] as Color).lightened(0.12))
		_box(glow, Vector3(g.x, top - 0.25, g.y), Vector3(GATE_HALF * 2.0 - 0.9, 0.3, 0.5), basis, col)
		# four lamps on the lintel: the bank's pin levels, in pin order (unread = dim)
		for i in 4:
			var along := (i - 1.5) * 2.4
			var lamp := g + across * along  # across runs the bank's pin order on every side
			var lc: Color = PIN_DIM if b.levels == null else (col.darkened(0.35) if side == "north" and not package.gwat else lit(side, int(b.levels[i])))
			_box(glow, Vector3(lamp.x, top + 1.25, lamp.y), Vector3(0.9, 0.9, 0.9), basis, lc)
		var l := Label3D.new()
		l.name = "Gate_" + side
		l.text = gate_text(b, package.gwat)
		var her := QfnAnatomy.at(int(package.pkg.k), side)
		if her != "":  # her organism's anatomy on this side of the die (QfnAnatomy)
			l.text += "\nher %s: %s" % [package.pkg.name, her]
		var pad := QfnAnatomy.pad(int(package.pkg.k), String(b.family))
		if pad != "":  # her Velella's nacre pad on this layer's bank (WP 20.12)
			l.text += "\nher pad: %s" % pad
		l.font = DeepFieldTheme.mono_font()
		l.font_size = 44
		l.pixel_size = 0.01
		l.modulate = col.lightened(0.35)
		l.outline_size = 8
		l.outline_modulate = Color(0.01, 0.015, 0.03, 0.85)
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.position = Vector3(g.x, top + 3.0, g.y)
		NearLabel.near(l, 45.0)  # the gate's facts: read up close, not across the plaza
		add_child(l)
	var mesh := ArrayMesh.new()
	frame.commit(mesh)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 0.5
	fm.metallic = 0.4
	mesh.surface_set_material(0, fm)
	glow.commit(mesh)
	mesh.surface_set_material(1, _glow_mat())
	var mi := MeshInstance3D.new()
	mi.name = "Gates"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A gate's three lines: bank and owner, verb and its call, slope and role.
static func gate_text(b: Dictionary, gwat: bool) -> String:
	var owner: String = b.family
	if b.side == "north":
		owner += " (latent)" if gwat else " (latent · GWAT false)"
	var pins: Array = b.pins
	return "%s · %s · %s · pins %d–%d\n%s · %s\n%s · %s (%s)" % [
		String(b.side).to_upper(), b.proc, owner, pins[0], pins[3],
		b.verb, b.call,
		"slope " + _group(int(b.akiko)), b.role, "GT" if b.role == "rotor" else "GE"]


static func _group(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


## The organism's name, once, at the Core: on the paddle's south side, where the avenue leaves for the ring.
func _build_name() -> void:
	var l := Label3D.new()
	l.name = "Organism"
	var laminate := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}[package.material] as String
	if package.pkg.k:
		l.text = "%s · %s\n%s · %s" % [package.id, String(package.pkg.name).to_upper(), package.pkg.what, laminate]
	else:
		l.text = "ORIGO · BARE DIE\n%s" % laminate
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 34
	l.pixel_size = 0.01
	l.modulate = (QfnPackage.FOIL[package.material][1] as Color)
	l.outline_size = 7
	l.outline_modulate = Color(0.01, 0.015, 0.03, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	var at := Vector2(0.0, PADDLE + 1.8)
	l.position = Vector3(at.x, _y(at, 1.1), at.y)
	add_child(l)


## The quarters audit (QfnQuarters.audit rows), shown in the Inspector beside the package.
func set_quarters(rows: Array) -> void:
	_quarters = rows
	_register()


func _register() -> void:
	var lines := PackedStringArray()
	lines.append("%s %s — %s (tally-stick prime %s); laminate %s (%s); rotor %d / stator %d in 24ths." % [
		package.id, package.pkg.name, package.pkg.what, str(package.pkg.p), package.material, package.laminate,
		package.balance.rotor, package.balance.stator])
	for b in package.banks:
		var her_call := String(b.get("her_call", ""))
		lines.append("%s %s · %s · %s %s%s · fed by %s: %s · pads %s" % [
			String(b.side).to_upper(), b.proc, b.family, b.verb, b.call,
			(" (the call is ours; hers: %s)" % her_call) if her_call != "" else "", b.src,
			"—" if b.value == null else str(b.value), "—" if b.levels == null else str(b.levels)])
	var her := QfnAnatomy.line(int(package.pkg.k))
	if her != "":
		lines.append(her + (" (her Basel atlas, folios 5–6; on its home gate.)" if QfnAnatomy.FOILS.has(int(package.pkg.k)) else " (her QFNs Book vol. I and QFN-44 canon; on the four gates.)"))
	lines.append("The pin map and the bank formulas are the author's (QFN.md §5.1); %s." % QfnPackage.OURS)
	for r in _quarters:
		lines.append("Quarter · %s: design %s, here %s%s" % [r.name, r.bank if r.bank != "" else "—", r.quarter, "" if r.ok else " (differs)"])
	Inspector.register(self, "The package · %s" % package.id, "\n".join(lines))
