shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D a : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D nm : hint_normal, filter_linear_mipmap; uniform float sway=0.0; uniform vec3 tint : source_color=vec3(1.0);
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float k=VERTEX.y*VERTEX.y*sway; VERTEX.x+=sin(TIME*1.7+w.x*0.7+w.z*0.4)*k; VERTEX.z+=cos(TIME*1.3+w.z*0.9)*k*0.6; }
void fragment(){ vec4 c=texture(a,UV); ALBEDO=c.rgb*tint; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=0.30; NORMAL_MAP=texture(nm,UV).rgb; NORMAL_MAP_DEPTH=0.8; ROUGHNESS=0.62; SPECULAR=0.35; BACKLIGHT=c.rgb*tint*0.45; AO=mix(0.55,1.0,smoothstep(0.0,0.35,1.0-UV.y*0.0)); }
