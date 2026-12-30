shader_type spatial;
render_mode unshaded, cull_front;
#include "res://shaders/boreas_recorte.gdshaderinc"
// O contorno segue o mesmo recorte, senão a malha expandida desenha a gaiola de volta.
void vertex(){VERTEX+=NORMAL*.016;}
void fragment(){
    float borda=borda_espectral(UV);
    ALBEDO=mix(vec3(.03,.04,.10),vec3(.06,.48,.38),borda*.6);
}
