# Telemetria geral

Opt-in desligado por padrão em Configurações, Jogo, Enviar dados anônimos. Sem nome, e-mail, conta ou conversa.

Eventos do jogo: herói escolhido, início e fim de partida, resultado, mapa, modo, duração, FPS e erros pelo Glitchless já ligado. Schema Supabase em `supabase/schema.sql`, tabela `telemetria_eventos` e view agregada `telemetria_resumo`, para rodar no SQL Editor do dono do projeto. Cliente só insere, resumo não é público.

Painel local: `docs/painel-telemetria.html`. Ele lê um JSON exportado do resumo e ordena heróis mais escolhidos, sem guardar segredo.

## Peso de cada parte do quadro (`quadro_partes`)

No fim de cada partida (fora treino, com o opt-in ligado e a janela em foco), vai um evento com médias em milissegundos, montado por `nucleo/medidor_quadro.gd`: `quadro`, `luta`, `bots`, `cena`, `interface`, `envio`, `placa` e `resto`. As mesmas chaves com `_lento` são as do 1% de quadros mais lentos, que é onde aparecem as travadas. Vão também `fps`, `fps_1_pior`, `acima_50ms`, `quadros`, `lutadores`, `limite_fps`, `mode` e `vs`. `placa` corre ao mesmo tempo que o resto, por isso não entra na soma; `resto` inclui espera do limite de FPS e do VSync. Nada do jogador vai junto. Prova: `ferramentas/testes/teste_medidor_quadro.gd`.

## Balance por herói (`balance_heroi`)

No fim de cada partida (fora treino, só host/solo para não contar a mesma partida uma vez por cliente, e respeitando o opt-in acima), vai **um evento agregado por lutador**, montado por `nucleo/telemetria_balance.gd` a partir do boletim pós-partida. Nada é enviado por golpe.

Campos: `heroi`, `bot`, `modo`, `mapa`, `duracao_s`, `tempo_vivo_s`, `tempo_morto_s`, `dano_causado`, `dano_recebido`, `cura`, `absorvido`, `mortes`, `abates`, `assistencias`, `nivel`, `lugar`, `vitoria`, `dano_por_min_vivo`, `mortes_por_10min`, `skills` (usos por skill), `skills_total`, `cartas` (escolhas por carta), `cartas_total` e `dano_por_fonte` (dano causado por fonte: ataque, q, w, e, r, veneno...). Sem nome, conta ou id do lutador.

Com isso dá para comparar heróis por dano/min vivo, mortes/10min, tempo vivo, uso de skill e escolha/dano de carta/fonte, separando bot de humano e por modo/mapa. Prova: `ferramentas/testes/teste_telemetria_balance.gd` (entra no gate como os outros `teste_*.gd`).
