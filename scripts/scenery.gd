class_name Scenery extends Node3D
const TS:="""shader_type spatial; render_mode diffuse_burley;
uniform sampler2D n : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec3 hz : source_color=vec3(0.62,0.75,0.88); 
varying vec3 w; varying vec3 wn;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; }
void fragment(){
 vec2 r1=mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*w.xz; float a=texture(n,w.xz*0.00087).g,b=texture(n,r1*0.0113).g*0.6+texture(n,w.xz*0.0047).g*0.4,c=texture(n,r1*0.071).g*0.5+texture(n,w.zx*0.0293).g*0.5;
 vec3 sand=mix(vec3(0.62,0.50,0.35),vec3(0.80,0.70,0.53),c*0.6+b*0.4);
 float dd0=length(CAMERA_POSITION_WORLD-w); float nr=exp(-dd0/14.0); float g1=texture(n,w.xz*0.9).g, g2=texture(n,r1*5.7).b, g3=texture(n,w.xz*19.0).b;
 sand*=mix(1.0,(0.80+0.24*g1)*(0.80+0.36*g3),nr); sand=mix(sand,vec3(0.90,0.86,0.76),step(0.93,g2)*nr*0.35);
 float wet=1.0-smoothstep(0.10,0.75,w.y+0.35*(b-0.5)); sand*=mix(1.0,0.50,wet);
 vec3 forest=mix(vec3(0.028,0.075,0.018),vec3(0.11,0.19,0.045),clamp(b*0.8+c*0.5-0.15,0.0,1.0)); forest=mix(forest,vec3(0.17,0.20,0.07),smoothstep(0.5,0.8,a)*0.5);
 vec3 rock=mix(vec3(0.13,0.09,0.07),vec3(0.27,0.21,0.17),b);
 float sl=1.0-wn.y; vec3 land=mix(forest,rock,smoothstep(0.42,0.62,sl+0.15*(c-0.5)));
 float g=smoothstep(4.2,6.5,w.y+3.0*(b-0.5));
 vec3 col=mix(sand,land,g);
 float dd=length(CAMERA_POSITION_WORLD-w); float f=1.0-exp(-dd/9500.0);
 ALBEDO=mix(col*mix(1.0,0.55+0.75*c,g),vec3(0.0),f); EMISSION=hz*f*0.62; ROUGHNESS=mix(0.95,0.22,wet*(1.0-g)); SPECULAR=0.3*(1.0-f);
 vec3 nn=wn+vec3(b-0.5,0.0,c-0.5)*g*0.9+(vec3(c-0.5,0.0,b-0.5)*0.22+vec3(g1-0.5+0.7*(g3-0.5),0.0,texture(n,w.xz*0.9+0.03).g-0.5+0.5*(g2-0.5))*0.75*nr*(1.0-0.7*wet))*(1.0-g); NORMAL=normalize((VIEW_MATRIX*vec4(normalize(nn),0.0)).xyz);
}"""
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
	var s:=Shader.new(); s.code=TS; tmat.shader=s; tmat.set_shader_parameter("n",Water.foam); tmat.set_shader_parameter("shore",shore)
	var mi:=MeshInstance3D.new(); mi.mesh=am; mi.material_override=tmat; mi.layers=5; add_child(mi)
	palms(); bushes()
func palm_mesh(rng:RandomNumberGenerator) -> ArrayMesh:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ht:=rng.randf_range(8,13); var lean:=rng.randf_range(0.8,3.0); var top:=Vector3.ZERO; var prev:=[]
	for i in 11:
		var f:=i/10.0; var c:=Vector3(lean*f*f,ht*f,0); var r:=lerpf(0.23,0.11,f)+0.10*exp(-f*14); var ring:=[]
		for k in 8: ring.append([c+Vector3(cos(k*TAU/8),0,sin(k*TAU/8))*r,Vector3(cos(k*TAU/8),0,sin(k*TAU/8))])
		if i>0:
			for k in 8:
				var q:=(k+1)%8
				for e in [prev[k],ring[k],prev[q],prev[q],ring[k],ring[q]]:
					st.set_color(Color(0.30,0.25,0.19)*(0.8+0.3*float(i%2))); st.set_normal(e[1]); st.add_vertex(e[0])
		prev=ring; top=c
	for n in 24:
		var az:=n*2.399+rng.randf()*0.3; var up:=lerpf(1.15,-0.65,n/23.0); var L:=rng.randf_range(3.6,4.6)
		var o:=Vector3(cos(az),0,sin(az)); var side:=Vector3(-sin(az),0,cos(az)); var pp:=top; var ang:=up
		var gc:=Color(0.10,0.20,0.045).lerp(Color(0.24,0.27,0.07),rng.randf()) if n<20 else Color(0.33,0.25,0.12)
		for i in 16:
			var np:=pp+(o*cos(ang)+Vector3.UP*sin(ang))*L/16.0; ang-=0.105+0.02*rng.randf()
			var f:=i/15.0; var ll:=0.95*sin(PI*clampf(f*0.86+0.14,0,1))+0.08
			for sg in [-1.0,1.0]:
				var dirv:Vector3=(side*sg*0.86+o*0.45-Vector3.UP*(0.40+0.25*rng.randf())).normalized()*ll
				var nn:Vector3=(Vector3.UP+side*sg*0.4).normalized()
				st.set_normal(nn); st.set_color(gc*0.75); st.add_vertex(pp); st.set_normal(nn); st.set_color(gc*0.75); st.add_vertex(pp.lerp(np,0.75)); st.set_normal(nn); st.set_color(gc*1.25); st.add_vertex(np+dirv)
			pp=np
	return st.commit()
func palms() -> void:
	var rng:=RandomNumberGenerator.new(); rng.seed=5
	var m:=StandardMaterial3D.new(); m.vertex_color_use_as_albedo=true; m.cull_mode=BaseMaterial3D.CULL_DISABLED; m.roughness=0.55; m.backlight_enabled=true; m.backlight=Color(0.10,0.16,0.03)
	for t in 5:
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=palm_mesh(rng); mm.instance_count=110
		for i in 110:
			var x:=rng.randf_range(-700,800); var z:=shore+33.0+pow(rng.randf(),1.8)*70.0
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.8,1.2)),Vector3(x,height(x,z)-0.2,z)))
		var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.material_override=m; add_child(mi)

func bushes() -> void: # vegetacao rasteira de praia
	var rng:=RandomNumberGenerator.new(); rng.seed=9; var m:=StandardMaterial3D.new(); m.vertex_color_use_as_albedo=true; m.cull_mode=BaseMaterial3D.CULL_DISABLED; m.roughness=0.6; m.backlight_enabled=true; m.backlight=Color(0.08,0.13,0.02)
	for t in 3:
		var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 340:
			var a:=rng.randf()*TAU; var e:=rng.randf()*1.45; var r:=rng.randf_range(0.72,1.0); var n:=Vector3(cos(a)*cos(e),sin(e),sin(a)*cos(e)); var p:=n*r*Vector3(1.25,0.8,1.25); var u:=n.cross(Vector3(rng.randf()-0.5,1,rng.randf()-0.5)).normalized(); var w:=(n+Vector3.UP*0.5).normalized(); var s:=rng.randf_range(0.10,0.19); var c:=Color(0.07,0.15,0.035).lerp(Color(0.20,0.29,0.08),rng.randf()*(0.3+0.7*n.y)); 
			for q in [p-u*s*0.5,p+w*s*1.5,p+u*s*0.5]: st.set_color(c); st.set_normal((n+Vector3.UP*0.4).normalized()); st.add_vertex(q)
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=st.commit(); mm.instance_count=420
		for i in 420:
			var x:=rng.randf_range(-520,620); var z:=29.0+3.0*sin(x*0.05)+2.0*sin(x*0.17)+pow(rng.randf(),1.5)*34.0; var sc:=rng.randf_range(0.5,1.5)
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(sc,sc*rng.randf_range(0.6,1.0),sc)),Vector3(x,height(x,z)-0.12,z)))
		var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.material_override=m; add_child(mi)
