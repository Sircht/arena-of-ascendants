# Parede do Atlas, chão rachado deformado com fade

Pacote local, sem subir ainda. Não aplicar arquivo inteiro sobre a main atual,
mesclar seletivo conferindo a main do dia, porque a base local é antiga e a
parede perfeita do Atlas já foi restaurada na build-207 separada do gelo do
Thalion.

## O que entra

- `pacote/assets/atlas/chao_rachado_atlas.png`, desenho editável 1024 com alfa,
  cratera central, fissuras grossas com borda clara de placa levantada e veio
  ciano fino. Trocar o PNG troca a rachadura, sem mexer em código.
- `pacote/assets/atlas/chao_rachado_atlas.gdshader`, deformação de verdade na
  malha: placas do chão levantam em alturas próprias perto do pilar, a marca
  abre para fora ao surgir, relaxa ao sumir e apaga com fade.
- `pacote/arena3d/chao_rachado_atlas.gd`, nó modular com pool de marcas. Lê
  `sim.walls` e só desenha onde `atlas_pilar` é verdadeiro. Gelo do Thalion
  nunca vira marca do Atlas.
- `pacote/data/atlas_parede_chao_rachado.json`, todos os números: raio da marca
  1,55 m, deformação 0,16 m, surgir em 0,32 s, fade de sumir em 0,65 s,
  escala inicial 0,55, exagero ao surgir 1,08 e brilho ciano 0,55.
- `pacote/assets/atlas/3d/pilar_atlas.glb` e pintura, o model do pilar de pedra
  perfeita já aprovado, 4 pilares, centro primeiro, espaçamento 1,87 m.
- `pacote/ferramentas/testes/teste_atlas_chao_rachado.gd`, teste da curva de
  surgir, firme e sumir com fade, mais existência de textura, shader e dados.
- `pacote/ferramentas/gerar_prova_chao_rachado.py`, gera a textura e a prova
  visual local de novo se precisar ajustar o desenho.

## Tempos do efeito

1. Pilar nasce, marca aparece pequena em 0,32 s, chão racha, placas levantam
   deformadas e a marca abre com leve exagero antes de assentar.
2. Parede firme, marca cheia embaixo de cada pilar, veio ciano discreto.
3. Nos últimos 0,65 s a marca apaga com fade suave e a deformação relaxa,
   o chão volta ao lugar sem piscar e sem sumir de uma vez.

## Ligação no jogo, trecho seletivo

No `arena3d/jogo_base.gd` atual, onde o render já separa `atlas_pilar` de
gelo, criar o nó uma vez e chamar por quadro:

```gdscript
var chao_rachado := ChaoRachadoAtlas.new()
add_child(chao_rachado)
# dentro do sincronizar das paredes, depois de separar atlas_pilar de gelo:
chao_rachado.sincronizar(sim.walls, func(x, y): return _mundo(x, y))
```

Esconder fora de luta junto com os pools de parede existentes, do mesmo jeito
que o gelo já esconde. Gameplay intacto: colisão, knockup, dano 70,
atordoamento 0,7 s, empurrão 260 e duração seguem os números do balance.

## Prova e limite honesto

Print e GIF são render local de simulação dos tempos e da deformação, não são
captura do Godot. O pilar desenhado na prova é simplificado, o model real é o
GLB do pacote. Godot não rodou aqui, então verde final pede suíte, Actions e
playtest do Christopher vendo surgir, firme e sumir com fade a 60 graus.
Conferir também z-fighting com o chão de cada bioma e leitura sobre lava,
gelo, areia e jardim antes de subir.
