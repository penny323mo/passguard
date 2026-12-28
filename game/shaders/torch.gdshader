shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A torch flame that faces the camera: two pictures of the drawn fire loop, melting into each other
uniform sampler2D sheet : source_color, filter_linear_mipmap; varying float id;
void vertex() {
	id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5) * 32.0;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
vec4 frame(float k, vec2 uv) { k = mod(k, 32.0); return textureLod(sheet, (vec2(0.0, 1536.0) + (vec2(mod(k, 8.0), floor(k / 8.0)) + clamp(uv, 0.01, 0.99)) * 128.0) / vec2(2048.0, 2560.0), 0.5); }
void fragment() { float k = TIME * 18.0 + id; vec2 q = UV; q.x = 0.5 + (q.x - 0.5) / mix(1.0, 0.42, smoothstep(0.50, 0.96, q.y)); vec4 c = mix(frame(floor(k), q), frame(floor(k) + 1.0, q), fract(k)); float foot = smoothstep(0.50, 0.95, UV.y); ALBEDO = c.rgb * mix(vec3(1.5), vec3(1.35, 0.92, 0.50), foot); ALPHA = c.a * (1.0 - smoothstep(0.80, 0.96, UV.y + 0.03 * sin(UV.x * 17.0 + k))); } // drawn together at the foot, where the picture is cut off flat
