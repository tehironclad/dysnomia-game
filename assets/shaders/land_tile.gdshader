shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// WORLD's land as tiles on the plaza (LandTiles, WP 31.1): one MultiMesh of 17 × 17 quads round the Heart. Per instance:
// COLOR = the state's colour (a holder's own hue, from their wallet: territory state, the same for every viewer), and
// INSTANCE_CUSTOM.x = state (0 empty, 1 held, 2 painted by you: an overlay only you see, 3 the tile you stand on),
// .y = a phase so neighbours do not pulse together, .z = how long ago this tile changed (s; a flip's bloom).
// Lit lines are hairlines and fills are faint (LEARNINGS §59): a border glow, a low fill and a fine hatch.

varying flat float state;
varying flat float phase;
varying flat float since;
varying vec3 tint;

void vertex() {
	state = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y;
	since = INSTANCE_CUSTOM.z;
	tint = COLOR.rgb;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;                  // -1..1 across the tile
	float edge = 1.0 - max(abs(p.x), abs(p.y)); // 0 at the border
	float line = smoothstep(0.06, 0.0, edge);   // the hairline border
	float corner = step(0.62, abs(p.x)) * step(0.62, abs(p.y)) * smoothstep(0.14, 0.0, edge);
	float hatch = step(0.9, fract((p.x + p.y) * 4.0 + TIME * 0.05 * state));
	float glow = 0.0;
	float fill = 0.0;
	if (state < 0.5) {            // empty: a faint outline and corner ticks
		glow = line * 0.18 + corner * 0.35;
	} else if (state < 1.5) {     // held: the holder's colour, a slow breath
		float breath = 0.75 + 0.25 * sin(TIME * 1.3 + phase * 6.283);
		glow = line * 0.7 * breath + corner * 0.45;
		fill = 0.06 + 0.04 * hatch;
	} else if (state < 2.5) {     // painted (yours, not yet claimed): a bright, sweeping pulse
		float sweep = 0.5 + 0.5 * sin(TIME * 6.0 - (p.x + p.y) * 2.5 + phase * 6.283);
		glow = line * (1.1 + 0.5 * sweep) + corner;
		fill = 0.09 + 0.09 * sweep;
	} else {                      // the tile under your feet
		glow = line * 0.9 + corner * 0.7;
		fill = 0.03;
	}
	float bloom = since < 3.0 ? exp(-since * 1.6) : 0.0; // a tile that just changed hands flashes
	ALBEDO = tint * (glow + fill + bloom * 0.6);
	ALPHA = 1.0;
}
