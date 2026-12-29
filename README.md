<h1 align="center">Arena of <strong>ASCENDANTS</strong></h1>

<p align="center">PvP de arena 3D para Windows, feito em Godot 4. Projeto em alpha.</p>

<p align="center">
  <a href="https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaOfAscendants-Setup.exe"><strong>Baixar o instalador mais recente para Windows</strong></a>
  |
  <a href="https://github.com/Sircht/arena-of-ascendants/releases">Ver releases</a>
  |
  <a href="https://sircht.github.io/arena-of-ascendants">Site oficial</a>
</p>

## Sobre o jogo

**Arena of Ascendants** é um jogo PvP de arena 3D desenvolvido em Godot 4
para Windows. O projeto está em alpha e continua em desenvolvimento. O jogo
não está pronto para lançamento final, e conteúdo e regras podem mudar.

## Heróis

Os heróis apresentados são Lyra, Nocthar, Valeron, Brom, Boreas, Vesper,
Aion, Atlas, Daiken, Vorana, Mori, Aurelia, Gravion, Anthares, Solenne, Tekton e Sirius.

## Como jogar

Use o Dojo para treinar e testar heróis e habilidades. Nas partidas, cada
rodada contribui para o placar. Eliminações, objetivos e vitórias de rodada
concedem pontos. A meta de pontos é configurada na sala; ao alcançá-la, o
lado entra em matchpoint e precisa vencer uma rodada iniciada depois disso
para fechar a partida. A quantidade de rodadas depende do andamento e das
regras da partida.

### Controles padrão

| Ação | Controle |
|---|---|
| Mover | WASD, sem influência do mouse no movimento |
| Mirar | Mouse |
| Usar poção | `1` |
| Usar dash | `Espaço` |

No controle (remapeável em Configurações > Teclas e controle): analógico esquerdo move, direito mira, `RT` ataca, `LB`/`RB` são as habilidades, `LT` é a suprema, `R3` é o dash, `Y` troca de forma, `X` usa poção, `B` cancela, os pings diretos ficam no direcional (cima ajuda, esquerda perigo, direita a caminho, baixo sumiu), segurar `L3` abre a roda de pings, `Select` mostra o placar e `Start` pausa.

## Baixar e acompanhar atualizações

Baixe o arquivo **ArenaOfAscendants-Setup.exe** na [release mais recente](https://github.com/Sircht/arena-of-ascendants/releases/latest).
O link do instalador no início desta página acompanha a release mais recente.

- [Todas as releases](https://github.com/Sircht/arena-of-ascendants/releases)
- [Notas de patch](CHANGELOG.md)

## Links

- [Página oficial de Arena of Ascendants](https://sircht.github.io/arena-of-ascendants)
- [Arquitetura do projeto](ARCHITECTURE.md)
- [Como modificar o jogo](COMO_MODIFICAR.md)
- [Contribuir com o projeto](CONTRIBUTING.md)

## Como modificar o jogo de forma modular

Cada parte do jogo tem uma pasta ou arquivo de dados próprio. Para uma
mudança pequena, comece pelo guia [Como modificar o jogo](COMO_MODIFICAR.md).

| O que mudar | Onde procurar |
|---|---|
| Números de habilidades e balanceamento | `data/balance.json` e `herois/skills_<classe>.gd` |
| Lista, dados e habilidades dos heróis | `herois/herois.gd` e `herois/` |
| Regras de dano, bloqueio e efeitos de combate | `combate/` |
| Movimento, estado da partida e bots | `main.gd` e `nucleo/` |
| Multiplayer e validação das mensagens recebidas | `rede/`, incluindo `rede/validacao.gd` |
| Telas e elementos de interface | `interface/` |
| Mapas e outros conteúdos configuráveis | `data/` |
| Apresentação 3D dos heróis | `arena3d/` e `data/herois_3d.json` |
| Testes e ferramentas de desenvolvimento | `ferramentas/` e `ferramentas/testes/` |

Depois de modificar o projeto, rode os testes automatizados:

```sh
godot --headless --path . -s res://ferramentas/testar.gd
```

## Licença e créditos

A licença principal do repositório é proprietária. Consulte [LICENSE](LICENSE)
antes de reutilizar qualquer material. Alguns componentes têm licenças
próprias; as origens e licenças registradas estão no
[manifesto de assets](docs/assets-livres-manifesto.md) e nos arquivos de
licença junto aos componentes. Os [créditos de áudio](assets/sfx/CREDITOS.md)
documentam a origem dos sons e músicas.
