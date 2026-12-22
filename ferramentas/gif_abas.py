import glob,pathlib
from PIL import Image
ordem=["aba_jogar","aba_herois","aba_missoes","aba_colecao","aba_loja","aba_interacao_personagens_pesquisa","aba_interacao_colecao_busca_filtro","aba_interacao_colecao_detalhe","aba_interacao_colecao_carrossel","aba_interacao_colecao_equipar","aba_interacao_colecao_fechar"]
ims=[]
for n in ordem:
    p=pathlib.Path("prova-abas")/(n+".png")
    assert p.exists(),p
    im=Image.open(p).convert("RGB"); assert im.size==(1920,1080),(p,im.size); ims.append(im.resize((960,540)))
ims[0].save("prova-abas/abas-interacoes.gif",save_all=True,append_images=ims[1:],duration=900,loop=0)
print("GIF",len(ims))
