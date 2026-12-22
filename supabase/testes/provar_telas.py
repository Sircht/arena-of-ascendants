#!/usr/bin/env python3
"""Prova do caminho inteiro: janela admin gera, jogo resgata, com o banco descartável de banco_teste.py.
Uso: GODOT=/caminho/godot python3 supabase/testes/provar_telas.py [pasta dos prints]"""
import os, pathlib, subprocess, sys, tempfile, uuid
from banco_teste import Banco, RAIZ

saida = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp(prefix="prova-codigos-")).resolve()
saida.mkdir(parents=True, exist_ok=True)
b, conta = Banco(), str(uuid.uuid4())
try:
    b.arquivo("schema.sql")
    b.arquivo("codigos_promocionais.sql")
    b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', 'Saint')" % (conta, conta))
    b.ligar_api()
    env = dict(os.environ, PROVA_SAIDA=str(saida), PROVA_API=b.url, PROVA_CONTA=conta, XDG_DATA_HOME=b.dir + "/usuario",
               PROVA_ADMIN=b.token("service_role"), PROVA_JOGADOR=b.token("authenticated", conta))
    r = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", os.environ.get("GODOT", "godot"), "--path", str(RAIZ),
                        "--resolution", "1920x1080", "-s", "res://ferramentas/print_codigos.gd"], env=env, timeout=280)
    entregas = b.sql("select count(*) from public.codigos_entregas")
    print("entregas no banco:", entregas, "| prints em", saida)
    sys.exit(r.returncode or entregas != "1")
finally:
    b.fechar()
