class_name OrganismSignature
extends RefCounted
## Her organisms' traits on the chip creatures (WP 12.13, 2026-12-05; the player's ask: "QFN and auncient traits and
## qualities"). Her files call a specimen's inherited morphology its traits (the QFNs Book's FET packages carry
## "parental morphological traits"), and her canon names each organism's parts bank by bank (QfnAnatomy). Here every
## player's chip creature carries its organism's signature part, the way her plates draw the living thing round its
## die: Velella's chitinous sail, Chironex's bell and four tentacles, Gonium's sixteen cells, the urchin's spines…
##
## Hers: the organisms and the parts named (QFN.md §3, the QFNs Book vol. I, the QFN-44 canon; QfnAnatomy). Ours: how
## each part is drawn (beads, needles, rings, a fin, a dome), its colours and its sway. ORIGO, the bare die, has none.
## A player's comes from its wallet's package (PlayerSpecimen.for_wallet), the Steward's from its land, so everyone sees
## the same; nameless NPCs carry none (one draw call fewer each). One mesh per organism, cached; one draw call.
##
## Frame: the package's centre, +Y up its face, +Z out of its face (front), X across; its edges at ±HALF.

const HALF := 0.3  ## = ChipCreature.SIDE / 2 (copied: tools parse this class)
const DEPTH := 0.075  ## = ChipCreature.DEPTH / 2

## Her organism's signature part, in a few words, for the identity card and the Inspector. Counts are hers where her atlas
## gives one (WP 20.12): her Myxobolus has four polar capsules (the living spore has two: her count is drawn), her
## Mnemiopsis four ciliated balancers (living ctenophores have four too) round the statolith, and its eight comb rows are
## the living animal's (her atlas does not count them).
const TRAIT := {
	1: "Velella's chitinous sail", 2: "Cranchiid's four glass lobes and arm fringe", 3: "Peridinium's cingulum girdle and flagellum",
	4: "Coscinodiscus's hexagonal cribrum sieve", 5: "Bathysiphon's tubular spire", 6: "Euplectella's silica lattice basket",
	7: "Chironex's bell and four tentacles", 8: "Aulacantha's hollow silica needles", 9: "Gonium's sixteen cells",
	10: "Ciona's two siphons", 11: "Strongylocentrotus's spines", 12: "Bugula's lophophore crown",
	13: "Dunkleosteus's dermal shield", 14: "Lithothamnion's coralline conceptacles", 15: "Myxobolus's four polar capsules",
	16: "Syringammina's agglutinated test", 17: "Nanomia's swimming bells", 18: "Mnemiopsis's four balancers and eight comb rows",
}

static var _meshes := {}
static var _mat: ShaderMaterial


## Pure: organism k's parts: [{shape, at, size, rot (Vector3 euler), col, sway (0..1), iri (0/1)}]; [] for ORIGO.
static func recipe(k: int) -> Array:
	var p: Array = []
	var top := HALF
	match k:
		1:  # the chitinous sail, diagonal on the top edge, over a float rim
			p.append(_part("fin", Vector3(0, top + 0.13, 0), Vector3(0.3, 0.26, 0.012), Vector3(0, deg_to_rad(40), 0), Color("#4f7dff", 0.55), 0.6))
			p.append(_part("ring", Vector3(0, top + 0.01, 0), Vector3(0.24, 0.02, 0.24), Vector3.ZERO, Color("#5f86e8"), 0.0))
		2:  # four lobes at the corners, a fringe of arms under the bottom edge
			for c in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				p.append(_part("bead", Vector3(c.x * (HALF + 0.02), c.y * (HALF + 0.02), 0), Vector3.ONE * 0.07, Vector3.ZERO, Color("#f6a6c9", 0.75), 0.2))
			for i in 8:
				p.append(_part("needle", Vector3(-0.21 + i * 0.06, -top - 0.08, 0.02), Vector3(0.018, 0.14, 0.018), Vector3.ZERO, Color("#f6a6c9", 0.8), 1.0))
		3:  # the girdle round the waist, one flagellum trailing behind
			p.append(_part("ring", Vector3(0, 0, 0), Vector3(0.44, 0.03, 0.2), Vector3.ZERO, Color("#d9a441"), 0.1))
			for i in 7:
				p.append(_part("bead", Vector3(0.0, -0.05 - i * 0.035, -DEPTH - 0.04 - i * 0.05), Vector3.ONE * (0.035 - i * 0.003), Vector3.ZERO, Color("#e8c070"), float(i) / 6.0))
		4:  # a hexagonal sieve, a halo over the top
			for ring_i in 3:
				var r := 0.05 + ring_i * 0.07
				var n := 6 * (ring_i + 1)
				for j in n:
					var a := TAU * j / n
					p.append(_part("bead", Vector3(cos(a) * r, top + 0.14, sin(a) * r * 0.6 + 0.03), Vector3.ONE * 0.026, Vector3.ZERO, Color("#cfe7a0"), 0.15))
		5:  # a tubular spire, stepped
			for i in 6:
				var r := 0.11 - i * 0.012
				p.append(_part("ring", Vector3(0, top + 0.04 + i * 0.07, 0), Vector3(r * 2, 0.04, r * 2), Vector3.ZERO, Color("#c8b48a"), float(i) / 5.0 * 0.6))
		6:  # the Venus flower basket: a lattice of glass needles and rings
			for j in 8:
				var a := TAU * j / 8
				p.append(_part("needle", Vector3(cos(a) * 0.12, top + 0.22, sin(a) * 0.12), Vector3(0.012, 0.44, 0.012), Vector3.ZERO, Color("#dff6ff", 0.75), 0.3))
			for i in 3:
				p.append(_part("ring", Vector3(0, top + 0.06 + i * 0.16, 0), Vector3(0.25, 0.012, 0.25), Vector3.ZERO, Color("#dff6ff", 0.75), 0.3))
		7:  # a bell above, four tentacles from the corners
			p.append(_part("dome", Vector3(0, top + 0.08, 0), Vector3(0.46, 0.3, 0.3), Vector3.ZERO, Color("#9fe7ff", 0.5), 0.3))
			for c in [-1.0, 1.0]:
				for zz in [-1.0, 1.0]:
					for i in 6:
						p.append(_part("bead", Vector3(c * (HALF - 0.02), -top - 0.04 - i * 0.07, zz * 0.04), Vector3.ONE * 0.022, Vector3.ZERO, Color("#9fe7ff", 0.8), 0.3 + i * 0.12))
		8:  # hollow silica needles radiating from the edges
			for j in 12:
				var a := TAU * j / 12
				var d := Vector3(cos(a), sin(a), 0)
				p.append(_part("needle", d * (HALF + 0.12), Vector3(0.014, 0.26, 0.014), Vector3(0, 0, a - PI * 0.5), Color("#f2f2ff"), 0.1))
		9:  # sixteen cells: four central, twelve round them, a flat plate over the top
			for i in 4:
				for j in 4:
					var central := (i == 1 or i == 2) and (j == 1 or j == 2)
					p.append(_part("bead", Vector3(-0.15 + i * 0.1, top + 0.12, -0.15 + j * 0.1 + 0.02), Vector3.ONE * (0.07 if central else 0.05), Vector3.ZERO, Color("#69d36e") if central else Color("#9be59e"), 0.15))
		10:  # two siphons: the oral one tall, the atrial one short
			for i in 4:
				p.append(_part("ring", Vector3(-0.1, top + 0.03 + i * 0.06, 0), Vector3(0.1, 0.05, 0.1), Vector3.ZERO, Color("#d9f08a", 0.8), 0.15 * i))
			for i in 2:
				p.append(_part("ring", Vector3(0.12, top + 0.03 + i * 0.06, 0), Vector3(0.09, 0.05, 0.09), Vector3(0, 0, deg_to_rad(-25)), Color("#d9f08a", 0.8), 0.15 * i))
		11:  # spines: short and many round the edges (the test's ambitus), and out of the back
			for j in 20:
				var a := TAU * j / 20
				var e := Vector3(clampf(cos(a) * 1.45, -1, 1), clampf(sin(a) * 1.45, -1, 1), 0) * HALF
				p.append(_part("needle", e + Vector3(cos(a), sin(a), 0) * 0.07, Vector3(0.016, 0.15, 0.016), Vector3(0, 0, a - PI * 0.5), Color("#9b5bd0"), 0.2))
			for i in 4:
				for j in 4:
					p.append(_part("needle", Vector3(-0.18 + i * 0.12, -0.18 + j * 0.12, -DEPTH - 0.07), Vector3(0.014, 0.15, 0.014), Vector3(PI * 0.5, 0, 0), Color("#8b4dbf"), 0.25))
		12:  # a lophophore crown on a short stalk
			p.append(_part("needle", Vector3(0, top + 0.06, 0), Vector3(0.04, 0.12, 0.04), Vector3.ZERO, Color("#e6a35a"), 0.1))
			for j in 10:
				var a := TAU * j / 10
				p.append(_part("needle", Vector3(cos(a) * 0.08, top + 0.18, sin(a) * 0.08), Vector3(0.014, 0.14, 0.014), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5), Color("#f0b874"), 0.6))
		13:  # the dermal shield: shoulder plates and a jaw plate
			for c in [-1.0, 1.0]:
				p.append(_part("plate", Vector3(c * 0.2, top - 0.02, DEPTH + 0.02), Vector3(0.22, 0.1, 0.03), Vector3(0, 0, c * 0.25), Color("#6b5a4a"), 0.0))
			p.append(_part("plate", Vector3(0, -top + 0.06, DEPTH + 0.025), Vector3(0.36, 0.08, 0.03), Vector3.ZERO, Color("#7d6a55"), 0.0))
		14:  # coralline conceptacles: pink nodules round the edges
			for j in 12:
				var a := TAU * j / 12
				var e := Vector3(clampf(cos(a) * 1.5, -1, 1), clampf(sin(a) * 1.5, -1, 1), 0) * (HALF + 0.01)
				p.append(_part("bead", e + Vector3(0, 0, 0.02), Vector3.ONE * (0.05 + (j % 3) * 0.012), Vector3.ZERO, Color("#f08fb0"), 0.0))
		15:  # her four polar capsules on top (her atlas; the living spore has two), a coiled filament between
			for c in [-1.0, 1.0]:
				for d in [-1.0, 1.0]:
					p.append(_part("bead", Vector3(c * 0.08, top + 0.1, d * 0.045), Vector3(0.055, 0.13, 0.055), Vector3(d * 0.2, 0, c * 0.3), Color("#e3d4ff"), 0.2))
			for i in 8:
				var a := TAU * i / 8
				p.append(_part("bead", Vector3(cos(a) * 0.04, top + 0.2 + i * 0.015, sin(a) * 0.04), Vector3.ONE * 0.018, Vector3.ZERO, Color("#c9b6ff"), 0.6))
		16:  # an agglutinated test: a lumpy ball on the back
			for j in 7:
				var a := TAU * j / 7
				p.append(_part("bead", Vector3(cos(a) * 0.09, sin(a) * 0.09 + 0.04, -DEPTH - 0.1), Vector3.ONE * 0.09, Vector3.ZERO, Color("#b39b7a"), 0.0))
			p.append(_part("bead", Vector3(0, 0.04, -DEPTH - 0.14), Vector3.ONE * 0.13, Vector3.ZERO, Color("#a38a68"), 0.0))
		17:  # swimming bells trailing up and behind
			for i in 4:
				p.append(_part("dome", Vector3(0, top + 0.06 + i * 0.1, -0.04 - i * 0.08), Vector3(0.14, 0.1, 0.12), Vector3(-0.4, 0, 0), Color("#8fd8ff", 0.55), 0.3 + i * 0.15))
		18:  # her four ciliated balancers round the statolith on top, then the eight comb rows, iridescent
			p.append(_part("bead", Vector3(0, top + 0.05, 0), Vector3.ONE * 0.05, Vector3.ZERO, Color("#fff2c4"), 0.0))
			for j in 4:
				var b := TAU * (j + 0.5) / 4
				p.append(_part("bead", Vector3(cos(b) * 0.055, top + 0.07, sin(b) * 0.055), Vector3(0.016, 0.06, 0.016), Vector3(sin(b) * 0.5, 0, -cos(b) * 0.5), Color("#ffffff"), 0.5, 1.0))
			for j in 8:
				var a := TAU * (j + 0.5) / 8
				for i in 4:
					var r := HALF * (0.55 + i * 0.13)
					p.append(_part("bead", Vector3(cos(a) * r, sin(a) * r, DEPTH + 0.015), Vector3.ONE * 0.022, Vector3.ZERO, Color("#ffffff"), 0.1, 1.0))
	return p


static func _part(shape: String, at: Vector3, size: Vector3, rot: Vector3, col: Color, sway: float, iri: float = 0.0) -> Dictionary:
	return {"shape": shape, "at": at, "size": size, "rot": rot, "col": col, "sway": sway, "iri": iri}


static func trait_of(k: int) -> String:
	return String(TRAIT.get(k, ""))


## Organism k's signature as one mesh (cached), or null for ORIGO.
static func mesh(k: int) -> ArrayMesh:
	if _meshes.has(k):
		return _meshes[k]
	var parts := recipe(k)
	if parts.is_empty():
		_meshes[k] = null
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prims := {"bead": _sphere(), "needle": _cyl(), "ring": _torus(), "dome": _dome(), "fin": _fin(), "plate": _box()}
	for part in parts:
		var src: Array = prims[part["shape"]]
		var xf := Transform3D(Basis.from_euler(part["rot"]).scaled(part["size"]), part["at"])
		var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var nb := xf.basis.inverse().transposed()
		for i in idx:
			st.set_color(part["col"])
			st.set_uv2(Vector2(float(part["sway"]), float(part["iri"])))
			st.set_normal((nb * norms[i]).normalized())
			st.add_vertex(xf * verts[i])
	var m := st.commit()
	_meshes[k] = m
	return m


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://assets/shaders/organism_signature.gdshader")
	return _mat


## Unit primitives (1 m across, centred), their arrays.
static func _sphere() -> Array:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 8
	s.rings = 4
	return s.get_mesh_arrays()


static func _cyl() -> Array:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	return c.get_mesh_arrays()


static func _torus() -> Array:
	var t := TorusMesh.new()
	t.inner_radius = 0.4
	t.outer_radius = 0.5
	t.rings = 12
	t.ring_segments = 4
	return t.get_mesh_arrays()


static func _dome() -> Array:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.is_hemisphere = true
	s.radial_segments = 12
	s.rings = 4
	return s.get_mesh_arrays()


static func _fin() -> Array:
	var p := PrismMesh.new()
	p.size = Vector3.ONE
	p.left_to_right = 0.6
	return p.get_mesh_arrays()


static func _box() -> Array:
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	return b.get_mesh_arrays()
