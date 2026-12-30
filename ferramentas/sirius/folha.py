"""Folha de textura do Sirius e do Raijin, arrumada para gente pintar: cada parte do corpo tem um quadro só dela, sempre em pé, e as
mechas repetidas dividem poucos desenhos. Também grava os PNGs soltos (cor, solidez, brilho) e o mapa com o nome de cada quadro.
Quem usa: ferramentas/sirius/gerar.py e ferramentas/raijin/gerar.py. Como pintar uma skin: docs/SKINS_SIRIUS.md."""
import os
import re
import numpy as np
from PIL import Image, ImageDraw, ImageFont

PELE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sirius/pele")
M = 5          # folga em volta de cada peça, em px
FOLGA = 18     # entre os quadros


def _blocos(itens, larg):
    """prateleiras dentro de um quadro. itens: (w, h, chave)"""
    x = y = linha = usado = 0
    lug = {}
    for w, h, k in sorted(itens, key=lambda t: (-t[1], str(t[2]))):
        if x and x + w > larg:
            x, y, linha = 0, y + linha + 2 * M, 0
        lug[k] = (x, y)
        x, linha = x + w + 2 * M, max(linha, h)
        usado = max(usado, x - 2 * M)
    return usado, y + linha, lug


def _quadros(blocos, lado):
    """encaixe de baixo para cima (linha do horizonte): cada quadro vai para o lugar mais alto da folha em que cabe"""
    alto = np.zeros(lado, int)
    lug = {}
    for z, (w, h) in sorted(blocos.items(), key=lambda t: -t[1][1]):
        w, h = int(np.ceil(w)) + FOLGA, int(np.ceil(h)) + FOLGA
        if w > lado:
            return None
        topo = [alto[x:x + w].max() for x in range(0, lado - w + 1, 4)]
        i = int(np.argmin(topo))
        if topo[i] + h > lado:
            return None
        lug[z] = (i * 4 + FOLGA // 2, topo[i] + FOLGA // 2)
        alto[i * 4:i * 4 + w] = topo[i] + h
    return lug


def empacotador(zonas, prior, lado):
    """zonas: [(nome, começos do nome das peças, quantos desenhos para as mechas ou None)]"""
    def empacotar(G, fonte, margem=M):
        uv, ilhas, dona = G["uv"], {}, {}
        for i in range(len(fonte)):
            for c in np.unique(uv[uv[:, 2] == i][:, 3]):
                sel = (uv[:, 2] == i) & (uv[:, 3] == c)
                mn, mx = uv[sel, :2].min(0), uv[sel, :2].max(0)
                e = ilhas.setdefault((fonte[i], int(c)), [[], mn, mx])
                e[0].append(sel)
                e[1], e[2] = np.minimum(e[1], mn), np.maximum(e[2], mx)
        zona = lambda n: next(z for z, ini, _ in zonas if any(n.startswith(p) for p in ini))
        pr = lambda n: next((v for a, v in prior.items() if n.startswith(a)), 1.0)
        # mechas: as peças da mesma zona se revezam em poucos desenhos, cada uma esticada para caber nele
        tipo = {}
        vaga = {}
        G["quadro"] = {}
        G["copia"] = G["copia"].copy()
        for (i, c), (_, mn, mx) in sorted(ilhas.items()):
            n = str(G["nomes"][i])
            z = zona(n)
            G["quadro"][z] = None
            qts = next(q for a, _, q in zonas if a == z)
            if qts:
                k = vaga.setdefault((z, i), len([1 for a in vaga if a[0] == z]))
                tipo[(i, c)] = (z, k % qts, c)
                if k >= qts:
                    G["copia"][i] = True
            else:
                tipo[(i, c)] = (z, i, c)
        deita = {k for k, (_, mn, mx) in ilhas.items() if (mx - mn)[0] > 4 * (mx - mn)[1]}      # filete comprido fica em pé, para não esticar o quadro
        tam = {}
        for k, t in tipo.items():
            d = (ilhas[k][2] - ilhas[k][1]) * pr(str(G["nomes"][k[0]]))
            d = d[::-1] if k in deita else d
            d = np.minimum(d, 16 * d.min())      # e não gasta folha com o que é só uma tira
            tam[t] = np.maximum(tam.get(t, d), d)
        lo, hi, bom = 30.0, 3000.0, None
        for _ in range(22):
            dens = (lo + hi) / 2
            por = {}
            for t, (w, h) in tam.items():
                por.setdefault(t[0], []).append((max(4, w * dens), max(4, h * dens), t))
            blocos, dentro = {}, {}
            for z, it in por.items():
                area = sum((w + 2 * M) * (h + 2 * M) for w, h, _ in it)
                op = [_blocos(it, max(max(w for w, _, _ in it), np.sqrt(area) * f)) for f in (.8, 1.0, 1.25, 1.6, 2.2)]
                w, h, dentro[z] = min(op, key=lambda o: o[0] * o[1] * (1 + .15 * abs(np.log(max(o[0], 1) / max(o[1], 1)))))
                blocos[z] = (w, h)
            lug = _quadros(blocos, lado)
            if lug:
                lo, bom = dens, (dens, lug, dentro, blocos)
            else:
                hi = dens
        dens, lug, dentro, blocos = bom
        UV = np.zeros((len(uv), 2))
        for k, (sels, mn, mx) in ilhas.items():
            t = tipo[k]
            o = np.array(lug[t[0]]) + dentro[t[0]][t]
            for sel in sels:
                q = (uv[sel, :2] - mn) / np.maximum(1e-9, mx - mn)
                UV[sel] = (q[:, ::-1] if k in deita else q) * np.maximum(4, tam[t] * dens) + o
        G["uvpx"] = UV
        G["quadro"] = {z: (*lug[z], *blocos[z]) for z in blocos}
        print("folha: %d quadros, %d desenhos, %.0f px por metro" % (len(blocos), len(tam), dens))
    return empacotar


def gravar(G, forma, titulos, cor, emi, sol=None, lado=1024):
    """PNGs da pele normal e o mapa. `lado` = tamanho final da cor; a folha de trabalho pode ser maior."""
    pasta, mapa = os.path.join(PELE, "normal"), os.path.join(PELE, "_mapa")
    os.makedirs(pasta, exist_ok=True)
    os.makedirs(mapa, exist_ok=True)
    open(os.path.join(mapa, ".gdignore"), "w").close()
    grande = cor.shape[0]
    red = lambda a, l: Image.fromarray(a).resize((l, l), Image.LANCZOS) if l != grande else Image.fromarray(a)
    red(cor, lado).save(os.path.join(pasta, forma + "_cor.png"), optimize=True)
    red(emi, 1024).save(os.path.join(pasta, forma + "_brilho.png"), optimize=True)
    if sol is not None:
        red(sol, lado).save(os.path.join(pasta, forma + "_solidez.png"), optimize=True)
    # mapa: a folha clareada, o contorno de cada triângulo e o nome dos quadros
    L = 2048
    e = L / grande
    im = Image.blend(red(cor, L).convert("RGB"), Image.new("RGB", (L, L), (255, 255, 255)), .35)
    d = ImageDraw.Draw(im)
    linhas = np.unique(np.sort(np.concatenate([G["idx"][:, [0, 1]], G["idx"][:, [1, 2]], G["idx"][:, [2, 0]]]), axis=1), axis=0)
    for a, b in G["uvpx"][linhas] * e:
        d.line((*a, *b), fill=(40, 60, 110), width=1)
    f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fontes/Oswald.ttf"), 26)
    for z, (x, y, w, h) in G["quadro"].items():
        x, y, w, h = (v * e for v in (x, y, w, h))
        d.rectangle((x - 7, y - 7, x + w + 7, y + h + 7), outline=(220, 30, 60), width=4)
        t = titulos.get(z, z)
        cx = d.textbbox((0, 0), t, font=f)
        tx, ty = min(x, L - cx[2] - 12), y - 4
        d.rectangle((tx - 4, ty, tx + cx[2] + 8, ty + cx[3] + 8), fill=(220, 30, 60))
        d.text((tx + 2, ty + 2), t, fill=(255, 255, 255), font=f)
    im.quantize(128).save(os.path.join(mapa, forma + "_mapa.png"), optimize=True)
