extends RefCounted
# SOM POR DISTÂNCIA (main.gd dist_db + data/audio.json + mundo/sfx.gd).
# Confere a curva (perto cheio, borda da tela bem mais baixo, longe mudo), que ela só desce,
# que vale no 1x1 também e que som mudo não gasta voz do pool. Devolve a lista de problemas.

static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Áudio: " + s)
	var cfg: Dictionary = sim.audio_cfg().get("distancia", {})
	var esperado := {0.0: 0.0, 3.0: 0.0, 8.0: -6.0, 13.0: -14.0, 20.0: -24.0}
	for d in esperado:
		var v: float = sim.db_por_metros(d, cfg)
		if absf(v - esperado[d]) > 0.01:
			falha.call("a %.0f m deu %.1f dB, esperado %.1f" % [d, v, esperado[d]])
	var ant := 1.0
	for i in 260:
		var v: float = sim.db_por_metros(i * 0.1, cfg)
		if v > ant + 0.0001:
			falha.call("volume subiu com a distância em %.1f m" % (i * 0.1))
			break
		ant = v
	if sim.db_por_metros(26.0, cfg) > -60.0:
		falha.call("som a 26 m ainda toca")
	# 1x1 também atenua (antes o 1x1 ficava sempre em 0 dB)
	var modo_antes: String = sim.mode
	sim.mode = "1x1"
	if not sim.P.is_empty():
		var p0 = sim.P[0]
		if sim.dist_db(p0.x + 13.0 * 24.0, p0.y) > -13.0:
			falha.call("no 1x1 o som a 13 m não abaixou")
	sim.mode = modo_antes
	# som mudo não gasta voz
	var sfx = load("res://mundo/sfx.gd").new()
	sim.add_child(sfx)
	sfx.enabled = true
	var idx0: int = sfx.idx
	sfx.bias = -80.0
	sfx.play("hit")
	if sfx.idx != idx0:
		falha.call("som mudo (longe) gastou uma voz do pool")
	# retorno do próprio jogador (acerto/abate/anúncio) toca mesmo com o alvo longe,
	# e devolve o bias de antes para os sons seguintes (QC 2026-12-13, P0-B)
	var IMP := load("res://combate/impacto.gd")
	sfx.last_t.clear()
	IMP.som_meu({"sfx": sfx}, "confirm")
	if sfx.pool.size() > 0 and sfx.idx == idx0:
		falha.call("acerto do jogador num alvo a 26+ m ficou mudo")
	if sfx.bias != -80.0:
		falha.call("som_meu não devolveu o bias de antes")
	sfx.bias = 0.0
	sim.remove_child(sfx)
	sfx.free()
	# mixagem (data/audio.json): login manda, partida abaixa, UI não compete, teto existe
	var MIX := load("res://nucleo/mixagem.gd")
	if not (MIX.ganho_faixa("tema_principal") > MIX.ganho_faixa("combate")):
		falha.call("música de partida não abaixa frente ao login")
	if not (MIX.ganho_categoria("Interface") < MIX.ganho_categoria("Efeitos")):
		falha.call("UI compete com impacto na mixagem")
	if MIX.num(["ducking", "queda_db"], 0.0) > -3.0:
		falha.call("ducking fraco demais para ult/golpe final")
	if MIX.num(["limitador", "teto_db"], 0.0) > -0.5 or MIX.ganho_categoria("Ambiente") > 0.0: # Ambiente positivo = loop de fundo amb/zona gritando (Christopher/Vorana)
		falha.call("limitador sem teto ou Ambiente positivo: fundo contínuo estoura/grita")
	print("   audio: curva 0/-6/-14/-24 dB em 3/8/13/20 m, mudo a partir de 26 m, ok = %s" % problemas.is_empty())
	return problemas
