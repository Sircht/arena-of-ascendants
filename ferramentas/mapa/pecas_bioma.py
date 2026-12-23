# Peças novas do kit (arena de 105 m): props chunky pintados à mão, uma forma por bioma.
# tam = [x, altura, z] na rotação 0; colisao = [[cx, cz, largura, profundidade]]; medidas em metros.
# O desenho vem de assets/arena3d/biomas/<peca>_<bioma>.glb (gerado por ferramentas/blender/props_biomas.py)
# e o jogo desenha tudo em MultiMesh com um material só (arena3d/props_biomas.gd).
BIOMAS = ["jardim", "gelo", "deserto", "lava", "centro"]


def _p(cat, tam, col, classe, uso, **extra):
    d = {"classe_altura": classe, "escala_altura_visual": 1.0, "escala_altura_borda": 1.0, "categoria": cat,
         "tam": tam, "colisao": col, "altura": tam[1] if col else 0.0, "partes": [], "uso": uso, "bioma": True}
    d.update(extra)
    return d


PECAS = {
    "rocha_p": _p("rocha", [2.0, 1.1, 1.5], [[0, 0, 2.0, 1.5]], "baixa", "Pedra baixa: para o corpo, tiro e visão passam por cima."),
    "tronco": _p("rocha", [3.0, 1.0, 1.0], [[0, 0, 3.0, 1.0]], "baixa", "Tronco caído, viga ou laje tombada: cobertura baixa comprida."),
    "rocha_m": _p("rocha", [2.0, 1.9, 2.0], [[0, 0, 2.0, 2.0]], "media", "Pedra média: para corpo e tiro, enxerga por cima."),
    "rocha_g": _p("rocha", [4.0, 3.2, 3.0], [[0, 0, 4.0, 3.0]], "media", "Pedra grande: canto cego de emboscada (para corpo, tiro e visão)."),
    "ruina_baixa_2": _p("parede", [2.0, 1.1, 1.0], [[0, 0, 2.0, 1.0]], "baixa", "Resto de muro: cobertura baixa."),
    "ruina_baixa_4": _p("parede", [4.0, 1.1, 1.0], [[0, 0, 4.0, 1.0]], "baixa", "Resto de muro comprido: cobertura baixa."),
    "ruina_alta_4": _p("parede", [4.0, 3.2, 1.0], [[0, 0, 4.0, 1.0]], "media", "Muro alto quebrado. Só no sentido N-S (rot 90/270), para não esconder o herói da câmera."),
    "coluna": _p("parede", [1.0, 3.4, 1.0], [[0, 0, 1.0, 1.0]], "media", "Coluna de ruína."),
    "arco_ruina": _p("portao", [6.0, 4.6, 1.0], [[-2.5, 0, 1.0, 1.0], [2.5, 0, 1.0, 1.0]], "media", "Arco: gargalo legível com 4 m de passagem."),
    "cristal_g": _p("rocha", [2.0, 3.0, 2.0], [[0, 0, 2.0, 2.0]], "media", "Marco do bioma: cristal de gelo, basalto em brasa, agulha de arenito ou pedra com musgo."),
    "arvore_g": _p("natureza", [1.5, 5.6, 1.5], [[0, 0, 1.5, 1.5]], "media", "Árvore do bioma: o tronco para corpo e tiro; a copa fica acima do herói."),
    "barris_b": _p("decor", [2.0, 1.1, 1.0], [[0, 0, 2.0, 1.0]], "baixa", "Barris: cobertura baixa."),
    "estandarte": _p("decor", [1.0, 4.4, 1.0], [[0, 0, 1.0, 1.0]], "media", "Estandarte azul e dourado: orienta o caminho de volta ao spawn."),
    "moita_alta": _p("natureza", [3.0, 1.3, 2.4], [], "baixa", "Mato alto: quem está dentro some para o inimigo e continua se vendo (fica translúcido).",
                     moita=[0, 0, 3.0, 2.4], fade_alfa=0.45),
    # --- construções e corredores (22/12/2026): módulos que encaixam na grade de 0,5 m
    "muro_6": _p("muro", [6.0, 2.3, 1.0], [[0, 0, 6.0, 1.0]], "media", "Parede de corredor ou pátio, nos dois sentidos: para corpo, tiro e visão. Baixa de propósito (2,3 m): na câmera de 60 graus só cobre 1,3 m atrás dela, e a janela do herói abre esse pedaço."),
    "muro_3": _p("muro", [3.0, 2.3, 1.0], [[0, 0, 3.0, 1.0]], "media", "Meia parede de corredor: fecha canto e deixa porta de 3,5 a 5 m."),
    "casa_m": _p("construcao", [6.0, 3.7, 5.0], [[0, 0, 6.0, 5.0]], "media", "Casa grande do bioma (não se entra): faz a parede da rua e o canto cego. Porta para o sul na rotação 0."),
    "casa_p": _p("construcao", [4.0, 3.4, 4.0], [[0, 0, 4.0, 4.0]], "media", "Casa pequena do bioma (não se entra): quina para contornar pelos quatro lados."),
    "torre": _p("construcao", [3.0, 5.4, 3.0], [[0, 0, 3.0, 3.0]], "media", "Torre: marco visto de longe, diz em que bairro você está."),
}
