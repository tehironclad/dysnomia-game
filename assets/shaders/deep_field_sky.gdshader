// Deep Field sky over a territory. No TIME: the sky only re-renders when a
// uniform changes (the day/night update), not every frame.
// - stars: hashed per direction, seeded from the territory's address;
// - Eris: fixed in the sky (Dysnomia is tidally locked), true angular size,
//   lit by the far sun with a real terminator;
// - the sun: a point (96 AU away it is "just another star"), brightest one;
// - "you are here": the Mandelbrot set drawn faintly across the sky, with a c marked (the front door and
//   the Field still use it; a territory's sky turns it off);
// - her night (Phase 11, a territory's sky): her book's night colours in the nebula, and her organism's die
//   drawn faintly as a constellation (con_*), from the same plan as the ground (QingdomLand).
shader_type sky;


uniform float star_seed = 0.0;
uniform vec3 eris_dir = vec3(0.35, 0.42, -0.84);
uniform float eris_radius_deg = 1.8;          // half of the ~3.6° disc
uniform vec3 eris_color : source_color = vec3(0.72, 0.70, 0.68);
// Where the sun is (toward it), set by DeepFieldSky even while the sun is below the horizon. Eris is lit
// from here: LIGHT0 is only valid while the sun light is on, and at night it is off, so a full Eris read a
// stale direction and blew up into a white glare over the plaza (2026-12-04). (0,0,0) = not set: use LIGHT0.
uniform vec3 sun_dir = vec3(0.0);
uniform vec2 c = vec2(-0.75, 0.1);            // this territory's parameter
uniform vec3 mark_color : source_color = vec3(0.66, 0.9, 1.0);
uniform vec3 field_dir = vec3(-0.55, 0.62, 0.55);
uniform float field_span_deg = 70.0;          // angular width of the drawn complex plane
uniform float field_strength = 0.18;
uniform vec3 base_color : source_color = vec3(0.0118, 0.0157, 0.0275);  // #030407
// No nebula, no clouds: Dysnomia has no air, and the Deep Field brief rejected the
// cosmic look (LEARNINGS §11). The sky is clear unless the chain says otherwise:
// a dust storm (SkyWeather, from block hashes) lofts regolith into a veil.
uniform float storm = 0.0;                     // 0..1 how much dust is up
uniform vec3 storm_wind = vec3(1.0, 0.0, 0.0); // horizontal unit vector: where the dust blows TO
uniform vec3 dust_color : source_color = vec3(0.47, 0.42, 0.36);
// An aurora's own colour (a City's energy; DeepFieldSky passes the territory's second colour).
uniform vec3 aurora_color : source_color = vec3(0.35, 1.0, 0.6);
// A City's aurora (Development tier ≥ 4), as bright as its energy (Epibar total).
uniform float aurora = 0.0;
// A solar storm (SkyWeather, from a window's hash): the sun's particles light curtains high and red over the green.
uniform float flare = 0.0;
// Eris's shadow on Dysnomia (SkyWeather, from a window's hash): the sun's disc goes dark, its corona and the stars show.
uniform float eclipse = 0.0;
// The sky's clock, set by DeepFieldSky only while there is an aurora or a storm (a
// few times a second), so ordinary skies never re-render every frame.
uniform float sky_time = 0.0;
// Potato quality: stars, Eris and the sun only (no nebula, no Mandelbrot field).
uniform bool simple = false;
// Her organism as a constellation: up to 48 lines (x1, y1, x2, y2) and 48 stars (x, y, brightness) in a plane
// of about ±1, drawn round con_dir across con_span_deg, in her laminate's colour.
uniform int con_line_n = 0;
uniform vec4 con_lines[48];
uniform int con_star_n = 0;
uniform vec3 con_stars[48];
uniform vec3 con_dir = vec3(-0.45, 0.55, -0.7);   // north-west, 33° up: clear of Eris (north-east)
uniform float con_span_deg = 46.0;
uniform vec3 con_color : source_color = vec3(0.93, 0.77, 0.3);
uniform float con_strength = 0.0;

float n_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float n_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(n_hash(i), n_hash(i + vec3(1, 0, 0)), f.x), mix(n_hash(i + vec3(0, 1, 0)), n_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(n_hash(i + vec3(0, 0, 1)), n_hash(i + vec3(1, 0, 1)), f.x), mix(n_hash(i + vec3(0, 1, 1)), n_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float n_fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * n_noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

const float PI_ = 3.14159265359;

float hash13(vec3 p) {
	p = fract(p * 0.1031 + star_seed * 0.0137);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 stars(vec3 d) {
	vec3 col = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float scale = layer == 0 ? 180.0 : 420.0;
		vec3 g = d * scale;
		vec3 cell = floor(g);
		float h = hash13(cell + float(layer) * 17.0);
		float thresh = layer == 0 ? 0.991 : 0.996;
		if (h > thresh) {
			vec3 jitter = vec3(hash13(cell + 1.3), hash13(cell + 2.7), hash13(cell + 4.1)) - 0.5;
			vec3 sp = normalize(cell + 0.5 + jitter * 0.7);
			float dist = length(normalize(g) - sp) * scale;
			float b = (h - thresh) / (1.0 - thresh);
			float tint = hash13(cell + 9.9);
			vec3 sc = mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.86, 0.7), tint);
			col += sc * b * exp(-dist * dist * 14.0) * (layer == 0 ? 1.2 : 0.6);
		}
	}
	return col;
}

// Mandelbrot exterior distance-estimate glow, in the plane centred on c.
float mandel_glow(vec2 p, float px) {
	vec2 z = vec2(0.0);
	vec2 dz = vec2(0.0);
	float m = 0.0;
	for (int i = 0; i < 64; i++) {
		dz = 2.0 * vec2(z.x * dz.x - z.y * dz.y, z.x * dz.y + z.y * dz.x) + vec2(1.0, 0.0);
		z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + p;
		m = dot(z, z);
		if (m > 1e4) {
			float r = sqrt(m);
			float de = 0.5 * r * log(r) / length(dz);
			return exp(-de / (px * 2.0)) * 0.8 + exp(-de / (px * 18.0)) * 0.25;
		}
	}
	return 0.06;   // inside: a faint fill
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = base_color + stars(d) * (1.0 + eclipse * 0.9);
	vec3 so = vec3(mod(star_seed, 97.0), mod(star_seed * 0.37, 89.0), mod(star_seed * 0.11, 83.0));
	if (!simple) {
	float au = max(aurora, flare);
	if (au > 0.0) {
		// Curtains: vertical streaks low over the horizon, waving slowly; a solar storm lifts them high and quick.
		float az = atan(d.z, d.x);
		float speed = 1.0 + flare * 5.0;
		float wave = sin(az * 7.0 + sky_time * 0.08 * speed + n_noise(vec3(az * 3.0, sky_time * 0.05 * speed, 0.0)) * 4.0);
		float curtain = smoothstep(0.03, 0.12, d.y) * (1.0 - smoothstep(0.14 + flare * 0.3, 0.32 + flare * 0.45, d.y));
		float patch = smoothstep(0.45 - flare * 0.25, 0.75, n_fbm(vec3(az * 1.3, 0.0, sky_time * 0.01 * speed) + so * 0.1));
		float streaks = 0.5 + 0.5 * sin(az * 90.0 + n_noise(vec3(az * 20.0, d.y * 6.0, sky_time * 0.1 * speed)) * 6.0);
		vec3 green = mix(aurora_color, vec3(0.35, 1.0, 0.6), 0.5 + 0.5 * flare);
		float top = smoothstep(0.12, 0.4, d.y);   // a storm's red crowns the green
		vec3 tint = mix(green, vec3(1.0, 0.25, 0.42), top * flare);
		col += tint * curtain * patch * (0.4 + 0.6 * wave) * streaks * (aurora * 0.22 + flare * 0.85);
	}
	}

	// "You are here": project directions around field_dir onto the complex plane.
	vec3 f = normalize(field_dir);
	vec3 right = normalize(cross(f, vec3(0.0, 1.0, 0.0)));   // screen-right when facing f
	vec3 up = cross(right, f);
	float cosang = dot(d, f);
	if (cosang > 0.0 && !simple) {
		vec2 t = vec2(dot(d, right), dot(d, up)) / cosang;      // gnomonic projection
		float half_span = tan(radians(field_span_deg * 0.5));
		vec2 q = t / half_span;                                   // [-1,1] across the span
		if (max(abs(q.x), abs(q.y)) < 1.2) {
			vec2 p = vec2(-0.6, 0.0) + q * 1.6;                     // the whole set in view
			float px = 1.6 * 2.0 / 300.0;
			float fade = 1.0 - smoothstep(0.85, 1.2, max(abs(q.x), abs(q.y)));
			col += mark_color * mandel_glow(p, px) * field_strength * fade;
			// the marker: this territory's c
			float dc = length(p - c);
			float ring = exp(-pow((dc - 0.035) / 0.006, 2.0)) + exp(-dc * dc / 0.00008) * 1.5;
			col += mark_color * ring * 0.9 * fade;
		}
	}

	// Her organism as a constellation: the die's lines faint, its stars a little brighter.
	if (con_strength > 0.0 && !simple) {
		vec3 cf = normalize(con_dir);
		float cc = dot(d, cf);
		if (cc > 0.5) {
			vec3 cr = normalize(cross(cf, vec3(0.0, 1.0, 0.0)));
			vec3 cu = cross(cr, cf);
			vec2 cq = vec2(dot(d, cr), dot(d, cu)) / cc / tan(radians(con_span_deg * 0.5));
			if (max(abs(cq.x), abs(cq.y)) < 1.25) {
				float px_c = 2.0 / 900.0;
				float lines = 0.0;
				for (int i = 0; i < 48; i++) {
					if (i >= con_line_n) { break; }
					vec4 L = con_lines[i];
					vec2 a = L.xy;
					vec2 e = L.zw - a;
					float t = clamp(dot(cq - a, e) / max(dot(e, e), 1e-8), 0.0, 1.0);
					float dl = length(cq - a - e * t);
					lines = max(lines, exp(-dl * dl / (px_c * px_c * 1.6)));
				}
				float st = 0.0;
				for (int i = 0; i < 48; i++) {
					if (i >= con_star_n) { break; }
					vec3 S = con_stars[i];
					float ds = length(cq - S.xy);
					st += S.z * (exp(-ds * ds / (px_c * px_c * 2.0)) * 1.6 + exp(-ds / (px_c * 6.0)) * 0.12);
				}
				float cfade = 1.0 - smoothstep(1.0, 1.25, max(abs(cq.x), abs(cq.y)));
				col += con_color * (lines * 0.07 + st * 0.8) * con_strength * cfade * smoothstep(-0.02, 0.15, d.y);
			}
		}
	}

	// Eris: a lit sphere with a terminator from the sun direction.
	vec3 e = normalize(eris_dir);
	float rad = radians(eris_radius_deg);
	float ang = acos(clamp(dot(d, e), -1.0, 1.0));
	if (ang < rad * 1.02) {
		vec3 er = normalize(cross(e, vec3(0.0, 1.0, 0.0)));
		vec3 eu = cross(er, e);
		vec2 s = vec2(dot(d, er), dot(d, eu)) / sin(rad);
		float r2 = dot(s, s);
		if (r2 < 1.0) {
			vec3 nrm = normalize(s.x * er + s.y * eu - sqrt(1.0 - r2) * e);
			vec3 to_sun = dot(sun_dir, sun_dir) > 0.25 ? normalize(sun_dir) : (LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : vec3(0.0));
			float lit = clamp(dot(nrm, to_sun), 0.0, 1.0);
			col = eris_color * (0.015 + lit * 0.9);
		}
	}

	// The sun: a hot point; LIGHT0 is the directional light.
	if (LIGHT0_ENABLED) {
		float sd = acos(clamp(dot(d, LIGHT0_DIRECTION), -1.0, 1.0));
		// Small hot disc + a soft halo so the sun reads as the sun (no air: no blue sky)
		float above = smoothstep(-0.05, 0.08, LIGHT0_DIRECTION.y);
		col += vec3(1.0, 0.96, 0.9) * (exp(-sd * sd / 0.00004) * 6.0 * (1.0 - 0.985 * eclipse) + (exp(-sd / 0.03) * 0.35 + exp(-sd / 0.12) * 0.06) * above * (1.0 - 0.9 * eclipse));
		if (eclipse > 0.0) {
			// The corona: a pearly ring and streamers round the dark disc.
			vec3 sr = normalize(cross(LIGHT0_DIRECTION, vec3(0.0, 1.0, 0.0)));
			vec3 su = cross(sr, LIGHT0_DIRECTION);
			float ca = atan(dot(d, su), dot(d, sr));
			float streamers = 0.6 + 0.4 * sin(ca * 5.0 + 1.3) * sin(ca * 3.0);
			col += vec3(0.92, 0.94, 1.0) * eclipse * above * (exp(-pow((sd - 0.0075) / 0.0022, 2.0)) * 2.2 + exp(-max(sd - 0.007, 0.0) / 0.03) * 0.55 * streamers);
		}
	}

	// A dust storm: sheets of lofted regolith blowing past, thickest at the horizon,
	// thinning upward; sunlit by day, a dark veil over the stars by night.
	if (storm > 0.0) {
		vec3 w = normalize(vec3(storm_wind.x, 0.0, storm_wind.z));
		float t = simple ? 0.0 : sky_time;
		float sheets = n_fbm(d * 3.0 - w * t * 0.35 + so * 0.05);
		float wisps = n_fbm(d * 7.5 - w * t * 0.7 + 3.1);
		float band = 1.0 - smoothstep(-0.08, 0.8, d.y);
		float veil = clamp((sheets * 0.65 + wisps * 0.35) * 1.7 - 0.3, 0.0, 1.0);
		float a = clamp(storm * (0.3 + veil * 0.9) * (0.35 + 0.65 * band), 0.0, 1.0);
		float lit = LIGHT0_ENABLED ? smoothstep(-0.05, 0.25, LIGHT0_DIRECTION.y) : 0.0;
		vec3 dc = dust_color * (0.05 + 0.95 * lit) * (0.7 + 0.5 * veil);
		col = mix(col, dc, a);
	}
	COLOR = col;
}
