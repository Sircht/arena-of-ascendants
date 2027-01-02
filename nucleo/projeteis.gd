extends RefCounted
# Registro único do disparo e apresentação. Não simula dano nem cria nós/VFX extras.
# O id do anfitrião nunca é reutilizado; o snapshot e a apresentação usam o mesmo id.
var _ultimo: Dictionary = {}
var _ativos: Dictionary = {}
var _dissolvendo: Dictionary = {}
var _encerrados: Dictionary = {}
var _texturas: Dictionary = {}

# Reservar antes de tocar mão, contador, animação ou lista. gtime avança só no
# passo autoritativo. A chave por lutador/skill permite tiros de jogadores distintos.

func reservar(dono, src: String, tempo: float, quantidade: int = 1) -> bool:
	var chave := str(dono.get_instance_id()) + ":" + src
	var reg: Array = _ultimo.get(chave, [-1.0, 0])
	if float(reg[0]) == tempo and int(reg[1]) >= maxi(1, quantidade):
		return false
	_ultimo[chave] = [tempo, (int(reg[1]) + 1) if float(reg[0]) == tempo else 1]
	return true

func angulos(quantidade: int, espalhamento_graus: float) -> Array:
	var q := maxi(1, quantidade)
	if q == 1:
		return [0.0]
	var total := deg_to_rad(maxf(0.0, espalhamento_graus))
	var saida: Array = []
	for i in q:
		saida.append(-total * 0.5 + total * float(i) / float(q - 1))
	return saida
func limpar() -> void:
	_ultimo.clear()
	_ativos.clear()
	_dissolvendo.clear()
	_encerrados.clear()


# Snapshots são listas completas. Um id encerrado não pode reaparecer no round.
func unicos(lista: Array) -> Array:
	var ids := {}
	var saida: Array = []
	for p in lista:
		if not p is Dictionary or not p.has("id"):
			continue
		var id := int(p["id"])
		if id <= 0 or ids.has(id) or _encerrados.has(id):
			continue
		ids[id] = true
		saida.append(p)
	return saida


# "gravion", "anthares", "solenne", "tekton" e "sirius" não têm folha 2D: os deles são 3D (arena3d/gravion_laminas_3d.gd,
# anthares_3d.gd, solenne_3d.gd, tekton_obeliscos_3d.gd e sirius_3d.gd)
static func pele(classe: String, src: String) -> String:
	if src == "dojo":
		return "treino"   # tiro dos dummies do Dojo
	if classe == "dk" and src == "q":
		return "dk_q"
	if classe == "vorana" and src == "q":
		return "vorana_q"
	if classe == "aion" and src in ["q", "e"]:
		return "aion_" + src   # Q: lua do tempo do Tecelão. E: espada-ponteiro arremessada
	return classe if classe in ["arc", "mag", "dk", "war", "ves", "aion", "atlas", "vorana", "gravion", "anthares", "solenne", "tekton", "sirius"] else "atlas"


# Guardamos só o estado visual e de quem é, não a lista de acertos.
static func amostra(p: Dictionary) -> Dictionary:
	return {"id": p["id"], "x": p["x"], "y": p["y"], "vx": p["vx"], "vy": p["vy"],
		"r": p["r"], "tam_carta": p.get("tam_carta", 1.0), "src": p.get("src", ""), "pele": p.get("pele", "atlas"),
		"time": p.get("time", -1), "dono": p.get("o"), "dist": p.get("dist", 0.0), "rng": p.get("rng", 0.0)}


func encerrar(p: Dictionary) -> void:
	var id := int(p["id"])
	if _encerrados.has(id):
		return
	_encerrados[id] = true
	_ativos.erase(id)
	var v := amostra(p)
	v["idade"] = 0.0
	_dissolvendo[id] = v


func atualizar(lista: Array, dt: float, duracao: float) -> void:
	for id in _dissolvendo.keys():
		var v: Dictionary = _dissolvendo[id]
		v["idade"] += dt
		if float(v["idade"]) >= duracao:
			_dissolvendo.erase(id)
	var novos := {}
	for p in unicos(lista):
		var id := int(p["id"])
		novos[id] = amostra(p)
		# Parado pelo Aion: conserva a última orientação.
		if Vector2(p["vx"], p["vy"]).length_squared() < 0.001 and _ativos.has(id):
			novos[id]["vx"] = _ativos[id]["vx"]
			novos[id]["vy"] = _ativos[id]["vy"]
	for id in _ativos.keys():
		if not novos.has(id):
			encerrar(_ativos[id])
	_ativos = novos


# Exatamente uma amostra por id: estado voando OU em erosão, nunca os dois.
func visuais() -> Array:
	return _ativos.values() + _dissolvendo.values()


func textura(pele_id: String, aliado: bool) -> Texture2D:
	var chave := pele_id + ("_aliado" if aliado else "_inimigo")
	if not _texturas.has(chave):
		var caminho := "res://assets/vfx/projeteis/" + chave + ".png"
		_texturas[chave] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _texturas[chave]


# Quanto a arte cresce ou encolhe pelo raio do tiro. O raio do herói tem piso e teto para a arte
# não destoar; o aumento das cartas de tamanho entra inteiro por cima, igual ao que o acerto cresce.
static func escala_do_raio(p: Dictionary) -> float:
	var carta := maxf(0.1, float(p.get("tam_carta", 1.0)))
	return clampf(sqrt(maxf(0.01, float(p["r"]) / carta / 8.0)), 0.85, 1.18) * carta


# O rastro da Ember nasce no dedo. Mesmo à queima-roupa, a erosão conserva
# a extensão alcançada pelo disparo, sem esticar a cauda sobre a heroína.
static func escala_rastro_ember(dist: float, largura_px: float) -> Vector2:
	var t := clampf(dist / maxf(1.0, largura_px * 0.65), 0.0, 1.0)
	return Vector2(lerpf(0.2, 1.0, t), lerpf(0.5, 1.0, smoothstep(0.0, 0.45, t)))


# Atlas horizontal: 4 estágios de voo e 4 de erosão. Uma chamada de desenho
# (núcleo + rastro + contorno de equipe na mesma imagem). Sem fade de alpha global.
func desenhar(canvas: CanvasItem, p: Dictionary, pos: Vector2, dir: Vector2, escala: float, aliado: bool, cfg: Dictionary, base := Transform2D.IDENTITY) -> void:
	var tex := textura(str(p["pele"]), aliado)
	if tex == null:
		return
	var visual: Dictionary = cfg.get("visual", {})
	var peles: Dictionary = visual.get("larguras_px", {})
	var largura := float(peles.get(p["pele"], 52.0)) * escala
	largura *= escala_do_raio(p)
	var frame := int(float(p["dist"]) / 9.0) % 4
	if p.has("idade"):
		frame = 4 + clampi(int(float(p["idade"]) / float(visual.get("dissipacao_s", 0.18)) * 4.0), 0, 3)
	var cel := Vector2(tex.get_width() / 8.0, tex.get_height())
	var tam := Vector2(largura, largura * cel.y / cel.x)
	if p["pele"] == "vorana":
		tam *= escala_rastro_ember(float(p["dist"]), largura / maxf(escala, 0.001))
	# Pivô da arte: corpo, não centro do rastro.
	canvas.draw_set_transform_matrix(base * Transform2D(dir.angle() if dir.length_squared() > 0.001 else 0.0, pos))
	canvas.draw_texture_rect_region(tex, Rect2(-tam * Vector2(0.72, 0.5), tam), Rect2(Vector2(cel.x * frame, 0), cel))
	canvas.draw_set_transform_matrix(base)
