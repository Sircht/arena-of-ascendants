# Arena of Ascendants (Godot 4.7)

## Como abrir
1. Abra o Godot 4.7 ou mais novo, clique em Importar e escolha o `project.godot` desta pasta.
2. Espere os arquivos importarem e aperte F5.

## Fluxo
- Tela de **Entrar / Criar conta** (nome + senha). Nome único, sem diferenciar maiúsculas; senha de 6 a 32 caracteres.
- A senha é guardada só como hash com sal em `user://accounts.cfg`. Após 5 erros, o login trava por 30 s.
- As contas ficam salvas **neste computador**. Para nomes únicos entre todos os jogadores é preciso um servidor: troque o corpo de `accounts.gd` (register / login / get_title / set_title) por chamadas ao servidor.
- Menu: clique na classe, na dificuldade do bot e em JOGAR (ou teclas 1-4 para classe, 5/6/7 para dificuldade e ENTER). "Sair da conta" volta ao login.

## Controles
WASD mover | mouse mira (o personagem olha para o cursor) | M1 básico | Q / E / R skills | SHIFT dash | ESC volta ao menu

Pings (como no LoL): G ou ALT + clique faz ping (em cima de inimigo vira ATACAR); segure G (ou ALT + clique) e arraste para a roda: cima A CAMINHO, direita AJUDA, baixo SUMIU, esquerda PERIGO. V = perigo/recuar direto. Na rede só o seu time vê.

Todas as teclas mudam em Configurações > Teclas e controle (fica salvo no PC). Controle (Xbox/PlayStation/genérico): analógico esquerdo anda, direito mira, RT básico, LB Q, RB E, LT R, A dash, B cancela mira, D-pad pings (↑ ping, ← perigo, → a caminho, ↓ sumiu), Y ajuda, SELECT placar, START pausa. Nos menus o analógico mexe a setinha e A clica.

Com rede, a latência aparece no canto de baixo (verde até 60 ms).

## Estrutura (v51)
Veja `ARCHITECTURE.md` (módulos e interfaces) e `COMO_MODIFICAR.md` (receitas sem IA).
- `main.gd`        porta de entrada: loop, telas, física, bot, entrada (chama os módulos abaixo)
- `combate/`       `combate.gd` regras de dano/bloqueio/parry/controle/morte; `impacto.gd` efeitos do golpe
- `herois/`        `herois.gd` lista única dos heróis; `skills_*.gd` um arquivo por herói; `_modelo_heroi.gd` para copiar
- `nucleo/`        `lutador.gd` (dados do lutador), contas, progresso, mercado, amigos, música, telemetria
- `rede/`          `net.gd` partida em rede (anfitrião autoritativo); `validacao.gd` confere tudo que chega dos convidados
- `interface/`     HUD, menus, hub, cidade, editor de mapas, telas
- `mundo/`         chão, atmosfera, partículas (fx), sons sintetizados (sfx)
- `data/`          números e conteúdo em JSON (balance, mapas, cartas, conquistas, itens, loja...)
- `assets/`        sprites, cenários, props, música. **`assets/vfx/terceiros/` é arte de terceiros sem licença para distribuir: não publique.**
- `ferramentas/`   `testar.bat` (testes automáticos, inclui `testes/`), `balancear.bat`, `fatiar_sprites.bat`
- `prototipos/`    protótipo 3D (HD-2D), fora do jogo principal
- `docs/`          prompts de arte e agentes de arte antigos

## Nome e títulos
`acc_name` e `acc_title` ficam em `main.gd`. Quando `acc_title` não está vazio, o título aparece como `<Título>`
logo abaixo do nome, acima do personagem, no HUD e nas barras do topo.


## Novidades (balanceamento, 3x3, seleção, sons)

### Luz, conquistas, maestria, ADM e sala de treino
- Luz na arena: shader na ilha com sol vindo do céu, sombras de nuvens passando pelo chão, brilho pulsando nos cristais e chama nas tochas. Personagens e obstáculos fazem sombra projetada e escurecem quando passam debaixo de uma nuvem.
- Conquistas viram títulos (aba CONQUISTAS do hub, clique para usar). Edite `data/conquistas.json` para criar ou mudar conquistas sem IA.
- Maestria por herói: cada partida dá XP de maestria; os níveis e os títulos de maestria ficam no mesmo arquivo.
- Contas ADM: coloque o nome da conta em `data/adm.json`. Na partida ou no treino, F1 abre o painel ADM (vida infinita, sem recarga, ult cheia, bots parados, velocidade do jogo, curar, gerar boneco, editor de balanceamento ao vivo com botão de salvar no `balance.json`). Partidas com o painel usado não contam no perfil.
- Sala de treino (hub > TREINAR ou T): bonecos com DPS, dano total e maior golpe. 1-4 troca de herói lá dentro, T põe boneco no mouse, Y tira, B faz andar, N vida infinita, C sem recarga, X zera.

### Arena do céu
- Arena nova, cerca de 2x maior, com a câmera seguindo o jogador. A ilha fica separada do céu: nuvens passam devagar, ilhas flutuam ao fundo e nuvens cruzam na frente da base.
- Obstáculos (pilares e blocos de pedra tirados da própria arte) bloqueiam personagens e projéteis. Projéteis com "quica" ricocheteiam neles. Ficam transparentes quando você está atrás.
- Para mudar os obstáculos sem IA: edite `data/arena.json` (posição, tamanho e tipo) e aperte F5 no jogo. O `testar.bat` avisa se algum ficou fora da arena ou em cima de um ponto de nascimento.
- Setas na borda da tela apontam para inimigos fora da visão.

- **Seleção de herói** no estilo de jogos como BAPBAP: nome e atributos à esquerda, arte grande no centro, skills com descrição à direita, faixa de retratos embaixo. `M` troca entre **1x1** e **3x3**, `ENTER` confirma.
- **Modo 3x3**: você + 2 bots contra 3 bots. Renascimento, primeiro time a 10 abates vence (ou quem tiver mais em 3 minutos; empate vai para prorrogação).
- **TAB** mostra o placar com K/D/A, KDA e dano. Feed de abates no canto direito.
- **Balanceamento por arquivo**: todos os números estão em `data/balance.json`. **F5** recarrega no meio do jogo. Projéteis aceitam perfura, quica, salta, quantidade, espalhamento, teleguiado e aceleração.
- **Sons novos**: síntese modal (metal, gelo), corda dedilhada (arco), reverb de arena. Coloque arquivos em `assets/sfx/` para trocar qualquer som.
- **Ferramentas sem IA** em `ferramentas/` (veja `ferramentas/LEIA-ME.md`): `testar.bat`, `balancear.bat`, `fatiar_sprites.bat`.

### Jogar em rede (LAN, Hamachi, Radmin VPN, ZeroTier)
- Aba **JOGAR** → **CONTRA JOGADORES** → **HOSPEDAR** (cria a sala) ou **ENTRAR** (digita o IP de quem hospeda).
- Pela internet: todos entram na mesma rede do Hamachi ou do Radmin VPN; quem hospeda passa o IP 25.x (Hamachi) ou 26.x (Radmin) que aparece na sala. Na mesma casa, o IP 192.168... basta.
- Porta **UDP 7777**. Na primeira vez o Windows pergunta sobre o firewall: aceite (redes privadas).
- Na sala: escolha herói (< >), time (TIME) e converse. O anfitrião escolhe **1x1** ou **3x3** (vagas vazias viram bots) e clica em COMEÇAR.
- Como funciona (`net.gd`, tela `ui_lan.gd`): o anfitrião roda a luta; os outros mandam os comandos e recebem o estado ~30x por segundo, com efeitos e sons. Quem cai da rede no meio vira bot. Cada PC grava a partida na própria conta (XP, ouro, materiais).
- Todos precisam da **mesma versão** do jogo.

### Cidade de Pedraluz (lobby), amigos e mercado
- A cidade é **opcional**: o hub abre em **JOGAR** e a aba **CIDADE** (tecla 5) leva à praça. Lá você anda com o seu herói (WASD, setas ou clique no chão). **E** interage, **ENTER** conversa (balões + chat no canto) e **F** abre os amigos. No chat, `/dançar`, `/acenar`, `/rir`, `/gg` e `/raiva` são emotes.
- Pontos da praça: **Portal da Fila** (vai para JOGAR), **Salão dos Heróis** (galeria), **Taverna** (amigos e grupo), **Mercado de Pedraluz** (mercado de jogadores), **Quadro de Missões**, **Portão do Treino** e **Cronista Aldric** (histórias em `data/lore.json`).
- Arte em `assets/cidade/cidade_praca.png`; chão andável, bloqueios, tochas, portal, pontos e água da fonte em `data/cidade.json` (pixels da imagem).
- Visitantes da praça são **BOTs** (marcados assim): andam, conversam, entram "em partida" pelo portal e voltam. Ainda não há servidor online.
- **Amigos** (`amigos.gd`): adicionar por nome (contas deste PC ou visitantes), aceitar/recusar, status online, perfil, remover. Amigos online entram no **grupo** e viram seus aliados no 3x3. Para jogar online depois, troque só a seção BACKEND de `amigos.gd`.
- **Ouro**: cada partida dá 15 + 20 na vitória + 3 por abate + 1 por assistência (e 1 a cada 5 XP de missão).
- **Mercado de jogadores (estilo Albion)** (`mercado.gd`, tela em `ui_mercado.gd`, itens e receitas em `data/itens.json`): os preços são feitos por quem compra e vende.
  - **Materiais** caem em toda partida: Fragmento Rúnico, a essência do herói que você jogou (Aço, Fogo, Gelo, Sombra, Bosque) e, às vezes, Cristal Ascendente.
  - **Comprar/vender agora** pega a melhor oferta do outro lado. **Ordem de compra/venda** fica aberta com o seu preço (ouro ou itens guardados) até alguém aceitar; cancelar devolve tudo menos a taxa.
  - Taxas: 2,5% para abrir ordem e 4% na venda (saem de circulação). Histórico de preços por item.
  - **Oficina**: fabrica auras, cores de nome e balões com materiais + ouro. Cosméticos também são negociáveis; vender o último desequipa.
  - Sem servidor ainda: o livro fica em `user://mercado.cfg`, compartilhado pelas contas do PC, e **comerciantes BOT** (marcados) mantêm o movimento. Ordens executadas enquanto você estava fora aparecem como aviso na cidade.
- **Líquidos**: cachoeiras dos mapas e a fonte da cidade ondulam com um shader estilo Quake (CC0, Kureca8).
- **VFX de terceiros** (`assets/vfx/terceiros/`): só placeholder, sem licença. Veja o LEIA-ME de lá antes de lançar.

## Telemetria (Glitchless)

O jogo usa o [Glitchless](https://glitchless.gg) (addon em `addons/glitchless/`, código do jogo em `telemetria.gd`) para medir desempenho (travadas, FPS, ping na LAN), erros de script e as partidas (início, vitória/derrota/abandono, herói, mapa, modo) e compras/vendas no mercado.

- **Modo anônimo:** nada que identifique o jogador (nem nome da conta, nem email, nem IP). Só a faixa de nível (ex.: 10-19).
- **Token:** em `data/glitchless.json`, campo `client_token`, vai o token **público** do jogo (`gl_pub_...`, do painel do Glitchless). Vazio = nada é enviado. Nunca coloque ali uma chave secreta (`gl_sk_` / `gl_ws_`).
- **Desligar:** ESC → Configurações → "Compartilhar desempenho".
- **Rodando pelo editor:** builds de debug só enviam com `--glitchless`, que já está em Projeto → Configurações → Editor → Argumentos principais. Tire de lá se não quiser que seus testes contem.
- Partidas LAN: todos da sala recebem o mesmo id de partida, então o painel junta as sessões de uma mesma partida.
