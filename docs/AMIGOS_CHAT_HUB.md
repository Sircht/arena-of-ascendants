# Amigos e chat no hub

Pedido do Christopher: sistema de amigos e chat funcionando no hub também,
porque dá para usar o /w fora da partida.

## O que já existia

- Chat com abas e comandos /a, /p, /g, /w e /r em interface/ui_chat.gd,
  mas no hub ele só abria dentro da sala em rede (lan_open). Fora da sala,
  a mensagem caía no log da cidade e o /w não tinha para onde ir.
- Amigos locais só na cidade, em nucleo/amigos.gd, contas deste PC e bots.
- Supabase com nome único e perfil, sem tabela de amigos nem mensagens.

## O que este pacote traz

- nucleo/amigos_hub.gd: lógica pura e testável. Adicionar pelo nome único,
  pedido enviado e recebido, aceitar, recusar, cancelar, remover, bloquear,
  desbloquear, presença online, em partida e offline, convite de sala só com
  sala aberta e histórico de sussurro com último alvo para o /r.
- interface/ui_amigos_hub.gd: painel estreito na direita do hub, nome branco,
  presença na bolinha e na barra colorida, pedido com Aceitar e X.
- data/amigos.json: números. data/textos_amigos.json: textos.
- supabase/schema_amigos.sql: amizades, bloqueios, presenca,
  mensagens_privadas, convites_sala e buscar_jogador pelo nome, tudo com RLS.
  E-mail de jogador nunca aparece, só nome único.
- ferramentas/testes/teste_amigos_hub.gd: teste da lógica sem rede.

## Integração no main.gd, depois da fila fechar verde

1. Preload: const AMH := preload("res://nucleo/amigos_hub.gd") e
   const UIAM := preload("res://interface/ui_amigos_hub.gd").
   Estado ao entrar no hub: amigos_estado = AMH.carregar_local(acc_name).
2. chat_painel(): no hub usar sempre UICHAT.painel_lobby(self), não só com
   lan_open. Enter no hub abre o chat igual na partida.
3. _on_chat_submit(): no hub, canal sussurro registra em
   AMH.registrar_sussurro(amigos_estado, acc_name, alvo, texto), mostra no
   histórico do chat e salva local. /r já resolve pelo chat_alvo e pelo
   ultimo_sussurro. Canal equipe sem sala ou grupo responde o erro
   textos_amigos.erros.sem_equipe. Canal geral no hub entra no histórico
   local e, com sala aberta, segue pelo net.send_chat como hoje.
   Comando /amigo Nome chama AMH.enviar_pedido e mostra a mensagem devolvida.
4. Desenho do hub: UIAM.desenhar(self, amigos_estado, mp, modo_local) por
   cima das abas, sem cobrir o Jogar. Clique: UIAM.clique devolve a ação,
   main executa em AMH e salva. Clique no amigo abre o chat já com
   /w Nome preenchido. Botão direito no amigo abre remover, bloquear e
   convidar para a sala, convite só com lan_open e amigo fora de partida.
5. Presença: a cada presenca_pulso_s, registrar a própria presença e, com o
   schema rodado, atualizar a tabela presenca. Em partida marca em_partida.

## Honesto sobre online

Sem rodar supabase/schema_amigos.sql no projeto e ligar as chamadas REST do
cliente autenticado, amigos e sussurro funcionam no fallback local deste PC
e a tela nomeia o modo local. Online entre PCs só depois do schema rodado e
de prova com duas contas. Nada aqui expõe e-mail nem guarda segredo.
