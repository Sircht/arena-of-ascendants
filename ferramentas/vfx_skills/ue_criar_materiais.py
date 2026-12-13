# -*- coding: utf-8 -*-
"""
ue_criar_materiais.py — script do EDITOR do Unreal (Python Editor Script Plugin).

*** NÃO TESTADO NO UNREAL. ***
Escrito num ambiente sem Unreal Engine (nem o PC do dono tem UE instalado hoje). A única
verificação feita foi de sintaxe: `python3 -m py_compile ferramentas/vfx_skills/ue_criar_materiais.py`.
Nomes de classes/propriedades seguem a API Python do UE 5.4+; se algum não existir na sua versão,
o script registra "[VFX] AVISO ..." no Output Log e continua (não para tudo).

O QUE FAZ (dentro de um projeto Unreal aberto, ex.: ArenaVFX)
  1. Importa os 30 sheets PNG (assets/vfx/skills/<heroi>/<id>_sheet.png) como Texture2D em
     /Game/VFX/Texturas/T_<id>_sheet com Filter = Nearest, sem mipmaps, sRGB on,
     compressão UserInterface2D (TC_EDITOR_ICON), Never Stream. Sheets que faltarem são pulados.
  2. Cria os materiais mestres em /Game/VFX/Materiais/:
       M_VFX_Aditivo, M_VFX_Translucido_Blend, M_VFX_Telegraph_Chao, M_VFX_Distorcao (opcional)
     com os nós de docs/vfx/materiais_ue.md (via MaterialEditingLibrary).
  3. Cria MI_<id> (30), MI_<id>_Chao (as que a receita pede) e as compartilhadas
     MI_VFX_Malha_Aditiva / MI_VFX_Malha_Translucida em /Game/VFX/Materiais/Instancias/.

A parte Niagara (NS_<id>) NÃO é criada aqui: a API Python não monta emissores/módulos de forma
confiável. Monte à mão seguindo docs/vfx/receitas_niagara.md.

COMO RODAR
  Tools > Execute Python Script... > este arquivo
  (ou no Output Log em modo Python:  exec(open(r"<repo>\\ferramentas\\vfx_skills\\ue_criar_materiais.py", encoding="utf-8").read()) )
  Rode de dentro do repositório: ele lê assets/vfx/skills/vfx_skills.json e importa
  gerar_receitas.py (mesma pasta) para usar as mesmas tabelas dos documentos.

ONDE MUDAR
  RECRIAR_MESTRES = True apaga e recria os M_VFX_* (perde ajustes manuais neles).
  PASTA_* = destino no Content Browser.
"""
import os
import sys

import unreal

# ------------------------------------------------------------------ configuração
PASTA_TEX = "/Game/VFX/Texturas"
PASTA_MAT = "/Game/VFX/Materiais"
PASTA_MI = "/Game/VFX/Materiais/Instancias"
RECRIAR_MESTRES = False
CRIAR_DISTORCAO = True

try:
    _AQUI = os.path.dirname(os.path.abspath(__file__))
except NameError:  # exec(open(...).read()) não define __file__
    _AQUI = os.environ.get("ARENA_VFX_SKILLS_DIR", os.getcwd())
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)

import gerar_receitas as GR  # noqa: E402  (tabelas compartilhadas com os docs)

RAIZ_REPO = GR.RAIZ
AT = unreal.AssetToolsHelpers.get_asset_tools()
EAL = unreal.EditorAssetLibrary
MEL = unreal.MaterialEditingLibrary


def log(msg):
    unreal.log("[VFX] " + msg)


def aviso(msg):
    unreal.log_warning("[VFX] AVISO " + msg)


def tentar(desc, fn, *a, **k):
    """Executa uma chamada da API; se falhar, registra aviso e devolve None (não aborta o script)."""
    try:
        return fn(*a, **k)
    except Exception as e:  # API varia entre versões do UE
        aviso("%s: %s" % (desc, e))
        return None


def set_prop(obj, nome, valor):
    tentar("set %s.%s" % (obj.get_name() if obj else "?", nome), obj.set_editor_property, nome, valor)


def res_para_disco(res_path):
    return os.path.join(RAIZ_REPO, *res_path.replace("res://", "").split("/"))


# ------------------------------------------------------------------ 1) texturas
def importar_textura(skill):
    origem = res_para_disco(skill["flipbook"]["arquivo"])
    nome = "T_%s_sheet" % skill["id"]
    if not os.path.isfile(origem):
        aviso("sheet não encontrado, pulei: %s" % origem)
        return None
    t = unreal.AssetImportTask()
    t.set_editor_property("filename", origem)
    t.set_editor_property("destination_path", PASTA_TEX)
    t.set_editor_property("destination_name", nome)
    t.set_editor_property("automated", True)
    t.set_editor_property("replace_existing", True)
    t.set_editor_property("save", False)
    AT.import_asset_tasks([t])
    tex = unreal.load_asset("%s/%s" % (PASTA_TEX, nome))
    if tex is None:
        aviso("falha ao importar %s" % origem)
        return None
    set_prop(tex, "filter", unreal.TextureFilter.TF_NEAREST)
    set_prop(tex, "mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
    set_prop(tex, "srgb", True)
    set_prop(tex, "compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)  # = UserInterface2D
    set_prop(tex, "never_stream", True)
    set_prop(tex, "address_x", unreal.TextureAddress.TA_CLAMP)
    set_prop(tex, "address_y", unreal.TextureAddress.TA_CLAMP)
    set_prop(tex, "lod_group", unreal.TextureGroup.TEXTUREGROUP_EFFECTS)
    EAL.save_loaded_asset(tex)
    log("textura ok: %s" % nome)
    return tex


# ------------------------------------------------------------------ 2) materiais mestres
def novo_material(nome):
    caminho = "%s/%s" % (PASTA_MAT, nome)
    if EAL.does_asset_exist(caminho):
        if not RECRIAR_MESTRES:
            log("mestre já existe, mantido: %s" % caminho)
            return None
        EAL.delete_asset(caminho)
    mat = AT.create_asset(nome, PASTA_MAT, unreal.Material, unreal.MaterialFactoryNew())
    set_prop(mat, "shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    set_prop(mat, "two_sided", True)
    for uso in ("used_with_niagara_sprites", "used_with_niagara_ribbons", "used_with_niagara_mesh_particles"):
        set_prop(mat, uso, True)
    return mat


def no(mat, classe, x, y, **props):
    exp = tentar("criar nó %s" % classe, MEL.create_material_expression, mat, getattr(unreal, classe), x, y)
    if exp is not None:
        for k, v in props.items():
            set_prop(exp, k, v)
    return exp


def liga(a, saida, b, entrada):
    if a is None or b is None:
        aviso("ligação pulada (nó ausente) %s -> %s" % (saida, entrada))
        return
    ok = tentar("ligar %s -> %s" % (saida, entrada), MEL.connect_material_expressions, a, saida, b, entrada)
    if ok is False:
        aviso("ligação recusada %s.%s -> %s.%s" % (a.get_name(), saida, b.get_name(), entrada))


def liga_prop(a, saida, prop):
    if a is None:
        aviso("propriedade %s sem nó" % prop)
        return
    tentar("ligar %s -> %s" % (saida, prop), MEL.connect_material_property, a, saida, prop)


def mult(mat, a, sa, b, sb, x, y):
    m = no(mat, "MaterialExpressionMultiply", x, y)
    liga(a, sa, m, "A")
    liga(b, sb, m, "B")
    return m


def escalar(mat, nome, valor, x, y):
    return no(mat, "MaterialExpressionScalarParameter", x, y, parameter_name=nome, default_value=valor)


def vetor(mat, nome, cor, x, y):
    return no(mat, "MaterialExpressionVectorParameter", x, y, parameter_name=nome,
              default_value=unreal.LinearColor(cor[0], cor[1], cor[2], 1.0))


def tex_padrao():
    return unreal.load_asset("/Engine/EngineResources/DefaultTexture")


def cadeia_flipbook(mat):
    """Nós 1–5 comuns de M_VFX_Aditivo e M_VFX_Translucido_Blend. Devolve (rgb_final, alpha_final)."""
    fb = no(mat, "MaterialExpressionTextureSampleParameterSubUV", -1400, 0, parameter_name="Flipbook", texture=tex_padrao())
    pc = no(mat, "MaterialExpressionParticleColor", -1400, 300)
    cor = vetor(mat, "Cor", (1, 1, 1), -1400, 450)
    emi = escalar(mat, "Emissivo", 2.0, -1400, 600)
    dyn = no(mat, "MaterialExpressionDynamicParameter", -1400, 750)
    if dyn is not None:
        set_prop(dyn, "param_names", ["Erosao", "EmissivoExtra", "Param3", "Param4"])
        tentar("default dynamic", dyn.set_editor_property, "default_value", unreal.LinearColor(0.0, 1.0, 1.0, 1.0))
    suav = escalar(mat, "Suavidade", 0.05, -1400, 950)
    dfd = escalar(mat, "DepthFade_cm", 20.0, -1400, 1050)

    # erosão: saturate((A - Erosao) / max(Suavidade, 0.01))
    sub = no(mat, "MaterialExpressionSubtract", -1100, 700)
    liga(fb, "A", sub, "A")
    liga(dyn, "Erosao", sub, "B")
    mx = no(mat, "MaterialExpressionMax", -1100, 950)
    liga(suav, "", mx, "A")
    if mx is not None:
        set_prop(mx, "const_b", 0.01)
    div = no(mat, "MaterialExpressionDivide", -900, 750)
    liga(sub, "", div, "A")
    liga(mx, "", div, "B")
    sat = no(mat, "MaterialExpressionSaturate", -750, 750)
    liga(div, "", sat, "")

    # alpha = erodido × ParticleColor.A × DepthFade
    a1 = mult(mat, sat, "", pc, "A", -600, 750)
    df = no(mat, "MaterialExpressionDepthFade", -450, 750)
    liga(a1, "", df, "Opacity")
    liga(dfd, "", df, "FadeDistance")

    # rgb = Flipbook.RGB × ParticleColor.RGB × Cor × Emissivo × EmissivoExtra
    r1 = mult(mat, fb, "RGB", pc, "", -1100, 100)
    r2 = mult(mat, r1, "", cor, "", -900, 150)
    r3 = mult(mat, r2, "", emi, "", -750, 200)
    r4 = mult(mat, r3, "", dyn, "EmissivoExtra", -600, 250)
    return r4, df


def criar_aditivo():
    mat = novo_material("M_VFX_Aditivo")
    if mat is None:
        return
    set_prop(mat, "blend_mode", unreal.BlendMode.BLEND_ADDITIVE)
    rgb, alfa = cadeia_flipbook(mat)
    final = mult(mat, rgb, "", alfa, "", -300, 300)   # aditivo: alpha só mascara a cor
    liga_prop(final, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MEL.recompile_material(mat)
    EAL.save_loaded_asset(mat)
    log("criado M_VFX_Aditivo")


def criar_translucido():
    mat = novo_material("M_VFX_Translucido_Blend")
    if mat is None:
        return
    set_prop(mat, "blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
    set_prop(mat, "translucency_lighting_mode", unreal.TranslucencyLightingMode.TLM_VOLUMETRIC_NON_DIRECTIONAL)
    rgb, alfa = cadeia_flipbook(mat)
    liga_prop(rgb, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    liga_prop(alfa, "", unreal.MaterialProperty.MP_OPACITY)
    MEL.recompile_material(mat)
    EAL.save_loaded_asset(mat)
    log("criado M_VFX_Translucido_Blend")


def criar_telegraph():
    mat = novo_material("M_VFX_Telegraph_Chao")
    if mat is None:
        return
    set_prop(mat, "blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
    set_prop(mat, "translucency_sort_priority", -1)

    # ---- r (0 no centro, 1 na borda): quad -> distância ao centro do UV ×2; cone/anel -> UV.v
    uv = no(mat, "MaterialExpressionTextureCoordinate", -2000, 0)
    centro = no(mat, "MaterialExpressionConstant2Vector", -2000, 120, r=0.5, g=0.5)
    dist = no(mat, "MaterialExpressionDistance", -1800, 50)
    liga(uv, "", dist, "A")
    liga(centro, "", dist, "B")
    r_quad = no(mat, "MaterialExpressionMultiply", -1650, 50, const_b=2.0)
    liga(dist, "", r_quad, "A")
    uv_v = no(mat, "MaterialExpressionComponentMask", -1800, 200, r=False, g=True, b=False, a=False)
    liga(uv, "", uv_v, "")
    r = no(mat, "MaterialExpressionStaticSwitchParameter", -1500, 100, parameter_name="RaioPeloV", default_value=False)
    liga(uv_v, "", r, "True")
    liga(r_quad, "", r, "False")

    larg = escalar(mat, "LarguraBorda", 0.08, -2000, 300)
    op = escalar(mat, "OpacidadePreench", 0.18, -2000, 400)
    hz = escalar(mat, "PulsoHz", 4.0, -2000, 500)
    brilho = escalar(mat, "BrilhoBorda", 1.5, -2000, 600)
    arco = escalar(mat, "Arco_graus", 360.0, -2000, 1300)
    cor = vetor(mat, "Cor", (1.0, 0.57, 0.13), -2000, 700)
    cor_b = vetor(mat, "CorBorda", (1.0, 0.9, 0.67), -2000, 850)
    pc = no(mat, "MaterialExpressionParticleColor", -2000, 1000)
    dyn = no(mat, "MaterialExpressionDynamicParameter", -2000, 1150)
    if dyn is not None:
        set_prop(dyn, "param_names", ["Progresso", "Param2", "Param3", "Param4"])

    # ---- borda do círculo = smoothstep(1-L, 1-L/2, r) * (1 - smoothstep(0.98, 1, r))
    um_menos_l = no(mat, "MaterialExpressionOneMinus", -1400, 300)
    liga(larg, "", um_menos_l, "")
    meia = no(mat, "MaterialExpressionMultiply", -1400, 380, const_b=0.5)
    liga(larg, "", meia, "A")
    um_menos_meia = no(mat, "MaterialExpressionOneMinus", -1250, 380)
    liga(meia, "", um_menos_meia, "")
    ss1 = no(mat, "MaterialExpressionSmoothStep", -1050, 300)
    liga(um_menos_l, "", ss1, "Min")
    liga(um_menos_meia, "", ss1, "Max")
    liga(r, "", ss1, "Value")
    ss2 = no(mat, "MaterialExpressionSmoothStep", -1050, 450, const_min=0.98, const_max=1.0)
    liga(r, "", ss2, "Value")
    dentro = no(mat, "MaterialExpressionOneMinus", -900, 450)      # 1 dentro do círculo, 0 fora
    liga(ss2, "", dentro, "")
    borda_circ = mult(mat, ss1, "", dentro, "", -750, 350)

    # ---- máscara angular do cone (Arco_graus; 360 = círculo inteiro)
    d = no(mat, "MaterialExpressionSubtract", -1800, 1300, const_b=0.5)
    liga(uv, "", d, "A")
    dx = no(mat, "MaterialExpressionComponentMask", -1650, 1250, r=True, g=False, b=False, a=False)
    dy = no(mat, "MaterialExpressionComponentMask", -1650, 1350, r=False, g=True, b=False, a=False)
    liga(d, "", dx, "")
    liga(d, "", dy, "")
    atan = no(mat, "MaterialExpressionArctangent2", -1500, 1300)
    liga(dy, "", atan, "Y")
    liga(dx, "", atan, "X")
    ang = no(mat, "MaterialExpressionAbs", -1350, 1300)
    liga(atan, "", ang, "")
    meio = no(mat, "MaterialExpressionMultiply", -1800, 1450, const_b=3.14159265 / 360.0)
    liga(arco, "", meio, "A")
    folga = no(mat, "MaterialExpressionSubtract", -1200, 1350)
    liga(meio, "", folga, "A")
    liga(ang, "", folga, "B")
    folga_r = mult(mat, folga, "", r, "", -1050, 1350)          # distância ~linear até a borda reta
    dentro_arco = no(mat, "MaterialExpressionSmoothStep", -900, 1300, const_min=0.0, const_max=0.005)
    liga(folga_r, "", dentro_arco, "Value")
    ss_lado = no(mat, "MaterialExpressionSmoothStep", -900, 1450, const_min=0.0)
    liga(larg, "", ss_lado, "Max")
    liga(folga_r, "", ss_lado, "Value")
    nao_lado = no(mat, "MaterialExpressionOneMinus", -750, 1450)
    liga(ss_lado, "", nao_lado, "")
    lado1 = mult(mat, nao_lado, "", dentro_arco, "", -600, 1400)
    lado2 = mult(mat, lado1, "", dentro, "", -450, 1400)
    e_circulo = no(mat, "MaterialExpressionSmoothStep", -1200, 1550, const_min=359.0, const_max=360.0)
    liga(arco, "", e_circulo, "Value")
    nao_circulo = no(mat, "MaterialExpressionOneMinus", -1050, 1550)
    liga(e_circulo, "", nao_circulo, "")
    borda_lado = mult(mat, lado2, "", nao_circulo, "", -300, 1450)
    # com Arco_graus = 360 a máscara do arco vira 1 em todo lugar
    arco_ou_tudo = no(mat, "MaterialExpressionMax", -750, 1250)
    liga(dentro_arco, "", arco_ou_tudo, "A")
    liga(e_circulo, "", arco_ou_tudo, "B")
    bc_arco = mult(mat, borda_circ, "", arco_ou_tudo, "", -450, 350)
    borda = no(mat, "MaterialExpressionMax", -300, 400)
    liga(bc_arco, "", borda, "A")
    liga(borda_lado, "", borda, "B")

    # ---- preenchimento = dentro × arco × Op × (0.75 + 0.25 sin(t·Hz))  + progresso
    tempo = no(mat, "MaterialExpressionTime", -1400, 650)
    th = mult(mat, tempo, "", hz, "", -1250, 650)
    seno = no(mat, "MaterialExpressionSine", -1100, 650, period=1.0)   # period 1 = 1 ciclo por unidade
    liga(th, "", seno, "")
    pulso = no(mat, "MaterialExpressionMultiply", -950, 650, const_b=0.25)
    liga(seno, "", pulso, "A")
    base = no(mat, "MaterialExpressionAdd", -800, 650, const_b=0.75)
    liga(pulso, "", base, "A")
    p1 = mult(mat, dentro, "", op, "", -800, 550)
    preench = mult(mat, p1, "", base, "", -650, 600)
    ssp = no(mat, "MaterialExpressionSmoothStep", -900, 800)       # enche de dentro para fora
    liga(dyn, "Progresso", ssp, "Min")
    liga(dyn, "Progresso", ssp, "Max")
    liga(r, "", ssp, "Value")
    nao_p = no(mat, "MaterialExpressionOneMinus", -750, 800)
    liga(ssp, "", nao_p, "")
    prog = no(mat, "MaterialExpressionMultiply", -600, 800, const_b=0.15)
    liga(nao_p, "", prog, "A")
    prog_d = mult(mat, prog, "", dentro, "", -450, 800)
    soma = no(mat, "MaterialExpressionAdd", -450, 650)
    liga(preench, "", soma, "A")
    liga(prog_d, "", soma, "B")
    preench_t = mult(mat, soma, "", arco_ou_tudo, "", -300, 650)

    # ---- saída: emissive = borda·CorBorda·Brilho + preench·Cor ; opacity = max(borda·0.9, preench)·PC.A
    eb1 = mult(mat, borda, "", cor_b, "", -150, 300)
    eb = mult(mat, eb1, "", brilho, "", 0, 300)
    ep = mult(mat, preench_t, "", cor, "", -150, 650)
    em = no(mat, "MaterialExpressionAdd", 150, 400)
    liga(eb, "", em, "A")
    liga(ep, "", em, "B")
    liga_prop(em, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    b09 = no(mat, "MaterialExpressionMultiply", -150, 500, const_b=0.9)
    liga(borda, "", b09, "A")
    mx = no(mat, "MaterialExpressionMax", 0, 550)
    liga(b09, "", mx, "A")
    liga(preench_t, "", mx, "B")
    opac = mult(mat, mx, "", pc, "A", 150, 550)
    liga_prop(opac, "", unreal.MaterialProperty.MP_OPACITY)
    MEL.recompile_material(mat)
    EAL.save_loaded_asset(mat)
    log("criado M_VFX_Telegraph_Chao (confira SmoothStep/Arctangent2/StaticSwitch no editor)")


def criar_distorcao():
    if not CRIAR_DISTORCAO:
        return
    mat = novo_material("M_VFX_Distorcao")
    if mat is None:
        return
    set_prop(mat, "blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
    tentar("refraction mode", mat.set_editor_property, "refraction_method", unreal.RefractionMode.RM_PIXEL_NORMAL_OFFSET)
    uv = no(mat, "MaterialExpressionTextureCoordinate", -900, 0)
    pan = no(mat, "MaterialExpressionPanner", -750, 0, speed_x=0.1, speed_y=0.05)
    liga(uv, "", pan, "Coordinate")
    ruido = no(mat, "MaterialExpressionTextureSampleParameter2D", -550, 0, parameter_name="Ruido", texture=tex_padrao())
    liga(pan, "", ruido, "UVs")
    dyn = no(mat, "MaterialExpressionDynamicParameter", -550, 250)
    if dyn is not None:
        set_prop(dyn, "param_names", ["Forca", "Param2", "Param3", "Param4"])
    n = mult(mat, ruido, "RGB", dyn, "Forca", -300, 100)
    liga_prop(n, "", unreal.MaterialProperty.MP_NORMAL)
    zero = no(mat, "MaterialExpressionConstant", -300, 300, r=0.0)
    liga_prop(zero, "", unreal.MaterialProperty.MP_OPACITY)
    MEL.recompile_material(mat)
    EAL.save_loaded_asset(mat)
    log("criado M_VFX_Distorcao (opcional; troque Ruido por T_VFX_ruido_tile)")


# ------------------------------------------------------------------ 3) instâncias
def nova_mi(nome, pai):
    caminho = "%s/%s" % (PASTA_MI, nome)
    if EAL.does_asset_exist(caminho):
        mi = unreal.load_asset(caminho)
    else:
        mi = AT.create_asset(nome, PASTA_MI, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, pai)
    return mi


def lin(hexcor):
    r, g, b = GR.hex_linear(hexcor)
    return unreal.LinearColor(r, g, b, 1.0)


def criar_instancias(itens, texturas):
    mestres = {n: unreal.load_asset("%s/%s" % (PASTA_MAT, n)) for n in
               ("M_VFX_Aditivo", "M_VFX_Translucido_Blend", "M_VFX_Telegraph_Chao")}
    for n, m in mestres.items():
        if m is None:
            aviso("mestre ausente: %s (MIs dele serão puladas)" % n)
    branca = unreal.load_asset("/Engine/EngineResources/WhiteSquareTexture") or tex_padrao()
    for nome, pai_nome, emi in (("MI_VFX_Malha_Aditiva", "M_VFX_Aditivo", 2.0),
                                ("MI_VFX_Malha_Translucida", "M_VFX_Translucido_Blend", 1.0)):
        if mestres.get(pai_nome) is not None:
            mi = nova_mi(nome, mestres[pai_nome])
            MEL.set_material_instance_texture_parameter_value(mi, "Flipbook", branca)
            MEL.set_material_instance_scalar_parameter_value(mi, "Emissivo", emi)
            MEL.update_material_instance(mi)
            EAL.save_loaded_asset(mi)
    feitas = 0
    for c, ex, _total in itens:
        nome_pai = GR.MESTRE_POR_ARQUETIPO[c.arq]
        pai = mestres.get(nome_pai)
        if pai is not None:
            mi = nova_mi("MI_%s" % c.id, pai)
            tex = texturas.get(c.id)
            if tex is not None:
                MEL.set_material_instance_texture_parameter_value(mi, "Flipbook", tex)
            emissivo = GR.EMISSIVO_POR_SLOT[c.slot] * (1.0 if nome_pai == "M_VFX_Aditivo" else 0.5)
            MEL.set_material_instance_scalar_parameter_value(mi, "Emissivo", emissivo)
            MEL.set_material_instance_scalar_parameter_value(mi, "Suavidade", 0.05)
            MEL.set_material_instance_scalar_parameter_value(mi, "DepthFade_cm", 20.0)
            MEL.set_material_instance_vector_parameter_value(mi, "Cor", unreal.LinearColor(1, 1, 1, 1))
            MEL.update_material_instance(mi)
            EAL.save_loaded_asset(mi)
            feitas += 1
        if GR.tem_chao(ex) and mestres["M_VFX_Telegraph_Chao"] is not None:
            mic = nova_mi("MI_%s_Chao" % c.id, mestres["M_VFX_Telegraph_Chao"])
            MEL.set_material_instance_vector_parameter_value(mic, "Cor", lin(c.c1))
            MEL.set_material_instance_vector_parameter_value(mic, "CorBorda", lin(c.c3))
            arco = c.arco if (c.arq == "onda_cone" and c.arco) else 360.0
            MEL.set_material_instance_scalar_parameter_value(mic, "Arco_graus", float(arco))
            MEL.update_material_instance(mic)
            EAL.save_loaded_asset(mic)
    log("instâncias MI_<id> criadas/atualizadas: %d/30" % feitas)


# ------------------------------------------------------------------ principal
def main():
    dados, bal = GR.ler_dados()
    itens = GR.montar(dados, bal)
    if len(itens) != 30:
        aviso("esperava 30 skills, li %d" % len(itens))
    for p in (PASTA_TEX, PASTA_MAT, PASTA_MI):
        EAL.make_directory(p)
    texturas = {}
    for c, _ex, _t in itens:
        tex = importar_textura(c.s)
        if tex is not None:
            texturas[c.id] = tex
    log("texturas importadas: %d/30" % len(texturas))
    criar_aditivo()
    criar_translucido()
    criar_telegraph()
    criar_distorcao()
    criar_instancias(itens, texturas)
    log("fim. Próximo passo manual: montar NS_<id> seguindo docs/vfx/receitas_niagara.md")


main()
