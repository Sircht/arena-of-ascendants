#!/usr/bin/env python3
"""Gera os recursos Godot do pacote de VFX das skills a partir de vfx_skills.json (fonte única).

Rode da raiz do repositório:
    python3 ferramentas/vfx_skills/gerar_recursos_godot.py

Para cada skill escreve (caminhos vêm do campo "godot" do JSON):
  <id>_frames.tres    SpriteFrames: animação "default" com um AtlasTexture por quadro da grade do sheet
                      (speed = fps, loop = loop do JSON). Se houver "quadros_loop", também a animação "loop"
                      só com os quadros do miolo.
  <id>_processo.tres  ParticleProcessMaterial: emissão, direção, velocidade, gravidade, amortecimento,
                      escala, rampa de cor (cores do herói) e flipbook (anim_speed/anim_offset).
                      Números do balance (pixels) convertidos para metros (24 px = 1 m).
                      Os dados do emissor que não cabem no material (quantidade, vida, blend, tamanho
                      do sprite...) vão em metadata/*, lidos pela cena de preview e por quem for usar.

Onde mudar: o comportamento de cada arquétipo está em PERFIS (função perfil) logo abaixo.
"""
import json
import os

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
JSON_VFX = os.path.join(RAIZ, "assets", "vfx", "skills", "vfx_skills.json")
PPM = 24.0  # pixels da simulação por metro (igual arena3d/jogo_base.gd)

# Godot: ParticleProcessMaterial.EmissionShape
PONTO, ESFERA, ESFERA_SUP, CAIXA, ANEL = 0, 1, 2, 3, 6

# COMO OS SHEETS SÃO DESENHADOS (ferramentas/vfx_skills/gerar_flipbooks.py): já em perspectiva da câmera de 50°
# (chão = elipse achatada por sin 50°), base do quadro = chão, projéteis/cones/dash apontando para +X.
# Por isso o sprite principal é SEMPRE billboard (de frente para a câmera), nunca deitado no chão.
# Elipse de chão: raio horizontal da elipse como fração da largura do quadro (rx = F.w * fração no gerador).
RX_CHAO = {"escudo": 0.40, "impacto_salto": 0.44, "armadilha": 0.36, "chuva_area": 0.42, "zona_area": 0.42,
           "portal_marca": 0.40, "onda_anel": 0.45, "aura_rugido": 0.45, "transformacao": 0.40, "danca_laminas": 0.42}
# Âncora = onde fica a origem da skill (herói ou centro da área) dentro do quadro: (x 0..1, y 0..1 a partir do topo,
# altura no mundo em m). Arquétipo fora desta lista e fora de RX_CHAO usa o centro do quadro a 0,7 m.
ANCORAS = {"corte_arco": (0.5, 0.5, 0.7), "corte_x": (0.5, 0.5, 0.7), "impacto_martelo": (0.35, 0.55, 0.4),
           "onda_cone": (0.08, 0.6, 0.0), "rastro_dash": (0.85, 0.55, 0.5), "corrente": (0.05, 0.5, 0.9),
           "projetil_flecha": (0.5, 0.5, 0.9), "projetil_perfurante": (0.5, 0.5, 0.9), "projetil_orbe": (0.5, 0.5, 0.9),
           "projetil_lanca": (0.5, 0.5, 0.9), "muro": (0.5, 0.93, 0.0), "blink": (0.5, 0.82, 0.0),
           "buraco_negro": (0.5, 0.47, 0.0), "marca_alvo": (0.5, 0.5, 1.0)}
NO_CHAO = set()  # vazio de propósito: ver acima (o shader/preview ainda aceita "chao" para sheets futuros vistos de cima)
# arquétipos com sprite do tamanho da área de jogo (largura do quadro = raio do balance / fração da elipse)
DO_TAMANHO_DA_AREA = {"impacto_salto", "chuva_area", "zona_area", "portal_marca", "buraco_negro",
                      "onda_anel", "aura_rugido", "danca_laminas"}
# arquétipos que usam mistura normal (blend_mix): fumaça/escuro; o resto é aditivo (brilho)
MISTURA = {"buraco_negro", "portal_marca", "corrente"}


BRILHO = "res://assets/vfx/skills/texturas/mascara_brilho_128.png"
# arquétipos cujas partículas usam o próprio sheet como flipbook (o resto usa o BRILHO)
TEXTURA_PARTICULA = {}


def m(px):
    """pixels da simulação -> metros"""
    return float(px) / PPM


def perfil(sk):
    """Parâmetros do emissor de partículas de uma skill (tudo em metros / segundos)."""
    b = sk["balance"]
    raio = m(b.get("raio_final", b.get("raio", 24.0)) if sk["arquetipo"] in ("corte_arco", "impacto_martelo") else b.get("raio", 24.0))
    vel = m(b.get("velocidade", 0.0))
    dur = float(b.get("duracao", 0.0))
    arq = sk["arquetipo"]
    p = {  # padrão: faíscas que estouram do centro
        "forma": ESFERA, "raio_emissao": 0.3, "direcao": (0, 1, 0), "espalhamento": 180.0, "achatar": 0.0,
        "vel": (1.0, 2.5), "gravidade": (0, -4.0, 0), "amortecer": (2.0, 4.0), "escala": (0.25, 0.5),
        "vida": 0.6, "explosao": 0.8, "um_tiro": True, "radial": (0.0, 0.0), "tangencial": (0.0, 0.0),
        "fracao": 0.7, "altura": 0.4,
    }
    if arq in ("corte_arco", "impacto_martelo", "corte_x"):
        arco = float(b.get("arco", 120.0))
        p.update(forma=ESFERA, raio_emissao=raio * 0.35, direcao=(0, 0.15, -1), espalhamento=arco / 2, achatar=0.8,
                 vel=(raio * 2.5, raio * 4.5), gravidade=(0, -6.0, 0), amortecer=(4.0, 8.0),
                 escala=(0.2, 0.45), vida=0.35, explosao=0.95, altura=0.6)
        if arq == "impacto_martelo":
            p.update(gravidade=(0, -12.0, 0), direcao=(0, 1, -0.6), espalhamento=60.0, escala=(0.25, 0.55), vida=0.5)
    elif arq == "onda_cone":
        arco = float(b.get("arco", 120.0))
        p.update(forma=PONTO, direcao=(0, 0.05, -1), espalhamento=arco / 2, achatar=0.95,
                 vel=(raio * 1.2, raio * 2.0), gravidade=(0, -2.0, 0), amortecer=(1.0, 2.0),
                 escala=(0.4, 0.9), vida=0.55 + float(b.get("atraso", 0.0)), explosao=0.85, altura=0.15)
    elif arq in ("escudo", "transformacao", "aura_rugido"):
        r = 0.9 if arq == "escudo" else min(raio, 3.0)
        p.update(forma=ESFERA_SUP, raio_emissao=r, direcao=(0, 1, 0), espalhamento=25.0,
                 vel=(0.3, 0.9), gravidade=(0, 1.2, 0), amortecer=(0.5, 1.0), escala=(0.2, 0.4),
                 vida=0.9, explosao=0.1, um_tiro=False, tangencial=(1.0, 2.0), altura=0.9)
        if arq == "aura_rugido":
            p.update(forma=ANEL, raio_emissao=raio * 0.9, radial=(raio * 0.4, raio * 0.8), vida=max(dur, 0.8) * 0.5,
                     altura=0.1, escala=(0.35, 0.7))
        if arq == "transformacao":
            p.update(gravidade=(0, 3.0, 0), vida=1.0, escala=(0.25, 0.55), altura=0.2)
    elif arq == "impacto_salto":
        p.update(forma=ANEL, raio_emissao=raio * 0.5, direcao=(0, 1, 0), espalhamento=35.0,
                 vel=(3.0, 6.0), radial=(raio * 1.0, raio * 1.8), gravidade=(0, -14.0, 0), amortecer=(1.0, 2.0),
                 escala=(0.3, 0.7), vida=0.7, explosao=0.95, altura=0.1)
    elif arq == "rastro_dash":
        comp = vel * max(dur, 0.1)  # quanto o dash anda = comprimento do rastro
        p.update(forma=CAIXA, caixa=(0.25, 0.2, comp / 2), deslocar_z=comp / 2, direcao=(0, 0.3, 1), espalhamento=20.0,
                 vel=(0.5, 1.5), gravidade=(0, 0.5, 0), amortecer=(2.0, 3.0), escala=(0.3, 0.6),
                 vida=0.4, explosao=0.6, altura=0.5)
    elif arq.startswith("projetil") or arq == "corrente":
        # rastro atrás do projétil: partículas soltam para trás (+Z), devagar, somem rápido
        r = max(m(b.get("raio", 6.0)), 0.12)
        p.update(forma=ESFERA, raio_emissao=r * 0.6, direcao=(0, 0, 1), espalhamento=12.0,
                 vel=(min(vel, 20.0) * 0.15, min(vel, 20.0) * 0.35), gravidade=(0, 0, 0), amortecer=(4.0, 8.0),
                 escala=(0.12, 0.3), vida=0.3, explosao=0.0, um_tiro=False, altura=0.9)
        if arq == "corrente":
            p.update(gravidade=(0, -2.0, 0), vida=0.4)
    elif arq in ("chuva_area", "zona_area", "buraco_negro", "portal_marca", "armadilha", "danca_laminas", "marca_alvo"):
        rr = raio if arq not in ("armadilha", "marca_alvo") else 0.8
        p.update(forma=ANEL, raio_emissao=rr, direcao=(0, 1, 0), espalhamento=15.0,
                 vel=(0.4, 1.2), gravidade=(0, 0.6, 0), amortecer=(0.5, 1.0), escala=(0.3, 0.6),
                 vida=1.0, explosao=0.0, um_tiro=False, altura=0.05)
        if arq == "chuva_area":  # flechas caindo dentro do círculo
            p.update(forma=ESFERA, raio_emissao=raio, achatar=1.0, direcao=(0, -1, 0), espalhamento=5.0,
                     vel=(10.0, 14.0), gravidade=(0, -9.8, 0), amortecer=(0, 0), vida=0.45, altura=5.0)
        if arq == "buraco_negro":  # suga para o centro e gira
            p.update(radial=(-raio * 1.6, -raio * 1.0), tangencial=(2.0, 4.0), gravidade=(0, 0, 0), vida=0.8)
        if arq == "zona_area":
            p.update(gravidade=(0, 1.5, 0), vida=1.2)
        if arq == "danca_laminas":
            p.update(tangencial=(4.0, 6.0), radial=(-1.0, -0.5), vida=0.6, escala=(0.3, 0.5), altura=0.4)
    elif arq == "muro":
        p.update(forma=CAIXA, caixa=(2.0, 0.6, 0.3), direcao=(0, 1, 0), espalhamento=10.0,
                 vel=(0.3, 1.0), gravidade=(0, 0.8, 0), amortecer=(0.5, 1.0), escala=(0.3, 0.6),
                 vida=1.0, explosao=0.0, um_tiro=False, altura=0.6)
    elif arq == "blink":
        p.update(forma=ESFERA, raio_emissao=0.5, vel=(1.5, 3.5), gravidade=(0, 0, 0), amortecer=(4.0, 6.0),
                 radial=(1.0, 2.0), escala=(0.2, 0.45), vida=0.45, explosao=1.0, altura=0.8)
    return p


def vec(v):
    return "Vector3(%g, %g, %g)" % tuple(v)


def cor(hexa, a):
    h = hexa.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return "%.4f, %.4f, %.4f, %g" % (r, g, b, a)


def tamanho_sprite_m(sk):
    """Largura do quadro no mundo, em metros (para pixel_size = largura / quadro_w)."""
    fb, b, arq = sk["flipbook"], sk["balance"], sk["arquetipo"]
    if arq in DO_TAMANHO_DA_AREA and "raio" in b:
        if arq in RX_CHAO:  # a elipse desenhada fica do tamanho do raio de jogo
            return m(b["raio"]) / RX_CHAO[arq]
        return 2.0 * m(b["raio"]) / 0.9
    if arq == "impacto_martelo" and "raio" in b:  # herói a 35% do quadro, batida na borda direita
        return 2.0 * m(b.get("raio_final", b["raio"]))
    if arq in ("corte_arco", "corte_x") and "raio" in b:
        # golpe em volta do herói (centro do quadro): o arco desenhado tem raio ~0,38 da largura
        return 2.6 * m(b["raio"])
    if arq == "onda_cone" and "raio" in b:  # a onda sai da borda esquerda e anda ~85% do quadro
        return m(b["raio"]) / 0.85
    if arq == "rastro_dash":  # o rastro cobre a distância do dash
        return max(m(b.get("velocidade", 0.0)) * float(b.get("duracao", 0.0)) / 0.85, 2.5)
    if arq in LARGURA_FIXA_M:
        return LARGURA_FIXA_M[arq]
    return fb["quadro_w"] / PPM  # pixel nativo: 1 px do sheet = 1 px da simulação


def ancora(sk):
    """(x, y, altura_m): ponto do quadro que fica na origem da skill. Ver ANCORAS e RX_CHAO."""
    fb, arq = sk["flipbook"], sk["arquetipo"]
    if arq in RX_CHAO:  # centro da elipse de chão: base do quadro menos margem (~7 px) menos o raio vertical
        ry = RX_CHAO[arq] * fb["quadro_w"] * 0.766
        return 0.5, round(1.0 - (7.0 + ry) / fb["quadro_h"], 4), 0.0
    return ANCORAS.get(arq, (0.5, 0.5, 0.7))


# largura do quadro (m) dos efeitos sem raio no balance. Herói tem ~1,45 m de altura (jogo_base.gd ALTURA_SPRITE).
LARGURA_FIXA_M = {"escudo": 2.4, "transformacao": 3.2, "blink": 2.2, "marca_alvo": 1.6, "armadilha": 2.0,
                  "projetil_orbe": 1.6, "projetil_flecha": 2.0, "projetil_perfurante": 2.6, "projetil_lanca": 2.6,
                  "muro": 2.6, "corrente": 4.0}


def escrever_frames(sk, caminho):
    fb = sk["flipbook"]
    linhas = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]' % (fb["quadros"] + 2), "",
              '[ext_resource type="Texture2D" path="%s" id="1_sheet"]' % fb["arquivo"], ""]
    for q in range(fb["quadros"]):
        x = (q % fb["colunas"]) * fb["quadro_w"]
        y = (q // fb["colunas"]) * fb["quadro_h"]
        linhas += ['[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]' % q,
                   'atlas = ExtResource("1_sheet")',
                   "region = Rect2(%d, %d, %d, %d)" % (x, y, fb["quadro_w"], fb["quadro_h"]),
                   "filter_clip = true", ""]

    def anim(nome, quadros, loop):
        fr = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % q for q in quadros)
        return '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}' % (
            fr, "true" if loop else "false", nome, float(fb["fps"]))

    anims = [anim("default", range(fb["quadros"]), bool(fb["loop"]))]
    if fb.get("quadros_loop"):
        a, z = fb["quadros_loop"]
        anims.append(anim("loop", range(a, z + 1), True))
    linhas += ["[resource]", "animations = [%s]" % ", ".join(anims), ""]
    with open(caminho, "w", encoding="utf-8") as f:
        f.write("\n".join(linhas))


def escrever_processo(sk, caminho):
    fb, p, cores = sk["flipbook"], perfil(sk), sk["cores"]
    quantidade = max(4, int(round(sk["orcamento_particulas"] * p["fracao"])))
    if fb["loop"] and fb.get("quadros_loop"):
        usados = fb["quadros_loop"][1] - fb["quadros_loop"][0] + 1
        anim_vel = p["vida"] * fb["fps"] / usados  # ciclos por vida = mesma velocidade do fps do JSON
        anim_off = (0.0, 1.0)
    else:
        anim_vel = 1.0  # um ciclo do flipbook por vida da partícula
        anim_off = (0.0, 0.0)
    L = ['[gd_resource type="ParticleProcessMaterial" load_steps=3 format=3]', "",
         '[sub_resource type="Gradient" id="Gradient_cores"]',
         "offsets = PackedFloat32Array(0, 0.35, 1)",
         "colors = PackedColorArray(%s, %s, %s)" % (cor(cores[2], 1.0), cor(cores[0], 0.9), cor(cores[1], 0.0)), "",
         '[sub_resource type="GradientTexture1D" id="GradientTexture1D_cores"]',
         'gradient = SubResource("Gradient_cores")', "width = 64", "",
         "[resource]",
         "resource_name = \"%s_processo\"" % sk["id"],
         "emission_shape = %d" % p["forma"]]
    if p["forma"] in (ESFERA, ESFERA_SUP):
        L.append("emission_sphere_radius = %g" % max(p["raio_emissao"], 0.01))
    elif p["forma"] == CAIXA:
        L.append("emission_box_extents = %s" % vec(p["caixa"]))
    elif p["forma"] == ANEL:
        L += ["emission_ring_axis = Vector3(0, 1, 0)", "emission_ring_height = 0.0",
              "emission_ring_radius = %g" % p["raio_emissao"],
              "emission_ring_inner_radius = %g" % (p["raio_emissao"] * 0.85)]
    # deslocar_z: rastro do dash fica ATRÁS do herói (+Z = costas, frente do Godot é -Z)
    L += ["emission_shape_offset = Vector3(0, %g, %g)" % (p["altura"], p.get("deslocar_z", 0.0)),
          "direction = %s" % vec(p["direcao"]),
          "spread = %g" % p["espalhamento"],
          "flatness = %g" % p["achatar"],
          "initial_velocity_min = %g" % p["vel"][0], "initial_velocity_max = %g" % p["vel"][1],
          "gravity = %s" % vec(p["gravidade"]),
          "radial_accel_min = %g" % p["radial"][0], "radial_accel_max = %g" % p["radial"][1],
          "tangential_accel_min = %g" % p["tangencial"][0], "tangential_accel_max = %g" % p["tangencial"][1],
          "damping_min = %g" % p["amortecer"][0], "damping_max = %g" % p["amortecer"][1],
          "angle_min = -180.0", "angle_max = 180.0",
          "scale_min = %g" % p["escala"][0], "scale_max = %g" % p["escala"][1],
          'color_ramp = SubResource("GradientTexture1D_cores")',
          "anim_speed_min = %g" % anim_vel, "anim_speed_max = %g" % anim_vel,
          "anim_offset_min = %g" % anim_off[0], "anim_offset_max = %g" % anim_off[1],
          # dados do emissor (GPUParticles3D) e do sprite: lidos por prototipos/vfx_skills/preview_vfx.gd
          'metadata/skill = "%s"' % sk["id"],
          "metadata/quantidade = %d" % quantidade,
          "metadata/orcamento = %d" % sk["orcamento_particulas"],
          "metadata/vida_s = %g" % p["vida"],
          "metadata/explosividade = %g" % p["explosao"],
          "metadata/um_tiro = %s" % ("true" if p["um_tiro"] else "false"),
          'metadata/blend = "%s"' % ("mix" if sk["arquetipo"] in MISTURA else "add"),
          'metadata/sprite_modo = "%s"' % ("chao" if sk["arquetipo"] in NO_CHAO else "billboard"),
          "metadata/sprite_largura_m = %g" % round(tamanho_sprite_m(sk), 4),
          # textura das partículas: brilho macio (cor vem da rampa). "sheet" = usa o próprio flipbook da skill
          # (anim_speed/anim_offset acima já estão prontos para isso)
          'metadata/particula_textura = "%s"' % TEXTURA_PARTICULA.get(sk["arquetipo"], BRILHO),
          "metadata/ancora = Vector3(%g, %g, %g)" % ancora(sk),
          "metadata/raio_jogo_m = %g" % round(m(sk["balance"].get("raio", 0.0)), 4),
          "metadata/quadro_inicio = %d" % (fb["quadros_loop"][0] if fb.get("quadros_loop") else 0),
          "metadata/quadros_usados = %d" % ((fb["quadros_loop"][1] - fb["quadros_loop"][0] + 1) if fb.get("quadros_loop") else fb["quadros"]),
          ""]
    with open(caminho, "w", encoding="utf-8") as f:
        f.write("\n".join(L))
    return quantidade


def res_para_disco(res):
    return os.path.join(RAIZ, res.replace("res://", ""))


def main():
    with open(JSON_VFX, encoding="utf-8") as f:
        dados = json.load(f)
    total = 0
    for sk in dados["skills"]:
        fr = res_para_disco(sk["godot"]["spriteframes"])
        pr = res_para_disco(sk["godot"]["processo"])
        os.makedirs(os.path.dirname(fr), exist_ok=True)
        escrever_frames(sk, fr)
        q = escrever_processo(sk, pr)
        total += 1
        print("%-8s %-20s quadros %d  partículas %3d / orçamento %3d" % (
            sk["id"], sk["arquetipo"], sk["flipbook"]["quadros"], q, sk["orcamento_particulas"]))
    print("%d skills geradas" % total)


if __name__ == "__main__":
    main()
