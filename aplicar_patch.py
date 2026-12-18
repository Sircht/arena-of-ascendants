#!/usr/bin/env python3
"""Tira a caixa CONTROLE do Dojo. Configurações do Dojo só no ESC,
aba Dojo das configurações (interface/ui_pause.gd, já existente).
Idempotente: rodar de novo não muda nada. Uso: python3 aplicar_patch.py
na raiz do repo."""
import re
import sys
from pathlib import Path

main = Path("main.gd")
s = main.read_text(encoding="utf-8")
orig = s

# 1) variáveis da caixa/painel somem
s = s.replace("var dojo_aba_aberta := false\n", "")
s = s.replace("var dojo_cursor_livre := false\n", "")
s = s.replace("\tdojo_aba_aberta = false\n", "")
s = s.replace("\tdojo_cursor_livre = false\n", "")

# 2) trava de tiro do clique no menu some (não há mais menu na tela)
s = s.replace(
    '\tif mode == "treino" and dojo_cursor_livre:\n'
    "\t\tm.fire = false   # clique é do menu do Dojo, teclado segue lutando\n",
    "",
)

# 3) lista de botões do painel some; dojo_acao fica (a aba Dojo do ESC usa)
s = re.sub(
    r"func dojo_botoes\(\) -> Array:.*?\n(?=func dojo_acao)",
    "",
    s,
    flags=re.S,
)

# 4) desenho da caixa gigante + aba CONTROLE + painel some do HUD de treino.
#    Ficam só DPS/dano total, botão SAIR e aviso de reset.
s = re.sub(
    r"func draw_training_hud\(\) -> void:\n.*?\n\t# resumo de todos os bonecos\n",
    "func draw_training_hud() -> void:\n"
    "\t# sem caixa CONTROLE na tela: configurações do Dojo só no ESC,\n"
    "\t# aba Dojo das configurações. Aqui ficam DPS, SAIR e aviso de reset.\n"
    "\t# resumo de todos os bonecos\n",
    s,
    flags=re.S,
)

# 5) input: rodinha não abre painel e clique não aciona CONTROLE/botões.
#    Sobra só o clique no SAIR; a rodinha volta a cair no fluxo normal (zoom).
novo_input = (
    '\tif state == "play" and mode == "treino" and event is InputEventMouseButton and event.pressed:\n'
    "\t\tif event.button_index == MOUSE_BUTTON_LEFT:\n"
    "\t\t\tvar mp_tela: Vector2 = get_canvas_transform().affine_inverse() * event.position\n"
    "\t\t\tif dojo_sair_rect().has_point(mp_tela):\n"
    "\t\t\t\tleave_match()\n"
    "\t\t\t\tget_viewport().set_input_as_handled()\n"
    "\t\t\t\treturn\n"
)
s = re.sub(
    r'\tif state == "play" and mode == "treino" and event is InputEventMouseButton and event\.pressed:\n.*?\n(?=\tif state == "pos":)',
    novo_input,
    s,
    flags=re.S,
)

for sobra in ("dojo_aba_aberta", "dojo_cursor_livre", "dojo_botoes", '"CONTROLE "'):
    if sobra in s:
        sys.exit(f"ERRO: ainda sobrou {sobra} em main.gd, patch não aplicado")
if "func dojo_acao" not in s or "draw_training_hud" not in s:
    sys.exit("ERRO: dojo_acao/draw_training_hud sumiram, patch não aplicado")
if s != orig:
    main.write_text(s, encoding="utf-8")
    print("main.gd: caixa CONTROLE removida")
else:
    print("main.gd: já estava sem a caixa, nada a fazer")

# 6) teste de regressão acompanha: caixa não volta, aba Dojo do ESC fica
teste = Path("ferramentas/testes/teste_hub_dojo_teclas.gd")
t = teste.read_text(encoding="utf-8")
torig = t
t = t.replace(
    '\tif main.contains("not dojo_cursor_livre and not card_open"): falhas.append("cursor livre do Dojo ainda trava Q/E/R/Shift")\n',
    '\tif main.contains("dojo_aba_aberta") or main.contains("dojo_cursor_livre") or main.contains("dojo_botoes"): falhas.append("caixa CONTROLE do Dojo voltou")\n'
    '\tif main.contains(\'"CONTROLE "\'): falhas.append("aba CONTROLE desenhada na tela do Dojo")\n',
)
t = t.replace(
    '\tif not main.contains("clique é do menu do Dojo, teclado segue lutando"): falhas.append("clique do menu do Dojo ainda dispara ataque básico")\n',
    "",
)
t = t.replace(
    '\tif not main.contains("dojo_cursor_livre = false") or not main.contains("tr_nocd = true"): falhas.append("Dojo não nasce com skills liberadas e sem recarga")\n',
    '\tif not main.contains("tr_nocd = true"): falhas.append("Dojo não nasce sem recarga")\n',
)
if t != torig:
    teste.write_text(t, encoding="utf-8")
    print("teste_hub_dojo_teclas.gd: regressão da caixa travada")
else:
    print("teste_hub_dojo_teclas.gd: já atualizado")
print("OK")
