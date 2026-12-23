#!/usr/bin/env python3
"""Envia Gold pelo correio. Uso somente do criador, fora do jogo.

A chave secreta vem da variavel de ambiente ARENA_SUPABASE_SERVICE_ROLE_KEY
(cofre do servidor/maquina do criador). Nunca cole a chave neste arquivo,
no repositorio ou em chat. Sem --confirmar, so simula e nao envia nada.
Exemplo: python ferramentas/admin_correio_gold.py Apelido 250 "premio do torneio"
Depois confira e repita com --confirmar e o mesmo --envio impresso.
"""
import argparse
import json
import os
import sys
import urllib.request
import uuid

LIMITE_GOLD = 100000


def validar(apelido, gold, motivo):
    apelido = (apelido or "").strip()
    motivo = (motivo or "").strip()
    if not apelido:
        raise ValueError("apelido_obrigatorio")
    if not isinstance(gold, int) or isinstance(gold, bool) or not 1 <= gold <= LIMITE_GOLD:
        raise ValueError("gold_fora_do_limite")
    if not 3 <= len(motivo) <= 200:
        raise ValueError("motivo_invalido")
    return apelido, gold, motivo


def montar_pedido(envio, apelido, gold, motivo):
    apelido, gold, motivo = validar(apelido, gold, motivo)
    return {"p_envio": str(envio), "p_apelido": apelido,
            "p_gold": gold, "p_motivo": motivo}


def enviar(pedido, url, chave):
    dados = json.dumps(pedido).encode("utf-8")
    requisicao = urllib.request.Request(
        url.rstrip("/") + "/rest/v1/rpc/admin_enviar_gold_correio",
        data=dados, method="POST",
        headers={"apikey": chave, "Authorization": "Bearer " + chave,
                 "Content-Type": "application/json"})
    with urllib.request.urlopen(requisicao, timeout=30) as resposta:
        return json.loads(resposta.read().decode("utf-8"))


def main(argv=None):
    parser = argparse.ArgumentParser(description="Enviar Gold pelo correio (criador)")
    parser.add_argument("apelido")
    parser.add_argument("gold", type=int)
    parser.add_argument("motivo")
    parser.add_argument("--envio", default=str(uuid.uuid4()),
                        help="uuid do envio; repita o mesmo para nao duplicar")
    parser.add_argument("--confirmar", action="store_true",
                        help="sem esta opcao, apenas simula")
    args = parser.parse_args(argv)
    try:
        envio = uuid.UUID(args.envio)
        pedido = montar_pedido(envio, args.apelido, args.gold, args.motivo)
    except (ValueError, AttributeError) as erro:
        print("recusado:", erro, file=sys.stderr)
        return 2
    print("envio:", envio)
    print("para:", pedido["p_apelido"], "| gold:", pedido["p_gold"],
          "| motivo:", pedido["p_motivo"])
    if not args.confirmar:
        print("SIMULACAO: nada foi enviado. Repita com --confirmar e o mesmo --envio.")
        return 0
    url = os.environ.get("ARENA_SUPABASE_URL", "").strip()
    chave = os.environ.get("ARENA_SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not url or not chave:
        print("recusado: defina ARENA_SUPABASE_URL e "
              "ARENA_SUPABASE_SERVICE_ROLE_KEY no cofre/ambiente.", file=sys.stderr)
        return 2
    resultado = enviar(pedido, url, chave)
    print("enviado:", json.dumps(resultado, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
