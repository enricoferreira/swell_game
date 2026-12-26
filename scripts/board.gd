class_name Board
# tipos: comprimento, largura, espessura (m), bico (0 fino..1 redondo), rabeta
const TYPES:=[
 {"nome":"Pranchinha 5'10","L":1.78,"W":0.475,"T":0.06,"nose":0.0,"tail":0.55,"rock":0.13},
 {"nome":"Evolution 7'4","L":2.24,"W":0.54,"T":0.07,"nose":0.45,"tail":0.5,"rock":0.11},
 {"nome":"Longboard 9'2","L":2.79,"W":0.585,"T":0.075,"nose":1.0,"tail":0.65,"rock":0.09}]
static func half_w(b:Dictionary,f:float) -> float: # f 0 rabeta .. 1 bico
	var pn:float=lerpf(1.15,2.6,b.nose); var a:float=1.0-pow(maxf((f-0.47)/0.53,0.0),pn+0.55); var q:float=1.0-(1.0-b.tail)*pow(maxf((0.47-f)/0.47,0.0),2.1)
	return b.W*0.5*pow(maxf(a,0.0),0.72)*q*(sqrt(minf(f/0.018,1.0)))
static func rocker(b:Dictionary,f:float) -> float: return b.rock*pow(maxf((f-0.42)/0.58,0),2.4)+0.05*pow(maxf((0.42-f)/0.42,0),2.0)
static func mesh(b:Dictionary,c1:Color,c2:Color) -> ArrayMesh:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var NL:=64; var R:=[]
	for i in NL+1:
		var f:=i/float(NL); var w:float=maxf(half_w(b,f),0.002); var th:float=b.T*pow(sin(PI*clampf(f*0.94+0.03,0,1)),0.5); var y:float=rocker(b,f); var ring:=[]
		for k in 24:
			var a:=k*TAU/24.0; var x:=signf(cos(a))*pow(absf(cos(a)),0.62)*w; var yy:=signf(sin(a))*pow(absf(sin(a)),0.9)*th*0.5
			ring.append(Vector3(x,y+yy,(0.5-f)*b.L))
		R.append(ring)
	for i in NL:
		for k in 24:
			var q:=(k+1)%24; var f:=i/float(NL)
			for e in [[i,k],[i+1,k],[i,q],[i,q],[i+1,k],[i+1,q]]:
				var p:Vector3=R[e[0]][e[1]]; var ff:float=e[0]/float(NL)
				var col:=c1 if not (ff>0.70 and ff<0.735 or ff>0.75 and ff<0.76) else c2
				if ff<0.26 and ff>0.05 and p.y>rocker(b,ff): col=Color(0.06,0.065,0.07)
				st.set_color(col); st.set_uv(Vector2(p.x,ff)); st.add_vertex(p)
	for fx in ([0.0] if b.nose>0.9 else [-0.55,0.0,0.55]):
		var zf:float=0.5*b.L-(0.13 if fx==0.0 else 0.28); var xx:float=fx*half_w(b,0.14)*1.3; var hh:=0.21 if b.nose>0.9 else 0.115
		var pr:=[Vector3(xx,-0.0,zf-hh*0.55),Vector3(xx,-hh*0.65,zf+hh*0.25),Vector3(xx,-hh,zf+hh*0.62),Vector3(xx,-hh*0.4,zf+hh*0.38),Vector3(xx,0,zf+hh*0.35)]
		for k in 3:
			for v in [pr[0],pr[k+1],pr[k+2]]: st.set_color(c2); st.set_uv(Vector2(1,0)); st.add_vertex(v)
	st.generate_normals(); return st.commit()
static func material() -> StandardMaterial3D:
	var m:=StandardMaterial3D.new(); m.vertex_color_use_as_albedo=true; m.vertex_color_is_srgb=true; m.roughness=0.22; m.clearcoat_enabled=true; m.clearcoat=0.8; m.clearcoat_roughness=0.06; m.cull_mode=BaseMaterial3D.CULL_DISABLED; return m
