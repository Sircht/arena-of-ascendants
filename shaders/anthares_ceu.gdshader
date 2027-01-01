shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled,depth_draw_never;
#include "anthares_nuvens.gdshaderinc"
void vertex(){
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 POSITION=vec4(VERTEX.xy*2.,-.999999,1.);
#else
 POSITION=vec4(VERTEX.xy*2.,.000001,1.);
#endif
}
void fragment(){ ALBEDO=ceu_duelo(SCREEN_UV); }
