extends RefCounted
# SELEÇÃO DE HERÓIS DA SALA (draft dos modos em equipe 1x1 e 3x3): a REGRA, sem desenho.
#
# SERVIDOR MANDA: só o anfitrião cria e muda este objeto. O convidado manda só a intenção
# ("quero olhar este herói", "quero confirmar este herói") e recebe de volta o estado já decidido.
#
# REGRA DE NÃO REPETIR: dentro do mesmo time, um herói CONFIRMADO por um jogador fica bloqueado
# para os aliados dele. Olhar (passar o mouse / clicar uma vez) não bloqueia ninguém.
# Dois aliados confirmando o mesmo herói "ao mesmo tempo": o anfitrião processa os pedidos um
# depois do outro, na ordem em que chegaram. O primeiro confirma; o segundo recebe o erro
# "repetido" (o net.gd manda um aviso só para ele) e continua escolhendo.
# Times diferentes podem ter o mesmo herói (como no 1x1 de sempre).
#
# Onde mudar: tempo da seleção em data/selecao_layout.json -> "regras" -> "tempo_s".
# Testes: ferramentas/testes/teste_selecao_herois.gd.

const ESCOLHENDO := "escolhendo"
const CONFIRMADO := "confirmado"

var herois: Array = []        # heróis que existem e podem ser escolhidos (g.ORDER)
var jogadores := {}           # id -> {n, team, icone, moldura, adorno, lv, cls, estado, bot}
var ordem: Array = []         # ids na ordem da sala
var tempo := 30.0             # segundos que faltam
var tempo_total := 30.0
var fechada := false
var versao := 0               # sobe a cada mudança (o convidado ignora estado velho)


## Começa a seleção. lista = [{id, n, team, icone, moldura, adorno, lv, cls, bot}] (cls = herói que ele já olhava na sala).
func iniciar(lista: Array, herois_validos: Array, segundos: float) -> void:
	herois = herois_validos.duplicate()
	jogadores = {}
	ordem = []
	tempo = maxf(5.0, segundos)
	tempo_total = tempo
	fechada = false
	versao = 0
	for e in lista:
		var id := int(e.get("id", 0))
		var cls := str(e.get("cls", ""))
		if not cls in herois:
			cls = ""
		jogadores[id] = {"n": str(e.get("n", "Jogador")), "guild": str(e.get("guild", "")), "team": int(e.get("team", 0)), "icone": str(e.get("icone", "")),
			"moldura": str(e.get("moldura", "")), "adorno": str(e.get("adorno", "")),
			"lv": int(e.get("lv", 1)), "cls": cls, "estado": ESCOLHENDO, "bot": bool(e.get("bot", false)), "vaga": int(e.get("vaga", -1))}
		ordem.append(id)
	_mudou()


func _mudou() -> void:
	versao += 1


## Heróis confirmados pelo time (bloqueados para os outros do mesmo time).
func bloqueados(team: int, menos_id: int = -1) -> Array:
	var out: Array = []
	for id in ordem:
		var j: Dictionary = jogadores[id]
		if id != menos_id and int(j["team"]) == team and j["estado"] == CONFIRMADO and str(j["cls"]) != "":
			out.append(str(j["cls"]))
	return out


## Pedido de olhar um herói. Devolve "" (aceito) ou o código do erro.
func olhar(id: int, cls) -> String:
	var erro := _conferir(id, cls)
	if erro != "":
		return erro
	jogadores[id]["cls"] = str(cls)
	_mudou()
	return ""


## Pedido de confirmar. cls vazio = confirma o que está olhando. Devolve "" ou o código do erro.
func confirmar(id: int, cls = null) -> String:
	if cls == null or (typeof(cls) == TYPE_STRING and cls == ""):
		cls = jogadores.get(id, {}).get("cls", "")
	var erro := _conferir(id, cls)
	if erro != "":
		return erro
	jogadores[id]["cls"] = str(cls)
	jogadores[id]["estado"] = CONFIRMADO
	_mudou()
	return ""


func _conferir(id: int, cls) -> String:
	if fechada:
		return "fechada"
	if not jogadores.has(id):
		return "jogador"
	if typeof(cls) != TYPE_STRING or not str(cls) in herois:
		return "heroi_invalido"
	var j: Dictionary = jogadores[id]
	if j["estado"] == CONFIRMADO:
		return "ja_confirmado"
	if str(cls) in bloqueados(int(j["team"]), id):
		return "repetido"
	return ""


## Herói livre para id: o que ele olha (se ninguém do time confirmou) ou o 1º livre da lista.
func livre_para(id: int) -> String:
	var j: Dictionary = jogadores[id]
	var bl := bloqueados(int(j["team"]), id)
	if str(j["cls"]) != "" and not str(j["cls"]) in bl:
		return str(j["cls"])
	for h in herois:
		if not h in bl:
			return h
	return str(herois[0]) if not herois.is_empty() else ""


## Passo do relógio (anfitrião). Devolve true quando a seleção acabou (todos confirmados ou tempo zerou).
func passo(dt: float) -> bool:
	if fechada:
		return true
	tempo = maxf(0.0, tempo - dt)
	if tempo <= 0.0 or todos_confirmados():
		fechar()
		return true
	return false


func todos_confirmados() -> bool:
	for id in ordem:
		if not jogadores[id]["bot"] and jogadores[id]["estado"] != CONFIRMADO:
			return false
	return true


## Fecha: quem não confirmou leva o que olhava (se estiver livre) ou o primeiro livre.
## Bots escolhem por último, sempre um herói que o time ainda não tem.
func fechar() -> void:
	for passo_bots in [false, true]:
		for id in ordem:
			var j: Dictionary = jogadores[id]
			if bool(j["bot"]) != passo_bots or j["estado"] == CONFIRMADO:
				continue
			if passo_bots:
				j["cls"] = _sorteio_livre(id)
			else:
				j["cls"] = livre_para(id)
			j["estado"] = CONFIRMADO
	fechada = true
	_mudou()


func _sorteio_livre(id: int) -> String:
	var bl := bloqueados(int(jogadores[id]["team"]), id)
	var livres: Array = herois.filter(func(h): return not h in bl)
	if livres.is_empty():
		livres = herois.duplicate()
	if livres.is_empty():
		return ""
	var usados: Array = []
	for outro in ordem:
		if outro != id and jogadores[outro]["estado"] == CONFIRMADO:
			usados.append(jogadores[outro]["cls"])
	var melhores: Array = []
	var menor := usados.size() + 1
	for h in livres:
		var total := usados.count(h)
		if total < menor:
			menor = total
			melhores = [h]
		elif total == menor:
			melhores.append(h)
	return str(melhores.pick_random())


## Estado que vai para um jogador do time `team`: só o próprio time aparece com detalhes
## (o inimigo não vê o que você escolhe). Do outro time vai só o resumo da coluna de
## inimigos: nome, nível, bot e se já confirmou, nunca o herói. -1 = tudo (anfitrião local / teste).
func publico(team: int) -> Dictionary:
	var lista: Array = []
	var resumo_inimigos: Array = []
	for id in ordem:
		var j: Dictionary = jogadores[id]
		if team >= 0 and int(j["team"]) != team:
			resumo_inimigos.append({"n": j["n"], "guild": j["guild"], "lv": j["lv"], "estado": j["estado"], "bot": j["bot"]})
			continue
		lista.append({"id": id, "n": j["n"], "guild": j["guild"], "team": j["team"], "icone": j["icone"], "moldura": j.get("moldura", ""), "adorno": j.get("adorno", ""), "lv": j["lv"],
			"cls": j["cls"], "estado": j["estado"], "bot": j["bot"]})
	return {"v": versao, "tempo": tempo, "total": tempo_total, "fechada": fechada, "jogadores": lista,
		"inimigos": resumo_inimigos.size(), "inimigos_resumo": resumo_inimigos,
		"bloqueados": bloqueados(team) if team >= 0 else []}


## Resultado final: id -> herói (para montar o roster da partida).
func escolhas() -> Dictionary:
	var out := {}
	for id in ordem:
		out[id] = str(jogadores[id]["cls"])
	return out
