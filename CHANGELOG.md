# Changelog

Registro das mudanças relevantes do Arena of Ascendants, do mais recente
para o mais antigo. Builds de Windows são publicadas como releases
(`build-N`) a cada merge na `main`.

## 2026-12-11

- Artes próprias das cartas do Modo Caos ligadas ao jogo: 71 artes em pixel
  art detalhada em `assets/ui/cartas/<id>.png` (Ímã de Ouro e Pele de Magma
  geradas no mesmo estilo), desenhadas na janela da carta e nos ícones
  pequenos (build, placar, pódio, rivais).
- Cartas de herói no Modo Caos: 2 por personagem (83 cartas no total),
  únicas, bem mais prováveis no draft do dono (`peso_carta_heroi`) e que
  transformam o kit com um preço — ex.: Skilled Sniper (Lyra só atira com a
  carga cheia, +45% de dano), Juramento da Brasa, Coração Sem Degelo,
  Enxame do Eclipse, Sangue de Vulcão e Caça Sem Rosto.
- Arrumação do repositório: licença proprietária, README/ROADMAP
  atualizados, `.gitignore` completo, templates de issue/PR,
  CONTRIBUTING/SECURITY e este changelog (PR da branch `repo-profissional`).
- Pacote de áudio completo gerado a partir do documento de áudio:
  501 efeitos e músicas novas de seleção/combate/cidade/jingles, ligados
  no código (PR #47 mergeado; temas principal e calmo originais
  preservados). Detalhes em `docs/AUDIO.md`.
- PRs antigos #31 (verso de carta) e #40 (VFX próprios) fechados sem merge
  por decisão do mantenedor.

## 2026-12-10

- Interface em inglês (PT-BR/EN) com bandeiras no login e tradução completa
  das telas, mapas e conquistas.
- Zona: borda animada com chamas de energia e dano +40% por minuto.
- Buffs de mapa com pedestal visível; IA dos bots com pathfinding A*.
- Modo Caos: painel "RIVAIS ESCOLHERAM", cartas com níveis (II/III) e
  títulos do modo.
- Vesper: Shift vira invisibilidade de 1,5s (quebra ao agir ou tomar dano).

## 2026-12-09

- Vesper entra como 6ª heroína jogável.
- Heróis, modos, cidade de Pedraluz, contas e mercado consolidados;
  balanceamento rescalado (x10).
