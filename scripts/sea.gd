class_name Sea extends Node3D
# O mar inteiro: gera series, faz cada onda crescer, quebrar e morrer, e desenha
const ZBREAK:=-330.0
const G:=9.81
var hs:=2.6; var period:=12.5; var c:=7.6; var lam:=95.0; var chop:=0.22; var t:=20.0; var vp:=6.4; var left_len:=175.0; var right_len:=150.0
var waves:Array[Wave]=[]; var strips:Array[MeshInstance3D]=[]; var smats:Array[ShaderMaterial]=[]; var sheet:MeshInstance3D; var shmat:ShaderMaterial
var hi:ArrayMesh; var lo:ArrayMesh; var veil:ShaderMaterial; var mist:ShaderMaterial; var veil_i:MeshInstance3D; var mist_i:MeshInstance3D; var fx:=Node3D.new(); var spit:GPUParticles3D
var pmats:Array[StandardMaterial3D]=[]; var emit:Array[GPUParticles3D]=[]; var count:=0; var focus:=Vector3.ZERO; var fside:=1.0; var fwave:Wave; var rng:=RandomNumberGenerator.new(); var pace:=1.0; var spawn_t:=0.0; static var hb:PackedByteArray
const SET:=[0.55,0.8,1.0,0.94,0.72,0.38,0.32,0.42]
func setup() -> void:
	Wave.init(); Water.load_tex(); rng.seed=11
	mesh_quality(2)
	for i in 6:
		var m:=Water.material("water"); smats.append(m); var mi:=Water.inst(lo,m,true); add_child(mi); strips.append(mi)
	shmat=Water.material("water"); shmat.set_shader_parameter("sheet",1.0); sheet=Water.inst(Water.grid(1.2,60,1.06,0,90,0,true),shmat,false); add_child(sheet)
	veil=Water.material("veil"); mist=Water.material("mist"); veil.render_priority=1; mist.render_priority=2
	veil_i=Water.strip(veil,-6.8,0.6,190,22,3); mist_i=Water.strip(mist,-9.5,-0.5,230,14,7); add_child(veil_i); add_child(mist_i); add_child(fx); spray()
	reset()
func mesh_quality(q:int) -> void:
	hi=Water.grid([0.24,0.18,0.14,0.115][q],[14.0,18.0,22.0,26.0][q],1.045,[130,180,240,288][q],22,30); lo=Water.grid(0.55,24,1.06,[72,96,120,140][q],14,18)
func configure(face:float,wind:float) -> void:
	hs=face; c=sqrt(G*(1.25*face+0.75*face)); lam=c*period; vp=c*0.86; chop=wind; reset()
func reset() -> void:
	waves.clear(); count=2; var z:=-60.0
	while z>-330.0-3.0*lam: add_wave(z); z-=lam
	spawn_t=0.0
	for w in waves: advance(w,0.0)
	order()
func add_wave(z:float) -> void:
	var w:=Wave.new(); w.H0=hs*SET[count%SET.size()]*rng.randf_range(0.94,1.05); w.x0=rng.randf_range(-14,14); w.p1=w.x0; w.p2=w.x0; w.crest_z=z; w.id=count; count+=1
	if z>ZBREAK: # onda que ja vinha quebrando quando o jogo comecou
		var k:=(z-ZBREAK)/c; w.p1=w.x0+minf(vp*k,left_len); w.p2=w.x0-minf(vp*k*0.8,right_len); w.pcap=6.0
	waves.append(w)
func advance(w:Wave,dt:float) -> void:
	w.crest_z+=c*dt; w.age+=dt; var z:=w.crest_z
	var grow:=lerpf(0.45,1.0,Wave.ss(ZBREAK-95.0,ZBREAK,z))*Wave.ss(-330.0-3.2*lam,-330.0-2.3*lam,z)
	var die:=1.0-0.86*Wave.ss(-110.0,-12.0,z); w.H=maxf(w.H0*grow*die,0.12)
	# ondas menores quebram mais perto da praia
	var zb:=zbreak(w); var k:=z-zb-w.hold; var cap:=0.35+0.65*Wave.ss(-48.0,-16.0,k)+0.95*Wave.ss(-18.0,0.0,k)+4.05*Wave.ss(-2.0,34.0,k)
	w.pcap=maxf(w.pcap if dt>0.0 else 0.3,cap)
	if w.pcap>1.95 and dt>0.0:
		w.p1=minf(w.p1+vp*pace_for(w)*dt,w.x0+left_len); w.p2=maxf(w.p2-vp*0.80*pace_for(w)*dt,w.x0-right_len)
func zbreak(w:Wave) -> float: return lerpf(-262.0,ZBREAK,clampf(w.H0/hs,0,1))
func pace_for(w:Wave) -> float: return pace if w.ridden else 1.0
func order() -> void:
	waves.sort_custom(func(a:Wave,b:Wave): return a.crest_z>b.crest_z)
	for i in waves.size():
		var w:=waves[i]; w.zf=30.0 if i==0 else (w.crest_z+waves[i-1].crest_z)*0.5; w.zb=w.crest_z-lam*0.5 if i==waves.size()-1 else (w.crest_z+waves[i+1].crest_z)*0.5
func step(dt:float) -> void:
	t+=dt
	for w in waves: advance(w,dt)
	while waves.size()>0 and waves[0].crest_z>6.0: waves.pop_front()
	if waves[-1].crest_z>-330.0-3.0*lam+lam: add_wave(waves[-1].crest_z-lam)
	order()
func wave_at(z:float) -> Wave:
	for w in waves:
		if z<=w.zf and z>=w.zb: return w
	return null
func swash(x:float,z:float) -> float: return Wave.ss(-26,-1,z)*(0.10+0.16*sin(t*0.52+x*0.013+1.3*Wave.n1(x*0.03)))
func rip(mx:float,mz:float) -> float: # ondulacao fina, a mesma que o shader desenha
	if hb.is_empty(): hb=FileAccess.get_file_as_bytes("res://data/sea_h_128x32.bin")
	var fx:=fposmod(mx/24.0,1.0)*128.0-0.5; var fz:=fposmod(mz/24.0,1.0)*128.0-0.5; var ix:=floori(fx); var iz:=floori(fz); var a:=fx-ix; var b:=fz-iz; var fr:=fposmod(t*5.0,32.0); var k:=int(fr); var g:=fr-k
	var x0:=ix&127; var x1:=(ix+1)&127; var z0:=(iz&127)*128; var z1:=((iz+1)&127)*128; var o:=k*16384; var q:=((k+1)&31)*16384
	var A:=lerpf(lerpf(hb[o+z0+x0],hb[o+z0+x1],a),lerpf(hb[o+z1+x0],hb[o+z1+x1],a),b); var B:=lerpf(lerpf(hb[q+z0+x0],hb[q+z0+x1],a),lerpf(hb[q+z1+x0],hb[q+z1+x1],a),b); return (lerpf(A,B,g)/255.0-0.5)*2.0*chop
func rip_w(w:Wave,x:float,v:float,p:Vector3) -> float: return rip(x,w.mat(x,v))*(1.0-0.78*Wave.ss(-2.0,0.0,2.0-absf(p.z-w.crest_z)/w.H))*Wave.ss(0.0,-22.0,p.z)
func surface(x:float,z:float) -> Dictionary: # altura, normal e fase da agua num ponto
	var w:=wave_at(z)
	if w==null: return {"y":rip(x,z)*Wave.ss(0,-22,z),"n":Vector3.UP,"p":0.0,"w":null,"v":0.0,"zl":99.0}
	var zl:=w.local_z(x,z); var e0:=w.pos(x,0.0)
	if z<=e0.z: # costas da onda ate a proxima
		var k:=clampf((e0.z-z)/maxf(e0.z-w.zb,0.1),0,1); return {"y":e0.y*(1.0-k)+rip(x,z+(w.mat(x,0.0)-e0.z)*(1.0-k))+swash(x,z),"n":Vector3.UP,"p":w.ph(x),"w":w,"v":0.0,"zl":zl}
	var e1:=w.pos(x,1.0)
	if z>=e1.z:
		var k:=clampf((z-e1.z)/maxf(w.zf-e1.z,0.1),0,1); return {"y":e1.y*(1.0-k)+rip(x,z)*Wave.ss(0,-22,z)+swash(x,z),"n":Vector3.UP,"p":w.ph(x),"w":w,"v":1.0,"zl":zl}
	var v:=w.v_at(x,z); var n:=w.normal(x,v); if n.y<0.05: n=Vector3(n.x,0.05,n.z).normalized()
	var P:=w.pos(x,v); return {"y":P.y+rip_w(w,x,v,P)/maxf(n.y,0.5)+swash(x,z),"n":n,"p":w.ph(x),"w":w,"v":v,"zl":zl}
func floor_y(x:float,z:float) -> float: # agua sob quem esta na frente da onda, mesmo debaixo do lip
	var w:=wave_at(z)
	if w==null: return 0.0
	var zl:=w.local_z(x,z); var p:=w.ph(x)
	if p<1.9 or zl<-0.25 or zl>3.9: return float(surface(x,z).y)
	return w.pos(x,w.v_front(x,z)).y
func draw(cam:Vector3) -> void:
	var cxx:=roundf(focus.x*2.0)/2.0; var near:Wave=null; var bd:=1e9
	for w in waves:
		var dd:=absf(focus.z-w.crest_z-0.5*w.H)
		if dd<bd: bd=dd; near=w
	for i in strips.size():
		strips[i].visible=i<waves.size()
		if i>=waves.size(): continue
		var w:=waves[i]; var m:=smats[i]; strips[i].mesh=hi if w==near else lo; strips[i].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if w==near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		put(m,w); m.set_shader_parameter("cx",cxx)
	var l:=waves[-1]
	for kv in [["zb",l.zb+0.4],["crest_z",l.crest_z],["H",hs*0.9],["lambda",lam],["cx",cxx],["t",t],["chop",chop]]: shmat.set_shader_parameter(kv[0],kv[1])
	# efeitos so na onda quebrando mais perto de quem joga
	var best:Wave=null; bd=1e9
	for w in waves:
		if w.p1-w.p2>1.0 and w.H>0.5:
			var dd:=absf(focus.z-w.crest_z)+0.3*minf(absf(focus.x-w.p1),absf(focus.x-w.p2))
			if dd<bd: bd=dd; best=w
	var on:=best!=null and bd<260.0; veil_i.visible=on; mist_i.visible=on; fx.visible=on
	if on:
		var sd:=1.0 if absf(focus.x-best.p1)<=absf(focus.x-best.p2) else -1.0; fwave=best; fside=sd
		for m in [veil,mist]: put(m,best); m.set_shader_parameter("side",sd)
		var g:=(best.p1-best.p2)*0.5; var k:=clampf(g/(8.0*best.H),0.05,1.0); var s:=best.H/3.2
		fx.transform=Transform3D(Basis(Vector3(sd*s*k,0,0),Vector3(0,s,0),Vector3(0,0,s)),Vector3(best.p1 if sd>0 else best.p2,0,best.crest_z))
func put(m:ShaderMaterial,w:Wave) -> void:
	m.set_shader_parameter("H",w.H); m.set_shader_parameter("p1",w.p1); m.set_shader_parameter("p2",w.p2); m.set_shader_parameter("pcap",w.pcap); m.set_shader_parameter("crest_z",w.crest_z)
	m.set_shader_parameter("zb",w.zb); m.set_shader_parameter("zf",w.zf); m.set_shader_parameter("lambda",lam); m.set_shader_parameter("t",t); m.set_shader_parameter("chop",chop)
func light(sd:Vector3,sc:Vector3,sky:Vector3) -> void:
	for m in smats+[shmat,veil,mist]: m.set_shader_parameter("sun_dir",sd); m.set_shader_parameter("sun_col",sc); m.set_shader_parameter("sky_col",sky)
	var q:=sky*0.66+sc*0.42
	for pm in pmats: pm.albedo_color=Color(q.x*0.99,q.y*1.03,q.z*0.98)*float(pm.get_meta("lum"))
func puff_tex() -> ImageTexture:
	var im:=Image.create(128,128,true,Image.FORMAT_RGBA8); var n:=FastNoiseLite.new(); n.frequency=0.035; n.fractal_octaves=5
	for y in 128:
		for x in 128:
			var r:=Vector2(x-63.5,y-63.5).length()/63.5; var v:=clampf(1.0-r,0,1); var q:=n.get_noise_2d(x,y)*0.5+0.5
			var lt:=clampf(0.80+0.30*(63.5-y)/63.5*r+0.55*(q-0.5),0.45,1.12); im.set_pixel(x,y,Color(lt,lt*1.01,lt*1.03,clampf(pow(v,1.15)*1.7*(q*1.9-0.55),0,1)))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func drop_tex(cnt:=70,s0:=0.7,s1:=2.6) -> ImageTexture:
	var im:=Image.create(128,128,true,Image.FORMAT_RGBA8); im.fill(Color(1,1,1,0)); var r:=RandomNumberGenerator.new(); r.seed=4
	for i in cnt:
		var p:=Vector2(r.randfn(64,22),r.randfn(64,22)); var s:=r.randf_range(s0,s1)
		for y in range(int(p.y-6),int(p.y+7)):
			for x in range(int(p.x-6),int(p.x+7)):
				if x>=0 and y>=0 and x<128 and y<128: im.set_pixel(x,y,Color(1,1,1,maxf(im.get_pixel(x,y).a,(0.45+0.55*fmod(i*0.618,1.0))*clampf((s-Vector2(x,y).distance_to(p))*0.6,0,1))))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func emitter(n:int,life:float,pos:Vector3,ext:Vector3,vel:Vector3,spread:float,v0:float,v1:float,grav:Vector3,s0:float,s1:float,alpha:float,tex:Texture2D,grow:float,prox:=0.5,lum:=1.55) -> GPUParticles3D:
	var p:=GPUParticles3D.new(); p.amount=n; p.lifetime=life; p.preprocess=life*1.5; p.local_coords=true; p.visibility_aabb=AABB(Vector3(-120,-20,-60),Vector3(240,60,120)); p.position=pos*3.2
	var m:=ParticleProcessMaterial.new(); m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents=ext*3.2; m.direction=vel.normalized(); m.spread=spread; m.initial_velocity_min=v0; m.initial_velocity_max=v1; m.gravity=grav; m.scale_min=s0; m.scale_max=s1
	m.angle_min=-180 if grow<=0.0 else -35; m.angle_max=180 if grow<=0.0 else 35; m.damping_min=0.3; m.damping_max=1.2
	var cu:=Curve.new(); cu.add_point(Vector2(0,0.35)); cu.add_point(Vector2(1,1)); cu.max_value=1.0; var ct:=CurveTexture.new(); ct.curve=cu
	if grow>0.0: m.scale_curve=ct
	var ig:=Gradient.new(); ig.set_color(0,Color(0.66,0.72,0.76)); ig.set_color(1,Color(1.08,1.06,1.03)); var it:=GradientTexture1D.new(); it.gradient=ig; it.use_hdr=true; m.color_initial_ramp=it
	var g:=Gradient.new(); g.set_color(0,Color(1,1,1,0)); g.set_color(1,Color(1,1,1,0)); g.add_point(0.10,Color(1,1,1,alpha)); g.add_point(0.45,Color(1,1,1,alpha*0.6)); var gt:=GradientTexture1D.new(); gt.gradient=g; m.color_ramp=gt
	p.process_material=m; var q:=QuadMesh.new(); q.size=Vector2.ONE; var sm:=StandardMaterial3D.new(); sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo=true; sm.albedo_texture=tex; sm.albedo_color=Color(0.93,0.96,0.98); sm.roughness=1.0; sm.cull_mode=BaseMaterial3D.CULL_DISABLED; sm.render_priority=3; sm.metallic_specular=0.0; sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; pmats.append(sm); sm.set_meta("lum",lum); sm.proximity_fade_enabled=prox>0.0; sm.proximity_fade_distance=maxf(prox,0.01)
	if prox<=0.0 or grow<=0.0: sm.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; sm.distance_fade_min_distance=0.45; sm.distance_fade_max_distance=1.8
	q.material=sm; p.draw_pass_1=q; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fx.add_child(p); emit.append(p); return p
func spray() -> void:
	var pf:=puff_tex(); var dr:=drop_tex(); var sp:=drop_tex(26,1.6,4.6)
	emitter(1400,1.5,Vector3(-1.2,1.0,0.35),Vector3(2.0,0.03,0.25),Vector3(0,0.9,-0.5),24,1.0,3.4,Vector3(0,-5.0,-6.5),0.25,0.8,0.55,dr,0)   # vento arrancando a crista
	emitter(500,1.7,Vector3(-1.4,1.0,0.3),Vector3(2.4,0.03,0.2),Vector3(0,0.8,-0.7),20,0.8,2.6,Vector3(0,-2.6,-6.0),0.5,1.7,0.20,pf,1)
	emitter(1100,1.35,Vector3(-5.3,0.12,1.45),Vector3(2.6,0.06,0.25),Vector3(0,1,0.42),30,2.0,6.2,Vector3(0,-8.5,0),0.5,1.9,0.24,pf,1)       # impacto do lip
	emitter(1500,1.25,Vector3(-4.9,0.15,1.5),Vector3(2.8,0.08,0.3),Vector3(0,1,0.35),34,2.5,7.6,Vector3(0,-9.8,0),0.35,1.1,0.8,dr,0)
	emitter(2600,0.62,Vector3(-2.7,0.02,1.16),Vector3(1.9,0.015,0.08),Vector3(0,1,-0.10),28,1.0,3.8,Vector3(0,-9.8,0),0.16,0.42,0.85,dr,0,0.0,1.36)      # gotas saltando da base
	emitter(900,1.35,Vector3(-2.8,0.03,1.13),Vector3(1.9,0.02,0.13),Vector3(0,1,-0.16),28,0.8,2.4,Vector3(0.5,-1.3,0),0.40,1.25,0.115,pf,1,0.15,1.38)  # vapor subindo
	spit=emitter(520,1.5,Vector3(-3.7,0.36,0.42),Vector3(0.6,0.18,0.26),Vector3(1,0.04,0.05),8,6.5,12.0,Vector3(-2,-0.6,0),0.4,1.5,0.20,pf,1,0.2,1.4); spit.emitting=false; spit.preprocess=0.0
	emitter(900,1.6,Vector3(-13,0.42,1.3),Vector3(7.5,0.12,0.5),Vector3(0,1,0.5),40,1.0,4.0,Vector3(0,-6.5,-0.6),0.6,2.3,0.38,pf,1)
	emitter(1200,1.2,Vector3(-12,0.45,1.5),Vector3(7.5,0.12,0.4),Vector3(0,1,0.5),40,1.5,5.0,Vector3(0,-9.8,0),0.35,1.0,0.7,dr,0)
