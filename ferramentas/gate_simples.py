#!/usr/bin/env python3
"""Gate simplificado para balanceamento e mudancas basicas.

Classifica o diff e, quando ele e simples, roda so a validacao leve:
- numero em data/*.json, sem campo novo, sem apagar campo e sem mudar regra;
- texto em data/*.json de texto, documentacao e versao;
- troca de imagem ou som pelo mesmo nome e caminho.

Qualquer codigo, cena, shader, rede, login, save, banco, loja, pagamento,
arquivo novo, arquivo apagado ou campo novo cai no gate completo.

Uso:
  python3 ferramentas/gate_simples.py --base origin/main
  python3 ferramentas/gate_simples.py --base HEAD^ --head HEAD
  python3 ferramentas/gate_simples.py --arquivos data/balance.json,docs/x.md

Saida: imprime simples=true ou simples=false e o motivo de cada arquivo.
Com --exigir-simples, sai 2 quando o diff pede gate completo.
Sem essa opcao, classifica e valida o que for simples, sem barrar o completo.
"""
import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent

# Dados que mexem em dinheiro, conta ou servidor nunca sao simples,
# mesmo sendo so numero ou texto.
DADOS_SENSIVEIS = {
    "data/adm.json",
    "data/pagamento.json",
    "data/loja.json",
    "data/supabase.json",
    "data/codigos.json",
}
EXTENSOES_TROCA = {".png", ".webp", ".jpg", ".jpeg", ".svg", ".ogg", ".mp3", ".wav", ".ttf", ".otf"}
EXTENSOES_TEXTO = {".md", ".txt", ".rst"}


def git(*args):
    return subprocess.run(["git", *args], cwd=RAIZ, capture_output=True, text=True)


def diff_arquivos(base, head):
    """Lista (status, caminho) do diff base...head, ou base..head em push."""
    r = git("diff", "--name-status", f"{base}...{head}")
    if r.returncode != 0 or not r.stdout.strip():
        r = git("diff", "--name-status", f"{base}..{head}")
    itens = []
    for linha in r.stdout.splitlines():
        partes = linha.split("\t")
        if len(partes) >= 2:
            itens.append((partes[0][:1], partes[-1]))
    return itens


def conteudo_em(ref, caminho):
    r = git("show", f"{ref}:{caminho}")
    return r.stdout if r.returncode == 0 else None


def estrutura_igual(antes, depois, caminho=""):
    """Mesma estrutura, so folha numero ou texto pode mudar.

    Retorna (ok, motivo). Campo novo, campo apagado, lista com outro
    tamanho ou troca de tipo pede gate completo.
    """
    if isinstance(antes, dict) and isinstance(depois, dict):
        if set(antes) != set(depois):
            novos = sorted(set(depois) - set(antes))
            sumidos = sorted(set(antes) - set(depois))
            return False, f"estrutura mudou em {caminho or 'raiz'} (novos={novos} sumidos={sumidos})"
        for chave in antes:
            ok, motivo = estrutura_igual(antes[chave], depois[chave], f"{caminho}.{chave}" if caminho else chave)
            if not ok:
                return ok, motivo
        return True, ""
    if isinstance(antes, list) and isinstance(depois, list):
        if len(antes) != len(depois):
            return False, f"lista mudou de tamanho em {caminho}"
        for i, (a, d) in enumerate(zip(antes, depois)):
            ok, motivo = estrutura_igual(a, d, f"{caminho}[{i}]")
            if not ok:
                return ok, motivo
        return True, ""
    if isinstance(antes, bool) or isinstance(depois, bool):
        return (antes is depois), "" if antes is depois else f"ligar ou desligar em {caminho} pede gate completo"
    if isinstance(antes, (int, float)) and isinstance(depois, (int, float)):
        return True, ""
    if isinstance(antes, str) and isinstance(depois, str):
        return True, ""
    if antes == depois:
        return True, ""
    return False, f"tipo mudou em {caminho}"


def classificar(status, caminho, base, head):
    """Retorna (simples, motivo) para um arquivo do diff."""
    p = Path(caminho)
    if status != "M":
        return False, f"{caminho}: arquivo novo, apagado ou renomeado pede gate completo"
    if caminho in DADOS_SENSIVEIS:
        return False, f"{caminho}: dado de conta, loja ou servidor pede gate completo"
    if p.suffix.lower() in EXTENSOES_TEXTO or caminho.startswith("docs/"):
        return True, f"{caminho}: documentacao ou texto"
    if caminho.startswith("data/") and p.suffix.lower() == ".json":
        antes_txt = conteudo_em(base, caminho)
        # Antes de commitar, HEAD ainda e a versao velha: le a arvore atual.
        depois_txt = Path(RAIZ / caminho).read_text() if head == "HEAD" and (RAIZ / caminho).exists() else conteudo_em(head, caminho)
        if antes_txt is None or depois_txt is None:
            return False, f"{caminho}: sem versao anterior para comparar"
        try:
            antes = json.loads(antes_txt)
            depois = json.loads(depois_txt)
        except json.JSONDecodeError as e:
            return False, f"{caminho}: JSON invalido ({e})"
        if caminho == "data/versao.json":
            # Destaque novo na lista e texto de release, continua simples.
            antes_sem = {k: v for k, v in antes.items() if k != "destaques"}
            depois_sem = {k: v for k, v in depois.items() if k != "destaques"}
            if not all(isinstance(x, str) for x in depois.get("destaques", [])):
                return False, f"{caminho}: destaques precisam ser texto"
            ok, motivo = estrutura_igual(antes_sem, depois_sem)
        else:
            ok, motivo = estrutura_igual(antes, depois)
        if not ok:
            return False, f"{caminho}: {motivo}"
        return True, f"{caminho}: so numero ou texto, mesma estrutura"
    if caminho.startswith("assets/") and p.suffix.lower() in EXTENSOES_TROCA:
        return True, f"{caminho}: troca de arte ou som pelo mesmo nome"
    return False, f"{caminho}: codigo, cena ou regra pede gate completo"


def validar_leve():
    """Validacao leve que continua valendo no gate simples. Retorna erros."""
    erros = []
    for caminho in sorted((RAIZ / "data").rglob("*.json")):
        try:
            json.loads(caminho.read_text())
        except Exception as e:
            erros.append(f"{caminho.relative_to(RAIZ)}: JSON invalido ({e})")
    r = subprocess.run(
        [sys.executable, str(RAIZ / "ferramentas" / "validar_balance.py")],
        cwd=RAIZ, capture_output=True, text=True,
    )
    print(r.stdout, end="")
    if r.returncode != 0:
        erros.append("validar_balance.py reprovou (veja ERRO acima)")
    versao = json.loads((RAIZ / "data" / "versao.json").read_text())
    if not versao.get("versao") or not versao.get("codinome") or not versao.get("destaques"):
        erros.append("data/versao.json sem versao, codinome ou destaques")
    return erros


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--arquivos", default="", help="lista separada por virgula, dispensa o diff")
    ap.add_argument("--exigir-simples", action="store_true")
    args = ap.parse_args()

    if args.arquivos:
        itens = [("M", c.strip()) for c in args.arquivos.split(",") if c.strip()]
    else:
        itens = diff_arquivos(args.base, args.head)

    if not itens:
        # Diff vazio so e simples com base e head validos. Base quebrada
        # nunca pode pular o gate completo.
        valido = git("rev-parse", "--verify", args.base).returncode == 0 and git("rev-parse", "--verify", args.head).returncode == 0
        print(f"simples={'true' if valido else 'false'}")
        print("motivo: diff vazio" if valido else "motivo: base ou head invalido, gate completo")
        saida = os.environ.get("GITHUB_OUTPUT")
        if saida:
            with open(saida, "a") as f:
                f.write(f"simples={'true' if valido else 'false'}\n")
        return 0 if valido or not args.exigir_simples else 2

    simples = True
    for status, caminho in itens:
        ok, motivo = classificar(status, caminho, args.base, args.head)
        print(("SIMPLES " if ok else "COMPLETO ") + motivo)
        simples = simples and ok

    print(f"simples={'true' if simples else 'false'}")
    saida = os.environ.get("GITHUB_OUTPUT")
    if saida:
        with open(saida, "a") as f:
            f.write(f"simples={'true' if simples else 'false'}\n")

    if not simples:
        return 2 if args.exigir_simples else 0

    erros = validar_leve()
    for e in erros:
        print("ERRO:", e)
    print("GATE SIMPLES OK" if not erros else "GATE SIMPLES REPROVOU")
    return 1 if erros else 0


if __name__ == "__main__":
    raise SystemExit(main())
