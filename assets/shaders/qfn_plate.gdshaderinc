// Her QFN-16 package drawn as a plate (lib/qfn.js svg(), the neon theme), for what avatars wear (Phase 11, Qingdoms):
// the chest badge (outfit.gdshader, tailored slot 9), the back print (outfit.gdshader, rest space) and the jetpack's
// panel (qfn_badge.gdshader). p is a point of her 200-unit drawing, y down: body 34…166, pads 12 square standing 4.4
// beyond the edge, the die paddle 68…132, the pin-1 dot north-west. Every value is set from GDScript
// (PlayerSpecimen.shader_params: the wearer's wallet, or an NPC's seed); nothing is decided here.

uniform sampler2D motif_atlas : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform int organism = -1;          // her package k (0 = ORIGO … 18); -1 = no specimen (nothing read, nothing drawn)
uniform float pad_lv[16];           // pin order 1…16: level 0–3, or -1 for a bank with no number (an unread outline)
uniform vec2 pad_at[16];            // pad centres in her drawing, pin order (PlayerSpecimen.pad_centres)
uniform int foil_bank = -1;         // a foil organism's own bank (0 north … 3 west): ruby rim and frames
uniform vec3 bank_n : source_color = vec3(0.922, 0.22, 0.62);
uniform vec3 bank_e : source_color = vec3(0.063, 0.725, 0.506);
uniform vec3 bank_s : source_color = vec3(1.0, 0.647, 0.0);
uniform vec3 bank_w : source_color = vec3(0.31, 0.675, 0.996);
uniform vec3 foil_0 : source_color = vec3(0.698, 0.51, 0.129);
uniform vec3 foil_1 : source_color = vec3(0.988, 0.949, 0.651);
uniform vec3 foil_2 : source_color = vec3(0.788, 0.588, 0.169);
uniform vec3 qfn_body0 : source_color = vec3(0.18, 0.063, 0.396);
uniform vec3 qfn_body1 : source_color = vec3(0.055, 0.02, 0.125);
uniform vec3 qfn_edge : source_color = vec3(0.039, 0.859, 0.98);
uniform vec3 qfn_pin1 : source_color = vec3(0.949, 0.78, 0.2);
uniform vec3 qfn_dim : source_color = vec3(0.451, 0.4, 0.561);
uniform vec3 qfn_pad : source_color = vec3(0.878, 0.961, 0.922);
uniform vec3 qfn_tie : source_color = vec3(0.761, 0.561, 0.161);
uniform vec3 qfn_ink : source_color = vec3(0.141, 0.141, 0.22);
uniform vec3 qfn_ruby : source_color = vec3(0.859, 0.18, 0.361);

const vec2 QFN_DIE_C = vec2(100.0, 95.0);   // her die() centre
const float QFN_MOTIF_HALF = 27.0;          // SpecimenMotif.HALF
const vec2 QFN_ATLAS = vec2(5.0, 4.0);      // SpecimenMotif.COLS, ROWS
const float QFN_FACE0 = 26.0;               // PlayerSpecimen.FACE0 / FACE1: the badge face's window
const float QFN_FACE1 = 174.0;

float qfn_rbox(vec2 p, vec2 c, vec2 h, float r) {
	vec2 q = abs(p - c) - h + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float qfn_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Coverage of a filled shape at signed distance d; px = drawing units per screen pixel.
float qfn_fill(float d, float px) {
	return clamp(0.5 - d / px, 0.0, 1.0);
}

// Coverage of a stroke w wide centred on d = 0.
float qfn_stroke(float d, float w, float px) {
	return clamp(0.5 + (0.5 * w - abs(d)) / px, 0.0, 1.0);
}

vec3 qfn_bank(int side) {
	if (side == 0) return bank_n;
	if (side == 1) return bank_e;
	if (side == 2) return bank_s;
	return bank_w;
}

// The organism's die motif (SpecimenMotif atlas), `scale` × her size, round her die centre. Explicit gradients, so it
// may be called anywhere.
float qfn_motif(vec2 p, float scale, vec2 dpx, vec2 dpy) {
	if (organism < 0) {
		return 0.0;
	}
	float span = 2.0 * QFN_MOTIF_HALF * scale;
	vec2 m = (p - QFN_DIE_C) / span + 0.5;
	if (m.x < 0.0 || m.y < 0.0 || m.x > 1.0 || m.y > 1.0) {
		return 0.0;
	}
	float k = float(organism);
	vec2 tile = vec2(mod(k, QFN_ATLAS.x), floor(k / QFN_ATLAS.x));
	vec2 g = vec2(1.0) / (span * QFN_ATLAS);
	return textureGrad(motif_atlas, (tile + m) / QFN_ATLAS, dpx * g, dpy * g).r;
}

// Her prismatic holo foil (folio 163, /Sh_HoloFoil): a thin-film hue for a view term and a place on the plate.
vec3 qfn_holo(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + t));
}

// The plate at p. mode 0: her drawing (night body, cyan rim, tie-bars, the sixteen pads, the pin-1 dot, the die paddle
// in the laminate with the organism's motif in her ink). mode 1: the back print (ours): the same body, rim, pads and
// pin-1 dot with the motif drawn large in the laminate instead of the paddle. col.a = the plate's coverage.
// Her finishes (2026-12-05): every read pad is debossed (a multiply on its upper-left inner edge); a foil organism's
// ruby rim and paddle take her prismatic holo foil inside her bounds (0.2–0.8 of the paddle's diagonal), shifting with
// `view` (dot(NORMAL, VIEW); < 0 = no view term: the foil is drawn flat). qfn_plate() is the same without a view.
void qfn_plate_v(vec2 p, vec2 dpx, vec2 dpy, int mode, float view, out vec4 col, out vec3 emit, out float metal) {
	float px = max(length(vec2(dpx.x, dpy.x)), length(vec2(dpx.y, dpy.y))) + 0.0001;
	emit = vec3(0.0);
	metal = 0.0;
	bool foil = foil_bank >= 0;
	// The moulded body: her night ground, top-left to bottom-right.
	float db = qfn_rbox(p, vec2(100.0), vec2(66.0), 9.0);
	float a = qfn_fill(db, px);
	vec3 c = mix(qfn_body0, qfn_body1, clamp((p.y - 34.0) / 132.0 * 0.85 + (p.x - 34.0) / 132.0 * 0.15, 0.0, 1.0));
	// The rim: Dysnomia cyan, her ruby for a foil organism (a little bolder than her 1.3 so it reads small).
	vec3 rc = foil ? qfn_ruby : qfn_edge;
	if (foil && view >= 0.0) {
		rc = mix(rc, qfn_holo(view * 1.7 + (p.x - p.y) / 200.0), 0.35);  // the ruby holo rim
	}
	float rim = qfn_stroke(db + 1.4, foil ? 3.2 : 2.4, px);
	c = mix(c, rc, rim);
	emit += rc * rim * 0.45;
	if (mode == 0) {
		// Tie-bars, paddle corner to body corner (the north-west one stops short of the pin-1 dot).
		float t = min(min(qfn_seg(p, vec2(46.0), vec2(69.0)), qfn_seg(p, vec2(159.0, 41.0), vec2(131.0, 69.0))),
			min(qfn_seg(p, vec2(159.0), vec2(131.0)), qfn_seg(p, vec2(41.0, 159.0), vec2(69.0, 131.0))));
		c = mix(c, qfn_tie, qfn_stroke(t, 2.4, px) * 0.6);
	}
	// The pin-1 dot, her HASP yellow.
	float pin1 = qfn_fill(length(p - vec2(41.5)) - 3.2, px);
	c = mix(c, qfn_pin1, pin1);
	emit += qfn_pin1 * pin1 * 0.7;
	// The sixteen pads in her pin order, lit by level; a bank with no number shows outlines only.
	for (int i = 0; i < 16; i++) {
		vec2 at = pad_at[i];
		if (abs(p.x - at.x) > 8.0 + px || abs(p.y - at.y) > 8.0 + px) {
			continue;
		}
		int side = i / 4;
		vec3 bc = qfn_bank(side);
		float lv = pad_lv[i];
		float dp = qfn_rbox(p, at, vec2(6.0), 1.5);
		if (lv < 0.0) {
			float o = qfn_stroke(dp + 0.7, 1.4, px);
			c = mix(c, qfn_dim, o);
			a = max(a, o);
		} else {
			float f = qfn_fill(dp, px);
			c = mix(c, mix(qfn_pad, bc, 0.22 + 0.26 * lv), f);
			// Debossed (her Mylar, multiply): the pressed pad's upper-left inner edge in shadow.
			float inner = qfn_stroke(dp + 1.3, 1.5, px) * f;
			float lit_dir = clamp(dot(normalize(p - at + vec2(0.001)), vec2(-0.7071, -0.7071)), 0.0, 1.0);
			c *= 1.0 - 0.38 * inner * lit_dir;
			bool mine = side == foil_bank;
			float s = qfn_stroke(dp + 0.6, mine ? 2.0 : 1.2, px);
			c = mix(c, mine ? qfn_ruby : bc, s);
			emit += bc * f * (0.06 + 0.2 * lv);
			a = max(a, f);
		}
	}
	if (mode == 0) {
		// Pin 0, the exposed die paddle: her foil sweep for the laminate, the motif in her ink.
		float dd = qfn_rbox(p, vec2(100.0), vec2(32.0), 4.0);
		float f = qfn_fill(dd, px);
		if (organism >= 0) {
			float u = clamp((p.x + p.y - 136.0) / 128.0, 0.0, 1.0);
			vec3 fc = u < 0.5 ? mix(foil_0, foil_1, u * 2.0) : mix(foil_1, foil_2, (u - 0.5) * 2.0);
			if (foil && view >= 0.0) {
				// her prismatic holo foil, inside its bounds (0.2–0.8 of the diagonal)
				float hb = smoothstep(0.2, 0.26, u) * (1.0 - smoothstep(0.74, 0.8, u));
				fc = mix(fc, qfn_holo(view * 1.7 + u * 1.3), 0.55 * hb);
			}
			c = mix(c, fc, f);
			float m = qfn_motif(p, 1.0, dpx, dpy) * f;
			c = mix(c, qfn_ink, m);
			// Half metal, with a faint glow of its foil: a fully metallic paddle reflects a night sky as black.
			metal = 0.55 * f * (1.0 - m);
			emit += fc * f * (1.0 - m) * 0.15;
		} else {
			c = mix(c, qfn_dim, qfn_stroke(dd, 1.4, px));
		}
	} else {
		// The back print: the motif filling the body, in the laminate's light stop.
		float m = qfn_motif(p, 2.1, dpx, dpy) * a;
		vec3 fc = mix(foil_2, foil_1, 0.55);
		c = mix(c, fc, m);
		metal = 0.6 * m;
		emit += fc * m * 0.3;
	}
	col = vec4(c, a);
}

// The plate at p, without the view-dependent finish (callers that have no view term).
void qfn_plate(vec2 p, vec2 dpx, vec2 dpy, int mode, out vec4 col, out vec3 emit, out float metal) {
	qfn_plate_v(p, dpx, dpy, mode, -1.0, col, emit, metal);
}
