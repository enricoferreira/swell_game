class_name Water extends RefCounted
static var foam:ImageTexture
static var tex:={}; static var esp:ImageTexture; static var filme:Texture2DArray
static func bin_tex(path:String,n:int) -> ImageTexture:
	var im:=Image.create_from_data(n,n,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes(path)); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
static func load_tex() -> void:
	if not tex.is_empty(): return
	foam=bin_tex("res://data/foam_1024.bin",1024)
	var b:=FileAccess.get_file_as_bytes("res://data/wave_profile.bin")
	tex["prof"]=ImageTexture.create_from_image(Image.create_from_data(b.decode_s32(0),b.decode_s32(4),false,Image.FORMAT_RGBAF,b.slice(8)))
	var sb:=FileAccess.get_file_as_bytes("res://data/sea_256x32.bin"); var ims:Array[Image]=[]; var sz:=256*256*4
	for i in 32:
		var im:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,sb.slice(i*sz,(i+1)*sz)); im.generate_mipmaps(); ims.append(im)
	var ta:=Texture2DArray.new(); ta.create_from_images(ims); tex["sea"]=ta; tex["foam_tex"]=foam
	esp=Arte.tex("res://assets/agua/espuma.img"); tex["esp"]=esp
	var db:=FileAccess.get_file_as_bytes("res://data/tubo_sdf.bin"); var sl:Array[Image]=[]
	for i in 49: sl.append(Image.create_from_data(256,64,false,Image.FORMAT_RH,db.slice(i*32768,(i+1)*32768)))
	var t3:=ImageTexture3D.new(); t3.create(Image.FORMAT_RH,256,64,49,false,sl); tex["sdf"]=t3
	var cb:=FileAccess.get_file_as_bytes("res://data/caustica.bin"); var ci:Array[Image]=[]
	for i in 32: var im:=Image.create_from_data(256,256,false,Image.FORMAT_L8,cb.slice(i*65536,(i+1)*65536)); im.generate_mipmaps(); ci.append(im)
	var ca:=Texture2DArray.new(); ca.create_from_images(ci); tex["cau"]=ca
	var fi:Array[Image]=[]
	for i in 8: var im:=Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/agua/respingo%d.img"%i)); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps(); fi.append(im)
	filme=Texture2DArray.new(); filme.create_from_images(fi)
static func material(sh:String) -> ShaderMaterial:
	load_tex(); var m:=ShaderMaterial.new(); m.shader=load("res://shaders/%s.gdshader"%sh)
	for k in tex: m.set_shader_parameter(k,tex[k])
	return m
# malha: x em metros a partir do centro, z = secao v. dens 1 = perto do surfista
static func grid(dx:float,flat:float,grow:float,nv:int,nb:int,nf:int,only_back:=false) -> ArrayMesh:
	var half:Array[float]=[]; var x:=0.0; var st:=dx
	while x<4600.0:
		half.append(x); x+=st
		if x>flat: st*=grow
	var xs:=PackedFloat32Array(); var vs:=PackedFloat32Array()
	for i in range(half.size()-1,0,-1): xs.append(-half[i])
	for q in half: xs.append(q)
	for i in range(nb,0,-1): vs.append(-float(i)/nb)
	if only_back: vs.append(0.0)
	else:
		for i in nv: vs.append(float(i)/(nv-1))
		for i in range(1,nf+1): vs.append(1.0+float(i)/nf)
	var pts:=PackedVector3Array(); pts.resize(xs.size()*vs.size()); var k:=0
	for v in vs:
		for u in xs: pts[k]=Vector3(u,0,v); k+=1
	var idx:=PackedInt32Array(); idx.resize((xs.size()-1)*(vs.size()-1)*6); k=0; var w:=xs.size()
	for j in vs.size()-1:
		for i in w-1:
			var a:=j*w+i
			idx[k]=a; idx[k+1]=a+1; idx[k+2]=a+w; idx[k+3]=a+1; idx[k+4]=a+w+1; idx[k+5]=a+w; k+=6
	var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=pts; ar[Mesh.ARRAY_INDEX]=idx
	var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar); return am
static func strip(m:ShaderMaterial,x0:float,x1:float,nx:int,ns:int,nl:int) -> MeshInstance3D:
	var P:=PackedVector3Array(); var I:=PackedInt32Array()
	for l in nl:
		var o:=P.size()
		for j in ns:
			for i in nx: P.append(Vector3(lerpf(x0,x1,i/float(nx-1)),j/float(ns-1),l))
		for j in ns-1:
			for i in nx-1:
				var a:=o+j*nx+i; I.append_array([a,a+1,a+nx,a+1,a+nx+1,a+nx])
	var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=P; ar[Mesh.ARRAY_INDEX]=I
	var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	return inst(am,m,false)
static func inst(me:Mesh,m:Material,shadow:bool) -> MeshInstance3D:
	var mi:=MeshInstance3D.new(); mi.mesh=me; mi.material_override=m; mi.custom_aabb=AABB(Vector3(-6000,-60,-6000),Vector3(12000,200,12000)); mi.extra_cull_margin=16000
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return mi
