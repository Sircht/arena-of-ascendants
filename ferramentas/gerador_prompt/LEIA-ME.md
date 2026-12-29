# Gerador de prompt das artes

`GeradorDePrompt.exe` monta prompts de splash art, arte de seleção, retrato, ícone e ícone de skill
no estilo do jogo. Funciona sem internet; você cola o prompt no gerador de imagem que usar.

- Compilar: `sh compilar.sh` (sai em `build/`, que não vai para o git).
- Mudar o estilo, um herói ou uma skill: `app/dados.js`.
- Testar: `go test ./...` e `node teste_tela.js`.

O Windows pode mostrar o aviso do SmartScreen porque o .exe não é assinado
("Mais informações" e "Executar assim mesmo").
