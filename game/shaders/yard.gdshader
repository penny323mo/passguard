shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;
// Trodden earth round a landmark, so that it stands in the field and not on it.
uniform sampler2D noise : filter_linear_mipmap; uniform vec3 soil : source_color = vec3(0.36, 0.27, 0.18);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float big = texture(noise, wp.xz * 0.21).r; float n = texture(noise, wp.xz * 0.80).r; float r = length(UV - 0.5) * 2.0 + (big - 0.5) * 0.9 + (n - 0.5) * 0.25;
	ALBEDO = soil * mix(0.62, 1.15, n) * mix(0.85, 1.1, big) * mix(0.62, 1.0, smoothstep(0.25, 0.62, r)); NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALPHA = 0.90 * (1.0 - smoothstep(0.62, 0.95, r)); ROUGHNESS = 1.0;
}
