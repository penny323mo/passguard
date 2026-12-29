shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
// Torch flames that face the camera, and the warm light they throw on the ground
uniform int glow = 0; uniform float power = 1.0; varying float id; uniform sampler2D plate : filter_linear_mipmap, repeat_disable; uniform mat4 lens; varying vec4 q; // the pool of light shows the very stones it falls on
void vertex() {
	id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5) * 6.28;
	q = lens * MODEL_MATRIX * vec4(VERTEX, 1.0);
	if (glow == 0) { vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float t = TIME * 7.0 + id;
	if (glow == 1) { float a = max(0.0, 1.0 - length(p)); vec3 stone = texture(plate, q.xy / q.w * vec2(0.5, -0.5) + 0.5).rgb; vec3 seen = stone * mix(vec3(0.72, 0.50, 0.18), vec3(0.74, 0.62, 0.10), clamp((power - 1.0) * 1.4, 0.0, 1.0)) * a * a * 1.05 * power * (1.0 + 0.12 * sin(t) + 0.08 * sin(t * 2.3)); ALBEDO = OUTPUT_IS_SRGB ? pow(seen, vec3(2.2)) : seen * seen; } // the web renderer adds after the gamma curve
	else { float y = 1.0 - UV.y; p.x += (0.16 * sin(y * 5.0 - t) + 0.08 * sin(y * 11.0 - t * 1.7)) * y; float w = mix(0.62, 0.05, pow(y, 0.8)) * smoothstep(0.0, 0.14, y); float a = smoothstep(w, w * 0.25, abs(p.x)) * smoothstep(1.0, 0.75, y); ALBEDO = mix(vec3(1.0, 0.86, 0.42), vec3(1.0, 0.28, 0.05), y) * a * 1.5; }
}
