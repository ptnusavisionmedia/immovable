// Penerangan turret: lima lampu dari interior.js, satu bohlam gantung, dan lampu
// alarm. Dihitung per titik, bukan per piksel, karena per piksel terlalu berat
// untuk GPU ponsel; tools/build_mesh.gd memecah bidang besar supaya tetap halus.
// Vertex color = warna bidang, alpha = pancaran sendiri (tidak ikut disinari).

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
// Karat (merah), jelaga dan lelehan (hijau), goresan (biru).
uniform sampler2D grime : hint_default_black, filter_linear_mipmap, repeat_enable;

// Terang tiap lampu (0–1), diatur room_detail.gd untuk kedipan.
uniform vec4 flick = vec4(1.0);
uniform float flick_e = 1.0;
uniform vec3 bulb_at = vec3(-3.35, 3.5, -0.9);
uniform float bulb_power = 0.0;
uniform vec3 alarm_at = vec3(0.95, 3.74, -2.35);
uniform float alarm_power = 0.0;

varying vec3 shade;
varying float glow;
varying vec2 grime_uv;
varying float dirty;

vec3 lamp(vec3 position, vec3 n, vec3 at, vec3 color, float power) {
	vec3 d = at - position;
	float l = max(dot(d, d), 0.01);
	return color * power * (0.16 + 0.84 * max(dot(n, d * inversesqrt(l)), 0.0)) / (0.65 + l);
}

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// Kaca lampu dan lingkaran cahayanya ikut meredup bersama lampunya.
	float source = 1.0;
	if (distance(p, vec3(-2.6, 3.27, -2.3)) < 1.2) source = flick.x;
	else if (distance(p, vec3(2.6, 3.12, -2.2)) < 0.95) source = flick.y;
	else if (distance(p, vec3(3.05, 1.82, -0.56)) < 0.4) source = flick.z;

	vec3 light = vec3(0.19, 0.22, 0.235) + vec3(0.07, 0.085, 0.09) * max(n.y, 0.0);
	light += lamp(p, n, vec3(-2.6, 3.27, -2.05), vec3(1.0, 0.74, 0.4), 3.7) * flick.x;
	light += lamp(p, n, vec3(2.6, 3.12, -1.9), vec3(1.0, 0.71, 0.38), 3.3) * flick.y;
	light += lamp(p, n, vec3(3.05, 1.86, -0.55), vec3(1.0, 0.83, 0.55), 1.7) * flick.z;
	light += lamp(p, n, vec3(-1.8, 2.28, 1.62), vec3(0.78, 0.84, 0.76), 2.3) * flick.w;
	light += lamp(p, n, vec3(0.25, 2.35, 0.85), vec3(1.0, 0.87, 0.63), 1.3) * flick_e;
	light += lamp(p, n, bulb_at, vec3(1.0, 0.76, 0.46), bulb_power);
	light += lamp(p, n, alarm_at, vec3(1.0, 0.09, 0.03), alarm_power);
	shade = mix(light, vec3(source), COLOR.a) * (1.0 - 0.2 * smoothstep(3.0, 5.8, abs(p.x)));
	glow = mix(1.0, source, step(0.9, COLOR.a));
	dirty = 1.0 - COLOR.a;

	// Noda menempel pada bendanya, jadi tidak bergeser saat roda gigi berputar.
	vec3 local = VERTEX + MODEL_MATRIX[3].xyz;
	vec3 side = abs(NORMAL);
	grime_uv = (side.y > 0.7 ? local.xz : (side.x > 0.7 ? local.zy : local.xy)) * 0.24;
}

vec4 lit(vec4 tint, vec2 uv, vec2 pixel) {
	vec4 texel = vec4(1.0);
	if (uv.x >= 0.0) texel = texture(atlas, uv);
	vec3 base = tint.rgb * texel.rgb;
	// Bidang bergambar (pengukur, peta) hanya kena noda sedikit supaya terbaca.
	vec3 wear = texture(grime, grime_uv).rgb * dirty * (uv.x >= 0.0 ? 0.3 : 1.0);
	base = mix(base, vec3(0.31, 0.16, 0.075), wear.r * 0.5);
	base *= 1.0 - wear.g * 0.4;
	base += wear.b * 0.09;
	// Bintik halus penyamar garis gradasi, tanpa sin() yang mahal.
	float grain = fract(52.98 * fract(dot(pixel, vec2(0.06711, 0.00584))));
	vec3 color = base * shade + (grain - 0.5) * 0.016;
	// Renderer Compatibility menampilkan ALBEDO apa adanya, sama seperti WebGL.
	return vec4(clamp(color, 0.0, 1.0), texel.a);
}
