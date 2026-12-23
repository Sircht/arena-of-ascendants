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
func reservar(dono: Object, src: String, tempo: float) -> bool:
	var chave := "%s:%s" % [dono.get_instance_id(), src]
	if _ultimo.get(chave, -INF) == tempo:
		return false
	_ultimo[chave] = tempo
	return true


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


static func pele(classe: String, src: String) -> String:
	if classe == "dk" and src == "q":
		return "dk_q"
	if classe == "vorana" and src == "q":
		return "vorana_q"
	return classe if classe in ["arc", "mag", "dk", "war", "ves", "aion", "atlas", "vorana"] else "atlas"


# Guardamos só o estado visual, não o lutador ou a lista de acertos.
static func amostra(p: Dictionary) -> Dictionary:
	return {"id": p["id"], "x": p["x"], "y": p["y"], "vx": p["vx"], "vy": p["vy"],
		"r": p["r"], "tam_carta": p.get("tam_carta", 1.0), "src": p.get("src", ""), "pele": p.get("pele", "atlas"),
		"time": p.get("time", -1), "dist": p.get("dist", 0.0), "rng": p.get("rng", 0.0)}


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
	# Pivô da arte: corpo, não centro do rastro.
	canvas.draw_set_transform_matrix(base * Transform2D(dir.angle() if dir.length_squared() > 0.001 else 0.0, pos))
	canvas.draw_texture_rect_region(tex, Rect2(-tam * Vector2(0.72, 0.5), tam), Rect2(Vector2(cel.x * frame, 0), cel))
	canvas.draw_set_transform_matrix(base)
