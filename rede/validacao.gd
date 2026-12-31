extends RefCounted
# VALIDAÇÃO DO QUE CHEGA DOS CONVIDADOS
#
# Regra de ouro da rede: o anfitrião é a única autoridade. O cliente (convidado) NUNCA é autoridade
# sobre dano, recarga, posição ou resultado da partida: ele só manda intenções (direção, mira, clique,
# teclas, escolhas do lobby, chat, nome). Tudo que chega de um convidado passa por aqui antes de ser usado.
# Só funções estáticas, sem depender de nós da cena (dá para testar sozinho).

const POCOES := preload("res://nucleo/pocoes.gd")
const MX_LIM := 1.0
const AIM_LIM := 20000.0


# entrada do c_input: [mx, my, ax, ay, fire, eh]. Devolve [] se for inválida (o anfitrião descarta).
static func limpar_entrada(a) -> Array:
	if typeof(a) != TYPE_ARRAY or a.size() != 6:
		return []
	for x in a:
		if not typeof(x) in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
			return []
	var nums: Array = []
	for i in range(4):
		var f := float(a[i])
		if is_nan(f) or is_inf(f):
			return []
		nums.append(f)
	return [
		clampf(nums[0], -MX_LIM, MX_LIM),
		clampf(nums[1], -MX_LIM, MX_LIM),
		clampf(nums[2], -AIM_LIM, AIM_LIM),
		clampf(nums[3], -AIM_LIM, AIM_LIM),
		bool(a[4]),
		bool(a[5]),
	]


# número do comando (previsão de movimento): inteiro de 0 a SEQ_MAX. Devolve -1 se for inválido.
# Só serve para o anfitrião dizer "já usei até o comando N"; não dá poder nenhum ao convidado.
const SEQ_MAX := 2147483647

static func limpar_seq(n) -> int:
	if typeof(n) != TYPE_INT or n < 0 or n > SEQ_MAX:
		return -1
	return n


# pacote velho não sobrescreve comando novo: sem isso um fire=true atrasado pode
# apagar o soltar do tiro carregado que ja chegou ao anfitriao.
static func seq_nova(seq: int, ultima: int) -> bool:
	return seq >= 0 and seq > ultima


# tecla de skill do convidado (c_press). "*" no fim = apertou com ALT, quer a skill nele mesmo (nucleo/em_si.gd);
# só Q, E e R aceitam. Devolve [tecla, em_si] ou [] se for inválida. Se a skill permite, quem confere é a simulação.
static func limpar_tecla(k: String) -> Array:
	if k in ["q", "e", "r", "s", "p", "t", "f", "qs", "qc"]:
		return [k, false]
	if k in ["q*", "e*", "r*"]:
		return [k[0], true]
	return []


# limite de envios por peer: janela deslizante de 1 segundo guardada em `estado` (peer -> [tempos])
static func pode_apertar(estado: Dictionary, peer: int, agora: float, max_por_seg: int = 12) -> bool:
	var tempos: Array = estado.get(peer, [])
	tempos = tempos.filter(func(t): return agora - float(t) < 1.0)
	if tempos.size() >= max_por_seg:
		estado[peer] = tempos
		return false
	tempos.append(agora)
	estado[peer] = tempos
	return true


# clique numa runa (Disputa das Runas): só o número de uma runa que existe; -1 = recusado
static func limpar_runa(i, total: int) -> int:
	return i if typeof(i) == TYPE_INT and i >= 0 and i < total else -1


# escolhas do lobby (c_set): só herói que existe e cor de equipe da paleta
static func escolha_valida(chave: String, valor, classes: Array) -> bool:
	match chave:
		"cls":
			return typeof(valor) == TYPE_STRING and valor in classes
		"team":
			return typeof(valor) == TYPE_INT and valor >= 0 and valor < 10
		"pocao":
			return typeof(valor) == TYPE_STRING and valor in POCOES.CATALOGO
	return false


# texto vindo de convidado (chat, nome, título): sem quebras de linha nem caracteres de controle, cortado
# tag da guild: 2 a 5 letras ou números, sem acento; qualquer outra coisa vira "" (sem tag)
static func limpar_tag(s) -> String:
	var t := limpar_texto(s, 24).to_upper()
	if t.length() < 2 or t.length() > 5:
		return ""
	for c in t:
		if not (c >= "A" and c <= "Z") and not (c >= "0" and c <= "9"):
			return ""
	return t


static func limpar_texto(s, max_len: int = 200) -> String:
	if typeof(s) != TYPE_STRING and typeof(s) != TYPE_STRING_NAME:
		return ""
	var src := String(s)
	var out := ""
	for i in range(src.length()):
		var c := src.unicode_at(i)
		if c < 32 or (c >= 127 and c < 160) or c == 0x2028 or c == 0x2029:
			continue
		out += char(c)
		if out.length() > max_len * 2:
			break
	return out.strip_edges().substr(0, max_len)


# ---------------------------------------------------------------- pings (avisos no mapa)
const PING_TIPOS := ["alvo", "atacar", "perigo", "caminho", "sumiu", "ajuda", "alerta", "recuar", "objetivo"]
const PING_MAX := 4          # no máximo 4 pings...
const PING_JANELA := 3.0     # ...a cada 3 segundos por jogador (mesmo limite do jogo local)
const PING_LIM := 20000.0


# ping vindo de convidado: tipo conhecido e posição com número de verdade. Devolve [] se inválido.
static func limpar_ping(tipo, x, y) -> Array:
	if typeof(tipo) != TYPE_STRING or not tipo in PING_TIPOS:
		return []
	if not typeof(x) in [TYPE_FLOAT, TYPE_INT] or not typeof(y) in [TYPE_FLOAT, TYPE_INT]:
		return []
	var fx := float(x)
	var fy := float(y)
	if is_nan(fx) or is_inf(fx) or is_nan(fy) or is_inf(fy):
		return []
	return [tipo, clampf(fx, -PING_LIM, PING_LIM), clampf(fy, -PING_LIM, PING_LIM)]


# limite de spam de pings: janela deslizante guardada em `estado` (peer -> [tempos])
static func pode_pingar(estado: Dictionary, peer: int, agora: float) -> bool:
	var tempos: Array = estado.get(peer, [])
	tempos = tempos.filter(func(t): return agora - float(t) < PING_JANELA)
	if tempos.size() >= PING_MAX:
		estado[peer] = tempos
		return false
	tempos.append(agora)
	estado[peer] = tempos
	return true


# ---------------------------------------------------------------- emotes (roda do T)
# ids aceitos, na mesma ordem da roda (nucleo/emotes.gd e data/emotes.json)
const EMOTE_IDS := ["feliz", "rindo", "chorando", "bravo", "chocado", "provocacao"]


# emote vindo de convidado: só id conhecido, o resto vira "" (anfitrião descarta)
static func limpar_emote(id) -> String:
	if typeof(id) != TYPE_STRING and typeof(id) != TYPE_STRING_NAME:
		return ""
	var s := String(id)
	return s if s in EMOTE_IDS else ""


# antispam de emote: no máximo 1 a cada `intervalo` segundos por peer
# (intervalo vem de data/emotes.json -> antispam; estado guarda peer -> último tempo)
static func pode_emotar(estado: Dictionary, peer: int, agora: float, intervalo: float) -> bool:
	var ultimo := float(estado.get(peer, -9999.0))
	if agora - ultimo < intervalo:
		return false
	estado[peer] = agora
	return true
# ---------------------------------------------------------------- sala personalizada
# Pedido de convidado na sala: pronto, trocar de vaga e trocar a cor da própria
# vaga (mesma cor, mesma equipe). O resto é só do dono.
# Devolve {} se for inválido; o anfitrião ainda confere vaga, cor e troca livre.
static func limpar_acao_sala(acao, dados) -> Dictionary:
	if typeof(acao) != TYPE_STRING:
		return {}
	match str(acao):
		"pronto":
			if typeof(dados) == TYPE_BOOL:
				return {"acao": "pronto", "pronto": bool(dados)}
		"vaga":
			if typeof(dados) == TYPE_INT and int(dados) >= 0 and int(dados) < 10:
				return {"acao": "vaga", "vaga": int(dados)}
		"cor":
			if typeof(dados) == TYPE_ARRAY and dados.size() == 2 \
					and typeof(dados[0]) == TYPE_INT and typeof(dados[1]) == TYPE_INT \
					and int(dados[0]) >= 0 and int(dados[0]) < 10 \
					and int(dados[1]) >= 0 and int(dados[1]) < 10:
				return {"acao": "cor", "vaga": int(dados[0]), "cor": int(dados[1])}
	return {}


# Senha da sala vinda de convidado: texto curto, sem controle. Comparação é no anfitrião.
static func limpar_senha(s, max_len: int = 24) -> String:
	return limpar_texto(s, max_len)


# ---------------------------------------------------------------- skins
# Skins equipadas vindas de convidado: {herói: skin}. Só passa par que existe em data/skins_*.json;
# o resto some (o lutador aparece com o visual normal).
const SKINS := preload("res://nucleo/skins_heroi.gd")

static func limpar_skins(v) -> Dictionary:
	var out := {}
	if not v is Dictionary:
		return out
	for cls in ["atlas"] + SKINS.ARQUIVOS.keys():
		var id = v.get(cls, "")
		if typeof(id) == TYPE_STRING and id != "" and not SKINS.dados(cls, id).is_empty():
			out[cls] = id
	return out


## O id vazio representa a aparência Original, inclusive quando há outra equipada.
static func skin_partida_valida(cls: String, skin, pronto) -> bool:
	if typeof(skin) != TYPE_STRING or typeof(pronto) != TYPE_BOOL:
		return false
	return skin == "" or (skin.length() <= 64 and not SKINS.dados(cls, skin).is_empty())
