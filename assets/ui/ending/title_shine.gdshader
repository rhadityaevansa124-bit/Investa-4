shader_type canvas_item;
// Kilau yang menyapu huruf judul secara diagonal. sweep bergerak dari -0.3 ke 1.5.
uniform float sweep = -0.5;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float x = UV.x + UV.y * 0.35;
	float band = smoothstep(0.16, 0.0, abs(x - sweep));
	c.rgb += vec3(1.0, 0.95, 0.7) * band * 0.6 * c.a;
	COLOR = c;
}
