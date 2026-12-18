shader_type canvas_item;
// Animasi layar ending: satu gambar utuh, tiap area digeser/diskalakan dengan tepi halus
// (falloff) supaya tidak ada sambungan yang terlihat. Koordinat dalam piksel gambar asli.

uniform vec2 img_size = vec2(1672.0, 941.0);
uniform float hover_a = 0.0;   // 0..1 sorotan tombol "Main Lagi"
uniform float hover_b = 0.0;   // 0..1 sorotan tombol "Menu Utama"
uniform float cat_boost = 1.0; // pengali kekuatan lompat kucing (dipakai saat intro)

float fall(vec2 p, vec2 c, vec2 r) {
	float q = length((p - c) / r);
	return 1.0 - smoothstep(0.55, 1.0, q);
}

float fall_rect(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) / h;
	return 1.0 - smoothstep(0.85, 1.15, max(d.x, d.y));
}

void fragment() {
	vec2 p = UV * img_size;
	vec2 q = p;

	// ---- Kucing: melompat kecil bergantian + goyang ----
	vec4 cat_area[5] = vec4[5](
		vec4(545.0, 140.0, 190.0, 110.0),   // kalico koki (kiri atas)
		vec4(1170.0, 165.0, 130.0, 105.0),  // kucing putih (kanan atas)
		vec4(320.0, 790.0, 170.0, 170.0),   // kucing oranye (kiri bawah)
		vec4(815.0, 825.0, 150.0, 115.0),   // kalico bermahkota (tengah bawah)
		vec4(1345.0, 815.0, 150.0, 150.0)   // kucing putih (kanan bawah)
	);
	float amp[5] = float[5](4.0, 4.0, 11.0, 9.0, 11.0);
	float phase[5] = float[5](0.0, 1.4, 2.4, 0.8, 2.0);
	for (int i = 0; i < 5; i++) {
		float f = fall(p, cat_area[i].xy, cat_area[i].zw);
		float s = sin(TIME * 3.0 + phase[i]);
		q.y += pow(max(s, 0.0), 1.5) * amp[i] * f * cat_boost;
		q.x += sin(TIME * 1.6 + phase[i]) * 3.0 * f;
	}

	// ---- Pita "Selamat": bergoyang halus ----
	float fr = fall(p, vec2(840.0, 250.0), vec2(285.0, 40.0));
	q.y += sin(TIME * 2.0 + p.x * 0.012) * 2.0 * fr;

	// ---- Tombol: bernapas pelan, membesar saat disorot ----
	vec2 ca = vec2(632.0, 631.0);
	vec2 cb = vec2(1039.0, 631.0);
	vec2 hb = vec2(205.0, 60.0);
	float ma = fall_rect(p, ca, hb);
	float mb = fall_rect(p, cb, hb);
	float breathe = 0.012 * sin(TIME * 2.6);
	float sa = 1.0 + breathe + 0.04 * hover_a;
	float sb = 1.0 + breathe + 0.04 * hover_b;
	q = mix(q, ca + (q - ca) / sa, ma);
	q = mix(q, cb + (q - cb) / sb, mb);

	vec4 col = texture(TEXTURE, q / img_size);
	col.rgb += vec3(1.0, 0.97, 0.85) * (hover_a * ma + hover_b * mb) * 0.10;
	COLOR = col;
}
