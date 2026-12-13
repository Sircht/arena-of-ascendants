# Gera data/mapas3d/arena_definitiva.json (terreno ASCII + peças + spawns + grafo)
import json, math
from kit import KIT

N = 30          # células por lado
C = 2.0         # metros por célula
R_ILHA = 29.5   # centro da célula até aqui = chão

def cel_centro(i):
    return -30.0 + C * i + 1.0

def terreno():
    g = []
    for j in range(N):
        row = []
        for i in range(N):
            x, z = cel_centro(i), cel_centro(j)
            r = math.hypot(x, z)
            ch = max(abs(x), abs(z))
            if r > R_ILHA:
                c = " "
            elif ch < 7:
                c = "o"
            elif ch < 15:
                c = ":"
            else:
                c = "."
                # cantos (fora dos eixos): jardins ao norte, grama baixa no sul
                if abs(x) > 12 and abs(z) > 12:
                    c = ","
                # norte: jardins do templo
                if z < -16 and abs(x) > 6:
                    c = ","
            # canais oeste/leste: x em [-20,-16] e [16,20], z em [-10,10]
            if 16 < abs(x) < 20 and abs(z) < 10:
                c = "="if abs(z) < 2 else "~"
            # canal sul: z em [16,20], x em [-10,10]
            if 16 < z < 20 and abs(x) < 10:
                c = "=" if abs(x) < 2 else "~"
            row.append(c)
        g.append("".join(row))
    return g

P = []   # [id, x, z, rot]

def add(pid, x, z, rot=0, espelha=True):
    P.append([pid, x, z, rot])
    if espelha and abs(x) > 0.01:
        # espelho no eixo N-S (x -> -x): peças simétricas mantêm a rotação
        r2 = {0: 0, 90: 270, 180: 180, 270: 90}[rot] if pid in ASSIM else rot
        P.append([pid, -x, z, r2])

ASSIM = set()   # peças assimétricas (nenhuma por enquanto)

# --- Selo Solar (centro)
add("altar_selo", 0, 0)
add("pedestal", -4, -4); add("pedestal", -4, 4)
# --- anel interno (Chebyshev 7..8): N/S baixos, L/O altos, portões nas diagonais
for x in (-2, 0, 2):
    add("muro_baixo_2", x, -7.5, espelha=False)
    add("muro_baixo_2", x, 7.5, espelha=False)
for z in (-2, 0, 2):
    add("muro_alto_2", -7.5, z, 90)
add("pilar", -3.5, -7.5); add("pilar", -3.5, 7.5)
add("pilar", -7.5, -3.5); add("pilar", -7.5, 3.5)
# --- anel do meio (Chebyshev 15..16): portões nos 4 pontos cardeais, cantos abertos
add("arco_portao", 0, -15.5, 0, espelha=False)
add("arco_portao", 0, 15.5, 0, espelha=False)
add("arco_portao", -15.5, 0, 90)
for t in (5, 9):
    add("muro_baixo_4", -t, -15.5); add("muro_baixo_4", -t, 15.5)
    add("muro_alto_4", -15.5, -t, 90); add("muro_alto_4", -15.5, t, 90)
add("pilar", -11.5, -15.5); add("pilar", -11.5, 15.5)
add("pilar", -15.5, -11.5); add("pilar", -15.5, 11.5)
# degraus visuais nos portões
add("degraus", 0, -14.5, 0, espelha=False); add("degraus", 0, 14.5, 180, espelha=False)
add("degraus", -14.5, 0, 270)
# --- ronda: cobertura baixa nos lados e nos cantos
add("barris", -5.5, -11.5); add("barris", -5.5, 11.5)
add("caixote", -11.5, -6); add("caixote", -11.5, 6)
add("caixote", 0, -12, espelha=False); add("caixote", 0, 12, espelha=False)
add("pedestal", -11.5, -11.5); add("pedestal", -11.5, 11.5)
# --- Praça Oeste (spawn do time oeste) e Leste por espelho
add("pilar", -21.5, -4.5); add("pilar", -21.5, 4.5)
add("muro_baixo_4", -26.5, -6.5, 90); add("muro_baixo_4", -26.5, 6.5, 90)
add("arvore", -25.5, -10.5); add("arvore", -25.5, 10.5)
add("lanterna", -28, -2.5); add("lanterna", -28, 2.5)
# --- Templo do Mirante (norte)
add("torre_mirante", 0, -24.5, 0, espelha=False)
add("placa_mirante", 0, -24.5, 0, espelha=False)
add("muro_baixo_2", -4, -20.5)
add("moita", -8.5, -20.5)
add("arvore", -12.5, -19.5)
add("arvore", -5.5, -26.5)
add("lanterna", -2.5, -20.5)
add("pedestal", -8.5, -17.5)
# --- Portão das Comportas (sul)
add("comporta", 0, 27.5, 0, espelha=False)
add("alavanca", 0, 24.5, 0, espelha=False)
add("pedestal", -6, 23)
add("barris", -8, 26.5)
add("lanterna", -4, 26.5)
# --- cantos: Jardim NO/NE e Casario SO/SE
add("arvore", -18.5, -16.5)
add("moita", -18.5, -19)
add("arvore", -14, -22)
add("caixote", -20.5, -14.5)
add("casa_pequena", -17, 20)
add("arvore", -21, 14.5)

add("moita", -13.5, 21.5)

def spawns():
    # FFA: os 8 primeiros bem espalhados (FFA solo de 8 = W, E, N, S e os 4 cantos), depois os segundos pontos
    s = [[-24, -3], [24, 3], [-4, -22.5], [4, 23], [-22, -16.5], [18, 17], [22, -16.5], [-18, 17],
         [-24, 3], [24, -3], [4, -22.5], [-4, 23], [-16, -22], [12, 23], [16, -22], [-12, 23]]
    return s

LAYOUT = {
    "_LEIA": "Layout da Arena definitiva, montado só com peças do kit (data/mapas3d/kit_modular.json). "
             "terreno: 30 x 30 células de 2 m, linha 0 = norte (z = -30), coluna 0 = oeste (x = -30); "
             "legenda no kit. pecas: [id, x, z, rotação] em metros (x = leste, z = sul, câmera ao sul). "
             "Para remontar ou variar o mapa, troque peças/posições aqui e rode o teste (ferramentas/testar.gd).",
    "nome": "Arena dos Anéis (definitiva v1)",
    "tamanho_m": [60, 60],
    "simetria": "espelho_x",
    "terreno": terreno(),
    "pecas": P,
    "spawns_times": [[-24, 0], [24, 0]],
    "spawns_ffa": spawns(),
    "loot": [[0, 3.0], [0, -20.0], [0, 21.5], [-19, -12.5], [19, -12.5], [-19, 13.5], [19, 13.5]],
    "zona_centro_m": [0, 0],
    "zonas": {
        "selo": {"nome": "Selo Solar", "rect": [-7, -7, 14, 14], "papel": "objetivo/centro, cobertura baixa, sem parede alta dentro"},
        "ronda": {"nome": "Anel de Ronda", "rect": [-15, -15, 30, 30], "papel": "anel de flanco em volta do selo (loop interno)"},
        "praca_o": {"nome": "Praça Oeste", "rect": [-30, -9, 10, 18], "papel": "spawn do time oeste"},
        "praca_l": {"nome": "Praça Leste", "rect": [20, -9, 10, 18], "papel": "spawn do time leste"},
        "mirante": {"nome": "Templo do Mirante", "rect": [-10, -30, 20, 14], "papel": "marco norte, neutro"},
        "comportas": {"nome": "Portão das Comportas", "rect": [-10, 20, 20, 10], "papel": "marco sul, neutro"},
        "jardim_no": {"nome": "Jardim NO", "rect": [-26, -26, 14, 14], "papel": "flanco com moitas"},
        "jardim_ne": {"nome": "Jardim NE", "rect": [12, -26, 14, 14], "papel": "flanco com moitas"},
        "casario_so": {"nome": "Casario SO", "rect": [-26, 12, 14, 14], "papel": "flanco com casas"},
        "casario_se": {"nome": "Casario SE", "rect": [12, 12, 14, 14], "papel": "flanco com casas"},
    },
    "ligacoes": [
        ["selo", "ronda", "portão NO do anel interno (4,2 m)"],
        ["selo", "ronda", "portão NE do anel interno (4,2 m)"],
        ["selo", "ronda", "portão SO do anel interno (4,2 m)"],
        ["selo", "ronda", "portão SE do anel interno (4,2 m)"],
        ["ronda", "praca_o", "ponte oeste + portão oeste"],
        ["ronda", "praca_l", "ponte leste + portão leste"],
        ["ronda", "mirante", "portão norte"],
        ["ronda", "comportas", "portão sul + ponte sul"],
        ["ronda", "jardim_no", "abertura do canto NO"],
        ["ronda", "jardim_ne", "abertura do canto NE"],
        ["ronda", "casario_so", "abertura do canto SO"],
        ["ronda", "casario_se", "abertura do canto SE"],
        ["praca_o", "jardim_no", "estrada de borda"],
        ["praca_o", "casario_so", "estrada de borda"],
        ["praca_l", "jardim_ne", "estrada de borda"],
        ["praca_l", "casario_se", "estrada de borda"],
        ["mirante", "jardim_no", "estrada de borda"],
        ["mirante", "jardim_ne", "estrada de borda"],
        ["comportas", "casario_so", "estrada de borda (ao sul do canal)"],
        ["comportas", "casario_se", "estrada de borda (ao sul do canal)"],
    ],
    "mecanicas": {
        "_LEIA": "Mecânicas do mapa. Só o Mirante está ligado (valores de hipótese, decisão do Christopher). Alavanca e canais: marcadores, regra pendente (precisa de sincronia de rede).",
        "mirante": {"ativo": True, "area": [-3.5, -28, 7, 7], "raio_m": 18, "regra": "LIGADA (hipótese reversível): quem pisa na moldura do Mirante enxerga inimigos até 18 m, mesmo atrás de parede. Desligar: ativo = false"},
        "alavanca": {"pos": [0, 24.5], "regra": "pendente: abre/fecha as comportas; canais sobem e descem"},
        "canais": {"celulas": "~", "regra": "pendente: quando secos, as células de água viram vau andável"},
        "lava": {"regra": "não usada neste mapa (o concept não tem lava); tipo de terreno reservado"},
    },
}

if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    with open(out + "/kit_modular.json", "w") as f:
        json.dump(KIT, f, ensure_ascii=False, indent=1)
    lay = dict(LAYOUT)
    with open(out + "/arena_definitiva.json", "w") as f:
        # terreno legível: uma linha por fileira
        s = json.dumps(lay, ensure_ascii=False, indent=1)
        f.write(s)
    print(len(P), "peças")
    for r in LAYOUT["terreno"]:
        print("|" + r + "|")
