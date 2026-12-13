# Gera a especificação textura por textura para o ChatGPT (via Muse) gerar as texturas do Unreal/Niagara.
# Saída: docs/vfx/texturas_chatgpt.json e docs/vfx/texturas_chatgpt.md
# Uso: python3 ferramentas/vfx_skills/gerar_spec_texturas.py <raiz_do_repo>
# Onde mudar: a lista TEXTURAS (ordem = prioridade) e a tabela USO_POR_SKILL.
# Regra do pacote: uma textura só é específica de herói/skill quando a forma não sai de uma compartilhada
# com tint/parâmetro. Tudo que é máscara, ruído ou gradiente deve ser gerado por CÓDIGO (Python), não pelo
# gerador de imagem, para os números baterem.
import json
import sys

RAIZ = sys.argv[1] if len(sys.argv) > 1 else "."
SKILLS = json.load(open(f"{RAIZ}/assets/vfx/skills/vfx_skills.json"))["skills"]

PASTA_UE = "/Game/ArenaVFX/Texturas/"
PASTA_GODOT = "res://assets/vfx/ue_fonte/"   # destino sugerido no repo (só depois do QC e do manifesto)

RESTRICOES_BASE = [
    "sem texto, letras, números ou assinatura",
    "sem marca d'água e sem moldura",
    "sem fundo: nada de xadrez de transparência pintado, nada de chão, céu ou cenário",
    "bordas limpas: nenhum pixel com alfa > 0 nas 2 px da borda da imagem (e de cada quadro, se for flipbook)",
    "não imitar arte, efeito, personagem ou logo de jogo existente (BAPBAP é só referência de legibilidade)",
    "não usar imagem de terceiros como referência de entrada",
]

QC_BASE = [
    "tamanho em px exatamente o pedido (conferir no editor de imagem)",
    "modo/canais exatamente os pedidos (RGBA 8 bits ou escala de cinza 8 bits)",
    "registrar no manifesto: data, ferramenta/modelo, prompt exato, nome do arquivo",
]

# Importação padrão por família. pixel = arte de sprite; suave = máscara/gradiente suave; dado = ruído/LUT.
IMPORT = {
    "pixel_rgba": {
        "unreal": "Texture Group: Effects; Compression: UserInterface2D (RGBA) — ou BC7 se a memória apertar; sRGB: ligado; Mip Gen: NoMipmaps; Filter: Nearest; Never Stream: ligado",
        "godot": "Importar como Texture2D; Compress > Mode: Lossless; Mipmaps: desligado; no material/shader: filter_nearest; alfa reto (não marcar Premult Alpha)",
    },
    "suave_rgba": {
        "unreal": "Texture Group: Effects; Compression: BC7 (ou Default/DXT5); sRGB: ligado; Mip Gen: FromTextureGroup (mips ligados); Filter: Default (bilinear)",
        "godot": "Compress > Mode: Lossless (VFX pequeno, evita artefato no alfa); Mipmaps: ligado; filter_linear_mipmap no shader",
    },
    "mascara_cinza": {
        "unreal": "Texture Group: Effects; Compression: Grayscale (G8) ou Masks; sRGB: DESLIGADO (dado linear); Mip Gen: FromTextureGroup; Filter: Default",
        "godot": "Compress > Mode: Lossless; Mipmaps: ligado; ler o canal R no shader (hint_default_black, sem source_color)",
    },
    "mascara_cinza_pixel": {
        "unreal": "Texture Group: Effects; Compression: Grayscale (G8); sRGB: DESLIGADO; Mip Gen: NoMipmaps; Filter: Nearest",
        "godot": "Compress > Mode: Lossless; Mipmaps: desligado; filter_nearest; ler o canal R (sem source_color)",
    },
    "lut": {
        "unreal": "Texture Group: ColorLookupTable; Compression: VectorDisplacementmap (RGBA8, sem compressão); sRGB: ligado; Mip Gen: NoMipmaps; Filter: Default; Address X: Clamp",
        "godot": "Compress > Mode: Lossless; Mipmaps: desligado; repeat desligado (clamp); source_color no shader",
    },
}


def tex(**k):
    k.setdefault("tileavel", False)
    k.setdefault("flipbook", None)
    k.setdefault("restricoes_extra", [])
    k.setdefault("qc_extra", [])
    return k


# ---------------------------------------------------------------------------------------------
# LISTA EM ORDEM DE PRIORIDADE (P0 = sem ela vários sistemas não montam; P1 = melhora muito; P2 = acabamento)
# ---------------------------------------------------------------------------------------------
TEXTURAS = [
    # ===================== COMPARTILHADAS =====================
    tex(id="C01", prioridade="P0", grupo="compartilhada", arquivo="T_VFX_Mascara_Brilho_Radial.png",
        efeito="Brilho/núcleo genérico (glow, faísca suave, núcleo de projétil, flash de impacto)",
        uso="Sprite Renderer de quase todos os NS_ (emissores 'Nucleo', 'Flash', 'Brilho'); M_VFX_Aditivo param Textura; tint por Particle Color",
        tamanho="128 × 128", formato="PNG 8 bits, 1 canal (escala de cinza)", espaco_cor="Linear (sRGB desligado)",
        canais="R(=L): intensidade 0..255; sem alfa (o material usa o próprio valor como opacidade)",
        alfa="sem canal alfa; fundo PRETO (0) = invisível", importacao="mascara_cinza",
        tipo="Máscara radial suave: valor = 255 · (1 − smoothstep(0, 1, r))^2, r = distância ao centro / 60 px; centro em (64,64); a partir de r ≥ 60 px valor 0",
        pivo="centro (64,64), simétrica (sem orientação)",
        prompt="Use Python (Pillow + numpy), não o gerador de imagem. Gere uma imagem 128×128 em escala de cinza (modo 'L'). Para cada pixel calcule r = distância ao centro (63.5, 63.5) dividida por 60. valor = 255*(1 - smoothstep(0,1,r))**2, com smoothstep(a,b,x)=t*t*(3-2t), t=clamp((x-a)/(b-a),0,1). Pixels com r>=1 ficam 0. Salve como T_VFX_Mascara_Brilho_Radial.png (PNG, modo L, sem alfa) e me entregue o arquivo e o código.",
        qc_extra=["pixel central = 255; cantos e as 4 px da borda = 0", "perfil radial monotônico (sem anéis/banding visível)"]),

    tex(id="C02", prioridade="P0", grupo="compartilhada", arquivo="T_VFX_Mascara_Anel.png",
        efeito="Anel suave (telegraph de área, onda de choque, borda de zona)",
        uso="M_VFX_Telegraph_Chao (borda) e Mesh Renderer de SM_vfx_anel / SM_vfx_quad_chao em war_r, arc_r, mag_r, dk_r, dk_e, brom_q, brom_e, brom_r, ves_r; escala via User.Raio_m",
        tamanho="256 × 256", formato="PNG 8 bits, escala de cinza", espaco_cor="Linear",
        canais="R(=L): intensidade do anel", alfa="sem alfa; fundo PRETO", importacao="mascara_cinza",
        tipo="Máscara de anel radial vista DE CIMA (círculo perfeito, não elipse: o achatamento de 50° vem da câmera no Unreal). Raio do anel = 0,88 do raio máximo (r_max = 124 px); espessura total 10% (0,83..0,93) com perfil gaussiano (sigma = 0,025 em unidades de r); interior 0",
        pivo="centro (128,128); vista de cima; sem orientação",
        prompt="Use Python (Pillow + numpy), não o gerador de imagem. Imagem 256×256 modo 'L'. r = distância ao centro (127.5,127.5) / 124. valor = 255*exp(-((r-0.88)**2)/(2*0.025**2)); zere onde r>1. Círculo perfeito visto de cima (não elipse). Salve T_VFX_Mascara_Anel.png e me entregue o arquivo e o código.",
        qc_extra=["círculo perfeito (largura = altura do anel)", "pico 255 em r≈0,88; centro e cantos = 0"]),

    tex(id="C03", prioridade="P0", grupo="compartilhada", arquivo="T_VFX_Ruido_Perlin_Tile.png",
        efeito="Ruído para erosão/dissolve, distorção de UV e variação de opacidade",
        uso="Todos os materiais (param Ruido): Dynamic Parameter 'Erosao' de todas as 30 MI_; panner na névoa (dk_s), fumaça e coluna do brom_r",
        tamanho="256 × 256", formato="PNG 8 bits, escala de cinza", espaco_cor="Linear",
        canais="R(=L): ruído 0..255", alfa="sem alfa", importacao="mascara_cinza", tileavel=True,
        tipo="Ruído fBm de Perlin/value TILEÁVEL: 4 oitavas, frequência base 4 períodos por imagem, ganho 0,5, lacunaridade 2, seed 20261213; normalizar para 0..255 e aplicar contraste com níveis (5º percentil → 0, 95º → 255)",
        pivo="sem pivô (textura de dados tileável)",
        prompt="Use Python (numpy), não o gerador de imagem. Gere ruído fBm tileável 256×256: some 4 oitavas de ruído de gradiente periódico (períodos 4, 8, 16, 32 células na imagem), amplitudes 1, 0.5, 0.25, 0.125, seed 20261213. O ruído precisa ser periódico (a borda esquerda emenda com a direita e a de cima com a de baixo). Normalize: valor no 5º percentil vira 0 e no 95º vira 255 (clamp). Salve T_VFX_Ruido_Perlin_Tile.png modo 'L'. Monte também uma prévia 512×512 com a textura repetida 2×2 para eu conferir a emenda, e me entregue os dois arquivos e o código.",
        restricoes_extra=["costura invisível quando repetida 2×2"],
        qc_extra=["prévia 2×2 sem costura (diferença média entre colunas 0 e 255 ≈ diferença entre colunas vizinhas)", "histograma ocupa 0..255"]),

    tex(id="C04", prioridade="P0", grupo="compartilhada", arquivo="FB_VFX_Corte_Arco.png",
        efeito="Corte em crescente (slash) com rastro que some",
        uso="Sprite Renderer + SubUV em war_b (3 golpes, 3º com escala 1,4), ves_b (2 cortes + giro), ves_q (duas instâncias rotacionadas ±35° = X), brom_b (martelada, escala 1,3), ves_r (3 cortes); M_VFX_Aditivo; tint por herói via Particle Color",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco/cinza claro (o tint dá a cor; núcleo 255, corpo 200–230); A: forma do corte", alfa="straight (alfa reto), fundo TRANSPARENTE com RGB=0 onde A=0",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 24, "modo": "one-shot", "ordem": "esquerda→direita, cima→baixo (quadro 0 no canto superior esquerdo)"},
        tipo="Flipbook de máscara colorível: q0 começo do arco fino → q2–q3 arco cheio (~150°) com borda de ataque grossa → q4–q7 rastro afina e some do início para a ponta",
        pivo="centro do quadro = ombro do herói; o corte varre de cima para baixo à DIREITA do centro, abrindo para +X (direita)",
        prompt="Pixel art, folha de sprites 512x256 com 8 quadros de 128x128 em grade 4 colunas x 2 linhas, leitura da esquerda para a direita e de cima para baixo. Animação de um corte de espada em forma de meia-lua (crescente) varrendo da parte de cima para a parte de baixo, aberto para a direita, centro do arco no centro do quadro. Quadro 1: traço fino começando; quadros 3 e 4: arco cheio com borda de ataque grossa e brilhante; quadros 5 a 8: o rastro afina e desaparece do começo até a ponta. Cores: SOMENTE branco e tons de cinza claro (núcleo branco puro, corpo cinza claro), porque a cor será aplicada no motor. Fundo totalmente transparente (PNG com canal alfa real), contornos limpos sem anti-aliasing borrado, sem texto, sem marca d'água, sem sombra, sem chão. Cada quadro com pelo menos 2 px de margem transparente.",
        qc_extra=["8 quadros não vazios; arco legível em 128 px", "teste com tint #ffc766 (war), #54f0ff (ves), #ff8c40 (brom) sobre areia #d9c49a e grama #5f8f4e: contraste visível"]),

    tex(id="C05", prioridade="P0", grupo="compartilhada", arquivo="FB_VFX_Onda_Choque_Chao.png",
        efeito="Onda de choque no chão (anel que expande + rachaduras + poeira), vista de cima",
        uso="Mesh Renderer (SM_vfx_quad_chao deitado) + SubUV em war_r (impacto), brom_q (Terremoto), brom_r (ondas do Colosso), dk_e (explosão do teleporte), ves_r (aparição); war_q usa a mesma folha recortada pelo cone do M_VFX_Telegraph_Chao (Arco_graus=130); M_VFX_Translucido_Blend",
        tamanho="1024 × 512 (quadro 256 × 256)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco/cinza claro (tint por herói); A: anel + rachaduras + poeira", alfa="straight, fundo transparente (RGB=0 onde A=0)",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 16, "modo": "one-shot", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Flipbook de chão VISTO DE CIMA (círculo, não elipse; a inclinação é da câmera): q0 flash pequeno no centro → q1–q4 anel expande de 15% a 90% do quadro com rachaduras radiais → q5–q7 anel esmaece, rachaduras ficam e somem",
        pivo="centro do quadro = ponto de impacto; sem orientação (radial)",
        prompt="Pixel art, folha de sprites 1024x512 com 8 quadros de 256x256 em grade 4x2, leitura esquerda→direita e cima→baixo. Vista exatamente DE CIMA (top-down ortográfico, círculos perfeitos). Animação de uma onda de choque no chão: quadro 1 um clarão pequeno no centro; quadros 2 a 5 um anel que se expande do centro até quase a borda do quadro, deixando rachaduras finas que saem do centro em raios irregulares e alguns grãos de poeira; quadros 6 a 8 o anel enfraquece e some, as rachaduras desbotam por último. Cores: SOMENTE branco e cinzas claros (a cor é aplicada no motor). Fundo totalmente transparente com canal alfa real, sem chão desenhado, sem texto, sem marca d'água. Margem transparente de 2 px em cada quadro.",
        qc_extra=["anel circular (proporção 1:1) em todos os quadros", "anel do q4 ocupa ~90% do quadro sem tocar a borda"]),

    tex(id="C06", prioridade="P0", grupo="compartilhada", arquivo="FB_VFX_Fumaca_Puff.png",
        efeito="Baforada de fumaça/poeira",
        uso="Emissores 'Poeira'/'Fumaca' em war_q, war_r, war_s, arc_s, brom_b, brom_q, brom_r, brom_s, dk_s (névoa, tint roxo), mag_s/ves_s (resto do blink), dk_r (fim); M_VFX_Translucido_Blend com Erosao",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: cinza médio-claro com luz em cima (tint multiplica); A: densidade da fumaça", alfa="straight, fundo transparente",
        importacao="suave_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 14, "modo": "one-shot", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Flipbook: bolha de fumaça forma (q0–q2), cresce e se divide em lóbulos (q3–q5), dissolve em fiapos (q6–q7)",
        pivo="centro do quadro; sem orientação",
        prompt="Pixel art suave, folha 512x256 com 8 quadros de 128x128 em grade 4x2 (esquerda→direita, cima→baixo). Uma baforada de fumaça/poeira: quadros 1-3 uma nuvem redonda se formando no centro, quadros 4-6 ela cresce e se divide em 3-4 lóbulos, quadros 7-8 se desfaz em fiapos até sumir. Cores: SOMENTE cinzas (luz no topo de cada lóbulo, sombra embaixo), sem cor, porque o motor aplica a cor. Fundo totalmente transparente com alfa real, bordas do alfa limpas, sem texto, sem marca d'água, 2 px de margem em cada quadro.",
        qc_extra=["sem halo escuro na franja do alfa (RGB na borda = cinza da fumaça, não preto)"]),

    tex(id="C07", prioridade="P0", grupo="compartilhada", arquivo="T_VFX_Faixa_Rastro.png",
        efeito="Rastro de ribbon (projétil, dash, corrente de energia)",
        uso="Ribbon Renderer em arc_b, arc_q, mag_b, mag_q, dk_b, dk_q (energia sob os elos), war_s, arc_s, brom_s, dk_s, ves_s; UV U ao longo do rastro (0 = cabeça)",
        tamanho="256 × 64", formato="PNG 8 bits, escala de cinza", espaco_cor="Linear",
        canais="R(=L): intensidade", alfa="sem alfa; fundo preto", importacao="mascara_cinza",
        tipo="Gradiente: em X (U) 255 na esquerda (cabeça, x=0) caindo para 0 em x=255 com curva (1−u)^1,5; em Y perfil gaussiano centrado em y=31,5 com sigma 12 px (bordas de cima/baixo ≈0)",
        pivo="cabeça do rastro em x=0 (esquerda); rastro se estende para +U",
        prompt="Use Python (numpy + Pillow), não o gerador de imagem. Imagem 256x64 modo 'L'. u = x/255, v = (y-31.5)/12. valor = 255*((1-u)**1.5)*exp(-0.5*v*v). Salve T_VFX_Faixa_Rastro.png e me entregue o arquivo e o código.",
        qc_extra=["coluna x=0 tem pico 255 no meio; coluna x=255 = 0", "linhas y=0 e y=63 < 10"]),

    tex(id="C08", prioridade="P0", grupo="compartilhada", arquivo="FB_VFX_Impacto_Estouro.png",
        efeito="Estouro de impacto (hit) com estrela e lascas de luz",
        uso="Sistemas filhos NS_<id>_Impacto: mag_b, mag_q (escala 1,6), dk_b, arc_b, arc_q, brom_b, war_b (3º golpe), ves_b (explosão de Sombra), war_s/brom_s (colisão); M_VFX_Aditivo",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco/cinza claro; A: forma", alfa="straight, fundo transparente", importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 20, "modo": "one-shot", "ordem": "esquerda→direita, cima→baixo"},
        tipo="q0 ponto branco → q1–q2 estrela de 4–6 pontas + anel fino → q3–q5 lascas de luz voando para fora → q6–q7 restos se apagam",
        pivo="centro do quadro = ponto de contato; radial",
        prompt="Pixel art, folha 512x256 com 8 quadros de 128x128 em grade 4x2 (esquerda→direita, cima→baixo). Efeito de impacto de golpe: quadro 1 um ponto de luz no centro; quadros 2-3 uma estrela de luz de 4 a 6 pontas com um anel fino em volta; quadros 4-6 pequenas lascas de luz voando para fora; quadros 7-8 os restos se apagando. SOMENTE branco e cinza claro (cor aplicada no motor). Fundo totalmente transparente com alfa real, sem texto, sem marca d'água, 2 px de margem por quadro.",
        qc_extra=["lê como 'acerto' a 64 px de largura (tamanho de um projétil no jogo)"]),

    tex(id="C09", prioridade="P1", grupo="compartilhada", arquivo="FB_VFX_Blink_Vortice.png",
        efeito="Implosão/explosão de teleporte (some e aparece)",
        uso="mag_s (Blink, tint gelo), ves_s (Passo Sombrio, tint roxo/ciano), dk_e (teleporte do Passo Sombrio), ves_r (some/aparece); quadros 0–3 = sumir na origem, 4–7 = aparecer no destino (dois emissores com SubUV com faixas diferentes)",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco/cinza claro; A: forma", alfa="straight, fundo transparente", importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 20, "modo": "one-shot (dividido: 0–3 sumir, 4–7 aparecer)", "ordem": "esquerda→direita, cima→baixo"},
        tipo="q0–q3: espiral de partículas sendo sugada para o centro até um ponto; q4–q7: ponto explode em anel e espiral para fora, some",
        pivo="centro do quadro = posição do herói (altura do peito); radial",
        prompt="Pixel art, folha 512x256 com 8 quadros de 128x128 em grade 4x2 (esquerda→direita, cima→baixo). Efeito de teleporte: quadros 1-4 um redemoinho de partículas e faixas sendo sugado em espiral para o centro até virar um ponto; quadros 5-8 o ponto explode em um anel e faixas em espiral para fora, que somem. SOMENTE branco e cinza claro (cor aplicada no motor). Fundo transparente com alfa real, sem texto, sem marca d'água, 2 px de margem por quadro.",
        qc_extra=["q3 é o menor (quase ponto) e q4 começa do ponto: sem salto ao trocar de emissor"]),

    tex(id="C10", prioridade="P1", grupo="compartilhada", arquivo="T_VFX_Ruido_Voronoi_Tile.png",
        efeito="Células para gelo rachado, rocha e rachaduras de chão",
        uso="M_VFX_Translucido_Blend/mesh: muro e cristais de gelo (mag_e, mag_r, mag_q), rachaduras (war_r, brom_q, brom_r), superfície do escudo (war_e) via param Ruido2",
        tamanho="256 × 256", formato="PNG 8 bits, escala de cinza", espaco_cor="Linear",
        canais="R(=L): F2−F1 do Voronoi (bordas das células claras)", alfa="sem alfa", importacao="mascara_cinza", tileavel=True,
        tipo="Voronoi/Worley TILEÁVEL: 24 pontos de semente em toro 256×256, seed 7; valor = clamp((F2−F1)/12 px, 0, 1) invertido (borda da célula = 255, miolo = 0), leve blur 1 px",
        pivo="sem pivô (tileável)",
        prompt="Use Python (numpy + Pillow), não o gerador de imagem. Gere ruído Voronoi tileável 256x256: 24 pontos aleatórios (seed 7) num toro (distância com wrap nas duas direções). Para cada pixel calcule F1 e F2 (1ª e 2ª menor distância). valor = 255*(1 - clamp((F2-F1)/12, 0, 1)) e aplique blur gaussiano de raio 1. Salve T_VFX_Ruido_Voronoi_Tile.png modo 'L' e uma prévia 2x2 512x512. Entregue arquivos e código.",
        restricoes_extra=["costura invisível quando repetida 2×2"],
        qc_extra=["prévia 2×2 sem costura", "linhas claras finas (2–4 px) separando células escuras"]),

    tex(id="C11", prioridade="P1", grupo="compartilhada", arquivo="T_VFX_Linhas_Velocidade.png",
        efeito="Linhas de velocidade de dash",
        uso="Sprite (Velocity Aligned) nos 6 dashes: war_s, arc_s, mag_s (rastro curto), dk_s, brom_s, ves_s; M_VFX_Aditivo, tint por herói",
        tamanho="256 × 64", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco; A: 6–8 linhas horizontais de comprimentos diferentes", alfa="straight, fundo transparente", importacao="pixel_rgba",
        tipo="Linhas horizontais retas de 2 px de espessura, comprimentos 60–220 px, mais opacas à direita (frente) e sumindo para a esquerda",
        pivo="frente do movimento = +X (direita); pivô no meio da borda direita",
        prompt="Pixel art, imagem 256x64: 7 linhas horizontais retas de 2 px de espessura, comprimentos variados entre 60 e 220 px, todas alinhadas pela ponta direita, opacas na ponta direita e desaparecendo em direção à esquerda (linhas de velocidade). SOMENTE branco. Fundo totalmente transparente com alfa real, sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["linhas perfeitamente horizontais, sem anti-aliasing borrado"]),

    tex(id="C12", prioridade="P1", grupo="compartilhada", arquivo="T_VFX_Lasca_Rocha.png",
        efeito="Lascas de pedra/terra voando (debris)",
        uso="Sprite (ou Mesh SM_vfx_estilhaco com esta textura) em war_r, war_q, brom_b (2º golpe), brom_q, brom_r, brom_s; cor do bioma por tint (M_VFX_Translucido_Blend)",
        tamanho="256 × 64 (4 variações de 64 × 64 lado a lado; SubUV aleatório, não animado)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: pedra em cinza neutro com luz em cima e contorno 1 px mais escuro; A: forma", alfa="straight, fundo transparente", importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 1 linha", "quadros": 4, "fps": 0, "modo": "variação aleatória (Sub UV Random), sem animar", "ordem": "esquerda→direita"},
        tipo="4 lascas de pedra pontudas e irregulares, tamanhos 30–50 px, em cinza neutro",
        pivo="centro de cada quadro; sem orientação (gira no Niagara)",
        prompt="Pixel art, imagem 256x64 com 4 quadros de 64x64 lado a lado: em cada quadro uma lasca de pedra pontuda e irregular diferente (30 a 50 px), em tons de CINZA neutro, luz vindo de cima, contorno de 1 px mais escuro. Fundo totalmente transparente com alfa real, sem texto, sem marca d'água, 2 px de margem por quadro.",
        qc_extra=["contorno escuro presente (legível sobre areia clara)"]),

    tex(id="C13", prioridade="P1", grupo="compartilhada (por elemento)", arquivo="T_VFX_Gradiente_Fogo.png",
        efeito="Rampa de cor sobre a vida (Color from Curve/LUT) — fogo/brasa",
        uso="Scale Color / Sample Texture LUT em todos os NS_ de war_* e brom_*; M_VFX_Aditivo param RampaCor",
        tamanho="256 × 4", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: cor; A: opacidade sobre a vida", alfa="straight; sem fundo (é LUT)", importacao="lut",
        tipo="Gradiente linear em X (u = idade normalizada da partícula), 4 linhas iguais. Stops RGB: 0,00 #fff4d6; 0,15 #ffc766; 0,45 #ff8c40; 0,75 #ff4026; 1,00 #5a1a10. Alfa: 0,00 → 0; 0,06 → 255; 0,70 → 255; 1,00 → 0 (lineares)",
        pivo="u=0 nascimento, u=1 morte",
        prompt="Use Python (numpy + Pillow). Imagem 256x4 RGBA. Para cada x, u=x/255. Interpole a cor linearmente (em sRGB) entre os stops: 0.00 #fff4d6, 0.15 #ffc766, 0.45 #ff8c40, 0.75 #ff4026, 1.00 #5a1a10. Alfa linear entre: 0.00→0, 0.06→255, 0.70→255, 1.00→0. As 4 linhas iguais. Salve T_VFX_Gradiente_Fogo.png e entregue arquivo e código.",
        qc_extra=["valores de x=0, 38, 115, 191, 255 batem com os stops (±2)"]),

    tex(id="C14", prioridade="P1", grupo="compartilhada (por elemento)", arquivo="T_VFX_Gradiente_Gelo.png",
        efeito="Rampa de cor sobre a vida — gelo", uso="Todos os NS_ de mag_*",
        tamanho="256 × 4", formato="PNG 8 bits RGBA", espaco_cor="sRGB", canais="RGB: cor; A: opacidade", alfa="straight; LUT", importacao="lut",
        tipo="Stops RGB: 0,00 #f0fbff; 0,20 #8ce0ff; 0,60 #2f7dff; 1,00 #10285a. Alfa: 0→0; 0,06→255; 0,70→255; 1,00→0",
        pivo="u=0 nascimento, u=1 morte",
        prompt="Use Python (numpy + Pillow). Imagem 256x4 RGBA, u=x/255. Cor linear entre: 0.00 #f0fbff, 0.20 #8ce0ff, 0.60 #2f7dff, 1.00 #10285a. Alfa: 0.00→0, 0.06→255, 0.70→255, 1.00→0. 4 linhas iguais. Salve T_VFX_Gradiente_Gelo.png e entregue arquivo e código.",
        qc_extra=["stops conferidos (±2)"]),

    tex(id="C15", prioridade="P1", grupo="compartilhada (por elemento)", arquivo="T_VFX_Gradiente_Sombra.png",
        efeito="Rampa de cor sobre a vida — sombra/eclipse", uso="Todos os NS_ de dk_* e a parte roxa de ves_* (Sombra, Marca, Dança)",
        tamanho="256 × 4", formato="PNG 8 bits RGBA", espaco_cor="sRGB", canais="RGB: cor; A: opacidade", alfa="straight; LUT", importacao="lut",
        tipo="Stops RGB: 0,00 #f3e6ff; 0,20 #b866ff; 0,55 #9a4dff; 0,80 #3a0f6e; 1,00 #12041f. Alfa: 0→0; 0,06→255; 0,70→255; 1,00→0",
        pivo="u=0 nascimento, u=1 morte",
        prompt="Use Python (numpy + Pillow). Imagem 256x4 RGBA, u=x/255. Cor linear entre: 0.00 #f3e6ff, 0.20 #b866ff, 0.55 #9a4dff, 0.80 #3a0f6e, 1.00 #12041f. Alfa: 0.00→0, 0.06→255, 0.70→255, 1.00→0. 4 linhas iguais. Salve T_VFX_Gradiente_Sombra.png e entregue arquivo e código.",
        qc_extra=["stops conferidos (±2)"]),

    tex(id="C16", prioridade="P1", grupo="compartilhada (por elemento)", arquivo="T_VFX_Gradiente_Natureza.png",
        efeito="Rampa de cor sobre a vida — vento/natureza", uso="Todos os NS_ de arc_*",
        tamanho="256 × 4", formato="PNG 8 bits RGBA", espaco_cor="sRGB", canais="RGB: cor; A: opacidade", alfa="straight; LUT", importacao="lut",
        tipo="Stops RGB: 0,00 #f4ffe0; 0,25 #ccff80; 0,65 #3fbf6a; 1,00 #123d24. Alfa: 0→0; 0,06→255; 0,70→255; 1,00→0",
        pivo="u=0 nascimento, u=1 morte",
        prompt="Use Python (numpy + Pillow). Imagem 256x4 RGBA, u=x/255. Cor linear entre: 0.00 #f4ffe0, 0.25 #ccff80, 0.65 #3fbf6a, 1.00 #123d24. Alfa: 0.00→0, 0.06→255, 0.70→255, 1.00→0. 4 linhas iguais. Salve T_VFX_Gradiente_Natureza.png e entregue arquivo e código.",
        qc_extra=["stops conferidos (±2)"]),

    tex(id="C17", prioridade="P1", grupo="compartilhada (por elemento)", arquivo="T_VFX_Gradiente_Ciano.png",
        efeito="Rampa de cor sobre a vida — lâminas ciano da Vesper", uso="Parte ciano de ves_b, ves_q, ves_r, ves_s",
        tamanho="256 × 4", formato="PNG 8 bits RGBA", espaco_cor="sRGB", canais="RGB: cor; A: opacidade", alfa="straight; LUT", importacao="lut",
        tipo="Stops RGB: 0,00 #f0ffff; 0,25 #54f0ff; 0,70 #9a4dff; 1,00 #2a0f55. Alfa: 0→0; 0,06→255; 0,70→255; 1,00→0",
        pivo="u=0 nascimento, u=1 morte",
        prompt="Use Python (numpy + Pillow). Imagem 256x4 RGBA, u=x/255. Cor linear entre: 0.00 #f0ffff, 0.25 #54f0ff, 0.70 #9a4dff, 1.00 #2a0f55. Alfa: 0.00→0, 0.06→255, 0.70→255, 1.00→0. 4 linhas iguais. Salve T_VFX_Gradiente_Ciano.png e entregue arquivo e código.",
        qc_extra=["stops conferidos (±2)"]),

    # ===================== ESPECÍFICAS =====================
    tex(id="E01", prioridade="P0", grupo="específica", heroi="dk", arquivo="FB_dk_r_Buraco_Negro.png",
        efeito="Eclipse (dk_r): disco escuro com borda brilhante e espiral sugando",
        uso="Sprite (Facing: camera) central do NS_dk_r, SubUV com loop 1–2 durante User.Duracao_s=1,4 s após atraso 0,78 s; M_VFX_Translucido_Blend (núcleo precisa ESCURECER o chão, por isso não é aditivo); a explosão final usa C05+C08",
        tamanho="1024 × 512 (quadro 256 × 256)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: núcleo quase preto #12041f, borda #b866ff → #f3e6ff, espiral #9a4dff (cor final, não tint); A: disco + espiral", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 12, "modo": "intro 0 → loop 1–2 → saída 3–7 (colapso)", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Vista de cima: q0 ponto escuro com anel fino; q1–q2 disco escuro (~55% do quadro) com borda brilhante e 3 braços de espiral girando (q2 = q1 girado 20°, fecha o loop); q3–q7 disco encolhe, borda pisca e colapsa num ponto",
        pivo="centro do quadro = centro da área (User.Raio_m = 4,2 m ↔ borda do disco em 55% do quadro)",
        prompt="Pixel art, folha 1024x512 com 8 quadros de 256x256 em grade 4x2 (esquerda→direita, cima→baixo), vista de cima. Um buraco negro mágico: quadro 1 um ponto escuro com um anel fino roxo; quadros 2 e 3 um disco quase preto (#12041f) ocupando cerca de metade do quadro, com borda roxa brilhante (#b866ff até #f3e6ff) e 3 braços de espiral roxa (#9a4dff) girando para dentro (o quadro 3 é o quadro 2 girado 20 graus, para repetir em loop); quadros 4 a 8 o disco encolhe, a borda pisca e tudo colapsa num ponto. Fundo totalmente transparente com alfa real, sem texto, sem marca d'água, sem estrelas de fundo, 2 px de margem por quadro.",
        restricoes_extra=["não parecer planeta, olho ou logo"],
        qc_extra=["loop q1↔q2 sem salto", "núcleo escuro visível sobre pedra escura #3a3a44 (precisa da borda brilhante)"]),

    tex(id="E02", prioridade="P0", grupo="específica", heroi="war", arquivo="FB_war_e_Escudo_Runico.png",
        efeito="Guarda de Ferro (war_e): cúpula de escudo rúnico na frente do herói",
        uso="Sprite (Facing: camera) do NS_war_e preso ao herói enquanto segura; SubUV intro 0–1, loop 2–5, quebra 6–7 (quebra quando solta ou parry); M_VFX_Aditivo com tint #ffc766; parry dispara C08",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: branco/cinza claro (tint dá o dourado); A: cúpula semitransparente (miolo A≈60) + borda e runas opacas", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 14, "modo": "intro 0–1 → loop 2–5 → quebra 6–7", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Meia-cúpula hexagonal vista de frente-cima (50°): q0–q1 surge de baixo; q2–q5 runas angulares (sem letras reais) acendem em sequência na borda; q6–q7 trinca e estilhaça",
        pivo="base da cúpula = borda de baixo do quadro (pés do herói); centro horizontal",
        prompt="Pixel art, folha 512x256 com 8 quadros de 128x128 em grade 4x2 (esquerda→direita, cima→baixo). Uma meia-cúpula de energia feita de placas hexagonais, vista de frente e um pouco de cima, base apoiada na borda de baixo do quadro: quadros 1-2 a cúpula sobe do chão; quadros 3-6 símbolos geométricos angulares (não letras de nenhum alfabeto) acendem um de cada vez ao longo da borda, repetindo em loop; quadros 7-8 a cúpula trinca e estilhaça em pedaços. SOMENTE branco e cinza claro (cor aplicada no motor); miolo da cúpula bem transparente, borda e símbolos opacos. Fundo totalmente transparente com alfa real, sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["loop q2→q5→q2 sem salto", "miolo transparente o bastante para ver o herói atrás"]),

    tex(id="E03", prioridade="P0", grupo="específica", heroi="arc", arquivo="T_arc_Flecha.png",
        efeito="Corpo da flecha da Lyra",
        uso="Sprite (Velocity Aligned) em arc_b, arc_q (escala 1,3 + ribbon C07), arc_r (flechas caindo, 40–60 por ciclo), arc_s (flecha do rolamento); M_VFX_Translucido_Blend (cor final, sem tint)",
        tamanho="128 × 32", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: haste madeira clara #c8a070, ponta #f4ffe0 com brilho, penas #3fbf6a/#ccff80, contorno 1 px #123d24; A: forma", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        tipo="Sprite único, flecha horizontal com ponta para a DIREITA (+X), ocupando 110 px de comprimento",
        pivo="centro da imagem; ponta em +X. No Niagara Velocity Aligned alinha o eixo vertical da textura: usar Sprite Rotation −90° ou girar a UV (conferir no editor)",
        prompt="Pixel art, imagem 128x32 com fundo totalmente transparente (alfa real): uma flecha élfica horizontal apontando para a DIREITA, com cerca de 110 px de comprimento, haste de madeira clara (#c8a070), ponta clara brilhante (#f4ffe0), penas verdes (#3fbf6a e #ccff80) na traseira, contorno de 1 px verde bem escuro (#123d24). Sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["ponta à direita, flecha centralizada na vertical", "lê sobre areia e grama (contorno escuro)"]),

    tex(id="E04", prioridade="P0", grupo="específica", heroi="dk", arquivo="T_dk_q_Elo_Corrente.png",
        efeito="Corrente de Almas (dk_q): elos tileáveis",
        uso="Ribbon Renderer do NS_dk_q (UV Mode: Tiled by distance, 1 repetição a cada 0,5 m) da mão do Nyxar até a ponta; M_VFX_Translucido_Blend com emissivo roxo; sobre o ribbon C07 em aditivo",
        tamanho="128 × 32", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: metal escuro #3a0f6e com brilho #b866ff/#f3e6ff nas arestas; A: forma dos elos", alfa="straight, fundo transparente",
        importacao="pixel_rgba", tileavel=True,
        tipo="2 elos completos (um de frente, um de perfil) em X, TILEÁVEL só no eixo horizontal (o elo da borda direita emenda no da esquerda)",
        pivo="eixo do ribbon = linha horizontal no meio (y=16); repete em +X",
        prompt="Pixel art, imagem 128x32 com fundo totalmente transparente: uma corrente horizontal com exatamente 2 elos (um oval visto de frente, um visto de lado, alternando), metal escuro roxo (#3a0f6e) com brilho mágico roxo (#b866ff) e realces quase brancos (#f3e6ff) nas arestas. A imagem precisa ser tileável na horizontal: a ponta direita emenda perfeitamente na esquerda. Centralizada na vertical. Sem texto, sem marca d'água.",
        restricoes_extra=["costura invisível repetindo 3× na horizontal", "pode tocar as bordas ESQUERDA e DIREITA (é tileável); margem de 2 px só em cima e embaixo"],
        qc_extra=["prévia 384×32 (3 repetições) sem costura"]),

    tex(id="E05", prioridade="P0", grupo="específica", heroi="mag", arquivo="T_mag_Cristal_Gelo.png",
        efeito="Cristais/espadas de gelo do Thalion",
        uso="Sprite/Mesh (SM_vfx_estilhaco) em mag_r (espadas cravando em volta da zona, 11–14), mag_e (lascas ao surgir/quebrar o muro), mag_b (fragmentos no hit), mag_q (estilhaços no hit); 4 variações SubUV aleatórias; M_VFX_Translucido_Blend",
        tamanho="256 × 128 (4 variações de 64 × 128 lado a lado)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: gelo #f0fbff/#8ce0ff/#2f7dff com contorno 1 px #10285a; A: forma (corpo A≈230, brilho 255)", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 1 linha", "quadros": 4, "fps": 0, "modo": "variação aleatória (Sub UV Random), sem animar", "ordem": "esquerda→direita"},
        tipo="4 cristais/lâminas de gelo verticais, ponta para BAIXO (cravam no chão), alturas 70–110 px",
        pivo="ponta de baixo de cada cristal = ponto de contato com o chão (centro inferior do quadro)",
        prompt="Pixel art, imagem 256x128 com 4 quadros de 64x128 lado a lado, fundo totalmente transparente: em cada quadro um cristal de gelo vertical diferente, em forma de lâmina, com a PONTA PARA BAIXO tocando o meio da borda de baixo do quadro, alturas entre 70 e 110 px. Cores: branco gelo (#f0fbff), azul claro (#8ce0ff), azul (#2f7dff), contorno de 1 px azul escuro (#10285a), um brilho branco em uma aresta. Sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["pontas exatamente no centro inferior de cada quadro"]),

    tex(id="E06", prioridade="P1", grupo="específica", heroi="mag", arquivo="T_mag_Gelo_Superficie_Tile.png",
        efeito="Superfície de gelo para malhas (muro, lança)",
        uso="Material de mesh do muro do mag_e (blocos SM_vfx_coluna/cubo) e corpo da lança do mag_q (Mesh Renderer); combina com C10 nas rachaduras; M_VFX_Translucido_Blend opaco 85%",
        tamanho="256 × 256", formato="PNG 8 bits RGB (sem alfa)", espaco_cor="sRGB",
        canais="RGB: gelo azul com veios claros; sem alfa (opacidade vem do material)", alfa="sem alfa", importacao="suave_rgba", tileavel=True,
        tipo="Textura de gelo estilizada em pixel art, TILEÁVEL nas duas direções, tons #f0fbff/#8ce0ff/#2f7dff/#10285a, veios diagonais claros",
        pivo="sem pivô (tileável)",
        prompt="Pixel art, textura quadrada 256x256 de superfície de gelo estilizada, perfeitamente tileável em todas as direções (as bordas emendam), tons branco-gelo (#f0fbff), azul claro (#8ce0ff), azul (#2f7dff) e azul escuro (#10285a), com veios e rachaduras claras na diagonal. Sem texto, sem marca d'água, sem objetos, sem iluminação direcional forte. Entregue também uma prévia 512x512 repetindo 2x2.",
        restricoes_extra=["costura invisível 2×2"],
        qc_extra=["prévia 2×2 sem costura"]),

    tex(id="E07", prioridade="P1", grupo="específica", heroi="arc", arquivo="FB_arc_e_Armadilha_Espinhos.png",
        efeito="Armadilha (arc_e): espinhos/raízes que brotam e prendem",
        uso="Mesh Renderer (SM_vfx_quad_chao) do NS_arc_e no ponto da armadilha; intro 0–3 ao armar, loop 4–7 enquanto armada; ao prender: C08 + raízes; M_VFX_Translucido_Blend (cor final)",
        tamanho="512 × 256 (quadro 128 × 128)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: verde #3fbf6a/#ccff80, espinhos #f4ffe0, contorno #123d24; A: forma", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 14, "modo": "intro 0–3 → loop 4–7", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Vista DE CIMA: q0–q3 círculo de raízes/espinhos brota do centro; q4–q7 espinhos pulsam suavemente (loop fechado)",
        pivo="centro do quadro = ponto da armadilha; radial",
        prompt="Pixel art, folha 512x256 com 8 quadros de 128x128 em grade 4x2 (esquerda→direita, cima→baixo), vista exatamente de cima. Uma armadilha de espinhos e raízes mágicas: quadros 1-4 um círculo de raízes verdes com espinhos claros brota do centro para fora; quadros 5-8 os espinhos pulsam de leve (repete em loop, o quadro 8 emenda no 5). Cores: verde (#3fbf6a), verde claro (#ccff80), espinhos quase brancos (#f4ffe0), contorno verde muito escuro (#123d24). Fundo transparente com alfa real, sem texto, sem marca d'água, 2 px de margem por quadro.",
        qc_extra=["loop q4→q7→q4 sem salto", "legível sobre grama #5f8f4e (contorno escuro e espinhos claros)"]),

    tex(id="E08", prioridade="P1", grupo="específica", heroi="war", arquivo="T_war_r_Espada_Fogo.png",
        efeito="Quebra-Terra (war_r): espada flamejante sobre a cabeça durante o salto",
        uso="Sprite (Facing: camera) preso ao herói, 0,5 s; M_VFX_Aditivo + chamas do emissor (C06 com Gradiente_Fogo)",
        tamanho="64 × 128", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: lâmina #fff4d6/#ffc766, chamas #ff8c40/#ff4026, contorno #5a1a10; A: forma", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        tipo="Espada vertical com a ponta para BAIXO, envolta em chamas dos dois lados, 100 px de altura",
        pivo="centro do quadro; ponta para baixo (aponta para o alvo)",
        prompt="Pixel art, imagem 64x128 com fundo totalmente transparente: uma espada larga vertical com a ponta para BAIXO, cerca de 100 px de altura, lâmina clara dourada (#fff4d6 e #ffc766) envolta em chamas laranja e vermelhas (#ff8c40, #ff4026) dos dois lados, contorno de 1 px marrom escuro (#5a1a10). Sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["silhueta lê a 44 px de largura no jogo"]),

    tex(id="E09", prioridade="P1", grupo="específica", heroi="dk", arquivo="T_dk_e_Runa_Portal.png",
        efeito="Passo Sombrio (dk_e): marca no chão por até 4 s",
        uso="Mesh Renderer (SM_vfx_quad_chao) do NS_dk_e, girando 30°/s e pulsando; M_VFX_Aditivo com tint #b866ff; usar também para o anel de alcance do ves_r (tint ciano, 50% de opacidade)",
        tamanho="256 × 256", formato="PNG 8 bits, escala de cinza", espaco_cor="Linear",
        canais="R(=L): desenho do sigilo (o material usa como máscara e aplica cor)", alfa="sem alfa; fundo PRETO", importacao="mascara_cinza_pixel",
        tipo="Sigilo circular VISTO DE CIMA: 2 anéis concêntricos, 6 marcas geométricas entre eles, espiral de 3 braços no centro; traço de 3–4 px",
        pivo="centro (128,128); vista de cima",
        prompt="Pixel art, imagem 256x256 em escala de cinza (branco sobre preto puro, sem cor), vista exatamente de cima: um sigilo mágico circular com dois anéis concêntricos, 6 marcas geométricas simples (triângulos e losangos, não letras) entre os anéis e uma espiral de 3 braços no centro, traço de 3 a 4 px. Fundo preto puro (0). Sem texto, sem marca d'água, sem símbolos religiosos ou de marcas reais, 2 px de margem.",
        restricoes_extra=["fundo PRETO puro (é máscara), não transparente"],
        qc_extra=["círculo perfeito", "fundo exatamente 0"]),

    tex(id="E10", prioridade="P1", grupo="específica", heroi="ves", arquivo="FB_ves_e_Marca_Morte.png",
        efeito="Marca da Morte (ves_e): ícone sobre a cabeça do alvo marcado por 4 s",
        uso="Sprite (Facing: camera) preso ao alvo, 1,6 m acima dos pés; loop 0–7; M_VFX_Aditivo (cor final roxo/ciano)",
        tamanho="384 × 192 (quadro 96 × 96)", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: #9a4dff com núcleo #54f0ff e contorno #2a0f55; A: forma", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        flipbook={"grade": "4 colunas × 2 linhas", "quadros": 8, "fps": 12, "modo": "loop 0–7", "ordem": "esquerda→direita, cima→baixo"},
        tipo="Marca de alvo estilizada (losango com olho fechado/fenda no meio) que pulsa e gira levemente; q7 emenda em q0",
        pivo="centro do quadro",
        prompt="Pixel art, folha 384x192 com 8 quadros de 96x96 em grade 4x2 (esquerda→direita, cima→baixo). Um ícone de marca de caçada: um losango roxo (#9a4dff) com uma fenda vertical brilhante ciano (#54f0ff) no meio, contorno roxo escuro (#2a0f55), pulsando de tamanho e girando poucos graus, em loop perfeito (o quadro 8 emenda no 1). Fundo transparente com alfa real, sem caveira realista, sem texto, sem marca d'água, 2 px de margem por quadro.",
        qc_extra=["loop sem salto", "lê a 40 px sobre qualquer fundo"]),

    tex(id="E11", prioridade="P2", grupo="específica", heroi="mag", arquivo="T_mag_q_Lanca_Gelo.png",
        efeito="Lança de Gelo (mag_q): corpo do projétil (versão sprite, alternativa ao mesh)",
        uso="Sprite (Velocity Aligned) do NS_mag_q + ribbon C07 + cristais E05 no hit; M_VFX_Translucido_Blend",
        tamanho="256 × 64", formato="PNG 8 bits RGBA", espaco_cor="sRGB",
        canais="RGB: gelo #f0fbff/#8ce0ff/#2f7dff, contorno #10285a; A: forma", alfa="straight, fundo transparente",
        importacao="pixel_rgba",
        tipo="Lança de gelo cristalina horizontal com ponta para a DIREITA, 220 px, com 3 farpas na traseira",
        pivo="centro; ponta em +X (mesma regra de rotação da E03)",
        prompt="Pixel art, imagem 256x64 com fundo totalmente transparente: uma lança de gelo cristalina horizontal apontando para a DIREITA, cerca de 220 px, facetada, com 3 farpas de gelo na traseira, cores #f0fbff, #8ce0ff, #2f7dff e contorno de 1 px #10285a, um brilho branco na aresta de cima. Sem texto, sem marca d'água, 2 px de margem.",
        qc_extra=["ponta à direita, centralizada na vertical"]),
]

# Como cada uma das 30 skills monta seu visual com a lista acima (nenhuma skill fica sem textura).
USO_POR_SKILL = {
    "war_b": ["C04", "C08", "C13", "C01"], "war_q": ["C05 (recortada em cone)", "C06", "C12", "C13", "C02"],
    "war_e": ["E02", "C08 (parry)", "C10", "C13"], "war_r": ["E08", "C05", "C02", "C12", "C06", "C13"],
    "war_s": ["C11", "C07", "C06", "C13"],
    "arc_b": ["E03", "C07", "C08", "C16"], "arc_q": ["E03 (×1,3)", "C07", "C08", "C16"],
    "arc_e": ["E07", "C08", "C16"], "arc_r": ["E03", "C02", "C06", "C16"], "arc_s": ["C11", "C07", "C06", "E03", "C16"],
    "mag_b": ["C01", "C07", "C08", "E05", "C14"], "mag_q": ["E11 (ou mesh com E06)", "C07", "C08", "E05", "C14"],
    "mag_e": ["E06", "C10", "E05", "C06", "C14"], "mag_r": ["C02", "E05", "C10", "C03", "C14"],
    "mag_s": ["C09", "C11", "C06", "C14"],
    "dk_b": ["C01", "C03", "C07", "C08", "C15"], "dk_q": ["E04", "C07", "C08", "C15"],
    "dk_e": ["E09", "C09", "C05", "C02", "C15"], "dk_r": ["E01", "C02", "C05", "C08", "C06", "C15"],
    "dk_s": ["C06", "C03", "C11", "C07", "C15"],
    "brom_b": ["C04 (×1,3)", "C08", "C12", "C13"], "brom_q": ["C05", "C02", "C12", "C06", "C13"],
    "brom_e": ["C02", "C05", "C01", "C13"], "brom_r": ["C05", "C02", "C03", "C06", "C12", "C13"],
    "brom_s": ["C11", "C07", "C06", "C12", "C13"],
    "ves_b": ["C04", "C08", "C17", "C15"], "ves_q": ["C04 (2× ±35°)", "C08", "C17"],
    "ves_e": ["E10", "C09", "C15"], "ves_r": ["C04", "C09", "E09 (tint ciano)", "C05", "C17", "C15"],
    "ves_s": ["C09", "C11", "C07", "C17", "C15"],
}


def completar(t):
    imp = IMPORT[t["importacao"]]
    t["importacao_unreal"] = imp["unreal"]
    t["importacao_godot"] = imp["godot"]
    t["caminho_unreal"] = PASTA_UE + t["arquivo"].replace(".png", "")
    t["caminho_godot_sugerido"] = PASTA_GODOT + t["arquivo"]
    t["restricoes"] = RESTRICOES_BASE + t["restricoes_extra"]
    if t.get("tileavel") and t["id"] in ("C03", "C10", "E06", "E04"):
        # texturas tileáveis podem tocar a borda: tira a regra de margem
        t["restricoes"] = [r for r in t["restricoes"] if not r.startswith("bordas limpas")]
    if t["alfa"].startswith("sem") or "fundo PRETO" in t["alfa"]:
        t["restricoes"] = [r.replace("sem fundo: nada de xadrez", "fundo preto puro para máscara; nada de xadrez") for r in t["restricoes"]]
    t["qc_aceite"] = QC_BASE + t["qc_extra"]
    if t["flipbook"]:
        t["qc_aceite"].append("grade exata: cada quadro com o tamanho declarado; nada vaza para o quadro vizinho")
    if "straight" in t["alfa"]:
        t["qc_aceite"].append("alfa reto: onde A=0 o RGB é 0; na franja (A entre 1 e 254) o RGB é a cor do efeito, não preto (sem halo escuro)")
    t["licenca"] = "Gerada pelo ChatGPT a pedido do dono: pelos Termos da OpenAI o usuário é dono da saída; registrar no manifesto (docs/vfx/manifesto_licencas.json) antes de entrar no repositório público"
    for k in ("restricoes_extra", "qc_extra"):
        t.pop(k)
    return t


def main():
    ids = {s["id"] for s in SKILLS}
    assert ids == set(USO_POR_SKILL), "USO_POR_SKILL precisa cobrir exatamente as 30 skills"
    # ordem final = prioridade (P0, P1, P2), mantendo compartilhadas antes das específicas dentro de cada nível
    texs = sorted((completar(dict(t)) for t in TEXTURAS), key=lambda t: t["prioridade"])
    conhecidos = {t["id"] for t in texs}
    usados = set()
    for sid, lst in USO_POR_SKILL.items():
        for x in lst:
            tid = x.split(" ")[0]
            assert tid in conhecidos, f"{sid} usa {tid} que não existe"
            usados.add(tid)
    sobra = conhecidos - usados
    assert not sobra, f"texturas sem uso: {sobra}"
    for t in texs:
        t["skills"] = sorted(s for s, l in USO_POR_SKILL.items() if any(x.split(" ")[0] == t["id"] for x in l))
    out = {
        "_LEIA": "Especificação textura por textura para o ChatGPT gerar as texturas do Unreal/Niagara. Ordem = prioridade. "
                 "NADA aqui foi gerado ainda (sem acesso ao ChatGPT nesta sessão). Texturas de chão são VISTAS DE CIMA (no Unreal a "
                 "câmera faz o achatamento de 50°); as folhas em assets/vfx/skills/ (procedurais, já pré-achatadas a 50°) continuam "
                 "sendo as do jogo até o Niagara Baker devolver as novas.",
        "total": len(texs), "compartilhadas": sum(1 for t in texs if t["grupo"].startswith("compartilhada")),
        "especificas": sum(1 for t in texs if t["grupo"] == "específica"),
        "texturas": texs, "uso_por_skill": USO_POR_SKILL,
    }
    json.dump(out, open(f"{RAIZ}/docs/vfx/texturas_chatgpt.json", "w"), ensure_ascii=False, indent=1)
    escrever_md(out)
    print(f"{len(texs)} texturas ({out['compartilhadas']} compartilhadas, {out['especificas']} específicas); 30/30 skills cobertas")


def escrever_md(out):
    L = []
    L.append("# Texturas para o ChatGPT gerar (Unreal/Niagara)\n")
    L.append("> **NÃO EXECUTADO.** Nenhuma destas texturas foi gerada nesta sessão (sem acesso ao ChatGPT). "
             "Gerado por `ferramentas/vfx_skills/gerar_spec_texturas.py`; a versão para máquina é `texturas_chatgpt.json`.\n")
    L.append(f"**{out['total']} texturas**: {out['compartilhadas']} compartilhadas (cor por tint/parâmetro) e {out['especificas']} específicas "
             "(só quando a forma é única do herói). Ordem = prioridade: P0 primeiro.\n")
    L.append("## Regras para quem repassa ao Chat\n")
    L.append("- **Uma textura por conversa**, com o prompt exato do bloco. Máscaras, ruídos e gradientes: o prompt manda o Chat usar **Python**, não o gerador de imagem, para os números baterem.")
    L.append("- O gerador de imagem do Chat costuma entregar 1024×1024/1536×1024 e às vezes pinta o xadrez de transparência. Peça para ele **redimensionar para o tamanho exato** (vizinho mais próximo para pixel art; Lanczos para fumaça) e **conferir o canal alfa** antes de entregar.")
    L.append("- **Chão visto de cima**: tudo que deita no chão (anel, onda, armadilha, sigilo) é círculo perfeito. A câmera do Unreal (50°) faz o achatamento.")
    L.append("- **Direção**: o que tem frente aponta para **+X (direita)**.")
    L.append("- **Licença**: registrar data, modelo, prompt e arquivo no `docs/vfx/manifesto_licencas.json` antes de pôr no repositório (que é público).\n")
    L.append("## Lista em ordem de prioridade\n")
    L.append("| # | Prioridade | ID | Arquivo | Grupo | Tamanho | Skills |")
    L.append("|---|---|---|---|---|---|---|")
    for i, t in enumerate(out["texturas"], 1):
        L.append(f"| {i} | {t['prioridade']} | {t['id']} | `{t['arquivo']}` | {t['grupo']}{(' · ' + t['heroi']) if t.get('heroi') else ''} | {t['tamanho']} | {', '.join(t['skills'])} |")
    L.append("\n## Skill → texturas (30/30)\n")
    L.append("| Skill | Texturas |")
    L.append("|---|---|")
    for sid, lst in out["uso_por_skill"].items():
        L.append(f"| {sid} | {', '.join(lst)} |")
    for t in out["texturas"]:
        L.append(f"\n---\n\n## {t['id']} · `{t['arquivo']}` ({t['prioridade']}, {t['grupo']}{(' · ' + t['heroi']) if t.get('heroi') else ''})\n")
        campos = [
            ("Efeito", t["efeito"]), ("Onde entra (Niagara/material)", t["uso"]), ("Skills", ", ".join(t["skills"])),
            ("Tamanho (px)", t["tamanho"]), ("Formato", t["formato"]), ("Espaço de cor", t["espaco_cor"]),
            ("Canais", t["canais"]), ("Alfa e fundo", t["alfa"]),
        ]
        fb = t["flipbook"]
        if fb:
            campos.append(("Flipbook", f"grade {fb['grade']}; {fb['quadros']} quadros; FPS {fb['fps']}; {fb['modo']}; ordem {fb['ordem']}"))
        else:
            campos.append(("Flipbook", "não (imagem única)"))
        campos += [
            ("Tipo exato", t["tipo"]), ("Tileável", "sim" if t["tileavel"] else "não"), ("Pivô e orientação", t["pivo"]),
            ("Importação Unreal", t["importacao_unreal"]), ("Importação Godot", t["importacao_godot"]),
            ("Caminho Unreal", f"`{t['caminho_unreal']}`"), ("Caminho Godot sugerido", f"`{t['caminho_godot_sugerido']}`"),
        ]
        for k, v in campos:
            L.append(f"- **{k}:** {v}")
        L.append("\n**Prompt exato para o Chat:**\n")
        L.append("```\n" + t["prompt"] + "\n```")
        L.append("\n**Restrições:** " + "; ".join(t["restricoes"]) + ".")
        L.append("\n**Critério de aceite / QC:**")
        for q in t["qc_aceite"]:
            L.append(f"- [ ] {q}")
        L.append(f"\n**Licença:** {t['licenca']}.")
    open(f"{RAIZ}/docs/vfx/texturas_chatgpt.md", "w").write("\n".join(L) + "\n")


if __name__ == "__main__":
    main()
