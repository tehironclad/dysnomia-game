// A shop window with a lit room behind it (2026-12-06), by interior mapping (interior.gdshaderinc): no room is modelled,
// the view ray is cast into a box behind the pane, so the room has depth and parallax from every angle. On a QuadMesh
// (facing +Z, `pane` its size in metres). The back wall shows what the shop is: 0 the arcade's cabinets, 1 the pub's
// lit bottle shelves, 2 the post office's pigeonholes with her yellow-tabbed letters, 3 the exchange's chart screens,
// 4 a tower's lobby (stone, two lift doors with their floor lamps, a reception desk). A second layer stands inside the
// room (a plane the ray also meets): players at the arcade's cabinets, the lobby's desk.
// Ours. Everything here is emission (a lit room seen through dark glass); the engine adds the glass's own reflection.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

#include "res://assets/shaders/interior.gdshaderinc"

uniform vec2 pane = vec2(3.2, 2.4);
uniform float depth = 3.2;
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(0.7, 0.4, 1.0);
uniform vec3 warm : source_color = vec3(1.0, 0.78, 0.5);
uniform float seed = 0.0;
uniform float glow = 1.0;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

float box(vec2 p, vec2 lo, vec2 hi) {
	return step(lo.x, p.x) * step(p.x, hi.x) * step(lo.y, p.y) * step(p.y, hi.y);
}

vec3 back_wall(vec2 p) {
	vec3 col = warm * 0.12;
	if (kind == 0) {  // the arcade: a row of cabinets, each screen its own colour, a marquee over it
		float cw = 0.95;
		float i = floor(p.x / cw);
		float x = fract(p.x / cw) * cw;
		float body = box(vec2(x, p.y), vec2(0.12, 0.0), vec2(0.83, 1.95));
		float scr = box(vec2(x, p.y), vec2(0.2, 1.05), vec2(0.75, 1.55));
		float marq = box(vec2(x, p.y), vec2(0.16, 1.7), vec2(0.79, 1.9));
		vec3 c = hue(h21(vec2(i, seed)) );
		float flick = 0.75 + 0.25 * sin(TIME * (2.0 + 3.0 * h21(vec2(i, 3.0))) + i);
		col = mix(col, vec3(0.03, 0.03, 0.05), body);
		col += c * scr * 1.8 * flick;
		col += mix(c, vec3(1.0), 0.5) * marq * 1.2;
		col += tint * 0.5 * box(vec2(x, p.y), vec2(0.3, 0.75), vec2(0.65, 0.85));  // the control deck
	} else if (kind == 1) {  // the pub: shelves of bottles, lit from behind
		col = warm * 0.35;
		for (int s = 0; s < 3; s++) {
			float y0 = 0.95 + float(s) * 0.42;
			col = mix(col, vec3(0.12, 0.07, 0.03), box(p, vec2(-1e3, y0 - 0.03), vec2(1e3, y0)));
			float bx = p.x / 0.11;
			float bi = floor(bx);
			float bf = fract(bx);
			float hgt = 0.18 + 0.14 * h21(vec2(bi, float(s) + seed));
			float b = step(0.2, bf) * step(bf, 0.8) * step(y0, p.y) * step(p.y, y0 + hgt) * step(0.25, h21(vec2(bi * 1.3, float(s))));
			vec3 bc = mix(vec3(0.95, 0.55, 0.15), vec3(0.3, 0.8, 0.35), step(0.6, h21(vec2(bi, float(s) * 7.0))));
			col = mix(col, bc * 1.6, b);
		}
	} else if (kind == 2) {  // the post office: her pigeonholes, some holding a yellow-tabbed letter
		vec2 g = p / vec2(0.34, 0.28);
		vec2 gi = floor(g);
		vec2 gf = fract(g);
		float frame = 1.0 - box(gf, vec2(0.08), vec2(0.92));
		col = mix(vec3(0.05, 0.04, 0.08), tint * 0.55, frame) * step(0.7, p.y) * step(p.y, 2.2) + col * (1.0 - step(0.7, p.y) * step(p.y, 2.2));
		float letter = step(0.55, h21(gi + seed)) * box(gf, vec2(0.2, 0.15), vec2(0.8, 0.55)) * step(0.7, p.y) * step(p.y, 2.2);
		col = mix(col, vec3(0.95, 0.92, 0.85), letter);
		col = mix(col, vec3(1.0, 0.82, 0.1) * 1.4, letter * box(gf, vec2(0.6, 0.42), vec2(0.78, 0.55)));
	} else if (kind == 4) {  // a tower's lobby: polished stone panels, two lift doors, each with its lamp over it
		vec2 g = p / vec2(1.4, 1.1);
		vec2 gi = floor(g);
		float joint = 1.0 - box(fract(g), vec2(0.008), vec2(0.992));
		float vein = smoothstep(0.86, 1.0, 0.5 + 0.5 * sin(p.y * 6.0 + sin(p.x * 1.9 + h21(gi) * 6.0) * 1.6 + h21(gi + 3.0) * 9.0));
		col = vec3(0.05, 0.05, 0.055) * (0.75 + 0.3 * h21(gi)) + vec3(0.2, 0.19, 0.17) * vein * 0.6;  // dark marble
		col *= warm * (0.7 + 0.5 * smoothstep(0.5, 2.4, p.y));
		col *= 1.0 - 0.7 * joint;
		float mid = pane.x * 0.5 + seed * 3.0;
		for (int k = 0; k < 2; k++) {
			float cx = mid + (float(k) - 0.5) * 1.5;
			float door = box(p, vec2(cx - 0.5, 0.0), vec2(cx + 0.5, 2.1));
			float seam = step(abs(p.x - cx), 0.008);
			float brushed = 0.9 + 0.1 * sin(p.y * 180.0 + h21(vec2(floor(p.x * 60.0), 1.0)) * 3.0);
			vec3 steel = mix(vec3(0.16, 0.165, 0.18), vec3(0.42, 0.42, 0.44), smoothstep(0.2, 2.1, p.y)) * brushed;
			col = mix(col, steel * warm, door);
			col *= 1.0 - 0.85 * seam * door;
			col = mix(col, vec3(0.02), box(p, vec2(cx - 0.56, 0.0), vec2(cx - 0.5, 2.16)) + box(p, vec2(cx + 0.5, 0.0), vec2(cx + 0.56, 2.16)));
			col += tint * 1.4 * box(p, vec2(cx - 0.1, 2.26), vec2(cx + 0.1, 2.32));
		}
	} else {  // the exchange: a wall of chart screens
		vec2 g = p / vec2(0.8, 0.5);
		vec2 gi = floor(g);
		vec2 gf = fract(g);
		float scr = box(gf, vec2(0.06, 0.1), vec2(0.94, 0.9)) * step(0.9, p.y);
		float line = 0.5 + 0.3 * sin(gf.x * 9.0 + h21(gi) * 6.0 + TIME * 0.3) + 0.1 * sin(gf.x * 31.0 + gi.y);
		float trace = smoothstep(0.05, 0.0, abs(gf.y - line)) * scr;
		vec3 c = mix(vec3(0.2, 1.0, 0.5), vec3(1.0, 0.3, 0.35), step(0.5, h21(gi + 2.0)));
		col = mix(col, vec3(0.01, 0.02, 0.03), scr);
		col += c * trace * 2.0 + c * 0.08 * scr;
	}
	return col;
}

void fragment() {
	vec3 t = normalize(MODEL_MATRIX[0].xyz);
	vec3 b = normalize(MODEL_MATRIX[1].xyz);
	vec3 n = normalize(MODEL_MATRIX[2].xyz);
	vec3 ray = -normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 f = vec2(UV.x, 1.0 - UV.y) * pane;
	vec4 h = interior_hit(ray, t, b, n, f, pane, depth);
	vec3 hp = h.yzw;
	vec3 col;
	if (h.x < 0.5) {
		col = back_wall(vec2(hp.x + seed * 3.0, hp.y));
	} else if (h.x < 1.5) {  // the floor: dark tiles, a pool of light near the glass
		float chk = mod(floor(hp.x / 0.5) + floor(hp.z / 0.5), 2.0);
		col = mix(vec3(0.03, 0.03, 0.04), vec3(0.07, 0.06, 0.08), chk) + tint * 0.12 * exp(-hp.z * 0.8);
		if (kind == 4) {
			// Polished stone: big slabs, the ceiling's light strip mirrored in it.
			vec2 sg = vec2(hp.x, hp.z) / 1.2;
			float sj = 1.0 - box(fract(sg), vec2(0.01), vec2(0.99));
			col = vec3(0.05, 0.048, 0.046) * (0.8 + 0.3 * h21(floor(sg))) * (1.0 - 0.5 * sj);
			col += mix(warm, vec3(1.0), 0.4) * 0.5 * smoothstep(0.3, 0.0, abs(hp.z - depth * 0.45));
		}
	} else if (h.x < 2.5) {  // the ceiling: a light strip running along the room
		float strip = smoothstep(0.18, 0.0, abs(hp.z - depth * 0.45));
		col = vec3(0.02) + mix(warm, vec3(1.0), 0.4) * strip * 2.2;
	} else {  // the side walls: the arcade's cabinets and the pub's shelves run on along them, dimmer; else dark panels
		if (kind == 0 || kind == 1) {
			col = back_wall(vec2(hp.z + 7.0 * step(pane.x * 0.5, hp.x), hp.y)) * 0.6;
		} else {
			float pj = 1.0 - box(fract(vec2(hp.z / 1.2, hp.y / 1.4)), vec2(0.01), vec2(0.99));
			col = warm * (0.05 + 0.05 * smoothstep(0.4, 2.4, hp.y)) * (1.0 - 0.6 * pj);
		}
	}
	col *= 1.0 / (1.0 + hp.z * 0.12);
	// The second layer, a plane `zl` into the room: what stands in front of the back wall.
	vec3 rd = vec3(dot(ray, t), dot(ray, b), max(-dot(ray, n), 1e-3));
	if (kind == 0) {
		// Players at the cabinets: dark figures against the screens, lit at their edges by them.
		float zl = depth - 0.75;
		vec2 q = f + rd.xy / rd.z * zl;
		float qx = q.x + seed * 3.0;
		float i = floor(qx / 0.95);
		float x = fract(qx / 0.95) * 0.95 - 0.475;
		float who = step(0.55, h21(vec2(i, seed + 4.0))) * step(zl, h.w + 0.01) * step(0.0, q.x) * step(q.x, pane.x);
		float sway = 0.03 * sin(TIME * 1.3 + i * 2.0);
		float head = 1.0 - smoothstep(0.1, 0.115, length(vec2(x - sway, (q.y - 1.62) * 0.85)));
		float body = box(vec2(x - sway * 0.5, q.y), vec2(-0.17, 0.0), vec2(0.17, 1.5)) * (1.0 - smoothstep(0.9, 1.5, q.y) * smoothstep(0.12, 0.17, abs(x)));
		float fig = max(head, body) * who;
		vec3 c = hue(h21(vec2(i, seed)));
		col = mix(col, vec3(0.01) + c * 0.25 * smoothstep(0.08, 0.17, abs(x - sway * 0.5)), fig);
	} else if (kind == 4) {
		// The reception desk across the middle, its front lit along the top in the territory's tint.
		float zl = depth * 0.42;
		vec2 q = f + rd.xy / rd.z * zl;
		float desk = step(zl, h.w + 0.01) * box(q, vec2(pane.x * 0.5 - 1.1, 0.0), vec2(pane.x * 0.5 + 1.1, 1.05));
		vec3 dc = vec3(0.025, 0.024, 0.026) * (0.8 + 0.2 * step(0.5, fract(q.x * 2.5))) + tint * 1.2 * step(0.97, q.y) * step(q.y, 1.02);
		col = mix(col, dc, desk);
	}
	ALBEDO = vec3(0.01);
	ROUGHNESS = 0.04;
	SPECULAR = 0.7;
	METALLIC = 0.0;
	EMISSION = col * glow;
}
