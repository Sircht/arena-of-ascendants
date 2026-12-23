# Avatares, molduras e adornos de nome

## Avatares (imagens de perfil)

`avatares/<herói>.webp` (um por herói, grátis) e `brasa` e `eclipse` (exclusivos da loja,
bloqueados até o id entrar em `colecao` no perfil da conta). Nomes e caminhos: `data/colecao.json`,
bloco `avatares`. Herói em `herois_sem_avatar` usa o retrato antigo: quando a arte chegar, tire da
lista e ponha o caminho em `herois`.

Para trocar, salve por cima com o mesmo nome: quadrado de 512x512, com fundo pintado e sem
borda. O jogo recorta em círculo quando há moldura: rosto no meio, olhos e boca longe do topo e
da base, nada importante nos cantos. Confira em 32 e 48 px.

## Molduras e adornos

| Item | Arquivo | Quem tem |
|---|---|---|
| Moldura Beta | `beta/moldura-beta.png` | pacote beta |
| Adorno Beta | `beta/adorno-beta.png` | pacote beta |
| Moldura Primeira Luz | `primeira_luz/moldura-primeira-luz.png` | quem tem o prêmio da carta Primeira Luz |
| Adorno Primeira Luz | `primeira_luz/adorno-primeira-luz.png` | quem tem o prêmio da carta Primeira Luz |
| Molduras novas | `molduras/moldura-*.png` | ninguém ainda: aparecem bloqueadas, com "Em breve" |

Nomes, textos e medidas ficam em `data/colecao.json` (`pacote_beta`,
`pacote_primeira_luz` e `molduras_novas`); o inglês, em `data/idioma_en.json`. As peças são
modelos 3D feitos por código em `fontes/` (Python com o módulo `bpy` do Blender):

    python fontes/molduras.py beta 1024 40 pasta     (gera pasta/beta.png)
    python fontes/adornos.py adorno_beta 1536 32 pasta
    python fontes/acabar.py pasta beta adorno_beta   (contorno e brilho: nome_f.png)

Para liberar uma moldura nova, basta o id dela entrar em `colecao` no perfil da conta.

Para trocar uma arte, salve o PNG por cima com o mesmo nome. Se o desenho mudar de
lugar, ajuste só o número no `colecao.json`:

- **Moldura** (quadrada, fundo e centro transparentes): `abertura` = [x, y, largura,
  altura] do buraco redondo da foto, em fração da imagem. `folga` = quanto a moldura passa do
  espaço da foto (1.32 = 32% maior), para o rosto não encolher.
- **Adorno** (faixa deitada, sem nome desenhado): `miolo` = [começo, fim] do espaço
  livre para o nome, em fração da largura.

Para conferir: `ferramentas/print_molduras.gd` gera os prints das telas e a prova de
leitura em 24, 32 e 48 px.
