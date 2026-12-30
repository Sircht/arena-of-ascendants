extends RefCounted
# MAGO DE GELO (Thalion). Cada ataque é uma função separada.
# Os números vêm de data/balance.json -> "mag".

const COL := Color(0.55, 0.88, 1.0)
const SKINS := preload("res://nucleo/skins_heroi.gd")


static func pele(g, m) -> String:
	return SKINS.na_luta(g, m)


# cor dos efeitos soltos: a da skin ("efeito" em data/skins_boreas.json) ou o azul de sempre
static func cor(g, m) -> Color:
	var d: Dictionary = SKINS.dados("mag", pele(g, m))
	return Color(str(d["efeito"])) if d.has("efeito") else COL


static func act(g, m) -> void:
	if m.pq and m.cd["q"] <= 0.0:
		q_lance(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_wall(g, m)
	elif m.pr and g.ult_ready(m):
		r_zero(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basic_shard(g, m)


# ---- Botão esquerdo: o gelo cai no ponto clicado e explode em área (1 acúmulo de Frio).
# Passiva Ritmo Glacial: cada ataque seguido conjura e recarrega mais rápido, até "ritmo_max".
# Ficar "ritmo_janela" segundos sem atacar zera (a contagem do tempo está em main.gd -> upd).
static func parar_para_castar(g, m) -> void:
	# Atributo do Boreas (balance.json): para de andar ao castar, como os atiradores.
	var cfg: Dictionary = g.BAL.get(m.cls, {})
	if bool(cfg.get("parar_para_castar", false)):
		m.lock = maxf(m.lock, float(cfg.get("tempo_parado_castando_s", 0.35)))
		m.lmv = 0.0

static func basic_shard(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var pressa := tempo_no_ritmo(g, m)
	var conjura: float = S.get("atraso", 0.42) * pressa / (1.0 + g.modv(m, "velocidade_projetil"))
	m.cd["b"] = S.get("recarga", 0.72) * pressa
	m.lock = conjura
	m.lmv = S.get("andar_conjurando", 0.5)
	parar_para_castar(g, m)
	g.set_sp(m, ["atk1", "atk3", "atk4", "atk6"], conjura + 0.1)
	var t: Vector2 = g.cur(m, S.get("alcance", 290.0) * (1.0 + g.modv(m, "alcance")))
	# aviso_inimigo: só o time inimigo vê o círculo vermelho. dano_muralha: racha o bloco de gelo aos poucos
	g.add_area({"o": m, "src": "b", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 36.0) * (1.0 + g.modv(m, "tamanho_projetil")),
		"delay": conjura, "dmg": S.get("dano", 95.0), "cold": S.get("frio", 1.0) + g.modv(m, "frio_extra"),
		"aviso_inimigo": true, "dano_muralha": true, "col": cor(g, m), "efx": "mag/basico"})
	m.boreas_ritmo = mini(int(S.get("ritmo_max", 5)), m.boreas_ritmo + 1)
	m.boreas_ritmo_t = S.get("ritmo_janela", 1.4)


# quanto do tempo normal o próximo básico leva (1 = normal, 0.6 = 40% mais rápido)
static func tempo_no_ritmo(g, m) -> float:
	return 1.0 - float(m.boreas_ritmo) * float(g.sk(m, "b").get("ritmo_bonus", 0.08))


# ---- Q: Lança de Gelo (lenta e forte, 2 acúmulos de Frio)
static func q_lance(g, m) -> void:
	# sem atlas parado duplicando o projétil: a esfera/flecha real é o visual, colada na hitbox
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.0)
	m.lock = 0.4
	m.lmv = 0.3
	parar_para_castar(g, m)
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5"], 0.4)
	var spec := S.duplicate()
	spec["frio"] = float(S.get("frio", 2.0)) + g.modv(m, "frio_extra")
	g.shoot(m, spec, m.f, {"col": cor(g, m)}, "q")
	g.sfx.play("mag_lanca")


# ---- E: Muralha de Gelo (bloqueia projéteis e movimento, dá para quebrar)
static func e_wall(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 8.0)
	m.lock = 0.3
	m.lmv = 0.3
	parar_para_castar(g, m)
	g.set_sp(m, ["wall1", "wall2", "wall3", "wall4"], 0.3)
	var t: Vector2 = g.cur(m, S.get("alcance", 230.0))
	var pa: float = m.f + PI * 0.5
	var n: int = int(S.get("blocos", 5)) + int(g.modv(m, "muralha_extra"))
	for i in range(n):
		var k := float(i) - (n - 1) * 0.5
		var wx: float = t.x + cos(pa) * k * 26.0
		var wy: float = t.y + sin(pa) * k * 26.0
		g.walls.append({"x": wx, "y": wy, "r": 15.0, "hp": S.get("vida_bloco", 280.0), "t": S.get("duracao", 3.5),
			"gelo": true, "skin": pele(g, m), "ang": pa, "plano": g.plano_de(m), "hp_max": S.get("vida_bloco", 280.0), "t_total": S.get("duracao", 3.5)})   # só para o desenho 3D
		g.fx.skill("mag/e", m, {"x": wx, "y": wy, "raio_px": 15.0})
	g.sfx.play("mag_muralha")


# ---- R: Zero Absoluto (zona gigante: dano por tick, lentidão e Frio até congelar)
static func r_zero(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = 0.4
	m.lmv = 0.3
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.4)
	var t: Vector2 = g.cur(m, S.get("alcance", 420.0))
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 150.0), "delay": S.get("atraso", 0.5),
		"dur": S.get("duracao", 5.0), "tick": S.get("tick", 0.5),
		"zone": true, "cold": S.get("frio", 0.5), "dmg": S.get("dano", 0.0), "slow": S.get("lentidao", 0.0), "col": Color(0.47, 0.78, 1.0) if pele(g, m) == "" else cor(g, m), "efx": "mag/r", "chao_proprio": true})   # visual e som: data/efeitos_skill/mag.json -> r
	g.sfx.play("zero")
	g.sfx.play("ultcast")
	g.sfx.play_voice("mag", "ult")
	g.fx.ring(m.x, m.y + 14.0, 70.0, cor(g, m), 0.45, 5.0)


# ---- Shift: blink curto
static func shift(g, m, a: float) -> void:
	var d: float = g.sk(m, "s").get("distancia", 144.0)
	var destino := Vector2(m.dash_destino_x, m.dash_destino_y) if m.dash_preciso else Vector2(m.x + cos(a) * d, m.y + sin(a) * d)
	if pele(g, m) == "":
		g.fx.atlas_entre("mag_s", m.x, m.y, destino.x, destino.y, a, m)  # atlas no meio do blink real
		g.fx.burst(m.x, m.y - 10.0, COL, 14, 200.0, 0.35, 3.0)
		g.fx.anim("vortice_gelo", m.x, m.y - 24.0, 90.0, {"fps": 20.0})
	else:
		g.fx.skill("mag/s_alma", m, {"x": m.x, "y": m.y})   # o vulto que fica para trás: arena3d/boreas_espectral_3d.gd
	m.dash = 0.08
	m.steer = false
	m.inv = 0.1
	m.dvx = cos(a) * d / 0.08
	m.dvy = sin(a) * d / 0.08
	g.sfx.play("blink")
