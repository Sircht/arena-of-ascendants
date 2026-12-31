# Gate simples

Decisão do dono em 31/12/2026: balanceamento e mudança básica não esperam
o gate pesado, e checagem de coisa que não existe mais no jogo sai do caminho.

## O que é simples

- Só número em `data/*.json`, mesma estrutura, sem campo novo nem apagado.
  Vale balance, cartas, runas, bots e números de efeito.
- Só texto em `data/*.json`, documentação e `data/versao.json`.
- Troca de imagem ou som pelo mesmo nome e caminho em `assets/`.

Isso pode ir direto na main, sem PR. A release classifica o diff com
`ferramentas/gate_simples.py`, roda a validação leve e pula a suíte
completa e a prova visual pesada. O instalador continua sendo gerado e
publicado do mesmo jeito.

## O que continua no gate completo

- Código `.gd`, cena, shader, regra nova, skill nova e herói novo.
- Campo novo ou apagado em JSON, arquivo novo, apagado ou renomeado.
- Rede, login, sessão, save, banco, loja, pagamento e conta adm.
  `data/loja.json`, `data/pagamento.json`, `data/adm.json` e
  `data/supabase.json` nunca são simples, mesmo sendo só número.
- Mistura de número com qualquer item acima.

Na dúvida o classificador responde completo. Base quebrada também.

## Validação leve que continua valendo

`ferramentas/gate_simples.py` roda em segundos no workflow
`gate-simples`, no gate das abas como classificador e na release.
Ele confere JSON válido em `data/`, versão com codinome e destaques, e
chama `ferramentas/validar_balance.py`, que barra só erro de formato e
exagero absurdo:

- Vida, velocidade, força, poder, defesa e penetração fora de limite são.
- Dano de skill acima de 500, recarga fora da faixa, skill faltando.
- DPS simulado acima do teto do papel: Assassino 650, Atirador 600,
  Lutador 600, Mago 550, Tanque 500, Suporte 450.
- DPS abaixo de 40, que quase sempre é erro de formato.
- Loja e pagamento continuam fechados, conta adm continua só Saint.

Não existe mediana única do elenco. Classe que entrega utilidade não é
punida por bater menos, e assassino não é punido por bater mais.
Balance fino é decisão de quem joga e testa, não da planilha.

## Como conferir antes de subir

```text
python3 ferramentas/gate_simples.py --base origin/main
```

A saída diz arquivo por arquivo se é SIMPLES ou COMPLETO e o porquê.
