extends SceneTree
# joga sozinho, sem desenhar: valida fisica e fluxo
func _init() -> void:
	var sea:=Sea.new(); Wave.init(); sea.rng.seed=11; var sc:=Scenery.new(); sc.hts=FileAccess.get_file_as_bytes("res://data/relief_1024x384.bin").to_float32_array(); sc.shore=0
	var a:=OS.get_cmdline_user_args(); var b:=int(a[0]) if a.size()>0 else 0; var d:=float(a[1]) if a.size()>1 else 0.5
	var p:=Player.new(); p.sea=sea; p.scen=sc; p.body=Body.new(); p.board=MeshInstance3D.new(); root.add_child(p); p.add_child(p.body); p.add_child(p.board); p.trail.resize(24); for i in 3: p.meshes.append(ArrayMesh.new())
	sea.configure(float(a[2]) if a.size()>2 else 2.6,0.2); p.take(b); p.auto=not OS.has_environment("HUM"); p.assist=float(OS.get_environment("HUM")) if OS.has_environment("HUM") else 1.0; p.auto_d=d; p.say.connect(func(t): if t!="": print("   [%5.1f] %s"%[sea.t,t])); p.finished.connect(func(r): print("NOTA ",r)); p.lineup()
	var lt:=0.0
	for i in 60*150:
		var dt:=1.0/60.0; sea.step(dt); p.inp={"x":0.0,"y":0.0,"act":false,"stall":false,"run":false}
		if p.st==Player.S.PADDLE:
			var nx:Wave=null
			for w in sea.waves: if w.crest_z<p.P.z+1.0 and (nx==null or w.crest_z>nx.crest_z): nx=w
			if p.P.z>-285: # volta ao fundo
				p.yaw=0.0; p.inp.y=1.0
				var s:=sea.surface(p.P.x,p.P.z-sea.c*0.55); if s.w!=null and s.p>1.8 and absf(float(s.zl)-0.6)<1.3: p.inp.act=int(sea.t*6)%2==0
			else:
				p.yaw=PI; var tm:=(p.P.z-nx.crest_z)/sea.c if nx else 99.0
				if nx and nx.H0>0.62*sea.hs and tm<3.4*1.55/float(Player.BP[b].pad): p.inp.y=1.0; p.inp.run=true
				p.P.x=move_toward(p.P.x,(nx.x0 if nx else 0.0)+3.0,dt*1.0)
				if nx and tm>3.2: p.P.z=move_toward(p.P.z,sea.zbreak(nx)-12.0,dt*2.0)
		if OS.has_environment("HUM") and p.st==Player.S.GLIDE: p.inp.act=p.state_t>0.5
		if OS.has_environment("HUM") and p.st==Player.S.RIDE: p.inp.x=-1.0 if p.ride.t<0.9 else 0.8*sin(p.ride.t*2.2)
		p.tick(dt); lt+=dt
		if OS.has_environment("DBG") and p.st==Player.S.PADDLE and i%12==0:
			var q:=sea.surface(p.P.x,p.P.z); if q.w!=null and absf(float(q.zl))<3.0: print("  rem t=%.1f z=%.0f zl=%.2f p=%.2f pcap=%.2f nz=%.2f H=%.2f H0=%.2f vz=%.1f"%[sea.t,p.P.z,q.zl,q.p,q.w.pcap,q.n.z,q.w.H,q.w.H0,p.vel.z])
		if (p.st==Player.S.RIDE or p.st==Player.S.GLIDE) and lt>0.8: lt=0.0; print("%5.1f %s u=%.0f v=%.2f y/H=%.2f d=%.2f p=%.2f vel=%.1f H=%.1f z=%.0f tubo=%.1f bal=%.2f"%[sea.t,["","","G","R"][p.st],p.u,p.v,p.P.y/p.w.H,p.w.dc(p.u),p.w.ph(p.u),p.vel.length(),p.w.H,p.P.z,p.ride.get("tube",0.0),p.bal])
	quit()
