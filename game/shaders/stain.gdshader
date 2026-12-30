shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A mark left in the ground: it only darkens what is painted there, so grain, light and shade show through
#include "res://shaders/land.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap;
varying vec3 k;
void vertex() { k = INSTANCE_CUSTOM.xyz; LAND_LAY(0.08); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float big = texture(noise, UV * 0.22 + k.xy).r, small = texture(noise, UV * 0.95 + k.yx).r;
	float r = length(q) * 1.15 + (big - 0.5) * 1.1 + (small - 0.5) * 0.5; float m = (1.0 - smoothstep(0.25, 0.95, r)) * (1.0 - smoothstep(0.80, 1.0, length(q)));
	ALBEDO = mix(vec3(1.0), COLOR.rgb, clamp(m * COLOR.a * (0.65 + 0.7 * small), 0.0, 1.0));
}
