extends RefCounted
# Bancadas, pilares e estandartes em uma única malha fora do chão jogável.
var st:=SurfaceTool.new()
func ponto(a:float,r:float,h:float)->Vector3:
	return Vector3(cos(a)*r,h,sin(a)*r)
func face(p:Array,c:Color,uv:=[])->void:
	var normal:Vector3=(p[1]-p[0]).cross(p[2]-p[0]).normalized()
	st.set_normal(normal)
	st.set_color(c)
	for j in [0,1,2,0,2,3]:
		st.set_uv(Vector2.ZERO if uv.is_empty() else uv[j])
		st.add_vertex(p[j])
func pedra(a:float,b:float,r:float,w:float,y:float,h:float,c:Color)->void:
	var p=ponto(a,r,y+h)
	var q=ponto(b,r,y+h)
	var u=ponto(a,r+w,y+h)
	var v=ponto(b,r+w,y+h)
	var baixo=Vector3.DOWN*h
	face([p,q,v,u],c)
	face([p,p+baixo,q+baixo,q],c.darkened(.36))
	face([u,v,v+baixo,u+baixo],c.darkened(.5))
	face([p,u,u+baixo,p+baixo],c.darkened(.2))
	face([q,v,v+baixo,q+baixo],c.darkened(.51))
# Arcadas abertas. O céu pode ser visto entre as colunas.
func arco(a:float,b:float,r:float,base:float,cor:Color)->void:
	var largura=(b-a)*r*.5
	for i in 9:
		var pts=[]
		var tras=[]
		for j in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			var ang=(i+.02+j.x*.96)*PI/9.
			var ext=largura+j.y*(.52 if i==4 else .35)
			var u=(a+b)*.5+cos(ang)*ext/r
			var h=base+sin(ang)*ext
			pts.append(ponto(u,r,h))
			tras.append(ponto(u,r+.84,h))
		var tom=Color("f4b94c") if i==4 else cor.darkened(.07*(i%2))
		face(pts,tom)
		face([pts[3],pts[2],tras[2],tras[3]],tom.lightened(.12))
		face([pts[0],pts[1],tras[1],tras[0]],tom.darkened(.49))

func bandeira(a:float,alto:float)->void:
	for j in 10:
		for k in 4:
			var p=[]
			var uv=[]
			for s in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var x=(k+s.x)/4.
				var y=(j+s.y)/10.
				p.append(ponto(a+(x-.5)*.115,14.78-.57*y,alto-y*(3.45+.76*(1.-abs(2.*x-1.)))))
				uv.append(Vector2(x,y))
			face(p,Color("b31937"),uv)

func montar()->ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var marfim=Color("ebdecf")
	var ouro=Color("f3af46")
	var passo=TAU/24.
	for i in 24:
		var a=i*passo
		# Três módulos por tribuna, com vãos nas passagens.
		if i%3!=1:
			arco(a+.038,a+passo-.038,15.52,-3.36,marfim)
			for j in 3:
				var u=a+j*passo/3.
				var v=u+passo/3.-.001
				pedra(u,v,15.45,1.06,-1.65,.33,marfim)
				pedra(u,v,15.42,1.1,-1.33,.10,ouro)
				for fila in 4:
					var r=16.55+fila*.88
					pedra(u,v,r,.86,-4.,2.86+fila*.58,Color("948698"))
					pedra(u,v,r-.07,.94,-1.14+fila*.58,.17,marfim.darkened(.16))
		var grande=i%3!=0
		var h=.78 if grande else -.74
		pedra(a-.036,a+.036,15.34,1.29,-11.,11.+h,marfim)
		pedra(a-.046,a+.046,15.22,1.49,h-.36,.22,ouro)
		pedra(a-.054,a+.054,15.14,1.63,h-.14,.42,marfim)
		pedra(a-.041,a+.041,15.32,1.28,h+.28,.12,marfim)
		if grande:
			pedra(a-.06,a+.06,14.74,.6,h-.53,.18,ouro)
			bandeira(a,h-.4)
	return st.commit()
