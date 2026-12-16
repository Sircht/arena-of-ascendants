extends RefCounted
# Mixagem do jogo: todos os ganhos em data/audio.json, bloco "mixagem".
# Medido em 15/12/2026 (ffmpeg loudnorm): faixas de música entre -14,3 e
# -16,8 LUFS integrados, pico verdadeiro até -3,0 dB. Impacto (hit) pico
# -1,4 dB, anúncio (fight) -1,9 dB, clique de UI -6,0 dB, ambiente -25,9 LUFS.
# Regra: música manda no login/hub, abaixa na partida para o impacto ler;
# UI nunca compete com golpe; ambiente é fundo; limitador no Master segura
# o teto quando muitos sons somam. Sliders (ESC) multiplicam por cima.

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json")) if FileAccess.file_exists("res://data/audio.json") else null
		_cfg = d.get("mixagem", {}) if d is Dictionary else {}
	return _cfg


static func num(caminho: Array, padrao: float) -> float:
	var atual = cfg()
	for chave in caminho:
		if atual is Dictionary and atual.has(chave):
			atual = atual[chave]
		else:
			return padrao
	return float(atual) if atual is float or atual is int else padrao


# ganho da faixa de música (dB sobre o arquivo), por contexto
static func ganho_faixa(nome: String) -> float:
	return num(["musica_db", nome], num(["musica_db", "padrao"], -6.0))


# ganho da categoria de efeito (bus), dB sobre a chamada
static func ganho_categoria(bus: String) -> float:
	return num(["categorias_db", bus], 0.0)


# ajuste fino por som, por cima do VOL embutido em mundo/sfx.gd
static func ganho_som(kind: String) -> float:
	return num(["sons_db", kind], 0.0)
