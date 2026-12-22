extends RefCounted
# CONTADOR DO CARREGAMENTO DA PARTIDA: a única fonte do progresso da tela de loading.
# Progresso = tarefas terminadas / total de tarefas. Nunca tempo estimado nem percentual inventado.
#
# Cada tarefa é {tipo, cls}. Os tipos e o texto de cada um ficam em data/textos_versus.json ("etapa_<tipo>"):
#   mapa       arena construída
#   simulacao  regras, contas e telas da partida prontas
#   audio      sons que tocam na luta
#   heroi      corpo, texturas e animações de um lutador na memória
#   skill      uma skill de um lutador já desenhada uma vez (arena3d/preaquecimento.gd)
#   cenario    um pedaço do mapa já desenhado uma vez
#   rede       vaga confirmada e posições de nascimento conferidas
# Quem marca as tarefas prontas é arena3d/jogo_base.gd, na hora em que cada uma termina.

const SKILLS := ["b", "q", "e", "s", "r"]
const PARTES_MAPA := 12    # o mapa é desenhado por partes atrás do loading

var etapas: Array = []    # [{tipo, cls, feita}]
var feitas := 0


## Partida na cena 3D: `herois` = um item por lutador (repetido conta de novo: é outro corpo).
func montar_3d(herois: Array) -> void:
	etapas = []
	feitas = 0
	_somar("mapa")
	for i in PARTES_MAPA:
		_somar("cenario")
	_somar("simulacao")
	_somar("audio")
	for cls in herois:
		_somar("heroi", cls)
	for cls in herois:
		for i in SKILLS.size():
			_somar("skill", cls)
	_somar("rede")


## Simulação sem cena 3D (suíte de testes): só a arte de cada herói, uma tarefa por passo.
func montar(_g, herois: Array) -> void:
	etapas = []
	feitas = 0
	_somar("mapa")
	concluir("mapa")
	for cls in herois:
		_somar("heroi", cls)


func _somar(tipo: String, cls := "") -> void:
	etapas.append({"tipo": tipo, "cls": cls, "feita": false})


## Marca `n` tarefas desse tipo (e desse herói, se informado) como terminadas.
func concluir(tipo: String, cls := "", n := 1) -> void:
	for e in etapas:
		if n <= 0:
			return
		if e["feita"] or e["tipo"] != tipo or (cls != "" and e["cls"] != cls):
			continue
		e["feita"] = true
		feitas += 1
		n -= 1


## Tira da conta as tarefas desse tipo que não vão mais ser feitas (não finge que foram).
func dispensar(tipo: String) -> void:
	etapas = etapas.filter(func(e): return e["feita"] or e["tipo"] != tipo)


## Faz a próxima tarefa que não depende da cena 3D. Devolve true quando tudo terminou.
func passo(g) -> bool:
	for e in etapas:
		if e["feita"] or e["tipo"] != "heroi":
			continue
		g.load_png("res://assets/%s/selecao.png" % e["cls"])
		concluir("heroi", e["cls"])
		break
	return pronto()


## Tipo da primeira tarefa que ainda falta ("" quando acabou): a tela escreve o texto dela.
func etapa_atual() -> String:
	for e in etapas:
		if not e["feita"]:
			return e["tipo"]
	return ""


func fracao() -> float:
	return float(feitas) / float(maxi(1, etapas.size()))


func pronto() -> bool:
	return feitas >= etapas.size()


## Fração das tarefas de um herói (corpo e skills dele neste PC).
func fracao_heroi(cls: String) -> float:
	var dele := etapas.filter(func(e): return e["cls"] == cls)
	return 1.0 if dele.is_empty() else float(dele.filter(func(e): return e["feita"]).size()) / float(dele.size())
