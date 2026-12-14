# O launcher atualiza a si mesmo (só no .exe exportado do Windows).
# 1) Compara config/build.json (escrito pelo workflow) com o asset ArenaOfAscendants-Launcher-versao.txt da Release.
# 2) Se mudou: baixa o ArenaLauncher-portatil.zip, troca o .exe (o Windows deixa renomear
#    um .exe aberto), abre o novo e fecha este.
# Liga/desliga em config/launcher.json > auto_atualizacao_launcher.ativa
extends RefCounted

const Config := preload("res://nucleo/configuracao.gd")
const Versoes := preload("res://nucleo/versoes.gd")


static func pode_rodar(cfg: Dictionary) -> bool:
	return OS.has_feature("windows") and OS.has_feature("template") \
		and bool(Config.valor(cfg, "auto_atualizacao_launcher.ativa", true)) \
		and Config.versao_launcher() != "dev"


## Apaga o .exe antigo que ficou da última troca.
static func limpar_sobra() -> void:
	var antigo := OS.get_executable_path() + ".antigo"
	if FileAccess.file_exists(antigo):
		DirAccess.remove_absolute(antigo)


## URL do zip novo se houver launcher mais novo, senão "".
static func verificar(rede: Node, cfg: Dictionary, release: Dictionary) -> String:
	var a_versao := Versoes.asset(release, str(Config.valor(cfg, "auto_atualizacao_launcher.asset_versao", "")))
	var a_zip := Versoes.asset(release, str(Config.valor(cfg, "auto_atualizacao_launcher.asset", "")))
	if a_versao.is_empty() or a_zip.is_empty():
		return ""
	var r: Dictionary = await rede.pedir_texto(a_versao["browser_download_url"])
	if not r["ok"]:
		return ""
	var remota := str(r["texto"]).strip_edges()
	if remota == "" or remota == Config.versao_launcher():
		return ""
	return a_zip["browser_download_url"]


## Troca o .exe pelo que veio no zip e abre o novo. Devolve "" se deu certo.
static func trocar_e_reiniciar(zip: String, cfg: Dictionary) -> String:
	var nome := str(Config.valor(cfg, "auto_atualizacao_launcher.executavel", "Arena of Ascendants Launcher.exe"))
	var leitor := ZIPReader.new()
	if leitor.open(zip) != OK:
		return "zip do launcher corrompido"
	if not nome in leitor.get_files():
		leitor.close()
		return "o zip não tem o %s" % nome
	var dados := leitor.read_file(nome)
	leitor.close()
	var atual := OS.get_executable_path()
	var novo := atual + ".novo"
	var f := FileAccess.open(novo, FileAccess.WRITE)
	if f == null:
		return "sem permissão para gravar na pasta do launcher"
	f.store_buffer(dados)
	f.close()
	DirAccess.remove_absolute(zip)
	if DirAccess.rename_absolute(atual, atual + ".antigo") != OK:
		DirAccess.remove_absolute(novo)
		return "não deu para trocar o launcher"
	if DirAccess.rename_absolute(novo, atual) != OK:
		DirAccess.rename_absolute(atual + ".antigo", atual)
		return "não deu para trocar o launcher"
	OS.create_process(atual, [])
	return ""
