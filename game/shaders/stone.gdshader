shader_type spatial;
render_mode diffuse_burley;
// Weathered masonry: rain streaks under ledges, damp and mud at the foot, lichen on what faces the sky, bleached tops, no two metres alike
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap; uniform sampler2D noise : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float scale = 0.55; uniform float vcol = 0.0; uniform float moss = 0.5; uniform float bounce = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); vec3 w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z; w *= step(vec3(0.02), w); w /= w.x + w.y + w.z; vec3 p = wp * scale * vec3(1.0, -1.0, 1.0);
	vec3 px = dFdx(p), py = dFdy(p), c = vec3(0.0), b = vec3(0.0); // a flat wall is read from one side, not three
	if (w.x > 0.0) { c += textureGrad(tex_d, p.zy, px.zy, py.zy).rgb * w.x; vec3 t = textureGrad(tex_n, p.zy, px.zy, py.zy).xyz * 2.0 - 1.0; b += vec3(0.0, t.y, t.x) * w.x; }
	if (w.y > 0.0) { c += textureGrad(tex_d, p.xz, px.xz, py.xz).rgb * w.y; vec3 t = textureGrad(tex_n, p.xz, px.xz, py.xz).xyz * 2.0 - 1.0; b += vec3(t.x, 0.0, -t.y) * w.y; }
	if (w.z > 0.0) { c += textureGrad(tex_d, p.xy, px.xy, py.xy).rgb * w.z; vec3 t = textureGrad(tex_n, p.xy, px.xy, py.xy).xyz * 2.0 - 1.0; b += vec3(t.x, t.y, 0.0) * w.z; } vec3 nn = normalize(n + b * 0.9);
	float along = wp.x * abs(n.z) + wp.z * abs(n.x); float up = clamp(n.y, 0.0, 1.0); float side = 1.0 - up;
	float big = texture(noise, wp.xz * 0.09 + wp.y * 0.05).r; float mid = texture(noise, vec2(along + wp.x * up, wp.y + wp.z * up) * 0.45).r; float run = texture(noise, vec2(along * 1.3, wp.y * 0.10)).r;
	float lum = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(lum), c, 0.72) * tint * gain * mix(vec3(1.0), COLOR.rgb, vcol);
	c *= mix(vec3(0.74, 0.76, 0.82), vec3(1.16, 1.10, 1.0), smoothstep(0.30, 0.70, big));                     // cold and warm blocks
	c *= 1.0 - (bounce > 0.0 ? 0.24 : 0.46) * side * smoothstep(0.50, 0.68, run);                                                      // rain streaks
	float foot = (1.0 - smoothstep(0.0, 0.55, wp.y + (mid - 0.5) * 0.5)) * side; c = mix(c, c * vec3(0.50, 0.44, 0.36), foot * (bounce > 0.0 ? 0.15 : 0.8)); // mud
	float li = moss * smoothstep(0.52, 0.66, mid * 0.7 + big * 0.3 + up * 0.06) * (0.35 + 0.65 * up); c = mix(c, lum * vec3(0.58, 0.62, 0.44), li);
	float glow = bounce;
	if (bounce > 0.0) { float low = max(wp.y, 0.0); glow *= 0.9 + 1.7 * exp(-low * 1.6); c = mix(c, vec3(0.40, 0.34, 0.27) * (0.75 + 0.5 * mid), side * 0.8 * (1.0 - smoothstep(0.02, 0.26, low + (mid - 0.5) * 0.35))); } // seen from the field: the sunlit ground lights the foot of the wall, and its dust lies there
	ALBEDO = c; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz); ROUGHNESS = clamp(0.94 - 0.22 * foot - 0.10 * lum, 0.5, 1.0); SPECULAR = 0.3; EMISSION = c * vec3(1.0, 0.88, 0.74) * glow * side;
}
