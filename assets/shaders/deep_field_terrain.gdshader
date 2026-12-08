// The qingdom's ground: her plate on the night body (Phase 11). Heights come from QingdomLand (the specimen in
// relief, CPU, golden-checked); this shader only adds the light, all of it from the territory's own state:
//   - the night body (her book's night ground), each quarter faintly in its kingdom's night tint (Qingdom.KINGDOMS);
//   - her ink: the organism's outlines in the die's laminate colour, the segments' in their kingdom's colour, lit by
//     each unit's pin level, read from a CPU-baked distance field (JuliaHeightfield.ink, like the road field);
//   - the woodcut grain of her Basel atlas (engraved hatching, heavier on the slopes);
//   - her EDO-22 contour step (Phase 10.6) on the raised forms, every terrace step;
//   - roads, city lights by development tier, regolith detail and the relief light, as before.
// World space throughout, so nothing slides with the camera; nothing depends on the viewer.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float half_size = 362.0;     // metres from centre to edge
uniform vec2 centre = vec2(0.0);     // the territory's centre in world XZ (a neighbour beyond the border is offset)
// Her kingdoms' night tints on the four quarters (north Plant, east Machine, south Animal, west Fungal).
uniform vec3 k_north : source_color = vec3(0.063, 0.725, 0.506);
uniform vec3 k_east : source_color = vec3(0.404, 0.91, 0.976);
uniform vec3 k_south : source_color = vec3(0.957, 0.447, 0.714);
uniform vec3 k_west : source_color = vec3(0.753, 0.518, 0.988);
// The die's laminate (QfnPackage): 23.75kt gold, copper-rose or 999 platinum; the organism's ink.
uniform vec3 laminate : source_color = vec3(0.929, 0.769, 0.298);
// Her book's night ground (lib/qfn.js THEMES.neon body0 → body1).
uniform vec3 night_hi : source_color = vec3(0.18, 0.063, 0.396);
uniform vec3 night_lo : source_color = vec3(0.055, 0.02, 0.125);
// The ink field: R organism outline, G segment outline (0..ink_m metres), B the unit's pin level.
uniform bool has_ink = false;
uniform sampler2D ink_field : hint_default_white, filter_linear, repeat_disable;
uniform float ink_m = 16.0;
uniform float core_h = 16.0;          // the Core plain's height: contours start above it
uniform float contour_step = 2.5;     // QingdomLand.TERRACE
// How brightly the land is lit; driven by the territory's shared activity (WP 2.5).
uniform float glow = 1.0;
uniform float lit_bands = 2.0;        // activity: the ink's halo widens with it
// WP 10.6: her EDO-22 lookup table (folio 193) at the territory's detent, Waat mod 22 (QfnPackage); off when unread.
uniform bool edo_on = false;
uniform vec3 edo_tint : source_color = vec3(0.7, 0.62, 0.5);
// Surface detail: scanned lunar regolith (Poly Haven, CC0), tiled in world space
// at two scales so it never repeats visibly. Visual only; the same everywhere.
uniform sampler2D regolith_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D regolith_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D regolith_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Development (from the territory's Hypobar total; Development.gd): a Town lights up along her outlines, a City
// adds lit rings that follow them.
uniform int dev_tier = 0;
uniform float dev_energy = 0.0;      // Epibar total, 0..1
uniform float detail_scale = 0.18;   // tiles per metre (≈ 5.5 m tiles)
uniform float detail_strength = 1.0;
uniform float micro = 0.0;           // High and Ultra (Config "micro"): a third, fine regolith scale at the eye, and the
                                     // risers' faces sampled side-on (no stretched texture on slopes). WP 15.9.
uniform float ground_lift = 1.0;     // >1 on the Compatibility renderer, which lights darker
uniform float relief_light = 1.0;    // faint light on risers and walls, so the relief reads at night
uniform float grain_strength = 1.0;  // the woodcut grain (0 = off)
uniform int engrave = 0;             // her engraving stage (DeepFieldTerrain.ENGRAVE): 0 keyblock … 3 rubricated
uniform float engrave_strokes = 48.0; // her stroke count for the stage: the hatching's density (96 = the old 2.4 m)
uniform float organism_k = 0.0;      // her organism's number (0–18): it phases the plate's grain, as in lib/qfn.js
uniform float ink_texel = 1.0;       // metres per ink texel: lines never thinner than the field can hold
uniform float ink_px = 0.9;          // the ink's least width in pixels (wider on a lifted neighbour, seen from afar)
uniform float dust_settled = 0.0;    // 0..1: regolith a storm lofted, settled over everything (SkyWeather; fades by block)
uniform float frost = 0.0;           // 0..1: methane frost on the regolith (SkyWeather; from a window's hash; sublimates by block)
// Her organism's habitat and the climate (Habitat, LEARNINGS §69; ours after her organism and the chain's latitude):
// the night body takes the habitat's colours (night_hi/lo), a surface pattern, bioluminescent specks, and an ice sheet.
uniform int hab_pattern = 0;         // 0 none, 1 polygon cracks, 2 ripples, 3 growth rings, 4 pores, 5 strata, 6 die grid
uniform float hab_pattern_k = 0.0;
uniform vec3 hab_tint : source_color = vec3(0.8);
uniform vec3 hab_motes : source_color = vec3(1.0);
uniform float hab_mote_d = 0.0;      // share of 2 m cells holding a lit speck
uniform float ice_cover = 0.0;       // 0..0.85: the habitat's ice plus a polar sheet; frost lies over it
// Roads (TerritoryRoads): distance to the nearest road, 0..1 = 0..road_field_m metres,
// over the territory square. Routed from the territory's own ground and places.
uniform bool has_roads = false;
uniform sampler2D road_field : hint_default_white, filter_linear, repeat_disable;
uniform float road_field_m = 12.0;
uniform float road_half_w = 4.5;
uniform float road_lit = 0.25;      // edge-line light: faint markers when Wild, brighter from Settlement

// A neighbour's land tipped up about the shared border (BorderRing.LIFT), display only: everything is drawn from the
// flat position (world_pos), so the plate, its ink and its contours stay where they belong on the land.
uniform float lift = 0.0;            // radians; 0 = flat (the territory's own ground)
uniform vec3 lift_hinge = vec3(0.0); // model space: a point on the hinge (the edge facing the viewer's territory)
uniform vec3 lift_axis = vec3(1.0, 0.0, 0.0);

varying vec3 world_pos;   // the flat ground's position: what the plate is drawn from
varying vec3 shown_pos;   // where it is shown (lifted for a neighbour): fog and distance
varying vec3 flat_n;      // the flat ground's world normal (steepness)

const vec3 ICE = vec3(0.66, 0.9, 1.0);
const vec3 GRAIN = vec3(0.733, 0.592, 0.847);   // her grain ink on the night body (#bb97d8)

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), u.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), u.x), u.y);
}

// The quarter's kingdom tint at a point relative to the centre (north/south where |z| ≥ |x|, as the borders), with a
// soft seam on the diagonals.
// Distance to the nearest cell edge of a jittered grid (cell `sc` metres): pressure-polygon and crust cracks.
float cell_edge(vec2 p, float sc) {
	vec2 g = p / sc;
	vec2 i = floor(g);
	vec2 f = fract(g);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + vec2(hash12(i + o), hash12(i + o + 17.3)) * 0.8 + 0.1 - f;
			float d = dot(c, c);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return (sqrt(d2) - sqrt(d1)) * sc * 0.5;
}

// The habitat's surface pattern at world xz (0..1, 1 = on a line), `px` metres per pixel.
float hab_lines(vec2 p, float y, float px) {
	if (hab_pattern == 1) {
		float e = cell_edge(p, 14.0);
		return 1.0 - smoothstep(0.15, 0.35 + px, e);
	} else if (hab_pattern == 2) {
		float v = (p.x * 0.6 + p.y * 0.8) / 3.2 + 0.9 * sin(p.x * 0.05) + 0.6 * vnoise(p * 0.04);
		float aa = max(fwidth(v), 0.02);
		return (1.0 - smoothstep(0.18 - aa, 0.18 + aa, abs(fract(v) - 0.5))) * 0.8;
	} else if (hab_pattern == 3) {
		vec2 c = (floor(p / 70.0) + 0.5) * 70.0 + (vec2(hash12(floor(p / 70.0)), hash12(floor(p / 70.0) + 3.7)) - 0.5) * 30.0;
		float v = length(p - c) / 2.6;
		float aa = max(fwidth(v), 0.02);
		return (1.0 - smoothstep(0.12 - aa, 0.12 + aa, abs(fract(v) - 0.5))) * (1.0 - smoothstep(20.0, 40.0, length(p - c)));
	} else if (hab_pattern == 4) {
		vec2 g = fract(p / 3.0) - 0.5;
		float h = hash12(floor(p / 3.0));
		return step(0.45, h) * (1.0 - smoothstep(0.12, 0.2 + px / 3.0, length(g - (vec2(h, fract(h * 7.1)) - 0.5) * 0.4)));
	} else if (hab_pattern == 5) {
		float v = y / 1.3 + 0.25 * sin(p.x * 0.07 + p.y * 0.05);
		float aa = max(fwidth(v), 0.02);
		return (1.0 - smoothstep(0.2 - aa, 0.2 + aa, abs(fract(v) - 0.5))) * 0.9;
	} else if (hab_pattern == 6) {
		vec2 g = abs(fract(p / 8.0) - 0.5) * 8.0;
		float d = min(g.x, g.y);
		return 1.0 - smoothstep(0.08, 0.16 + px, 4.0 - d);
	}
	return 0.0;
}

vec3 kingdom_tint(vec2 rel) {
	vec3 ns = rel.y < 0.0 ? k_north : k_south;
	vec3 ew = rel.x > 0.0 ? k_east : k_west;
	float s = (abs(rel.y) - abs(rel.x)) * 0.7071;   // + on the north/south side of the diagonal (metres)
	return mix(ew, ns, smoothstep(-3.0, 3.0, s));
}

vec3 lift_rot(vec3 v) {
	float c = cos(lift), s = sin(lift);
	return v * c + cross(lift_axis, v) * s + lift_axis * dot(lift_axis, v) * (1.0 - c);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flat_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (lift != 0.0) {
		VERTEX = lift_hinge + lift_rot(VERTEX - lift_hinge);
		NORMAL = lift_rot(NORMAL);
		TANGENT = lift_rot(TANGENT);
		BINORMAL = lift_rot(BINORMAL);
	}
	shown_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 rel = world_pos.xz - centre;
	vec3 kt = kingdom_tint(rel);
	float r = length(rel);
	float dist = length(shown_pos - CAMERA_POSITION_WORLD);
	float px = max(fwidth(world_pos.x), fwidth(world_pos.z));   // metres per pixel here
	vec3 wn = normalize(flat_n);
	float steep = smoothstep(0.12, 0.55, 1.0 - wn.y);

	// The night body, higher land a shade lighter, each quarter faintly in its kingdom's tint.
	float grain = 0.8 + 0.4 * (vnoise(world_pos.xz * 1.7) * 0.6 + vnoise(world_pos.xz * 0.23) * 0.4);
	float rise = clamp((world_pos.y - 2.0) / (core_h + 14.0), 0.0, 1.0);
	vec3 body = mix(night_lo, night_hi, 0.25 + 0.5 * rise) * 0.55;
	float qshare = 0.10 * smoothstep(8.0, 40.0, r);
	vec3 albedo = mix(body, kt * 0.22, qshare) * grain;
	vec3 light = kt * 0.006 * smoothstep(8.0, 40.0, r) * glow;
	// The habitat's surface: its pattern in its tint (darker in the ground, a faint line of light), clear of the Core plain.
	float hab_off = smoothstep(60.0, 110.0, r);
	if (hab_pattern > 0 && hab_pattern_k > 0.0) {
		float hl = hab_lines(world_pos.xz, world_pos.y, px) * hab_pattern_k * hab_off;
		albedo = mix(albedo, hab_pattern == 6 || hab_pattern == 5 ? hab_tint * 0.22 : albedo * 0.45, hl * 0.7);
		light += hab_tint * hl * 0.018 * glow;
	}
	// Her deep's light: bioluminescent specks, one candidate per 2 m cell (fixed hash), twinkling slowly.
	if (hab_mote_d > 0.0) {
		vec2 mc = floor(world_pos.xz / 2.0);
		float mh = hash12(mc * 1.7 + 2.3);
		vec2 mj = vec2(hash12(mc + 5.1), hash12(mc + 8.9)) - 0.5;
		float md = length(fract(world_pos.xz / 2.0) - 0.5 - mj * 0.7) * 2.0;   // metres
		float tw = 0.6 + 0.4 * sin(TIME * (0.5 + mh * 1.5) + mh * 40.0);
		// A speck is ~6 cm; drawn at least a pixel wide, its light shared out over that pixel (so from afar the field
		// is a faint glow, never a carpet).
		float sg = max(0.06, px * 0.6);
		float keep = (0.06 * 0.06) / (sg * sg);
		light += hab_motes * step(mh, hab_mote_d) * exp(-md * md / (sg * sg)) * keep * tw * 1.4 * hab_off;
	}

	// Woodcut grain, as her plates are cut: her package's own grain lines at territory scale (eight wavy lines across
	// the body, as lib/qfn.js draws them, 16.5 of its 132 units apart), and near the eye a fine engraved hatching,
	// heavier on the slopes. Both fade where a line would be thinner than a pixel.
	float pu = 2.0 * half_size / 132.0;                       // metres per unit of the package drawing
	float xs = 34.0 + (rel.x + half_size) / pu;
	float ys = 34.0 + (rel.y + half_size) / pu;
	float gj = clamp(floor((ys - 43.0) / 16.5 + 0.5), 0.0, 7.0);
	float gd = abs(ys - (43.0 + gj * 16.5 + 1.7 * sin(xs / 21.0 + gj * 1.3 + organism_k))) * pu;
	float plate_grain = 1.0 - smoothstep(0.5, 0.9 + px * 1.5, gd);
	// Her four stages (Froben 3a): the keyblock's lines are few and straight (48 strokes), the hatching doubles them and
	// lets them waver (96), the cross-hatch adds a second set across (144), the rubricated plate is densest (184) and
	// carries her red block at Pin 0 (the Core plain's edge framed in rubric). The development tier picks the stage.
	float hs = 2.4 * 96.0 / max(engrave_strokes, 1.0);
	float row = floor(world_pos.z / hs);
	float wob = engrave == 0 ? 0.25 : 1.0;
	float v = world_pos.z / hs + wob * (0.18 * sin(world_pos.x / 9.0 + row * 1.3) + 0.08 * sin(world_pos.x / 3.1 - row * 0.7));
	float hw = mix(0.10, 0.34, steep) * (engrave == 0 ? 1.4 : 1.0);
	float hd = abs(fract(v) - 0.5) * 2.0;
	float aa_h = max(fwidth(v) * 2.0, 0.02);
	float hatch = (1.0 - smoothstep(hw - aa_h, hw + aa_h, 1.0 - hd)) * (1.0 - smoothstep(0.35, 0.9, aa_h));
	if (engrave >= 2) {
		// The cross set, on the shaded side only (chiaroscuro): the slopes and the lower ground.
		float col = floor(world_pos.x / hs);
		float u = world_pos.x / hs + 0.18 * sin(world_pos.z / 8.0 + col * 1.1);
		float aa_u = max(fwidth(u) * 2.0, 0.02);
		float ud = abs(fract(u) - 0.5) * 2.0;
		float shade = clamp(steep * 1.6 + (1.0 - rise) * 0.5, 0.0, 1.0);
		float cross_h = (1.0 - smoothstep(hw - aa_u, hw + aa_u, 1.0 - ud)) * (1.0 - smoothstep(0.35, 0.9, aa_u)) * shade;
		hatch = max(hatch, cross_h);
	}
	hatch *= grain_strength;
	// Her engraving is how the land reads from afar; at the eye the regolith takes over (2026-12-06: at eye level the
	// hatching's light read as a neon grid).
	float far_e = mix(0.2, 1.0, smoothstep(18.0, 90.0, dist));
	albedo = mix(albedo, GRAIN * 0.32, hatch * 0.16 * far_e);
	light += GRAIN * (hatch * 0.02 + plate_grain * 0.035) * glow * grain_strength * far_e;
	if (engrave >= 3) {
		// Her rubric: a red block framing Pin 0 (the Core plain's square edge).
		float cheb = max(abs(rel.x), abs(rel.y));
		float aa_r = max(fwidth(cheb), 0.05);
		float rubric = (1.0 - smoothstep(1.6 - aa_r, 1.6 + aa_r, abs(cheb - 118.0))) * grain_strength;
		albedo = mix(albedo, vec3(0.42, 0.06, 0.07), rubric * 0.75);
		light += vec3(0.86, 0.14, 0.16) * rubric * 0.08 * glow;
	}

	// Her ink: the organism's outlines (laminate) and the segments' (the quarter's kingdom), each lit by its unit's
	// pin level. Lines keep at least ~1 pixel so the plate still reads from the sky.
	float on_ink = 0.0;
	if (has_ink) {
		vec2 iuv = rel / (2.0 * half_size) + 0.5;
		vec3 ik = texture(ink_field, iuv).rgb;
		float d_o = ik.r * ink_m;
		float d_s = ik.g * ink_m;
		float lvl = ik.b > 0.01 ? clamp((ik.b * 255.0 + 1.0) / 64.0 - 1.0, 0.0, 3.0) : 0.0;
		float wo = max(max(0.55, ink_texel * 0.6), px * ink_px);
		float ws = max(max(0.45, ink_texel * 0.55), px * ink_px * 0.89);
		float co = 1.0 - smoothstep(wo - px * 0.5, wo + px * 0.5, d_o);
		float cs = 1.0 - smoothstep(ws - px * 0.5, ws + px * 0.5, d_s);
		float halo_w = 1.6 + 0.4 * lit_bands;
		float ho = exp(-d_o / halo_w) * (1.0 - step(ink_m * 0.98, d_o));
		float hsg = exp(-d_s / halo_w) * (1.0 - step(ink_m * 0.98, d_s));
		float lit = 0.35 + 0.65 * (lvl / 3.0);
		// Her ink glows as her plate from afar; at the eye it is an inlay in the regolith, its glow a third (2026-12-06:
		// a metre-wide glowing line at your feet read as a neon strip).
		float ink_near = mix(0.3, 1.0, smoothstep(14.0, 80.0, dist));
		light += laminate * (co * 0.6 + ho * 0.05) * glow * ink_near;
		light += kt * (cs * (0.12 + 0.48 * lit) + hsg * 0.05 * lit) * glow * ink_near;
		albedo = mix(albedo, laminate * mix(0.6, 0.35, ink_near), co * 0.5);
		albedo = mix(albedo, kt * 0.3, cs * 0.3);
		on_ink = max(co, cs);

		if (dev_tier >= 3 && detail_strength > 0.0) {
			// City lights: one candidate per 4 m cell, lit with a fixed hash, densest along her outlines.
			vec2 cell = floor(world_pos.xz / 4.0);
			vec2 fc = fract(world_pos.xz / 4.0) - 0.5;
			float hsh = hash12(cell * 1.31 + 7.7);
			float dmin = min(d_o, d_s);
			float coast = exp(-dmin / (dev_tier >= 4 ? 9.0 : 5.0)) * (1.0 - max(co, cs)) * step(dmin, ink_m * 0.95);
			float dens = (dev_tier >= 5 ? 0.55 : dev_tier >= 4 ? 0.38 : 0.22) * (0.5 + dev_energy);
			vec2 jitter = vec2(hash12(cell + 3.1), hash12(cell + 9.4)) - 0.5;
			float d = length(fc - jitter * 0.6);
			float dotl = step(hsh, dens * coast) * exp(-d * d / 0.004);
			vec3 warm = mix(vec3(1.0, 0.78, 0.45), laminate, 0.25);
			light += warm * dotl * (1.6 + 1.4 * dev_energy);
			if (dev_tier >= 4) {
				// Lit rings: thin lines at fixed distances from her outlines.
				float ring = 1.0 - smoothstep(0.0, 0.25 + px, abs(dmin - 9.0));
				light += warm * ring * 0.18 * (0.6 + dev_energy) * step(2.0, dmin);
			}
		}
	}

	// Her EDO-22 step: a contour every terrace step on the raised forms, in her ramp's colour at this territory's
	// detent (the quarter's tint when Waat was not read).
	float hc = (world_pos.y - core_h) / contour_step;
	float aa_c = max(fwidth(hc), 0.01);
	float contour = (1.0 - smoothstep(0.0, aa_c * 1.2, abs(fract(hc + 0.5) - 0.5))) * step(0.3, world_pos.y - core_h)
		* (1.0 - smoothstep(0.25, 0.6, aa_c));
	vec3 ctint = edo_on ? edo_tint : kt;
	light += ctint * contour * 0.16 * glow;

	// Roads: compacted, smoother regolith between two hairline edges (ice + the laminate), lit by the Development tier.
	float on_road = 0.0;
	if (has_roads) {
		vec2 ruv = rel / (2.0 * half_size) + 0.5;
		float rd = texture(road_field, ruv).r * road_field_m;
		float aa = max(fwidth(rd), 0.04);
		on_road = 1.0 - smoothstep(road_half_w - aa, road_half_w + aa, rd);
		float edge = 1.0 - smoothstep(0.0, 0.12 + aa, abs(rd - (road_half_w - 0.45)));
		albedo = mix(albedo, vec3(0.085, 0.08, 0.105) * grain, on_road * 0.85);
		light += mix(ICE, laminate, 0.35) * edge * road_lit * 0.4 * glow;
		light *= 1.0 - on_road * 0.6 * (1.0 - edge);
	}
	// Regolith detail: two scales blended, multiplied into the dark ground and fading out at distance (where her
	// plate is what should read).
	vec2 uv1 = world_pos.xz * detail_scale;
	vec2 uv2 = world_pos.xz * detail_scale * 0.237 + vec2(0.37, 0.71);
	vec3 rg = mix(texture(regolith_albedo, uv1).rgb, texture(regolith_albedo, uv2).rgb, 0.4);
	float near_f = (1.0 - smoothstep(60.0, 320.0, dist)) * detail_strength;
	// Near the eye the regolith shows in the moonlight (Erisshine) and the lamps: more of it, and deeper relief.
	float eye_f = 1.0 - smoothstep(25.0, 110.0, dist);
	albedo = mix(albedo, albedo * 0.4 + rg * mix(0.25, 0.42, eye_f) * (1.0 - on_ink), near_f);
	vec3 nm = mix(texture(regolith_normal, uv1).rgb, texture(regolith_normal, uv2).rgb, 0.35);
	if (micro > 0.0) {
		// Light you can feel (WP 15.9): at the eye, a fine third scale of the same scan (grains and pebbles under the
		// boots), and on the risers the scan taken side-on, so a slope's face is regolith, not a smear.
		float close_f = (1.0 - smoothstep(4.0, 28.0, dist)) * micro;
		vec3 fine = texture(regolith_normal, world_pos.xz * detail_scale * 4.3 + vec2(0.13, 0.57)).rgb;
		// Added, not mixed (a whiteout blend): mixing two normal maps' colours averages toward flat.
		vec3 a = nm * 2.0 - 1.0;
		vec3 b = fine * 2.0 - 1.0;
		nm = normalize(vec3(a.xy + b.xy * close_f * 0.9, a.z * mix(1.0, b.z, close_f))) * 0.5 + 0.5;
		float side_f = smoothstep(0.25, 0.7, steep) * micro;
		if (side_f > 0.0) {
			vec2 side_uv = (abs(wn.x) > abs(wn.z) ? world_pos.zy : world_pos.xy) * detail_scale * 1.6;
			vec3 sa = nm * 2.0 - 1.0;
			vec3 sb = texture(regolith_normal, side_uv).rgb * 2.0 - 1.0;
			nm = normalize(mix(sa, vec3(sa.xy + sb.xy, sa.z * sb.z), side_f)) * 0.5 + 0.5;
			albedo = mix(albedo, albedo * 0.55 + texture(regolith_albedo, side_uv).rgb * 0.3 * (1.0 - on_ink), side_f * near_f * 0.6);
		}
	}
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nm, near_f);
	NORMAL_MAP_DEPTH = 1.2 + 0.8 * eye_f + 0.5 * micro * (1.0 - smoothstep(4.0, 28.0, dist));
	// Relief: risers and walls catch a faint edge light in the quarter's kingdom tint (from the geometry only),
	// so the land's shape reads at night.
	light += kt * steep * 0.05 * relief_light * glow;
	albedo *= 1.0 - 0.3 * steep;
	// Settled storm dust: a pale, dull film over everything but the steepest faces.
	albedo = mix(albedo, vec3(0.60, 0.55, 0.48) * grain, dust_settled * 0.4 * (1.0 - steep));
	// Methane frost (Eris's own ice, frozen out of the dark): a pale blue-white rime, thinner on slopes and roads, and near
	// the eye a glitter of crystals that catch the light as you move (a per-cell hash shifted by the view).
	float fr = max(frost, ice_cover) * (1.0 - 0.75 * steep) * (1.0 - 0.8 * on_road) * (0.75 + 0.25 * grain);
	albedo = mix(albedo, vec3(0.62, 0.69, 0.78) * (0.85 + 0.15 * grain), fr * 0.7);
	if (fr > 0.0) {
		vec2 cell = floor(world_pos.xz * 11.0);
		float g = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float tw = step(0.993, fract(g * 91.7 + dot(VIEW, vec3(3.1, 1.7, 2.3)) * 3.0));
		light += vec3(0.75, 0.86, 1.0) * tw * fr * 0.9 * eye_f;
	}
	ALBEDO = albedo * ground_lift;
	ROUGHNESS = mix(mix(mix(0.92, texture(regolith_rough, uv1).r, near_f * 0.6), 0.7, on_road), 0.38, fr * 0.6);
	SPECULAR = mix(0.05, 0.35, fr);
	EMISSION = light;
}
