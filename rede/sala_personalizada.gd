extends RefCounted
# SALA PERSONALIZADA: regra pura das vagas, cores de equipe, opções e pronto.
# Formato livre por cor (15/12/2026): cada vaga tem uma cor de
# data/sala_personalizada.json (cores_equipe) e mesma cor é mesma equipe.
# Qualquer combinação vale: 3x3, 2x2, 3x3x3, 2x2x2, 2x1x3 e cada um com cor
# única é o todos contra todos. O dono não trava em dois times.
# O anfitrião guarda este estado e decide tudo; convidado só pede (rede/net.gd).
# Placar, meta de pontos, spawn e vitória são por cor (o time do lutador é a cor).
# Testes em ferramentas/testes/teste_sala_personalizada.gd.

const ARQ := "res://data/sala_personalizada.json"
const VAL := preload("res://rede/validacao.gd")
const PONTOS := preload("res://nucleo/pontos_partida.gd")
const RUNAS := preload("res://nucleo/modo_runas.gd")
const CORES_RESERVA := ["60e4ff", "ff8995", "bc9aff", "72ecab", "ffda86",
	"ff91df", "9eaaff", "ffae76", "bbdf72", "73baef"]

static var _cfg_cache := {}


static func dados() -> Dictionary:
	if _cfg_cache.is_empty():
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(ARQ)) == OK and j.data is Dictionary:
			_cfg_cache = j.data
	return _cfg_cache


static func capacidade_limpa(bruta) -> int:
	var d := dados()
	var minima := int(d.get("capacidade_minima", 2))
	var maxima := int(d.get("capacidade_maxima", 10))
	if typeof(bruta) not in [TYPE_INT, TYPE_FLOAT]:
		return minima
	return clampi(int(bruta), minima, maxima)


static func meta_padrao() -> int:
	return PONTOS.meta_padrao()


static func padrao(nome_dono := "") -> Dictionary:
	var d := dados()
	var p: Dictionary = d.get("padrao", {})
	var nome := VAL.limpar_texto(nome_dono, int(d.get("nome_max", 32)))
	var capacidade := capacidade_limpa(p.get("capacidade", 2))
	return {
		"nome": ("Sala de " + nome) if nome != "" else "Sala personalizada",
		"tem_senha": false,
		"modo": str(p.get("modo", "ascensao")),
		"capacidade": capacidade,
		"tamanho": int(ceil(float(capacidade) / 2.0)),   # compatibilidade com telas antigas
		"mapa": str(p.get("mapa", "")),
		"draft": bool(p.get("draft", true)),
		"sem_bots": bool(p.get("sem_bots", false)),
		"publica": bool(p.get("publica", true)),
		"troca_livre": bool(p.get("troca_livre", true)),
		"exibir_personagens": bool(p.get("exibir_personagens", true)),
		"preset": str(p.get("preset", "padrao")),
		"meta_pontos": PONTOS.meta_limpa(p.get("meta_pontos", meta_padrao())),
		"cores_time": limpar_cores(p.get("cores_time", ["azul", "vermelho"])),
		"eventos": limpar_eventos(p.get("eventos", {})),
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
# capacidade é o total de vagas; tamanho antigo (por time) ainda é aceito e vira capacidade.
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
	if bruta.has("capacidade"):
		out["capacidade"] = capacidade_limpa(bruta["capacidade"])
	elif bruta.has("tamanho") and typeof(bruta["tamanho"]) in [TYPE_INT, TYPE_FLOAT]:
		out["capacidade"] = capacidade_limpa(int(bruta["tamanho"]) * 2)
	out["tamanho"] = int(ceil(float(int(out.get("capacidade", 2))) / 2.0))
	if bruta.has("cores") and str(bruta["cores"]) in ["times", "unicas"]:
		out["cores"] = str(bruta["cores"])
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
	if bruta.has("cores_time"):
		out["cores_time"] = limpar_cores(bruta["cores_time"], out.get("cores_time", ["azul", "vermelho"]))
	if bruta.has("eventos"):
		out["eventos"] = limpar_eventos(bruta["eventos"], out.get("eventos", {}))
	return out


# Cores dos times: só ids conhecidos de data/sala_personalizada.json, sempre
# duas e diferentes (time igual ao outro confunde a partida). Inválido mantém o atual.
static func limpar_cores(bruta, atual := ["azul", "vermelho"]) -> Array:
	var ids: Array = dados().get("cores_time", []).map(func(c): return str(c.get("id", "")))
	var base: Array = atual if atual is Array and atual.size() == 2 else ["azul", "vermelho"]
	if not bruta is Array or bruta.size() != 2:
		return base.duplicate()
	var a := str(bruta[0])
	var b := str(bruta[1])
	if a in ids and b in ids and a != b:
		return [a, b]
	return base.duplicate()


static func cor_time(cfg: Dictionary, team: int) -> Color:
	var cores := limpar_cores(cfg.get("cores_time", ["azul", "vermelho"]))
	for c in dados().get("cores_time", []):
		if str(c.get("id", "")) == str(cores[clampi(team, 0, 1)]):
			var v: Array = c.get("cor", [])
			if v.size() >= 3:
				return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color(0.16, 0.42, 1.0) if team == 0 else Color(0.85, 0.12, 0.2)


static func nome_cor_time(cfg: Dictionary, team: int) -> String:
	var cores := limpar_cores(cfg.get("cores_time", ["azul", "vermelho"]))
	for c in dados().get("cores_time", []):
		if str(c.get("id", "")) == str(cores[clampi(team, 0, 1)]):
			return str(c.get("nome", cores[clampi(team, 0, 1)]))
	return "Azul" if team == 0 else "Vermelho"


# Eventos da partida que o dono liga e desliga na sala: meteoro, baú e buffs.
# Só chave conhecida com booleano passa; o resto mantém o atual (servidor manda).
static func limpar_eventos(bruta, atual := {}) -> Dictionary:
	var out := {"meteoro": true, "bau": true, "buffs": true}
	if atual is Dictionary:
		for k in out:
			if typeof(atual.get(k)) == TYPE_BOOL:
				out[k] = bool(atual[k])
	if bruta is Dictionary:
		for k in out:
			if typeof(bruta.get(k)) == TYPE_BOOL:
				out[k] = bool(bruta[k])
	return out


static func evento_ligado(cfg: Dictionary, chave: String) -> bool:
	return bool(limpar_eventos(cfg.get("eventos", {})).get(chave, true))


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


# ---------------------------------------------------------------- cores de equipe
static func total_cores() -> int:
	var cores: Array = dados().get("cores_equipe", CORES_RESERVA)
	return maxi(2, cores.size())


static func cor_limpa(bruta) -> int:
	if typeof(bruta) not in [TYPE_INT, TYPE_FLOAT]:
		return -1
	var cor := int(bruta)
	return cor if cor >= 0 and cor < total_cores() else -1


static func cor_equipe(indice: int) -> Color:
	var cores: Array = dados().get("cores_equipe", CORES_RESERVA)
	if cores.is_empty():
		cores = CORES_RESERVA
	return Color.html(str(cores[posmod(indice, cores.size())]))


static func nome_cor(indice: int) -> String:
	var nomes: Array = dados().get("nomes_cores", [])
	if indice >= 0 and indice < nomes.size():
		return str(nomes[indice])
	return "Cor %d" % (indice + 1)


static func cor_da_vaga(vagas: Array, vaga: int) -> int:
	if vaga < 0 or vaga >= vagas.size():
		return 0
	var cor := cor_limpa(vagas[vaga].get("cor", 0))
	return cor if cor >= 0 else 0


# Equipes ocupadas: cor -> vagas de quem está nela (humano ou bot).
static func equipes(vagas: Array) -> Dictionary:
	var out := {}
	for i in range(vagas.size()):
		if str(vagas[i].get("tipo", "vazia")) == "vazia":
			continue
		var cor := cor_da_vaga(vagas, i)
		if not out.has(cor):
			out[cor] = []
		out[cor].append(i)
	return out


# Formato pelo que está ocupado, na ordem das cores: "3x3x3", "2x1x3", "1x1x1x1".
static func formato_texto(vagas: Array) -> String:
	var eq := equipes(vagas)
	if eq.is_empty():
		return "sem jogadores"
	var cores: Array = eq.keys()
	cores.sort()
	return "x".join(cores.map(func(c): return str(eq[c].size())))


static func todos_contra_todos(vagas: Array) -> bool:
	var eq := equipes(vagas)
	if eq.size() < 2:
		return false
	for cor in eq:
		if eq[cor].size() != 1:
			return false
	return true


# Aplica um arranjo de cores nas vagas: "times" metade cor 0 e metade cor 1,
# "unicas" cada vaga com a própria cor (todos contra todos).
static func aplicar_cores(vagas: Array, arranjo: String) -> Array:
	var out: Array = []
	var metade := int(ceil(float(vagas.size()) / 2.0))
	for i in range(vagas.size()):
		var v: Dictionary = (vagas[i] as Dictionary).duplicate(true)
		v["cor"] = i if arranjo == "unicas" else (0 if i < metade else 1)
		out.append(v)
	return out


# Resumo das configurações para o painel direito da sala, uma linha por item.
static func resumo(cfg: Dictionary, vagas: Array = []) -> Array:
	var capacidade := capacidade_limpa(cfg.get("capacidade", 2))
	var formato := formato_texto(vagas) if not vagas.is_empty() else "dois times"
	if not vagas.is_empty() and todos_contra_todos(vagas):
		formato += " (todos contra todos)"
	return [
		"Modo: " + rotulo_modo(cfg, vagas),
		"Formato pelas cores: " + formato,
		"Capacidade da sala: até %d jogadores" % capacidade,
		"Clique na cor do cartão para trocar de equipe",
		"Sala pública: " + ("sim" if bool(cfg.get("publica", true)) else "não, só por código ou IP"),
		"Mudança de equipe livre: " + ("sim" if bool(cfg.get("troca_livre", true)) else "não, só o dono move"),
		"Exibir personagens: " + ("sim" if bool(cfg.get("exibir_personagens", true)) else "não"),
		"Personagens aleatórios: " + ("sim" if not bool(cfg.get("draft", true)) else "não, escolha na seleção"),
		"Bots: " + ("não" if bool(cfg.get("sem_bots", false)) else "permitidos nas vagas, na cor da vaga"),
		"Eventos: " + (", ".join(["meteoro", "bau", "buffs"].filter(func(k): return evento_ligado(cfg, k)).map(func(k): return {"meteoro": "meteoro", "bau": "baú", "buffs": "buffs"}[k])) if ["meteoro", "bau", "buffs"].any(func(k): return evento_ligado(cfg, k)) else "nenhum"),
	]


# ---------------------------------------------------------------- vagas
static func vaga_vazia(cor := 0) -> Dictionary:
	return {"tipo": "vazia", "peer": 0, "dif": 1, "nome_bot": "", "cor": maxi(0, cor)}


# Vagas novas já em dois times: primeira metade cor 0, segunda metade cor 1.
static func vagas_novas(capacidade: int) -> Array:
	var cap := capacidade_limpa(capacidade)
	var metade := int(ceil(float(cap) / 2.0))
	var out: Array = []
	for i in range(cap):
		out.append(vaga_vazia(0 if i < metade else 1))
	return out


# Legado de dois times, mantido para ferramentas antigas. A regra nova é a cor da vaga.
static func time_da_vaga(vaga: int, tamanho: int) -> int:
	return 0 if vaga < tamanho else 1


static func posicao_da_vaga(vaga: int, tamanho: int) -> int:
	return vaga % maxi(1, tamanho)


# Redimensiona a capacidade sem perder quem já está dentro, mantendo a cor de cada um.
# Quem não cabe na posição antiga vai para a primeira vaga livre. Devolve [] se
# houver mais gente ocupando do que a capacidade nova.
static func redimensionar_capacidade(vagas: Array, capacidade_nova: int) -> Array:
	var cap := capacidade_limpa(capacidade_nova)
	if contar(vagas, "humano") + contar(vagas, "bot") > cap:
		return []
	var novas := vagas_novas(cap)
	var sobrando: Array = []
	for i in range(vagas.size()):
		var v: Dictionary = vagas[i]
		if str(v.get("tipo", "vazia")) == "vazia":
			continue
		if i < cap and str(novas[i]["tipo"]) == "vazia":
			novas[i] = v.duplicate(true)
		else:
			sobrando.append(v.duplicate(true))
	for v in sobrando:
		var livre := primeira_livre(novas)
		if livre < 0:
			return []
		novas[livre] = v
	return novas


# Legado: tamanho por time vira capacidade total.
static func redimensionar(vagas: Array, _tamanho_antigo: int, tamanho_novo: int) -> Array:
	return redimensionar_capacidade(vagas, tamanho_novo * 2)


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


# Quantos de uma cor (equipe) estão na sala, no total ou só de um tipo.
static func contar_time(vagas: Array, _tamanho: int, cor: int, tipo := "") -> int:
	var n := 0
	for i in range(vagas.size()):
		if cor_da_vaga(vagas, i) != cor:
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
# Regra do Christopher: sem forçar. Todos os humanos prontos, pelo menos duas
# cores ocupadas e capacidade da sala respeitada pelo anfitrião.
static func motivo_nao_iniciar(cfg: Dictionary, vagas: Array, players: Dictionary, order: Array) -> String:
	var capacidade := capacidade_limpa(cfg.get("capacidade", 2))
	if vagas.size() != capacidade:
		return "A sala está se ajustando. Espere um instante."
	if order.is_empty():
		return "Espere alguém entrar na sala."
	if bool(cfg.get("sem_bots", false)) and contar(vagas, "bot") > 0:
		return "Sem bots: tire o bot da vaga."
	var ocupadas := contar(vagas, "humano") + contar(vagas, "bot")
	if equipes(vagas).size() < 2:
		var cores_ocupadas := equipes(vagas)
		var cores_time: Array = cfg.get("cores_time", ["azul", "vermelho"])
		for i in range(cores_time.size()):
			if not cores_ocupadas.has(i):
				return "Precisa de pelo menos 2 jogadores ou bots na sala; todo mundo está na mesma cor e o time %s está vazio. Clique na cor do seu cartão para trocar de equipe." % str(cores_time[i])
		return "Todo mundo está na mesma cor. Clique na cor do seu cartão para trocar de equipe."
	if ocupadas < 2:
		return "Precisa de pelo menos 2 jogadores ou bots na sala."
	if str(cfg.get("modo", "")) == "runas":
		var lados := equipes(vagas)
		if lados.size() != 2:
			return "Disputa das Runas precisa de exatamente dois times. Deixe todo mundo em duas cores."
		for cor in lados:
			if lados[cor].size() > int(RUNAS.n("jogadores_por_time", 5)):
				return "Disputa das Runas aceita até %d por time." % int(RUNAS.n("jogadores_por_time", 5))
	var faltam := faltam_pronto(players, order)
	if not faltam.is_empty():
		return "Falta dar pronto: " + ", ".join(faltam) + "."
	return ""


static func rotulo_modo(cfg: Dictionary, vagas: Array = []) -> String:
	var modo: String = {"ascensao": "ASCENSÃO", "runas": "DISPUTA DAS RUNAS"}.get(str(cfg.get("modo", "")), "CAOS")
	var formato := formato_texto(vagas) if not vagas.is_empty() else ""
	var base := modo if formato == "" or formato == "sem jogadores" else "%s %s" % [modo, formato]
	if not vagas.is_empty() and todos_contra_todos(vagas):
		base += " TODOS CONTRA TODOS"
	return base + (" SEM BOTS" if bool(cfg.get("sem_bots", false)) else "")


# ---------------------------------------------------------------- spawn por cor
# Ponto de nascimento de um membro da equipe: as equipes se espalham em volta do
# centro em ângulos iguais, cada uma nasce no ponto de spawn do mapa mais perto
# do seu ângulo e os membros da mesma cor nascem lado a lado. Justo para
# qualquer formato, do 1x1 ao 3x3x3.
static func ponto_spawn_equipe(spawns: Array, centro: Vector2, indice_equipe: int,
		total_equipes: int, membro: int, total_membros: int) -> Vector2:
	if spawns.is_empty():
		return centro
	var raio := 0.0
	for s in spawns:
		raio += centro.distance_to(s)
	raio /= float(spawns.size())
	var angulo := PI + TAU * float(posmod(indice_equipe, maxi(1, total_equipes))) / float(maxi(1, total_equipes))
	var ideal := centro + Vector2(cos(angulo), sin(angulo)) * raio
	var melhor: Vector2 = spawns[0]
	var menor := INF
	for s in spawns:
		var dist: float = ideal.distance_squared_to(s)
		if dist < menor:
			menor = dist
			melhor = s
	var lado := Vector2(-sin(angulo), cos(angulo))
	var desloc := (float(membro) - float(maxi(1, total_membros) - 1) * 0.5) * 42.0
	return melhor + lado * desloc
