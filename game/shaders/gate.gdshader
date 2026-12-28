shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The enemy's gate: planks split one after another as it is beaten, and both leaves fall outward when it gives way
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform vec3 tint : source_color = vec3(1.0); uniform vec3 own : source_color = vec3(0.0); // own: light given back by the field
uniform float iron = 0.0; uniform float worn = 0.0; uniform float fall = 0.0; uniform float jolt = 0.0;
varying vec3 at; varying float inner;
const float SILL = 0.22; const float FACE = -0.15;
void vertex() {
	at = VERTEX; float side = sign(VERTEX.x + 0.0001); float a = fall * 1.50 + jolt * 0.05; // the ground stops it a little short of flat
	vec2 q = vec2(VERTEX.y - SILL, -VERTEX.z - FACE); float c = cos(a), s = sin(a);
	if (a > 0.0) { VERTEX.y = SILL + 0.03 * fall + q.x * c - q.y * s; VERTEX.z = -(FACE + q.x * s + q.y * c); VERTEX.x += side * fall * (0.05 + q.x * 0.12); vec2 n = vec2(NORMAL.y, -NORMAL.z); NORMAL.y = n.x * c - n.y * s; NORMAL.z = -(n.x * s + n.y * c); }
}
float rnd(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	float id = clamp(floor((at.x + 0.6) / 0.1), 0.0, 11.0); float due = 0.14 + 0.72 * mod(id * 5.0 + 3.0, 12.0) / 11.0; float gone = clamp((worn - due) * 2.2, 0.0, 1.0); float char_ = 0.0;
	if (iron < 0.5 && gone > 0.0) {
		float u = floor((at.x + 0.6) * 90.0); float jag = (rnd(u) - 0.5) * 0.13; float mid = 0.52 + 0.30 * rnd(id + 3.0); float half_ = 0.05 + 0.24 * gone; float e = abs(at.y + jag - mid) - half_;
		if (e < 0.0) discard;
		char_ = 1.0 - smoothstep(0.0, 0.05, e);
	}
	vec3 c = iron > 0.5 ? tint : texture(tex, vec2(at.x * 3.0 + id * 0.37, at.y * 0.9 + id * 0.21)).rgb * tint;
	if (iron < 0.5) { float g = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(g) * vec3(1.06, 1.0, 0.92), c, 0.42) * (0.80 + 0.35 * rnd(id + 9.0)) * mix(0.55, 1.0, smoothstep(SILL, SILL + 0.30, at.y)); } // oak gone grey, no two planks alike, damp at the foot
	c = mix(c, vec3(dot(c, vec3(0.333))) * vec3(1.9, 1.5, 1.1) + vec3(0.03, 0.024, 0.016), char_); // fresh wood along the break
	c *= mix(1.0, 0.72, worn * (1.0 - char_)); float shade = mix(1.0, COLOR.r, 0.35 * (1.0 - fall)); ALBEDO = c * shade; EMISSION = c * own * shade * (1.0 - 0.7 * fall); // lying in the open it is lit by the sun itself
	 ROUGHNESS = mix(0.85, 0.5, iron); METALLIC = iron * 0.5; SPECULAR = 0.3;
}
