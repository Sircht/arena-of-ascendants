# Gera data/mapas3d/arena_definitiva.json (terreno ASCII + peças + spawns + grafo)
# v2 (14/12): 76 x 76 m, praça central, anel de ronda e 4 quadrantes (2 jardins-labirinto ao norte,
# 2 casarios ao sul), praças de spawn a oeste/leste, Mirante ao norte e Comportas ao sul.
import json, math, random
from kit import KIT

N = 38          # células por lado
C = 2.0         # metros por célula
H = N * C / 2   # meia largura (m)
R_ILHA = 36.0   # superelipse (p = 4): centro da célula até aqui = chão


def cel_centro(i):
    return -H + C * i + 1.0


def raio4(x, z):
    return (abs(x) ** 4 + abs(z) ** 4) ** 0.25


def terreno():
    g = []
    for j in range(N):
        row = []
        for i in range(N):
            x, z = cel_centro(i), cel_centro(j)
            ax, az = abs(x), abs(z)
            ch = max(ax, az)
            # Alarga só os quatro flancos, mantendo o anel vazio de segurança.
            bonus = 2.8 * min(1.0, max(0.0, (min(ax, az) - 16) / 9))
            if ch >= H - 1 or raio4(x, z) > R_ILHA + bonus:
                c = " "
            elif ch < 8:
                c = "o"
            elif ch < 16:
                c = ":"
            else:
                c = "."
                if z < -17 and ax > 17:
                    c = ","          # jardins-labirinto (NO/NE)
                if z > 17 and ax > 17:
                    c = ";"          # casarios (SO/SE)
                if az < 3 and ax < 28:
                    c = ":"          # estrada oeste-leste
                if ax < 3 and az < 28:
                    c = ":"          # estrada norte-sul
            # Pontes laterais de flanco ao sul das pontes centrais.
            if 20 < ax < 24 and az < 12:
                c = "=" if az < 2 or 6 < z < 10 else "~"
            if 26 < z < 30 and ax < 12:
                c = "=" if ax < 2 else "~"
            # lagos dos jardins
            if 26 < ax < 30 and -26 < z < -22:
                c = "~"
            row.append(c)
        g.append("".join(row))
    return g


P = []   # [id, x, z, rot]


def add(pid, x, z, rot=0, espelha=True):
    P.append([pid, x, z, rot])
    if espelha and abs(x) > 0.01:
        # espelho no eixo N-S (x -> -x): as peças do kit são simétricas, a rotação fica
        P.append([pid, -x, z, rot])


# --- Selo Solar (centro, 16 x 16 m)
add("altar_selo", 0, 0)
# anel interno (Chebyshev 8,5): N/S baixos, L/O altos (cortam a linha entre os spawns), portões nas diagonais
for zz in (-8.5, 8.5):
    add("muro_baixo_2", 0, zz, espelha=False)
    add("muro_baixo_2", -2, zz)
for zz in (-2, 0, 2):
    add("muro_alto_2", -8.5, zz, 90)
add("pilar", -4.5, -8.5); add("pilar", -4.5, 8.5)
add("pilar", -8.5, -4.5); add("pilar", -8.5, 4.5)

# --- anel do meio (Chebyshev 16): portões nos 4 pontos cardeais, cantos abertos
add("arco_portao", 0, -16, 0, espelha=False)
add("arco_portao", 0, 16, 0, espelha=False)
add("arco_portao", -16, 0, 90)
for t in (5, 9):
    add("muro_baixo_4", -t, -16); add("muro_baixo_4", -t, 16)
    add("muro_alto_4", -16, -t, 90); add("muro_alto_4", -16, t, 90)
add("pilar", -12.5, -16); add("pilar", -12.5, 16)
add("pilar", -16, -12.5); add("pilar", -16, 12.5)
add("degraus", 0, -15, 0, espelha=False); add("degraus", 0, 15, 180, espelha=False)
add("degraus", -15, 0, 270)
# ronda (anel de 6,5 m): cobertura baixa no meio do anel
add("barris", -5, -12.5); add("barris", -5, 12.5)

# --- estrada oeste (do portão à ponte) e Praça Oeste (spawn do time oeste)
add("pilar", -25.5, -3.5); add("pilar", -25.5, 3.5)
add("pilar", -28.5, -6.5); add("pilar", -28.5, 6.5)
add("muro_baixo_4", -32.5, -6.5, 90); add("muro_baixo_4", -32.5, 6.5, 90)
add("arvore", -29.5, -10); add("arvore", -29.5, 10)
add("muro_baixo_2", -25.5, -14.5, 90); add("muro_baixo_2", -25.5, 14.5, 90)
add("barris", -19.5, -14); add("barris", -19.5, 14)

# Moita na saída interna da travessia e refúgio no desvio norte.
add("moita", -18.5, 9.5)
add("moita", -27, -12)

# --- Templo do Mirante (norte)
add("torre_mirante", 0, -30.5, 0, espelha=False)
add("placa_mirante", 0, -30.5, 0, espelha=False)
add("muro_alto_4", -6.5, -30, 90)
add("pilar", -6.5, -26.5)
add("muro_baixo_2", -4.5, -23.5)
add("moita", -9, -21.5)
add("arvore", -11.5, -26)

# --- Jardins-labirinto (NO e, por espelho, NE): sebes baixas, paredes altas N-S, lago, árvores e moitas
add("muro_alto_4", -17, -21, 90)          # divisa com o Mirante, com passagens
add("muro_alto_4", -17, -29.5, 90)
add("muro_baixo_4", -21, -17.5)           # frente do jardim (lado da praça)
add("muro_baixo_2", -30, -17.5)
add("muro_baixo_2", -26, -20.5, 90)       # sebes em volta do lago, com aberturas
add("muro_alto_2", -22.5, -25, 90)
add("muro_baixo_4", -27, -28.5)
add("arvore", -21, -30.5)
add("arvore", -30, -20)
add("moita", -20.5, -22)
add("moita", -24, -30)

# --- Casarios (SO e, por espelho, SE): casas fechadas, ruelas e um pátio com duas saídas
add("casa_grande", -28, 19.5)
add("casa_pequena", -19.5, 20.5)
add("casa_pequena", -30, 28)
add("casa_grande", -21, 30.5, 90)
add("barris", -25.5, 31)
add("muro_baixo_4", -17.5, 32.5, 90)

# Coberturas largas no lugar dos pequenos bloqueios soltos.
add("muro_baixo_2", -14, -14, 90)
add("muro_baixo_2", -14, 14, 90)
add("muro_baixo_2", -12, -5, 90)
add("muro_baixo_2", -12, 5, 90)
add("muro_baixo_2", -10, -12)
add("muro_baixo_2", -10, 12)
add("muro_baixo_4", -5, 22.5)
add("muro_baixo_4", -12, -31)
add("muro_baixo_2", -32, 13.5)
# Passagens externas dos jardins e pátios do casario.
add("muro_alto_4", -30, -28, 90)
add("muro_baixo_4", -28, -33)
add("muro_baixo_4", -32.5, 24)
add("muro_baixo_4", -29, 33)
add("moita", -30, -31.5)
add("moita", -25, 29)

# --- Portão das Comportas (sul)
add("comporta", 0, 33, 0, espelha=False)
add("barris", -8, 32.5)
add("moita", -9, 19)
add("arvore", -12.5, 24)


def spawns():
    # FFA: os 8 primeiros bem espalhados (W, E, N, S e os 4 quadrantes), depois os segundos pontos
    return [[-31, -2], [31, 2], [-4, -25.5], [4, 21], [-25, -24], [24.5, 22.5], [25, -24], [-24.5, 22.5],
            [-31, 2], [31, -2], [4, -25.5], [-4, 21], [-20, -33], [16, 34], [20, -33], [-16, 34]]


def cenario():
    """Anel externo FORA da área jogável: só desenho (sem colisão, sem fade, sem sombra).
    plataformas [x, z, l, p, y_topo, mat]; pecas [id, x, z, rot, y, escala];
    ilhas [x, y, z, raio]; cachoeiras [x, y_topo, z, largura, altura, rot_y].
    Norte alto (fica atrás do combate), sul baixo (a câmera olha de lá)."""
    pl, pc, il, ca = [], [], [], []
    def par(lista, item, ix=1):
        lista.append(item)
        if abs(item[ix]) > 0.01:
            m = list(item)
            m[ix] = -m[ix]
            if lista is pc:
                m[3] = (360 - m[3]) % 360 if m[3] in (90, 270) else m[3]
            lista.append(m)
    # plataformas: norte (muralha e templos), laterais (casario e torres), sul (jardim baixo)
    pl += [[0, -54, 132, 18, -2.4, "lajes_kit"], [0, 51, 132, 10, -4.5, "grama_kit"]]
    par(pl, [-55, -1, 18, 82, -3.4, "terra_kit"], 0)
    # muralha norte contínua com torres
    for k in range(-10, 11):
        pc.append(["muro_alto_4", round(k * 5.6, 1), -62.5, 0, -2.4, 1.4])
    for x in (-58, -38, -18, 18, 38, 58):
        pc.append(["torre_mirante", x, -62, 0, -2.4, 1.3])
    # templos do norte: casa grande escalada entre pilares, arco na frente
    for x in (-28, 28):
        pc.append(["casa_grande", x, -54, 0, -2.4, 1.7])
        pc.append(["arco_portao", x, -47.5, 0, -2.4, 1.2])
        for dx in (-5, 5):
            pc.append(["pilar", x + dx, -48, 0, -2.4, 1.3])
            pc.append(["lanterna", x + dx, -46.5, 0, -2.4, 1.0])
    pc.append(["torre_mirante", 0, -54, 0, -2.4, 2.2])
    for dx in (-7, 7):
        pc.append(["arvore", dx, -48, 0, -2.4, 1.5])
    for x in (-48, -42, -12, 12, 42, 48):
        pc.append(["arvore", x, -47, 0, -2.4, 1.4])
    # laterais: casario em degraus e torres de vigia
    for z, pid, rot in [(-34, "casa_grande", 90), (-24, "casa_pequena", 0), (-12, "casa_grande", 90),
                        (12, "casa_pequena", 90), (22, "casa_grande", 90), (33, "casa_pequena", 0)]:
        par(pc, [pid, -56, z, rot, -3.4, 1.3])
    for z in (-38, -2, 36):
        par(pc, ["torre_mirante", -60, z, 0, -3.4, 1.2])
    for k in range(-8, 9):
        par(pc, ["muro_baixo_4", -63.5, round(k * 4.8, 1), 90, -3.4, 1.2])
    for z in (-29, -18, -6, 6, 17, 28):
        par(pc, ["arvore", -48.5, z, 0, -3.4, 1.3])
    for z in (-18, 6):
        par(pc, ["lanterna", -49.5, z + 3, 0, -3.4, 1.0])
    # sul: só baixo (moitas, árvores pequenas, muro baixo, barris) para não tapar o combate
    for x in range(-56, 57, 8):
        pc.append(["moita", x, 46.5, 0, -4.5, 1.2])
    for x in (-52, -36, -20, 20, 36, 52):
        pc.append(["arvore", x, 51, 0, -4.5, 1.0])
    for x in range(-58, 59, 4):
        pc.append(["muro_baixo_4", x, 55.2, 0, -4.5, 1.0])
    for x in (-44, -28, 28, 44):
        pc.append(["barris", x, 49, 0, -4.5, 1.0])
    # ilhas flutuantes ao longe, em alturas diferentes
    rnd = random.Random(7)
    for k in range(14):
        a = k * (2 * math.pi / 14) + rnd.uniform(-0.15, 0.15)
        r = rnd.uniform(78, 98)
        il.append([round(math.cos(a) * r, 1), round(rnd.uniform(-9, 5), 1), round(math.sin(a) * r * 0.9 - 6, 1),
                   round(rnd.uniform(4, 9), 1)])
    # cachoeiras: das bordas externas das plataformas e de algumas ilhas
    for z in (-26, 14):
        par(ca, [-64.2, -3.4, z, 5.0, 14.0, 90], 0)
    for x in (-46, 46, -8, 8):
        ca.append([x, -2.4, -62.2, 4.0, 13.0, 0])
    for i in (0, 3, 5, 9, 11):
        x, y, z, r = il[i]
        ca.append([x, y + 0.3, z + r * 0.9, r * 0.5, 9.0, 0])
    return {"plataformas": pl, "pecas": pc, "ilhas": il, "cachoeiras": ca}


LAYOUT = {
    "_LEIA": "Layout da Arena definitiva, montado só com peças do kit (data/mapas3d/kit_modular.json). "
             "terreno: 38 x 38 células de 2 m (76 x 76 m), linha 0 = norte (z = -38), coluna 0 = oeste (x = -38); "
             "legenda no kit. pecas: [id, x, z, rotação] em metros (x = leste, z = sul, câmera ao sul). "
             "cenario: construções, ilhas e cachoeiras FORA da área jogável (só desenho, sem colisão). "
             "Para remontar ou variar o mapa, edite ferramentas/mapa/layout.py, rode gerar_json.py e o teste (ferramentas/testar.gd).",
    "nome": "Arena dos Anéis (definitiva v2)",
    "tamanho_m": [76, 76],
    "simetria": "espelho_x",
    "terreno": terreno(),
    "pecas": P,
    "cenario": cenario(),
    "cristais_borda": [[20, -36], [28, -36], [33, -32], [36, -26], [36, -19]],
    "spawns_times": [[-31, 0], [31, 0]],
    "spawns_ffa": spawns(),
    "loot": [[0, 3.0], [0, -24.5], [0, 20.5], [-24, -24], [24, -24], [-26.5, 26], [26.5, 26], [-31, -6], [31, -6]],
    "zona_centro_m": [0, 0],
    "zonas": {
        "selo": {"nome": "Selo Solar", "rect": [-8, -8, 16, 16], "papel": "objetivo/centro, cobertura baixa, sem parede alta dentro"},
        "ronda": {"nome": "Anel de Ronda", "rect": [-16, -16, 32, 32], "papel": "anel de flanco em volta do selo (loop interno)"},
        "praca_o": {"nome": "Praça Oeste", "rect": [-36, -11, 11, 22], "papel": "spawn do time oeste"},
        "praca_l": {"nome": "Praça Leste", "rect": [25, -11, 11, 22], "papel": "spawn do time leste"},
        "mirante": {"nome": "Templo do Mirante", "rect": [-17, -36, 34, 19], "papel": "marco norte, neutro, revela de cima"},
        "comportas": {"nome": "Portão das Comportas", "rect": [-17, 17, 34, 19], "papel": "marco sul, neutro, ponte sobre o canal"},
        "jardim_no": {"nome": "Jardim-Labirinto NO", "rect": [-36, -36, 19, 19], "papel": "labirinto de sebes com lago: corredores e moitas"},
        "jardim_ne": {"nome": "Jardim-Labirinto NE", "rect": [17, -36, 19, 19], "papel": "labirinto de sebes com lago: corredores e moitas"},
        "casario_so": {"nome": "Casario SO", "rect": [-36, 17, 19, 19], "papel": "casas fechadas, ruelas e pátio"},
        "casario_se": {"nome": "Casario SE", "rect": [17, 17, 19, 19], "papel": "casas fechadas, ruelas e pátio"},
    },
    "ligacoes": [
        ["selo", "ronda", "portão NO do anel interno"],
        ["selo", "ronda", "portão NE do anel interno"],
        ["selo", "ronda", "portão SO do anel interno"],
        ["selo", "ronda", "portão SE do anel interno"],
        ["ronda", "praca_o", "portão oeste + ponte oeste"],
        ["ronda", "praca_l", "portão leste + ponte leste"],
        ["ronda", "mirante", "portão norte"],
        ["ronda", "comportas", "portão sul"],
        ["ronda", "jardim_no", "canto NO aberto"],
        ["ronda", "jardim_ne", "canto NE aberto"],
        ["ronda", "casario_so", "canto SO aberto"],
        ["ronda", "casario_se", "canto SE aberto"],
        ["praca_o", "jardim_no", "fim norte do canal oeste"],
        ["praca_o", "casario_so", "fim sul do canal oeste"],
        ["praca_l", "jardim_ne", "fim norte do canal leste"],
        ["praca_l", "casario_se", "fim sul do canal leste"],
        ["mirante", "jardim_no", "passagens na parede do templo"],
        ["mirante", "jardim_ne", "passagens na parede do templo"],
        ["comportas", "casario_so", "ruela oeste e beira do canal sul"],
        ["comportas", "casario_se", "ruela leste e beira do canal sul"],
    ],
    "mecanicas": {
        "_LEIA": "Mecânicas do mapa. Só o Mirante está ligado (valores de hipótese, decisão do Christopher). Alavanca e canais: posições reservadas, regra pendente (precisa de sincronia de rede).",
        "mirante": {"ativo": True, "area": [-3.5, -35, 7, 7], "raio_m": 18, "regra": "LIGADA (hipótese reversível): quem pisa na moldura do Mirante enxerga inimigos até 18 m, mesmo atrás de parede. Desligar: ativo = false"},
        "alavanca": {"pos": [0, 23.5], "regra": "pendente: abre/fecha as comportas; canais sobem e descem"},
        "canais": {"celulas": "~", "regra": "pendente: quando secos, as células de água viram vau andável"},
        "lava": {"regra": "visual, sem dano no casario sudeste"},
    },
}

if __name__ == "__main__":
    print(len(P), "peças")
    for r in LAYOUT["terreno"]:
        print("|" + r + "|")
