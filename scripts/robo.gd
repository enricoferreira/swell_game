extends Node
# joga com teclado simulado, da areia ate a onda: prova que o caminho completo funciona
var g; var t:=0.0; var held:={}; var last:=-1; var waves:=0; var best:=0.0; var outk:=true
func key(k:int,on:bool) -> void:
	if held.get(k,false)==on: return
	held[k]=on; var e:=InputEventKey.new(); e.physical_keycode=k as Key; e.keycode=k as Key; e.pressed=on; Input.parse_input_event(e)
func _ready() -> void: g=get_parent(); g.pl.say.connect(func(s): if s!="": print("%6.1f  %s  (x %.0f z %.0f)"%[t,s,g.pl.P.x,g.pl.P.z])); g.pl.finished.connect(func(r): waves+=1; best=maxf(best,r.score); print("%6.1f  NOTA %.2f  onda %.1fs tubo %.1fs top %dkm/h  %s"%[t,r.score,r.t,r.tube,int(r.top*3.6),r.msg]))
func _process(dt:float) -> void:
	t+=dt; var p:Player=g.pl; var S:=Player.S
	if t>0.5 and not g.playing: g.hud.val.inicio=0 if OS.has_environment("ONDA") else 2; g.begin()
	if not g.playing: return
	if p.st!=last: last=p.st;  print("%6.1f  estado %s  x=%.0f z=%.0f"%[t,S.keys()[p.st],p.P.x,p.P.z])
	key(KEY_SHIFT,false)
	match p.st:
		S.WALK:
			if p.bt<0:
				var r:Vector3=g.racks[0].position; p.yaw=atan2(-(r.x-p.P.x),-(r.z-p.P.z)); key(KEY_W,g.near_b<0); key(KEY_E,g.near_b>=0)
			else: p.yaw=-0.6 if p.P.x<196.0 and p.P.z>3.0 else 0.0; key(KEY_W,true); key(KEY_E,false); key(KEY_SHIFT,p.P.z>2.0)
		S.PADDLE:
			var nx:Wave=null; var hit:=false
			for w in g.sea.waves:
				if w.crest_z<p.P.z+1.0 and (nx==null or w.crest_z>nx.crest_z): nx=w
				var s:float=(w.local_z(p.P.x,p.P.z)-2.15)*w.H/g.sea.c
				if w.H>0.45 and w.ph(p.P.x)>1.7 and s>0.1 and s<0.55: hit=true
			if p.P.z<-336.0: outk=false
			if p.P.z>-262.0: outk=true
			var out:bool=outk; var goal:=PI
			if out: goal=0.0 if p.P.x<30.0 or p.P.z>-300.0 else 0.6
			elif absf(p.P.x-nx.x0-3.0)>7.0: goal=atan2(p.P.x-nx.x0-3.0,p.P.z-(g.sea.zbreak(nx)-12.0)); 
			var tm:float=(p.P.z-nx.crest_z)/g.sea.c; var go:bool=not out and absf(p.P.x-nx.x0)<18.0 and nx.H0>0.5*g.sea.hs and tm<4.2
			if go: goal=PI
			var da:=wrapf(goal-p.yaw,-PI,PI); key(KEY_A,da>0.06); key(KEY_D,da<-0.06); key(KEY_SPACE,hit and out or (hit and not go)); key(KEY_W,out or go and tm<2.3 or (absf(p.P.x-nx.x0-3.0)>7.0 and not go)); key(KEY_SHIFT,go and tm<1.4)
		S.GLIDE: key(KEY_SPACE,p.state_t>0.35); key(KEY_A,false); key(KEY_D,false); key(KEY_W,true)
		S.RIDE: key(KEY_SPACE,false); key(KEY_W,false); key(KEY_A,sin(p.ride.t*2.2)>0.55); key(KEY_D,sin(p.ride.t*2.2)<-0.55); key(KEY_SHIFT,fmod(p.ride.t,9.0)>6.0)
		_: for k in held.keys(): key(k,false)
	if t>float(OS.get_environment("TMAX") if OS.has_environment("TMAX") else "420"): print("FIM ondas=%d melhor=%.2f"%[waves,best]); get_tree().quit()
