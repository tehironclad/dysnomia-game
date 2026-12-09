// A skyline tower's facade (redrawn 2026-12-06: the towers were flat boxes): a curtain wall of glass set 0.2 m back
// between dark mullions and a spandrel at each slab (the reveals drawn where the view ray meets them, so the wall has
// depth), the chamfered corners dark with one hairline of light, an accent line every fifth floor. Behind each lit pane
// there is a room (interior mapping, interior.gdshaderinc: a floor, a ceiling panel, walls, its own lamp colour, a desk
// and screen a metre in, someone at some of them, blinds part way down in some), so the city has depth from every
// angle; dark panes reflect the sky, each a little differently. How many rooms are lit follows
// the territory's energy (its Epibar total); which ones is a fixed hash of the window, the same for everyone; fewer by
// day (DeepFieldSky's night). A band of light climbs the tower on each new block; it flashes when the tower grows.
// Etched in the glass one floor above the podium, on the face toward the Core (WP 15.6, TowerEtch): the floor count and
// the block of the wallet's latest Su here, as lit seven-segment numerals from `etch` (codes, TowerEtch.GLYPHS).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://assets/shaders/interior.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.5, 0.8, 1.0);
uniform float energy = 0.5;       // 0..1 (Development.energy_of)
uniform float seed = 0.0;
uniform float flash = 0.0;        // the tower just grew
uniform float pulse = -1.0;       // a new block: a band climbing the tower (0..1 of its height; < 0 none)
uniform float tower_h = 10.0;     // the tower's height (m)
uniform float night = 1.0;        // 0 by day, 1 by night
uniform float base_y = 0.0;       // the tower's foot (world y)
uniform bool glass_corners = false; // a wide chamfer (an octagon) is curtain wall too, not a dark corner
uniform float chamfer_k = 0.07;     // TowerMesh.prism's chamfer (of the unit width)
uniform int etch[20];               // TowerEtch.codes_of: one seven-segment code a character (0 = a space)
uniform int etch_n = 0;             // characters in use (0: nothing etched)
uniform float open_below = -1.0;     // WP 19.2: while its interior stands, the skin under this height (m above the foot) is not drawn (the lobby's real walls are)
uniform bool open_caps = false;      // …nor the sections' flat tops and bottoms (the cornice rings cover them; the storeys go on up through)

const float CW = 1.5;   // a window's width (m)
const float FH = 3.0;   // a floor (m)

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 onrm;
varying vec3 opos;
varying float wscale;   // the section's width in metres (its x/z scale)

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Distance (m) from p to the segment a–b, minus half its stroke.
float seg_d(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - w;
}

// One seven-segment character: p in metres from its box's lower-left, box `sz`; 1 on a stroke, 0 off it.
float glyph7(vec2 p, vec2 sz, int m) {
	float w = sz.x * 0.09;
	if (m == 6) p.x += sz.x * 0.36;  // a "1" stands in the middle of its box, not at its right edge
	vec2 tl = vec2(0.14, 0.93) * sz, tr = vec2(0.86, 0.93) * sz;
	vec2 ml = vec2(0.14, 0.5) * sz, mr = vec2(0.86, 0.5) * sz;
	vec2 bl = vec2(0.14, 0.07) * sz, br = vec2(0.86, 0.07) * sz;
	float d = 1e3;
	if ((m & 1) != 0) d = min(d, seg_d(p, tl, tr, w));
	if ((m & 2) != 0) d = min(d, seg_d(p, tr, mr, w));
	if ((m & 4) != 0) d = min(d, seg_d(p, mr, br, w));
	if ((m & 8) != 0) d = min(d, seg_d(p, bl, br, w));
	if ((m & 16) != 0) d = min(d, seg_d(p, ml, bl, w));
	if ((m & 32) != 0) d = min(d, seg_d(p, tl, ml, w));
	if ((m & 64) != 0) d = min(d, seg_d(p, ml, mr, w));
	if ((m & 128) != 0) d = min(d, length(p - vec2(0.5, 0.07) * sz) - w * 1.3);
	return 1.0 - smoothstep(0.0, max(fwidth(d), 0.004), d);
}

// The etched line across a face `face_w` wide, the character at `x` (m from the face's left as you look at it).
float etched(float x, float y, float face_w) {
	if (etch_n <= 0) return 0.0;
	float pitch = min(0.5, face_w * 0.9 / float(etch_n));
	vec2 sz = vec2(pitch * 0.78, pitch * 1.45);
	float x0 = (face_w - pitch * float(etch_n)) * 0.5;
	float k = floor((x - x0) / pitch);
	if (k < 0.0 || k >= float(etch_n) || y < 0.0 || y > sz.y) return 0.0;
	int code = etch[int(k)];
	if (code == 0) return 0.0;
	return glyph7(vec2(x - x0 - k * pitch - pitch * 0.11, y), sz, code);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	onrm = NORMAL;
	opos = VERTEX;
	wscale = length(MODEL_MATRIX[0].xyz);
}

// A lit room behind a pane: `pf` the point on the glass (m from the pane's lower-left), `rd` the view ray in the pane's
// frame (x along, y up, z in). A desk and its screen stand a metre in (a second plane), blinds hang in some rooms.
vec3 room(vec3 rd, vec2 pf, vec2 pane, vec2 cell, float r) {
	vec4 h = interior_hit(rd, vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, -1.0), pf, pane, 3.2);
	vec3 lamp = vec3(1.0, 0.68, 0.38);
	lamp = mix(lamp, vec3(0.82, 0.88, 1.0), step(0.7, r));
	lamp = mix(lamp, vec3(0.3, 0.5, 1.0), step(0.92, r));
	lamp *= 0.75 + 0.6 * h21(cell * 2.3 + seed);
	vec3 c;
	if (h.x < 0.5) {  // the back wall, brightest under the ceiling light, a picture or a shelf
		c = lamp * (0.16 + 0.22 * smoothstep(0.6, 2.4, h.z));
		float pic = step(abs(h.y - pane.x * (0.3 + 0.4 * h21(cell + 9.0))), 0.28) * step(abs(h.z - 1.55), 0.22) * step(0.5, h21(cell * 4.1));
		c = mix(c, lamp * 0.05 + vec3(0.02, 0.03, 0.05), pic);
	} else if (h.x < 1.5) {  // the floor: dark, the light's pool on it
		c = lamp * (0.05 + 0.08 * exp(-pow(h.w - 1.6, 2.0)));
	} else if (h.x < 2.5) {  // the ceiling: a panel light down the middle of the room
		c = lamp * 0.05 + mix(lamp, vec3(1.0), 0.5) * 1.3 * step(abs(h.w - 1.6), 0.5) * step(abs(h.y - pane.x * 0.5), 0.35);
	} else {  // the side walls, falling off
		c = lamp * 0.1 * (1.0 - 0.5 * smoothstep(0.0, 3.0, h.w));
	}
	c *= 1.0 / (1.0 + h.w * 0.16);
	// The desk a metre in: its dark front, a screen on it in some rooms; someone sits at it in fewer.
	float zt = 1.1 / max(rd.z, 1e-3);
	vec2 d = pf + rd.xy * zt;
	float desk_on = step(0.35, h21(cell * 5.3 + seed));
	float dx = d.x - pane.x * (0.25 + 0.5 * h21(cell * 6.1));
	if (desk_on > 0.5 && h.w > 1.1 && d.y > 0.0 && d.y < 0.78 && abs(dx) < 0.55) {
		c = lamp * 0.03 + vec3(0.008);
	} else if (desk_on > 0.5 && h.w > 1.1 && d.y > 0.82 && d.y < 1.18 && abs(dx - 0.1) < 0.24 && h21(cell * 7.7) > 0.4) {
		c = mix(vec3(0.35, 0.55, 1.0), vec3(0.9, 0.95, 1.0), step(0.7, h21(cell * 8.3))) * (0.55 + 0.1 * sin(TIME * 0.7 + r * 9.0));
	} else if (desk_on > 0.5 && h.w > 1.1 && h21(cell * 3.1) > 0.7 && length(vec2(dx + 0.15, (d.y - 1.25) * 0.8)) < 0.13) {
		c = lamp * 0.02;  // a head
	} else if (desk_on > 0.5 && h.w > 1.1 && h21(cell * 3.1) > 0.7 && abs(dx + 0.15) < 0.2 && d.y > 0.6 && d.y < 1.12) {
		c = lamp * 0.02;  // shoulders
	}
	// Blinds: lowered part way in some rooms, lit through, their slats.
	float bl = step(0.55, h21(cell * 9.7 + seed)) * pane.y * (1.0 - 0.75 * h21(cell * 11.3));
	if (pf.y > pane.y - bl) {
		// Lit from behind: the slats glow dimly, their gaps darker, brighter toward the room's light.
		float slat = smoothstep(0.3, 0.5, abs(fract(pf.y / 0.05) - 0.5));
		c = lamp * (0.06 + 0.1 * slat) * (0.7 + 0.6 * exp(-pow(pf.x / pane.x - 0.5, 2.0) * 6.0));
	}
	return c;
}

void fragment() {
	vec3 n = normalize(wnrm);
	float v = wpos.y - base_y;
	bool roof = n.y > 0.6;
	bool under = n.y < -0.6;
	if (v < open_below || (open_caps && (roof || under))) {
		discard;
	}
	bool chamfer = !glass_corners && abs(onrm.x) > 0.3 && abs(onrm.z) > 0.3;
	vec3 em = vec3(0.0);
	vec3 alb = vec3(0.04, 0.045, 0.06);
	float rough = 0.4;
	float metal = 0.7;
	if (roof || under) {
		alb = vec3(0.05, 0.05, 0.06);
		rough = 0.8;
	} else if (chamfer) {
		// The corners: dark anodised metal, one hairline of light down the middle (her rim, ours at tower scale).
		vec3 ct = normalize(vec3(-onrm.z, 0.0, onrm.x));
		float s = abs(dot(opos, ct));
		float line = 1.0 - smoothstep(0.004, 0.008, s);
		alb = vec3(0.035, 0.037, 0.045);
		rough = 0.35;
		metal = 0.8;
		em = mix(tint, vec3(1.0), 0.3) * line * (0.08 + 0.55 * night);
	} else {
		vec3 tng = normalize(vec3(-n.z, 0.0, n.x));
		vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		// The view ray into the building in the facade's frame (x along, y up, z in).
		vec3 rd = vec3(dot(-view_w, tng), -view_w.y, max(dot(view_w, n), 1e-3));
		// Whole panes on every face: the face's width (object space → metres) shared out into panes near CW wide.
		vec3 on = normalize(onrm);
		bool diag = abs(on.x) > 0.3 && abs(on.z) > 0.3;
		float face_o = diag ? chamfer_k * 1.41421 : 1.0 - 2.0 * chamfer_k;
		float face_w = face_o * wscale;
		float panes = max(1.0, floor(face_w / CW + 0.5));
		float cw = face_w / panes;
		float u = (dot(opos.xz, vec2(-on.z, on.x)) + face_o * 0.5) * wscale;
		float face_id = floor(atan(on.z, on.x) * 1.27324 + 4.5);
		vec2 cell = vec2(floor(u / cw) + face_id * 17.0, floor(v / FH));
		vec2 f = vec2(fract(u / cw) * cw, fract(v / FH) * FH);
		// The frame: mullions 0.12 m, the spandrel at each slab 0.55 m; the glass sits 0.2 m back.
		vec2 lo = vec2(0.06, 0.55);
		vec2 hi = vec2(cw - 0.06, FH);
		bool frame = f.x < lo.x || f.x > hi.x || f.y < lo.y;
		float fres = pow(1.0 - clamp(dot(n, view_w), 0.0, 1.0), 4.0);
		if (frame) {
			if (f.y < lo.y && f.x > lo.x && f.x < hi.x) {
				// The spandrel: a dark panel, a fine accent line along its top on every fifth floor.
				alb = vec3(0.045, 0.048, 0.058);
				rough = 0.3;
				metal = 0.75;
				float top = step(lo.y - 0.05, f.y);
				float accent_floor = step(4.5, mod(cell.y + 2.0, 5.0));
				em = mix(tint, vec3(1.0), 0.2) * top * (0.03 + 0.5 * accent_floor) * (0.3 + 0.7 * night);
			} else {
				alb = vec3(0.05, 0.052, 0.06);
				rough = 0.4;
				metal = 0.7;
			}
		} else {
			// Where the ray meets the recessed glass; short of it, the reveal (the mullion's or the sill's side).
			float rec = 0.2;
			vec2 g = f + rd.xy / rd.z * rec;
			if (g.x < lo.x || g.x > hi.x || g.y < lo.y || g.y > hi.y) {
				alb = vec3(0.03, 0.032, 0.04);
				rough = 0.5;
				metal = 0.6;
				em = vec3(0.0);
			} else {
				vec2 pane = hi - lo;
				vec2 pf = g - lo;
				alb = vec3(0.004, 0.006, 0.012);
				rough = 0.03 + 0.04 * h21(cell * 1.9 + seed);
				metal = 0.9;
				// No pane is perfectly flat: each catches the sky a little differently.
				float tilt = h21(cell * 3.7 + seed) - 0.5;
				vec3 sky = mix(vec3(0.006, 0.009, 0.022), vec3(0.04, 0.055, 0.11) + tint * 0.04, clamp(fres + pf.y * 0.06 + tilt * 0.25, 0.0, 1.0));
				em = sky * (0.5 + 0.5 * night);
				float lit = step(h21(cell + seed * 1.37), (0.06 + energy * 0.4) * (0.3 + 0.7 * night));
				// Some floors work late: lit end to end (a fixed hash of the floor, more of them with the energy).
				lit = max(lit, step(h21(vec2(cell.y, seed * 2.1)), (0.04 + energy * 0.16) * night));
				if (lit > 0.5) {
					float r = h21(cell * 1.7 + seed);
					em = room(rd, pf, pane, cell, r) * (0.9 + 0.25 * r) * (1.0 - fres * 0.7) + em * (0.3 + fres);
				}
			}
		}
	}
	// The etch (TowerEtch): the face toward the Core (−Z), one floor above the podium, across glass and frame alike.
	if (etch_n > 0 && !roof && !under && !chamfer && normalize(onrm).z < -0.9) {
		float face_w = (1.0 - 2.0 * chamfer_k) * wscale;
		float x = face_w * 0.5 - opos.x * wscale;  // from the left as you face it (its +X runs to your left)
		float e = etched(x, v - (FH + 0.95), face_w);
		vec3 ink = mix(tint, vec3(1.0), 0.55);
		em = mix(em, ink * (0.55 + 0.9 * night), e);
		alb = mix(alb, vec3(0.2), e * 0.5);
	}
	em += tint * flash * 1.5;
	if (pulse >= 0.0 && !roof) {
		float band = exp(-pow((v / max(tower_h, 1.0) - pulse) * 14.0, 2.0));
		em += tint * band * 0.9;
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = em;
}
