class_name LauEvolution
extends RefCounted
## Her YI → LAU → tardigrade timeline (Maria's yi_lau_evolution_dashboard.html, "matching generate_yi_lau_evolution.py",
## and her LAU gallery's "Tardibear locked pause"): the LAU's registers first draw a YI Lissajous, it morphs into the
## LAU's hypotrochoid, the curve aligns, and the body forms from it (her last stage "Tardigrade Photorealization", her
## gallery's "Perfect Tardibear"; in the game her plush teddy bear, TeddyBear). Her formulas, on the real registers that
## Tardigrade.design reads (Rod SHA View()/Dynamo(), one block); never on a guess (her gallery's stand-in hashes an
## address: not used). Pure: no nodes.
##
## Her timeline, t ∈ [0, 1] over 30 s: morph = 0 until 0.30, then (t − 0.30) / 0.70; stages at 0, 0.30, 0.70, 0.90.
## YI: (135 sin(fx θ + phase), 135 sin(fy θ), 135 cos(fz θ)); LAU: Tardigrade.curve's point; θ ∈ [0, 4π).
## The gallery's last phase adds her anatomy warp (6 sin 3θ, 4 cos 6θ, in her gallery's units: scaled ×3 here to the
## dashboard's) and breathing (1 + 0.04 sin(3 t_s + offset)), offset ours: the LAU's phase.

const SECONDS := 30.0
const YI_AMP := 135.0
const STAGES := [
	[0.0, "YI Lissajous initialization"],
	[0.30, "Transitive morphing & embossing"],
	[0.70, "LAU hypotrochoid alignment"],
	[0.90, "Tardigrade photorealization"],
]
const LAYERS := [0.7, 1.0, 1.3]
## Her gallery's units (R 35–50) to the dashboard's (R 100–180).
const WARP_SCALE := 3.0


## Pure: how far the YI has become the LAU at t.
static func morph(t: float) -> float:
	return 0.0 if t <= 0.30 else minf(1.0, (t - 0.30) / 0.70)


## Pure: the stage index at t (0..3).
static func stage(t: float) -> int:
	var k := 0
	for i in STAGES.size():
		if t >= float(STAGES[i][0]):
			k = i
	return k


static func stage_name(t: float) -> String:
	return String(STAGES[stage(t)][1])


## Pure: the anatomy warp's weight at t: none until her last stage (the body forming), then rising to full.
static func warp(t: float) -> float:
	return clampf((t - 0.90) / 0.10, 0.0, 1.0)


## Pure: her breathing factor at time `secs` (seconds), with this LAU's offset.
static func breathe(des: Dictionary, secs: float) -> float:
	return 1.0 + 0.04 * sin(secs * 3.0 + float(des.get("phase", 0.0)))


## Pure: one point of layer `layer` (0..2) at θ, morph m, warp w (her units: the dashboard's, R 100–180).
static func point(des: Dictionary, theta: float, m: float, layer: int = 1, w: float = 0.0) -> Vector3:
	var big_r := float(des["R"])
	var r := float(des["r"])
	var d: float = float(des["d"]) * float(LAYERS[clampi(layer, 0, 2)])
	var ph := float(des["phase"])
	var k := big_r - r
	var yi := Vector3(YI_AMP * sin(float(des.get("fx", 1)) * theta + ph), YI_AMP * sin(float(des.get("fy", 1)) * theta),
		YI_AMP * cos(float(des.get("fz", 1)) * theta))
	var lau := Vector3(k * cos(theta) + d * cos(k / r * theta + ph), k * sin(theta) - d * sin(k / r * theta), 80.0 * cos(5.0 * theta))
	var p := yi.lerp(lau, m)
	if w > 0.0:
		p += Vector3(sin(theta * 3.0) * 6.0, cos(theta * 6.0) * 4.0, 0.0) * WARP_SCALE * w
	return p


## Pure: the whole layer at t (n points over θ ∈ [0, 4π)).
static func points(des: Dictionary, t: float, layer: int = 1, n: int = 360) -> PackedVector3Array:
	var out := PackedVector3Array()
	var m := morph(t)
	var w := warp(t)
	for i in n:
		out.append(point(des, i * 4.0 * PI / n, m, layer, w))
	return out


## Pure: her camera at t (the dashboard maps t onto the video's 2700 frames and stops 270 short): yaw, pitch, position.
static func camera(t: float) -> Dictionary:
	var f := minf(t * 2700.0, 2430.0)
	var yaw := f * 0.015
	return {"yaw": yaw, "pitch": 0.3 + 0.05 * sin(f * 0.008),
		"pos": Vector3(cos(yaw) * 360.0, sin(yaw) * 360.0, 240.0 + 40.0 * cos(f * 0.005))}


## Pure: her project3D (focal 500, + 700, zoom 0.82), relative to the projected origin; a 2-D offset in pixels.
static func project(p: Vector3, cam: Dictionary, zoom: float = 0.82) -> Vector2:
	var a := _raw(p, cam, zoom)
	var o := _raw(Vector3.ZERO, cam, zoom)
	return a - o


static func _raw(p: Vector3, cam: Dictionary, zoom: float) -> Vector2:
	var c: Vector3 = cam["pos"]
	var dx := p.x - c.x
	var dy := p.y - c.y
	var dz := p.z - c.z
	var cy := cos(float(cam["yaw"]))
	var sy := sin(float(cam["yaw"]))
	var rx := dx * cy - dz * sy
	var ry := dy
	var rz := dx * sy + dz * cy
	var cp := cos(float(cam["pitch"]))
	var sp := sin(float(cam["pitch"]))
	var yn := ry * cp - rz * sp
	var zn := ry * sp + rz * cp
	var k := 500.0 / (zn + 700.0) * zoom
	return Vector2(rx * k, yn * k)
