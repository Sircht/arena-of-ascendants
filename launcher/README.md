# Arena of Ascendants • Launcher 1.0.0

Candidato para revisão local em Windows 10/11 x64, com .NET Framework 4.8. Base `Sircht/arena-of-ascendants`, `main` e `build-62` em `15cd3691de16702530736be04105dc56c9a7a322`. Este pacote não inclui o jogo. A primeira instalação precisa de internet.

## Instalar e jogar

1. Confira o SHA-256. Execute `Arena-Setup-x64.exe` ou extraia o ZIP portátil e abra `AscendantsLauncher.exe`. O instalador é por usuário e cria atalhos no menu Iniciar e na área de trabalho.
2. Em **Entrar**, escolha um nome de 3 a 16 letras, números, hífens ou sublinhados. O launcher aplica a lista de nomes reservados de `nucleo/accounts.gd`. A letra no topo identifica o perfil. **Trocar** altera a sugestão de nome. Não renomeia a conta nem transfere progresso entre jogadores.
3. Em **Arquivos**, escolha a pasta antes de instalar, se desejar. O launcher cria uma subpasta `ArenaOfAscendants`. Escolher outra biblioteca preserva a anterior, sem mover os arquivos. Instalações extraídas à mão não são importadas automaticamente.
4. Clique em **Instalar** e depois em **Jogar**. O login ou cadastro ocorre no próprio jogo. O launcher não pede senha. Use Tab, Enter e Espaço para navegar e Esc para voltar.
5. Feche o jogo antes de atualizar, reparar, restaurar ou desinstalar. Em caso de falha, use **Tentar de novo** e repita a ação. Após instalar, você pode jogar sem rede e consultar as últimas notícias em cache. Uma verificação lenta pode ser cancelada. O download interrompido recomeça do início.
6. **Reparar** lê o manifesto da instalação e identifica arquivos danificados ou ausentes. Restaura apenas os afetados a partir do ZIP local e copia os íntegros para o novo diretório. Se o cache falhar, baixa o ZIP inteiro da mesma tag e exige o hash original. O GitHub não fornece um patch diferencial para a build 62. **Arquivos → Restaurar versão anterior** valida o backup antes de trocar.

## Dados locais

| Conteúdo | Caminho padrão |
|---|---|
| Launcher instalado | `%LOCALAPPDATA%\Programs\AscendantsLauncher` |
| Perfil e notícias | `%LOCALAPPDATA%\AscendantsLauncher\perfil.json` e `noticias.json` |
| Biblioteca | `%LOCALAPPDATA%\AscendantsLauncher\Game` |
| Saves, contas e preferências | `%APPDATA%\Godot\app_userdata\Arena of Ascendants` |
| Logs do Godot | subpasta `logs` dos saves, quando criada |

O portátil também usa os dados do usuário. Em **Aplicativos instalados**, o desinstalador remove os arquivos gerenciados da biblioteca ativa. A opção padrão mantém dados pessoais. Se recusar a preservação, uma segunda confirmação é necessária para apagar as contas de todos os jogadores deste usuário do Windows, progresso, configurações conhecidas e perfil do launcher. Logs, pastas antigas e arquivos desconhecidos ficam no disco. Na edição portátil, remova o jogo com `AscendantsLauncher.exe --remove-game`, feche a aplicação e remova o executável extraído.

A build 62 usa `[meta] last_user` no `user://accounts.cfg`. Antes de iniciar essa versão, o launcher atualiza só essa entrada por substituição atômica do arquivo UTF-8, sem mudar credenciais, tokens ou saves. Uma conta lembrada válida pode prevalecer sobre o nome sugerido. As versões futuras com `launcher_name=true` recebem `-- --launcher-name=Lyra_62` em `main.gd`. O jogo valida o argumento e preenche o campo de nome. A senha permanece sob responsabilidade do jogo.

## Como aplicar o código

Na raiz de uma cópia limpa da base indicada, extraia o patch fora da árvore e use

```sh
git apply --check /caminho/launcher-build62.patch
git apply /caminho/launcher-build62.patch
godot --headless --import
godot --headless -s res://launcher/tests/nome.gd -- --launcher-name=Lyra_62
godot --headless -s res://ferramentas/testar.gd
```

A pasta `launcher/` tem `.gdignore`. A interface usa as imagens existentes de `assets/logo/`, `assets/mag/splash_rework.jpg` e `assets/ui/fundo_menu_arena.png`. O patch não inclui assets de VFX nem binários. O Godot pode criar metadados de importação locais.

## Compilar e testar

No Windows, instale VS Build Tools 2022 com Roslyn, .NET Framework 4.8 Developer Pack e NSIS 3.11 com suporte a amd64-unicode. Na raiz, execute em PowerShell

```powershell
.\launcher\build.ps1
.\launcher\bin\Tests.exe --github
```

A primeira linha compila, roda os testes locais, gera EXE, setup, portátil e hashes em `launcher/bin/`. A segunda é opcional e baixa a release estável para um diretório temporário. Confere a instalação e simula a corrupção de uma cópia descartável do PCK para testar o reparo offline. Não inicia o jogo. A workflow manual `.github/workflows/launcher-windows.yml` usa `windows-latest`, testa a abertura e a instalação silenciosa e envia artefatos para Actions com permissão de leitura do repositório. Não cria release.

Em Linux, use Mono 6.12 com WinForms, Facades e libgdiplus, NSIS 3.11, Microsoft.Net.Compilers.Toolset 4.8.0 e Microsoft.NETFramework.ReferenceAssemblies.net48 1.0.3. Extraia os dois pacotes NuGet oficiais. Configure caminhos absolutos e execute

```sh
export CSC=/caminho/roslyn/tasks/net472/csc.exe
export NET48=/caminho/netref/build/.NETFramework/v4.8
bash launcher/build-mono.sh
mono launcher/bin/Tests.exe --github
```

Para gerar capturas de teste com uma tela X11 de pelo menos 1200 × 800, rode `HOME=$(mktemp -d) mono launcher/bin/Tests.exe --shots /caminho/prints` em um display dedicado. Os testes gráficos usam uma biblioteca temporária e notícias simuladas. O executável de produção só usa a API oficial. Use as mesmas versões de compilador e recursos para comparar o EXE determinístico. Metadados de hora do NSIS, ZIP e assinatura podem mudar os hashes entre builds.

## Contrato das releases do jogo

A consulta usa GET em `https://api.github.com/repos/Sircht/arena-of-ascendants/releases/latest`. O canal estável aceita tags `build-N` em ordem numérica. A versão interna 0.50 de `project.godot` não determina a ordem. A tela de notícias vem do campo `body`. Escreva as mudanças na descrição da release. O histórico do repositório está em `CHANGELOG.md`.

| Asset | Conteúdo |
|---|---|
| `ArenaOfAscendants-windows.zip` | Somente `Arena of Ascendants.exe` e `Arena of Ascendants.pck` na raiz, com esses nomes exatos |
| `ArenaOfAscendants-windows.zip.sha256` | SHA-256 hexadecimal, dois espaços e o nome do ZIP |
| `ArenaOfAscendants-windows.manifest.json` | `build` numérico, `zip_sha256`, `launcher_name` booleano e `files` com `name`, `size` em bytes e `sha256` |

Depois de assinar o jogo e fechar o ZIP, execute `python launcher/manifest.py build/ArenaOfAscendants-windows.zip 63` substituindo 63 pelo número efetivo da tag. O script pressupõe que builds posteriores à 62 já incluem o argumento do patch. Publique os três arquivos juntos somente após aprovação. O patch acrescenta essa geração ao fluxo existente de release do jogo. **Esse fluxo preexistente publica automaticamente quando ocorre push em main.** O fluxo novo do launcher é separado e manual. Não marque uma release exclusiva do launcher como Latest do jogo.

O launcher exige HTTPS e o caminho exato do asset no repositório. Valida redirecionamentos de CDN GitHub, tamanho, SHA-256 do GitHub ou arquivo lateral e, quando disponível, o manifesto. Hashes publicados precisam concordar. Se ambos os hashes do ZIP faltarem, a instalação para. Na build 62 o GitHub fornece o digest e o launcher gera o manifesto por arquivo localmente. A extração usa uma lista fechada de dois nomes e limita o tamanho. Arquivos novos ficam isolados até a troca atômica de `active.json`, mantendo `previous.json` para restauração. Recomenda-se NTFS e espaço para o ZIP, a versão anterior e a nova. Quedas abruptas podem deixar arquivos temporários.

## Assinatura e confiança

Use um certificado Authenticode de assinatura de código em armazenamento seguro do Windows com acesso à chave privada e Windows SDK com `signtool.exe` no PATH. Execute `.\launcher\build.ps1 -Thumbprint $thumbprint -TimestampUrl $tsaHttps` com o serviço RFC 3161 HTTPS da autoridade certificadora. O script assina e verifica o launcher antes de montar o instalador, depois assina e verifica o setup e recalcula os hashes. O desinstalador interno requer uma etapa própria de assinatura do NSIS se essa for a política da distribuição. Não inclua chaves ou senhas no repositório.

Os binários entregues estão sem assinatura. O SmartScreen pode alertar sobre editor desconhecido. Hashes verificam integridade, sem substituir assinatura, controle de acesso ao GitHub e reputação do editor. Antes de distribuir, teste em Windows 10 e 11 com usuário padrão, confirme a licença da arte, valide assinatura, instalação, atualização, recuperação e desinstalação. Não desative as proteções do Windows.
