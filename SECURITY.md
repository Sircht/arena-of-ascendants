# Segurança

Este é um repositório privado de um jogo em desenvolvimento.

## Reportar um problema

Se você encontrar uma vulnerabilidade (por exemplo, uma brecha na rede
multiplayer ou exposição de dados de conta), avise o mantenedor
(Christopher / @Sircht) em privado antes de divulgar qualquer detalhe.
Não abra issue pública com instruções de exploração.

## Regras do projeto

- Nenhum segredo (token, senha, chave) entra no repositório. Use variáveis
  de ambiente locais; arquivos `.env*` estão no `.gitignore`.
- O anfitrião da partida é autoritativo: o cliente nunca decide dano,
  posição final ou recompensa. Mudanças de rede devem preservar isso.
- Dados de conta são locais; não colete nem envie dados pessoais sem
  necessidade e sem deixar isso explícito no jogo.
