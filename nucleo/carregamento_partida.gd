extends RefCounted
# CARREGAMENTO DA PARTIDA (tela versus): lista de etapas REAIS que este PC faz antes do round 1.
# Progresso = etapas concluídas / total. Nunca percentual inventado (mesma regra do loading da Ascensão).
#
# Etapas:
#   - "mapa": a arena (load_arena) já foi lida pelo begin()/h_start antes desta tela abrir: começa feita.
#   - "heroi": para cada herói da partida, carrega um pedaço dos quadros (assets/<classe>/*.png), a
#     arte da seleção e a splash. Cada passo do jogo faz UMA etapa, então a tela anda enquanto carrega.
# Se a imagem já estava na memória (segunda partida), a etapa termina na hora: o progresso continua real.

const POR_ETAPA := 6     # quantos PNGs cada etapa carrega

var etapas: Array = []   # [{tipo, cls, arquivos}]
var feitas := 0
var por_heroi := {}      # cls -> [feitas, total]


func montar(g, herois: Array) -> void:
	etapas = [{"tipo": "mapa", "cls": "", "arquivos": []}]
	feitas = 1
	por_heroi = {}
	var vistos := {}
	for cls in herois:
		if vistos.has(cls) or not g.FR.has(cls):
			continue
		vistos[cls] = true
		var nomes: Array = []
		for chave in g.FR[cls]:
			var v = g.FR[cls][chave]
			if v is Array:
				for n in v:
					if not str(n) in nomes:
						nomes.append(str(n))
			elif v is String and not str(v) in nomes:
				nomes.append(str(v))
		var arquivos: Array = []
		for n in nomes:
			arquivos.append(["quadro", n])
		arquivos.append(["arte", "res://assets/%s/selecao.png" % cls])
		arquivos.append(["arte", "res://assets/%s/splash_rework.jpg" % cls])
		var total := 0
		var i := 0
		while i < arquivos.size():
			etapas.append({"tipo": "heroi", "cls": cls, "arquivos": arquivos.slice(i, i + POR_ETAPA)})
			total += 1
			i += POR_ETAPA
		por_heroi[cls] = [0, total]


## Faz a próxima etapa. Devolve true quando tudo terminou.
func passo(g) -> bool:
	if feitas >= etapas.size():
		return true
	var e: Dictionary = etapas[feitas]
	if e["tipo"] == "heroi":
		for a in e["arquivos"]:
			if a[0] == "quadro":
				g.get_tex(e["cls"], a[1])
			elif ResourceLoader.exists(a[1]):
				g.load_png(a[1])
		por_heroi[e["cls"]][0] += 1
	feitas += 1
	return feitas >= etapas.size()


func fracao() -> float:
	return float(feitas) / float(maxi(1, etapas.size()))


func pronto() -> bool:
	return feitas >= etapas.size()


## Fração das etapas de um herói (cartão de bot na partida contra bots: o herói dele carrega neste PC).
func fracao_heroi(cls: String) -> float:
	var p: Array = por_heroi.get(cls, [0, 0])
	return 1.0 if int(p[1]) == 0 else float(p[0]) / float(p[1])
