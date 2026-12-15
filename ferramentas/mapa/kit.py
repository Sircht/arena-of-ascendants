# Catálogo do kit modular (fonte para data/mapas3d/kit_modular.json)
import json

def caixa(tam, pos, mat, fade=False):
    d = {"forma": "caixa", "tam": tam, "pos": pos, "mat": mat}
    if fade: d["fade"] = True
    return d

def cil(raio_base, raio_topo, alt, pos, mat, lados=10, fade=False):
    d = {"forma": "cilindro", "raio": [raio_base, raio_topo], "alt": alt, "pos": pos, "mat": mat, "lados": lados}
    if fade: d["fade"] = True
    return d

def muro_alto(l):
    return {
        "categoria": "parede", "tam": [l, 2.6, 1.0],
        "colisao": [[0, 0, l, 1.0]], "altura": 2.6,
        "partes": [caixa([l, 2.6, 1.0], [0, 1.3, 0], "arenito", True),
                   caixa([l + 0.24, 0.24, 1.24], [0, 2.72, 0], "arenito_topo", True),
                   caixa([l + 0.3, 0.09, 1.3], [0, 2.88, 0], "bronze", True)],
        "uso": "Parede alta (bloqueia corpo, projétil e visão). Regra: só no sentido N-S (rot 90/270) ou com no máximo 2 m no sentido L-O, para não esconder o herói da câmera ao sul.",
    }

def muro_baixo(l):
    return {
        "categoria": "parede", "tam": [l, 1.1, 1.0],
        "colisao": [[0, 0, l, 1.0]], "altura": 1.1,
        "partes": [caixa([l, 1.1, 1.0], [0, 0.55, 0], "pedra_mural_escura"),
                   caixa([l + 0.18, 0.14, 1.18], [0, 1.17, 0], "basalto"),
                   caixa([l + 0.22, 0.05, 1.22], [0, 1.26, 0], "bronze")],
        "uso": "Mureta (cobertura baixa: bloqueia corpo e projétil, não a visão). Livre em qualquer sentido.",
    }

KIT = {
    "_LEIA": "Kit modular da Arena (arena3d/mapa_modular.gd). Cada peça: tam [x, altura, z] em metros na rotação 0, "
             "pivô no centro da base (y = 0), snap de 0,5 m na posição e rotação só em 0/90/180/270 (a colisão da "
             "simulação é retângulo alinhado: com rotação de 90 em 90 ela continua exata). colisao = retângulos locais "
             "[cx, cz, largura, profundidade]; altura >= 2,2 bloqueia a visão (fog). partes = o desenho; fade = some "
             "quando tapa o herói. custo = malhas desenhadas por instância. Mudar uma peça aqui muda todas as instâncias.",
    "grade": {"celula_terreno_m": 2.0, "snap_pecas_m": 0.5, "rotacoes": [0, 90, 180, 270], "altura_visao_m": 2.2},
    "terreno": {
        " ": {"nome": "vazio", "anda": False, "visao": True, "uso": "Fora da ilha: borda com queda. Bloqueia o corpo; nada é desenhado (aparece o abismo)."},
        ".": {"nome": "chao_pedra", "anda": True, "mat": "lajes_kit", "cor": [0.44, 0.42, 0.39], "uso": "Lajes das praças e do templo."},
        ":": {"nome": "chao_ronda", "anda": True, "mat": "ronda_kit", "cor": [0.54, 0.51, 0.45], "uso": "Anel de ronda e caminhos: um tom acima, guia o olho."},
        ",": {"nome": "chao_grama", "anda": True, "mat": "grama_kit", "cor": [0.26, 0.38, 0.22], "uso": "Jardins e cantos (grama baixa, sem efeito de jogo)."},
        "o": {"nome": "chao_selo", "anda": True, "mat": "marmore_ilha", "cor": [0.6, 0.57, 0.5], "uso": "Praça do Selo Solar (centro/objetivo)."},
        ";": {"nome": "chao_casario", "anda": True, "mat": "ronda_kit", "cor": [0.5, 0.45, 0.38], "uso": "Ruelas e pátios do Casario (calçamento mais escuro que a ronda)."},
        "~": {"nome": "agua", "anda": False, "visao": True, "mat": "agua_kit", "cor": [0.07, 0.26, 0.38], "uso": "Canal: bloqueia o corpo (e o projétil, como na simulação atual), não a visão."},
        "=": {"nome": "ponte", "anda": True, "mat": "lajes_kit", "cor": [0.58, 0.5, 0.4], "uso": "Tabuleiro de ponte sobre a água. Guardas automáticas nos lados que dão para a água, por cima da água (passagem visual = passagem da colisão)."},
    },
    "pecas": {
        "muro_alto_2": muro_alto(2.0),
        "muro_alto_4": muro_alto(4.0),
        "muro_baixo_2": muro_baixo(2.0),
        "muro_baixo_4": muro_baixo(4.0),
        "pilar": {
            "categoria": "pilar", "tam": [1.0, 2.8, 1.0], "colisao": [[0, 0, 1.0, 1.0]], "altura": 2.8,
            "partes": [caixa([1.0, 2.6, 1.0], [0, 1.3, 0], "pedra_mural", True),
                       caixa([1.3, 0.25, 1.3], [0, 2.72, 0], "marmore_ilha", True)],
            "uso": "Pilar alto: canto de muro, ponta de portão, quebra de linha de visão pontual.",
        },
        "arco_portao": {
            "categoria": "portao", "tam": [6.0, 3.6, 1.0],
            "colisao": [[-2.5, 0, 1.0, 1.0], [2.5, 0, 1.0, 1.0]], "altura": 3.2,
            "partes": [caixa([1.0, 3.2, 1.0], [-2.5, 1.6, 0], "pedra_mural", True),
                       caixa([1.0, 3.2, 1.0], [2.5, 1.6, 0], "pedra_mural", True),
                       caixa([6.3, 0.5, 1.2], [0, 3.45, 0], "arenito_topo", True),
                       caixa([6.4, 0.09, 1.3], [0, 3.74, 0], "bronze", True),
                       {"forma": "estandarte", "pos": [0, 3.2, 0.62], "mat": "estandarte_ilha", "fade": True}],
            "uso": "Portão de 4 m livres entre dois pilares; o lintel (sem colisão) some quando o herói passa por baixo.",
        },
        "pedestal": {
            "categoria": "cobertura", "tam": [1.0, 1.0, 1.0], "colisao": [[0, 0, 1.0, 1.0]], "altura": 1.0,
            "partes": [caixa([1.0, 1.0, 1.0], [0, 0.5, 0], "pedra_mural"),
                       caixa([1.28, 0.2, 1.28], [0, 1.1, 0], "marmore_ilha"),
                       {"forma": "chama", "pos": [0, 1.42, 0]}],
            "uso": "Cobertura baixa de 1 m com chama (ponto de referência).",
        },
        "altar_selo": {
            "categoria": "objetivo", "tam": [2.0, 1.0, 2.0], "colisao": [[0, 0, 2.0, 2.0]], "altura": 1.0,
            "partes": [caixa([2.0, 0.8, 2.0], [0, 0.4, 0], "pedra_mural"),
                       caixa([2.3, 0.2, 2.3], [0, 0.9, 0], "marmore_ilha"),
                       cil(0.3, 0.04, 0.8, [0, 1.4, 0], "runa", 6)],
            "uso": "Altar do Selo Solar no centro: quebra as linhas retas que cruzam o mapa pelo meio.",
        },
        "caixote": {
            "categoria": "cobertura", "tam": [1.0, 1.0, 1.0], "colisao": [[0, 0, 1.0, 1.0]], "altura": 1.0,
            "partes": [caixa([1.0, 1.0, 1.0], [0, 0.5, 0], "madeira"),
                       caixa([1.06, 0.1, 1.06], [0, 0.75, 0], "bronze")],
            "uso": "Caixote de carga (cobertura baixa).",
        },
        "barris": {
            "categoria": "cobertura", "tam": [2.0, 1.0, 1.0], "colisao": [[0, 0, 2.0, 1.0]], "altura": 1.0,
            "partes": [cil(0.45, 0.45, 1.0, [-0.5, 0.5, 0], "barril"), cil(0.45, 0.45, 1.0, [0.5, 0.5, 0], "barril")],
            "uso": "Par de barris (cobertura baixa de 2 m).",
        },
        "casa_pequena": {
            "categoria": "predio", "tam": [4.0, 3.4, 4.0], "colisao": [[0, 0, 4.0, 4.0]], "altura": 3.4,
            "partes": [caixa([4.0, 2.4, 4.0], [0, 1.2, 0], "arenito", True),
                       caixa([4.2, 0.2, 4.2], [0, 2.5, 0], "arenito_topo", True),
                       {"forma": "telhado", "tam": [4.0, 4.0], "base_y": 2.6, "mat": "telha_ilha", "fade": True},
                       caixa([1.0, 1.6, 0.1], [0, 0.8, 2.03], "madeira", True)],
            "uso": "Casa de 4 x 4 m (bloqueia visão). Telhado e paredes somem quando tapam o herói.",
        },
        "casa_grande": {
            "categoria": "predio", "tam": [6.0, 3.8, 4.0], "colisao": [[0, 0, 6.0, 4.0]], "altura": 3.8,
            "partes": [caixa([6.0, 2.8, 4.0], [0, 1.4, 0], "arenito", True),
                       caixa([6.2, 0.2, 4.2], [0, 2.9, 0], "arenito_topo", True),
                       {"forma": "telhado", "tam": [6.0, 4.0], "base_y": 3.0, "mat": "telha_ilha", "fade": True},
                       caixa([1.2, 1.8, 0.1], [-1.2, 0.9, 2.03], "madeira", True),
                       {"forma": "chama", "pos": [1.6, 2.2, 2.2]}],
            "uso": "Casa de 6 x 4 m (bloqueia visão), só nos bordos da ilha.",
        },
        "torre_mirante": {
            "categoria": "marco", "tam": [3.0, 4.6, 3.0], "colisao": [[0, 0, 3.0, 3.0]], "altura": 4.6,
            "partes": [caixa([3.0, 3.6, 3.0], [0, 1.8, 0], "pedra_mural", True),
                       caixa([3.5, 0.3, 3.5], [0, 3.75, 0], "marmore_ilha", True),
                       {"forma": "telhado", "tam": [3.0, 3.0], "base_y": 3.9, "mat": "telha_ilha", "fade": True},
                       {"forma": "estandarte", "pos": [0, 3.4, 1.56], "mat": "estandarte_ilha", "fade": True},
                       {"forma": "chama", "pos": [0, 5.6, 0]}],
            "uso": "Torre do Mirante (marco do norte, bloqueia visão). Mecânica de revelar: pendente.",
        },
        "comporta": {
            "categoria": "marco", "tam": [6.0, 1.4, 1.2], "colisao": [[0, 0, 6.0, 1.2]], "altura": 1.4,
            "partes": [caixa([5.2, 1.4, 1.0], [0, 0.7, 0], "madeira"),
                       caixa([0.5, 2.2, 1.2], [-2.75, 1.1, 0], "pedra_mural", True),
                       caixa([0.5, 2.2, 1.2], [2.75, 1.1, 0], "pedra_mural", True),
                       caixa([6.2, 0.2, 0.5], [0, 2.3, 0], "bronze", True)],
            "uso": "Comporta do sul (cobertura baixa, marco). Pilares visuais somem ao tapar o herói.",
        },
        "alavanca": {
            "categoria": "mecanica", "tam": [1.0, 1.3, 1.0], "colisao": [[0, 0, 1.0, 1.0]], "altura": 1.0,
            "partes": [caixa([1.0, 0.6, 1.0], [0, 0.3, 0], "pedra_mural"),
                       cil(0.07, 0.07, 1.0, [0, 1.0, 0], "bronze", 6),
                       cil(0.16, 0.16, 0.2, [0, 1.5, 0], "barril", 8)],
            "uso": "Alavanca das comportas (marcador). Regra de encher/secar canais: pendente.",
        },
        "arvore": {
            "categoria": "natureza", "tam": [1.0, 3.2, 1.0], "colisao": [[0, 0, 1.0, 1.0]], "altura": 3.2,
            "partes": [cil(0.45, 0.32, 3.2, [0, 1.6, 0], "madeira", 8),
                       {"forma": "copa", "pos": [0, 3.5, 0], "raio": 1.7, "mat": "copa_ilha", "fade": True}],
            "uso": "Árvore: tronco de 1 m bloqueia visão; a copa some quando tapa o herói.",
        },
        "moita": {
            "categoria": "natureza", "tam": [3.0, 0.9, 2.4], "colisao": [], "altura": 0.0,
            "moita": [0, 0, 3.0, 2.4],
            "partes": [{"forma": "moita", "tam": [3.0, 2.4]}],
            "uso": "Moita: sem colisão; quem está dentro some para o inimigo (regra das moitas do main.gd).",
        },
        "lanterna": {
            "categoria": "decor", "tam": [0.6, 1.6, 0.6], "colisao": [[0, 0, 0.6, 0.6]], "altura": 1.0,
            "partes": [caixa([0.6, 0.3, 0.6], [0, 0.15, 0], "pedra_mural"),
                       cil(0.08, 0.08, 1.1, [0, 0.85, 0], "pedra_mural_escura", 6),
                       caixa([0.32, 0.32, 0.32], [0, 1.45, 0], "bronze"),
                       {"forma": "chama", "pos": [0, 1.55, 0]}],
            "uso": "Poste de lanterna sobre base de 0,6 m (a base desenha a colisão).",
        },
        "placa_mirante": {
            "categoria": "mecanica", "tam": [7.0, 0.06, 7.0], "colisao": [], "altura": 0.0,
            "partes": [caixa([7.0, 0.03, 0.25], [0, 0.03, -3.375], "bronze"),
                       caixa([7.0, 0.03, 0.25], [0, 0.03, 3.375], "bronze"),
                       caixa([0.25, 0.03, 6.5], [-3.375, 0.03, 0], "bronze"),
                       caixa([0.25, 0.03, 6.5], [3.375, 0.03, 0], "bronze"),
                       {"forma": "chama", "pos": [-3.375, 0.4, 3.375]},
                       {"forma": "chama", "pos": [3.375, 0.4, 3.375]}],
            "uso": "Moldura de bronze no chão que marca a área do Mirante (quem pisa dentro enxerga por cima das paredes). Sem colisão.",
        },
        "degraus": {
            "categoria": "decor", "tam": [4.0, 0.16, 1.0], "colisao": [], "altura": 0.0,
            "partes": [caixa([4.0, 0.08, 1.0], [0, 0.06, 0.0], "marmore_ilha"),
                       caixa([4.0, 0.08, 0.5], [0, 0.14, -0.25], "marmore_ilha")],
            "uso": "Degraus só visuais (a simulação é plana): sugerem desnível nos portões. Sem colisão.",
        },
    },
    "automaticas": {
        "guarda_ponte": "Guarda de pedra de 0,3 m, sobre a água, em cada lado de ponte que dá para a água (gerada do terreno).",
        "borda_penhasco": "Saia de rocha sob cada célula de chão (gerada do terreno): a borda lê como queda.",
        "margem_canal": "Beirada de mármore baixa no lado de terra de cada célula de água (gerada do terreno).",
    },
}

# ------------------------------------------------------------------ peças já modeladas no Blender
# (ferramentas/blender/kit_modular.py). Para cada uma: o GLB substitui as caixas; ficam só as
# partes que o Godot desenha melhor (chama emissiva, estandarte). A colisão não muda.
MODELADAS = ["muro_alto_4", "muro_alto_2", "muro_baixo_4", "muro_baixo_2", "pilar", "arco_portao", "pedestal", "altar_selo", "caixote", "barris", "casa_pequena", "casa_grande", "torre_mirante", "comporta", "alavanca", "arvore", "moita", "lanterna", "degraus", "placa_mirante"]
VARIANTES_GLB = {"muro_alto_2": 1, "muro_alto_4": 1, "muro_baixo_2": 1, "muro_baixo_4": 1}
SEM_FADE = {"muro_baixo_2", "muro_baixo_4", "pedestal", "altar_selo", "caixote", "barris",
            "lanterna", "degraus", "placa_mirante", "alavanca"}


def aplicar_modelos():
    for pid in MODELADAS:
        pc = KIT["pecas"][pid]
        pc["modelo"] = f"res://assets/arena3d/kit/{pid}.glb"
        if pid in VARIANTES_GLB:
            pc["variantes"] = [f"res://assets/arena3d/kit/{pid}_b.glb"]
        pc["fade_modelo"] = pid not in SEM_FADE
        if pid == "moita":
            pc["fade_alfa"] = 0.45
        pc["partes"] = [p for p in pc["partes"] if p.get("forma") in ("chama", "estandarte")]


aplicar_modelos()

if __name__ == "__main__":
    print(json.dumps(KIT, ensure_ascii=False, indent=1)[:300])
