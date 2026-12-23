extends RefCounted
## Telemetria de balance por herói (modular, sem rede e sem identidade).
##
## O boletim pós-partida (nucleo/pos_partida.gd) já soma dano causado/
## recebido, mortes, cura, absorção e tempo morto de TODOS os lutadores.
## Este módulo só acrescenta o que faltava para balance — usos de skill,
## cartas escolhidas e dano por fonte — e monta, no fim da partida, um
## evento `balance_heroi` por lutador. Nada é enviado por golpe: o envio
## é um lote pequeno no finish_match (ver nucleo/telemetria.gd), só do
## host/solo, para a mesma partida não ser contada uma vez por cliente.
## Privacidade: nunca entra nome, id de conta ou id do lutador no evento;
## só herói, se é bot e números agregados da partida.

const MAX_LUTADORES := 16
const MAX_CHAVES := 32
const MAX_TEXTO := 48
const MAX_NUMERO := 1000000.0

var _skills: Dictionary = {}  # id do lutador -> {skill: usos}
var _cartas: Dictionary = {}  # id do lutador -> {carta: escolhas}
var _dano_fonte: Dictionary = {}  # id do lutador -> {fonte: dano causado}


func iniciar() -> void:
	_skills.clear()
	_cartas.clear()
	_dano_fonte.clear()


func registrar_skill(id_lutador: int, skill: String) -> void:
	_contar(_skills, id_lutador, skill, 1.0)


func registrar_carta(id_lutador: int, carta: String) -> void:
	_contar(_cartas, id_lutador, carta, 1.0)


## `fonte` é o `o.src` do dano ("ataque", "q", "w", "e", "r", "veneno"...):
## separa quanto do dano do herói vem de cada skill/fonte.
func registrar_dano(id_lutador: int, fonte: String, valor: float) -> void:
	if not is_finite(valor) or valor <= 0.0:
		return
	_contar(_dano_fonte, id_lutador, fonte, minf(valor, MAX_NUMERO))


func _contar(mapa: Dictionary, id_lutador: int, chave_bruta: String, valor: float) -> void:
	if id_lutador < 0:
		return
	var chave := _texto(chave_bruta)
	if chave == "":
		return
	if not mapa.has(id_lutador):
		if mapa.size() >= MAX_LUTADORES:
			return
		mapa[id_lutador] = {}
	var por_lutador: Dictionary = mapa[id_lutador]
	if not por_lutador.has(chave) and por_lutador.size() >= MAX_CHAVES:
		return
	por_lutador[chave] = minf(float(por_lutador.get(chave, 0.0)) + valor, MAX_NUMERO)


## Monta os eventos a partir das linhas do boletim pós-partida.
## `contexto`: {modo, mapa, duracao_s}. Devolve um Dictionary por lutador,
## pronto para virar `props` do evento `balance_heroi`.
func montar(linhas: Array, contexto: Dictionary) -> Array:
	var duracao := _numero(contexto.get("duracao_s", 0.0))
	var eventos: Array = []
	for linha_bruta in linhas:
		if eventos.size() >= MAX_LUTADORES:
			break
		if typeof(linha_bruta) != TYPE_DICTIONARY:
			continue
		var linha: Dictionary = linha_bruta
		var heroi := _texto(str(linha.get("cls", linha.get("heroi", ""))))
		if heroi == "":
			continue
		var id_lutador := int(linha.get("id", -1))
		var tempo_morto := minf(_numero(linha.get("morto", 0.0)), duracao)
		var tempo_vivo := maxf(duracao - tempo_morto, 0.0)
		var dano := _numero(linha.get("dano", 0.0))
		var mortes := _inteiro(linha.get("d", linha.get("mortes", 0)))
		var skills := _copia_contagens(_skills.get(id_lutador, {}))
		var cartas := _copia_contagens(_cartas.get(id_lutador, {}))
		var lugar := _inteiro(linha.get("lugar", 0))
		eventos.append({
			"heroi": heroi,
			"bot": bool(linha.get("bot", false)) or _eh_bot(contexto, id_lutador),
			"modo": _texto(str(contexto.get("modo", ""))),
			"mapa": _texto(str(contexto.get("mapa", ""))),
			"duracao_s": snappedf(duracao, 0.1),
			"tempo_vivo_s": snappedf(tempo_vivo, 0.1),
			"tempo_morto_s": snappedf(tempo_morto, 0.1),
			"dano_causado": snappedf(dano, 0.1),
			"dano_recebido": snappedf(_numero(linha.get("recebido", 0.0)), 0.1),
			"cura": snappedf(_numero(linha.get("cura", 0.0)), 0.1),
			"absorvido": snappedf(_numero(linha.get("abs", 0.0)), 0.1),
			"mortes": mortes,
			"abates": _inteiro(linha.get("k", linha.get("abates", 0))),
			"assistencias": _inteiro(linha.get("a", linha.get("assistencias", 0))),
			"nivel": _inteiro(linha.get("lv", linha.get("nivel", 0))),
			"lugar": lugar,
			"vitoria": bool(linha.get("primeiro", false)) or lugar == 1,
			"dano_por_min_vivo": snappedf(dano * 60.0 / tempo_vivo, 0.1) if tempo_vivo > 0.0 else 0.0,
			"mortes_por_10min": snappedf(float(mortes) * 600.0 / duracao, 0.01) if duracao > 0.0 else 0.0,
			"skills": skills,
			"skills_total": _total(skills),
			"cartas": cartas,
			"cartas_total": _total(cartas),
			"dano_por_fonte": _copia_valores(_dano_fonte.get(id_lutador, {})),
		})
	return eventos


static func _texto(bruto: String) -> String:
	return bruto.strip_edges().substr(0, MAX_TEXTO)


static func _numero(bruto: Variant) -> float:
	var valor := float(bruto)
	if not is_finite(valor):
		return 0.0
	return clampf(valor, 0.0, MAX_NUMERO)


static func _inteiro(bruto: Variant) -> int:
	return int(_numero(bruto))


static func _copia_contagens(bruto: Variant) -> Dictionary:
	var copia: Dictionary = {}
	if typeof(bruto) != TYPE_DICTIONARY:
		return copia
	var origem: Dictionary = bruto
	var chaves := origem.keys()
	chaves.sort()
	for chave in chaves:
		if copia.size() >= MAX_CHAVES:
			break
		var nome := _texto(str(chave))
		if nome != "":
			copia[nome] = _inteiro(origem[chave])
	return copia


static func _copia_valores(bruto: Variant) -> Dictionary:
	var copia: Dictionary = {}
	if typeof(bruto) != TYPE_DICTIONARY:
		return copia
	var origem: Dictionary = bruto
	var chaves := origem.keys()
	chaves.sort()
	for chave in chaves:
		if copia.size() >= MAX_CHAVES:
			break
		var nome := _texto(str(chave))
		if nome != "":
			copia[nome] = snappedf(_numero(origem[chave]), 0.1)
	return copia


static func _total(contagens: Dictionary) -> int:
	var total := 0
	for valor in contagens.values():
		total += int(valor)
	return total

static func _eh_bot(contexto: Dictionary, id_lutador: int) -> bool:
	var bots: Variant = contexto.get("bots", [])
	if typeof(bots) != TYPE_ARRAY:
		return false
	var lista: Array = bots
	return id_lutador >= 0 and id_lutador < lista.size() and bool(lista[id_lutador])
