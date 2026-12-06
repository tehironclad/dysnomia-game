// Interior mapping (2026-12-06): a room behind a pane of glass, drawn by casting the view ray into an imaginary box
// behind the pane instead of modelling the room. The pane's frame: `t` along it (horizontal), `b` up, `n` out of the
// building; `f` the point on the pane (metres from its lower-left corner), `size` the pane (metres), `depth` the room's.
// Returns the hit: x = which surface (0 back wall, 1 floor, 2 ceiling, 3 side wall), yzw = the hit point in room metres
// (x along, y up, z into the room).

vec4 interior_hit(vec3 ray_w, vec3 t, vec3 b, vec3 n, vec2 f, vec2 size, float depth) {
	vec3 rd = vec3(dot(ray_w, t), dot(ray_w, b), -dot(ray_w, n));
	rd.z = max(rd.z, 1e-3);
	vec3 p0 = vec3(f, 0.0);
	float tx = rd.x > 0.0 ? (size.x - p0.x) / rd.x : (rd.x < 0.0 ? -p0.x / rd.x : 1e9);
	float ty = rd.y > 0.0 ? (size.y - p0.y) / rd.y : (rd.y < 0.0 ? -p0.y / rd.y : 1e9);
	float tz = depth / rd.z;
	float tt = min(tz, min(tx, ty));
	vec3 hit = p0 + rd * tt;
	float which = 0.0;
	if (tt == ty) {
		which = rd.y < 0.0 ? 1.0 : 2.0;
	} else if (tt == tx) {
		which = 3.0;
	}
	return vec4(which, hit);
}
