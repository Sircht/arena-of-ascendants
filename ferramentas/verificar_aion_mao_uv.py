#!/usr/bin/env python3
# Trava do Aion mao corrigida e UV nomeado: anatomia das maos, sinal de
# fechamento dos dedos, clipes de pose e ilhas separadas por mao.
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from uv_aion import ILHAS

GLB = sys.argv[1] if len(sys.argv) > 1 else "assets/aion/3d/aion.glb"
d = open(GLB, "rb").read()
ln = struct.unpack("<I", d[12:16])[0]
j = json.loads(d[20:20 + ln])
off = 20 + ln
bln = struct.unpack("<I", d[off:off + 4])[0]
buf = d[off + 8:off + 8 + bln]
nomes = {n.get("name"): i for i, n in enumerate(j["nodes"])}
problemas = []

def acc(i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    comp = {5126: "f", 5123: "H", 5121: "B", 5125: "I"}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    vals = struct.unpack("<%d%s" % (a["count"] * n, comp),
                         buf[ini:ini + a["count"] * n * struct.calcsize(comp)])
    return [vals[k:k + n] for k in range(0, len(vals), n)]

# posicoes de ligacao: polegar e indicador em cima, minimo embaixo
pai = {}
for i, n in enumerate(j["nodes"]):
    for c in n.get("children", []):
        pai[c] = i

def _mat(t, q):
    x, y, z, w = q
    return [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w), t[0]],
            [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w), t[1]],
            [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y), t[2]],
            [0, 0, 0, 1]]

def _mul(a, b):
    return [[sum(a[i][k] * b[k][m] for k in range(4)) for m in range(4)]
            for i in range(4)]

def mundo(i):
    n = j["nodes"][i]
    local = _mat(n.get("translation", [0, 0, 0]),
                 n.get("rotation", [0, 0, 0, 1]))
    m = _mul(mundo_mat(pai[i]), local) if i in pai else local
    return [m[0][3], m[1][3], m[2][3]]

def mundo_mat(i):
    n = j["nodes"][i]
    local = _mat(n.get("translation", [0, 0, 0]),
                 n.get("rotation", [0, 0, 0, 1]))
    return _mul(mundo_mat(pai[i]), local) if i in pai else local

def q_relativo(alvo, q_final):
    qb = j["nodes"][nomes[alvo]].get("rotation", [0, 0, 0, 1])
    x, y, z, w = qb
    inv = [-x, -y, -z, w]
    ax, ay, az, aw = inv
    bx, by, bz, bw = q_final
    return [aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx,
            aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz]

for lado in ("L", "R"):
    y_polegar = mundo(nomes[f"polegar_1.{lado}"])[1]
    y_indicador = mundo(nomes[f"dedo_indicador_1.{lado}"])[1]
    y_minimo = mundo(nomes[f"dedo_minimo_1.{lado}"])[1]
    if not (y_polegar > y_indicador > y_minimo):
        problemas.append(f"mao {lado} espelhada: polegar {y_polegar:.3f} "
                         f"indicador {y_indicador:.3f} minimo {y_minimo:.3f}")

anims = {a["name"]: a for a in j.get("animations", [])}
for nome in ("mao_tecelao", "mao_ponteiro", "mao_tecelao_basico", "mao_tecelao_q",
             "mao_tecelao_e", "mao_tecelao_dash", "mao_tecelao_ult",
             "mao_ponteiro_basico", "mao_ponteiro_q", "mao_ponteiro_e",
             "mao_ponteiro_dash", "mao_ponteiro_ult"):
    if nome not in anims:
        problemas.append(f"clipe de mao ausente: {nome}")
        continue
    for ch in anims[nome]["channels"]:
        alvo = j["nodes"][ch["target"]["node"]].get("name", "")
        if alvo.startswith("dedo_") and ch["target"]["path"] == "rotation":
            q = q_relativo(alvo, acc(anims[nome]["samplers"][ch["sampler"]]["output"])[-1])
            if alvo.endswith(".R") and q[1] <= 0:
                problemas.append(f"{nome} {alvo} fecha para as costas")
            if alvo.endswith(".L") and q[1] >= 0:
                problemas.append(f"{nome} {alvo} fecha para as costas")
        if alvo == "punho.L" and ch["target"]["path"] == "rotation":
            q = q_relativo(alvo, acc(anims[nome]["samplers"][ch["sampler"]]["output"])[-1])
            if abs(q[0]) > 0.5:
                problemas.append(f"{nome} punho.L com giro de costas")

ilhas = {i[0] for i in ILHAS}
for nome in ("rosto", "cabelo", "mecha", "barba", "casaco_frente", "capa_costas",
             "tunica", "mao_l", "mao_r", "espada"):
    if nome not in ilhas:
        problemas.append(f"ilha UV ausente: {nome}")

if problemas:
    print("PROBLEMAS AION MAO UV:")
    for p in sorted(set(problemas)):
        print("-", p)
    raise SystemExit(1)
print("AION MAO UV OK: polegar e indicador em cima nas duas maos, dedos "
      "fechando para a palma, 12 clipes de mao, ilhas mao_l e mao_r separadas")
