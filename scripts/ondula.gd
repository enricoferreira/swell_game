class_name Ondula extends Node
# simulacao da agua em volta da prancha: duas telas que se alternam, dois passos por quadro
const SIZE:=20.0
var vp:Array[SubViewport]=[]; var mt:Array[ShaderMaterial]=[]; var ctr:=Vector2.ZERO; var last:=Vector4(0,0,1,0); var clear:=3; var res:=640; var blob:=Vector4.ZERO
func setup(r:int) -> void:
	res=r
	for i in 2:
		var v:=SubViewport.new(); v.size=Vector2i(r,r); v.disable_3d=true; v.use_hdr_2d=true; v.transparent_bg=true; v.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS; v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; v.msaa_2d=Viewport.MSAA_DISABLED; add_child(v)
		var c:=TextureRect.new(); c.texture=Water.esp; c.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; c.size=Vector2(r,r); var m:=ShaderMaterial.new(); m.shader=load("res://shaders/ondula.gdshader"); m.set_shader_parameter("esp",Water.esp); c.material=m; v.add_child(c); vp.append(v); mt.append(m)
	mt[0].set_shader_parameter("prev",vp[1].get_texture()); mt[1].set_shader_parameter("prev",vp[0].get_texture())
func tex() -> ViewportTexture: return vp[1].get_texture()
func reset() -> void: clear=3
func step(dt:float,b:Vector4,hull:Vector4,speed:float,t:float) -> void:
	var tx:=SIZE/res; var want:=Vector2(b.x,b.y); var d:=Vector2(b.z,b.w).normalized() if Vector2(b.z,b.w).length()>0.01 else Vector2(0,1); if hull.z>0.0: want-=d*5.0*clampf(speed/6.0,0,1)
	if want.distance_to(ctr)>SIZE*0.6 or Vector2(b.x-last.x,b.y-last.y).length()>3.0: clear=3; ctr=(want/tx).round()*tx; last=b
	var nc:=((ctr.lerp(want,1.0-exp(-dt*6.0)))/tx).round()*tx; var sh:=(nc-ctr)/SIZE; ctr=nc; clear-=1
	for i in 2:
		var m:=mt[i]; var a:=Vector4(lerpf(last.x,b.x,i*0.5),lerpf(last.y,b.y,i*0.5),b.z,b.w); var e:=Vector4(lerpf(last.x,b.x,i*0.5+0.5),lerpf(last.y,b.y,i*0.5+0.5),b.z,b.w)
		for kv in [["shift",(sh if i==0 else Vector2.ZERO) if clear<=0 else Vector2(9,9)],["ctr",ctr],["size",SIZE],["dt",clampf(dt*0.5,0.0,0.0085)],["t",t],["bpos",e],["bpo",a],["hull",hull],["speed",speed],["blob",blob]]: m.set_shader_parameter(kv[0],kv[1])
	last=b
