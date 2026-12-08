// A print in the settled dust (WP 15.7, DustTracks): a footprint (sole and heel, pressed darker with a lighter rim of
// pushed-up dust, a few tread ridges) or a vehicle's tread (ridged across). Lit like the ground, blended over it; its
// strength follows the dust still lying (`dust`, SkyWeather). INSTANCE_CUSTOM: r = kind (0 left foot, 0.5 right, 1 tread),
// g = a random per print.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_burley;

uniform float dust = 0.0;
uniform vec3 dust_color : source_color = vec3(0.60, 0.55, 0.48);

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
}

float ell(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return length(q) - 1.0;
}

void fragment() {
	vec2 uv = UV;
	float kind = custom.r;
	float a;
	float rim;
	float ridges;
	if (kind > 0.75) {
		// A tread: pressed across its width, ridged along its length, soft at the ends.
		float across = abs(uv.x - 0.5) * 2.0;
		float d = across - 0.86;
		a = 1.0 - smoothstep(-0.08, 0.04, d);
		a *= smoothstep(0.0, 0.12, uv.y) * smoothstep(1.0, 0.88, uv.y);
		rim = smoothstep(-0.1, 0.02, d) * (1.0 - smoothstep(0.02, 0.14, d));
		ridges = step(0.5, fract(uv.y * 7.0));
	} else {
		// A boot: the sole toward +v, the heel toward −v; mirrored for the other foot.
		vec2 p = uv;
		if (kind > 0.25) p.x = 1.0 - p.x;
		float d = min(ell(p, vec2(0.47, 0.66), vec2(0.40, 0.33)), ell(p, vec2(0.52, 0.2), vec2(0.34, 0.19)));
		a = 1.0 - smoothstep(-0.1, 0.05, d);
		rim = smoothstep(-0.12, 0.0, d) * (1.0 - smoothstep(0.0, 0.25, d));
		ridges = step(0.55, fract(p.y * 9.0 + 0.3));
	}
	float press = a * (0.75 + 0.25 * ridges);
	vec3 dent = dust_color * 0.32;
	vec3 lip = dust_color * 1.15;
	ALBEDO = mix(lip, dent, clamp(press, 0.0, 1.0));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	float strength = smoothstep(0.06, 0.5, dust) * (0.8 + 0.2 * custom.g);
	ALPHA = clamp(press * 0.85 + rim * 0.45, 0.0, 1.0) * strength;
}
