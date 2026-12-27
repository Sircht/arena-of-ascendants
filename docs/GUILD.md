# Guild

Cada conta online pode ter uma guild. A tag aparece antes do nome do jogador: **[AOA] Saint**.

## Regras

- Nome de 3 a 24 letras ou números. Tag de 2 a 5 letras ou números, sempre maiúscula, sem acento.
- Nome e tag são únicos e não mudam depois de criados.
- Uma guild por conta, até 50 membros. Só entra quem recebeu convite pelo nome.
- **Líder**: convida, expulsa, promove, rebaixa e passa a liderança.
  **Oficial**: convida e expulsa membro comum. **Membro**: vê a lista e sai.
- Líder que sai passa a guild ao oficial mais antigo, ou ao membro mais antigo. Guild vazia some e a tag fica livre.
- Tags reservadas ficam na tabela `guild_tags_reservadas`. `AOA` só pode ser criada pela conta Saint.

## Onde fica

| O quê | Arquivo |
|---|---|
| Regras, tabelas e permissões | `supabase/guild.sql` |
| Cópia no jogo e formato da tag | `nucleo/guild.gd` (`nome`) |
| Janela, aberta pelo rodapé do Jogar | `interface/hub/painel_guild.gd` |
| Textos | `data/hub_textos.json`, bloco `guild` (inglês em `data/idioma_en.json`) |

A tag aparece no cabeçalho, no perfil, na sala, na seleção de heróis, no loading, sobre o herói, no placar,
no chat e no fim de partida. A lista de abates e os avisos de um lugar só mostram o nome, porque o espaço é curto.
O canal `/g` do chat fala com quem é da mesma guild e está na mesma sala.

## Ligar

Rodar `supabase/guild.sql` no SQL Editor do projeto, uma vez (pode rodar de novo). Antes disso, a janela diz
que a guild ainda não está disponível e o resto do jogo segue igual.

## Provar

- Servidor: `python3 supabase/testes/testar_guild.py` (banco descartável, roda no gate).
- Tela: `python3 supabase/testes/provar_guild.py <pasta>`.
- Jogo: `ferramentas/testes/teste_guild.gd`, dentro da suíte.

## Limite conhecido

Na sala, a tag vem do jogo de cada um, como o nome e o título. Quem alterar o próprio jogo consegue mostrar
outra tag numa sala. Criar, entrar e administrar a guild não têm esse furo, porque quem decide é o servidor.
