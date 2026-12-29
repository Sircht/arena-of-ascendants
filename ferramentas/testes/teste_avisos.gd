extends RefCounted
# Testes da fila única de avisos centrais (mundo/fx.gd, data/avisos.json).
# Confere: um aviso por vez, "VOCÊ CAIU" espera "VOCÊ VENCEU O ROUND!" sair
# (fim de round interrompe e o interrompido volta depois), prioridade da fila
# respeitada sem interromper quem está na tela, repetido ignorado e aviso
# velho na fila descartado. Devolve a lista de problemas.

const FX := preload("res://mundo/fx.gd")
const PASSO := 0.05


# Avança o tempo e devolve a sequência de avisos que entraram na tela, na ordem.
static func _sequencia(fx, maximo_s: float = 12.0) -> Array:
	var seq: Array = []
	var atual: String = fx.aviso_atual_texto()
	if atual != "":
		seq.append(atual)
	var t := 0.0
	while t < maximo_s and not fx.banners.is_empty():
		fx.update(PASSO)
		t += PASSO
		var agora: String = fx.aviso_atual_texto()
		if agora != "" and agora != atual:
			seq.append(agora)
		atual = agora
	return seq


static func _avancar(fx, segundos: float) -> void:
	var t := 0.0
	while t < segundos:
		fx.update(PASSO)
		t += PASSO


static func rodar(sim = null) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Avisos: " + s)

	# data/avisos.json existe, é válido e fim de round/partida manda na fila
	var f := FileAccess.open("res://data/avisos.json", FileAccess.READ)
	if f == null:
		falha.call("falta data/avisos.json")
		return problemas
	var cfg = JSON.parse_string(f.get_as_text())
	if not cfg is Dictionary:
		falha.call("data/avisos.json inválido")
		return problemas
	var cats: Dictionary = cfg.get("categorias", {})
	for nome in ["fim_partida", "fim_round", "placar", "inicio_round", "queda", "combate", "evento", "comum"]:
		if not cats.has(nome):
			falha.call("categoria %s falta em data/avisos.json" % nome)
	if cats.has("fim_round") and cats.has("queda"):
		if int(cats.fim_round.prioridade) <= int(cats.queda.prioridade):
			falha.call("fim_round devia ter prioridade maior que queda")
		if int(cats.fim_round.prioridade) < int(cfg.get("limiar_preempcao", 999)):
			falha.call("fim_round devia alcançar o limiar_preempcao")
		if float(cats.fim_round.duracao_s) <= 0.0 or float(cats.queda.duracao_s) <= 0.0:
			falha.call("fim_round e queda precisam de duracao_s em data/avisos.json")

	# o bug: caiu na tela, venceu o round chega e sobrepunha. Agora venceu entra
	# na hora, o placar vem em seguida e o caiu espera os dois saírem.
	var fx = FX.new()
	fx.banner("VOCÊ CAIU", Color(1, 0.35, 0.3), 40, 1.4, 200.0)
	_avancar(fx, 0.3)
	if fx.aviso_atual_texto() != "VOCÊ CAIU":
		falha.call("caiu devia estar na tela antes do fim do round")
	fx.banner("VOCÊ VENCEU O ROUND!", Color(1, 0.85, 0.3), 44, 2.0, 200.0)
	fx.banner("2 x 1", Color.WHITE, 30, 2.0, 260.0)
	if fx.aviso_atual_texto() != "VOCÊ VENCEU O ROUND!":
		falha.call("fim de round devia interromper o caiu na hora, tela tem: %s" % fx.aviso_atual_texto())
	if fx.avisos_na_ordem() != ["VOCÊ VENCEU O ROUND!", "2 x 1", "VOCÊ CAIU"]:
		falha.call("ordem esperada venceu, placar, caiu; veio: %s" % [fx.avisos_na_ordem()])
	var seq := _sequencia(fx)
	if seq != ["VOCÊ VENCEU O ROUND!", "2 x 1", "VOCÊ CAIU"]:
		falha.call("caiu não esperou venceu e placar saírem; sequência: %s" % [seq])
	if not fx.banners.is_empty():
		falha.call("fila não esvaziou depois da sequência")

	# prioridade na fila sem interromper quem está na tela: comum na tela,
	# evento, início de round e queda esperando saem nessa ordem de prioridade
	var fx2 = FX.new()
	fx2.banner("ECLIPSE", Color.WHITE, 44, 0.4, 140.0)
	fx2.banner("EVENTO: CHUVA DE METEOROS", Color.WHITE, 26, 1.6, 140.0)
	fx2.banner("ROUND 2", Color.WHITE, 44, 1.0, 200.0)
	fx2.banner("VOCÊ CAIU", Color.WHITE, 40, 1.4, 200.0)
	if fx2.aviso_atual_texto() != "ECLIPSE":
		falha.call("prioridade menor que o limiar não devia interromper a tela")
	if fx2.avisos_na_ordem() != ["ECLIPSE", "ROUND 2", "VOCÊ CAIU", "EVENTO: CHUVA DE METEOROS"]:
		falha.call("fila fora da ordem de prioridade: %s" % [fx2.avisos_na_ordem()])
	var seq2 := _sequencia(fx2)
	if seq2 != ["ECLIPSE", "ROUND 2", "VOCÊ CAIU", "EVENTO: CHUVA DE METEOROS"]:
		falha.call("sequência fora da ordem de prioridade: %s" % [seq2])

	# fim de partida interrompe até fim de round, que volta depois
	var fx3 = FX.new()
	fx3.banner("VOCÊ VENCEU O ROUND!", Color.WHITE, 44, 2.0, 200.0)
	_avancar(fx3, 0.2)
	fx3.banner("FIM DE PARTIDA", Color.WHITE, 50, 2.0, 200.0)
	if fx3.aviso_atual_texto() != "FIM DE PARTIDA":
		falha.call("fim de partida devia interromper fim de round")
	var seq3 := _sequencia(fx3)
	if seq3 != ["FIM DE PARTIDA", "VOCÊ VENCEU O ROUND!"]:
		falha.call("fim de round interrompido devia voltar depois: %s" % [seq3])

	# repetido não entra duas vezes; aviso de combate velho na fila é descartado
	var fx4 = FX.new()
	fx4.banner("LUTE!", Color.WHITE, 50, 1.0, 270.0)
	fx4.banner("LUTE!", Color.WHITE, 50, 1.0, 270.0)
	if fx4.banners.size() != 1:
		falha.call("aviso repetido entrou duas vezes na fila")
	fx4.banner("EMPATE", Color.WHITE, 44, 2.0, 200.0)
	fx4.banner("PARRY!", Color.WHITE, 46, 0.8, 170.0)
	var seq4 := _sequencia(fx4)
	if "PARRY!" in seq4:
		falha.call("aviso de combate velho devia ser descartado na fila: %s" % [seq4])
	if seq4 != ["EMPATE", "LUTE!"]:
		falha.call("empate devia interromper o LUTE, que volta depois: %s" % [seq4])

	# aviso em linha pequena, e nenhuma ult escreve texto na tela
	var tela: Dictionary = cfg.get("na_tela", {})
	if int(tela.get("tamanho", 99)) > 18 or int(tela.get("tamanho_destaque", 99)) > 22 or float(tela.get("y", 999)) > 90.0:
		falha.call("aviso grande ou baixo demais: %s" % [tela])
	if sim != null:
		_ults_sem_texto(sim, falha)
	return problemas


static func _ults_sem_texto(sim, falha: Callable) -> void:
	var salvo := {}
	for k in ["P", "fx", "txt", "mode", "areas", "proj"]:
		salvo[k] = sim.get(k)
	sim.mode = "ffa"
	for cls in sim.ORDER:
		var h = sim.make_team_fighter(cls, 0, 0)
		var alvo = sim.make_team_fighter("war", 1, 0)
		h.x = sim.CENTER.x
		h.y = sim.CENTER.y
		alvo.x = h.x + 60.0
		alvo.y = h.y
		h.ax = alvo.x
		h.ay = alvo.y
		h.ult = 100.0
		h.cd["r"] = 0.0
		h.ult_ready = true
		if cls == "sirius":   # a ult dele só existe na forma de lobo
			h.sirius_energia = 100.0
			h.sirius_forma = 1
		h.pr = true
		sim.P = [h, alvo]
		sim.fx = FX.new()
		sim.txt = []
		sim.areas = []
		sim.proj = []
		sim.SK[cls].act(sim, h)
		if h.ult >= 100.0:
			falha.call("a ult de %s não saiu no teste" % cls)
		sim.ult_cinematic(h)
		var escrito: Array = sim.txt.filter(func(x): return not str(x.get("s", "")).trim_suffix("!").is_valid_int())
		if not sim.fx.banners.is_empty() or not escrito.is_empty():
			falha.call("a ult de %s escreveu na tela: %s %s" % [cls, sim.fx.avisos_na_ordem(), escrito])
	for k in salvo:
		sim.set(k, salvo[k])
