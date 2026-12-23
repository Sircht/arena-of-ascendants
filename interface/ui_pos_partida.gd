extends RefCounted
# Coordenadas lógicas 960 x 600, como o hub. Nenhuma referência à simulação
# fica retida ao retornar da cena 3D.
const D := preload("res://nucleo/pos_partida.gd")
const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const OURO := Color("ffda86")
const MAR := Color("60e4ff")
const ROSA := Color("ff8995")
const GELO := Color("ecf6ff")
const CINZA := Color("abc1db")
const NOITE := Color("0a1428")
const BORDA := Color("314767")
const CORES := [MAR,ROSA,Color("bc9aff"),Color("72ecab"),OURO,Color("ff91df"),Color("9eaaff"),Color("ffae76"),Color("bbdf72"),Color("73baef")]
const ABAS := ["Resumo","Estatísticas","Conquistas"]
var fim := {}
var eu := 0
var sel := 0
var aba := 0
var metrica := 0
var premio := 0
var tempo := 0.0
var anim := 0.0
var saiu := false
var aviso := ""
var aviso_t := 0.0
var salvando := false
var botoes := []
var linhas := []
var foco := ""
var cursor := Vector2.ZERO
var fundo: Texture2D

func abrir(g, indice:int) -> void:
	fim = g.boletim.final
	eu = indice
	sel = fim.mvp
	aba = 0
	metrica = 0
	premio = 0
	tempo = 0
	anim = 0
	aviso_t = 0
	saiu = false
	foco = ""
	botoes.clear()
	g.state = "pos"
	g.pause_open = false
	g.card_open = false
	g.close_chat_if_open()
	g.transform = Transform2D.IDENTITY
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func atualizar(dt:float) -> void:
	tempo += dt
	anim += dt
	aviso_t -= dt

func informar(msg:String) -> void:
	aviso = msg
	aviso_t = 4.0

func sair(g, repetir:bool) -> void:
	if saiu or g.state != "pos" or g.net.in_match:
		return
	saiu = true
	if repetir:
		if not fim.rede:
			g.refresh_profile()
			g.begin()
			return
		if g.net.role == "host":
			g.refresh_profile()
			var erro:String = g.net.start()
			if erro == "":
				return
			informar(erro)
			saiu = false
			return
		if g.net.role == "client":
			g.net.send_chat("Gostaria de uma revanche!")
		else:
			informar("Conexão encerrada. Volte ao lobby.")
			saiu = false
			return
	g.UIS.reset(g)
	g.go_hub()
	g.lan_open = fim.rede and g.net.role != ""
	if g.lan_open:
		g.hub_tab = "jogar"
		if repetir:
			g.net.say_status("Revanche pedida. Aguarde o anfitrião.")

func salvar(g) -> void:
	if salvando:
		return
	salvando = true
	await RenderingServer.frame_post_draw
	if not is_instance_valid(g) or g.state != "pos":
		salvando = false
		return
	var img:Image = g.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		concluiu(false)
		return
	var nome := "Arena-%d.png" % int(Time.get_unix_time_from_system())
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir.is_empty():
		dir = OS.get_user_data_dir()
	WorkerThreadPool.add_task(func():
		var ok := DirAccess.make_dir_recursive_absolute(dir) == OK and img.save_png(dir.path_join(nome)) == OK
		concluiu.call_deferred(ok, nome, dir.get_file())
	)

func concluiu(ok:bool, nome := "", dir := "") -> void:
	salvando = false
	informar("Salvo em %s/%s" % [dir,nome] if ok else "Não foi possível salvar o PNG.")

func trocar(n:int) -> void:
	aba = posmod(n,3)
	anim = 0
	premio = 0
	foco = ""
	botoes.clear()

func acionar(g, acao:String, n:int) -> void:
	match acao:
		"aba": trocar(n)
		"metrica":
			metrica = posmod(n,D.METRICAS.size())
			anim = 0
		"linha":
			sel = n
			premio = 0
		"premio": premio = posmod(n,fim.lista[sel].premios.size())
		"foto": salvar(g)
		"revanche": sair(g,true)
		"lobby": sair(g,false)

func entrada(g, e:InputEvent) -> void:
	if saiu:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		foco = ""
		for b in botoes:
			if b.rect.has_point(e.position - g.scr_off):
				acionar(g,b.acao,b.n)
				return
	var k := 0
	if e is InputEventKey and e.pressed and not e.echo:
		k = e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		k = {JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_P,JOY_BUTTON_Y:KEY_TAB}.get(e.button_index,0)
	match k:
		KEY_Q, KEY_E: trocar(aba + (1 if k == KEY_E else -1))
		KEY_LEFT, KEY_RIGHT:
			var d := 1 if k == KEY_RIGHT else -1
			if aba == 1:
				acionar(g,"metrica",metrica+d)
			elif aba == 2:
				acionar(g,"premio",premio+d)
			else:
				trocar(aba+d)
		KEY_UP, KEY_DOWN:
			if not linhas.is_empty():
				acionar(g,"linha",linhas[posmod(linhas.find(sel)+(1 if k == KEY_DOWN else -1),linhas.size())])
		KEY_P: salvar(g)
		KEY_ESCAPE: sair(g,false)
		KEY_TAB:
			var opcoes := ["foto","revanche","lobby"]
			foco = opcoes[(opcoes.find(foco)+1)%3]
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if foco != "":
				acionar(g,foco,0)
			else:
				trocar(aba+1)

func zona(r:Rect2, acao:String, n:=0) -> bool:
	botoes.append({"rect":r,"acao":acao,"n":n})
	return r.has_point(cursor) or foco == acao

func txt(g, s:String, x:float, y:float, tam:int, cor:Color, largura:float, centro:=false, titulo:=false) -> void:
	var fonte := UI.title_font() if titulo else UI.body_font()
	while tam > 11 and fonte.get_string_size(s,0,-1,tam).x > largura:
		tam -= 1
	if fonte.get_string_size(s,0,-1,tam).x > largura:
		while s.length() and fonte.get_string_size(s+"…",0,-1,tam).x > largura:
			s = s.left(-1)
		s += "…"
	g.draw_string(fonte,Vector2(roundf(x),roundf(y)),s,1 if centro else 0,largura,tam,cor)

func grad(g, r:Rect2, a:Color, b:Color, vertical:=false) -> void:
	g.draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),
		PackedColorArray([a,a,b,b] if vertical else [a,b,b,a]))

func estrela(g, c:Vector2, raio:float, cor:Color, n:=4) -> void:
	var v := PackedVector2Array()
	for i in 2*n:
		v.append(c + Vector2.UP.rotated(PI*i/n)*raio*(1.0 if i%2==0 else 0.34))
	g.draw_colored_polygon(v,cor)

# Insígnias vetoriais. Cada motivo tem silhueta própria, mesmo sem a cor.
func medalha(g, nome:String, c:Vector2, r:float, cor:Color) -> void:
	g.draw_circle(c,r,Color("111e36"))
	g.draw_arc(c,r,0,TAU,40,Color(cor,0.6),1,true)
	var forma:Array = {
		"MVP":[[-8,-4],[-4,0],[0,-7],[4,0],[8,-4],[5,5],[-5,5]],
		"Muralha":[[0,-8],[7,-5],[5,3],[0,8],[-5,3],[-7,-5]],
		"Curandeiro":[[-2,-7],[2,-7],[2,-2],[7,-2],[7,2],[2,2],[2,7],[-2,7],[-2,2],[-7,2],[-7,-2],[-2,-2]],
		"Primeiro Sangue":[[0,-8],[5,0],[5,4],[0,8],[-5,4],[-5,0]],
		"Maior Dano":[[7,-8],[5,-2],[-2,4],[-1,7],[-7,1],[-4,2],[2,-6]],
		"Caçador":[[-7,-6],[7,0],[-7,6],[-3,0]],
		"Incansável":[[5,-8],[-7,1],[0,1],[-4,8],[7,-2],[0,-2]],
		"Guardião":[[-8,0],[0,-5],[8,0],[0,5]],
		"Explorador":[[-7,1],[-1,1],[-1,-6],[1,-6],[1,1],[7,1],[0,7]],
		"Estrategista":[[-7,4],[-3,-5],[0,0],[4,-6],[7,4]]
	}.get(nome,[])
	if nome == "Mão de Ouro" or nome == "Imortal":
		g.draw_arc(c,r*0.53,0,TAU,24,cor,2,true)
		estrela(g,c,r*0.36,cor,4 if nome == "Imortal" else 6)
	elif forma.is_empty():
		estrela(g,c,r*0.75,cor)
	else:
		var pts := PackedVector2Array()
		for p in forma:
			pts.append(c+Vector2(p[0],p[1])*r/10)
		g.draw_colored_polygon(pts,cor)

func relogio(t:float) -> String:
	return "%02d:%02d" % [int(t)/60,int(t)%60]

func cor_time(t:int) -> Color:
	if not fim.caos:
		return MAR if t == fim.lista[eu].time else ROSA
	return CORES[posmod(t,CORES.size())]

func topo(g) -> void:
	var me:Dictionary = fim.lista[eu]
	var venceu:bool = me.lugar == 1
	var cor := OURO if venceu else ROSA
	var texto := "VITÓRIA" if venceu else "DERROTA"
	if fim.caos and not venceu:
		texto = "%dº LUGAR" % me.lugar
	var espaco := 95.0 + 18.0*pow(1.0-minf(1,tempo*2),3)
	for lado in [-1,1]:
		var p := Vector2(480+lado*espaco,47)
		for i in 3:
			var a := p + Vector2(lado*i*7,i*6)
			g.draw_line(a,a+Vector2(lado*(110-i*31),-9),Color(cor,0.85-i*0.22),1.3,true)
		estrela(g,p,6,cor)
	estrela(g,Vector2(480,13),7,cor)
	txt(g,texto,380,63,39,cor,200,true,true)
	txt(g,"ARENA  OF  ASCENDANTS",30,32,13,OURO,210,false,true)
	txt(g,"%s    /    %s" % [fim.modo,fim.mapa],30,59,20,GELO,220)
	var placar:String = "%d pts" % me.pontos if fim.caos else "%d   ×   %d" % [me.pontos,fim.lista.filter(func(r):return r.time != me.time)[0].pontos]
	txt(g,"RESULTADO",745,32,12,CINZA,84,true,true)
	txt(g,placar,745,62,23,GELO,84,true,true)
	g.draw_line(Vector2(838,21),Vector2(838,66),BORDA)
	txt(g,"DURAÇÃO",848,32,12,CINZA,80,true,true)
	txt(g,relogio(fim.tempo),848,62,23,GELO,80,true,true)
	g.draw_line(Vector2(28,114),Vector2(932,114),BORDA)
	for i in 3:
		var r := Rect2(264+i*144,79,144,35)
		var hover := zona(r,"aba",i)
		if aba == i or hover:
			grad(g,r,Color(OURO,0),Color(OURO,0.14),true)
			g.draw_rect(Rect2(r.position.x,113,144,2),OURO)
		txt(g,ABAS[i],r.position.x,103,17,OURO if aba==i or hover else CINZA,144,true,true)
	txt(g,"Q  /  E     Trocar aba",30,103,13,CINZA,185)
	txt(g,"↑  ↓     Selecionar jogador",779,103,13,CINZA,150,true)

func arte(g, cls:String, r:Rect2, inicio:float) -> void:
	var tex := SPL.splash_rework(g,cls)
	if tex == null:
		UI.portrait(g,cls,r)
		return
	var w:float = tex.get_width()
	var h:float = w*r.size.y/r.size.x
	g.draw_texture_rect_region(tex,r,Rect2(0,inicio*tex.get_height(),w,h))

func painel(g) -> void:
	var r:Dictionary = fim.lista[sel]
	var mvp:bool = sel == fim.mvp
	var cor := OURO if mvp else cor_time(r.time)
	var caixa := Rect2(680,132,252,388)
	var pulse := 0.5+0.5*sin(tempo*3.5)
	g.draw_rect(caixa,NOITE)
	arte(g,r.cls,Rect2(680,132,252,178),0.025)
	grad(g,Rect2(680,218,252,93),Color(NOITE,0),NOITE,true)
	grad(g,Rect2(680,132,252,49),Color(NOITE,0.92),Color(NOITE,0),true)
	g.draw_rect(caixa,Color(cor,0.5+0.35*pulse),false,1.0)
	var titulo := "MVP  DA  PARTIDA" if mvp else ("MELHOR DA EQUIPE" if r.lider else "DESEMPENHO")
	medalha(g,"MVP" if mvp else r.premios[0],Vector2(705,156),15+pulse,cor)
	txt(g,titulo,730,162,15,cor,186,false,true)
	estrela(g,Vector2(931,132),5+4*pulse,cor)
	txt(g,r.nome,696,283,24,GELO,220,false,true)
	txt(g,r.heroi + ("    /    Nível %d" % r.lv if r.lv else "") + ("    /    Você" if sel==eu else ""),696,303,15,cor,220)
	g.draw_line(Vector2(696,314),Vector2(916,314),BORDA)
	if aba == 2:
		txt(g,"TÍTULO   /   "+r.premios[0].to_upper(),696,338,15,cor,220,false,true)
		var nome:String = r.premios[premio]
		medalha(g,nome,Vector2(806,381),27,OURO)
		for d in [-1,1]:
			var x:int = 784+d*84
			if r.premios.size()>1:
				var hover := zona(Rect2(x,355,44,54),"premio",premio+d)
				txt(g,"‹" if d<0 else "›",x,392,36,OURO if hover else GELO,44,true)
		txt(g,nome,691,436,19,OURO,230,true,true)
		txt(g,D.REGRAS[nome],690,463,14,GELO,232,true)
		txt(g,"%d  /  %d    ·    Conquistas" % [premio+1,r.premios.size()],691,499,14,CINZA,230,true)
		return
	txt(g,"CONTRIBUIÇÕES",696,335,13,cor,218,false,true)
	for j in r.motivos.size():
		estrela(g,Vector2(701,350+18*j),4,cor)
		txt(g,r.motivos[j],714,355+18*j,15,GELO,202)
	g.draw_line(Vector2(696,397),Vector2(916,397),BORDA)
	var campos := [["Recebido",r.recebido],["Cura",r.cura],["Escudo",r.oferta],["Absorvido",r.abs],["Controle",r.cc],["Baús",r.baus] if fim.caos else ["Sequência",r.recorde],["Tempo morto","%.1fs" % r.morto if r.morto < 60 else relogio(r.morto)],["Sequência",r.recorde] if fim.caos else ["Ouro",valor(r.ouro)]]
	for j in campos.size():
		var x := 694+j%2*115
		var y := 421+j/2*27
		txt(g,campos[j][0],x,y,13,CINZA,65)
		txt(g,str(campos[j][1]),x+66,y,15,GELO,40,true,true)

func valor(v:int) -> String:
	return str(v) if v >= 0 else "—"

func ordem_times() -> Array:
	var ordem:Array = fim.lista.duplicate()
	ordem.sort_custom(func(a,b):
		if a.time == b.time:
			return a.id < b.id
		if fim.caos:
			return a.time < b.time if a.lugar == b.lugar else a.lugar < b.lugar
		return a.time == fim.lista[eu].time)
	return ordem

func rotulo(g, r:Dictionary, y:float, h:float) -> void:
	var cor := cor_time(r.time)
	var caixa := Rect2(28,y,636,h-2)
	var hover := zona(caixa,"linha",r.id)
	var alvo:bool = r.id == sel
	linhas.append(r.id)
	grad(g,caixa,NOITE.lerp(cor,0.22 if alvo or hover else 0.08),NOITE)
	g.draw_rect(Rect2(28,y,3,h-2),cor)
	if alvo:
		g.draw_rect(caixa,Color(cor,0.85),false,1)
	var centro := y+h*0.5-1
	var tam := minf(40,h-8)
	var x := 40 if not fim.caos else 73
	if fim.caos:
		txt(g,"%dº" % r.lugar,31,centro+5,15,cor,38,true,true)
	arte(g,r.cls,Rect2(x,centro-tam/2,tam,tam),0)
	g.draw_rect(Rect2(x,centro-tam/2,tam,tam),Color(cor,0.65),false,1)
	x += int(tam)+9
	txt(g,r.nome + ("  ·  Você" if r.id == eu else ""),x,centro-1,16,GELO,212-x,false,true)
	txt(g,r.heroi + ("   Nv. %d" % r.lv if r.lv else ""),x,centro+13,13,CINZA,212-x)
	if r.id == fim.mvp or r.lider:
		txt(g,"MVP" if r.id == fim.mvp else "Líder",212,centro+5,12,OURO if r.id==fim.mvp else cor,35,true,true)

func tabela(g) -> void:
	var y := 132.0
	var tam:int = fim.lista.size()
	var altura := minf(80,(388.0-(32.0 if fim.caos else 72.0))/tam)
	var anterior := -1
	var cols := [251,349,430,511,591]
	var larg := [94,78,78,78,67]
	for r in ordem_times():
		var cor := cor_time(r.time)
		if anterior == -1 or (not fim.caos and anterior != r.time):
			if anterior != -1:
				y += 8
			grad(g,Rect2(28,y,636,30),Color(cor,0.18),Color(cor,0.03))
			var cab := "CLASSIFICAÇÃO" if fim.caos else ("%s    /    %d %s" % ["SUA EQUIPE" if r.time == fim.lista[eu].time else "RIVAIS",r.pontos,"round" if r.pontos==1 else "rounds"])
			txt(g,cab,41,y+21,14,cor,192,false,true)
			if aba == 0:
				var campos := ["K / D / A","Partic.","Dano","Prata","Pontos" if fim.caos else "Série"]
				for j in campos.size():
					txt(g,campos[j],cols[j],y+21,14,CINZA,larg[j],true)
			else:
				txt(g,"TÍTULO DA PARTIDA",261,y+21,13,CINZA,146,false,true)
				txt(g,"CONQUISTAS",433,y+21,13,CINZA,150,false,true)
			y += 32
		anterior = r.time
		rotulo(g,r,y,altura)
		var meio := y+altura/2-1
		if aba == 0:
			var vals := ["%d / %d / %d" % [r.k,r.d,r.a],"%d%%" % r.part,str(r.dano),valor(r.ouro),str(r.pontos if fim.caos else r.recorde)]
			for j in vals.size():
				txt(g,vals[j],cols[j],meio+5,17,OURO if j==3 and r.ouro>=0 else GELO,larg[j],true,j==0)
		else:
			txt(g,r.premios[0],261,meio+5,16,OURO if r.id==fim.mvp else GELO,158,false,true)
			var dist := minf(33,209.0/r.premios.size())
			for j in r.premios.size():
				medalha(g,r.premios[j],Vector2(442+j*dist,meio),minf(dist/2-1,12),OURO if j==0 else cor)
		y += altura
		if tam == 2 and not fim.caos:
			for j in 4:
				var campo:String = ["recebido","cura","abs","cc"][j]
				txt(g,D.METRICAS[campo]+"    "+str(r[campo]),32+157*j,y+36,16,cor,155,true)
			y += 70

func graficos(g) -> void:
	var chaves := D.METRICAS.keys()
	var campo:String = chaves[metrica]
	var w := 636.0/chaves.size()
	for j in chaves.size():
		var caixa := Rect2(28+w*j,132,w-2,30)
		var hover := zona(caixa,"metrica",j)
		g.draw_rect(caixa,Color(OURO,0.18) if j==metrica or hover else NOITE)
		txt(g,D.METRICAS[chaves[j]],caixa.position.x,152,14,OURO if j==metrica or hover else CINZA,w-2,true)
	var lista := D.ordem(fim.lista,campo)
	var teto:int = lista[0][campo]
	var times := []
	for r in ordem_times():
		if not times.has(r.time):
			times.append(r.time)
	var h := minf(65,345.0/lista.size())
	for i in lista.size():
		var r:Dictionary = lista[i]
		var y := 171+h*i
		rotulo(g,r,y,h)
		var cor := cor_time(r.time)
		var centro := y+h/2-1
		var t := 1-pow(1-clampf((anim-i*0.045)/0.86,0,1),3)
		g.draw_rect(Rect2(263,centro-6,321,12),Color("202f49"))
		var barra := 321*D.fracao(r[campo],teto)*t
		if barra > 0:
			grad(g,Rect2(263,centro-6,barra,12),cor.darkened(0.4),cor)
			g.draw_rect(Rect2(262+barra,centro-6,2,12),GELO)
		txt(g,valor(roundi(r[campo]*t) if r[campo]>=0 else -1),590,centro+5,17,GELO,67,true,true)
	if times.size() == lista.size() and fim.caos:
		txt(g,"Cada jogador forma uma equipe. A barra mostra o total individual.",28,537,13,CINZA,636)
	else:
		var larg := 636.0/times.size()
		for i in times.size():
			var id:int = times[i]
			var nome := "Sua equipe" if i==0 else "Rivais"
			if fim.caos:
				nome = str(fim.lista.filter(func(r):return r.time==id)[0].lugar)+"º  ·  Dupla"
			txt(g,"%s    /    %s" % [nome,valor(D.total(lista,id,campo))],28+larg*i,537,14,cor_time(id),larg,true,true)

func rodape(g) -> void:
	if aba != 1:
		var dica := "Partic. = participação em abates     ·     Série = maior sequência     ·     — sem recompensa de conta"
		if fim.caos:
			dica = "Pontos por equipe    ·    Partic. = participação nos abates da arena    ·    — sem recompensa de conta"
		if aba == 2:
			dica = "Selecione um jogador e use ←  → para ver as regras de cada conquista."
		txt(g,dica,29,537,13,CINZA,630)
	g.draw_line(Vector2(28,546),Vector2(932,546),BORDA)
	var nomes := ["Salvando..." if salvando else "Salvar print","Pedir revanche" if fim.rede and g.net.role == "client" else "Revanche","Voltar ao lobby"]
	for i in 3:
		var r:Rect2 = [Rect2(28,555,130,34),Rect2(573,554,170,36),Rect2(754,554,178,36)][i]
		var hover := zona(r,["foto","revanche","lobby"][i])
		var cor := OURO if i==1 else GELO
		g.draw_rect(r,Color("354661") if hover else NOITE)
		if i == 1:
			grad(g,r,OURO,Color("da9e44"),true)
		g.draw_rect(r.grow(2 if hover else 0),cor if hover or i==1 else BORDA,false,2 if hover else 1)
		txt(g,nomes[i],r.position.x,578,16,NOITE if i==1 else cor,r.size.x,true,true)
	txt(g,aviso if aviso_t>0 else "Tab   Selecionar ação      /      Enter   Confirmar",172,577,14,OURO if aviso_t>0 else CINZA,389)

func desenhar(g) -> void:
	botoes.clear()
	linhas.clear()
	cursor = g.get_viewport().get_mouse_position() - g.scr_off
	var tela := Rect2(-g.scr_off,g.scr_size+Vector2(2,2))
	if fundo == null:
		fundo = load("res://assets/interface/hub/fundo-hub.png")
	g.draw_texture_rect(fundo,tela,false)
	grad(g,tela,Color("07122bd8"),Color("040b19f5"),true)
	for i in 172:
		var p := Vector2(sin(i*1.87)*560+480,cos(i*9.13)*350+297)
		g.draw_circle(p,0.4+0.23*(i%4),Color(CINZA,0.31+0.2*sin(tempo+i)))
	for r in [158,165,192]:
		g.draw_arc(Vector2(480,23),r,0,TAU,128,Color(OURO,0.12),1,true)
	var entrada_y := 15.0*pow(1.0-minf(1.0,tempo*2.4),3)
	g.draw_set_transform(Vector2(0,entrada_y))
	topo(g)
	if aba == 1:
		graficos(g)
	else:
		tabela(g)
	painel(g)
	rodape(g)
	if tempo < 0.32:
		g.draw_rect(tela.grow(20),Color(NOITE,1-tempo/0.32))
