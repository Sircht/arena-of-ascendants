extends RefCounted
const D := preload("res://nucleo/pos_partida.gd")

static func rodar(g) -> Array:
	var falhas := []
	var ok := func(passou:bool, nome:String):
		if not passou:
			falhas.append("Pós-partida / "+nome)
		print("  ", "OK " if passou else "FALHA ",nome)
	var contas = g.accounts
	var temporario := "user://teste_pos_%d.cfg" % OS.get_process_id()
	g.accounts = g.ACC.new(temporario)
	g.mode = "3x3"
	g.modo3d = false
	g.my_cls = "war"
	g.ally_cls = ["arc","mag"]
	g.enemy_cls = "brom"
	g.foe_cls = ["brom","ves","dk"]
	g.acc_name = "Teste"
	g.begin()
	g.start_round()
	var a = g.P[0]
	var b = g.P[3]
	var c = g.P[1]
	g.escudar(b,30)
	g.escudar(b,45)
	g.dmg(b,70,a,{"stun":0.3})
	g.cc(b,"root",1,a)
	g.curar(b,80)
	var dados = g.boletim
	ok.call(dados.linha(3).oferta==45 and dados.linha(3).abs==45,"aumento líquido e absorção")
	ok.call(dados.linha(3).recebido==25 and dados.linha(3).cura==25,"vida efetiva e limite de cura")
	ok.call(dados.linha(0).cc==1,"imunidade ao segundo controle")
	g.dmg(b,10,c)
	var resto:float = b.hp
	g.dmg(b,resto+500,a)
	dados.passo(g,2.5)
	g.score = [3,0]
	dados.fechar(g)
	var fim:Dictionary = dados.final
	var l:Array = fim.lista
	ok.call(l[0].dano==roundi(resto+25) and l[3].recebido==roundi(resto+35),"sem dano excedente")
	ok.call(l[0].k==1 and l[3].d==1 and l[1].a==1 and l[3].morto==2.5,"abate, assistência e tempo morto")
	ok.call(l[0].part==100 and l[1].part==100 and l[3].part==0,"participação e divisão por zero")
	ok.call(l[0].ouro==38 and l[1].ouro==-1 and g.ACC.ouro_partida(false,2,4)==25,"recompensa da conta e bot sem carteira")
	ok.call(l[0].premios.has("Primeiro Sangue") and l[0].premios.has("Imortal") and not l[3].premios.has("Imortal"),"marcos coerentes")
	ok.call(l[3].premios.has("Muralha") and l[3].premios.has("Curandeiro") and l[2].premios==["Ascendente"],"recordes positivos e título padrão")
	ok.call(D.total(l,0,"dano")==roundi(resto+35) and D.total(l,1,"ouro")==-1,"totais por equipe")
	ok.call(D.ordem(l,"dano")[0].id==0 and D.fracao(10,40)==0.25 and D.fracao(0,0)==0,"ordenação e escala normalizada")
	var empate := [l[2].duplicate(),l[2].duplicate()]
	empate[1].id = 1
	ok.call(D.apurar(empate,40).mvp==1,"empate usa menor vaga, independente da ordem")
	var suporte := [l[2].duplicate(),l[2].duplicate()]
	suporte[1].id = 1
	suporte[1].merge({"cura":500,"a":3,"cc":5,"recorde":0},true)
	suporte[0].merge({"k":3,"dano":300,"recorde":3},true)
	ok.call(D.apurar(suporte,40).mvp==1 and suporte[0].premios.has("Incansável"),"suporte supera maior dano e sequência")
	dados.somar(g,a,"dano",999)
	ok.call(l[0].dano==roundi(resto+25),"resultado congelado")
	g.net.role = "client"
	g.net.in_match = true
	g.net.partida_id = "atual"
	g.net.my_idx = 1
	var pacote := {"gid":"antigo","resultado":fim,"won":true,"score":[3,0]}
	g.net.h_end(pacote)
	ok.call(g.net.in_match,"rejeita resultado atrasado")
	pacote.gid = "atual"
	g.net.h_end(bytes_to_var(var_to_bytes(pacote)))
	ok.call(not g.net.in_match and g.last_rec.a==1 and g.last_rec.k==0 and g.boletim.final.mvp==fim.mvp,"resultado serializado prevalece sobre snapshot local")
	pacote.won = false
	g.net.h_end(pacote)
	ok.call(g.last_rec.win,"duplicata não regrava resultado")
	g.net.role = ""
	var ui = g.pos_ui
	ui.abrir(g,0)
	ui.sair(g,true)
	ui.sair(g,false)
	ok.call(g.state=="vs" and g.boletim.tempo==0 and g.boletim.dados.is_empty(),"revanche única e contadores zerados")
	dados.final = fim
	ui.abrir(g,0)
	ui.sair(g,false)
	ui.sair(g,true)
	ok.call(g.state=="hub","lobby bloqueia segundo clique")
	# a luta 3D devolve o modo para o menu: sem ele a revanche das runas abria uma Ascensão
	var jogo3d = load("res://arena3d/jogo_base.gd")
	for par in [["runas","runas"],["ffa","ffa"],["treino","ffa"]]:
		g.mode = par[0]
		ok.call(jogo3d.dados_volta(g).get("mode","")==par[1],"modo %s volta para o menu como %s" % par)
	g.mode = "ffa"
	g.ffa_n = 4
	g.ffa_duplas = true
	g.begin()
	g.pontos_time[1] = 1000
	g.boletim.fechar(g)
	var dupla:Array = g.boletim.final.lista
	ok.call(dupla[2].pontos==1000 and dupla[3].pontos==1000 and dupla[3].lugar==1 and dupla[0].lugar==2,"Caos em duplas soma o placar por equipe")
	g.accounts = contas
	if FileAccess.file_exists(temporario):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporario))
	return falhas
