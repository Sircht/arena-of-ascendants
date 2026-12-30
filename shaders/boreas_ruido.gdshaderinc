// Ruído procedural do estudo aprovado: não usa textura nem partículas externas.
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);}
float fbm(vec2 p){return .6*n2(p)+.28*n2(p*2.03+13.)+.12*n2(p*4.11+27.);}
