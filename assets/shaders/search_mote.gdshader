// What you haven't examined is faintly lit (WP 17.2, TownSearch): a small mote over each object of the town you have not
// looked at yet, a soft point with a hairline ring that breathes; brighter while it is in focus. One MultiMesh, billboards,
// added to what is behind (never a flat lit surface). INSTANCE_CUSTOM: r = unexamined (0 = gone), g = focus, b = phase,
// a = the party's pull (WP 18.6: nobody in your party has looked at it): brighter, warmer, and it breathes faster.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.62, 0.86, 1.0);
uniform float strength = 0.55;
uniform vec3 pull_tint : source_color = vec3(1.0, 0.82, 0.48);

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
	// Billboard: the quad faces the camera, its size kept from the instance's scale.
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	float on = custom.r;
	if (on < 0.01) discard;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = TIME * (0.9 + custom.a * 0.7) + custom.b * 6.2831;
	float breathe = 0.75 + 0.25 * sin(t);
	float core = exp(-r * r * 26.0);
	float ring_r = 0.55 + 0.12 * sin(t * 0.5);
	float ring = (1.0 - smoothstep(0.0, 0.035, abs(r - ring_r))) * 0.55;
	float halo = exp(-r * r * 7.0) * 0.07;
	float a = (core + ring + halo) * breathe * on * strength * (1.0 + custom.g * 1.4) * (1.0 + custom.a * 0.9);
	a *= 1.0 - smoothstep(0.85, 1.0, r);
	ALBEDO = mix(tint, pull_tint, custom.a) * a;
}
