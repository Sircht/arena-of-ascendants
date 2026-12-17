# Telemetria geral

Opt-in desligado por padrão em Configurações, Jogo, Enviar dados anônimos. Sem nome, e-mail, conta ou conversa.

Eventos do jogo: herói escolhido, início e fim de partida, resultado, mapa, modo, duração, FPS e erros pelo Glitchless já ligado. Schema Supabase em `supabase/schema.sql`, tabela `telemetria_eventos` e view agregada `telemetria_resumo`, para rodar no SQL Editor do dono do projeto. Cliente só insere, resumo não é público.

Painel local: `docs/painel-telemetria.html`. Ele lê um JSON exportado do resumo e ordena heróis mais escolhidos, sem guardar segredo.
