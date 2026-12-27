extends RefCounted
# Toque no básico ataca uma vez. Segurar mostra o alcance e, com "Atacar ao segurar" ligado, repete o ataque.

const CB := preload("res://nucleo/clique_basico.gd")
const DT := 1.0 / 60.0


# roda `seg` segundos com o botão nesse estado; devolve quantos ataques saíram.
# est: {cd, recarga}; a recarga de mentira sobe quando `fogo` encontra o básico pronto.
static func _rodar(c, est: Dictionary, apertado: bool, seg: float, livre := true, direto := false, repetir := true) -> int:
	var n := 0
	for i in int(round(seg / DT)):
		est["cd"] = maxf(0.0, float(est["cd"]) - DT)
		c.passo(apertado, livre, direto, repetir, est["cd"] <= 0.0, est["cd"], DT)
		if c.fogo and est["cd"] <= 0.0:
			n += 1
			est["cd"] = est["recarga"]
	return n


static func rodar(sim) -> Array:
	var pr: Array = []
	var c = CB.new()
	var est := {"cd": 0.0, "recarga": 0.2}
	var n := _rodar(c, est, true, 0.08) + _rodar(c, est, false, 1.0)
	if n != 1:
		pr.append("Clique básico: um toque deu %d ataques, era 1" % n)
	c.passo(true, true, false, true, true, 0.0, DT)
	if not c.fogo:
		pr.append("Clique básico: apertar não atacou na hora")
	n = _rodar(c, est, true, 1.5)
	if n < 7 or n > 8 or not c.mirando:
		pr.append("Clique básico: segurar 1,5 s com recarga de 0,2 s deu %d ataques (mirando=%s)" % [n, c.mirando])
	n = _rodar(c, est, false, 1.0)
	if n != 0 or c.mirando:
		pr.append("Clique básico: continuou atacando %d vezes depois de soltar" % n)
	est["cd"] = 0.25
	n = _rodar(c, est, true, 0.05) + _rodar(c, est, false, 1.0)
	if n != 1:
		pr.append("Clique básico: toque no fim da recarga deu %d ataques, era 1" % n)
	est["cd"] = 3.0
	n = _rodar(c, est, true, 0.05) + _rodar(c, est, false, 4.0)
	if n != 0:
		pr.append("Clique básico: toque longe do fim da recarga ficou guardado")
	# apertado em cima de um menu e solto depois que ele fechou: não ataca
	n = _rodar(c, est, true, 0.05, false) + _rodar(c, est, true, 0.05) + _rodar(c, est, false, 0.5)
	if n != 0:
		pr.append("Clique básico: clique no menu virou ataque")
	# herói que carrega: o botão vai direto e o círculo aparece junto
	c.passo(true, true, true, false, true, 0.0, DT)
	if not c.fogo:
		pr.append("Clique básico: herói de carga não recebeu o botão na hora")
	_rodar(c, est, true, 0.4, true, true)
	if not (c.fogo and c.mirando):
		pr.append("Clique básico: herói de carga segurando ficou sem carga ou sem círculo")
	# opção desligada: segurar só mostra o alcance, o toque ataca ao soltar
	c = CB.new()
	est["cd"] = 0.0
	n = _rodar(c, est, true, 1.5, true, false, false)
	if n != 0 or not c.mirando:
		pr.append("Clique básico: com a opção desligada, segurar atacou %d vezes (mirando=%s)" % [n, c.mirando])
	n = _rodar(c, est, false, 1.0, true, false, false)
	if n != 0:
		pr.append("Clique básico: com a opção desligada, soltar depois de segurar atacou %d vezes" % n)
	n = _rodar(c, est, true, 0.08, true, false, false) + _rodar(c, est, false, 1.0, true, false, false)
	if n != 1:
		pr.append("Clique básico: com a opção desligada, um toque deu %d ataques, era 1" % n)
	if sim.UIPA.CFG.padroes().get("atacar_segurando") != true:
		pr.append("Clique básico: 'Atacar ao segurar' precisa nascer ligado")
	# todo herói tem um alcance de básico para desenhar
	var L = load("res://nucleo/lutador.gd")
	for cls in sim.SK:
		var m = L.new()
		m.cls = cls
		if sim.alcance_do_basico(m) < 20.0:
			pr.append("Clique básico: %s sem alcance de básico" % cls)
	if pr.is_empty():
		print("   clique básico: toque ataca, segurar continua batendo, 0 problema(s)")
	return pr
