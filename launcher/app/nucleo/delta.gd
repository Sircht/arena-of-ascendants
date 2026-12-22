# Atualização parcial (delta): baixa só o que mudou dentro do .pck do jogo.
# Como funciona:
#   1) o .pck traz no fim um índice com o MD5 de cada arquivo de dentro dele;
#   2) lê esse índice do .pck novo (na internet, só esse pedaço) e do .pck instalado;
#   3) baixa só os pedaços que o jogador não tem e monta o .pck novo numa pasta de passagem;
#   4) confere o SHA-256 do .pck inteiro com o manifesto.json e só então troca o arquivo.
# Funciona a partir de qualquer build instalada, não só da anterior. Se qualquer passo não
# bater, nada do jogo instalado é mexido e o launcher baixa o zip completo (principal.gd).
# Liga/desliga em config/launcher.json > atualizacao_parcial. Tudo aqui roda numa Thread.
extends RefCounted

const Config := preload("res://nucleo/configuracao.gd")
const Instalacao := preload("res://nucleo/instalacao.gd")
const Textos := preload("res://nucleo/textos.gd")

const MAGICA_PCK := 0x43504447        # "GDPC"
const FORMATOS_PCK := [3, 4]          # formatos do Godot com o índice no fim
const MARCA_INDICE_CIFRADO := 1
const TAMANHO_CABECALHO := 112
const PEDACO := 1024 * 1024           # quanto lê e grava por vez
const JUNTAR_ATE := 64 * 1024         # pedaços mais perto que isto vão num pedido só
const TENTATIVAS := 3
const ESPERA_MAXIMA_MS := 20000       # sem receber nada por este tempo = conexão caiu
const AMOSTRA_MS := 500

signal progresso_download(baixados: int, total: int, bytes_por_s: float)
signal montando()
signal progresso_montagem(fracao: float, texto: String)

var cancelado := false                # a tela liga; a Thread olha e para
var _http: HTTPClient
var _servidor := ""                   # esquema://host:porta da conexão aberta
var _links := {}                      # link da Release -> link final, depois do redirecionamento


## Faz tudo. Devolve:
##   {"ok": true, "baixados": n}                     jogo já atualizado
##   {"ok": false, "motivo": "..."}                  não deu: use o zip completo
##   {"ok": false, "motivo": "...", "fatal": true}   nem o zip resolveria (arquivo em uso)
func atualizar(url_manifesto: String, url_pck: String, tamanho_zip: int, pasta: String, cfg: Dictionary, tag: String) -> Dictionary:
	var r := _atualizar(url_manifesto, url_pck, tamanho_zip, pasta, cfg, tag)
	_fechar_conexao()
	Instalacao._apagar_pasta(Instalacao.pasta_temp(pasta))
	return r


func _atualizar(url_manifesto: String, url_pck: String, tamanho_zip: int, pasta: String, cfg: Dictionary, tag: String) -> Dictionary:
	var pck_nome := str(Config.valor(cfg, "jogo.executavel", "Arena of Ascendants.exe")).get_basename() + ".pck"
	var pck_local := pasta.path_join(pck_nome)
	if not FileAccess.file_exists(pck_local):
		return _nao("não há .pck instalado")

	var texto := _pedir(url_manifesto)
	var manifesto = JSON.parse_string(texto.get_string_from_utf8()) if not texto.is_empty() else null
	if not manifesto is Dictionary or str(manifesto.get("build", "")) != tag:
		return _nao("o manifesto não é da %s" % tag)
	var arquivos: Dictionary = manifesto.get("arquivos", {})
	var info: Dictionary = arquivos.get(pck_nome, {})
	if not info.has("sha256") or not info.has("tamanho"):
		return _nao("manifesto sem o SHA-256 do .pck")
	# Só o .pck é atualizado em pedaços: se o .exe também mudou (Godot novo), vai o zip.
	var resto := {"arquivos": arquivos.duplicate()}
	resto["arquivos"].erase(pck_nome)
	if not Instalacao.verificar(pasta, resto, func(_f, _t): pass).is_empty():
		return _nao("o .exe também mudou")

	var tamanho := int(info["tamanho"])
	var local := ler_indice_do_arquivo(pck_local)
	if local.is_empty():
		return _nao("não consegui ler o índice do .pck instalado")
	var cabecalho := _pedir_trecho(url_pck, 0, TAMANHO_CABECALHO, tamanho)
	var inicio_indice := inicio_do_indice(cabecalho)
	if inicio_indice < TAMANHO_CABECALHO or inicio_indice >= tamanho:
		return _nao("não consegui ler o cabeçalho do .pck novo")
	var indice := _pedir_trecho(url_pck, inicio_indice, tamanho - inicio_indice, tamanho)
	var novo := ler_indice(cabecalho, indice)
	if novo.is_empty():
		return _nao("não consegui ler o índice do .pck novo")

	var plano := planejar(novo, local, inicio_indice)
	if plano.is_empty():
		return _nao("índice do .pck novo em formato inesperado")
	var maximo := float(Config.valor(cfg, "atualizacao_parcial.maximo_do_completo", 0.7))
	if tamanho_zip > 0 and int(plano["baixar"]) > tamanho_zip * maximo:
		return _nao("mudou coisa demais (%d bytes)" % int(plano["baixar"]))

	# baixa os pedaços, um atrás do outro, num arquivo só
	var temp := Instalacao.pasta_temp(pasta)
	DirAccess.make_dir_recursive_absolute(temp)
	var arq_pedacos := temp.path_join("pedacos.bin")
	var f := FileAccess.open(arq_pedacos, FileAccess.WRITE)
	if f == null:
		return _nao("sem permissão para gravar os pedaços")
	var total := int(plano["baixar"])
	var medidor := {"feitos": 0, "total": total, "bytes": 0, "quando": Time.get_ticks_msec(), "vel": 0.0}
	for p in plano["pecas"]:
		if p["de"] != "rede":
			continue
		p["pos"] = f.get_position()
		if not _baixar_trecho(url_pck, p["ofs"], p["tam"], tamanho, f, medidor):
			f.close()
			return _nao("download de um pedaço falhou")
	f.close()
	if cancelado:
		return _nao("cancelado")

	montando.emit.call_deferred()
	var pck_novo := temp.path_join(pck_nome)
	var sha := _montar(pck_novo, plano["pecas"], tamanho, cabecalho, indice, pck_local, arq_pedacos)
	if sha != str(info["sha256"]).to_lower():
		return _nao("o .pck montado não bate com o SHA-256 do manifesto")

	var erro := _trocar(pck_novo, pck_local)
	if erro != "":
		return {"ok": false, "motivo": erro, "fatal": true}
	Instalacao._gravar(pasta.path_join(str(Config.valor(cfg, "jogo.manifesto", "manifesto.json"))), texto.get_string_from_utf8())
	Instalacao._gravar(pasta.path_join(str(Config.valor(cfg, "jogo.arquivo_versao", "versao.txt"))), tag)
	return {"ok": true, "baixados": total + indice.size() + cabecalho.size() + texto.size()}


static func _nao(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo}


# ---------------------------------------------------------------- índice do .pck

## Onde começa o índice, lido do cabeçalho. -1 = não é um .pck que sabemos ler.
static func inicio_do_indice(cabecalho: PackedByteArray) -> int:
	if cabecalho.size() < 40 or cabecalho.decode_u32(0) != MAGICA_PCK:
		return -1
	if not int(cabecalho.decode_u32(4)) in FORMATOS_PCK or cabecalho.decode_u32(20) & MARCA_INDICE_CIFRADO:
		return -1
	return cabecalho.decode_u64(32)


## Lista [{ofs, tam, md5}] dos arquivos de dentro do .pck. Vazia = índice inválido.
static func ler_indice(cabecalho: PackedByteArray, indice: PackedByteArray) -> Array:
	if inicio_do_indice(cabecalho) < 0 or indice.size() < 4:
		return []
	var base := cabecalho.decode_u64(24)
	var quantos := indice.decode_u32(0)
	var lista: Array = []
	var p := 4
	for i in quantos:
		if p + 4 > indice.size():
			return []
		p += 4 + indice.decode_u32(p)     # pula o nome: só o conteúdo importa
		if p + 36 > indice.size():
			return []
		lista.append({"ofs": base + indice.decode_u64(p), "tam": indice.decode_u64(p + 8),
			"md5": indice.slice(p + 16, p + 32).hex_encode()})
		p += 36                           # posição, tamanho, MD5 e marcas
	return lista


static func ler_indice_do_arquivo(caminho: String) -> Array:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return []
	var cabecalho := f.get_buffer(TAMANHO_CABECALHO)
	var inicio := inicio_do_indice(cabecalho)
	if inicio < 0 or inicio >= f.get_length():
		return []
	f.seek(inicio)
	return ler_indice(cabecalho, f.get_buffer(f.get_length() - inicio))


## Decide de onde vem cada parte do .pck novo.
## Devolve {"baixar": bytes, "pecas": [{ofs, tam, de: "rede"|"local", origem}]} em ordem.
static func planejar(novo: Array, local: Array, inicio_indice: int) -> Dictionary:
	var tenho := {}
	for a in local:
		tenho["%s:%d" % [a["md5"], a["tam"]]] = a["ofs"]
	var ordenado := novo.duplicate()
	ordenado.sort_custom(func(a, b): return a["ofs"] < b["ofs"])
	var pecas: Array = []
	var fim := TAMANHO_CABECALHO
	var copias: Array = []                # cópias locais desde o último pedaço da rede
	for a in ordenado:
		var ofs: int = a["ofs"]
		var tam: int = a["tam"]
		if tam == 0 or ofs + tam <= fim:
			continue                      # vazio, ou o mesmo conteúdo listado duas vezes
		if ofs < fim or ofs + tam > inicio_indice:
			return {}
		fim = ofs + tam
		var chave := "%s:%d" % [a["md5"], tam]
		if tenho.has(chave):
			copias.append({"de": "local", "ofs": ofs, "tam": tam, "origem": tenho[chave]})
			continue
		# perto do pedaço anterior da rede: estica aquele em vez de abrir outro pedido
		var anterior: Dictionary = pecas.back() if not pecas.is_empty() else {}
		if anterior.get("de", "") == "rede" and ofs - (anterior["ofs"] + anterior["tam"]) <= JUNTAR_ATE:
			anterior["tam"] = fim - anterior["ofs"]
		else:
			pecas.append_array(copias)
			pecas.append({"de": "rede", "ofs": ofs, "tam": tam})
		copias.clear()
	pecas.append_array(copias)
	var baixar := 0
	for p in pecas:
		if p["de"] == "rede":
			baixar += p["tam"]
	return {"baixar": baixar, "pecas": pecas}


# ---------------------------------------------------------------- montar e trocar

## Escreve o .pck novo e devolve o SHA-256 dele ("" se falhar).
func _montar(destino: String, pecas: Array, tamanho: int, cabecalho: PackedByteArray, indice: PackedByteArray, pck_local: String, arq_pedacos: String) -> String:
	var saida := FileAccess.open(destino, FileAccess.WRITE)
	var local := FileAccess.open(pck_local, FileAccess.READ)
	var rede := FileAccess.open(arq_pedacos, FileAccess.READ)
	if saida == null or local == null or rede == null:
		return ""
	var hash_total := HashingContext.new()
	hash_total.start(HashingContext.HASH_SHA256)
	var gravar := func(dados: PackedByteArray) -> bool:
		hash_total.update(dados)
		return saida.store_buffer(dados)
	if not gravar.call(cabecalho):
		return ""
	var aviso := 0
	for p in pecas:
		if not _completar_com_zeros(saida, p["ofs"], gravar):
			return ""
		var fonte: FileAccess = rede if p["de"] == "rede" else local
		fonte.seek(p["pos"] if p["de"] == "rede" else p["origem"])
		var falta: int = p["tam"]
		while falta > 0:
			var dados := fonte.get_buffer(mini(falta, PEDACO))
			if dados.is_empty() or not gravar.call(dados):
				return ""
			falta -= dados.size()
		if Time.get_ticks_msec() - aviso > 100:
			aviso = Time.get_ticks_msec()
			progresso_montagem.emit.call_deferred(float(saida.get_position()) / tamanho, Textos.t("montando_atualizacao"))
	if not _completar_com_zeros(saida, tamanho - indice.size(), gravar) or not gravar.call(indice):
		return ""
	saida.close()
	return hash_total.finish().hex_encode()


## Entre um arquivo e outro o Godot alinha o .pck com alguns bytes zero.
static func _completar_com_zeros(saida: FileAccess, ate: int, gravar: Callable) -> bool:
	var falta := ate - saida.get_position()
	if falta < 0 or falta > PEDACO:
		return false
	if falta == 0:
		return true
	var zeros := PackedByteArray()
	zeros.resize(falta)
	return gravar.call(zeros)


## Troca o .pck guardando o antigo até o novo estar no lugar. Devolve "" se deu certo.
static func _trocar(novo: String, final: String) -> String:
	var antigo := final + ".antigo"
	if FileAccess.file_exists(antigo):
		DirAccess.remove_absolute(antigo)
	if DirAccess.rename_absolute(final, antigo) != OK:
		return Textos.t("erro_em_uso", [final.get_file()])
	if DirAccess.rename_absolute(novo, final) != OK:
		DirAccess.rename_absolute(antigo, final)
		return Textos.t("erro_mover", [final.get_file()])
	DirAccess.remove_absolute(antigo)
	return ""


# ---------------------------------------------------------------- rede (dentro da Thread)

## Baixa um arquivo pequeno inteiro. Vazio = falhou.
func _pedir(url: String) -> PackedByteArray:
	for i in TENTATIVAS:
		if cancelado:
			break
		if _abrir_pedido(url, []) == 200:
			var corpo := PackedByteArray()
			if _ler_corpo(func(dados): corpo.append_array(dados)):
				return corpo
		_esquecer(url)
	return PackedByteArray()


## Baixa um trecho para a memória. Vazio = falhou.
func _pedir_trecho(url: String, ofs: int, tam: int, tamanho_total: int) -> PackedByteArray:
	for i in TENTATIVAS:
		if cancelado:
			break
		if _abrir_trecho(url, ofs, tam, tamanho_total):
			var corpo := PackedByteArray()
			if _ler_corpo(func(dados): corpo.append_array(dados)) and corpo.size() == tam:
				return corpo
		_esquecer(url)
	return PackedByteArray()


## Baixa um trecho direto para o disco, na posição atual do arquivo.
func _baixar_trecho(url: String, ofs: int, tam: int, tamanho_total: int, f: FileAccess, medidor: Dictionary) -> bool:
	var inicio := f.get_position()
	for i in TENTATIVAS:
		if cancelado:
			return false
		# caiu no meio: continua de onde parou
		var feito := f.get_position() - inicio
		if _abrir_trecho(url, ofs + feito, tam - feito, tamanho_total):
			var receber := func(dados: PackedByteArray) -> void:
				f.store_buffer(dados)
				_medir(medidor, dados.size())
			if _ler_corpo(receber) and f.get_position() - inicio == tam:
				return true
		if f.get_position() - inicio >= tam:
			return false                  # veio mais do que o pedido
		_esquecer(url)
	return false


func _medir(m: Dictionary, bytes: int) -> void:
	m["feitos"] += bytes
	m["bytes"] += bytes
	var ms := Time.get_ticks_msec() - int(m["quando"])
	if ms < AMOSTRA_MS and m["feitos"] < m["total"]:
		return
	var agora := float(m["bytes"]) * 1000.0 / maxi(ms, 1)
	var media := float(m["vel"])
	m["vel"] = agora if media <= 0.0 else lerpf(media, agora, 0.25)
	m["bytes"] = 0
	m["quando"] = Time.get_ticks_msec()
	progresso_download.emit.call_deferred(m["feitos"], m["total"], m["vel"])


func _abrir_trecho(url: String, ofs: int, tam: int, tamanho_total: int) -> bool:
	if _abrir_pedido(url, ["Range: bytes=%d-%d" % [ofs, ofs + tam - 1]]) != 206:
		return false
	# o tamanho total confirma que é o .pck do manifesto e não o de outra build
	return _cabecalho("content-range") == "bytes %d-%d/%d" % [ofs, ofs + tam - 1, tamanho_total]


## Faz o pedido seguindo redirecionamentos (o GitHub manda para outro servidor) e reaproveita
## a conexão entre pedaços. Devolve o código HTTP, com o corpo pronto para ler, ou 0.
func _abrir_pedido(url: String, extras: Array) -> int:
	var link: String = _links.get(url, url)
	for salto in 8:
		if not _conectar(link):
			return 0
		var caminho := link.substr(_raiz(link).length())
		if caminho == "":
			caminho = "/"
		var cabecalhos := PackedStringArray(["User-Agent: ArenaOfAscendantsLauncher"])
		cabecalhos.append_array(PackedStringArray(extras))
		if _http.request(HTTPClient.METHOD_GET, caminho, cabecalhos) != OK:
			return 0
		if not _esperar([HTTPClient.STATUS_REQUESTING]) or not _http.has_response():
			return 0
		var codigo := _http.get_response_code()
		if not codigo in [301, 302, 303, 307, 308]:
			_links[url] = link
			return codigo
		var destino := _cabecalho("location")
		_fechar_conexao()
		if destino == "":
			return 0
		link = destino if "://" in destino else _raiz(link) + destino
	return 0


func _ler_corpo(receber: Callable) -> bool:
	var ultimo := Time.get_ticks_msec()
	while _http.get_status() == HTTPClient.STATUS_BODY:
		if cancelado or _http.poll() != OK:
			return false
		var dados := _http.read_response_body_chunk()
		if not dados.is_empty():
			receber.call(dados)
			ultimo = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - ultimo > ESPERA_MAXIMA_MS:
			return false
		else:
			OS.delay_msec(2)
	return _http.get_status() in [HTTPClient.STATUS_CONNECTED, HTTPClient.STATUS_DISCONNECTED]


func _conectar(link: String) -> bool:
	var raiz := _raiz(link)
	if _http and _servidor == raiz:
		_http.poll()
		if _http.get_status() == HTTPClient.STATUS_CONNECTED:
			return true
	_fechar_conexao()
	var seguro := raiz.begins_with("https://")
	var host := raiz.get_slice("://", 1)
	var porta := 443 if seguro else 80
	if ":" in host:
		porta = int(host.get_slice(":", 1))
		host = host.get_slice(":", 0)
	_http = HTTPClient.new()
	_http.read_chunk_size = 256 * 1024
	if _http.connect_to_host(host, porta, TLSOptions.client() if seguro else null) != OK:
		return false
	_servidor = raiz
	return _esperar([HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]) and _http.get_status() == HTTPClient.STATUS_CONNECTED


## Espera sair dos estados dados. false = cancelou ou demorou demais.
func _esperar(estados: Array) -> bool:
	var limite := Time.get_ticks_msec() + ESPERA_MAXIMA_MS
	while _http.get_status() in estados:
		if cancelado or Time.get_ticks_msec() > limite:
			return false
		_http.poll()
		OS.delay_msec(2)
	return true


func _cabecalho(nome: String) -> String:
	for linha in _http.get_response_headers():
		if linha.get_slice(":", 0).strip_edges().to_lower() == nome:
			return linha.substr(linha.find(":") + 1).strip_edges()
	return ""


static func _raiz(link: String) -> String:
	return link.get_slice("://", 0) + "://" + link.get_slice("://", 1).get_slice("/", 0)


## Depois de uma falha: conexão nova e link novo (o do GitHub vence depois de um tempo).
func _esquecer(url: String) -> void:
	_links.erase(url)
	_fechar_conexao()


func _fechar_conexao() -> void:
	if _http:
		_http.close()
	_http = null
	_servidor = ""
