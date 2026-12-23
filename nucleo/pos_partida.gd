extends RefCounted
# Um registro por vaga estável, mesmo quando o duelo recria os lutadores.
# Só a simulação local/anfitriã escreve. A tela lê uma cópia sem referências.
const ACC := preload("res://nucleo/accounts.gd")
const COL := preload("res://nucleo/colecao.gd")
const METRICAS := {"dano":"Dano", "recebido":"Recebido", "cura":"Cura", "abs":"Absorvido", "ouro":"Prata", "k":"Abates", "a":"Assist.", "cc":"Controle", "oferta":"Escudo"}
const PESOS := {"dano":22, "acoes":22, "protecao":20, "cc":10, "baus":10, "vida":11, "ouro":5}
const MOTIVOS := {"dano":"de dano", "acoes":"abates + assist.", "protecao":"cura + absorção", "cc":"controles", "baus":"baús", "vida":"do tempo vivo", "ouro":"de Prata"}
const RECORDES := {"dano":"Maior Dano", "cura":"Curandeiro", "abs":"Muralha", "a":"Estrategista", "cc":"Guardião", "baus":"Explorador", "ouro":"Mão de Ouro", "k":"Caçador"}
const REGRAS := {
	"MVP":"Maior pontuação de contribuição da partida.",
	"Maior Dano":"Liderou em dano à vida de adversários.",
	"Curandeiro":"Recuperou mais vida efetiva.",
	"Muralha":"Absorveu mais dano com escudos.",
	"Estrategista":"Liderou em assistências.",
	"Guardião":"Aplicou mais controles de grupo.",
	"Explorador":"Abriu mais baús no Caos.",
	"Mão de Ouro":"Recebeu mais Prata base da partida.",
	"Caçador":"Liderou em abates.",
	"Primeiro Sangue":"Conseguiu o primeiro abate creditado.",
	"Imortal":"Participou de abate sem morrer.",
	"Incansável":"Fez três abates seguidos ou mais.",
	"Ascendente":"Concluiu a partida na Arena."
}
var dados := []
var tempo := 0.0
var primeiro := -1
var abates_caos := 0
var final := {}
var ativo := false

func iniciar() -> void:
	dados = []
	final = {}
	tempo = 0.0
	primeiro = -1
	abates_caos = 0
	ativo = true

func linha(i:int) -> Dictionary:
	while dados.size() <= i:
		dados.append({"id":dados.size(), "k":0, "d":0, "a":0, "serie":0, "recorde":0,
			"morto":0.0, "dano":0.0, "recebido":0.0, "cura":0.0, "abs":0.0,
			"oferta":0.0, "cc":0, "baus":0})
	return dados[i]

func somar(g, m, campo:String, valor = 1) -> void:
	if not ativo or valor <= 0 or m == null:
		return
	var i:int = g.P.find(m)
	if i >= 0:
		var r := linha(i)
		r[campo] += valor

func passo(g, dt:float) -> void:
	if ativo and g.round_end_t < 0:
		tempo += dt
		for m in g.P:
			if m.hp <= 0:
				somar(g, m, "morto", dt)

func queda(g, vitima, autor, ajudantes:Array) -> void:
	if not ativo or not g.P.has(vitima):
		return
	var v := linha(g.P.find(vitima))
	v.d += 1
	v.serie = 0
	for f in ajudantes:
		somar(g, f, "a")
	var i:int = g.P.find(autor)
	if i >= 0:
		if g.mode == "ffa":
			abates_caos += 1
		if primeiro < 0:
			primeiro = i
		var r := linha(i)
		r.k += 1
		r.serie += 1
		r.recorde = maxi(r.recorde, r.serie)

## Ouro base da linha (antes do limite do dia): Caos e Ascensão usam a mesma tabela que paga
## a conta (nucleo/colecao.gd, docs/ECONOMIA.md); 1x1 e 3x3 a fórmula antiga.
static func _ouro_base(caos: bool, lugar: int, r: Dictionary, tempo: float) -> int:
	if caos:
		return int(COL.ouro_partida({"win": lugar == 1, "rank": lugar, "k": int(r.k), "a": int(r.a),
			"dmg": float(r.get("dano", 0)), "dur": tempo}, {})["total"])
	return ACC.ouro_partida(lugar == 1, r.k, r.a)


func fechar(g) -> void:
	if not final.is_empty():
		return
	ativo = false
	var caos:bool = g.mode == "ffa"
	var rede:bool = g.net.role == "host" and g.net.in_match
	var lista := []
	for i in g.P.size():
		var m = g.P[i]
		var r := linha(i).duplicate()
		var humano:bool = (i == 0 and g.acc_name != "") or m.peer > 1
		var lv := 0
		if humano:
			if rede:
				lv = g.net.players.get(1 if i == 0 else m.peer, {}).get("lv", 0)
			elif g.accounts != null and g.prof.has("xp"):
				lv = g.accounts.level_of(g.prof.xp)[0]
		var venc:int = g.vencedor_pontos_final()
		var lugar:int = (1 if venc == m.team else 2) if venc != -2 else 1
		var pontos:int = g.pontos_do_time(m.team)
		if caos:
			# Caos: placar do boletim é a soma dos pontos do lado (dupla soma os dois)
			pontos = 0
			for o in g.P:
				if o.team == m.team:
					pontos += int(o.pts)
			# lugar da dupla pelo placar somado do lado, empate divide o lugar
			lugar = 1
			var vistos := {}
			for o in g.P:
				if o.team == m.team or vistos.has(o.team):
					continue
				vistos[o.team] = true
				var soma_o := 0
				for x in g.P:
					if x.team == o.team:
						soma_o += int(x.pts)
				if soma_o > pontos:
					lugar += 1
		r.merge({"nome":m.pname if m.pname != "" else "Jogador", "cls":m.cls, "icone":str(m.icone), "moldura":str(m.get("moldura_eq")), "adorno":str(m.get("adorno_eq")),
			"heroi":g.CLS.get(m.cls,{}).get("name",m.cls), "time":m.team, "lv":lv,
			"lugar":lugar, "pontos":pontos, "primeiro":i == primeiro,
			"ouro":_ouro_base(caos, lugar, r, tempo) if humano and not g.adm_used else -1})
		for k in ["dano","recebido","cura","abs","oferta"]:
			r[k] = roundi(r[k])
		lista.append(r)
	final = apurar(lista, tempo, abates_caos if caos else -1)
	final.merge({"mapa":"Mapa base" if g.render3d else {"ceu":"Céu","vulcao":"Vulcão"}.get(g.map_name,g.map_name.capitalize()),
		"modo":("Ascensão" if g.render3d else ("Caos em duplas" if g.ffa_duplas else "Caos")) if caos else g.mode,
		"caos":caos, "rede":rede})

static func total(lista:Array, time_id:int, chave:String) -> int:
	var soma := -1
	for r in lista:
		if r.time == time_id and r[chave] >= 0:
			soma = maxi(0, soma) + r[chave]
	return soma

static func ordem(lista:Array, chave:String) -> Array:
	var copia := lista.duplicate()
	copia.sort_custom(func(a,b): return a.id < b.id if a[chave] == b[chave] else a[chave] > b[chave])
	return copia

static func fracao(valor:float, teto:float) -> float:
	return clampf(valor/teto,0,1) if teto > 0 else 0.0

static func apurar(lista:Array, duracao:float, abates_arena := -1) -> Dictionary:
	var maximos := {}
	var lideres := {}
	var ricos := 0
	for r in lista:
		r.acoes = r.k + r.a
		r.protecao = r.cura + r.abs
		r.vida = (1.0 - fracao(r.morto,duracao)) / (1.0 + r.d) if duracao > 0.0 else 0.0
		r.part = roundi(100*fracao(r.acoes,abates_arena if abates_arena >= 0 else total(lista,r.time,"k")))
		ricos += int(r.ouro >= 0)
		for chave in PESOS.keys() + RECORDES.keys():
			maximos[chave] = maxf(maximos.get(chave,0),r[chave])
	for r in lista:
		var partes := []
		r.nota = 0
		for chave in PESOS:
			# Ouro só entra no cálculo em salas onde todos têm conta.
			if chave == "ouro" and ricos != lista.size():
				continue
			var pontos := roundi(PESOS[chave]*1000*fracao(r[chave],maximos[chave]))
			r.nota += pontos
			if pontos > 0:
				var num := "%d%%" % roundi(100*(1-fracao(r.morto,duracao))) if chave == "vida" else str(r[chave])
				partes.append({"peso":pontos,"txt":num+" "+MOTIVOS[chave]})
		partes.sort_custom(func(a,b): return a.peso > b.peso if a.peso != b.peso else a.txt < b.txt)
		r.motivos = partes.slice(0,3).map(func(p):return p.txt)
	var ranking := ordem(lista,"nota")
	for r in ranking:
		if not lideres.has(r.time):
			lideres[r.time] = r.id
		r.lider = lideres[r.time] == r.id and lista.filter(func(o):return o.time == r.time).size() > 1
		var premios := []
		if r.id == ranking[0].id:
			premios.append("MVP")
		if r.primeiro:
			premios.append("Primeiro Sangue")
		if r.d == 0 and r.acoes > 0:
			premios.append("Imortal")
		if r.recorde >= 3:
			premios.append("Incansável")
		for chave in RECORDES:
			if r[chave] > 0 and r[chave] == maximos[chave] and (chave != "ouro" or ricos > 1):
				premios.append(RECORDES[chave])
		r.premios = premios if not premios.is_empty() else ["Ascendente"]
	return {"lista":lista,"tempo":duracao,"mvp":ranking[0].id,"maximos":maximos}
