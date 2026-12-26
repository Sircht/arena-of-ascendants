# Gera a arena de 105 m: completa as coberturas, sorteia os 60 nascimentos, confere as regras e grava
# data/mapas3d/arena_definitiva.json. Também acrescenta as peças novas em data/mapas3d/kit_modular.json
# (sem tocar nas outras) e, com --planta arquivo.png, desenha a planta com rotas, gargalos e nascimentos.
# Uso: python3 ferramentas/mapa/gerar_arena.py [--planta saida.png]
import json, math, os, sys
from collections import deque
import numpy as np
from scipy.sparse.csgraph import dijkstra
from scipy.sparse import coo_matrix
import layout as L
from pecas_bioma import PECAS

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
PASSO, RAIO = 0.5, 0.6
T, REL = L.terreno(), L.relevo()
ARQ_KIT = R + "/data/mapas3d/kit_modular.json"
kit = json.load(open(ARQ_KIT))
kit["pecas"].update(PECAS)
ANDA = {c for c, d in kit["terreno"].items() if d["anda"]}
G = int(2 * L.H / PASSO)
eixo = -L.H + (np.arange(G) + 0.5) * PASSO
X, Z = np.meshgrid(eixo, eixo)


def cel(m, x, z):
    i, j = int((x + L.H) // L.C), int((z + L.H) // L.C)
    return m[j][i] if 0 <= i < L.N and 0 <= j < L.N else " "


def girar(r, rot):
    x, z, l, p = r
    return {0: (x, z, l, p), 90: (-z, x, p, l), 180: (-x, -z, l, p), 270: (z, -x, p, l)}[rot]


def rects(pid, x, z, rot):
    for r in kit["pecas"][pid]["colisao"]:
        a, b, l, p = girar(r, rot)
        yield (x + a - l / 2, z + b - p / 2, x + a + l / 2, z + b + p / 2)


def altura_celula(i, j, x, z):
    """Altura do chão no ponto (x, z) que cai na célula (i, j). Igual a mapa_modular.gd altura()."""
    ch = REL[j][i]
    if ch == "1":
        return L.ALTURA_PLATO
    if ch not in "^v<>":
        return 0.0
    dx, dz = {"^": (0, -1), "v": (0, 1), "<": (-1, 0), ">": (1, 0)}[ch]
    atras, frente = 0, 0
    while REL[j - dz * (atras + 1)][i - dx * (atras + 1)] == ch:
        atras += 1
    while REL[j + dz * (frente + 1)][i + dx * (frente + 1)] == ch:
        frente += 1
    f = ((x - L.centro(i)) * dx + (z - L.centro(j)) * dz) / L.C + 0.5
    return L.ALTURA_PLATO * (atras + f) / (atras + frente + 1)


def beiradas():
    """Linhas entre células com degrau: [x0, z0, x1, z1] de 0,5 m de largura, já juntadas."""
    v, h = {}, {}
    e = 0.01
    for j in range(L.N):
        for i in range(L.N):
            x, z = L.centro(i), L.centro(j)
            if i + 1 < L.N and max(abs(altura_celula(i, j, x + .75 - e, z + d) - altura_celula(i + 1, j, x + .75 + e, z + d)) for d in (-.7, .7)) > 0.25:
                v.setdefault(i, []).append(j)
            if j + 1 < L.N and max(abs(altura_celula(i, j, x + d, z + .75 - e) - altura_celula(i, j + 1, x + d, z + .75 + e)) for d in (-.7, .7)) > 0.25:
                h.setdefault(j, []).append(i)
    out = []
    for tab, vert in ((v, True), (h, False)):
        for k, lista in tab.items():
            ini = ant = lista[0]
            for q in lista[1:] + [None]:
                if q is not None and q == ant + 1:
                    ant = q
                    continue
                a, b, m = -L.H + ini * L.C, -L.H + (ant + 1) * L.C, -L.H + (k + 1) * L.C
                out.append((m - .25, a, m + .25, b) if vert else (a, m - .25, b, m + .25))
                ini = ant = q
    return out


BEIRA = beiradas()
chao = np.array([[cel(T, x, z) in ANDA for x in eixo] for z in eixo])


def dist_rects(rs):
    d = np.full(X.shape, 99.0)
    for a, b, c, e in rs:
        d = np.minimum(d, np.hypot(np.maximum(np.maximum(a - X, X - c), 0), np.maximum(np.maximum(b - Z, Z - e), 0)))
    return d


def livre_de(rs):
    ok = chao.copy()
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ok &= np.roll(chao, (dz, dx), (0, 1)) & np.roll(chao, (2 * dz, 2 * dx), (0, 1)) if False else np.roll(chao, (dz, dx), (0, 1))
    for a, b, c, e in list(rs) + BEIRA:
        ok &= ~((X > a - RAIO) & (X < c + RAIO) & (Z > b - RAIO) & (Z < e + RAIO))
    return ok


def todos(P):
    return [r for p in P for r in rects(*p)]


# 1) coberturas automáticas onde o vazio passou do limite
class Faltando:
    def mais_longe(self, P):
        rs = todos(P)
        d = np.where(livre_de(rs) & (X <= 0.3), dist_rects(rs), 0)
        # fora de ponte e longe da linha dos nascimentos
        j, i = np.unravel_index(np.argmax(d), d.shape)
        x, z = round(float(X[j, i]) * 2) / 2, round(float(Z[j, i]) * 2) / 2
        return x, z, float(d[j, i])


extra = L.preencher(kit, Faltando())
P = L.P
RS = todos(P)
livre = livre_de(RS)
prob = []

# 2) conferências
for pid, x, z, rot in P:
    t = kit["pecas"][pid]["tam"]
    _, _, l, p = girar((0, 0, t[0], t[2]), rot)
    cs = {(cel(T, x + sx * (l / 2 - .01), z + sz * (p / 2 - .01)), cel(REL, x + sx * (l / 2 - .01), z + sz * (p / 2 - .01))) for sx in (-1, 0, 1) for sz in (-1, 0, 1)}
    if any(c not in ANDA or c == "=" for c, _ in cs) or len({r for _, r in cs}) > 1 or any(r in "^v<>" for _, r in cs):
        prob.append(f"{pid} em ({x}, {z}) mal apoiada {cs}")
for a in range(len(RS)):
    for b in range(a + 1, len(RS)):
        A, B = RS[a], RS[b]
        if min(A[2], B[2]) - max(A[0], B[0]) > .01 and min(A[3], B[3]) - max(A[1], B[1]) > .01:
            prob.append(f"sobrepostas {A} {B}")


def grafo(ok):
    idx = -np.ones(ok.shape, int)
    idx[ok] = np.arange(ok.sum())
    li, co, pe = [], [], []
    for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = ok[:G - dj, max(0, -di):G - max(0, di)]
        ia = idx[:G - dj, max(0, -di):G - max(0, di)]
        ib = idx[dj:, max(0, di):G + min(0, di)]
        m = (ia >= 0) & (ib >= 0)
        if dj and di:
            m &= ok[dj:, max(0, -di):G - max(0, di)] & ok[:G - dj, max(0, di):G + min(0, di)]
        li += [ia[m]]; co += [ib[m]]; pe += [np.full(m.sum(), PASSO * math.hypot(dj, di))]
    n = ok.sum()
    M = coo_matrix((np.concatenate(pe), (np.concatenate(li), np.concatenate(co))), (n, n)).tocsr()
    return M, idx


M, idx = grafo(livre)
ij = lambda x, z: (int((z + L.H) / PASSO), int((x + L.H) / PASSO))
k0 = idx[ij(*L.LOOT[0])]
d0 = np.full(livre.shape, np.inf)
d0[livre] = dijkstra(M, directed=False, indices=k0)
if np.isinf(d0[livre]).any():
    q = np.argwhere(livre & np.isinf(d0))
    prob.append(f"{len(q)} pontos isolados perto de {eixo[q[0][1]]:.1f},{eixo[q[0][0]]:.1f} e {eixo[q[-1][1]]:.1f},{eixo[q[-1][0]]:.1f}")
for p in L.LOOT + L.SPAWNS_TIMES:
    if not livre[ij(*p)]:
        prob.append(f"loot/spawn {p} bloqueado")
cob = np.where(livre, dist_rects(RS), 0)


# becos (igual ao teste K): bolsão >= 20 m2 atrás de passagem <= 3 m
def becos():
    c1 = livre[::2, ::2] & livre[1::2, ::2] & livre[::2, 1::2] & livre[1::2, 1::2]
    n = c1.shape[0]
    from scipy.ndimage import label
    out = []
    base = label(c1)[1]
    for j in range(n):
        for i in range(n):
            if not c1[j, i]:
                continue
            def comp(v, k):
                a = k
                while a >= 0 and v[a] and k - a < 5: a -= 1
                b = k
                while b < n and v[b] and b - k < 5: b += 1
                return b - a - 1
            if comp(c1[j], i) > 3 and comp(c1[:, i], j) > 3:
                continue
            m = c1.copy()
            m[max(0, j - 1):j + 2, max(0, i - 1):i + 2] = False
            lb, q = label(m)
            t = sorted(np.bincount(lb.ravel())[1:], reverse=True)
            for s in t[1:]:
                if s >= 20:
                    out.append((int(s), round(-L.H + i + .5, 1), round(-L.H + j + .5, 1)))
    return out


bc = becos()
if bc:
    prob.append(f"becos: {bc[:12]}")

# fluxo: emboscada -> respiro -> saída justa (mesmas contas do teste_fluxo_mapa.gd)
ALTOS = [r for p in P for r in rects(*p) if kit["pecas"][p[0]]["altura"] >= 2.2]


def corta(a, b, r):
    """O segmento a-b atravessa o retângulo r?"""
    n = max(2, int(math.dist(a, b) / .2))
    return any(r[0] < a[0] + (b[0] - a[0]) * k / n < r[2] and r[1] < a[1] + (b[1] - a[1]) * k / n < r[3] for k in range(n + 1))


def caminho_com_bloqueio(de, bloq, raio, alvos):
    ok = livre & (np.hypot(X - bloq[0], Z - bloq[1]) > raio)
    if not ok[ij(*de)]:
        return None
    m, ix = grafo(ok)
    d = dijkstra(m, directed=False, indices=ix[ij(*de)], limit=60)
    return min(float(d[ix[ij(*a)]]) if ix[ij(*a)] >= 0 else math.inf for a in alvos)


for nome, f in L.FLUXO.items():
    for p in [f["pos"], f["emboscada"]] + f["respiros"]:
        if not livre[ij(*p)]:
            prob.append(f"fluxo {nome}: {p} bloqueado")
    pior = 0
    for de, dist_ini in ((f["pos"], 4.0), (f["emboscada"], 3.5)):
        for k in range(16):
            a = k * math.tau / 16
            b = (de[0] + dist_ini * math.cos(a), de[1] + dist_ini * math.sin(a))
            d = caminho_com_bloqueio(de, b, 2.0, f["respiros"])
            if d is not None:
                pior = max(pior, d)
                if d > 32:
                    prob.append(f"fluxo {nome}: inimigo em ({b[0]:.1f}, {b[1]:.1f}) fecha a saída de {de} ({d:.0f} m)")
    for q in f["respiros"]:
        alto = min(math.hypot(max(r[0] - q[0], q[0] - r[2], 0), max(r[1] - q[1], q[1] - r[3], 0)) for r in ALTOS)
        c = cob[ij(*q)]
        ve = not any(corta(f["pos"], q, r) for r in ALTOS)
        d = caminho_com_bloqueio(f["pos"], (99, 99), 1, [q])
        print(f"  fluxo {nome}: respiro {q} a {d:.0f} m, parede alta a {alto:.1f} m, cobertura a {c:.1f} m, {'À VISTA' if ve else 'fora da vista'}; pior fuga {pior:.0f} m")
        if ve or c > 6 or d > 24 or alto < 1.5:
            prob.append(f"fluxo {nome}: respiro {q} ruim")

# 3) nascimentos do todos contra todos: 60 pontos no anel de fora, em pares espelhados
moitas = [(x, z) for pid, x, z, _ in P if pid == "moita_alta"]
cand = []
for x in np.arange(-48.5, 0, 1.0):
    for z in np.arange(-48.5, 49, 1.0):
        if not livre[ij(x, z)] or cel(REL, x, z) != "." or cel(T, x, z) == "=" or (abs(x) < 2.6 and x != 0):
            continue
        d = d0[ij(x, z)]
        folga = min(math.hypot(x - a, z - b) for a, b in moitas)
        jj, ii = ij(x, z)
        quente = min(math.dist((x, z), f[k]) for f in L.FLUXO.values() for k in ("pos", "emboscada"))
        if 36 <= d <= 53 and folga > 4.0 and quente > 4.5 and livre[jj - 2:jj + 3, ii - 2:ii + 3].all():
            cand.append((float(x), float(z), float(d)))
esc = [(-43.5, -2.0)]
def par(p): return [p, (-p[0], p[1])]
def dmin(p, l): return min(math.hypot(p[0] - q[0], p[1] - q[1]) for q in l)
usados = par(esc[0])
while len(usados) < 60:
    # os 16 primeiros (os que as filas de 6 e 8 usam) têm folga menor: quase a mesma corrida até o centro
    bons = [c for c in cand if abs(c[2] - 44.5) <= (3.0 if len(usados) < 16 else 8.0)]
    m = max(bons, key=lambda c: min(dmin(c[:2], usados), 2 * abs(c[0])) - 0.15 * abs(c[2] - 44.5))
    usados += par(m[:2])
dist_sp = [float(d0[ij(*p)]) for p in usados]
sep = min(dmin(p, [q for q in usados if q != p]) for p in usados)
sep8 = min(dmin(p, [q for q in usados[:8] if q != p]) for p in usados[:8])

print(f"peças {len(P)} (automáticas {extra}), colisões de peça {len(RS)}, beiradas {len(BEIRA)}")
print(f"andável {livre.sum() * PASSO ** 2:.0f} m2, cobertura: mais longe {cob.max():.1f} m, média {cob[livre].mean():.1f} m")
print("spawn de time ao centro:", [round(float(d0[ij(*p)]), 1) for p in L.SPAWNS_TIMES])
print(f"nascimentos: {len(usados)}, caminho ao centro {min(dist_sp):.1f} a {max(dist_sp):.1f} m, (16 primeiros {min(dist_sp[:16]):.1f} a {max(dist_sp[:16]):.1f}), separação {sep:.1f} m, 8 primeiros {sep8:.1f} m")
print("PROBLEMAS:" if prob else "sem problemas")
for p in prob:
    print(" -", p)

if "--planta" in sys.argv:
    from PIL import Image, ImageDraw
    E = 14
    im = Image.new("RGB", (int(105 * E), int(105 * E)), (30, 32, 60))
    dr = ImageDraw.Draw(im)
    pt = lambda x, z: ((x + L.H) * E, (z + L.H) * E)
    cor = {".": (150, 145, 130), ":": (190, 175, 140), "o": (215, 200, 160), "~": (60, 120, 170), "=": (150, 110, 70)}
    for j in range(L.N):
        for i in range(L.N):
            c = T[j][i]
            if c == " ":
                continue
            x, z = L.centro(i), L.centro(j)
            q = cor.get(c) or (((120, 160, 80) if x < 0 else (170, 205, 225)) if z < 0 else ((215, 180, 120) if x < 0 else (95, 80, 85)))
            h = altura_celula(i, j, x, z)
            q = tuple(int(min(255, v * (1 + 0.28 * h))) for v in q)
            dr.rectangle([*pt(x - .75, z - .75), *pt(x + .75, z + .75)], fill=q)
    for r in BEIRA:
        dr.rectangle([*pt(r[0], r[1]), *pt(r[2], r[3])], fill=(60, 40, 30))
    for p in P:
        alt = kit["pecas"][p[0]]["altura"]
        for r in rects(*p):
            dr.rectangle([*pt(r[0], r[1]), *pt(r[2], r[3])], fill=(40, 40, 45) if alt >= 2.2 else (95, 90, 85) if alt >= 1.3 else (140, 130, 120))
        if p[0] == "moita_alta":
            dr.ellipse([*pt(p[1] - 1.5, p[2] - 1.2), *pt(p[1] + 1.5, p[2] + 1.2)], fill=(30, 90, 40))
    for n, p in enumerate(usados):
        a = pt(*p); dr.ellipse([a[0] - 6, a[1] - 6, a[0] + 6, a[1] + 6], fill=(255, 60, 60) if n < 8 else (255, 170, 60))
    for p in L.LOOT:
        a = pt(*p); dr.rectangle([a[0] - 6, a[1] - 6, a[0] + 6, a[1] + 6], fill=(255, 230, 60))
    im.save(sys.argv[sys.argv.index("--planta") + 1])
if prob and "--forcar" not in sys.argv:
    sys.exit(1)

# 4) gravação
c = lambda o: json.dumps(o, ensure_ascii=False, separators=(", ", ": "))
lay = {
    "_LEIA": "Layout da Arena (105 x 105 m), gerado por ferramentas/mapa/gerar_arena.py a partir de layout.py. terreno e relevo: 70 x 70 "
             "células de 1,5 m, linha 0 = norte (z = -52,5), coluna 0 = oeste (x = -52,5); legenda do terreno no kit, a do relevo em relevo_cfg. "
             "pecas: [id, x, z, rotação] em metros (x = leste, z = sul, câmera ao sul). cenario: só desenho, fora da ilha.",
    "nome": "Arena dos Anéis (105 m)", "tamanho_m": [105, 105], "simetria": "espelho_x",
    "terreno": T, "relevo": REL, "relevo_cfg": L.RELEVO_CFG, "pecas": P, "cenario": L.cenario(), "cristais_borda": [],
    "spawns_times": L.SPAWNS_TIMES, "spawns_ffa": [list(p) for p in usados], "loot": L.LOOT, "zona_centro_m": [0, 0],
    "zona_finais": L.ZONA_FINAIS,
    "fluxo": L.FLUXO, "zonas": L.ZONAS, "ligacoes": L.LIGACOES, "mecanicas": L.MECANICAS}
s = ["{"]
for n, (k, v) in enumerate(lay.items()):
    fim = "," if n < len(lay) - 1 else ""
    if k in ("terreno", "relevo", "pecas", "ligacoes"):
        s.append(f' "{k}": [\n' + ",\n".join("  " + c(q) for q in v) + "\n ]" + fim)
    elif k in ("zonas", "mecanicas", "fluxo"):
        s.append(f' "{k}": {{\n' + ",\n".join(f'  "{a}": {c(b)}' for a, b in v.items()) + "\n }" + fim)
    else:
        s.append(f' "{k}": {c(v)}{fim}')
open(R + "/data/mapas3d/arena_definitiva.json", "w").write("\n".join(s) + "\n}\n")
# kit: troca só a célula e o trecho das peças novas (entre as marcas), sem reescrever o resto
txt = open(ARQ_KIT).read().replace('"celula_terreno_m": 2.0', '"celula_terreno_m": %s' % L.C)
novas = ",\n".join(f'  "{k}": {c(v)}' for k, v in PECAS.items())
ini = txt.find('  "rocha_p": {')
if ini >= 0:
    fim = txt.index("\n", txt.index('  "%s": {' % [k for k in PECAS if '  "%s": {' % k in txt][-1]))
    txt = txt[:ini] + novas + txt[fim:]
else:
    a = txt.index('\n "automaticas"')
    fecha = txt.rindex("}", 0, txt.rindex("}", 0, a))   # fecha a última peça
    txt = txt[:fecha + 1] + ",\n" + novas + txt[fecha + 1:]
json.loads(txt)
open(ARQ_KIT, "w").write(txt)
print("gravado")
