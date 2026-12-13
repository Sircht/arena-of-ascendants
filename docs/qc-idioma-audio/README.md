# Idioma e áudio • d97740c

Configurações pela engrenagem no login ou no lobby e pelo menu de pausa. Clique em Português ou English. Para ajustar o volume, clique ou arraste o losango. O ganho muda durante o movimento e a preferência é gravada ao soltar. A opção Efeitos inclui interface, ambiente e vozes.

|Cena|Português 720p|English 720p|Português 1080p|English 1080p|
|---|---|---|---|---|
|menu|[PT](menu-pt-720.png)|[EN](menu-en-720.png)|[PT](menu-pt-1080.png)|[EN](menu-en-1080.png)|
|hub|[PT](hub-pt-720.png)|[EN](hub-en-720.png)|[PT](hub-pt-1080.png)|[EN](hub-en-1080.png)|
|lobby|[PT](lobby-pt-720.png)|[EN](lobby-en-720.png)|[PT](lobby-pt-1080.png)|[EN](lobby-en-1080.png)|
|hud|[PT](hud-pt-720.png)|[EN](hud-en-720.png)|[PT](hud-pt-1080.png)|[EN](hud-en-1080.png)|

Capturas controladas em Godot 4.7.2 com llvmpipe. Os menus foram alternados no mesmo processo. A cena de HUD aproxima os seis heróis aos 82 s com visão liberada. A aferição de volume usa ganho linear e mute no AudioServer, sem medição de saída acústica.

Em dois processos com diretório de usuário isolado, o segundo restaurou English, Geral 100%, Música 0% com mute ativo e Efeitos 50%. O teste automatizado usa arquivo temporário e verifica clique, arraste, liberação, persistência, independência dos canais e volumes 0%, 50% e 100%.

A UI consulta o catálogo em data/idioma_en.json. Uma frase sem correspondência mantém o original em português. A verificação de conteúdo inclui nomes, descrições e textos narrativos disponíveis para 83 cartas, 10 eventos e 10 combos, além de rótulos de efeitos e nomes de famílias. Cobertura de catálogo não garante a revisão visual de todas as combinações, de textos de jogadores ou de ferramentas administrativas.
