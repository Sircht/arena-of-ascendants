extends RefCounted
# ATLAS: tanque controlador de zona. Humanoide todo de pedra cinza que carrega
# a esfera do céu nas costas. Controla onde a luta acontece: puxa para a órbita,
# levanta pilares destrutíveis, marcha empurrando e derruba o firmamento.
# Passiva Placas do Firmamento: parado, ganha placas que reduzem o dano;
# andar derruba as placas. Números em data/balance.json -> "atlas".

const COL := Color(0.62, 0.65, 0.70)        # pedra cinza
const CEU := Color(0.16, 0.42, 1.0)         # esfera do céu
const CIANO := Color(0.18, 0.91, 0.96)      # veios e constelação


static func act(g, m) -> void:
	if m.pe and m.cd["e"] <= 0.0:
		e_pilares(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_orbita(g, m)
	elif m.pr and g.ult_ready(m):
		r_firmamento(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# Passiva: parado de verdade (sem andar e sem dash) acumula placas.
# Cada placa reduz o dano recebido (combate/combate.gd lê atlas_placas).
static func passo(g, m, dt: float) -> void:
	var S: Dictionary = g.sk(m, "b")
	var max_placas := int(S.get("placas_max", 4))
	var parado: bool = absf(m.mx) < 0.05 and absf(m.my) < 0.05 and m.dash <= 0.0 and m.hp > 0.0
	if parado:
		m.atlas_parado_t += dt
		var novas: int = mini(max_placas, int(m.atlas_parado_t / maxf(0.1, float(S.get("placas_tempo", 0.8)))))
		if novas > m.atlas_placas:
			m.atlas_placas = novas
			g.fx.ring(m.x, m.y + 14.0, 34.0 + 8.0 * novas, COL, 0.35, 4.0)
			g.fx.burst(m.x, m.y - 30.0, CIANO, 6, 90.0, 0.35, 2.5, -60.0)
	else:
		m.atlas_parado_t = 0.0
		m.atlas_placas = 0


# ---- Botão esquerdo: socos alternados de pedra, o terceiro é dos dois punhos
# e empurra forte. Avanço curto a cada soco, tanque que anda batendo.
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var terceiro: bool = m.combo == 2
	m.combo = (m.combo + 1) % 3
	m.combo_t = 1.2
	m.lock = S.get("recarga_final", 0.62) if terceiro else S.get("recarga", 0.46)
	m.lmv = 0.25
	m.cd["b"] = m.lock
	g.set_sp(m, ["atk3", "atk4"] if terceiro else ["atk1", "atk2"], m.lock)
	var r: float = S.get("raio_final", 92.0) if terceiro else S.get("raio", 78.0)
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": r,
		"arc": deg_to_rad(S.get("arco", 130.0)), "delay": 0.16 if terceiro else 0.12,
		"dmg": S.get("dano_final", 150.0) if terceiro else S.get("dano", 95.0),
		"kb": S.get("empurrao_final", 380.0) if terceiro else S.get("empurrao", 110.0),
		"col": CIANO if terceiro else COL, "fx": "quake" if terceiro else "slash",
		"snd": "brom_martelo_forte" if terceiro else "brom_martelo"})
	var adv: float = S.get("avanco", 200.0)
	m.kx += cos(m.f) * adv
	m.ky += sin(m.f) * adv
	g.sfx.play("brom_martelo_forte" if terceiro else "brom_martelo", 0.0, 0.75)
	g.fx.slash(m.x + cos(m.f) * 26.0, m.y - 10.0, m.f, r * 0.8, deg_to_rad(S.get("arco", 130.0)),
		CIANO if terceiro else COL, 0.22 if terceiro else 0.16)
	g.fx.ring(m.x + cos(m.f) * r * 0.7, m.y + sin(m.f) * r * 0.7 + 12.0, 30.0, COL, 0.3, 4.0)


# ---- Q: Órbita Celeste. A esfera gira e puxa quem está em volta para perto do
# Atlas, com dano e lentidão. Quem tenta fugir luta contra a gravidade dele.
static func q_orbita(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 9.0)
	m.lock = 0.55
	m.lmv = 0.35
	g.set_sp(m, ["q1", "q2", "q3"], 0.55)
	g.add_area({"o": m, "src": "q", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 190.0),
		"delay": S.get("atraso", 0.3), "dur": S.get("duracao", 1.6), "tick": S.get("tick", 0.4),
		"dmg": S.get("dano", 30.0), "pull": S.get("puxao", 300.0), "slow": S.get("lentidao", 0.8),
		"col": CEU, "fx": "zone", "snd": "blackhole"})
	g.fx.ring(m.x, m.y + 14.0, S.get("raio", 190.0), CIANO, 0.6, 5.0)
	g.fx.ring(m.x, m.y + 14.0, S.get("raio", 190.0) * 0.6, CEU, 0.8, 4.0)
	g.sfx.play("blackhole", -2.0, 0.8)


# ---- E: Pilares do Firmamento. Três pilares de pedra cinza sobem em arco na frente
# do mouse, barram passagem e tiro e têm vida própria: dá para derrubar.
static func e_pilares(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 12.0)
	m.lock = 0.5
	m.lmv = 0.2
	g.set_sp(m, ["e1", "e2", "e3"], 0.5)
	var t: Vector2 = g.cur(m, S.get("alcance", 240.0))
	var pa: float = m.f + PI * 0.5
	var n: int = int(S.get("blocos", 3))
	var espaco: float = S.get("espacamento", 52.0)
	for i in range(n):
		var k := float(i) - (n - 1) * 0.5
		var wx: float = t.x + cos(pa) * k * espaco
		var wy: float = t.y + sin(pa) * k * espaco
		g.walls.append({"x": wx, "y": wy, "r": S.get("raio_bloco", 26.0),
			"hp": S.get("vida_bloco", 320.0), "hp_max": S.get("vida_bloco", 320.0),
			"t": S.get("duracao", 6.0), "t_total": S.get("duracao", 6.0),
			"atlas_pilar": true, "dono_time": m.team})
		g.fx.ring(wx, wy + 12.0, 34.0, COL, 0.45, 5.0)
		g.fx.burst(wx, wy, COL, 10, 160.0, 0.45, 3.5, -220.0)
	g.sfx.play("wall", -2.0, 0.7)
	g.sfx.play("brom_terremoto", -6.0, 0.8)


# ---- R: Queda do Firmamento. Canaliza erguendo a esfera, atrai todo mundo
# para o centro da área e colapsa: dano pesado e atordoamento no fim.
static func r_firmamento(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = S.get("canalizacao", 0.9)
	m.lmv = 0.0
	m.armor = maxf(m.armor, S.get("canalizacao", 0.9))
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4"], S.get("canalizacao", 0.9))
	var t: Vector2 = g.cur(m, S.get("alcance", 300.0))
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 210.0),
		"delay": S.get("canalizacao", 0.9), "dur": S.get("duracao", 1.8), "tick": S.get("tick", 0.45),
		"dmg": S.get("dano", 35.0), "pull": S.get("puxao", 420.0), "slow": S.get("lentidao", 1.0),
		"end_dmg": S.get("dano_final", 260.0), "end_stun": S.get("atordoa_final", 1.1),
		"col": CEU, "fx": "zone", "snd": "blackhole", "firmamento": true})
	g.fx.ring(t.x, t.y + 14.0, S.get("raio", 210.0), CIANO, 0.9, 6.0)
	g.fx.banner("QUEDA DO FIRMAMENTO!", CIANO, 30, 1.6, 300.0)
	g.sfx.play("ultcast")
	g.sfx.play("blackhole", 0.0, 0.65)


# ---- Shift: Marcha do Colosso. Avança de ombro e punhos empurrando quem
# estiver no caminho, sem invulnerável: ele atravessa a briga, não some dela.
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var sp: float = S.get("velocidade", 520.0)
	m.dash = S.get("duracao", 0.32)
	m.steer = true
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	m.push_list = []
	g.add_area({"o": m, "src": "s", "k": "f", "x": m.x, "y": m.y, "a": a,
		"r": S.get("raio", 96.0), "arc": deg_to_rad(S.get("arco", 120.0)), "delay": 0.05,
		"dmg": S.get("dano", 70.0), "kb": S.get("empurrao", 460.0),
		"col": COL, "fx": "quake", "snd": "brom_avalanche"})
	g.fx.ring(m.x, m.y + 14.0, 52.0, COL, 0.4, 5.0)
	g.sfx.play("brom_avalanche", 0.0, 0.75)
