shader_type spatial;
render_mode unshaded, cull_front;

// Casca presa à malha, com espessura em metros.
void vertex() {
	VERTEX += NORMAL * 0.036;
}

void fragment() {
	ALBEDO = vec3(0.072, 0.085, 0.15);
}
