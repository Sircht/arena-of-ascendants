# Códigos promocionais

O jogador digita o código na aba **Perfil > Resgatar código** (subaba própria, com ícone de presente). O jogo só envia o texto: quem
decide se vale, consome o código e entrega o prêmio é o banco (Supabase).

## Ligar pela primeira vez

O projeto Supabase já existe e o jogo já aponta para ele (`data/supabase.json`). Falta só isto:

1. No painel do Supabase, abra **SQL Editor**, cole o arquivo `supabase/codigos_promocionais.sql` inteiro e
   rode. Pode rodar de novo sem perder nada. Enquanto não rodar, o jogo mostra "O resgate de códigos ainda
   não está disponível" e nenhum código é aceito.
2. Em **Project Settings > API Keys**, copie uma chave secreta (`sb_secret_...`). Ela vai só na ferramenta
   admin. Nunca coloque essa chave no jogo, no repositório ou em print.

Não há mais nenhum segredo para criar: o pepper dos códigos é sorteado pelo próprio banco e fica no Vault
do Supabase. Não apague o segredo `codigos_promocionais_pepper` de lá, ou os códigos não usados deixam de valer.

## Gerar e distribuir

1. Abra `ferramentas/codigos_promocionais.bat`, cole a chave secreta e clique em **Conectar**. A chave fica
   só na memória da janela. Para não colar sempre, crie a variável de ambiente do Windows
   `ARENA_SUPABASE_CHAVE_SECRETA`.
2. Dê nome ao lote, escreva a mensagem do presente (o jogador lê ao resgatar), escolha a quantidade
   (até 1000), a validade em dias e o prêmio: as skins que já existem ficam no grupo **Skins**
   (Arauto da Fênix, Guardiã Lunar e Reflexo da Loucura), além dos pacotes Alpha e Beta, títulos,
   molduras, imagens de perfil, itens do Mercado e Prata. No jogo, o console do adm (crase ou
   `/admin presente`) lista as skins e lembra este caminho; gerar código nunca acontece dentro do
   jogo, porque a chave secreta não pode entrar no cliente.
3. **Gerar códigos** e, em seguida, **Salvar arquivo com os códigos**. É a única vez que eles aparecem: o
   banco não guarda o texto. Perdeu o arquivo, revogue o lote e gere outro.
4. A lista mostra cada lote com não usados, usados, expirados e revogados. Clique num lote para ver código
   por código (pelo número da planilha) e quem usou. Dá para revogar um código ou o lote; o que já foi usado
   fica como está.

Cada código vale **uma vez no total**, não uma vez por conta: gere um por pessoa.

## Desenho de segurança

| Risco | Como está fechado |
|---|---|
| Achar códigos no jogo ou no repositório | Não existe lista, hash nem regra de prêmio no cliente |
| Vazar a tabela | Só há HMAC-SHA256 com pepper do Vault. Sem o pepper não dá para testar chutes |
| Adivinhar | 16 letras de um alfabeto de 27 (uns 76 bits), sorteadas pelo banco |
| Chutar em massa | Por conta: 5 erros, espera de 1 min; 10, 15 min; 15, 1 h; 20, 24 h. Por IP: 30 erros, 15 min; 60, 2 h; 100, 24 h. Contam os erros das últimas 24 h |
| Descobrir se um código existe | Inexistente, vencido, revogado e usado por outra conta dão a mesma resposta |
| Dois resgates juntos | A linha do código é travada na transação e o recibo tem `codigo_id` único |
| Rede cai no meio | O jogo repete o mesmo número de pedido e recebe o mesmo recibo. Se o jogo fechar, o recibo é conferido ao entrar no hub |
| Jogador mexer na tabela | RLS ligada, nenhuma política e nenhum privilégio. O jogador só executa `resgatar_codigo` e `minhas_entregas_codigo` |
| Usar a função de admin | Só a chave secreta executa `codigos_admin_*` |

As tentativas ficam 30 dias em `codigos_tentativas`, com o motivo real, sem o texto digitado e com o IP só em hash.

## Limites conhecidos

- **O inventário da conta ainda é escrito pelo jogo.** O progresso (`perfis.progresso`) é salvo pelo cliente
  desde antes. Ninguém consegue forjar um código, mas quem adulterar o próprio jogo pode escrever itens na
  própria conta sem código nenhum. Fechar isso pede inventário decidido no servidor, que é outro trabalho.
- Contas só locais (sem internet ou sem conta online) não resgatam.
- O limite por IP usa o endereço que o Supabase informa no cabeçalho `cf-connecting-ip`. O limite por conta
  não depende disso.
- Se a conta já tiver o item, o código é consumido do mesmo jeito e nada duplica (a Prata soma).

## Arquivos

- Banco: `supabase/codigos_promocionais.sql`.
- Jogo: `nucleo/codigos.gd` (resgate e recibos), `interface/hub/aba_codigo.gd` (aba), `interface/hub/painel_codigo.gd` (painel), textos em
  `data/hub_textos.json`, bloco `codigo`.
- Ferramenta: `ferramentas/codigos_admin/` (fora do instalador por `export_presets.cfg`).
- Provas: `supabase/testes/testar_codigos.py` (servidor, roda no gate), `supabase/testes/provar_telas.py`
  (caminho inteiro com prints) e `ferramentas/testes/teste_codigos.gd` (suíte do jogo).
