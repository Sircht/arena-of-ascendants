shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float forca = 1.0;
void fragment(){
 float w=1.-smoothstep(.04,.49,abs(UV.y-.5));
 ALBEDO=mix(vec3(.04,.78,.62),vec3(.82,1.,.93),w*w);
 ALPHA=w*pow(1.-UV.x,1.35)*.95*forca;
}
