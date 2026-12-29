extends RefCounted
# REGISTRO DOS HERÓIS: o lugar único onde a lista de heróis do jogo fica escrita.
# O main.gd lê tudo daqui (SK, ORDER, CLS, FR, REFS).
# Para criar um herói novo, veja o passo a passo em herois/_modelo_heroi.gd.
#
# A "classe" é uma palavra curta, sem espaço nem acento (ex.: "war", "mag").
# Ela precisa ser IGUAL em todos estes lugares:
#   - aqui (LISTA, SKILLS, DADOS, QUADROS)
#   - o nome do bloco em data/balance.json
#   - a pasta dos desenhos assets/<classe>/

# ordem dos heróis nas telas: sempre alfabética pelo nome visível (Aion, Anthares, Atlas...).
# O main.gd reordena pelo nome do balance.json ao carregar, então herói novo entra no lugar certo sozinho.
const LISTA := ["aion", "anthares", "atlas", "aurelia", "mag", "brom", "daiken", "gravion", "arc", "mori", "dk", "solenne", "sirius", "tekton", "war", "ves", "vorana"]

# heróis em teste: jogáveis, mas fora de LISTA. Só a conta de administrador vê, e só fora da rede
# (main.gd ORDER). Bot nunca escolhe um deles e a partida não conta no perfil. Aprovou? Passa para LISTA.
const EM_TESTE := []

# arquivo com as skills de cada herói (precisa ter act(g, m) e shift(g, m, a))
const SKILLS := {
	"war": preload("res://herois/skills_war.gd"),
	"arc": preload("res://herois/skills_arc.gd"),
	"mag": preload("res://herois/skills_mag.gd"),
	"dk": preload("res://herois/skills_dk.gd"),
	"brom": preload("res://herois/skills_brom.gd"),
	"ves": preload("res://herois/skills_ves.gd"),
	"aion": preload("res://herois/skills_aion.gd"),
	"atlas": preload("res://herois/skills_atlas.gd"),
	"daiken": preload("res://herois/skills_daiken.gd"),
	"vorana": preload("res://herois/skills_vorana.gd"),
	"mori": preload("res://herois/skills_mori.gd"),
	"aurelia": preload("res://herois/skills_aurelia.gd"),
	"gravion": preload("res://herois/skills_gravion.gd"),
	"anthares": preload("res://herois/skills_anthares.gd"),
	"solenne": preload("res://herois/skills_solenne.gd"),
	"tekton": preload("res://herois/skills_tekton.gd"),
	"sirius": preload("res://herois/skills_sirius.gd")
}

# números de reserva (vida, velocidade, recargas e nomes das teclas). Quando o data/balance.json
# carrega, o main.gd troca estes valores pelos de lá; ficam só para o caso de o arquivo faltar.
const DADOS := {
	"war": {"name": "Valeron", "classe": "Guerreiro", "titulo": "o Cavaleiro da Chama Eterna", "hp": 1450.0, "spd": 138.0, "q": 5.5, "e": 4.5, "s": 3.5,
		"keys": ["Combo", "Sísmico", "Guarda", "Quebra-Terra", "Investida"]},
	"arc": {"name": "Lyra", "classe": "Arqueira", "titulo": "a Flecha do Horizonte", "hp": 950.0, "spd": 182.0, "q": 5.5, "e": 8.0, "s": 3.0,
		"keys": ["Tiro", "Perfurante", "Armadilha", "Chuva", "Rolamento"]},
	"mag": {"name": "Boreas", "classe": "Mago", "titulo": "o Guardião do Instante Branco", "hp": 1050.0, "spd": 168.0, "q": 4.5, "e": 9.0, "s": 4.0,
		"keys": ["Estilhaço", "Lança", "Muralha", "Zero Abs.", "Blink"]},
	"dk": {"name": "Nocthar", "classe": "Feiticeiro", "titulo": "o Herdeiro do Eclipse", "hp": 900.0, "spd": 176.0, "q": 5.5, "e": 9.0, "s": 4.0,
		"keys": ["Orbes", "Corrente", "Passo Sombrio", "Eclipse", "Névoa"]},
	"brom": {"name": "Magnus", "classe": "Tanque", "titulo": "o Coração da Montanha", "hp": 1700.0, "spd": 134.0, "q": 6.0, "e": 9.0, "s": 4.0,
		"keys": ["Martelada", "Terremoto", "Rugido", "Colosso", "Avalanche"]},
	"ves": {"name": "Vesper", "classe": "Assassina", "titulo": "a Lâmina entre Sombras", "hp": 1000.0, "spd": 160.0, "q": 6.0, "e": 10.0, "s": 8.0,
		"keys": ["Corte Duplo", "Corte em X", "Marca da Morte", "Dança das Lâminas", "Passo Sombrio"]},
	"aion": {"name": "Aion", "classe": "Cronomante", "titulo": "o Último Éon", "hp": 1000.0, "spd": 140.0, "q": 4.5, "e": 10.0, "s": 10.0,
		"keys": ["Ponteiro", "Corte do Segundo", "Bolha de Duração", "Fim das Eras", "Passo Anterior"]},
	"atlas": {"name": "Atlas", "classe": "Guardião Celestial", "titulo": "o Guardião Celestial", "hp": 1850.0, "spd": 126.0, "q": 9.0, "e": 12.0, "s": 7.0,
		"keys": ["Socos", "Órbita", "Pilares", "Firmamento", "Marcha"]},
	"daiken": {"name": "Daiken", "classe": "Lutador", "titulo": "o Monge das Ondas", "hp": 1150.0, "spd": 172.0, "q": 7.0, "e": 9.0, "s": 6.0,
		"keys": ["Palmas", "Três Badaladas", "Toque que Para o Ar", "Grande Badalada", "Passo do Sino"]},
	"vorana": {"name": "Ember", "classe": "Pistoleira", "titulo": "a Faísca Errante", "hp": 900.0, "spd": 146.0, "q": 5.5, "e": 9.0, "s": 7.0,
		"keys": ["Dedo no Gatilho", "Tiro Engatilhado", "Aro de Fogo", "Pião de Fogo", "Risca-Fósforo"]},
	"mori": {"name": "Mori", "classe": "Coveiro", "titulo": "o Coveiro que Não Enterra Ninguém", "hp": 1650.0, "spd": 116.0, "q": 10.0, "e": 14.0, "s": 9.0,
		"keys": ["Pá Fúnebre", "Jazigo de Lírios", "Elo da Lanterna", "Vigília Eterna", "Marcha Fúnebre"]},
	"aurelia": {"name": "Aurelia", "classe": "Paladina", "titulo": "a Paladina da Aurora", "hp": 1500.0, "spd": 128.0, "q": 6.5, "e": 10.0, "s": 8.0,
		"keys": ["Maça da Aurora", "Golpe Solar", "Égide da Aurora", "Ascensão Seráfica", "Queda do Julgamento"]},
	"gravion": {"name": "Gravithar", "classe": "Assassino", "titulo": "o Gume Suspenso", "hp": 950.0, "spd": 150.0, "q": 7.0, "e": 9.0, "s": 7.0,
		"keys": ["Lâmina Cravada", "Desvio", "Retorno", "Suspensão", "Atração"]},
	"anthares": {"name": "Anthares", "classe": "Lutador", "titulo": "o Rei da Estrela Vermelha", "hp": 1550.0, "spd": 120.0, "q": 6.5, "e": 10.0, "s": 9.0,
		"keys": ["Corte Real", "Maré de Fogo", "Exílio", "Duelo Real", "Marcha do Rei"]},
	"solenne": {"name": "Selenne", "classe": "Guardiã", "titulo": "a Guardiã do Sol Nascente", "hp": 1050.0, "spd": 136.0, "q": 6.5, "e": 10.0, "s": 8.0,
		"keys": ["Fragmentos Solares", "Luz Concentrada", "Essência do Alvorecer", "Nascer do Sol", "Propulsão Solar"]},
	"tekton": {"name": "Tekton", "classe": "Mago", "titulo": "o Arquiteto Astral", "hp": 950.0, "spd": 132.0, "q": 7.0, "e": 10.0, "s": 9.0,
		"keys": ["Prisma", "Erguer Obelisco", "Fechar a Linha", "Pirâmide Celeste", "Trânsito Astral"]},
	"sirius": {"name": "Sirius", "classe": "Mago", "titulo": "o Trovão Ancestral", "hp": 950.0, "spd": 170.0, "q": 5.0, "e": 9.0, "s": 12.0,
		"keys": ["Centelha Arcana", "Lança do Trovão", "Julgamento Celestial", "Ira de Raijin", "Transposição Voltaica"]}
}

# quadros (nomes dos PNG em assets/<classe>/, sem o .png) de cada estado do herói na luta.
# Um nome sozinho = imagem parada; uma lista = animação.
# idle = parado, run = correndo, dash = no shift, stun = atordoado, down = caído.
# Opcionais: block (guarda), hurt (levando dano), up/down_run (andando de costas/de frente),
# charge (carregando tiro), run_fps/walk_fps (velocidade da animação), soft (filtro suave).
const QUADROS := {
	# Valeron, Magnus, Thalion e Nyxar (folhas no estilo do Nyxar, fundo tirado e pés alinhados):
	# pés na borda de baixo e corpo no meio da imagem. "dash" é lista: o quadro segue o progresso do shift.
	"war": {"idle": ["idle", "idle2", "idle3", "idle4"], "run": ["run1", "run2", "run3", "run4"], "run_fps": 11.0,
		"up": ["back1", "back2", "back3", "back4", "back5"], "down_run": ["front1", "front2", "front3", "front4", "front5"], "walk_fps": 8.0,
		"dash": ["dash1", "dash2", "dash3", "dash4", "dash5"], "block": "guard3", "hurt": ["hurt1", "hurt2"], "down": ["die1", "die2", "die3", "die4"], "stun": ["stun1", "stun2"], "soft": true},
	# Lyra (arte nova): tudo na mesma escala (ALTURA_REF), pés na borda de baixo e centro dos pés no meio da imagem.
	# run = salto de elfa em 4 quadros; "up"/"down_run" = costas/frente quando anda na vertical;
	# dash e charge são listas: o quadro segue o progresso do rolamento e da carga.
	"arc": {"idle": ["idle", "idle2", "idle3", "idle4"], "run": ["run1", "run2", "run3", "run4"], "run_fps": 11.0,
		"up": ["back1", "back2", "back3", "back4"], "down_run": ["front1", "front2", "front3", "front4"], "walk_fps": 8.0,
		"dash": ["roll1", "roll2", "roll3"], "stun": ["stun1", "stun2"], "hurt": ["hurt1", "hurt2"], "down": ["die1", "die2", "die3", "die4"],
		"charge": ["shot1", "shot2", "shot3", "pierce2", "pierce3"], "soft": true},
	"mag": {"idle": ["idle", "idle2", "idle3", "idle4"], "run": ["run1", "run2", "run3", "run4"], "run_fps": 11.0,
		"up": ["back1", "back2", "back3", "back4"], "down_run": ["front1", "front2", "front3", "front4"], "walk_fps": 8.0,
		"dash": ["blink1", "blink2", "blink3", "blink4"], "hurt": ["hurt1", "hurt2"], "down": ["die1", "die2", "die3", "die4"], "stun": ["stun1", "stun2"], "soft": true},
	"dk": {"idle": ["idle", "idle2", "idle3", "idle4"], "run": ["run1", "run2", "run3", "run4"], "run_fps": 11.0,
		"up": ["back1", "back2", "back3", "back4", "back5"], "down_run": ["front1", "front2", "front3", "front4", "front5"], "walk_fps": 8.0,
		"dash": ["mist1", "mist2", "mist3", "mist4", "mist5"], "hurt": ["hurt1", "hurt2"], "down": ["die1", "die2", "die3", "die4"], "stun": ["stun1", "stun2"], "soft": true},
	"brom": {"idle": ["idle", "idle2", "idle3", "idle4"], "run": ["run1", "run2", "run3", "run4"], "run_fps": 10.0,
		"up": ["back1", "back2", "back3", "back4"], "down_run": ["front1", "front2", "front3", "front4"], "walk_fps": 7.0,
		"dash": ["dash1", "dash2", "dash3", "dash4"], "hurt": ["hurt1", "hurt2"], "down": ["die1", "die2", "die3", "die4"], "stun": ["stun1", "stun2"], "soft": true},
	# Vesper (veio do protótipo 3D): quadros por lado. _f = de frente, _b = de costas, _s = de lado.
	# "idle_up" = parada de costas (quando mira para cima). Os ataques escolhem o lado em herois/skills_ves.gd.
	"ves": {"idle": ["idle_f0", "idle_f1", "idle_f2", "idle_f3"], "idle_up": ["idle_b0", "idle_b1", "idle_b2", "idle_b3"],
		"run": ["run_s0", "run_s1", "run_s2", "run_s3"], "run_fps": 10.0,
		"up": ["run_b0", "run_b1", "run_b2", "run_b3"], "down_run": ["run_s0", "run_s1", "run_s2", "run_s3"], "walk_fps": 9.0,
		"dash": "run_s1", "stun": "atk_s3", "down": "atk_f3", "soft": true},
	# Aion: sem folha de sprites nem GLB ainda, usa a arte da seleção como corpo inteiro
	# provisório (assets/aion/selecao.png). Com o modelo 3D, o sprite sai de cena sozinho.
	"aion": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 10.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Atlas: modelo 3D procedural (assets/atlas/3d/atlas.glb), sprite e a arte da selecao.
	"atlas": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 9.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Daiken: modelo 3D (assets/daiken/3d/daiken.glb), sprite e a arte da selecao.
	"daiken": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 11.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Ember: modelo 3D (assets/vorana/3d/vorana.glb), sprite e a arte da selecao.
	"vorana": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 11.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Mori: modelo 3D (assets/mori/3d/mori.glb), sprite e a arte da selecao.
	"mori": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 9.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Aurelia (em teste): modelo 3D (assets/aurelia/3d/aurelia.glb), sprite é a arte da seleção.
	"aurelia": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 10.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Gravithar: modelo 3D (assets/gravion/3d/gravion.glb), sprite é a arte da seleção.
	"gravion": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 12.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Anthares: modelo 3D (assets/anthares/3d/anthares.glb), sprite é a arte da seleção.
	"anthares": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 10.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Selenne: modelo 3D (assets/solenne/3d/solenne.glb), sprite é a arte da seleção.
	"solenne": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 11.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Tekton: modelo 3D (assets/tekton/3d/tekton.glb), sprite é a arte da seleção.
	"tekton": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 10.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true},
	# Sirius: modelo 3D (assets/sirius/3d), sprite é a arte da seleção.
	"sirius": {"idle": ["selecao"], "run": ["selecao"], "run_fps": 10.0,
		"dash": "selecao", "stun": "selecao", "down": "selecao", "soft": true}
}

# opcional: altura em pixels que o herói tem dentro dos PNG dele (todos na mesma escala;
# o ferramentas/fatiar_sprites.gd mostra o número). Sem entrada, usa 225 para "idle" e 132 para o resto.
const ALTURA_REF := {"war": 184.0, "arc": 180.0, "mag": 170.0, "dk": 193.0, "brom": 163.0, "ves": 200.0, "aion": 1018.0, "atlas": 900.0, "daiken": 900.0, "vorana": 900.0, "mori": 900.0, "aurelia": 900.0, "gravion": 900.0, "anthares": 900.0, "solenne": 900.0, "tekton": 900.0, "sirius": 900.0}
