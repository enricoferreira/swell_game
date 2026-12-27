extends Node
# roteiro automatico para conferir as telas
var warmf:=int(OS.get_environment("WF")) if OS.has_environment("WF") else 30; var g; var list:PackedStringArray
func _ready() -> void: name="Demo"; g=get_parent(); list=OS.get_cmdline_user_args().slice(2); run.call_deferred()
func shot(n:String) -> void:
	for i in warmf: # quadros de verdade, para as gotas voarem
		if hold: pilot(false)
		else: nothing(0)
		if g.playing: g.advance(1.0/60.0)
		else: g.sea.step(1.0/60.0); g.advance(0.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/d_%s.png"%n); print("ok ",n)
	if OS.has_environment("SIMD"): var im:Image=g.ond.vp[1].get_texture().get_image(); print(im.get_format()," ",im.get_size()); im.convert(Image.FORMAT_RGBAF); var fo:=FileAccess.open("/tmp/sim.raw",FileAccess.WRITE); fo.store_buffer(im.get_data()); fo.close(); print(g.pl.bd," ",g.ond.ctr)
func sim(sec:float,f:Callable) -> void:
	for i in int(sec*60): f.call(i/60.0); g.advance(1.0/60.0)
func close_up(n:String,off:Vector3) -> void:
	var p:Player=g.pl; g.cam.cull_mask=0xFFFFF; g.cam.fov=42; g.cam.look_at_from_position(p.P+off,p.P+Vector3(0,0.75,0)); g.sea.draw(g.cam.global_position)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/d_%s.png"%n); print("ok ",n)
func pilot(top:bool) -> bool: # sobe e desce na parede; devolve true na hora da foto
	var p:Player=g.pl; var h:=p.P.y/p.w.H; var up:=p.rv.normalized().y; g.pl.inp={"x":(-p.side if up<0.35 and h<0.45 else (p.side if h>0.62 and up>-0.3 else 0.0)) if p.st==Player.S.RIDE and p.ride.t>0.8 else 0.0,"y":0.0,"act":false,"stall":false,"run":false}
	return p.st==Player.S.RIDE and p.ride.t>4.0 and ((h>0.55 and p.lean*p.side<-0.6 and up<0.4) if top else (h<0.30 and p.latg>2.6))
func carve(top:bool) -> void:
	g.pl.take(0); g.pl.auto=false; g.pl.autopop=true; g.pl.drop_in(1.0); hold=true
	for i in 60*30:
		if pilot(top): return
		g.advance(1.0/60.0)
var hold:=false
func nothing(_t) -> void: g.pl.inp={"x":0.0,"y":0.0,"act":false,"stall":false,"run":false}; g.hud.tick(1.0/60.0)
func ride_to(d:float,t:float,b:int) -> void:
	g.pl.take(b); g.sea.reset(); g.pl.lineup(); g.pl.auto=true; g.pl.auto_d=d
	for i in 60*90:
		var p:Player=g.pl; nothing(0); var nx:Wave=null
		if p.st==Player.S.PADDLE:
			for w in g.sea.waves:
				if w.crest_z<p.P.z+1.0 and (nx==null or w.crest_z>nx.crest_z): nx=w
			p.yaw=PI; var tm:float=(p.P.z-nx.crest_z)/g.sea.c
			if nx.H0>0.62*g.sea.hs and tm<3.4*1.55/float(Player.BP[b].pad): p.inp.y=1.0; p.inp.run=true
			elif tm>3.2: p.P.z=move_toward(p.P.z,g.sea.zbreak(nx)-12.0,0.04)
			p.P.x=move_toward(p.P.x,nx.x0+3.0,0.02)
		g.advance(1.0/60.0)
		if p.st==Player.S.RIDE and p.ride.t>t: return
func run() -> void:
	g.set_process(false); g.q_auto=false
	for n in list:
		if n=="menu":
			for i in 900: g.sea.step(1.0/60.0)
			g.hud.tick(0.1); g.advance(0.016); await shot(n); continue
		if not g.playing: g.begin()
		g.mode=0; hold=false; g.pl.autopop=false; g.again=-1.0; g.hud.fade.color.a=0.0; g.pl.auto=false; g.snap=true; g.look=Vector2.ZERO
		match n:
			"praia": g.pl.spawn_beach(); g.look.y=-0.02; sim(1.5,nothing)
			"pranchas": g.pl.spawn_beach(); g.pl.P=Vector3(150,0,18.3); g.look.y=-0.12; sim(1.0,nothing)
			"pes": g.pl.spawn_beach(); g.pl.take(0); g.look.y=-0.95; sim(3.0,func(t): nothing(t); g.pl.inp.y=1.0)
			"areia3": g.pl.spawn_beach(); g.pl.take(0); g.mode=1; g.look=Vector2(0.7,0.1); sim(2.6,func(t): nothing(t); g.pl.inp.y=1.0)
			"raso": g.pl.spawn_beach(); g.pl.take(0); g.pl.P=Vector3(150,0,2); g.look.y=-0.25; sim(3.0,func(t): nothing(t); g.pl.inp.y=1.0)
			"raso3": g.pl.spawn_beach(); g.pl.take(1); g.pl.P=Vector3(150,0,2); g.mode=1; g.look=Vector2(0.9,0.2); sim(3.2,func(t): nothing(t); g.pl.inp.y=1.0)
			"remada","remada3": g.pl.take(0); g.pl.lineup(); g.pl.P=Vector3(120,0,-150); g.pl.yaw=0.0; g.mode=1 if n=="remada3" else 0; g.look=Vector2(0.8,0.1) if n=="remada3" else Vector2.ZERO; sim(4.2,func(t): nothing(t); g.pl.inp.y=1.0; g.look_v=1.0)
			"sentado": g.pl.take(0); g.pl.lineup(); g.mode=1; g.look=Vector2(0.9,0.1); sim(5.0,func(t): nothing(t); g.look_v=1.0)
			"solta": carve(false)
			"solta3": g.mode=1; carve(false)
			"bat": carve(true)
			"bat3": g.mode=1; carve(true)
			"batc": g.mode=2; carve(true)
			"onda": ride_to(0.5,3.0,0)
			"onda3": g.mode=1; ride_to(0.5,3.2,0)
			"canal": g.mode=2; ride_to(0.3,4.0,0)
			"drone": g.mode=3; ride_to(0.5,4.0,0)
			"bico": g.mode=4; ride_to(0.5,4.0,0)
			"tubo": ride_to(-1.4,7.0,0)
			"tubo3": g.mode=1; ride_to(-1.4,7.0,0)
			"tuboc": g.mode=2; ride_to(-0.9,7.0,0)
			"long": g.mode=2; ride_to(0.6,4.0,2)
			"nota": ride_to(-1.2,6.0,0); g.pl.end_ride("Você saiu por cima da onda."); g.hud.tick(0.1); sim(0.3,nothing)
			"fundo": ride_to(0.5,2.0,0); g.pl.wipe("O lip caiu em cima de você."); sim(1.2,nothing)
			"nub": g.on_opt("hora",3); ride_to(0.4,4.0,0)
			"temp": g.on_opt("hora",4); ride_to(0.4,4.0,0)
			"mata": g.on_opt("hora",0); g.pl.spawn_beach(); g.pl.yaw=PI; sim(1.0,nothing)
			"mar2": g.pl.take(0); g.pl.lineup(); g.pl.yaw=PI; sim(1.0,func(t): nothing(t); g.pl.yaw=PI)
			"tarde": g.on_opt("hora",2); ride_to(0.4,4.0,0)
			"c1","c2": ride_to(0.5,3.0,0); await close_up(n,Vector3(3.6,1.4,2.2) if n=="c1" else Vector3(-2.0,1.8,3.8)); continue
			"c3": ride_to(-1.4,7.0,0); await close_up(n,Vector3(3.6,0.9,0.7)); continue
			"c4": g.pl.take(0); g.pl.lineup(); sim(1.5,func(t): nothing(t); g.pl.inp.y=1.0); await close_up(n,Vector3(2.4,1.6,-1.6)); continue
			"c5": g.pl.take(1); g.pl.lineup(); sim(5.0,nothing); await close_up(n,Vector3(2.4,1.3,2.0)); continue
			"c6": g.pl.spawn_beach(); g.pl.take(0); sim(1.3,func(t): nothing(t); g.pl.inp.y=1.0); await close_up(n,Vector3(2.6,1.6,-2.4)); continue
		await shot(n)
	get_tree().quit()
