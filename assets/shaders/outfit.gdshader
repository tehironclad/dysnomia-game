shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Outfits (Outfits / OutfitTailor). The Quaternius garment atlases are
// re-coloured from a mask (tools/outfit_masks.gd): R light cloth, G leather,
// B metal, A fabric detail ÷ 2. Per-vertex COLOR says which part a vertex
// belongs to: r = below the waist, g = footwear, b = accent piece (hood,
// pauldrons). Tailored pieces (textured = false) carry a slot index in
// COLOR.r × 15 instead: 0 main, 1 light, 2 bottom, 3 leather, 4 boots,
// 5 metal, 6 accent, 7 skin, 8 trim (glows), 9 the chest badge's face
// (UV 0–1 over it), 10 the badge's edge.
//
// The specimen (Phase 11, PlayerSpecimen.shader_params): CUSTOM0 holds every
// vertex's rest position (xyz) and rest normal z (w), so prints stay on the
// cloth while it moves. The wearer's package is the chest badge (qfn_plate,
// her drawing), the back print (her package with the motif large: ours), four
// stripes round each upper arm in her bank colours lit by each bank's mean pin
// level (ours), and the trims in her bank colours. The metal is the laminate.

#include "res://assets/shaders/qfn_plate.gdshaderinc"

uniform bool textured = true;
uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap;
uniform vec3 col_main : source_color = vec3(0.2);
uniform vec3 col_light : source_color = vec3(0.8);
uniform vec3 col_bottom : source_color = vec3(0.15);
uniform vec3 col_leather : source_color = vec3(0.1);
uniform vec3 col_boots : source_color = vec3(0.05);
uniform vec3 col_metal : source_color = vec3(0.6);
uniform vec3 col_accent : source_color = vec3(0.5);
uniform vec3 col_skin : source_color = vec3(0.7, 0.5, 0.4);
uniform vec3 col_trim : source_color = vec3(0.45, 0.85, 1.0);
uniform float trim_energy = 1.8;
uniform float grey = 0.0;
// The specimen's cloth prints (off: the outfit as it was, and the badge shows an unread package).
uniform bool spec_on = false;
uniform vec4 bank_lv = vec4(-1.0);                      // mean pin level per bank, north east south west (-1: no number)
uniform vec4 back_print = vec4(0.0, 1.29, 0.13, -0.04); // rest space: centre x, centre y, half size, prints behind this z
uniform vec4 arm_band = vec4(0.19, 0.44, 1.455, -0.07); // rest space: shoulder x, elbow x, arm y, arm z
const float STRIPE_AT = 0.05;   // metres from the shoulder joint to the first stripe
const float STRIPE_W = 0.013;
const float STRIPE_GAP = 0.005;

varying vec4 rest;

void vertex() {
	rest = CUSTOM0;
}

vec3 slot_color(int s) {
	if (s == 0) return col_main;
	if (s == 1) return col_light;
	if (s == 2) return col_bottom;
	if (s == 3) return col_leather;
	if (s == 4) return col_boots;
	if (s == 5) return col_metal;
	if (s == 6) return col_accent;
	if (s == 7) return col_skin;
	return col_trim;
}

void fragment() {
	// Derivatives first, in uniform control flow: the back print and the badge face in her drawing's units.
	vec2 bq = vec2(back_print.x - rest.x, back_print.y - rest.y) / max(back_print.z, 0.001);
	vec2 bp = vec2(100.0) + bq * (0.5 * (QFN_FACE1 - QFN_FACE0));
	vec2 bdx = dFdx(bp);
	vec2 bdy = dFdy(bp);
	vec2 fp = vec2(QFN_FACE0) + UV * (QFN_FACE1 - QFN_FACE0);
	vec2 fdx = dFdx(fp);
	vec2 fdy = dFdy(fp);
	float ax = abs(rest.x);
	float aw = fwidth(ax) + 0.0002;
	vec3 c;
	float rough = 0.75;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float spec = 0.5;
	float printable = 0.0;  // how much of this fragment is cloth a print may go on
	int s = -1;
	if (textured) {
		vec4 m = texture(mask_tex, UV);
		vec3 orm = texture(orm_tex, UV).rgb;
		float lower = COLOR.r;
		float boots = COLOR.g;
		float accent = COLOR.b;
		vec3 cloth = mix(mix(col_main, col_bottom, lower), col_accent, accent);
		vec3 light = mix(mix(col_light, col_bottom * 1.15, lower), col_accent * 1.2, accent);
		float cl = clamp(1.0 - m.r - m.g - m.b, 0.0, 1.0);
		c = cloth * cl + light * m.r + col_leather * m.g + col_metal * m.b;
		vec3 shoe = mix(col_boots, col_boots * 1.35 + 0.02, m.r);
		c = mix(c, shoe, boots * (1.0 - m.b));
		float detail = m.a * 2.0;
		float shade = clamp(mix(1.0, detail, 0.8), 0.25, 1.8) * mix(1.0, orm.r, 0.6);
		c *= shade;
		rough = orm.g;
		metal = orm.b * 0.85;
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		printable = clamp(cl + m.r, 0.0, 1.0) * (1.0 - boots);
	} else {
		s = int(round(COLOR.r * 15.0));
		c = slot_color(s);
		// Match the textured cloth, which carries its own fold shading and AO.
		if (s <= 6 && s != 5) c *= 0.72;
		if (s == 5) { metal = 0.8; rough = 0.35; }
		if (s == 8) {
			if (spec_on) {
				// Her bank colours round the band, a quarter each, lit by the bank's mean level.
				int side = int(floor(fract(UV.x) * 4.0));
				float lv = bank_lv[side];
				vec3 bc = lv < 0.0 ? qfn_dim * 0.6 : qfn_bank(side) * (0.35 + 0.65 * lv / 3.0);
				c = bc;
				emit += bc * trim_energy * (lv < 0.0 ? 0.15 : 0.6);
			} else {
				emit += col_trim * trim_energy;
			}
		}
		if (s == 0 || s == 1 || s == 2 || s == 6) printable = 1.0;
	}
	if (s == 9) {
		// The chest badge: her package on a plate of its laminate.
		vec4 pc;
		vec3 pe;
		float pm;
		qfn_plate_v(fp, fdx, fdy, 0, clamp(dot(NORMAL, VIEW), 0.0, 1.0), pc, pe, pm);
		c = mix(col_metal, pc.rgb, pc.a);
		metal = mix(0.85, pm, pc.a);
		// Enamel (matte, little specular) on a plate of the laminate (shiny).
		rough = mix(0.38, mix(0.72, 0.4, pm), pc.a);
		spec = mix(0.5, mix(0.2, 0.5, pm), pc.a);
		emit += pe;
	} else if (s == 10) {
		c = col_metal;
		metal = 0.85;
		rough = 0.3;
	} else if (spec_on && printable > 0.0) {
		// The back print: between the shoulder blades, on whatever faces back there.
		if (rest.w < -0.25 && rest.z < back_print.w && max(abs(bq.x), abs(bq.y)) < 1.0) {
			vec4 pc;
			vec3 pe;
			float pm;
			qfn_plate(bp, bdx, bdy, 1, pc, pe, pm);
			float k = pc.a * printable * 0.94;
			c = mix(c, pc.rgb, k);
			metal = mix(metal, pm, k);
			rough = mix(rough, 0.55, k);
			emit += pe * k;
		}
		// Four stripes round each upper arm, shoulder to elbow: north, east, south, west.
		vec2 off = vec2(rest.y - arm_band.z, rest.z - arm_band.w);
		if (ax > arm_band.x && ax < arm_band.y && dot(off, off) < 0.012) {
			float d = ax - (arm_band.x + STRIPE_AT);
			float pitch = STRIPE_W + STRIPE_GAP;
			float j = floor(d / pitch);
			if (d >= -aw && j < 4.0) {
				float f = d - max(j, 0.0) * pitch;
				float on = clamp(min(f, STRIPE_W - f) / aw + 0.5, 0.0, 1.0) * printable;
				int side = int(clamp(j, 0.0, 3.0));
				float lv = bank_lv[side];
				vec3 bc = qfn_bank(side);
				vec3 sc = lv < 0.0 ? mix(c * 0.45, qfn_dim, 0.35) : bc * (0.3 + 0.7 * lv / 3.0);
				c = mix(c, sc, on);
				metal = mix(metal, 0.0, on);
				rough = mix(rough, 0.6, on);
				emit += (lv < 0.0 ? vec3(0.0) : bc * (0.08 + 0.3 * lv / 3.0)) * on;
			}
		}
	}
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(lum, lum, lum * 1.05), grey);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit * (1.0 - grey);
}
