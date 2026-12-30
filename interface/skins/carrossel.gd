extends RefCounted

const VIS := preload("res://interface/visual_selecao.gd")
const SK := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const SPL := preload("res://interface/splash.gd")
const VISIVEIS := 4
const PASSO := 124.0
var opcoes: Array[Dictionary] = []
var indice := 0
var inicio := 0
var pendentes := {}
var visiveis := {}
var janela := -1
var ultimo := -1

func abrir(g, cls: String) -> void:
	var perfil: Dictionary = g.prof if g.prof is Dictionary else {}
	var equipada := SK.equipada(cls, perfil)
	janela = -1
	opcoes.clear()
	visiveis.clear()
	indice = 0
	inicio = 0
	for id in [""] + SK.ids(cls):
		var dados := SK.dados(cls, id)
		var item := str(dados.get("item", "skin_" + cls + "_" + str(id)))
		var livre: bool = id == "" or id == equipada or COL.possui(perfil, item)
		var caminho := "res://assets/%s/cena.webp" % cls if id == "" else SPL.caminho_arte_rework(g, cls, id)
		if not ResourceLoader.exists(caminho):
			caminho = SPL.caminho_arte_rework(g, cls, "original")
		if id == equipada:
			indice = opcoes.size()
		var foco := VIS.foco(cls) if id == "" else Vector2(0.5, 0.25)
		if cls == "war" and id == "alpha":
			foco = Vector2(0.53, 0.13)
		opcoes.append({"id": id, "nome": dados.get("nome", "Original"),
			"livre": livre, "arte": null, "caminho": caminho, "foco": foco})
	centralizar()
	atualizar_artes()

# A fila da Godot mantém o cache de recursos. Liberar referências fora da janela.
func atualizar_artes() -> void:
	if inicio != janela or ultimo != indice:
		ultimo = indice
		janela = inicio
		var novos := {indice: true}
		for i in range(inicio, mini(inicio + VISIVEIS, opcoes.size())):
			novos[i] = true
		for i in visiveis:
			if not novos.has(i):
				opcoes[i].arte = null
		visiveis = novos
		for i in visiveis:
			var path: String = opcoes[i].caminho
			if opcoes[i].arte == null and not pendentes.has(path) and ResourceLoader.exists(path):
				if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
					pendentes[path] = true
	if pendentes.is_empty():
		return
	for path in pendentes.keys():
		var estado := ResourceLoader.load_threaded_get_status(path)
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		pendentes.erase(path)
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			var tex := ResourceLoader.load_threaded_get(path) as Texture2D
			for i in visiveis:
				if opcoes[i].caminho == path:
					opcoes[i].arte = tex

func centralizar() -> void:
	inicio = clampi(indice - 1, 0, maxi(0, opcoes.size() - VISIVEIS))

func rolar(d: int) -> void:
	inicio = clampi(inicio + d, 0, maxi(0, opcoes.size() - VISIVEIS))

func mover(d: int) -> void:
	var i := indice + d
	while i >= 0 and i < opcoes.size():
		if opcoes[i].livre:
			indice = i
			centralizar()
			return
		i += d

func cartao(i: int) -> Rect2:
	var n := mini(VISIVEIS, opcoes.size())
	return Rect2(480 - n * PASSO / 2 + (i - inicio) * PASSO + 5, 384, 114, 72)

func seta(d: int) -> Rect2:
	return Rect2(466 + d * 263, 400, 28, 40)

func clicar(p: Vector2) -> void:
	if opcoes.size() > VISIVEIS:
		for d in [-1, 1]:
			if seta(d).has_point(p):
				rolar(d)
				return
	for i in range(inicio, mini(inicio + VISIVEIS, opcoes.size())):
		if cartao(i).has_point(p) and opcoes[i].livre:
			indice = i
			return
