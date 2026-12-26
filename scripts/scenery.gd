class_name Scenery extends Node3D
var hts:PackedFloat32Array
var shore:=0.0
var tmat:=ShaderMaterial.new()
const W:=1024
const D:=384
const SX:=9000.0
const SZ:=2300.0
func height(x:float,z:float) -> float:
	var zz:=z-shore; var beach:=zz*0.075 if zz<0.0 else 7.0*(1.0-exp(-zz*0.095/7.0))
	beach=maxf(beach,-14.0)
	var fx:=clampf((x/SX+0.5)*(W-1),0,W-2); var fz:=clampf(zz/SZ*(D-1),0,D-2)
	var i:=int(fx); var j:=int(fz); var a:=fx-i; var b:=fz-j
	return beach+lerpf(lerpf(hts[j*W+i],hts[j*W+i+1],a),lerpf(hts[j*W+W+i],hts[j*W+W+i+1],a),b)
func build(shore_z:float) -> void:
	shore=shore_z; hts=FileAccess.get_file_as_bytes("res://data/relief_1024x384.bin").to_float32_array()
	var xs:=PackedFloat32Array(); for i in 640: xs.append((i/639.0-0.5)*SX)
	var zs:=PackedFloat32Array(); var z:=-190.0; var st:=5.0
	while z<SZ-10: zs.append(z); st=5.0 if z<-20 else (1.5 if z<70 else minf(st*1.05,14.0)); z+=st
	var P:=PackedVector3Array(); var N:=PackedVector3Array(); var I:=PackedInt32Array()
	for zz in zs:
		for x in xs:
			P.append(Vector3(x,height(x,shore+zz),shore+zz)); var e:=4.0
			N.append(Vector3(height(x-e,shore+zz)-height(x+e,shore+zz),2*e,height(x,shore+zz-e)-height(x,shore+zz+e)).normalized())
	var w:=xs.size()
	for j in zs.size()-1:
		for i in w-1:
			var a:=j*w+i; I.append_array([a,a+1,a+w,a+1,a+w+1,a+w])
	var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=P; ar[Mesh.ARRAY_NORMAL]=N; ar[Mesh.ARRAY_INDEX]=I
	var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	tmat.shader=load("res://shaders/chao.gdshader"); tmat.set_shader_parameter("n",Water.foam)
	for k in [["s1","sand_01_A"],["s1n","sand_01_N"],["s2","aerial_beach_01_A"],["s2n","aerial_beach_01_N"],["gr","aerial_grass_rock_A"],["rk","Rock064_A"],["rkn","Rock064_N"]]: tmat.set_shader_parameter(k[0],Arte.tex(k[1]))
	var mi:=MeshInstance3D.new(); mi.mesh=am; mi.material_override=tmat; mi.layers=5; add_child(mi)
	palms(); forest(); plants()
var copa:=ShaderMaterial.new()
func light(hz:Vector3,_sky:Vector3) -> void: tmat.set_shader_parameter("hz",hz*0.92); copa.set_shader_parameter("hz",hz*0.92)
func mminst(mesh:Mesh,T:Array,r0:=0.0,r1:=0.0,fade:=0.0) -> MultiMeshInstance3D:
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=mesh; mm.instance_count=T.size()
	for i in T.size(): mm.set_instance_transform(i,T[i])
	var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.visibility_range_begin=r0; mi.visibility_range_end=r1; mi.visibility_range_begin_margin=fade; mi.visibility_range_end_margin=fade; add_child(mi); return mi
func cards(P:Array,C:Array,r0:=0.0) -> void: # fotos: posicao + (especie, tom, tamanho, rotacao)
	if P.is_empty(): return
	var am:=ArrayMesh.new(); var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-8,0,-8),Vector3(8,0,8),Vector3(8,16,8),Vector3(-8,16,-8)]); ar[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP]); ar[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]); ar[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3]); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=true; mm.mesh=am; mm.instance_count=P.size(); var o:Vector3=P[P.size()/2]
	for i in P.size(): mm.set_instance_transform(i,Transform3D(Basis(),P[i]-o)); mm.set_instance_custom_data(i,C[i])
	var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.position=o; mi.material_override=copa; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_begin=r0; add_child(mi)
const PALM_CARD:=[15.04,14.27,16.04]
func palms() -> void:
	var rng:=RandomNumberGenerator.new(); copa.shader=load("res://shaders/copa.gdshader"); copa.set_shader_parameter("a",Arte.tex("atlas_A")); var pm:=ShaderMaterial.new(); pm.shader=load("res://shaders/palma.gdshader"); var hi:=[]; var lo:=[]
	for k in 3:
		for q in [1.0,0.45]: rng.seed=100+k; var m:=Arte.palm(rng,q); m.surface_set_material(0,Arte.bark()); m.surface_set_material(1,pm); (hi if q==1.0 else lo).append(m)
	rng.seed=5
	for c in 20:
		var x0:=-820.0+c*90.0; var T:=[[],[],[]]; var P:=[]; var C:=[]
		for i in 22:
			var x:=x0+rng.randf()*90.0; var z:=shore+31.0+pow(rng.randf(),1.6)*66.0+3.0*sin(x*0.05); var k:=rng.randi()%3; var s:=rng.randf_range(0.78,1.15); var p:=Vector3(x,height(x,z)-0.2,z); var ro:=rng.randf()*TAU; T[k].append(Transform3D(Basis(Vector3.UP,ro).scaled(Vector3.ONE*s),p)); P.append(p); C.append(Color(5+k,rng.randf(),float(PALM_CARD[k])*s,ro))
		for k in 3:
			if T[k].size()>0: mminst(hi[k],T[k],0.0,120.0); mminst(lo[k],T[k],120.0,330.0)
		cards(P,C,330.0)
func forest() -> void: # mata das encostas, em blocos para a placa de video descartar o que esta fora da tela
	var rng:=RandomNumberGenerator.new(); rng.seed=21; var x:=-2600.0
	while x<2800.0:
		var P:=[]; var C:=[]; var z:=40.0
		while z<1500.0:
			var st:=5.2+z*0.0085+absf(x-100.0)*0.0016; var xx:=x
			while xx<x+200.0:
				var px:=xx+rng.randf_range(-0.6,0.6)*st; var pz:=z+rng.randf_range(-0.6,0.6)*st; var h:=height(px,pz+shore)
				if h>3.0+0.8*Wave.n1(px*0.06) and Vector2(height(px+4,pz+shore)-height(px-4,pz+shore),height(px,pz+shore+4)-height(px,pz+shore-4)).length()<9.5:
					var edge:=Wave.ss(44.0,95.0,pz); var s:=rng.randf_range(12.5,19.0)*lerpf(0.42,1.0,edge)*(1.0+z*0.0004); P.append(Vector3(px,h-s*rng.randf_range(0.02,0.12),pz+shore)); C.append(Color(rng.randi()%5 if rng.randf()>0.035 or z>420.0 else 5+rng.randi()%3,rng.randf(),s if true else 0.0,rng.randf()*TAU))
				xx+=st
			z+=st*0.92
		cards(P,C); x+=200.0
func plants() -> void: # plantas e pedras escaneadas no alto da praia
	var rng:=RandomNumberGenerator.new(); rng.seed=9; var K:=[["fern_02",1.6,36,33.0,26.0,0.05],["rock_moss_set_01",0.42,2,26.0,40.0,0.0]]
	for k in K:
		var ms:=Arte.meshes("res://assets/mata/%s.bin"%k[0]); var mat:=Arte.leaf(k[0],k[5])
		if k[0]=="shrub_sorrel_01": mat.set_shader_parameter("tint",Color(0.72,0.98,0.55))
		if k[0]=="periwinkle_plant": mat.set_shader_parameter("tint",Color(0.45,0.80,0.45))
		if k[0]=="shrub_03": mat.set_shader_parameter("tint",Color(0.62,0.80,0.75))
		for c in 22:
			var x0:=-480.0+c*55.0
			for m in ms:
				var T:=[]
				for g in 3 if k[2]>10 else 1:
					var cx:=x0+rng.randf()*55.0; var cz:float=k[3]+3.0*sin(cx*0.05)+2.0*sin(cx*0.17)+pow(rng.randf(),1.5)*k[4]
					for i in maxi(int(k[2]/(3 if k[2]>10 else 1)),1):
						var x:=cx+rng.randfn()*1.5; var z:=cz+rng.randfn()*1.0; var s:float=k[1]*rng.randf_range(0.6,1.35); T.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),Vector3(x,height(x,z+shore)-(0.02 if k[5]>0.0 else 0.25*k[1]),z+shore)))
				mminst(m,T,0.0,170.0 if k[5]==0.0 else 95.0).material_override=mat
