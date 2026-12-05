shader_type spatial;
// Her Cedar Bog chips (CedarBog, BogFauna): her "cute QFN-16" mascots from the HASP / GASP IV proof, colours read off
// its page (the site's lib/qfn-mascot.js): bodies #fcdbed / #dbf7eb / #fcebcc / #faf0a8, outline #3d2e52, pins #fcf09e,
// pin-1 #f2c733, cheeks #faa8c2. Parts in UV2.x: 0 body side, 1 top face (her 100-unit picture, the chip at 21..79),
// 2 pins, 3 plant blades, 4 the carnivore's red triangle, 5 the Sun's rays. INSTANCE_CUSTOM: r blink, g glow.
render_mode cull_disabled;

instance uniform float glow_i = 0.0;  // the Sun chip (a MeshInstance): the model's solar input

const vec3 INK = vec3(0.239, 0.180, 0.322);
const vec3 PIN = vec3(0.988, 0.941, 0.620);
const vec3 DOT = vec3(0.949, 0.780, 0.200);
const vec3 CHEEK = vec3(0.980, 0.659, 0.761);
const vec3 BLADE = vec3(0.310, 0.820, 0.416);
const vec3 RED = vec3(0.860, 0.180, 0.200);
const vec3 RAY = vec3(0.929, 0.769, 0.298);

varying float part;
varying vec2 face_uv;
varying vec4 cust;

void vertex() {
	part = UV2.x;
	face_uv = UV;
	cust = INSTANCE_CUSTOM;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float rbox(vec2 p, vec2 c, vec2 half_size, float r) {
	vec2 q = abs(p - c) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec3 tone = COLOR.rgb;
	vec3 c = tone;
	float glow = max(cust.g, glow_i);
	if (part > 4.5) {
		c = RAY;
		EMISSION = RAY * (0.6 + 1.6 * glow);
	} else if (part > 3.5) {
		c = RED;
		EMISSION = RED * 0.25;
	} else if (part > 2.5) {
		c = BLADE * (0.7 + 0.5 * face_uv.y);
		EMISSION = BLADE * (0.25 + 0.35 * face_uv.y);
	} else if (part > 1.5) {
		c = PIN;
		EMISSION = PIN * 0.25;
		METALLIC = 0.8;
		ROUGHNESS = 0.3;
	} else if (part > 0.5) {
		// The top face: her picture in its 100-unit box (y down), the chip spanning 21..79.
		vec2 p = vec2(21.0) + face_uv * 58.0;
		float px = fwidth(p.x) * 0.9 + 0.001;
		c = tone;
		float edge = rbox(p, vec2(50.0), vec2(29.0), 11.0);
		c = mix(c, INK, smoothstep(px, -px, abs(edge + 1.5) - 1.5));
		c = mix(c, vec3(1.0), 0.85 * smoothstep(1.5 + px, 1.5 - px, seg(p, vec2(31.0, 29.0), vec2(69.0, 29.0))));
		c = mix(c, DOT, smoothstep(3.0 + px, 3.0 - px, length(p - vec2(30.0, 31.0))));
		c = mix(c, CHEEK, smoothstep(5.0 + px, 5.0 - px, min(length(p - vec2(34.0, 58.0)), length(p - vec2(66.0, 58.0)))));
		// Eyes: her ^ ^ (happy), v v while blinking.
		float e;
		if (cust.r > 0.5) {
			e = min(min(seg(p, vec2(35.0, 46.0), vec2(40.0, 52.0)), seg(p, vec2(40.0, 52.0), vec2(45.0, 46.0))),
				min(seg(p, vec2(55.0, 46.0), vec2(60.0, 52.0)), seg(p, vec2(60.0, 52.0), vec2(65.0, 46.0))));
		} else {
			e = min(min(seg(p, vec2(35.0, 52.0), vec2(40.0, 46.0)), seg(p, vec2(40.0, 46.0), vec2(45.0, 52.0))),
				min(seg(p, vec2(55.0, 52.0), vec2(60.0, 46.0)), seg(p, vec2(60.0, 46.0), vec2(65.0, 52.0))));
		}
		// Her "w" mouth.
		float m = min(min(seg(p, vec2(44.0, 58.0), vec2(47.0, 62.0)), seg(p, vec2(47.0, 62.0), vec2(50.0, 58.0))),
			min(seg(p, vec2(50.0, 58.0), vec2(53.0, 62.0)), seg(p, vec2(53.0, 62.0), vec2(56.0, 58.0))));
		c = mix(c, INK, smoothstep(1.3 + px, 1.3 - px, min(e, m)));
		ROUGHNESS = 0.45;
	} else {
		c = tone * 0.82;
		ROUGHNESS = 0.55;
	}
	ALBEDO = c;
	if (part < 2.5) {
		EMISSION += c * (0.32 + 0.6 * glow);  // her pastels self-lit, so they read on the night ground
	}
}
