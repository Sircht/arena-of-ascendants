shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
#include "res://shaders/boreas_recorte.gdshaderinc"
uniform vec4 cor : source_color = vec4(1.,1.,1.,0.);
uniform float forca = 0.;
uniform bool contorno = false;
void fragment(){
    borda_espectral(UV);
    ALBEDO=cor.rgb;
    ALPHA=contorno? forca*smoothstep(.20,.84,1.-max(dot(NORMAL,VIEW),0.)):cor.a;
}
