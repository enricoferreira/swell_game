extends SceneTree
# varias descidas seguidas comecando na onda, com piloto que faz curvas
func _init() -> void:
	var sea:=Sea.new(); Wave.init(); sea.rng.seed=11; var sc:=Scenery.new(); sc.hts=FileAccess.get_file_as_bytes("res://data/relief_1024x384.bin").to_float32_array(); sc.shore=0
	var a:=OS.get_cmdline_user_args(); var b:=int(a[0]); var style:=int(a[1]); var hs:=float(a[2]); var ass:=float(a[3]) if a.size()>3 else 1.0; var dbg:=a.size()>4
	var p:=Player.new(); p.sea=sea; p.scen=sc; p.body=Body.new(); p.board=MeshInstance3D.new(); root.add_child(p); p.add_child(p.body); p.add_child(p.board); p.trail.resize(24); for i in 3: p.meshes.append(ArrayMesh.new())
	sea.configure(hs,0.2); p.take(b); p.assist=ass; p.autopop=true; var tr:=[]; var res:=[{}]; p.trick.connect(func(n,q): tr.append("%.1f %s %.2f"%[p.ride.t,n,q])); p.finished.connect(func(r): res[0]=r)
	for k in 6:
		p.drop_in(1.0 if k%3<2 else -1.0); tr.clear(); res[0]={}; var mx:=0.0; var ml:=0.0
		for i in 60*40:
			var dt:=1.0/60.0; sea.step(dt); p.inp={"x":0.0,"y":0.0,"act":false,"stall":false,"run":false}
			if p.st==Player.S.RIDE:
				var t:float=p.ride.t; var h:=p.P.y/p.w.H; var up:=p.rv.normalized().y
				if style==1: # sobe e desce: cavada embaixo, batida em cima
					if t>0.8: p.inp.x=-p.side if (up<0.35 and h<0.45) else (p.side if h>0.62 and up>-0.3 else 0.0); p.inp.act=h<0.35
				elif style==2: p.inp.x=sin(t*2.4)*0.9
				elif style==3: p.inp.stall=fmod(t,3.0)>1.6
				mx=maxf(mx,p.flowR); ml=maxf(ml,p.latg)
				if dbg and k==0 and i%15==0: print("   t=%.1f h=%.2f v=%.2f p=%.2f d=%.2f R=%.1f lean=%.2f g=%.1f load=%.1f f=(%.2f %.2f %.2f) x=%.0f"%[t,h,p.v,p.w.ph(p.u),p.w.dc(p.u),p.flowR,p.lean,p.latg,p.load,p.f.x,p.f.y,p.f.z,p.inp.x])
			p.tick(dt)
			if res[0].size()>0 or p.st==Player.S.WIPE or p.st==Player.S.PADDLE: break
		var r:Dictionary=res[0]; print("onda %d: t=%.1f tubo=%.1f nota=%.2f top=%.0f R=%.1f g=%.1f  %s | %s"%[k,r.get("t",0.0),r.get("tube",0.0),r.get("score",0.0),float(r.get("top",0.0))*3.6,mx,ml,r.get("msg","estado %d"%p.st),", ".join(tr)])
	quit()
