shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"
uniform float nivel;
uniform float pulso;
void vertex(){
 // A fita acompanha o eixo da lança e mantém o gume legível na câmera alta.
 vec3 eixo = -MODEL_MATRIX[1].xyz;
 vec3 lado = cross(eixo,INV_VIEW_MATRIX[2].xyz);
 lado /= max(length(lado),0.0001);
 vec3 p = MODEL_MATRIX[3].xyz + eixo * (UV.y*1.39-.08)
          + lado*(UV.x-.5)*(.62+.13*nivel);
 POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p,1.);
}
void fragment(){
 float u=UV.y;
 float v=UV.x*2.-1.;
 float t=TIME*3.8;
 vec2 p=vec2(v*3.,u*5.-t);
 float n=cv_ruido(p+vec2(.55*sin(u*10.-t),0.));
 float f=.68*n+.32*cv_ruido(p*2.4+3.);
 float carga=nivel/3.;
 float onda=sin(14.*u-t*2.)*.045+(.5-n)*.16;
 float d=abs(v+onda);
 float perfil=pow(max(0.,sin(PI*pow(u,.72))),.90)*(1.-.42*u);
 float brasa=perfil*(.39+carga*.18+(f-.5)*1.15)-d;
 float fio=perfil*(.105+.09*carga)-abs(v+.45*onda);
 float flash=smoothstep(0.,.15,pulso)*(1.-smoothstep(.01,.16,abs(u-1.+pulso)));
 float calor=max(brasa*.85,fio*4.8)+.28*flash;
 vec3 cor=mix(vec3(.34,.001,.018),vec3(1.,.025,.012),smoothstep(.02,.15,calor));
 cor=mix(cor,vec3(1.,.16,.014),smoothstep(.22,.31,calor));
 cor=mix(cor,vec3(1.,.79,.38),smoothstep(.39,.49,calor));
 // Rasgos que sobem entre o fio e a borda, sem apagar a ponta.
 vec2 q=vec2((v+onda)*4.4+8.,u*8.-t*.94);
 float ruido=.76*cv_ruido(q)+.24*cv_ruido(q*2.25+5.);
 float miolo=smoothstep(.08,.22,u)*(1.-smoothstep(.68,.88,u));
 float abertura=ruido-.48-.5*(1.-miolo);
 abertura=min(abertura,abs(v+.45*onda)-.05);
 abertura=min(abertura,brasa-.042);
 float furo=smoothstep(-.018,.018,abertura);
 float borda_furo=smoothstep(-.065,-.012,abertura)*miolo;
 ALBEDO=mix(cor,vec3(1.,.055,.006),.62*borda_furo);
 ALPHA=(1.-furo)*smoothstep(-.024,.022,max(brasa,fio))*smoothstep(0.,.06,u)*(1.-smoothstep(.94,1.,u))*min(nivel*2.,1.);
}
