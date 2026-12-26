class_name Player extends Node3D
enum S {WALK,PADDLE,GLIDE,RIDE,AIR,WIPE}
signal say(t:String)
signal finished(r:Dictionary)
signal hit(kind:String)
const G:=9.81
# remada, estabilidade, giro, arrasto, pegada, furar onda
const BP:=[{"pad":1.55,"stab":0.75,"turn":2.7,"drag":0.036,"grip":0.42,"duck":0.95,"glide":0.75},{"pad":1.85,"stab":1.25,"turn":2.0,"drag":0.033,"grip":0.40,"duck":0.70,"glide":1.0},{"pad":2.2,"stab":2.1,"turn":1.3,"drag":0.030,"grip":0.34,"duck":0.62,"glide":1.35}]
var sea:Sea; var scen:Scenery; var body:Body; var board:MeshInstance3D; var meshes:Array[ArrayMesh]=[]
var st:=S.WALK; var bt:=-1; var P:=Vector3(60,2,24); var yaw:=0.0; var vel:=Vector3.ZERO; var ph:=0.0; var tm:=0.0; var state_t:=0.0; var stam:=1.0; var assist:=1.0; var goofy:=true
var duck_t:=-1.0; var duck_ok:=false; var drag_t:=0.0; var w:Wave; var u:=0.0; var v:=0.7; var rv:=Vector3.ZERO; var f:=Vector3(0,0,1); var n:=Vector3.UP; var pop:=0.0; var bal:=0.0; var balv:=0.0; var steer:=0.0; var steer_s:=0.0; var stall:=false; var crouch:=0.3; var pf:=0.0
var ride:={}; var side:=1.0; var intube:=0.0; var foam_t:=0.0; var speed:=0.0; var auto:=false; var inp:={"x":0.0,"y":0.0,"act":false,"stall":false,"run":false}; var act_prev:=false; var look_yaw:=0.0; var under:=0.0; var xf:=Transform3D(); var trail:PackedVector4Array=[]; var tr_t:=0.0; var step_side:=1.0; var sit_k:=0.0; var auto_d:=0.5
var hy:=0.0; var hv:=0.0; var rs:=0.0; var rsv:=0.0; var axis:=Vector3(0,0,1); var axn:=Vector3.UP; var flowR:=0.0; var av:=Vector3.ZERO; var lv:=Vector3.ZERO; var rail:GPUParticles3D; var railm:GPUParticles3D; var hand:GPUParticles3D; var bd:=Vector4.ZERO; var bs:=Vector4.ZERO
func setup(s:Sea,sc:Scenery) -> void:
	sea=s; scen=sc; body=Body.new(); add_child(body); board=MeshInstance3D.new(); board.material_override=Board.material(); add_child(board); board.visible=false
	for i in 3: meshes.append(Board.mesh(Board.TYPES[i],[Color(0.94,0.93,0.89),Color(0.93,0.87,0.70),Color(0.55,0.78,0.80)][i],[Color(0.86,0.17,0.09),Color(0.10,0.33,0.45),Color(0.93,0.90,0.80)][i]))
	trail.resize(24); spawn_beach(); var dr:=sea.drop_tex(150,0.45,1.45); var pf0:=sea.puff_tex()
	rail=jet(900,0.85,0.16,0.60,0.62,dr,0,Vector3(0,-9.8,0),0.10); railm=jet(420,1.0,0.35,1.3,0.20,pf0,1,Vector3(0,-3.5,0),0.12); hand=jet(110,0.6,0.08,0.28,0.55,dr,0,Vector3(0,-9.8,0),0.06)
func jet(n0:int,life:float,s0:float,s1:float,al:float,tx:Texture2D,grow:float,grav:Vector3,ext:float) -> GPUParticles3D:
	var p:=sea.emitter(n0,life,Vector3.ZERO,Vector3.ONE*ext/3.2,Vector3.UP,24,1,3,grav,s0,s1,al,tx,grow,0.0 if grow<=0.0 else 0.15); sea.emit.erase(p); sea.fx.remove_child(p); add_child(p); p.local_coords=false; p.preprocess=0.0; p.emitting=true; p.amount_ratio=0.0; return p
func squirt(p:GPUParticles3D,pos:Vector3,v3:Vector3,k:float) -> void: # jato: posicao, velocidade e intensidade
	p.position=pos; p.amount_ratio=clampf(k,0,1); p.emitting=k>0.02; var m:=p.process_material as ParticleProcessMaterial; m.direction=v3.normalized() if v3.length()>0.01 else Vector3.UP; m.initial_velocity_min=v3.length()*0.45; m.initial_velocity_max=v3.length()*1.15
func spray(_dt:float) -> void:
	if rail==null: return
	var L:float=Board.TYPES[maxi(bt,0)].L; var W:float=Board.TYPES[maxi(bt,0)].W
	if st==S.RIDE or st==S.GLIDE:
		var R:=clampf((flowR-3.5)/7.0,0,1); var k:=absf(steer_s)*R; var sg:=signf(steer_s); var out:=f.cross(n)*sg; var pos:=xf*Vector3(-sg*W*0.10,-0.01,L*(0.26-0.10*absf(steer_s)))
		var v3:=out*flowR*0.42*clampf(k*1.6,0,1)+n*flowR*(0.16+0.30*k)+f*flowR*0.22+Vector3(0,0,0.8); squirt(rail,pos,v3,0.10*R+1.25*k*k+0.35*k); squirt(railm,pos,v3*0.8,0.05*R+1.1*k*k); squirt(hand,pos,Vector3.UP,0)
	else:
		squirt(rail,P,Vector3.UP,0.0); squirt(railm,P,Vector3.UP,0.0); var on:bool=st==S.PADDLE and drag_t<=0.0 and duck_t<0.0 and inp.y>0.1
		if on: # cada braco levanta agua quando entra e quando puxa
			var a:=fposmod(ph,TAU); var rt:=a<PI; var kk:=sin(fposmod(ph,PI)); var hp:Vector3=xf*(body.cur.get("hr" if rt else "hl",Vector3.ZERO) as Vector3); hp.y=maxf(hp.y,P.y-0.02); squirt(hand,hp,Vector3.UP*2.1-fwd()*0.9,0.75*maxf(kk,0.0) if hp.y<P.y+0.10 else 0.0)
		elif st==S.WALK and vel.length()>0.6:
			var dep:float=float(sea.surface(P.x,P.z).y)-scen.height(P.x,P.z); squirt(hand,Vector3(P.x,P.y+maxf(dep,0.0),P.z)+fwd()*0.2,fwd()*vel.length()*0.6+Vector3.UP*2.0,clampf(dep*5.0,0,1)*clampf(vel.length()*0.35,0,1))
		else: squirt(hand,P,Vector3.UP,0.0)
func spawn_beach() -> void: P=Vector3(150,0,22); P.y=scen.height(P.x,P.z); yaw=0.0; go(S.WALK); stam=1.0; body.cur.clear()
func take(i:int) -> void: bt=i; board.mesh=meshes[i]; board.visible=true
func go(s:int) -> void: st=s as S; state_t=0.0
func lineup() -> void: P=Vector3(4,0,Sea.ZBREAK-22.0); yaw=PI; vel=Vector3.ZERO; duck_t=-1; drag_t=0; go(S.PADDLE); body.cur.clear(); stam=1.0
func fwd() -> Vector3: return Vector3(-sin(yaw),0,-cos(yaw)) # yaw 0 = olhando para o mar (-Z)
func tick(dt:float) -> void:
	body.dt=dt; tm+=dt; state_t+=dt; var press:bool=inp.act and not act_prev; act_prev=inp.act
	match st:
		S.WALK: t_walk(dt)
		S.PADDLE: t_paddle(dt,press)
		S.GLIDE,S.RIDE: t_ride(dt,press)
		S.AIR: t_air(dt)
		S.WIPE: t_wipe(dt)
	speed=vel.length(); body.setp("wet",clampf(pf,0,1)); marks(dt); spray(dt)
# ---------------- areia ----------------
func t_walk(dt:float) -> void:
	yaw-=inp.x*0.0; var mv:Vector3=(fwd()*inp.y+fwd().cross(Vector3.UP)*inp.x); if mv.length()>1.0: mv=mv.normalized()
	var ws:=sea.surface(P.x,P.z); var dep:float=ws.y-scen.height(P.x,P.z); var sp:=(4.2 if inp.run else 1.9)*lerpf(1.0,0.38,clampf(dep/0.9,0,1))
	vel=vel.lerp(mv*sp,1.0-exp(-dt*9.0)); 
	if dep>0.25 and ws.p>2.6 and absf(float(ws.zl)-0.8)<1.6: vel.z+=dt*7.0*minf(dep,1.0)
	P+=vel*dt; P.x=clampf(P.x,-420,520); P.z=clampf(P.z,-40,60); var gy:=scen.height(P.x,P.z); P.y=lerpf(P.y,gy,1.0-exp(-dt*16.0)); var o:=ph; ph+=vel.length()*dt*4.1/lerpf(1.0,1.5,Wave.ss(2.3,3.6,vel.length()))
	if dep>0.1: pf=maxf(pf,clampf(dep,0,1))
	if floorf(o/PI)!=floorf(ph/PI): hit.emit("agua_passo" if dep>0.05 else "passo")
	if dep>0.92:
		if bt>=0: go(S.PADDLE); say.emit("")
		else: P.z+=dt*2.0; say.emit("Pegue uma prancha na areia antes de entrar.")
	xf=Transform3D(Basis(Vector3.UP,yaw),P); body.global_transform=xf; body.blend(Body.walk(ph,vel.length(),bt>=0,tm),1.0-exp(-dt*12.0),45.0)
	if bt>=0: board.global_transform=xf*Transform3D(Basis(Vector3(0,0,1),PI*0.5+0.12)*Basis(Vector3.RIGHT,0.06),Vector3(0.345,0.98+0.01*sin(ph*2.0),-0.05))
# ---------------- remada ----------------
func t_paddle(dt:float,press:bool) -> void:
	var b:Dictionary=BP[bt]; pf=1.0; var s:=sea.surface(P.x,P.z); var pw:Wave=s.w; var zl:float=s.zl; var p:float=s.p
	yaw-=inp.x*dt*lerpf(1.7,1.1,b.glide-0.5); var eff:=clampf(inp.y,-0.4,1.0); var F:=fwd(); var tired:=lerpf(0.55,1.0,clampf(stam*2.5,0,1))
	if duck_t<0.0 and drag_t<=0.0:
		var vm:float=b.pad*1.75*tired*eff*(1.18 if inp.run and stam>0.1 else 1.0); vel=vel.lerp(F*vm,1.0-exp(-dt*1.5)); ph+=dt*(3.6+1.6*float(inp.run))*maxf(eff,0.0)*tired
		stam=clampf(stam+dt*(-0.012-0.05*float(inp.run) if eff>0.1 else 0.07),0,1); sit_k=move_toward(sit_k,1.0 if absf(eff)<0.05 and absf(inp.x)<0.05 and state_t>2.5 else 0.0,dt*1.4)
	else: sit_k=0.0
	# furar a onda
	if press and duck_t<0.0 and drag_t<=0.0 and F.z<0.25: duck_t=0.0; duck_ok=false; hit.emit("mergulho")
	if duck_t>=0.0:
		duck_t+=dt; vel=vel.lerp(F*1.1,1.0-exp(-dt*1.2)); 
		if duck_t>1.75: duck_t=-1.0
	under=move_toward(under,1.0 if duck_t>0.12 and duck_t<1.25 else 0.0,dt*3.4)
	# contato com onda quebrada ou quebrando
	if pw!=null and drag_t<=0.0:
		var takeoff:=F.z>0.45 and eff>0.2 and p<2.62 and zl>0.10; var foam:=not takeoff and p>2.25 and zl>-0.35 and zl<2.15; var lip:=not takeoff and p>1.85 and p<=2.25 and zl>0.05 and zl<0.75
		if (foam or lip) and pw.H>0.45:
			if duck_t>=0.15 and duck_t<1.45 and under>0.35:
				if not duck_ok: duck_ok=true; hit.emit("furou"); say.emit("Furou a onda!" if b.duck>0.8 else "Passou por baixo!")
				vel.z+=sea.c*(1.0-float(b.duck))*0.55*dt*3.0
			elif not duck_ok:
				var k:=clampf(pw.H/2.2,0.35,1.3); drag_t=1.0+1.3*k; stam=maxf(stam-0.22*k,0.0); vel=Vector3(0,0,sea.c*0.80); hit.emit("espuma"); say.emit("A espuma te arrastou. Aperte Espaço um instante antes de ela chegar.")
	if duck_t<0.0 and (pw==null or zl<-0.6): duck_ok=false
	if drag_t>0.0:
		drag_t-=dt; vel=vel.lerp(Vector3(0,0,sea.c*0.45),1.0-exp(-dt*0.8)); if drag_t<=0.0: vel*=0.4
	P+=vel*dt; P.x=clampf(P.x,-420,520); var ss:=sea.surface(P.x,P.z); var ny:float=ss.y; var nn:Vector3=ss.n
	if P.z>-9.5 and drag_t<=0.0 and scen.height(P.x,P.z)>ny-0.75: P.y=scen.height(P.x,P.z); vel=Vector3.ZERO; under=0.0; duck_t=-1.0; go(S.WALK); return
	var BL:float=Board.TYPES[bt].L; var ff:=fwd(); var sd2:=ff.cross(Vector3.UP); var yn:=float(sea.surface(P.x+ff.x*BL*0.34,P.z+ff.z*BL*0.34).y); var yt:=float(sea.surface(P.x-ff.x*BL*0.36,P.z-ff.z*BL*0.36).y); var yr:=float(sea.surface(P.x+sd2.x*0.28,P.z+sd2.z*0.28).y); var yl:=float(sea.surface(P.x-sd2.x*0.28,P.z-sd2.z*0.28).y)
	var want:=lerpf(ny,(yn+yt)*0.5,0.5)-under*(0.95 if bt<2 else 0.45); if absf(want-P.y)>1.2: P.y=want; hv=0.0
	hv+=((want-P.y)*150.0-hv*15.0)*minf(dt,0.033); P.y=clampf(P.y+hv*dt,want-0.10-0.8*under,want+0.09+0.8*under) # a prancha boia: sobe e desce com a ondulacao
	var a1:=(ff*BL*0.70+Vector3.UP*clampf(yn-yt,-1.2,1.2)).normalized(); var a2:=(sd2*0.56+Vector3.UP*clampf(yr-yl,-0.4,0.4)).normalized(); nn=a2.cross(a1).normalized(); n=n.lerp(nn,1.0-exp(-dt*(9.0 if bt<2 else 6.0))).normalized()
	# entrou na onda?
	if pw!=null and duck_t<0.0 and drag_t<=0.0 and F.z>0.45 and eff>0.2 and pw.H>0.8 and p>0.45 and p<2.62 and zl>-0.55 and zl<0.95 and float(ss.n.z)>0.26/float(b.glide) and float(ss.n.z)*G*0.8*float(b.glide)+vel.z*0.35>2.6:
		w=pw; u=P.x; v=float(ss.v); w.ridden=true; rv=Vector3(vel.x*0.5,0,-sea.c*0.06); var pvv:=w.pos(u,v+0.004)-w.pos(u,v-0.004); side=1.0 if u>=w.x0-4.0 else -1.0
		if absf(inp.x)>0.3: side=-signf(inp.x)
		var pxx:=(w.pos(u+0.1,v)-w.pos(u-0.1,v)).normalized(); f=(pvv.normalized()+pxx*side*lerpf(0.15,0.75,assist)).normalized(); rv=f*0.9; go(S.GLIDE); say.emit("Espaço: ficar de pé!"); hit.emit("entrou"); return
	var fw:=(F-n*F.dot(n)).normalized(); var wob:=sin(tm*1.9)*0.03+sin(tm*3.1+1.0)*0.02; var B:=Basis(fw.cross(n).normalized(),n,-fw)*Basis(Vector3(0,0,1),wob/float(b.stab)); var roll:=0.0
	if bt==2 and duck_t>=0.0: roll=PI*Wave.ss(0.0,0.35,duck_t)*(1.0-Wave.ss(1.30,1.70,duck_t))
	var pit:=0.0; if bt<2 and duck_t>=0.0: pit=-0.55*sin(PI*clampf(duck_t/0.8,0,1))+0.45*sin(PI*clampf((duck_t-0.75)/0.9,0,1))
	xf=Transform3D(B*Basis(Vector3(0,0,1),roll)*Basis(Vector3.RIGHT,pit),P+n*0.012+(Vector3.UP*-0.10*sit_k)); var pose:Dictionary
	if drag_t>0.0: 
		xf=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3(1,0.3,0).normalized(),tm*5.0),P-Vector3.UP*0.35); pose=Body.tumble(tm); under=maxf(under,0.75)
	elif duck_t>=0.0: pose=Body.prone(ph,0.0,1.0)
	elif sit_k>0.35: pose=Body.sit(tm)
	else: pose=Body.prone(ph,clampf(eff,0,1),0.0)
	board.global_transform=xf if drag_t<=0.0 else Transform3D(Basis(Vector3.UP,yaw+0.8),P+Vector3(1.2,0.1,0.9)); body.global_transform=xf; body.blend(pose,1.0-exp(-dt*7.0))
# ---------------- onda ----------------
func frame() -> Array:
	var pv:=(w.pos(u,v+0.004)-w.pos(u,v-0.004)); var px:=(w.pos(u+0.08,v)-w.pos(u-0.08,v))/0.16; return [px,pv/0.008,pv.cross(px).normalized()]
func flow(y:float,b:Vector3) -> Vector3: return b*sqrt(maxf(sea.c*sea.c-2.0*G*y,1.5)) # Bernoulli: a agua sobe a face e perde velocidade
func pilot(px:Vector3,pv:Vector3,y:float,d:float) -> float: # linha automatica: segura altura e distancia do pico
	var sd:=side
	if absf(f.x)>0.55 and state_t>2.0: sd=signf(f.x); side=sd
	var peel:=sea.vp*(1.0 if sd>0 else 0.8); var h:=y/maxf(w.H,0.3); var want:=0.50 if auto_d>0 else 0.36
	var climb:=clampf((want-h)*8.0,-3.4,3.8); var up:=-pv.normalized(); var des:=px.normalized()*sd*(peel+clampf((auto_d-d)*1.6,-2.5,3.0))+up*climb; var r:=(des-flow(y,up)); r=(r-n*r.dot(n)).normalized()
	return clampf(f.signed_angle_to(r,n)*2.6,-1.0,1.0)
func t_ride(dt:float,press:bool) -> void:
	var b:Dictionary=BP[bt]; pf=1.0; under=move_toward(under,0.0,dt*3)
	if st==S.GLIDE and (press or (auto and state_t>0.45)): go(S.RIDE); pop=0.0; bal=0.0; balv=0.0; ride={"t":0.0,"tube":0.0,"best":0.0,"turns":0.0,"dist":0.0,"top":0.0,"air":0,"x0":u}; intube=0.0; foam_t=0.0; hit.emit("levantou"); say.emit("")
	if st==S.RIDE: pop=minf(pop+dt/0.55,1.0)
	var fresh:float=0.0 if st==S.GLIDE else float(ride.get("t",0.0))
	if fresh<1.0 and w.hold<13.0: w.hold+=sea.c*dt*lerpf(0.35,0.62,assist)      # a onda espera um pouco quem acabou de entrar
	if fresh<2.6:
		var lim:=lerpf(1.5,0.05,assist)*w.H
		if side>0.0: w.p1=minf(w.p1,maxf(u+lim,w.x0))
		else: w.p2=maxf(w.p2,minf(u-lim,w.x0))
	if fresh<2.2 and v<0.62 and w.ph(u)<=1.7: v=move_toward(v,0.68,dt*0.30*assist)
	if fresh<1.5 and w.ph(u)>1.7 and v<0.70: v=move_toward(v,0.72,dt*lerpf(0.10,0.34,assist))
	var sub:=4; var h:=dt/sub; stall=inp.stall and st==S.RIDE
	for i in sub:
		var fr:=frame(); var px:Vector3=fr[0]; var pv:Vector3=fr[1]; var n2:Vector3=fr[2]; var y:=w.pos(u,v).y; var d:=w.dc(u); var pp:=w.ph(u)
		f=(f-n2*f.dot(n2)).normalized(); rv-=n2*rv.dot(n2); n=n2
		var tgt:=0.0
		if st==S.RIDE:
			var man:float=-inp.x; var au:=pilot(px,pv,y,d); tgt=au if auto else clampf(man+(1.0-absf(man))*assist*0.75*au,-1,1)
		steer+=(tgt-steer)*(1.0-exp(-h*9.0)); var fl:=flow(y,-pv.normalized()); var r:=rv-fl; var sdv:=n.cross(f); var rf:=r.dot(f); var rs:=r.dot(sdv); var R:=r.length(); flowR=R
		var gt:=Vector3(0,-G,0)+n*G*n.y; var k1:float=b.drag*(2.6 if stall else 1.0)*(1.45 if st==S.GLIDE else 1.0)*(1.0+0.25*absf(steer)); var acc:=gt-f*k1*rf*absf(rf)-sdv*clampf(float(b.grip)*rs*maxf(R,2.0),-26.0,26.0)
		if inp.y>0.3 and st==S.RIDE: acc+=f*1.5
		if st==S.GLIDE: acc+=f*(1.6*float(b.glide)+0.8)
		if pp>4.0: acc+=Vector3(0,0,3.0)*clampf(pp-4.0,0,1)
		rv+=acc*h; var ang:=f.signed_angle_to(r.normalized() if R>1.0 else f,n); f=f.rotated(n,(steer*float(b.turn)*clampf(R/8.0,0.45,1.5)+clampf(ang,-0.8,0.8)*2.4)*h)
		var a11:=px.dot(px); var a12:=px.dot(pv); var a22:=pv.dot(pv); var b1:=px.dot(rv); var b2:=pv.dot(rv); var det:=maxf(a11*a22-a12*a12,1e-5); u+=(b1*a22-b2*a12)/det*h; v+=(b2*a11-b1*a12)/det*h
		if v>0.992: v=0.992; if rv.z>0.0: rv.z*=0.9
		# saiu pelo lip
		if v<Wave.VTIP+0.012 and st==S.RIDE:
			if pp>1.15 and rv.y>2.2: vel=rv+Vector3(0,0,sea.c); P=w.pos(u,v)+Vector3.UP*0.15; ride.air+=1; go(S.AIR); hit.emit("aereo"); return
			if pp<=1.6: end_ride("Você saiu por cima da onda."); return
			fall_off(); return
		if st==S.RIDE and n2.y<-0.05 and v<0.62 and pp>1.8: fall_off(); return
		if v<0.40 and st==S.GLIDE: go(S.PADDLE); P=w.pos(u,maxf(v,0.05)); yaw=PI; vel=Vector3(0,0,2.0); w.ridden=false; say.emit("A onda passou. Reme antes e entre mais perto do pico."); return
	P=w.pos(u,v); vel=rv+Vector3(0,0,sea.c); var d:=w.dc(u); var pp:=w.ph(u); var zl:=w.local_z(u,P.z); steer_s=lerpf(steer_s,steer,1.0-exp(-dt*10.0))
	if st==S.GLIDE:
		if pp>2.55 and v>0.60: wipe("Demorou para ficar de pé e o lip pegou."); return
		if state_t>4.0 and v>0.97: go(S.PADDLE); yaw=PI; w.ridden=false; return
	else:
		var it:=pp>2.38 and pp<4.0 and zl<1.12 and zl>-0.35 and v>0.60 and v<0.93; intube=move_toward(intube,1.0 if it else 0.0,dt*3.0); ride.t+=dt; ride.top=maxf(ride.top,vel.length()); ride.dist+=vel.length()*dt; ride.turns+=absf(steer)*dt*clampf(vel.length()/9.0,0,1.5)
		if it:
			ride.tube+=dt; ride.best=maxf(ride.best,ride.tube)
		# lip na cabeca
		if ride.t>lerpf(1.5,2.8,assist) and pp>2.62 and pp<3.9 and absf(zl-1.20)<lerpf(0.13,0.06,assist): wipe("O lip caiu em cima de você."); return
		foam_t=foam_t+dt if pp>3.95 else maxf(foam_t-dt*2.0,0.0)
		if foam_t>(1.1 if v>0.86 else 0.5)*float(b.stab)+0.4*assist: wipe("A espuma te engoliu."); return
		# equilibrio
		var dist:=randf_range(-1,1)*(0.7*sea.chop+0.9*clampf(pp-3.4,0,1.5))+steer_s*clampf(absf(steer)-0.75,0,1)*2.2*clampf(7.0/maxf(vel.length(),3.0),0.4,1.6)
		balv+=(dist*6.0/float(b.stab)-bal*lerpf(4.0,9.0,assist)-balv*3.2)*dt; bal+=balv*dt
		if absf(bal)>1.0: wipe("Perdeu o equilíbrio."); return
		if w.H<0.62 or w.crest_z>-62.0: end_ride("A onda acabou. Volte para o fundo ou reme até a areia."); return
	var want_d:=-1.0 if stall else 0.6; sea.pace=clampf(lerpf(1.0,1.0+clampf((d-want_d)*lerpf(0.10,0.30,assist),-lerpf(0.25,0.78,assist),0.30),0.35+0.65*assist),0.2,1.3)*lerpf(0.30,1.0,Wave.ss(0.2,3.4,float(ride.get("t",0.0)) if st==S.RIDE else 0.0))
	place(dt)
func fall_off() -> void: # descolou do lip: queda livre ate a base
	rv.y=minf(rv.y,0.5); vel=Vector3(rv.x*0.92,rv.y,sea.c+maxf(rv.z,0.8)); P=w.pos(u,v)+Vector3(0,-0.1,0.30*w.H*0.5); go(S.AIR); hit.emit("aereo")
func pt(off:Vector3,fr:Array) -> Vector3: # ponto da agua a 'off' metros do centro da prancha, sobre a parede
	var px:Vector3=fr[0]; var pv:Vector3=fr[1]; var a11:=px.dot(px); var a12:=px.dot(pv); var a22:=pv.dot(pv); var b1:=px.dot(off); var b2:=pv.dot(off); var det:=maxf(a11*a22-a12*a12,1e-5); var uu:=u+(b1*a22-b2*a12)/det; var vv:=clampf(v+(b2*a11-b1*a12)/det,Wave.VTIP+0.012,0.998); var q:=w.pos(uu,vv); return q+w.normal(uu,vv)*sea.rip_w(w,uu,vv,q)
func place(dt:float) -> void:
	var b:Dictionary=BP[bt]; var BL:float=Board.TYPES[bt].L; var roll:=-steer_s*0.52*clampf(flowR/8.0,0.35,1.0)+bal*0.20; var fr:=frame(); var sd:=f.cross(n).normalized()
	# a prancha apoia na rabeta e no meio, com o bico livre: a inclinacao vem da agua embaixo dela
	var T:=pt(-f*BL*0.30,fr); var M:=pt(Vector3.ZERO,fr); var N0:=pt(f*BL*0.34,fr); var sl:=pt(-sd*0.17-f*BL*0.1,fr); var sr:=pt(sd*0.17-f*BL*0.1,fr)
	var ax:=((M-T).normalized()*0.45+(N0-T).normalized()*0.55).normalized(); var an:=(sr-sl).normalized().cross(ax).normalized(); if an.dot(n)<0.2: an=n
	var trim:=0.045+0.05*clampf(1.0-flowR/8.0,0,1)+(0.10 if stall else 0.0); ax=(ax+an*trim).normalized(); var k0:=1.0-exp(-dt*22.0) if st==S.RIDE or state_t>0.15 else 1.0
	if axis.dot(ax)<0.3: axis=ax; axn=an
	axis=axis.lerp(ax,k0).normalized(); axn=axn.lerp(an,k0); axn=(axn-axis*axn.dot(axis)).normalized(); var tgt:=(T+axis*BL*0.30).lerp(M,0.45); var e:=(tgt-w.pos(u,v)).dot(axn)
	hv=clampf(hv+((e-hy)*520.0-hv*30.0)*minf(dt,0.02),-3.0,3.0); hy=clampf(hy+hv*dt,e-0.035,e+0.06) # mola: a prancha quica de leve na ondulacao
	var c0:=w.pos(u,v)+axn*(hy+0.012+0.10*absf(sin(roll))*float(Board.TYPES[bt].W)); var B:=Basis(axis.cross(axn).normalized(),axn,-axis); xf=Transform3D(B*Basis(Vector3(0,0,1),-roll),c0); board.global_transform=xf; body.global_transform=xf
	# inercia do corpo: joelhos absorvem, tronco atrasa
	var rel:=vel-Vector3(0,0,sea.c); var ac:=(rel-lv)/maxf(dt,0.004); lv=rel; av=av.lerp(ac.limit_length(24.0),1.0-exp(-dt*6.0)); var al:=xf.basis.inverse()*av
	var want:=0.26+0.30*absf(steer_s)+clampf(al.y*0.022,-0.16,0.30)+0.03*sin(tm*2.1)+(0.25 if inp.act and pop>=1.0 else 0.0); want=maxf(want,clampf(0.82*2.5/maxf(w.H,1.0),0.78,1.05)*intube); crouch=lerpf(crouch,want,1.0-exp(-dt*7.0))
	var gf:=-1.0 if goofy else 1.0; var s:=Body.stand(Board.TYPES[bt].L,gf,crouch,roll*1.1,intube,absf(steer_s),tm,clampf(steer_s*-0.5,-0.4,0.4)); var sway:=Vector3(clampf(-al.x*0.010,-0.11,0.11),0,clampf(-al.z*0.012,-0.10,0.10)); s["hip"]=(s["hip"] as Vector3)+sway; for kk in ["hl","hr"]: s[kk]=(s[kk] as Vector3)+sway*1.8+Vector3(0,clampf(-al.y*0.006,-0.08,0.08),0)
	if intube>0.3: # mao na parede
		var wall:=xf.affine_inverse()*w.pos(u+f.x*0.55,clampf(v-0.085,0.56,1.0)); var sidew:=-1.0 if f.x>0 else 1.0; var kk:="hl" if sidew<0 else "hr"; wall.z=clampf(wall.z,-0.75,-0.25); wall.x=clampf(wall.x,-0.85,0.85); wall.y=clampf(wall.y,0.30,0.72); s[kk]=(s[kk] as Vector3).lerp(wall,intube*0.9)
	if st==S.GLIDE: s=Body.prone(ph,1.0,0.0); ph+=dt*6.0
	elif pop<1.0: crouch=0.95; var pr:=Body.prone(ph,0.0,1.0); body.blend(pr if pop<0.35 else s,1.0-exp(-dt*16.0)); return
	body.blend(s,1.0-exp(-dt*9.0))
func end_ride(m:String) -> void:
	var r:=ride.duplicate(); r["msg"]=m; r["fall"]=false; close(r); var s:=sea.surface(P.x,P.z-w.H*0.8); P=Vector3(P.x,s.y,P.z-w.H*0.8); vel*=0.25; yaw=0.0; go(S.PADDLE); n=Vector3.UP
func close(r:Dictionary) -> void:
	w.ridden=false; intube=0.0
	if r.is_empty() or not r.has("t") or r.t<0.8: say.emit(r.msg); return
	var sc:float=clampf(r.t*0.10,0,2.2)+clampf(r.tube*1.15,0,4.6)+clampf(r.turns*0.42,0,2.4)+clampf((r.top-8.0)*0.16,0,1.2)+0.5*r.air+clampf(w.H0*0.35,0,1.2); if r.fall: sc*=0.62
	r["score"]=snappedf(clampf(sc,0.1,10.0),0.01); finished.emit(r)
func wipe(m:String) -> void:
	var r:=ride.duplicate(); r["msg"]=m; r["fall"]=true; hit.emit("vaca"); close(r); ride={}; stam=maxf(stam-0.25,0.05); vel=Vector3(vel.x*0.4,1.0,sea.c*0.9); go(S.WIPE)
func t_wipe(dt:float) -> void:
	var s:=sea.surface(P.x,P.z); vel=vel.lerp(Vector3(0,0,sea.c*0.35 if state_t<1.6 else 0.3),1.0-exp(-dt*1.1)); P.x+=vel.x*dt; P.z+=vel.z*dt; var dep:=1.5*sin(PI*clampf(state_t/2.9,0,1)); P.y=lerpf(P.y,s.y-dep,1.0-exp(-dt*7.0)); under=clampf(dep*1.4,0,1)
	xf=Transform3D(Basis(Vector3(0.6,0.2,0.7).normalized(),tm*(4.5*(1.0-Wave.ss(1.4,2.8,state_t)))),P); body.global_transform=xf; body.blend(Body.tumble(tm),1.0-exp(-dt*9.0)); var bs:=sea.surface(P.x+1.6,P.z+0.8); board.global_transform=Transform3D(Basis(Vector3.UP,tm*0.7)*Basis(Vector3(0,0,1),0.5*sin(tm*3.0)),Vector3(P.x+1.6,bs.y+0.05,P.z+0.8))
	if state_t>2.9: under=0.0; yaw=0.0; vel=Vector3.ZERO; go(S.PADDLE); body.cur.clear(); say.emit("Você voltou à superfície. Outra onda vem atrás: prepare o Espaço.")
func t_air(dt:float) -> void:
	vel.y-=G*dt; P+=vel*dt; f=f.rotated(Vector3.UP,-inp.x*dt*3.0); var s:=sea.surface(P.x,P.z); f=(f-Vector3.UP*f.y*0.05).normalized(); n=n.lerp(Vector3.UP,dt*3.0).normalized(); u=P.x
	var fr:=w!=null and w.ph(P.x)>1.85 and w.local_z(P.x,P.z)>-0.30 and w.local_z(P.x,P.z)<3.8; var gy:float=sea.floor_y(P.x,P.z) if fr else float(s.y)
	if s.w==w and P.y<=gy:
		v=w.v_front(P.x,P.z) if fr else maxf(float(s.v),Wave.VTIP+0.05); rv=vel-Vector3(0,0,sea.c); var nn:=w.normal(u,v)
		if not fr and float(s.zl)<-0.1: end_ride("Você caiu atrás da onda."); return
		if vel.dot(nn)<-6.8-2.6*assist: wipe("Pouso pesado demais."); return
		bal+=0.35*signf(randf()-0.5)*(1.0-0.6*assist); st=S.RIDE; hit.emit("pouso"); return
	elif s.w!=w and P.y<=s.y: end_ride("Você caiu atrás da onda."); return
	var fw:=(f-n*f.dot(n)).normalized(); xf=Transform3D(Basis(fw.cross(n).normalized(),n,-fw),P); board.global_transform=xf; body.global_transform=xf; body.blend(Body.stand(Board.TYPES[bt].L,-1.0 if goofy else 1.0,0.75,0,0,1.0,tm,0),1.0-exp(-dt*10.0))
# rastro na agua (coordenada material, para a agua levar a espuma embora)
func marks(dt:float) -> void:
	tr_t+=dt; var q:=Vector4(P.x,P.z,sea.t,0.0); var wet:=st==S.PADDLE or st==S.WIPE; var L:float=Board.TYPES[maxi(bt,0)].L; bs=Vector4(L*0.5,float(Board.TYPES[maxi(bt,0)].W)*0.5,0.0,0.0)
	if st==S.WALK: var dep:float=float(sea.surface(P.x,P.z).y)-scen.height(P.x,P.z); q.w=clampf(vel.length()*0.55,0,0.85)*clampf(dep*5.0,0,1)
	elif wet:
		var ff:=fwd(); q.w=clampf(vel.length()*0.22,0,0.7); q.x-=ff.x*L*0.35; var mz:=P.z; var ss:=sea.surface(P.x,P.z)
		if ss.w!=null and float(ss.v)>0.0 and float(ss.v)<1.0: mz=(ss.w as Wave).mat(P.x,float(ss.v))
		q.y=mz-ff.z*L*0.35; bd=Vector4(P.x,mz,ff.x,ff.z); bs.z=(0.35+0.4*clampf(vel.length()*0.4,0,1)) if st==S.PADDLE and drag_t<=0.0 and under<0.1 else 0.0
	elif st==S.RIDE or st==S.GLIDE:
		var fr:=frame(); var px:Vector3=fr[0]; var pv:Vector3=fr[1]; var dv:=pv.dot(f)/maxf(pv.dot(pv),1e-4); var m0:=w.mat(u,v); var m1:=w.mat(u+f.x*0.2,clampf(v+dv*0.2,0.53,0.998)); var dm:=Vector2(f.x*0.2,m1-m0)/0.2; bd=Vector4(u,m0,dm.x,dm.y); bs.z=0.85; bs.w=steer_s; q=Vector4(u-dm.x*L*0.34,m0-dm.y*L*0.34,sea.t,clampf(0.60+0.55*absf(steer_s),0,1))
	if tr_t>=0.07:
		tr_t=0.0
		for i in range(23,0,-1): trail[i]=trail[i-1]
	trail[0]=q
