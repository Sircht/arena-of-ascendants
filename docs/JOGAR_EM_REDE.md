# Jogar em rede (LAN e Radmin VPN)

Portas usadas (todas UDP, no PC de quem hospeda):

| Porta | Para quê |
| --- | --- |
| 7777 | a partida (ENet) |
| 7778 | a sala responde a quem procura salas (lista de salas) |
| 7779 | quem procura ouve os anúncios automáticos das salas |

## Passo a passo com Radmin VPN

**Os dois (anfitrião e amigo)**
1. Instalam o Radmin VPN (grátis) e entram na mesma rede (um cria a rede, o outro entra com nome e senha).
2. Usam a mesma build do jogo (a lista avisa "versão diferente" se não for).

**Anfitrião**
1. JOGAR → CONTRA JOGADORES → HOSPEDAR → CRIAR SALA.
2. Na 1ª vez o Windows pergunta sobre o firewall: marque **redes privadas e públicas**
   (o adaptador do Radmin costuma ficar como rede pública) e clique em Permitir.
3. Escolha o modo: 1x1, 3x3, **CAOS 1v1** ou **ASCENSÃO** (Modo Caos no mapa 3D, todos contra todos;
   vagas até 6 viram bots). Na Ascensão, ao clicar em COMEÇAR os dois PCs carregam a partida 3D;
   o anfitrião começa sozinho quando todos terminaram de carregar. O seu IP do Radmin (26.x.x.x) aparece no topo da sala.
4. Quando o amigo aparecer na sala, clique em COMEÇAR. No fim da partida os dois voltam para a sala
   e o botão vira **REVANCHE**.

**Amigo**
1. JOGAR → CONTRA JOGADORES → ENTRAR. A tela procura salas sozinha (a cada 3 s) e mostra
   nome do anfitrião, mapa, modo, jogadores e ping. Clique na sala para entrar.
2. Se a sala não aparecer: digite o IP 26.x.x.x do anfitrião e clique em ENTRAR PELO IP
   (ATUALIZAR também pergunta direto a esse IP).

## Se não conectar

- Firewall do anfitrião: Painel de Controle → Windows Defender Firewall → Permitir um aplicativo →
  marque Privada **e** Pública para ArenaOfAscendants. Ou crie uma regra de entrada UDP 7777-7779.
  O jogo não mexe no firewall sozinho (isso precisa de administrador).
- No Radmin, confirme que o amigo aparece "online" (bolinha verde) e que o ping dele responde.
- A lista de salas usa broadcast; se a rede bloquear broadcast, a entrada por IP continua funcionando.

## Teste automático com duas cópias do jogo

```
XDG_DATA_HOME=/tmp/lanA godot --headless --path . -s res://ferramentas/teste_lan_duas_instancias.gd -- --papel anfitriao &
XDG_DATA_HOME=/tmp/lanB godot --headless --path . -s res://ferramentas/teste_lan_duas_instancias.gd -- --papel amigo
```

Com `--modo ascensao` nos dois comandos (precisa de tela: no Linux use xvfb-run), o teste faz a
Ascensão: troca para a cena 3D nos dois, partida, e volta para a sala. Sem isso, o anfitrião cria a sala em CAOS 1v1; o amigo acha a sala na lista e clica nela; jogam uma partida
(a zona fecha até acabar o round), voltam à sala e jogam a revanche.

Chat da sala, com teclado e clique simulados nos dois jogos (cerca de 12 s): os mesmos dois comandos com
`ferramentas/teste_lan_chat.gd`.
