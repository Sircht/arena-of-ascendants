## Próxima versão: skin Ember Grand Circus
- Terceira skin da linha Grand Circus: a Ember vira a ilusionista do Teatro em Chamas, de cartola com coroa de ouro, laço vermelho, casaca de duas caudas que terminam em chamas, mangas de sino, calça listrada e frascos de fogo na corrente.
- As skills partem das chamas de sempre e viram truque de mágica: o Q dispara um coelho de fogo, quem está com a Brasa fica com um coelho em cima e, quando ela explode, sai uma cartola do chão, o E solta seis coelhos correndo para fora, o Shift deixa a cartola para trás numa nuvem de fumaça e a ult termina numa cartola gigante. Golpes e explosões soltam confete.
- Os coelhos do time inimigo puxam para o vermelho. Só visual: dano, área, alcance e tempo são os mesmos.
- Vem com splash, recorte e um avatar. Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_vorana_circo` no console de admin.
- Onde mexer: `data/skins_vorana.json`, `variantes` em `data/efeitos_skill/vorana.json`, `assets/vorana/efeitos/coelhos.gd` (coelhos e cartola), `ferramentas/vorana/coelho_circo.py` (desenho do coelho) e `ferramentas/vorana/circo.py` (modelo).

## Próxima versão: skin Mori Grand Circus
- Segunda skin da linha Grand Circus: cartola com estrelas, bigodão branco, casaca vermelha de cauda com bordado de ouro, colete creme, bengala de bola de ouro no lugar da pá, escudo de alvo no lugar do caixão e lanterna de estrelas.
- As skills partem dos efeitos de sempre e mudam de cara: o Q abre um picadeiro com cataventos no lugar dos lírios, o Elo vira um cordão de lâmpadas com bandeirinhas e estrelas, o escudo acende como um alvo, e a ult ergue uma lona de circo com pedestais acesos e acrobatas fantasmas voando em volta. Eles também sobem quando a Chama Teimosa salva alguém. Golpes e quedas soltam confete.
- A cor do time continua valendo: lona azul no seu time, vermelha no inimigo. As estrelas dos olhos ficam fracas enquanto a Chama Teimosa recarrega, como a vela do Mori normal.
- Só visual: dano, cura, alcance e tempo são os mesmos. O modelo é mais leve que o do Mori normal (18.318 triângulos contra 25.584).
- Vem com splash, recorte e um avatar. Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_mori_circo` no console de admin.
- Onde mexer: `data/skins_mori.json`, `variantes` em `data/efeitos_skill/mori.json`, `assets/mori/efeitos` (picadeiro, lona e fantasmas), `shaders/mori_elo.gdshader` e `ferramentas/mori/circo.py` (modelo).

## Próxima versão: skin Tekton Grand Circus
- Primeira skin da linha Grand Circus: globo de cristal roxo no lugar da cabeça, casaca vermelha e azul com dragonas de ouro, calça listrada, sapatos de bico enrolado e três malabares no lugar dos obeliscos.
- As skills partem dos efeitos de sempre e mudam de cara: os malabares caem dando cambalhota num foco de luz em estrela, as linhas viram cordões de lâmpadas, o E desce uma cortina listrada e a ult ergue uma lona de circo com bandeirinhas. Acertos e quedas soltam confete.
- A cor do time continua valendo: lona e cortina azuis no seu time, vermelhas no inimigo.
- Só visual: dano, alcance, tempo e vida dos obeliscos são os mesmos.
- Vem com splash, recorte e um avatar. Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_tekton_circo` no console de admin.
- Onde mexer: `data/skins_tekton.json`, `variantes` em `data/efeitos_skill/tekton.json`, `arena3d/tekton_obeliscos_3d.gd`, `arena3d/confete_3d.gd`, `ferramentas/tekton/circo.py` (modelo) e `ferramentas/grand_circus/linha.py` (cores e estampas da linha).

## Próxima versão: skin Coveiro Espectral do Boreas
- Skin lendária do Boreas: chapéu de aba larga, casaco rasgado com gola de pele, braço de osso aceso e uma lanterna de almas no lugar do cajado.
- As skills mudam de cara, em verde de alma: a Lança deixa fios de espírito, a Muralha vira uma fileira de lápides de gelo, o Shift deixa o vulto dele para trás e a ult abre uma cova de onde sobem almas, com lápides na borda da área.
- Só visual: dano, área, tempo e vida da muralha são os mesmos. O modelo é um pouco mais leve que o do Boreas normal.
- Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_boreas_espectral` no console de admin.
- Onde mexer: `data/skins_boreas.json`, `variantes` em `data/efeitos_skill/mag.json`, `assets/mag/efeitos/cova_das_almas.gd` e `muralha_lapides.gd`, `ferramentas/blender/boreas/coveiro.py` (modelo).

## Próxima versão: Raijin maior e com mais peso
- Raijin ficou uns 40% maior, azul escuro por dentro e claro nas bordas. A área em que ele leva dano não mudou.
- O lobo ganhou peso: dá o bote quando morde, recua no rugido, deita nas curvas, estica no salto e assenta na queda. As patas soltam descargas no chão e a corrida deixa um rastro de raio.
- Tiros do lobo refeitos: as Presas Voltaicas são duas lâminas curvas com rastro, o Rugido é uma esfera de trovão azul com raios por dentro, e os lobos da Caçada deixam rastro. Todos saem da boca.
- Os tambores do Sirius viraram um aro com oito discos e um símbolo de três vírgulas. Eles continuam acendendo com a energia. O cristal na boca do cajado brilha sempre.
- Balanceamento: carregar a Lança do Trovão (Q) deixa o Sirius com 25% da velocidade (antes 70%). Conjurar o Julgamento Celestial (E) o segura por 0,5 s com 15% da velocidade (antes 0,3 s com 40%). Só na forma humana.
- Onde mexer: `velocidade_carregando` (Q), `trava_movimento_s` e `velocidade_atirando` (E) no bloco `sirius` de `data/balance.json`; tamanho e peso do lobo em `arena3d/raijin_3d.gd` (`ESCALA`, `BOTES`); tiros em `arena3d/sirius_3d.gd` e `shaders/sirius_luz.gdshader`.

## Próxima versão: texturas soltas para o Sirius
- Cor, brilho e transparência do Sirius e do Raijin agora são PNGs separados, arrumados por parte do corpo, com um mapa que diz onde fica cada uma. Dá para editar em qualquer programa de imagem.
- Skin nova virou uma pasta de PNGs e um bloco em `data/skins_sirius.json`, com as cores dos tiros, dos raios e do contorno do lobo. O que a skin não trouxer vem da normal.
- Com a energia cheia, o corpo do Sirius acende na beira, como no imparável, em azul. Saiu a cabeça de lobo que aparecia por cima dele.
- A Centelha Arcana e a Lança do Trovão saem do cristal do cajado. Antes nasciam do lado da mão livre.
- Saiu a barra de energia de cima das skills: ela fica só na faixa embaixo da vida.
- Dano, alcance e recarga não mudam.
- Onde mexer: `docs/SKINS_SIRIUS.md` (passo a passo), `assets/sirius/pele`, `nucleo/pele_heroi.gd`.

## Próxima versão: golpe da Aurelia no tempo da maça
- O corte de luz do ataque básico da Aurelia agora sai junto com a maça e gira para o mesmo lado que ela. Antes ele abria depois do movimento e para o lado contrário. Vale para a normal e para a Guardiã Lunar.
- No terceiro golpe, que é de cima para baixo, a luz sai de onde a maça bate e corre para a frente.
- Só visual: dano, alcance e tempo do ataque não mudam.
- Onde mexer: `varrida_maca`, `maca1`, `maca2` e `maca3` em `data/efeitos_skill/aurelia.json`, e `assets/aurelia/efeitos/onda_maca.gd`.

## Próxima versão: Sirius, o Trovão Ancestral
- Herói novo, para todos: mago de longo alcance com duas formas. Como Sirius, acertar heróis junta Energia Arcana e acende os tambores das costas. Com 40 de energia, a tecla C o transforma em Raijin, um lobo de raio translúcido que gasta a energia para lutar, também de longe.
- Sirius: Centelha Arcana (básico), Lança do Trovão (Q, segura para carregar), Julgamento Celestial (E, cai por cima de parede e atordoa no centro) e Transposição Voltaica (Shift, sem levar dano no caminho).
- Raijin: Presas Voltaicas (básico, duas presas que se cruzam na mira), Rugido Trovejante (Q, explode quando aperta de novo), Caçada Celestial (E, três lobos), Salto Fulminante (Shift, deixa rastro que explode) e Ira de Raijin (R, feixe de até 4 s que gira devagar: uma linha fina mostra onde vai sair, ele nasce fino na boca do lobo e engrossa até a largura inteira).
- O dano sobe com o poder mágico, como nos outros magos (`escala_magia` em cada skill).
- Energia: 8 s sem acertar e ela começa a cair. No zero, Raijin volta a ser Sirius. Ela aparece só na faixa embaixo da barra de vida.
- Vem com modelos, efeitos, sons, ícones, carta própria, conquistas, títulos, história, bots e textos em inglês.
- Onde mexer: números em `data/balance.json` (bloco `sirius`, com `raijin` dentro), regras em `herois/skills_sirius.gd`, visual em `arena3d/sirius_3d.gd` e `arena3d/raijin_3d.gd`, efeitos em `data/efeitos_skill/sirius.json`, modelos em `ferramentas/sirius` e `ferramentas/raijin`. Teste: `teste_sirius.gd`.

## Próxima versão: fênix e pena novas no Arauto da Fênix
- A fênix da ult, dos tiros e da queda, e as penas soltas, ganharam desenho novo, de linhas de luz.
- Na carga da ult, a fênix surge em manchas irregulares, o contrário de como se desfaz no fim. O cone em volta ficou mais apagado, e continua mais forte para quem vai levar o tiro.
- O Shift solta metade das penas, com menos da metade do tamanho, e as do impacto também diminuíram. No Q, a fênix se desfaz junto com o raio e a carga ficou em cor de fogo.
- Vale para a Solenne com qualquer skin: durante a carga da ult ela gira até 120 graus por segundo (`giro_graus_s` em `data/balance.json`), uns 108 graus na carga inteira. Antes o cone virava para qualquer lado na hora.
- Onde mexer: artes em `ferramentas/solenne/arte`, conversão em `ferramentas/solenne/fenix_ult.py`, `presenca` em `arena3d/solenne_3d.gd`.

## Próxima versão: penas de fogo no Arauto da Fênix
- Na skin Arauto da Fênix, o Shift deixa um rastro de penas em chamas que viram brasa no chão. Cada fragmento e o raio do Q voam como uma fênix pequena, e os impactos soltam penas. Quando ela cai, sobram cinzas e uma fênix sobe do corpo.
- Só visual: a cura continua verde, os números não mudam e a Solenne normal fica igual.
- Onde mexer: `arena3d/solenne_fenix_3d.gd`, `shaders/solenne_pena.gdshader` e `a_mais` na variante `fenix` de `ferramentas/solenne/receitas.py`. `a_mais` serve para qualquer skin: ver `docs/EFEITOS_SKILL.md`.

## Próxima versão: fênix na ult do Arauto da Fênix
- Na skin Arauto da Fênix, a área do Nascer do Sol virou uma fênix de asas abertas, com borda de fogo. Ela acende da cauda ao bico enquanto a ult carrega e, no disparo, levanta voo e se desfaz em brasa. Para quem vai levar o tiro, a fênix é vermelha.
- Só visual: área, tempo, dano e cura são os mesmos, e a Solenne normal não muda.
- Onde mexer: `ferramentas/solenne/fenix_ult.py` (desenho), `shaders/solenne_fenix.gdshader` (fogo e voo), `VOO_FENIX` em `arena3d/solenne_3d.gd` e o campo `ult` em `data/skins_solenne.json`.

## Próxima versão: Guardiã Lunar remodelada
- Elmo, escudo e cetro da Guardiã Lunar refeitos do zero, peça por peça. No elmo, os olhos e a fenda são aberturas de verdade e a luz vaza de dentro. O escudo virou a gota comprida de prata com lua, cristal e estrelas. O cetro é a lua larga e facetada, com cristais acesos.
- O modelo ficou mais leve: de 22.688 para 20.980 triângulos. Golpes, tempos e alcances não mudam.
- Onde mexer: `ferramentas/aurelia/lunar_elmo.py`, `lunar_escudo.py` e `lunar_cetro.py`; tamanho e cor do brilho dos olhos em `brilhos`, `data/skins_aurelia.json`.
- As pedras do cetro e do escudo brilham com um halo azul, sempre aceso.
- O Q desenha uma lua crescente com estrelas no chão, no lugar do sol, e a barreira do E fica azul de luar, nela e no aliado protegido. A Aurelia normal continua dourada.

## Próxima versão: skin Arauto da Fênix da Solenne
- Skin nova da Solenne: casaca vermelha, plumas de fogo na cabeça, nos ombros, na capa e nas grevas, frascos em brasa e espingarda de aço com ouro lavrado. Vem com modelo, arte e ícone de perfil próprios, e tiros em laranja de fogo. Golpes, tempos e alcance não mudam.
- A cura e a luz no chão continuam verdes, para o time reconhecer.
- Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_solenne_fenix` no console de admin.
- Onde mexer: `data/skins_solenne.json`, `skins_avulsas` em `data/colecao.json` e `ferramentas/solenne/fenix.py`. Teste: `teste_solenne_fenix.gd`.

## Próxima versão: Guardiã Lunar, skin da Aurelia
- Skin nova da Aurelia: armadura de prata e azul da noite, elmo com crescente, escudo com lua e lâmina de lua no lugar da maça, com modelo próprio, arte, ícone de perfil que vem junto e efeitos das skills em luz de lua. As asas, a auréola e o círculo da ult também mudam de cor. O verde de cura continua igual.
- Só visual: golpes, tempos e alcances são os da Aurelia normal.
- Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_aurelia_lunar` no console de admin.
- Onde mexer: `data/skins_aurelia.json`, `skins_avulsas` em `data/colecao.json` e `ferramentas/aurelia/lunar.py`.

## Próxima versão: herói que cai mantém a cor
- O corpo de quem morre não fica mais branco no chão. O clarão do último golpe travava aceso até o corpo sumir; o gelo (azul e em pé) e a invisibilidade (ciano) travavam do mesmo jeito.
- Nenhum número de luta mudou. Conserto em `combate/combate.gd` (`morte`), teste em `teste_visual_3d.gd`.
## Próxima versão: básico da Solenne cura mais
- O primeiro aliado que o tiro pega cura 3,5% da vida, no mínimo 70 (era 2,5%, no mínimo 50). O segundo aliado e a cura da passiva nela não mudaram.
- Números em `data/balance.json`, bloco `solenne`, básico: `cura`, `cura_minima`, `cura_outros` e `cura_minima_outros`.

## Próxima versão: Duelo Real sem efeitos de fora
- Quem está dentro do Duelo Real do Anthares não vê nem ouve mais as skills de quem ficou de fora: tiros, áreas, paredes, obeliscos, lâminas, lanterna, luz no chão, números e tremor. O que ainda estava no ar quando o duelo começa também some.
- Para quem está de fora nada muda. Nenhum número de luta mudou.
- `main.gd` `fora_da_tela` decide o que é de fora; quem desenha tiro, área ou parede lê de `na_tela` e `paredes_na_tela`. Na sala online cada efeito diz de quem é durante o duelo. Teste com os 16 heróis em `teste_anthares.gd`.

## Próxima versão: o que dá para quebrar mostra a vida
- Obelisco do Tekton, lanterna do Mori no chão, muralha do Boreas e pilar do Atlas ganharam uma mini barra de vida em cima, que só aparece depois que alguém bate. Inteiro, não mostra nada.
- No obelisco cada casa é um golpe de básico que falta: 5, ou 8 nos cantos da pirâmide.
- Verde é sua, azul é do aliado, vermelha é do inimigo. Muralha e pilar são laranja, porque os dois times quebram. O que está na névoa não mostra barra.
- Nenhum número de luta mudou. Tamanho, altura e cor em `data/quebraveis.json`; desenho em `interface/barra_quebravel.gd`. Teste: `teste_barra_quebravel.gd`.

## Próxima versão: munição da Solenne na barra de vida
- Embaixo da barra de vida da Solenne aparecem dois cartuchos dourados, um por tiro. O tiro dado apaga um; na recarga eles enchem de novo, e a Propulsão Solar enche os dois na hora. Aliados e inimigos também veem.
- Visual em `data/nome_jogador.json` (`barra_vida.municao`), desenho em `interface/barra_vida.gd`.

## Próxima versão: Tekton, o Arquiteto Astral
- Mago de controle, para todos. Ergue até três obeliscos; perto um do outro, eles se ligam por uma linha de luz que deixa lento quem cruza.
- Prisma (básico): dobra ao tocar um obelisco dele e sai 40% mais forte. Erguer Obelisco (Q): duas cargas, fere e empurra. Fechar a Linha (E): as linhas acendem, ferem e prendem. Pirâmide Celeste (R): três obeliscos viram uma prisão que desaba no fim. Trânsito Astral (Shift): viaja até um obelisco, que se quebra.
- Contra ele: obelisco só quebra com ataque básico, em 5 golpes (8 na ult). Quebrar um canto da pirâmide abre a saída e cancela o desabamento.
- Sala online: o relógio do convidado agora é o do anfitrião. Antes, lâminas do Gravion e lâmina acesa do Anthares podiam aparecer fora de hora na tela dele.
- Números em `data/balance.json`, bloco `tekton`; efeitos em `data/efeitos_skill/tekton.json`. Rede `aoa-lan-33`.

## Próxima versão: Solenne, a Guardiã do Sol Nascente
- Heroína nova, suporte de espingarda, liberada para todos em todos os modos, na sala online e nos bots. O mesmo tiro cura o aliado e fere quem está atrás dele. Toda cura é uma parte da vida máxima de quem recebe.
- Passiva Luz Atravessada: o tiro que passa por um aliado, ou pela luz do frasco, causa 25% a mais de dano e, se acertar um inimigo, cura a Solenne. Vale uma vez por tiro.
- Fragmentos Solares (básico): dois tiros em leque e a recarga. Luz Concentrada (Q): raio que atravessa todo mundo na linha. Essência do Alvorecer (E): frasco que deixa luz no chão por 4 s; o aliado cura e recebe 25% a mais de qualquer cura, o inimigo recebe 35% a menos de cura e causa 15% a menos de dano. Propulsão Solar (Shift): o coice joga ela para trás, empurra quem está na frente e recarrega os dois canos. Nascer do Sol (R): 0,9 s de carga e um cone enorme que fere, cura e tira lentidão e atordoamento do time.
- Atordoar a Solenne, ou ela usar o Shift, durante a carga da ult cancela o tiro e devolve metade da barra.
- Dois avisos novos em cima da barra de vida: NA LUZ (recebe mais cura) e FRACO (causa menos dano).
- Entraram história, frases, conquistas, títulos de maestria, imagem de perfil, ícones e sons próprios.
- A versão da rede passou para `aoa-lan-32`: todo mundo na sala precisa do jogo atualizado.
- Onde mexer: números em `data/balance.json` (`solenne`), regras em `herois/skills_solenne.gd`, efeitos em `data/efeitos_skill/solenne.json` e `arena3d/solenne_3d.gd`, modelo e arte em `ferramentas/solenne/`. Teste: `teste_solenne.gd`.

## Próxima versão: Anthares, o Rei da Estrela Vermelha
- Herói novo, lutador pesado, liberado para todos em todos os modos, na sala online e nos bots. Aguenta muito, bate de perto e escolhe com quem luta.
- Passiva Lâmina Acesa: cada golpe que acerta um herói acende mais a lança, até três vezes, e o ataque básico alcança mais longe. Apaga depois de 5 s sem acertar.
- Corte Real (básico): dois cortes largos e um pesado. Maré de Fogo (Q): onda que atravessa todo mundo na linha. Exílio (E): espeta o primeiro inimigo e joga para onde está o mouse. Marcha do Rei (Shift): 2 s mais rápido, nada para ele e o chão queima atrás. Duelo Real (R): trava no inimigo mais perto do mouse, a até 6 m, e, depois de 0,8 s de aviso no chão, leva só ele para outro plano. Correr para longe, esquivar na hora ou atordoar o Anthares faz a ult falhar. O duelo dura 7 s; ninguém de fora acerta nem cura os dois, o anel de fogo fecha e a lança desce no fim.
- Duelo Real refeito: quem está nele sai do mapa e vai para uma arena de pedra entalhada, com a estrela vermelha embutida, debaixo de um eclipse, cercada de lanças gigantes com estandartes e correntes em chamas. Pedra, luz e nuvens são as mesmas do mapa, e a câmera é a da partida, seguindo o jogador; o chão de fora quebra e cai. O anel ficou maior (11 m, fecha em 4,5 m) e pedras e paredes do mapa não atrapalham os dois. Para os outros, os dois são vultos. A zona continua ferindo, o duelo não captura runa e acaba na hora se um dos dois cair.
- O fogo da Marcha do Rei virou uma trilha contínua: chão rachado em brasa com labaredas, que esfria e some. Antes eram discos soltos. O dano e a largura não mudaram (`arena3d/anthares_rastro_3d.gd`).
- Entraram história, frases, conquistas, títulos de maestria, imagem de perfil, ícones e sons próprios.
- A versão da rede passou para `aoa-lan-31`: todo mundo na sala precisa do jogo atualizado.
- Onde mexer: números em `data/balance.json` (`anthares`), regras em `herois/skills_anthares.gd`, efeitos em `data/efeitos_skill/anthares.json`, `arena3d/anthares_3d.gd` e a arena do duelo em `arena3d/anthares_arena_3d.gd`, modelo e arte em `ferramentas/anthares/`. Teste: `teste_anthares.gd`.

## Próxima versão: Gravion mais forte
- Vida 950 para 1050 e defesas 38 para 44. Básico 62 para 74 de dano. Desvio (Q) 95 para 130. Retorno (E) 45 para 60 por lâmina, recarga 9 para 8 s. Atração (Shift) 70 para 90 de dano, recarga 7 para 6 s. A ult não mudou.
- Onde mexer: bloco `gravion` em `data/balance.json`. A tabela de confrontos dos bots foi medida de novo.

## Próxima versão: a Atração do Gravion voa
- Sem lâmina por perto, o Shift lança a lâmina, ela voa e crava, e só então Gravion voa até ela. Antes ele aparecia lá quase na hora. Atordoado ou preso no meio, a lâmina fica no chão e ele não vai. Com lâmina cravada, nada mudou.
- Onde mexer: `voo_lamina` (segundos da lâmina no ar) e `velocidade_voo` em `data/balance.json`, Gravion, `s`.

## Próxima versão: Gravion, o Gume Suspenso
- Herói novo, assassino, liberado para todos em todos os modos, na sala online e nos bots. As lâminas que ele arremessa ficam cravadas no chão e o resto do kit usa elas.
- Passiva Seis Lâminas: passar por uma lâmina cravada acelera ele por 1,5 s e o próximo básico causa 40% a mais. Cada lâmina vale uma vez.
- Lâmina Cravada (básico): corta e fica 4 s no chão, até seis. Atração (Shift): ele é puxado até a lâmina perto do mouse; cortar um inimigo marcado zera a recarga. Desvio (Q): esfera que dobra o caminho ao apertar de novo, arremessa e atordoa quem bate na parede ou em outro inimigo. Retorno (E): as lâminas voltam cortando, e duas no mesmo alvo deixam a marca. Suspensão (R): onda guiada que ergue, derruba e deixa seis lâminas cravadas.
- Entraram história, frases, conquistas, títulos de maestria, imagem de perfil, ícones e sons próprios.
- A versão da rede passou para `aoa-lan-29`: todo mundo na sala precisa do jogo atualizado.
- Onde mexer: números em `data/balance.json` (`gravion`), regras em `herois/skills_gravion.gd`, efeitos em `data/efeitos_skill/gravion.json` e `arena3d/gravion_laminas_3d.gd`, modelo e arte em `ferramentas/gravion/`. Teste: `teste_gravion.gd`.

## Próxima versão: Aurelia com a maça erguida
- Parada e correndo, a Aurelia segura a maça em pé, como um cetro, com o sol virado para a câmera. Os golpes saem dessa pose e voltam para ela.
- Onde mexer: `BASE` e `CORRE` em `ferramentas/aurelia/animacao.py` (`rr` é o giro do cetro).

## Próxima versão: ALT + skill em você
- Segurar ALT e apertar Q, E ou R usa a skill em cima do próprio herói, na hora, sem abrir a mira. Vale para as skills miradas no chão e para as que já saem em volta dele. Skill de direção abre a mira de sempre.
- A versão da rede passou para `aoa-lan-28`: todo mundo na sala precisa do jogo atualizado.
- Onde mexer: `"em_si": 1` na skill em `data/balance.json`; a regra fica em `nucleo/em_si.gd`. Teste: `teste_em_si.gd`.

## Próxima versão: Aurelia para todos
- A Aurelia, Paladina da Aurora, está liberada para todos os jogadores, em todos os modos e na sala online. Os bots também escolhem ela.
- Entraram a história e as frases dela, duas conquistas (100 abates e 50 vitórias), os títulos de maestria, a imagem de perfil e as cartas Rastro de Pólvora e Dominó.
- A versão da rede passou para `aoa-lan-27`: todo mundo na sala precisa do jogo atualizado.
- Teste da sala online: `ferramentas/teste_lan_aurelia.gd`. A lista de heróis em teste (`EM_TESTE` em `herois/herois.gd`) ficou vazia, pronta para o próximo.

## Próxima versão: mão da maça da Aurelia
- A mão que segura a maça dobrava quase em ângulo reto e deixava um vão até o braçal. Agora ela para com a maça mais para o lado, o pulso fica natural em todas as animações e a luva entra no braçal.
- Onde mexer: `PULSO_MAX` em `ferramentas/aurelia/poses.py`, a guarda em `BASE` de `animacao.py`, a luva em `modelo.py`.

## Próxima versão: ramo de lírios no Elo do Mori
- O Elo da Lanterna do Mori virou um ramo de lírios brancos. Antes usava o mesmo cordão trançado da ult da Aurelia e os dois se confundiam. A Aurelia fica com o cordão de luz.
- Onde mexer: `shaders/mori_elo.gdshader` (tamanho e distância das flores).

## Próxima versão: dummies aliados do Dojo valem como aliados
- Curas, escudos, Elo da Lanterna, Vigília e a ult da Aurelia agora pegam nos dummies aliados do Dojo. Antes as skills do Mori e da Aurelia ignoravam qualquer boneco.
- Os dummies aliados ficam com metade da vida, para a cura aparecer, e perdem vida com os tiros dos dummies inimigos, para dar para ver escudo e divisão de dano. Um tempo depois da última cura, voltam para a metade.
- Onde mexer: bloco `aliados` em `data/dojo.json`. Teste: `teste_dojo_aliados.gd`.

## Próxima versão: ligação da Aurelia diferente da do Mori
- Na ult, a Aurelia se liga a cada um por um arco de penas de luz: douradas vindo do inimigo, verdes indo para o aliado. Antes usava o mesmo cordão trançado do Elo da Lanterna e os dois se confundiam. O do Mori não mudou.
- Onde mexer: `shaders/aurelia_fio.gdshader` (tamanho, distância entre penas e altura do arco) e as cores em `arena3d/aurelia_ult_3d.gd`.

## Próxima versão: Aurelia no lugar do Voraz (em teste)
- Aurelia, Paladina da Aurora: luta de perto com maça e escudo e transforma luz em cura. O terceiro golpe que acerta cura ela e o aliado mais ferido por perto. Q Golpe Solar fere e cura no mesmo círculo. E Égide da Aurora protege ela e um aliado, e o que sobra da barreira vira cura. Shift Queda do Julgamento salta e empurra com uma onda de choque. R Ascensão Seráfica é a mesma ult de antes, agora com asas, auréola e aura dourada.
- Modelo, pintura, animações, efeitos, ícones e artes próprios. O Voraz saiu do jogo.
- Na seleção de herói, quem tem ícone de skill pintado mostra o ícone pintado (antes o Mori e outros mostravam um símbolo genérico).
- Continua em teste: só a conta de administrador vê, na seleção fora da rede (Dojo, Ascensão e Runas contra bots).
- Onde mexer: `herois/skills_aurelia.gd`, `aurelia` em `data/balance.json`, `data/efeitos_skill/aurelia.json` e `ferramentas/aurelia/` (modelo e animações). Teste: `teste_aurelia.gd`.

## Próxima versão: Valeron anda enquanto bate
- O Valeron não fica mais preso no lugar no ataque básico: anda na metade da velocidade, igual ao Mori, e as pernas acompanham o passo em vez de deslizar. Dano, alcance e ritmo do combo não mudam.
- Onde mexer: `velocidade_atirando` em `data/balance.json` (`war`, básico) e `pernas_vivas` em `data/herois_3d.json`.

## Próxima versão: herói em teste, Voraz
- Healer que gasta a própria vida para curar e recupera drenando os inimigos. Só a conta de administrador vê, na seleção fora da rede (Dojo, Ascensão e Runas contra bots). Não aparece para os jogadores, os bots não escolhem e a partida não conta no perfil.
- Nome, corpo (o do Nocthar em vermelho), ícones e voz são provisórios.
- Onde mexer: `herois/skills_voraz.gd`, `voraz` em `data/balance.json` e `EM_TESTE` em `herois/herois.gd`. Teste: `teste_voraz.gd`. Medir qualquer herói com bots: `ferramentas/medir_heroi.gd`.

## Próxima versão: Reflexo da Loucura mais nítida e com marca própria
- Splash, corpo inteiro e ícone da skin refeitos em alta resolução. A splash anterior estava borrada.
- As artes do hub e da seleção são desenhadas com suavização: nenhuma splash serrilha mais ao ser esticada até a tela.
- A Marca da Morte (E) feita com a skin mostra uma máscara de palhaço sobre o alvo, com o arco do tempo em magenta. A Vesper normal continua com a dela. Onde trocar: `marca` e `marca_cor` em `data/skins_vesper.json`.
- Rede `aoa-lan-26`: todos na sala veem a marca certa. Quem está na versão anterior precisa atualizar para jogar junto.

## Próxima versão: Vesper Reflexo da Loucura
- Skin nova da Vesper: arlequim de máscara de espelho e lâminas de cristal, com modelo próprio, arte, ícone de perfil que vem junto e efeitos das skills em magenta e branco. Golpes, tempos e alcance não mudam.
- O modelo é mais leve que o da Vesper normal: 7.834 triângulos contra 9.880, com as mesmas animações.
- Aparece na Coleção como "Em breve". Para liberar numa conta: `item dar skin_vesper_arlequim` no console de admin.
- Onde mexer: `data/skins_vesper.json`, `skins_avulsas` em `data/colecao.json` e `ferramentas/vesper/arlequim.py`.

## Próxima versão: nome do jogador em destaque no fim de partida
- No cartão do fim de partida, o nome do jogador fica em cima e grande; o do herói, embaixo e pequeno. O adorno de nome cresceu junto, e o "(você)" foi para a linha do herói.

## Próxima versão: chat da sala online
- O Enter voltou a funcionar na sala: abre o chat, envia a mensagem e já deixa o campo pronto para a próxima. Antes a mensagem ficava escrita e nunca saía.
- O Enter também voltou a valer nos campos de criar sala e de entrar por código, IP e senha.

## Próxima versão: névoa e caminho dos bots em C++
- A névoa da Ascensão passou para C++, com a mesma máscara, byte a byte: um passo inteiro com dois olhos caiu de 5,1 para 0,35 ms. Como a conta ficou curta, o jogo não espera mais outro núcleo terminar.
- O caminho em linha reta e o desvio dos bots também: 2 a 3 vezes mais rápidos, com as mesmas escolhas.
- Quem enxerga quem: fora de moita e sem névoa a resposta sai na hora, e a lista de moitas do mapa fica guardada.
- Nesta atualização o launcher baixa o jogo inteiro uma vez.
- Onde mexer: `nativo/LEIA-ME.md`. Testes: `teste_nevoa_rapida.gd` e `teste_contas_nativas.gd`.

## Próxima versão: contas pesadas em C++
- Três contas que se repetem centenas de vezes por quadro passaram para C++, com o mesmo resultado: faíscas dos golpes (cerca de 9 vezes mais rápidas), balanço de roupa e cabelo (7 a 10 vezes) e obstáculos do mapa no desvio dos bots e na colisão (4 vezes). No quadro inteiro das runas dá uns 8%, medido sem placa de vídeo.
- O jogo ganhou um arquivo ao lado do executável, `contas.windows.x86_64.dll`. Se ele faltar, o jogo abre igual e usa a conta antiga. Nesta atualização o launcher baixa o jogo inteiro uma vez.
- Onde mexer: `nativo/LEIA-ME.md`. Testes: `teste_faiscas_nativas.gd` e `teste_contas_nativas.gd`.

## Próxima versão: placar mais leve e peso de cada parte do quadro
- O placar do topo, nas runas e na Ascensão, só é redesenhado quando algo nele muda. A imagem é a mesma, comparada ponto a ponto. O tempo da interface caiu 13% nas runas e 22% na Ascensão, medido sem placa de vídeo.
- Com "Enviar dados anônimos" ligado, o fim da partida registra quanto do quadro foi para luta, bots, cena, interface e desenho, com o 1% mais lento à parte. Nada do jogador vai junto.
- Onde mexer: `interface/camada_placar.gd`, `nucleo/medidor_quadro.gd` e `docs/TELEMETRIA.md`. Testes: `teste_camada_hud.gd` e `teste_medidor_quadro.gd`.

## Próxima versão: menos engasgos na hora do golpe
- As faíscas dos golpes, buffs, cura, meteoro e eclipse reaproveitam o mesmo material. Antes cada golpe criava um novo, e o motor refazia o shader dele se o anterior já tivesse sumido. Medido sem placa de vídeo, um golpe de espada isolado custava 18 ms a mais no quadro; agora, menos de 1 ms. O visual não muda.
- As imagens dos efeitos dos heróis da partida e a pedra do pilar do Atlas ficam prontas no loading. Antes algumas eram lidas ou montadas no primeiro uso, no meio da luta.
- Regra para efeito novo que nasce e some: guardar o material, nunca criar um por golpe. Teste: `teste_quadro_leve.gd`.

## Próxima versão: menos leitura de disco na luta
- O gelo do mago e as imagens de efeito ficam guardados depois da primeira leitura. Antes o gelo relia o arquivo do disco a cada golpe, e cada partida relia as imagens.
- Imagens que só existem importadas não geram mais um erro cada ao abrir o jogo.
- Teste: `teste_quadro_leve.gd`.

## Próxima versão: captura de runa pronta no loading
- O anel no chão e o feixe de luz da captura são preparados na tela de carregamento. Antes a placa de vídeo só os preparava quando alguém canalizava pela primeira vez, no meio da luta.
- Medido numa partida de runas com dez heróis: antes, dois materiais novos nos primeiros 20 segundos de luta; agora, nenhum.

## Próxima versão: seleção de herói sem atalhos escritos
- Saíram as linhas de atalhos do rodapé na escolha de herói, contra bots e na sala. As teclas continuam funcionando.
- Embaixo das poções fica só a recarga.

## Próxima versão: números de cura
- Toda cura agora sobe em verde, como o dano: skills, elo e lírios do Mori, roubo de vida, regeneração e base das runas. Antes só a poção e o abate mostravam.
- Cura aos poucos soma e sobe num número só, cerca de um por segundo, para não encher a tela. Vida cheia não mostra nada.
- A opção "Números de dano" das configurações liga e desliga os dois. Limites em `data/feedback_combate.json`, `numero_cura`.

## Próxima versão: Disputa das Runas sem névoa de guerra
- O mapa das runas fica todo aberto: os dois times aparecem na tela e no minimapa, de qualquer distância. Quem está invisível continua escondido.
- Mais leve: a névoa era uma das contas mais pesadas do modo, e o véu também não é mais desenhado. No Dojo o véu, que já era transparente, também saiu.
- A seta de inimigo fora da tela só aparece para quem está a até 30 m (`seta_ate_m` em `data/runas.json`); mais longe, o minimapa mostra.
- A Ascensão continua com névoa. Onde mudar: `MODOS_SEM_NEVOA` em `main.gd`.


## Próxima versão: opções de gráficos
- Nova aba Gráficos nas configurações, no hub e no menu do ESC: resolução do 3D, suavização, sombras, efeitos de skill, partículas do mapa, brilho e filtro de cor e movimento das roupas. Tudo muda na hora, até no meio da partida.
- Qualidade Baixa, Média e Alta ajustam todas de uma vez; mexer em uma sozinha vira Manual. A Baixa ficou mais leve. Números em `data/configuracoes.json`, `graficos`.
- Aba Vídeo ganhou limite de FPS e sincronia vertical.

## Próxima versão: luta mais leve
- Barra de skills e minimapa têm desenho próprio, refeito um quadro sim, um não, em FPS alto. O visual é o mesmo. Onde mudar: `REFAZ_S` em `interface/camada_hud.gd`.
- Herói fora da tela atualiza a pose a cada 4 quadros (`FORA_DA_TELA` em `arena3d/jogo_base.gd`).
- Bots da Disputa das Runas escolhem a runa a cada 0,1 s, e não em todo quadro (`PLANO_S` em `nucleo/bot.gd`).
- Runas paradas não reenviam cor e luz para a placa de vídeo, e a mira é lida uma vez por quadro.
- Névoa medida em outros núcleos do processador e menos contas repetidas no desenho, no minimapa e nos bots.

## Próxima versão: interface da partida mais leve
- Barra de vida, nome e área de skill que estão fora da tela não são mais desenhados. O que aparece na tela não muda.
- Círculos e cones das skills, ícones e teclas guardam a conta em vez de refazer tudo a cada quadro.
- Onde mudar: `na_tela_chao` e `FOLGA_FORA_DA_TELA` em `main.gd`. Teste: `teste_interface_leve.gd`.

## Próxima versão: configurações em abas e console de admin
- Configurações agora têm uma aba por categoria: Jogo, Controles, Vídeo e Som, no hub e no menu do ESC. Abas e ordem em `data/configuracoes.json`, `grupos`.
- Aba Admin, só para quem tem cargo: mostra conta, cargo e conexão, liga o modo admin e abre o console. Se o console não puder abrir, ela diz o motivo.
- Corrigido: o console de admin abria mas não aparecia (erro ao calcular o tamanho) e nem era desenhado no hub. Ganhou um X para fechar.
- Corrigido: digitar acento no chat ou em outro campo de texto não abre mais o console.

## Próxima versão: texto dentro das cartas
- Corrigido: na escolha de cartas, os efeitos da Skilled Sniper, Supernova, Sangue de Vulcão e Marca Sem Nome passavam da borda de baixo. Agora todas as cartas cabem, em português e em inglês.
- Corrigido: a partir de 9 cartas, o painel SUA BUILD vazava para fora. Ele ganha uma terceira fileira mais baixa, e nome comprido termina em "...".
- Corrigido: a descrição comprida do evento da rodada e a etiqueta "SOBE DE NÍVEL" também passavam da borda.
- Onde mudar: `layout_efeitos` e `grade_build` em `interface/ui_cards.gd`. O teste `teste_cartas_texto.gd` acusa carta nova com texto grande demais.

## Próxima versão: segurar o ataque continua batendo
- Segurar o ataque básico repete o golpe no ritmo do herói, e o círculo de alcance aparece junto. O primeiro golpe sai ao apertar. Na Lyra, segurar continua puxando o arco e soltar atira.
- Opção nova em Configurações, Controles: "Atacar ao segurar". Desligada, segurar só mostra o alcance e o toque ataca ao soltar.

## Próxima versão: Mão do Primeiro Ascendente
- Disputa das Runas: o pilar de captura virou uma mão de pedra gigante que rasga o chão, com a algema partida no pulso e uma esfera de luz na palma.
- As rachaduras da mão e a esfera acendem na cor do dono. Na captura, a cor de quem canaliza sobe do chão até a esfera.
- Cada runa tem um símbolo na esfera: gema no centro, asas e coroa dos lados. O limite da captura virou um círculo partido em arcos, do mesmo tamanho de antes.
- O piso redondo embaixo das runas saiu: a mão nasce do chão de cada ilha. Quem passa por trás dela continua visível.
- Só visual: alcance, tempo de captura e pontos não mudam.
- Onde mudar: modelo em `ferramentas/blender/mao_runica.py`, brilho em `shaders/mao_runica.gdshader` e `shaders/runa_esfera.gdshader`, montagem em `arena3d/runas_3d.gd`.

## Próxima versão: tela limpa na Disputa das Runas
- Topo novo: uma placa pequena com os pontos dos dois times e o relógio no meio. Embaixo do relógio, três gemas na cor do dono de cada runa, que enchem durante a captura.
- Saíram do topo as barras largas, os dez retratos e a frase fixa do fim do ciclo. Quanto cada time vai perder aparece no aviso dos últimos 15 segundos.
- Os aliados ficam em uma coluna fina à esquerda, com a vida ao lado do retrato e os segundos para voltar. Os inimigos continuam no TAB.
- A lista de abates sobe para o canto de cima nesse modo.
- Todos os modos: poção, skills e passiva ficam juntas em uma fila, e o minimapa tem moldura de um fio só. O símbolo da forma do Aion, que aparecia duas vezes, aparece uma.
- Onde mudar: tamanhos no começo de `interface/hud_runas.gd`. Fotos: `ferramentas/print_runas.gd`, opção `tela`.

## Próxima versão: fim de partida com o time inteiro
- Corrigido: na Disputa das Runas, a tela de fim de partida cortava o primeiro e o último jogador do time. Agora os cinco aparecem inteiros. Com até três jogadores a tela não muda.

## Próxima versão: título fora da luta
- O título do jogador agora aparece só na tela de carregamento da partida, no hub e na sala. Saiu de cima do personagem e do placar.
- A tela de carregamento mostra a imagem de perfil de cada jogador, não mais o retrato do herói.

## Próxima versão: Mori mais forte e mais móvel
- E Elo da Lanterna: liga na hora todos os aliados por perto por 6 s. O elo acompanha cada um, cura aos poucos, divide o dano por igual entre os ligados e só quebra em quem se afasta. E de novo puxa o Mori até um deles, com um escudo. Sozinho, ele planta a lanterna, que leva 35% do dano dele, e o E puxa até ela.
- R Vigília Eterna: ninguém morre dentro do círculo por 4 s, nem inimigo. Quem chega a 10% da vida não leva mais dano nem recebe cura até acabar. No fim, cura 15% da vida do Mori e dos aliados que ficaram. Não deixa mais o Mori lento e continua acesa se ele sair. A zona ainda mata.
- SHIFT Marcha Fúnebre: avança mais longe, atropela quem está na frente, volta mais cedo e o escudo fica erguido por 2,5 s (era 1,2), mesmo atacando. Em troca, segura 40% do dano de frente (era 60%).
- Q Jazigo de Lírios: dá dano ao abrir, cura mais, volta mais cedo, e o Mori anda mais rápido dentro do jardim.
- Básico bate um pouco mais forte. O Mori não fala mais no balão durante a partida.
- Rede: versão `aoa-lan-23` (todos na sala precisam da mesma versão).

## Próxima versão: Mori, o Coveiro que Não Enterra Ninguém
- Herói novo, tanque de suporte: segura golpe com o escudo de caixão, cura com lírios e divide a dor dos aliados pela lanterna. Funciona sozinho na Ascensão e com o time na Disputa das Runas.
- Passiva Chama Teimosa: o golpe que mataria deixa ele com 1 de vida e um escudo por 3 s. Volta em 90 s.
- Básico Pá Fúnebre: dois golpes; acertar solta uma pétala que cura quem está no Elo, ou ele mesmo.
- SHIFT Marcha Fúnebre: um passo com o escudo erguido. Segura tiro de frente e reduz o dano que vem de frente.
- Q Jazigo de Lírios: jardim que cura por 4 s, e o primeiro inimigo que atravessa de dash fica preso.
- E Elo da Lanterna: mirou num aliado, divide o dano dele; mirou no chão, planta a lanterna, que leva parte do dano do Mori até quebrar.
- R Vigília Eterna: dentro do círculo de velas ninguém do time cai por golpe durante 4 s. A zona ainda mata.
- Modelo, animações, sons e efeitos próprios, com as velas e a lanterna acesas no jogo. Números em `data/balance.json` (`mori`), efeitos em `data/efeitos_skill/mori.json`, regras em `herois/skills_mori.gd`.
- Lentidão agora pode ter força própria por golpe (`lentidao_forca`); as que já existiam continuam em 50%.
- Rede: versão `aoa-lan-22` (todos na sala precisam da mesma versão).

## Próxima versão: poções novas
- Frascos redesenhados: a cura é redonda e vermelha, o escudo tem a silhueta de um escudo e é azul. Dá para distinguir pela forma, não só pela cor.
- Seletor novo na escolha de herói: duas placas com o frasco, o nome e o que cada poção faz. A escolhida acende em dourado e ganha um visto. Clique ou F.
- Corrigido: na escolha de herói da sala não havia como escolher a poção. Agora tem, e vale até a seleção fechar.
- O jogo lembra a última poção escolhida.
- O botão da poção na partida mostra o frasco escolhido, em preto e branco durante a recarga. Números das poções não mudaram.
- Peça em `interface/seletor_pocao.gd`, lugar e tamanho em `data/selecao_layout.json`, arte em `ferramentas/arte_pocoes/`. Fotos: `ferramentas/print_pocoes.gd`.

## Próxima versão: zona que muda de lugar e captura de runa mais bonita
- Ascensão: a zona não fecha mais sempre no centro. A cada rodada o fim é sorteado entre o centro, o jardim, o gelo, o deserto e a lava, sem repetir o da rodada anterior. Nada na tela conta o lugar: quem joga lê pelo círculo que se move. O círculo novo sempre cabe dentro do anterior. Lugares em `data/mapas3d/arena_definitiva.json`, `zona_finais`.
- Disputa das Runas: saiu todo texto de cima da runa. A pedra acende quando o cursor passa nela, e a barra de captura virou um fio fino e translúcido no pé de quem está canalizando; o anel no chão mostra o progresso.
- Canalização nova: um feixe na cor do time liga o herói à pedra, a cor sobe pelo símbolo, riscos de luz correm pelo chão e uma onda abre quando a captura termina. Desenho em `shaders/runa_*.gdshader`.
- Missão do dia nova: capture 3 runas na Disputa das Runas (no lugar da partida 3x3). As conquistas Massacre e Pilar do Time também passam a ser da Disputa das Runas; quem já tinha o título continua com ele.
- Avisos da partida menores: uma linha pequena no topo, abaixo do relógio, no lugar das letras grandes no meio da luta. Tamanho e altura em `data/avisos.json`, `na_tela`.
- Nenhuma ult escreve o nome na tela. Decal, efeito, som e narração continuam avisando.
- Rede: versão `aoa-lan-21` (todos na sala precisam da mesma versão).

## Próxima versão: arca de cartas nova
- Corrigido: o baú de cartas não aparecia na partida 3D, só o aviso. Agora aparece, também para quem entra na sala de outro jogador.
- Arca refeita: nogueira escura, quatro marcos de pedra rúnica e um selo de sol que se parte quando a tampa abre. A carta que veio sobe de dentro.
- O baú agora tem qualidade: comum, raro, lendário ou maldito. Fechado, os sinais entalhados dão uma pista discreta na cor. Aberto, ele acende na cor da raridade do que veio.
- O que pode vir em cada qualidade fica em `data/bau_loot.json`. Cores, luz e tempos em `data/bau_3d.json`. Fotos: `ferramentas/print_bau_3d.gd`.
## Próxima versão: alcance do básico e mira das skills
- Clique rápido no ataque básico ataca. Segurar o botão não ataca: mostra um círculo em volta do herói com o alcance do básico, já com as cartas. Lyra continua puxando o arco ao segurar, e o círculo cresce com a carga.
- Mira das skills em ciano: segurar a tecla mostra a forma (círculo, cone ou linha) com um véu leve e borda fina brilhante, que acompanha a mira. Soltar dispara e a mira some. Cancelar, abrir menu ou sair da janela também some, sem disparar.
- Avisos de golpe inimigo (vermelhos) e zonas no chão com borda mais limpa.
- Cor, opacidade, espessura e tempos em `data/indicadores_range.json`, blocos `mira` e `clique_basico`. Desenho em `interface/indicadores.gd`. Fotos e quadros: `ferramentas/print_decals.gd`.
## Próxima versão: Dojo novo
- O Dojo virou uma ilha de jardim no mar de nuvens, com quadra de pedra, sol de pedra no centro, mureta e muro entalhados, estandartes, cristais e árvores, na mesma arte e luz dos outros mapas.
- Dummies, altar, terminal, círculos e colisão continuam no mesmo lugar.

## Próxima versão: alt-tab não joga por você
- Corrigido: sem foco na janela, teclas, mouse, gamepad, hover e sons de UI não influenciam o jogo (hub, partida, chat e console); o áudio silencia e a rede segue. Ao voltar do alt-tab, o clique/tecla de retorno é consumido, sem clique ou tecla fantasma.
## Próxima versão: barras de vida no topo da partida
- As barras dos jogadores no topo usam a mesma barra que fica sobre o herói: moldura clara, divisões e o pedaço perdido em claro. Verde você, azul aliado, vermelho inimigo.
- A cor da equipe virou uma faixa embaixo do retrato. O escudo agora aparece no topo também, e quem foi eliminado fica apagado.
- Tamanhos em `data/nome_jogador.json`, bloco `barra_topo`. Foto: `ferramentas/print_barras_topo.gd`.

## Próxima versão: bots que conhecem os heróis
- Bots decidem pela situação: recuam feridos ou em desvantagem, perseguem quando estão ganhando, seguram distância enquanto a recarga volta, disputam buff quando vale o risco e guardam a ult para alvo fraco ou grupo.
- Tabela de confronto herói contra herói, medida em lutas de bots, pesa na escolha do alvo. A carta escolhida considera o momento da partida.
- Números em `data/ia_bots.json`. No Dojo, ESC, Bonecos em "Lutando": o herói simulado joga de verdade, com controles de agressividade, vida para recuar e valor do buff.

## Próxima versão: bots das Runas rotacionam em vez de guardar ponto seguro
- Disputa das Runas: bot não fica guardando runa segura/perto da base sem ameaça; rotaciona para runa contestada, do inimigo ou ameaçada, e só defende com inimigo perto ou captura em risco. Sem disputa, segura a frente longe da base. Números em `data/runas.json`, `bots`.

## Próxima versão: bordas naturais e pontes novas nas Ilhas Partidas
- Corrigido: console admin na crase reconhece a Saint pelo nome e pelo email da conta online (christopher.jsc@icloud.com), o modo admin aparece nas configurações e o cargo do servidor volta a ser lido (meu_cargo).
- Console admin na tecla crase (só Saint, login online; modo admin nas configurações): comandos ajuda/status/gold/loja/amigos/item/hub/obs/balance e cargos admin/moderador validados no Supabase. Item da loja entregue sem cobrança e loja do jogador continua fechada. Painéis do F1 removidos.
- Audio: passos por superficie do Christopher (jardim, deserto, gelo, lava, pedra, madeira) sincronizados com a corrida e volume discreto; whoosh de fogo no Q da Vorana, gelo no Q do Boreas e arco no basico/Q da Lyra, cortados e masterizados sem estourar.
- As ilhas da Disputa das Runas terminam em beirada natural: penhasco em degraus que some na névoa, capim e raízes caindo, pedras em grupos, árvores e pedaços de ruína. Onde dá para andar não mudou.
- Pontes refeitas em tábua lascada, com sinais entalhados, mourões e corda, no mesmo material das pedras e árvores do mapa.
- Os penhascos escurecem e esfriam conforme descem, até se misturar com o mar de nuvens.

## Próxima versão: mapa mais nítido e com mais volume
- Bordas do chão e das pedras mais firmes, com sombra embaixo do que tem altura e luz quente nas quinas.
- Muros, pilares, arcos e torres com molduras e runas entalhadas. Pedras grandes lapidadas.
- Cores novas: luz dourada, sombra arroxeada, relva verde oliva, neve mais lisa e pinheiros carregados de neve. A lava e os cristais grandes têm halo.

## Próxima versão: vida maior na Ascensão
- Todos os heróis têm 80% mais vida na Ascensão, igual à Disputa das Runas. As lutas duram mais e dá tempo de reagir. Número em `data/cartas.json`, `config.vida_mult`.
- Cura, zona e poção em porcentagem da vida acompanham sozinhas. Dano, escudos de valor fixo e o Dojo não mudaram.

## Próxima versão: Disputa das Runas, minimapa ajustável e mapa repintado
- Modo novo 5 contra 5, Disputa das Runas. Cada time começa com 150 pontos: abate tira 6 e runa capturada tira 1. A cada 120 s, quem tem mais runas tira pontos do inimigo (20 no primeiro ciclo, 30 no segundo e 40 daí em diante) e elas voltam a ficar neutras.
- Para capturar, clique na runa e canalize por 4 s. Apanhar interrompe.
- A base cura e protege quem é do time e fere o inimigo que entrar. Cada uma tem uma estátua rúnica acesa na cor do time.
- Mapa novo, Ilhas Partidas, com o mar de nuvens e as outras Ilhas dos Ascendentes ao fundo. Números em `data/runas.json`, mapa em `data/mapas3d/ilhas_runas.json`.
- Minimapa ajustável em todos os modos: Configurações > Minimapa. Arraste, puxe o canto, mude zoom, opacidade e símbolos. A rodinha em cima dele muda o zoom.
- Mapa normal repintado: chão dos quatro biomas, folhagem, pedras, casas e a praça do centro.
- Rede: versão `aoa-lan-20` (todos na sala precisam da mesma versão).

## Próxima versão: match point decide a partida
- A partida não acaba mais sozinha na rodada 6. Ela só termina quando um lado bate a meta de pontos (entra em MATCHPOINT) e depois vence uma rodada. O teto de 12 rodadas ficou só como trava (`maximo_rounds` em `data/pontos_partida.json`).
- Bater a meta na última rodada também dá direito à rodada decisiva.
- Quem fecha o match point é sempre o 1º lugar no pódio, no boletim e no ouro, mesmo se um rival tiver mais pontos.
- Os avisos de match point aparecem do ponto de vista de cada jogador, também na sala em rede, e não somem mais atrás do aviso de fim de rodada (`data/avisos.json`).
- No topo da tela, quem está em match point ganha estrela e moldura dourada.
- Som de fundo bem mais baixo: ambiência do mapa e loops da zona (borda/final/fora) caíram 8 dB (categoria Ambiente de +6 para -2 dB em `data/audio.json`); loop agora respeita `sons_db`. Música, som e narração de decisão tocam só quando a rodada pode mesmo fechar a partida. Básico da Vorana bem mais fraco: 5 projéteis de 1207 para 647 DPS se todos pegam. Q, E, ult e dash iguais.
## Próxima versão: combo sem poluir a tela
- O contador de combo virou uma linha pequena em cima do minimapa e só aparece a partir de 5 golpes seguidos.
- Saíram os avisos grandes de combo no meio da tela, o texto "combo quebrado" sobre o herói e o "COMBO FINAL" do K.O.
- Combo secreto de cartas aparece numa linha pequena em cima das skills, em vez da faixa grande.
- A contagem, o XP, as conquistas e o maior combo no fim da partida são os mesmos. Ajustes em `data/feedback_combate.json`, bloco `combo_tela`.

## Próxima versão: buffs do Dojo arrumados
- O símbolo de cada buff fica no meio do círculo e virado para a câmera. Recarregando, ele encolhe e vai crescendo até voltar.
- Os ícones dos buffs ativos ficam embaixo do personagem. Em tela 16:9 eles apareciam deslocados para a esquerda (`mundo/buffs_visual.gd`, vale para todos os modos).
- Aviso ao pegar: um por vez, acima do nome, com o valor do bônus. Vale para todos os modos.
- Carga suprema e Recarga respondem sempre que você pisa, mesmo com tudo cheio.
- Círculos um pouco mais afastados entre si (`data/dojo.json`).
- Ícones das skills: no jogo exportado o desenho não ia junto e aparecia um símbolo genérico. Agora vai. Os ícones pintados também aparecem no jogo exportado.
## Próxima versão: números de verdade nas descrições e CTRL para ver a conta
- A descrição das skills lê o número do jogo (`{campo}` em `data/balance.json`), então não fica mais velha quando o balanceamento muda. O DANO e a RECARGA já saem com as suas cartas somadas.
- Segurar CTRL: na skill, mostra a conta (base, % do atributo e o que cada carta deu). Na carta, mostra o antes e o depois no seu herói. Combo secreto novo não é revelado.
- Resistência das cartas usa a mesma conta da defesa: cada carta sempre ajuda, mas ninguém vira imortal.
- Carta nova Ferro em Brasa (rara): seus golpes cortam 40% da cura do inimigo por 3 s. Aparece FERIDO sobre ele.
- Carta nova Vontade de Ferro (rara): atordoamento, gelo, raiz e lentidão duram 25% menos em você.
- Descrições corrigidas: Boreas Q e Atlas básico não empurram; textos de Atlas, Daiken e Aion revisados.
- Rede: versão `aoa-lan-19` (todos na sala precisam da mesma versão). Conta em `interface/conta_skill.gd`; teste em `ferramentas/testes/teste_conta_skill.gd`.
- `ferramentas/balancear_cartas.gd` voltou a funcionar.
## Próxima versão: efeitos do Aion
- Corrigido: a Bolha de Duração (E) e o Fim das Eras (ult) estavam sem desenho no chão. A peça que desenha os dois tinha sido desligada por engano na troca do mapa do Dojo. Agora há teste para isso.
- E do Tecelão: cúpula de vidro azul com areia suspensa e dois ponteiros girando dentro.
- Ult do Tecelão: doze lâminas formam um relógio gigante, cravam no chão e os ponteiros travam até o tempo voltar.
- Ult do Ponteiro: espadas douradas caem do céu, cada uma com impacto no lugar em que dá dano.
- Básico, Q, troca de forma e Passo Anterior também ganharam efeitos: azul no Tecelão, ouro no Ponteiro. Do Aion inimigo, E e ult aparecem em vermelho.
- Dano, área e tempos são os mesmos. Efeitos em `data/efeitos_skill/aion.json` e `assets/aion/efeitos/`.

## Próxima versão: avatar pintado para todos os heróis
- Nocthar, Daiken, Vorana e Aion ganharam o avatar pintado deles, grátis na Coleção. Agora todo herói tem o seu.

## Próxima versão: avatares pintados
- Imagens de perfil novas: Valeron, Lyra, Boreas, Brom, Vesper e Atlas têm um avatar pintado, com pose e fundo próprios, grátis na Coleção. Nocthar, Daiken, Vorana e Aion seguem com o retrato atual por enquanto. Quem não escolheu imagem aparece com o avatar do herói que mais joga.
- Dois avatares exclusivos: Fênix de Brasa e Pantera do Eclipse (bloqueados, "Em breve").
- As artes de carta saíram das imagens de perfil e da loja. Quem já tinha comprado uma continua com ela.

## Próxima versão
- **Ícones de skill pintados**: folha aprovada de cada herói (Atlas como régua) recortada em PNG circular transparente, um arquivo por skill em `assets/ui/icones_skill_pintados/`, mapa modular em `data/icones_skill_pintados.json`. HUD, tooltip e passiva usam o pintado, com versão cinza no cooldown e SVG antigo de reserva. Aion troca o conjunto ao trocar de forma (Tecelão e Ponteiro).
- **Boreas**: congelar o mesmo alvo tem cooldown (`cooldown_congelar_mesmo_alvo_s`, 6s) — nesse tempo o frio não acumula nele (dano normal; outros alvos seguem congeláveis).
- **Boreas**: `parar_para_castar` ligado — básico, Q e E param o movimento por `tempo_parado_castando_s` (0,35s), como os atiradores. Ult sem mudança.: Vesper sem esbranquiçar
- Vesper não fica mais esbranquiçada no render da arena: exposição, emissão, rim e levantamento dos escuros dela baixaram no bloco luz dela, então o roxo/preto da roupa volta a aparecer sob sol e ambiente. Máscara e lâminas seguem acendendo.

## Próxima versão: Dojo organizado
- Mapa em três faixas: altar do herói simulado em cima, quadra dos dummies no meio e buffs embaixo. Chão, madeira e parede novos (`ferramentas/pintar_dojo.py`).
- O terminal do simulador fica ao lado do altar. O herói simulado não sai mais do lugar com empurrão ou puxão.
- Dummies em três raias, aliados à esquerda e inimigos à direita, atirando em linha reta um no outro. O tiro inimigo tira um pouco de vida de quem entra na raia. Na aba do ESC dá para deixar parados.
- Buffs em linha: dano, velocidade, carga suprema, regeneração e recarga (zera as habilidades). Voltam em até 3 segundos.
## Próxima versão: peso dos golpes
- Básico, final de combo, skill e ult agora têm pausa, tremor, empurrão de câmera, faíscas e som em degraus (data/feedback_combate.json, bloco peso_golpe). Dano igual.
## Próxima versão: simulador de herói no Dojo
- Terminal "Simulador de herói" no fundo do Dojo: chegue perto e aperte F (ou use a aba do ESC) para trazer qualquer herói, com a vida e as defesas reais dele. Atlas e Valeron também com as skins.
- Medidor ao lado da barra de vida: DPS, total, maior golpe, golpes e em quanto tempo ele caiu. O herói volta inteiro na hora.
- Carga suprema: círculo dourado no chão que enche a ult de quem pisa.
- Dummies de palha inimigos (vermelho) e aliados (azul). Empurrado, o boneco volta para o lugar dele.
- Lugares e tempos em `data/dojo.json`; regra em `nucleo/dojo.gd`.
## Próxima versão: parede do Boreas em cristal e passiva fora do rosto
- Muralha de Gelo com visual novo: cristais 3D no lugar dos blocos lisos. Sobe do chão, racha conforme apanha, estoura em cacos quando quebra e afunda quando o tempo acaba. Vida, duração e tamanho são os mesmos.
- Saiu o desenho antigo que aparecia atravessado em relação à parede.
- Os losangos da passiva Ritmo Glacial foram para o chão, em arco na frente dos pés. Antes cobriam o rosto.
- Bots: encurralado num beco ou na frente de pilares, o bot não fica mais trocando de lado sem sair do lugar, e passa por frestas apertadas (`desviar` em `nucleo/bot.gd`).

## Próxima versão: básico novo do Boreas
- O ataque básico não é mais um tiro em linha: você escolhe o ponto, um estilhaço de gelo cai ali e explode em área (1,5 m), com 1 Frio em cada atingido. O inimigo vê um círculo vermelho onde vai cair.
- Passiva Ritmo Glacial: cada ataque seguido conjura 8% mais rápido, até 5 vezes (0,42 s para 0,25 s). Ficar 1,4 s sem atacar zera.
- Ult Zero Absoluto com visual novo: o chão congela, uma nevasca gira dentro da zona, cristais 3D sobem na borda e ficam até o fim, e tudo estoura quando acaba. Dano, tempo e tamanho são os mesmos; o estouro final é só visual.
- Números em `data/balance.json` (`mag`, skill `b`); efeito em `data/efeitos_skill/mag.json`.

## Próxima versão: atualizações bem menores
- O launcher agora baixa só o que mudou no jogo, em vez do jogo inteiro. Uma mudança de balanceamento cai de uns 356 MB para perto de 1 MB.
- Vale para qualquer versão instalada, mesmo pulando várias. Se algo não conferir, o launcher baixa o jogo completo sozinho, como antes.

## Próxima versão: Vorana, a Faísca Errante
- Heroína nova: maga de fogo que atira com o dedo, feita para lutar em movimento. Modelo 3D, animações, efeitos, sons, ícones e retrato próprios.
- Básico: tiros rápidos, uma mão de cada vez, sem parar de andar. Q: tiro que atravessa todos e deixa Brasa; o próximo tiro no alvo explode em área.
- E: aro de fogo que empurra e dá escudo se acertar. SHIFT: dash que risca o chão e deixa uma trilha queimando.
- Ult: dash girando até o mouse com uma rajada de fogo em volta. Uma barra vale até 3 dashes em 5 segundos, e o último termina em explosão.
- Números em `data/balance.json` (`vorana`), efeitos em `data/efeitos_skill/vorana.json`, modelo em `ferramentas/vorana/gerar.py`.

## Próxima versão: correio funcionando
- O banco agora deixa cada jogador ler as próprias cartas e marcar como lidas, e nada além disso.
- "Lembrar de mim" e "Entrar automaticamente" voltam para a conta online. Antes entravam só neste computador, e o correio aparecia indisponível.
- A conta continua online depois de uma partida 3D e depois de uma hora de jogo.
- O prêmio da carta sobe para a conta na hora, e aparece também em outro computador.
- Corrigido: entrar online podia trocar o progresso deste computador por um mais antigo da nuvem, ou subir o progresso de outra conta.

## Próxima versão: molduras de avatar e adornos de nome
- Moldura e adorno Beta redesenhados e dois novos da Primeira Luz: borda grossa, centro vazado e um símbolo só (o selo Beta ou o sol nascente), legíveis até em 24 px.
- Quem tem o prêmio da carta Primeira Luz também tem a moldura e o adorno dela.
- O nome do jogador agora se encaixa no espaço livre do adorno em todas as telas. Trocar a arte: `assets/colecao/COMO-TROCAR.md`.
- Corrigido: o texto do campo de código aparecia por cima da janela do correio.

## Próxima versão: configurações e Dojo
- Configurações numa tela só, sem abas dentro de abas: todo ajuste contínuo mostra a porcentagem, muda enquanto arrasta e volta igual ao reabrir. O zoom da câmera virou controle deslizante.
- O que aparece, a ordem, os padrões e os limites ficam em `data/configuracoes.json`; os textos, em `data/hub_textos.json`.
- Dojo: ESC abre só a aba do Dojo (ult cheia, trocar herói, sem recarga, vida infinita e bonecos). Saiu o menu de canto; H abre a escolha de herói, agora no visual do hub.
- Saíram da aba do Dojo: pôr e tirar boneco, zerar dano, tier, velocidade, buff, resetar posição e skills, e o "Dojo 2 dev", que só mostrava um aviso.

## Próxima versão: loading novo e skills sem travada na primeira vez
- Uma tela de loading só, para todos os modos: foto real do mapa, modo e objetivo, cartão de cada jogador (retrato, arte, nome, título, símbolo do time) e barra com o progresso de verdade.
- O mapa, os heróis e as skills da partida são desenhados uma vez atrás do loading, para os shaders ficarem prontos antes da luta. Limite de tempo em `data/versus_layout.json` (`regras.preaquecimento_maximo_s`).
- A tela aparece logo depois do JOGAR, sem a espera com o hub parado.
- Corrigido: os adversários sorteados no menu eram sorteados de novo ao entrar na arena, e os nomes dos bots mudavam.
- Saíram o loading antigo da cidade templo e as peças que só ele usava.

## Próxima versão: key arts novas do Atlas Alpha e do Valeron Alpha
- Artes pintadas novas, com as asas e o halo: aparecem em Jogar, Personagens e Coleção.
- Na seleção de herói, os dois aparecem soltos, sem fundo. Corrigido: a arte do Atlas Alpha abria num quadro por cima das cartas dos heróis.

## Próxima versão: skins visíveis para todos na sala
- Em rede, cada jogador aparece com a skin que ele equipou, na tela de todo mundo: corpo, asas e halo, cor dos golpes e pilares do Atlas.
- Corrigido: o Atlas dos outros vestia a skin de quem estava olhando, e o Valeron Alpha aparecia normal para os outros.
- Corrigido: quem entrava na sala via os próprios golpes do Valeron Alpha na cor normal.
- Rede: `aoa-lan-18` (todos na sala precisam da mesma versão).

## Próxima versão: códigos promocionais conferidos no servidor
- Resgatar código, em Configurações, agora é conferido no Supabase: cada código vale uma única vez no mundo, e o prêmio entra na conta na hora.
- A lista de códigos que ficava dentro do jogo saiu, e os três códigos antigos deixam de valer. Quem já tinha resgatado continua com os itens.
- Ferramenta local para gerar, listar, revogar e exportar códigos: `ferramentas/codigos_promocionais.bat` (não vai no instalador). Guia: `docs/CODIGOS_PROMOCIONAIS.md`.

## Próxima versão: veios novos nos pilares do Atlas
- Os veios dos pilares do E agora são rachaduras de luz com ramos, pintadas na própria pedra, na cor de cada skin. Antes eram riscos soltos que apareciam fora da rocha.
- O pilar normal também mostra os veios em volta toda; antes quase não apareciam na câmera do jogo.
- Tamanho, forma, colisão e dano dos pilares não mudaram.

## Próxima versão: hub refeito
- Jogar, Personagens, Missões, Coleção, Loja, Perfil, Conquistas e Configurações com o mesmo visual, as mesmas peças e textos em `data/hub_textos.json`.
- Personagens com pesquisa enquanto digita; Coleção com grade, filtros e detalhe em tela cheia que volta para a mesma posição.
- Correio aberto pelo envelope do cabeçalho, com lida/não lida e resgate único; a carta Primeira Luz fica em `data/correio.json`.
- Corrigido: o correio nunca carregava, o prêmio caía num campo que o jogo não lia, digitar numa pesquisa acionava atalhos do hub e o código de resgate estava sem acesso.

## [0.1.82-alpha] - 2026-12-22 — Mapa com construções e corredores, pilares do Atlas e peças 2D novas
- 18 casas e torres e 20 muros novos, no estilo de cada bioma, formam seis lugares de cada lado: Claustro, Pátio do Poço, Vila do Norte, Vila do Sul, Bazar e Cais. Tamanho do mapa, biomas e centro continuam iguais.
- Cada corredor tem lugar de emboscada, respiro escondido por perto e mais de uma saída.
- Ninguém mais fica entalado em fresta entre peça e borda: o lutador volta para o último lugar em que o corpo inteiro cabe.
- Bot não persegue mais rastro que ficou fora da zona segura (ficava indo e voltando na borda).
- Atlas: os pilares da ult agora têm a cor de cada skin (padrão dourada, Alpha roxa e Beta ciano), inclusive na prévia da coleção.
- Efeitos: as 20 peças 2D das skills (comuns, Daiken, Valeron e Atlas) foram trocadas por imagens novas, sem mudar receitas, sons nem o Brom.

## [0.1.80-alpha] - 2026-12-22 — Mapa de 105 m: quatro biomas

- Arena padrao de 105 x 105 m (era 76): jardim, gelo, deserto e lava, cinco platos com rampas, 60 nascimentos, minimapa e travessia de 60 bots provada no mapa real (#207, integrado sobre a main build-475).
- Preservados da build-475: bonecos Boreas, Nocthar e Brom/Colosso, abas modulares e passos sintetizados por superficie, agora pelo bioma real do chao (dojo continua madeira).

## 0.1.79-alpha — 2026-12-21

- **Corrige a compilação dos passos por superfície** (indentação e nomes que não existiam em `jogo_base.gd`/`sfx.gd`), que derrubava a partida 3D e a release da 0.1.78. O som segue o mesmo: cadência de ~0,5 s, próprio centralizado, outros com proximidade e pan, timbre mudando antes do volume.

## 0.1.78-alpha - 2026-12-21

- Passos sintetizados por superficie (jardim/grama, gelo, deserto/areia, lava, pedra do centro e madeira do dojo): cadencia ~0,5 s, som curto e seco abaixo das skills, proprio centralizado e outros com proximidade, pan de direcao e timbre que fecha com a distancia antes do volume. Slider Passos nas configuracoes.

## Próxima versão: mapa de 105 m
- Arena nova de 105 x 105 m (era 76): quatro biomas com chão e props próprios, centro do Selo Solar, cinco platôs com rampas, três pontes e quatro arcos, todos com volta.
- 60 pontos de nascimento, 13 pontos de buff, minimapa, zona e câmera no tamanho novo.
- Cobertura baixa e beirada param o corpo e deixam o tiro passar; de baixo não se enxerga quem está no alto longe da beirada.
- Teste novo com 60 bots atravessando e lutando no mapa de verdade.

## 0.1.74-alpha
- Aion com modelo e rig novos nas duas formas, ritmo unico de locomocao sem oito direcoes, passada sincronizada com a velocidade e clipe proprio para basico, Q, E, R e Shift em cada forma.

## 0.1.69-alpha
- Correio dentro do jogo: botao e caixa de entrada no hub, resgate unico via Supabase, splash perfeitas Atlas Alpha Beta original webp.

## 0.1.68-alpha

- Correio modular: schema Supabase RLS dono, RPC resgate unico, cliente e teste; UI caixa de entrada na sequencia.

## 0.1.67-alpha

- Atlas Alpha/Beta: modelo nao recarrega todo frame com skin equipada, animacao idle andar golpes volta a tocar. Telemetria Supabase conferida: insercao ok, leitura publica negada por RLS.

## 0.1.66-alpha
- Dash timer decrementa, para exatamente, sem deslizar, WASD imediato. Mix audiovisual em dados.

## 0.1.65-alpha

- Dash preciso: destino fora da parede, bater na parede encerra o dash com velocidade zero e WASD responde imediatamente, sem deslizar nem prender no canto.
-  Controle total pos-dash.
-   Aion teleporte controle.
-    Shift ok.

## 0.1.64-alpha

- Skins Atlas usam GLBs aprovados Alpha/Beta, escudo orbital e pilar da skin, sem remapeamento de materiais.
- 

## 0.1.63-alpha

- Dash preciso ao mouse para exatamente no destino, sem deslizar infinito, para todos os herois.

## 0.1.62-alpha

- Skins exclusivas do Atlas: Alpha branco/ouro/azul (fase alpha ou codigo de resgate) e Beta preto/prata/vermelho (pacote beta), no inventario categoria Skins, splash na selecao e materiais remapeados no modelo 3D da partida/Dojo sem mexer na base aprovada. Concept sheet como referencia de cores/modelagem. Botao Discord do launcher com simbolo em forma oficial recolorido no estilo da barra, sem fundo.

## 0.1.61-alpha

- Movimento oito direcoes, aceleracao/frenagem por heroi em dados, dash preciso ao mouse com rastro/som/impacto/pouso, Daiken fluida e Atlas peso golem.
- Fanfarra epica curta de vitoria por sintese propria e mapa de 104 metros.

## 0.1.60-alpha

- Portugues padrao, Arena dos Aneis, modo livre, cartas em portugues inteiro, selecao fora do HUD e gate contra overlay/chave crua/ingles/texto cortado.

## 0.1.59-alpha

- Um loading por vez (maquina de telas): boot/logo so no login; na Ascensao so os cards do versus, sem tela construindo mapa por cima. Cartas sem DE total fixo, texto do evento e efeitos inteiros em varias linhas, lore sem sobrepor efeitos.

## 0.1.58-alpha

- Ascensao solo contra bots corrigida: validacao de spawn nao bloqueia mais antes do versus, bau 3D recebe raio/tempo dos dados e passos nao abortam o processo. Rodada padrao de 120s, vitoria por pontos ate a meta, cartas entre rodadas sempre, novos herois so no futuro e Daiken com forca 82 para 88.
- Logo do launcher trocada para a PNG aprovada do login/boot no mesmo caminho launcher/app/arte/logo.png, sem redesenhar. Selecao com 9 herois incluindo Aion provada em captura rolada; gate de prova rejeita imagem vazia, cinza uniforme, hash duplicado entre cenas e selecao curta.

## 0.1.49-alpha

- Logo branca nova em todos os caminhos (abertura, login, menu, marca e launcher), tela inicial so com a logo no meio da tela em fundo limpo e tela cheia, ESC no login abre confirmacao para fechar o jogo, simbolos besouro e sol-engrenagem mais legiveis e loading de partida novo: mapa desfocado ao fundo, nome do mapa grande no centro, modo/meta embaixo, VS no meio e cards de jogadores dos dois lados com retrato/banner, nome branco e heroi, cores das equipes; no FFA (todos contra todos) a mesma vibe sem cor de equipe. Balanceamento e gameplay sem mudanca.

## 0.1.48-alpha

- Elminho colorido oficial de volta no topo da barra lateral (o branco v2 em PNG distorceu no recorte). Simbolos laterais limpos, logo branca e JOGAR corrigido mantidos. Login, balanceamento e gameplay sem mudanca.

## 0.1.47-alpha

- Logo so texto bold branca (PNG e SVG substituindo os existentes), Elminho cabeca branca v2 so no topo da barra lateral, icones laterais como forma vetorial limpa e JOGAR combinando com logo/cards sem espacamento exagerado. Rodape sem sobreposicao. Login, balanceamento e gameplay sem mudanca.

## 0.1.46-alpha

- Launcher sem sobreposicao no rodape (pasta/seletor na coluna, status e detalhe separados), botao JOGAR em Cinzel 700 espacada e icones SVG limpos na barra lateral com Elminho no topo e ativo dourado. Logo, login, balanceamento e gameplay sem mudanca.

## 0.1.45-alpha

- Arte de fundo do launcher trocada pela chegada a arena aprovada, com a toga do Atlas no lado da referencia e o simbolo inteiro visivel, substituindo so launcher/app/arte/fundo.jpg no mesmo caminho modular. Logo, login, balanceamento e gameplay sem mudanca.

## 0.1.44-alpha

- Logo vetorizada v2 aprovada substituindo direto os arquivos existentes, mesmos caminhos e nomes, sem redesenho: assets/logo/logo.png, assets/logo/marca.png, launcher/app/arte/logo.png e assets/interface/login/logo.png. Fonte vetorial em assets/logo/arena-of-ascendants-logo-v2.svg. Icone mascote, balanceamento do Daiken e login sem mudanca.

## 0.1.43-alpha

- Placa de nome e barra na altura de cada personagem (altura_placa em data/nome_jogador.json, respiro de 0,20 m), renumerada sobre a main corrigida.

## 0.1.42-alpha

- Hotfix: HUD consome mapa SVG modular (arte_ponteiro_svg) com guarda .svg; release volta a ficar verde.

## 0.1.41-alpha

- Ícones de skill em vetor mono cor para todos os heróis (PR 189 renumerado de 0.1.38 após conferir Latest 0.1.40).

## 0.1.40-alpha

- Baú 3D religado na cena real da partida (mesmo padrão do meteoro), com trava de regressão; selo arcano fora por ser nó separado.

- Projéteis aprovados do Drive (Lyra básico/Q, Boreas básico/Q); correção só de cor da Lyra para verde folha e flores (paleta modular em data/projeteis.json, proposta para playtest). Nocthar, Tecelão, duplicados, barreiras e parede do Atlas fora.
- Menu principal sem 1x1/3x3: fora da sala personalizada só Ascensão (data/modos_menu.json); revanche antiga não reentra em 1x1/3x3 pelo menu.
- Trava anti-regresso modular (ferramentas/trava_anti_regresso.py).

## 0.1.39-alpha

### Correcoes

- Daiken de volta na grade de selecao do VS jogadores (sala em rede): faltava o id na ordem de data/selecao_layout.json. Sem mudanca de balanceamento.

## 0.1.38-alpha

### Correções

- Espectador pos-morte na sala personalizada solo/cores unicas: a sala liga o modo de equipes para placar/meta mesmo com equipe de um so, e o espectador tratava isso como time sem aliado, ficando no corpo sem assistir ninguem. Sem aliado de verdade agora assiste os vivos, com a fog exata do espectado e troca de alvo, como no Caos solo; em duplas/time continua so aliado, sem cair para inimigo. Trava nova na suite cobre sala solo, duplas sem aliado vivo, fog e troca de alvo.

## 0.1.37-alpha

### Correções

- Meteoro 3D de volta nas partidas: a cena da partida (jogo_base.gd) volta a criar o nó Meteoro3D e a atualizá-lo a cada quadro; regra, script e dados já estavam na main. Trava de regressão nova na suíte confere a ligação.

## 0.1.36-alpha

### Novidades

- Símbolos SVG de uma cor só ligados no HUD, no tooltip, na tela de personagem e nas cartas: dano físico, dano mágico, dano verdadeiro, defesa, vida e velocidade, branco tingido pela cor do significado e modular em data/simbolos.json.
- Ponteiro do Aion com ícones SVG próprios de espada ponteiro no básico, Q, E, Shift, ult, passiva e troca de forma, conjunto inteiro trocando com a forma em vez de só mudar a cor do Tecelão.

## 0.1.35-alpha

### Novidades

- Launcher com splash art do Atlas como fundo, trocando só o arquivo modular de fundo e preservando barra lateral, logo, cards de notícias, rodapé, atualização e botão JOGAR.
- Card de notícia Atlas, Dojo e Helmy com arte nova na linguagem da splash, rosto e esfera inteiros e Helmy legível, sem mudar título, texto nem ordem dos cards.

## 0.1.34-alpha

### Novidades

- Dojo 2 local dev: so conta ADM dentro do Dojo, com Aurelia prototipo, dash preciso e buffs e projeteis em teste listados em data/dojo2.json, sem entrar na selecao oficial, sala personalizada ou Ascensao. Test server fica como proposta futura, sem custo e sem segredo agora.
- Dojo com mais controle na aba do ESC: inimigo parado, andando ou atacando, tier do bot, velocidade em slider, vida infinita, ult cheia, sem recarga, spawn de buff, reset de posicao e reset de skills. H, zoom e fantasma ADM preservados, sem fog so no Dojo e sem menu no canto.

## 0.1.33-alpha

### Balanceamento

- Ataque andando, móveis, tempo plantado em segundos: 0 para 0.2 (`ataque_andando.movel_tempo_plantado_s`).
- Ataque andando, móveis, velocidade enquanto bate em porcentagem: 55 para 30 (`ataque_andando.movel_velocidade_enquanto_bate_pct`).
- Ataque andando, pesados, tempo plantado em segundos: 0.18 para 0.2 (`ataque_andando.pesado_tempo_plantado_s`).
- Ataque andando, ranged e conjuradores, velocidade enquanto bate em porcentagem: 0 para 5 (`ataque_andando.ranged_velocidade_enquanto_bate_pct`).
- Atlas, Shift Marcha do Colosso, atordoa maximo: 1.25 para 1 (`atlas.skills.s.atordoa_maximo`).
- Atlas, Shift Marcha do Colosso, duracao: 3 para 2.4 (`atlas.skills.s.duracao`).
- Atlas, Shift Marcha do Colosso, giro final porcentagem: 70 para 80 (`atlas.skills.s.giro_final_porcentagem`).
- Atlas, Shift Marcha do Colosso, tempo aceleracao: 1.5 para 2 (`atlas.skills.s.tempo_aceleracao`).
- Atlas, Shift Marcha do Colosso, velocidade maxima: 500 para 400 (`atlas.skills.s.velocidade_maxima`).
- Rodada, dano da zona empurrando o conflito em porcentagem da vida máxima por segundo: 4 para 5 (`rodada.zona_dano_fase_empurra_pct_s`).

### Correcoes

- Bots: nome da lista trocado por Nara, nome de Pedraluz.

## 0.1.32-alpha

### Correcoes

- Dash preciso: Boreas teleporta exatamente para o mouse dentro do alcance e para no limite quando alem.
- Nocthar: zona de slow acompanha a distancia real percorrida e termina no destino do dash curto.
- Vesper: sem marcado, pousa exatamente no mouse dentro do alcance e no limite quando alem, preservando aparecer nas costas do marcado.

## 0.1.30-alpha

### Novidades

- Buffs 3D de volta na partida 3D: chama vermelha de dano, asas ciano de velocidade e cruz verde de cura flutuando e girando, fantasma na recarga e voo na coleta, sem pedestal. Projeteis conferidos por heroi e equipe.

## 0.1.29-alpha

###  Novidades

- Seleção: sem o bloco de modo e bots no topo direito, botões 1 x 1, 3 x 3 e ASCENSÃO e fileira BOTS fora do desenho, do clique e da tecla M, com interruptor bloco_modo_bots em data/selecao_layout.json. Modo e dificuldade valem como escolhidos antes de entrar, e o subtítulo continua mostrando o modo como leitura. Boneco exposto estável na arte oficial do destaque, sem pose de ataque automática alternando a arte e piscando, valendo para os 9 heróis.

# 0.1.26-alpha

### Novidades

- Bots: previsão de movimento limitada à velocidade observada do alvo, com erro de mira independente da previsão. Intervalos de reação sem jitter artificial.

## 0.1.25-alpha

### Novidades

- Seleção: sem as duas setinhas ao lado da arte grande do destaque, desenho e clique juntos, com interruptores seta_esquerda e seta_direita em data/selecao_layout.json. Rodinha do mouse rolando a grade sobre os cards e sobre a barra, com limite nas pontas, clique e arrasto da barra e clique em card depois de rolar funcionando. Fora da grade, a rodinha segue trocando de herói como antes.

## 0.1.24-alpha

### Novidades

- Skills e básicos sem decal de confirmação, só checagem de range. Skill própria ou do time sem duração não desenha preenchimento nem textura confirmando onde caiu. Aviso de perigo inimigo e zona persistente continuam. Liga e desliga modular em data/indicadores_range.json, com trava de teste na suíte.

## 0.1.23-alpha

### Novidades

- Fog: fade largo e véu menos escuro e dessaturado fora de visão, com terreno legível, borda macia sem anel duro e slider Fog de visão no F10. Zona intocada, espectador herdando a fog exata e Dojo e ADM sem fog só neles.

## 0.1.22-alpha

### Novidades

- Daiken: pernas nas oito direções com tronco para a mira, básico e Q andando, corrida ninja só para a frente, ladinho e recuo em guarda, mortal no Shift, giro abaixado no E e idle neutro em pé.

## 0.1.21-alpha

### Novidades

- Dojo: céu e ilhas flutuantes em volta da plataforma, com grama, árvores, templo, cachoeira fina, névoa violeta baixa e nuvens passando, sem fog de gameplay e sem esconder o treino.
- Painel ADM: zoom destravado de 15% a 750% e modo fantasma só observador, sem personagem nenhum, voando com WASD, Espaço e Ctrl. Só conta ADM, nunca em partida em rede.

## 0.1.20-alpha

### Novidades

- Espectador: fog exata do assistido, troca de alvo troca a fog junto e, em partida de time, só assiste aliado.

## 0.1.19-alpha

### Balanceamento

- Balanceamento reconciliado dos PRs 155 e 122, mantendo os números recentes da Vesper, do Daiken e do Valeron.

## 0.1.18-alpha

### Novidades

- Dojo: sem caixa de controle, treino direto.

## 0.1.17-alpha

### Novidades

- Selecao: grade com scroll, Boreas e Nocthar.

## 0.1.16-alpha

### Novidades

- Valeron: basico sem empurrao, o terceiro golpe e o mais forte.

## 0.1.15-alpha

### Novidades

- Daiken: Q e ult novas, em ritmo de combo.

## 0.1.14-alpha

### Novidades

- Vesper: Passo Sombrio invisivel 2,5s, dash 72, blink 120, recarga 8s.

## 0.1.13-alpha

### Novidades

- Atlas: escudos orbitais 15% mais longe do corpo.

## 0.1.12-alpha

### Novidades

- Daiken: animacoes no corpo certo, escala corrigida.

## 0.1.11-alpha

### Novidades

- Atlas: esfera gira no proprio eixo, centrada no suporte.

## 0.1.10-alpha

### Novidades

- Dojo: skills liberadas de verdade no treino, com a ult sempre cheia; ESC abre o menu com a aba Dojo para trocar de heroi e sair.

## 0.1.9-alpha

### Novidades
- Daiken jogável: lutador de mobilidade e ritmo, três badaladas no Q, dash com escudo de onda no Shift, giro que para o ar no E e Grande Badalada no R. Sem sino físico, só ondas sonoras e explosão de aura.

# Changelog

## 2026-12-17 — 0.1.8-alpha

- Atlas novo jogável, modelo aprovado com pintura handpainted e os mesmos clipes de soco, Q, E, ult, corrida e morte.
- Escudos orbitais da passiva: um, dois ou três conforme as placas, perto do corpo, sem xray e escondidos pelo fog junto do Atlas.

## 2026-12-17 — 0.1.7-alpha

- Engrenagem menor e separada do perfil e de sair da conta, abre só configurações sem trocar a aba. Sair da conta sempre confirma, inclusive pelas configurações.

## 2026-12-17 — 0.1.6-alpha

- Hub com navegação modular, Enter inerte e confirmação de sair da conta modal.

## 2026-12-17 — 0.1.5-alpha

- Telemetria geral opt-in desligada por padrão nas configurações.
- Herói escolhido, resultado, mapa, modo, duração, FPS e erros anônimos, sem dado pessoal.
- Schema Supabase e painel agregado de heróis, resumo privado do dono.

## 2026-12-17 — 0.1.4-alpha

- Launcher volta do jogo em pronto, sem verificar atualização na hora.
- Reverificação pelo relógio de 300 segundos, foco depois de 60 segundos ou reparar manual.

## 2026-12-17 — 0.1.3-alpha

- ESC no login só cancela o entrar automático, sem fechar o jogo nem voltar ao launcher.
- Sessão modular em nucleo/sessao_login.gd, automático uma vez por abertura.
- Tooltip de skill sem truncar linha, caixa mais larga e presa na tela.

## 2026-12-17 — 0.1.2-alpha

- Engrenagem do hub maior e separada do sair da conta, com confirmação para sair.
- Enter não aciona nada no hub.
- Dojo: CONTROLE compacto só no clique, H troca o herói; atalhos escondidos removidos.

Registro das mudanças relevantes do Arena of Ascendants, do mais recente
para o mais antigo. Builds de Windows são publicadas como releases
(`build-N`) a cada merge na `main`.

## 2026-12-17 — 0.1.1-alpha (pacote arte e correções) - Novidades: notícias com arte do Helmy, símbolos SVG e Ponteiro do Aion, splash e retrato do Daiken. Arte e interface: ícones da roda de pings e dica de zoom com rolagem para cima e para baixo. Correções: Dojo sem fog não esconde inimigos; Q do Atlas cai no ponto marcado, alcance menor e puxão só dentro da área; launcher sem tela cinza, com prova de render no CI. ## 2026-12-17 (fog, Atlas, notícias e Dojo)

- Fog do mapa principal com fade suave, sem círculo duro; Dojo sem fog e espectador pós-morte com visão clara.
- Q do Atlas posicionável igual à ult, com alcance maior e raio original de 120, sem aumentar a área de efeito; chão rachado da parede sem quadrado branco e anúncio da ult menor.
- Notícias do launcher com foto em todas, imagens diferentes, alternância automática, scroll manual de lado e notícia de bug fixa.
- Dojo sem painel ADM no F1; configurações sem caixa vazia nem textos sobrepostos; WASD puro com o mouse só na mira; falas do Helmy com rodada no lugar de round.

## 2026-12-15 (Selo v2, Matchpoint e Atlas v7)

- Selo Arcano v2, Matchpoint (ponto de partida decide a série, com bots e placar cientes) e modelo 3D v7 do Atlas entraram sobre a build-139, preservando as correções de sala das builds 137-139.

## 2026-12-15 (só modo 3D)

- O modo 2D saiu da experiência: hub e seleção oferecem 1x1, 3x3 e Ascensão,
  todos na cena 3D, e sala LAN de qualquer modo também entra na cena 3D.
  Caos virou a Ascensão. Sala de treino e editor de mapa 2D saíram do hub.
  O código 2D legado continua fora do caminho do jogador.

## 2026-12-14 (espectador pós-morte com fog do assistido)

- Caiu no 3x3 ou no Caos, a câmera assiste um lutador vivo e dá para trocar quem
  assiste com clique, Tab, setas, botões na faixa de baixo ou D-pad e ombros do
  controle. Começa no aliado vivo ou em quem derrubou, pula quem caiu e volta para
  você no round novo.
- A fog é exatamente a de quem você assiste: moita, parede, alcance de visão, zona,
  seta fora da tela e cores de time pelo time dele, com o explorado guardado por
  time para não vazar o que o seu time já tinha visto. Ping do seu time some
  assistindo um inimigo. É só ponto de vista local, sem tráfego novo na rede.

## 2026-12-14 (Release pública só com o instalador)

- O jogador passa a ver um download só na Release pública mais nova:
  `ArenaOfAscendants-Setup.exe`. Os arquivos que o launcher baixa sozinho (zip do jogo, zip
  do launcher, versão do launcher e `manifesto.json`) moram na pré-release interna de tag
  fixa `atualizacao`, com um `atualizacao.json` dizendo a build; o canal fica configurável
  em `launcher/app/config/launcher.json` > `github`, e sem resposta dele o launcher tenta a
  Release pública como antes.
- Transição sem órfão: a primeira build do desenho novo ainda traz os arquivos internos na
  Release pública, para o launcher antigo já instalado se atualizar uma vez e passar ao
  canal interno. Quem perder a transição instala o Setup por cima, sem perder saves.
## 2026-12-14 (login estilizado e logo nova)

- Estandarte do login trocado pela versão estilizada aprovada (a realista destoava):
  tecido azul com borda dourada grossa, corrente com gema ciano no topo e medalhão
  na ponta com o mascote dentro. Logo nova serifada épica, ARENA OF pequeno em cima
  e ASCENDANTS grande embaixo, no login e no launcher. Só arquivos modulares:
  `assets/interface/login/estandarte.png`, `assets/interface/login/logo.png`,
  `launcher/app/arte/logo.png` e os números de estandarte, logo e mascote em
  `data/login_layout.json`. Fundo, campos, botões, checks e lógica de e-mail e
  senha não mudaram. Prints e GIF novos em `docs/qc-login/`.
- Abertura do jogo sem a logo antiga de castelo e espada: boot splash com a logo
  nova centralizada sobre azul royal escuro (`assets/logo/logo.png`, fundo e
  escala em `project.godot`), e a marca do menu 2D com a mesma logo
  (`assets/logo/marca.png`). Ícone da janela e do instalador já eram o mascote.
- Versão do canto inferior esquerdo do login virou variável de verdade: fonte
  única em `data/versao.json`, com a build injetada pela Release na hora de
  exportar (ex.: v1.0.0 (build-84)). Sem número fixo na tela nem em imagem.
  Se o arquivo falhar, mostra a versão do projeto e o login não quebra.

## 2026-12-14 (buffs 3D flutuantes)

- Buffs do mapa em malha 3D na partida 3D, sem pedestal: chama vermelha para
  dano, asas ciano para velocidade, cruz verde para regeneração. Flutuam,
  giram devagar, têm halo, faíscas subindo, sombra e reflexo no chão e anel
  de luz no raio real de coleta. Coletar explode em partículas e o símbolo
  voa até o peito de quem pegou; na recarga, gema fantasma neutra enchendo
  com arco de progresso. Geometria procedural em `arena3d/buffs_3d.gd`,
  números em `data/buffs_3d.json`, guia em `arena3d/COMO-TROCAR-BUFFS.md`.
  Regra, tempos e bônus não mudaram. No 3D o holograma 2D antigo desliga,
  sobrando o ícone acima do herói; no 2D ele continua inteiro.

## 2026-12-14 (seleção, carregamento versus e fim de partida)

- Seleção de herói nova na sala 1x1 e 3x3: herói grande no centro com nome, função e habilidades,
  coluna SUA EQUIPE mostrando em tempo real o que cada aliado olha e o que já confirmou, cronômetro,
  modo e CONFIRMAR. Herói confirmado por aliado fica bloqueado; quem decide é o anfitrião.
- Carregamento versus em faixas: minha equipe à esquerda, inimiga à direita, barrinha real de cada
  jogador, nome do mapa, modo, VS, dica e barra geral.
- Fim de partida antes das estatísticas: VITÓRIA, DERROTA ou EMPATE gigante, placar, heróis da
  equipe com pontuação e K/D/A do boletim e selo MVP (ou MVP DA EQUIPE). CONTINUAR abre as estatísticas.
- Tudo modular: peças em `assets/interface/selecao|versus|fim_partida/`, layout e textos PT/EN em
  `data/`, guia COMO-TROCAR em cada pasta. Rede: `aoa-lan-8` (as duas cópias precisam da mesma versão).

## 2026-12-14 (Arena Launcher)

- Launcher novo (`Arena Launcher.exe`, no `ArenaLauncher-portatil.zip` da
  Release): arte do jogo, notícias com imagem, notas de patch tiradas deste CHANGELOG e um botão
  JOGAR que vira INSTALAR, ATUALIZAR ou CANCELAR conforme o caso.
- Download da build nova com barra, MB que faltam, velocidade e tempo restante; atualiza sozinho ao
  abrir (dá para desligar), escolhe a edição e funciona sem internet com a versão instalada.
- Verificar e reparar arquivos: cada Release traz um `manifesto.json` com o SHA-256 do .exe e do
  .pck; arquivo estragado é baixado de novo. O launcher também se atualiza sozinho.
- Tudo configurável em `launcher/app/config/*.json` (menu, cores, textos, notícias, repositório).
  Guia em `launcher/LEIA-ME.md`.

## 2026-12-14 (instalador do Arena of Ascendants)

- Instalador de verdade: `ArenaOfAscendants-Setup.exe` (Inno Setup, gerado pelo workflow num
  Windows do GitHub). Instala launcher e jogo em `C:\Program Files\Sircht Interactive\Arena of Ascendants\`
  (pasta trocável, espaço e progresso), pede administrador só para "todos os usuários", dá
  permissão de escrita na pasta para o launcher atualizar sozinho, cria atalhos na área de
  trabalho e no menu Iniciar (sempre para o launcher) e registra o desinstalador no Windows.
- Desinstalar apaga a pasta e os atalhos e pergunta antes de apagar saves e configurações.
- Jogo solto de antes (zip portátil): o instalador oferece mover, usar a pasta antiga ou manter,
  sem baixar de novo; o launcher instalado também oferece apagar os arquivos velhos.
- Launcher em português e inglês (`launcher/app/config/textos.json`), com seletor de idioma, botão
  Desinstalar e o nome completo "Arena of Ascendants" em tudo que aparece (`Arena of Ascendants
  Launcher.exe`, `Iniciar Arena of Ascendants.bat`). Guia de troca: `launcher/COMO-TROCAR.md`.

## 2026-12-14 (build-68)

- Conquistas na Ascensão 3D: a partida conta `ascensao_partidas` e `ascensao_vitorias`,
  "Impecável" funciona no FFA, e os avisos de título/nível/missão voltam para o hub junto com a
  partida (`jogo_base.resultado_partida`). Novas: Ascendido, Coroa de Pedraluz, Peregrino da Ascensão.
- Títulos para quem não tinha: maestria do Vesper (níveis 2 a 7) e conquistas de 100 abates e
  50 vitórias para Brom e Vesper.
- Alinhamento das skills em perspetiva: o desenho 2D (tiros, áreas, telegrafias) é linearizado
  em volta do herói seguido (antes era no canto do mapa); tiros voam à altura do peito com
  sombra no chão; cada área é desenhada com a perspetiva do seu próprio centro. F4 liga o debug
  de hitbox, origem do tiro e eixo do modelo. Medido nos 6 heróis em 8 direções e no dash.
- Aba COLEÇÃO: títulos, imagens de perfil (6 retratos + 83 artes de cartas), emotes (tecla T),
  itens do Mercado; skins e molduras com a estrutura pronta, sem itens ainda. Equipar grava no
  perfil e aparece para os outros na sala, na partida e no placar (rede `aoa-lan-7`).
- LOJA com rotação diária (4) e semanal (2) por data, títulos e imagens de perfil, raridade e
  preço em ouro do jogo; o Mercado antigo continua na mesma aba.
- Ouro por partida no Caos e na Ascensão (`docs/ECONOMIA.md`): participação, vitória/top 3,
  abates, assistências e tempo, teto de 140, anti-farm e pagamento único por partida;
  painel "OURO DA PARTIDA" no fim com atalhos para a Loja e a Coleção.
- Integrada a tela pós-partida (estatísticas, MVP, prémios) que chegou na `main`: a coluna de
  ouro dela usa a mesma tabela do Caos/Ascensão; o painel de ouro abre no hub ao sair dela.

## 2026-12-14 (build-65)

- Setinha de direção centrada de volta (`setinha-centralizada.patch`), com o
  teste de ancoragem do dash conferindo as 8 direções.
- Animações KayKit nos heróis: morte e tranco de dano do KayKit (o mesmo `anim_geral.glb` do
  público) convertidos para o esqueleto dos 6 heróis (`arena3d/kaykit_retarget.gd`).
- As 28 texturas VFX do lote `ue_fonte` ligadas: além das 6 de antes, 22 entram por skill
  (buraco negro, escudo rúnico, lança e cristais de gelo, armadilha, marca da morte, blink,
  corrente, runa, espada de fogo, chuva de flechas, linhas de dash, lascas de pedra, brilho)
  e os gradientes e ruídos nas partículas e na dissolução.
- Mapa: 233 peças Quaternius (natureza e vila, CC0) nos jardins, ilhas e beiras das plataformas.
- Synty (comprado) e Crisp Juice: ligados no código e carregados só se as pastas existirem; a
  build completa com eles vai como anexo da Release (`docs/BUILD_COMPLETA.md`).
- Launcher novo para Windows (`Iniciar Arena.bat`): atualiza para a Release mais nova e abre o
  jogo. Vai dentro do zip.

## 2026-12-14 (build-64)

- Rede: a escolha de cartas entre rounds agora aparece na tela de cada
  jogador de outro PC. O anfitrião sorteia, o convidado escolhe e rerola na
  própria tela, o jogo espera todos (ou escolhe sozinho depois do tempo) e a
  carta de cada um entra na lista de rivais de todos (`rede/net.gd`).
- Movimento: aceleração 0,08 para 0,07 s; o modelo 3D corre de frente para
  onde anda e olha para a mira durante o combate e 0,45 s depois, com giro
  limitado. Acabou o giro no próprio eixo entre golpes. Comparação com
  "W anda para o mouse" em `docs/MOVIMENTO.md`.
- HUD da partida com os ícones próprios de cada skill (os mesmos da escolha
  de herói), com recarga, cargas e ult.
- Alcance a distância cortado para caber na visão: tiros básicos de Lyra,
  Thalion e Nyxar entre 290 e 300 px; skills de 320 a 420 px.

## 2026-12-11

- Modo **ASCENSÃO** no hub: Modo Caos (todos contra todos, draft de cartas) no
  mapa base 3D de Pedraluz, acessível pelo menu — entra com o herói escolhido
  e volta direto para o hub ao fim da partida ou saindo pelo ESC.

- Cartas de herói no Modo Caos: 2 por personagem (83 cartas no total),
  únicas, bem mais prováveis no draft do dono (`peso_carta_heroi`) e que
  transformam o kit com um preço — ex.: Skilled Sniper (Lyra só atira com a
  carga cheia, +45% de dano), Juramento da Brasa, Coração Sem Degelo,
  Enxame do Eclipse, Sangue de Vulcão e Caça Sem Rosto.

- Arrumação do repositório: licença proprietária, README/ROADMAP
  atualizados, `.gitignore` completo, templates de issue/PR,
  CONTRIBUTING/SECURITY e este changelog (PR da branch `repo-profissional`).
- Pacote de áudio completo gerado a partir do documento de áudio:
  501 efeitos e músicas novas de seleção/combate/cidade/jingles, ligados
  no código (PR #47 mergeado; temas principal e calmo originais
  preservados). Detalhes em `docs/AUDIO.md`.
- PRs antigos #31 (verso de carta) e #40 (VFX próprios) fechados sem merge
  por decisão do mantenedor.

## 2026-12-10

- Interface em inglês (PT-BR/EN) com bandeiras no login e tradução completa
  das telas, mapas e conquistas.
- Zona: borda animada com chamas de energia e dano +40% por minuto.
- Buffs de mapa com pedestal visível; IA dos bots com pathfinding A*.
- Modo Caos: painel "RIVAIS ESCOLHERAM", cartas com níveis (II/III) e
  títulos do modo.
- Vesper: Shift vira invisibilidade de 1,5s (quebra ao agir ou tomar dano).

## 2026-12-09

- Vesper entra como 6ª heroína jogável.
- Heróis, modos, cidade de Pedraluz, contas e mercado consolidados;
  balanceamento rescalado (x10).

 Prova em partida/Dojo com GLBs aprovados.
 Prova GIF dash curto longo parede.

- Ferramenta admin correio simples: um ou todos, titulo texto anexo validade previa historico, chave so em memoria.

## 0.1.70-alpha
- Correio UI no hub, schema Supabase aplicado, splash perfeitas, Daiken Q1 Q2 Q3 poses e aura por estagio.

- Fix hub correio return void.
- Fix hub correio bloco indentacao.
## 0.1.70-alpha- Correio UI hub bloco indentacao, Daiken Q1 Q2 Q3 poses dados, splash perfeitas.
## 0.1.71-alpha - Dash risco branco sem linha no chao, envelope correio, Boreas juicy, Nocthar corrente 2D.
 Hub inicial limpo hierarquia envelope pequeno.
## 0.1.73-alpha - Hub conceito 2 sem seletor mapa, passe separado, Personagens B alfabetico pesquisa, Missoes B, Colecao A.
## 0.1.75-alpha - Hub conceito 2 corrigido sem mapa passe separado, correio splash perfeita, pilar Atlas skin.
## 0.1.76-alpha - Fix pilar pool skin hub correio. 
## 0.1.77-alpha - Hub corrigido correio splash perfeita pilar skin funcao certa.

## Próxima versão: molduras redondas
- Molduras Beta e Primeira Luz refeitas em círculo, com volume, e a foto de perfil agora é redonda dentro delas. Adornos de nome dos dois no mesmo estilo.
- Quatro molduras novas na Coleção, ainda bloqueadas: Gelo Eterno, Lua Crescente, Pedra Viva e Chama.
- Molduras e adornos ficam nítidos em tamanho pequeno (hub, sala e placar).
