extends RefCounted
# LOADING DA PARTIDA: uma tela só, dados de verdade e progresso que é contagem de tarefas.
# (interface/tela_versus.gd, nucleo/dados_loading.gd, nucleo/carregamento_partida.gd, arena3d/preaquecimento.gd)

const TELA := preload("res://interface/tela_versus.gd")
const DADOS := preload("res://nucleo/dados_loading.gd")
const CARGA := preload("res://nucleo/carregamento_partida.gd")


static func rodar(sim) -> Array:
	var erros: Array = []
	_dados(erros)
	_progresso(erros)
	_tela(sim, erros)
	_textos(erros)
	print("   loading da partida: dados, progresso, tela única e textos, ok = %s" % erros.is_empty())
	return erros


static func _dados(erros: Array) -> void:
	var cfg := {"mode": "ffa", "acc_name": "Eu", "my_cls": "war", "foe_cls": ["dk", "arc"], "bot_names": ["Zed", "Mira", "Nara"]}
	var d := DADOS.da_partida(cfg)
	if d["mapa"] != "Arena dos Anéis":
		erros.append("loading: nome do mapa não veio de data/mapas3d (%s)" % d["mapa"])
	var pontos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pontos_partida.json"))
	if int(d["meta"]) != int(pontos["meta_padrao"]):
		erros.append("loading: meta diferente de data/pontos_partida.json")
	var nomes: Array = d["jogadores"].map(func(j): return j["n"])
	if nomes != ["Eu", "Nara", "Mira"]:
		erros.append("loading: nomes fora da ordem da luta (%s)" % str(nomes))
	if d["jogadores"][0]["lado"] != 0 or d["jogadores"][1]["lado"] != 1:
		erros.append("loading: lado dos jogadores trocado")
	if DADOS.da_partida({"mode": "treino", "acc_name": "Eu", "my_cls": "war"})["meta"] != 0:
		erros.append("loading: Dojo não tem meta de pontos")
	# sala em rede: a meta é a que o dono da sala escolheu e só aparece quem está na sala
	var sala := {"sala_cfg": {"meta_pontos": 900}, "order": [1, 2], "players": {
		1: {"n": "Eu", "title": "Ascendido", "cls": "war", "team": 0}, 2: {"n": "Rival", "title": "Lenda", "icone": "ico_avatar_brasa", "skins": {"dk": "alpha", "war": "beta"}, "cls": "dk", "team": 1}}}
	var r := DADOS.da_partida(cfg, sala)
	if r["meta"] != 900 or r["jogadores"].size() != 2 or r["jogadores"][1]["lado"] != 1:
		erros.append("loading: sala em rede com meta ou jogadores errados")
	# título do jogador: aparece no loading, vem de quem equipou, e bot não tem
	if r["jogadores"].map(func(j): return j["titulo"]) != ["Ascendido", "Lenda"]:
		erros.append("loading: título dos jogadores da sala não chegou à tela")
	# foto redonda: a imagem de perfil do jogador, não o retrato do herói
	if r["jogadores"][1]["icone"] != "ico_avatar_brasa":
		erros.append("loading: imagem de perfil da sala não chegou à tela")
	if r["jogadores"][1]["skin"] != "alpha" or r["jogadores"][0]["skin"] != "":
		erros.append("loading: skin do herói escolhido não chegou à tela")
	if not FileAccess.get_file_as_string("res://interface/tela_versus.gd").contains("foto_perfil("):
		erros.append("loading: cartão sem a imagem de perfil do jogador")
	cfg["acc_title"] = "Ascendido"
	if DADOS.da_partida(cfg)["jogadores"].map(func(j): return j["titulo"]) != ["Ascendido", "", ""]:
		erros.append("loading: título do jogador contra bots errado")
	if DADOS._da_vaga({"n": "Bot", "title": "BOT DIFÍCIL"}, 0, false, 1)["titulo"] != "":
		erros.append("loading: dificuldade do bot virou título")


static func _progresso(erros: Array) -> void:
	var c := CARGA.new()
	c.montar_3d(["war", "dk", "dk"])
	if c.fracao() != 0.0 or c.etapa_atual() != "mapa":
		erros.append("loading: progresso não começa do zero")
	c.concluir("heroi", "dk")
	if c.feitas != 1 or c.fracao_heroi("war") != 0.0:
		erros.append("loading: terminar um herói mexeu em outro")
	c.concluir("inexistente")
	if c.feitas != 1:
		erros.append("loading: tarefa que não existe contou como feita")
	for tipo in ["mapa", "cenario", "simulacao", "audio", "heroi", "skill", "rede"]:
		if c.pronto():
			erros.append("loading: 100% antes da última tarefa")
		c.concluir(tipo, "", 99)
	if not c.pronto() or absf(c.fracao() - 1.0) > 0.0001:
		erros.append("loading: não chegou a 100% com tudo feito")


static func _tela(sim, erros: Array) -> void:
	var c := CARGA.new()
	c.montar_3d(["war", "dk"])
	var t = TELA.new()
	t.abrir_carregando({"mode": "ffa", "acc_name": "Eu", "my_cls": "war", "foe_cls": ["dk"], "bot_names": ["Nara"]}, {}, c)
	c.concluir("mapa")
	var js: Array = t.dados["jogadores"]
	if absf(t.fracao_de(js[0]) - c.fracao()) > 0.0001 or absf(t.fracao_geral() - c.fracao()) > 0.0001:
		erros.append("loading: a barra não é a contagem de tarefas")
	if t.fracao_de(js[1]) >= 0.0:
		erros.append("loading: bot ganhou porcentagem, que não existe")
	t.free()
	var fonte := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if fonte.count("TELA_LOADING.new(") != 1:
		erros.append("loading: a partida 3D tem que ter uma tela de loading só")
	if FileAccess.get_file_as_string("res://main.gd").contains("Engine.set_meta(\"codigo"):
		erros.append("loading: código guardado no Engine derruba o jogo ao fechar")
	if sim != null and sim.tela_versus == null:
		erros.append("loading: main.gd ficou sem a tela")


static func _textos(erros: Array) -> void:
	var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/textos_versus.json"))
	for k in T["pt"]:
		if not T["en"].has(k):
			erros.append("loading: texto '%s' sem inglês" % k)
	for tipo in ["mapa", "cenario", "simulacao", "audio", "heroi", "skill", "rede"]:
		if not T["pt"].has("etapa_" + tipo):
			erros.append("loading: etapa '%s' sem texto" % tipo)
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/versus_layout.json"))
	for arq in [L["fundo"]["foto"]] + (L["fundo"]["fotos"] as Dictionary).values():
		if not FileAccess.file_exists(str(L["pasta"]) + str(arq)):
			erros.append("loading: falta a foto do mapa " + str(arq))
