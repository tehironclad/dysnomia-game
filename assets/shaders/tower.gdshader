// A skyline tower's facade (redrawn 2026-12-06: the towers were flat boxes): a curtain wall of floor-to-ceiling glass
// between thin mullions and a spandrel band at each floor slab, the chamfered corners lit as LED strips in the territory's
// tint. Behind each lit pane there is a room (interior mapping, interior.gdshaderinc: a floor, a ceiling light, walls, its
// own lamp colour), so the city has depth from every angle; dark panes reflect the sky. How many rooms are lit follows
// the territory's energy (its Epibar total); which ones is a fixed hash of the window, the same for everyone; fewer by
// day (DeepFieldSky's night). A band of light climbs the tower on each new block; it flashes when the tower grows.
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

const float CW = 1.5;   // a window's width (m)
const float FH = 3.0;   // a floor (m)

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 onrm;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	onrm = NORMAL;
}

void fragment() {
	vec3 n = normalize(wnrm);
	float v = wpos.y - base_y;
	bool roof = n.y > 0.6;
	bool under = n.y < -0.6;
	bool chamfer = abs(onrm.x) > 0.3 && abs(onrm.z) > 0.3;
	vec3 em = vec3(0.0);
	vec3 alb = vec3(0.04, 0.045, 0.06);
	float rough = 0.4;
	float metal = 0.7;
	if (roof || under) {
		alb = vec3(0.05, 0.05, 0.06);
		rough = 0.8;
	} else if (chamfer) {
		// The corners: dark metal with one thin LED line down the middle, a seam at each floor.
		float seam = 1.0 - step(0.06, fract(v / FH));
		alb = vec3(0.12, 0.125, 0.14);
		rough = 0.3;
		metal = 0.9;
		vec3 led = mix(tint, vec3(1.0), 0.55);
		em = led * (0.12 + 0.35 * night) * (1.0 - seam * 0.9);
	} else {
		vec3 tng = normalize(vec3(-n.z, 0.0, n.x));
		float u = dot(wpos, tng);
		vec2 cell = vec2(floor(u / CW), floor(v / FH));
		vec2 f = vec2(fract(u / CW), fract(v / FH));
		float mullion = 1.0 - step(0.05, f.x) * step(f.x, 0.95);
		float spandrel = 1.0 - step(0.17, f.y);
		float glass = (1.0 - mullion) * (1.0 - spandrel);
		// A real city at night: at most about half the rooms lit (2026-12-06: ~90 % lit read as cream boxes from afar).
		float lit = step(h21(cell + seed * 1.37), (0.08 + energy * 0.42) * (0.3 + 0.7 * night));
		vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float fres = pow(1.0 - clamp(dot(n, view_w), 0.0, 1.0), 4.0);
		if (glass > 0.5) {
			// Dark blue glass: the night sky in it, brighter toward a grazing angle and up the facade.
			alb = vec3(0.004, 0.008, 0.016);
			rough = 0.04;
			metal = 0.95;
			vec3 sky = mix(vec3(0.008, 0.012, 0.03), vec3(0.05, 0.07, 0.14) + tint * 0.05, clamp(fres + f.y * 0.15, 0.0, 1.0));
			em = sky * (0.6 + 0.4 * night);
			if (lit > 0.5) {
				// A lit room behind the pane.
				vec2 pf = vec2((f.x - 0.05) / 0.9 * CW * 0.9, (f.y - 0.17) / 0.83 * FH * 0.83);
				vec4 h = interior_hit(-view_w, tng, vec3(0.0, 1.0, 0.0), n, pf, vec2(CW * 0.9, FH * 0.83), 3.0);
				float r = h21(cell * 1.7 + seed);
				// Each room its own light: warm lamps mostly, some cool white, a few the blue of a screen.
				vec3 lamp = vec3(1.0, 0.72, 0.42);
				lamp = mix(lamp, vec3(0.78, 0.86, 1.0), step(0.6, r));
				lamp = mix(lamp, vec3(0.25, 0.45, 1.0), step(0.86, r));
				lamp *= 0.55 + 0.6 * h21(cell * 2.3 + seed);
				vec3 c;
				if (h.x < 0.5) {
					c = lamp * (0.2 + 0.18 * h21(cell + 5.0));
					c *= 1.0 - 0.6 * step(0.8, h21(cell * 3.1)) * step(abs(h.y - CW * 0.45 - 0.2 * sin(TIME * 0.2 + r * 6.0)), 0.18) * step(h.z, 1.7);  // someone at the back
				} else if (h.x < 1.5) {
					c = lamp * 0.08;
				} else if (h.x < 2.5) {
					c = lamp * (0.12 + 1.1 * smoothstep(0.3, 0.0, abs(h.w - 1.2)));
				} else {
					c = lamp * 0.2;
				}
				c *= 1.0 / (1.0 + h.w * 0.18);
				em = c * (0.85 + 0.3 * r) * (1.0 - fres * 0.6) + em * fres;
			}
		} else if (spandrel > 0.5) {
			alb = vec3(0.06, 0.065, 0.08);
			rough = 0.35;
			float top_line = step(0.14, f.y) * step(f.y, 0.17);
			float accent_floor = step(0.5, fract(cell.y / 5.0 + 0.1));
			em = tint * top_line * (0.25 + 0.6 * accent_floor) * (0.4 + 0.6 * night);
		} else {
			alb = vec3(0.22, 0.23, 0.26);
			rough = 0.25;
			metal = 0.9;
			em = tint * 0.03 * night;
		}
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
