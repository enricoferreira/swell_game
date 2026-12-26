class_name Body extends Node3D
# Surfista: esqueleto movido por alvos (maos, pes, quadril). Espaco: -Z frente, +X direita
const N:=["pelvis","spine","chest","neck","head","uarmL","farmL","handL","faL","fbL","thighL","shinL","footL","uarmR","farmR","handR","faR","fbR","thighR","shinR","footR"]
var sk:=Skeleton3D.new(); var jp:PackedVector3Array; var tip:PackedVector3Array; var parts:Array[MeshInstance3D]=[]; var cur:={}; var eye:=Vector3.ZERO; var headb:=Basis()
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
		var tg:=b.slice(o,o+nv*4).to_float32_array(); o+=nv*4; var col:=PackedColorArray(); for q in tg: col.append(Color(q,q,q))
		ar[Mesh.ARRAY_COLOR]=col; ar[Mesh.ARRAY_BONES]=b.slice(o,o+nv*16).to_int32_array(); o+=nv*16; ar[Mesh.ARRAY_WEIGHTS]=b.slice(o,o+nv*16).to_float32_array(); o+=nv*16
		ar[Mesh.ARRAY_INDEX]=b.slice(o,o+ni*4).to_int32_array(); o+=ni*4
		var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
		var mi:=MeshInstance3D.new(); mi.mesh=am; mi.skin=skin; sk.add_child(mi); mi.skeleton=NodePath(".."); mi.extra_cull_margin=2.0; parts.append(mi)
		var sm:=ShaderMaterial.new(); sm.shader=load("res://shaders/skin.gdshader"); sm.set_shader_parameter("kind",[0,1,0,2,3][s]); sm.set_shader_parameter("n",Water.foam); mi.material_override=sm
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
func blend(t:Dictionary,k:float) -> void:
	if cur.is_empty(): cur=t.duplicate()
	for q in t:
		if not cur.has(q): cur[q]=t[q]
		elif t[q] is Basis: cur[q]=Basis((cur[q] as Basis).orthonormalized().get_rotation_quaternion().slerp((t[q] as Basis).orthonormalized().get_rotation_quaternion(),k))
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
	var hy:=lerpf(0.80,0.44,crouch); var hip:=Vector3(-gf*(0.06+0.10*crouch)+lean*0.16,y0+hy,(back+fr)*0.5+0.06)
	var tors:=(up+f*(0.20+0.55*crouch)+Vector3(lean*0.42,0,-0.16-0.12*crouch)).normalized()
	var cf:=(f*0.72+Vector3(0,-0.15,-0.70)).normalized(); var br:=sin(t*1.7)*0.012
	var ff:=Vector3(gf*-0.02,y0,fr); var bf:=Vector3(gf*-0.02,y0,back); var fb:=face(Vector3(gf,-0.02,-0.35),up); var bb:=face(Vector3(gf,-0.02,0.10),up)
	var fh:=Vector3(gf*lerpf(0.30,0.34,tube)+lean*0.2,y0+hy+lerpf(0.36,0.30,tube)+0.10*arm+br,fr-lerpf(0.28,0.46,tube)); var bh:=Vector3(gf*lerpf(0.28,0.30,tube)-lean*0.12,y0+hy+lerpf(0.42,0.10,tube)-0.12*arm+br,back+lerpf(0.36,0.08,tube))
	var P:={"hip":hip,"hipB":face((f+Vector3(0,0,-0.25)).normalized(),(up+f*0.15*crouch).normalized()),"chestB":face(cf,tors),"headB":face(Vector3(gf*0.10+look*0.5,-0.10,-1),up+Vector3(lean*0.2,0,0)),"curl":0.06}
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
static func walk(ph:float,sp:float,carry:bool,t:float) -> Dictionary:
	var k:=clampf(sp/1.8,0,1); var st:=0.34*k*clampf(sp/2.2,0.8,1.5); var bob:=absf(sin(ph))*0.025*k
	var P:={"hip":Vector3(sin(ph)*0.012*k,0.925+bob,0),"hipB":face(Vector3(sin(ph)*0.06*k,0,-1),Vector3.UP),"chestB":face(Vector3(-sin(ph)*0.10*k,-0.03,-1),Vector3(0,1,-0.05*k)),"headB":face(Vector3(0,-0.02,-1),Vector3.UP),"curl":0.45,"kl":Vector3(-0.08,0,-1),"kr":Vector3(0.08,0,-1)}
	for s in [-1.0,1.0]:
		var q:float=ph+(PI if s>0 else 0.0); var z:=-sin(q)*st; var l:=maxf(cos(q),0.0)*0.13*k; var kk:="r" if s>0 else "l"
		P["f"+kk]=Vector3(s*0.10,0.075+l,z); P["f"+kk+"B"]=face(Vector3(s*0.18,-0.35*maxf(-z/maxf(st,0.01),-0.2)*0.0-0.5*l/0.13*k*0.6,-1),Vector3.UP)
		P["h"+kk]=Vector3(s*0.27,0.86,sin(q)*0.24*k-0.04); P["e"+kk]=Vector3(s*0.4,0,1)
	if carry: P["hr"]=Vector3(0.40,0.74,-0.02); P["er"]=Vector3(0.6,0.0,1); P["curl"]=0.6
	return P
static func tumble(t:float) -> Dictionary:
	var a:=t*5.0; var u:=Vector3(sin(a*0.7),cos(a),sin(a)*0.8).normalized(); var b:=face(Vector3(cos(a*0.9),sin(a*0.6),0.4).normalized(),u)
	var f:=func(v:Vector3) -> Vector3: return b*v
	return {"hip":Vector3.ZERO,"hipB":b,"chestB":b*Basis(Vector3.RIGHT,0.35),"headB":b*Basis(Vector3.RIGHT,0.3),"fl":f.call(Vector3(0.2,-0.55+0.2*sin(a),0.35)),"fr":f.call(Vector3(-0.2,-0.6+0.2*cos(a),0.15)),"flB":b,"frB":b,"kl":f.call(Vector3(0.2,0,1)),"kr":f.call(Vector3(-0.2,0,1)),"hl":f.call(Vector3(0.5,0.55+0.2*sin(a*1.3),0.25)),"hr":f.call(Vector3(-0.5,0.5+0.2*cos(a),0.3)),"el":f.call(Vector3(0.6,0,-1)),"er":f.call(Vector3(-0.6,0,-1)),"curl":0.3}
