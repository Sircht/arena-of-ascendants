# Barra, seta, overlay e numeros

Fatia local na branch bapbap-loop-local, sem push e sem merge.

## Causa
A barra seguia o pivo da simulacao. No dash, cabeca e peito inclinam e avancam em relacao ao pivo, entao nome, titulo, barra e seta pareciam soltos do boneco.

## Correcao
- Ancora da barra, nome e titulo usa pose animada do GLB: cabeca 0,45, peito 0,35 e quadril 0,20, projetada pela camera, com folga de 0,32 m acima do topo estimado da cabeca.
- Seta de mira, arcos de guarda e carga e numeros nascem do eixo do tronco animado.
- Seta da zona e setas fora da tela funcionam tambem no render 3D, usando a mesma ancora.
- Barra segmentada em 5 partes, verde para jogador e aliado, rosa vermelho para inimigo, vida fantasma e escudo.
- Numeros maiores e grossos, contorno forte, agrupamento de ticks repetidos, limite de 24 textos e separacao horizontal e vertical entre numeros do mesmo heroi.
- Overlay fora da zona em rosa violeta configuravel em data/balance.json, cor [0,78, 0,22, 0,52], sem voltar ao veu pesado reprovado.

## Medicao
Ferramenta ferramentas/print_barra_dash.gd, Valeron, dash nas 8 direcoes, 18 quadros por direcao, 144 quadros medidos.
Resultado: erro barra max 0,000 px, erro seta max 0,000 px, pose menos pivo max 69,491 px.
Ressalva: erro zero prova a ligacao quadro a quadro com a mesma ancora, nao e prova independente contra a malha. O julgamento visual vem dos prints e do video.

## Evidencias locais
Pasta ~/workspace/arena-of-ascendants-work/prints-barra-dash/
- contato-8-direcoes.jpg
- war_dash_*.png nas 8 direcoes
- medicao-war.csv
- barra-dash.mp4, 8,23 s, corte do Movie Maker
- zona_t55_1280x720.png e zona_fora_skill_1280x720.png

Render local por software prova composicao e sequencia, nao prova FPS nem sensacao na GPU do Christopher.

## Suite
Godot 4.7 headless, ferramentas/testar.gd, TUDO OK, exit 0.
