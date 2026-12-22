# Gera o layout da arena (data/mapas3d/arena_definitiva.json): terreno, relevo, peças, spawns e grafo.
# v3 (21/12/2026): 105 x 105 m, célula de 1,5 m (70 x 70). Quatro biomas (jardim NO, gelo NE,
# deserto SO, lava SE) em volta do Selo Solar, com platôs, rampas, canais e pontes.
# ONDE MUDAR: cada bloco abaixo tem o nome do lugar. Tudo é espelhado em x (esquerda = direita),
# então basta mexer no lado oeste. Depois rode gerar_arena.py e o teste (ferramentas/testar.gd).
import math
import numpy as np

N = 70          # células por lado
C = 1.5         # metros por célula
H = N * C / 2   # meia largura: 52,5 m
R_ILHA = 50.6   # raio da ilha nos eixos (superelipse p = 3,4)
ALTURA_PLATO = 1.7   # quanto o platô fica acima do chão (m)


def centro(i):
    return -H + C * (i + 0.5)


def costa(x, z):
    """Raio da ilha na direção (x, z): costa orgânica, igual dos dois lados."""
    a = math.atan2(z, abs(x))
    onda = 0.9 * math.sin(5 * a + 0.6) + 0.7 * math.sin(9 * a + 2.1) - 0.5
    return R_ILHA + onda


def dentro(x, z):
    p = 3.4
    return (abs(x) ** p + abs(z) ** p) ** (1 / p) < costa(x, z)


# --- platôs: [nome, x0, z0, x1, z1] em metros (múltiplos de 1,5), só o lado oeste e o do meio
PLATOS = [
    ("jardim", -36.0, -33.0, -21.0, -21.0),
    ("deserto", -37.5, 24.0, -22.5, 34.5),
    ("mirante", -7.5, -42.0, 7.5, -33.0),
]
# rampas: [sentido em que sobe, x0, z0, x1, z1]
RAMPAS = [
    ("^", -31.5, -21.0, -25.5, -16.5), ("<", -21.0, -30.0, -16.5, -24.0), ("v", -34.5, -37.5, -28.5, -33.0),
    ("v", -33.0, 19.5, -27.0, 24.0), ("<", -22.5, 27.0, -18.0, 33.0), (">", -42.0, 25.5, -37.5, 31.5),
    (">", -12.0, -40.5, -7.5, -34.5), ("^", -3.0, -33.0, 3.0, -28.5),
]
INVERSO = {"<": ">", ">": "<", "^": "^", "v": "v"}


def relevo():
    g = [["." for _ in range(N)] for _ in range(N)]

    def pinta(ch, x0, z0, x1, z1):
        for j in range(N):
            for i in range(N):
                if x0 < centro(i) < x1 and z0 < centro(j) < z1:
                    g[j][i] = ch
    for _, x0, z0, x1, z1 in PLATOS:
        pinta("1", x0, z0, x1, z1)
        pinta("1", -x1, z0, -x0, z1)
    # cantos cortados: o platô não lê como caixa
    for _, x0, z0, x1, z1 in PLATOS:
        for s in (1, -1):
            for cx, cz in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)):
                i = int((s * cx - s * math.copysign(0.7, cx - (x0 + x1) / 2) + H) // C)
                j = int((cz - math.copysign(0.7, cz - (z0 + z1) / 2) + H) // C)
                g[j][i] = "."
    for ch, x0, z0, x1, z1 in RAMPAS:
        pinta(ch, x0, z0, x1, z1)
        pinta(INVERSO[ch], -x1, z0, -x0, z1)
    return ["".join(r) for r in g]


def terreno():
    g = []
    for j in range(N):
        linha = []
        for i in range(N):
            x, z = centro(i), centro(j)
            ax, r = abs(x), math.hypot(x, z)
            if i in (0, N - 1) or j in (0, N - 1) or not dentro(x, z):
                c = " "
            elif r < 8.6:
                c = "o"
            elif 11.5 < r < 16.0 or ax < 3 or abs(z) < 3:
                c = ":"
            else:
                c = "," if z < 0 else ";"
            if 31.5 < ax < 36 and abs(z) < 12:       # canais oeste e leste, com ponte no meio
                c = "=" if abs(z) < 3 else "~"
            if 34.5 < z < 39 and ax < 13.5:          # canal sul (comportas), com ponte no meio
                c = "=" if ax < 3 else "~"
            linha.append(c)
        g.append("".join(linha))
    return g


P = []   # [id, x, z, rot]


def add(pid, x, z, rot=0):
    P.append([pid, x, z, rot])
    if abs(x) > 0.01:
        P.append([pid, -x, z, rot])


# --- SELO SOLAR (centro): colunas quebradas nas diagonais, muro alto a oeste e leste
add("altar_selo", 0, 0)
for zz in (-9.5, 9.5):
    add("ruina_baixa_4", 0, zz)
    add("coluna", -6.5, zz * 0.0 + (7 if zz > 0 else -7))
for zz in (-2.5, 1.5):      # a emenda fica fora do eixo: um nascimento de time não enxerga o outro
    add("ruina_alta_4", -9.5, zz, 90)

# --- RONDA (anel de 11 a 17 m): gargalo dos arcos nos 4 pontos cardeais, cantos abertos
add("arco_ruina", 0, -18.5); add("arco_ruina", 0, 18.5)
add("arco_ruina", -18.5, 0, 90)
for zz in (-1, 1):
    add("ruina_alta_4", -18.5, zz * 6, 90)
    add("ruina_baixa_4", -6, zz * 18.5)
    add("rocha_m", -13, zz * 6)
    add("barris_b", -7, zz * 14)
    add("rocha_g", -13.5, zz * 17)
# pedras que quebram as retas longas das diagonais (ninguém atravessa o mapa numa linha só)
add("rocha_m", -14.5, 11.5); add("rocha_m", -9.5, 9.5)
add("rocha_m", -14, -10.5); add("rocha_m", -9.5, -10)

# --- ESTRADA e PRAÇA OESTE/LESTE (nascimento dos times): canal com ponte e duas voltas por fora
for zz in (-1, 1):
    add("coluna", -30, zz * 4.5)
    add("ruina_baixa_2", -26, zz * 3.5)
    add("ruina_alta_4", -39, zz * 7, 90)      # tapa a visão do spawn vindo da ponte
    add("ruina_baixa_4", -45, zz * 9)
    add("rocha_g", -28, zz * 12)              # quina de emboscada no fim do canal
    add("moita_alta", -24.5, zz * 13)
    add("estandarte", -37.5, zz * 13.5)
    add("cristal_g", -44, zz * 16)
    add("arvore_g", -22.5, zz * 8)

# --- JARDIM / GELO (norte)
add("arvore_g", -33.5, -25); add("ruina_baixa_4", -28.5, -25)      # em cima do platô
add("cristal_g", -23.5, -31.5)
add("rocha_g", -39, -30.5, 90); add("moita_alta", -39.5, -25)      # passagem de fora do platô
add("ruina_alta_4", -44, -26, 90)
add("arvore_g", -42, -37); add("moita_alta", -37.5, -40)
add("rocha_g", -25, -39); add("ruina_baixa_4", -30, -43.5)
add("moita_alta", -20, -38.5); add("arvore_g", -17, -44)
add("ruina_alta_4", -14.5, -31, 90); add("rocha_m", -16, -21)
add("moita_alta", -34, -18.5); add("rocha_g", -38.5, -18)
add("arvore_g", -21, -17); add("moita_alta", -9, -23)

# --- MIRANTE (norte, no alto)
add("coluna", -5.5, -39.5); add("ruina_baixa_2", -4.5, -34.5)
add("rocha_g", -7.5, -28); add("barris_b", -10, -45.5)
add("cristal_g", 0, -48.5)      # encostado na borda: não sobra fresta apertada atrás

# --- DESERTO / LAVA (sul)
add("rocha_g", -29.5, 32.5); add("ruina_baixa_4", -26, 26)     # em cima do platô
add("coluna", -36, 27)
add("ruina_alta_4", -39, 21, 90); add("moita_alta", -42.5, 22)     # passagem de fora
add("rocha_g", -40, 36.5); add("moita_alta", -34, 37)
add("arvore_g", -35, 42); add("rocha_g", -28.5, 39)
add("moita_alta", -24, 38); add("ruina_baixa_4", -31, 44)
add("ruina_alta_4", -18, 38, 90); add("arvore_g", -21.5, 43.5)
add("cristal_g", -21, 20.5); add("moita_alta", -25.5, 18)
add("ruina_alta_4", -14, 26, 90); add("rocha_m", -16.5, 31)

# --- COMPORTAS (sul)
add("ruina_baixa_2", -5.5, 33); add("rocha_g", -7.5, 25.5); add("moita_alta", -9, 30)
add("ruina_baixa_4", -8, 41.5); add("cristal_g", 0, 49.5)
add("barris_b", -13, 45.5)

# --- respiro: pedras que o preenchimento automático (preencher) põe onde a cobertura fica longe demais
COBERTURA_MAX = 8.0


def preencher(kit, livre_de):
    """Põe rocha média/baixa no ponto andável mais longe de qualquer cobertura, até todos ficarem a
    menos de COBERTURA_MAX. livre_de(x, z, folga) diz se cabe ali sem fechar passagem."""
    n = 0
    while n < 40:
        x, z, d = livre_de.mais_longe(P)
        if d <= COBERTURA_MAX:
            break
        pid = ["rocha_p", "rocha_m", "tronco"][n % 3]
        add(pid, -abs(x) if abs(x) > 2 else 0, z)
        n += 1
    return n


LOOT = [[0, 4.5], [0, -37.5], [0, 30], [-28.5, -29], [28.5, -29], [-33, 28.5], [33, 28.5],
        [-41.5, -4], [41.5, -4], [-22, -11], [22, -11], [-22, 23.5], [22, 23.5]]
SPAWNS_TIMES = [[-43.5, 0], [43.5, 0]]

ZONAS = {
    "selo": {"nome": "Selo Solar", "rect": [-9, -9, 18, 18], "papel": "centro e objetivo final da zona, cobertura quebrada"},
    "ronda": {"nome": "Anel de Ronda", "rect": [-18, -18, 36, 36], "papel": "volta interna em torno do selo"},
    "praca_o": {"nome": "Praça Oeste", "rect": [-51, -13, 15, 26], "papel": "nascimento do time oeste, atrás do canal"},
    "praca_l": {"nome": "Praça Leste", "rect": [36, -13, 15, 26], "papel": "nascimento do time leste, atrás do canal"},
    "mirante": {"nome": "Mirante", "rect": [-15, -49, 30, 30], "papel": "platô neutro ao norte: quem sobe enxerga longe"},
    "comportas": {"nome": "Comportas", "rect": [-15, 19, 30, 30], "papel": "canal e ponte ao sul"},
    "jardim": {"nome": "Jardim", "rect": [-48, -48, 33, 33], "papel": "platô com 3 rampas, árvores e mato"},
    "gelo": {"nome": "Gelo", "rect": [15, -48, 33, 33], "papel": "platô com 3 rampas, cristais e pinheiros"},
    "deserto": {"nome": "Deserto", "rect": [-48, 15, 33, 33], "papel": "platô com 3 rampas, arenito e dunas"},
    "lava": {"nome": "Lava", "rect": [15, 15, 33, 33], "papel": "platô com 3 rampas, basalto e brasas"},
}
LIGACOES = [
    ["selo", "ronda", "abertura NO"], ["selo", "ronda", "abertura NE"],
    ["selo", "ronda", "abertura SO"], ["selo", "ronda", "abertura SE"],
    ["ronda", "praca_o", "arco e ponte oeste"], ["ronda", "praca_l", "arco e ponte leste"],
    ["ronda", "mirante", "arco norte e rampa"], ["ronda", "comportas", "arco sul"],
    ["ronda", "jardim", "canto NO"], ["ronda", "gelo", "canto NE"],
    ["ronda", "deserto", "canto SO"], ["ronda", "lava", "canto SE"],
    ["praca_o", "jardim", "volta norte do canal"], ["praca_o", "deserto", "volta sul do canal"],
    ["praca_l", "gelo", "volta norte do canal"], ["praca_l", "lava", "volta sul do canal"],
    ["mirante", "jardim", "rampa oeste e trilha de fora"], ["mirante", "gelo", "rampa leste e trilha de fora"],
    ["comportas", "deserto", "margens do canal sul"], ["comportas", "lava", "margens do canal sul"],
]
MECANICAS = {
    "_LEIA": "Mecânicas do mapa. Mirante: quem está no alto do platô norte enxerga inimigos até raio_m, mesmo atrás de "
             "parede. Alavanca e canais: posições reservadas, regra pendente.",
    "mirante": {"ativo": True, "area": [-7.5, -42, 15, 9], "raio_m": 18,
                "regra": "Desligar: ativo = false. Todo o topo do platô norte conta."},
    "alavanca": {"pos": [0, 41.5], "regra": "pendente: abre/fecha as comportas"},
    "canais": {"celulas": "~", "regra": "pendente: quando secos, a água vira vau andável"},
    "lava": {"regra": "visual, sem dano no quadrante sudeste"},
}
RELEVO_CFG = {
    "_LEIA": "Relevo: . = chão, 1 = platô, ^ v < > = rampa (aponta para onde sobe). Beirada de platô e lado de rampa "
             "param o corpo; o tiro passa por cima. De baixo não se enxerga quem está no alto longe da beirada.",
    "altura_plato_m": ALTURA_PLATO, "beirada_m": 0.5, "visao_beirada_m": 2.5,
}


def cenario():
    """Fora da ilha (só desenho): terraços do público e ilhotas flutuantes."""
    import random
    rnd = random.Random(7)
    pl = [[0, -67, 60, 9, -3.5, "grama_kit"], [-70, 0, 9, 46, -4.5, "grama_kit"], [70, 0, 9, 46, -4.5, "grama_kit"]]
    il = []
    for k in range(16):
        a = k * (2 * math.pi / 16) + 0.2 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(84, 104)
        il.append([round(math.cos(a) * r, 1), round(rnd.uniform(-12, 1), 1), round(math.sin(a) * r * 0.92, 1), round(rnd.uniform(5, 10), 1)])
    return {"plataformas": pl, "pecas": [], "ilhas": il, "cachoeiras": []}
