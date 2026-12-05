shader_type spatial;
render_mode cull_back;
// Her bare die (ORIGO, the die before any package) as the Void's monolith (VoidMonolith): dark silicon in blocks
// (memory arrays in fine stripes, logic in specks, routing channels between), a seal ring inset from the edge, bond
// pads round it in the laminate, and the thin-film sheen of a bare wafer (her prismatic holo foil, bounded 0.2–0.8 of
// the face as her /Sh_HoloFoil is) that shifts with the angle you look from. UV spans the face; values from GDScript.

uniform vec3 col_metal : source_color = vec3(0.788, 0.588, 0.169);
uniform vec3 col_seal : source_color = vec3(0.039, 0.859, 0.98);
uniform vec2 cells = vec2(6.0, 15.0);
uniform float pads_x = 6.0;   // bond pads along the top and bottom edges
uniform float pads_y = 8.0;   // along each side's lower band (8 + 8 = her sixteen bond wires)
uniform vec2 pad_band = vec2(0.68, 0.94);  // where the side pads sit (UV y, 0 = top): VoidMonolith.wires() 0.35–1.9 m
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.7) * 43758.5453);
}

vec3 thin_film(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + t));
}

void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.028, 0.026, 0.045);
	float met = 0.35;
	float rough = 0.22;
	vec3 em = vec3(0.0);
	// The die's blocks inside the seal ring.
	vec2 inner = (uv - vec2(0.07, 0.05)) / vec2(0.86, 0.9);
	if (inner.x > 0.0 && inner.x < 1.0 && inner.y > 0.0 && inner.y < 1.0) {
		vec2 g = inner * cells;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float k = hash(id);
		float channel = step(0.92, max(f.x, f.y)) + step(max(f.x, f.y), 0.04);
		if (k < 0.4) {
			c += vec3(0.03, 0.03, 0.06) * step(0.5, fract(f.y * 14.0));  // a memory array: fine stripes
		} else if (k < 0.75) {
			c += vec3(0.05, 0.045, 0.08) * step(0.82, hash(floor(f * 18.0) + id * 7.0));  // logic: specks
		} else {
			c += vec3(0.02, 0.03, 0.05);  // analogue: plain
		}
		c = mix(c, col_metal * 0.35, clamp(channel, 0.0, 1.0) * 0.5);  // routing between blocks
	}
	// The seal ring, a thin line inset from the edge.
	vec2 e = min(uv, 1.0 - uv);
	float ring = step(abs(min(e.x / 0.86 * 0.86, e.y) - 0.035), 0.004);
	c = mix(c, col_seal, ring);
	em += col_seal * ring * 0.8;
	// Bond pads round the edge, in the laminate.
	float pad = 0.0;
	if (e.y < 0.022 && e.y > 0.006) {
		pad = step(abs(fract(uv.x * pads_x) - 0.5), 0.22) * step(0.1, uv.x) * step(uv.x, 0.9);
	}
	if (e.x < 0.06 && e.x > 0.015) {
		float by = (uv.y - pad_band.x) / (pad_band.y - pad_band.x);
		pad = max(pad, step(abs(fract(by * pads_y) - 0.5), 0.2) * step(0.0, by) * step(by, 1.0));
	}
	c = mix(c, col_metal, pad);
	met = mix(met, 0.8, pad);
	em += col_metal * pad * 0.25;
	// A bare wafer's thin-film sheen, inside her holo bounds (0.2–0.8 across the face's diagonal).
	float d = (uv.x + uv.y) * 0.5;
	float bounds = smoothstep(0.2, 0.26, d) * (1.0 - smoothstep(0.74, 0.8, d));
	float view = dot(NORMAL, VIEW);
	vec3 film = thin_film(view * 1.6 + d * 0.8);
	c = mix(c, c + film * 0.16, bounds * (1.0 - pad));
	em += film * bounds * 0.035;
	ALBEDO = c;
	METALLIC = met;
	ROUGHNESS = rough;
	EMISSION = em;
}
