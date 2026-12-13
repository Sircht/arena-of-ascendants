#!/usr/bin/env python3
"""Gera os meshes de apoio do pacote de VFX das skills (glTF 2.0, .gltf + .bin).

Python puro (sem Blender). Rode da raiz do repositório:
    python3 ferramentas/vfx_skills/gerar_meshes.py

Convenção (igual ao Godot): Y para cima, frente = -Z, 1 unidade = 1 metro,
pivô na base / centro no chão. Saída em assets/vfx/skills/meshes/.
Para mudar tamanho/segmentos: edite as constantes de cada função abaixo.
"""
import json
import math
import os
import struct

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "vfx", "skills", "meshes")


class Malha:
    """Lista de vértices (posição, normal, uv) e triângulos."""

    def __init__(self):
        self.pos, self.nor, self.uv, self.tri = [], [], [], []

    def v(self, p, n, uv):
        self.pos.append(tuple(float(x) for x in p))
        self.nor.append(tuple(float(x) for x in n))
        self.uv.append((float(uv[0]), float(uv[1])))
        return len(self.pos) - 1

    def t(self, a, b, c, normal_esperada):
        """Triângulo com face da frente para normal_esperada (glTF: anti-horário = frente)."""
        pa, pb, pc = self.pos[a], self.pos[b], self.pos[c]
        u = [pb[i] - pa[i] for i in range(3)]
        w = [pc[i] - pa[i] for i in range(3)]
        cr = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
        if sum(cr[i] * normal_esperada[i] for i in range(3)) < 0:
            b, c = c, b
        self.tri.append((a, b, c))


def anel(r_ext=1.0, r_int=0.8, seg=64):
    """Anel plano no chão. UV radial: u = ângulo (0..1), v = raio (0 dentro, 1 fora)."""
    m = Malha()
    for i in range(seg + 1):  # +1: costura com u=1 duplicada
        a = math.tau * i / seg
        c, s = math.cos(a), -math.sin(a)  # ângulo cresce de +X para -Z (frente)
        m.v((c * r_int, 0, s * r_int), (0, 1, 0), (i / seg, 0.0))
        m.v((c * r_ext, 0, s * r_ext), (0, 1, 0), (i / seg, 1.0))
    for i in range(seg):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        m.t(a, b, d, (0, 1, 0))
        m.t(a, d, c, (0, 1, 0))
    return m


def quad_chao(lado=1.0):
    """Quad 1x1 m deitado no chão, normal +Y. v=0 no lado de trás (-Z): a textura fica 'em pé' para a câmera."""
    m = Malha()
    h = lado / 2
    a = m.v((-h, 0, -h), (0, 1, 0), (0, 0))
    b = m.v((h, 0, -h), (0, 1, 0), (1, 0))
    c = m.v((h, 0, h), (0, 1, 0), (1, 1))
    d = m.v((-h, 0, h), (0, 1, 0), (0, 1))
    m.t(a, b, c, (0, 1, 0))
    m.t(a, c, d, (0, 1, 0))
    return m


def cone_telegraph(raio=1.0, graus=90.0, seg=24, aneis=4):
    """Setor deitado que abre para -Z. UV radial: u = ângulo (0 esquerda .. 1 direita), v = raio (0 centro .. 1 borda)."""
    m = Malha()
    meio = math.radians(graus) / 2
    centro = m.v((0, 0, 0), (0, 1, 0), (0.5, 0.0))
    grade = []
    for k in range(1, aneis + 1):
        r = raio * k / aneis
        linha = []
        for i in range(seg + 1):
            a = -meio + 2 * meio * i / seg  # 0 = -Z; negativo = esquerda (-X)
            linha.append(m.v((math.sin(a) * r, 0, -math.cos(a) * r), (0, 1, 0), (i / seg, k / aneis)))
        grade.append(linha)
    for i in range(seg):
        m.t(centro, grade[0][i], grade[0][i + 1], (0, 1, 0))
    for k in range(aneis - 1):
        for i in range(seg):
            a, b = grade[k][i], grade[k][i + 1]
            c, d = grade[k + 1][i], grade[k + 1][i + 1]
            m.t(a, c, d, (0, 1, 0))
            m.t(a, d, b, (0, 1, 0))
    return m


def faixa(comp=1.0, larg=0.25, seg=8):
    """Ribbon deitado ao longo de -Z (z=0 até z=-1). u = comprimento (0 na base, 1 na ponta), v = largura."""
    m = Malha()
    h = larg / 2
    for i in range(seg + 1):
        z = -comp * i / seg + 0.0  # +0.0 evita "-0.0" no glTF
        m.v((-h, 0, z), (0, 1, 0), (i / seg, 0.0))
        m.v((h, 0, z), (0, 1, 0), (i / seg, 1.0))
    for i in range(seg):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        m.t(a, b, d, (0, 1, 0))
        m.t(a, d, c, (0, 1, 0))
    return m


def estilhaco(altura=0.3, raio=0.07, lados=5):
    """Lasca de cristal low-poly (bipirâmide torta), facetada (normais por face). Base no chão (y=0)."""
    m = Malha()
    y_meio = altura * 0.32
    base = (0.0, 0.0, 0.0)
    topo = (0.025, altura, -0.015)  # ponta levemente torta: parece quebrada, não perfeita
    meio = []
    for i in range(lados):
        a = math.tau * i / lados + 0.3
        rr = raio * (1.0 if i % 2 == 0 else 0.78)
        meio.append((math.cos(a) * rr, y_meio + (0.012 if i % 2 else 0.0), math.sin(a) * rr))

    def face(p0, p1, p2, centro_ref):
        u = [p1[i] - p0[i] for i in range(3)]
        w = [p2[i] - p0[i] for i in range(3)]
        n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
        cf = [(p0[i] + p1[i] + p2[i]) / 3 - centro_ref[i] for i in range(3)]
        if sum(n[i] * cf[i] for i in range(3)) < 0:
            n = [-x for x in n]
        l = math.sqrt(sum(x * x for x in n)) or 1.0
        n = [x / l for x in n]
        ia = m.v(p0, n, (0.5, 1 - p0[1] / altura))
        ib = m.v(p1, n, (0.0, 1 - p1[1] / altura))
        ic = m.v(p2, n, (1.0, 1 - p2[1] / altura))
        m.t(ia, ib, ic, n)

    c_ref = (0.0, y_meio, 0.0)
    for i in range(lados):
        a, b = meio[i], meio[(i + 1) % lados]
        face(topo, a, b, c_ref)
        face(base, b, a, c_ref)
    return m


def coluna(raio=0.5, altura=2.0, seg=32):
    """Cilindro aberto (sem tampas), normais para fora. UV cilíndrico: u = ângulo, v = 0 no topo, 1 na base."""
    m = Malha()
    for i in range(seg + 1):
        a = math.tau * i / seg
        c, s = math.cos(a), -math.sin(a)
        m.v((c * raio, 0, s * raio), (c, 0, s), (i / seg, 1.0))
        m.v((c * raio, altura, s * raio), (c, 0, s), (i / seg, 0.0))
    for i in range(seg):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        n = m.nor[a]
        nm = ((n[0] + m.nor[c][0]) / 2, 0, (n[2] + m.nor[c][2]) / 2)
        m.t(a, c, d, nm)
        m.t(a, d, b, nm)
    return m


def escrever_gltf(nome, m, dupla_face):
    """Grava nome.gltf + nome.bin (glTF 2.0, material unlit branco, alpha blend)."""
    nv = len(m.pos)
    bin_pos = b"".join(struct.pack("<3f", *p) for p in m.pos)
    bin_nor = b"".join(struct.pack("<3f", *n) for n in m.nor)
    bin_uv = b"".join(struct.pack("<2f", *u) for u in m.uv)
    idx = [i for t in m.tri for i in t]
    bin_idx = b"".join(struct.pack("<H", i) for i in idx)
    while len(bin_idx) % 4:
        bin_idx += b"\0"
    blocos = [bin_pos, bin_nor, bin_uv, bin_idx]
    views, off = [], 0
    for k, bl in enumerate(blocos):
        vw = {"buffer": 0, "byteOffset": off, "byteLength": len(bl)}
        vw["target"] = 34963 if k == 3 else 34962
        views.append(vw)
        off += len(bl)
    mn = [min(p[i] for p in m.pos) for i in range(3)]
    mx = [max(p[i] for p in m.pos) for i in range(3)]
    doc = {
        "asset": {"version": "2.0", "generator": "Arena of Ascendants gerar_meshes.py"},
        "extensionsUsed": ["KHR_materials_unlit"],
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": nome, "mesh": 0}],
        "meshes": [{"name": nome, "primitives": [{
            "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
            "indices": 3, "material": 0, "mode": 4}]}],
        "materials": [{
            "name": nome + "_mat",
            "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 1},
            "alphaMode": "BLEND",
            "doubleSided": dupla_face,
            "extensions": {"KHR_materials_unlit": {}}}],
        "buffers": [{"uri": nome + ".bin", "byteLength": off}],
        "bufferViews": views,
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": nv, "type": "VEC3", "min": mn, "max": mx},
            {"bufferView": 1, "componentType": 5126, "count": nv, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": nv, "type": "VEC2"},
            {"bufferView": 3, "componentType": 5123, "count": len(idx), "type": "SCALAR"},
        ],
    }
    with open(os.path.join(SAIDA, nome + ".bin"), "wb") as f:
        f.write(b"".join(blocos))
    with open(os.path.join(SAIDA, nome + ".gltf"), "w", encoding="utf-8") as f:
        json.dump(doc, f, indent=1)
    print("%-20s %4d vértices %4d triângulos  min %s  max %s" % (
        nome, nv, len(m.tri), [round(x, 3) for x in mn], [round(x, 3) for x in mx]))


def main():
    os.makedirs(SAIDA, exist_ok=True)
    escrever_gltf("vfx_anel", anel(), True)
    escrever_gltf("vfx_quad_chao", quad_chao(), True)
    escrever_gltf("vfx_cone_telegraph", cone_telegraph(), True)
    escrever_gltf("vfx_faixa", faixa(), True)
    escrever_gltf("vfx_estilhaco", estilhaco(), False)
    escrever_gltf("vfx_coluna", coluna(), True)


if __name__ == "__main__":
    main()
