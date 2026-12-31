# Balance rápido

Decisão do dono em 28/12/2026: mudar balanceamento sobe rápido para o jogo, sem burocracia.

## O que pode ir direto na main, sem PR

- Mudança só de número em `data/balance.json`.
- Mudança só de número em outro arquivo de dados em `data/`, como cartas, runas e bots, sem mudar campo novo nem regra.
- Commit direto na main com mensagem curta dizendo herói, número antes e depois e o porquê. Exemplo: `Balance: Vesper basico 52 para 48, apagando rapido demais`.
- Todo push na main publica build pelo fluxo normal de release.

## O que continua por PR

- Campo novo, regra nova, skill nova ou mudança em código `.gd`.
- Mudança que mistura número com código, arte, rede, login ou save.
- Herói novo.

## Validação leve que continua valendo

`ferramentas/gate_simples.py` classifica o diff e chama `ferramentas/validar_balance.py` em segundos no workflow `gate-simples`, em push na main e em PR. Regra completa em `docs/gate-simples.md`. Ele barra só erro de formato e exagero absurdo:

- Vida, velocidade, força, poder, defesa e penetração fora de limite são.
- Dano de skill acima de 500, recarga fora da faixa, skill faltando.
- DPS simulado acima do teto do papel: Assassino 650, Atirador 600, Lutador 600, Mago 550, Tanque 500, Suporte 450.
- DPS abaixo de 40, que quase sempre é erro de formato.
- Loja e pagamento continuam fechados, conta adm continua só Saint.

Não existe mais mediana única do elenco. Classe que entrega utilidade não é punida por bater menos, e assassino não é punido por bater mais. Balance fino é decisão de quem joga e testa, não da planilha.

## Gate pesado

PR simples não roda o gate pesado das abas nem a suíte completa da release. PR que mistura código com número roda tudo, como antes.
