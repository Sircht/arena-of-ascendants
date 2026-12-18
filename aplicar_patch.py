#!/usr/bin/env python3
"""Aplica a correcao da grade da selecao solo sobre a main atual.

Uso: python3 aplicar_patch.py <raiz-do-repo>
- interface/ui_select.gd: grade limitada a 2 fileiras visiveis com rolagem
  (rodinha, barra clicavel, auto-rolagem ao escolher), carta fora da area
  nao desenha nem clica, tecla 9 entra (Daiken e o nono).
- data/selecao_layout.json: colunas/linhas_visiveis da grade solo.
- data/balance.json: nome visivel Thalion->Boreas, Nyxar->Nocthar
  (IDs internos mag/dk intactos).
Idempotente: rodar de novo nao duplica.
"""
import json
import re
import sys
from pathlib import Path

raiz = Path(sys.argv[1] if len(sys.argv) > 1 else ".")


def trocar(texto, velho, novo, rotulo):
    if novo in texto:
        print("ja aplicado:", rotulo)
        return texto
    if velho not in texto:
        raise SystemExit("ANCORA NAO ACHADA (main mudou?): " + rotulo)
    print("aplicado:", rotulo)
    return texto.replace(velho, novo, 1)


# ---------------------------------------------------------------- ui_select.gd
p = raiz / "interface/ui_select.gd"
s = p.read_text(encoding="utf-8")

s = trocar(s,
    'static var filtro := ""   # função filtrada na grade ("" = todas), só visual',
    'static var filtro := ""   # função filtrada na grade ("" = todas), só visual\n'
    'static var grade_scroll := 0   # primeira fileira visivel da grade (rolagem por fileira)',
    "estado da rolagem")

s = trocar(s, '''# grade de cartas no centro: 4 por 2 (7 heróis + aleatório)
static func card_rect(g, i: int) -> Rect2:
\tvar gr: Dictionary = solo().get("grade", {})
\tvar cw := float(gr.get("largura_carta", 102))
\tvar ch := float(gr.get("altura_carta", 126))
\treturn Rect2(float(gr.get("x", 176)) + (i % 4) * (cw + float(gr.get("espaco_x", 8))),
\t\tfloat(gr.get("y", 112)) + (i / 4) * (ch + float(gr.get("espaco_y", 8))), cw, ch)''',
'''# grade de cartas no centro: area LIMITADA a 2 fileiras visiveis com rolagem.
# Com 9 herois + aleatorio sao 3 fileiras; sem limite a terceira invadia o
# painel COMO JOGAR (print do Christopher em 17/12/2026). Carta fora da
# area nao desenha e nao clica; rola com rodinha, barra ou ao escolher.
static func grade_cfg() -> Dictionary:
\treturn solo().get("grade", {})

static func grade_cols() -> int:
\treturn maxi(1, int(grade_cfg().get("colunas", 4)))

static func grade_linhas_vis() -> int:
\treturn maxi(1, int(grade_cfg().get("linhas_visiveis", 2)))

static func grade_linhas(g) -> int:
\treturn int(ceil(float(g.ORDER.size() + 1) / float(grade_cols())))

static func grade_max_scroll(g) -> int:
\treturn maxi(0, grade_linhas(g) - grade_linhas_vis())

# retangulo da area da grade na tela (o limite que nada pode passar)
static func grade_area(g) -> Rect2:
\tvar gr := grade_cfg()
\tvar cw := float(gr.get("largura_carta", 102))
\tvar ch := float(gr.get("altura_carta", 126))
\tvar larg := grade_cols() * cw + (grade_cols() - 1) * float(gr.get("espaco_x", 8))
\tvar alt := grade_linhas_vis() * ch + (grade_linhas_vis() - 1) * float(gr.get("espaco_y", 8))
\treturn Rect2(float(gr.get("x", 176)), float(gr.get("y", 112)), larg, alt)

static func card_rect(g, i: int) -> Rect2:
\tvar gr := grade_cfg()
\tvar cw := float(gr.get("largura_carta", 102))
\tvar ch := float(gr.get("altura_carta", 126))
\tvar cols := grade_cols()
\treturn Rect2(float(gr.get("x", 176)) + (i % cols) * (cw + float(gr.get("espaco_x", 8))),
\t\tfloat(gr.get("y", 112)) + (i / cols - grade_scroll) * (ch + float(gr.get("espaco_y", 8))), cw, ch)

# a carta i esta dentro da area visivel da grade agora?
static func card_na_area(g, i: int) -> bool:
\tvar linha := i / grade_cols()
\treturn linha >= grade_scroll and linha < grade_scroll + grade_linhas_vis()

static func grade_scrollbar_rect(g) -> Rect2:
\tvar a := grade_area(g)
\treturn Rect2(a.end.x + 6.0, a.position.y, 6.0, a.size.y)

static func grade_scrollbar_thumb(g) -> Rect2:
\tvar tr := grade_scrollbar_rect(g)
\tvar total := maxi(1, grade_linhas(g))
\tvar h := tr.size.y * float(grade_linhas_vis()) / float(total)
\tvar mx := grade_max_scroll(g)
\tvar y := tr.position.y + ((tr.size.y - h) * float(grade_scroll) / mx if mx > 0 else 0.0)
\treturn Rect2(tr.position.x, y, tr.size.x, h)

static func rolar_grade(g, d: int) -> void:
\tvar novo := clampi(grade_scroll + d, 0, grade_max_scroll(g))
\tif novo != grade_scroll:
\t\tgrade_scroll = novo
\t\tg.sfx.play("click", -8.0, 1.2)

# rodinha do mouse: em cima da grade rola a grade; fora dela troca de heroi
static func wheel(g, d: int, mp: Vector2) -> void:
\tif grade_area(g).grow(14.0).has_point(mp) and grade_max_scroll(g) > 0:
\t\trolar_grade(g, d)
\telse:
\t\tcycle(g, d)

# rola o minimo para o heroi escolhido aparecer inteiro na area
static func mostrar_escolhido(g) -> void:
\tvar i: int = g.ORDER.find(g.my_cls)
\tif i < 0:
\t\treturn
\tvar linha := i / grade_cols()
\tif linha < grade_scroll:
\t\tgrade_scroll = linha
\telif linha >= grade_scroll + grade_linhas_vis():
\t\tgrade_scroll = linha - grade_linhas_vis() + 1
\tgrade_scroll = clampi(grade_scroll, 0, grade_max_scroll(g))''',
    "grade limitada com rolagem")

s = trocar(s, '''static func choose(g, cls: String) -> void:
\tif g.sel_phase != "pick" or cls == g.my_cls:
\t\treturn
\tg.my_cls = cls''',
'''static func choose(g, cls: String) -> void:
\tif g.sel_phase != "pick" or cls == g.my_cls:
\t\treturn
\tg.my_cls = cls
\tmostrar_escolhido(g)''',
    "auto-rolagem ao escolher")

s = trocar(s, '''\tfor i in range(g.ORDER.size() + 1):
\t\tif card_rect(g, i).has_point(mp):''',
'''\tif grade_max_scroll(g) > 0 and grade_scrollbar_rect(g).grow_individual(6, 0, 6, 0).has_point(mp):
\t\tvar th := grade_scrollbar_thumb(g)
\t\tif mp.y < th.position.y:
\t\t\trolar_grade(g, -1)
\t\telif mp.y > th.end.y:
\t\t\trolar_grade(g, 1)
\tfor i in range(g.ORDER.size() + 1):
\t\tif card_na_area(g, i) and card_rect(g, i).has_point(mp):''',
    "clique so dentro da area e na barra")

s = trocar(s, "KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:",
             "KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:",
             "tecla 9 para o Daiken")

s = trocar(s, '"1-8 ou A/D: herói', '"1-9 ou A/D: herói · rodinha: rolar grade',
             "dica de teclas")

s = trocar(s, '''static func draw_roster(g, cls: String, mp: Vector2) -> void:
\tfor i in range(g.ORDER.size() + 1):''',
'''static func draw_roster(g, cls: String, mp: Vector2) -> void:
\tgrade_scroll = clampi(grade_scroll, 0, grade_max_scroll(g))
\tfor i in range(g.ORDER.size() + 1):
\t\tif not card_na_area(g, i):
\t\t\tcontinue   # fora da area limitada: nao desenha, nao invade o COMO JOGAR''',
    "desenho so dentro da area")

# barra de rolagem ao fim do draw_roster: ancora no retrato_carta seguinte
s = trocar(s, '''## Retrato da carta: recorte do rosto da arte da seleção''',
'''static func draw_grade_scrollbar(g, mp: Vector2) -> void:
\tif grade_max_scroll(g) <= 0:
\t\treturn
\tvar tr := grade_scrollbar_rect(g)
\tg.draw_rect(tr, Color(0.02, 0.05, 0.16, 0.85))
\tg.draw_rect(tr, Color(GOLD, 0.35), false, 1.0)
\tvar hov := tr.grow_individual(6, 0, 6, 0).has_point(mp)
\tg.draw_rect(grade_scrollbar_thumb(g), GOLD if hov else Color(0.55, 0.45, 0.32))
\tif grade_scroll > 0:
\t\tUI.text(g, "^", Vector2(tr.position.x - 4.0, tr.position.y - 4.0), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 14.0)
\tif grade_scroll < grade_max_scroll(g):
\t\tUI.text(g, "v", Vector2(tr.position.x - 4.0, tr.end.y + 12.0), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 14.0)


## Retrato da carta: recorte do rosto da arte da seleção''',
    "barra de rolagem desenhada")

s = trocar(s, "\tdraw_roster(g, cls, mp)\n",
             "\tdraw_roster(g, cls, mp)\n\tdraw_grade_scrollbar(g, mp)\n",
             "chamada da barra")

p.write_text(s, encoding="utf-8")

# ---------------------------------------------------------------- layout json
# (o arquivo tem virgula final que o Godot aceita e o json do Python nao:
#  edicao textual ancorada no bloco selecao_solo.grade)
p = raiz / "data/selecao_layout.json"
s = p.read_text(encoding="utf-8")
if '"linhas_visiveis"' in s:
    print("ja aplicado: layout grade")
else:
    ancora = '''    "grade": {
      "x": 176,
      "y": 112,'''
    if ancora not in s:
        raise SystemExit("ANCORA NAO ACHADA: selecao_solo.grade")
    s = s.replace(ancora, ancora + '''
      "colunas": 4,
      "linhas_visiveis": 2,''', 1)
    p.write_text(s, encoding="utf-8")
    print("aplicado: layout grade colunas/linhas_visiveis")

# ---------------------------------------------------------------- balance nomes
p = raiz / "data/balance.json"
s = p.read_text(encoding="utf-8")
for velho, novo in [('"heroi": "Thalion"', '"heroi": "Boreas"'),
                    ('"heroi": "Nyxar"', '"heroi": "Nocthar"')]:
    if velho in s:
        s = s.replace(velho, novo, 1)
        print("aplicado: nome visivel", novo)
    else:
        print("ja aplicado ou ausente:", novo)
p.write_text(s, encoding="utf-8")
print("OK")
