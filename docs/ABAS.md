# Hub: mapa do código

`interface/ui_hub.gd` só decide qual aba ou janela desenha, recebe clique, rolagem e tecla.
O resto fica em `interface/hub/`. Toda aba usa as mesmas peças; nenhuma define cor ou letra própria.

| O que | Arquivo |
|---|---|
| Cor, letra, espaço e grade | `interface/hub/estilo.gd` |
| Painel, botão, abas, barra, cartão, rolagem, vazio, carregando | `interface/hub/componentes.gd` |
| Textos | `data/hub_textos.json` (inglês em `data/idioma_en.json`) |
| Leitura dos dados da conta e do jogo | `interface/hub/dados.gd` |
| Imagens em segundo plano | `interface/hub/miniaturas.gd` |
| Campos de digitar | `interface/hub/campos.gd` |

| Tela | Arquivo | Dados |
|---|---|---|
| Cabeçalho | `cabecalho.gd` | conta |
| Jogar (conceito 2) | `aba_jogar.gd`, `palco.gd` | `modos_menu.json`, `artes_padronizadas.json` |
| Personagens (B) | `aba_personagens.gd`, `personagens_animacao.gd` | `balance.json`, `lore.json`, `faccoes.json` |
| Missões (B) | `aba_missoes.gd` | `missoes.json`, `passe.json` |
| Coleção (grade e detalhe) | `aba_colecao.gd`, `colecao_detalhe.gd` | `colecao.json`, `colecao_layout.json` |
| Loja, seção Prata | `aba_loja.gd` | `colecao.json` (rotação), `loja.json` (mercado) |
| Loja, seção Gold | `loja_gold.gd`, `painel_compra_gold.gd`, `painel_pagamento.gd` | servidor (`supabase/loja_gold.sql`), vitrine em `loja_gold.json` |
| Resgatar código (subaba do Perfil) | `aba_codigo.gd`, `painel_codigo.gd`, `nucleo/codigos.gd` | servidor (`supabase/codigos_promocionais.sql`), guia em `CODIGOS_PROMOCIONAIS.md` |
| Correio | `painel_correio.gd`, `nucleo/correio.gd` | servidor (`supabase/correio.sql`), `correio.json` |
| Perfil, Conquistas, Configurações | `aba_perfil.gd`, `aba_conquistas.gd`, `aba_config.gd` (abas por categoria em `interface/ui_config.gd` e `data/configuracoes.json`; a de Admin só com cargo) | conta |
| Guild | `painel_guild.gd`, `nucleo/guild.gd` | servidor (`supabase/guild.sql`), guia em `GUILD.md` |
| Amigos, ouro da partida, avisos | `painel_amigos.gd`, `painel_ouro.gd`, `avisos.gd` | conta |

Gate: `.github/workflows/gate-abas.yml` roda `ferramentas/gate_abas.py`, a suíte completa e os
prints 1920x1080 (`ferramentas/print_tela_inicial_abas.gd`).
