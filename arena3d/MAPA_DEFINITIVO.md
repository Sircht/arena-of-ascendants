# Arena dos Anéis: o mapa padrão, 105 × 105 m

Mapa padrão do modo 3D (`jogo_base.gd`, `criar_mapa`): sem flag abre esta arena, `-- --ilha` abre a
Ilha-Templo antiga e `-- --pedraluz` a cidade antiga. A versão de 76 m está guardada no histórico do Git.

```
godot --path . arena3d/jogo_base.tscn
```

## 1. Planta

Grade de 70 × 70 células de 1,5 m (105 × 105 m). A ilha ocupa cerca de 102 m; o resto é a folga até a
borda da simulação. Escala: 24 px da simulação = 1 m. Tudo é espelhado em L-O.

```
   JARDIM (NO)            MIRANTE (N)             GELO (NE)
   platô, 3 rampas   platô neutro, 3 rampas   platô, 3 rampas
          \        \        arco N        /        /
 PRAÇA O ═ponte═ arco O   SELO SOLAR   arco L ═ponte═ PRAÇA L
 (time)   canal           (centro)            canal   (time)
          /        /        arco S        \        \
   DESERTO (SO)        COMPORTAS (S)            LAVA (SE)
   platô, 3 rampas    canal com ponte       platô, 3 rampas
```

- **Quadrantes**: jardim, gelo, deserto e lava, cada um com paleta, chão e props próprios. A divisa é
  orgânica e vem de `assets/arena3d/biomas/mapa_biomas.png`.
- **Centro**: disco solar de pedra clara e ouro, cercado por dois muros altos (O e L) e muretas (N e S).
- **Rotas**: 20 ligações entre 10 zonas (`ligacoes` no layout). Cortando qualquer uma, todo o resto
  continua ligado (teste L).
- **Gargalos**: 3 pontes de 6 m e 4 arcos. Todo gargalo tem volta pelos dois lados.
- **Altura**: 5 platôs de 1,7 m, cada um com 3 rampas de pedra. Beirada com pedras: para o corpo e deixa
  o tiro passar. De baixo não se enxerga quem está no alto longe da beirada; de cima se enxerga embaixo.
- **Construções e corredores**: seis lugares de cada lado, cada um com um ponto quente (`FLUXO` no layout).

  | Lugar | O que é | Quem embosca espera | Para onde se escapa |
  |---|---|---|---|
  | Claustro (norte) | corredor de 4 m entre muros, com a rampa do platô e uma porta no meio | mato atrás da porta | clareira ao norte ou canto da Ronda |
  | Pátio do Poço (noroeste e nordeste) | pátio de 8 × 9 m com 3 portas e o buff | mato no canto | Ronda ou estrada |
  | Vila do Norte | rua entre duas casas e o platô, com viela que volta por trás | mato na rua | Terraço ou praça do time |
  | Vila do Sul | rua entre casa e muro | mato atrás da casa | praça do time ou Esquina da Ponte |
  | Bazar (sul) | rua de 4 m entre muro e casa | pátio do buff | Ronda ou comportas |
  | Cais (sul do canal) | corredor na beira da água; o tiro passa por cima do canal | atrás da casa | meio do cais ou platô |

- **Emboscada, respiro e saída justa**: onde quer que o inimigo feche a passagem, sobra um caminho de até
  32 m até um respiro fora da vista; o lugar da emboscada também tem duas entradas. Conferido por teste.
- **Tiro**: mureta, tronco, pedra baixa e beirada param o corpo e deixam o tiro passar. Pedra média, muro
  alto, coluna e pedra grande param os dois (coluna, muro alto e pedra grande também param a visão).
- **Nascimentos**: 60 pontos; os 8 primeiros a 20 m ou mais um do outro, todos a 4 m ou mais.
- **Mirante** (ligado): do alto do platô norte se enxerga a até 18 m, mesmo atrás de parede.
- **Só marcadores, sem regra**: alavanca das comportas e encher ou secar os canais. A lava não dá dano.

## 2. Critérios de aceite (automáticos)

`teste_mapa_modular.gd`, `teste_fluxo_mapa.gd`, `teste_varredura_mapa.gd`, `teste_altura_mapa.gd`,
`teste_minimapa.gd` e `teste_travessia_60_bots.gd`.

| | Critério |
|---|---|
| A–C | dados válidos, peça apoiada no chão, colisões sem sobreposição |
| D | o desenho no chão fica dentro da colisão (+0,16 m) e cobre 60 % dela, em cada bioma |
| E | pontes com 4 m ou mais |
| F | tudo alcançável; as 3 pontes e as voltas dos canais abertas |
| G | caminho dos dois times ao centro igual (±3 %, até 10 s a 5 m/s); um nascimento de time não vê o outro; 60 pontos no FFA |
| H | nenhum ponto a mais de 8 m de uma cobertura |
| I | simetria espelhada |
| J | nenhuma reta livre maior que 50 m a até 10 m do centro |
| K, L | nenhum beco de 20 m² ou mais; nenhuma rota única |
| M, N | peça alta não esconde o herói da câmera (muro de corredor pode ir L-O se tiver até 2,4 m) |
| O | até 800 malhas e 320 colisões |
| P | caminho A* de cada nascimento até o centro |
| Relevo | todo degrau tem beirada; visão de baixo para cima e de cima para baixo |
| Minimapa | dentro da tela, norte para cima, não entrega inimigo que o time não vê |
| Fluxo | cada ponto quente tem fuga, respiro escondido a até 24 m e emboscada que dá para contestar |
| Varredura | um bot solto em cada lugar apertado (a cada 0,5 m) sempre sai: não existe fresta que prende |
| 60 bots | os 60 atravessam o mapa sem parar 3 s no mesmo metro, sem empilhar, e a luta de 60 termina |

## 3. Peças e desenho

- Peças com `"bioma": true` em `kit_modular.json` trocam de modelo conforme o lugar. Os modelos ficam em
  `assets/arena3d/biomas/<bioma>.glb` (uma malha por peça e a versão leve `<peca>_lod1`).
- `props_biomas.gd` desenha tudo em MultiMesh por setor de 35 m, com um material só
  (`shaders/prop_bioma.gdshader`) e um atlas de 4 pinceladas. A sombra sempre usa o modelo leve.
- O chão é uma malha só, pintada por `shaders/piso_biomas.gdshader`. Cores e tamanhos das manchas em
  `biomas_piso.json` (`paleta` e `medidas`).
- `relevo_mapa.gd` guarda altura, rampas e beiradas.

## 4. Como editar

1. Mude `ferramentas/mapa/layout.py` (só o lado oeste; o leste é espelho).
2. `python3 ferramentas/mapa/gerar_arena.py --planta planta.png` confere as regras e grava o layout. Se
   achar problema, avisa e não grava.
   Mudou só peça ou trilha: `python3 ferramentas/mapa/pintar_arena.py --so-mapas` refaz trilhas e minimapa.
3. Se mudou a forma da ilha ou dos canais, repinte: `python3 ferramentas/mapa/pintar_arena.py`.
4. Peças: `python3 ferramentas/blender/props_biomas.py` (precisa de `pip install bpy`).
5. `godot --headless --path . --import` e depois `ferramentas/testar.bat`.

Peso e fotos de cada vista:
`godot --path . --resolution 1280x720 -s res://ferramentas/medir_mapa.gd -- --saida medida.json --fotos pasta`
(`--vistas claustro:-12:-24,cais:-10:41` olha outros lugares, em metros). Para repetir a luta dos 60 bots
com várias sementes: `godot --headless --path . -s res://ferramentas/testar_sementes.gd -- 1 20`.

## 5. Decisões que ficam para o Christopher (dá para voltar atrás)

- Altura do platô (1,7 m) e a regra de visão de baixo para cima: `RELEVO_CFG` no layout.
- Mirante ligado com raio de 18 m: `mecanicas.mirante`.
- Regras da alavanca e dos canais: só marcadores.
- Minimapa no canto de baixo à direita: `QUADRO` em `interface/minimapa.gd`.

## 6. Heróis novos nesta branch

Lyra (arc) e Thalion (mag) em 3D, feitos por `ferramentas/blender/heroi_lyra.py` e
`heroi_thalion.py` sobre `heroi_base.py`, no mesmo padrão dos GLB atuais (uma malha por osso,
rig em T, materiais lisos, clipes a 24 fps). Blocos `arc` e `mag` em `data/herois_3d.json`;
`vel_ref` medido pelo `teste_passada`. QC de vistas: `-s res://ferramentas/print_heroi_vistas.gd
-- <pasta> <classe> [glb|-] [vizinho] [poses]`.

