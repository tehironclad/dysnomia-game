shader_type spatial;
// Phase 11 (plates): each QING's die on the Field globe. One billboard per QING (a MultiMesh), its cell of the
// die atlas (FieldGlobe: the 18 organisms' dies and ORIGO, drawn by PlateDraw.die) chosen by INSTANCE_CUSTOM.r,
// tinted by the instance colour (its laminate). Display only.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec2 grid = vec2(5.0, 4.0);
uniform float strength = 1.0;
varying float cell;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(MAIN_CAM_INV_VIEW_MATRIX[0], MAIN_CAM_INV_VIEW_MATRIX[1], MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	cell = INSTANCE_CUSTOM.r;
}

void fragment() {
	float c = floor(cell + 0.5);
	vec2 g = vec2(mod(c, grid.x), floor(c / grid.x));
	vec4 t = texture(atlas, (g + clamp(UV, vec2(0.01), vec2(0.99))) / grid);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * COLOR.a * strength;
}
