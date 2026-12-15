extends RefCounted
# SALA PERSONALIZADA: regra pura das vagas, opções e pronto (sem desenho e sem rede).
# O anfitrião guarda este estado e decide tudo; convidado só pede (rede/net.gd).
# Números e padrões em data/sala_personalizada.json. Testes em ferramentas/testes/teste_sala_personalizada.gd.

const ARQ := "res://data/sala_personalizada.json"
const VAL := preload("res://rede/validacao.gd")
const PONTOS := preload("res://nucleo/pontos_partida.gd")

static var _cfg_cache := {}


static func dados() -> Dictionary:
	if _cfg_cache.is_empty():
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(ARQ)) == OK and j.data is Dictionary:
			_cfg_cache = j.data
	return _cfg_cache


static func padrao(nome_dono := "") -> Dictionary:
	var d := dados()
	var p: Dictionary = d.get("padrao", {})
	var nome := VAL.limpar_texto(nome_dono, int(d.get("nome_max", 32)))
	return {
		"nome": ("Sala de " + nome) if nome != "" else "Sala personalizada",
		"tem_senha": false,
		"modo": str(p.get("modo", "ascensao")),
		"tamanho": int(p.get("tamanho", 1)),
		"mapa": str(p.get("mapa", "")),
		"draft": bool(p.get("draft", true)),
		"sem_bots": bool(p.get("sem_bots", false)),
		"publica": bool(p.get("publica", true)),
		"troca_livre": bool(p.get("troca_livre", true)),
		"exibir_personagens": bool(p.get("exibir_personagens", true)),
		"preset": str(p.get("preset", "padrao")),
		"meta_pontos": PONTOS.meta_limpa(p.get("meta_pontos", PONTOS.valor("meta_padrao", 1000))),
		"codigo": gerar_codigo(),
	}


static func gerar_codigo() -> String:
	var d := dados()
	var alfabeto := str(d.get("codigo_alfabeto", "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"))
	var n := clampi(int(d.get("codigo_tamanho", 6)), 4, 10)
	var out := ""
	for i in range(n):
		out += alfabeto[randi() % alfabeto.length()]
	return out


# Limpa uma configuração vinda da tela ou da rede. Mapa só passa se estiver na lista do jogo.
static func limpar_cfg(bruta, mapas: Array, atual: Dictionary) -> Dictionary:
	var out := atual.duplicate(true)
	if not bruta is Dictionary:
		return out
	var d := dados()
	if bruta.has("nome"):
		var nome := VAL.limpar_texto(bruta.get("nome", ""), int(d.get("nome_max", 32)))
		if nome != "":
			out["nome"] = nome
	if bruta.has("modo") and str(bruta["modo"]) in d.get("modos", ["ascensao", "caos"]):
		out["modo"] = str(bruta["modo"])
	if bruta.has("tamanho") and typeof(bruta["tamanho"]) in [TYPE_INT, TYPE_FLOAT]:
		var t := int(bruta["tamanho"])
		if t in [1, 2, 3]:   # números do JSON vêm float, então a lista aceita é fixa aqui
			out["tamanho"] = t
	if bruta.has("mapa"):
		var mapa := VAL.limpar_texto(bruta.get("mapa", ""), 32)
		if mapa == "" or mapa in mapas:
			out["mapa"] = mapa
	if bruta.has("draft") and typeof(bruta["draft"]) == TYPE_BOOL:
		out["draft"] = bool(bruta["draft"])
	if bruta.has("sem_bots") and typeof(bruta["sem_bots"]) == TYPE_BOOL:
		out["sem_bots"] = bool(bruta["sem_bots"])
	for chave in ["publica", "troca_livre", "exibir_personagens"]:
		if bruta.has(chave) and typeof(bruta[chave]) == TYPE_BOOL:
			out[chave] = bool(bruta[chave])
	if bruta.has("meta_pontos"):
		out["meta_pontos"] = PONTOS.meta_limpa(bruta["meta_pontos"])
	if bruta.has("preset") and str(bruta["preset"]) in d.get("presets", {}):
		out["preset"] = str(bruta["preset"])
	return out


# Preset de configurações (data/sala_personalizada.json): devolve as mudanças do preset
# para o dono aplicar de uma vez. Preset desconhecido não muda nada.
static func mudancas_preset(nome: String) -> Dictionary:
	var presets: Dictionary = dados().get("presets", {})
	if not presets.has(nome):
		return {}
	var out: Dictionary = (presets[nome] as Dictionary).duplicate(true)
	out.erase("rotulo")
	out["preset"] = nome
	return out


static func rotulo_preset(nome: String) -> String:
	var presets: Dictionary = dados().get("presets", {})
	return str(presets.get(nome, {}).get("rotulo", nome.to_upper()))


# Resumo das configurações para o painel direito da sala, uma linha por item.
static func resumo(cfg: Dictionary) -> Array:
	var t := int(cfg.get("tamanho", 1))
	return [
		"Sala pública: " + ("sim" if bool(cfg.get("publica", true)) else "não, só por código ou IP"),
		"Modo: " + rotulo_modo(cfg),
		"Jogadores: até %d (%dv%d)" % [t * 2, t, t],
		"Mudança de time livre: " + ("sim" if bool(cfg.get("troca_livre", true)) else "não, só o dono move"),
		"Exibir personagens: " + ("sim" if bool(cfg.get("exibir_personagens", true)) else "não"),
		"Personagens aleatórios: " + ("sim" if not bool(cfg.get("draft", true)) else "não, escolha na seleção"),
		"Bots: " + ("não" if bool(cfg.get("sem_bots", false)) else "permitidos nas vagas"),
	]


static func vaga_vazia() -> Dictionary:
	return {"tipo": "vazia", "peer": 0, "dif": 1, "nome_bot": ""}


static func vagas_novas(tamanho: int) -> Array:
	var out: Array = []
	for i in range(tamanho * 2):
		out.append(vaga_vazia())
	return out


static func time_da_vaga(vaga: int, tamanho: int) -> int:
	return 0 if vaga < tamanho else 1


static func posicao_da_vaga(vaga: int, tamanho: int) -> int:
	return vaga % maxi(1, tamanho)


# Redimensiona sem perder quem já está dentro: humano e bot mantêm time e posição quando cabem;
# quem não cabe vai para a primeira vaga livre. Devolve [] se não couber todo mundo.
static func redimensionar(vagas: Array, tamanho_antigo: int, tamanho_novo: int) -> Array:
	var novas := vagas_novas(tamanho_novo)
	var sobrando: Array = []
	for i in range(vagas.size()):
		var v: Dictionary = vagas[i]
		if str(v.get("tipo", "vazia")) == "vazia":
			continue
		var destino := time_da_vaga(i, tamanho_antigo) * tamanho_novo + posicao_da_vaga(i, tamanho_antigo)
		if posicao_da_vaga(i, tamanho_antigo) < tamanho_novo and str(novas[destino]["tipo"]) == "vazia":
			novas[destino] = v.duplicate(true)
		else:
			sobrando.append(v.duplicate(true))
	for v in sobrando:
		var livre := primeira_livre(novas)
		if livre < 0:
			return []
		novas[livre] = v
	return novas


static func primeira_livre(vagas: Array) -> int:
	for i in range(vagas.size()):
		if str(vagas[i].get("tipo", "vazia")) == "vazia":
			return i
	return -1


static func vaga_do_peer(vagas: Array, peer: int) -> int:
	for i in range(vagas.size()):
		if str(vagas[i].get("tipo", "")) == "humano" and int(vagas[i].get("peer", 0)) == peer:
			return i
	return -1


static func contar(vagas: Array, tipo: String) -> int:
	var n := 0
	for v in vagas:
		if str(v.get("tipo", "")) == tipo:
			n += 1
	return n


static func contar_time(vagas: Array, tamanho: int, team: int, tipo := "") -> int:
	var n := 0
	for i in range(vagas.size()):
		if time_da_vaga(i, tamanho) != team:
			continue
		if tipo == "" or str(vagas[i].get("tipo", "")) == tipo:
			n += 1
	return n


# Nomes de quem ainda não deu pronto. O dono entra na conta igual a todo humano.
static func faltam_pronto(players: Dictionary, order: Array) -> Array:
	var out: Array = []
	for id in order:
		if players.has(id) and not bool(players[id].get("pronto", false)):
			out.append(str(players[id].get("n", "Jogador")))
	return out


static func todos_prontos(players: Dictionary, order: Array) -> bool:
	return not order.is_empty() and faltam_pronto(players, order).is_empty()


# Motivo para não iniciar, já em português para a tela mostrar. "" = pode iniciar.
# Regra do Christopher: sem forçar. Todos os humanos prontos e os dois lados com alguém.
static func motivo_nao_iniciar(cfg: Dictionary, vagas: Array, players: Dictionary, order: Array) -> String:
	var tamanho := int(cfg.get("tamanho", 1))
	if vagas.size() != tamanho * 2:
		return "A sala está se ajustando. Espere um instante."
	if order.is_empty():
		return "Espere alguém entrar na sala."
	if bool(cfg.get("sem_bots", false)):
		if contar(vagas, "bot") > 0:
			return "Sem bots: tire o bot da vaga."
		if str(cfg.get("modo", "")) == "ascensao" and tamanho == 1 and contar(vagas, "humano") < 2:
			return "Ascensão 1v1 sem bots: esperando oponente humano."
	for team in range(2):
		var ocupadas := contar_time(vagas, tamanho, team, "humano") + contar_time(vagas, tamanho, team, "bot")
		if ocupadas == 0:
			return "O time %s está vazio. Mova alguém ou ponha um bot." % ("azul" if team == 0 else "vermelho")
	var faltam := faltam_pronto(players, order)
	if not faltam.is_empty():
		return "Falta dar pronto: " + ", ".join(faltam) + "."
	return ""


static func rotulo_modo(cfg: Dictionary) -> String:
	var modo := "ASCENSÃO" if str(cfg.get("modo", "")) == "ascensao" else "CAOS"
	var t := int(cfg.get("tamanho", 1))
	return "%s %dv%d%s" % [modo, t, t, " SEM BOTS" if bool(cfg.get("sem_bots", false)) else ""]
