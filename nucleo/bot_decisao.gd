extends RefCounted
# O CÉREBRO DO BOT: recebe o estado (nucleo/bot_estado.gd) e o perfil (data/ia_bots.json) e devolve UMA ação.
# Não lê nem mexe no jogo, então dá para testar qualquer situação montando o dicionário na mão
# (ferramentas/testes/teste_bot_cerebro.gd) e trocar o cérebro sem tocar no resto.
#
#   decidir(estado, perfil) -> {
#     acao    "atacar" | "cacar" | "manter" | "recuar" | "buff" | "zona"
#     motivo  frase curta do porquê (testes e depuração)
#     saldo   -1..1, quanto a briga está boa para ele
#     ult     vale soltar a ultimate agora?
#     skill   multiplica a vontade de usar Q e E
#     pocao   vale tomar a poção agora?
#     buff    ponto do buff escolhido (Vector2.INF = nenhum)
#   }
#
# Perfil sem "decide" (o "classico") devolve {}: o corpo do bot joga só com as regras antigas.

const DADOS := "res://data/ia_bots.json"

static var _dados := {}


# ---------------------------------------------------------------- dados
static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
		_dados = d if d is Dictionary else {"perfis": {}}
	return _dados


static func perfil(nome: String) -> Dictionary:
	return dados().get("perfis", {}).get(nome, {})


## Nota de 0 a 10 do herói num traço: troca, alcance, mobilidade, burst ou controle.
static func traco(heroi: String, nome: String) -> float:
	return float(dados().get("herois", {}).get(heroi, {}).get(nome, 5.0))


## Quanto `meu` herói leva vantagem sobre `dele`: -1 (sofre muito) a 1 (domina).
static func confronto(meu: String, dele: String) -> float:
	return clampf(float(dados().get("confrontos", {}).get(meu, {}).get(dele, 0.0)), -1.0, 1.0)


# ---------------------------------------------------------------- a decisão
static func decidir(e: Dictionary, p: Dictionary) -> Dictionary:
	if not bool(p.get("decide", false)):
		return {}
	var out := {"acao": "atacar", "motivo": "briga normal", "saldo": 0.0, "ult": false, "skill": 1.0,
		"pocao": quer_pocao(e, p), "buff": Vector2.INF}
	var f: Dictionary = e["alvo"]
	if f.is_empty():
		# ninguém à vista: buff que valha a pena, senão procura
		out["motivo"] = "ninguém à vista"
		return _com_buff(out, e, p, 0.0)
	var s := saldo(e, p)
	out["saldo"] = s
	out["ult"] = valor_ult(e, p) >= exigencia_ult(e, p)
	if e["zona"]["ativa"] and not e["zona"]["dentro"]:
		out["acao"] = "zona"
		out["motivo"] = "fora da zona"
		return out
	var fuga := motivo_recuo(e, p, s)
	if fuga != "":
		out["acao"] = "recuar"
		out["motivo"] = fuga
		return out
	var ousadia := float(p["agressividade"])
	if s >= float(p["vantagem_caca"]) - ousadia * 0.2:
		out["acao"] = "cacar"
		out["motivo"] = "vantagem"
		out["skill"] = float(p["skill_na_caca"])
	elif _espera_recarga(e, p, s):
		out["acao"] = "manter"
		out["motivo"] = "desvantagem, esperando recarga"
	return _com_buff(out, e, p, s)


## Quanto a briga está boa: vida, skills prontas, gente dos dois lados, buffs e o confronto entre os heróis.
static func saldo(e: Dictionary, p: Dictionary) -> float:
	var f: Dictionary = e["alvo"]
	var eu := _forca(e["vida"] + e["escudo"], e["prontas"], e["ult_pronta"] or e["transformado"])
	if e["tem_buff_dano"]:
		eu *= 1.2
	for a in e["aliados"]:
		eu += float(a["vida"]) * 0.7
	var eles := _forca(f["vida"], f["prontas"], f["ult_pronta"] and randf() < float(p["nocao_ult_inimiga"]))
	for o in e["inimigos"]:
		if not is_same(o, f):
			# terceiro que não está mirando em mim pesa menos: pode estar brigando com o alvo
			eles += float(o["vida"]) * float(p["peso_desvantagem"]) * (1.0 if o["em_mim"] else 0.35)
	var base := (eu - eles) / maxf(0.2, eu + eles)
	return clampf(base + confronto(e["heroi"], f["heroi"]) * float(p["peso_confronto"]), -1.0, 1.0)


static func _forca(vida: float, prontas: int, ult: bool) -> float:
	return vida * (0.75 + 0.1 * prontas + (0.25 if ult else 0.0))


## "" = fica. Recuar só vale se dá para escapar: correr de quem é mais rápido, sem dash, é morrer de costas.
static func motivo_recuo(e: Dictionary, p: Dictionary, s: float) -> String:
	var f: Dictionary = e["alvo"]
	if e["transformado"]:
		return ""
	# alvo quase caindo e no alcance: termina o serviço
	if f["vida"] < float(p["vida_finalizar"]) and f["dist"] < maxf(e["alcance"], 110.0) and e["inimigos"].size() <= 1:
		return ""
	var foge: float = traco(e["heroi"], "mobilidade") - traco(f["heroi"], "mobilidade") + (3.0 if e["dash_pronto"] else 0.0)
	if e["longe"] and not f["longe"]:
		foge += 2.0
	if foge < float(p["folga_para_fugir"]):
		return ""
	var ousadia := float(p["agressividade"])
	if e["vida"] < float(p["limiar_recuo"]) and s < 0.0 and f["dist"] < f["alcance"] + 160.0:
		return "vida baixa"
	var em_mim := 0
	for o in e["inimigos"]:
		em_mim += int(o["em_mim"])
	if em_mim >= 2 + e["aliados"].size() and s < -float(p["saldo_desvantagem"]) - ousadia * 0.2:
		return "desvantagem numérica"
	# ult inimiga pronta, e uma rajada dela derruba: sem dash não há resposta
	if f["ult_pronta"] and not e["dash_pronto"] and e["vida"] < traco(f["heroi"], "burst") * float(p["medo_de_ult"]) * 0.1 and s < 0.0 \
			and f["dist"] < 260.0 and randf() < float(p["nocao_ult_inimiga"]):
		return "ult inimiga sem resposta"
	return ""


## Perdendo e com tudo em recarga: não vale trocar golpe agora, melhor abrir distância até voltar.
static func _espera_recarga(e: Dictionary, p: Dictionary, s: float) -> bool:
	if s > -float(p["saldo_desvantagem"]) or e["transformado"]:
		return false
	if e["longe"]:
		return true   # de longe, manter distância não custa dano: continua atirando do limite do alcance
	var f: Dictionary = e["alvo"]
	# corpo a corpo só segura contra corpo a corpo, sem nada pronto. Contra quem atira, parar no meio do caminho é pior
	return e["prontas"] == 0 and not e["ult_pronta"] and not f["longe"] and f["prontas"] > 0


# ---------------------------------------------------------------- ultimate e poção
## 0 a mais de 1: gente agrupada, alvo fraco ou preso, coroa. Alvo sozinho e cheio vale pouco.
static func valor_ult(e: Dictionary, p: Dictionary) -> float:
	var f: Dictionary = e["alvo"]
	var v := float(p["ult_por_inimigo"]) * float(e["agrupados"])
	v += (1.0 - f["vida"]) * float(p["ult_alvo_fraco"])
	if f["parado"]:
		v += 0.25
	if e["alvo_coroa"]:
		v += 0.2
	v += (1.0 - e["vida"]) * 0.3   # perto de cair, ult guardada não serve para nada
	return v


## Começa em "ult_valor_minimo" e cai até zero em "ult_paciencia_s": segurar para sempre também é desperdício.
static func exigencia_ult(e: Dictionary, p: Dictionary) -> float:
	var pac := maxf(0.1, float(p["ult_paciencia_s"]))
	return float(p["ult_valor_minimo"]) * clampf(1.0 - float(e["ult_espera"]) / pac, 0.0, 1.0)


static func quer_pocao(e: Dictionary, p: Dictionary) -> bool:
	return e["pocao_pronta"] and e["vida"] < float(p["pocao_vida"]) and not e["tem_regen"]


# ---------------------------------------------------------------- buffs do mapa
static func _com_buff(out: Dictionary, e: Dictionary, p: Dictionary, s: float) -> Dictionary:
	var b := melhor_buff(e, p, s)
	if b == Vector2.INF:
		return out
	out["buff"] = b
	out["acao"] = "buff"
	out["motivo"] = "buff vale o risco"
	return out


## Nota = o que o buff ajuda agora x valor_buff, menos a caminhada e o risco de disputa. Positiva = vai.
static func melhor_buff(e: Dictionary, p: Dictionary, s: float) -> Vector2:
	var melhor := Vector2.INF
	var nota_melhor := 0.0
	var alcance := float(p["busca_buff_m"]) * 24.0
	var f: Dictionary = e["alvo"]
	for b in e["buffs"]:
		if not b["seguro"] or b["dist"] > alcance:
			continue
		var nota: float = _ajuda(b["tipo"], e) * float(p["valor_buff"]) - b["dist"] / maxf(1.0, alcance) * 0.6
		if b["rival"] < b["dist"]:
			# ele chega antes: só disputa com folga na briga e se a diferença de caminho for pequena
			nota -= (b["dist"] - b["rival"]) / 160.0 + maxf(0.0, 0.35 - s)
		if not f.is_empty() and f["dist"] < 170.0:
			nota -= 0.5   # já está trocando golpe: virar as costas custa caro
		if nota > nota_melhor:
			nota_melhor = nota
			melhor = b["pos"]
	return melhor


static func _ajuda(tipo: String, e: Dictionary) -> float:
	match tipo:
		"regen": return 0.0 if e["vida"] > 0.92 or e["tem_regen"] else 0.35 + (1.0 - e["vida"]) * 1.2
		"dano": return 0.2 if e["tem_buff_dano"] else 0.8
		"vel": return 0.1 if e["tem_buff_vel"] else (0.65 if not e["longe"] else 0.5)
	return 0.5


# ---------------------------------------------------------------- alvo e cartas
## Multiplica a "distância" do alvo na escolha: menor que 1 atrai, maior que 1 afasta.
static func peso_alvo(meu: String, dele: String, p: Dictionary) -> float:
	if not bool(p.get("decide", false)):
		return 1.0
	return 1.0 - confronto(meu, dele) * float(p["peso_confronto"])


## Pontos a mais para uma carta conforme o momento da partida.
## ctx: {morre: 0..1 (cai mais do que derruba), atras: 0..1 (colocação, 1 = último), multidao: 0..1, longe: bool}
static func nota_carta(efeitos: Dictionary, ctx: Dictionary, p: Dictionary) -> float:
	if not bool(p.get("decide", false)):
		return 0.0
	var pesos: Dictionary = dados().get("cartas", {})
	var nota := 0.0
	for k in efeitos:
		var v = efeitos[k]
		if not (v is float or v is int) or float(v) <= 0.0:
			continue
		if k in pesos.get("sobreviver", []):
			nota += 1.0 * float(ctx["morre"])
		elif k in pesos.get("agrupamento", []):
			nota += 0.8 * float(ctx["multidao"])
		elif k in pesos.get("fuga", []):
			nota += 0.8 * float(ctx["atras"])
		elif k in pesos.get("dano", []):
			nota += 0.8 * (1.0 - float(ctx["morre"]))
	return minf(nota, 2.0) * float(p["contexto_carta"])
