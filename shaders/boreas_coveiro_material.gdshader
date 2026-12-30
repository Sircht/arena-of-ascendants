shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
#include "res://shaders/boreas_recorte.gdshaderinc"
uniform sampler2D pintura : source_color, filter_linear_mipmap;
uniform vec4 tinta : source_color = vec4(1.);
uniform vec3 em_base : source_color = vec3(0.);
uniform float rim_forca = .16;
uniform float rim_tinta = .45;
void fragment(){
    float rim=borda_espectral(UV);
    vec3 cor=texture(pintura,UV).rgb*tinta.rgb;
    if(tipo==1){
        float m=texture(mascara_ponta,UV).r;
        float n=fbm(UV*65.+vec2(0.,.045*sin(TIME*1.4)));
        float veio=pow(max(0.,1.-abs(n-.50)*5.),3.)*smoothstep(.42,.95,m)*.15;
        cor=mix(cor,vec3(.06,.82,.66),clamp(rim*.85+veio+m*m*.16,0.,1.));
        cor=mix(cor,vec3(.70,1.,.91),rim*rim*.75);
    }
    ALBEDO=cor; ROUGHNESS=.85; METALLIC=0.;
    RIM=rim_forca; RIM_TINT=rim_tinta;
    EMISSION=em_base+vec3(.05,.60,.46)*rim*.40;
}
