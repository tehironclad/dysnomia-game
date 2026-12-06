shader_type spatial;
// Your best rally, driven again (RallyGhost): the vehicle as light, not a body. Additive, its edges brightest, a faint
// scan of bands up it, so it reads as a recording and never as another player's machine. An unshaded colour is its
// brightness: kept low.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.45, 0.8, 1.0, 1.0);
uniform float strength = 0.8;

varying float wy;

void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float band = 0.75 + 0.25 * step(0.5, fract(wy * 5.0 - TIME * 0.6));
	ALBEDO = tint.rgb * (0.08 + 0.75 * rim) * band * strength;
}
