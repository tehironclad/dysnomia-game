class_name TallyMesh
extends RefCounted
## A tally stick as a mesh (TallyStick holds the rules): a squared hazel stick along +X, its notches (TallyStick.layout)
## cut across the top as dark grooves. The stock is the long half (her 42 of 63), the foil the short one (21 of 63);
## `stock` picks which. Vertex colours (hazel, the cut wood, the black stock / red foil mark at the butt).

const HAZEL := Color("#8a6a45")
const CUT := Color("#2a1a0e")
const STOCK_MARK := Color("#141414")  ## her BLACK stock
const FOIL_MARK := Color("#b3122e")   ## her RED foil
const SIDE := 0.034

static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.82
	return _mat


## The stick for a TallyStick.notches result; the stock is TallyStick.STOCK_FRAC of the length, the foil the rest.
static func stick(n: Dictionary, stock: bool) -> ArrayMesh:
	var length := TallyStick.LENGTH_M * (TallyStick.STOCK_FRAC if stock else 1.0 - TallyStick.STOCK_FRAC)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0.0, 0.0, 0.0), Vector3(length, SIDE, SIDE), HAZEL)
	# The butt: her black (stock) or red (foil) mark, a band at the handle end.
	_box(st, Vector3(-length * 0.5 + 0.02, 0.0, 0.0), Vector3(0.04, SIDE * 1.04, SIDE * 1.04), STOCK_MARK if stock else FOIL_MARK)
	for nt in TallyStick.layout(n):
		var x := -length * 0.5 + length * float(nt[1])
		var w: float = nt[2]
		var d: float = minf(float(nt[3]), SIDE * 0.7)
		_box(st, Vector3(x, SIDE * 0.5 - d * 0.5 + 0.001, 0.0), Vector3(w * 0.6, d, SIDE * 1.02), CUT)
	st.generate_normals()
	return st.commit()


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3(1, 0, 0), [Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)]],
		[Vector3(-1, 0, 0), [Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)]],
		[Vector3(0, 1, 0), [Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)]],
		[Vector3(0, -1, 0), [Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)]],
		[Vector3(0, 0, 1), [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
		[Vector3(0, 0, -1), [Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
	]
	for f in faces:
		var q: Array = f[1]
		var pts: Array = []
		for v in q:
			pts.append(c + Vector3(v) * h)
		for tri in [[0, 1, 2], [0, 2, 3]]:
			# Godot's front faces wind clockwise seen from outside: order so the cross product points inward.
			var a: Vector3 = pts[tri[0]]
			var b: Vector3 = pts[tri[1]]
			var d: Vector3 = pts[tri[2]]
			var order := [tri[0], tri[1], tri[2]] if (b - a).cross(d - a).dot(f[0]) < 0.0 else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_color(col)
				st.add_vertex(pts[k])
