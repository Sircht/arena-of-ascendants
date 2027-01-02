// Luz em pé na borda do Fim das Eras e na queda das lanças do Aion (assets/aion/efeitos/):
// forte embaixo, some para cima. "tempo" parado = a luz congela junto com a ult.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(0.25, 0.6, 1.0, 1.0);
uniform vec4 brilho : source_color = vec4(0.8, 0.97, 1.0, 1.0);
uniform float tempo = 0.0;
uniform float forca = 1.0;

void fragment() {
	float y = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);   // CylinderMesh: a lateral usa a metade de cima do UV
	float n = texture(ruido, vec2(UV.x * 4.0, y * 0.35 - tempo * 0.5)).r;
	float a = pow(1.0 - y, 1.7) * (0.35 + 0.9 * smoothstep(0.3, 0.75, n));
	float coluna=abs(fract(UV.x*24.+.5)-.5);
	float filete=(1.-smoothstep(.013,.045,coluna))*(1.-smoothstep(.05,.27+.61*n,y));
	float cauda=pow(1.-coluna,9.)*(1.-y);
	a = clamp((a*.32+filete*.64+cauda*.25)*forca, 0.0, 0.91);
	vec3 rgb = mix(cor.rgb, brilho.rgb, smoothstep(0.75, 1.0, 1.0 - y) * 0.8);
	ALBEDO = (rgb+brilho.rgb*filete*.56)*a;
	ALPHA = a * 0.6;
}
