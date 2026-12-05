shader_type spatial;
render_mode cull_back;
// Her QFN mascot as a character (ChipCreature): one skinned mesh whose parts say what they are in UV2 (x = part, y = a
// pin index for the lit tips). The top is her mascot's face on the peach-tan mould, the underside her plate
// (qfn_plate), the pins her laminate with tips lit by level in their bank colour. Every value is the wearer's
// (PlayerSpecimen.shader_params + ChipCreature.apply); nothing is decided here.

#include "res://assets/shaders/qfn_plate.gdshaderinc"

uniform vec3 col_mould : source_color = vec3(0.914, 0.706, 0.561);
uniform vec3 col_metal : source_color = vec3(0.788, 0.588, 0.169);
uniform vec3 col_cheek : source_color = vec3(0.957, 0.549, 0.714);
uniform float eyes = 0.0;         // 0: her closed ^ ^ (at rest); 1: open (on the move)
uniform float blink_phase = 0.0;
uniform float grey = 0.0;

const float FACE0 = 30.0;         // ChipCreature.FACE0 / FACE1: the window of her drawing a face shows
const float FACE1 = 170.0;
const vec3 INK = vec3(0.16, 0.1, 0.16);

varying flat float v_part;
varying flat float v_param;

void vertex() {
	v_part = UV2.x;
	v_param = UV2.y;
}

// The top (the face side), her units, x to the viewer's right, y down. The package's top is her plate seen from the
// other side, so its pin-1 dot sits top right.
void chip_top(vec2 p, vec2 dpx, vec2 dpy, out vec4 col, out vec3 emit, out float metal) {
	float px = max(length(vec2(dpx.x, dpy.x)), length(vec2(dpx.y, dpy.y))) + 0.0001;
	emit = vec3(0.0);
	metal = 0.0;
	float db = qfn_rbox(p, vec2(100.0), vec2(66.0), 9.0);
	float a = qfn_fill(db, px);
	vec3 c = col_mould * mix(1.08, 0.86, clamp((p.y - 34.0) / 132.0, 0.0, 1.0));
	c = mix(c, col_mould * 0.72, qfn_stroke(db + 1.6, 2.4, px) * 0.6);
	// A foil organism's own rim, her ruby.
	if (foil_bank >= 0) {
		float r = qfn_stroke(db + 1.6, 2.6, px);
		c = mix(c, qfn_ruby, r);
		emit += qfn_ruby * r * 0.3;
	}
	float pin1 = qfn_fill(length(p - vec2(158.5, 41.5)) - 3.6, px);
	c = mix(c, qfn_pin1, pin1);
	emit += qfn_pin1 * pin1 * 0.5;
	// The eyes: her closed ^ ^ at rest; open (an oval with a highlight) on the move, with a blink.
	float bl = step(0.955, fract(TIME * 0.21 + blink_phase));
	float open = clamp(eyes, 0.0, 1.0) * (1.0 - bl);
	float e = 0.0;
	float hl = 0.0;
	for (int s = 0; s < 2; s++) {
		vec2 ec = vec2(s == 0 ? 79.0 : 121.0, 78.0);
		float d1 = min(qfn_seg(p, ec + vec2(-8.5, 4.5), ec + vec2(0.0, -4.0)), qfn_seg(p, ec + vec2(0.0, -4.0), ec + vec2(8.5, 4.5)));
		float closed = qfn_stroke(d1, 3.6, px);
		vec2 q = (p - ec) / vec2(6.5, 8.5);
		float o = qfn_fill((length(q) - 1.0) * 6.5, px);
		e = max(e, mix(closed, o, open));
		hl = max(hl, qfn_fill(length(p - ec - vec2(2.2, -3.2)) - 2.2, px) * open);
	}
	c = mix(c, INK, e);
	c = mix(c, vec3(1.0), hl);
	// Pink cheeks.
	for (int s = 0; s < 2; s++) {
		vec2 cc = vec2(s == 0 ? 61.0 : 139.0, 94.0);
		float d = (length((p - cc) / vec2(11.0, 6.5)) - 1.0) * 6.5;
		float f = qfn_fill(d, px * 2.5) * 0.8;
		c = mix(c, col_cheek, f);
		emit += col_cheek * f * 0.06;
	}
	// A small smile.
	vec2 mc = vec2(100.0, 88.0);
	float dm = abs(length(p - mc) - 6.0);
	float smile = qfn_stroke(dm, 2.8, px) * step(mc.y + 1.5, p.y);
	c = mix(c, INK, smile);
	// The marking: the organism's die on a little paddle of the laminate, under the face (her die(), smaller).
	vec2 dc = vec2(100.0, 133.0);
	float dd = qfn_rbox(p, dc, vec2(16.0), 3.0);
	float f = qfn_fill(dd, px);
	if (organism >= 0) {
		float u = clamp((p.x + p.y - (dc.x + dc.y - 32.0)) / 64.0, 0.0, 1.0);
		vec3 fc = u < 0.5 ? mix(foil_0, foil_1, u * 2.0) : mix(foil_1, foil_2, (u - 0.5) * 2.0);
		c = mix(c, fc, f);
		float m = qfn_motif(p - (dc - QFN_DIE_C), 0.56, dpx, dpy) * f;
		c = mix(c, qfn_ink, m);
		metal = 0.5 * f * (1.0 - m);
		emit += fc * f * (1.0 - m) * 0.12;
	} else {
		c = mix(c, col_mould * 0.62, qfn_stroke(dd, 1.6, px));
	}
	col = vec4(c, a);
}

void fragment() {
	int part = int(v_part + 0.5);
	vec3 c = col_mould * 0.8;
	vec3 em = vec3(0.0);
	float met = 0.0;
	float rough = 0.62;
	float spec = 0.4;
	if (part == 1 || part == 2) {
		vec2 fp = vec2(FACE0) + UV * (FACE1 - FACE0);
		vec4 pc;
		float pm;
		if (part == 1) {
			chip_top(fp, dFdx(fp), dFdy(fp), pc, em, pm);
		} else {
			qfn_plate_v(fp, dFdx(fp), dFdy(fp), 0, clamp(dot(NORMAL, VIEW), 0.0, 1.0), pc, em, pm);
		}
		// Outside the moulded body: the laminate's frame.
		c = mix(col_metal, pc.rgb, pc.a);
		met = mix(0.8, pm, pc.a);
		rough = mix(0.34, mix(0.6, 0.4, pm), pc.a);
		em += col_metal * (1.0 - pc.a) * 0.05;
		// A faint glow of its own, so a package reads at night (her night body is near black).
		em += pc.rgb * pc.a * (part == 2 ? 0.22 : 0.06);
	} else if (part == 0) {
		c = col_mould * (v_param > 0.5 ? 0.5 : 0.78);
		em = c * 0.05;
	} else if (part == 3) {
		c = col_metal;
		met = 0.78;
		rough = 0.32;
		spec = 0.5;
		em = col_metal * 0.05;
	} else {
		int i = int(v_param + 0.5);
		float lv = -1.0;
		for (int k = 0; k < 16; k++) {
			if (k == i) {
				lv = pad_lv[k];
			}
		}
		int side = i / 4;
		vec3 bc = qfn_bank(side);
		if (lv < 0.0) {
			c = mix(col_metal, qfn_dim, 0.7);
			met = 0.4;
			rough = 0.5;
		} else {
			c = mix(qfn_pad, bc, 0.4 + 0.18 * lv);
			if (side == foil_bank) {
				c = mix(c, qfn_ruby, 0.35);
			}
			em = bc * (0.12 + 0.3 * lv);
			met = 0.2;
			rough = 0.35;
		}
	}
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(lum, lum, lum * 1.05), grey);
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em * (1.0 - grey);
}
