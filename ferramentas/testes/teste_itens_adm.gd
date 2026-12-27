extends RefCounted
# Conta de administrador usa a coleção inteira sem comprar: skins, molduras, adornos, imagens de
# perfil, títulos e Mercado. Nada é gravado no perfil, e quem não é administrador não ganha nada.
# Devolve a lista de problemas (vazia = tudo certo).

const COL := preload("res://nucleo/colecao.gd")
const PRG := preload("res://nucleo/progress.gd")
const GOLD := preload("res://nucleo/loja_gold.gd")
const UICITY := preload("res://interface/ui_city.gd")
const D := preload("res://interface/hub/dados.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Itens do administrador: " + s)
	var guardado := {"prof": sim.prof, "acc_name": sim.acc_name, "acc_title": sim.acc_title, "is_adm": sim.is_adm}
	sim.acc_name = "ContaTeste"
	sim.acc_title = ""
	sim.prof = {"colecao": [], "equip": {}, "gold": 500}

	sim.is_adm = false
	var bloqueados := _bloqueados(sim)
	for cat in ["titulos", "icones", "skins", "molduras", "adornos", "mercado"]:
		if bloqueados[cat].is_empty():
			falha.call("conta comum já tem tudo em %s" % cat)
	var antes: Dictionary = sim.prof.duplicate(true)

	sim.is_adm = true
	bloqueados = _bloqueados(sim)
	for cat in bloqueados:
		if not bloqueados[cat].is_empty():
			falha.call("%s ainda bloqueado: %s" % [cat, str(bloqueados[cat])])
	for c in GOLD.cfg().get("conjuntos", []):
		if not GOLD.possui(sim.prof, c):
			falha.call("a vitrine de Gold ainda cobra por %s" % c["id"])
	for it in UICITY.a_venda(sim):
		if not UICITY.tem_item(sim, str(it["id"])):
			falha.call("o Mercado ainda cobra por %s" % it["id"])
	var titulos: Array = PRG.titles(sim.prof, sim.acc_name, D.nomes_herois(sim))
	for t in titulos:
		if titulos.count(t) > 1:
			falha.call("título repetido: " + str(t))
	if COL.itens(sim.prof, "icones", "ContaTeste", {}, "").any(func(x): return x["id"] == COL.icones_de_carta()[0]["id"]):
		falha.call("imagem de carta voltou a aparecer")
	if COL.garantir_numero_pioneiro(sim.prof, "ContaTeste", "user://teste_pioneiros_adm.cfg") != 0:
		falha.call("gastou um número de pioneiro")
	if sim.prof != antes:
		falha.call("mexeu no perfil: " + str(sim.prof))
	for cat in ["skins", "molduras", "adornos", "icones", "mercado"]:
		var novos: Array = COL.itens(sim.prof, cat, "ContaTeste", {}, "").filter(func(x): return not x["equipado"])
		if not COL.equipar(sim.prof, cat, novos.back(), "")["ok"]:
			falha.call("não equipou %s" % novos.back()["id"])

	sim.is_adm = false
	if COL.possui(sim.prof, "moldura_chama") or _bloqueados(sim)["skins"].is_empty():
		falha.call("continuou liberado depois de sair da conta de administrador")
	for k in guardado:
		sim.set(k, guardado[k])
	return problemas


## Por categoria, os ids que a conta aberta ainda não pode usar (a mesma lista que a Coleção mostra).
static func _bloqueados(sim) -> Dictionary:
	var out := {}
	for cat in COL.CATEGORIAS:
		out[cat] = D.itens(sim, cat).filter(func(x): return not x["tem"]).map(func(x): return x["id"])
	return out
