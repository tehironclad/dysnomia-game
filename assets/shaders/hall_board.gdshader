// The hall's board (WP 15.4): the room's lines (a SubViewport) shown unshaded, and a ripple that runs out from where a
// new line's speaker stands: a ring that bends the text a little and brightens as it passes. ripple_t < 0 = still.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D board : source_color, filter_linear;
uniform vec2 ripple_at = vec2(0.5, 0.86);
uniform float ripple_t = -1.0;      // seconds since the line arrived
uniform float ripple_s = 2.4;       // how long it runs
uniform vec3 tint = vec3(0.5, 0.85, 1.0);
uniform float energy = 1.0;     // as the old unshaded StandardMaterial showed it
const float ASPECT = 2.857;         // 13.6 m × 4.76 m

void fragment() {
	vec2 uv = UV;
	float glow = 0.0;
	if (ripple_t >= 0.0 && ripple_t < ripple_s) {
		float k = ripple_t / ripple_s;
		vec2 d = (uv - ripple_at) * vec2(ASPECT, 1.0);
		float r = length(d);
		float front = k * 3.2;                                  // the ring's radius (in board heights)
		float band = exp(-pow((r - front) * 9.0, 2.0)) * (1.0 - k);
		uv += normalize(d + vec2(1e-5)) * band * 0.006 * vec2(1.0 / ASPECT, 1.0);
		glow = band;
	}
	vec3 c = texture(board, uv).rgb;
	ALBEDO = c * energy + tint * glow * 0.35;
}
