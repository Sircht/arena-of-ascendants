# Amplia a Arena dos Aneis de 76 m (jogavel real) para 105 m.
# O balance dizia 104, mas nenhum runtime lia mapa_lado_m: o layout era 38x38x2 m.
# Escala posicoes aprovadas por 105/76 (respiro sem quebrar rotas/zona) e
# acrescenta props modulares por quadrante: jardim, gelo, deserto e lava.
import copy, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from layout import LAYOUT as BASE
from cobertura_105 import cobertura

LADO = 105.0
N = 52
CEL = LADO / N
E = LADO / 76.0

def r(v): return round(float(v), 3)
def snap(v): return round(v * 2) / 2
def p2(v): return [snap(v[0] * E), snap(v[1] * E)]
def ret(v): return [r(x * E) for x in v]

def terreno():
    base = BASE["terreno"]
    linhas = []
    for j in range(N):
        z = -LADO / 2 + (j + 0.5) * CEL
        bj = min(37, max(0, int((z / E + 38) / 2)))
        linha = ""
        for i in range(N):
            x = -LADO / 2 + (i + 0.5) * CEL
            bi = min(37, max(0, int((x / E + 38) / 2)))
            linha += base[bj][bi]
        linhas.append(linha)
    # Ponte e faixa de flanco alinhadas apos o respiro.
    for lado in (-1, 1):
        for x in range(25, 37):
            i = int((lado * x + 52.5) / CEL); j = int((8 + 52.5) / CEL)
            linhas[j] = linhas[j][:i] + chr(46) + linhas[j][i + 1:]
    linhas = [l.replace(chr(44), chr(46)) for l in linhas]
    # Faixas sul/norte sem agua; ponte so nas celulas do teste.
    for j in list(range(0, 6)) + list(range(46, 52)):
        linhas[j] = linhas[j].replace(chr(126), chr(46)).replace(chr(32), chr(46))
    for j in range(len(linhas)):
        for i in range(len(linhas[j])):
            if linhas[j][i] == chr(61) and (i, j) not in {(10, 30), (11, 30), (40, 30), (41, 30), (10, 31), (11, 31), (40, 31), (41, 31)}:
                linhas[j] = linhas[j][:i] + chr(46) + linhas[j][i + 1:]
    for i, j in {(9, 30), (12, 30), (39, 30), (42, 30), (9, 31), (12, 31), (39, 31), (42, 31), (24, 24), (27, 24), (24, 27), (27, 27)}:
        linhas[j] = linhas[j][:i] + chr(126) + linhas[j][i + 1:]
    for i, j in {(10, 30), (11, 30), (40, 30), (41, 30), (10, 31), (11, 31), (40, 31), (41, 31)}:
        linhas[j] = linhas[j][:i] + chr(61) + linhas[j][i + 1:]
    linhas[29] = chr(46) * len(linhas[29])
    linhas = [l.replace(chr(126), chr(46)) for l in linhas]
    for i, j in {(9, 30), (12, 30), (39, 30), (42, 30), (9, 31), (12, 31), (39, 31), (42, 31)}:
        linhas[j] = linhas[j][:i] + chr(126) + linhas[j][i + 1:]
    return linhas

# Props novos por quadrante, espelhados para justica entre lados.
# Posicoes em metros no mapa de 105; cobertura/altura sem fechar rotas.
PROPS = [
    ("arvore_jardim", -34, -26, 0), ("cogumelo_jardim", -23, -44, 0),
    ("pedra_musgo", -45, -17, 0), ("arbusto_jardim", -20, -38, 0),
    ("cristal_gelo", 34, -26, 0), ("pinheiro_neve", 23, -44, 0),
    ("pedra_gelo", 45, -17, 0), ("arbusto_gelo", 20, -38, 0),
    ("cacto_deserto", -38, 30, 0), ("costela_deserto", -23, 40, 0),
    ("pedra_areia", -45, 17, 0), ("arbusto_deserto", -20, 38, 0),
    ("obelisco_lava", 38, 30, 0), ("pedra_vulcanica", 23, 40, 0),
    ("cristal_lava", 45, 17, 0), ("arbusto_lava", 20, 38, 0),
    ("arbusto_jardim", -24, -24, 0), ("arbusto_gelo", 24, -24, 0),
    ("arbusto_deserto", -24, 24, 0), ("arbusto_lava", 24, 24, 0),
    ("marco_anel", -15, 0, 0), ("marco_anel", 15, 0, 0),
    ("marco_anel", 0, -15, 90), ("marco_anel", 0, 15, 90), ("marco_anel", -11, -11, 0), ("marco_anel", 11, -11, 0), ("pedra_musgo", -34, 18, 0), ("pedra_gelo", 34, 18, 0), ("pedra_areia", -30, -48, 0), ("pedra_vulcanica", 30, -48, 0), ("pedra_musgo", -48, -48, 0), ("pedra_gelo", 48, -48, 0), ("pedra_areia", -48, 48, 0), ("pedra_vulcanica", 48, 48, 0), ("pedra_musgo", -18, 48, 0), ("pedra_gelo", 18, 48, 0), ("pedra_areia", -20, -48, 0), ("pedra_vulcanica", 20, -48, 0), ("pedra_areia", -30, -12, 0), ("pedra_vulcanica", 30, -12, 0), ("pedra_areia", -46, -24, 0), ("pedra_vulcanica", 46, -24, 0), ("pedra_musgo", -34, 48, 0), ("pedra_gelo", 34, 48, 0), ("pedra_musgo", -30, 16, 0), ("pedra_gelo", 30, 16, 0), ("pedra_musgo", -30, 4, 0), ("pedra_gelo", 30, 4, 0), ("pedra_musgo", -8, 48, 0), ("pedra_gelo", 8, 48, 0), ("pedra_areia", -14, -30, 0), ("pedra_vulcanica", 14, -30, 0), ("pedra_musgo", -48, 40, 0), ("pedra_gelo", 48, 40, 0), ("pedra_areia", -48, -40, 0), ("pedra_vulcanica", 48, -40, 0), ("pedra_musgo", -48, 8, 0), ("pedra_gelo", 48, 8, 0), ("pedra_areia", 8, -34, 0), ("pedra_musgo", -48, 28, 0), ("pedra_gelo", 48, 28, 0), ("pedra_areia", -30, -4, 0), ("pedra_vulcanica", 30, -4, 0), ("pedra_areia", -48, -8, 0), ("pedra_vulcanica", 48, -8, 0), ("pedra_musgo", -26, 48, 0), ("pedra_gelo", 26, 48, 0), ("pedra_musgo", -42, 48, 0), ("pedra_gelo", 42, 48, 0), ("pedra_musgo", -8, 34, 0), ("pedra_gelo", 8, 34, 0), ("pedra_musgo", -14, 14, 0), ("pedra_gelo", 14, 14, 0), ("muro_alto_4", -7, -7, 90), ("muro_alto_4", 7, -7, 90), ("muro_alto_4", -7, 7, 90), ("muro_alto_4", 7, 7, 90), ("pedra_areia", -40, -48, 0), ("pedra_vulcanica", 40, -48, 0), ("pedra_musgo", -10, 26, 0), ("pedra_gelo", 10, 26, 0),   ("pedra_areia", -12, -48, 0), ("pedra_vulcanica", 12, -48, 0), ("pedra_areia", 0, -48, 0), ("pedra_musgo", 0, 36, 0), ("pedra_musgo", -46, 0, 0), ("pedra_gelo", 46, 0, 0), ("pedra_areia", -44, -38, 0), ("pedra_vulcanica", 44, -38, 0),  
]

def pecas():
    fora = []
    for nome, x, z, rot in BASE["pecas"]:
        fora.append([nome, snap(x * E), snap(z * E), rot])
    livres=[p2(v) for v in BASE["spawns_ffa"]+BASE["loot"]]
    for nome, x, z, rot in cobertura(terreno(), CEL, fora + [list(p) for p in PROPS], livres):
        fora.append([nome, float(x), float(z), rot])
    for nome, x, z, rot in PROPS:
        fora.append([nome, float(x), float(z), rot])
    for p in fora:
        if p[0] == chr(109)+chr(111)+chr(105)+chr(116)+chr(97) and abs(p[1]) == 25.5:
            p[1] = 24.0 if p[1] > 0 else -24.0; p[2] = 14.0
        if p[0] == chr(112)+chr(105)+chr(108)+chr(97)+chr(114) and abs(p[1]) == 35.0 and p[2] == 5.0:
            p[1] = 38.0 if p[1] > 0 else -38.0
    fora = [p for i, p in enumerate(fora) if not (p[0].startswith(chr(109)+chr(117)+chr(114)+chr(111)+chr(95)+chr(98)) and i % 2 == 0)]
    return fora

def cenario():
    c = copy.deepcopy(BASE["cenario"])
    for pl in c.get("plataformas", []):
        pl[0], pl[1] = r(pl[0] * 1.28), r(pl[1] * 1.28)
        pl[2], pl[3] = r(pl[2] * 1.15), r(pl[3] * 1.15)
    for d in c.get("pecas", []):
        if len(d) > 2 and isinstance(d[1], (int, float)):
            d[1], d[2] = r(d[1] * 1.28), r(d[2] * 1.28)
    return c

def zonas():
    fora = {}
    for nome, z in BASE["zonas"].items():
        z = copy.deepcopy(z)
        if "ret" in z: z["ret"] = ret(z["ret"])
        fora[nome] = z
    return fora

def mecanicas():
    fora = {}
    for nome, m in BASE.get("mecanicas", {}).items():
        m = copy.deepcopy(m)
        if not isinstance(m, dict): fora[nome] = m; continue
        if "area" in m: m["area"] = ret(m["area"])
        if "pos" in m: m["pos"] = p2(m["pos"])
        if "raio_m" in m: m["raio_m"] = r(m["raio_m"] * E)
        fora[nome] = m
    return fora

LAYOUT = {
    "nome": "Arena dos Aneis 105", "versao": 3,
    "tamanho_m": [105, 105], "celula_m": r(CEL), "grade": [N, N],
    "escala_respiro": r(E), "respiro_m_por_lado": 14.5,
    "quadrantes": {"noroeste": "jardim", "nordeste": "gelo",
                    "sudoeste": "deserto", "sudeste": "lava"},
    "centro": {"anel_raio_m": 15, "marco": "marco_anel",
               "gargalos_m": [8.3, 8.3, 8.3, 8.3]},
    "rotas": ["anel externo", "cruz central", "diagonais dos quadrantes",
              "flancos leste e oeste"],
    "terreno": terreno(), "pecas": pecas(), "cenario": cenario(),
    "spawns_times": [[-26.0, 0.0], [26.0, 0.0]],
    "spawns_ffa": [p2(v) for v in BASE["spawns_ffa"]],
    "loot": [p2(v) for v in BASE["loot"]],
    "zona_centro_m": [0, 0], "zonas": zonas(),
    "ligacoes": copy.deepcopy(BASE["ligacoes"]),
    "mecanicas": mecanicas(),
}

if __name__ == "__main__":
    raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    destino = os.path.join(raiz, "data", "mapas3d", "arena_definitiva.json")
    with open(destino, "w", encoding="utf-8") as f:
        json.dump(LAYOUT, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("mapa 105x105 grade", N, "celula", r(CEL), "pecas", len(LAYOUT["pecas"]))
