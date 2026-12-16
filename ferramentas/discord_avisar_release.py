#!/usr/bin/env python3
"""Avisa o Discord do jogo quando sai uma release nova do Arena of Ascendants.

Roda no GitHub Actions (workflow discord-atualizacoes.yml) a cada release
publicada. O webhook do Discord mora só no secret DISCORD_WEBHOOK_URL do
GitHub, nunca neste arquivo nem no repo.

Uso local para conferir o visual sem enviar nada:
    python3 ferramentas/discord_avisar_release.py --exemplo

Variáveis de ambiente esperadas no Actions:
    DISCORD_WEBHOOK_URL  webhook do canal (secret, pode faltar: só avisa e sai)
    RELEASE_TAG          ex.: build-88
    RELEASE_NAME         título da release
    RELEASE_URL          página da release no GitHub
    GITHUB_REPOSITORY    ex.: Sircht/arena-of-ascendants
"""

import json
import os
import subprocess
import sys
import urllib.request

REPO_PADRAO = "Sircht/arena-of-ascendants"
COR_DOURADO = 0xD4A017


def novidades_do_git(tag):
    """Assuntos dos commits entre a build anterior e esta, sem merges."""
    try:
        tags = subprocess.run(
            ["git", "tag", "--list", "build-*", "--sort=-v:refname"],
            capture_output=True, text=True, timeout=20,
        ).stdout.split()
        # Tags em ordem decrescente: a anterior é a que vem logo depois desta.
        if tag in tags and tags.index(tag) + 1 < len(tags):
            intervalo = f"{tags[tags.index(tag) + 1]}..{tag}"
        elif tags and tag not in tags:
            intervalo = f"{tags[0]}..HEAD"
        else:
            intervalo = tag
        saida = subprocess.run(
            ["git", "log", intervalo, "--no-merges", "--pretty=%s"],
            capture_output=True, text=True, timeout=20,
        ).stdout.splitlines()
    except Exception:
        return []
    vistos, linhas = set(), []
    for assunto in saida:
        assunto = assunto.strip()
        if assunto.lower().endswith((".png", ".jpg", "pngs")):
            continue  # upload de imagem pela página do GitHub, não é novidade
        if assunto and assunto not in vistos:
            vistos.add(assunto)
            linhas.append(f"• {assunto[:140]}")
        if len(linhas) >= 12:
            break
    return linhas


def novidades_do_changelog(caminho="CHANGELOG.md"):
    """Primeira seção do CHANGELOG, como reserva quando o git não ajuda."""
    try:
        texto = open(caminho, encoding="utf-8").read()
    except OSError:
        return []
    secoes = texto.split("\n## ")
    if len(secoes) < 2:
        return []
    linhas = []
    for linha in secoes[1].splitlines()[1:]:
        linha = linha.strip()
        if linha.startswith("- "):
            linhas.append("• " + linha[2:].strip()[:160])
        elif linha and linhas and not linha.startswith("#"):
            linhas[-1] = (linhas[-1] + " " + linha)[:220]
        if len(linhas) >= 6:
            break
    return linhas


def montar_payload(tag, nome, url_release, repo, novidades):
    download = f"https://github.com/{repo}/releases/latest/download/ArenaOfAscendants-Setup.exe"
    icone = f"https://raw.githubusercontent.com/{repo}/main/assets/logo/icone.png"
    descricao = "\n".join(novidades) if novidades else "Build nova publicada, atualize pelo launcher."
    if len(descricao) > 1800:
        descricao = descricao[:1797] + "..."
    return {
        "username": "Arena of Ascendants",
        "avatar_url": icone,
        "embeds": [{
            "author": {"name": "Sircht Interactive", "icon_url": icone},
            "title": f"Nova atualização: {tag}",
            "url": url_release,
            "description": descricao,
            "color": COR_DOURADO,
            "thumbnail": {"url": icone},
            "fields": [
                {"name": "Baixar para Windows", "value": f"[Instalador oficial]({download})", "inline": True},
                {"name": "Notas da versão", "value": f"[Ver release {tag}]({url_release})", "inline": True},
                {"name": "Já tem o jogo?", "value": "Abra o launcher, ele atualiza sozinho.", "inline": False},
            ],
            "footer": {"text": f"Arena of Ascendants • {nome}"},
        }],
    }


def main():
    exemplo = "--exemplo" in sys.argv
    repo = os.environ.get("GITHUB_REPOSITORY", REPO_PADRAO)
    tag = os.environ.get("RELEASE_TAG", "build-88" if exemplo else "")
    nome = os.environ.get("RELEASE_NAME", f"Arena of Ascendants (Windows) {tag}")
    url_release = os.environ.get(
        "RELEASE_URL", f"https://github.com/{repo}/releases/tag/{tag}")

    novidades = novidades_do_git(tag) or novidades_do_changelog()
    if exemplo and not novidades:
        novidades = ["• Espectador pós-morte com fog de quem você assiste",
                     "• Pacote beta tester com moldura, título e adorno de nome"]
    payload = montar_payload(tag, nome, url_release, repo, novidades)

    if exemplo:
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return 0

    webhook = os.environ.get("DISCORD_WEBHOOK_URL", "").strip()
    if not webhook:
        print("::warning::Secret DISCORD_WEBHOOK_URL não configurado, aviso ao Discord pulado. "
              "Veja docs/discord-atualizacoes.md.")
        return 0

    pedido = urllib.request.Request(
        webhook + ("&" if "?" in webhook else "?") + "wait=true",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json",
                 "User-Agent": "ArenaOfAscendants-Discord-Aviso/1.0"},
        method="POST",
    )
    with urllib.request.urlopen(pedido, timeout=30) as resposta:
        corpo = json.loads(resposta.read() or b"{}")
        print(f"Discord respondeu {resposta.status}, aviso da {tag} publicado no canal {corpo.get("channel_id")} (mensagem {corpo.get("id")}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
