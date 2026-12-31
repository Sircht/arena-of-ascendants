# Funções puras (sem rede, sem tela): comparar versões, ler o CHANGELOG, formatar números.
# Têm teste em testes/testar_launcher.gd.
extends RefCounted

const Textos := preload("res://nucleo/textos.gd")


## "build-69" -> 69. Sem número -> -1.
static func numero_build(tag: String) -> int:
	var rx := RegEx.create_from_string("(\\d+)")
	var m := rx.search(tag)
	return int(m.get_string(1)) if m else -1


## Precisa baixar? Qualquer diferença de tag conta (a Release mais nova sempre manda).
static func precisa_atualizar(instalada: String, nova: String) -> bool:
	if nova.strip_edges() == "":
		return false
	return instalada.strip_edges() != nova.strip_edges()


## A pré-release interna tem tag fixa ("atualizacao"); a build de verdade vem do
## atualizacao.json dela ({"build": "build-80"}). Devolve a release com tag_name trocado
## pela build, para o resto do launcher continuar igual. Sem build no JSON, devolve {}.
static func aplicar_atualizacao(release: Dictionary, dados: Variant) -> Dictionary:
	if not dados is Dictionary:
		return {}
	var build := str(dados.get("build", "")).strip_edges()
	if build == "":
		return {}
	var copia := release.duplicate()
	copia["tag_name"] = build
	return copia


## Link direto de um arquivo da pré-release interna. Link direto não usa a API
## do GitHub, então não consome o limite de 60 consultas por hora sem login.
static func url_asset_canal(repositorio: String, tag: String, nome: String, site := "https://github.com") -> String:
	return "%s/%s/releases/download/%s/%s" % [site.trim_suffix("/"), repositorio, tag.uri_encode(), nome.uri_encode()]


## Monta a release que o resto do launcher espera, sem consultar a API:
## a build vem do atualizacao.json e os links são os diretos do canal interno.
static func montar_release_canal(repositorio: String, tag: String, dados: Variant, nomes: Array, site := "https://github.com") -> Dictionary:
	if not dados is Dictionary:
		return {}
	var build := str(dados.get("build", "")).strip_edges()
	if build == "":
		return {}
	var arquivos: Dictionary = dados.get("arquivos", {}) if dados.get("arquivos", {}) is Dictionary else {}
	var assets: Array = []
	for nome in nomes:
		var n := str(nome).strip_edges()
		if n != "" and asset({"assets": assets}, n).is_empty():
			var info: Dictionary = arquivos.get(n, {}) if arquivos.get(n, {}) is Dictionary else {}
			var url := str(info.get("url", "")).strip_edges()
			assets.append({
				"name": n,
				"browser_download_url": url if url != "" else url_asset_canal(repositorio, tag, n, site),
				"size": int(info.get("tamanho", 0)),
				"sha256": str(info.get("sha256", "")).to_lower(),
			})
	return {"tag_name": build, "assets": assets}


## Tag da release pública a partir do cabeçalho Location de /releases/latest,
## que redireciona para /releases/tag/build-N. Sem API, sem limite por hora.
## Tag da resposta de /releases/latest. Com max_redirects = 0 o Godot devolve
## RESULT_REDIRECT_LIMIT_REACHED (12) no 302 do GitHub, mesmo com o Location
## certo nos cabeçalhos: isso é a resposta esperada, não erro de rede.
## Tratar como erro deixava o launcher em "network error (12)", Latest "?".
static func tag_da_resposta_latest(resultado: int, codigo: int, cabecalhos: Array) -> String:
	if codigo < 300 or codigo >= 400:
		return ""
	if resultado != 0 and resultado != 12:  # SUCCESS ou REDIRECT_LIMIT_REACHED
		return ""
	for cabecalho in cabecalhos:
		var linha := str(cabecalho)
		if linha.to_lower().begins_with("location:"):
			return tag_do_location(linha.substr(9).strip_edges())
	return ""


static func tag_do_location(location: String) -> String:
	var marca := "/releases/tag/"
	var i := location.find(marca)
	if i < 0:
		return ""
	return location.substr(i + marca.length()).split("/")[0].split("?")[0].uri_decode()


## Procura um asset pelo nome na resposta do GitHub (canal interno ou releases/latest).
static func asset(release: Dictionary, nome: String) -> Dictionary:
	for a in release.get("assets", []):
		if a is Dictionary and a.get("name", "") == nome:
			return a
	return {}


## Lê o CHANGELOG.md: devolve [{titulo, itens: [texto...]}] do mais novo ao mais velho.
static func ler_changelog(md: String, limite := 6) -> Array:
	var secoes: Array = []
	var atual: Dictionary = {}
	for linha in md.split("\n"):
		var l := linha.strip_edges(false, true)
		if l.begins_with("## "):
			if secoes.size() >= limite:
				break
			atual = {"titulo": l.substr(3).strip_edges(), "itens": []}
			secoes.append(atual)
		elif atual.is_empty():
			continue
		elif l.strip_edges().begins_with("- ") and not l.begins_with("  "):
			atual["itens"].append(l.strip_edges().substr(2))
		elif l.strip_edges() != "" and atual["itens"].size() > 0:
			# continuação do item anterior (linha com recuo)
			var i: int = atual["itens"].size() - 1
			atual["itens"][i] += " " + l.strip_edges()
	return secoes


## Markdown simples do CHANGELOG -> BBCode do RichTextLabel (negrito e `código`).
static func md_para_bbcode(texto: String, cor_codigo: String) -> String:
	var t := texto.replace("[", "[lb]")
	t = RegEx.create_from_string("\\*\\*(.+?)\\*\\*").sub(t, "[b]$1[/b]", true)
	t = RegEx.create_from_string("`(.+?)`").sub(t, "[color=%s]$1[/color]" % cor_codigo, true)
	return t


## 1536000 -> "1,5 MB"
static func tamanho(bytes: float) -> String:
	var u := ["B", "KB", "MB", "GB"]
	var i := 0
	while bytes >= 1024.0 and i < u.size() - 1:
		bytes /= 1024.0
		i += 1
	var casas := 0 if i == 0 or bytes >= 100.0 else 1
	return (String.num(bytes, casas) + " " + u[i]).replace(".", ",")


static func velocidade(bytes_por_s: float) -> String:
	return tamanho(bytes_por_s) + "/s"


## 125 -> "2 min 5 s"
static func tempo(segundos: float) -> String:
	if segundos < 0 or is_inf(segundos) or is_nan(segundos):
		return Textos.t("calculando")
	var s := int(ceil(segundos))
	if s < 60:
		return Textos.t("seg", [s])
	if s < 3600:
		return Textos.t("min_seg", [s / 60, s % 60])
	return Textos.t("hora_min", [s / 3600, (s % 3600) / 60])
