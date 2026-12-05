shader_type spatial;
render_mode cull_back;
// Her QFN-16 package on a plate of its laminate (qfn_plate, her drawing), for a flat face: the jetpack's back panel.
// UV 0–1 spans the badge face (PlayerSpecimen.FACE0…FACE1 of her 200-unit drawing). Values: PlayerSpecimen.shader_params.

#include "res://assets/shaders/qfn_plate.gdshaderinc"

uniform vec3 col_metal : source_color = vec3(0.6);
uniform float grey = 0.0;

void fragment() {
	vec2 fp = vec2(QFN_FACE0) + UV * (QFN_FACE1 - QFN_FACE0);
	vec4 pc;
	vec3 pe;
	float pm;
	qfn_plate_v(fp, dFdx(fp), dFdy(fp), 0, clamp(dot(NORMAL, VIEW), 0.0, 1.0), pc, pe, pm);
	vec3 c = mix(col_metal, pc.rgb, pc.a);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(lum, lum, lum * 1.05), grey);
	// Enamel (matte, a little specular) on a plate of the laminate (shiny): a flat plate must not flash white.
	METALLIC = mix(0.85, pm, pc.a);
	ROUGHNESS = mix(0.38, mix(0.72, 0.4, pm), pc.a);
	SPECULAR = mix(0.5, mix(0.2, 0.5, pm), pc.a);
	EMISSION = pe * (1.0 - grey);
}
