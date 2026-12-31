# Teste do launcher (sem tela e sem internet). Rode na pasta launcher/app:
#   godot --headless --path . -s res://testes/testar_launcher.gd
# Termina com "LAUNCHER OK" ou lista os problemas (e sai com código 1).
extends SceneTree

const Config := preload("res://nucleo/configuracao.gd")
const Versoes := preload("res://nucleo/versoes.gd")
const Instalacao := preload("res://nucleo/instalacao.gd")
const Icones := preload("res://interface/icones.gd")
const Textos := preload("res://nucleo/textos.gd")
const Reverificacao := preload("res://nucleo/reverificacao_launcher.gd")
const Principal := preload("res://interface/principal.gd")
const Delta := preload("res://nucleo/delta.gd")

var problemas: Array = []
var _parcial_terminou := false   # erro de script para a função no meio sem acusar nada


func _initialize() -> void:
	call_deferred("rodar")


func rodar() -> void:
	testar_config()
	testar_cena_principal()
	testar_versoes()
	testar_changelog()
	testar_icones()
	testar_instalacao()
	testar_textos()
	testar_modo_instalado()
	testar_reverificacao()
	await testar_atualizacao_parcial()
	checar(_parcial_terminou, "teste da atualização parcial parou no meio (veja o SCRIPT ERROR acima)")
	await testar_fluxo_launcher_login()
	if problemas.is_empty():
		print("LAUNCHER OK")
		quit(0)
	else:
		for p in problemas:
			print("  - " + p)
		quit(1)


func checar(ok: bool, msg: String) -> void:
	if not ok:
		problemas.append(msg)


func testar_config() -> void:
	var cfg := Config.ler_json("res://config/launcher.json")
	checar(not cfg.is_empty(), "config/launcher.json não abre como JSON")
	for chave in ["jogo.executavel", "github.repositorio", "github.site", "github.tag_atualizacao", "github.asset_atualizacao", "github.asset_manifesto", "edicoes", "menu_lateral", "visual.fundo", "visual.logo"]:
		checar(Config.valor(cfg, chave) != null, "launcher.json sem a chave " + chave)
	for e in Config.valor(cfg, "edicoes", []):
		checar(e.has("id") and e.has("asset"), "edição sem id/asset: " + str(e))
	checar(str(Config.valor(cfg, "github.tag_atualizacao", "")) == "atualizacao", "launcher precisa buscar o canal interno atualizacao, a Release pública só tem instalador")
	var eds: Array = Config.valor(cfg, "edicoes", [])
	checar(eds.size() == 1 and eds[0].get("id") == "padrao" and eds[0].get("asset") == "ArenaOfAscendants-windows.zip", "sem edição fantasma: só a padrão com o asset que o workflow publica")
	for img in [Config.valor(cfg, "visual.fundo", ""), Config.valor(cfg, "visual.logo", "")]:
		checar(ResourceLoader.exists(img), "imagem do visual não existe: " + str(img))
	var noticias := Config.ler_json("res://config/noticias.json")
	checar(noticias.get("noticias", []).size() > 0, "config/noticias.json sem notícias")
	for n in noticias.get("noticias", []):
		var img := str(n.get("imagem", ""))
		checar(img == "" or img.begins_with("http") or ResourceLoader.exists(img), "notícia com imagem que não existe: " + img)
	var m := Config.misturar({"a": {"b": 1, "c": 2}, "x": [1]}, {"a": {"b": 5}, "x": [9]})
	checar(m["a"]["b"] == 5 and m["a"]["c"] == 2 and m["x"] == [9], "misturar() do launcher.json extra está errado")


# A cena principal precisa carregar com seu script válido: um erro de parse
# deixa a janela vazia antes mesmo de montar a tela ou acessar a rede.
func testar_cena_principal() -> void:
	var cena := load("res://interface/principal.tscn") as PackedScene
	checar(cena != null, "cena principal do launcher não carrega")
	if cena == null:
		return
	var tela := cena.instantiate()
	checar(tela.has_method("_ready") and tela.has_method("_preencher_cartoes") and tela.has_method("_ao_rolar_noticias"), "script da cena principal do launcher inválido")
	tela.free()


func testar_versoes() -> void:
	checar(Versoes.numero_build("build-69") == 69, "numero_build")
	checar(Versoes.precisa_atualizar("build-68", "build-69"), "deveria atualizar de 68 para 69")
	checar(not Versoes.precisa_atualizar("build-69", "build-69"), "não deveria atualizar na mesma versão")
	checar(Versoes.precisa_atualizar("", "build-69"), "sem versão instalada deveria atualizar")
	checar(not Versoes.precisa_atualizar("build-69", ""), "sem release não deveria atualizar")
	checar(Versoes.tamanho(1536 * 1024) == "1,5 MB", "tamanho(): " + Versoes.tamanho(1536 * 1024))
	checar(Versoes.tempo(125) == "2 min 5 s", "tempo(): " + Versoes.tempo(125))
	var rel := {"assets": [{"name": "a.zip", "size": 3}]}
	checar(Versoes.asset(rel, "a.zip").get("size") == 3 and Versoes.asset(rel, "b.zip").is_empty(), "asset()")
	# canal interno: tag fixa vira a build do atualizacao.json, assets ficam os mesmos
	var interna := {"tag_name": "atualizacao", "assets": [{"name": "atualizacao.json"}, {"name": "ArenaOfAscendants-windows.zip"}]}
	var com_build := Versoes.aplicar_atualizacao(interna, {"build": "build-80"})
	checar(com_build.get("tag_name") == "build-80" and com_build.get("assets", []).size() == 2, "aplicar_atualizacao trocou a build")
	checar(interna.get("tag_name") == "atualizacao", "aplicar_atualizacao não pode mexer no original")
	checar(Versoes.aplicar_atualizacao(interna, {}).is_empty(), "sem build no atualizacao.json deveria devolver vazio")
	checar(Versoes.aplicar_atualizacao(interna, null).is_empty(), "atualizacao.json inválido deveria devolver vazio")
	checar(Versoes.precisa_atualizar("build-79", com_build.get("tag_name", "")), "build-79 deveria atualizar para a do canal interno")
	checar(Versoes.precisa_atualizar("build-86", "build-88"), "build-86 deveria atualizar para a build-88")
	var canal := Versoes.montar_release_canal("Sircht/arena-of-ascendants", "atualizacao", {"build": "build-719"}, ["atualizacao.json", "ArenaOfAscendants-windows.zip", "ArenaOfAscendants-windows.zip", ""])
	checar(canal.get("tag_name") == "build-719" and canal.get("assets", []).size() == 2, "montar_release_canal build/assets")
	checar(str(Versoes.asset(canal, "ArenaOfAscendants-windows.zip").get("browser_download_url", "")) == "https://github.com/Sircht/arena-of-ascendants/releases/download/atualizacao/ArenaOfAscendants-windows.zip", "link direto do canal sem API")
	checar(Versoes.montar_release_canal("a/b", "atualizacao", {}, ["x"]).is_empty(), "canal sem build deveria devolver vazio")
	var com_hash := Versoes.montar_release_canal("Sircht/arena-of-ascendants", "atualizacao",
		{"build": "build-723", "arquivos": {"ArenaOfAscendants-windows.zip": {"url": "https://exemplo/zip", "tamanho": 123, "sha256": "ABC"}}},
		["ArenaOfAscendants-windows.zip"])
	var asset_hash := Versoes.asset(com_hash, "ArenaOfAscendants-windows.zip")
	checar(str(asset_hash.get("browser_download_url", "")) == "https://exemplo/zip" and int(asset_hash.get("size", 0)) == 123 and str(asset_hash.get("sha256", "")) == "abc", "manifesto do canal traz url, tamanho e hash do pacote")
	checar(Versoes.tag_do_location("https://github.com/Sircht/arena-of-ascendants/releases/tag/build-719") == "build-719", "tag_do_location")
	checar(Versoes.tag_do_location("https://github.com/login") == "", "tag_do_location sem tag")
	# Regressão build-725: max_redirects = 0 devolve resultado 12 no 302 do
	# /releases/latest e o launcher mostrava network error (12), Latest "?".
	var cab := ["Location: https://github.com/Sircht/arena-of-ascendants/releases/tag/build-725"]
	checar(Versoes.tag_da_resposta_latest(12, 302, cab) == "build-725", "302 com resultado 12 é a tag, não erro")
	checar(Versoes.tag_da_resposta_latest(0, 302, cab) == "build-725", "302 com sucesso é a tag")
	checar(Versoes.tag_da_resposta_latest(12, 200, cab) == "", "sem 3xx não há tag")
	checar(Versoes.tag_da_resposta_latest(2, 302, cab) == "", "erro de conexão não vira tag")
	checar(Versoes.tag_da_resposta_latest(12, 302, []) == "", "302 sem Location não há tag")
	var cfg2 := Config.ler_json("res://config/launcher.json")
	checar(float(Config.valor(cfg2, "github.reverificar_segundos", 0)) > 0.0, "launcher precisa reverificar atualização com a janela aberta")


func testar_changelog() -> void:
	var md := "# Changelog\n\nintro\n\n## 2026-12-14 (build-68)\n\n- Item **um** com `codigo`\n  continuação\n- Item dois\n\n## antigo\n\n- velho\n"
	var s := Versoes.ler_changelog(md, 1)
	checar(s.size() == 1 and s[0]["titulo"] == "2026-12-14 (build-68)", "ler_changelog título")
	checar(s.size() == 1 and s[0]["itens"].size() == 2 and s[0]["itens"][0].ends_with("continuação"), "ler_changelog itens")
	var bb := Versoes.md_para_bbcode("a **b** `c` [x]", "#fff")
	checar(bb == "a [b]b[/b] [color=#fff]c[/color] [lb]x]", "md_para_bbcode: " + bb)


func testar_icones() -> void:
	for nome_svg in Icones.SVG:
		checar(Icones.textura_svg(nome_svg, Color.WHITE) != null, "SVG não rasteriza: " + nome_svg)
	for nome in Icones.ICONES:
		var linhas: Array = Icones.ICONES[nome]
		checar(linhas.size() == 16, "ícone %s sem 16 linhas" % nome)
		for l in linhas:
			checar(str(l).length() == 16, "ícone %s com linha de tamanho errado" % nome)
	var cfg := Config.ler_json("res://config/launcher.json")
	for it in Config.valor(cfg, "menu_lateral", []):
		checar(Icones.ICONES.has(str(it.get("icone", ""))), "menu_lateral usa ícone que não existe: " + str(it.get("icone")))


## Instala um zip falso numa pasta temporária, confere com o manifesto e estraga um arquivo.
func testar_instalacao() -> void:
	var cfg := Config.ler_json("res://config/launcher.json")
	var pasta := OS.get_user_data_dir().path_join("teste_instalacao")
	DirAccess.make_dir_recursive_absolute(pasta)
	var zip := pasta.path_join("pacote.zip")
	var escritor := ZIPPacker.new()
	escritor.open(zip)
	var arquivos := {"Arena of Ascendants.exe": "exe falso", "Arena of Ascendants.pck": "pck falso".repeat(1000), "dados/extra.txt": "oi"}
	for nome in arquivos:
		escritor.start_file(nome)
		escritor.write_file(str(arquivos[nome]).to_utf8_buffer())
		escritor.close_file()
	escritor.close()
	var nada := func(_f, _t): pass
	var erro := Instalacao.instalar_zip(zip, pasta, cfg, "build-70", "padrao", nada)
	checar(erro == "", "instalar_zip falhou: " + erro)
	checar(Instalacao.versao_instalada(pasta, cfg) == "build-70", "versao.txt não foi gravado")
	checar(Instalacao.instalado(pasta, cfg), "jogo não aparece como instalado")
	checar(FileAccess.file_exists(pasta.path_join("dados/extra.txt")), "subpasta do zip não foi extraída")
	checar(not DirAccess.dir_exists_absolute(Instalacao.pasta_temp(pasta)), "pasta temporária ficou para trás")
	var manifesto := {"arquivos": {}}
	for nome in arquivos:
		var b: PackedByteArray = str(arquivos[nome]).to_utf8_buffer()
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(b)
		manifesto["arquivos"][nome] = {"tamanho": b.size(), "sha256": ctx.finish().hex_encode()}
	checar(Instalacao.verificar(pasta, manifesto, nada).is_empty(), "verificar() acusou arquivo bom")
	var f := FileAccess.open(pasta.path_join("Arena of Ascendants.pck"), FileAccess.WRITE)
	f.store_string("estragado")
	f.close()
	DirAccess.remove_absolute(pasta.path_join("dados/extra.txt"))
	var ruins := Instalacao.verificar(pasta, manifesto, nada)
	checar(ruins.size() == 2, "verificar() deveria achar 2 arquivos ruins, achou %s" % str(ruins))
	checar(Instalacao.instalar_zip(pasta.path_join("nao_existe.zip"), pasta, cfg, "x", "padrao", nada) != "", "zip inexistente deveria dar erro")
	Instalacao.instalar_zip(zip, pasta, cfg, "build-70", "completo", nada)
	checar(Instalacao.edicao_instalada(pasta, cfg) == "completo", "edicao.txt não foi gravado")
	Instalacao._apagar_pasta(pasta)


## PT e EN com as mesmas chaves, %s na mesma quantidade, e nada de "Arena" sozinho como nome.
func testar_textos() -> void:
	var d := Config.ler_json("res://config/textos.json")
	checar(d.has("pt") and d.has("en"), "config/textos.json sem pt/en")
	var pt: Dictionary = d.get("pt", {})
	var en: Dictionary = d.get("en", {})
	for k in pt:
		checar(en.has(k), "textos.json: falta '%s' em en" % k)
		if en.has(k):
			checar(str(pt[k]).count("%s") == str(en[k]).count("%s"), "textos.json: '%s' com %%s diferente entre pt e en" % k)
	for k in en:
		checar(pt.has(k), "textos.json: falta '%s' em pt" % k)
	checar(str(pt.get("titulo_janela", "")) == "Arena of Ascendants", "título da janela tem que ser o nome completo")
	Textos.idioma = "en"
	checar(Textos.t("jogar") == "PLAY", "Textos.t em inglês")
	checar(Textos.t("baixando", ["10 MB"]) == "Downloading: 10 MB left", "Textos.t com %s")
	checar(Textos.campo({"titulo": "Oi", "titulo_en": "Hi"}, "titulo") == "Hi", "Textos.campo com _en")
	checar(Textos.rotulo("menu_config") == "Settings", "Textos.rotulo com chave")
	checar(Textos.rotulo({"pt": "a", "en": "b"}) == "b", "Textos.rotulo com dicionário")
	Textos.idioma = "pt"
	checar(Textos.campo({"titulo": "Oi", "titulo_en": "Hi"}, "titulo") == "Oi", "Textos.campo em pt")
	var cfg := Config.ler_json("res://config/launcher.json")
	for it in Config.valor(cfg, "menu_lateral", []):
		checar(pt.has(str(it.get("texto", ""))), "menu_lateral com texto sem chave no textos.json: " + str(it.get("texto")))


## instalacao.ini do instalador e a pasta antiga (zip portátil).
func testar_modo_instalado() -> void:
	var cfg := Config.ler_json("res://config/launcher.json")
	var base := OS.get_user_data_dir().path_join("teste_modo_instalado")
	var nova := base.path_join("nova")
	var antiga := base.path_join("antiga")
	DirAccess.make_dir_recursive_absolute(nova)
	DirAccess.make_dir_recursive_absolute(antiga)
	var f := FileAccess.open(nova.path_join("instalacao.ini"), FileAccess.WRITE)
	f.store_string("[instalacao]\r\npasta=C:\\Program Files\\Sircht Interactive\\Arena of Ascendants\r\ndesinstalador=C:\\x\\unins000.exe\r\n")
	f.close()
	var ini := Instalacao.ler_instalacao(nova)
	checar(ini.get("pasta", "") == "C:\\Program Files\\Sircht Interactive\\Arena of Ascendants", "ler_instalacao pasta: " + str(ini))
	checar(ini.get("desinstalador", "") == "C:\\x\\unins000.exe", "ler_instalacao desinstalador")
	checar(Instalacao.ler_instalacao(antiga).is_empty(), "pasta sem instalacao.ini deveria ser portátil")
	for n in ["Arena of Ascendants.exe", "Arena of Ascendants.pck", "versao.txt", "Iniciar Arena.bat", "save_que_nao_e_do_jogo.cfg"]:
		var g := FileAccess.open(antiga.path_join(n), FileAccess.WRITE)
		g.store_string("x")
		g.close()
	checar(Instalacao.pasta_antiga_valida(antiga, nova, cfg), "pasta antiga com o jogo deveria ser achada")
	checar(not Instalacao.pasta_antiga_valida(nova, nova, cfg), "a própria pasta não é antiga")
	checar(not Instalacao.pasta_antiga_valida("", nova, cfg), "pasta vazia não é antiga")
	Instalacao.apagar_arquivos_antigos(antiga, cfg)
	checar(not FileAccess.file_exists(antiga.path_join("Arena of Ascendants.pck")), "apagar_arquivos_antigos deixou o .pck")
	checar(not FileAccess.file_exists(antiga.path_join("Iniciar Arena.bat")), "apagar_arquivos_antigos deixou o .bat antigo")
	checar(FileAccess.file_exists(antiga.path_join("save_que_nao_e_do_jogo.cfg")), "apagar_arquivos_antigos apagou arquivo que não é do jogo")
	Instalacao._apagar_pasta(base)


# Transporte falso para simular o canal de tag fixa adiantado e a release pública.
class RedeTeste extends Node:
	var interna := "build-258"
	var publica := "build-258"
	var publica_ok := true
	var consultas := 0
	func pedir_atualizacao(_repo, _tag, _asset, _site) -> Dictionary:
		consultas += 1
		return {"ok": true, "codigo": 200, "dados": {"build": interna}, "erro": ""}
	func tag_publica_mais_nova(_repo, _site) -> Dictionary:
		return {"ok": publica_ok, "codigo": 302, "tag": publica, "erro": "" if publica_ok else "o servidor respondeu 403"}


class BaixadorTeste extends Node:
	var downloads := 0
	func baixar(_url, _dest) -> void:
		downloads += 1


class TelaTeste extends Principal:
	func _ready() -> void:
		pass # montagem real, sem notícias nem rede real


func testar_fluxo_launcher_login() -> void:
	var pasta := OS.get_user_data_dir().path_join("teste_fluxo_launcher_" + str(OS.get_process_id()))
	DirAccess.make_dir_recursive_absolute(pasta)
	var tela := TelaTeste.new()
	tela.cfg = Config.ler_json("res://config/launcher.json")
	tela.cfg["atualizacao_parcial"]["ativa"] = false  # fluxo confere o download completo; parcial tem teste próprio
	tela.pasta = pasta
	tela.prefs._cfg.set_value("launcher", "atualizar_sozinho", true)
	tela.prefs._cfg.set_value("launcher", "ao_jogar", "manter")
	tela.prefs._cfg.set_value("launcher", "edicao", "padrao")
	Textos.preparar("pt")
	tela.theme = tela.Tema.preparar(tela.cfg)
	root.add_child(tela)
	tela.set_process(false)
	tela._montar_tela()
	var rede := RedeTeste.new()
	var baixador := BaixadorTeste.new()
	tela.add_child(rede)
	tela.add_child(baixador)
	tela.rede = rede
	tela.baixador = baixador
	var f := FileAccess.open(pasta.path_join("versao.txt"), FileAccess.WRITE)
	f.store_string("build-258")
	f.close()
	f = FileAccess.open(Instalacao.executavel(pasta, tela.cfg), FileAccess.WRITE)
	f.store_string("executável de teste")
	f.close()
	await tela._verificar()
	checar(tela.estado == tela.Estado.PRONTO, "build-258 instalada e publicada deveria estar pronta")
	rede.interna = "build-259"
	await tela._verificar()
	print("[fluxo] local=build-258, interna=build-259, pública=build-258 -> selecionada=", tela.release.get("tag_name"), ", downloads=", baixador.downloads)
	checar(tela.estado == tela.Estado.PRONTO and not tela.online and baixador.downloads == 0, "canal interno adiantado gerou atualização inexistente")
	rede.publica_ok = false
	await tela._verificar()
	checar(tela.estado == tela.Estado.PRONTO and not tela.online and baixador.downloads == 0, "sem confirmação pública deveria permitir jogar a versão instalada")
	rede.publica_ok = true
	rede.publica = "build-259"
	await tela._verificar()
	checar(tela.estado == tela.Estado.BAIXANDO and baixador.downloads == 1, "build-259 confirmada não iniciou atualização")
	# No CI Linux, teste também o botão JOGAR e o processo real do jogo.
	# O perfil do filho fica numa pasta temporária para não mexer nas contas.
	var projeto := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	if OS.has_feature("linux") and FileAccess.file_exists(projeto.path_join("ferramentas/fluxo_hub_teste.gd")):
		rede.interna = "build-258"
		rede.publica = "build-258"
		baixador.downloads = 0
		await tela._verificar()
		var dir := DirAccess.open(pasta)
		var link := pasta.path_join("godot-jogo")
		var erro := dir.create_link(OS.get_executable_path(), link)
		checar(erro == OK, "não criou executável de teste")
		if erro == OK:
			var marcador := pasta.path_join("hub-ok")
			tela.cfg["jogo"]["executavel"] = "godot-jogo"
			tela.cfg["jogo"]["argumentos"] = ["--headless", "--path", projeto, "-s", "res://ferramentas/fluxo_hub_teste.gd", "--", marcador]
			var tinha_xdg := OS.has_environment("XDG_DATA_HOME")
			var xdg := OS.get_environment("XDG_DATA_HOME")
			OS.set_environment("XDG_DATA_HOME", pasta.path_join("perfil"))
			tela._ao_clicar_botao()
			if tinha_xdg:
				OS.set_environment("XDG_DATA_HOME", xdg)
			else:
				OS.unset_environment("XDG_DATA_HOME")
			var pid: int = tela._pid
			var consultas := rede.consultas
			var limite := Time.get_ticks_msec() + 90000
			while pid > 0 and OS.is_process_running(pid) and not FileAccess.file_exists(marcador) and Time.get_ticks_msec() < limite:
				tela._process(0.0)
				await create_timer(0.05).timeout
			checar(FileAccess.file_exists(marcador) and FileAccess.get_file_as_string(marcador) == "HUB OK", "processo do jogo não chegou ao hub sem erros")
			tela._process(0.0)
			checar(pid > 0 and OS.is_process_running(pid) and tela.estado == tela.Estado.JOGANDO and rede.consultas == consultas, "ESC no hub devolveu prematuramente ao launcher")
			print("[fluxo] após ESC, processo vivo: ", pid > 0 and OS.is_process_running(pid), ", launcher JOGANDO: ", tela.estado == tela.Estado.JOGANDO)
			# Só agora autorizamos o encerramento e simulamos o anúncio adiantado.
			rede.interna = "build-259"
			f = FileAccess.open(marcador + ".sair", FileAccess.WRITE)
			f.close()
			limite = Time.get_ticks_msec() + 15000
			while pid > 0 and OS.is_process_running(pid) and Time.get_ticks_msec() < limite:
				await create_timer(0.05).timeout
			if pid > 0 and OS.is_process_running(pid):
				OS.kill(pid)
				checar(false, "processo do jogo não encerrou no prazo")
			tela._process(0.0)
			checar(tela.estado == tela.Estado.PRONTO and tela.release.get("tag_name") == "build-258" and baixador.downloads == 0, "retorno legítimo ao launcher anunciou build-259 inexistente")
			print("[fluxo] encerramento autorizado -> launcher PRONTO: ", tela.estado == tela.Estado.PRONTO, ", downloads: ", baixador.downloads)
	tela.free()
	Instalacao._apagar_pasta(pasta)

## Retorno do jogo sem verificar na hora, relógio de 300 segundos,
## foco depois de 60 segundos e reparar manual sem prazo.
func testar_reverificacao() -> void:
	var r = Reverificacao.new()
	r.configurar(300.0)
	r.registrar_verificacao_iniciada(1000.0)
	checar(not r.pode_reverificar_pelo_relogio(1299.9, true, true), "relógio verificou antes de 300 s")
	checar(r.pode_reverificar_pelo_relogio(1300.0, true, true), "relógio não verificou aos 300 s")
	checar(not r.pode_reverificar_pelo_relogio(1300.0, false, true), "relógio verificou fora de PRONTO ou ERRO")
	checar(not r.pode_reverificar_pelo_relogio(1300.0, true, false), "relógio verificou no demo")
	checar(not r.pode_reverificar_por_foco(1060.0, true, true), "foco verificou aos 60 s exatos")
	checar(r.pode_reverificar_por_foco(1060.1, true, true), "foco não verificou depois de 60 s")
	# Fechar o jogo reinicia as duas contagens, mesmo com procura antiga.
	r.registrar_jogo_fechado(2000.0)
	checar(not r.pode_reverificar_pelo_relogio(2000.0, true, true), "fechar o jogo verificou na hora pelo relógio")
	checar(not r.pode_reverificar_por_foco(2000.0, true, true), "foco do fechamento verificou na hora")
	checar(not r.pode_reverificar_por_foco(2060.0, true, true), "foco verificou 60 s depois de fechar")
	checar(r.pode_reverificar_por_foco(2060.1, true, true), "foco não verificou depois de 60 s do fechamento")
	checar(not r.pode_reverificar_pelo_relogio(2299.9, true, true), "relógio ignorou o fechamento do jogo")
	checar(r.pode_reverificar_pelo_relogio(2300.0, true, true), "relógio não contou 300 s do fechamento")
	# Reparar ignora prazo, mas não roda por cima de outra operação.
	checar(r.pode_reparar(false), "reparar manual bloqueado sem operação em andamento")
	checar(not r.pode_reparar(true), "reparar manual liberado durante outra operação")
	# Zero no config desliga só o relógio, foco segue valendo.
	var sem_relogio = Reverificacao.new()
	sem_relogio.configurar(0.0)
	sem_relogio.registrar_verificacao_iniciada(0.0)
	checar(not sem_relogio.pode_reverificar_pelo_relogio(99999.0, true, true), "reverificar_segundos zero não desligou o relógio")
	checar(sem_relogio.pode_reverificar_por_foco(61.0, true, true), "reverificar_segundos zero desligou o foco junto")
	# A tela não pode voltar a chamar _verificar no fechamento do jogo.
	var principal := FileAccess.get_file_as_string("res://interface/principal.gd")
	var trecho := principal.get_slice("registrar_jogo_fechado", 1).get_slice("func _ao_clicar_noticia", 0)
	checar(trecho.contains("Estado.PRONTO") and not trecho.contains("_verificar()"), "principal.gd verifica ao voltar do jogo")


# ---------------------------------------------------------------- atualização parcial

# Servidor HTTP de mentira que atende pedidos com Range, como o GitHub: /x redireciona
# para /final/x. Roda numa Thread; "defeito" simula os problemas da vida real.
class ServidorTeste extends RefCounted:
	var arquivos := {}          # nome -> PackedByteArray
	var defeito := ""           # "", "sem_range" ou "cai_no_meio" (só na primeira vez)
	var enviados := 0           # bytes de conteúdo mandados
	var pedidos: Array = []
	var porta := 0
	var _tcp := TCPServer.new()
	var _thread := Thread.new()
	var _parar := false

	func ligar() -> void:
		for p in range(18765, 18865):
			if _tcp.listen(p, "127.0.0.1") == OK:
				porta = p
				break
		_thread.start(_rodar)

	func desligar() -> void:
		_parar = true
		_thread.wait_to_finish()
		_tcp.stop()

	func link(nome: String) -> String:
		return "http://127.0.0.1:%d/%s" % [porta, nome]

	func _rodar() -> void:
		var conexoes: Array = []
		while not _parar:
			if _tcp.is_connection_available():
				conexoes.append({"c": _tcp.take_connection(), "texto": ""})
			for x in conexoes.duplicate():
				x["c"].poll()
				if x["c"].get_status() != StreamPeerTCP.STATUS_CONNECTED:
					conexoes.erase(x)
					continue
				var n: int = x["c"].get_available_bytes()
				if n > 0:
					x["texto"] += x["c"].get_string(n)
				if "\r\n\r\n" in x["texto"]:
					_responder(x["c"], x["texto"])
					x["texto"] = ""
			OS.delay_msec(1)

	func _responder(c: StreamPeerTCP, pedido: String) -> void:
		var nome := pedido.get_slice(" ", 1).trim_prefix("/")
		pedidos.append(nome)
		if not nome.begins_with("final/"):
			_mandar(c, "302 Found", ["Location: /final/" + nome], PackedByteArray())
			return
		nome = nome.trim_prefix("final/")
		if not arquivos.has(nome):
			_mandar(c, "404 Not Found", [], PackedByteArray())
			return
		var dados: PackedByteArray = arquivos[nome]
		var m := RegEx.create_from_string("Range: bytes=(\\d+)-(\\d+)").search(pedido)
		if m == null or defeito == "sem_range":
			enviados += dados.size()
			_mandar(c, "200 OK", [], dados)
			return
		var de := int(m.get_string(1))
		var ate := int(m.get_string(2))
		var parte := dados.slice(de, ate + 1)
		if defeito == "cai_no_meio" and parte.size() > 5000:
			defeito = ""
			c.put_data(("HTTP/1.1 206 Partial Content\r\nContent-Length: %d\r\nContent-Range: bytes %d-%d/%d\r\n\r\n" % [parte.size(), de, ate, dados.size()]).to_utf8_buffer())
			c.put_data(parte.slice(0, 3000))
			OS.delay_msec(100)
			c.disconnect_from_host()
			return
		enviados += parte.size()
		_mandar(c, "206 Partial Content", ["Content-Range: bytes %d-%d/%d" % [de, ate, dados.size()]], parte)

	func _mandar(c: StreamPeerTCP, codigo: String, cabecalhos: Array, corpo: PackedByteArray) -> void:
		var t := "HTTP/1.1 %s\r\nContent-Length: %d\r\n" % [codigo, corpo.size()]
		for h in cabecalhos:
			t += h + "\r\n"
		c.put_data((t + "\r\n").to_utf8_buffer())
		if not corpo.is_empty():
			c.put_data(corpo)


## .pck de verdade (PCKPacker do Godot) com {nome: conteúdo}.
func _criar_pck(caminho: String, conteudo: Dictionary) -> PackedByteArray:
	var origem := caminho + ".origem"
	var empacotador := PCKPacker.new()
	empacotador.pck_start(caminho)
	DirAccess.make_dir_recursive_absolute(origem)
	var i := 0
	for nome in conteudo:
		i += 1
		var solto := origem.path_join(str(i))
		var f := FileAccess.open(solto, FileAccess.WRITE)
		f.store_buffer(conteudo[nome])
		f.close()
		empacotador.add_file("res://" + nome, solto)
	empacotador.flush()
	Instalacao._apagar_pasta(origem)
	return FileAccess.get_file_as_bytes(caminho)


func _sha(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()


func _gravar_bytes(caminho: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func testar_atualizacao_parcial() -> void:
	var cfg := Config.ler_json("res://config/launcher.json")
	checar(str(cfg["edicoes"][0].get("asset_pck", "")) == "ArenaOfAscendants.pck", "launcher.json sem o asset_pck que o workflow publica")
	var base := OS.get_user_data_dir().path_join("teste_delta_" + str(OS.get_process_id()))
	DirAccess.make_dir_recursive_absolute(base)
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 7
	var bloco := func(n: int) -> PackedByteArray:
		var b := PackedByteArray()
		b.resize(n)
		for i in n:
			b[i] = sorteio.randi() & 255
		return b
	var antes := {}
	for i in 30:
		antes["arte/%02d.bin" % i] = bloco.call(20000 + i * 7)
	antes["data/balance.json"] = bloco.call(900)
	var depois := antes.duplicate()
	depois["data/balance.json"] = bloco.call(950)      # número mudou
	depois["arte/15.bin"] = bloco.call(21001)           # arte trocada
	depois["arte/nova.bin"] = bloco.call(15000)         # arte nova
	depois.erase("arte/03.bin")                         # arte apagada: tudo depois dela anda
	var pck_antes := _criar_pck(base.path_join("a.pck"), antes)
	var pck_depois := _criar_pck(base.path_join("b.pck"), depois)
	var exe := "exe falso".to_utf8_buffer()
	var EXE := "Arena of Ascendants.exe"
	var PCK := "Arena of Ascendants.pck"
	var manifesto := func(build: String, pck: PackedByteArray, o_exe: PackedByteArray) -> PackedByteArray:
		return JSON.stringify({"build": build, "arquivos": {
			EXE: {"tamanho": o_exe.size(), "sha256": _sha(o_exe)},
			PCK: {"tamanho": pck.size(), "sha256": _sha(pck)}}}).to_utf8_buffer()
	var servidor := ServidorTeste.new()
	servidor.ligar()
	servidor.arquivos["jogo.pck"] = pck_depois
	var pasta := base.path_join("jogo")
	DirAccess.make_dir_recursive_absolute(pasta)
	var rodar_delta := func(instalado: PackedByteArray, m: PackedByteArray, defeito := "") -> Dictionary:
		_gravar_bytes(pasta.path_join(PCK), instalado)
		_gravar_bytes(pasta.path_join(EXE), exe)
		Instalacao._gravar(pasta.path_join("versao.txt"), "build-1")
		servidor.arquivos["manifesto.json"] = m
		servidor.defeito = defeito
		servidor.enviados = 0
		servidor.pedidos.clear()
		return Delta.new().atualizar(servidor.link("manifesto.json"), servidor.link("jogo.pck"), 0, pasta, cfg, "build-9")
	var bom: PackedByteArray = manifesto.call("build-9", pck_depois, exe)
	var instalado := func() -> PackedByteArray: return FileAccess.get_file_as_bytes(pasta.path_join(PCK))

	var r: Dictionary = rodar_delta.call(pck_antes, bom)
	checar(r["ok"], "atualização parcial falhou: " + str(r))
	checar(instalado.call() == pck_depois, "o .pck montado não é igual ao publicado")
	checar(Instalacao.versao_instalada(pasta, cfg) == "build-9", "atualização parcial não gravou a versão")
	checar(Instalacao.manifesto_local(pasta, cfg).get("build") == "build-9", "atualização parcial não gravou o manifesto")
	checar(servidor.enviados < pck_depois.size() / 3, "atualização parcial baixou demais: %d de %d" % [servidor.enviados, pck_depois.size()])
	checar(not DirAccess.dir_exists_absolute(Instalacao.pasta_temp(pasta)) and not FileAccess.file_exists(pasta.path_join(PCK + ".antigo")), "atualização parcial deixou sobras")
	print("[delta] .pck de %d bytes atualizado baixando %d em %d pedidos" % [pck_depois.size(), servidor.enviados, servidor.pedidos.size()])

	r = rodar_delta.call(pck_antes, bom, "cai_no_meio")
	checar(r["ok"] and instalado.call() == pck_depois, "conexão que cai no meio deveria continuar: " + str(r))

	# Daqui para baixo tem que recusar SEM mexer no jogo instalado (a tela vai para o zip).
	var recusas := {
		"servidor sem Range": [pck_antes, bom, "sem_range"],
		"manifesto de outra build": [pck_antes, manifesto.call("build-8", pck_depois, exe), ""],
		".exe diferente": [pck_antes, manifesto.call("build-9", pck_depois, "outro exe".to_utf8_buffer()), ""],
		"tamanho que não bate": [pck_antes, manifesto.call("build-9", pck_antes, exe), ""],
		".pck instalado que não é .pck": ["lixo".repeat(100).to_utf8_buffer(), bom, ""],
	}
	var sha_errado := pck_depois.duplicate()
	sha_errado[200] = sha_errado[200] ^ 255
	recusas["SHA-256 errado"] = [pck_antes, manifesto.call("build-9", sha_errado, exe), ""]
	# .pck instalado estragado por dentro: o índice diz que está bom, o SHA-256 final pega
	var estragado := pck_antes.duplicate()
	estragado[5000] = estragado[5000] ^ 255             # dentro de arte/00.bin, que não mudou
	recusas[".pck instalado estragado"] = [estragado, bom, ""]
	for nome in recusas:
		var c: Array = recusas[nome]
		r = rodar_delta.call(c[0], c[1], c[2])
		checar(not r["ok"] and not r.get("fatal", false), "deveria recusar: " + nome)
		checar(instalado.call() == c[0] and Instalacao.versao_instalada(pasta, cfg) == "build-1", "recusou mas mexeu no jogo: " + nome)
	servidor.defeito = ""

	await _testar_tela_parcial(servidor, pasta, pck_antes, bom, exe)
	servidor.desligar()
	Instalacao._apagar_pasta(base)
	_parcial_terminou = true


## A tela de verdade: usa a parcial quando dá, e cai para o zip quando não dá.
func _testar_tela_parcial(servidor: ServidorTeste, pasta: String, pck_antes: PackedByteArray, bom: PackedByteArray, exe: PackedByteArray) -> void:
	var tela := TelaTeste.new()
	tela.cfg = Config.ler_json("res://config/launcher.json")
	tela.pasta = pasta
	tela.prefs._cfg.set_value("launcher", "edicao", "padrao")
	tela.theme = tela.Tema.preparar(tela.cfg)
	root.add_child(tela)
	tela.set_process(false)
	tela._montar_tela()
	var baixador := BaixadorTeste.new()
	tela.add_child(baixador)
	tela.baixador = baixador
	tela.rede = tela.Rede.new()
	tela.add_child(tela.rede)
	tela.online = true
	tela.release = {"tag_name": "build-9", "assets": [
		{"name": "ArenaOfAscendants-windows.zip", "size": 0, "browser_download_url": "teste://zip"},
		{"name": "ArenaOfAscendants.pck", "browser_download_url": servidor.link("jogo.pck")},
		{"name": "manifesto.json", "browser_download_url": servidor.link("manifesto.json")}]}
	for caso in ["parcial", "cai para o zip", "cancelar"]:
		_gravar_bytes(pasta.path_join("Arena of Ascendants.pck"), pck_antes)
		_gravar_bytes(pasta.path_join("Arena of Ascendants.exe"), exe)
		Instalacao._gravar(pasta.path_join("versao.txt"), "build-1")
		tela.versao_local = "build-1"
		servidor.arquivos["manifesto.json"] = bom
		servidor.defeito = "sem_range" if caso == "cai para o zip" else ""
		baixador.downloads = 0
		tela._baixar_jogo()
		if caso == "cancelar":
			tela._ao_clicar_botao()
		var limite := Time.get_ticks_msec() + 30000
		var fim: int = {"parcial": tela.Estado.PRONTO, "cancelar": tela.Estado.DESATUALIZADO}.get(caso, tela.Estado.BAIXANDO)
		while (tela._thread != null or tela.estado != fim) and Time.get_ticks_msec() < limite:
			await process_frame
		match caso:
			"parcial":
				checar(baixador.downloads == 0 and tela.estado == tela.Estado.PRONTO and tela.versao_local == "build-9", "tela não terminou a atualização parcial")
			"cai para o zip":
				checar(baixador.downloads == 1 and tela.estado == tela.Estado.BAIXANDO, "tela não caiu para o zip completo")
			"cancelar":
				checar(baixador.downloads == 0 and tela.estado == tela.Estado.DESATUALIZADO, "cancelar a atualização parcial não parou")
		checar(tela._delta == null, "atualização parcial ficou presa: " + caso)
	tela.free()
