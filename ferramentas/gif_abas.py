import glob,pathlib
from PIL import Image
ordem=["aba_jogar","aba_herois","aba_missoes","aba_colecao","aba_loja","interacao_personagens_pesquisa","interacao_colecao_busca_filtro","interacao_colecao_detalhe","interacao_colecao_carrossel","interacao_colecao_equipar","interacao_colecao_fechar"]
ims=[]
for n in ordem:
    p=pathlib.Path("prova-abas")/(n+".png")
    assert p.exists(),p
    im=Image.open(p).convert("RGB"); assert im.size==(1920,1080),(p,im.size); ims.append(im.resize((960,540)))
ims[0].save("prova-abas/abas-interacoes.gif",save_all=True,append_images=ims[1:],duration=900,loop=0)
print("GIF",len(ims))
