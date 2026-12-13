#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Conferência dos flipbooks gerados por gerar_flipbooks.py.

Uso:
    python3 ferramentas/vfx_skills/conferir_flipbooks.py <raiz_do_repo> [pasta_qc]

Para cada folha confere: tamanho = grade do vfx_skills.json, borda de cada quadro com alpha 0
(margem de 2 px), RGB = 0 onde alpha = 0, franja sem pixel quase preto (halo), quadros não vazios,
e nos loops a diferença entre o último e o primeiro quadro do loop (comparada com a média entre
quadros vizinhos do próprio loop). Também confere os 5 próprios novos e as costuras do ruído.
Se pasta_qc for dada, gera contact_<heroi>.png (quadros sobre areia, grama e pedra escura).
Sai com código 1 se algo reprovar.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

FUNDOS = [("areia", (0xd9, 0xc4, 0x9a)), ("grama", (0x5f, 0x8f, 0x4e)), ("pedra", (0x3a, 0x3a, 0x44))]
PRETO = 28          # max(R,G,B) abaixo disso na franja = halo escuro
MARGEM = 2
NOVOS_PROPRIOS = ["vento_chao", "espada_fogo", "espada_gelo", "orbe_roxo", "domo_roxo"]


def quadros(img, col, lin, fw, fh):
    return [img[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] for r in range(lin) for c in range(col)]


def confere_quadro(q):
    a = q[..., 3]
    borda = np.concatenate([a[:MARGEM].ravel(), a[-MARGEM:].ravel(), a[:, :MARGEM].ravel(), a[:, -MARGEM:].ravel()])
    borda_ok = int(borda.max()) == 0
    rgb0 = int(q[..., :3][a == 0].max(initial=0)) == 0
    vis = a > 0
    viz0 = np.zeros_like(vis)
    viz0[1:] |= ~vis[:-1]
    viz0[:-1] |= ~vis[1:]
    viz0[:, 1:] |= ~vis[:, :-1]
    viz0[:, :-1] |= ~vis[:, 1:]
    franja = vis & viz0
    escuros = int((q[..., :3].max(-1)[franja] < PRETO).sum())
    lum_min = int(q[..., :3].max(-1)[franja].min(initial=255))
    # "corte": pixels visíveis colados na margem (1º anel interno) = desenho cortado pela borda
    m = 2 * MARGEM          # o gerador zera 2 px de meia-res = 4 px; o 1º anel visível é o 5º px
    anel = np.concatenate([a[m, m:-m], a[-m - 1, m:-m], a[m:-m, m], a[m:-m, -m - 1]])
    corte = int((anel > 0).sum())
    return borda_ok, rgb0, escuros, lum_min, int(vis.sum()), corte


def diff(q1, q2):
    p1 = q1[..., :3].astype(np.float32) * q1[..., 3:4] / 255.0
    p2 = q2[..., :3].astype(np.float32) * q2[..., 3:4] / 255.0
    return float(np.abs(p1 - p2).mean() + np.abs(q1[..., 3].astype(np.float32) - q2[..., 3]).mean())


def confere_folha(caminho, col, lin, fw, fh, loop):
    img = np.asarray(Image.open(caminho).convert("RGBA"))
    res = {"tam_ok": img.shape[1] == col * fw and img.shape[0] == lin * fh, "tam": f"{img.shape[1]}x{img.shape[0]}"}
    if not res["tam_ok"]:
        res["ok"] = False
        return res, []
    qs = quadros(img, col, lin, fw, fh)
    infos = [confere_quadro(q) for q in qs]
    res["borda_ok"] = all(i[0] for i in infos)
    res["rgb0_ok"] = all(i[1] for i in infos)
    res["halo"] = sum(i[2] for i in infos)
    res["lum_franja_min"] = min(i[3] for i in infos)
    res["min_px"] = min(i[4] for i in infos)
    res["vazio"] = sum(1 for i in infos if i[4] < 20)
    res["corte"] = max(i[5] for i in infos)
    res["loop"] = ""
    loop_ok = True
    if loop:
        a, b = loop
        vizinhos = [diff(qs[k], qs[k + 1]) for k in range(a, b)]
        media = float(np.mean(vizinhos)) if vizinhos else 0.0
        fecha = diff(qs[b], qs[a])
        razao = fecha / media if media > 1e-6 else (0.0 if fecha < 1e-6 else 99)
        res["loop"] = f"{a}-{b} fecha={fecha:.1f} viz={media:.1f} r={razao:.2f}"
        loop_ok = razao <= 1.6
    res["ok"] = res["borda_ok"] and res["rgb0_ok"] and res["halo"] == 0 and res["vazio"] == 0 and loop_ok and res["corte"] <= 12
    return res, qs


def contact(titulo, itens, destino, escala_max=2):
    """itens = [(rótulo, [quadros RGBA uint8])]; 3 linhas (fundos) por item"""
    blocos = []
    for rot, qs in itens:
        fh, fw = qs[0].shape[:2]
        esc = 2 if fh <= 112 else 1
        esc = min(esc, escala_max)
        larg = len(qs) * (fw * esc + 4)
        alt = 3 * (fh * esc + 4) + 16
        bl = Image.new("RGB", (max(larg, 200) + 70, alt), (24, 24, 28))
        d = ImageDraw.Draw(bl)
        d.text((4, 2), rot, fill=(255, 255, 255))
        for r, (nome, cor) in enumerate(FUNDOS):
            d.text((4, 16 + r * (fh * esc + 4) + 4), nome, fill=(200, 200, 200))
            for k, q in enumerate(qs):
                fundo = Image.new("RGBA", (fw, fh), cor + (255,))
                fundo.alpha_composite(Image.fromarray(q, "RGBA"))
                fundo = fundo.resize((fw * esc, fh * esc), Image.NEAREST)
                bl.paste(fundo.convert("RGB"), (70 + k * (fw * esc + 4), 16 + r * (fh * esc + 4)))
        blocos.append(bl)
    W = max(b.width for b in blocos)
    H = sum(b.height + 6 for b in blocos) + 20
    folha = Image.new("RGB", (W, H), (12, 12, 14))
    ImageDraw.Draw(folha).text((4, 4), titulo, fill=(255, 230, 120))
    y = 20
    for b in blocos:
        folha.paste(b, (0, y))
        y += b.height + 6
    folha.save(destino)


def confere_ruido(caminho):
    r = np.asarray(Image.open(caminho)).astype(np.float32)
    viz_x = np.abs(np.diff(r, axis=1)).mean()
    viz_y = np.abs(np.diff(r, axis=0)).mean()
    cost_x = np.abs(r[:, 0] - r[:, -1]).mean()
    cost_y = np.abs(r[0] - r[-1]).mean()
    return cost_x, cost_y, viz_x, viz_y


def main():
    raiz = os.path.abspath(sys.argv[1])
    qc = sys.argv[2] if len(sys.argv) > 2 else None
    spec = json.load(open(os.path.join(raiz, "assets/vfx/skills/vfx_skills.json"), encoding="utf-8"))
    linhas = []
    por_heroi = {}
    falhou = False
    for s in spec["skills"]:
        fb = s["flipbook"]
        loop = tuple(fb["quadros_loop"]) if fb.get("loop") and fb.get("quadros_loop") else None
        cam = os.path.join(raiz, "assets/vfx/skills", s["heroi"], s["id"] + "_sheet.png")
        res, qs = confere_folha(cam, fb["colunas"], fb["linhas"], fb["quadro_w"], fb["quadro_h"], loop)
        falhou |= not res["ok"]
        linhas.append((s["id"], s["arquetipo"], res))
        por_heroi.setdefault(s["heroi"], []).append((f"{s['id']} {s['nome']} ({s['arquetipo']}) {fb['fps']}fps"
                                                     + (f" loop {loop[0]}-{loop[1]}" if loop else ""), qs))
    pj = json.load(open(os.path.join(raiz, "assets/vfx/proprios/proprios.json"), encoding="utf-8"))
    tj = json.load(open(os.path.join(raiz, "assets/vfx/terceiros/terceiros.json"), encoding="utf-8"))
    loops_prop = {"espada_gelo": (3, 4), "orbe_roxo": None}
    prop_itens = []
    for nm in NOVOS_PROPRIOS:
        m = pj[nm]
        lp = loops_prop.get(nm)
        if nm == "orbe_roxo":
            lp = (0, m["frames"] - 1)
        res, qs = confere_folha(os.path.join(raiz, "assets/vfx/proprios", nm + ".png"), m["frames"], 1, m["w"], m["h"], lp)
        prop_t = tj[nm]["w"] / tj[nm]["h"]
        res["prop"] = f"{m['w'] / m['h']:.2f} vs {prop_t:.2f}"
        res["ok"] = res["ok"] and abs(m["w"] / m["h"] - prop_t) / prop_t < 0.05
        falhou |= not res["ok"]
        linhas.append(("proprio:" + nm, res["prop"], res))
        prop_itens.append((f"proprios/{nm}  {m['frames']}q {m['w']}x{m['h']}", qs))

    cab = f"{'folha':22} {'arquétipo':20} {'tamanho':10} {'borda0':6} {'rgb0':5} {'halo':4} {'lumF':4} {'minpx':6} {'vazio':5} {'corte':5} {'loop':40} OK"
    print(cab)
    print("-" * len(cab))
    for sid, arq, r in linhas:
        print(f"{sid:22} {arq:20} {r['tam']:10} {str(r.get('borda_ok')):6} {str(r.get('rgb0_ok')):5} "
              f"{r.get('halo', '-'):<4} {r.get('lum_franja_min', '-'):<4} {r.get('min_px', '-'):<6} {r.get('vazio', '-'):<5} {r.get('corte', '-'):<5} "
              f"{r.get('loop', ''):40} {'OK' if r['ok'] else 'FALHA'}")
    cx, cy, vx, vy = confere_ruido(os.path.join(raiz, "assets/vfx/skills/texturas/ruido_tileavel_256.png"))
    costura_ok = cx <= vx * 1.5 and cy <= vy * 1.5
    print(f"\nruido_tileavel_256: costura x={cx:.2f} y={cy:.2f} | vizinhos x={vx:.2f} y={vy:.2f} -> "
          f"{'OK (sem costura)' if costura_ok else 'FALHA'}")
    falhou |= not costura_ok
    if qc:
        os.makedirs(qc, exist_ok=True)
        for h, itens in por_heroi.items():
            contact(f"contact {h}", itens, os.path.join(qc, f"contact_{h}.png"))
        contact("proprios novos", prop_itens, os.path.join(qc, "contact_proprios.png"))
        print("contact sheets em", qc)
    print("\nRESULTADO:", "FALHA" if falhou else "tudo OK")
    sys.exit(1 if falhou else 0)


if __name__ == "__main__":
    main()
