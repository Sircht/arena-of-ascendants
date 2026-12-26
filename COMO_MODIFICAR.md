# Como modificar o jogo

Regra de ouro: **mude uma coisa, rode `ferramentas/testar.bat`, veja TUDO OK**. Dentro do jogo, **F5** recarrega o `data/balance.json` sem fechar.

Todos os arquivos `data/*.json` têm um campo `"_LEIA"` no topo explicando cada campo. Abra com o Bloco de Notas ou o VS Code.

---

## 1. Mudar um número (dano, vida, recarga, alcance)
1. Abra `data/balance.json` e procure o herói: `war` (Valeron), `arc` (Lyra), `mag` (Thalion), `dk` (Nyxar), `brom` (Brom).
2. Cada skill tem uma letra: `b` (botão esquerdo), `q`, `e`, `r` (ultimate), `s` (shift/dash).
3. Mude o número (ex.: `"dano": 22` para `"dano": 19`). Salve, aperte F5 no jogo.
4. Para ver se ficou equilibrado: `ferramentas/balancear.bat` (relatório em `relatorios/`).
A tabela completa de campos de projétil está em `ferramentas/LEIA-ME.md`.

## 2. Criar um herói novo
Passo a passo completo no topo de **`herois/_modelo_heroi.gd`** (é um herói inteiro comentado, para copiar). Resumo:
1. Escolha a classe (palavra curta, minúscula, ex.: `lad`).
2. Copie `herois/_modelo_heroi.gd` para `herois/skills_lad.gd` e ajuste as skills.
3. Em `herois/herois.gd`, coloque `lad` em `LISTA`, `SKILLS`, `NOMES_ULT`, `DADOS` e `QUADROS` (copie a linha do `mag`).
4. Em `data/balance.json`, copie o bloco `"mag": {...}`, troque para `"lad"` e ajuste nome, vida, velocidade e skills.
5. Crie `assets/lad/` com os PNG (use `ferramentas/fatiar_sprites.bat` para cortar uma folha de sprites).
6. Copie a linha do `mag` nas telas: `interface/ui.gd` (`CLS_COL`), `interface/ui_menu.gd` (`DESC`), `interface/splash.gd` (`POSE`, `POSE_H`, `QUOTE`), `interface/hub/personagens_animacao.gd` (`ANIMS`).
7. `testar.bat` até TUDO OK.

## 3. Mudar uma skill que já existe
- Números: `data/balance.json` (seção 1).
- Comportamento: `herois/skills_<classe>.gd`. Cada skill é uma função com nome claro (ex.: `q_seismic` no Valeron). Ferramentas que a skill usa:
  - `g.add_area({...})` área de dano (cone, círculo, linha) com atraso; campos `r` (raio), `arc` (abertura), `delay`, `dmg`, `stun`, `kb` (empurrão), `slow`, `cold`.
  - `g.shoot(m, S, ângulo)` projétil com tudo do balance.json (perfura, quica, salta, teleguiado...).
  - `g.set_sp(m, ["cast1", "cast2"], tempo)` animação (nomes dos PNG em `assets/<classe>/`).
  - `g.fx.*` efeitos visuais, `g.sfx.play("nome")` sons.

## 4. Mudar como o dano funciona (bloqueio, parry, crítico, atordoar)
`combate/combate.gd`. Ali está só a regra, com comentários. Os efeitos de tela e som do golpe ficam em `combate/impacto.gd`. Os números gerais (`ult_por_dano_causado`, `janela_assistencia`...) ficam em `data/balance.json` → `geral`.

## 5. Criar ou mudar um mapa
- Mais fácil: no jogo, hub → card da sala de treino → **EDITOR DE MAPA**.
- Ou edite `data/mapas/<nome>.json`: `escala` (tamanho da ilha; 2.0 = o mapa grande), `obstaculos` (tipo + x, y), `fundo`. Para um mapa novo, copie `grande.json`, renomeie e mude o `nome`.
- Tipos de obstáculo: os PNG de `assets/props/`.
- `testar.bat` avisa se algum obstáculo ficou fora da ilha ou em cima de um ponto de nascimento.

## 6. Itens, loja, cartas, conquistas, missões, dicas
Tudo em `data/`: `itens.json`, `loja.json`, `cartas.json` (modo todos contra todos), `conquistas.json` (viram títulos), `missoes.json`, `dicas.json`, `lore.json`, `cidade.json`. Copie uma entrada existente, troque o `id` e os textos.

**Cartas (`data/cartas.json`)**: cada carta tem `familia` (juntar 2/3/4 da mesma família liga o bônus de conjunto em `familias`), `lore` (frase de sabor) e `efeitos`. O texto da carta é montado sozinho pelos `efeitos_info` (rótulo e tipo). Raridades: comum, rara, lendaria e maldita (forte com um preço). `eventos` são modificadores de round que valem para todos. Regras em `nucleo/cartas.gd`, desenho em `interface/ui_cards.gd`. Para ver a tela sem jogar: `godot --path . -s res://ferramentas/print_cartas.gd -- <pasta>`.

Coisas do modo de cartas que você muda só no `data/cartas.json` (F5 recarrega):
- **Combos secretos** (`combos`): duas cartas certas juntas ligam um bônus escondido. Copie um combo, troque `id`, `nome`, `cartas` (ids das cartas) e `efeitos`. A tela só avisa "completa um combo secreto"; o nome aparece quando liga e fica salvo no perfil (contador "combos descobertos").
- **Baú de cartas** (`config`: `chance_bau`, `bau_aparece_em`, `bau_segundos_para_abrir`, `bau_raio`, `bots_buscam_bau`): cai no meio do round; quem fica sozinho no anel ganha 1 carta surpresa. O que pode vir em cada qualidade de baú fica em `data/bau_loot.json`.
- **Eventos especiais**: `"bau": true` (Febre do Ouro: baú garantido e mais cedo) e `"meteoros": true` (Chuva de Meteoros, números `meteoro_*` no `config`).
- **Novo número no `config`**: coloque também o nome na lista `cfg_ok` de `ferramentas/testar.gd`, senão o teste acusa.
- **Bots**: dificuldade (reação, erro de mira, previsão, desvio, uso de skills, cartas) em `data/balance.json` → `"bots"` → `facil` / `normal` / `dificil`. Decisões (agressividade, recuo, buffs, ult, confronto entre heróis, carta) em `data/ia_bots.json`; dá para testar no Dojo: ESC → Bonecos → Lutando. Comportamento de cada herói em `nucleo/bot.gd` → `skills()`.
  - A reação é o intervalo exato entre decisões de skills/desvio (Fácil 0,50 s; Normal 0,32 s; Difícil 0,20 s), sem jitter que misture os tiers.
  - O erro de mira é sorteado dentro do máximo em pixels de cada eixo (40/24/14); previsão (0,35/0,70/0,90) adianta usando apenas posição e velocidade atuais do alvo. O erro e a previsão são dimensões independentes.
  - Desvio (0,12/0,35/0,60) é a chance por ameaça detectada; uso de skills (0,55/0,80/1,00) escala as probabilidades das decisões de habilidade. Todos esses números são do `balance.json`, não aumentam atributos do herói e não consultam input futuro.
- **Balanço**: `ferramentas/balancear_cartas.bat` roda partidas só de bots e mostra cartas, conjuntos e combos fortes/fracos em `relatorios/cartas.txt`.

### Idiomas (português e inglês)
O jogo continua escrito em português no código e nos JSON. Na hora de desenhar, `interface/idioma.gd` troca pelo inglês usando `data/idioma_en.json` (chave = texto em português, valor = inglês). O jogador escolhe pelas bandeirinhas no canto da tela de login e a escolha fica salva.
- **Texto novo** (carta, conquista, botão...): adicione `"texto em português": "English text"` em `data/idioma_en.json`. Se esquecer, o `testar.bat` mostra um **AVISO** com o que falta (não quebra o teste) e o jogo mostra em português.
- **Texto com número ou nome no meio**: use `%d` (número) e `%s` (texto) igual ao código, ex.: `"Nível %d": "Level %d"`.
- **Achar o que ficou em português**: `godot --headless --path . -s res://ferramentas/conferir_traducao.gd` passa pelas telas e lista o que não traduziu.

## 7. Contas ADM e sala de treino
- `data/adm.json`: nomes de conta com painel ADM (F1 na partida).
- Sala de treino (hub → TREINAR ou T): bonecos com DPS para testar skills.

## 8. Sons e música
- Coloque um `.ogg`/`.wav` em `assets/sfx/` com o nome do som para trocar o som sintetizado.
- Música: `assets/musica/`.

## 9. Quando algo quebra
1. Rode `ferramentas/testar.bat` e leia a lista: ela diz arquivo, linha e o que aconteceu.
2. Erro em JSON quase sempre é vírgula faltando ou sobrando.
3. Desfaça a última mudança (no GitHub Desktop: botão direito no arquivo → Discard changes).

## 10. Usando o Git (para não perder nada)
O jogo está num repositório **privado** no seu GitHub. Use o **GitHub Desktop**: depois de uma mudança que deu TUDO OK, escreva uma frase do que mudou e clique em *Commit* e depois *Push*. As regras do projeto estão no `CONTRIBUTING.md`.
