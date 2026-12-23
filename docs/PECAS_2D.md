# Peças 2D dos efeitos

As imagens 2D dos efeitos de skill são arquivos de arte prontos, não saem de script. Os scripts antigos (`ferramentas/gerar_pecas_2d.py`, `ferramentas/daiken/pecas_2d.py`, `ferramentas/valeron/pecas_2d.py`, `ferramentas/atlas/pecas2d.py`) guardam só o desenho anterior e gravam em `_arquivo/`.

| Pasta | Peças | Quem usa |
|---|---|---|
| `assets/vfx/pecas_2d/` | `corte_lua`, `estouro`, `riscos`, `poeira`, `chama` | Daiken, Valeron, Vesper, Atlas (o Brom não usa) |
| `assets/vfx/daiken/` | `palma`, `volta`, `carimbo`, `ondas` | Daiken |
| `assets/vfx/valeron/` | `corte_fogo`, `coroa`, `fenda`, `leao` | Valeron |
| `assets/vfx/proprios/` | `atlas_arco`, `atlas_constelacao`, `atlas_estrela`, `atlas_orbita`, `atlas_rachadura`, `atlas_fenda`, `atlas_poeira` | Atlas |

## Formato

- PNG RGBA com fundo transparente de verdade. Mantenha o nome e o tamanho do arquivo que está no jogo.
- Folha de 4 colunas x 2 linhas (8 quadros), da esquerda para a direita e de cima para baixo. As do Atlas têm 1 quadro, e `atlas_poeira` tem 4 em uma linha.
- Em cinza, porque o jogo pinta com a paleta do herói: cerca de 22% de brilho = contorno, 55% = cor do herói, branco = núcleo. Só `atlas_rachadura`, `atlas_fenda` e `atlas_poeira` são coloridas.
- Nada pode vazar para o quadro vizinho. O centro da célula é o centro do golpe, e a frente é a direita.
- Em corte, a borda de fora do arco é o alcance: raio 0,93 da meia-célula. Se encolher, o golpe parece não chegar na vítima.
- `chama` é um ciclo: o quadro 8 emenda no 1.

## Conferir

Abra o projeto uma vez no Godot (ele reimporta as imagens) e grave a skill na câmera do jogo com `ferramentas/prova_efeitos.gd` (comandos em `docs/EFEITOS_SKILL.md`).
