extends SceneTree
# godot --headless --path . -s res://ferramentas/teste_fase_skin.gd
const Fase := preload("res://interface/fase_skin.gd")
const Sala := preload("res://rede/selecao_skins.gd")
const Solo := preload("res://interface/ui_select.gd")
var prof := {"colecao": ["skin_valeron_alpha"], "equip": {"skin_war": "skin_valeron_alpha"}}
var BAL := {"war": {"heroi": "Valeron"}}
var my_cls := "war"
var sel_phase := "pick"
var sel_t := 0.0
var sfx = self
var inicios := []
var falhas := 0

func play(_som, _db = 0, _pitch = 1):
	pass

func pick_teams():
	pass

func begin(skin):
	inicios.append(skin)

func conferir(ok: bool, mensagem: String):
	if not ok:
		push_error(mensagem)
		falhas += 1

func _initialize():
	testar.call_deferred()

func testar():
	testar_host()
	var sala := Sala.new({1: {"bot": false, "cls": "war"}, 2: {"bot": false, "cls": "atlas"}, -1: {"bot": true, "cls": "war"}})
	conferir(not sala.receber(-1, "alpha", true), "bot")
	conferir(not sala.receber(1, "beta", true), "skin de outro herói")
	conferir(not sala.receber(1, "alpha", 1), "tipo inválido")
	conferir(sala.receber(1, "alpha", false), "prévia")
	conferir(sala.receber(2, "", true), "Original")
	conferir(not sala.receber(2, "beta", true), "confirmação dupla")
	conferir(not sala.passo(7.99) and sala.passo(0.02), "tempo da sala")
	conferir(sala.escolhas[1] == "alpha" and sala.escolhas[2] == "", "escolhas no prazo")
	sala = Sala.new({1: {"bot": false, "cls": "war"}})
	conferir(sala.receber(1, "", true) and sala.passo(0.01), "todos prontos")
	var t := Time.get_ticks_usec()
	Solo.lock_in(self)
	print("Abertura em microssegundos: ", Time.get_ticks_usec() - t)
	var fase := Solo.fase
	conferir(fase.escolha() == "alpha", "equipada inicial")
	for i in 300:
		Solo.update(self, 0.001)
		if fase.lista.pendentes.is_empty():
			break
		await process_frame
	for item in fase.lista.opcoes:
		conferir(item.arte != null, "arte " + item.caminho)
	print("Artes prontas em microssegundos: ", Time.get_ticks_usec() - t)
	Solo.key(self, KEY_LEFT)
	conferir(fase.escolha() == "", "selecionar Original")
	fase.lista.opcoes[1].livre = false
	Solo.click(self, fase.lista.cartao(1).get_center())
	conferir(fase.escolha() == "", "bloqueio")
	Solo.click(self, Vector2(534,538))
	Solo.update(self, 9)
	conferir(inicios == [""], "clique e expiração")
	Solo.lock_in(self)
	Solo.update(self, 8.1)
	conferir(inicios == ["", "alpha"], "timeout solo")
	for i in 18:
		fase.lista.opcoes.append(fase.lista.opcoes[0].duplicate())
	fase.lista.rolar(100)
	conferir(fase.lista.inicio == 16, "última página")
	fase.lista.clicar(fase.lista.cartao(19).get_center())
	conferir(fase.lista.indice == 19, "último cartão")
	print("Falhas: ", falhas)
	quit(1 if falhas else 0)

class HostTeste extends "res://rede/net.gd":
	var partidas := 0

	func start() -> String:
		partidas += 1
		return ""

var state := "selecao"

func testar_host():
	var host := HostTeste.new()
	host.g = self
	host.role = "host"
	host.order = [1]
	host.players = {1: {"team": 0, "skins": {"war": "alpha"}}}
	host.selecao = preload("res://rede/selecao_herois.gd").new()
	host.selecao.iniciar([{"id": 1, "vaga": 0}, {"id": -2, "bot": true, "team": 1, "vaga": 1}], ["war", "atlas"], 30)
	host.selecao.confirmar(1, "war")
	host.selecao_passo(0.1)
	conferir(host.partidas == 0 and host.sel_estado.get("skin_tempo") == 8.0, "fase após confirmar herói")
	conferir(host.sel_estado.jogadores.size() == 1, "seleção cega")
	host.sel_skin("", true)
	host.selecao_passo(0.1)
	host.selecao_passo(10)
	conferir(host.partidas == 1, "início único na sala")
	conferir(host.estado_sala().players[1].skin_partida == "", "Original na troca de cena")
	conferir(host.players[1].skins.war == "alpha", "equipamento preservado")
	host._sel_limpar()
	conferir(not host.players[1].has("skin_partida"), "limpeza da sala")
	host.free()
