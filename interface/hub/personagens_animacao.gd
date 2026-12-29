extends RefCounted
# ANIMAÇÕES da galeria de personagens: quadros de cada herói (parado, correndo, skills, dano e
# queda) e o desenho no palco. Herói sem quadros próprios (Aion, Atlas, Daiken) mostra só a arte.

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")

# animações de cada herói: [quadros, duração em segundos]. As das skills são as mesmas sequências do jogo.
const ANIMS := {
	"war": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.9], "q": [["q1", "q2", "q3", "q4", "q5", "q6"], 0.75],
		"e": [["guard1", "guard2", "guard3", "guard4", "guard5"], 0.8], "r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.95], "s": [["dash1", "dash2", "dash3", "dash4", "dash5"], 0.45]},
	"arc": {"b": [["shot1", "shot2", "shot3", "shot4", "shot5", "shot2", "pierce2", "pierce3", "pierce3", "shot4", "shot5"], 1.5],
		"q": [["pierce1", "pierce2", "pierce3", "pierce4", "pierce5", "pierce6"], 0.75],
		"e": [["trap1", "trap2", "trap3", "trap4", "trap5"], 0.75], "r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 1.0],
		"s": [["roll1", "roll2", "roll3", "land", "land2"], 0.65]},
	"mag": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.5], "q": [["q1", "q2", "q3", "q4", "q5"], 0.6], "e": [["wall1", "wall2", "wall3", "wall4"], 0.5],
		"r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.9], "s": [["blink1", "blink2", "blink3", "blink4"], 0.4]},
	"dk": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.5], "q": [["q1", "q2", "q3", "q4", "q5", "q6"], 0.6], "e": [["step1", "step2", "step3", "step4", "step5"], 0.6],
		"r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.9], "s": [["mist1", "mist2", "mist3", "mist4", "mist5"], 0.5]},
	"brom": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5"], 0.8], "q": [["q1", "q2", "q3", "q4", "q5"], 0.7],
		"e": [["roar1", "roar2", "roar3", "roar4"], 0.7], "r": [["ult1", "ult2", "ult3", "ult4", "ult5"], 0.9], "s": [["dash1", "dash2", "dash3", "dash4"], 0.45]},
	"ves": {"b": [["atk_s0", "atk_s1", "atk_s2", "atk_s3", "atk_s1", "atk_s2", "atk_s1"], 0.8], "q": [["atk_s1", "atk_s2", "atk_s2", "atk_s3"], 0.4],
		"e": [["atk_s0", "atk_s0"], 0.3], "r": [["atk_f0", "atk_f2", "atk_s1", "atk_s2", "atk_b1", "atk_b2"], 0.9], "s": [["run_s1", "run_s1"], 0.3]},
	# Aion provisório: arte da seleção em todas as animações até o modelo 3D entrar
	"aion": {"b": [["selecao"], 0.5], "q": [["selecao"], 0.5], "e": [["selecao"], 0.5],
		"r": [["selecao"], 0.9], "s": [["selecao"], 0.4]},
	# Atlas: modelo 3D procedural na partida, galeria usa a arte da selecao
	"atlas": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.4], "s": [["selecao"], 0.5]},
	# Daiken: modelo 3D na partida, galeria usa a arte da selecao
	"daiken": {"b": [["selecao"], 0.5], "q": [["selecao"], 0.7], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.1], "s": [["selecao"], 0.4]},
	# Vorana: modelo 3D na partida, galeria usa a arte da selecao
	"vorana": {"b": [["selecao"], 0.5], "q": [["selecao"], 0.7], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.1], "s": [["selecao"], 0.4]},
	"aurelia": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.7], "r": [["selecao"], 0.9], "s": [["selecao"], 0.4]},
	"gravion": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.8], "r": [["selecao"], 1.6], "s": [["selecao"], 0.5]},
	"sirius": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.9], "r": [["selecao"], 1.4], "s": [["selecao"], 0.5]},
	"tekton": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.9], "r": [["selecao"], 1.4], "s": [["selecao"], 0.5]},
	"anthares": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.8], "r": [["selecao"], 1.6], "s": [["selecao"], 0.5]},
	"solenne": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.7], "e": [["selecao"], 0.6], "r": [["selecao"], 1.5], "s": [["selecao"], 0.5]},
	# Mori: modelo 3D na partida, galeria usa a arte da selecao
	"mori": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.2], "s": [["selecao"], 0.5]},
}
const HURT := {}   # sequência de dano própria (sem entrada, usa o "hurt" do herois.gd)
const FALL := {}   # sequência de queda própria (sem entrada, usa o "down" do herois.gd)
const AUTO_ORDER := ["idle", "run", "b", "q", "e", "r", "s"]


static func pick_anim(g, a: String) -> void:
	g.gal_anim = a
	g.gal_t = 0.0
	g.gal_auto_i = 0


static func update(g, dt: float) -> void:
	g.gal_t += dt
	g.gal_pop += dt
	if g.gal_anim == "auto":
		var k: String = AUTO_ORDER[g.gal_auto_i % AUTO_ORDER.size()]
		if g.gal_t >= anim_len(g, g.gal_cls, k) + 0.5:
			g.gal_t = 0.0
			g.gal_auto_i += 1


# quadros e duração de uma animação
static func anim_of(g, cls: String, a: String) -> Array:
	var fr: Dictionary = g.FR[cls]
	match a:
		"idle":
			var idl = fr["idle"]
			return [idl if idl is Array else [idl], (0.25 * idl.size()) if idl is Array else 1.2]
		"run":
			var rn: Array = fr["run"]
			return [rn, rn.size() / float(fr.get("run_fps", 10.0))]
		"hurt":
			var st = fr["stun"]
			var hs: Array = HURT.get(cls, fr.get("hurt", st if st is Array else [st]))
			return [hs, maxf(0.6, hs.size() * 0.2)]
		"down":
			var dn = fr["down"]
			var ds: Array = FALL.get(cls, dn if dn is Array else [dn])
			return [ds, maxf(0.8, ds.size() * 0.25)]
	return ANIMS[cls].get(a, [[fr["idle"] if not fr["idle"] is Array else fr["idle"][0]], 1.0])


static func anim_len(g, cls: String, a: String) -> float:
	var an := anim_of(g, cls, a)
	return float(an[1]) * (2.0 if a in ["idle", "run"] else 1.0)


static func current_anim(g) -> String:
	if g.gal_anim == "auto":
		return AUTO_ORDER[g.gal_auto_i % AUTO_ORDER.size()]
	return g.gal_anim


# quadro atual: a animação toca e, nas skills, segura o último quadro um pouco antes de repetir
static func current_frame(g) -> String:
	var a := current_anim(g)
	var an := anim_of(g, g.gal_cls, a)
	var frames: Array = an[0]
	var dur: float = an[1]
	var t: float = g.gal_t
	if a in ["idle", "run"]:
		t = fmod(t, dur)
	elif g.gal_anim != "auto":
		t = fmod(t, dur + 0.6)
	var k := clampi(int(t / dur * frames.size()), 0, frames.size() - 1)
	return frames[k]


# quadros com efeitos grandes (magias do Thalion, por exemplo) encolhem para caber no palco;
# a escala é a mesma para todos os quadros da animação, então o herói não "pula" de tamanho
static func fit_scale(g, cls: String, a: String) -> float:
	var key := cls + ":" + a
	if g.gal_fit.has(key):
		return g.gal_fit[key]
	var k := 1.0
	for nm in anim_of(g, cls, a)[0]:
		var tex: Texture2D = g.get_tex(cls, nm)
		if tex == null:
			continue
		var sz: Vector2 = tex.get_size() * (172.0 / g.sprite_ref(cls, nm))
		k = minf(k, minf(330.0 / sz.x, 200.0 / sz.y))
	g.gal_fit[key] = k
	return k


# o herói tem quadros de verdade (e não só a arte da seleção repetida)?
static func tem_quadros(cls: String) -> bool:
	return ANIMS.has(cls) and ANIMS[cls]["b"][0][0] != "selecao"


# desenha o quadro atual com os pés em "pe"
static func desenhar(g, cls: String, pe: Vector2, altura: float) -> void:
	var a := current_anim(g)
	var cor: Color = UI.CLS_COL.get(cls, E.OURO)
	var dx := 0.0
	if a in ["b", "q", "e", "r", "s"]:
		var an := anim_of(g, cls, a)
		var p := clampf(fmod(g.gal_t, float(an[1]) + 0.6) / float(an[1]), 0.0, 1.0)
		var luz := sin(p * PI)
		g.draw_circle(pe - Vector2(0, altura * 0.45), 80.0 + 40.0 * luz, Color(cor, 0.10 * luz))
		if a == "s":
			dx = luz * 26.0
	g.draw_spr(cls, current_frame(g), pe.x + dx, pe.y, altura * fit_scale(g, cls, a), false, Color.WHITE)
