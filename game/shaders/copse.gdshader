shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
// Trees and stones of the free camp: pictures taken from the one angle the game is seen from. INSTANCE_CUSTOM: x = cell of the sheet, y = its size in the world, z = mirrored, w = how light it is.
#include "res://shaders/mist.gdshaderinc"
#include "res://shaders/lamps.gdshaderinc"
varying flat vec3 warm;
uniform sampler2D sheet : source_color, filter_linear_mipmap; uniform float gain = 1.0; uniform vec3 hour = vec3(1.0);
varying vec2 at; varying flat float pale; varying flat vec2 stood;
void vertex() {
	float c = floor(INSTANCE_CUSTOM.x + 0.5), s = INSTANCE_CUSTOM.y; vec3 foot = MODEL_MATRIX[3].xyz; stood = foot.xz; warm = lamps > 0 ? lamp_light(foot + vec3(0.0, 0.6, 0.0), vec3(0.0, 0.0, 1.0), 0.8) : vec3(0.0); float sway = c < 7.5 ? sin(TIME * 1.1 + foot.x * 0.7 + foot.z * 0.5) * 0.012 * UV.y * UV.y : 0.0;
	VERTEX = foot + INV_VIEW_MATRIX[0].xyz * ((UV.x - 0.5) * s + sway * s) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.22) * s;
	vec2 u = vec2(mix(UV.x, 1.0 - UV.x, step(0.5, INSTANCE_CUSTOM.z)), 1.0 - UV.y) * 0.992 + 0.004; at = (u + vec2(mod(c, 4.0), floor(c / 4.0))) / vec2(4.0, 3.0); pale = INSTANCE_CUSTOM.w;
}
void fragment() { vec4 t = texture(sheet, at); float l = dot(t.rgb, vec3(0.3, 0.6, 0.1)); ALBEDO = mix(vec3(l), t.rgb, 0.82) / (1.0 + 1.6 * l) * smoothstep(0.1, 0.9, t.a) * gain * pale * (hour + warm * 0.8); ALBEDO = mist_over(ALBEDO, stood); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; }
