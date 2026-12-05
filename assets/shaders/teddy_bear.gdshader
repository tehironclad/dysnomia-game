shader_type spatial;
// A LAU holder as her plush teddy bear (TeddyBear). Parts in UV2.x: 0 body (UV round and down: the print's rows),
// 1 fur, 2 paw pads, 3 snout, 4 nose, 5 cyan eye, 6 magenta eye, 7 inner ears, 8 crow wings.
render_mode cull_back;

uniform vec3 fur : source_color = vec3(0.42, 0.31, 0.25);  // her Mocha-Umber, tinted a little with her colour
uniform vec3 her : source_color = vec3(0.4, 0.8, 1.0);     // her colour for the LAU
uniform vec3 wing : source_color = vec3(0.17, 0.11, 0.25);  // her Obsidian-Violet
uniform vec3 eye_l : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 eye_r : source_color = vec3(1.0, 0.17, 0.84);
uniform sampler2D print_tex : source_color, filter_linear, repeat_enable;
uniform float grey = 0.0;

varying float part;
varying vec2 uvp;
varying vec3 lpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	part = UV2.x;
	uvp = UV;
	lpos = VERTEX;
}

void fragment() {
	vec3 c = fur;
	vec3 emit = vec3(0.0);
	float rough = 0.93;
	float spec = 0.2;
	// Plush: a fine fuzz (two octaves) from the model-space position, so every part matches.
	float fz = vnoise(lpos.xy * 90.0 + lpos.z * 37.0) * 0.6 + vnoise(lpos.yz * 210.0) * 0.4;
	if (part < 0.5) {
		// The belly's lighter patch, low on the front.
		float du = (uvp.x - 0.375) / 0.13;
		float dv = (uvp.y - 0.68) / 0.22;
		float belly = 1.0 - smoothstep(0.7, 1.0, sqrt(du * du + dv * dv));
		c = mix(c, mix(c, vec3(0.86, 0.74, 0.6), 0.55), belly);
		c *= 0.88 + 0.24 * fz;
		vec4 pr = texture(print_tex, uvp);
		c = mix(c, pr.rgb, pr.a);
		emit += pr.rgb * pr.a * 0.25;
	} else if (part < 1.5) {
		c *= 0.88 + 0.24 * fz;
	} else if (part < 2.5) {
		c = mix(vec3(0.86, 0.74, 0.6), her, 0.18) * (0.92 + 0.08 * fz);
		rough = 0.8;
	} else if (part < 3.5) {
		c = vec3(0.93, 0.89, 0.82) * (0.9 + 0.1 * fz);
		rough = 0.85;
	} else if (part < 4.5) {
		c = vec3(0.05, 0.035, 0.04);
		rough = 0.25;
		spec = 0.6;
	} else if (part < 5.5) {
		c = eye_l;
		emit += eye_l * 0.35;
		rough = 0.08;
		spec = 0.8;
	} else if (part < 6.5) {
		c = eye_r;
		emit += eye_r * 0.35;
		rough = 0.08;
		spec = 0.8;
	} else if (part < 7.5) {
		c = mix(vec3(0.86, 0.74, 0.6), her, 0.35);
		rough = 0.85;
	} else {
		c = wing * (0.85 + 0.3 * vnoise(uvp * vec2(4.0, 30.0)));
		rough = 0.45;
		spec = 0.5;
		emit += vec3(0.25, 0.12, 0.4) * 0.08;
	}
	// Plush sheen: fur catches light at its edge; her colour glows faintly in it.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	if (part < 1.5) {
		emit += (c * 0.5 + her * 0.1) * rim * 0.4;
	}
	emit += c * 0.05;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(c, vec3(g), grey);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = mix(emit, vec3(dot(emit, vec3(0.3, 0.59, 0.11))), grey);
}
