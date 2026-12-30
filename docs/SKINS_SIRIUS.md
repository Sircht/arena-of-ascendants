# Skins do Sirius e do Raijin

O modelo não tem imagem dentro. Tudo que se vê vem de PNGs soltos e de cores escritas em um arquivo de dados, então uma skin nova é uma pasta e um bloco de texto.

## Os PNGs (`assets/sirius/pele/normal/`)

| Arquivo | O que é |
|---|---|
| `sirius_cor.png` | cor do mago, 2048x2048 |
| `sirius_brilho.png` | o que acende no mago: preto não acende |
| `raijin_cor.png` | cor do lobo, sem transparência |
| `raijin_solidez.png` | transparência do lobo em cinza: branco aparece inteiro, preto some |
| `raijin_brilho.png` | rachaduras, olhos e cristal que acendem |

Os mapas `assets/sirius/pele/_mapa/sirius_mapa.png` e `raijin_mapa.png` mostram onde fica cada parte do corpo. Servem de guia por baixo da pintura e não entram no jogo.

Bom saber antes de pintar:

- Mantenha o arquivo quadrado e as partes no mesmo lugar. O tamanho pode mudar.
- As mechas da juba dividem 6 desenhos, as do peito 4 e as da cauda 4: pintar um muda todas que o usam. A raiz fica em cima.
- Os lados esquerdo e direito de braços, pernas e patas usam o mesmo desenho.
- Pinte um pouco para fora do contorno, para não aparecer emenda.

## Skin nova

1. Crie `assets/sirius/pele/<nome>/` só com os PNGs que mudam, com os mesmos nomes. O que faltar vem da normal.
2. Em `data/skins_sirius.json`, dentro de `skins`:

```json
"skin_sirius_exemplo": {
  "nome": "Exemplo",
  "texturas": "res://assets/sirius/pele/exemplo",
  "cores": { "raio": "ff5a3d", "contorno_cheio": "ffb095" }
}
```

3. Abra o projeto no Godot uma vez, para ele importar os PNGs.
4. Veja o resultado sem abrir partida, com `skin=` na foto:
   `godot --path . -s res://ferramentas/print_sirius.gd -- saida sirius lobo n=1 skin=skin_sirius_exemplo`

Todas as cores e o que cada uma pinta estão no `_LEIA` do arquivo. O vermelho de perigo do inimigo não muda com a skin.

Cor dos impactos e faíscas das skills: `variantes` em `data/efeitos_skill/sirius.json` (ver `EFEITOS_SKILL.md`). Para a skin aparecer na Coleção ela ainda precisa do item em `data/colecao.json`, da splash e do ícone, como as dos outros heróis.

## Cuidado

`ferramentas/sirius/gerar.py` e `ferramentas/raijin/gerar.py` refazem os PNGs da pele **normal** por cima. Se ela foi pintada à mão, use `--so-clipes`, que só mexe nas animações. As pastas das skins eles nunca tocam.
