// PROFUNDIDADE DAS ILHAS PARTIDAS: o que desce da beirada esfria, escurece e vira a cor do mar de nuvens
// (mar_nuvens.gdshader). Usado pelo penhasco (piso_runas) e pelas pedras presas nele (prop_bioma).
// A névoa vai em "luz", sem sol nem sombra, para bater com o fundo em qualquer lado da ilha. Sem camada transparente.
const vec3 FUNDO_FRIO = vec3(0.42, 0.42, 0.66);
const vec2 FUNDO_FRIO_M = vec2(-0.6, -4.6);          // altura em metros: começa e termina
const vec3 FUNDO_NEVOA = vec3(0.30, 0.40, 0.55);
const vec2 FUNDO_NEVOA_M = vec2(-1.8, -6.2);

void desce_na_nevoa(float y, float tinta, inout vec3 cor, inout vec3 luz) {
	cor *= mix(vec3(1.0), FUNDO_FRIO, smoothstep(-FUNDO_FRIO_M.x, -FUNDO_FRIO_M.y, -y));
	float some = smoothstep(-FUNDO_NEVOA_M.x, -FUNDO_NEVOA_M.y, -(y + 0.9 * (tinta - 0.5))) * 0.94;
	cor *= 1.0 - some;
	luz = mix(luz, FUNDO_NEVOA, some);
}
