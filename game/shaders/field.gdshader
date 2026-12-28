shader_type spatial;
render_mode fog_disabled, specular_disabled, ambient_light_disabled;
// The field was drawn beforehand by a path tracer from the game's own viewpoint. Here it is thrown back on the ground from that viewpoint;
// only the shade of moving things is worked out live. The second picture says how much of the light is left where the sun does not reach.
#include "res://shaders/lamps.gdshaderinc"
uniform sampler2D plate : filter_linear_mipmap, repeat_disable; uniform sampler2D dusk : filter_linear_mipmap, repeat_disable; uniform mat4 lens; uniform float gain = 1.55; uniform float live = 1.0; uniform vec3 tone = vec3(1.0);
varying vec4 q; varying vec3 wp; varying vec3 sunlit;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q = lens * vec4(wp, 1.0); }
void fragment() {
	vec2 uv = q.xy / q.w * vec2(0.5, -0.5) + 0.5; float wood = smoothstep(3.3, 4.6, abs(wp.x)); float t = TIME * 1.1 + wp.x * 1.7 + wp.z * 1.3;
	uv += vec2(sin(t) + 0.5 * sin(t * 2.3 + wp.z), 0.5 * cos(t * 0.8)) * 0.0007 * wood; // leaves stir, the road does not
	vec3 c = texture(plate, uv).rgb; vec3 l = c * c * 1.6 * gain; float y = dot(l, vec3(0.3, 0.6, 0.1)); l = mix(vec3(y), l, 0.84) * tone * pow(max(y, 0.004) / 0.42, -0.30); l *= mix(vec3(1.0), vec3(1.95, 2.10, 2.40), exp(-y * 22.0)); l += vec3(0.0035, 0.0045, 0.0060); float slate = smoothstep(1.5, 2.6, l.b / (l.r + 0.004)) * smoothstep(0.010, 0.035, l.b); l = mix(l, vec3(0.60, 0.70, 0.88) * dot(l, vec3(0.30, 0.45, 0.30)) * 1.05, slate * 0.90); // blue roofs and banners: weathered slate and faded cloth // open shade is lit by the sky: cool and dim, never black
	 float fine = texture(dusk, uv).r, soft = texture(dusk, uv, 2.5).r; float a = pow(max(mix(soft, fine, smoothstep(0.08, 0.25, abs(fine - soft))), 0.02), 0.62); // smooth on open ground, sharp where painted shade begins
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0;
	EMISSION = l * a * vec3(0.92, 0.98, 1.12) + (l * 0.8 + 0.03) * lamp_light(wp, vec3(0.0, 1.0, 0.0), 0.45); sunlit = l * (1.0 - a);
}
void light() { DIFFUSE_LIGHT += sunlit * mix(1.0, clamp((ATTENUATION - 0.2) / 0.8, 0.0, 1.0), live) / PI; } // the sun lets a fifth through its shade for the soldiers; painted shade has none, so neither has theirs on the ground
