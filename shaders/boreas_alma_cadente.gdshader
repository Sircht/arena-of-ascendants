shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/boreas_forma_alma.gdshaderinc"
uniform float idade = 0.0;
uniform float inimigo = 0.0;
void vertex(){
    vec3 centro=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
    VERTEX=centro+vec3(VERTEX.x*length(MODEL_MATRIX[0].xyz),VERTEX.y*length(MODEL_MATRIX[1].xyz),0.);
}
void fragment(){vec4 c=spectral(vec2(UV.x,1.-UV.y),TIME,0.,idade,inimigo);ALBEDO=c.rgb;ALPHA=c.a;}
