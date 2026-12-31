# Conta online (Supabase)

Login, cadastro, nome único, perfil e progresso no banco, do jeito profissional.
GitHub continua guardando código e releases. Conta de jogador fica no Supabase.

## Estado atual

O projeto já existe e o jogo já vem ligado nele em `data/supabase.json`,
com a Project URL e a chave publishable (pública). Para desligar, troque
`"ligado"` para `false` e o jogo volta 100% para as contas locais.

Antes do primeiro uso de verdade, rode `supabase/schema.sql` inteiro no
**SQL Editor** do projeto. Ele é idempotente e alinha `perfis` (nome único),
`progresso`, `inventario`, `ranking`, a view `ranking_publico`, o RLS e a
função `nome_disponivel`, mesmo se as tabelas já existirem.

Em **Authentication > Providers**, deixe **Email** ligado. Para o jogador
entrar logo após cadastrar, desligue **Confirm email**. Se deixar ligado,
o jogo avisa para confirmar e o perfil nasce no primeiro login.

Login Google para jogadores ainda não está ativado, exige credenciais
OAuth próprias no projeto.

## Segurança, sem enrolação

- A chave publishable/anon é **pública** e pode ir no jogo. Ela sozinha não
  lê perfil de ninguém: o RLS do banco só deixa cada jogador ver e mexer na
  própria linha.
- A chave **service_role/secret nunca vai no jogo, no Git nem em print**.
  Ela ignora o RLS. O cliente até recusa essa chave se ela for colada por
  engano em `data/supabase.json`.
- Senha é do Supabase Auth, com hash no servidor. O jogo nunca guarda senha.
- Nome único é garantido pelo índice `lower(nome)` no banco, não pela tela.
  Dois cadastros ao mesmo tempo com o mesmo nome: um entra, o outro recebe
  "nome já está em uso".

## Como o jogo se comporta

- **Online:** cadastro reserva o nome no banco, login baixa perfil e
  progresso, fim de partida sobe o progresso com controle de versão
  (se outra sessão salvou antes, avisa conflito em vez de sobrescrever).
  Junto, o cliente espelha progresso, inventário (owned/equip/gold) e
  ranking (xp, vitórias, partidas, abates) nas tabelas próprias. O
  ranking público lê a view `ranking_publico`, só nome e números.
  Espelho que falha não derruba o salvamento, tenta no próximo.
- **Limite honesto:** ranking e progresso escritos direto pelo cliente
  autenticado ainda não são anti-cheat. Validação competitiva pede
  backend ou Edge Function calculando o resultado no servidor.
- **Sem internet ou Supabase desligado:** entra na conta local espelhada,
  joga normal e o progresso fica na fila (`user://supabase_pendente.cfg`)
  para sincronizar no próximo login online.
- Cadastro feito offline nasce só local, com aviso de nome pendente: a
  garantia de nome único só vale depois de sincronizar, porque sem rede
  nenhum banco pode reservar nome.
- Esqueci a senha online manda e-mail de redefinição pelo Supabase.
  O link abre `redefinir-senha.html`, a página oficial no GitHub Pages.
  O cliente envia `redirect_to` usando `url_redefinir_senha` de `data/supabase.json`.
  No painel Supabase, Authentication > URL Configuration, configure Site URL
  `https://sircht.github.io/arena-of-ascendants/` e adicione em Redirect URLs
  `https://sircht.github.io/arena-of-ascendants/redefinir-senha.html`.
  O template opcional `docs/email-recuperar-senha-supabase.html` pode ser instalado
  em Authentication > Email Templates > Reset password. Preserve `{{ .ConfirmationURL }}`.
  Após a configuração, teste o fluxo completo com uma conta de teste.

## Onde mexer

- Números e liga/desliga: `data/supabase.json`.
- Cliente: `nucleo/supabase_cliente.gd` (cadastro, login, perfil, fila, inventário e ranking).
- Banco: `supabase/schema.sql`.
- Códigos promocionais: `supabase/codigos_promocionais.sql`, guia em `docs/CODIGOS_PROMOCIONAIS.md`.
- Textos de erro e aviso: `data/textos_login.json`, bloco `erros`.
- Teste: `ferramentas/testes/teste_supabase.gd` e
  `ferramentas/testar_supabase.gd` (transporte falso, sem rede).
