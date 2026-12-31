shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float opacity=0.0;
uniform float elapsed=0.0;
uniform float heat=1.0;
uniform float erosion=-0.06;
uniform float radius=5.625;
varying vec2 ground;
void vertex(){ground=VERTEX.xz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 float x=abs(UV.x*2.0-1.0);
 float n=noise(ground*11.0);
 float coarse=noise(ground*3.8);
 float edge=1.0-smoothstep(0.49+0.10*n,1.0,x);
 float wall=1.0-smoothstep(0.39,0.68,x);
 float core=1.0-smoothstep(0.17,0.53+0.09*n,x);
 float active=UV2.x;
 float flow=noise(vec2(UV.y*3.6-elapsed*2.3,UV2.y*4.7))+0.24*noise(ground*14.0+elapsed*0.8);
 float hot=heat*active*(0.65+0.35*smoothstep(0.16,0.76,flow));
 vec3 crack=mix(vec3(0.085,0.041,0.018),vec3(0.015,0.012,0.010),wall);
 vec3 molten=mix(vec3(0.78,0.10,0.012),vec3(1.0,0.55,0.065),smoothstep(0.14,0.80,flow));
 molten=mix(molten,vec3(1.0,0.81,0.22),smoothstep(0.69,1.04,flow));
 vec3 col=mix(crack,vec3(0.34,0.09,0.019),hot*(1.0-smoothstep(0.34,0.8,x))*0.42);
 ALBEDO=mix(col,molten,core*hot);
 float field=0.49*(1.0-clamp(length(ground)/radius,0.0,1.0))+0.36*noise(ground*4.7)+0.15*noise(ground*19.0);
 float remain=smoothstep(erosion-0.018,erosion+0.018,field);
 ALPHA=edge*opacity*mix(0.77,1.0,wall)*(0.87+0.13*coarse)*remain;
 EMISSION=molten*core*hot*0.45;
}
