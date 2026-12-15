# Atualizações automáticas no Discord

Cada release publicada do Arena of Ascendants posta sozinha um embed no
canal do Discord do jogo: build, novidades (commits desde a build anterior),
link do instalador e link da release. Não precisa de bot ligado em nenhum
PC, quem posta é o GitHub Actions pelo workflow
`.github/workflows/discord-atualizacoes.yml`, usando o script
`ferramentas/discord_avisar_release.py`.

## Ligar uma vez (Christopher, 2 minutos)

1. No Discord do jogo, abra o canal de atualizações (ex.: `#atualizações`).
2. Engrenagem do canal > Integrações > Webhooks > Novo webhook.
3. Nome: `Arena of Ascendants`. Copie a URL do webhook.
4. No GitHub, repo `Sircht/arena-of-ascendants` > Settings > Secrets and
   variables > Actions > New repository secret.
5. Nome: `DISCORD_WEBHOOK_URL`. Valor: cole a URL copiada. Salve.

Nunca cole essa URL em chat nem em arquivo do repo. Quem tem a URL posta no
canal como se fosse o jogo. Se vazar, apague o webhook no Discord e crie
outro, atualizando o secret.

## Testar sem esperar build nova

GitHub > Actions > "Discord: avisar atualização" > Run workflow. Sem tag,
anuncia a release mais nova. Serve para conferir o visual no canal.

## Sem o secret

O workflow roda, avisa no log que o secret falta e termina verde. Nada
quebra, só não posta.

## Mudar o visual

Texto, cor, campos e ícone moram em `ferramentas/discord_avisar_release.py`.
Para ver o payload sem enviar nada:

```
python3 ferramentas/discord_avisar_release.py --exemplo
```
