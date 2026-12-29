shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
uniform int sinal;
uniform vec4 tom : source_color;

void vertex() {
	float escala = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= escala;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	vec3 cor = tom.rgb;
	if (sinal == 0) {
		for (int i = 0; i < 3; i++) {
			float ang = TIME * 4.5 + float(i) * 2.0944;
			vec2 q = abs(p - vec2(0.72*cos(ang),0.19*sin(ang)));
			float d = q.x + 0.6*q.y;
			if (d < 0.18) {
				a = 1.0;
				cor = mix(tom.rgb,vec3(1.0),step(d,0.095));
			}
		}
	} else if (sinal == 1 || sinal == 2) {
		// Facetas assimétricas. As pontas da pedra se curvam para dentro.
		float x = abs(p.x);
		float h = 0.35-p.y;
		float curva = sinal == 2 ? h*h*0.22 : -h*0.13;
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float v = h + k*0.06;
			float u = x + curva - 0.21 - k*0.24;
			float topo = 0.54 + k*0.32 + 0.10*sign(p.x);
			if (v > abs(u)*0.5 && abs(u) < 0.18*(1.0-v/topo)) {
				cor = tom.rgb * (u < 0.0 ? 0.68 : 1.17);
				if (v > topo*0.64) { cor = mix(cor,vec3(1.0),0.5); }
				a = 0.94;
			}
		}
	} else if (sinal == 3) {
		float x = p.x + 0.04*sin(TIME*3.0+p.y*13.0);
		float y = p.y + 0.09*sin(9.0*x);
		float d = abs(x) + abs(y)*1.35;
		a = (1.0-smoothstep(0.63,0.97,d))*0.78;
		cor *= 0.55 + step(0.4,d)*0.7;
	} else if (sinal == 4) {
		vec2 q = vec2(abs(p.x),p.y);
		float fenda = abs(p.x - 0.11*sin(p.y*7.5));
		if (length(q-vec2(0.34,-0.24)) < 0.43 || (q.y > -0.1 && q.y + q.x < 0.79)) {
			a = 1.0;
			if (fenda < 0.08) { cor *= 0.1; }
			else if (q.y < -0.35) { cor += vec3(0.25,0.1,0.1); }
		}
	} else {
		float fase = TIME*3.4-p.y*7.0+sign(p.x);
		float d = abs(abs(p.x)-0.61+0.09*sin(fase));
		a = (1.0-smoothstep(0.01,0.21,d))*(1.0-p.y*p.y)*(0.7+0.29*cos(fase));
	}
	if (a < 0.01) { discard; }
	ALBEDO = cor;
	ALPHA = a;
}
