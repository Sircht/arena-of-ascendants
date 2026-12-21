extends RefCounted
const OURO:=Color(0.85,0.68,0.25)
const FUNDO:=Color(0.05,0.06,0.10,1.0)
const SA:=preload("res://assets/atlas/splash-atlas-alpha-dinamica-perfeita.webp")
const SB:=preload("res://assets/atlas/splash-atlas-beta-dinamica-perfeita.webp")
static func botao_rect() -> Rect2: return Rect2(776,60,28,22)
static func painel_rect() -> Rect2: return Rect2(150,92,660,392)
static func resgatar_rect(i:int) -> Rect2: return Rect2(640,168+i*62,140,34)
static func splash_de(m:Dictionary) -> String:
	var skins:Array=m.get("recompensas",{}).get("skins",[])
	if skins.has("skin_atlas_alpha"): return "res://assets/atlas/splash-atlas-alpha-dinamica-perfeita.webp"
	if skins.has("skin_atlas_beta"): return "res://assets/atlas/splash-atlas-beta-dinamica-perfeita.webp"
	return ""
static func draw(g,mensagens:Array,aberto:bool) -> void:
	var f:=ThemeDB.fallback_font
	var br:=botao_rect()
	var nao_lidos:=0
	for m in mensagens:
		if not bool(m.get("lido",false)) and str(m.get("resgatado_em",""))=="": nao_lidos+=1
	var er:=Rect2(br.position+Vector2(2,4),Vector2(24,15))
	g.draw_rect(er,Color(0.10,0.16,0.32))
	g.draw_rect(er,OURO,false,1.6)
	g.draw_line(er.position,er.position+Vector2(12,9),OURO,1.6)
	g.draw_line(er.position+Vector2(24,0),er.position+Vector2(12,9),OURO,1.6)
	if nao_lidos>0:
		g.draw_circle(br.position+Vector2(26,2),7,Color(0.85,0.20,0.16))
		g.draw_string(f,br.position+Vector2(23,6),str(mini(nao_lidos,9)),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	if br.has_point(g.get_global_mouse_position()):
		g.draw_string(f,br.position+Vector2(-18,-6),"Correio",HORIZONTAL_ALIGNMENT_LEFT,-1,13,OURO)
	if not aberto: return
	var pr:=painel_rect()
	g.draw_rect(pr,FUNDO)
	g.draw_rect(pr,OURO,false,2.0)
	g.draw_string(f,pr.position+Vector2(24,36),"CORREIO",HORIZONTAL_ALIGNMENT_LEFT,-1,26,OURO)
	if mensagens.is_empty(): g.draw_string(f,pr.position+Vector2(24,80),"Caixa de entrada vazia.",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	for i in mini(mensagens.size(),5):
		var m:Dictionary=mensagens[i]
		var y:=150+i*62
		var sp:=splash_de(m)
		if sp!="" and ResourceLoader.exists(sp): g.draw_texture_rect((SA if sp.contains("alpha") else SB),Rect2(174,y-18,44,56),false)
		g.draw_string(f,Vector2(230,y),str(m.get("titulo","")),HORIZONTAL_ALIGNMENT_LEFT,390,17,Color.WHITE)
		g.draw_string(f,Vector2(230,y+22),str(m.get("corpo","")),HORIZONTAL_ALIGNMENT_LEFT,390,13,Color(0.8,0.82,0.9))
		var rr:=resgatar_rect(i)
		if str(m.get("resgatado_em",""))!="" and m.get("resgatado_em")!=null:
			g.draw_string(f,rr.position+Vector2(8,22),"Resgatado",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(0.55,0.9,0.6))
		else:
			g.draw_rect(rr,Color(0.16,0.12,0.05))
			g.draw_rect(rr,OURO,false,1.5)
			g.draw_string(f,rr.position+Vector2(34,22),"Resgatar",HORIZONTAL_ALIGNMENT_LEFT,-1,15,OURO)
static func click(mp:Vector2,mensagens:Array,aberto:bool) -> Dictionary:
	if botao_rect().has_point(mp): return {"acao":"alternar"}
	if not aberto: return {}
	for i in mini(mensagens.size(),5):
		if resgatar_rect(i).has_point(mp): return {"acao":"resgatar","id":str(mensagens[i].get("id",""))}
	return {}
