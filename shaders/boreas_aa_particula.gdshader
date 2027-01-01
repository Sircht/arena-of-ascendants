shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tinta;
void vertex(){
 tinta=COLOR;
 vec3 s=vec3(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz),length(MODELVIEW_MATRIX[2].xyz));
 MODELVIEW_MATRIX[0]=vec4(s.x,0,0,0);
 MODELVIEW_MATRIX[1]=vec4(0,s.y,0,0);
 MODELVIEW_MATRIX[2]=vec4(0,0,s.z,0);
}
void fragment(){
 vec2 p=(UV-.5)*2.0;
 float r=dot(p,p);
 float halo=exp(-r*3.5)*(1.0-smoothstep(.55,1.0,r));
 float core=exp(-r*19.0);
 ALBEDO=mix(tinta.rgb,vec3(.75,1.0,.91),core);
 ALPHA=clamp((halo*.65+core*.9)*tinta.a,0.0,1.0);
}
