# Roadmap — Arena of Ascendants

Estado em **11/12/2026**. O jogo é jogável de ponta a ponta (login → cidade
→ fila → partida → recompensas); o foco agora é ritmo de partida, áudio,
polimento de UX e preparação para testes com mais gente.

## Feito recentemente

- [x] 6 heróis jogáveis (Valeron, Lyra, Thalion, Nyxar, Brom, Vesper) com
      kit completo e balanceamento em escala x10
- [x] Modos 1x1, 3x3 (com bots), treino e Modo Caos com draft de cartas
      (69 cartas, níveis ao repetir, painel de escolhas dos rivais)
- [x] Cidade de Pedraluz como lobby, contas/XP/missões/conquistas, mercado
      e oficina de cosméticos
- [x] Multiplayer LAN/virtual com anfitrião autoritativo (ENet, porta 7777)
- [x] Interface PT-BR/EN com troca pelas bandeiras no login
- [x] Zona com borda animada e dano crescente por minuto de partida
- [x] Bots com pathfinding (A*) e buffs de mapa com pedestal visível
- [x] Instalador de Windows e releases automáticas por merge na `main`

## Em andamento

- [ ] Áudio completo: 501 efeitos + 9 músicas gerados (branch
      `audio-completo`); ligar no código os sons novos e validar jogando
- [ ] Ritmo de partida (playtest 10/12): rounds mais longos, zona mais
      lenta, luta menos letal, 3s de preparação, spawns seguros, pontos
      de cura no chão e mapa maior com mais paredes/labirinto
- [ ] Fim de partida estilo Valorant (tabela de KDA/pontos + JOGAR DE NOVO),
      lobby de partida personalizada e seleção de herói em grade com
      escolha às cegas
- [ ] Artes próprias das cartas do Modo Caos integradas (71 de 71 cartas
      gerais em `assets/ui/cartas/`; faltam as artes das 12 cartas de herói)
      e ícones de skills em pixel art detalhada
- [ ] Elos ranqueados: emblemas prontos (Ferro → Ascendente); sistema de
      PDL/divisões ainda é proposta

## Próximos passos

- [ ] Cor da borda da zona: decidir entre o verde-água atual e o roxo/rosa
      definido em 10/12
- [ ] Trocar os VFX de terceiros restantes por arte própria e aposentar
      `assets/vfx/terceiros/` antes de qualquer lançamento público
- [ ] Novos heróis em conceito: Aurelia (suporte/cura), Draevor, Pippa Voss
      e Soren Velhart
- [ ] Revisão de rede/segurança e testes automatizados mais amplos
- [ ] Servidor dedicado online (hoje é LAN/rede virtual)
- [ ] Vozes faladas dos heróis e do narrador (hoje: vocalizações)

## Ideias registradas (sem compromisso)

- Camadas de música por bioma; mapa grande; modo de visualização 3D da
  arena; ranking com temporadas.
