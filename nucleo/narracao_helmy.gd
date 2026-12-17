extends Node
# Narração do Helmy, mestre da arena. Falas, prioridades e recargas em data/narracao_helmy.json.
# Áudio em assets/sfx/voz_helmy_<evento>_<numero>.mp3, player próprio no bus Vozes,
# pitch fixo em 1.0 (o pool do sfx sorteia pitch, o que deformaria a voz).
# Fila com prioridade, sem sobrepor fala, sorteio sem repetir a última variação,
# legenda pelo sinal legenda para a interface mostrar com o nome do Helmy.

signal legenda(texto: String, segundos: float)

const CAMINHO := "res://data/narracao_helmy.json"
const PASTA_AUDIO := "res://assets/sfx/"

var cfg := {}
var eventos := {}
var volume := 0.9            # 0 a 1, slider "Narração" nas configurações
var _player: AudioStreamPlayer
var _fila: Array = []        # [{evento, prioridade, expira}]
var _ultima_variante := {}   # evento -> índice sorteado por último
var _ultimo_anuncio := {}    # evento -> segundos, para a recarga por evento
var _tocando_ate := 0.0
var _proxima_em := 0.0


func _ready() -> void:
	_carregar()
	_player = AudioStreamPlayer.new()
	_player.bus = "Vozes"
	_player.pitch_scale = 1.0
	add_child(_player)


func _carregar() -> void:
	var f := FileAccess.open(CAMINHO, FileAccess.READ)
	if f == null:
		push_warning("narracao_helmy.json não encontrado")
		return
	var dados = JSON.parse_string(f.get_as_text())
	if typeof(dados) != TYPE_DICTIONARY:
		push_warning("narracao_helmy.json inválido")
		return
	cfg = dados.get("config", {})
	eventos = dados.get("eventos", {})
	volume = float(cfg.get("volume_padrao", 0.9))


func definir_volume(valor: float) -> void:
	volume = clampf(valor, 0.0, 1.0)
	if volume <= 0.0:
		parar()


func parar() -> void:
	_fila.clear()
	if _player != null and _player.playing:
		_player.stop()
	_tocando_ate = 0.0


func anunciar(evento: String) -> void:
	var principais: Array = config.get("eventos_principais", [])
	if not principais.is_empty() and evento not in principais:
		return
	if volume <= 0.0 or not eventos.has(evento):
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var recargas: Dictionary = cfg.get("recarga_evento_s", {})
	if agora - float(_ultimo_anuncio.get(evento, -9999.0)) < float(recargas.get(evento, 0.0)):
		return
	var prioridades: Dictionary = cfg.get("prioridades", {})
	var prioridade := int(prioridades.get(evento, 10))
	# fim de partida interrompe fala menor e limpa a fila, nada de narrar por cima da vitória
	if prioridade >= 95:
		parar()
	_ultimo_anuncio[evento] = agora
	_fila = _fila.filter(func(i): return i.evento != evento)
	_fila.append({"evento": evento, "prioridade": prioridade,
		"expira": agora + float(cfg.get("validade_fila_s", 6.0))})
	_fila.sort_custom(func(a, b): return a.prioridade > b.prioridade)
	while _fila.size() > int(cfg.get("fila_maxima", 3)):
		_fila.pop_back()
	_tentar_falar()


func _process(_dt: float) -> void:
	_tentar_falar()


func _tentar_falar() -> void:
	if _fila.is_empty() or _player == null:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < _proxima_em or agora < _tocando_ate or _player.playing:
		return
	# fala que esperou demais na fila perdeu o momento, sai sem tocar
	_fila = _fila.filter(func(i): return float(i.expira) >= agora)
	if _fila.is_empty():
		return
	var item: Dictionary = _fila.pop_front()
	_falar(str(item.evento))


func _falar(evento: String) -> void:
	var variantes: Array = eventos.get(evento, [])
	if variantes.is_empty():
		return
	var i := randi() % variantes.size()
	if variantes.size() > 1 and i == int(_ultima_variante.get(evento, -1)):
		i = (i + 1) % variantes.size()
	_ultima_variante[evento] = i
	var fala: Dictionary = variantes[i]
	var duracao := float(fala.get("duracao_s", 2.6))
	var stream = load(PASTA_AUDIO + str(fala.get("arquivo", "")))
	if stream is AudioStream:
		if stream.get_length() > 0.0:
			duracao = stream.get_length()
		_player.stream = stream
		_player.volume_db = linear_to_db(maxf(volume, 0.0001))
		_player.pitch_scale = 1.0
		_player.play()
	legenda.emit(str(fala.get("texto", "")), duracao)
	var agora := Time.get_ticks_msec() / 1000.0
	_tocando_ate = agora + duracao
	_proxima_em = _tocando_ate + float(cfg.get("intervalo_minimo_s", 0.35))
