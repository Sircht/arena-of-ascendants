shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float idade = 0.0;
uniform float inimigo = 0.0;
// Formas procedurais (UV: x esquerda -> direita, y baixo -> cima).
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);}
float fbm(vec2 p){return .6*n2(p)+.28*n2(p*2.03+13.)+.12*n2(p*4.11+27.);}
vec4 spectral(vec2 p,float t,float mode,float fade,float enemy){
    // No B a cabeça aponta para baixo; no Q, para a direita.
    float u = mode < .5 ? 1.-p.y : p.x;
    float v = mode < .5 ? p.x-.5 : p.y-.5;
    float x = clamp(u,0.,1.);
    float wiggle=sin(x*10.+t*7.)*.038*(1.-x)+sin(x*21.-t*9.)*.022;
    float width = (0.075+0.17*pow(sin(3.14159*x),1.15))*smoothstep(.015,.25,x)*(1.-smoothstep(.91,1.,x));
    float cloud=fbm(vec2(x*11.-t*6.,v*12.+t*1.1));
    float d=abs(v-wiggle)/(max(.004,width)*(0.75+.48*cloud));
    float wispy = (1.-smoothstep(.62,1.4,d)) * smoothstep(.18,.47,cloud) * smoothstep(.015,.12,x) * (1.-smoothstep(.96,1.,x));
    float core = (1.-smoothstep(.12,.55,d))*smoothstep(.23,.7,x)*(1.-smoothstep(.88,.99,x));
    float branch=0.;
    for(int i=0;i<3;i++){
      float f=float(i);
      float path=(f-1.)*(.10+.09*(1.-x))+sin(x*12.+t*8.+f*2.1)*.075*(1.-x);
      float w=.018+.014*sin(3.14*x);
      branch=max(branch,(1.-smoothstep(w,w*2.5,abs(v-path)))*smoothstep(.03,.18,x)*(1.-smoothstep(.65,.94,x))*(.45+.55*cloud));
    }
    float aura=(1.-smoothstep(.55,2.1,d))*.19*cloud;
    float spear_w=(.02+.205*sin(3.14159*clamp((x-.42)/.57,0.,1.)))*smoothstep(.40,.56,x);
    float head_d=abs(v-wiggle*.38)/max(.003,spear_w);
    float spear=(1.-smoothstep(.60,1.,head_d))*smoothstep(.42,.53,x)*(1.-smoothstep(.96,.989,x));
    float headcore=(1.-smoothstep(.06,.35,head_d))*smoothstep(.53,.76,x)*(1.-smoothstep(.975,.995,x));
    float arc1=.078*sin(x*11.+t*11.)*(1.-x);
    float arc2=-arc1;
    float ribbons=max(1.-smoothstep(.008,.020,abs(v-arc1)),1.-smoothstep(.008,.020,abs(v-arc2))) * smoothstep(.025,.14,x)*(1.-smoothstep(.65,.88,x));
    if(mode>.5){wispy*=.7; core=max(core*.62,headcore);branch=max(branch*.8,ribbons*.82);wispy=max(wispy,spear*.91);}
    float a=max(wispy*.83,max(core*.96,max(branch*.76,aura)));
    vec3 c=mix(vec3(.032,.45,.39),vec3(.10,.91,.73),clamp(wispy+branch*.45,0.,1.));
    c=mix(c,vec3(.86,1.,.94),max(core*.96,ribbons*.50*step(.5,mode)));
    float edge=(1.-smoothstep(.05,.22,abs(head_d-.69)))*smoothstep(.49,.80,x)*(1.-smoothstep(.95,.99,x))*step(.5,mode);
    c=mix(c,vec3(.37,1.,.83),edge*.72);a=max(a,edge*.54);
    // Sinal inimigo: vermelho no contorno da cabeça e borda do núcleo, sem tingir a cauda.
    float outline=enemy*max(1.-smoothstep(.09,.25,abs(d-.82)),(1.-smoothstep(.07,.24,abs(head_d-.85)))*step(.5,mode))*smoothstep(.32,.53,x)*(1.-smoothstep(.94,1.,x))*.9;
    c=mix(c,vec3(1.,.19,.19),outline);
    a=max(a,outline);
    float erode=1.-smoothstep(1.-fade*1.25,1.-fade*1.25+.22,cloud);
    a*=mix(1.,erode,fade)*(1.-fade);
    return vec4(c,a);
}
vec4 impact(vec2 uv,float t){
  vec2 p=uv-.5; float r=length(p)*2.;
  float th=atan(p.y,p.x);float n=fbm(p*10.+vec2(t*3.,-t*2.));
  float rad=.20+.63*t; float ring=(1.-smoothstep(.025,.09,abs(r-rad+(.045*n))))*(1.-t);
  float haze=(1.-smoothstep(.13,.8,r))*smoothstep(.20,.65,n)*(1.-t)*.54;
  float spoke=pow(max(0.,sin(th*9.+n*5.+t*3.)),13.)*(1.-smoothstep(.14,.37,abs(r-rad)))*(1.-t)*.44;
  float flash=(1.-smoothstep(0.,.4,r))*(1.-smoothstep(0.,.24,t));
  vec3 cor=mix(vec3(.08,.84,.68),vec3(.85,1.,.94),clamp(ring*.7+flash,0.,1.));
  cor=mix(cor,vec3(1.,.19,.19),inimigo*ring*.85);
  return vec4(cor,max(max(ring*.82,haze),max(spoke,flash*.72)));
}
void fragment(){ vec4 c=impact(UV,idade); ALBEDO=c.rgb; ALPHA=c.a; }
