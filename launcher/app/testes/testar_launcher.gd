# Teste do launcher (sem tela e sem internet). Rode na pasta launcher/app:
#   godot --headless --path . -s res://testes/testar_launcher.gd
# Termina com "LAUNCHER OK" ou lista os problemas (e sai com código 1).
extends SceneTree

const Config := preload("res://nucleo/configuracao.gd")
const Versoes := preload("res://nucleo/versoes.gd")
const Instalacao := preload("res://nucleo/instalacao.gd")
const Icones := preload("res://interface/icones.gd")
const Textos := preload("res://nucleo/textos.gd")

var problemas: Array = []


func _init() -> void:
	testar_config()
	testar_cena_principal()
	testar_versoes()
	testar_changelog()
	testar_icones()
	testar_instalacao()
	testar_textos()
	testar_modo_instalado()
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
	for chave in ["jogo.executavel", "github.repositorio", "github.api", "github.tag_atualizacao", "github.asset_atualizacao", "github.asset_manifesto", "edicoes", "menu_lateral", "visual.fundo", "visual.logo"]:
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
