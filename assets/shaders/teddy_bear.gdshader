shader_type spatial;
// A LAU holder as her plush teddy bear (TeddyBear). Parts in UV2.x: 0 body (UV round and down: the print's rows),
// 1 fur, 2 paw pads, 3 snout, 4 nose, 5 cyan eye, 6 magenta eye, 7 inner ears, 8 crow wings, 9 head.
// Her target (photorealistic_teddy_bear_target.md): "Marschner fur strand & volumetric subsurface scattering", smooth
// plush surfaces, "stitched seam textures, soft glass eye reflections" and a face with personality. Her Theorem 82,
// "Teddy Bear Fur Specular Reflectance: Kajiya-Kay & Marschner hair specular energy conservation": the light() below
// lights the fur along its fibres (Kajiya-Kay), in Marschner's two lobes (R, white, shifted to the root; TRT, the fur's
// colour, broader, shifted to the tip), each normalised (n + 2) / 8π; the stuffed body takes light round its edge
// (wrap lighting, for her subsurface scattering). The glass eyes and the nose take a sharp highlight. Ours: the numbers.
render_mode cull_back;

uniform vec3 fur : source_color = vec3(0.42, 0.31, 0.25);  // her Mocha-Umber, tinted a little with her colour
uniform vec3 her : source_color = vec3(0.4, 0.8, 1.0);     // her colour for the LAU
uniform vec3 wing : source_color = vec3(0.17, 0.11, 0.25);  // her Obsidian-Violet
uniform vec3 eye_l : source_color = vec3(0.0, 0.9, 1.0);    // her cyan
uniform vec3 eye_r : source_color = vec3(1.0, 0.17, 0.84);  // her magenta
uniform sampler2D print_tex : source_color, filter_linear, repeat_enable;
uniform float grey = 0.0;

const vec3 CREAM = vec3(0.62, 0.48, 0.34);  // linear light (≈ #cdb79c)
const vec3 THREAD = vec3(0.16, 0.1, 0.08);

varying float part;
varying vec2 uvp;
varying vec3 lpos;
varying float v_fur;    // 1 fur, 0.5 felt (pads, snout, inner ears), 0 glass and wings
varying float v_glass;  // 1 the eyes and the nose
varying vec3 v_fibre;   // the fur's direction (view space)
varying vec3 v_tint;    // the fur's colour for the TRT lobe

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// A stitched seam at u = u0 (across `scale` of the UV): a soft groove and running stitches in thread.
vec2 seam(vec2 uv, float u0, float width, float stitch_rows) {
	float d = abs(fract(uv.x - u0 + 0.5) - 0.5);
	float groove = 1.0 - smoothstep(0.0, width * 2.5, d);
	float run = step(0.45, fract(uv.y * stitch_rows));
	float thread = (1.0 - smoothstep(width * 0.3, width * 0.7, d)) * run;
	return vec2(groove, thread);
}

void vertex() {
	part = UV2.x;
	uvp = UV;
	lpos = VERTEX;
}

void fragment() {
	vec3 c = fur;
	vec3 emit = vec3(0.0);
	float furry = 1.0;
	float glass = 0.0;
	// Dense plush: fine fibre clumps at two scales from the model-space position, so every part matches.
	float fz = vnoise(lpos.xy * 140.0 + lpos.z * 53.0) * 0.55 + vnoise(lpos.yz * 330.0 + lpos.x * 21.0) * 0.45;
	float clump = vnoise(lpos.xz * 38.0 + lpos.y * 17.0);
	if (part < 0.5) {
		// The body: the belly's lighter patch low on the front, four panel seams, the print (her heart, sigils, curve).
		float du = (uvp.x - 0.375) / 0.085;
		float dv = (uvp.y - 0.64) / 0.2;
		float belly = 1.0 - smoothstep(0.7, 1.0, sqrt(du * du + dv * dv));
		c = mix(c, c * 1.7 + vec3(0.02, 0.012, 0.006), belly);  // a lighter tan of the bear's own fur (linear light)
		c *= 0.84 + 0.22 * fz + 0.08 * clump;
		for (int k = 0; k < 4; k++) {
			vec2 s = seam(uvp, 0.25 * float(k), 0.0035, 60.0);
			c *= 1.0 - 0.28 * s.x;
			c = mix(c, THREAD, s.y * 0.75);
		}
		vec4 pr = texture(print_tex, uvp);
		c = mix(c, pr.rgb, pr.a);
		emit += pr.rgb * pr.a * 0.18;
		furry = 1.0 - pr.a * 0.6;  // the heart and the stitched marks are felt and thread, not fur
	} else if (part < 1.5) {
		c *= 0.84 + 0.22 * fz + 0.08 * clump;
	} else if (part < 2.5) {
		c = mix(CREAM, her, 0.16) * (0.9 + 0.1 * fz);
		furry = 0.5;
	} else if (part < 3.5) {
		// The snout: cream felt, and her bear's stitched mouth below the nose (a line down, a small smile).
		c = vec3(0.93, 0.88, 0.8) * (0.9 + 0.1 * fz);
		furry = 0.5;
		float x = uvp.x - 0.25;
		float down = (1.0 - smoothstep(0.004, 0.008, abs(x))) * step(0.43, uvp.y) * step(uvp.y, 0.6);
		float ax = abs(x) / 0.085;
		float sv = 0.6 - 0.045 * (1.0 - cos(min(ax, 1.0) * 3.14159)) * 0.5;
		float smile = (1.0 - smoothstep(0.004, 0.009, abs(uvp.y - sv))) * step(ax, 1.0);
		c = mix(c, THREAD, max(down, smile));
	} else if (part < 4.5) {
		c = vec3(0.06, 0.04, 0.045);
		furry = 0.0;
		glass = 1.0;
	} else if (part < 6.5) {
		// Soft glass eyes (her Step 3): her colour as the iris round a dark pupil, a darker rim, a catch-light.
		vec3 iris = part < 5.5 ? eye_l : eye_r;
		vec2 d = vec2((uvp.x - 0.25) * 360.0, (uvp.y - 0.5) * 180.0);  // degrees from the eye's front
		float r = length(d);
		c = mix(iris * 1.05, iris * 0.45, smoothstep(14.0, 44.0, r));
		c = mix(vec3(0.015, 0.01, 0.02), c, smoothstep(13.0, 17.0, r));
		c = mix(c, vec3(0.02, 0.015, 0.025), smoothstep(52.0, 60.0, r));
		float catchlight = 1.0 - smoothstep(4.0, 8.0, length(d - vec2(-16.0, -20.0)));
		emit += iris * 0.35 * (1.0 - smoothstep(30.0, 50.0, r)) + vec3(1.0) * catchlight * 1.4;
		furry = 0.0;
		glass = 1.0;
	} else if (part < 7.5) {
		c = mix(CREAM, her, 0.32);
		furry = 0.5;
	} else if (part < 8.5) {
		c = wing * (0.82 + 0.36 * vnoise(uvp * vec2(5.0, 34.0)));
		emit += vec3(0.25, 0.12, 0.4) * 0.07;
		furry = 0.0;
	} else {
		// The head: her bear's centre-front seam from the crown to the snout.
		c *= 0.84 + 0.22 * fz + 0.08 * clump;
		vec2 s = seam(uvp, 0.25, 0.004, 40.0);
		float run = step(uvp.y, 0.42);
		c *= 1.0 - 0.28 * s.x * run;
		c = mix(c, THREAD, s.y * 0.7 * run);
	}
	// Plush sheen at the silhouette (fibres seen side-on catch the light), her colour faintly in it.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	emit += (c * 0.6 + her * 0.08) * rim * 0.5 * step(0.5, furry);
	emit += c * 0.2 * step(0.5, 1.0 - glass);  // a plush keeps its colour in the dark: her worlds are night-lit
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(c, vec3(g), grey);
	EMISSION = mix(emit, vec3(dot(emit, vec3(0.3, 0.59, 0.11))), grey);
	ROUGHNESS = glass > 0.5 ? 0.06 : 0.9;
	v_fur = furry;
	v_glass = glass;
	v_fibre = normalize(BINORMAL);
	v_tint = mix(c, vec3(g), grey);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Her subsurface softness: a stuffed body takes light a little way round its edge.
	float wrap = 0.3 * v_fur;
	float diff = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += diff * ATTENUATION * LIGHT_COLOR / PI;
	vec3 H = normalize(LIGHT + VIEW);
	if (v_glass > 0.5) {
		float n = 260.0;
		float s = pow(max(dot(NORMAL, H), 0.0), n) * (n + 8.0) / (8.0 * PI);
		SPECULAR_LIGHT += s * 0.08 * ATTENUATION * LIGHT_COLOR / PI * step(0.0, ndl);
	} else if (v_fur > 0.75) {
		// Her Theorem 82: Kajiya-Kay along the fibre, in Marschner's two shifted lobes, each energy-normalised.
		vec3 T = normalize(v_fibre);
		vec3 t1 = normalize(T + NORMAL * 0.12);
		vec3 t2 = normalize(T - NORMAL * 0.2);
		float c1 = dot(t1, H);
		float c2 = dot(t2, H);
		float n1 = 90.0;
		float n2 = 20.0;
		float s1 = pow(sqrt(max(0.0, 1.0 - c1 * c1)), n1) * (n1 + 2.0) / (8.0 * PI);
		float s2 = pow(sqrt(max(0.0, 1.0 - c2 * c2)), n2) * (n2 + 2.0) / (8.0 * PI);
		float lit = smoothstep(-0.15, 0.35, ndl);
		SPECULAR_LIGHT += (vec3(s1) * 0.012 + v_tint * s2 * 0.1) * lit * ATTENUATION * LIGHT_COLOR / PI;
	}
}
