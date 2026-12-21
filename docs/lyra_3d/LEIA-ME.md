# Lyra 3D: modelo, animações e provas

Modelo novo da Lyra, feito do zero por script (malha, UV, pintura, rig e animações). Nenhum asset de terceiros.

## Como regerar
```bash
python3.13 -m venv .venv
.venv/bin/pip install bpy==5.3.1 pillow numpy
.venv/bin/python ferramentas/blender/lyra/gerar_lyra.py
.venv/bin/python ferramentas/blender/lyra/validar_lyra.py
godot --headless --path . --import
```
- Com Blender 5.x instalado: `blender -b -P ferramentas/blender/lyra/gerar_lyra.py`.
- `--mantem-pintura` regera o GLB sem repintar (preserva retoque feito à mão em `pintura_lyra.png`).
- `--blend arquivo.blend` salva também a cena para abrir no Blender.
- O Godot usa `lyra_pintura_lyra.png`; o script grava os dois PNGs iguais.

## Onde mudar
| Quero mudar | Arquivo |
|---|---|
| Altura de perna e tronco, fundura | `ferramentas/blender/lyra/esqueleto.py`, bloco **proporção** |
| Formas (cabelo, flores, saia, arco) | `modelo.py` |
| Cores e desenhos | `pintura.py` (`PALETA`) |
| Poses e tempos | `animacao.py` |
| Qual clipe toca em cada skill | `data/herois_3d.json`, bloco `arc` |

## Skills reais e clipes
| Skill (repo) | Clipe | Leitura |
|---|---|---|
| Básico toque | `attack` | puxa curto, solta no quadro 4, segura a saída |
| Básico carregado | `charge` + `attack_carregado` | puxa em 1,0 s, segura tremendo pouco, solta com o corpo para trás |
| Q Flecha Perfurante | `q_perfurante` | afunda e solta em linha, avanço baixo |
| E Armadilha | `trap` | agacha e arremessa rente ao chão |
| R Chuva de Flechas | `ult` | mergulha, mira o céu, solta; dano em 0,70 s |
| SHIFT Rolamento | `dash` + `land` | mortal para trás e pouso agachado |
| Locomoção | `idle`, `run`, `walk`, `andar_mirando` | |
| Estados | `hurt`, `stun`, `die` | |

## Provas
Imagens e GIFs desta pasta saem de `ferramentas/prova_lyra.gd` (vitrine com o material do jogo) e
`ferramentas/prova_lyra_partida.gd` (partida e Dojo de verdade). Arquivos com `_perto` usam a mesma câmera
do jogo aproximada (11 m de largura em vez de 32 m), só para dar para conferir o modelo.
