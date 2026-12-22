# Abas modulares

| Aba | Interface | Texto/dados |
|---|---|---|
| Jogar (A conceito 2) | interface/ui_hub.gd draw_play | data/hub_lobby.json, data/abas_textos.json |
| Personagens B | interface/ui_heroes.gd | data/abas_textos.json |
| Missoes B | interface/ui_hub.gd draw_missions_tab | data/missoes_layout.json, data/abas_textos.json |
| Colecao | interface/ui_colecao.gd | data/colecao_layout.json, data/abas_textos.json |
| Loja | interface/ui_colecao.gd draw_loja | data/loja.json |

Gate: .github/workflows/gate-abas.yml roda ferramentas/gate_abas.py, suite completa, prints 1920x1080 de cada aba e GIF de interacoes como artefato. Login novo e zona aprovada do Atlas nao sao tocados nesta entrega.
