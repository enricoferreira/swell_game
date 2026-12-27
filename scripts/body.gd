class_name Body extends Node3D
# Surfista: esqueleto movido por alvos (maos, pes, quadril). Espaco: -Z frente, +X direita
const N:=["pelvis","spine","chest","neck","head","uarmL","farmL","handL","faL","fbL","thighL","shinL","footL","uarmR","farmR","handR","faR","fbR","thighR","shinR","footR"]
var sk:=Skeleton3D.new(); var jp:PackedVector3Array; var tip:PackedVector3Array; var parts:Array[MeshInstance3D]=[]; var cur:={}; var eye:=Vector3.ZERO; var headb:=Basis(); var dt:=0.016; var sv:={}
static func face(f:Vector3,u:Vector3) -> Basis: # x=esquerda do corpo, y=cima, z=frente
	var z:=f.normalized(); var x:=u.cross(z).normalized(); return Basis(x,z.cross(x),z)
func _init() -> void:
	var b:=FileAccess.get_file_as_bytes("res://data/body.bin"); var nb:=b.decode_s32(0); var ns:=b.decode_s32(4); var o:=8
	var g:=func(n:int) -> PackedFloat32Array: 
		var r:=b.slice(o,o+n*4).to_float32_array(); return r
	var v3:=func(a:PackedFloat32Array) -> PackedVector3Array:
		var r:=PackedVector3Array(); r.resize(a.size()/3); for i in r.size(): r[i]=Vector3(a[i*3],a[i*3+1],a[i*3+2])
		return r
	jp=v3.call(b.slice(o,o+nb*12).to_float32_array()); o+=nb*12; tip=v3.call(b.slice(o,o+24).to_float32_array()); o+=24
	add_child(sk)
	for i in nb: sk.add_bone(N[i]); sk.set_bone_rest(i,Transform3D(Basis(),jp[i]))
	sk.reset_bone_poses(); var skin:=sk.create_skin_from_rest_transforms()
	for s in ns:
		var nv:=b.decode_s32(o); var ni:=b.decode_s32(o+4); o+=8; var ar:=[]; ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX]=v3.call(b.slice(o,o+nv*12).to_float32_array()); o+=nv*12
		ar[Mesh.ARRAY_NORMAL]=v3.call(b.slice(o,o+nv*12).to_float32_array()); o+=nv*12
		var tg:=b.slice(o,o+nv*8).to_float32_array(); o+=nv*8; var uv:=PackedVector2Array(); uv.resize(nv)
		for i in nv: uv[i]=Vector2(tg[i*2],tg[i*2+1])
		ar[Mesh.ARRAY_TEX_UV]=uv; ar[Mesh.ARRAY_BONES]=b.slice(o,o+nv*16).to_int32_array(); o+=nv*16; ar[Mesh.ARRAY_WEIGHTS]=b.slice(o,o+nv*16).to_float32_array(); o+=nv*16
		ar[Mesh.ARRAY_INDEX]=b.slice(o,o+ni*4).to_int32_array(); o+=ni*4
		var stt:=SurfaceTool.new(); stt.create_from_arrays(ar); stt.generate_tangents(); var am:=stt.commit()
		var mi:=MeshInstance3D.new(); mi.mesh=am; mi.skin=skin; sk.add_child(mi); mi.skeleton=NodePath(".."); mi.extra_cull_margin=2.0; parts.append(mi)
		var sm:=ShaderMaterial.new(); sm.shader=load("res://shaders/skin.gdshader" if s<4 else "res://shaders/fios.gdshader"); sm.set_shader_parameter("n",Water.foam)
		for tx in [["a",["pele_A","","pele_A","olho_A","cabelo_A","sobrancelha_A","cilios_A"][s]],["nm",["pele_N","","pele_N","","cabelo_N","",""][s]]]:
			if tx[1]!="": sm.set_shader_parameter(tx[0],Arte.tex("res://assets/corpo/%s.img"%tx[1]))
		sm.set_shader_parameter("kind",[0,1,0,2,0,1,1][s]); sm.set_shader_parameter("face",1.0 if s==2 else 0.0); mi.material_override=sm
		if s>=2: mi.layers=2
func setp(n:String,v) -> void:
	for p in parts: (p.material_override as ShaderMaterial).set_shader_parameter(n,v)
static func ob(d:Vector3,p:Vector3) -> Basis: # base ortonormal: eixo do osso + lado da dobra
	var x:=d.normalized(); var y:=(p-x*p.dot(x)); y=y.normalized() if y.length()>1e-4 else x.cross(Vector3(0.3,0.9,0.2)).normalized(); return Basis(x,y,x.cross(y))
func limb(a:int,b:int,c:int,root:Vector3,tg:Vector3,pole:Vector3,rp:Vector3,endb:Basis) -> void:
	var l1:=jp[a].distance_to(jp[b]); var l2:=jp[b].distance_to(jp[c]); var dv:=tg-root; var L:=clampf(dv.length(),0.08,(l1+l2)*0.995); var d:=dv.normalized()
	var p:=(pole-d*pole.dot(d)).normalized(); var x:=(L*L+l1*l1-l2*l2)/(2.0*L); var h:=sqrt(maxf(l1*l1-x*x,0.0)); var el:=root+d*x+p*h; var en:=root+d*L
	sk.set_bone_pose(a,Transform3D(ob(el-root,p)*ob(jp[b]-jp[a],rp).transposed(),root)); var fb:=ob(en-el,p)*ob(jp[c]-jp[b],rp).transposed()
	sk.set_bone_pose(b,Transform3D(fb,el)); sk.set_bone_pose(c,Transform3D(endb if endb!=Basis() else fb,en))
func fingers(h:int,curl:float,s:float) -> void:
	var H:=sk.get_bone_pose(h); var ax:=Vector3(0,s,0).cross(jp[h+1]-jp[h]).normalized(); ax=(jp[h+1]-jp[h]).normalized().cross(Vector3(s*0.35,-1,0)).normalized()
	var b1:=H.basis*Basis(ax,curl*0.9); var p1:=H*(jp[h+1]-jp[h]); sk.set_bone_pose(h+1,Transform3D(b1,p1)); sk.set_bone_pose(h+2,Transform3D(b1*Basis(ax,curl*1.1),p1+b1*(jp[h+2]-jp[h+1])))
const DAMP:={"hip":0.85,"hl":0.62,"hr":0.62,"el":0.8,"er":0.8,"fl":1.15,"fr":1.15,"kl":1.0,"kr":1.0}
func blend(t:Dictionary,k:float,feet:=0.0) -> void: # molas em vez de interpolacao: o corpo tem peso, passa um pouco do ponto e assenta
	if cur.is_empty(): cur=t.duplicate(); sv.clear()
	var r:=-log(maxf(1.0-k,1e-6))/maxf(dt,1e-4); var h:=minf(dt,0.05)/3.0
	for q in t:
		if not cur.has(q): cur[q]=t[q]
		elif t[q] is Basis: var kk:=k*(0.72 if q=="chestB" else 1.0) if feet==0.0 or not (q=="flB" or q=="frB") else 1.0; cur[q]=Basis((cur[q] as Basis).orthonormalized().get_rotation_quaternion().slerp((t[q] as Basis).orthonormalized().get_rotation_quaternion(),kk))
		elif t[q] is Vector3:
			if feet>0.0 and (q=="fl" or q=="fr" or q=="hip"): cur[q]=(cur[q] as Vector3).lerp(t[q],1.0-exp(-dt*feet)); continue
			var o:=minf(r*1.35,30.0); var z:float=DAMP.get(q,1.0); var x:Vector3=cur[q]; var vv:Vector3=sv.get(q,Vector3.ZERO)
			for i in 3: vv+=((t[q]-x)*o*o-vv*2.0*z*o)*h; x+=vv*h
			cur[q]=x; sv[q]=vv
		else: cur[q]=lerp(cur[q],t[q],k)
	solve(cur)
func solve(P:Dictionary) -> void:
	var hb:Basis=P.hipB; var cb:Basis=P.chestB; var hd:Basis=P.headB; var hip:Vector3=P.hip
	sk.set_bone_pose(0,Transform3D(hb,hip)); var mid:=Basis(hb.get_rotation_quaternion().slerp(cb.get_rotation_quaternion(),0.5))
	var sp:=hip+hb*(jp[1]-jp[0]); sk.set_bone_pose(1,Transform3D(mid,sp)); var ch:=sp+mid*(jp[2]-jp[1]); sk.set_bone_pose(2,Transform3D(cb,ch))
	var nk:=ch+cb*(jp[3]-jp[2]); var nb:=Basis(cb.get_rotation_quaternion().slerp(hd.get_rotation_quaternion(),0.45)); sk.set_bone_pose(3,Transform3D(nb,nk)); var he:=nk+nb*(jp[4]-jp[3]); sk.set_bone_pose(4,Transform3D(hd,he))
	eye=he+hd*Vector3(0,0.075,0.075); headb=hd
	limb(5,6,7,ch+cb*(jp[5]-jp[2]),P.hl,P.el,Vector3(0.3,-0.2,-1),P.get("hlB",Basis())); limb(13,14,15,ch+cb*(jp[13]-jp[2]),P.hr,P.er,Vector3(-0.3,-0.2,-1),P.get("hrB",Basis()))
	limb(10,11,12,hip+hb*(jp[10]-jp[0]),P.fl,P.kl,Vector3(0,0,1),P.flB); limb(18,19,20,hip+hb*(jp[18]-jp[0]),P.fr,P.kr,Vector3(0,0,1),P.frB)
	var cu:float=P.get("curl",0.35); fingers(7,cu,1.0); fingers(15,cu,-1.0)
# ---------- posturas ----------
static func stand(bL:float,gf:float,crouch:float,lean:float,tube:float,arm:float,t:float,look:float) -> Dictionary: # gf=+1 regular (pe esquerdo na frente, olha p/ +X), -1 goofy
	var back:=bL*0.5*0.60; var fr:=back-0.80; var f:=Vector3(gf,0,0); var up:=Vector3(0,1,0); var y0:=0.115
	var hy:=lerpf(0.80,0.44,crouch); var hip:=Vector3(-gf*(0.06+0.10*crouch)+sin(lean)*hy*0.92,y0+hy*lerpf(1.0,cos(lean),0.9),(back+fr)*0.5+0.06)
	var tors:=(up+f*(0.20+0.55*crouch)+Vector3(tan(clampf(lean,-0.9,0.9))*0.95,0,-0.16-0.12*crouch)).normalized()
	var cf:=(f*0.72+Vector3(0,-0.15,-0.70)).normalized(); var br:=sin(t*1.7)*0.012
	var ff:=Vector3(gf*-0.02,y0,fr); var bf:=Vector3(gf*-0.02,y0,back); var fb:=face(Vector3(gf,-0.02,-0.35),up); var bb:=face(Vector3(gf,-0.02,0.10),up)
	var fh:=Vector3(gf*lerpf(0.30,0.34,tube)+lean*0.2,y0+hy+lerpf(0.36,0.06,tube)+0.10*arm+br,fr-lerpf(0.28,0.46,tube)); var bh:=Vector3(gf*lerpf(0.28,0.30,tube)-lean*0.12,y0+hy+lerpf(0.42,0.10,tube)-0.12*arm+br,back+lerpf(0.36,0.08,tube))
	var la:=Wave.ss(0.22,0.52,absf(lean))*(1.0-tube); var ls:=signf(lean) # na curva funda, a mao de dentro toca a agua e a de fora equilibra
	var inn:=Vector3(ls*0.70,0.06+0.02*sin(t*9.0),0.10); var out:=Vector3(hip.x-ls*0.42,hip.y+0.62,-0.35)
	if ls==gf: bh=bh.lerp(inn+Vector3(0,0,0.18),la); fh=fh.lerp(Vector3(ls*0.45,hip.y+0.22,fr-0.42),la*0.7)
	else: fh=fh.lerp(inn+Vector3(0,0,-0.22),la); bh=bh.lerp(out+Vector3(0,0,0.65),la*0.8)
	var P:={"hip":hip,"hipB":face((f+Vector3(0,0,-0.25)).normalized(),(up+f*0.15*crouch).normalized()),"chestB":face(cf,tors),"headB":face(Vector3(gf*0.10+look*0.5,-0.10,-1),up+Vector3(lean*0.30,0,0)),"curl":0.06}
	var el:=Vector3(-gf*0.5,-0.7,0.1)
	if gf>0: P.merge({"fl":ff,"fr":bf,"flB":fb,"frB":bb,"hl":fh,"hr":bh,"el":el,"er":el,"kl":Vector3(gf,0.1,-0.35),"kr":Vector3(gf,0.1,-0.25)})
	else: P.merge({"fr":ff,"fl":bf,"frB":fb,"flB":bb,"hr":fh,"hl":bh,"el":el,"er":el,"kr":Vector3(gf,0.1,-0.35),"kl":Vector3(gf,0.1,-0.25)})
	return P
static func prone(ph:float,pad:float,push:float) -> Dictionary: # push: bracos esticados (joelhinho / subir)
	var y0:=0.10; var hz:=0.30; var a:=0.42+0.35*push
	var P:={"hip":Vector3(0,y0+0.07+0.06*push,hz),"hipB":face(Vector3(0,-1,0.0),Vector3(0,0.05,-1)),"chestB":face(Vector3(0,-1,-a),Vector3(0,a,-1)),"headB":face(Vector3(0,-0.10,-1),Vector3(0,1,-0.1)),
		"fl":Vector3(-0.10,y0+0.05,1.17),"fr":Vector3(0.10,y0+0.05,1.17),"flB":face(Vector3(0,-0.75,0.65),Vector3(0,0.3,-1)),"frB":face(Vector3(0,-0.75,0.65),Vector3(0,0.3,-1)),"kl":Vector3(-0.1,-1,0),"kr":Vector3(0.1,-1,0),"curl":0.12}
	for s in [-1.0,1.0]:
		var q:float=ph+(PI if s>0 else 0.0); var pul:=maxf(-sin(q),0.0); var h:=Vector3(s*(0.36+0.06*absf(sin(q))),lerpf(0.06,0.10+0.24*sin(q) if sin(q)>0 else 0.02-0.34*pul,pad),-0.46-0.42*cos(q)*pad)
		h=h.lerp(Vector3(s*0.24,y0+0.01,-0.42),push); var k:="r" if s>0 else "l"; P["h"+k]=h; P["e"+k]=Vector3(s*0.8,0.65,0.35)
	return P
static func sit(t:float) -> Dictionary:
	var b:=sin(t*1.3)*0.015
	return {"hip":Vector3(0,0.19,0.28),"hipB":face(Vector3(0,0,-1),Vector3.UP),"chestB":face(Vector3(0,-0.12,-1),Vector3(0,1,-0.10)),"headB":face(Vector3(0,-0.05,-1),Vector3.UP),"fl":Vector3(-0.42,-0.42,-0.02+b),"fr":Vector3(0.42,-0.42,-0.02-b),"flB":face(Vector3(-0.2,-0.4,-1),Vector3.UP),"frB":face(Vector3(0.2,-0.4,-1),Vector3.UP),
		"kl":Vector3(-0.7,0.4,-1),"kr":Vector3(0.7,0.4,-1),"hl":Vector3(-0.20,0.27+b,-0.12),"hr":Vector3(0.20,0.27+b,-0.12),"el":Vector3(-1,-0.2,0.6),"er":Vector3(1,-0.2,0.6),"curl":0.3}
static func walk(ph:float,sp:float,carry:bool,t:float) -> Dictionary: # passada: calcanhar, planta, ponta do pe; correr tem fase de voo
	var k:=clampf(sp/1.1,0,1); var run:=Wave.ss(2.3,3.6,sp); var sf:=lerpf(0.61,0.37,run); var A:=minf(PI/4.1*lerpf(1.0,1.5,run)*sf,0.46)*k; var c:=ph/TAU; var lean:=0.03*k+0.15*run
	var bob:=cos(ph*2.0+lerpf(-0.9,1.6,run))*lerpf(0.018,0.040,run)*-k; var sw:=sin(ph)*0.020*k; var idle:=sin(t*1.5)*0.005*(1.0-k); var y0:=lerpf(lerpf(0.925,0.895,k),0.865,run)+bob+idle
	var P:={"hip":Vector3(sw,y0,0.02-0.05*run),"hipB":face(Vector3(-cos(ph)*0.13*k,0,-1),Vector3(-cos(ph)*0.035*k,1,-0.25*lean)),"chestB":face(Vector3(cos(ph)*0.17*k,-0.02-lean,-1),Vector3(sw*0.8,1,-lean)),"headB":face(Vector3(0,-0.02,-1),Vector3.UP),"curl":0.45,"kl":Vector3(-0.10,0,-1),"kr":Vector3(0.10,0,-1)}
	for s in [-1.0,1.0]:
		var u:=fposmod(c+(0.0 if s>0 else 0.5),1.0); var kk:="r" if s>0 else "l"; var z:=0.0; var y:=0.0; var tilt:=0.0 # tilt>0 ponta para baixo
		if u<sf: var q:=u/sf; z=lerpf(-A,A,q); tilt=-0.35*(1.0-Wave.ss(0,0.18,q))*(1.0-run)+0.85*Wave.ss(0.62,1.0,q); y=0.11*Wave.ss(0.62,1.0,q)
		else: var q:=(u-sf)/(1.0-sf); z=lerpf(A,-A,Wave.ss(0,1,q)); y=0.11*(1.0-Wave.ss(0,0.7,q))+lerpf(0.05,0.30,run)*sin(PI*pow(q,0.75)); tilt=lerpf(0.85,-0.35*(1.0-run),Wave.ss(0,lerpf(0.75,0.95,run),q))+run*0.6*sin(PI*q)
		P["f"+kk]=Vector3(s*lerpf(0.095,0.07,run),0.075+y*k,z); P["f"+kk+"B"]=face(Vector3(s*0.14,-sin(tilt*k),-cos(tilt*k)),Vector3(0,cos(tilt*k),-sin(tilt*k)))
		var a:=cos(ph+(PI if s>0 else 0.0)); var fw:=-a*lerpf(0.21,0.30,run)*k; P["h"+kk]=Vector3(s*lerpf(0.27,0.20,run),lerpf(0.85+0.05*absf(a)*k,1.06+0.14*maxf(a,0.0),run)+idle,fw-0.03-0.10*run); P["e"+kk]=Vector3(s*0.45,-0.1*run,1)
	if carry: P["hr"]=Vector3(0.40,0.74+bob,-0.02); P["er"]=Vector3(0.6,0.0,1); P["curl"]=0.6
	return P
static func tumble(t:float) -> Dictionary:
	var a:=t*5.0; var u:=Vector3(sin(a*0.7),cos(a),sin(a)*0.8).normalized(); var b:=face(Vector3(cos(a*0.9),sin(a*0.6),0.4).normalized(),u)
	var f:=func(v:Vector3) -> Vector3: return b*v
	return {"hip":Vector3.ZERO,"hipB":b,"chestB":b*Basis(Vector3.RIGHT,0.35),"headB":b*Basis(Vector3.RIGHT,0.3),"fl":f.call(Vector3(0.2,-0.55+0.2*sin(a),0.35)),"fr":f.call(Vector3(-0.2,-0.6+0.2*cos(a),0.15)),"flB":b,"frB":b,"kl":f.call(Vector3(0.2,0,1)),"kr":f.call(Vector3(-0.2,0,1)),"hl":f.call(Vector3(0.5,0.55+0.2*sin(a*1.3),0.25)),"hr":f.call(Vector3(-0.5,0.5+0.2*cos(a),0.3)),"el":f.call(Vector3(0.6,0,-1)),"er":f.call(Vector3(-0.6,0,-1)),"curl":0.3}
