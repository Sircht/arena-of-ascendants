#!/usr/bin/env python3
"""Gate de prova visual: rejeita imagem vazia, cinza uniforme, hash duplicado entre cenas diferentes e selecao curta (menos de 9 herois ou sem Aion no manifesto)."""
import hashlib, json, sys
from pathlib import Path
from PIL import Image, ImageStat
def cena(nome):
    base = Path(nome).stem
    for sufixo in ["-0","-1","-2","-3","-4","-5","-6","-7"]:
        if base.endswith(sufixo): return base[:-2]
    return base
def main(): 
    erros = []
    hashes = {}
    for caminho in sys.argv[1:]:
        p = Path(caminho)
        if caminho.endswith(".json"):
            dados = json.loads(p.read_text(encoding="utf-8")) if p.exists() and p.stat().st_size else {}
            herois = dados.get("herois_selecao", [])
            if len(herois) < 9: erros.append(f"selecao curta: {len(herois)} herois em {p.name}")
            if "aion" not in herois: erros.append(f"Aion ausente na selecao ({p.name})")
            if int(dados.get("lutadores_partida", 0)) < 2: erros.append(f"partida sem lutadores ({p.name})")
            if dados.get("idioma") != "pt": erros.append("prova fora do portugues")
            if dados.get("selecao_sobre_hud"): erros.append("selecao sobre o HUD na partida")
            continue
        if not p.exists() or p.stat().st_size == 0:
            erros.append(f"imagem vazia ou ausente: {p.name}"); continue
        try:
            img = Image.open(p).convert("RGB")
        except Exception as e:
            erros.append(f"imagem ilegivel {p.name}: {e}"); continue
        cores = img.getcolors(maxcolors=1000000)
        desvio = sum(ImageStat.Stat(img).stddev) / 3.0
        if (cores is not None and len(cores) <= 2) or desvio < 1.0:
            erros.append(f"imagem uniforme/cinza: {p.name} cores={len(cores) if cores else -1} desvio={desvio:.2f}")
        h = hashlib.sha256(p.read_bytes()).hexdigest()
        if h in hashes and cena(hashes[h]) != cena(p.name):
            erros.append(f"hash duplicado entre cenas: {hashes[h]} e {p.name}")
        hashes[h] = p.name
    tv = Path("data/textos_versus.json")
    if tv.exists():
        d = json.loads(tv.read_text(encoding="utf-8"))
        if d.get("pt", {}).get("modo_ffa") != "MODO LIVRE": erros.append("chave crua modo_ffa sem texto portugues")
        if d.get("pt", {}).get("titulo_arena") != "Arena dos Anéis": erros.append("titulo versus nao e Arena dos Aneis")
        proibidas = ["CHOOSE", "YOUR TEAM", "PICK A CARD", "Sharp Blade", "modo_ffa"]
        for chave, valor in d.get("pt", {}).items():
            if any(x in str(valor) for x in proibidas): erros.append(f"ingles/chave crua em textos_versus pt: {chave}")
    ll = Path("data/login_layout.json")
    if ll.exists():
        lay = json.loads(ll.read_text(encoding="utf-8"))
        for nome in ["estandarte", "logo", "campo_email", "campo_senha", "botao_entrar", "mascote"]:
            e = lay.get(nome, {})
            if e and abs(e.get("x", 0) + e.get("largura", 0) / 2 - 960) > 1: erros.append(f"login fora do centro 960: {nome}")
    if erros:
        print("GATE PROVA REJEITOU:"); [print(" -", e) for e in erros]; return 1
    print(f"GATE PROVA OK: {len(sys.argv)-1} arquivos")
    return 0
if __name__ == "__main__": raise SystemExit(main())
