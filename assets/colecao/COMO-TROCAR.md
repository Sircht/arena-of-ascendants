# Molduras de avatar e adornos de nome

| Item | Arquivo | Quem tem |
|---|---|---|
| Moldura Beta | `beta/moldura-beta.png` | pacote beta |
| Adorno Beta | `beta/adorno-beta.png` | pacote beta |
| Moldura Primeira Luz | `primeira_luz/moldura-primeira-luz.png` | quem tem o prêmio da carta Primeira Luz |
| Adorno Primeira Luz | `primeira_luz/adorno-primeira-luz.png` | quem tem o prêmio da carta Primeira Luz |

Nomes, textos e medidas ficam em `data/colecao.json` (`pacote_beta` e
`pacote_primeira_luz`); o inglês, em `data/idioma_en.json`. Os desenhos editáveis
estão em `fontes/` (SVG).

Para trocar uma arte, salve o PNG por cima com o mesmo nome. Se o desenho mudar de
lugar, ajuste só o número no `colecao.json`:

- **Moldura** (quadrada, fundo e centro transparentes): `abertura` = [x, y, largura,
  altura] do buraco da foto, em fração da imagem.
- **Adorno** (faixa deitada, sem nome desenhado): `miolo` = [começo, fim] do espaço
  livre para o nome, em fração da largura.

Para conferir: `ferramentas/print_molduras.gd` gera os prints das telas e a prova de
leitura em 24, 32 e 48 px.
