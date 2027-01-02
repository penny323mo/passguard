shader_type canvas_item;
// The corners of the picture fall away, so that the eye stays where the fight is (PG-REQ-438).
uniform float much = 0.62; uniform vec3 dark : source_color = vec3(0.02, 0.022, 0.045);
void fragment() { vec2 p = (UV - vec2(0.5, 0.52)) * vec2(1.0, 0.94); float l = dot(p, p) * 2.0; COLOR = vec4(dark, much * smoothstep(0.22, 1.05, l)); }
