shader_type spatial;
render_mode diffuse_burley;
uniform int kind=0; uniform sampler2D n : filter_linear_mipmap, repeat_enable; uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nm : hint_normal, filter_linear_mipmap_anisotropic; uniform float face=0.0;
uniform vec3 cloth : source_color=vec3(0.05,0.20,0.30); uniform vec3 cloth2 : source_color=vec3(0.90,0.42,0.18); uniform float wet=0.0; uniform float near_cut=0.0;
varying vec3 q;
void vertex(){ q=VERTEX; }
void fragment(){
	if(kind==0){
		vec3 c=texture(a,UV).rgb; float g=texture(n,q.xy*3.1+q.z*2.0).g, d=texture(n,q.zy*9.0+q.x*5.0).b; vec2 dn=texture(nm,UV).xy;
		ALBEDO=c*mix(1.0,0.86,wet)*(0.95+0.10*g); float dr=smoothstep(0.62,0.80,d)*wet; ROUGHNESS=mix(mix(0.56,0.62,g),mix(0.38,0.50,g),wet)-0.16*dr; SPECULAR=mix(0.40,0.30,wet); SSS_STRENGTH=0.30;
		vec3 t=vec3(dn+vec2(dFdx(d),-dFdy(d))*0.0+(vec2(g,d)-0.5)*0.03,1.0); NORMAL_MAP=t; NORMAL_MAP_DEPTH=0.55; BACKLIGHT=vec3(0.10,0.025,0.012);
	} else if(kind==1){
		float w=texture(n,q.xy*2.3+q.z*1.7).g, f=texture(n,q.zy*1.1+vec2(q.x*0.9,0.3)).g; vec2 wv=sin(vec2(UV.x*900.0,UV.y*900.0)); float far=clamp(1.0-length(VERTEX)*0.25,0.0,1.0);
		vec3 t=cloth; float y=q.y; t=mix(t,cloth2,smoothstep(0.0015,0.0,abs(y-0.700)-0.011)); t=mix(t,vec3(0.86,0.83,0.75),smoothstep(0.0015,0.0,abs(y-0.676)-0.005)); t=mix(t,t*1.6+0.01,smoothstep(0.55,0.70,f)*step(y,0.965)*0.35); if(y>0.968) t=cloth*0.55;
		ALBEDO=t*mix(1.0,0.60,wet)*(0.86+0.28*w)*(1.0+0.10*(wv.x*wv.y)*far); ROUGHNESS=mix(0.88,0.50,wet); SPECULAR=0.3; NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4((vec3(w,f,w*f*2.0)-0.5)*0.35,0.0)).xyz); RIM=0.15; RIM_TINT=0.8;
	} else { ALBEDO=texture(a,UV).rgb*0.9; ROUGHNESS=0.06; SPECULAR=0.6; }
}
