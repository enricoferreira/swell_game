extends SceneTree
# fotografa cada arvore de 8 angulos, fundo transparente -> atlas de impostores (8 colunas; 5 linhas de mata 320x200 + 3 de coqueiro 320x320)
func _init() -> void: go.call_deferred()
func go() -> void:
	var vp:=SubViewport.new(); vp.size=Vector2i(1024,1024); vp.transparent_bg=true; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.msaa_3d=Viewport.MSAA_4X; vp.own_world_3d=true; root.add_child(vp)
	var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(0,0,0,0); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color.WHITE; e.ambient_light_energy=0.55; var we:=WorldEnvironment.new(); we.environment=e; vp.add_child(we)
	var sun:=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-89.5,0,0); sun.light_energy=1.05; sun.shadow_enabled=true; sun.directional_shadow_max_distance=60; vp.add_child(sun); var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam); cam.current=true
	var rng:=RandomNumberGenerator.new(); rng.seed=12; var atlas:=Image.create(2560,1960,false,Image.FORMAT_RGBA8); var info:=[]
	var mk:=func(img:String,tint:Color) -> StandardMaterial3D:
		var m:=StandardMaterial3D.new(); m.albedo_texture=Arte.tex(img); m.albedo_color=tint; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold=0.4; m.cull_mode=BaseMaterial3D.CULL_DISABLED; m.roughness=0.9; m.backlight_enabled=true; m.backlight=Color(0.25,0.3,0.1); return m
	for i in 8:
		var h:=Node3D.new(); vp.add_child(h)
		if i<5: # grupos de copas: a mata vista de longe
			var ms:=Arte.meshes("/tmp/imp/tree_small_02.bin"); var tn:Color=[Color(0.62,0.86,0.42),Color(0.46,0.74,0.36),Color(0.72,0.90,0.40),Color(0.52,0.80,0.44),Color(0.60,0.74,0.32)][i]
			for t in [6,5,7,6,8][i]:
				var g:=Node3D.new(); h.add_child(g); g.position=Vector3(rng.randf_range(-1.9,1.9)*(0.6 if i==1 else 1.0),rng.randf_range(-2.4,-0.6),rng.randf_range(-1.2,1.2)); g.rotation=Vector3(rng.randf_range(-0.2,0.2),rng.randf()*TAU,rng.randf_range(-0.25,0.25)); g.scale=Vector3.ONE*rng.randf_range(0.8,1.15); var t2:=tn*rng.randf_range(0.75,1.15); t2.a=1.0
				for k in 2: var mi:=MeshInstance3D.new(); mi.mesh=ms[k]; mi.material_override=mk.call("/tmp/imp/tree_small_02_%s.img"%("leaves" if k==1 else "branches"),t2 if k==1 else Color(0.6,0.55,0.5)); g.add_child(mi)
		else:
			var mi:=MeshInstance3D.new(); rng.seed=95+i; mi.mesh=Arte.palm(rng); mi.set_surface_override_material(0,Arte.bark()); var pm:=ShaderMaterial.new(); pm.shader=load("res://shaders/palma.gdshader"); mi.set_surface_override_material(1,pm); h.add_child(mi)
		for q in 3: await process_frame
		var R:=0.0; var H:=0.0
		for c in h.find_children("*","MeshInstance3D",true,false):
			var a:AABB=(c as MeshInstance3D).global_transform*((c as MeshInstance3D).mesh.get_aabb()); H=maxf(H,a.end.y)
			for k in 8: var ep:=a.get_endpoint(k); R=maxf(R,Vector2(ep.x,ep.z).length()*(0.86 if i<5 else 0.93))
		var asp:=0.625 if i<5 else 1.0; var s:=maxf(R*2.0,H/asp)*1.02; vp.size=Vector2i(960,int(960*asp)); cam.keep_aspect=Camera3D.KEEP_WIDTH; cam.size=s; cam.position=Vector3(0,s*asp*0.5-0.01,60); cam.far=200
		for j in 8:
			h.rotation.y=-j*TAU/8.0
			for q in 3: await process_frame
			await RenderingServer.frame_post_draw; var im:=vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.fix_alpha_edges(); var ch:=int(320*asp); im.resize(320,ch,Image.INTERPOLATE_LANCZOS); atlas.blit_rect(im,Rect2i(0,0,320,ch),Vector2i(j*320,i*200 if i<5 else 1000+(i-5)*320))
		info.append(snappedf(s,0.01)); print(i," tamanho ",s," altura ",H); h.queue_free()
	atlas.save_png("/tmp/imp/atlas.png"); print("OK ",info); quit()
