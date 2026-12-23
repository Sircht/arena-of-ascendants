extends RefCounted
# =====================================================================================
#  MODELO DE HERÓI  (cópia comentada do Mago de Gelo, herois/skills_mag.gd)
#  Este arquivo NÃO está no jogo: ele não aparece em herois/herois.gd. Serve só para copiar.
# =====================================================================================
#
# PASSO A PASSO PARA CRIAR UM HERÓI NOVO (exemplo: classe "lad", o Ladino)
#
#  1. Escolha a "classe": uma palavra curta, minúscula, sem espaço nem acento (ex.: "lad").
#     Ela vai ser usada igualzinha em todos os passos abaixo.
#
#  2. Copie ESTE arquivo para herois/skills_lad.gd (no Godot: botão direito > Duplicar).
#     Troque o comentário do topo e mude o que quiser nas funções (veja as explicações abaixo).
#
#  3. Abra herois/herois.gd e coloque "lad" em:
#       LISTA      -> ["war", "arc", "mag", "dk", "brom", "lad"]
#       SKILLS     -> "lad": preload("res://herois/skills_lad.gd")
#       NOMES_ULT  -> "lad": "NOME DA ULT!"
#       DADOS      -> copie a linha do "mag" e troque nome, classe e nomes das teclas
#       QUADROS    -> copie a linha do "mag" e troque pelos nomes dos seus PNG
#       ALTURA_REF -> opcional (só se todos os PNG tiverem a mesma escala)
#
#  4. Abra data/balance.json, copie o bloco inteiro do "mag": { ... } e cole depois dele
#     (lembre da vírgula entre os blocos). Troque "mag" por "lad", e mude "nome" (a classe,
#     ex.: "Ladino"), "heroi" (o nome do personagem), "vida", "velocidade" e as skills
#     b (botão esquerdo), q, e, r (ultimate) e s (shift). Cada skill precisa ter "nome" e "desc".
#
#  5. Crie a pasta assets/lad/ com os PNG. Os nomes que ESTE modelo usa são:
#       idle.png                          parado
#       run1.png run2.png run3.png run4.png   correndo (o run4 também é o dash)
#       walk2.png                         atordoado
#       walk3.png                         caído
#       cast1.png ... cast5.png           quadros das skills (veja set_sp abaixo)
#     Se usar outros nomes, troque nas chamadas g.set_sp(...) daqui e no QUADROS do herois.gd.
#     Abra o Godot uma vez para ele importar os PNG.
#
#  6. As telas ainda têm algumas listas próprias por herói. Copie a linha do "mag" e mude:
#       interface/ui.gd        CLS_COL  (cor do herói)  e  BCD (opcional)
#       interface/ui_menu.gd   DESC     (3 frases do menu)
#       interface/splash.gd    POSE, POSE_H e QUOTE  (tela de VS)
#       interface/hub/personagens_animacao.gd ANIMS    (animações da galeria HERÓIS)
#     Opcional: data/dicas.json ("lore"), data/conquistas.json ("titulos_herois"),
#     data/itens.json ("essencia_do_heroi").
#
#  7. Rode ferramentas/testar.bat. Tem que terminar em "TUDO OK".
#     Ele confere o balance.json (campos que faltam, nomes errados) e joga partidas bot x bot
#     com todos os heróis. Depois, dentro do jogo, F5 recarrega o balance.json sem reiniciar.
#
# -------------------------------------------------------------------------------------
# COMO O JOGO USA ESTE ARQUIVO
#
#  "g" é o jogo (main.gd) e "m" é o lutador (nucleo/lutador.gd, todos os campos explicados lá).
#  A cada quadro, quando o herói está livre, o jogo chama act(g, m). O shift (dash) é separado:
#  o jogo chama shift(g, m, a) sozinho quando a recarga do shift acabou.
#
#  O que o lutador apertou neste quadro (jogador, bot ou rede, tanto faz):
#    m.fire  segurando o botão esquerdo (básico)
#    m.pq    apertou Q        m.pe  apertou E        m.pr  apertou R (ultimate)
#    m.ps    apertou SHIFT (não precisa tratar aqui: vai para shift())
#    m.f     ângulo para onde está mirando     m.x, m.y  posição     m.ax, m.ay  ponto do mouse
#
#  Recargas: m.cd["b"], m.cd["q"], m.cd["e"], m.cd["r"], m.cd["s"] (segundos que faltam).
#    Pode usar a skill quando for <= 0. Ao usar, coloque a recarga do balance.json nela.
#
#  Números: g.sk(m, "q") devolve o bloco "q" do herói no data/balance.json (um Dictionary).
#    S.get("dano", 10.0) lê "dano"; o segundo número é o valor se o campo não existir.
#
#  Ferramentas do jogo que as skills usam:
#    g.shoot(m, S, angulo, visual, "q")  atira projétil(eis) com os números de S
#        (dano, velocidade, alcance, raio, perfura, quica, salta, quantidade, frio, empurrao...)
#    g.add_area({...})   área de dano no chão (círculo "k": "c" ou cone "k": "f"); campos principais:
#        "o": m (dono), "src": "r" (qual skill), "x"/"y", "r" (raio), "delay" (atraso até bater),
#        "dmg" (dano), "dur" e "tick" (zona que fica batendo a cada "tick" segundos), "stun", "kb" (empurrão),
#        "slow", "col" (cor). "zone": true + "cold" = zona de gelo do Thalion (lentifica e dá Frio; com "dmg" também machuca por tick).
#    g.cur(m, alcance)   ponto do mouse limitado ao alcance (onde colocar áreas e muros)
#    g.set_sp(m, ["cast1", "cast2"], 0.4)   mostra esses quadros (PNG) por 0.4 s
#    g.ult_ready(m)      true quando a barra da ultimate está cheia e sem recarga
#    g.spend_ult(m)      gasta a ultimate (zera a barra e começa a recarga "r")
#    g.fx.burst(x, y, cor, quantidade, velocidade, vida, ...)   partículas
#    g.fx.ring(x, y, raio, cor, vida, largura)                   anel que se abre
#    g.fx.anim("nome", x, y, largura, {...})                     animação de assets/vfx/
#    g.sfx.play("nome")   toca um som (veja os nomes em mundo/sfx.gd)
#    m.lock = 0.3         fica 0.3 s preso na animação (não usa outra skill)
#    m.lmv = 0.3          quanto ainda anda durante o lock (1 = normal, 0 = parado)
# -------------------------------------------------------------------------------------

const COL := Color(0.55, 0.88, 1.0)   # cor principal dos efeitos deste herói


# chamada a cada quadro: decide qual skill usar (só uma por vez, a primeira que der)
static func act(g, m) -> void:
	if m.pq and m.cd["q"] <= 0.0:
		q_skill(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_skill(g, m)
	elif m.pr and g.ult_ready(m):
		r_ultimate(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- Botão esquerdo: projétil rápido
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")              # bloco "b" do balance.json
	m.cd["b"] = S.get("recarga", 0.38)            # começa a recarga
	m.lock = 0.12                                 # trava um instante
	m.lmv = 0.6                                   # anda mais devagar enquanto trava
	g.set_sp(m, ["cast5", "cast3"], 0.2)          # quadros assets/<classe>/cast5.png e cast3.png
	g.shoot(m, S, m.f, {"col": Color(0.75, 1.0, 1.0)}, "b")   # atira na direção da mira
	g.sfx.play("frost")
	g.fx.burst(m.x + cos(m.f) * 22.0, m.y - 12.0, COL, 4, 120.0, 0.2, 2.0, 0.0, m.f, 0.7)


# ---- Q: projétil lento e forte
static func q_skill(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.0)
	m.lock = 0.4
	m.lmv = 0.3
	g.set_sp(m, ["cast2", "cast2", "cast3"], 0.4)
	g.shoot(m, S, m.f, {"col": COL}, "q")
	g.sfx.play("icecast")
	g.fx.ring(m.x, m.y + 14.0, 40.0, COL, 0.3, 3.0)


# ---- E: muro de blocos na frente do mouse (barra tiros e passagem)
static func e_skill(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 8.0)
	m.lock = 0.3
	m.lmv = 0.3
	g.set_sp(m, ["cast2", "cast1"], 0.3)
	var t: Vector2 = g.cur(m, S.get("alcance", 230.0))   # onde o muro aparece
	var pa: float = m.f + PI * 0.5                       # muro de lado em relação à mira
	var n: int = int(S.get("blocos", 5))
	for i in range(n):
		var k := float(i) - (n - 1) * 0.5
		var wx: float = t.x + cos(pa) * k * 26.0
		var wy: float = t.y + sin(pa) * k * 26.0
		g.walls.append({"x": wx, "y": wy, "r": 15.0, "hp": S.get("vida_bloco", 30.0), "t": S.get("duracao", 3.5)})
	g.fx.ring(t.x, t.y, 70.0, COL, 0.4, 4.0)
	g.sfx.play("wall")


# ---- R (ultimate): zona grande no chão que bate várias vezes (a cada "tick" durante "duracao")
static func r_ultimate(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)                                       # gasta a barra
	m.lock = 0.4
	m.lmv = 0.3
	g.set_sp(m, ["cast2", "cast2"], 0.4)
	var t: Vector2 = g.cur(m, S.get("alcance", 420.0))
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 150.0),
		"delay": S.get("atraso", 0.5), "dur": S.get("duracao", 5.0), "tick": S.get("tick", 0.5),
		"dmg": S.get("dano", 4.0), "slow": S.get("lentidao", 0.0), "col": COL, "fx": "zone", "snd": "zero"})
	g.sfx.play("ultcast")
	g.fx.ring(m.x, m.y + 14.0, 70.0, COL, 0.45, 5.0)


# ---- Shift: o jogo chama sozinho (já cuidou da recarga). "a" = direção do movimento.
# Aqui é um teleporte curto: um dash muito rápido (0.08 s) e invulnerável.
static func shift(g, m, a: float) -> void:
	var d: float = g.sk(m, "s").get("distancia", 144.0)
	g.fx.burst(m.x, m.y - 10.0, COL, 14, 200.0, 0.35, 3.0)
	m.dash = 0.08                  # duração do dash
	m.steer = false                # não dá para guiar com WASD
	m.inv = 0.1                    # invulnerável durante o dash
	m.dvx = cos(a) * d / 0.08      # velocidade para andar "d" pixels em 0.08 s
	m.dvy = sin(a) * d / 0.08
	g.sfx.play("blink")
