shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
uniform float delta_t;
uniform vec4 cor:source_color;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x);
 float u=clamp(delta_t/.29,0.,1.);
 float k=smoothstep(-.26,0.,delta_t);
 float v=abs(fract(a*1.27324+.5)-.5);
 float forma=1.-smoothstep(.02,.06,abs(r-.96));
 float guia=1.-smoothstep(.01,.035,abs(r-(.9-.76*k)));
 float onda=1.-smoothstep(.01,.08,abs(r-.9*sqrt(u)));
 float estilha=pow(1.-v,18.)*(1.-smoothstep(.1,.91,r))*(1.-smoothstep(.0,.3,u));
 float impacto=(onda+estilha*2.+exp(-5.*r)*2.)*(1.-u);
 ALBEDO=mix(cor.rgb,vec3(1.),clamp(impacto*.42,0.,.9));
 ALPHA=clamp(delta_t<0.?(.52*forma+guia*.58)*k:impacto,0.,1.);
}
