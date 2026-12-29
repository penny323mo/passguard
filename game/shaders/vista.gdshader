shader_type canvas_item;
// The place itself, behind the page that tells of it: the same picture and the same hour as in the battle to come
uniform sampler2D plate : filter_linear_mipmap, repeat_disable; uniform sampler2D dusk : filter_linear_mipmap, repeat_disable;
uniform vec3 sunny = vec3(1.0); uniform vec3 heaven = vec3(1.0); uniform vec4 haze = vec4(0.0); uniform float soak = 0.0; uniform float shade = 0.5; uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
void fragment() {
	vec2 uv = part.xy + UV * part.zw; vec3 c = texture(plate, uv).rgb; float a = pow(max(texture(dusk, uv).r, 0.02), 0.62); vec3 l = c * c * mix(1.0, 0.72, soak);
	l = l * a * heaven * vec3(0.92, 0.98, 1.12) + l * (1.0 - a) * sunny; l = mix(l, haze.rgb * 0.62, haze.a * (0.15 + 0.75 * (1.0 - UV.y)));
	COLOR = vec4(sqrt(l * 1.15) * mix(1.0 - shade, 1.0 - shade * 1.25, smoothstep(0.25, 0.75, UV.y)), 1.0);
}
