shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
varying vec4 d;
uniform vec4 chama:source_color=vec4(1.,.38,.038,1.);
uniform vec4 sol:source_color=vec4(1.,.93,.56,1.);
void vertex(){ d=INSTANCE_CUSTOM; }
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x);
 float heat=0.;
 float glow=0.;
 if(d.x<0.5){
  float k=clamp(UV.x,.001,.999);
  float y=abs(p.y);
  float taper=pow(sin(3.14159*pow(k,2.1)),.46);
  heat=exp(-y*12./(.1+taper))*taper*2.2;
  glow=exp(-y*4.)*sin(3.14159*k);
 }else if(d.x<1.5){
  vec2 v=abs(p);
  heat=exp(-r*10.)*2.2+pow(max(0.,1.-r),3.)*exp(-v.x*v.y*160.);
  glow=pow(max(0.,1.-r),3.);
 }else{
  float k=fract(a/6.283185+1.);
  float f=d.x<2.5?pow(max(0.,sin(3.14159*clamp((k-.58)*2.381,0.,1.))),1.2):1.;
  float y=abs(r-.82);
  float detail=.65+.25*sin(13.*a+d.z)+.1*cos(39.*a-2.*d.z);
  float w=max(fwidth(r)*.64,d.y*(.18+.82*f)*detail);
  heat=f*exp(-y/w)*1.7;
  glow=f*exp(-y/(.022+3.*w))*.74;
  if(d.x>3.5){
   float ray=pow(max(0.,cos(a*11.+.58*sin(7.*a))),8.);
   heat+=.49*ray*smoothstep(.26,.7,r)*(1.-smoothstep(.7,.88,r))*1.8;
  }
  glow*=1.-smoothstep(.88,1.,r);
 }
 vec3 rgb=chama.rgb*glow+mix(chama.rgb,sol.rgb,smoothstep(.17,1.32,heat))*heat;
 // As faíscas são alongadas. O clarão e os anéis têm contorno radial.
 float limite=d.x<0.5?max(abs(p.x),abs(p.y)):r;
 float cobertura=d.w*(1.-smoothstep(.90,1.,limite));
 if(max(rgb.r,max(rgb.g,rgb.b))*cobertura<.002){discard;}
 ALBEDO=rgb;
 ALPHA=cobertura;
}
