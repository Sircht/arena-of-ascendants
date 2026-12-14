# Arquivos do jogo no disco: versão instalada, extrair o zip, verificar e reparar.
# As funções pesadas (extrair, verificar) rodam numa Thread: o progresso volta por
# progresso.call_deferred(fracao, texto), então a tela não trava.
extends RefCounted

const PASTA_TEMP := ".launcher_tmp"


static func ler_texto(caminho: String) -> String:
	if not FileAccess.file_exists(caminho):
		return ""
	return FileAccess.get_file_as_string(caminho).strip_edges()


static func versao_instalada(pasta: String, cfg: Dictionary) -> String:
	return ler_texto(pasta.path_join(_c(cfg, "jogo.arquivo_versao", "versao.txt")))


static func edicao_instalada(pasta: String, cfg: Dictionary) -> String:
	var e := ler_texto(pasta.path_join(_c(cfg, "jogo.arquivo_edicao", "edicao.txt")))
	return e if e != "" else "padrao"


static func executavel(pasta: String, cfg: Dictionary) -> String:
	return pasta.path_join(_c(cfg, "jogo.executavel", "Arena of Ascendants.exe"))


static func instalado(pasta: String, cfg: Dictionary) -> bool:
	return FileAccess.file_exists(executavel(pasta, cfg))


static func pasta_temp(pasta: String) -> String:
	return pasta.path_join(PASTA_TEMP)


## Extrai o zip para uma pasta de passagem e só depois troca os arquivos do jogo.
## Devolve "" se deu certo, ou o erro em português.
static func instalar_zip(zip: String, pasta: String, cfg: Dictionary, tag: String, edicao: String, progresso: Callable) -> String:
	var leitor := ZIPReader.new()
	if leitor.open(zip) != OK:
		return "o arquivo baixado está corrompido. Tente de novo."
	var arquivos := leitor.get_files()
	var exe_nome := _c(cfg, "jogo.executavel", "Arena of Ascendants.exe")
	if not exe_nome in arquivos:
		leitor.close()
		return "o zip da Release não tem o %s." % exe_nome
	var passagem := pasta_temp(pasta).path_join("novo")
	_apagar_pasta(passagem)
	DirAccess.make_dir_recursive_absolute(passagem)
	var feitos := 0
	for nome in arquivos:
		feitos += 1
		if nome.ends_with("/"):
			continue
		progresso.call_deferred(0.05 + 0.75 * feitos / float(arquivos.size()), "Descompactando %s" % nome.get_file())
		var dados := leitor.read_file(nome)
		var destino := passagem.path_join(nome)
		DirAccess.make_dir_recursive_absolute(destino.get_base_dir())
		var f := FileAccess.open(destino, FileAccess.WRITE)
		if f == null:
			leitor.close()
			return "não deu para gravar na pasta do jogo (%s)." % error_string(FileAccess.get_open_error())
		f.store_buffer(dados)
		f.close()
	leitor.close()
	progresso.call_deferred(0.85, "Trocando os arquivos")
	for nome in arquivos:
		if nome.ends_with("/"):
			continue
		var final := pasta.path_join(nome)
		DirAccess.make_dir_recursive_absolute(final.get_base_dir())
		if FileAccess.file_exists(final) and DirAccess.remove_absolute(final) != OK:
			return "o arquivo %s está em uso. Feche o jogo e tente de novo." % nome.get_file()
		if DirAccess.rename_absolute(passagem.path_join(nome), final) != OK:
			return "não deu para mover %s para a pasta do jogo." % nome.get_file()
	# a tag da Release manda (zips antigos não traziam versao.txt)
	_gravar(pasta.path_join(_c(cfg, "jogo.arquivo_versao", "versao.txt")), tag)
	var arq_edicao := pasta.path_join(_c(cfg, "jogo.arquivo_edicao", "edicao.txt"))
	if edicao == "padrao":
		if FileAccess.file_exists(arq_edicao):
			DirAccess.remove_absolute(arq_edicao)
	else:
		_gravar(arq_edicao, edicao)
	_apagar_pasta(pasta_temp(pasta))
	progresso.call_deferred(1.0, "Pronto")
	return ""


## Confere cada arquivo do manifesto (tamanho e SHA-256).
## manifesto = {"arquivos": {"nome": {"tamanho": n, "sha256": "..."}}}
## Devolve a lista de arquivos com problema (vazia = tudo certo).
static func verificar(pasta: String, manifesto: Dictionary, progresso: Callable) -> Array:
	var ruins: Array = []
	var lista: Dictionary = manifesto.get("arquivos", {})
	var i := 0
	for nome in lista:
		i += 1
		progresso.call_deferred(float(i - 1) / max(1, lista.size()), "Verificando %s" % str(nome).get_file())
		var caminho := pasta.path_join(nome)
		var info: Dictionary = lista[nome]
		if not FileAccess.file_exists(caminho):
			ruins.append(nome)
			continue
		var f := FileAccess.open(caminho, FileAccess.READ)
		var tamanho := f.get_length() if f else -1
		if f:
			f.close()
		if info.has("tamanho") and int(info["tamanho"]) != tamanho:
			ruins.append(nome)
			continue
		if info.has("sha256") and FileAccess.get_sha256(caminho) != str(info["sha256"]).to_lower():
			ruins.append(nome)
	progresso.call_deferred(1.0, "Verificação concluída")
	return ruins


## Manifesto mínimo quando a Release não traz um: só confere se o .exe e o .pck existem.
static func manifesto_minimo(cfg: Dictionary) -> Dictionary:
	var exe := _c(cfg, "jogo.executavel", "Arena of Ascendants.exe")
	return {"arquivos": {exe: {}, exe.get_basename() + ".pck": {}}}


static func manifesto_local(pasta: String, cfg: Dictionary) -> Dictionary:
	var caminho := pasta.path_join(_c(cfg, "jogo.manifesto", "manifesto.json"))
	if not FileAccess.file_exists(caminho):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return d if d is Dictionary else {}


static func _gravar(caminho: String, texto: String) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f:
		f.store_string(texto + "\n")
		f.close()


static func _apagar_pasta(caminho: String) -> void:
	var d := DirAccess.open(caminho)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_apagar_pasta(caminho.path_join(sub))
	DirAccess.remove_absolute(caminho)


static func _c(cfg: Dictionary, caminho: String, padrao: String) -> String:
	return str(preload("res://nucleo/configuracao.gd").valor(cfg, caminho, padrao))
