extends Node3D
var sea:=Sea.new(); var ond:=Ondula.new(); var scen:=Scenery.new(); var pl:=Player.new(); var hud:=Hud.new(); var cam:=Camera3D.new(); var sun:=DirectionalLight3D.new(); var env:=Environment.new(); var sky_m:=ShaderMaterial.new()
var sky_t:=-99.0; var mode:=1; var playing:=false; var paused:=false; var look:=Vector2.ZERO; var look_v:=0.0; var cy:=0.0; var cy_r:=0.0; var croll:=0.0; var cbas:=Basis(); var cpos:=Vector3.ZERO; var snap:=true; var shake:=0.0; var racks:Array[Node3D]=[]; var near_b:=-1; var q_auto:=true; var q:=2; var fa:=0.0; var fn:=0; var ftot:=60.0; var au:={}; var prints:Array[Decal]=[]; var pi_n:=0; var pt_n:=0.0; var spit_t:=0.0; var bus_u:=0; var tried:=0; var again:=-1.0; var fadet:=-1.0; var slow:=0.0; var kick:=0.0; var chase_y:=0.4; var chase_s:=1.0; var gpu:=0.0; var ceus:={}; var ceu_t:={}
const CAMS:=["Primeira pessoa","Seguindo","Do canal","Drone","Bico da prancha"]
static var warm:=[]
func _init() -> void: # compila todos os shaders antes de desenhar qualquer coisa: evita engasgo e travamento na primeira vez
	for n in ["sky","water","veil","mist","skin","fios","planta","palma","copa","chao","gota","nevoa","borrifo","ondula"]: var s:Shader=load("res://shaders/%s.gdshader"%n); s.get_rid(); warm.append(s)
	warm.append(Arte.bark()); warm.append(Board.material())
	for m in warm: if m is Material: m.get_rid()
func _ready() -> void:
	randomize(); if OS.has_feature("template") and OS.get_cmdline_user_args().is_empty(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true); add_child(sea); sea.setup(); add_child(ond); ond.setup(640); add_child(scen); scen.build(0.0); add_child(pl); pl.setup(sea,scen); world(); add_child(hud); sounds(); footprints(); boards()
	pl.say.connect(func(t): hud.say(t)); pl.finished.connect(func(r): hud.result(r)); pl.trick.connect(func(n,p): hud.trick(n,p)); pl.hit.connect(on_hit); hud.start.connect(begin); hud.changed.connect(on_opt); hud.act.connect(on_act)
	var a:=OS.get_cmdline_user_args(); set_quality(int(a[1]) if a.size()>1 and a[0]=="demo" else 2); on_opt("mar",1); on_opt("hora",0); on_opt("ajuda",0); pl.visible=false; hud.first.grab_focus()
	if a.size()>0 and a[0]=="robo": add_child(load("res://scripts/robo.gd").new())
	if a.size()>0 and a[0]=="demo": add_child(load("res://scripts/demo.gd").new())
func world() -> void:
	sky_m.shader=load("res://shaders/sky.gdshader"); ceus=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ceu/info.json"))
	var sk:=Sky.new(); sk.sky_material=sky_m; sk.radiance_size=Sky.RADIANCE_SIZE_256; sk.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode=Environment.BG_SKY; env.sky=sk; env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.ambient_light_color=Color(0.80,0.84,0.86); env.ambient_light_sky_contribution=0.55; env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.15; env.glow_enabled=true; env.glow_intensity=0.35; env.glow_bloom=0.04; env.glow_hdr_threshold=1.6; env.adjustment_enabled=true; env.adjustment_contrast=1.08; env.adjustment_saturation=1.16; env.fog_mode=Environment.FOG_MODE_EXPONENTIAL; env.fog_light_color=Color(0.03,0.30,0.36); env.fog_density=0.34; env.fog_sky_affect=1.0
	var we:=WorldEnvironment.new(); we.environment=env; add_child(we); sun.shadow_enabled=true; sun.directional_shadow_max_distance=95; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.shadow_blur=1.6; sun.shadow_normal_bias=3.0; sun.shadow_bias=0.12; sun.light_angular_distance=0.0; add_child(sun)
	cam.near=0.05; cam.far=9000; cam.fov=70; add_child(cam)
const CEU:=[["meiodia",62.0,2.2],["manha",20.0,2.35],["tarde",-68.0,1.5],["nublado",40.0,0.75],["tempestade",-30.0,0.35]]
func set_sky(i:int) -> void: # a foto do ceu manda na posicao, na cor e na forca da luz
	var n:String=CEU[i][0]; var az:float=deg_to_rad(CEU[i][1]); var e:float=CEU[i][2]; var o:Dictionary=ceus[n]
	if not ceu_t.has(n): ceu_t[n]=ImageTexture.create_from_image(Image.create_from_data(2048,512,false,Image.FORMAT_RGBE9995,FileAccess.get_file_as_bytes("res://assets/ceu/%s.bin"%n)))
	var alt:=deg_to_rad(float(o.alt)); var real:=Vector3(sin(az)*cos(alt),sin(alt),cos(az)*cos(alt)); alt=maxf(alt,deg_to_rad(6.5)); var d:=Vector3(sin(az)*cos(alt),sin(alt),cos(az)*cos(alt))
	var col:Color=[Color(1.0,0.93,0.83),Color(1.0,0.97,0.92),Color(1.0,0.60,0.33),Color(0.93,0.97,1.0),Color(0.85,0.93,1.0)][i]; sun.look_at_from_position(d*100,Vector3.ZERO); sun.light_color=col; sun.light_energy=e; sun.shadow_opacity=1.0 if i<3 else 0.55; sun.shadow_blur=1.6 if i<3 else 5.0
	var sc:=Vector3(col.r,col.g,col.b)*e*0.62; var hz:=Vector3(o.horizonte[0],o.horizonte[1],o.horizonte[2]); var sk:=Vector3(o.sky[0],o.sky[1],o.sky[2])
	for k in [["ceu",ceu_t[n]],["sun_dir",d],["disc_dir",real],["sun_col",sc],["hz",hz],["disc",1.0 if i<3 else 0.0],["az",az]]: sky_m.set_shader_parameter(k[0],k[1])
	scen.light(hz,sk); sea.light(d,sc,sk*1.25); env.tonemap_exposure=[1.15,1.10,1.35,1.30,2.0][i]
func set_quality(i:int) -> void:
	q=i; var vp:=get_viewport(); vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if i<3 else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale=[0.60,0.75,0.88,1.0,1.25][i]; vp.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][i]; sea.mesh_quality(i); sun.shadow_enabled=i>0
	RenderingServer.directional_shadow_atlas_set_size([1024,2048,2048,4096,8192][i],true); sea.ratio=[0.22,0.42,0.65,0.85,1.0][i]
	for m in sea.smats: m.set_shader_parameter("fino",[0,1,1,2,3][i])
func on_opt(k:String,i:int) -> void:
	match k:
		"mar": sea.configure([1.75,2.5,3.2,4.0][i],[0.16,0.20,0.26,0.32][i])
		"hora": set_sky(i)
		"ajuda": pl.assist=[1.0,0.5,0.0][i]
		"base": pl.goofy=i==0
		"cam": mode=1-i
		"prancha": pl.take(i); pl.board.visible=playing
		"qual":
			q_auto=i==0; tried=0
			if i>0: set_quality(i-1)
func on_act(k:String) -> void:
	match k:
		"sair": get_tree().quit()
		"voltar": pause(false)
		"onda": pause(false); next_wave()
		"pico":
			pause(false); again=-1.0; pl.autopop=false
			if pl.bt<0: pl.take(0)
			pl.lineup(); snap=true; hud.say("Espere a série olhando para o fundo. Quando a onda chegar, vire para a praia e reme com W.",9)
		"praia":
			again=-1.0; pl.autopop=false; pause(false); pl.spawn_beach(); pl.bt=-1; pl.board.visible=false; snap=true
			for r in racks: r.visible=true
		"menu": pause(false); playing=false; hud.menu.visible=true; hud.game.visible=false; pl.visible=false; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE; hud.first.grab_focus()
func begin() -> void:
	hud.menu.visible=false; hud.game.visible=true; pl.visible=true; playing=true; snap=true; look=Vector2.ZERO; Input.mouse_mode=Input.MOUSE_MODE_CAPTURED; pl.bt=-1; pl.board.visible=false
	for r in racks: r.visible=true
	again=-1.0; pl.autopop=false
	if hud.val.inicio==0: next_wave(); hud.say("A e D viram a prancha. Segure Espaço para comprimir e solte para acelerar.",7)
	elif hud.val.inicio==1: on_act("pico")
	else: pl.spawn_beach(); hud.say("As pranchas estão à sua frente, na areia. Chegue perto e aperte E.",9)
func next_wave() -> void: # sem espera: a proxima onda ja esta chegando
	if pl.bt<0: pl.take(clampi(hud.val.prancha,0,2))
	var x:=ax(KEY_A,KEY_D); pl.autopop=true; pl.drop_in(-1.0 if x>0.0 else 1.0); again=-1.0; snap=true; look=Vector2.ZERO; hud.fade.color.a=1.0; shake=0.0
func flow(dt:float) -> void:
	if again<0.0: hud.fade.color.a=move_toward(hud.fade.color.a,0.0,dt*2.6); return
	again-=dt
	if pl.inp.act and again<1.9: again=minf(again,0.30)
	hud.fade.color.a=clampf(1.0-again/0.30,0,1)
	if again<=0.0: next_wave()
func pause(b:bool) -> void:
	paused=b; hud.pausem.visible=b; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if b else Input.MOUSE_MODE_CAPTURED
	if b: hud.pfirst.grab_focus()
func boards() -> void:
	for i in 3:
		var r:=Node3D.new(); var b:=MeshInstance3D.new(); b.mesh=pl.meshes[i]; b.material_override=Board.material(); r.add_child(b); var x:=147.6+i*2.4; var z:=15.5; var L:float=Board.TYPES[i].L; r.position=Vector3(x,scen.height(x,z),z)
		b.transform=Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,PI*0.5-0.10),Vector3(0,L*0.5-0.30,0)); r.rotation.y=0.16*(1-i); add_child(r); racks.append(r)
	# bandeira que marca o canal
	var pole:=MeshInstance3D.new(); var cm:=CylinderMesh.new(); cm.top_radius=0.03; cm.bottom_radius=0.04; cm.height=5.0; pole.mesh=cm; var pm:=StandardMaterial3D.new(); pm.albedo_color=Color(0.86,0.84,0.78); pole.material_override=pm; pole.position=Vector3(206,scen.height(206,10)+2.4,10); add_child(pole)
	var fl:=MeshInstance3D.new(); var qm:=PlaneMesh.new(); qm.size=Vector2(1.5,0.95); qm.orientation=PlaneMesh.FACE_Z; qm.subdivide_width=16; fl.mesh=qm; var sh:=Shader.new(); sh.code="shader_type spatial; render_mode cull_disabled; void vertex(){ float k=UV.x; VERTEX.z+=sin(k*7.0-TIME*7.0)*0.14*k; VERTEX.y+=sin(k*5.0-TIME*5.0)*0.05*k; } void fragment(){ ALBEDO=UV.y<0.5?vec3(0.80,0.10,0.05):vec3(0.95,0.72,0.10); ROUGHNESS=0.8; BACKLIGHT=ALBEDO*0.4; }"; var sm:=ShaderMaterial.new(); sm.shader=sh; fl.material_override=sm; fl.position=pole.position+Vector3(0.76,1.95,0); add_child(fl)
# ---------------- pegadas ----------------
func footprints() -> void:
	var n:=64; var al:=Image.create(n,n*2,true,Image.FORMAT_RGBA8); var no:=Image.create(n,n*2,true,Image.FORMAT_RGBA8)
	var dep:=func(x:float,y:float) -> float:
		var u:=(x/n-0.5)*2.0; var v:=(y/(n*2.0)-0.5)*2.0; var d:=0.0; d=maxf(d,1.0-Vector2((u-0.05)/0.42,(v-0.55)/0.30).length()); d=maxf(d,1.0-Vector2((u+0.02)/0.56,(v+0.22)/0.34).length()); d=maxf(d,(1.0-Vector2((u+0.16)/0.30,(v-0.15)/0.42).length())*0.8)
		for k in 5: d=maxf(d,(1.0-Vector2((u-(-0.38+k*0.20))/(0.15 if k>0 else 0.19),(v+0.70-0.06*absf(k-0.8))/0.13).length())*0.9)
		return smoothstep(0.0,0.45,d)
	for y in n*2:
		for x in n:
			var d:float=dep.call(x,y); var dx:float=dep.call(x+1.5,y)-dep.call(x-1.5,y); var dy:float=dep.call(x,y+1.5)-dep.call(x,y-1.5); al.set_pixel(x,y,Color(0.16,0.11,0.07,d*0.50)); var nn:=Vector3(dx*1.6,dy*1.6,1).normalized(); no.set_pixel(x,y,Color(nn.x*0.5+0.5,nn.y*0.5+0.5,nn.z*0.5+0.5,clampf(d+absf(dx)+absf(dy),0,1)))
	al.generate_mipmaps(); no.generate_mipmaps(); var ta:=ImageTexture.create_from_image(al); var tn:=ImageTexture.create_from_image(no)
	for i in 90: var d:=Decal.new(); d.size=Vector3(0.125,0.5,0.285); d.texture_albedo=ta; d.texture_normal=tn; d.cull_mask=4; d.visible=false; d.distance_fade_enabled=true; d.distance_fade_begin=26; d.distance_fade_length=8; add_child(d); prints.append(d)
func step_print() -> void:
	pi_n+=1; var s:=1.0 if pi_n%2==0 else -1.0; var r:=pl.fwd().cross(Vector3.UP); var p:=pl.P+r*0.10*s+pl.fwd()*0.10
	if float(sea.surface(p.x,p.z).y)>scen.height(p.x,p.z)-0.02: return
	var d:=prints[pi_n%prints.size()]; d.position=Vector3(p.x,scen.height(p.x,p.z),p.z); d.rotation=Vector3(0,pl.yaw+s*-0.12,0); d.scale=Vector3(s,1,1) if false else Vector3.ONE; var wet:=1.0-smoothstep(0.3,1.2,p.y); d.modulate=Color(1,1,1,lerpf(0.75,1.0,wet)); d.visible=true
# ---------------- som ----------------
func sounds() -> void:
	bus_u=AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(bus_u,"mundo"); var lp:=AudioEffectLowPassFilter.new(); lp.cutoff_hz=20000; AudioServer.add_bus_effect(bus_u,lp)
	for n in ["mar","tubo","quebra","prancha","vento","fundo","splash","vaca","remada","passo","agua_passo","baforada"]:
		var s:=AudioStreamWAV.new(); s.format=AudioStreamWAV.FORMAT_16_BITS; s.stereo=true; s.mix_rate=32000; s.data=FileAccess.get_file_as_bytes("res://data/snd_%s.raw"%n); var p:=AudioStreamPlayer.new(); p.stream=s; p.bus="mundo" if n!="fundo" else "Master"; add_child(p); au[n]=p
		if n in ["mar","tubo","quebra","prancha","vento","fundo"]: s.loop_mode=AudioStreamWAV.LOOP_FORWARD; s.loop_end=s.data.size()/4; p.volume_db=-60; p.play()
func vol(n:String,v:float,dt:float) -> void: var p:AudioStreamPlayer=au[n]; p.volume_db=linear_to_db(maxf(lerpf(db_to_linear(p.volume_db),v,1.0-exp(-dt*5.0)),0.0005))
func one(n:String,v:=1.0,pit:=1.0) -> void: var p:AudioStreamPlayer=au[n]; p.volume_db=linear_to_db(v); p.pitch_scale=pit*randf_range(0.93,1.07); p.play()
func on_hit(k:String) -> void:
	match k:
		"passo": step_print(); one("passo",0.35)
		"agua_passo": one("agua_passo",0.5)
		"mergulho": one("splash",0.5,0.9)
		"furou": one("splash",0.7,0.7)
		"espuma": one("vaca",0.8,1.2); shake=0.8
		"vaca": one("vaca",1.0); shake=1.0
		"levantou": one("splash",0.45,1.1)
		"pouso": one("splash",0.8); shake=0.55
		"batida": one("vaca",0.55,1.5); one("splash",0.8,0.8); shake=0.55; slow=0.16; kick=1.0
		"rasgada": one("splash",0.65,0.85); shake=0.25; kick=0.6
		"impulso": one("splash",0.30,1.3); kick=0.45
func mix(dt:float) -> void:
	var c:=cam.global_position; var br:=0.0
	for w in sea.waves:
		if w.p1-w.p2>2.0: br=maxf(br,w.H*0.45*exp(-maxf(absf(c.z-w.crest_z)-6.0,0.0)/26.0)*exp(-maxf(maxf(c.x-w.p1,w.p2-c.x),0.0)/45.0))
	var un:=playing and pl.under>0.25 and c.y<cam_surf()-0.02; var tb:=pl.intube if playing else 0.0; vol("mar",0.42*(1.0-0.7*tb),dt); vol("quebra",clampf(br,0,1)*(1.0-0.45*tb),dt); vol("tubo",tb*0.95,dt); vol("prancha",clampf(pl.speed/14.0,0,1)*0.34 if playing and pl.st==Player.S.RIDE else 0.0,dt); vol("vento",0.16+clampf(pl.speed/16.0,0,0.5)*0.5,dt); vol("fundo",0.8 if un else 0.0,dt*2)
	(AudioServer.get_bus_effect(bus_u,0) as AudioEffectLowPassFilter).cutoff_hz=lerpf((AudioServer.get_bus_effect(bus_u,0) as AudioEffectLowPassFilter).cutoff_hz,420.0 if un else 20000.0,1.0-exp(-dt*9.0)); env.fog_enabled=un; hud.under.color.a=lerpf(hud.under.color.a,0.25 if un else 0.0,1.0-exp(-dt*10.0))
func cam_surf() -> float: return float(sea.surface(cam.global_position.x,cam.global_position.z).y) if pl.st!=Player.S.RIDE and pl.st!=Player.S.AIR else -99.0
# ---------------- entrada ----------------
func _input(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if not playing: return
	if e is InputEventMouseMotion and not paused:
		var d:Vector2=e.relative*0.0023
		if pl.st==Player.S.WALK: pl.yaw-=d.x; look.x=0.0
		else: look.x=clampf(look.x-d.x,-2.9,2.9)
		look.y=clampf(look.y-d.y,-1.25,1.1); look_v=1.6
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: pause(not paused)
		if paused: return
		if e.keycode==KEY_C: next_cam()
		if e.keycode==KEY_F and pl.st!=Player.S.RIDE: on_act("pico")
		if e.keycode==KEY_E: grab()
		if e.keycode==KEY_R: next_wave()
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_START: pause(not paused)
		if not paused and e.button_index==JOY_BUTTON_Y: next_cam()
		if not paused and e.button_index==JOY_BUTTON_X: grab()
		if not paused and e.button_index==JOY_BUTTON_B: next_wave()
func next_cam() -> void: mode=(mode+1)%CAMS.size(); snap=true; look=Vector2.ZERO; hud.say(CAMS[mode],1.6)
func grab() -> void:
	if near_b<0 or pl.st!=Player.S.WALK: return
	for i in 3: racks[i].visible=i!=near_b
	pl.take(near_b); one("passo",0.6,0.8); hud.say(["Curta: solta e rápida nas curvas, exige equilíbrio e remada.","Média: rema melhor e perdoa mais.","Longa: rema forte e é a mais estável, com curvas abertas."][near_b]+" Agora entre na água. O canal, à direita da bandeira, tem menos onda quebrando.",10)
func ax(a:int,b:int) -> float: return float(Input.is_physical_key_pressed(b))-float(Input.is_physical_key_pressed(a))
func read_input() -> void:
	var x:=ax(KEY_A,KEY_D)+ax(KEY_LEFT,KEY_RIGHT); var y:=ax(KEY_S,KEY_W)+ax(KEY_DOWN,KEY_UP); var jx:=Input.get_joy_axis(0,JOY_AXIS_LEFT_X); var jy:=Input.get_joy_axis(0,JOY_AXIS_LEFT_Y); if absf(jx)>0.15: x+=jx
	if absf(jy)>0.15: y-=jy
	var rx:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_X); var ry:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y); var dt:=get_process_delta_time()
	if absf(rx)>0.15:
		look_v=1.6
		if pl.st==Player.S.WALK: pl.yaw-=rx*dt*2.6
		else: look.x=clampf(look.x-rx*dt*2.6,-2.9,2.9)
	if absf(ry)>0.15: look.y=clampf(look.y-ry*dt*2.0,-1.25,1.1); look_v=1.6
	var sh:=Input.is_physical_key_pressed(KEY_SHIFT) or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)>0.4; pl.inp={"x":clampf(x,-1,1),"y":clampf(y,-1,1),"act":Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A),"stall":sh,"run":sh}
# ---------------- quadro ----------------
func _process(dt:float) -> void:
	var rd:=dt/maxf(Engine.time_scale,0.01); hud.tick(rd); quality_watch(rd); if paused: return
	dt=minf(dt,0.05); var ex:=get_node_or_null("Demo")
	if playing and ex==null: read_input()
	advance(dt)
func advance(dt:float) -> void:
	sea.step(dt)
	if playing:
		pl.tick(dt); sea.focus=pl.P; guide(dt)
		if pl.autopop and again<0.0 and pl.st!=Player.S.RIDE and pl.st!=Player.S.GLIDE and pl.st!=Player.S.AIR: again=2.5
		flow(dt)
	else: attract()
	var tb:=pl.intube if playing else 0.0; slow=maxf(slow-dt,0.0); kick=maxf(kick-dt*2.2,0.0); Engine.time_scale=lerpf(1.0,0.72,Wave.ss(0.5,1.0,tb))*(0.55 if slow>0.0 else 1.0) if hud.val.lenta==0 and playing and not paused else 1.0
	# baforada perto da saida do tubo
	spit_t-=dt; if playing and pl.st==Player.S.RIDE and tb>0.9 and pl.w.dc(pl.u)>-1.5 and float(pl.ride.get("tube",0.0))>1.6 and spit_t<-6.0: spit_t=0.9; one("baforada",0.9)
	sea.sopra=spit_t>0.0
	var hk:=pl.bs.z if playing else 0.0; ond.blob=Vector4(pl.bpos.x,pl.bd.y if pl.st!=Player.S.WIPE else pl.trail[0].y,0.9,pl.burst) if playing else Vector4.ZERO; ond.step(dt,pl.bd,Vector4(pl.bs.x,pl.bs.y,hk,pl.lean if pl.st==Player.S.RIDE else 0.0),pl.flowR if pl.st==Player.S.RIDE or pl.st==Player.S.GLIDE else pl.vel.length(),sea.t)
	for m in sea.smats: m.set_shader_parameter("simt",ond.tex()); m.set_shader_parameter("simw",Vector4(ond.ctr.x,ond.ctr.y,Ondula.SIZE,1.0 if playing else 0.0)); m.set_shader_parameter("wtrail",pl.trail); m.set_shader_parameter("bpos",pl.bd); m.set_shader_parameter("bs",pl.bs if playing else Vector4.ZERO); m.set_shader_parameter("wake_w",0.16 if pl.st==Player.S.RIDE else 0.26)
	var cv:=pl.vel if playing and (pl.st==Player.S.RIDE or pl.st==Player.S.GLIDE or pl.st==Player.S.AIR) else Vector3.ZERO
	for m in sea.dmats: m.set_shader_parameter("base",cv)
	camera(dt); sea.draw(cam.global_position); mix(dt); wash()
func wash() -> void: # a agua apaga as pegadas
	for k in 6:
		var d:=prints[randi()%prints.size()]
		if d.visible and float(sea.surface(d.position.x,d.position.z).y)>d.position.y+0.01: d.visible=false
func attract() -> void:
	var b:Wave=null
	for w in sea.waves:
		if w.p1-w.p2>14.0 and w.H>1.2 and w.crest_z<-110.0 and (b==null or w.crest_z<b.crest_z): b=w
	if b==null:
		sea.focus=Vector3(20,1,Sea.ZBREAK); cam.fov=50; cam.look_at_from_position(Vector3(34,2.2,Sea.ZBREAK+30),Vector3(4,1.5,Sea.ZBREAK-20))
		return
	sea.focus=Vector3(b.p1,1,b.crest_z); cam.fov=44; cam.look_at_from_position(Vector3(b.p1+4.3*b.H,1.35,b.crest_z+2.9*b.H),Vector3(b.p1-0.2*b.H,b.H*0.62,b.crest_z+1.3*b.H))
func guide(_dt:float) -> void:
	near_b=-1; var i:=hud.info; var nxt:=""
	if pl.st==Player.S.WALK and pl.bt<0:
		for k in 3:
			if Vector2(racks[k].position.x-pl.P.x,racks[k].position.z-pl.P.z).length()<1.7: near_b=k
		if near_b>=0: hud.say("E: pegar  ·  "+Board.TYPES[near_b].nome,0.3)
	if pl.st==Player.S.PADDLE or pl.st==Player.S.WALK:
		var tgt:=Vector3(0,0,Sea.ZBREAK-8.0); var d:=Vector2(tgt.x-pl.P.x,tgt.z-pl.P.z).length(); var best:Wave=null
		for w in sea.waves:
			if w.crest_z<pl.P.z and w.H0>0.62*sea.hs and (best==null or w.crest_z>best.crest_z): best=w
		if pl.st==Player.S.PADDLE and best!=null and pl.P.z<-235.0:
			var e:=(sea.zbreak(best)-best.crest_z)/sea.c; nxt="Boa onda em %d s"%maxi(int(e),0) if e>0 else "Boa onda chegando"
		i.text="Pico a %d m\n%s"%[int(d),nxt]
	elif pl.st==Player.S.RIDE: i.text="%d km/h\n%s s de onda"%[int(pl.speed*3.6),hud.num(float(pl.ride.get("t",0.0)))]
	else: i.text=""
	hud.stam.size.x=180.0*pl.stam; hud.stambg.visible=pl.st==Player.S.PADDLE; hud.stam.visible=pl.st==Player.S.PADDLE
	if pl.st==Player.S.RIDE and pl.intube>0.5: hud.big.text="Tubo "+hud.num(float(pl.ride.tube)); hud.bigs.text=""
	else: hud.big.text=""; hud.bigs.text=""
	# avisa a hora de furar
	if pl.st==Player.S.PADDLE and pl.drag_t<=0.0 and pl.duck_t<0.0 and pl.fwd().z<0.25:
		for w in sea.waves:
			var s:=(w.local_z(pl.P.x,pl.P.z)-2.15)*w.H/sea.c
			if w.H>0.45 and w.ph(pl.P.x)>1.7 and s>0.05 and s<0.95: hud.say("Espaço: furar a onda",0.25)
func quality_watch(rd:float) -> void:
	fa+=rd; fn+=1
	if fa>=1.0:
		ftot=fn/fa; fa=0.0; fn=0; gpu=RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); hud.fps.text="%d fps · placa %s ms · %s · %s"%[int(ftot),hud.num(gpu),["leve","média","alta","máxima","ultra"][q],CAMS[mode]]
		if q_auto and get_node_or_null("Demo")==null:
			tried=tried+1 if ftot<53.0 else (tried-1 if (gpu>0.1 and gpu<8.5) or ftot>88.0 else 0)
			if tried>=3 and q>0: set_quality(q-1); tried=0
			elif tried<=-5 and q<4: set_quality(q+1); tried=-999
# ---------------- cameras ----------------
func camera(dt:float) -> void:
	if not playing: snap=true; return
	look_v-=dt; shake=maxf(shake-dt*1.4,0.0); var S:=Player.S; var on:=pl.st==S.RIDE or pl.st==S.AIR; var dirv:=pl.f if on or pl.st==S.GLIDE else pl.fwd(); var hd:=Vector3(dirv.x,0,dirv.z).normalized()
	if pl.st!=S.WALK and look_v<0.0 and (on or pl.inp.y>0.1): look=look.lerp(Vector2.ZERO,1.0-exp(-dt*1.6))
	var m:=mode; if pl.st==S.WALK and m!=0: m=1
	var pos:Vector3; var bas:Basis; var fov:=70.0; var k:=14.0
	match m:
		0:
			var eye:=pl.body.global_transform*pl.body.eye; var yw:=atan2(-hd.x,-hd.z); var pit:=-0.10; var rol:=0.0
			if on: 
				var vd:=pl.rv if pl.st==S.RIDE else pl.vel-Vector3(0,0,sea.c); vd.y=0; vd.z=clampf(vd.z,-1.5,3.0)
				if vd.length()>2.5: yw=lerp_angle(yw,atan2(-vd.x,-vd.z),lerpf(0.78,1.0,pl.intube))
				pit=-0.27+0.03*pl.intube+clampf(pl.vel.y*0.018,-0.16,0.12)+0.06*pl.intube; rol=pl.lean*0.30*clampf(pl.flowR/8.0,0.4,1.1)+clampf(pl.n.dot(Basis(Vector3.UP,yw)*Vector3.RIGHT),-0.6,0.6)*-0.12; yw+=pl.lean*0.20; pit-=0.05*clampf(pl.load-1.0,0,2); fov=85.0+clampf(pl.speed-7.0,0,8)*1.7+7.0*kick
			elif pl.st==S.GLIDE: pit=-0.28; fov=80
			elif pl.st==S.PADDLE: pit=-0.05+0.10*pl.sit_k; fov=78
			elif pl.st==S.WALK: fov=74
			if pl.st==S.WIPE or pl.drag_t>0.0: bas=Basis(Vector3.UP,yw+0.4*sin(sea.t*2.3))*Basis(Vector3.RIGHT,0.3*sin(sea.t*3.1))*Basis(Vector3(0,0,1),0.9*sin(sea.t*2.6)); fov=86; k=5
			else: cy=lerp_angle(cy,yw,1.0-exp(-dt*(9.0 if on else 22.0))) if not snap else yw; bas=Basis(Vector3.UP,cy+look.x)*Basis(Vector3.RIGHT,pit+look.y)*Basis(Vector3(0,0,1),rol)
			pos=eye+bas*Vector3(0,0.02,-0.06-0.10*pl.intube); k=60.0
			if on and pl.w!=null:
				var rf:=minf(pl.w.roof(pos.x,pos.z),pl.w.roof(pos.x+hd.x*0.5,pos.z)); cy_r=lerpf(cy_r,clampf(pos.y-(rf-0.24),0.0,0.34),1.0-exp(-dt*12.0)) if not snap else clampf(pos.y-(rf-0.24),0.0,0.34); pos.y=maxf(pos.y-cy_r,sea.floor_y(pos.x,pos.z)+0.28)
		1:
			var ds:=3.4 if pl.st==S.WALK else lerpf(5.2,3.1,pl.intube); var a:=atan2(-hd.x,-hd.z)
			if on: a=atan2(-pl.vel.x,-(pl.vel.z-sea.c*0.55))
			var b:=Basis(Vector3.UP,a+look.x)*Basis(Vector3.RIGHT,clampf(look.y*0.7-0.20*(1.0-pl.intube),-1.2,0.35)); var piv:=pl.P+Vector3.UP*lerpf(1.25,0.75,pl.intube); pos=piv+b*Vector3(0,0,ds); fov=66; k=7.0; bas=Basis.looking_at(piv+hd*0.8-pos)
			if on and pl.w!=null: # sobe a parede atrasada, segura la em cima olhando para baixo e mergulha atras dele
				var hh:=clampf(pl.P.y/maxf(pl.w.H,0.5),0.0,1.4); chase_y=lerpf(chase_y,hh,1.0-exp(-dt*(2.6 if hh>chase_y else 1.7))) if not snap else hh; chase_s=lerpf(chase_s,pl.side,1.0-exp(-dt*2.0)) if not snap else pl.side
				var tb2:=Wave.ss(0,1,pl.intube); var bk:=lerpf(4.3,3.0,tb2)+0.10*pl.speed; var of:=Vector3(-chase_s*bk*0.80,1.05+chase_y*1.15*minf(pl.w.H,3.2)-pl.P.y+0.35*pl.P.y,bk*lerpf(0.62,0.95,chase_y)*0.62+0.5)
				of=of.lerp(Vector3(chase_s*3.4,0.55,0.55),tb2); pos=pl.P+Basis(Vector3.UP,look.x)*of; var fr:=(pl.w.p1+0.55*pl.w.H) if chase_s>0.0 else (pl.w.p2-0.55*pl.w.H)
				if pl.w.pcap>1.8: pos.x=maxf(pos.x,fr) if chase_s>0.0 else minf(pos.x,fr); pos.z=maxf(pos.z,pl.w.crest_z+pl.w.H*lerpf(0.9,1.55,Wave.ss(0.0,1.5,-pl.w.dc(pl.P.x)))) # nunca atras da cortina
				var tgt:=pl.P+Vector3(chase_s*(1.1+0.10*pl.speed)*(1.0-tb2),0.62+0.25*pl.rv.y*0.10,0)+pl.xf.basis.y*0.25
				bas=Basis.looking_at(tgt-pos,Vector3.UP)*Basis(Vector3(0,0,1),pl.lean*0.10*(1.0-tb2)); k=7.5; fov=68.0+clampf(pl.speed-7.0,0,8)*1.4+6.0*kick
			pos=lift(pos,0.40)
		2:
			var w:=pl.w if (on or pl.st==S.GLIDE) and pl.w!=null else null
			if w!=null: pos=Vector3((w.p1+4.6*w.H) if pl.side>0 else (w.p2-4.6*w.H),1.3,w.crest_z+3.6*w.H); pos.x=pl.P.x+pl.side*maxf(absf(pos.x-pl.P.x),7.5); fov=46
			else: pos=pl.P+Vector3(9.5,1.4,5.5); fov=50
			pos=lift(pos,0.7); bas=Basis.looking_at(pl.P+Vector3.UP*0.8-pos); k=3.5
		3: pos=pl.P+Vector3(pl.side*9.0,13.0,17.0) if on else pl.P+Vector3(6,14,16); bas=Basis.looking_at(pl.P-pos); fov=58; k=3.0
		_:
			var L:float=Board.TYPES[maxi(pl.bt,0)].L; pos=pl.xf*Vector3(0,0.42,-L*0.5-0.45)
			if pl.st==S.WIPE: pos=pl.P+Vector3(0,0.5,-2)
			pos=lift(pos,0.18); bas=Basis.looking_at(pl.xf*Vector3(0,0.75,0.25)-pos,pl.n.lerp(Vector3.UP,0.6)); fov=92; k=22.0
	var ad:=Vector3(0,0,sea.c)*dt if on and m!=0 else Vector3.ZERO
	if snap: cpos=pos; cbas=bas; snap=false
	else: cpos=(cpos+ad).lerp(pos,1.0-exp(-dt*k)) if m!=0 else pos; cbas=Basis(cbas.get_rotation_quaternion().slerp(bas.get_rotation_quaternion(),1.0-exp(-dt*(k if m==0 else k*1.4)))) if m!=0 or pl.st==S.WIPE else bas
	var j:=shake*shake*0.05+(0.0011*clampf(pl.flowR-5.0,0,8)*(1.0+pl.latg) if on else 0.0); cam.global_transform=Transform3D(cbas*Basis.from_euler(Vector3(sin(sea.t*31.0),sin(sea.t*27.0+1.0),sin(sea.t*23.0))*j),cpos); cam.fov=lerpf(cam.fov,fov,1.0-exp(-dt*5.0)); pl.body.setp("near_cut",0.27 if m==0 else 0.0); cam.cull_mask=0xFFFFF if mode!=0 or m!=0 else 0xFFFFF&~2
func lift(p:Vector3,h:float) -> Vector3:
	var y:float=sea.floor_y(p.x,p.z) if pl.st==Player.S.RIDE or pl.st==Player.S.AIR else float(sea.surface(p.x,p.z).y)
	p.y=maxf(p.y,maxf(y,scen.height(p.x,p.z))+h); return p
