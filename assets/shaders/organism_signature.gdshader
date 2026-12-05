shader_type spatial;
// Her organisms' signature parts on the chip creatures (OrganismSignature). Vertex colour = the part's colour (alpha:
// glassy parts), UV2.x = how much it sways (tentacles, flagella, sails), UV2.y = iridescent (Mnemiopsis's comb rows).
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

varying float sway;
varying float iri;

void vertex() {
	sway = UV2.x;
	iri = UV2.y;
	float t = TIME * 1.6 + VERTEX.y * 5.0;
	VERTEX.x += sin(t) * 0.025 * sway;
	VERTEX.z += cos(t * 0.8) * 0.02 * sway;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (iri > 0.5) {
		// comb rows: a travelling rainbow, as the light breaks on her ctenophore's cilia
		float h = fract(TIME * 0.35 + UV.y * 0.5 + VIEW.x * 0.3);
		c = clamp(abs(fract(h + vec3(0.0, 0.333, 0.667)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		c = mix(vec3(1.0), c, 0.75);
	}
	ALBEDO = c;
	ALPHA = COLOR.a;
	ROUGHNESS = 0.35;
	METALLIC = 0.1;
	EMISSION = c * (0.28 + 0.4 * iri);  // a little self-light so they read on the night ground
}
