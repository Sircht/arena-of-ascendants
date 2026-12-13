#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
gerar_receitas.py — gera a documentação Unreal/Niagara + prompts de arte das 30 skills.

O QUE FAZ
  Lê a fonte única assets/vfx/skills/vfx_skills.json (30 skills) e escreve:
    docs/vfx/receitas_niagara.md   receita Niagara por skill (NS_<id>)
    docs/vfx/materiais_ue.md       materiais mestres + Material Instance por skill (MI_<id>)
    docs/vfx/prompts_chatgpt.md    prompt de flipbook por skill + texturas de apoio
    docs/vfx/handoff_codex.md      passo a passo para executar no Unreal quando ele existir

  Números que NÃO estão no vfx_skills.json (ex.: tempo de armar a armadilha, janela do Passo
  Sombrio) vêm de data/balance.json ou de constantes do código em herois/skills_<heroi>.gd e
  ficam marcados com a origem no documento.

COMO RODAR (na raiz do repositório)
  python3 ferramentas/vfx_skills/gerar_receitas.py
  python3 ferramentas/vfx_skills/gerar_receitas.py --checar   # só confere orçamento/cobertura

ONDE MUDAR
  - Receita de um tipo de efeito: função do arquétipo em ARQUETIPOS (ex.: _a_corte_arco).
  - Qual material mestre cada arquétipo usa: MESTRE_POR_ARQUETIPO (o script do Unreal
    ue_criar_materiais.py importa esta tabela daqui).
  - Escala do Unreal: 1 m = 100 cm (uu). Jogo: 24 px = 1 m.

NADA disto foi executado no Unreal: não há Unreal Engine neste ambiente.
"""
import json
import math
import os
import re
import sys

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ARQ_JSON = os.path.join(RAIZ, "assets", "vfx", "skills", "vfx_skills.json")
ARQ_BALANCE = os.path.join(RAIZ, "data", "balance.json")
DIR_DOCS = os.path.join(RAIZ, "docs", "vfx")

AVISO = (
    "> **RECEITA NÃO EXECUTADA.** Este documento foi escrito sem Unreal Engine: não existe UE neste "
    "ambiente nem no PC do dono (sem UnrealEditor, sem .uproject), não há Blender, nem acesso ao "
    "Google Drive ou ao ChatGPT. O Codex só existe como app desktop (sem CLI) e não atua no Unreal. "
    "Nada aqui foi aberto, compilado ou testado no editor. Gerado por "
    "`ferramentas/vfx_skills/gerar_receitas.py` a partir de `assets/vfx/skills/vfx_skills.json` "
    "(fonte única). Não edite à mão: mude o gerador e rode de novo."
)

# Material mestre por arquétipo (usado também por ue_criar_materiais.py)
MESTRE_POR_ARQUETIPO = {
    "corte_arco": "M_VFX_Aditivo", "onda_cone": "M_VFX_Aditivo", "escudo": "M_VFX_Aditivo",
    "impacto_salto": "M_VFX_Aditivo", "rastro_dash": "M_VFX_Aditivo",
    "projetil_flecha": "M_VFX_Aditivo", "projetil_perfurante": "M_VFX_Aditivo",
    "armadilha": "M_VFX_Translucido_Blend", "chuva_area": "M_VFX_Aditivo",
    "projetil_orbe": "M_VFX_Aditivo", "projetil_lanca": "M_VFX_Aditivo",
    "muro": "M_VFX_Translucido_Blend", "zona_area": "M_VFX_Aditivo", "blink": "M_VFX_Aditivo",
    "corrente": "M_VFX_Translucido_Blend", "portal_marca": "M_VFX_Translucido_Blend",
    "buraco_negro": "M_VFX_Translucido_Blend", "impacto_martelo": "M_VFX_Aditivo",
    "onda_anel": "M_VFX_Aditivo", "aura_rugido": "M_VFX_Aditivo",
    "transformacao": "M_VFX_Aditivo", "corte_x": "M_VFX_Aditivo", "marca_alvo": "M_VFX_Aditivo",
    "danca_laminas": "M_VFX_Aditivo",
}
# Intensidade de emissivo por slot (aditivo soma luz; ult brilha mais)
EMISSIVO_POR_SLOT = {"b": 2.0, "q": 3.0, "e": 2.5, "s": 2.5, "r": 4.0}

EFFECT_TYPE_POR_SLOT = {"b": "EFT_Arena_Basico", "q": "EFT_Arena_Skill", "e": "EFT_Arena_Skill",
                        "s": "EFT_Arena_Skill", "r": "EFT_Arena_Ult"}
SLOT_NOME = {"b": "básico (botão esquerdo)", "q": "Q", "e": "E", "r": "R (ultimate)", "s": "SHIFT"}


# ------------------------------------------------------------------ utilidades
def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def srgb_para_linear(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def hex_linear(h):
    return tuple(round(srgb_para_linear(c), 4) for c in hex_rgb(h))


def f2(x):
    return ("%.2f" % x).rstrip("0").rstrip(".") if abs(x - round(x)) > 1e-9 else "%d" % round(x)


def cm(px):
    """px do jogo -> cm do Unreal (24 px = 1 m = 100 cm)."""
    return px / 24.0 * 100.0


def m(px):
    return px / 24.0


class Ctx:
    """Números de uma skill já convertidos (px -> m/cm), com a origem de cada valor."""

    def __init__(self, s, ext):
        self.s = s
        self.id = s["id"]
        self.slot = s["slot"]
        self.arq = s["arquetipo"]
        self.b = s["balance"]
        self.ext = ext or {}
        self.fb = s["flipbook"]
        self.budget = int(s["orcamento_particulas"])
        self.c1, self.c2, self.c3 = s["cores"]
        b = self.b
        self.R = b.get("raio")
        self.Rf = b.get("raio_final")
        self.A = b.get("alcance")
        self.V = b.get("velocidade")
        self.arco = b.get("arco")
        self.notas = []          # números que vieram de fora do vfx_skills.json
        self.dur_visual = False  # True quando User.Duracao_s é só a vida visual (skill instantânea)
        self.atraso, self.dur = self._tempos()

    def nota(self, txt):
        self.notas.append(txt)

    def _tempos(self):
        b, e, i = self.b, self.ext, self.id
        atraso = b.get("atraso", 0.0)
        dur = b.get("duracao")
        if i == "war_r":
            atraso = 0.5
            self.nota("Atraso 0,5 s do Quebra-Terra é constante do código (`herois/skills_war.gd`, `add_area(... \"delay\": 0.5)`), não está no balance.")
        if i == "war_e":
            dur = e.get("duracao_max", 2.2)
            self.nota("Duração máx. da guarda %s s e janela de parry %s s vêm de `data/balance.json` (`duracao_max`, `janela_parry`)." % (f2(dur), f2(e.get("janela_parry", 0.25))))
        if i == "arc_e":
            atraso = e.get("armar", 0.75)
            dur = e.get("prende", 1.0)
            self.nota("Armar %s s, raio do gatilho %s px e prender %s s vêm de `data/balance.json` (`armar`, `raio_gatilho`, `prende`)." % (f2(atraso), f2(e.get("raio_gatilho", 50)), f2(dur)))
        if i == "dk_e":
            dur = e.get("janela", 4.0)
            self.nota("Janela de %s s para reativar vem de `data/balance.json` (`janela`); explosão com atraso 0,12 s é constante do código (`herois/skills_dk.gd`)." % f2(dur))
        if i == "ves_e":
            pass
        if i == "ves_s":
            dur = e.get("invis_duracao", 1.5)
            self.nota("Invisibilidade %s s e distância %s px vêm de `data/balance.json` (`invis_duracao`, `distancia`)." % (f2(dur), f2(e.get("distancia", 120))))
        if i == "mag_s":
            self.nota("Distância do blink %s px vem de `data/balance.json` (`distancia`)." % f2(e.get("distancia", 132)))
        if i == "mag_e":
            self.nota("%d blocos espaçados 26 px vêm de `data/balance.json` (`blocos`) e do código (`herois/skills_mag.gd`)." % int(e.get("blocos", 4)))
        if i == "brom_e":
            pass
        if i == "ves_q":
            atraso = 0.06
            self.nota("Cortes em 0,06 s e 0,20 s após o clique são constantes do código (`herois/skills_ves.gd`, `agendar`).")
        if i == "ves_b":
            self.nota("Giro (3º golpe) usa `raio_final` = %s px." % f2(b.get("raio_final", 52)))
        if i == "ves_r":
            self.nota("Cortes em atraso+0,05 / +0,27 / +0,49 s e retorno em atraso+0,75 s são constantes do código (`herois/skills_ves.gd`).")
        if i == "dk_s":
            self.nota("Rastro: 3 áreas de raio 28 px por 1,6 s, a 30/80/130 px do início (código `herois/skills_dk.gd`).")
        if i == "arc_s":
            t = e.get("tiro", {})
            self.nota("A flecha do Rolamento usa `tiro` de `data/balance.json`: velocidade %s px/s, alcance %s px." % (f2(t.get("velocidade", 760)), f2(t.get("alcance", 420))))
        if i in ("arc_b",):
            self.nota("Tiro carregado: velocidade %s px/s, raio %s px (`data/balance.json`, `velocidade_carregado`, `raio_carregado`)." % (f2(e.get("velocidade_carregado", 1300)), f2(e.get("raio_carregado", 6))))
        if dur is None:
            if self.V and self.A:
                dur = self.A / self.V          # tempo de voo do projétil
            elif self.arq in ("corte_arco", "corte_x", "impacto_martelo"):
                dur = 0.22                     # vida do slash em mundo/fx.gd
            else:
                dur = self.flip_dur()           # skill instantânea: vida visual do flipbook
                self.dur_visual = True
        return float(atraso), float(dur)

    # números úteis
    def flip_dur(self):
        return self.fb["quadros"] / float(self.fb["fps"])

    def quadro_cm(self):
        return cm(self.fb["quadro_w"]), cm(self.fb["quadro_h"])


# ------------------------------------------------------------------ emissores
def E(nome, fase, **k):
    d = dict(nome=nome, fase=fase, sim="CPU", modo="burst", peso=1.0, n=None, vida=(0.3, 0.5),
             cor="principal", tam="", vel="—", drag=None, curl=None, cor_vida="", tam_vida="",
             subuv=False, render="", low=True, obs="")
    d.update(k)
    return d


def flipbook(c, fase, tam_cm, render, vida=None, obs="", nome="Flipbook principal"):
    fb = c.fb
    if fb["loop"]:
        a, z = fb["quadros_loop"]
        modo = ("intro 0..%d, depois loop %d..%d até o fim da fase" % (a - 1, a, z)) if a > 0 else ("loop 0..%d" % z)
    else:
        modo = "linear 0..%d, sem loop" % (fb["quadros"] - 1)
    if vida is None:
        vida = c.flip_dur()
    return E(nome, fase, modo="unico", n=1, vida=(vida, vida), cor="branco × User.Cor (tinta na MI)",
             tam="Sprite Size = %s × %s cm" % (f2(tam_cm[0]), f2(tam_cm[1])), subuv=True,
             sub_modo=modo, render=render, cor_vida="alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%",
             tam_vida="constante 1,0 (o flipbook já anima)", obs=obs, material="MI_%s" % c.id)


R_CHAO = "Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth"
R_CAM = "Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)"
R_VEL = "Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned"
R_RIB = "Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)"
R_RIB_CORRENTE = "Ribbon Renderer, Facing = Screen, UV0 = Tiled by Distance (Tile Over Length em cm = largura do elo × 2), Tessellation off"


def malha(nome, fase, sm, escala, vida, **k):
    k.setdefault("modo", "malha")
    k.setdefault("n", 1)
    escala = re.sub(r"(\d),(\d)", r"\1.\2", escala)   # números de campo do Unreal usam ponto
    k.setdefault("material", "MI_VFX_Malha_Aditiva")
    return E(nome, fase, vida=(vida, vida), tam="Mesh Scale %s" % escala,
             render="Mesh Renderer, mesh %s, Facing = Default (sem billboard)" % sm, malha=sm, **k)


def telegraph_chao(c, raio_px, nome="Telegraph no chão", sm="SM_vfx_quad_chao", obs=""):
    d = 2 * cm(raio_px) / 100.0
    return malha(nome, "telegraph", sm, "(%s, %s, 1) — diâmetro %s m (malha de 1 m)" % (f2(d), f2(d), f2(d * 1.0)),
                 max(c.atraso, 0.05), cor="principal (preenchimento) + núcleo (borda)", material="MI_%s_Chao" % c.id,
                 cor_vida="preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida",
                 tam_vida="1,0 constante (área real do golpe, não animar o tamanho)",
                 obs="Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. " + obs)


# ---------- arquétipos ----------
def _a_corte_arco(c):
    rf = c.Rf or c.R
    ex = []
    ex.append(flipbook(c, "cast", (2 * cm(rf), 2 * cm(rf)), R_CHAO,
                       obs="Posição = dono + User.Direcao × %s cm. Espelhar (UV flip) a cada golpe alternado." % f2(cm(c.R) * 0.55)))
    ex.append(E("Arco do corte (ribbon)", "cast", peso=3, vida=(0.12, 0.2), cor="principal→secundária ao longo do ribbon",
                tam="Ribbon Width %s cm" % f2(cm(c.R) * 0.3),
                vel="sem velocidade: Shape Location = Ring, raio %s cm (User.Raio_m×80), arco %s° centrado em User.Direcao; Ribbon Link Order = ângulo normalizado" % (f2(cm(c.R) * 0.8), f2(c.arco)),
                cor_vida="alpha 1 (0%) → 0,8 (40%) → 0 (100%)", tam_vida="largura 1,0 → 0,3", render=R_RIB))
    ex.append(E("Faíscas", "cast", peso=4, vida=(0.15, 0.3), cor="núcleo→principal",
                tam="Sprite Size 6–10 cm (pixel quadrado)",
                vel="Add Velocity in Cone: eixo User.Direcao, ângulo %s°, %s–%s cm/s" % (f2(c.arco / 2), f2(cm(c.R) * 3), f2(cm(c.R) * 5)),
                drag=4.0, cor_vida="1,0 → 1,0 (50%) → 0 (100%)", tam_vida="1,0 → 0,4", render=R_VEL))
    ex.append(malha("Anel do golpe final", "fim", "SM_vfx_anel", "0,2 → %s (raio %s m)" % (f2(cm(rf) / 100), f2(m(rf))), 0.25,
                    cor="núcleo", cor_vida="alpha 1 → 0 linear", tam_vida="Scale Mesh Size 0,2 → 1,0 (ease-out)",
                    obs="Só no último golpe do combo (User.GolpeFinal = 1).", low=False))
    ex.append(E("Poeira do golpe final", "fim", peso=2, vida=(0.3, 0.5), cor="secundária a 40% alpha",
                tam="Sprite Size 20–35 cm", vel="Add Velocity from Point, %s–%s cm/s, no plano do chão" % (f2(cm(rf) * 2), f2(cm(rf) * 3)),
                drag=5.0, curl=(150, 0.02), cor_vida="0 → 0,5 (10%) → 0 (100%)", tam_vida="0,6 → 1,4", render=R_CAM, low=False))
    return ex


def _a_onda_cone(c):
    ex = [malha("Telegraph de cone", "telegraph", "SM_vfx_quad_chao",
                "(%s, %s, 1) — quadrado de lado 2×raio = %s m; cone de %s° recortado no material (MI Arco_graus = %s)" % (f2(2 * cm(c.R) / 100), f2(2 * cm(c.R) / 100), f2(2 * m(c.R)), f2(c.arco), f2(c.arco)),
                max(c.atraso, 0.05), cor="principal (preenchimento) + núcleo (borda)", material="MI_%s_Chao" % c.id,
                cor_vida="preenchimento 0,18 pulsando; borda 0,9; Progresso 0→1 (enche do dono até a borda)",
                tam_vida="1,0", obs="Vida = User.Atraso_s. Pivô no dono; gire a malha (Mesh Orientation) para o +U do UV apontar para User.Direcao. SM_vfx_cone_telegraph do pacote tem 90° fixos e não cobre %s°: use-o só se o arco for ≤ 90° (com RaioPeloV = true)." % f2(c.arco))]
    ex.append(flipbook(c, "impacto", (cm(c.R) * 1.9, cm(c.R) * 1.9 * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CHAO,
                       obs="Spawn em t = User.Atraso_s. Âncora no dono, deslocado User.Direcao × %s cm." % f2(cm(c.R) * 0.5)))
    ex.append(E("Poeira em cone", "impacto", peso=5, vida=(0.4, 0.7), cor="secundária→principal a 50% alpha",
                tam="Sprite Size 25–45 cm",
                vel="Add Velocity in Cone: eixo User.Direcao, ângulo %s°, %s–%s cm/s (chega na borda em ~0,4 s)" % (f2(c.arco / 2), f2(cm(c.R) / 0.6), f2(cm(c.R) / 0.4)),
                drag=3.0, curl=(200, 0.015), cor_vida="0 → 0,6 (10%) → 0,3 (60%) → 0", tam_vida="0,5 → 1,5", render=R_CAM))
    ex.append(malha("Estilhaços de chão", "impacto", "SM_vfx_estilhaco", "0.3–0.55 aleatório (estilhaço de 0,3 m → 9–16 cm)", 0.6, modo="burst", n=None, peso=2,
                    vel="cone para cima (Z) + User.Direcao, 300–600 cm/s; Gravity Force -980 cm/s²; Mesh Rotation Rate 360–720°/s",
                    cor="secundária", cor_vida="1 até 70%, → 0", tam_vida="1,0 → 0,6"))
    ex.append(E("Frente de onda", "impacto", n=1, vida=(0.35, 0.35), cor="núcleo",
                tam="Sprite Size %s × 30 cm (faixa)" % f2(cm(c.R) * 0.8),
                vel="Add Velocity linear User.Direcao × %s cm/s" % f2(cm(c.R) / 0.35),
                cor_vida="1 → 0 linear", tam_vida="X 0,4 → 1,2", render=R_CHAO, low=False))
    return ex


def _a_escudo(c):
    w, h = cm(96), cm(96)
    ex = [flipbook(c, "loop", (w, h), R_CAM, vida=c.dur,
                   obs="Segue o dono (Local Space). Vida = User.Duracao_s (= tempo segurando, máx. %s s). Ao soltar: Kill + quadros 6–7 em emissor de saída (opcional)." % f2(c.dur))]
    ex.append(E("Clarão do parry", "cast", peso=3, vida=(0.1, 0.25), cor="núcleo",
                tam="Sprite Size 10–18 cm", vel="Add Velocity from Point 400–700 cm/s, esfera achatada (Z×0,3)",
                drag=6.0, cor_vida="1 → 0 em 0,25 s (= janela de parry)", tam_vida="1,0 → 0,2", render=R_VEL))
    ex.append(E("Runas orbitando", "loop", modo="rate", peso=3, vida=(0.4, 0.6), cor="principal",
                tam="Sprite Size 8–12 cm", vel="Shape Location Cylinder raio %s cm altura 120 cm; Vortex Velocity 180°/s em Z" % f2(cm(40)),
                cor_vida="0 → 1 (20%) → 0", tam_vida="1,0", render=R_CAM))
    ex.append(malha("Anel no chão", "loop", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(40) / 100), f2(cm(40) / 100)), c.dur,
                    cor="secundária a 60% alpha", cor_vida="0,6 pulsando ±0,2 a 3 Hz", tam_vida="1,0"))
    ex.append(E("Faíscas de bloqueio", "evento", peso=2, vida=(0.1, 0.2), cor="núcleo→principal",
                tam="Sprite Size 6 cm", vel="Add Velocity in Cone ângulo 50°, oposto ao golpe recebido, 500–800 cm/s",
                drag=5.0, cor_vida="1 → 0", tam_vida="1 → 0,5", render=R_VEL,
                obs="Disparado pelo jogo a cada golpe bloqueado (User.Bloqueou como trigger, ou sistema filho NS_%s_Bloqueio)." % c.id))
    return ex


def _a_impacto_salto(c):
    ex = [telegraph_chao(c, c.R, obs="Desenhar no ponto de pouso (até %s m)." % f2(m(c.A)))]
    ex.append(E("Rastro do salto", "telegraph", modo="rate", peso=1, vida=(0.15, 0.25), cor="principal",
                tam="Ribbon Width 40 cm", vel="preso ao dono (Local Space off)", cor_vida="1 → 0", tam_vida="1 → 0,2", render=R_RIB))
    ex.append(flipbook(c, "impacto", (cm(c.R) * 2.6, cm(c.R) * 2.6 * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CAM,
                       obs="Spawn em t = User.Atraso_s no ponto de pouso, pivô embaixo."))
    ex.append(malha("Anéis de choque", "impacto", "SM_vfx_anel", "0,2 → %s (raio %s m)" % (f2(cm(c.R) / 100), f2(m(c.R))), 0.3,
                    modo="burst", n=2, cor="núcleo (1º) / principal (2º, +0,06 s)", cor_vida="1 → 0", tam_vida="0,2 → 1,0 ease-out"))
    ex.append(malha("Estilhaços", "impacto", "SM_vfx_estilhaco", "0.35–0.7", 0.8, modo="burst", n=None, peso=3,
                    vel="Add Velocity from Point 300–700 cm/s + Z 400–700; Gravity -980; Rotation Rate 360–900°/s",
                    cor="secundária", cor_vida="1 até 75%, → 0", tam_vida="1 → 0,5"))
    ex.append(E("Poeira radial", "impacto", peso=4, vida=(0.5, 0.8), cor="secundária a 45% alpha",
                tam="Sprite Size 35–60 cm", vel="Shape Location Ring raio %s cm; Add Velocity from Point 200–400 cm/s (plano XY)" % f2(cm(c.R) * 0.3),
                drag=3.0, curl=(200, 0.012), cor_vida="0 → 0,5 (10%) → 0", tam_vida="0,6 → 1,6", render=R_CAM))
    ex.append(E("Brasas", "impacto", peso=2, vida=(0.4, 0.7), cor="núcleo→principal",
                tam="Sprite Size 5–8 cm", vel="Z 300–600 cm/s, espalhamento 250 cm/s", drag=1.5, curl=(300, 0.03),
                cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL, low=False))
    ex.append(malha("Clarão vertical", "impacto", "SM_vfx_coluna", "(%s, %s, 1) — Ø %s m × 2 m de altura" % (f2(cm(c.R) / 100), f2(cm(c.R) / 100), f2(m(c.R))), 0.15,
                    cor="núcleo", cor_vida="1 → 0", tam_vida="Z 0,5 → 1,2", low=False))
    return ex


def _a_rastro_dash(c):
    dist = (c.V or 0) * (c.dur or 0)
    ex = [flipbook(c, "cast", (cm(c.fb["quadro_w"]), cm(c.fb["quadro_h"])), R_CHAO,
                   obs="Na origem do dash, alinhado a User.Direcao (borda de ataque para a frente).")]
    ex.append(E("Rastro (ribbon)", "rastro", modo="por_unidade", peso=2, vida=(0.2, 0.3), cor="principal→secundária",
                tam="Ribbon Width 60 cm", vel="preso ao dono; Spawn Per Unit (espaçamento calculado)",
                cor_vida="1 → 0", tam_vida="1 → 0,2", render=R_RIB, dist=dist))
    ex.append(E("Linhas de velocidade", "rastro", modo="por_unidade", peso=3, vida=(0.1, 0.18), cor="núcleo",
                tam="Sprite Size 4 × 30 cm", vel="Add Velocity −User.Direcao × 200 cm/s, offset aleatório ±30 cm lateral",
                cor_vida="1 → 0", tam_vida="Y 1 → 0,3", render=R_VEL, dist=dist))
    ex.append(E("Poeira início/fim", "cast", peso=3, vida=(0.3, 0.5), cor="secundária a 40% alpha",
                tam="Sprite Size 20–35 cm", vel="Add Velocity in Cone eixo −User.Direcao, 60°, 100–250 cm/s",
                drag=4.0, curl=(120, 0.02), cor_vida="0 → 0,45 (15%) → 0", tam_vida="0,6 → 1,3", render=R_CAM))
    if c.id == "dk_s":
        ex.append(malha("Névoa que lentifica (chão)", "persiste", "SM_vfx_quad_chao", "3 × (%s, %s, 1) a 30/80/130 px" % (f2(2 * cm(28) / 100), f2(2 * cm(28) / 100)),
                        1.6, modo="burst", n=3, cor="secundária a 35% alpha + borda principal", material="MI_%s_Chao" % c.id,
                        cor_vida="0 → 0,35 (10%) → 0,35 (85%) → 0", tam_vida="0,8 → 1,0",
                        obs="Área real de dano/lentidão (raio 28 px, 1,6 s, do código)."))
        ex.append(E("Fumaça da névoa", "persiste", modo="rate", peso=2, vida=(0.6, 0.9), cor="secundária→principal a 30%",
                    tam="Sprite Size 30–50 cm", vel="Shape Location Box ao longo do rastro; Z 20–50 cm/s",
                    curl=(80, 0.01), cor_vida="0 → 0,3 → 0", tam_vida="0,7 → 1,4", render=R_CAM, low=False))
    if c.id == "arc_s":
        ex.append(E("Flecha do rolamento", "fim", modo="unico", n=1, peso=0, vida=(0.55, 0.55), cor="—",
                    tam="—", vel="—", render="Sem renderer: dispara o sistema NS_arc_b (mesma flecha do básico) no fim do rolamento",
                    obs="Tempo de voo = 420/760 ≈ 0,55 s (tiro do balance)."))
    return ex


def _a_projetil(c, cabeca_tam, rib_w, cauda_vida, extra_head=""):
    ex = [flipbook(c, "rastro", cabeca_tam, R_VEL, vida=c.dur,
                   obs="Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. " + extra_head)]
    ex.append(E("Cauda (ribbon)", "rastro", modo="rate", peso=3, vida=cauda_vida, cor="principal→secundária",
                tam="Ribbon Width %s cm" % f2(rib_w), vel="Local Space off (fica no mundo); Spawn Rate fixo",
                cor_vida="1 → 0", tam_vida="1 → 0", render=R_RIB))
    ex.append(E("Brilhos da cauda", "rastro", modo="rate", peso=2, vida=(0.15, 0.3), cor="núcleo",
                tam="Sprite Size 5–8 cm", vel="Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio %s cm" % f2(rib_w * 0.5),
                drag=2.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_CAM, low=False))
    ex.append(E("Disparo (boca)", "cast", peso=2, vida=(0.1, 0.2), cor="núcleo→principal",
                tam="Sprite Size 6–10 cm", vel="Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s",
                drag=5.0, cor_vida="1 → 0", tam_vida="1 → 0,4", render=R_VEL))
    ex.append(E("Impacto", "evento", peso=3, vida=(0.15, 0.3), cor="núcleo→principal",
                tam="Sprite Size 6–12 cm", vel="Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)",
                drag=4.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL,
                obs="Sistema filho NS_%s_Impacto disparado pelo jogo no acerto/fim do alcance." % c.id))
    return ex


def _a_projetil_flecha(c):
    ex = _a_projetil(c, (cm(c.fb["quadro_w"]) * 0.5, cm(c.fb["quadro_h"]) * 0.5), cm(c.R * 2.5), (0.08, 0.12),
                     "User.Carga (0–1) escala o tamanho 1,0→1,5 e a cor para o núcleo (tiro carregado).")
    ex.append(E("Brilho de carga", "telegraph", modo="rate", peso=1, vida=(0.2, 0.3), cor="principal",
                tam="Sprite Size 6–10 cm", vel="In-Sphere raio 30 cm em volta da mão; Point Attraction 400 cm/s² para a mão",
                cor_vida="0 → 1 → 0", tam_vida="1 → 0,3", render=R_CAM, low=False,
                obs="Só enquanto segura (User.Carga > 0)."))
    return ex


def _a_projetil_perfurante(c):
    ex = _a_projetil(c, (cm(c.fb["quadro_w"]) * 0.6, cm(c.fb["quadro_h"]) * 0.6), cm(c.R * 3), (0.15, 0.22),
                     "Não morre no acerto: atravessa todos.")
    ex.append(E("Faíscas de perfuração", "evento", peso=2, vida=(0.12, 0.2), cor="núcleo",
                tam="Sprite Size 5–8 cm", vel="Add Velocity in Cone eixo User.Direcao, 25°, 600–900 cm/s",
                drag=3.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL,
                obs="Por inimigo atravessado (trigger do jogo, sem matar o sistema)."))
    ex.append(E("Corte de disparo", "cast", modo="unico", n=1, peso=0, vida=(0.18, 0.18), cor="principal",
                tam="Sprite Size %s × 60 cm" % f2(cm(34) * 2), vel="—", cor_vida="1 → 0", tam_vida="X 0,6 → 1,0", render=R_CHAO,
                obs="Equivale ao fx.slash de 34 px do código."))
    return ex


def _a_projetil_orbe(c):
    ex = _a_projetil(c, (cm(c.R * 2.5), cm(c.R * 2.5)), cm(c.R * 1.6), (0.15, 0.25),
                     "Teleguiado em dk_b: o ribbon curva sozinho porque segue a posição." if c.id == "dk_b" else "")
    ex.append(E("Fagulhas orbitando", "rastro", modo="rate", peso=2, vida=(0.25, 0.4), cor="principal",
                tam="Sprite Size 5–8 cm", vel="Shape Location Torus raio %s cm (Local Space); Vortex Velocity 540°/s" % f2(cm(c.R)),
                curl=(100, 0.05), cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_CAM, low=False))
    return ex


def _a_projetil_lanca(c):
    ex = _a_projetil(c, (cm(c.fb["quadro_w"]) * 0.45, cm(c.fb["quadro_h"]) * 0.45), cm(c.R * 1.8), (0.25, 0.4),
                     "Lenta: a cauda deve ser longa e ficar ~0,4 s no chão.")
    ex.append(malha("Cristais no impacto", "evento", "SM_vfx_estilhaco", "0.35–0.75", 0.7, modo="burst", n=None, peso=2,
                    vel="Add Velocity from Point 200–500 cm/s + Z 200–400; Gravity -980; Rotation Rate 180–540°/s",
                    cor="núcleo→principal", cor_vida="1 até 70%, → 0", tam_vida="1 → 0,6",
                    obs="No NS_%s_Impacto (substitui explosao_gelo de 130 px do código)." % c.id))
    return ex


def _a_armadilha(c):
    rg = c.ext.get("raio_gatilho", 50.0)
    ex = [malha("Marcação de colocação", "cast", "SM_vfx_anel", "0,3 → %s" % f2(cm(24) / 100), 0.3, cor="principal",
                cor_vida="1 → 0", tam_vida="0,3 → 1,0", obs="Equivale ao fx.ring de 24 px do código.")]
    ex.append(flipbook(c, "cast", (cm(c.fb["quadro_w"]), cm(c.fb["quadro_h"])), R_CHAO, vida=999,
                       obs="Quadros 0–3 = armando (User.Atraso_s = %s s), loop 4–7 = armada até disparar. Vida infinita; morre por trigger do jogo." % f2(c.atraso)))
    ex.append(malha("Raio do gatilho (baixa opacidade)", "armada", "SM_vfx_quad_chao",
                    "(%s, %s, 1) — raio %s m" % (f2(2 * cm(rg) / 100), f2(2 * cm(rg) / 100), f2(m(rg))), 999,
                    cor="principal 12% + borda secundária 60%", material="MI_%s_Chao" % c.id,
                    cor_vida="aparece só depois de armada (t ≥ User.Atraso_s); para o inimigo deve ser discreto",
                    tam_vida="1,0"))
    ex.append(malha("Espinhos ao disparar", "evento", "SM_vfx_estilhaco", "0.4–0.8 (alongado em Z)", 0.35, modo="burst", n=None, peso=4,
                    vel="Shape Location Disc raio %s cm; Z 500–800 cm/s; Gravity -1600" % f2(cm(rg) * 0.6), cor="secundária→principal",
                    cor_vida="1 até 80%, → 0", tam_vida="Z 0,2 → 1,0 em 0,08 s"))
    ex.append(E("Vinhas prendendo", "evento", modo="rate", peso=3, vida=(0.4, 0.6), cor="secundária",
                tam="Sprite Size 10–16 cm", vel="Shape Location Ring raio 30 cm em volta do alvo; Z 40–80 cm/s",
                curl=(60, 0.04), cor_vida="0 → 0,9 → 0", tam_vida="0,5 → 1,0", render=R_CAM,
                obs="Dura User.Duracao_s = %s s (prender)." % f2(c.dur)))
    return ex


def _a_chuva_area(c):
    ex = [telegraph_chao(c, c.R)]
    ex.append(flipbook(c, "loop", (2 * cm(c.R), 2 * cm(c.R)), R_CHAO, vida=c.dur,
                       obs="Spawn em t = User.Atraso_s; vida = User.Duracao_s; intro 0–1 e loop 2–7."))
    ex.append(malha("Flechas caindo", "loop", "SM_vfx_faixa", "(0.5, 0.3, 1) — 50 × 7,5 cm, Mesh Orientation = Velocity", 0.35, modo="rate", n=None, peso=4,
                    vel="Shape Location Cylinder raio %s cm, altura +600 cm; Velocity Z −1800 cm/s (inclinada 10° p/ câmera 50°)" % f2(cm(c.R)),
                    cor="principal com ponta núcleo", cor_vida="1 → 1 → 0 no último 10%", tam_vida="1,0",
                    obs="Kill Particles ao tocar Z=0 (Kill Volume/Collision plano) e gerar evento Location para 'Poeira de cravada'."))
    ex.append(E("Poeira de cravada", "loop", modo="rate", peso=4, vida=(0.2, 0.35), cor="secundária a 50%",
                tam="Sprite Size 12–20 cm", vel="Location Event da flecha; Add Velocity from Point 80–160 cm/s",
                drag=4.0, cor_vida="0,6 → 0", tam_vida="0,6 → 1,3", render=R_CAM, low=False))
    ex.append(malha("Borda viva da área", "loop", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(c.R) / 100), f2(cm(c.R) / 100)), c.dur,
                    cor="núcleo 70%", cor_vida="0,7 pulsando ±0,15 a 2 Hz (tick %s s)" % f2(c.ext.get("tick", 0.5)), tam_vida="1,0",
                    obs="Mantém a área legível durante o dano (raio real)."))
    return ex


def _a_muro(c):
    n = int(c.ext.get("blocos", 4))
    larg = n * 26 + 50
    ex = [malha("Telegraph da muralha", "cast", "SM_vfx_faixa", "(%s, %s, 1) — %d blocos × 26 px de largura, profundidade 30 px (faixa de 1 × 0,25 m)" % (f2(cm(n * 26 + 4) / 100), f2(cm(30) / 100 / 0.25), n), 0.2,
                cor="principal 25% + borda núcleo", material="MI_%s_Chao" % c.id, cor_vida="0 → 0,8 → 0 em 0,2 s", tam_vida="1,0",
                obs="Perpendicular a User.Direcao, centrado no cursor (até %s m)." % f2(m(c.A)))]
    ex.append(flipbook(c, "cast", (cm(larg), cm(larg) * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CAM,
                       obs="muro_gelo_surge: largura %d px = blocos×26+50 (código), pivô embaixo." % larg))
    ex.append(malha("Blocos de gelo", "loop", "SM_vfx_coluna", "(%s, %s, 0.8) cada (Ø 30 px, 1,6 m de altura), centros espaçados %s cm" % (f2(cm(30) / 100), f2(cm(30) / 100), f2(cm(26))), c.dur,
                    modo="burst", n=n, cor="principal (corpo) com fresnel núcleo", cor_vida="alpha 0,85 fixo; últimos 0,3 s piscam",
                    tam_vida="Z 0 → 1 em 0,15 s (surge), 1 até o fim", material="MI_VFX_Malha_Translucida",
                    obs="Vida = User.Duracao_s; o jogo mata o bloco quebrado (User.BlocoQuebrado → Kill por índice)."))
    ex.append(E("Névoa fria", "loop", modo="rate", peso=3, vida=(0.8, 1.2), cor="núcleo 25%",
                tam="Sprite Size 30–50 cm", vel="Shape Location Box %s × 40 × 20 cm; Z 10–30 cm/s" % f2(cm(larg)),
                curl=(60, 0.01), drag=1.0, cor_vida="0 → 0,25 → 0", tam_vida="0,8 → 1,5", render=R_CAM, low=False))
    ex.append(malha("Quebra (estilhaços)", "fim", "SM_vfx_estilhaco", "0.3–0.6", 0.6, modo="burst", n=None, peso=4,
                    vel="por bloco: Add Velocity from Point 200–450 cm/s + Z 200–400; Gravity -980", cor="núcleo→principal",
                    cor_vida="1 até 70%, → 0", tam_vida="1 → 0,5", obs="No fim da duração ou quando o bloco quebra."))
    return ex


def _a_zona_area(c):
    ex = [telegraph_chao(c, c.R, obs="Também toca o flipbook anel_gelo (2,2×raio) a partir de 0,6×atraso, como no código.")]
    ex.append(flipbook(c, "loop", (2.2 * cm(c.R), 2.2 * cm(c.R) * 0.55), R_CHAO, vida=c.dur,
                       obs="Squash 0,55 no código = chão visto a 50°; no Unreal o próprio ângulo da câmera faz isso, então use 2,2×raio nos dois eixos se o renderer for deitado no chão."))
    ex.append(E("Flocos", "loop", modo="rate", peso=4, vida=(0.8, 1.2), cor="núcleo",
                tam="Sprite Size 5–9 cm", vel="Shape Location Cylinder raio %s cm altura 200 cm; Z −60 a −120 cm/s" % f2(cm(c.R)),
                curl=(120, 0.02), cor_vida="0 → 1 (15%) → 0", tam_vida="1,0", render=R_CAM))
    ex.append(E("Névoa gelada", "loop", modo="rate", peso=3, vida=(1.0, 1.5), cor="principal 25%",
                tam="Sprite Size 60–100 cm", vel="Shape Location Disc raio %s cm; Vortex Velocity 30°/s" % f2(cm(c.R) * 0.9),
                curl=(80, 0.008), drag=1.0, cor_vida="0 → 0,25 → 0", tam_vida="0,8 → 1,3", render=R_CHAO, low=False))
    ex.append(malha("Borda viva da zona", "loop", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(c.R) / 100), f2(cm(c.R) / 100)), c.dur,
                    cor="núcleo 80%", cor_vida="0,8 pulsando ±0,15 a 5 Hz (tick %s s)" % f2(c.ext.get("tick", 0.2)), tam_vida="1,0"))
    ex.append(E("Cristais subindo (impacto)", "impacto", peso=2, vida=(0.3, 0.5), cor="núcleo→principal",
                tam="Sprite Size 8–14 cm", vel="Shape Location Ring raio %s cm; Z 300–500 cm/s" % f2(cm(c.R)),
                drag=3.0, cor_vida="1 → 0", tam_vida="1 → 0,4", render=R_VEL))
    return ex


def _a_blink(c):
    dist = c.ext.get("distancia", c.A or 120.0)
    ex = [flipbook(c, "cast", (cm(c.fb["quadro_w"]), cm(c.fb["quadro_h"])), R_CAM,
                   obs="Toca na ORIGEM (pivô embaixo). Uma 2ª instância (mesmo emissor, Spawn Burst com offset User.Destino) toca no destino.")]
    ex.append(E("Explosão na origem", "cast", peso=3, vida=(0.25, 0.4), cor="principal→secundária",
                tam="Sprite Size 6–12 cm", vel="Add Velocity from Point 300–500 cm/s, esfera",
                drag=4.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL))
    ex.append(E("Implosão no destino", "cast", peso=3, vida=(0.2, 0.3), cor="núcleo→principal",
                tam="Sprite Size 6–10 cm", vel="Shape Location Sphere raio 80 cm em User.Destino; Point Attraction 1500 cm/s² para o centro",
                cor_vida="0 → 1 → 0", tam_vida="1 → 0,2", render=R_VEL))
    ex.append(E("Linha do salto (ribbon)", "cast", modo="unico", n=8, peso=0, vida=(0.15, 0.15), cor="núcleo",
                tam="Ribbon Width 25 cm", vel="8 partículas em linha de User.Origem até User.Destino (%s m)" % f2(m(dist)),
                cor_vida="1 → 0", tam_vida="1 → 0", render=R_RIB))
    if c.id == "ves_s":
        ex.append(E("Fumaça de invisibilidade", "loop", modo="rate", peso=2, vida=(0.4, 0.6), cor="secundária 25%",
                    tam="Sprite Size 20–35 cm", vel="preso ao dono; In-Sphere 30 cm; Z 20–40 cm/s", curl=(60, 0.03),
                    cor_vida="0 → 0,25 → 0", tam_vida="0,7 → 1,2", render=R_CAM, low=False,
                    obs="Durante User.Duracao_s = %s s (invisível). Só o próprio jogador/aliados veem (o jogo decide a visibilidade)." % f2(c.dur)))
    return ex


def _a_corrente(c):
    ex = [flipbook(c, "rastro", (cm(c.fb["quadro_w"]) * 0.6, cm(c.fb["quadro_h"]) * 0.6), R_VEL, vida=c.dur,
                   obs="Gancho/cabeça da corrente anexado ao projétil; vida = alcance/vel = %s s." % f2(c.dur))]
    ex.append(E("Corrente (ribbon)", "rastro", modo="por_unidade", peso=2, vida=(c.dur + 0.3, c.dur + 0.3), cor="principal com elos núcleo",
                tam="Ribbon Width %s cm" % f2(cm(c.R * 2)),
                vel="Ribbon de 2 pontas: User.Origem (mão) → posição do projétil; UV Tiled by Distance com textura de elo (T_%s_sheet coluna 0)" % c.id,
                cor_vida="1 → 1 → 0 nos últimos 0,1 s", tam_vida="1,0", render=R_RIB_CORRENTE, dist=c.A))
    ex.append(E("Almas (wisps)", "rastro", modo="rate", peso=3, vida=(0.3, 0.5), cor="núcleo→principal",
                tam="Sprite Size 8–14 cm", vel="ao longo da corrente; Add Velocity −User.Direcao × 100 cm/s", curl=(250, 0.03),
                cor_vida="0 → 0,9 → 0", tam_vida="1 → 0,4", render=R_CAM))
    ex.append(E("Puxão (acerto)", "evento", peso=3, vida=(0.2, 0.35), cor="secundária→principal",
                tam="Sprite Size 8–12 cm", vel="Shape Location Sphere 40 cm no alvo; Velocity para User.Origem 600–900 cm/s",
                drag=2.0, cor_vida="1 → 0", tam_vida="1 → 0,4", render=R_VEL,
                obs="Quando puxa (força %s do balance) e atordoa %s s." % (f2(c.ext.get("forca_puxao", 1140)), f2(c.ext.get("atordoa", 0.5)))))
    return ex


def _a_portal_marca(c):
    ex = [malha("Marca no chão", "loop", "SM_vfx_quad_chao", "(%s, %s, 1) — raio %s m" % (f2(2 * cm(c.R) / 100), f2(2 * cm(c.R) / 100), f2(m(c.R))),
                c.dur, cor="secundária 25% + borda principal", material="MI_%s_Chao" % c.id,
                cor_vida="preenchimento 0,2 pulsando; borda 0,9; Progresso 1→0 (tempo restante da janela)", tam_vida="1,0",
                obs="Vida = User.Duracao_s = janela de %s s. Mostra a área da explosão futura." % f2(c.dur))]
    ex.append(flipbook(c, "loop", (cm(c.fb["quadro_w"]), cm(c.fb["quadro_h"])), R_CHAO, vida=c.dur,
                       obs="Intro 0–1 ao marcar, loop 2–7 enquanto a janela dura."))
    ex.append(E("Fiapos subindo", "loop", modo="rate", peso=2, vida=(0.6, 0.9), cor="principal",
                tam="Sprite Size 6–10 cm", vel="Shape Location Ring raio %s cm; Z 60–120 cm/s" % f2(cm(c.R) * 0.8),
                curl=(120, 0.03), cor_vida="0 → 0,8 → 0", tam_vida="1 → 0,4", render=R_CAM, low=False))
    ex.append(E("Explosão ao teleportar", "evento", peso=5, vida=(0.3, 0.5), cor="núcleo→principal→secundária",
                tam="Sprite Size 8–16 cm", vel="Add Velocity from Point 500–900 cm/s (plano XY)",
                drag=3.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL,
                obs="0,12 s depois do teleporte (código); raio %s m." % f2(m(c.R))))
    ex.append(malha("Anel da explosão", "evento", "SM_vfx_anel", "0,2 → %s" % f2(cm(c.R) / 100), 0.35, cor="principal",
                    cor_vida="1 → 0", tam_vida="0,2 → 1,0 ease-out"))
    return ex


def _a_buraco_negro(c):
    ex = [telegraph_chao(c, c.R)]
    ex.append(flipbook(c, "loop", (2 * cm(c.R), 2 * cm(c.R)), R_CAM, vida=c.dur,
                       obs="Spawn em User.Atraso_s; vida User.Duracao_s; intro 0, loop 1–2, quadros 3–7 = colapso no fim (2º emissor ou SubUV por Normalized Age)."))
    ex.append(E("Sucção (partículas para dentro)", "loop", modo="rate", peso=5, vida=(0.5, 0.8), cor="principal→núcleo",
                tam="Sprite Size 5–10 cm", vel="Shape Location Ring raio %s cm; Point Attraction 1200 cm/s² p/ centro; Vortex Velocity 240°/s" % f2(cm(c.R)),
                drag=0.5, cor_vida="0 → 1 → 0 ao chegar no centro (Kill in sphere 20 cm)", tam_vida="1 → 0,2", render=R_VEL))
    ex.append(E("Núcleo escuro", "loop", modo="unico", n=1, peso=0, vida=(c.dur, c.dur), cor="secundária #%s opaca" % c.c2.lstrip("#"),
                tam="Sprite Size %s cm" % f2(cm(c.R) * 0.5), vel="—", cor_vida="alpha 0 → 0,95 (10%) → 0,95 → 0", tam_vida="0,4 → 1,0 → 1,15 pulsando",
                render=R_CAM, obs="Material M_VFX_Translucido_Blend (escurece de verdade)."))
    ex.append(malha("Anel de borda", "loop", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(c.R) / 100), f2(cm(c.R) / 100)), c.dur,
                    cor="principal 80%", cor_vida="0,8; encolhe 3%% por tick (%s s)" % f2(c.ext.get("tick", 0.55)), tam_vida="1,0 → 0,9"))
    ex.append(E("Explosão final", "fim", peso=4, vida=(0.3, 0.5), cor="núcleo→principal",
                tam="Sprite Size 10–18 cm", vel="Add Velocity from Point 700–1100 cm/s", drag=3.0,
                cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL,
                obs="Em t = Atraso + Duração (%s s): dano final e atordoa %s s." % (f2(c.atraso + c.dur), f2(c.ext.get("atordoa_final", 0.55)))))
    return ex


def _a_impacto_martelo(c):
    rf = c.Rf or c.R
    ex = [flipbook(c, "cast", (cm(c.fb["quadro_w"]) * rf / 72.0, cm(c.fb["quadro_h"]) * rf / 72.0), R_CAM,
                   obs="Na ponta do martelo: dono + User.Direcao × %s cm." % f2(cm(c.R) * 0.7))]
    ex.append(E("Arco do golpe (ribbon)", "cast", peso=2, vida=(0.15, 0.24), cor="principal→secundária",
                tam="Ribbon Width %s cm" % f2(cm(c.R) * 0.3), vel="Shape Location Ring raio %s cm, arco %s°" % (f2(cm(c.R) * 0.8), f2(c.arco)),
                cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_RIB))
    ex.append(E("Poeira no chão", "cast", peso=4, vida=(0.35, 0.6), cor="secundária 45%",
                tam="Sprite Size 25–40 cm", vel="Add Velocity in Cone eixo User.Direcao, %s°, 150–350 cm/s" % f2(c.arco / 2),
                drag=4.0, curl=(150, 0.02), cor_vida="0 → 0,5 → 0", tam_vida="0,6 → 1,4", render=R_CAM))
    ex.append(malha("Pedras", "cast", "SM_vfx_estilhaco", "0.3–0.5", 0.5, modo="burst", n=None, peso=2,
                    vel="Z 300–500 cm/s + User.Direcao 100–250; Gravity -980", cor="secundária",
                    cor_vida="1 até 80%, → 0", tam_vida="1 → 0,6"))
    ex.append(malha("Anel da 2ª martelada", "fim", "SM_vfx_anel", "0,2 → %s" % f2(cm(rf) / 100), 0.3, cor="núcleo",
                    cor_vida="1 → 0", tam_vida="0,2 → 1,0", low=False, obs="Só no golpe pesado (User.GolpeFinal = 1)."))
    return ex


def _a_onda_anel(c):
    ex = [telegraph_chao(c, c.R, obs="Centrado no dono deslocado %s px para a frente (`deslocamento`)." % f2(c.ext.get("deslocamento", 24)))]
    ex.append(flipbook(c, "impacto", (2 * cm(c.R), 2 * cm(c.R) * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CHAO,
                       obs="Spawn em t = User.Atraso_s (rachaduras/onda)."))
    ex.append(malha("Onda de choque", "impacto", "SM_vfx_anel", "0,2 → %s (raio %s m)" % (f2(cm(c.R) / 100), f2(m(c.R))), 0.35,
                    modo="burst", n=2, cor="núcleo (1º) / principal (2º, +0,08 s)", cor_vida="1 → 0", tam_vida="0,2 → 1,0 ease-out"))
    ex.append(E("Poeira em anel", "impacto", peso=5, vida=(0.5, 0.8), cor="secundária 45%",
                tam="Sprite Size 30–55 cm", vel="Shape Location Ring raio %s cm; Add Velocity from Point 250–450 cm/s" % f2(cm(c.R) * 0.4),
                drag=3.0, curl=(180, 0.012), cor_vida="0 → 0,5 → 0", tam_vida="0,6 → 1,5", render=R_CAM))
    ex.append(malha("Pedras", "impacto", "SM_vfx_estilhaco", "0.35–0.7", 0.7, modo="burst", n=None, peso=3,
                    vel="Shape Location Ring raio %s cm; Z 400–700 cm/s; Gravity -980" % f2(cm(c.R) * 0.5), cor="secundária",
                    cor_vida="1 até 75%, → 0", tam_vida="1 → 0,5"))
    return ex


def _a_aura_rugido(c):
    ex = [flipbook(c, "loop", (cm(90), cm(90) * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CAM, vida=c.dur,
                   obs="cura_dourada (90 px no código), segue o dono, pivô embaixo. Vida = User.Duracao_s = %s s." % f2(c.dur))]
    ex.append(malha("Ondas do rugido", "cast", "SM_vfx_anel", "0,2 → %s e 0,2 → %s" % (f2(cm(c.R) / 100), f2(0.6 * cm(c.R) / 100)),
                    0.45, modo="burst", n=2, cor="principal (externa) / #ffe699 (interna, cor do código)", cor_vida="1 → 0",
                    tam_vida="0,2 → 1,0 ease-out", obs="Raio externo = raio de lentidão %s m." % f2(m(c.R))))
    ex.append(E("Chamas de fúria", "loop", modo="rate", peso=4, vida=(0.35, 0.6), cor="núcleo→principal→secundária",
                tam="Sprite Size 10–18 cm", vel="Shape Location Cylinder raio 40 cm em volta do dono; Z 150–300 cm/s",
                curl=(220, 0.04), drag=1.0, cor_vida="0 → 1 (10%) → 0", tam_vida="1 → 0,3", render=R_CAM))
    ex.append(E("Faíscas de cura", "loop", modo="rate", peso=2, vida=(0.6, 0.9), cor="núcleo",
                tam="Sprite Size 5–8 cm", vel="In-Sphere 50 cm; Z 80–150 cm/s", cor_vida="0 → 1 → 0", tam_vida="1,0",
                render=R_CAM, low=False))
    ex.append(malha("Borda da lentidão", "cast", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(c.R) / 100), f2(cm(c.R) / 100)), 0.6,
                    cor="secundária 50%", cor_vida="0,5 → 0", tam_vida="1,0"))
    return ex


def _a_transformacao(c):
    ex = [flipbook(c, "cast", (cm(120), cm(120) * c.fb["quadro_h"] / c.fb["quadro_w"]), R_CAM,
                   obs="coluna_fogo (120 px no código, atraso 0,3 s), segue o dono, pivô embaixo.")]
    ex.append(malha("Coluna de fúria", "cast", "SM_vfx_coluna", "(1.0, 1.0, 0 → 1.5) — Ø 1 m × até 3 m", 0.6, cor="principal→núcleo",
                    cor_vida="1 → 0", tam_vida="Z 0 → 1 em 0,15 s, depois X/Y 1 → 0,3"))
    ex.append(malha("Anel de ativação", "cast", "SM_vfx_anel", "0,2 → %s" % f2(cm(90) / 100), 0.5, cor="secundária (RAGE)",
                    cor_vida="1 → 0", tam_vida="0,2 → 1,0", obs="fx.ring 90 px do código."))
    ex.append(E("Explosão de ativação", "cast", peso=3, vida=(0.4, 0.6), cor="núcleo→principal",
                tam="Sprite Size 8–16 cm", vel="Add Velocity from Point 600–1000 cm/s; Gravity −330 cm/s² (código grav −80)",
                drag=2.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL))
    ex.append(E("Brasas da aura", "loop", modo="rate", peso=4, vida=(0.6, 1.0), cor="núcleo→principal",
                tam="Sprite Size 5–9 cm", vel="Shape Location Cylinder raio 50 cm (Local Space); Z 120–250 cm/s",
                curl=(250, 0.03), cor_vida="0 → 1 → 0", tam_vida="1 → 0,3", render=R_CAM,
                obs="Durante User.Duracao_s = %s s." % f2(c.dur)))
    ex.append(E("Calor nos pés", "loop", modo="rate", peso=2, vida=(0.5, 0.8), cor="secundária 40%",
                tam="Sprite Size 40–60 cm", vel="In-Sphere 40 cm (achatada Z×0,2)", curl=(80, 0.02),
                cor_vida="0 → 0,4 → 0", tam_vida="0,8 → 1,3", render=R_CHAO, low=False))
    ex.append(malha("Onda da martelada transformada", "evento", "SM_vfx_anel", "0,2 → %s (raio %s m)" % (f2(cm(c.R) / 100), f2(m(c.R))), 0.35,
                    modo="burst", n=1, cor="núcleo", cor_vida="1 → 0", tam_vida="0,2 → 1,0",
                    obs="Sistema filho NS_%s_Onda disparado a cada martelada enquanto transformado." % c.id))
    return ex


def _a_corte_x(c):
    ex = [flipbook(c, "cast", (2 * cm(c.R), 2 * cm(c.R)), R_CHAO,
                   obs="Quadros 0–3 = 1º corte (t=0,06 s), 4–7 = 2º corte (t=0,20 s), em User.Direcao ±0,6 rad (código).")]
    for i, (t, cor) in enumerate([(0.06, "principal (ciano)"), (0.20, "secundária (roxo)")]):
        ex.append(E("Corte %d (ribbon)" % (i + 1), "cast", peso=2, vida=(0.15, 0.2), cor=cor,
                    tam="Ribbon Width %s cm" % f2(cm(c.R) * 0.25),
                    vel="Spawn em t=%s s; linha reta de %s cm girada %s0,6 rad em relação a User.Direcao" % (f2(t), f2(cm(c.R) * 1.4), "−" if i == 0 else "+"),
                    cor_vida="1 → 0", tam_vida="1 → 0,2", render=R_RIB))
    ex.append(E("Faíscas cruzadas", "cast", peso=4, vida=(0.12, 0.25), cor="núcleo",
                tam="Sprite Size 5–8 cm", vel="Add Velocity in Cone eixo User.Direcao, %s°, 500–800 cm/s" % f2(c.arco / 2),
                drag=5.0, cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL))
    ex.append(E("Marca de lentidão", "evento", peso=2, vida=(0.4, 0.6), cor="secundária",
                tam="Sprite Size 8–12 cm", vel="In-Sphere 30 cm no alvo marcado; Z 40–80 cm/s",
                cor_vida="0 → 1 → 0", tam_vida="1,0", render=R_CAM, low=False,
                obs="Só quando o 2º corte acerta o marcado (dobra e lentifica %s s)." % f2(c.ext.get("lentidao", 1.0))))
    return ex


def _a_marca_alvo(c):
    ex = [flipbook(c, "loop", (cm(70), cm(70)), R_CAM, vida=c.dur,
                   obs="espiral_roxa 70 px acima do alvo (−30 px), segue o alvo. Vida = User.Duracao_s = %s s." % f2(c.dur))]
    ex.append(malha("Anel no alvo", "loop", "SM_vfx_anel", "(%s, %s, 1)" % (f2(cm(30) / 100), f2(cm(30) / 100)), c.dur,
                    cor="secundária", cor_vida="1 pulsando ±0,2 a 3 Hz; últimos 0,5 s piscam", tam_vida="1,0 (0,5 → 1,0 no spawn)"))
    ex.append(E("Fagulhas da marca", "loop", modo="rate", peso=3, vida=(0.4, 0.6), cor="secundária→principal",
                tam="Sprite Size 4–7 cm", vel="Shape Location Ring raio 50 cm acima do alvo; Z −40 cm/s", curl=(80, 0.05),
                cor_vida="0 → 1 → 0", tam_vida="1,0", render=R_CAM))
    ex.append(E("Explosão ao matar o marcado", "evento", peso=4, vida=(0.3, 0.5), cor="núcleo→secundária",
                tam="Sprite Size 6–12 cm", vel="Add Velocity from Point 400–700 cm/s", drag=3.0, cor_vida="1 → 0",
                tam_vida="1 → 0,3", render=R_VEL, low=False, obs="Junto com o banner 'SHIFT PRONTO' do jogo."))
    return ex


def _a_danca_laminas(c):
    ex = [telegraph_chao(c, c.R, obs="Círculo da área (fx.sprite circle 2×raio, vida atraso+0,7 s no código).")]
    ex.append(E("Some (fumaça na origem)", "cast", peso=3, vida=(0.4, 0.5), cor="secundária",
                tam="Sprite Size 8–14 cm", vel="Add Velocity from Point 600–1000 cm/s", drag=3.0,
                cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL, obs="burst 22 roxo do código."))
    ex.append(flipbook(c, "impacto", (2 * cm(c.R) * 1.1, 2 * cm(c.R) * 1.1), R_CHAO,
                       obs="Começa em t = User.Atraso_s + 0,05; 8 quadros a 18 fps ≈ 0,44 s cobrem os 3 cortes."))
    for i in range(3):
        ex.append(E("Corte %d (ribbon)" % (i + 1), "impacto", peso=1.5, vida=(0.18, 0.22),
                    cor="secundária (último, executa)" if i == 2 else "principal",
                    tam="Ribbon Width %s cm" % f2(cm(c.R) * 0.25),
                    vel="t = Atraso + %s s; Shape Location Ring raio %s cm, arco 137° (2,4 rad), girado %s rad" % (f2(0.05 + 0.22 * i), f2(cm(c.R) * 0.8), f2(2.1 * i)),
                    cor_vida="1 → 0", tam_vida="1 → 0,2", render=R_RIB))
    ex.append(E("Faíscas de execução", "fim", peso=3, vida=(0.2, 0.35), cor="núcleo",
                tam="Sprite Size 6–10 cm", vel="Add Velocity from Point 500–900 cm/s", drag=4.0,
                cor_vida="1 → 0", tam_vida="1 → 0,3", render=R_VEL, low=False,
                obs="Só se o último corte executar (abaixo de %d%% da vida)." % int(100 * c.ext.get("executa", 0.25))))
    return ex


ARQUETIPOS = {
    "corte_arco": _a_corte_arco, "onda_cone": _a_onda_cone, "escudo": _a_escudo,
    "impacto_salto": _a_impacto_salto, "rastro_dash": _a_rastro_dash,
    "projetil_flecha": _a_projetil_flecha, "projetil_perfurante": _a_projetil_perfurante,
    "armadilha": _a_armadilha, "chuva_area": _a_chuva_area, "projetil_orbe": _a_projetil_orbe,
    "projetil_lanca": _a_projetil_lanca, "muro": _a_muro, "zona_area": _a_zona_area, "blink": _a_blink,
    "corrente": _a_corrente, "portal_marca": _a_portal_marca, "buraco_negro": _a_buraco_negro,
    "impacto_martelo": _a_impacto_martelo, "onda_anel": _a_onda_anel, "aura_rugido": _a_aura_rugido,
    "transformacao": _a_transformacao, "corte_x": _a_corte_x, "marca_alvo": _a_marca_alvo,
    "danca_laminas": _a_danca_laminas,
}


def distribuir(c, ex):
    """Transforma pesos em contagens reais, mantendo o pico ≤ 90% do orçamento do JSON."""
    alvo = int(c.budget * 0.9)
    fixo = sum(e["n"] for e in ex if e["n"] is not None)
    var = [e for e in ex if e["n"] is None]
    soma_p = sum(e["peso"] for e in var) or 1.0
    livre = max(0, alvo - fixo)
    for e in var:
        cota = max(1, int(livre * e["peso"] / soma_p))
        vmax = e["vida"][1]
        if e["modo"] == "rate":
            taxa = max(1, int(cota / vmax))
            e["taxa"] = taxa
            e["pico"] = int(math.ceil(taxa * vmax))
            while e["pico"] > cota and taxa > 1:
                taxa -= 1
                e["taxa"] = taxa
                e["pico"] = int(math.ceil(taxa * vmax))
        elif e["modo"] == "por_unidade":
            e["pico"] = cota
            dist = e.get("dist") or 100.0
            e["espaco_cm"] = cm(dist) / cota
        else:
            e["pico"] = cota
            e["contagem"] = cota
    for e in ex:
        if e["n"] is not None:
            e["pico"] = e["n"]
    total = sum(e["pico"] for e in ex)
    assert total <= c.budget, (c.id, total, c.budget)
    return total


def spawn_txt(e):
    if e["modo"] == "rate":
        return "Spawn Rate %d/s (pico %d vivas)" % (e["taxa"], e["pico"])
    if e["modo"] == "por_unidade":
        return "Spawn Per Unit: 1 a cada %s cm (pico %d vivas)" % (f2(e["espaco_cm"]), e["pico"])
    if e["modo"] == "unico":
        return "Spawn Burst Instantaneous %d" % e["n"]
    if e["modo"] == "malha" or (e.get("malha") and e["n"] is not None):
        return "Spawn Burst Instantaneous %d" % e["n"]
    return "Spawn Burst Instantaneous %d" % e["pico"]


FASE_TXT = {
    "telegraph": "t = 0 → User.Atraso_s (aviso)",
    "impacto": "t = User.Atraso_s (impacto)",
    "loop": "User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)",
    "cast": "t = 0 (ao apertar)",
    "rastro": "durante o deslocamento",
    "evento": "disparado pelo jogo (acerto/gatilho)",
    "fim": "fim da skill / golpe final",
    "armada": "t = User.Atraso_s (armada) até o gatilho/remoção (sem fim fixo)",
    "persiste": "t = 0 → 1,6 s (rastro que fica no chão, independe de User.Duracao_s)",
}


def ler_dados():
    with open(ARQ_JSON, encoding="utf-8") as f:
        dados = json.load(f)
    try:
        with open(ARQ_BALANCE, encoding="utf-8") as f:
            bal = json.load(f)
    except (OSError, ValueError):
        bal = {}
    return dados, bal


def montar(dados, bal):
    saida = []
    for s in dados["skills"]:
        ext = bal.get(s["heroi"], {}).get(s["slot"], {})
        c = Ctx(s, ext)
        ex = ARQUETIPOS[s["arquetipo"]](c)
        total = distribuir(c, ex)
        saida.append((c, ex, total))
    return saida


# ------------------------------------------------------------------ receitas_niagara.md
def params_usuario(c):
    p = []
    b = c.b
    if c.R is not None:
        p.append(("User.Raio_m", "float", f2(m(c.R)), "raio %s px" % f2(c.R)))
    if c.Rf is not None:
        p.append(("User.RaioFinal_m", "float", f2(m(c.Rf)), "raio_final %s px" % f2(c.Rf)))
    if c.A is not None:
        p.append(("User.Alcance_m", "float", f2(m(c.A)), "alcance %s px" % f2(c.A)))
    if c.V is not None:
        p.append(("User.Velocidade_mps", "float", f2(m(c.V)), "velocidade %s px/s" % f2(c.V)))
    if c.arco is not None:
        p.append(("User.Arco_graus", "float", f2(c.arco), "arco"))
    p.append(("User.Atraso_s", "float", f2(c.atraso), "atraso" if "atraso" in b else ("ver notas" if c.atraso else "sem atraso")))
    if "duracao" in b:
        orig = "duracao"
    elif c.dur_visual:
        orig = "vida visual = quadros/fps (skill instantânea)"
    elif c.V and c.A:
        orig = "tempo de voo = alcance/velocidade"
    elif c.arq in ("corte_arco", "corte_x", "impacto_martelo"):
        orig = "vida do slash em mundo/fx.gd"
    else:
        orig = "ver notas"
    p.append(("User.Duracao_s", "float", f2(c.dur), orig))
    p.append(("User.Cor", "LinearColor", "%s (lin %s)" % (c.c1, hex_linear(c.c1)), "cor principal"))
    p.append(("User.CorSecundaria", "LinearColor", "%s (lin %s)" % (c.c2, hex_linear(c.c2)), "cor secundária"))
    p.append(("User.CorNucleo", "LinearColor", "%s (lin %s)" % (c.c3, hex_linear(c.c3)), "cor do núcleo"))
    p.append(("User.Direcao", "Vector", "(1,0,0)", "mira do jogador (m.f), plano XY"))
    if c.arq in ("blink", "corrente", "impacto_salto"):
        p.append(("User.Origem / User.Destino", "Position", "—", "pontos do salto/corrente"))
    if c.arq in ("corte_arco", "impacto_martelo"):
        p.append(("User.GolpeFinal", "bool", "0", "1 no último golpe do combo"))
    if c.id == "arc_b":
        p.append(("User.Carga", "float", "0", "0–1 enquanto segura"))
    return p


def receita_skill(c, ex, total):
    s = c.s
    fb = c.fb
    L = []
    L.append("## %s — %s (%s, %s)" % (c.id, s["nome"], s["nome_heroi"], SLOT_NOME[c.slot]))
    L.append("")
    L.append("*%s* Indicador: `%s`. Arquétipo: `%s`." % (s["desc"], s["indicador"], c.arq))
    L.append("")
    L.append("- **Sistema:** `NS_%s` — Effect Type `%s` — material `MI_%s`%s" % (
        c.id, EFFECT_TYPE_POR_SLOT[c.slot], c.id,
        (" + `MI_%s_Chao`" % c.id) if tem_chao(ex) else ""))
    L.append("- **Balance (JSON):** %s" % ", ".join("%s=%s" % (k, f2(v)) for k, v in c.b.items()))
    L.append("- **Cores:** principal `%s`, secundária `%s`, núcleo `%s`" % (c.c1, c.c2, c.c3))
    L.append("- **Flipbook:** `T_%s_sheet` ← `%s` — grade %d×%d (%d quadros de %d×%d px), %d fps, %s" % (
        c.id, fb["arquivo"], fb["colunas"], fb["linhas"], fb["quadros"], fb["quadro_w"], fb["quadro_h"], fb["fps"],
        ("loop %s" % fb["quadros_loop"]) if fb["loop"] else "sem loop"))
    L.append("- **Orçamento:** pico somado %d partículas ≤ %d (`orcamento_particulas`)" % (total, c.budget))
    for n in c.notas:
        L.append("- **Nota:** %s" % n)
    L.append("")
    L.append("**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):")
    L.append("")
    L.append("| Parâmetro | Tipo | Valor padrão | Origem |")
    L.append("|---|---|---|---|")
    for p in params_usuario(c):
        L.append("| `%s` | %s | %s | %s |" % p)
    L.append("")
    L.append("**Emissores:**")
    L.append("")
    for i, e in enumerate(ex, 1):
        L.append("%d. **%s** — %s — fase: %s" % (i, e["nome"], e["sim"], FASE_TXT[e["fase"]]))
        L.append("   - Spawn: %s" % spawn_txt(e))
        if e["vida"][1] >= 900:
            L.append("   - Lifetime: infinita (o jogo mata o sistema)")
        elif abs(e["vida"][0] - e["vida"][1]) < 1e-6:
            L.append("   - Lifetime: %s s" % f2(e["vida"][0]))
        else:
            L.append("   - Lifetime: %s–%s s (Random Range)" % (f2(e["vida"][0]), f2(e["vida"][1])))
        L.append("   - Initialize Particle: cor %s; %s" % (e["cor"], e["tam"]))
        if e["vel"] and e["vel"] != "—":
            L.append("   - Velocidade/forma: %s" % e["vel"])
        extras = []
        if e["drag"] is not None:
            extras.append("Drag %s" % f2(e["drag"]))
        if e["curl"]:
            extras.append("Curl Noise Force: Noise Strength %s, Noise Frequency %s" % (f2(e["curl"][0]), f2(e["curl"][1])))
        if extras:
            L.append("   - Forças: %s" % "; ".join(extras))
        if e["cor_vida"]:
            L.append("   - Scale Color over life: %s" % e["cor_vida"])
        if e["tam_vida"]:
            rotulo = "Scale Mesh Size" if e.get("malha") else ("Ribbon Width (curva sobre a vida)" if e["render"].startswith("Ribbon") else "Scale Sprite Size")
            L.append("   - %s over life: %s" % (rotulo, e["tam_vida"]))
        if e["subuv"]:
            L.append("   - Sub UV Animation: Sub Image Size %d×%d no renderer, %d fps, %s; Sub UV Blending **off** (pixel art)" % (
                fb["colunas"], fb["linhas"], fb["fps"], e["sub_modo"]))
        L.append("   - Renderer: %s%s" % (e["render"], ("; material `%s`" % e["material"]) if e.get("material") else ""))
        if not e["low"]:
            L.append("   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)")
        if e["obs"]:
            L.append("   - Obs.: %s" % e["obs"])
    L.append("")
    sinc = []
    fases = {e["fase"] for e in ex}
    if c.atraso > 0 and "telegraph" in fases:
        sinc.append("aviso (telegraph) de 0 a %s s" % f2(c.atraso))
        sinc.append("impacto em %s s" % f2(c.atraso))
    elif c.atraso > 0:
        sinc.append("evento principal em %s s (sem telegraph no chão: %s)" % (f2(c.atraso), "armando" if c.id == "arc_e" else "golpe imediato"))
    if "loop" in fases and c.dur:
        sinc.append("loop de %s s a %s s" % (f2(c.atraso), f2(c.atraso + c.dur)))
    if "rastro" in fases and c.dur:
        sinc.append("deslocamento por %s s" % f2(c.dur))
    if not sinc:
        sinc.append("tudo no instante do clique (sem atraso no balance)")
    L.append("**Sincronização:** %s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop." % "; ".join(sinc))
    L.append("")
    L.append("**Escalabilidade (%s):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = %d." % (EFFECT_TYPE_POR_SLOT[c.slot], c.budget))
    L.append("")
    return "\n".join(L)


def doc_receitas(itens, dados):
    cam = dados["camera"]
    L = ["# Receitas Niagara das 30 skills", "", AVISO, "",
         "## Convenções", "",
         "- Escala: jogo 24 px = 1 m (`camera.ppm` = %s); Unreal 1 m = 100 cm. Todos os tamanhos abaixo já estão em **cm** (Unreal) e os parâmetros de usuário em **m/s**." % f2(cam["ppm"]),
         "- Câmera: o jogo usa ortográfica inclinada %s° (referência visual %s°). No Unreal: CameraActor ortográfico, Pitch −%s°, Ortho Width ≈ 2000 cm para enquadrar uma área de 20 m." % (f2(cam["jogo_graus"]), f2(cam["referencia_graus"]), f2(cam["jogo_graus"])),
         "- Plano do chão = XY, Z para cima. `User.Direcao` é a mira (`m.f` do jogo) no plano XY.",
         "- Malhas: glTF de `assets/vfx/skills/meshes/` (gerados por `ferramentas/vfx_skills/gerar_meshes.py`; glTF Y para cima, frente −Z, 1 unidade = 1 m; o importador do UE converte para Z para cima e cm). Medidas na escala 1: `SM_vfx_anel` raio externo 1 m / interno 0,8 m (UV v = raio) → **Mesh Scale = raio em m**; `SM_vfx_quad_chao` lado 1 m → **Mesh Scale = diâmetro em m**; `SM_vfx_cone_telegraph` raio 1 m, **90° fixos** (UV u = ângulo, v = raio); `SM_vfx_faixa` 1 × 0,25 m; `SM_vfx_estilhaco` ~0,3 m de altura; `SM_vfx_coluna` Ø 1 m × 2 m de altura, pivô na base. Confira depois de importar (régua do viewport).",
         "- Material das malhas sem flipbook (anéis, estilhaços, colunas, faixas): `MI_VFX_Malha_Aditiva` (ou `MI_VFX_Malha_Translucida` quando indicado), cor vinda da Particle Color. Telegraphs usam `MI_<id>_Chao`.",
         "- CPU em tudo: orçamentos são pequenos (≤ 200), CPU sim dá eventos/ribbons sem dor; GPU não compensa aqui.",
         "- Pico de partículas = soma dos picos de todos os emissores (conservador: supõe tudo vivo junto). Calculado pelo gerador e conferido contra `orcamento_particulas`.",
         "- Fases: `cast` (t=0), `telegraph` (0→atraso), `impacto` (atraso), `loop` (atraso→atraso+duração), `rastro` (enquanto move), `evento` (o jogo dispara), `fim`.",
         "- Effect Types: `EFT_Arena_Basico` (botão esquerdo), `EFT_Arena_Skill` (Q/E/SHIFT), `EFT_Arena_Ult` (R). Em todos: Cull Max Distance 6000 cm, Update Frequency High, Significance Handler Distance.",
         "", "## Legibilidade (vale para todas)", "",
         "Todo aviso de área (telegraph) tem **borda clara** (cor do núcleo, alpha ≈ 0,9, largura ≈ 25 cm = 6 px) e **preenchimento de baixa opacidade** no chão (cor principal, alpha 0,12–0,25, pulsando devagar). "
         "A borda mostra o tamanho exato do golpe (raio real do balance, sem exagero) e o preenchimento mostra quanto falta (Progresso 0→1 durante o atraso). "
         "A 50° de inclinação um círculo vira elipse e detalhe fino some: por isso nada de borda tracejada fina, ruído forte no preenchimento ou cor escura no chão escuro. "
         "Efeito de impacto nunca deve cobrir o personagem por mais de ~0,2 s; partículas altas (Z) ficam pequenas e curtas. "
         "Contraste: o preenchimento é aditivo fraco; a borda é o elemento de maior luminância da área. BAPBAP serve só como referência de legibilidade (leitura rápida de área), nunca para copiar forma, cor ou arte.",
         "", "## Índice", ""]
    for c, ex, total in itens:
        L.append("- `%s` %s — %s: %d emissores, pico %d/%d" % (c.id, c.s["nome"], c.s["nome_heroi"], len(ex), total, c.budget))
    L.append("")
    L.append("## Sub UV com intro + loop (para quadros_loop)")
    L.append("")
    L.append("O módulo Sub UV Animation do Niagara toca linear ou em loop infinito, mas não 'intro e depois loop'. Para skills com `quadros_loop = [a, b]` e a > 0, crie um Scratch Pad Module (Particle Update) que escreve `Particles.SubImageIndex`:")
    L.append("")
    L.append("```")
    L.append("q = floor(Particles.Age * FPS)")
    L.append("SubImageIndex = (q < A) ? q : A + fmod(q - A, B - A + 1)")
    L.append("```")
    L.append("")
    L.append("com FPS, A, B como entradas do módulo (valores de cada skill abaixo). Sem loop: Sub UV Animation em modo Linear, Start Frame 0, End Frame quadros−1, Lifetime = quadros/fps.")
    L.append("")
    for c, ex, total in itens:
        L.append(receita_skill(c, ex, total))
    return "\n".join(L) + "\n"


# ------------------------------------------------------------------ materiais_ue.md
def doc_materiais(itens):
    L = ["# Materiais Unreal das 30 skills", "", AVISO, "",
         "O script `ferramentas/vfx_skills/ue_criar_materiais.py` tenta criar tudo isto automaticamente (não testado: sem Unreal aqui). Esta página é a referência para montar ou conferir à mão.",
         "", "## Importar os PNG (sheets)", "",
         "- **Alpha reto (straight) vs premultiplicado:** os sheets do pacote são **alpha reto** (cor cheia mesmo onde alpha < 1; `vfx_skills.json` → `flipbook.alpha`). O Unreal espera alpha reto no Texture2D, então **não** premultiplique ao exportar. Se uma ferramenta exportar premultiplicado (bordas escuras/halo preto no aditivo), refaça a exportação ou, em último caso, divida RGB pelo alpha no material (só no M_VFX_Translucido_Blend).",
         "- No material **aditivo**, o alpha é usado só como máscara multiplicando a cor (Emissive = RGB × A × cor × intensidade); no **translúcido**, Emissive = RGB × cor e Opacity = A.",
         "- Configuração do Texture2D: **sRGB = on**; Compression = **UserInterface2D (RGBA)** (sem perda de pixel art; = `TC_EDITOR_ICON` no Python) ou **BC7** se precisar economizar memória (confira a borda dos pixels); **Mip Gen Settings = NoMipmaps**; **Filter = Nearest**; Texture Group = UI ou Effects (sem streaming: Never Stream = on); Address X/Y = Clamp.",
         "- Pixel art: quadros com tamanho exato do JSON, sem padding extra entre quadros (o Sub UV divide a textura em colunas×linhas iguais).",
         "", "## Materiais mestres", "",
         "Todos: Material Domain = Surface, Shading Model = Unlit, Two Sided = on, Usage: Niagara Sprites, Niagara Ribbons, Niagara Mesh Particles = on.",
         "",
         "### M_VFX_Aditivo", "",
         "Blend Mode = Additive. Nós:",
         "",
         "1. `TextureSampleParameterSubUV` **Flipbook** (Particle SubUV: lê Sub Image Index e blend do Niagara; Sub UV Blending off no renderer para pixel art).",
         "2. `ParticleColor` (cor/alpha que o Niagara escreve: User.Cor × Scale Color).",
         "3. `VectorParameter` **Cor** (padrão branco) × `ScalarParameter` **Emissivo** (padrão 2,0).",
         "4. `DynamicParameter` (Param1 renomeado **Erosao**, Param2 **EmissivoExtra**) → erosão: `Saturate((Flipbook.A − Erosao) / max(Suavidade, 0,01))` com `ScalarParameter` **Suavidade** = 0,05 (pixel art: deixe baixo para corte seco).",
         "5. `DepthFade` (Fade Distance = `ScalarParameter` **DepthFade_cm** = 20) multiplicando o alpha final, para não cortar duro no chão.",
         "6. Emissive Color = Flipbook.RGB × ParticleColor.RGB × Cor × Emissivo × (alpha erodido × ParticleColor.A × DepthFade).",
         "",
         "### M_VFX_Translucido_Blend (alpha reto)", "",
         "Blend Mode = Translucent, Lighting Mode = Volumetric NonDirectional (ou Surface ForwardShading desligado; é Unlit), Responsive AA off. Mesmos nós 1–5; Emissive = Flipbook.RGB × ParticleColor.RGB × Cor × Emissivo; **Opacity** = alpha erodido × ParticleColor.A × DepthFade. Use para coisas que precisam **escurecer** ou cobrir: buraco negro, muro de gelo, armadilha, corrente, marca do portal.",
         "",
         "### M_VFX_Telegraph_Chao", "",
         "Para `SM_vfx_quad_chao` / `SM_vfx_cone_telegraph` / `SM_vfx_faixa` / `SM_vfx_anel` deitados no chão (ou como Deferred Decal: Material Domain = Deferred Decal, Blend = Translucent; a versão mesh é a recomendada porque o Niagara controla a vida). Blend = Translucent, Unlit, Disable Depth Test off, Translucency Sort Priority −1 (fica sob os outros efeitos).",
         "",
         "1. `TexCoord[0]` → `Distance` até `Constant2Vector (0,5; 0,5)` × 2 = **r** (0 no centro, 1 na borda). `StaticSwitchParameter` **RaioPeloV** (padrão false): se true, r = `TexCoord.V` (para `SM_vfx_cone_telegraph`/`SM_vfx_anel`, cujo UV v já é o raio).",
         "2. Borda (\"fresnel\" radial): `SmoothStep(1 − Largura, 1 − Largura×0,5, r) × (1 − SmoothStep(0,98, 1,0, r))`, `ScalarParameter` **LarguraBorda** = 0,08 (≈ 6 px num círculo de 150 px).",
         "3. Preenchimento: `(1 − Step(1, r)) × OpacidadePreench × (0,75 + 0,25 × Sine(Time × PulsoHz × 2π))`, **OpacidadePreench** = 0,18, **PulsoHz** = 4.",
         "4. Progresso (enche durante o atraso): `DynamicParameter` **Progresso** (0→1 escrito pelo Niagara com Normalized Age) → `(1 − Step(Progresso, r)) × 0,15` somado ao preenchimento.",
         "5. Cone (máscara angular, para arcos > 90° como o Golpe Sísmico de 130°): d = UV − 0,5; ang = `Abs(Arctangent2(d.y, d.x))` (0 = direção +U = frente); meio = `Arco_graus` × π/360; **dentroArco** = `SmoothStep(0, 0,005, (meio − ang) × r)`; **bordaLado** = dentroArco × (1 − `SmoothStep(0, LarguraBorda, (meio − ang) × r)`) × dentro do círculo, zerada quando Arco_graus ≥ 359. Borda final = Max(borda do círculo × dentroArco, bordaLado); preenchimento × dentroArco. `ScalarParameter` **Arco_graus** = 360 (círculo) por padrão. O `SM_vfx_cone_telegraph` do pacote tem 90° fixos: use-o só para arcos ≤ 90° (com RaioPeloV = true).",
         "6. Emissive = (Borda × CorBorda × BrilhoBorda) + (Preench × Cor); Opacity = Max(Borda × 0,9, Preench) × ParticleColor.A.",
         "",
         "Parâmetros: **Cor** (preenchimento), **CorBorda** (núcleo), **BrilhoBorda** = 1,5, **LarguraBorda**, **OpacidadePreench**, **PulsoHz**, **Arco_graus**, **RaioPeloV**.",
         "",
         "### Instâncias compartilhadas para malhas", "",
         "- `MI_VFX_Malha_Aditiva` (pai M_VFX_Aditivo, Flipbook = textura branca `/Engine/EngineResources/WhiteSquareTexture`, Emissivo 2): anéis, estilhaços, colunas e faixas; a cor vem da Particle Color (User.Cor etc.). Mesh Renderer com Sub Image Size 1×1.",
         "- `MI_VFX_Malha_Translucida` (pai M_VFX_Translucido_Blend, mesma textura branca, Emissivo 1): blocos da Muralha de Gelo e malhas que precisam cobrir o fundo.",
         "",
         "### M_VFX_Distorcao (opcional)", "",
         "Blend = Translucent, Refraction Mode = Pixel Normal Offset; Normal = textura de ruído tileável `T_VFX_ruido_tile` panorâmica (`Panner` 0,1/s) × `DynamicParameter` **Forca**; Opacity 0. Só em ultimates (ondas de choque) e só em High. Pixel art costuma ficar melhor **sem** distorção: deixe opcional.",
         "",
         "## Material Instances por skill", "",
         "Cada skill tem `MI_<id>` (flipbook) e, se tem área no chão, `MI_<id>_Chao` (filha de M_VFX_Telegraph_Chao, Cor = principal, CorBorda = núcleo). Cores abaixo em hex sRGB e já convertidas para linear (o que o VectorParameter espera).",
         "", "| Skill | MI | Pai | T_ (textura) | Arquivo do sheet | Grade | Cor (lin) | Emissivo | MI de chão |", "|---|---|---|---|---|---|---|---|---|"]
    for c, ex, total in itens:
        fb = c.fb
        chao = ("`MI_%s_Chao`" % c.id) if tem_chao(ex) else "—"
        L.append("| %s %s | `MI_%s` | `%s` | `T_%s_sheet` | `%s` | %d×%d, %d fps | %s %s | %s | %s |" % (
            c.id, c.s["nome"], c.id, MESTRE_POR_ARQUETIPO[c.arq], c.id, fb["arquivo"], fb["colunas"], fb["linhas"], fb["fps"],
            c.c1, hex_linear(c.c1), f2(EMISSIVO_POR_SLOT[c.slot] * (1.0 if MESTRE_POR_ARQUETIPO[c.arq] == "M_VFX_Aditivo" else 0.5)), chao))
    L.append("")
    L.append("Nas MI de chão de cone (`onda_cone`), `Arco_graus` = arco do balance; nas demais 360.")
    L.append("")
    L.append("Parâmetros de cada MI: `Flipbook` = T_<id>_sheet, `Cor` = branco (o Niagara tinge via Particle Color com User.Cor; deixe a tinta na MI em branco para o sheet manter as cores pintadas), `Emissivo` = coluna acima, `Suavidade` = 0,05, `DepthFade_cm` = 20. Nas MI de chão: `Cor` = principal, `CorBorda` = núcleo.")
    L.append("")
    return "\n".join(L) + "\n"


def tem_chao(ex):
    """A skill ganha MI_<id>_Chao se algum emissor da receita usa material de chão (telegraph/área)."""
    return any(str(e.get("material", "")).endswith("_Chao") for e in ex)


# ------------------------------------------------------------------ prompts_chatgpt.md
DESCR_ARQ = {
    "corte_arco": "um corte de espada em arco visto de cima, rastro de lâmina curvo que nasce, abre e some",
    "onda_cone": "uma onda de choque em leque saindo do chão para a frente, com poeira e lascas de pedra",
    "escudo": "um escudo rúnico de energia na frente do personagem: surge, pulsa em loop, se desfaz",
    "impacto_salto": "o impacto de um herói pousando de um salto: cratera, anel de choque, poeira e lascas",
    "rastro_dash": "um rastro horizontal de avanço rápido (dash) com linhas de velocidade e poeira",
    "projetil_flecha": "uma flecha de energia em voo, vista de lado/cima, com brilho na ponta (loop)",
    "projetil_perfurante": "uma flecha perfurante longa e brilhante em voo com rastro de energia (loop)",
    "armadilha": "uma armadilha de espinhos no chão: abre (armando) e depois fica pulsando armada",
    "chuva_area": "uma área circular no chão sendo atingida por uma chuva de flechas de energia",
    "projetil_orbe": "um orbe de energia girando com faíscas (loop)",
    "projetil_lanca": "uma lança de gelo cristalina em voo com fragmentos e névoa fria (loop)",
    "muro": "uma muralha de blocos de gelo surgindo do chão",
    "zona_area": "uma zona circular congelada no chão com cristais e névoa, pulsando em loop",
    "blink": "um teleporte: implosão de energia em espiral e flash",
    "corrente": "uma corrente espectral com gancho sendo lançada para a frente",
    "portal_marca": "uma marca/portal sombrio desenhado no chão, pulsando em loop",
    "buraco_negro": "um buraco negro roxo sugando partículas e depois colapsando",
    "impacto_martelo": "o impacto de uma martelada pesada no chão, com faíscas e pedras",
    "onda_anel": "um terremoto circular: rachaduras e onda de choque em anel saindo do centro",
    "aura_rugido": "uma aura de fúria em volta do personagem, chamas subindo e ondas de rugido",
    "transformacao": "uma coluna de fogo/fúria subindo do chão na transformação do herói",
    "corte_x": "dois cortes cruzados em X, o primeiro ciano e o segundo roxo",
    "marca_alvo": "uma marca de caçador em espiral flutuando sobre o alvo, girando em loop",
    "danca_laminas": "uma sequência de três cortes giratórios rápidos dentro de uma área circular",
}


def prompt_skill(c):
    fb = c.fb
    W, H = fb["colunas"] * fb["quadro_w"], fb["linhas"] * fb["quadro_h"]
    if fb["loop"]:
        a, z = fb["quadros_loop"]
        loop = ("Os quadros %d a %d precisam fechar um loop perfeito (o quadro %d emenda de volta no %d)." % (a, z, z, a))
        if a > 0:
            loop += " Os quadros 0 a %d são a entrada (aparecendo) e tocam só uma vez antes do loop." % (a - 1)
        if z < fb["quadros"] - 1:
            loop += " Os quadros %d a %d são a saída (sumindo)." % (z + 1, fb["quadros"] - 1)
    else:
        loop = "Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro %d e termina quase invisível no último." % (fb["quadros"] // 3)
    return (
        "Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: %s.\n"
        "Nome do efeito: \"%s\" (habilidade %s do herói %s). Descrição da jogabilidade: %s\n"
        "Formato EXATO: imagem PNG de %d × %d px, grade de %d colunas × %d linhas, %d quadros de %d × %d px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a %d fps. %s\n"
        "Fundo 100%% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).\n"
        "Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal %s, secundária %s, núcleo/brilho %s, mais transparência.\n"
        "Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.\n"
        "Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.\n"
        "Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida."
        % (DESCR_ARQ[c.arq], c.s["nome"], SLOT_NOME[c.slot], c.s["nome_heroi"], c.s["desc"], W, H, fb["colunas"], fb["linhas"],
           fb["quadros"], fb["quadro_w"], fb["quadro_h"], fb["fps"], loop, c.c1, c.c2, c.c3))


def doc_prompts(itens):
    L = ["# Prompts para o ChatGPT (flipbooks e texturas de apoio)", "",
         "> **NÃO EXECUTADO.** Nesta sessão não há acesso ao ChatGPT nem a geração de imagem; nenhum destes prompts foi rodado e nenhuma imagem foi gerada. Gerado por `ferramentas/vfx_skills/gerar_receitas.py` a partir de `assets/vfx/skills/vfx_skills.json`.",
         "", "> **Para o Unreal/Niagara use `texturas_chatgpt.md`** (28 texturas sem duplicar, com tint). Os prompts abaixo são das 30 folhas JÁ COLORIDAS e pré-achatadas a 50° no estilo do jogo Godot: servem para trocar as folhas procedurais de `assets/vfx/skills/` direto, sem passar pelo Unreal.",
         "", "## Como usar", "",
         "1. Cole um prompt por conversa (o ChatGPT erra a grade quando são vários de uma vez).",
         "2. Confira a imagem: tamanho exato em px, grade colunas×linhas, fundo transparente de verdade (abra num editor e veja o canal alpha). Se vier com fundo, use `ferramentas/fatiar_sprites.bat` para apagar o fundo ou peça de novo.",
         "3. Se o tamanho vier errado, redimensione com **vizinho mais próximo** (nearest) para o tamanho exato; nunca bilinear.",
         "4. Salve em `assets/vfx/skills/<heroi>/<id>_sheet.png` (o caminho do JSON).",
         "",
         "## Checklist de licença (obrigatório para cada imagem)", "",
         "- Pelos Termos de Uso da OpenAI, o usuário é dono da saída (output) que gerou, respeitadas as políticas de uso; confira a versão vigente dos termos no dia da geração.",
         "- Registre no manifesto do pacote (o `vfx_skills.json`/manifesto de licenças do projeto, conforme o agente de licenças definir): **data**, **ferramenta/modelo**, **prompt exato** usado, **conta** (só o nome do dono, sem e-mail) e o arquivo resultante.",
         "- Rejeite a imagem se ela lembrar claramente arte, personagem, logo ou efeito de um jogo existente. **BAPBAP é só referência de legibilidade, nunca copiar** (nem forma, nem paleta, nem composição).",
         "- Não envie ao ChatGPT arte de terceiros (`assets/vfx/terceiros/`) como referência: essa arte não pode ser distribuída.",
         "- Sem texto, sem marca d'água. Se aparecer, apague ou gere de novo.",
         "", "## Texturas de apoio (compartilhadas)", "",
         "**T_VFX_ruido_tile** (erosão/distorção):", "",
         "```",
         "Crie uma textura PNG de 128 × 128 px em tons de cinza, ruído orgânico suave (tipo nuvem/Perlin) que seja perfeitamente tileável (as bordas emendam em todas as direções), sem texto, sem padrão repetido óbvio, contraste médio, preto a branco.",
         "```",
         "", "**T_VFX_gradiente_radial** (brilho/núcleo):", "",
         "```",
         "Crie uma textura PNG de 64 × 64 px: gradiente radial branco no centro indo a totalmente transparente na borda, em pixel art com 5 degraus de brilho bem marcados (sem suavização), fundo transparente, sem texto.",
         "```",
         "", "**T_VFX_gradiente_linear** (ribbons):", "",
         "```",
         "Crie uma textura PNG de 128 × 16 px: faixa horizontal que vai de branco opaco à esquerda até transparente à direita, em 6 degraus de pixel art, bordas de cima e de baixo com 2 px mais escuros, fundo transparente, sem texto.",
         "```",
         "", "**T_VFX_elo_corrente** (Corrente de Almas, ribbon tileável):", "",
         "```",
         "Crie uma textura PNG de 32 × 16 px em pixel art: um elo de corrente espectral visto de lado, tileável na horizontal, cores #b866ff, #3a0f6e e #f3e6ff, fundo transparente, sem texto.",
         "```",
         "", "## Prompts por skill", ""]
    for c, ex, total in itens:
        L.append("### %s — %s (%s)" % (c.id, c.s["nome"], c.s["nome_heroi"]))
        L.append("")
        L.append("Saída: `%s` (%d×%d quadros de %d×%d px)." % (c.fb["arquivo"], c.fb["colunas"], c.fb["linhas"], c.fb["quadro_w"], c.fb["quadro_h"]))
        L.append("")
        L.append("```")
        L.append(prompt_skill(c))
        L.append("```")
        L.append("")
    return "\n".join(L) + "\n"


# ------------------------------------------------------------------ handoff_codex.md
def doc_handoff(itens):
    L = ["# Handoff: executar o pacote de VFX no Unreal (Codex ou o dono)", "",
         "> **RECEITA NÃO EXECUTADA.** Escrito sem Unreal Engine: não há UE neste ambiente nem no PC do dono hoje (sem UnrealEditor, sem .uproject), sem Blender, sem Google Drive, sem ChatGPT. O Codex do PC é o app desktop da Microsoft Store (sem CLI) e **não** consegue operar o Unreal sozinho: quem executa é o dono, com o Codex ajudando a ler/ajustar os scripts. O PC (RTX 3060 Ti) roda UE 5.x se o UE for instalado.",
         "", "## Regras", "",
         "- **Não** dar `git push`, merge nem abrir PR sem o dono pedir. Trabalhe na branch local `vfx-skills-local`.",
         "- **Não** usar nenhum asset sem licença clara (Marketplace/Fab só com licença que permita jogo comercial e registro no manifesto). Arte de `assets/vfx/terceiros/` não pode ser publicada nem distribuída.",
         "- **BAPBAP é só referência de legibilidade.** Não copiar forma, paleta, efeito nem composição de nenhum jogo.",
         "- Não mudar números de jogo: eles vêm de `data/balance.json` → `assets/vfx/skills/vfx_skills.json`. Se um número mudar, rode `python3 ferramentas/vfx_skills/gerar_receitas.py` de novo.",
         "- O projeto Unreal fica **fora do repositório** (não versionar binários do UE no Git do jogo).",
         "", "## 1. Instalar", "",
         "1. Epic Games Launcher → Unreal Engine **5.4 ou mais novo** (5.4/5.5/5.6).",
         "2. Criar projeto em branco (Games → Blank, Blueprint, sem Starter Content) chamado **ArenaVFX** em `C:\\Users\\chris\\OneDrive\\Documentos\\ArenaVFX_UE`. Dica: OneDrive sincroniza a pasta `DerivedDataCache`/`Intermediate` e deixa tudo lento: pause a sincronização ou exclua essas pastas do OneDrive.",
         "3. Edit → Plugins: ligar **Niagara** (vem ligado), **Python Editor Script Plugin**, **Editor Scripting Utilities** e **glTF Importer**. Reiniciar o editor.",
         "4. Edit → Project Settings → Python: marcar *Developer Mode* (gera stubs para autocompletar) — opcional.",
         "", "## 2. Importar", "",
         "1. Os 30 sheets PNG ainda precisam existir em `assets/vfx/skills/<heroi>/<id>_sheet.png` (gerados pelo pacote procedural ou pelos prompts de `prompts_chatgpt.md`). O script pula os que faltarem e avisa.",
         "2. Meshes glTF do pacote (`vfx_anel`, `vfx_quad_chao`, `vfx_cone_telegraph`, `vfx_faixa`, `vfx_estilhaco`, `vfx_coluna`): Content Browser → Import → `/Game/VFX/Meshes/`, nomes `SM_vfx_*`, Import Uniform Scale tal que 1 unidade glTF = 1 m (glTF é em metros → UE converte para 100 cm automaticamente). Conferir: `SM_vfx_quad_chao` deve medir 100×100 cm.",
         "3. Rodar o script: Tools → Execute Python Script… → `<repo>\\ferramentas\\vfx_skills\\ue_criar_materiais.py` (ou no Output Log, modo Python: `exec(open(r'<repo>\\ferramentas\\vfx_skills\\ue_criar_materiais.py', encoding='utf-8').read())`; nesse modo defina antes a variável de ambiente `ARENA_VFX_SKILLS_DIR` com a pasta `<repo>\\ferramentas\\vfx_skills`, porque `exec` não define `__file__`). Ele cria `/Game/VFX/Texturas/T_<id>_sheet`, `/Game/VFX/Materiais/M_VFX_*` e `/Game/VFX/Materiais/Instancias/MI_<id>` (+ `MI_<id>_Chao`). Ler o Output Log: cada nó que não pôde ser criado aparece como `[VFX] AVISO`.",
         "4. Abrir cada M_VFX_* e conferir contra `docs/vfx/materiais_ue.md`; corrigir à mão o que o log apontar e clicar Apply.",
         "", "## 3. Montar os Niagara Systems (manual)", "",
         "A API Python do Niagara **não cria emissores nem adiciona/configura módulos de forma confiável** (não há função estável para inserir módulos no stack). Por isso esta parte é manual ou por template:",
         "",
         "1. Criar 6 emissores-modelo à mão em `/Game/VFX/Niagara/Modelos/`: `NE_Burst_Sprite`, `NE_Rate_Sprite`, `NE_Ribbon`, `NE_Mesh_Anel`, `NE_Flipbook_SubUV` (com o Scratch Pad de intro+loop), `NE_Telegraph_Chao` (Mesh + Dynamic Parameter Progresso = Normalized Age).",
         "2. Para cada skill: New Niagara System → *Empty* → `NS_<id>` em `/Game/VFX/Niagara/`; adicionar os emissores a partir dos modelos e preencher os números de `docs/vfx/receitas_niagara.md` (contagens, vidas, tamanhos em cm, curvas, Sub Image Size, User params).",
         "3. Effect Types: criar `EFT_Arena_Basico`, `EFT_Arena_Skill`, `EFT_Arena_Ult` com Low/Medium/High (Spawn Count Scale 0,35/0,65/1,0) e atribuir em cada NS.",
         "4. Conferir o pico: Niagara Debugger (ou `fx.Niagara.Debug.Hud 1`) mostrando partículas vivas ≤ `orcamento_particulas` de cada skill.",
         "", "## 4. Renderizar flipbooks de volta para o Godot", "",
         "1. Cena de captura: fundo preto **com alpha** (Niagara Baker captura alpha), sem pós-processo (Exposure fixa 1, Bloom off, Tone Mapper neutro), câmera **ortográfica Pitch −50°**, Ortho Width = tamanho do quadro em cm (ex.: quadro 128 px de jogo → 128/24 m = 533 cm).",
         "2. No `NS_<id>`: adicionar **Baker** (aba Baker): Output = Texture (Scene Color + alpha, *Render Target*), Frames Per Dimension = **colunas × linhas do JSON**, Frame Size = **quadro_w × quadro_h do JSON**, Duração = quadros/fps, Start = 0 (ou User.Atraso_s se o flipbook é só do impacto).",
         "3. Exportar o resultado como PNG para `assets/vfx/skills/<heroi>/<id>_sheet.png` (alpha reto, sem premultiplicar). Se o PNG sair premultiplicado, despremultiplicar (RGB / A) antes de salvar.",
         "4. Reduzir para pixel art: capturar em 2× ou 4× e reduzir com **nearest**; quantizar para a paleta do JSON (3 cores + variações).",
         "5. No Godot o importador deve ficar com filtro Nearest e sem mipmaps (já é o padrão do pacote); `.tres` de SpriteFrames já apontam para o caminho do JSON.",
         "", "## 5. Critérios de aceite", "",
         "- 30/30 `NS_<id>` montados, abrindo sem erro de compilação, com os User params da receita.",
         "- Pico de partículas de cada NS ≤ `orcamento_particulas` (print do Debug HUD).",
         "- Telegraph com borda clara + preenchimento fraco, mesmo tamanho do raio/arco do balance (medir com régua no viewport: 1 m = 100 cm = 24 px).",
         "- Impacto exatamente em `User.Atraso_s`; loop durando `User.Duracao_s`.",
         "- 30 sheets PNG exportados na grade e no tamanho exatos do JSON, fundo transparente, alpha reto.",
         "- Manifesto de licença atualizado (origem: \"Unreal Niagara, projeto ArenaVFX do dono\", data, autor).",
         "- `ferramentas/testar.bat` no Godot termina com **TUDO OK** depois de trocar os PNG.",
         "", "## 6. Arquivos de saída", "",
         "No projeto Unreal (fora do Git): `/Game/VFX/Texturas/T_<id>_sheet` ×30, `/Game/VFX/Materiais/M_VFX_Aditivo`, `M_VFX_Translucido_Blend`, `M_VFX_Telegraph_Chao`, `M_VFX_Distorcao` (opcional), `/Game/VFX/Materiais/Instancias/MI_<id>` ×30 (+ `MI_<id>_Chao`), `/Game/VFX/Niagara/NS_<id>` ×30, `EFT_Arena_*` ×3, `/Game/VFX/Meshes/SM_vfx_*` ×6.",
         "",
         "No repositório (único retorno para o jogo): os PNG abaixo.",
         "", "| Skill | NS | MI | PNG de volta para o Godot | Grade | Quadro |", "|---|---|---|---|---|---|"]
    for c, ex, total in itens:
        fb = c.fb
        L.append("| %s %s | `NS_%s` | `MI_%s` | `%s` | %d×%d | %d×%d px |" % (c.id, c.s["nome"], c.id, c.id, fb["arquivo"].replace("res://", ""), fb["colunas"], fb["linhas"], fb["quadro_w"], fb["quadro_h"]))
    L.append("")
    return "\n".join(L) + "\n"


# ------------------------------------------------------------------ principal
def main():
    dados, bal = ler_dados()
    itens = montar(dados, bal)
    ids = [c.id for c, _, _ in itens]
    assert len(ids) == 30 and len(set(ids)) == 30, "esperava 30 skills únicas, achei %d" % len(set(ids))
    for c, ex, total in itens:
        print("%-7s %-22s emissores=%d pico=%3d/%3d" % (c.id, c.arq, len(ex), total, c.budget))
    if "--checar" in sys.argv:
        return
    os.makedirs(DIR_DOCS, exist_ok=True)
    docs = {
        "receitas_niagara.md": doc_receitas(itens, dados),
        "materiais_ue.md": doc_materiais(itens),
        "prompts_chatgpt.md": doc_prompts(itens),
        "handoff_codex.md": doc_handoff(itens),
    }
    for nome, txt in docs.items():
        with open(os.path.join(DIR_DOCS, nome), "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
        print("escrito docs/vfx/%s" % nome)


if __name__ == "__main__":
    main()
