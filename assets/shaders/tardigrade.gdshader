shader_type spatial;
// A player as a tardigrade grown from their LAU's curve (Tardigrade). Parts in UV2.x: 0 trunk (UV: round the body and
// down it, the print's rows), 1 lobopods, 2 claws, 3 eyespots, 4 the buccal tube, 5 the head capsule.
render_mode cull_back;

uniform vec3 cuticle : source_color = vec3(0.91, 0.88, 0.81);
uniform vec3 her : source_color = vec3(0.4, 0.8, 1.0);  // her colour for the LAU (getAddressColor)
uniform sampler2D print_tex : source_color, filter_linear, repeat_enable;
uniform float grey = 0.0;

varying float part;
varying vec2 uvp;

void vertex() {
	part = UV2.x;
	uvp = UV;
}

void fragment() {
	vec3 c = cuticle;
	float rings = 0.5 + 0.5 * sin(uvp.y * (part < 0.5 ? 150.0 : 9.0) * 3.14159);  // the cuticle's annuli
	vec3 emit = vec3(0.0);
	ROUGHNESS = 0.55;
	if (part < 0.5) {
		vec4 pr = texture(print_tex, uvp);
		c = mix(c * (0.9 + 0.1 * rings), pr.rgb, pr.a);
		emit += pr.rgb * pr.a * 0.85;
	} else if (part < 1.5) {
		c *= 0.88 + 0.12 * rings;
	} else if (part < 2.5) {
		c = vec3(0.3, 0.2, 0.12);
		ROUGHNESS = 0.3;
	} else if (part < 3.5) {
		c = vec3(0.02, 0.015, 0.03);
		ROUGHNESS = 0.08;
	} else if (part < 4.5) {
		c = cuticle * 0.82;
	} else {
		c = cuticle * 1.02;
	}
	// Translucent cuticle: her colour glows at the rim, as light passes through a tardigrade's edge.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	emit += her * rim * 0.45 + c * 0.06;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(c, vec3(g), grey);
	EMISSION = mix(emit, vec3(dot(emit, vec3(0.3, 0.59, 0.11))), grey);
}
