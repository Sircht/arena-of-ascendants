# Arena of Ascendants

![Arena of Ascendants](docs/key-art.jpg)

<p align="center">
  <a href="https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaOfAscendants-Setup.exe"><img src="docs/botao-baixar-windows.svg" alt="Baixar para Windows, instalador oficial" width="560"></a>
</p>

<p align="center"><sub>Instala em Arquivos de Programas, cria os atalhos e o launcher atualiza sozinho. Se o SmartScreen avisar editor desconhecido, clique em <strong>Mais informações</strong> e depois em <strong>Executar assim mesmo</strong>.</sub></p>

PVP arena **3D** de fantasia épica, feito em **Godot 4 (GDScript)** para
**Windows**, com câmera em perspectiva e leitura de combate rápida.
São **7 heróis** com kits completos
(ataque básico, Q, E, suprema no R e dash no Shift) lutam em arenas com
zona que fecha, buffs no mapa e — no Modo Caos — draft de cartas que
transformam a build a cada rodada.

> Projeto privado em desenvolvimento ativo. Veja o estado e os próximos
> passos em [ROADMAP.md](ROADMAP.md) e o histórico em
> [CHANGELOG.md](CHANGELOG.md).

## Heróis

| Herói | Título | Papel |
|---|---|---|
| **Valeron** | a Lâmina de Brasa | Guerreiro de espada e fogo; combos, controle e o Quebra-Terra |
| **Lyra** | a Flecha do Vento | Arqueira de tiro carregado, flecha perfurante e armadilhas |
| **Thalion** | o Coração do Inverno | Mago de gelo; acumula Frio até congelar, muralha e Zero Absoluto |
| **Nyxar** | o Arauto do Eclipse | Mago sombrio de orbes teleguiados, corrente de almas e buraco negro |
| **Brom** | o Inabalável | Tanque de martelo e fúria; vira o Colosso na suprema |
| **Vesper** | a Sem-Rosto | Assassina mascarada de adagas ciano; invisibilidade, marca da morte e execução |
| **Aion** | o Primordial do Tempo | Barba, mecha branca e olho relógio; areia, ponteiros e controle do tempo |

## Modos de jogo

- **1x1** e **3x3** — vagas vazias são preenchidas por bots.
- **Modo Caos** — todos contra todos com draft de cartas entre rodadas
  (cartas comuns, raras, lendárias e malditas, com níveis ao repetir).
- **Treino** — sala para testar heróis, skills e números.
- **Cidade de Pedraluz** — lobby jogável com Portal da Fila, Salão dos
  Heróis, Taverna, Mercado, Quadro de Missões e Fonte dos Desejos.

## Sistemas

- Contas locais com XP, nível, conquistas na Ascensão, títulos, missões, perfil e histórico/KDA
  por herói; ouro por partida e materiais (Fragmento Rúnico, essência do
  herói, Cristal Ascendente).
- Oficina de cosméticos, aba Coleção, loja rotativa de títulos e imagens de
  perfil, ouro por partida com anti-farm e mercado entre jogadores.
- Mapas variados (Ruínas Celestes, Floresta, Deserto, Gelo, Vulcão, Jardim
  Flutuante) com editor de mapas próprio.
- Interface em **português e inglês** (bandeiras na tela de login).
- Multiplayer por rede local/virtual (LAN, Hamachi, Radmin, ZeroTier) via
  ENet/UDP na porta **7777**, com anfitrião autoritativo, lista de salas
  automática (UDP 7778/7779) e modo **CAOS 1v1** com revanche na sala.
  Passo a passo: [docs/JOGAR_EM_REDE.md](docs/JOGAR_EM_REDE.md).

## Áudio

Pacote completo ligado no código (dez/2026): **501 efeitos** em
`assets/sfx/` (variações automáticas, sons por herói, ambientes por bioma,
vozes sem palavras e stingers de narrador) e músicas de seleção, combate,
combate final, cidade e jingles de vitória/derrota em `assets/musica/` —
os temas principal e calmo originais foram preservados. Buses de volume
(Música/Efeitos/Interface/Ambiente/Vozes) e ducking em ult/golpe final.
Detalhes, contagens e pendências em [docs/AUDIO.md](docs/AUDIO.md);
origem dos sons em `assets/sfx/CREDITOS.md` (síntese própria).

## Instalar e jogar (Windows)

Baixe o **[ArenaOfAscendants-Setup.exe](https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaOfAscendants-Setup.exe)**
e siga o instalador: ele instala o Arena of Ascendants em Arquivos de Programas, cria os atalhos
e o desinstalador. O atalho abre o launcher, que atualiza o jogo sozinho antes de jogar.
Sem instalar: [ArenaLauncher-portatil.zip](https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaLauncher-portatil.zip)
(launcher portátil). Detalhes em [launcher/LEIA-ME.md](launcher/LEIA-ME.md) e
[instalador/LEIA-ME.md](instalador/LEIA-ME.md).

## Como rodar o projeto

Pré-requisito: **Godot 4.x** (versão usada no projeto; ver `project.godot`).

1. Clone o repositório e abra a pasta no Godot (`project.godot`).
2. Rode o projeto (F5). Para jogar em rede, um jogador hospeda e os demais
   entram pelo IP do anfitrião na porta 7777.

Builds de Windows são geradas pelo workflow
`.github/workflows/release-windows.yml` e pelo instalador em `instalador/`.

## Testes e ferramentas

Na pasta `ferramentas/` (Windows, `.bat`):

- `testar.bat` — testes automatizados headless do jogo.
- `balancear.bat` / `balancear_cartas.bat` — simulações de balanceamento
  de heróis e cartas.
- `fatiar_sprites.bat`, `print_cartas.gd`, `print_telas.gd` — utilidades
  de arte e conferência visual.

## Estrutura do projeto

| Pasta | Conteúdo |
|---|---|
| `herois/` | Kits e lógica dos heróis |
| `combate/` | Dano, efeitos de status e resolução de combate |
| `mundo/` | Arena, zona, mapas, efeitos visuais e sons |
| `interface/` | Telas, HUD, lobby/cidade e idioma |
| `rede/` | Multiplayer (ENet, snapshot do anfitrião) |
| `nucleo/` | Sistemas centrais (contas, música, dados) |
| `data/` | Balanceamento e cartas em JSON, tradução EN |
| `assets/` | Arte, ícones, VFX e áudio |
| `ferramentas/` | Testes, balanceamento e utilidades |
| `docs/` | Artes pendentes e prompts de arte |
| `instalador/` | Instalador do Windows (Inno Setup) |

Guias: [ARCHITECTURE.md](ARCHITECTURE.md) ·
[COMO_MODIFICAR.md](COMO_MODIFICAR.md) · [AGENTS.md](AGENTS.md) ·
[CONTRIBUTING.md](CONTRIBUTING.md)

## Licença

Todos os direitos reservados — ver [LICENSE](LICENSE). Repositório privado;
nada aqui pode ser reutilizado sem autorização do autor.
