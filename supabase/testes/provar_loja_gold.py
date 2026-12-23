#!/usr/bin/env python3
"""Prova da loja de Gold na tela: o jogo compra um conjunto no banco descartável de banco_teste.py.
Uso: GODOT=/caminho/godot python3 supabase/testes/provar_loja_gold.py [pasta dos prints]"""
import os, pathlib, subprocess, sys, tempfile, uuid
from banco_teste import Banco, RAIZ

saida = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp(prefix="prova-gold-")).resolve()
saida.mkdir(parents=True, exist_ok=True)
b, conta = Banco(), str(uuid.uuid4())
try:
    for arq in ["schema.sql", "codigos_promocionais.sql", "loja_gold.sql"]:
        b.arquivo(arq)
    b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', 'Saint')" % (conta, conta))
    b.sql("insert into public.gold_carteiras (conta, saldo) values ('%s', 600)" % conta)
    b.conjuntos_teste()
    b.ligar_api()
    env = dict(os.environ, PROVA_SAIDA=str(saida), PROVA_API=b.url, PROVA_CONTA=conta, XDG_DATA_HOME=b.dir + "/usuario",
               PROVA_JOGADOR=b.token("authenticated", conta))
    r = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", os.environ.get("GODOT", "godot"), "--path", str(RAIZ),
                        "--resolution", "1920x1080", "-s", "res://ferramentas/print_loja_gold.gd"], env=env, timeout=280)
    saldo = b.sql("select saldo from public.gold_carteiras where conta = '%s'" % conta)
    print("saldo no banco:", saldo, "| prints em", saida)
    sys.exit(r.returncode or saldo != "350")
finally:
    b.fechar()
