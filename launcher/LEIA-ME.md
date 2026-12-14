# Launcher (Windows)

Criado em 14/12/2026 (build-65). Não existia launcher antes no repositório, na Library nem nos threads.

- `Iniciar Arena.bat`: dê dois cliques. Ele chama `arena_launcher.ps1`.
- O launcher lê `versao.txt` (escrito pelo workflow em cada Release) e compara com a Release mais recente de `Sircht/arena-of-ascendants`.
- Se houver build nova, baixa `ArenaOfAscendants-windows.zip`, troca os ficheiros da pasta (pede para fechar o jogo se estiver aberto) e abre o jogo.
- Sem internet abre o jogo instalado. `Iniciar Arena.bat -SoAbrir` abre sem procurar atualização.
- Os ficheiros vão dentro do zip da Release, ao lado do `.exe` (passo "Compactar" de `.github/workflows/release-windows.yml`).
- Build completa: com `edicao.txt` = `completo` (vem no zip completo), atualiza pelo `ArenaOfAscendants-windows-completo.zip`; se a Release nova ainda não tiver esse zip, abre a versão instalada.
- Launcher portátil: o workflow publica `ArenaLauncher-portatil.zip` como asset próprio de cada Release
  (link fixo `https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaLauncher-portatil.zip`).
  Descompacte numa pasta vazia e abra `Iniciar Arena.bat`: sem jogo na pasta, ele baixa e instala a build mais nova.
