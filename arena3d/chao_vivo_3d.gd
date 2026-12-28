extends Node3D
# CHÃO DAS SKILLS QUE FICAM: a trilha dos dashes (Vorana, Nocthar) vira uma faixa só, no desenho da Marcha do Rei,
# e as áreas que duram ganham chão rachado com a beira roída. Substitui os círculos que o main.gd desenhava por cima.
# Só desenho: lê sim.areas, que o convidado da partida em rede também recebe. O dano continua nas áreas.
#
# Trilha: as áreas de um mesmo dash trazem o campo "trilha" com o mesmo nome. As outras entram sozinhas.
# Beira vermelha = área de inimigo.

const Rastro := preload("res://arena3d/anthares_rastro_3d.gd")
const CHAO := preload("res://shaders/vfx_chao.gdshader")
const PPM := 24.0
const PERIGO := Color(1.0, 0.16, 0.10)
const SOBE := 0.07
const PASSO := 0.36          # metros entre dois pontos da faixa

var _t := 0.0
var _trilhas := {}           # nome -> {no, pontos, nasce, dura, raio}
var _rastros_livres: Array = []
var _manchas: Array = []     # {no, mat, chave}
static var _quad: PlaneMesh


func atualizar(sim, mundo: Callable, dt: float) -> void:
	_t += dt
	var grupos := {}
	var usadas := 0
	var meu: int = sim.visao_time()
	for a in sim.na_tela(sim.areas):
		if not (a is Dictionary) or float(a.get("dur", 0.0)) <= 0.0 or str(a.get("k", "c")) != "c" or a.get("o") == null:
			continue
		var inimigo: bool = a["o"].team != meu
		if inimigo and not sim.ponto_visto_por(meu, float(a["x"]), float(a["y"])):
			continue
		if a.has("trilha"):
			var nome := str(a["trilha"])
			if not grupos.has(nome):
				grupos[nome] = []
			grupos[nome].append(a)
		elif not (a.get("aion_ult", false) or a.get("aion_bolha", false) or a.get("aion_lancas", false)) \
				and (float(a["t"]) >= float(a["delay"]) or not (inimigo or _tem_chao(a))):   # o aviso do inimigo é o vermelho do main.gd
			_mancha(usadas, a, mundo, inimigo)
			usadas += 1
	for i in range(usadas, _manchas.size()):
		(_manchas[i]["no"] as Node3D).visible = false
	for nome in grupos:
		if not _trilhas.has(nome) and grupos[nome].size() > 1:
			_abrir_trilha(nome, grupos[nome], mundo, grupos[nome][0]["o"].team != meu)
	for nome in _trilhas.keys():
		_andar_trilha(nome, grupos.has(nome))


# ------------------------------------------------------------------ trilha
func _abrir_trilha(nome: String, partes: Array, mundo: Callable, inimigo: bool) -> void:
	partes.sort_custom(func(a, b): return float(a["ordem"]) < float(b["ordem"]))
	var ini := Vector2(partes[0]["x"], partes[0]["y"])
	var fim := Vector2(partes[-1]["x"], partes[-1]["y"])
	var raio: float = partes[0]["r"]
	var dir := (fim - ini).normalized()
	ini -= dir * raio * 0.6
	fim += dir * raio * 0.6
	var espera: float = maxf(0.05, float(partes[-1]["delay"]))
	var n := maxi(2, ceili(ini.distance_to(fim) / PPM / PASSO))
	var pontos := []
	for i in n + 1:
		var k := float(i) / n
		var q := ini.lerp(fim, k)
		pontos.append([mundo.call(q.x, q.y), espera * k])
	var no: Rastro = _rastros_livres.pop_back() if not _rastros_livres.is_empty() else null
	if no == null:
		no = Rastro.new()
		add_child(no)
	no.limpar()
	var cor: Color = partes[0]["col"]
	cor.a = 1.0
	var nucleo := cor.lightened(0.6)
	if inimigo:
		cor = cor.lerp(PERIGO, 0.55)   # o miolo guarda a cor do herói, a beira das labaredas avisa o perigo
	no.baixa = float(partes[0].get("trilha_alto", 1.0))
	no.pintar(cor, nucleo)
	_trilhas[nome] = {"no": no, "pontos": pontos, "nasce": _t - float(partes[0]["t"]), "dura": float(partes[0]["dur"]), "raio": raio / PPM}


func _andar_trilha(nome: String, viva: bool) -> void:
	var c: Dictionary = _trilhas[nome]
	var no: Rastro = c["no"]
	var agora: float = _t - float(c["nasce"])
	var pontos: Array = c["pontos"]
	while not pontos.is_empty() and float(pontos[0][1]) <= agora:
		var q: Array = pontos.pop_front()
		no.atualizar(true, q[0], agora, c["raio"], c["dura"])
	no.atualizar(false, Vector3.ZERO, agora, c["raio"], c["dura"])
	if not viva or (pontos.is_empty() and not no.visible):
		no.limpar()
		_rastros_livres.append(no)
		_trilhas.erase(nome)


# ------------------------------------------------------------------ área que fica
# quem já tem desenho no chão (receita própria, eclipse do Nocthar) fica só com a beira
func _tem_chao(a: Dictionary) -> bool:
	return a.has("efx") or a.get("chao_proprio", false) or str(a["o"].cls) == "dk"


func _mancha(i: int, a: Dictionary, mundo: Callable, inimigo: bool) -> void:
	if i >= _manchas.size():
		if _quad == null:
			_quad = PlaneMesh.new()
			_quad.size = Vector2(2.0, 2.0)
		var novo := MeshInstance3D.new()
		novo.mesh = _quad
		novo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = CHAO
		var fixos := {"terra": 1.0, "entra": 0.0, "sai": 1.0}
		for campo in fixos:
			m.set_shader_parameter(campo, fixos[campo])
		novo.material_override = m
		add_child(novo)
		_manchas.append({"no": novo, "mat": m, "chave": ""})
	var c: Dictionary = _manchas[i]
	var no: MeshInstance3D = c["no"]
	var mat: ShaderMaterial = c["mat"]
	var raio: float = float(a["r"]) / PPM
	no.visible = true
	no.position = mundo.call(a["x"], a["y"]) + Vector3.UP * SOBE
	no.scale = Vector3(raio, 1.0, raio)
	var passou: float = float(a["t"]) - float(a["delay"])
	var vem := passou < 0.0       # ainda vai cair: a área aparece fraca e as rachaduras avançam até a beira
	var chave := "%d|%d|%d|%s|%s" % [int(a["x"]), int(a["y"]), int(a["r"]), inimigo, vem]
	if chave != c["chave"]:
		c["chave"] = chave
		var tem_chao := _tem_chao(a)
		var cor: Color = PERIGO if inimigo else a["col"]
		cor.a = 1.0
		mat.set_shader_parameter("cor", cor)
		mat.set_shader_parameter("nucleo", cor.lightened(0.55))
		mat.set_shader_parameter("raio_m", raio)
		mat.set_shader_parameter("aviso", 1.0 if vem else 0.0)
		mat.set_shader_parameter("abre", 1.0 if vem else 0.0)
		mat.set_shader_parameter("limite", 0.0 if vem else 1.0)
		mat.set_shader_parameter("idade", 0.0)
		mat.set_shader_parameter("miolo", 0.0 if tem_chao else 1.0)
		mat.set_shader_parameter("opacidade", 0.9 if inimigo or not tem_chao else 0.55)
	# acende em 0,15 s, esfria enquanto o tempo acaba e apaga no fim
	if vem:
		mat.set_shader_parameter("idade", clampf(float(a["t"]) / float(a["delay"]), 0.0, 0.98))
		mat.set_shader_parameter("quente", 1.0)
		return
	var resta := clampf(1.0 - passou / float(a["dur"]), 0.0, 1.0)
	mat.set_shader_parameter("quente", (0.45 + 0.55 * resta) * clampf(passou / 0.15, 0.0, 1.0))
