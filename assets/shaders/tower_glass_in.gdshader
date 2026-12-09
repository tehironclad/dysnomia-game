shader_type spatial;
// A skyline tower's curtain wall seen from inside (WP 19.2, LEARNINGS §117): TowerMesh.tube_in's faces turned in,
// UV = (metres round the plate, metres up from the tower's foot). Clear glass with a faint tint, mullions every
// `mullion_m`, a dark spandrel band where each floor slab meets the wall and a transom rail at hand height. The skin's
// own shader draws the outside; from inside the skin is culled and this is what you look out through.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.6, 0.85, 1.0);
uniform float mullion_m = 1.5;
uniform float night = 1.0;
uniform float base_floor = 3.0;   // floor lines every this many metres…
uniform float floor_off = 0.5;    // …from this height (FloorPlan: the slabs' tops at 3k + GROUND_Y, set by TowerInterior)

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float fy = mod(y - floor_off, base_floor);
	float aa = fwidth(x) * 1.5 + 0.002;
	float m = abs(fract(x / mullion_m + 0.5) - 0.5) * mullion_m;
	float mull = 1.0 - smoothstep(0.028, 0.028 + aa, m);
	float span = 1.0 - step(0.1, fy) * step(fy, base_floor - 0.32);  // the slab's edge and its upstand
	float transom = 1.0 - smoothstep(0.016, 0.016 + fwidth(y) * 1.5 + 0.002, abs(fy - 1.02));
	float frame = max(max(mull, span), transom * 0.85);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 metal = vec3(0.055, 0.058, 0.068);
	vec3 glass = tint * 0.06;
	ALBEDO = mix(glass, metal, frame);
	METALLIC = mix(0.0, 0.75, frame);
	ROUGHNESS = mix(0.04, 0.38, frame);
	SPECULAR = 0.6;
	ALPHA = mix(0.1 + 0.35 * fres, 1.0, frame);
	// A hairline of the tint along the top of each slab edge after dark (the floors read from inside as from out)
	float line = (1.0 - smoothstep(0.006, 0.006 + fwidth(y) * 1.5, abs(fy - 0.1))) * night;
	EMISSION = mix(tint, vec3(1.0), 0.3) * line * 0.5;
}
