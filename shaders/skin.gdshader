shader_type spatial;
render_mode diffuse_burley;
uniform int kind=0; uniform sampler2D n : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color=vec3(0.58,0.40,0.29); uniform vec3 cloth : source_color=vec3(0.03,0.13,0.22); uniform vec3 cloth2 : source_color=vec3(0.90,0.36,0.16); uniform float wet=0.0; uniform float near_cut=0.0;
varying vec3 q; varying vec3 qn;
void vertex(){ q=VERTEX; qn=NORMAL; }
void fragment(){
	vec2 u=q.xy*2.1+q.z; float a=texture(n,u).g, b=texture(n,q.zy*7.3+q.x*3.0).g, c=texture(n,q.xy*23.0+q.z*9.0).b;
	if(kind==0){
		vec3 t=tone*mix(0.88,1.10,a)*mix(0.95,1.05,b); t=mix(t,t*vec3(1.10,0.86,0.82),smoothstep(0.55,0.8,b)*0.35);
		ALBEDO=t*mix(1.0,0.80,wet); ROUGHNESS=mix(0.62,0.40,wet)+0.14*(c-0.5); SPECULAR=0.38; SSS_STRENGTH=0.35;
		RIM=0.12; RIM_TINT=0.5; NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(vec3(b-0.5,c-0.5,a-0.5)*0.10,0.0)).xyz);
	} else if(kind==1){
		float s=smoothstep(0.006,0.0,abs(fract(q.y*7.0+0.10*sin(q.x*14.0+q.z*9.0))-0.5)-0.12); vec3 t=mix(cloth,cloth2,s*step(q.y,0.86)*step(0.70,q.y));
		if(q.y>0.985) t=vec3(0.85,0.84,0.80);
		ALBEDO=t*mix(1.0,0.62,wet)*(0.85+0.3*c); ROUGHNESS=mix(0.9,0.45,wet); NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(vec3(a-0.5,b-0.5,b-a)*0.5,0.0)).xyz);
	} else if(kind==2){ ALBEDO=mix(vec3(0.85),vec3(0.05,0.035,0.02),step(0.9,COLOR.r)); ROUGHNESS=0.1; }
	else { ALBEDO=vec3(0.045,0.028,0.018)*(0.6+0.8*c); ROUGHNESS=mix(0.62,0.30,wet); NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(vec3(c-0.5,b-0.5,a-0.5)*0.9,0.0)).xyz); }
}
