#include "res://shaders/boreas_ruido.gdshaderinc"
// Recorte em UV do GLB espectral original. 1 = tecido, 2 = anéis da lanterna.
// A ilha dos anéis não é usada pelo miolo, pela ponta, nem pela superfície pintada.
uniform int tipo = 1;
uniform sampler2D mascara_ponta : filter_linear, repeat_disable;
float borda_espectral(vec2 uv) {
    if (tipo == 2) {
        if (uv.x > .7283 && uv.x < .8426 && uv.y > .9563 && uv.y < .9666) { discard; }
        return 0.;
    }
    float m=texture(mascara_ponta,uv).r;
    float n=fbm(uv*65.+vec2(0.,.045*sin(TIME*1.4)));
    float corte=m*.79-.10;
    if(m>.01 && n<corte){discard;}
    return (1.-smoothstep(.016,.15,n-corte))*smoothstep(.20,.66,m);
}
