# Mapa definitivo, plano por partes

Concept oficial: Art Master de Christopher, 12/12/2026 (ilha circular,
praça solar central com símbolo, anéis de rua e jardins, radiais, canal
turquesa com pontes, muralha baixa com esferas douradas, casas e templos
terracota nas bordas, vegetação densa, portões carmesim). Câmera decidida:
ortográfica, 75 graus, 20 m. Regra do Christopher: tudo que puder ser
modular deve ser, kit de peças reutilizáveis em MultiMesh dirigido por JSON.
Asset livre só com licença verificada CC0/MIT, manifesto e transformação
(`docs/assets-livres-manifesto.md`).

## Parte 1, feita nesta fatia (topologia visual e zoneamento)

Sem tocar colisão, spawns, zona, números ou atlas: o hash de colisão
congelado (`teste_mapa_fundido`) continua igual e a suíte passa.

- Chão 3D modular, sem sprite de chão (regra do Christopher: jogo 3D,
  imagem só como textura): lajes 2x2 m de pedra, pedra quente, grama e
  terra instanciadas pelo kit, disco da praça solar r8,2 m com faixa do
  muro baixo, anéis e 12 raios de bronze em volume, avenidas radiais de
  lajes de pedra até cada ponte, ruas em anel e jardins gramados pelo
  zoneamento do concept. Aneis em raio elíptico porque a ilha jogável
  atual é 66x54 m. A pintura de chão em imagem e o cache dela saíram.
- Kit modular dirigido por dados: `data/mapa_ilha_kit.json` (peças
  reutilizáveis em subpartes caixa/cilindro/cone/esfera, ou modelo GLB) +
  `arena3d/mapa_kit.gd`, que agrupa tudo por geometria+material em
  MultiMesh. Gerador reprodutível em `ferramentas/gerar_mapa_kit.py`.
  Peças: casa terracota, templo, portão carmesim, muro baixo, poste
  dourado, árvore, pinheiro, sebe, pedra de jardim, moita, e os modelos
  livres transformados `arvore_solar`, `pinheiro_solar`, `rocha_solar`,
  `arbusto_solar` (Kenney Nature Kit CC0 verificado, recolorido para a
  paleta solar, ver manifesto).
- Borda do concept: muralha baixa em volta da arena com vãos nos portões e
  nas bocas dos canais, postes com esfera dourada, 4 portões carmesim,
  12 casas e 4 templos fora da área jogável, anel de vegetação, disco de
  grama e saia de rocha assentando o distrito, mar turquesa em volta da
  ilha no lugar do abismo escuro. Cenário fica fora da área jogável ou
  sobre "vazio" já bloqueado, sem parede falsa nem colisão invisível
  (teste `teste_mapa_kit` confere).
- Paleta unificada no concept: canais turquesa, ruínas de pedra marfim,
  forjas viram casas de reboco creme, cristais da geleira viram marcos
  dourados, moitas e copas em verde vivo. Saem o gelo azul, o basalto
  escuro e a lava pintada, que não existem no concept.
- Moitas de gameplay agora leem posição e tamanho do JSON do kit (mesmas
  7, mesmos tamanhos, conferido em teste).

## O que falta, honesto

1. **Topologia jogável nova (o coração do concept) ainda não entrou.** A
   ilha jogável continua retangular 66x54 com 2 canais retos e 4 distritos
   por quadrante. A ilha circular r45 do graybox F0
   (`mapa-f0-graybox/`, 218 retângulos, testes próprios verdes) muda
   colisão, spawns, zona, bots e balanceamento de distância: é a parte 2,
   com gate do Christopher aprovando a topologia e QC do conselho, como o
   próprio relatório F0 pede. Nesta fatia os anéis e radiais são leitura
   visual sobre a topologia atual, não a topologia do concept.
2. Muro baixo interno da praça é faixa em volume baixo, não muro: muro ali
   criaria colisão nova ou parede falsa. Entra como sólido de verdade na
   parte 2, com os vãos nas radiais do F0.
3. Casas e templos do distrito são cenário de borda, fora do combate. No
   concept eles são cobertura jogável no anel externo: também parte 2,
   reusando as mesmas peças do kit como sólidos com fade.
4. Kit ainda é primitiva caixa/cilindro/esfera mais 4 modelos livres.
   Falta kit autoral de qualidade (telhado com beiral e cumeeira dourada
   de verdade, coluna com capitel, ponte em arco, vegetação em camadas)
   e variação por instância (cor de telha, desgaste) sem quebrar o
   agrupamento MultiMesh. Draw calls e triângulos precisam ser medidos
   na GPU do Christopher.
5. Água é cor chapada turquesa, sem shader de profundidade, espuma na
   margem nem movimento. Lajes do chão são caixas com textura triplanar,
   sem desgaste por peça nem junta em relevo de verdade.
6. Vegetação dentro da arena continua escassa (moitas e troncos atuais):
   jardins do anel precisam de árvores, sebes e pedras jogáveis, o que
   depende da parte 2 para não criar parede falsa.
7. Prints desta fatia são do mapa sozinho, sem heróis nem HUD, na câmera
   75. Falta print em partida e o julgamento visual do Christopher e do
   conselho com o concept anexado.

## Partes seguintes propostas

- Parte 2: portar o gerador F0 para GDScript a partir do JSON da Ilha
  Solar, colisão/visão/navegação derivadas, hash conferido host/convidado,
  spawns e zona novos com testes, kit do parte 1 virando sólido onde o F0
  manda (muro interno, casas, templos, pontes do canal em anel).
- Parte 3: kit autoral de qualidade e vegetação densa integrada, variação
  visual quebrando a repetição dos 6 setores sem quebrar a simetria
  jogável medida.
- Parte 4: água com shader, lajes com desgaste e variação, fade
  pontilhado em parede alta, medição de performance e prints finais
  720p/1080p na câmera 75 para o gate.
