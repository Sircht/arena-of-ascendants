extends RefCounted
# +Z aponta para a ponta. As duas faces têm bisel, nervura e engaste.
var st := SurfaceTool.new()

func face(a: Vector3,b: Vector3,c: Vector3,hex: String):
	var n=(b-a).cross(c-a).normalized()
	for p in [a,b,c]:
		st.set_normal(n)
		st.set_color(Color(hex))
		st.add_vertex(p)

func faixa(a,b,c,d,hex):
	face(a,b,c,hex)
	face(a,c,d,hex)

func joia(x,z,y,w,h,esp,cores):
	for lado in [-1,1]:
		var meio=Vector3(x,lado*(y+esp),z)
		var pts=[Vector3(x-w,lado*y,z),Vector3(x,lado*y,z-h),Vector3(x+w,lado*y,z),Vector3(x,lado*y,z+h)]
		for i in 4:
			face(pts[i],pts[(i+1)%4],meio,cores[i])

func criar() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var secoes = [[-.04,.085,0.],[.16,.155,0.],[.29,.124,0.],[.68,.079,0.],[.96,.001,0.]]
	var aco=["b083ff","edefFF","889ccc","42578b","c4d9fa","faffff","9784fa"]
	var ouro=["ffec98","f1b33d","a25116","ffd164"]
	var safira=["c9fbff","34d9ff","1556d0","457fff"]
	for lado in [-1,1]:
		var anterior=[]
		for s in secoes:
			var pontos=[]
			for f in [-1.,-.92,-.76,-.12,0.,.71,.94,1.]:
				var y=(1.-abs(f))*minf(.057,s[1]*.7)
				pontos.append(Vector3(s[2]+f*s[1],lado*y,s[0]))
			if anterior.size()>0:
				for i in 7:
					faixa(anterior[i],pontos[i],pontos[i+1],anterior[i+1],aco[i])
			anterior=pontos
		for sinal in [-1,1]:
			var raiz=Vector3(0,lado*.064,.06)
			var ala=Vector3(sinal*.193,lado*.029,.18)
			var baixo=Vector3(sinal*.135,lado*.035,-.04)
			var bico=Vector3(sinal*.064,lado*.06,.015)
			face(raiz,ala,baixo,"ffe492")
			face(bico,baixo,Vector3(0,lado*.058,-.113),"ae5c1d")
			face(raiz,baixo,bico,"ed9f26")
			faixa(ala,baixo,Vector3(baixo.x,0,baixo.z),Vector3(ala.x,0,ala.z),"87481b")
			var a=Vector3(0,lado*.062,.04)
			var b=Vector3(sinal*.083,lado*.039,.146)
			var c=Vector3(0,lado*.058,.46)
			face(a,b,c,"202e57" if sinal<0 else "314783")
			face(b,Vector3(b.x*.77,b.y+lado*.009,b.z),c,"edb94d")
	joia(0,-.11,.0,.053,.155,.047,["21294f","5e6b8d","232c58","111933"])
	joia(0,-.206,.013,.048,.07,.034,ouro)
	joia(0,.025,.042,.113,.144,.049,ouro)
	joia(0,.025,.076,.068,.093,.04,safira)
	st.index()
	var mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0,mat)
	return mesh
