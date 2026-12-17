# Modularização, sessão e HUD

Base: main 53f675d, build-258, v0.1.2-alpha.

## O que muda
- Novo módulo nucleo/sessao_login.gd, dono das travas de entrada desta abertura.
- Entrar automático dispara uma vez. ESC no login cancela e trava, sem abrir menu de fechar, sem fechar o jogo e sem voltar ao launcher.
- Religar a opção na tela libera a trava de propósito. Sair da conta encerra a sessão sem rearmar o automático e sem fechar o processo.
- Tooltip de skill, forma e poção com caixa de 320, altura pelo texto inteiro, sem truncar linha de números, e caixa presa dentro da tela.
- Teste de estados em ferramentas/testes/teste_sessao_login.gd, chamado pela suíte.
- Versão pública avança para 0.1.3-alpha com changelog curto.

## Prova e limite honesto
- Sintaxe do módulo novo conferida isolada no Godot 4.7.2.
- Regras de estado conferidas em espelho executável.
- Print e GIF em docs são simulação de layout do tooltip, não captura do Godot.
- Fechar de verdade pede Actions verde, release publicada e playtest do Christopher no PC dele, launcher, login, ESC, hub e tooltip no Dojo.

## Próximos módulos, um por PR
Launcher, hub, Dojo, skills e combate, VFX com pooling, Atlas novo, escudos orbitais, Daiken. Renomeação Nocthar e Boreas só nome visível, ID interno intacto. Splash da Lyra só depois do julgamento do Christopher.
