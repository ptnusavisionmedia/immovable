// Penerangan yang sama dengan interior.js: lima lampu, dihitung per piksel.
// Vertex color = warna bidang, alpha = pancaran sendiri (tidak ikut disinari).

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;

varying vec3 world;
varying vec3 normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal = mat3(MODEL_MATRIX) * NORMAL;
}

vec3 lamp(vec3 position, vec3 n, vec3 at, vec3 color, float power) {
	vec3 d = at - position;
	float l = max(dot(d, d), 0.01);
	return color * power * (0.16 + 0.84 * max(dot(n, d * inversesqrt(l)), 0.0)) / (0.65 + l);
}

vec4 lit(vec3 p, vec3 surface, vec4 tint, vec2 uv, vec2 pixel) {
	vec3 n = normalize(surface);
	vec4 texel = vec4(1.0);
	if (uv.x >= 0.0) texel = texture(atlas, uv);
	if (texel.a < 0.018) discard;
	vec3 base = tint.rgb * texel.rgb;
	vec3 light = vec3(0.31, 0.345, 0.335) + vec3(0.10, 0.115, 0.10) * max(n.y, 0.0);
	light += lamp(p, n, vec3(-2.6, 3.27, -2.05), vec3(1.0, 0.76, 0.42), 3.2);
	light += lamp(p, n, vec3(2.6, 3.12, -1.9), vec3(1.0, 0.73, 0.4), 2.9);
	light += lamp(p, n, vec3(3.05, 1.86, -0.55), vec3(1.0, 0.83, 0.55), 1.55);
	light += lamp(p, n, vec3(-1.8, 2.28, 1.62), vec3(0.87, 0.86, 0.70), 2.4);
	light += lamp(p, n, vec3(0.25, 2.35, 0.85), vec3(1.0, 0.87, 0.63), 1.25);
	float grain = fract(sin(dot(pixel, vec2(12.2, 8.6))) * 1375.1);
	vec3 color = mix(base * light, base, tint.a) + (grain - 0.5) * 0.011;
	color *= 1.0 - 0.14 * smoothstep(3.0, 5.8, abs(p.x));
	// Renderer Compatibility menampilkan ALBEDO apa adanya, sama seperti WebGL.
	return vec4(clamp(color, 0.0, 1.0), texel.a);
}
