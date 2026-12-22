"""Prova de que asas e halo não atravessam o Valeron Alpha.
Põe o corpo nos quadros de cada clipe, as asas em toda abertura e todo recuo possíveis (não só o que cada
ação usa) e procura triângulo cruzado (BVH do Blender) e a menor folga, contra corpo, capa e espada.
As asas flutuam atrás dos ombros: não há encaixe e nenhum contato é perdoado.
Uso: python ferramentas/valeron/medir_alpha.py [todos] [clipe...]     (sem "todos" mede um quadro a cada três)
     python ferramentas/valeron/medir_alpha.py <pasta da prova_valeron_partida.gd gravada com "poses">
Precisa de: numpy, scipy, pillow e bpy. Leitura de GLB e pose das asas: ferramentas/atlas/medir_pecas.py."""
import json
import os
import sys
from multiprocessing import Pool
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "../atlas"))
import medir_pecas as M
RAIZ = M.RAIZ
P3D = os.path.join(RAIZ, "assets/war/3d/")
CFG = json.load(open(os.path.join(RAIZ, "data/pecas_valeron.json"), encoding="utf-8"))
M.CFG = CFG
JOGO = json.load(open(os.path.join(RAIZ, "data/herois_3d.json"), encoding="utf-8"))["war"]
ESTADO = {c: "golpe:" + g for g, d in JOGO["golpes"].items() for c in [d["clipe"]]} | {c: e for e, c in JOGO["clipes"].items()}
corpo, asas, halo = M.Glb(P3D + "valeron_alpha.glb"), M.Glb(P3D + "asas_valeron_alpha.glb"), M.Glb(P3D + "halo_valeron_alpha.glb")
arma = np.concatenate([np.full(len(corpo.ac(m["primitives"][0]["attributes"]["POSITION"])), m["name"] == "Valeron_Espada") for m in corpo.j["meshes"]])
T_ESPADA, T_CORPO = corpo.T[arma[corpo.T[:, 0]]], corpo.T[~arma[corpo.T[:, 0]]]
SOLTA, AMOSTRA = asas.T, np.unique(asas.T)[::5]
LADO = np.array([[1 if d.endswith("dir") else -1, 1, 1] for d in asas.dono])


def quadros(nome):
    a = next(x for x in corpo.j["animations"] if x["name"] == nome)
    C = {(c["target"]["node"], c["target"]["path"]): corpo.ac(a["samplers"][c["sampler"]]["output"]) for c in a["channels"]}
    t = corpo.ac(a["samplers"][0]["input"])[:, 0]
    fixo = {i: (corpo.no[i].get("translation", [0, 0, 0]), [0, 0, 0, 1]) for i in corpo.junta}
    vale = lambda i, c, f: C[(i, c)][f] if (i, c) in C else fixo[i][c == "rotation"]
    return t, lambda f: {n: M.mat(vale(i, "translation", f), vale(i, "rotation", f)) for i, n in zip(corpo.junta, corpo.nomes)}


def no_tronco(G):
    inv = np.linalg.inv(G["chest"])
    return corpo.pele(G) @ inv[:3, :3].T + inv[:3, 3], inv @ G["head"]


def lugar_halo(C):
    h = CFG["halo"]
    return C[:3, :3], (C @ np.array([0, h["acima_m"], h["frente_m"], 1]))[:3]


def solta(V, k):
    """Leva a asa para trás, como _quanto_afasta em arena3d/pecas_atlas.gd."""
    return V + LADO * np.array(CFG["asas"]["afasta_m"]) * k


def medir(par):
    nome, passo, grade = par
    ts, Q = quadros(nome)
    c, est = CFG["asas"], ESTADO.get(nome, "idle")
    vel = JOGO["golpes"].get(est[6:], {}).get("velocidade", 1.0)
    usa = (c["abertura"].get(est, .35), c["recuo"].get(est, .2))
    poses = {k: asas.pele(M.pose_asas(asas, *k)) for k in ([(a, r) for a in (0, .5, 1) for r in (0, 1)] if grade else []) + [usa]}
    H = np.concatenate([halo.V @ M.giro(1, v)[:3, :3].T + (0, s * CFG["halo"]["flutua_m"], 0) for v in (0, 22.5) for s in (0, 1)])
    TH = np.concatenate([halo.T + i * len(halo.V) for i in range(4)])
    cruz, folga, fh = {}, (9, ""), (9, "")
    fs = range(0, len(ts), passo)
    for f in fs:
        if nome == "die" and ts[f] > c["some_na_morte_s"]:
            break
        X, C = no_tronco(M.cadeia(corpo, Q(f)))
        b, be = M.arvore(X, T_CORPO), M.arvore(X, T_ESPADA)
        R, p = lugar_halo(C)
        VH = H @ R.T + p
        bh = M.arvore(VH, TH)
        fx = c["afasta_cabeca"]
        x = np.clip((-C[2, 1] - fx[0]) / (fx[1] - fx[0]), 0, 1)
        cabeca, alvo = x * x * (3 - 2 * x), c["afasta"].get(est, 0)
        # vindo de parado (0) e vindo de uma ação com a asa solta (1); no jogo fica sempre entre os dois
        for q0 in (0, 1):
            k = max(cabeca, alvo + (q0 - alvo) * np.exp(-ts[f] / vel * c["afasta_hz"]))
            for ar, V0 in poses.items():
                V = solta(V0, k)
                bs, q = M.arvore(V, SOLTA), "usada" if ar == usa else "grade"
                for arvore, T in ((b, T_CORPO), (be, T_ESPADA)):
                    for i, j in bs.overlap(arvore):
                        cruz.setdefault((q, "asa", str(corpo.dono[T[j][0]])), set()).add((f, ar))
                if bs.overlap(bh):
                    cruz.setdefault((q, "asa", "halo"), set()).add((f, ar))
                if ar == usa:
                    for v in V[AMOSTRA]:
                        a = b.find_nearest(v, folga[0])
                        if a[0] is not None:
                            folga = (a[3], str(corpo.dono[T_CORPO[a[2]][0]]))
        for arvore, T in ((b, T_CORPO), (be, T_ESPADA)):
            for i, j in bh.overlap(arvore):
                cruz.setdefault(("usada", "halo", str(corpo.dono[T[j][0]])), set()).add((f, ""))
        for v in VH[::7]:
            a = b.find_nearest(v, fh[0])
            if a[0] is not None:
                fh = (a[3], str(corpo.dono[T_CORPO[a[2]][0]]))
    return nome, len(fs), usa, folga, fh, {k: (len(v), sorted(v)[len(v) // 2], round(float(ts[sorted(v)[0][0]]), 2), round(float(ts[sorted(v)[-1][0]]), 2)) for k, v in cruz.items()}


def gravado(pasta):
    """Confere as poses que apareceram na tela: mistura entre clipes, molas da capa e peso do corpo de verdade."""
    m4 = lambda l: np.array(l + [0, 0, 0, 1]).reshape(4, 4)
    res = {}
    for q in json.load(open(os.path.join(pasta, "poses.json"))):
        G = {n: m4(m) for n, m in q["corpo"].items()}
        X, _ = no_tronco({n: G[n.replace(".", "_")] if n not in G else G[n] for n in corpo.nomes})
        V, h = asas.pele({n: m4(m) for n, m in q["asas"].items()}), m4(q["halo"])
        VH = halo.V @ h[:3, :3].T + h[:3, 3]
        b, be, bs, bh = M.arvore(X, T_CORPO), M.arvore(X, T_ESPADA), M.arvore(V, SOLTA), M.arvore(VH, halo.T)
        r = res.setdefault(q["cena"], [0, 0, 0, {}])
        par = [str(corpo.dono[T_CORPO[j][0]]) for i, j in bs.overlap(b) + bh.overlap(b)]
        r[0] += 1
        r[1] += bool(par)
        r[2] += bool(bs.overlap(be) or bh.overlap(be))
        for p in set(par):
            r[3][p] = r[3].get(p, 0) + 1
    for c, r in res.items():
        print("%-10s %3d quadros | corpo e capa: %d com cruzamento %s | espada: %d" % (c, r[0], r[1], r[3] or "", r[2]))
    return sum(r[1] for r in res.values())


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and os.path.isdir(a[0]):
        sys.exit(1 if gravado(a[0]) else 0)
    nomes = [x for x in a if x not in ("todos", "usada")] or [x["name"] for x in corpo.j["animations"]]
    ruim = 0
    with Pool(4) as p:
        for nome, n, usa, folga, fh, cruz in p.imap(medir, [(x, 1 if "todos" in a else 3, "usada" not in a) for x in nomes]):
            print("%-11s %3d quadros, abertura/recuo da ação %s | folga da asa %.1f cm (%s) | do halo %.1f cm (%s)" % (nome, n, usa, folga[0] * 100, folga[1], fh[0] * 100, fh[1]))
            for k, v in sorted(cruz.items()):
                ruim += k[2] != "espada"
                print("      CRUZA [%s] %s x %s: %d poses, ex. %s, de %.2f a %.2f s" % (*k, *v))
    print("TUDO LIVRE no corpo e na capa" if not ruim else "%d pares cruzando corpo ou capa" % ruim)
    sys.exit(1 if ruim else 0)
