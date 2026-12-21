# Validador rápido em Python (espelho do teste Godot) + prévia top-down
import json, math, sys, heapq
from PIL import Image, ImageDraw

d = sys.argv[1]
kit = json.load(open(d + "/kit_modular.json"))
lay = json.load(open(d + "/arena_definitiva.json"))
T = lay["terreno"]; N = len(T)
CEL = float(lay.get("celula_m", 2.0)); H = N * CEL / 2  # meia largura em metros

def rot_rect(cx, cz, l, p, rot):
    if rot in (90, 270):
        cx, cz, l, p = (-cz if rot == 90 else cz), (cx if rot == 90 else -cx), p, l
    elif rot == 180:
        cx, cz = -cx, -cz
    return cx, cz, l, p

rects = []   # (x0,z0,x1,z1,alt,id)
for pid, x, z, rot in lay["pecas"]:
    pc = kit["pecas"][pid]
    for c in pc["colisao"]:
        cx, cz, l, p = rot_rect(c[0], c[1], c[2], c[3], rot)
        rects.append((x + cx - l/2, z + cz - p/2, x + cx + l/2, z + cz + p/2, pc["altura"], pid))

def cel(x, z):
    i = int(math.floor((x + H) / CEL)); j = int(math.floor((z + H) / CEL))
    if 0 <= i < N and 0 <= j < N: return T[j][i]
    return " "

prob = []
# peças sobre chão andável (todos os cantos da pegada)
for pid, x, z, rot in lay["pecas"]:
    pc = kit["pecas"][pid]
    l, a, p = pc["tam"]
    _, _, l, p = rot_rect(0, 0, l, p, rot)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q = cel(x + sx*(l/2-0.01), z + sz*(p/2-0.01))
            if not kit["terreno"][q]["anda"] or q == "=":
                prob.append(f"peça {pid} em ({x},{z}) com canto fora do chão ('{q}')")
# sobreposição de colisões
for a in range(len(rects)):
    for b in range(a+1, len(rects)):
        A, B = rects[a], rects[b]
        if A[0] < B[2]-1e-3 and B[0] < A[2]-1e-3 and A[1] < B[3]-1e-3 and B[1] < A[3]-1e-3:
            prob.append(f"colisão sobreposta {A[5]} x {B[5]} em ({A[0]},{A[1]})")

# grade de navegação 0,5 m, raio do herói 0,58 m
S = 0.5; G = int((2*H)/S)
RAD = 0.6
def livre_pt(x, z):
    if not kit["terreno"][cel(x, z)]["anda"]: return False
    for r in rects:
        if r[0]-RAD < x < r[2]+RAD and r[1]-RAD < z < r[3]+RAD: return False
    # corpo encosta no vazio/água: amostra 4 pontos
    for dx, dz in ((RAD,0),(-RAD,0),(0,RAD),(0,-RAD)):
        if not kit["terreno"][cel(x+dx, z+dz)]["anda"]: return False
    return True
free = [[livre_pt(-H + (i+0.5)*S, -H + (j+0.5)*S) for i in range(G)] for j in range(G)]
def idx(x, z): return int((x+H)/S), int((z+H)/S)

def dijkstra(src):
    dist = {src: 0.0}; h = [(0.0, src)]
    while h:
        dd, (i, j) = heapq.heappop(h)
        if dd > dist[(i, j)]: continue
        for di, dj in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            a, b = i+di, j+dj
            if 0 <= a < G and 0 <= b < G and free[b][a]:
                if di and dj and not (free[j][a] and free[b][i]): continue
                nd = dd + S*(1.4142 if di and dj else 1)
                if nd < dist.get((a, b), 1e9):
                    dist[(a, b)] = nd; heapq.heappush(h, (nd, (a, b)))
    return dist

c0 = idx(0, 3.0)
if not free[c0[1]][c0[0]]: prob.append("loot do centro bloqueado")
D = dijkstra(c0)
nfree = sum(sum(r) for r in free)
print("células livres", nfree, "alcançadas do centro", len(D))
if len(D) != nfree:
    # quais pedaços ficaram isolados
    iso = [(i, j) for j in range(G) for i in range(G) if free[j][i] and (i, j) not in D]
    prob.append(f"{len(iso)} células livres inalcançáveis, ex.: {[(-H+(i+.5)*S, -H+(j+.5)*S) for i,j in iso[:5]]}")
V = 5.0  # m/s referência
def tempo(p):
    k = idx(*p)
    if not free[k[1]][k[0]]: return None
    return D.get(k)
for nome, pts in (("time", lay["spawns_times"]), ("ffa", lay["spawns_ffa"]), ("loot", lay["loot"])):
    for p in pts:
        t = tempo(p)
        if t is None: prob.append(f"{nome} {p} bloqueado")
        else: print(f"  {nome} {p}: caminho até o selo {t:.1f} m = {t/V:.1f} s (reto {math.hypot(*p):.1f} m)")
# cobertura a <= 5 m
lonj = 0
for j in range(G):
    for i in range(G):
        if not free[j][i]: continue
        x, z = -H+(i+.5)*S, -H+(j+.5)*S
        best = min(math.hypot(max(r[0]-x, 0, x-r[2]), max(r[1]-z, 0, z-r[3])) for r in rects)
        lonj = max(lonj, best)
        if best > 5.0:
            pass
print("maior distância até cobertura:", round(lonj, 2))
cobfalha = []
for j in range(0, G, 2):
    for i in range(0, G, 2):
        if not free[j][i]: continue
        x, z = -H+(i+.5)*S, -H+(j+.5)*S
        best = min(math.hypot(max(r[0]-x, 0, x-r[2]), max(r[1]-z, 0, z-r[3])) for r in rects)
        if best > 5.0: cobfalha.append((x, z, round(best,1)))
if cobfalha: prob.append(f"{len(cobfalha)} pontos a mais de 5 m de cobertura, ex. {cobfalha[:6]}")
# simetria espelho x
EQ={"cristal_lava":"pedra","arvore_jardim":"marco","cristal_gelo":"marco","cacto_deserto":"marco","obelisco_lava":"marco","cogumelo_jardim":"alto","pinheiro_neve":"alto","costela_deserto":"pedra","pedra_vulcanica":"pedra","pedra_musgo":"pedra","pedra_gelo":"pedra","pedra_areia":"pedra","arbusto_jardim":"arbusto","arbusto_gelo":"arbusto","arbusto_deserto":"arbusto","arbusto_lava":"arbusto"}
def chave(p): return (EQ.get(p[0], p[0]), round(p[1], 2), round(p[2], 2))
S1 = sorted(chave(p) for p in lay["pecas"]); S2 = sorted(chave([p[0], -p[1], p[2]]) for p in lay["pecas"])
if S1 != S2: prob.append("peças sem simetria de espelho")
for r in T:
    if r != r[::-1]: prob.append("terreno sem simetria"); break

print("\nPROBLEMAS:" if prob else "\nSEM PROBLEMAS")
for p in prob: print(" -", p)

# prévia
K = 14
img = Image.new("RGB", (int(2*H*K), int(2*H*K)), (20, 20, 40))
dr = ImageDraw.Draw(img)
cores = {" ": (20,20,40), ".": (150,140,125), ":": (175,165,145), ",": (80,110,70), "o": (190,180,160), "~": (30,70,130), "=": (160,150,135), ";": (135,120,100)}
for j in range(N):
    for i in range(N):
        dr.rectangle([i*2*K, j*2*K, (i+1)*2*K-1, (j+1)*2*K-1], fill=cores[T[j][i]])
def P2(x, z): return ((x+H)*K, (z+H)*K)
for pid, x, z, rot in lay["pecas"]:
    pc = kit["pecas"][pid]
    if pid == "moita":
        l, p = pc["moita"][2], pc["moita"][3]
        _, _, l, p = rot_rect(0, 0, l, p, rot)
        dr.ellipse([P2(x-l/2, z-p/2), P2(x+l/2, z+p/2)], fill=(30,80,35))
for r in rects:
    col = (120,40,40) if r[4] >= 2.2 else (200,170,90)
    dr.rectangle([P2(r[0], r[1]), P2(r[2], r[3])], fill=col, outline=(0,0,0))
for p in lay["spawns_ffa"]:
    dr.ellipse([P2(p[0]-0.6, p[1]-0.6), P2(p[0]+0.6, p[1]+0.6)], fill=(255,255,255))
for k, p in enumerate(lay["spawns_times"]):
    dr.ellipse([P2(p[0]-1, p[1]-1), P2(p[0]+1, p[1]+1)], fill=[(int(2*H),140,255),(255,80,int(2*H))][k])
for p in lay["loot"]:
    dr.rectangle([P2(p[0]-0.5, p[1]-0.5), P2(p[0]+0.5, p[1]+0.5)], fill=(255,220,0))
img.save(sys.argv[2])

# --- linha reta mais longa livre (corpo): amostra direções a partir de pontos livres
def livre_seg(x, z):
    i, j = idx(x, z)
    return 0 <= i < G and 0 <= j < G and free[j][i]
best = (0, None)
pts = [(-H+(i+.5)*S, -H+(j+.5)*S) for j in range(0, G, 4) for i in range(0, G, 4) if free[j][i]]
for (x, z) in pts:
    for k in range(32):
        a = k * math.pi / 32
        dx, dz = math.cos(a), math.sin(a)
        # anda para os dois lados
        L = 0
        for sgn in (1, -1):
            t = 0
            while livre_seg(x + sgn*dx*(t+0.25), z + sgn*dz*(t+0.25)): t += 0.25
            L += t
        if L > best[0]: best = (L, (x, z, round(math.degrees(a))))
print("linha reta livre mais longa:", round(best[0], 1), "m", best[1])

# --- becos: estrangulamentos de até 2 m que isolam bolsões
FREE1 = {}
for j in range(0, G, 2):
    for i in range(0, G, 2):
        FREE1[(i//2, j//2)] = free[j][i] and free[j+1][i+1] and free[j][i+1] and free[j+1][i]
def comps(bloq):
    seen = set(); out = []
    for c, f in FREE1.items():
        if not f or c in bloq or c in seen: continue
        st = [c]; seen.add(c); comp = []
        while st:
            a = st.pop(); comp.append(a)
            for d in ((1,0),(-1,0),(0,1),(0,-1)):
                b = (a[0]+d[0], a[1]+d[1])
                if FREE1.get(b) and b not in bloq and b not in seen:
                    seen.add(b); st.append(b)
        out.append(comp)
    return out
becos = set()
for c, f in FREE1.items():
    if not f: continue
    bloq = {(c[0]+dx, c[1]+dy) for dx in (-1,0,1) for dy in (-1,0,1)}
    cs = sorted(comps(bloq), key=len, reverse=True)
    for comp in cs[1:]:
        if len(comp) >= 20:
            becos.add((tuple(sorted(comp))[0], len(comp)))
print("bolsões atrás de estrangulamento <= 3 m:", sorted(becos)[:20], len(becos))
# bbox dos bolsões, agrupados
grupos = {}
for c, f in FREE1.items():
    if not f: continue
    bloq = {(c[0]+dx, c[1]+dy) for dx in (-1,0,1) for dy in (-1,0,1)}
    cs = sorted(comps(bloq), key=len, reverse=True)
    for comp in cs[1:]:
        if len(comp) >= 20:
            xs=[a[0] for a in comp]; zs=[a[1] for a in comp]
            bb=(min(xs)-H+0.5, min(zs)-H+.5, max(xs)-H+.5, max(zs)-H+.5)
            k=(round(bb[0]/4),round(bb[1]/4))
            if k not in grupos or len(comp) < grupos[k][0]:
                grupos[k]=(len(comp), bb, (c[0]-H+.5, c[1]-H+.5))
for k,v in sorted(grupos.items()): print("  bolsão", v[0], "m² bbox", v[1], "corte em", v[2])
# linha livre que passa a <= 10 m do centro
best = (0, None)
for (x, z) in pts:
    for k in range(32):
        a = k * math.pi / 32
        dx, dz = math.cos(a), math.sin(a)
        ends=[]
        for sgn in (1, -1):
            t = 0
            while livre_seg(x + sgn*dx*(t+0.25), z + sgn*dz*(t+0.25)): t += 0.25
            ends.append((x+sgn*dx*t, z+sgn*dz*t))
        (ax,az),(bx,bz)=ends
        L=math.hypot(bx-ax,bz-az)
        # distância do centro ao segmento
        vx,vz=bx-ax,bz-az; tt=max(0,min(1,-(ax*vx+az*vz)/max(1e-9,vx*vx+vz*vz)))
        dc=math.hypot(ax+vx*tt, az+vz*tt)
        if dc<=10 and L>best[0]: best=(L,(round(ax,1),round(az,1),round(bx,1),round(bz,1)))
print("linha livre mais longa passando a <= 10 m do centro:", round(best[0],1), best[1])
