#!/usr/bin/env python3
"""Monta a prova gravada por ferramentas/prova_efeitos.gd.

Uso: python3 ferramentas/montar_prova_efeitos.py <pasta> [largura do GIF, padrão 480]
Para cada cena gera <cena>.gif, <cena>.mp4 (com o áudio que o jogo tocou, no volume, tom e
instante certos) e <cena>.md (o que toca e aparece no preparo, no impacto e na saída, com quadro).
Precisa de ffmpeg.
"""
import json
import subprocess
import sys
from pathlib import Path

PRE = {"preparo": 0, "impacto": 1, "acerto": 2, "saida": 3, "continuo": 4}
NOMES = {"preparo": "Preparação", "impacto": "Impacto", "acerto": "Acerto no alvo", "saida": "Saída", "continuo": "Contínuo"}


def rodar(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit("ffmpeg falhou: " + r.stderr[-1500:])


def audio(reg, destino, dura):
    sons = [s for s in reg["sons"] if Path(s["arquivo"]).is_file()]
    if not sons:
        return False
    cmd, filtros = ["ffmpeg", "-y", "-loglevel", "error"], []
    for i, s in enumerate(sons):
        cmd += ["-i", s["arquivo"]]
        ms = int(s["t"] * 1000)
        filtros.append(f"[{i}:a]aresample=44100,asetrate={int(44100 * s['tom'])},aresample=44100,"
                       f"volume={s['db']:.2f}dB,adelay={ms}:all=1,aformat=channel_layouts=stereo[a{i}]")
    # mesmo teto do jogo: limitador no Master (data/audio.json)
    mistura = "".join(f"[a{i}]" for i in range(len(sons)))
    filtros.append(f"{mistura}amix=inputs={len(sons)}:normalize=0:dropout_transition=0,"
                   f"alimiter=limit=0.89:level=0,apad,atrim=0:{dura:.3f}[s]")
    rodar(cmd + ["-filter_complex", ";".join(filtros), "-map", "[s]", "-c:a", "pcm_s16le", str(destino)])
    return True


def tabela(reg, destino):
    linhas = [f"# {reg['nome']}: sincronia de efeito e som", "",
              "Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. \"Do golpe\" = distância até o instante do dano.", "",
              "| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |", "|---|---|---|---|---|---|"]
    vistos = set()
    for c in sorted(reg["camadas"], key=lambda c: (c["t"], PRE.get(c["fase"], 9))):
        oque = f"som `{c['som']}` ({c['db']:+.0f} dB, tom {c['tom']:.2f})" if c["tipo"] == "som" else c["tipo"] + (f" ({c['arte']})" if c["arte"] else "")
        chave = (c["chave"], c["fase"], round(c["na_skill"], 2), oque)
        if chave in vistos:
            continue
        vistos.add(chave)
        do_golpe = "" if c["fase"] in ("acerto", "continuo") else f"{(c['na_skill'] - c['impacto']) * 1000:+.0f} ms"
        linhas.append(f"| {c['chave']} | {NOMES.get(c['fase'], c['fase'])} | {round(c['na_skill'] * 30)} | {c['na_skill']:.2f} s | {do_golpe} | {oque} |")
    destino.write_text("\n".join(linhas) + "\n", encoding="utf-8")


def main():
    pasta = Path(sys.argv[1])
    largura = int(sys.argv[2]) if len(sys.argv) > 2 else 480
    for arq in sorted(pasta.glob("*/registro.json")):
        reg = json.loads(arq.read_text())
        cena = arq.parent
        quadros = ["-framerate", str(reg["fps"]), "-i", str(cena / "%04d.jpg")]
        dura = reg["n"] / reg["fps"]
        rodar(["ffmpeg", "-y", "-loglevel", "error", *quadros, "-filter_complex",
               f"scale={largura}:-2:flags=lanczos,split[a][b];[a]palettegen=max_colors=160:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4",
               str(pasta / (cena.name + ".gif"))])
        cmd = ["ffmpeg", "-y", "-loglevel", "error", *quadros]
        som = cena / "mistura.wav"
        if audio(reg, som, dura):
            cmd += ["-i", str(som), "-c:a", "aac", "-b:a", "160k"]
        rodar(cmd + ["-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", str(pasta / (cena.name + ".mp4"))])
        if reg["camadas"]:
            tabela(reg, pasta / (cena.name + ".md"))
        print(f"{cena.name}: {reg['n']} quadros, {len(reg['sons'])} sons, {len(reg['camadas'])} camadas, pico de {reg['vivos_max']} efeitos vivos")


main()
