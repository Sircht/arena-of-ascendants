extends RefCounted
const OURO:=Color(0.85,0.68,0.25)
const FUNDO:=Color(0.05,0.06,0.10,1.0);const SA:=preload("res://assets/atlas/splash_alpha.jpg");const SB:=preload("res://assets/atlas/splash_beta.jpg")
static func botao_rect() -> Rect2: return Rect2(700,58,112,28)
static func painel_rect() -> Rect2: return Rect2(150,92,660,392)
static func resgatar_rect(i:int) -> Rect2: return Rect2(640,168+i*62,140,34)
static func splash_de(m:Dictionary) -> String:
	var skins:Array=m.get("recompensas",{}).get("skins",[])
	if skins.has("skin_atlas_alpha"): return "res://assets/atlas/splash_alpha.jpg"
	if skins.has("skin_atlas_beta"): return "res://assets/atlas/splash_beta.jpg"
	return ""
static func draw(g,mensagens:Array,aberto:bool) -> void:
	var f:=ThemeDB.fallback_font
	var br:=botao_rect()
	g.draw_rect(br,Color(0.08,0.07,0.08))
	g.draw_rect(br,OURO,false,1.5)
	var nao_lidos:=0
	for m in mensagens: if not bool(m.get("lido",false)) and str(m.get("resgatado_em",""))=="": nao_lidos+=1
	g.draw_string(f,br.position+Vector2(10,19),"Correio"+(" ("+str(nao_lidos)+")" if nao_lidos>0 else ""),HORIZONTAL_ALIGNMENT_LEFT,-1,15,OURO)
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
			g.draw_rect(rr,Color(0.16,0.12,0.05)); g.draw_rect(rr,OURO,false,1.5)
			g.draw_string(f,rr.position+Vector2(34,22),"Resgatar",HORIZONTAL_ALIGNMENT_LEFT,-1,15,OURO)
static func click(mp:Vector2,mensagens:Array,aberto:bool) -> Dictionary:
	if botao_rect().has_point(mp): return {"acao":"alternar"}
	if not aberto: return {}
	for i in mini(mensagens.size(),5):
		if resgatar_rect(i).has_point(mp): return {"acao":"resgatar","id":str(mensagens[i].get("id",""))}
	return {}
