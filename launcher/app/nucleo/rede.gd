# Pedidos curtos à internet (GitHub, notícias, imagens). Cada função espera a resposta:
#   var r = await rede.pedir_json(url)   ->  {ok, codigo, dados, erro}
# Downloads grandes (o jogo) passam pelo baixador.gd, que mostra progresso.
extends Node

const Textos := preload("res://nucleo/textos.gd")

const CABECALHOS := ["User-Agent: ArenaOfAscendantsLauncher", "Accept: application/vnd.github+json"]
const TEMPO_LIMITE := 15.0


func pedir_bytes(url: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TEMPO_LIMITE
	http.max_redirects = 8
	add_child(http)
	var err := http.request(url, CABECALHOS)
	if err != OK:
		http.queue_free()
		return {"ok": false, "codigo": 0, "corpo": PackedByteArray(), "erro": Textos.t("rede_nao_pediu", [error_string(err)])}
	var r: Array = await http.request_completed
	http.queue_free()
	var resultado: int = r[0]
	var codigo: int = r[1]
	if resultado != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "codigo": codigo, "corpo": PackedByteArray(), "erro": erro_http(resultado)}
	if codigo < 200 or codigo >= 300:
		return {"ok": false, "codigo": codigo, "corpo": r[3], "erro": Textos.t("rede_codigo", [codigo])}
	return {"ok": true, "codigo": codigo, "corpo": r[3], "erro": ""}


func pedir_texto(url: String) -> Dictionary:
	var r := await pedir_bytes(url)
	r["texto"] = (r["corpo"] as PackedByteArray).get_string_from_utf8()
	return r


func pedir_json(url: String) -> Dictionary:
	var r := await pedir_texto(url)
	r["dados"] = JSON.parse_string(r["texto"]) if r["ok"] else null
	if r["ok"] and r["dados"] == null:
		r["ok"] = false
		r["erro"] = "resposta que não é JSON"
	return r


## Imagem .png/.jpg/.webp de um link. Devolve null se falhar.
func pedir_imagem(url: String) -> Texture2D:
	var r := await pedir_bytes(url)
	if not r["ok"]:
		return null
	var img := Image.new()
	var b: PackedByteArray = r["corpo"]
	var url_min := url.to_lower()
	var err := ERR_FILE_UNRECOGNIZED
	if url_min.contains(".png"):
		err = img.load_png_from_buffer(b)
	elif url_min.contains(".webp"):
		err = img.load_webp_from_buffer(b)
	else:
		err = img.load_jpg_from_buffer(b)
		if err != OK:
			err = img.load_png_from_buffer(b)
	return ImageTexture.create_from_image(img) if err == OK else null


## Release mais nova do repositório (dicionário do GitHub com tag_name e assets).
## api: endereço da API (github.api no launcher.json; muda só para testar com servidor local).
## Hoje ela só traz o instalador para o jogador; serve de reserva se o canal interno falhar.
func release_mais_nova(repositorio: String, api := "https://api.github.com") -> Dictionary:
	return await pedir_json("%s/repos/%s/releases/latest" % [api.trim_suffix("/"), repositorio])


## Pré-release interna de tag fixa (github.tag_atualizacao no launcher.json): é dela que o
## launcher baixa o jogo, o manifesto e a atualização dele mesmo. Pré-release não vira
## "Latest", então a Release pública fica só com o ArenaOfAscendants-Setup.exe.
func release_por_tag(repositorio: String, tag: String, api := "https://api.github.com") -> Dictionary:
	return await pedir_json("%s/repos/%s/releases/tags/%s" % [api.trim_suffix("/"), repositorio, tag.uri_encode()])


static func erro_http(resultado: int) -> String:
	match resultado:
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CANT_RESOLVE:
			return Textos.t("rede_sem_internet")
		HTTPRequest.RESULT_TIMEOUT:
			return Textos.t("rede_demorou")
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return Textos.t("rede_tls")
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return Textos.t("rede_disco")
		HTTPRequest.RESULT_CONNECTION_ERROR:
			return Textos.t("rede_caiu")
		_:
			return Textos.t("rede_erro", [resultado])
