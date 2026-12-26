class_name Arte
# pecas escaneadas (CC0): malhas em .bin e fotos webp em .img
static var cache:={}
static func tex(n:String,mip:=true) -> ImageTexture:
	if cache.has(n): return cache[n]
	var im:=Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/mata/%s.img"%n if not (n.begins_with("/") or n.begins_with("res:")) else n)); if mip: im.generate_mipmaps()
	var t:=ImageTexture.create_from_image(im); cache[n]=t; return t
static func meshes(path:String) -> Array[ArrayMesh]:
	var b:=FileAccess.get_file_as_bytes(path); var out:Array[ArrayMesh]=[]; var o:=4
	var v3:=func(a:PackedFloat32Array) -> PackedVector3Array:
		var r:=PackedVector3Array(); r.resize(a.size()/3)
		for i in r.size(): r[i]=Vector3(a[i*3],a[i*3+1],a[i*3+2])
		return r
	for k in b.decode_s32(0):
		var nv:=b.decode_s32(o); var ni:=b.decode_s32(o+4); o+=8; var ar:=[]; ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX]=v3.call(b.slice(o,o+nv*12).to_float32_array()); o+=nv*12; ar[Mesh.ARRAY_NORMAL]=v3.call(b.slice(o,o+nv*12).to_float32_array()); o+=nv*12
		var t:=b.slice(o,o+nv*8).to_float32_array(); o+=nv*8; var uv:=PackedVector2Array(); uv.resize(nv)
		for i in nv: uv[i]=Vector2(t[i*2],t[i*2+1])
		ar[Mesh.ARRAY_TEX_UV]=uv; ar[Mesh.ARRAY_INDEX]=b.slice(o,o+ni*4).to_int32_array(); o+=ni*4
		var st:=SurfaceTool.new(); st.create_from_arrays(ar); st.generate_tangents(); out.append(st.commit())
	return out
static func leaf(n:String,sway:=0.0) -> ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=load("res://shaders/planta.gdshader"); m.set_shader_parameter("a",tex(n+"_A")); m.set_shader_parameter("nm",tex(n+"_N")); m.set_shader_parameter("sway",sway); return m
# coqueiro: tronco com casca fotografada, folhas com foliolos dobrados e caidos
static func palm(rng:RandomNumberGenerator,q:=1.0) -> ArrayMesh:
	var tr:=SurfaceTool.new(); tr.begin(Mesh.PRIMITIVE_TRIANGLES); var ht:=rng.randf_range(8.5,13.5); var lean:=rng.randf_range(0.8,3.6); var prev:=[]; var top:=Vector3.ZERO; var ns:=16
	for i in ns+1:
		var f:=i/float(ns); var c:=Vector3(lean*pow(f,1.8),ht*f,0.25*sin(f*4.0)); var r:=lerpf(0.17,0.095,f)+0.14*exp(-f*16)+0.006*sin(f*90.0); var ring:=[]
		for k in 11: var a:=k*TAU/10; var d:=Vector3(cos(a),0,sin(a)); ring.append([c+d*r,d,Vector2(k/10.0,f*ht*0.32)])
		if i>0:
			for k in 10:
				for e in [prev[k],ring[k],prev[k+1],prev[k+1],ring[k],ring[k+1]]: tr.set_uv(e[2]); tr.set_normal(e[1]); tr.add_vertex(e[0])
		prev=ring; top=c
	tr.generate_tangents(); var am:=tr.commit()
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nf:=int(26*lerpf(0.75,1.0,q)); var seg:=int(34*q)
	for n in nf:
		var az:=n*2.39996+rng.randf()*0.25; var k:=n/float(nf-1); var ang:=lerpf(1.35,-0.75,pow(k,0.8))+rng.randf_range(-0.12,0.12); var L:=rng.randf_range(3.7,4.9)*lerpf(0.75,1.0,sin(PI*clampf(k*0.8+0.2,0,1))); var o:=Vector3(cos(az),0,sin(az)); var side:=Vector3(-sin(az),0,cos(az)); var p:=top+Vector3(0,0.05,0)+o*0.10
		var old:=smoothstep(0.80,1.0,k); var base:=Color(0.055,0.13,0.028).lerp(Color(0.15,0.22,0.05),rng.randf()*0.7).lerp(Color(0.30,0.21,0.10),old*rng.randf_range(0.4,1.0)); var bend:=rng.randf_range(1.15,1.75)
		for i in seg:
			var f:=(i+0.5)/seg; var d:=o*cos(ang)+Vector3.UP*sin(ang); var np:=p+d*L/seg; var upv:=side.cross(d).normalized(); if upv.y<0: upv=-upv
			var w:=0.030*(1.0-f)+0.006
			for e in [[p-side*w,0],[np-side*w,0],[p+side*w,0],[p+side*w,0],[np-side*w,0],[np+side*w,0]]: st.set_color(base.lerp(Color(0.30,0.31,0.11),0.45)); st.set_uv(Vector2(0.5,f)); st.set_normal(upv); st.add_vertex(e[0])
			if f>0.10:
				var ll:=(0.98*pow(sin(PI*clampf(f*0.90+0.10,0,1)),0.65)+0.06)*rng.randf_range(0.9,1.08)
				for s in [-1.0,1.0]:
					var dr:Vector3=(side*s*0.92+d*(0.42+0.5*f)-Vector3.UP*(0.20+0.55*rng.randf()*(0.4+k))+upv*0.22).normalized(); var m1:Vector3=p+dr*ll*0.52; var tipv:Vector3=m1+(dr-Vector3.UP*(0.42+0.30*k)).normalized()*ll*0.50; var wd:Vector3=d*0.030/q; var nn:Vector3=(upv+side*s*0.35).normalized(); var cc:=base*rng.randf_range(0.82,1.18)
					for e in [[p-wd,0.0],[p+wd,0.0],[m1-wd,0.5],[m1-wd,0.5],[p+wd,0.0],[m1+wd,0.5],[m1-wd,0.5],[m1+wd,0.5],[tipv,1.0]]: st.set_color(cc.lerp(Color(0.34,0.30,0.12),e[1]*e[1]*0.30)); st.set_uv(Vector2(e[1],f)); st.set_normal(nn); st.add_vertex(e[0])
			p=np; ang-=bend/seg*(0.45+1.1*f)
	for n in 7: # cocos
		var a:=n*0.9; var c:=top+Vector3(cos(a)*0.22,-0.18-0.05*(n%3),sin(a)*0.22); var sp:=SphereMesh.new(); sp.radius=0.115; sp.height=0.27; sp.radial_segments=8; sp.rings=5; var sa:=sp.surface_get_arrays(0)
		for i in sa[Mesh.ARRAY_INDEX]: st.set_color(Color(0.23,0.25,0.07)); st.set_uv(Vector2(0,0)); st.set_normal(sa[Mesh.ARRAY_NORMAL][i]); st.add_vertex(c+sa[Mesh.ARRAY_VERTEX][i])
	return st.commit(am)
static func bark() -> StandardMaterial3D:
	var m:=StandardMaterial3D.new(); m.albedo_texture=tex("palm_tree_bark_A"); m.albedo_color=Color(0.38,0.33,0.28); m.normal_enabled=true; m.normal_texture=tex("palm_tree_bark_N"); m.normal_scale=1.3; m.roughness=0.92; return m
