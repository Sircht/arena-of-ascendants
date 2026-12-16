#!/usr/bin/env python3
"""Envia os embeds oficiais do Discord do Arena of Ascendants por webhook.

Uso:
    python ferramentas/discord_embeds_oficiais.py [canal|todos]

Canais: regras, boas-vindas, anuncios, patch-notes, escolher-caminho, faq

As URLs dos webhooks vêm de variáveis de ambiente (secrets do GitHub Actions),
nunca do código:
    DISCORD_WEBHOOK_REGRAS
    DISCORD_WEBHOOK_BOAS_VINDAS
    DISCORD_WEBHOOK_ANUNCIOS
    DISCORD_WEBHOOK_URL            (patch-notes, secret que já existe)
    DISCORD_WEBHOOK_ESCOLHER_CAMINHO
    DISCORD_WEBHOOK_FAQ
"""
import json
import os
import sys
import urllib.request

ICONE = "https://raw.githubusercontent.com/Sircht/arena-of-ascendants/main/assets/logo/icone.png"
ARTE = "https://raw.githubusercontent.com/Sircht/arena-of-ascendants/main/assets/logo/marca_grande.png"
DOURADO = 0xF5C542

REGRAS = "<#1580046475725897759>"
ANUNCIOS = "<#1580046592520626367>"
FAQ = "<#1582769713291993159>"
ESCOLHER = "<#1582769791901503659>"
BOAS_VINDAS = "<#1580046324676567201>"
CHAT_GERAL = "<#1580047115965698168>"
PATCH_NOTES = "<#1580046776176746536>"


def embed(titulo, descricao, campos):
    return {
        "author": {"name": "Arena of Ascendants", "icon_url": ICONE},
        "title": titulo,
        "description": descricao,
        "color": DOURADO,
        "fields": [{"name": nome, "value": valor, "inline": inline}
                   for nome, valor, inline in campos],
        "thumbnail": {"url": ICONE},
        "image": {"url": ARTE},
        "footer": {"text": "Arena of Ascendants • Elminho te guia pela Arena ⚔️",
                   "icon_url": ICONE},
    }


EMBEDS = {
    "regras": ("DISCORD_WEBHOOK_REGRAS", embed(
        "📜 Regras da Arena",
        "O Elminho cuida da Praça: leia as regras e jogue limpo, Ascendente! ⚔️",
        [
            ("1. Respeito acima de tudo", "Nada de ofensa, assédio ou discriminação. Rivalidade só dentro da arena.", False),
            ("2. Sem spam nem divulgação", "Não repita mensagens nem divulgue outros servidores, produtos ou links sem permissão da equipe.", False),
            ("3. Nada de cheats ou exploits", "Usar cheat, bug ou exploit para vantagem pode gerar banimento no jogo e no servidor.", False),
            ("4. Conteúdo apropriado", "Sem conteúdo impróprio, chocante ou ilegal em canais, nomes, avatares ou status.", False),
            ("5. Cuidado com spoilers", "Use a marcação de spoiler ao falar de conteúdo novo ainda não lançado para todos.", False),
            ("6. Bugs e exploits", "Achou um bug? Relate no canal de bugs. Não explore nem espalhe exploits.", False),
            ("7. Decisões da moderação", "A equipe pode advertir, silenciar ou remover quem quebrar as regras. Dúvidas? Fale com a moderação.", False),
            ("🧭 Comece por aqui", f"Escolha idioma, notificações e herói em {ESCOLHER} e venha para {CHAT_GERAL}.", False),
        ])),
    "boas-vindas": ("DISCORD_WEBHOOK_BOAS_VINDAS", embed(
        "👋 Bem-vindo à Arena of Ascendants!",
        "O Elminho te recebe na Arena! Batalhas PvP 1x1 e 3x3, heróis com estilos únicos e builds para dominar a arena.",
        [
            ("📜 Leia as regras", f"Comece por {REGRAS} para jogar limpo.", True),
            ("🧭 Escolha seu caminho", f"Idioma, notificações e herói favorito em {ESCOLHER}.", True),
            ("💬 Praça Social", f"Apresente-se e converse em {CHAT_GERAL}.", True),
            ("⚔️ Como jogar", "Abra o launcher, deixe atualizar, escolha seu herói, monte sua build e entre na fila 1x1 ou 3x3.", False),
            ("📢 Novidades", f"Avisos em {ANUNCIOS} e notas de atualização em {PATCH_NOTES}.", False),
        ])),
    "anuncios": ("DISCORD_WEBHOOK_ANUNCIOS", embed(
        "📢 Anúncios da Arena",
        "Novidades oficiais do Arena of Ascendants, direto do Elminho. Fique de olho aqui para builds, eventos e avisos importantes!",
        [
            ("🔄 Atualização", f"O launcher atualiza o jogo sozinho. Notas de cada build em {PATCH_NOTES}.", False),
            ("🏆 Torneios e eventos", "Pegue o cargo de notificações em " + ESCOLHER + " para não perder nenhum.", False),
            ("❓ Dúvidas", f"Veja o {FAQ} ou fale com a equipe no canal de suporte.", False),
        ])),
    "patch-notes": ("DISCORD_WEBHOOK_URL", embed(
        "🔄 Patch Notes — como funciona",
        "Este canal recebe automaticamente as notas de cada nova build do Arena of Ascendants, publicadas pelo webhook oficial do jogo. É somente leitura para manter o histórico limpo.",
        [
            ("📢 Build nova?", f"Abra o launcher e deixe atualizar sozinho antes de entrar na fila. Avisos importantes também vão para {ANUNCIOS}.", False),
            ("🐛 Achou um bug na build nova?", "Relate no canal de bugs com: versão da build, herói, passos para reproduzir e print/vídeo se tiver.", False),
            ("💡 Ideia de balanceamento?", "Manda no canal de sugestões e vote nas enquetes da comunidade.", False),
        ])),
    "escolher-caminho": ("DISCORD_WEBHOOK_ESCOLHER_CAMINHO", embed(
        "🧭 Escolha seu caminho na Arena!",
        "O Elminho separou os cargos para você: reaja na mensagem de cargos deste canal para pegar ou remover cada cargo.",
        [
            ("Idioma / Language", "🇧🇷 Português · 🇺🇸 English", False),
            ("Notificações", "📢 Anúncios · 🔄 Patch Notes · 🏆 Torneios e Eventos", False),
            ("Herói favorito", "🏹 Lyra · 🌑 Nyxar · ⚔️ Valeron · 🛡️ Brom · 🗡️ Thalion · 🌙 Vesper · ⏳ Aion · 🌍 Atlas", False),
            ("📜 Antes de reagir", f"Leia {REGRAS} e depois venha para {CHAT_GERAL}.", False),
        ])),
    "faq": ("DISCORD_WEBHOOK_FAQ", embed(
        "❓ Perguntas frequentes",
        "O Elminho responde as dúvidas mais comuns da Arena. Não achou a sua? Pergunte no canal de suporte ou para a equipe.",
        [
            ("Como começo a jogar?", "Baixe o instalador oficial, abra o launcher e deixe ele atualizar o jogo sozinho. Depois escolha seu herói, monte sua build e entre na fila 1x1 ou 3x3.", False),
            ("Como atualizo o jogo?", f"É só abrir o launcher: ele baixa a build nova automaticamente. As notas de cada build ficam em {PATCH_NOTES}.", False),
            ("Quais heróis existem?", "Lyra, Nyxar, Valeron, Brom, Thalion, Vesper, Aion e Atlas. Pegue o cargo do seu favorito em " + ESCOLHER + ".", False),
            ("Como procuro partida ou amigos?", f"Use o canal de LFG, o procurar-amigos da Praça Social ou converse em {CHAT_GERAL}. Para voz, entre em Criar sala.", False),
            ("Achei um bug, e agora?", "Relate no canal de bugs com versão da build, herói, passos para reproduzir e print/vídeo se tiver.", False),
            ("Tenho uma ideia de balanceamento", "Manda no canal de sugestões e participe das votações da comunidade.", False),
            ("Onde leio as regras?", f"Em {REGRAS}. Avisos oficiais ficam em {ANUNCIOS}.", False),
        ])),
}


def enviar(canal):
    variavel, dados = EMBEDS[canal]
    url = os.environ.get(variavel, "").strip()
    if not url:
        print(f"[pular] {canal}: variável {variavel} não definida")
        return False
    corpo = json.dumps({
        "username": "Arena of Ascendants",
        "avatar_url": ICONE,
        "embeds": [dados],
        "allowed_mentions": {"parse": []},
    }).encode("utf-8")
    requisicao = urllib.request.Request(
        url, data=corpo, method="POST",
        headers={"Content-Type": "application/json",
                 "User-Agent": "ArenaOfAscendants-DiscordEmbeds/1.0"})
    with urllib.request.urlopen(requisicao) as resposta:
        print(f"[ok] {canal}: HTTP {resposta.status}")
    return True


def main():
    alvo = sys.argv[1] if len(sys.argv) > 1 else "todos"
    if alvo == "todos":
        canais = list(EMBEDS)
    elif alvo in EMBEDS:
        canais = [alvo]
    else:
        print("Canal inválido. Use: todos ou " + ", ".join(EMBEDS))
        return 2
    enviados = sum(enviar(canal) for canal in canais)
    print(f"Embeds enviados: {enviados}/{len(canais)}")
    return 0 if enviados == len(canais) else 1


if __name__ == "__main__":
    sys.exit(main())
