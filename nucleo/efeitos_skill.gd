extends RefCounted
# EFEITOS DE SKILL EM CAMADAS (visual + som), dirigidos por dados.
#
# Cada herói tem UM arquivo: data/efeitos_skill/<heroi>.json. O que é comum (peças prontas e
# limites) fica em data/efeitos_skill/_base.json. Guia completo: docs/EFEITOS_SKILL.md.
#
# Este arquivo é o RELÓGIO: sabe em que instante cada camada entra e toca os sons. Quem desenha
# é arena3d/vfx_camadas_3d.gd. Nada aqui causa dano nem muda a luta.
#
# Fases de uma skill, sempre em segundos:
#   preparo   conta do começo da skill
#   impacto   conta do INSTANTE DO GOLPE (o mesmo "delay" da área; atraso negativo = antes dele)
#   saida     conta do fim (fim da área que dura, ou impacto + saida_apos)
#   acerto    na hora, em cada inimigo atingido
#   continuo  enquanto a skill mandar uma intensidade de 0 a 1 (skill_nivel)
#
# Quem chama usa mundo/fx.gd: skill(), skill_acerto(), skill_nivel(), skill_cancelar().

const PASTA := "res://data/efeitos_skill/"
const FASES := ["preparo", "impacto", "saida", "acerto", "continuo"]
const TIPOS := ["sprite", "corte", "anel", "muro", "particulas", "rastro", "luz", "cena", "som", "tremor", "penas", "confete"]
const CORES := ["cor", "nucleo", "cor_fim"]
const NIVEL_VALE_S := 0.3      # sem novo skill_nivel por este tempo, a camada contínua apaga
const FILA_MAX := 400          # sem cena 3D ninguém esvazia a fila: não deixa crescer

static var _arquivos := {}     # heroi -> dicionário do JSON
static var _prontas := {}      # "chave|variante" -> receita com modelos e cores resolvidos

var eventos: Array = []        # skills em andamento
var fila_visual: Array = []    # camadas prontas para o desenho 3D
var niveis := {}               # "id|chave" -> {m, chave, o, nivel, t}
var registro = null            # ferramentas: Array que recebe tudo o que disparou, com o instante
var relogio := 0.0
var pele: Callable             # main.gd: diz a skin do lutador neste PC, que vira a variante de cor da receita
var fora: Callable             # main.gd fora_da_tela: no Duelo Real, o que é de fora não aparece nem toca
var _som_rep := {}             # som -> [instante, repetições]
var _som_janela: Array = []    # instantes dos últimos sons de OUTROS lutadores


# ------------------------------------------------------------------ dados
static func limpar_cache() -> void:
	_arquivos.clear()
	_prontas.clear()


static func arquivo(heroi: String) -> Dictionary:
	if not _arquivos.has(heroi):
		var caminho := PASTA + heroi + ".json"
		var d = JSON.parse_string(FileAccess.get_file_as_string(caminho)) if FileAccess.file_exists(caminho) else null
		_arquivos[heroi] = d if d is Dictionary else {}
	return _arquivos[heroi]


static func limite(nome: String, reserva: float) -> float:
	return float((arquivo("_base").get("limites", {}) as Dictionary).get(nome, reserva))


static func existe(chave: String) -> bool:
	var p := chave.split("/")
	return p.size() == 2 and (arquivo(p[0]).get("skills", {}) as Dictionary).has(p[1])


# receita pronta para usar: modelos expandidos, "@cor" trocado pela paleta do herói/variante
static func receita(chave: String, variante := "") -> Dictionary:
	var id := chave + "|" + variante
	if _prontas.has(id):
		return _prontas[id]
	var r := {}
	if existe(chave):
		var p := chave.split("/")
		var arq := arquivo(p[0])
		var crua: Dictionary = arq["skills"][p[1]]
		var v: Dictionary = (arq.get("variantes", {}) as Dictionary).get(variante, {})
		var paleta: Dictionary = (arquivo("_base").get("paleta", {}) as Dictionary).duplicate()
		paleta.merge(arq.get("paleta", {}), true)
		paleta.merge(crua.get("paleta", {}), true)
		paleta.merge(v.get("paleta", {}), true)
		var modelos: Dictionary = (arquivo("_base").get("modelos", {}) as Dictionary).duplicate()
		modelos.merge(arq.get("modelos", {}), true)
		r = {"chave": chave, "escala": float(v.get("escala", 1.0)), "intensidade": float(v.get("intensidade", 1.0)),
			"vol_db": float(v.get("vol_db", 0.0)), "tom": float(v.get("tom", 1.0)),
			"impacto_s": float(crua.get("impacto_s", 0.0)), "saida_apos": float(crua.get("saida_apos", 0.12)),
			"aviso_padrao": bool(crua.get("aviso_padrao", true))}
		for fase in FASES:
			var camadas: Array = []
			var a_mais: Dictionary = (v.get("a_mais", {}) as Dictionary).get(p[1], {})   # camadas só desta skin
			# Uma variante pode substituir só uma fase inteira, sem tocar a receita do herói normal.
			var troca_fases: Dictionary = (v.get("substituir", {}) as Dictionary).get(p[1], {})
			for c in troca_fases.get(fase, crua.get(fase, [])) + a_mais.get(fase, []):
				for pronta in _expandir(c, modelos, 0):
					if str(pronta.get("tipo", "")) == "anel" and not pronta.has("terra"):
						pronta["terra"] = float(arq.get("terra", 0.0))   # 1 = as ondas deste herói racham o chão; 0 = energia rasteira
					for troca in v.get("cenas", []):   # a skin troca a cena inteira: {"de": a do herói, "cena": a da skin}
						if str(pronta.get("cena", "")) == str(troca["de"]):
							pronta["cena"] = troca["cena"]
					for troca in v.get("texturas", []):   # o mesmo para o desenho de uma camada: {"de": o do herói, "textura": o da skin}
						if str(pronta.get("textura", "")) == str(troca["de"]):
							pronta["textura"] = troca["textura"]
					camadas.append(_colorir(pronta, paleta))
			r[fase] = camadas
	_prontas[id] = r
	return r


# {"usa": "peca"} vira a peça de _base.json (ou do herói) com os campos escritos por cima.
# Uma peça pode ser uma lista de camadas: vale para todas.
static func _expandir(c: Dictionary, modelos: Dictionary, nivel: int) -> Array:
	if not c.has("usa"):
		return [c.duplicate(true)]
	var nome := str(c["usa"])
	if nivel > 4 or not modelos.has(nome):
		return []
	var por_cima := c.duplicate(true)
	por_cima.erase("usa")
	var atraso_extra := float(por_cima.get("atraso", 0.0))
	var saida: Array = []
	var base = modelos[nome]
	for item in (base if base is Array else [base]):
		for pronta in _expandir(item, modelos, nivel + 1):
			var soma := float(pronta.get("atraso", 0.0)) + atraso_extra   # atrasos somam: a peça mantém o ritmo dela
			pronta.merge(por_cima, true)
			pronta["atraso"] = soma
			saida.append(pronta)
	return saida


static func _colorir(c: Dictionary, paleta: Dictionary) -> Dictionary:
	for k in CORES:
		if c.has(k) and c[k] is String:
			var s := str(c[k])
			var alfa := 1.0
			if s.contains(":"):   # "@principal:0.5" = cor da paleta com 50% de opacidade
				alfa = float(s.get_slice(":", 1))
				s = s.get_slice(":", 0)
			if s.begins_with("@"):
				s = str(paleta.get(s.substr(1), "ffffff"))
			var cor := Color.html(s) if Color.html_is_valid(s) else Color.WHITE
			cor.a *= alfa
			c[k] = cor
	return c


# problemas de um arquivo de herói (teste automático e ferramenta de prova)
static func conferir(heroi: String) -> Array:
	var ruins: Array = []
	var arq := arquivo(heroi)
	if arq.is_empty():
		return ["%s: arquivo vazio ou JSON inválido" % heroi]
	var modelos: Dictionary = (arquivo("_base").get("modelos", {}) as Dictionary).duplicate()
	modelos.merge(arq.get("modelos", {}), true)
	var paletas: Array = [""]
	paletas.append_array((arq.get("variantes", {}) as Dictionary).keys())
	for sk in arq.get("skills", {}):
		var chave := "%s/%s" % [heroi, sk]
		var crua: Dictionary = arq["skills"][sk]
		for fase in FASES:
			for c in crua.get(fase, []):
				_conferir_usa(c, modelos, chave + " " + fase, ruins)
		for v in paletas:
			var r := receita(chave, v)
			var total := 0
			for fase in FASES:
				for c in r[fase]:
					total += 1
					var onde := "%s %s" % [chave, fase]
					var tipo := str(c.get("tipo", ""))
					if not tipo in TIPOS:
						ruins.append("%s: tipo desconhecido '%s'" % [onde, tipo])
					elif tipo == "som" and str(c.get("som", "")) == "":
						ruins.append("%s: camada de som sem nome" % onde)
					elif tipo == "som" and not som_existe(str(c["som"])):
						ruins.append("%s: som '%s' não existe em assets/sfx" % [onde, c["som"]])
					elif tipo == "rastro" and str(c.get("osso", "")) == "":
						ruins.append("%s: rastro sem osso" % onde)
					for arq_tex in ["textura", "ruido", "cena"]:
						if c.has(arq_tex) and str(c[arq_tex]) != "" and not ResourceLoader.exists(caminho_arte(str(c[arq_tex]))):
							ruins.append("%s: arte não encontrada: %s" % [onde, c[arq_tex]])
			if total == 0 and v == "":
				ruins.append("%s: skill sem nenhuma camada" % chave)
			if total > int(limite("camadas_por_skill", 24.0)) and v == "":
				ruins.append("%s: %d camadas, o máximo é %d" % [chave, total, int(limite("camadas_por_skill", 24.0))])
	return ruins


static func _conferir_usa(c: Dictionary, modelos: Dictionary, onde: String, ruins: Array) -> void:
	if c.has("usa") and not modelos.has(str(c["usa"])):
		ruins.append("%s: peça '%s' não existe" % [onde, c["usa"]])


# "ue_fonte/T_VFX_Mascara_Anel" -> res://assets/vfx/ue_fonte/T_VFX_Mascara_Anel.png
static func caminho_arte(nome: String) -> String:
	if nome.begins_with("res://"):
		return nome
	return "res://assets/vfx/" + nome + ("" if nome.get_extension() != "" else ".png")


static func som_existe(nome: String) -> bool:
	for sufixo in ["", "_1"]:
		for ext in [".ogg", ".wav", ".mp3"]:
			if ResourceLoader.exists("res://assets/sfx/" + nome + sufixo + ext):
				return true
	return false


# ------------------------------------------------------------------ disparo
# o: impacto (s), saida (s, contada do começo), x/y (centro da área), angulo, raio_px, variante
func disparar(chave: String, m, o: Dictionary = {}) -> void:
	o = _com_pele(m, o)
	var r := receita(chave, str(o.get("variante", "")))
	if r.is_empty():
		return
	var imp := maxf(0.0, float(o.get("impacto", r["impacto_s"])))
	var fim := maxf(imp, float(o.get("saida", imp + float(r["saida_apos"]))))
	var ev := {"chave": chave, "m": m, "o": o, "r": r, "t": 0.0, "imp": imp, "fim": fim, "pend": []}
	for par in [["preparo", 0.0], ["impacto", imp], ["saida", fim]]:
		for c in r[par[0]]:
			ev["pend"].append({"em": maxf(0.0, float(par[1]) + float(c.get("atraso", 0.0))), "fase": par[0], "c": c})
	(ev["pend"] as Array).sort_custom(func(a, b): return a["em"] < b["em"])
	eventos.append(ev)


# quem chamou não disse a variante: vale a skin que este PC mostra no corpo do lutador
func _com_pele(m, o: Dictionary) -> Dictionary:
	if m == null or str(o.get("variante", "")) != "" or not pele.is_valid():
		return o
	var id := str(pele.call(m))
	return o if id == "" else o.merged({"variante": id}, true)


func acertou(chave: String, m, alvo, o: Dictionary = {}) -> void:
	o = _com_pele(m, o)
	var r := receita(chave, str(o.get("variante", "")))
	if r.is_empty() or alvo == null or (r["acerto"] as Array).is_empty():
		return
	var ev := {"chave": chave, "m": m, "o": o, "r": r, "t": 0.0, "imp": 0.0, "fim": 0.0, "pend": [], "alvo": alvo}
	for c in r["acerto"]:
		ev["pend"].append({"em": maxf(0.0, float(c.get("atraso", 0.0))), "fase": "acerto", "c": c})
	eventos.append(ev)


func nivel(chave: String, m, valor: float, o: Dictionary = {}) -> void:
	o = _com_pele(m, o)
	if m == null or receita(chave, str(o.get("variante", ""))).is_empty():
		return
	var id := "%d|%s" % [m.get_instance_id(), chave]
	if not niveis.has(id):
		niveis[id] = {"m": m, "chave": chave, "som_t": {}}
	var n: Dictionary = niveis[id]
	n["o"] = o
	n["nivel"] = clampf(valor, 0.0, 1.0)
	n["t"] = NIVEL_VALE_S if valor > 0.0 else 0.0


# corta o que ainda não aconteceu (ex.: canalização interrompida). chave vazia = todas do lutador
func cancelar(m, chave := "") -> void:
	eventos = eventos.filter(func(e): return e["m"] != m or (chave != "" and e["chave"] != chave))
	for id in niveis.keys():
		if niveis[id]["m"] == m and (chave == "" or niveis[id]["chave"] == chave):
			niveis.erase(id)
	_enfileirar({"cancelar": true, "m": m, "chave": chave})


# ------------------------------------------------------------------ relógio
# main.gd chama uma vez por quadro com o DT do jogo (pausa do golpe e câmera lenta já aplicadas),
# no anfitrião e no convidado: cada PC toca o som pela distância do próprio herói.
func passo(g, dt: float) -> void:
	relogio += dt
	for ev in eventos:
		ev["t"] += dt
		var pend: Array = ev["pend"]
		while not pend.is_empty() and float(pend[0]["em"]) <= float(ev["t"]) + 0.0001:
			var p: Dictionary = pend.pop_front()
			_soltar(g, ev, p["c"], str(p["fase"]))
	eventos = eventos.filter(func(e): return not e["pend"].is_empty())
	for id in niveis.keys():
		var n: Dictionary = niveis[id]
		n["t"] = float(n["t"]) - dt
		var m = n["m"]
		if float(n["t"]) <= 0.0 or not is_instance_valid(m) or m.hp <= 0.0:
			niveis.erase(id)
			continue
		var r := receita(str(n["chave"]), str(n["o"].get("variante", "")))
		var i := 0
		for c in r["continuo"]:
			if str(c["tipo"]) == "som" and not (fora.is_valid() and fora.call(m)):
				var falta: float = float(n["som_t"].get(i, 0.0)) - dt
				if falta <= 0.0:
					falta = float(c.get("intervalo_s", 0.4))
					_som(g, {"m": m, "o": n["o"], "r": r, "chave": n["chave"], "t": 0.0}, c, m.x, m.y, linear_to_db(maxf(0.05, float(n["nivel"]))), "continuo")
				n["som_t"][i] = falta
			i += 1


func _soltar(g, ev: Dictionary, c: Dictionary, fase: String) -> void:
	var m = ev["m"]
	if m != null and not is_instance_valid(m):
		return
	if fora.is_valid() and m != null and fora.call(m):
		return
	var o: Dictionary = ev["o"]
	var alvo = ev.get("alvo")
	var ancora := str(c.get("ancora", "alvo" if fase == "acerto" else "dono"))
	var preso := ancora == "dono" or ancora == "osso"
	if preso and (m == null or (m.hp <= 0.0 and fase != "acerto")):
		if m != null or not o.has("x"):
			return   # caiu antes do golpe: nada sai do corpo dele
		ancora = "ponto"
	var x := float(o.get("x", m.x if m != null else 0.0))
	var y := float(o.get("y", m.y if m != null else 0.0))
	if ancora == "alvo" and alvo != null:
		x = alvo.x
		y = alvo.y
	elif preso and ancora != "ponto":
		x = m.x
		y = m.y
	if registro != null:
		registro.append({"em": relogio, "t": ev["t"], "imp": ev["imp"], "chave": ev["chave"], "fase": fase, "c": c})
	match str(c["tipo"]):
		"som":
			_som(g, ev, c, x, y, 0.0, fase)
		"tremor":
			_tremor(g, ev, c, fase, x, y)
		_:
			var ang := float(o.get("angulo", m.f if m != null else 0.0))
			if fase == "acerto" and alvo != null and m != null and alvo != m:
				ang = atan2(alvo.y - m.y, alvo.x - m.x)
			var pedido := {"c": c, "m": m, "alvo": alvo, "x": x, "y": y, "ang": ang, "ancora": ancora,
				"raio_px": float(o.get("raio_px", 72.0)), "escala": float(ev["r"]["escala"]),
				"intensidade": float(ev["r"]["intensidade"]), "chave": ev["chave"], "fase": fase,
				"ativa": maxf(0.0, float(ev["imp"]) - float(ev["t"]))}   # quanto falta para o golpe (cenas com andar())
			# Receitas compartilhadas distinguem a tecla pela variante já enviada.
			var variante := str(o.get("variante", ""))
			if variante.begins_with("nota_"):
				pedido["tecla"] = variante.trim_prefix("nota_")
			if bool(c.get("ate_impacto", false)):
				pedido["vida"] = maxf(0.05, float(ev["imp"]) - float(ev["t"])) + float(c.get("sobra_s", 0.0))   # sobra_s: emenda com a receita seguinte
			elif bool(c.get("ate_saida", false)):
				pedido["vida"] = maxf(0.05, float(ev["fim"]) - float(ev["t"]))
			_enfileirar(pedido)


## Onda solta no chão, sem receita (mundo/fx.gd ring() na partida 3D).
func onda_chao(x: float, y: float, raio: float, cor: Color, vida: float) -> void:
	_enfileirar({"c": {"tipo": "anel", "ancora": "ponto", "tamanho_raios": 1.0, "entra": 0.02, "sai": 0.4, "cor": Color(cor, 0.9), "nucleo": cor.lightened(0.55)},
		"m": null, "alvo": null, "x": x, "y": y, "ang": 0.0, "ancora": "ponto", "raio_px": raio, "escala": 1.0, "intensidade": 1.0,
		"chave": "", "fase": "impacto", "ativa": 0.0, "vida": vida})


func _enfileirar(p: Dictionary) -> void:
	fila_visual.append(p)
	if fila_visual.size() > FILA_MAX:
		fila_visual = fila_visual.slice(-FILA_MAX)


# ------------------------------------------------------------------ som
# volume final = camada + variante + distância + repetição + (outro lutador: um pouco mais baixo).
# O teto e o limitador continuam em mundo/sfx.gd e data/audio.json.
func _som(g, ev: Dictionary, c: Dictionary, x: float, y: float, extra_db: float, fase: String) -> void:
	if g == null or g.sfx == null:
		return
	var meu: bool = not g.P.is_empty() and (ev["m"] == g.P[0] or ev.get("alvo") == g.P[0])
	if bool(c.get("so_dono", false)) and not meu:
		return
	var nome := str(c["som"])
	var dist: float = g.dist_db(x, y)
	if dist <= -60.0:
		return
	if not meu:
		# briga cheia: só os primeiros sons da janela tocam; preparo e saída dos outros cedem antes
		var janela := limite("som_janela_s", 0.12)
		_som_janela = _som_janela.filter(func(t): return relogio - float(t) < janela)
		var cabe := int(limite("som_outros_por_janela", 5.0))
		if fase != "impacto":
			cabe = maxi(1, int(cabe * 0.5))
		if _som_janela.size() >= cabe:
			return
		_som_janela.append(relogio)
	var queda := 0.0
	if bool(c.get("cansa", true)):
		var ant: Array = _som_rep.get(nome, [-99.0, 0])
		var vezes := int(ant[1]) + 1 if relogio - float(ant[0]) < limite("som_repete_janela_s", 1.3) else 0
		_som_rep[nome] = [relogio, vezes]
		queda = minf(limite("som_repete_max_db", 5.0), vezes * limite("som_repete_db", 1.0))
	var vol := float(c.get("vol_db", 0.0)) + float(ev["r"]["vol_db"]) + dist + extra_db - queda
	if not meu:
		vol += limite("som_outros_db", -3.0)
	var tom := float(c.get("tom", 1.0)) * float(ev["r"]["tom"])
	var varia := float(c.get("tom_varia", 0.03))
	tom *= randf_range(1.0 - varia, 1.0 + varia)
	# o convidado roda esta mesma receita no PC dele: não grava, senão tocaria duas vezes
	var gravando = g.sfx.rec
	var bias: float = g.sfx.bias
	g.sfx.rec = null
	g.sfx.bias = 0.0
	g.sfx.play(nome, vol, tom)
	g.sfx.rec = gravando
	g.sfx.bias = bias


func _tremor(g, ev: Dictionary, c: Dictionary, fase: String, x: float, y: float) -> void:
	if g == null or g.P.is_empty():
		return
	var m = ev["m"]
	var d := Vector2(x - g.P[0].x, y - g.P[0].y).length() / 24.0
	var alcance := float(c.get("alcance_m", 9.0))
	if d >= alcance:
		return
	var f := float(c.get("forca", 4.0)) * (1.0 - d / alcance) * (1.0 if m == g.P[0] else 0.6)
	g.fx.tremor_local(minf(f, limite("tremor_max", 9.0)))
	# impacto sem hitstop: onde a receita pedia pausa_s, entra distorção com a mesma
	# quantidade do prisma da Aurelia, no formato, tamanho, direção e duração da skill.
	# A Aurelia já tem o prisma dela nas receitas, não duplica.
	var pausa := float(c.get("pausa_s", 0.0))
	if pausa <= 0.0 or str(ev["chave"]).begins_with("aurelia/"):
		return
	_distorcao_impacto(ev, fase, pausa, x, y)


# formato pelo desenho da própria skill: anel e explosão viram círculo, corte vira arco,
# projétil vira linha, leque vira cone, mordida e centelha viram ponto.
const DISTORCAO_LINHA := ["sirius/q", "sirius/cacada", "tekton/prisma", "solenne/q", "solenne/s",
	"vorana/q", "gravion/lanca", "gravion/e", "anthares/e", "daiken/q1"]
const DISTORCAO_CONE := ["daiken/onda", "solenne/r", "anthares/q", "ves/sombra"]
const DISTORCAO_PONTO := ["sirius/centelha", "sirius/presas", "sirius/presas_juntas", "sirius/estouro"]


func _distorcao_impacto(ev: Dictionary, fase: String, pausa: float, x: float, y: float) -> void:
	var m = ev["m"]
	var alvo = ev.get("alvo")
	var o: Dictionary = ev["o"]
	var chave := str(ev["chave"])
	var formato := 1   # arco de corte, o acerto corpo a corpo comum
	if chave in DISTORCAO_LINHA:
		formato = 2
	elif chave in DISTORCAO_CONE:
		formato = 3
	elif chave in DISTORCAO_PONTO:
		formato = 4
	elif fase != "acerto":
		formato = 0   # impacto e saída de área: círculo da explosão
	# tamanho acompanha a maior camada visual da mesma fase, na medida da Aurelia:
	# o plano da cena tem 2 m, entao tamanho_m e metade do diametro final. Sem o
	# teto, camada de 6 a 8 m virava disco de 12 a 16 m grudado no boneco.
	var tam := 0.0
	var frente := 0.0
	for irma in ev["r"][fase]:
		if str(irma.get("tipo", "")) in ["anel", "muro"]:
			formato = 0
		tam = maxf(tam, float(irma.get("tamanho_m", 0.0)))
		frente = maxf(frente, float(irma.get("frente_m", 0.0)))
	var raio_m := float(o.get("raio_px", 72.0)) / 24.0
	if tam <= 0.0:
		tam = raio_m * 2.0
	tam = clampf(tam * 0.5, 0.65, 1.2)
	var ang := float(o.get("angulo", m.f if m != null else 0.0))
	if fase == "acerto" and alvo != null and m != null and alvo != m:
		ang = atan2(alvo.y - m.y, alvo.x - m.x)
	# ponto da skill, nao centro do boneco: acerto nasce na borda do alvo voltada
	# para quem bateu, area nasce no centro que a skill informou e golpe sem ponto
	# nasce a frente do dono, onde a arma ou o leque passa.
	var px := x
	var py := y
	if fase == "acerto" and alvo != null:
		px = alvo.x - cos(ang) * 15.0
		py = alvo.y - sin(ang) * 15.0
	elif o.has("x") and o.has("y"):
		px = float(o["x"])
		py = float(o["y"])
	elif m != null:
		var alcance := frente if frente > 0.0 else 1.15
		px = m.x + cos(ang) * alcance * 24.0
		py = m.y + sin(ang) * alcance * 24.0
	_enfileirar({"c": {"tipo": "cena", "cena": "res://assets/efeitos/distorcao_impacto.tscn",
			"formato_distorcao": formato, "tamanho_m": tam,
			"altura_m": 0.45 if fase == "acerto" else 0.12, "importancia": "essencial"},
		"m": m, "alvo": alvo, "x": px, "y": py, "ang": ang, "ancora": "ponto",
		"raio_px": float(o.get("raio_px", 72.0)), "escala": float(ev["r"]["escala"]),
		"intensidade": 1.0, "chave": chave, "fase": fase, "ativa": 0.0,
		"vida": clampf(0.2 + pausa * 2.0, 0.2, 0.4)})
