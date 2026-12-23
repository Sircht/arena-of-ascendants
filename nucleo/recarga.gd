extends RefCounted
## Buff de recarga (pedido do Christopher, 23/12/2026).
## No Dojo ele zera o tempo de TODAS as habilidades, inclusive o da ult ("r") —
## é área de treino. Fora do Dojo ele nunca reseta a ult: só reduz o tempo
## restante dela num percentual configurável e limitado em
## data/balance.json (buffs.recarga). A carga da ult (m.ult) não é mexida
## aqui: quem enche a carga é o círculo de carga suprema do Dojo.

const HABILIDADES := ["b", "q", "e", "s", "p", "f"]


static func aplicar(cd: Dictionary, cfg: Dictionary, no_dojo: bool) -> void:
	for habilidade in HABILIDADES:
		cd[habilidade] = 0.0
	if no_dojo:
		cd["r"] = 0.0
		return
	var maxima := clampf(float(cfg.get("reducao_maxima_ult_fora_dojo", 0.5)), 0.0, 0.99)
	var reducao := clampf(float(cfg.get("reducao_percentual_ult_fora_dojo", 0.2)), 0.0, maxima)
	cd["r"] = maxf(0.0, float(cd.get("r", 0.0)) * (1.0 - reducao))
