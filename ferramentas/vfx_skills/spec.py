# Gera assets/vfx/skills/vfx_skills.json: fonte única do pacote de VFX de skills.
import json, sys
repo = sys.argv[1]
B = json.load(open(f"{repo}/data/balance.json"))
PAL = {  # cor principal (COL do skills_<h>.gd), secundária, núcleo
 "war": ["#ffc766", "#ff6a1f", "#fff4d6"],
 "arc": ["#ccff80", "#3fbf6a", "#f4ffe0"],
 "mag": ["#8ce0ff", "#2f7dff", "#f0fbff"],
 "dk":  ["#b866ff", "#3a0f6e", "#f3e6ff"],
 "brom":["#ff8c40", "#ff4026", "#fff0c8"],
 "ves": ["#54f0ff", "#9a4dff", "#f0ffff"],
}
# arquétipo de cada skill + VFX que o código chama hoje (grep em herois/skills_<h>.gd, main @ ac8760d)
A = {
 ("war","b"): ("corte_arco", ["slash_branco (próprio)", "corte_impacto (próprio, 3º golpe)", "fx.slash procedural"]),
 ("war","q"): ("onda_cone", ["vento_chao (SÓ terceiro, desligado: USE_THIRD_PARTY=false)", "telegraph de área"]),
 ("war","e"): ("escudo", ["escudo_runico (próprio)"]),
 ("war","r"): ("impacto_salto", ["corte_impacto (próprio)", "espada_fogo (SÓ terceiro, desligado)", "fx.ring"]),
 ("war","s"): ("rastro_dash", ["nenhum flipbook (só fantasma/partículas do dash genérico)"]),
 ("arc","b"): ("projetil_flecha", ["fx.burst procedural", "projétil desenhado"]),
 ("arc","q"): ("projetil_perfurante", ["fx.slash procedural", "projétil desenhado"]),
 ("arc","e"): ("armadilha", ["fx.ring procedural"]),
 ("arc","r"): ("chuva_area", ["fx.ring procedural", "telegraph de área"]),
 ("arc","s"): ("rastro_dash", ["nenhum flipbook"]),
 ("mag","b"): ("projetil_orbe", ["rajada_gelo (próprio)", "explosao_gelo (próprio, hit)"]),
 ("mag","q"): ("projetil_lanca", ["flecha_gelo (próprio)", "explosao_gelo (próprio, hit)"]),
 ("mag","e"): ("muro", ["muro_gelo_surge (próprio)", "fx.ring/burst"]),
 ("mag","r"): ("zona_area", ["anel_gelo (próprio)", "espada_gelo (SÓ terceiro, desligado, vfx_loop)"]),
 ("mag","s"): ("blink", ["vortice_gelo (próprio)"]),
 ("dk","b"):  ("projetil_orbe", ["orbe_roxo (SÓ terceiro, desligado)", "explosao_roxa (próprio, hit)", "sprite orb"]),
 ("dk","q"):  ("corrente", ["correntes (próprio)", "sprite chain"]),
 ("dk","e"):  ("portal_marca", ["espiral_roxa (próprio)", "domo_roxo (SÓ terceiro, desligado)", "sprite circle"]),
 ("dk","r"):  ("buraco_negro", ["buraco_negro (próprio, loop)", "explosao_roxa (próprio, fim)"]),
 ("dk","s"):  ("rastro_dash", ["fx.burst procedural"]),
 ("brom","b"):("impacto_martelo", ["impacto_fogo (próprio)", "fx.slash"]),
 ("brom","q"):("onda_anel", ["martelada_chao (próprio)"]),
 ("brom","e"):("aura_rugido", ["cura_dourada (próprio)", "fx.ring x2"]),
 ("brom","r"):("transformacao", ["explosao_rocha (próprio)", "coluna_fogo (próprio)"]),
 ("brom","s"):("rastro_dash", ["nenhum flipbook"]),
 ("ves","b"): ("corte_arco", ["slash_branco (próprio)", "fx.slash", "explosao_roxa (passiva Sombra)"]),
 ("ves","q"): ("corte_x", ["fx.slash procedural"]),
 ("ves","e"): ("marca_alvo", ["espiral_roxa (próprio)", "fx.ring/burst"]),
 ("ves","r"): ("danca_laminas", ["corte_impacto (próprio)", "sprite circle", "fx.slash"]),
 ("ves","s"): ("blink", ["fx.burst procedural"]),
}
# grade e tempo do flipbook por arquétipo: (colunas, linhas, quadro_w, quadro_h, fps, loop, quadros_loop)
FB = {
 "corte_arco": (4,2,128,128,24,False,None), "corte_x": (4,2,128,128,22,False,None),
 "onda_cone": (4,2,192,128,16,False,None), "escudo": (4,2,128,128,14,True,[2,5]),
 "impacto_salto": (4,2,192,160,16,False,None), "rastro_dash": (4,2,192,96,24,False,None),
 "projetil_flecha": (4,1,128,48,20,True,[0,3]), "projetil_perfurante": (4,1,160,48,24,True,[0,3]),
 "projetil_orbe": (4,2,96,96,20,True,[0,7]), "projetil_lanca": (4,2,160,64,16,True,[0,7]),
 "armadilha": (4,2,128,128,14,True,[4,7]), "chuva_area": (4,2,192,192,14,True,[2,7]),
 "zona_area": (4,2,192,192,12,True,[3,4]), "muro": (4,2,128,192,14,False,None),
 "blink": (4,2,128,160,20,False,None), "corrente": (4,2,192,96,16,False,None),
 "portal_marca": (4,2,128,128,14,True,[2,7]), "buraco_negro": (4,2,192,192,12,True,[1,2]),
 "impacto_martelo": (4,2,160,128,16,False,None), "onda_anel": (4,2,192,160,14,False,None),
 "aura_rugido": (4,2,160,160,14,False,None), "transformacao": (4,2,160,224,12,False,None),
 "marca_alvo": (4,2,96,96,12,True,[0,7]), "danca_laminas": (4,2,160,160,18,False,None),
}
ORC = {  # orçamento de partículas vivas no pico (Niagara CPU / GPUParticles3D), pensando em 8 heróis na tela
 "corte_arco": 40, "corte_x": 48, "onda_cone": 90, "escudo": 40, "impacto_salto": 140, "rastro_dash": 60,
 "projetil_flecha": 24, "projetil_perfurante": 40, "projetil_orbe": 36, "projetil_lanca": 48, "armadilha": 40,
 "chuva_area": 160, "zona_area": 180, "muro": 90, "blink": 70, "corrente": 50, "portal_marca": 60,
 "buraco_negro": 200, "impacto_martelo": 60, "onda_anel": 120, "aura_rugido": 90, "transformacao": 200,
 "marca_alvo": 24, "danca_laminas": 120,
}
out = {"_LEIA": "Pacote de VFX das skills (fonte única). Gerado por ferramentas/vfx_skills/spec.py a partir de data/balance.json e do código em herois/. Cores = COL de cada skills_<heroi>.gd. Arte 100% procedural própria (sem asset de terceiros).",
       "camera": {"jogo_graus": 50.0, "referencia_graus": 60.0, "ppm": 24.0}, "skills": []}
for h in ["war","arc","mag","dk","brom","ves"]:
    for slot in ["b","q","e","r","s"]:
        S = B[h]["skills"][slot]
        arq, atual = A[(h,slot)]
        c,r,fw,fh,fps,loop,lq = FB[arq]
        sid = f"{h}_{slot}"
        tim = {k: S[k] for k in ("recarga","atraso","duracao","raio","alcance","arco","velocidade","raio_final") if k in S}
        out["skills"].append({
          "id": sid, "heroi": h, "nome_heroi": B[h]["heroi"], "slot": slot, "nome": S.get("nome",""),
          "indicador": S.get("indicador",""), "desc": S.get("desc",""), "balance": tim,
          "arquetipo": arq, "vfx_atual_no_codigo": atual, "cores": PAL[h],
          "flipbook": {"arquivo": f"res://assets/vfx/skills/{h}/{sid}_sheet.png", "colunas": c, "linhas": r,
                       "quadros": c*r, "quadro_w": fw, "quadro_h": fh, "fps": fps, "loop": loop, "quadros_loop": lq,
                       "alpha": "reto (straight), fundo transparente, sem premultiplicar"},
          "godot": {"spriteframes": f"res://assets/vfx/skills/{h}/{sid}_frames.tres",
                    "processo": f"res://assets/vfx/skills/{h}/{sid}_processo.tres"},
          "orcamento_particulas": ORC[arq],
        })
json.dump(out, open(f"{repo}/assets/vfx/skills/vfx_skills.json","w"), ensure_ascii=False, indent=1)
print(len(out["skills"]), "skills")
