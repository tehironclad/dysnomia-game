// A building's walls as her package's moulded body (2026-12-06; PackageShell dresses the leads and the roof): epoxy
// moulding compound at building scale. A fine speckle and grain in the satin surface, panel seams (the mould's parting
// lines) that glow faintly at night, round ejector-pin marks in some panels, a bevel catching the light along every edge
// with a thin lit line, grime and an uplight wash at the foot. On a BoxMesh of `half_size` × 2 (VERTEX in metres).
// Ours, after her package drawings (night body, cyan rim). Territory state only: the accent is the territory's.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 body : source_color = vec3(0.065, 0.07, 0.1);
uniform vec3 accent : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 half_size = vec3(5.5, 3.0, 3.5);
uniform vec2 panel = vec2(1.8, 1.2);
uniform float night = 1.0;
uniform float seed = 0.0;
uniform float seam_glow = 0.55;

varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), u.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

// The moulding's relief (m, ≤ 0): the seams are grooves, the ejector marks shallow dents, the speckle a fine tooth.
float relief(vec2 uv) {
	vec2 pc = (uv + half_size.xy * 3.0) / panel;
	vec2 pf = fract(pc);
	vec2 dd = min(pf, 1.0 - pf) * panel;
	float groove = 1.0 - smoothstep(0.0, 0.03, min(dd.x, dd.y));
	vec2 c = (pf - 0.5) * panel;
	float has = step(0.72, h21(floor(pc) + seed));
	float dent = (1.0 - smoothstep(0.12, 0.2, length(c))) * has;
	return -0.012 * groove - 0.004 * dent + 0.0015 * vnoise(uv * 38.0 + seed);
}

void fragment() {
	vec3 an = abs(ln);
	bool roof = an.y > 0.5;
	vec2 uv = roof ? lp.xz : (an.x > 0.5 ? vec2(lp.z, lp.y) : vec2(lp.x, lp.y));
	float ht = lp.y + half_size.y;
	// The moulding compound: speckle over grain.
	float sp = vnoise(uv * 38.0 + seed) * 0.45 + vnoise(uv * 7.0 + seed * 3.0) * 0.35 + vnoise(uv * 1.3) * 0.2;
	vec3 col = body * (0.9 + 0.5 * sp);
	float rough = 0.42 + 0.18 * sp;
	vec3 em = vec3(0.0);
	if (!roof) {
		// Panel seams (the parting lines) and ejector-pin marks.
		vec2 pc = (uv + half_size.xy * 3.0) / panel;
		vec2 pf = fract(pc);
		vec2 dd = min(pf, 1.0 - pf) * panel;
		float seam = 1.0 - smoothstep(0.0, 0.018, min(dd.x, dd.y));
		col *= 1.0 - 0.55 * seam;
		float glow_row = step(0.66, fract(floor(pc.y) / 3.0));
		em += accent * seam * seam_glow * night * (0.35 + 0.65 * glow_row) * step(dd.y, dd.x);
		vec2 c = (pf - 0.5) * panel;
		float ring = 1.0 - smoothstep(0.0, 0.025, abs(length(c) - 0.2));
		float dimple = 1.0 - smoothstep(0.17, 0.2, length(c));
		float has = step(0.72, h21(floor(pc) + seed));
		col *= 1.0 - 0.35 * ring * has;
		rough = mix(rough, 0.18, dimple * has);
		// The foot: grime and the uplight's wash.
		col *= mix(0.6, 1.0, smoothstep(0.0, 0.6, ht));
		em += accent * 0.16 * exp(-ht * 1.3) * night;
	}
	// The bevel: every edge of the block catches the light, with a thin lit line on the corner itself.
	vec3 d = half_size - abs(lp);
	float edge = roof ? min(d.x, d.z) : (an.x > 0.5 ? min(d.z, d.y) : min(d.x, d.y));
	float bevel = 1.0 - smoothstep(0.0, 0.14, edge);
	col = mix(col, col * 2.4 + accent * 0.05, bevel);
	rough = mix(rough, 0.22, bevel);
	em += accent * (1.0 - smoothstep(0.0, 0.035, edge)) * 0.35 * (0.3 + 0.7 * night);  // a hairline, not a neon outline
	if (!roof) {
		// The relief as a normal map (tangent space: x along the wall, y up), by finite differences.
		float e = 0.01;
		float h0 = relief(uv);
		float hx = relief(uv + vec2(e, 0.0));
		float hy = relief(uv + vec2(0.0, e));
		vec3 nm = normalize(vec3(-(hx - h0) / e, -(hy - h0) / e, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.12;
	SPECULAR = 0.55;
	EMISSION = em;
}
