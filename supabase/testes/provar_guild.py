#!/usr/bin/env python3
"""Prova da guild na tela: o jogo cria e administra uma guild no banco descartável de banco_teste.py.
Uso: GODOT=/caminho/godot python3 supabase/testes/provar_guild.py [pasta dos prints]"""
import os, pathlib, subprocess, sys, tempfile, time, uuid
from banco_teste import Banco, RAIZ

saida = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp(prefix="prova-guild-")).resolve()
saida.mkdir(parents=True, exist_ok=True)
for f in ["entrar", "entraram"]:
    (saida / f).unlink(missing_ok=True)
b = Banco()


def conta(nome):
    i = str(uuid.uuid4())
    b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', '%s')" % (i, i, nome))
    return i


try:
    for arq in ["schema.sql", "guild.sql"]:
        b.arquivo(arq)
    eu, outro = conta("Saint"), conta("Kael")
    gente = [conta(n) for n in ["Nara", "Torin", "Mira", "Dante", "Sora", "Luma", "Bolt", "Nyx", "Zed", "Iris", "Kaz"]]
    b.ligar_api()
    b.http("POST", "/rpc/guild_criar", {"p_nome": "Lua Crescente", "p_tag": "LUA"}, b.token("authenticated", outro))
    b.http("POST", "/rpc/guild_convidar", {"p_nome": "Saint"}, b.token("authenticated", outro))
    env = dict(os.environ, PROVA_SAIDA=str(saida), PROVA_API=b.url, PROVA_CONTA=eu, XDG_DATA_HOME=b.dir + "/usuario",
               PROVA_JOGADOR=b.token("authenticated", eu))
    p = subprocess.Popen(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", os.environ.get("GODOT", "godot"), "--path", str(RAIZ),
                          "--resolution", "1920x1080", "-s", "res://ferramentas/print_guild.gd"], env=env)
    while p.poll() is None and not (saida / "entrar").exists():
        time.sleep(0.2)
    for i in gente:
        b.sql("insert into public.guild_membros (conta, guild, cargo) select '%s', id, '%s' from public.guilds where tag = 'AOA'" % (i, "oficial" if i == gente[0] else "membro"))
    b.sql("delete from public.guild_convites")
    (saida / "entraram").touch()
    p.wait(timeout=400)
    for f in ["entrar", "entraram"]:
        (saida / f).unlink(missing_ok=True)
    print("prints em", saida)
    sys.exit(p.returncode)
finally:
    b.fechar()
