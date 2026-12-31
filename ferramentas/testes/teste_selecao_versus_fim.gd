extends RefCounted
# Testes da seleção de heróis da sala (regra de não repetir no SERVIDOR), do carregamento versus
# (progresso real) e da tela de fim de partida (VITÓRIA / DERROTA / EMPATE e MVP).
# Também confere que cada tela é modular: layout e textos PT/EN abrem e toda peça PNG existe.
# Devolve a lista de problemas (vazia = tudo certo).

const SEL := preload("res://rede/selecao_herois.gd")
const CARGA := preload("res://nucleo/carregamento_partida.gd")
const TELA_SEL := preload("res://interface/tela_selecao.gd")
const TELA_VS := preload("res://interface/tela_versus.gd")
const TELA_FIM := preload("res://interface/tela_fim_partida.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Seleção/Versus/Fim: " + s)
	_regra(sim, falha)
	_busca_filtro(sim, falha)
	_rede(sim, falha)
	_carregamento(sim, falha)
	_fim(sim, falha)
	_modular(sim, falha)
	print("   seleção, versus e fim de partida: ok = %s" % str(problemas.is_empty()))
	return problemas


# ---------------------------------------------------------------- regra pura (rede/selecao_herois.gd)
static func _regra(sim, falha: Callable) -> void:
	var s = SEL.new()
	s.iniciar([{"id": 1, "n": "A", "team": 0, "cls": "war"}, {"id": 2, "n": "B", "team": 0, "cls": "war"},
		{"id": 3, "n": "C", "team": 0, "cls": ""}, {"id": 4, "n": "D", "team": 1, "cls": "arc"},
		{"id": -1, "n": "Bot", "team": 1, "cls": "", "bot": true}], sim.ORDER, 30.0)
	# dois aliados olhando o mesmo herói: pode (olhar não bloqueia)
	if s.olhar(1, "arc") != "" or s.olhar(2, "arc") != "":
		falha.call("olhar o mesmo herói que um aliado olha foi recusado")
	# os dois confirmam "juntos": o anfitrião trata um depois do outro; o 1º leva, o 2º recebe 'repetido'
	var r1: String = s.confirmar(1, "arc")
	var r2: String = s.confirmar(2, "arc")
	if r1 != "" or r2 != "repetido":
		falha.call("confirmação simultânea do mesmo herói não deu 1º ok e 2º 'repetido' (%s, %s)" % [r1, r2])
	if s.jogadores[2]["estado"] != "escolhendo":
		falha.call("quem foi barrado ficou confirmado")
	# herói confirmado por aliado não pode nem ser olhado
	if s.olhar(3, "arc") != "repetido":
		falha.call("olhar herói já confirmado por aliado não foi barrado")
	# outro time pode ter o mesmo herói
	if s.confirmar(4, "arc") != "":
		falha.call("time inimigo não conseguiu o mesmo herói")
	if s.confirmar(1, "war") != "ja_confirmado":
		falha.call("trocar depois de confirmar foi aceito")
	if s.olhar(2, "aion") != "":
		falha.call("Aion jogável foi recusado na seleção")
	if s.olhar(2, "nao_existe") != "heroi_invalido" or s.olhar(2, 123) != "heroi_invalido":
		falha.call("herói que não existe foi aceito")
	# o inimigo não vê a escolha do outro time
	var pub: Dictionary = s.publico(0)
	for j in pub["jogadores"]:
		if int(j["team"]) != 0:
			falha.call("estado do time 0 vazou jogador do time 1")
	if not "arc" in pub["bloqueados"]:
		falha.call("bloqueados do time não trouxe o herói confirmado")
	# coluna de inimigos: nome e confirmado chegam, o herói deles nunca
	var resumo: Array = pub.get("inimigos_resumo", [])
	if resumo.size() != 2:
		falha.call("resumo de inimigos devia ter 2 jogadores")
	for j in resumo:
		if j.has("cls"):
			falha.call("resumo de inimigos vazou o herói do outro time")
	# fim do tempo: todo mundo recebe herói sem repetir no time (bots por último)
	s.passo(999.0)
	if not s.fechada:
		falha.call("tempo zerou e a seleção não fechou")
	for tm in [0, 1]:
		var vistos := {}
		for id in s.ordem:
			var j: Dictionary = s.jogadores[id]
			if int(j["team"]) != tm:
				continue
			if j["estado"] != "confirmado" or not str(j["cls"]) in sim.ORDER:
				falha.call("jogador %s ficou sem herói válido no fim" % str(id))
			if vistos.has(j["cls"]):
				falha.call("time %d terminou com herói repetido (%s)" % [tm, j["cls"]])
			vistos[j["cls"]] = true


# ---------------------------------------------------------------- busca e filtro da grade
static func _busca_filtro(sim, falha: Callable) -> void:
	var tela = TELA_SEL.new(sim)
	tela.busca = "ves"
	if not tela.carta_visivel("ves") or tela.carta_visivel("war"):
		falha.call("busca por nome não filtrou a grade")
	tela.busca = ""
	tela.filtro = "Assassino"
	if not tela.carta_visivel("ves") or not tela.carta_visivel("dk") or tela.carta_visivel("brom"):
		falha.call("filtro por função não filtrou a grade")
	tela.filtro = ""
	if not tela.carta_visivel("brom"):
		falha.call("limpar o filtro não trouxe as cartas de volta")
	# quem é de outra função sai da grade (não fica apagado no lugar) e o resto se junta no começo
	for papel in tela.funcoes():
		tela.filtro = papel
		var lista: Array = tela.na_grade()
		if lista.is_empty():
			falha.call("filtro %s da sala ficou sem herói" % papel)
		for cls in lista:
			if not tela.FF.tem_papel(sim.BAL[cls], papel):
				falha.call("filtro %s da sala deixou %s na grade" % [papel, cls])
		if tela.FF.simbolo(papel) == null:
			falha.call("função %s sem símbolo em data/simbolos.json" % papel)
		for lingua in ["pt", "en"]:
			if not tela.T.get(lingua, {}).get("funcoes", {}).has(papel):
				falha.call("função %s sem nome (%s) em data/textos_selecao.json" % [papel, lingua])
	if tela.FF.simbolo("") == null:
		falha.call("botão de todas as funções sem símbolo")
	tela.filtro = ""
	_rolagem_sala(sim, tela, falha)
	tela.free()
	_filtro_solo(sim, falha)


# grade da sala: todo herói do jogo está nela, a rolagem alcança todos e nenhuma carta entra no COMO JOGAR
static func _rolagem_sala(sim, tela, falha: Callable) -> void:
	tela.size = Vector2(1920, 1080)
	tela.recalcular()
	for cls in sim.HEROIS.LISTA:
		if not cls in tela.grade():
			falha.call("%s fora da grade da sala (data/selecao_layout.json -> herois_grade)" % cls)
	var topo_info: float = tela.ponto(tela.peca("info_centro")).y
	var vistos := {}
	for r in tela.rolagem_max() + 1:
		tela.rolagem = r
		for i in tela.na_grade().size() + 1:
			if tela.carta_na_area(i):
				vistos[i] = true
				if tela.carta_rect(i).end.y > topo_info:
					falha.call("carta %d da sala fica atrás do COMO JOGAR" % (i + 1))
	if vistos.size() != tela.na_grade().size() + 1:
		falha.call("a rolagem da sala não alcança todas as cartas")
	# o topo mostra o nome do modo, nunca a chave do texto ("modo_4x2")
	var sala := [sim.net.sala_cfg, sim.net.sala_vagas, sim.net.lobby_mode]
	sim.net.sala_vagas = []
	sim.net.lobby_mode = "4x2"
	for modo in ["ascensao", "runas", "caos"]:
		sim.net.sala_cfg = {"modo": modo}
		if tela.nome_modo().begins_with("modo_"):
			falha.call("seleção da sala mostra %s no lugar do nome do modo" % tela.nome_modo())
	sim.net.sala_cfg = sala[0]
	sim.net.sala_vagas = sala[1]
	sim.net.lobby_mode = sala[2]
	tela.rolagem = 0
	for cls in tela.grade():
		tela.olhando = cls
		tela.mostrar_olhando()
		if not tela.carta_na_area(tela.na_grade().find(cls)):
			falha.call("escolher %s na sala não rolou a grade até ele" % cls)
	tela.rolagem = tela.rolagem_max()
	tela.filtro = "Lutador"
	tela.lista_mudou()
	if tela.rolagem != 0:
		falha.call("filtrar na sala não voltou a grade para o começo")
	tela.filtro = ""


# seleção contra bots: clique, tecla de número e rolagem seguem só quem está na grade filtrada
static func _filtro_solo(sim, falha: Callable) -> void:
	var uis = load("res://interface/ui_select.gd")
	var antes := [sim.my_cls, sim.sel_phase, uis.filtro, uis.grade_scroll]
	sim.sel_phase = "pick"
	for papel in uis.funcoes(sim):
		uis.filtro = ""
		uis.grade_scroll = uis.grade_max_scroll(sim)
		uis.click(sim, uis.chip_rect(sim, uis.funcoes(sim).find(papel) + 1).get_center())
		# A classe secundaria tambem entra no filtro (ex.: Mori, Suporte/Tanque).
		var certos: Array = []
		for c in sim.ORDER:
			var dado: Dictionary = sim.BAL[c]
			var papeis = dado.get("papeis", [])
			if papeis is Array and not papeis.is_empty():
				if papel in papeis:
					certos.append(c)
			elif str(dado.get("papel", "")) == papel:
				certos.append(c)
		if uis.filtro != papel or uis.na_grade(sim) != certos:
			falha.call("filtro %s da seleção solo não deixou só os heróis da função" % papel)
			continue
		if uis.grade_scroll > uis.grade_max_scroll(sim):
			falha.call("filtro %s deixou a grade rolada no vazio" % papel)
		for i in mini(certos.size(), 8):
			sim.my_cls = "nenhum"
			uis.grade_scroll = 0
			uis.click(sim, uis.card_rect(sim, i).get_center())
			if sim.my_cls != certos[i]:
				falha.call("filtro %s: clique na carta %d não escolheu %s" % [papel, i + 1, certos[i]])
			sim.my_cls = "nenhum"
			uis.key(sim, KEY_1 + i)
			if sim.my_cls != certos[i]:
				falha.call("filtro %s: tecla %d não escolheu %s" % [papel, i + 1, certos[i]])
		uis.aleatorio(sim)
		if not sim.my_cls in certos:
			falha.call("filtro %s: ALEATÓRIO escolheu herói de outra função" % papel)
	sim.my_cls = antes[0]
	sim.sel_phase = antes[1]
	uis.filtro = antes[2]
	uis.grade_scroll = antes[3]


# ---------------------------------------------------------------- anfitrião (rede/net.gd)
static func _rede(sim, falha: Callable) -> void:
	var net = sim.net
	var antes := {"role": net.role, "players": net.players, "order": net.order, "modo": net.lobby_mode, "state": sim.state,
		"sala_cfg": net.sala_cfg, "sala_vagas": net.sala_vagas}
	net.role = "host"
	net.lobby_mode = "3x3"
	net.players = {1: {"n": "Anfitriao", "cls": "war", "team": 0, "title": "", "lv": 1, "icone": ""},
		2: {"n": "Amigo", "cls": "war", "team": 0, "title": "", "lv": 1, "icone": ""},
		3: {"n": "Rival", "cls": "arc", "team": 1, "title": "", "lv": 1, "icone": ""}}
	net.order = [1, 2, 3]
	# A seleção nasce das vagas da sala personalizada (sala, prontos, iniciar, seleção).
	net.sala_cfg = {"capacidade": 6, "modo": "caos", "draft": true}
	net.sala_vagas = [
		{"tipo": "humano", "peer": 1, "dif": 1, "nome_bot": "", "cor": 0},
		{"tipo": "humano", "peer": 2, "dif": 1, "nome_bot": "", "cor": 0},
		{"tipo": "bot", "peer": 0, "dif": 1, "nome_bot": "Bot A", "cor": 0},
		{"tipo": "humano", "peer": 3, "dif": 1, "nome_bot": "", "cor": 1},
		{"tipo": "bot", "peer": 0, "dif": 1, "nome_bot": "Bot B", "cor": 1},
		{"tipo": "bot", "peer": 0, "dif": 1, "nome_bot": "Bot C", "cor": 1}]
	net._iniciar_selecao()
	if sim.state != "selecao" or net.selecao == null:
		falha.call("COMEÇAR no 3x3 não abriu a seleção")
	# 3x3: vagas viram bots na coluna (time 0: 1 bot; time 1: 2 bots)
	var bots := 0
	for j in net.sel_estado.get("jogadores", []):
		if j["bot"]:
			bots += 1
	if bots != 1:
		falha.call("coluna da equipe do anfitrião deveria ter 1 bot, tem %d" % bots)
	net._sel_pedido(2, "confirmar", "brom")     # o amigo chega primeiro
	net._sel_pedido(1, "confirmar", "brom")     # o anfitrião tenta o mesmo: o servidor barra
	if net.sel_aviso != "repetido":
		falha.call("anfitrião não recebeu o aviso 'repetido' ao tentar o herói do aliado")
	if net.selecao.jogadores[1]["estado"] == "confirmado":
		falha.call("o servidor deixou o anfitrião confirmar herói já confirmado pelo aliado")
	if not "brom" in net.sel_estado.get("bloqueados", []):
		falha.call("herói confirmado pelo aliado não veio bloqueado para o anfitrião")
	net._sel_pedido(3, "confirmar", "brom")     # inimigo pode
	if net.selecao.jogadores[3]["estado"] != "confirmado":
		falha.call("inimigo não pôde confirmar o mesmo herói do outro time")
	net.sel_aviso = ""
	net._sel_pedido(1, "olhar", "nao_existe")
	if net.sel_aviso != "heroi_invalido":
		falha.call("pedido com herói inválido não foi recusado")
	for j in net.sel_estado.get("jogadores", []):
		if int(j["team"]) != 0:
			falha.call("o anfitrião recebeu a escolha do time inimigo")
	# bots do 3x3 nunca repetem herói do próprio time
	net._bot_herois = {0: ["brom"], 1: []}
	var b: String = net._heroi_bot(0, ["brom", "war"])
	if b in ["brom", "war"] or not b in sim.ORDER:
		falha.call("bot pegou herói que o time já tinha (%s)" % b)
	# carregamento: anfitrião só começa quando os jogadores de verdade terminaram
	net.in_match = true
	net.roster = [{"peer": 1, "team": 0}, {"peer": 0, "team": 0}]
	net.carga = {1: 0.5}
	if net.todos_carregados():
		falha.call("todos_carregados com o anfitrião em 50%")
	net.carga = {1: 1.0}
	if not net.todos_carregados():
		falha.call("todos_carregados falso com tudo em 100%")
	if absf(net.carga_de({"peer": 0}) - 1.0) > 0.001:
		falha.call("barra do bot não segue o anfitrião")
	# limpa
	net._sel_limpar()
	net.in_match = false
	net.roster = []
	net.carga = {}
	net.role = antes["role"]
	net.players = antes["players"]
	net.order = antes["order"]
	net.lobby_mode = antes["modo"]
	net.sala_cfg = antes["sala_cfg"]
	net.sala_vagas = antes["sala_vagas"]
	sim.state = antes["state"]


# ---------------------------------------------------------------- carregamento real
static func _carregamento(sim, falha: Callable) -> void:
	var c = CARGA.new()
	c.montar(sim, ["arc", "war", "arc"])
	if c.etapas.size() < 3:
		falha.call("carregamento com poucas etapas (%d)" % c.etapas.size())
	var f0: float = c.fracao()
	if f0 <= 0.0 or f0 >= 1.0:
		falha.call("fração inicial deveria ser só o mapa (%.2f)" % f0)
	var ant := f0
	var n := 0
	while not c.passo(sim) and n < 200:
		if c.fracao() < ant:
			falha.call("progresso voltou para trás")
		ant = c.fracao()
		n += 1
	if absf(c.fracao() - 1.0) > 0.0001 or not c.pronto():
		falha.call("carregamento não terminou em 100%")
	if c.fracao_heroi("arc") < 1.0 or c.fracao_heroi("war") < 1.0:
		falha.call("fração por herói não chegou a 100%")


# ---------------------------------------------------------------- fim de partida
static func _fim(sim, falha: Callable) -> void:
	var t = TELA_FIM.new(sim)
	var lista := [
		{"id": 0, "nome": "Eu", "cls": "arc", "heroi": "Lyra", "time": 0, "pontos": 3, "k": 5, "d": 2, "a": 1, "nota": 30000, "lugar": 1, "icone": ""},
		{"id": 1, "nome": "Aliado", "cls": "war", "heroi": "Valeron", "time": 0, "pontos": 3, "k": 9, "d": 1, "a": 4, "nota": 52000, "lugar": 1, "icone": ""},
		{"id": 2, "nome": "Inimigo", "cls": "dk", "heroi": "Nyxar", "time": 1, "pontos": 1, "k": 3, "d": 8, "a": 0, "nota": 61000, "lugar": 2, "icone": ""}]
	t.abrir({"lista": lista, "mvp": 2, "caos": false}, 0)
	if t.resultado() != "vitoria" or t.placar() != [3, 1]:
		falha.call("vitória 3 x 1 não deu VITÓRIA (%s %s)" % [t.resultado(), str(t.placar())])
	# MVP da partida é do inimigo: o melhor da minha equipe ganha "MVP DA EQUIPE"
	if t.selo() != [1, "mvp_equipe"]:
		falha.call("selo deveria ser MVP DA EQUIPE do aliado, foi %s" % str(t.selo()))
	if t.pontuacao(lista[1]) != 520:
		falha.call("pontuação não é a nota do boletim / 100")
	t.abrir({"lista": lista, "mvp": 1, "caos": false}, 2)
	if t.resultado() != "derrota" or t.placar() != [1, 3] or t.selo() != [2, "mvp_equipe"]:
		falha.call("visão do inimigo: deveria ser DERROTA 1 x 3 com MVP da equipe")
	t.abrir({"lista": lista, "mvp": 1, "caos": false}, 0)
	if t.selo() != [1, "mvp"]:
		falha.call("MVP da partida na minha equipe deveria ganhar o selo MVP")
	lista[2]["pontos"] = 3
	t.abrir({"lista": lista, "mvp": 1, "caos": false}, 0)
	if t.resultado() != "empate":
		falha.call("3 x 3 não deu EMPATE")
	var idioma_anterior = sim.settings.get("idioma", "pt")
	sim.settings["idioma"] = "pt"
	if t.tx("empate") == "empate" or t.tx("vitoria") != "VITÓRIA":
		falha.call("textos de resultado faltando em data/textos_fim_partida.json")
	sim.settings["idioma"] = "en"
	if t.tx("empate") == "empate" or t.tx("vitoria") == "VITÓRIA":
		falha.call("tradução EN de resultado faltando")
	sim.settings["idioma"] = idioma_anterior
	# a equipe inteira cabe na tela, sem cartão por cima de cartão (modo 5x5)
	var larg := float(t.L["cartao"]["largura"])
	for n in range(1, 6):
		var f: Dictionary = t.fileira(n)
		var w: float = larg * f["escala_cartao"]
		if f["x"].size() != n or f["x"][0] - w * 0.5 < 0.0 or f["x"][n - 1] + w * 0.5 > 1920.0:
			falha.call("equipe de %d não cabe na tela de fim de partida" % n)
		for i in range(1, n):
			if f["x"][i] - f["x"][i - 1] < w:
				falha.call("equipe de %d: cartões %d e %d um por cima do outro" % [n, i, i + 1])
		if n <= 3 and (f["escala_cartao"] != 1.0 or f["escala_heroi"] != 1.0):
			falha.call("equipe de %d não precisa diminuir no fim de partida" % n)
	t.free()
	# fluxo: fim de partida -> CONTINUAR -> estatísticas (estado "pos")
	if sim.tela_fim != null:
		sim.boletim.final = {"lista": lista, "mvp": 1, "caos": false, "tempo": 60.0, "maximos": {}, "mapa": "Céu", "modo": "3x3", "rede": false}
		var era = sim.headless
		sim.headless = false
		sim.mostrar_resultado(0)
		if sim.state != "fim":
			falha.call("mostrar_resultado não abriu a tela de fim de partida")
		sim.fim_continuar()
		if sim.state != "pos":
			falha.call("CONTINUAR não levou às estatísticas")
		sim.headless = era
		sim.state = "menu"


# ---------------------------------------------------------------- tudo modular
static func _modular(sim, falha: Callable) -> void:
	for tela in [TELA_SEL.new(sim), TELA_VS.new(sim), TELA_FIM.new(sim)]:
		var L: Dictionary = tela.L
		var T: Dictionary = tela.T
		var nome: String = tela.arq_layout
		if L.is_empty() or T.is_empty():
			falha.call("layout ou textos não abriram (%s)" % nome)
			tela.free()
			continue
		for lang in ["pt", "en"]:
			if not T.has(lang):
				falha.call("%s sem textos em %s" % [tela.arq_textos, lang])
		for chave in T.get("pt", {}):
			if not T.get("en", {}).has(chave):
				falha.call("%s: texto '%s' sem tradução EN" % [tela.arq_textos, chave])
		# toda peça citada no layout existe
		var pasta := str(L.get("pasta", ""))
		var pecas := []
		_arquivos(L, pecas)
		for a in pecas:
			var p: String = a if a.begins_with("res://") else pasta.path_join(a)
			if not ResourceLoader.exists(p) and not FileAccess.file_exists(p):
				falha.call("%s cita a peça %s, que não existe" % [nome, p])
		tela.free()


static func _arquivos(d, out: Array) -> void:
	if d is Dictionary:
		for k in d:
			var v = d[k]
			if v is String and (v.ends_with(".png") or v.ends_with(".jpg")):
				out.append(v)
			else:
				_arquivos(v, out)
	elif d is Array:
		for v in d:
			_arquivos(v, out)
