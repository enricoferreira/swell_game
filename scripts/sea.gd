class_name Sea extends Node3D
# O mar inteiro: gera series, faz cada onda crescer, quebrar e morrer, e desenha
const ZBREAK:=-330.0
const G:=9.81
var hs:=2.6; var period:=12.5; var c:=7.6; var lam:=95.0; var chop:=0.22; var t:=20.0; var vp:=6.4; var left_len:=175.0; var right_len:=150.0
var waves:Array[Wave]=[]; var strips:Array[MeshInstance3D]=[]; var smats:Array[ShaderMaterial]=[]; var sheet:MeshInstance3D; var shmat:ShaderMaterial
var hi:ArrayMesh; var lo:ArrayMesh; var veil:ShaderMaterial; var mist:ShaderMaterial; var veil_i:MeshInstance3D; var mist_i:MeshInstance3D; var spit:GPUParticles3D
var count:=0; var focus:=Vector3.ZERO; var fside:=1.0; var fwave:Wave; var rng:=RandomNumberGenerator.new(); var pace:=1.0; var spawn_t:=0.0; static var hb:PackedByteArray
const SET:=[0.55,0.8,1.0,0.94,0.72,0.38,0.32,0.42]
func setup() -> void:
	Wave.init(); Water.load_tex(); rng.seed=11
	mesh_quality(2)
	for i in 6:
		var m:=Water.material("water"); smats.append(m); var mi:=Water.inst(lo,m,true); add_child(mi); strips.append(mi)
	shmat=Water.material("water"); shmat.set_shader_parameter("sheet",1.0); sheet=Water.inst(Water.grid(1.2,60,1.06,0,90,0,true),shmat,false); add_child(sheet)
	veil=Water.material("veil"); mist=Water.material("mist"); veil.render_priority=1; mist.render_priority=2
	veil_i=Water.strip(veil,-6.8,0.6,190,22,3); mist_i=Water.strip(mist,-9.5,-0.5,230,14,7); add_child(veil_i); add_child(mist_i); spray()
	reset()
func mesh_quality(q:int) -> void:
	hi=Water.grid([0.24,0.18,0.14,0.10,0.075][q],[14.0,18.0,22.0,26.0,26.0][q],1.045,[130,180,240,320,420][q],22,30); lo=Water.grid(0.55,24,1.06,[72,96,120,140,170][q],14,18)
func configure(face:float,wind:float) -> void:
	hs=face; c=sqrt(G*(1.25*face+0.75*face)); lam=c*period; vp=c*0.86; chop=wind; reset()
func reset() -> void:
	waves.clear(); count=2; var z:=-60.0
	while z>-330.0-3.0*lam: add_wave(z); z-=lam
	spawn_t=0.0
	for w in waves: advance(w,0.0)
	order()
func stage() -> Wave: # prepara a onda da vez: ela ja vem subindo, a segundos de quebrar
	waves.clear(); count=2; var z:=ZBREAK-17.0; add_wave(z+lam); add_wave(z); var w:=waves[1]; w.H0=hs*rng.randf_range(0.97,1.05); w.x0=rng.randf_range(-45.0,45.0); w.p1=w.x0; w.p2=w.x0; w.pcap=0.3; z-=lam
	while z>-330.0-3.0*lam: add_wave(z); z-=lam
	spawn_t=0.0
	for q in waves: advance(q,0.0)
	order()
	for n in bicos: (bicos[n] as GPUParticles3D).restart()
	return w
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
	var on:=best!=null and bd<260.0; veil_i.visible=on; mist_i.visible=on
	if on:
		var sd:=1.0 if absf(focus.x-best.p1)<=absf(focus.x-best.p2) else -1.0; fwave=best; fside=sd
		for m in [veil,mist]: put(m,best); m.set_shader_parameter("side",sd)
		for n in ["crista","cristan","lip","lipn","massa","massan","franja","franjan","sopro","sopron"]: var m:=(bicos[n] as GPUParticles3D).process_material as ShaderMaterial; put(m,best); m.set_shader_parameter("side",sd)
		var g:=clampf((best.p1-best.p2)*0.5/(5.0*best.H),0.0,1.0); var big:=clampf(best.H/2.6,0.35,1.2)
		jato("crista",0.35+0.6*big); jato("cristan",0.7); jato("lip",g*big); jato("lipn",g*big); jato("massa",g*big); jato("massan",g*big); jato("franja",g*big); jato("franjan",g)
	else:
		for n in ["crista","cristan","lip","lipn","massa","massan","franja","franjan"]: jato(n,0.0)
	jato("sopro",0.9 if sopra and on else 0.0); jato("sopron",0.9 if sopra and on else 0.0)
var sopra:=false
func put(m:ShaderMaterial,w:Wave) -> void:
	m.set_shader_parameter("H",w.H); m.set_shader_parameter("p1",w.p1); m.set_shader_parameter("p2",w.p2); m.set_shader_parameter("pcap",w.pcap); m.set_shader_parameter("crest_z",w.crest_z)
	m.set_shader_parameter("zb",w.zb); m.set_shader_parameter("zf",w.zf); m.set_shader_parameter("lambda",lam); m.set_shader_parameter("t",t); m.set_shader_parameter("chop",chop)
func light(sd:Vector3,sc:Vector3,sky:Vector3) -> void:
	for m in smats+[shmat,veil,mist]: m.set_shader_parameter("sun_dir",sd); m.set_shader_parameter("sun_col",sc); m.set_shader_parameter("sky_col",sky)
	for m in dmats: m.set_shader_parameter("sun_dir",sd); m.set_shader_parameter("sun_col",sc); m.set_shader_parameter("sky_col",sky)
var bicos:={}; var dmats:Array[ShaderMaterial]=[]
# bico = uma fonte de agua no ar. gota: riscos finos; nevoa: filmes de respingo simulado
func bico(n:String,modo:int,cnt:int,life:float,par:Dictionary,desenho:Dictionary) -> GPUParticles3D:
	var p:=GPUParticles3D.new(); p.amount=cnt; p.lifetime=life; p.local_coords=false; p.fixed_fps=0; p.interpolate=false; p.visibility_aabb=AABB(Vector3(-2000,-50,-1500),Vector3(4000,200,3000)); p.randomness=0.0; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.emitting=false
	var m:=ShaderMaterial.new(); m.shader=load("res://shaders/borrifo.gdshader"); for k in ["prof","foam_tex","sea"]: m.set_shader_parameter(k,Water.tex[k])
	m.set_shader_parameter("modo",modo); for k in par: m.set_shader_parameter(k,par[k])
	p.process_material=m; var q:=QuadMesh.new(); q.size=Vector2.ONE; var d:=ShaderMaterial.new(); var nev:=desenho.has("tam"); d.shader=load("res://shaders/nevoa.gdshader" if nev else "res://shaders/gota.gdshader"); if nev: d.set_shader_parameter("filme",Water.filme); p.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	for k in desenho: d.set_shader_parameter(k,desenho[k])
	d.render_priority=2 if nev else 3; q.material=d; p.draw_pass_1=q; p.transform_align=GPUParticles3D.TRANSFORM_ALIGN_DISABLED; dmats.append(d); add_child(p); bicos[n]=p; return p
func spray() -> void:
	bico("crista",0,9000,1.5,{"s0":0.0022,"s1":0.009,"vento":0.5,"arrasto":1.3},{"op":0.75})
	bico("cristan",0,150,1.7,{"s0":0.004,"s1":0.006,"vento":0.8,"arrasto":1.2},{"tam":1.0,"op":0.34,"de":6,"qt":2,"t0":0.1})
	bico("lip",1,26000,1.35,{"s0":0.003,"s1":0.021,"vento":5.6},{"op":0.95})
	bico("lipn",1,360,1.25,{"s0":0.014,"s1":0.022,"forca":0.62,"espalha":0.6,"vento":5.8},{"tam":1.75,"op":0.80,"de":0,"qt":4,"t0":0.06})
	bico("massa",2,14000,1.15,{"s0":0.003,"s1":0.017,"vento":6.2},{"op":0.9})
	bico("massan",2,420,1.3,{"s0":0.014,"s1":0.02,"forca":0.55,"espalha":0.6,"vento":6.4},{"tam":1.7,"op":0.72,"de":0,"qt":4,"t0":0.05})
	bico("franja",3,6500,0.75,{"s0":0.0022,"s1":0.008,"vento":6.4},{"op":0.8})
	bico("franjan",3,170,1.2,{"s0":0.0028,"s1":0.004,"vento":6.6},{"tam":0.62,"op":0.30,"de":6,"qt":2,"t0":0.05})
	bico("sopro",4,7000,1.1,{"s0":0.002,"s1":0.007,"vento":6.6,"arrasto":1.1},{"op":0.7}); spit=bico("sopron",4,220,1.3,{"s0":0.0045,"s1":0.006,"vento":6.6},{"tam":1.0,"op":0.36,"de":6,"qt":2,"t0":0.1})
	bico("borda",5,24000,0.95,{"s0":0.0024,"s1":0.013,"vento":3.0,"arrasto":0.9},{"op":0.92}); bico("bordan",5,260,0.85,{"s0":0.011,"s1":0.016,"vento":3.0,"espalha":0.5},{"tam":0.95,"op":0.80,"de":4,"qt":2,"t0":0.04,"solta":0.15})
	bico("fio",5,4500,0.55,{"s0":0.002,"s1":0.007,"vento":3.0,"espalha":0.6},{"op":0.8}); bico("vaca",6,9000,1.5,{"s0":0.003,"s1":0.018,"vento":4.0,"comp":1.0},{"op":0.95}); bico("vacan",6,60,1.3,{"s0":0.014,"s1":0.02,"vento":4.5,"forca":0.7},{"tam":1.6,"op":0.8,"de":0,"qt":4,"solta":0.3}); bico("mao",6,900,0.6,{"s0":0.002,"s1":0.007,"comp":0.14,"vento":0.0,"forca":0.35},{"op":0.8})
var ratio:=1.0
func jato(n:String,k:float,par:={}) -> void: # liga, desliga e aponta uma fonte
	var p:GPUParticles3D=bicos[n]; var on:=k>0.02; if p.emitting!=on: p.emitting=on
	if on:
		p.amount_ratio=clampf(k,0.0,1.0)*ratio
		for q in par: (p.process_material as ShaderMaterial).set_shader_parameter(q,par[q])
