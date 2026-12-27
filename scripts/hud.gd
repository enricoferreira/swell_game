class_name Hud extends CanvasLayer
signal start
signal changed(k:String,i:int)
signal act(k:String)
var fb:Font; var ft:Font; var f4:Font; var f6:Font; var game:=Control.new(); var menu:=Control.new(); var pausem:=Control.new(); var hint:=Label.new(); var info:=Label.new(); var fps:=Label.new(); var big:=Label.new(); var bigs:=Label.new(); var stam:=ColorRect.new(); var stambg:=ColorRect.new(); var card:=PanelContainer.new(); var cl:=[]; var under:=ColorRect.new(); var fade:=ColorRect.new(); var rows:={}; var trk:=Label.new(); var trk_t:=0.0; var hint_t:=0.0; var card_t:=0.0; var first:Control; var pfirst:Control
const OPT:={"mar":["Tamanho do mar",["Pequeno · 1,3 m","Médio · 2 m","Grande · 2,7 m","Pesado · 3,4 m"]],"hora":["Hora e tempo",["Manhã","Meio-dia","Fim de tarde","Nublado","Tempestade"]],"ajuda":["Ajuda na linha e no equilíbrio",["Bastante","Média","Nenhuma"]],"base":["Base",["Goofy, de frente para a esquerda","Regular, de costas para a esquerda"]],"inicio":["Começar",["Já na onda","No pico, remando","Na areia"]],"cam":["Câmera",["Seguindo o surfista","Primeira pessoa"]],"prancha":["Prancha",["Curta, solta nas curvas","Média","Longa, estável"]],"lenta":["Câmera lenta no tubo",["Ligada","Desligada"]],"qual":["Qualidade gráfica",["Automática","Leve","Média","Alta","Máxima","Ultra"]]}
var val:={"mar":1,"hora":0,"ajuda":0,"base":0,"inicio":0,"cam":0,"prancha":0,"lenta":0,"qual":0}
func lab(l:Label,f:Font,s:int,c:Color=Color.WHITE) -> Label: l.add_theme_font_override("font",f); l.add_theme_font_size_override("font_size",s); l.add_theme_color_override("font_color",c); l.add_theme_color_override("font_shadow_color",Color(0,0.05,0.08,0.55)); l.add_theme_constant_override("shadow_offset_y",1); l.add_theme_constant_override("shadow_outline_size",5); return l
func box(c:Color,r:=6,m:=14) -> StyleBoxFlat: var b:=StyleBoxFlat.new(); b.bg_color=c; b.set_corner_radius_all(r); b.content_margin_left=m; b.content_margin_right=m; b.content_margin_top=8; b.content_margin_bottom=8; return b
func _init() -> void:
	fb=load("res://fonts/barlow-condensed-latin-700-normal.woff2"); ft=load("res://fonts/barlow-condensed-latin-600-normal.woff2"); f4=load("res://fonts/barlow-latin-400-normal.woff2"); f6=load("res://fonts/barlow-latin-600-normal.woff2")
	under.color=Color(0.02,0.20,0.25,0); under.set_anchors_preset(Control.PRESET_FULL_RECT); under.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(under)
	for c in [game,menu,pausem]: c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c)
	game.mouse_filter=Control.MOUSE_FILTER_IGNORE; fade.color=Color(0.01,0.05,0.07,0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(fade)
	# jogo
	lab(hint,f6,22); hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); hint.offset_top=-104; hint.offset_bottom=-54; hint.offset_left=120; hint.offset_right=-120; hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; game.add_child(hint)
	lab(info,f6,18); info.position=Vector2(28,22); game.add_child(info); stambg.color=Color(0,0.08,0.12,0.45); stambg.position=Vector2(28,82); stambg.size=Vector2(180,5); stam.color=Color(0.98,0.80,0.36); stam.position=stambg.position; stam.size=stambg.size; game.add_child(stambg); game.add_child(stam)
	lab(fps,f4,15,Color(1,1,1,0.85)); fps.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); fps.offset_left=-420; fps.offset_right=-28; fps.offset_top=22; game.add_child(fps)
	lab(big,fb,64); big.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; big.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); big.offset_top=34; game.add_child(big); lab(bigs,f6,18); bigs.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; bigs.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); bigs.offset_top=104; game.add_child(bigs)
	lab(trk,fb,58,Color(1.0,0.87,0.48)); trk.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; trk.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); trk.offset_top=112; trk.offset_bottom=190; trk.modulate.a=0.0; game.add_child(trk)
	card.add_theme_stylebox_override("panel",box(Color(0.01,0.10,0.14,0.86),8,26)); card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); card.offset_left=28; card.offset_top=-120; card.custom_minimum_size=Vector2(330,0); var v:=VBoxContainer.new(); card.add_child(v); game.add_child(card); card.visible=false
	for k in [[fb,76],[f6,18],[f4,17]]: var l:=lab(Label.new(),k[0],k[1]); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); cl.append(l)
	# menu
	var g:=TextureRect.new(); var gr:=Gradient.new(); gr.set_color(0,Color(0.0,0.07,0.10,0.90)); gr.set_color(1,Color(0.0,0.07,0.10,0.0)); gr.add_point(0.55,Color(0.0,0.07,0.10,0.62)); var gt:=GradientTexture2D.new(); gt.gradient=gr; gt.width=256; gt.height=4; g.texture=gt; g.stretch_mode=TextureRect.STRETCH_SCALE; g.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; g.anchor_right=0.62; g.anchor_bottom=1.0; g.mouse_filter=Control.MOUSE_FILTER_IGNORE; menu.add_child(g)
	var mv:=VBoxContainer.new(); mv.position=Vector2(56,20); mv.custom_minimum_size=Vector2(500,0); mv.add_theme_constant_override("separation",5); menu.add_child(mv)
	mv.add_child(lab(Label.new(),fb,92)); mv.get_child(0).text="Swell"; (mv.get_child(0) as Label).add_theme_constant_override("line_spacing",-20)
	var sb:=lab(Label.new(),f4,19,Color(0.87,0.94,0.95)); sb.text="Havaí, costa norte. Escolha o mar e entre."; mv.add_child(sb); mv.add_child(gap(10))
	for k in OPT: mv.add_child(row(k))
	mv.add_child(gap(12)); var go:=button("Entrar",true); go.pressed.connect(func(): start.emit()); mv.add_child(go); first=go
	var q:=button("Sair do jogo",false); q.pressed.connect(func(): act.emit("sair")); mv.add_child(q)
	# pausa
	var dim:=ColorRect.new(); dim.color=Color(0,0.06,0.09,0.72); dim.set_anchors_preset(Control.PRESET_FULL_RECT); pausem.add_child(dim); var pv:=VBoxContainer.new(); pv.position=Vector2(56,60); pv.custom_minimum_size=Vector2(420,0); pv.add_theme_constant_override("separation",8); pausem.add_child(pv); var pt:=lab(Label.new(),fb,64); pt.text="Pausa"; pv.add_child(pt)
	for k in [["voltar","Continuar"],["onda","Próxima onda"],["pico","Remar no pico"],["praia","Voltar para a areia"],["menu","Menu inicial"]]: var b:=button(k[1],k[0]=="voltar"); b.pressed.connect(func(): act.emit(k[0])); pv.add_child(b); if k[0]=="voltar": pfirst=b
	var ct:=lab(Label.new(),f4,18,Color(0.90,0.96,0.97)); ct.position=Vector2(560,150); ct.text="Na onda\nA D  vira a prancha: segure para afundar a borda\nEspaço  segura para comprimir, solta para ganhar velocidade\n              no alto da onda, soltar faz voar\nW  peso na frente, acelera   ·   Shift  peso atrás, curva fechada e freio\nR  próxima onda   ·   C  câmera   ·   Mouse  olha\n\nRemando e na areia\nW rema ou anda  ·  A D vira  ·  Shift força  ·  Espaço fura a onda\nE pega a prancha\n\nControle: analógicos, A = Espaço, B = R, X = E, Y = câmera, LT = Shift"; ct.add_theme_constant_override("line_spacing",9); pausem.add_child(ct); pausem.visible=false; game.visible=false
func gap(h:int) -> Control: var c:=Control.new(); c.custom_minimum_size.y=h; return c
func button(t:String,main:bool) -> Button:
	var b:=Button.new(); b.text=t; b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font",ft); b.add_theme_font_size_override("font_size",30 if main else 22); b.add_theme_stylebox_override("normal",box(Color(0.98,0.80,0.36) if main else Color(1,1,1,0.10),5,18)); b.add_theme_stylebox_override("hover",box(Color(1.0,0.88,0.52) if main else Color(1,1,1,0.22),5,18)); b.add_theme_stylebox_override("pressed",box(Color(0.90,0.70,0.26) if main else Color(1,1,1,0.30),5,18))
	var fo:=box(Color(0,0,0,0),5,18); fo.set_border_width_all(2); fo.border_color=Color.WHITE; b.add_theme_stylebox_override("focus",fo); b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN; b.custom_minimum_size.x=230
	for c in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]: b.add_theme_color_override(c,Color(0.03,0.12,0.16) if main else Color.WHITE)
	return b
func row(k:String) -> Control:
	var h:=HBoxContainer.new(); var a:=lab(Label.new(),f4,17,Color(0.82,0.90,0.92)); a.text=OPT[k][0]; a.custom_minimum_size.x=238; h.add_child(a); var b:=button("",false); b.add_theme_font_size_override("font_size",18); b.custom_minimum_size.x=300; b.pressed.connect(func(): cyc(k,1)); b.gui_input.connect(func(e:InputEvent): 
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT: cyc(k,-1)
		elif e.is_action_pressed("ui_left"): cyc(k,-1); b.accept_event()
		elif e.is_action_pressed("ui_right"): cyc(k,1); b.accept_event())
	h.add_child(b); rows[k]=b; b.text=OPT[k][1][val[k]]; return h
func cyc(k:String,d:int) -> void: val[k]=posmod(val[k]+d,OPT[k][1].size()); rows[k].text=OPT[k][1][val[k]]; changed.emit(k,val[k])
func say(t:String,sec:=5.0) -> void: hint.text=t; hint_t=sec if t!="" else 0.0
func num(x:float,d:=1) -> String: return (("%."+str(d)+"f")%x).replace(".",",")
func result(r:Dictionary) -> void:
	cl[0].text=num(r.score,2); cl[1].text=r.msg; cl[2].text="%s s de onda  ·  %s s de tubo\nVelocidade máxima %d km/h  ·  %d m surfados"%[num(r.t),num(r.tube),int(r.top*3.6),int(r.dist)]+("" if (r.get("list",[]) as Array).is_empty() else "\n"+list(r.list)); card.visible=true; card_t=7.0
func list(L:Array) -> String:
	var c:={}
	for q in L: c[q]=int(c.get(q,0))+1
	var o:=[]
	for q in c: o.append(q if c[q]==1 else "%d× %s"%[c[q],q])
	return "  ·  ".join(o)
func trick(n:String,p:float) -> void: trk.text=n if p<=0.0 else "%s  +%s"%[n,num(p,2)]; trk_t=1.5
func tick(dt:float) -> void:
	trk_t-=dt; trk.modulate.a=clampf(trk_t*2.2,0,1); trk.pivot_offset=trk.size*0.5; trk.scale=Vector2.ONE*(1.0+0.22*Wave.ss(1.32,1.5,trk_t))
	hint_t-=dt; hint.modulate.a=move_toward(hint.modulate.a,1.0 if hint_t>0.0 else 0.0,dt*4.0); card_t-=dt; card.modulate.a=clampf(card_t*1.5,0,1); card.visible=card_t>0.0
