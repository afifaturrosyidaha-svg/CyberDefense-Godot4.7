// Bahan abu-abu untuk badge yang belum diraih.
shader_type canvas_item;
uniform float abu = 0.62;
uniform float campur = 0.5;
uniform float alfa = 0.75;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(mix(g, abu, campur)), c.a * alfa);
}
