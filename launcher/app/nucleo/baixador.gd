# Baixa um arquivo grande direto para o disco, com progresso, velocidade e cancelamento.
#   baixador.baixar(url, "C:/.../arquivo.zip")
#   sinais: progresso(baixados, total, bytes_por_s) e terminou(ok, erro)
extends Node

const Textos := preload("res://nucleo/textos.gd")

signal progresso(baixados: int, total: int, bytes_por_s: float)
signal terminou(ok: bool, erro: String)

const AMOSTRA_S := 0.5      # de quanto em quanto tempo mede a velocidade
const SUAVIZAR := 0.25      # 0..1: quanto a velocidade nova pesa na média

var _http: HTTPRequest
var _destino := ""
var _ultimo_bytes := 0
var _relogio := 0.0
var _velocidade := 0.0


func baixando() -> bool:
	return _http != null


func baixar(url: String, destino: String) -> void:
	cancelar()
	DirAccess.make_dir_recursive_absolute(destino.get_base_dir())
	if FileAccess.file_exists(destino):
		DirAccess.remove_absolute(destino)
	_destino = destino
	_ultimo_bytes = 0
	_relogio = 0.0
	_velocidade = 0.0
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.download_chunk_size = 256 * 1024
	_http.max_redirects = 8
	_http.download_file = destino
	add_child(_http)
	_http.request_completed.connect(_ao_terminar)
	var err := _http.request(url, ["User-Agent: ArenaOfAscendantsLauncher"])
	if err != OK:
		_limpar()
		terminou.emit(false, Textos.t("rede_nao_pediu", [error_string(err)]))


func cancelar() -> void:
	if _http:
		_http.cancel_request()
		_limpar()
		if _destino != "" and FileAccess.file_exists(_destino):
			DirAccess.remove_absolute(_destino)


func _process(delta: float) -> void:
	if _http == null:
		return
	_relogio += delta
	if _relogio < AMOSTRA_S:
		return
	var b := _http.get_downloaded_bytes()
	var instantanea := (b - _ultimo_bytes) / _relogio
	_velocidade = instantanea if _velocidade <= 0.0 else lerp(_velocidade, instantanea, SUAVIZAR)
	_ultimo_bytes = b
	_relogio = 0.0
	progresso.emit(b, _http.get_body_size(), _velocidade)


func _ao_terminar(resultado: int, codigo: int, _cab: PackedStringArray, _corpo: PackedByteArray) -> void:
	_limpar()
	if resultado != HTTPRequest.RESULT_SUCCESS:
		terminou.emit(false, preload("res://nucleo/rede.gd").erro_http(resultado))
	elif codigo < 200 or codigo >= 300:
		terminou.emit(false, Textos.t("rede_codigo", [codigo]))
	else:
		terminou.emit(true, "")


func _limpar() -> void:
	if _http:
		_http.queue_free()
		_http = null
