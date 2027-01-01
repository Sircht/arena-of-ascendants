shader_type spatial;
// Sol Vermelho sobre uma única plataforma com borda de brasa.
render_mode cull_disabled, specular_disabled, fog_disabled;

#include "res://shaders/chama_viva.gdshaderinc"
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float relogio;
uniform float sentenca;
uniform sampler2D caminho : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float beira = 12.5;     // até onde o chão ainda está de pé
uniform float anel = 11.0;
varying vec2 no_chao;
varying float profundidade;
varying float lado;

void vertex() {
	VERTEX.xz *= beira;
	VERTEX.y -= .27;
	no_chao = VERTEX.xz;
	profundidade = -VERTEX.y;
	lado = 1. - step(.5, NORMAL.y);
	// Preserva a iluminação da face superior da malha original de lajes.
	if (lado < .5) { NORMAL = vec3(0.,-1.,0.); }
}

void fragment() {
	float d = length(no_chao);
	// A pintura permanece fixa enquanto a borda recua.
	vec4 selo=texture(pintura,no_chao/17.+.5);
	vec3 pedra=texture(caminho,no_chao/8.).rgb;
	vec3 base=mix(pedra,selo.rgb,selo.a);
	float valor=dot(base,vec3(.3,.55,.15));
	float junta=1.-smoothstep(.13,.36,valor);
	float raio_sol=smoothstep(.125,.24,selo.r-selo.g)*selo.a;
	float sol=(1.-smoothstep(1.43,1.50,d))*smoothstep(.12,.37,valor);
	float ouro=1.-smoothstep(.026,.065,abs(d-1.59));
	vec3 carmim=vec3(1.42,.27,.16)*valor;
	vec3 c=base*vec3(1.16,1.115,1.11)+vec3(.075,.067,.073)*smoothstep(.09,.38,valor);
	c=mix(c,carmim,clamp(sol+raio_sol*.82,0.,1.));
	c=mix(c,base*vec3(1.32,.86,.34),ouro);
	float perto=exp(-abs(d-anel)*1.45);
	float sombra=smoothstep(anel-1.8,anel+.5,d);
	c*=mix(vec3(1.0),vec3(.61,.56,.65),sombra);
	float a=atan(no_chao.y,no_chao.x+.00001);
	float pulso=.8+.2*sin(relogio*2.+a*2.);
	float labareda=abs(d-1.8-.13*sin(6.*a+relogio*5.)-.07*sin(11.*a-relogio*4.));
	vec3 brilho=vec3(1.,.27,.045)*junta*perto*pulso;
	brilho+=vec3(1.,.12,.018)*(sol*(.105+.46*sentenca)+sentenca*(exp(-labareda*6.)+.8*raio_sol));
	float limite = abs(d - anel);
	float carga=exp(-abs(d-anel*(1.-sentenca))*3.8)*smoothstep(.001,.14,sentenca);
	brilho+=vec3(1.,.35,.042)*(junta*1.6+.26)*carga;
	brilho += vec3(1.0, 0.30, 0.07) * smoothstep(0.07, 0.03, limite) * 0.8;
	// O ruído modula o calor do metal sem abrir buracos no disco.
	float margem=max(0.,beira-d);
	if (margem<.55){
		vec2 uv=no_chao*1.7+vec2(.17,-.36)*relogio;
		float n=.68*cv_ruido(uv)+.32*cv_ruido(uv*2.7+relogio*.34);
		float faixa=margem+profundidade*.76;
		float halo=1.-smoothstep(.016,.14+.33*n,faixa);
		float fio=1.-smoothstep(.018,.042+.085*n,faixa);
		if(lado>.5){
			c=pedra*vec3(.27,.19,.21);
			brilho=vec3(0.);
		}
		brilho+=vec3(.86,.068,.008)*halo+vec3(1.,.60,.12)*fio*(.53+.47*n);
	}
	ALBEDO = c*.65;
	EMISSION = c*mix(.65,.12,lado) + brilho;
	ROUGHNESS = 0.95;
}
