# Teste do launcher (sem tela e sem internet). Rode na pasta launcher/app:
#   godot --headless --path . -s res://testes/testar_launcher.gd
# Termina com "LAUNCHER OK" ou lista os problemas (e sai com código 1).
extends SceneTree

const Config := preload("res://nucleo/configuracao.gd")
const Versoes := preload("res://nucleo/versoes.gd")
const Instalacao := preload("res://nucleo/instalacao.gd")
const Icones := preload("res://interface/icones.gd")

var problemas: Array = []


func _init() -> void:
	testar_config()
	testar_versoes()
	testar_changelog()
	testar_icones()
	testar_instalacao()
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
	for chave in ["jogo.executavel", "github.repositorio", "github.api", "edicoes", "menu_lateral", "visual.fundo", "visual.logo"]:
		checar(Config.valor(cfg, chave) != null, "launcher.json sem a chave " + chave)
	for e in Config.valor(cfg, "edicoes", []):
		checar(e.has("id") and e.has("asset"), "edição sem id/asset: " + str(e))
	for img in [Config.valor(cfg, "visual.fundo", ""), Config.valor(cfg, "visual.logo", "")]:
		checar(ResourceLoader.exists(img), "imagem do visual não existe: " + str(img))
	var noticias := Config.ler_json("res://config/noticias.json")
	checar(noticias.get("noticias", []).size() > 0, "config/noticias.json sem notícias")
	for n in noticias.get("noticias", []):
		var img := str(n.get("imagem", ""))
		checar(img == "" or img.begins_with("http") or ResourceLoader.exists(img), "notícia com imagem que não existe: " + img)
	var m := Config.misturar({"a": {"b": 1, "c": 2}, "x": [1]}, {"a": {"b": 5}, "x": [9]})
	checar(m["a"]["b"] == 5 and m["a"]["c"] == 2 and m["x"] == [9], "misturar() do launcher.json extra está errado")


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
