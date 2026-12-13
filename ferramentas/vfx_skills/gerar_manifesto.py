import json, glob, os, sys
R = sys.argv[1]
tex = json.load(open(f"{R}/docs/vfx/texturas_chatgpt.json"))["texturas"]
proc = "Procedural própria: gerada por script do repositório nesta sessão (2026-12-13), sem entrada de terceiros"
itens = []
def add(caminho, origem, gerador, pode=True, obs=""):
    itens.append({"asset": caminho, "origem": origem, "gerador": gerador, "licenca": "Do projeto (LICENSE: todos os direitos reservados, Christopher Tavares)",
                  "atribuicao_exigida": "nenhuma", "pode_ir_para_repo_publico": pode, "obs": obs})
for p in sorted(glob.glob(f"{R}/assets/vfx/skills/*/*_sheet.png")) + sorted(glob.glob(f"{R}/assets/vfx/skills/texturas/*.png")):
    add(os.path.relpath(p, R), proc, "ferramentas/vfx_skills/gerar_flipbooks.py (seed fixa)")
for n in ["vento_chao", "espada_fogo", "espada_gelo", "orbe_roxo", "domo_roxo"]:
    add(f"assets/vfx/proprios/{n}.png", proc, "ferramentas/vfx_skills/gerar_flipbooks.py",
        obs="Substitui no jogo o PNG de mesmo nome de assets/vfx/terceiros (sem licença). Nenhum pixel derivado do de terceiros.")
for p in sorted(glob.glob(f"{R}/assets/vfx/skills/meshes/*")):
    add(os.path.relpath(p, R), proc, "ferramentas/vfx_skills/gerar_meshes.py")
for p in sorted(glob.glob(f"{R}/assets/vfx/skills/*/*.tres")) :
    add(os.path.relpath(p, R), proc, "ferramentas/vfx_skills/gerar_recursos_godot.py")
add("shaders/vfx_flipbook.gdshader", "Escrito nesta sessão", "à mão")
pend = [{"asset": t["arquivo"], "id": t["id"], "origem": "ChatGPT (a gerar pela Muse)", "status": "NÃO GERADO",
         "licenca": "Termos da OpenAI: usuário é dono da saída (conferir versão vigente no dia)", "atribuicao_exigida": "nenhuma",
         "pode_ir_para_repo_publico": "só depois de registrar data, modelo, prompt e passar no QC",
         "registrar": {"data": None, "modelo": None, "prompt": t["prompt"], "conta": "Christopher"}} for t in tex]
externos = [
 {"pacote": "Google Drive", "status": "BLOQUEADO", "detalhe": "Sem conector do Drive nesta sessão e sem Google Drive for Desktop no PC (sem G:, sem pasta Meu Drive, processo GoogleDriveFS parado). Nenhum pacote do Drive foi visto nem usado."},
 {"pacote": "C:\\Users\\chris\\Downloads\\Pixel Art Top Down - Basic v1.1.2", "status": "NÃO USAR", "detalhe": "Só Document.pdf e Changelog.txt; nenhum arquivo de licença encontrado. Licença não verificada."},
 {"pacote": "C:\\Users\\chris\\Downloads\\Resource Boy - Denim Textures", "status": "NÃO USADO", "detalhe": "Tem License.txt, mas não foi lido nesta sessão e o conteúdo (tecido jeans) não serve para VFX."},
 {"pacote": "assets/vfx/terceiros/ (no repositório)", "status": "P0 — SEM LICENÇA E PUBLICADO", "detalhe": "48 arquivos rastreados pelo git (commit 9d70096) num repositório PÚBLICO, recortados do Pinterest sem licença (um com marca 'Ruppenem'). O código não usa (USE_THIRD_PARTY=false), mas estão publicados. Nada foi mudado aqui; decisão do dono: remover do repo e do histórico ou obter licença."},
 {"pacote": "BAPBAP", "status": "SÓ REFERÊNCIA", "detalhe": "Nenhum asset, cor ou forma copiado; usado só como ideia de legibilidade."},
]
out = {"_LEIA": "Manifesto de licenças do pacote de VFX das skills. Gerado em 2026-12-13.", "proprios": itens, "chatgpt_pendentes": pend, "externos_verificados": externos}
json.dump(out, open(f"{R}/docs/vfx/manifesto_licencas.json", "w"), ensure_ascii=False, indent=1)
print(len(itens), "próprios;", len(pend), "pendentes ChatGPT;", len(externos), "externos")
