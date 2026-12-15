extends RefCounted
# Testes da roda de emotes (segurar T): validação de rede, antispam, direção da roda,
# dados em data/emotes.json e o balão gravado no lutador pelo anfitrião/local.
# Devolve a lista de problemas (vazia = tudo certo).

const VAL := preload("res://rede/validacao.gd")
const EMOTES := preload("res://nucleo/emotes.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Emotes: " + s)

	# dados: 6 emoções na mesma ordem da roda e da validação
	var ids_json: Array = []
	for e in EMOTES.cfg().get("emocoes", []):
		ids_json.append(str(e.get("id", "")))
	if ids_json != EMOTES.IDS:
		falha.call("data/emotes.json fora da ordem da roda: %s" % str(ids_json))
	if VAL.EMOTE_IDS != EMOTES.IDS:
		falha.call("rede/validacao.gd aceita ids diferentes da roda")
	if not is_equal_approx(EMOTES.num("duracao_balao", 0.0), 2.0):
		falha.call("duracao_balao devia ser 2.0")
	if not is_equal_approx(EMOTES.num("antispam", 0.0), 1.5):
		falha.call("antispam devia ser 1.5")
	if not ResourceLoader.exists(str(EMOTES.cfg().get("config", {}).get("imagem_base", ""))):
		falha.call("imagem_base do mascote não existe")

	# validação: só id conhecido passa
	for id in EMOTES.IDS:
		if VAL.limpar_emote(id) != id:
			falha.call("emote válido recusado: " + id)
	for lixo in ["", "gg", "FELIZ", 123, null, ["feliz"], {"id": "feliz"}]:
		if VAL.limpar_emote(lixo) != "":
			falha.call("emote inválido aceito: %s" % str(lixo))

	# antispam de rede: 1 a cada 1,5 s por peer, um peer não bloqueia o outro
	var estado := {}
	if not VAL.pode_emotar(estado, 7, 10.0, 1.5):
		falha.call("primeiro emote bloqueado")
	if VAL.pode_emotar(estado, 7, 10.5, 1.5) or VAL.pode_emotar(estado, 7, 11.4, 1.5):
		falha.call("spam de emote passou dentro de 1,5 s")
	if not VAL.pode_emotar(estado, 8, 10.5, 1.5):
		falha.call("um peer bloqueou o emote do outro")
	if not VAL.pode_emotar(estado, 7, 11.5, 1.5):
		falha.call("emote continuou bloqueado depois de 1,5 s")

	# roda: centro cancela, cada direção cai no slot certo (topo = feliz, horário)
	if EMOTES.escolha_por_vetor(Vector2.ZERO, 34.0) != "":
		falha.call("centro da roda devia cancelar")
	if EMOTES.escolha_por_vetor(Vector2(10, -10), 34.0) != "":
		falha.call("zona morta da roda devia cancelar")
	for i in range(EMOTES.IDS.size()):
		var v := Vector2.from_angle(EMOTES.angulo_do_slot(i)) * 118.0
		if EMOTES.escolha_por_vetor(v, 34.0) != EMOTES.IDS[i]:
			falha.call("direção do slot %d caiu em %s" % [i, EMOTES.escolha_por_vetor(v, 34.0)])

	# anfitrião/local grava o balão e o antispam segura o segundo emote
	var m = sim.Fighter.new()
	sim.tocar_emote(m, "rindo")
	if m.emote != "rindo" or not is_equal_approx(m.emote_t, 2.0):
		falha.call("balão não gravou no lutador (%s, %.2f)" % [m.emote, m.emote_t])
	sim.tocar_emote(m, "bravo")
	if m.emote != "rindo":
		falha.call("antispam local deixou trocar o emote na hora")
	m.emote_cd = 0.0
	sim.tocar_emote(m, "inventado")
	if m.emote != "rindo":
		falha.call("emote inventado foi aceito pelo anfitrião")
	sim.tocar_emote(m, "bravo")
	if m.emote != "bravo":
		falha.call("emote depois do antispam não entrou")

	print("   emotes: roda, validação, antispam e balão conferidos")
	return problemas
