shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; float h=max(VERTEX.y-6.0,0.0); float g=sin(TIME*0.9+w.x*0.05)*0.5+0.5; float r=length(VERTEX.xz)*0.02+UV.x*0.05; VERTEX.x+=(sin(TIME*1.6+UV.y*5.0+w.x)*r+0.05*h*0.12*g); VERTEX.y+=sin(TIME*2.3+UV.y*7.0+VERTEX.x*0.8)*r*0.9; VERTEX.z+=cos(TIME*1.4+UV.y*4.0+w.z)*r*0.7; }
void fragment(){ float st=0.88+0.12*sin(UV.x*70.0+UV.y*300.0); vec3 c=COLOR.rgb*st; ALBEDO=c; ROUGHNESS=0.42; SPECULAR=0.45; BACKLIGHT=c*vec3(0.75,0.85,0.30); AO=mix(0.6,1.0,UV.x); }
