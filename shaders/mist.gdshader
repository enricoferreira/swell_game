shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
#include "wave.gdshaderinc"
// espuma e vapor que sobem onde o lip bate na base
uniform vec3 sun_dir=vec3(0.5,0.4,0.5); uniform vec3 sun_col=vec3(1.0); uniform vec3 sky_col=vec3(0.4,0.6,0.9);
varying float s01; varying float lay; varying float amt; varying vec3 wp; varying float yy;
void vertex(){
	float d=VERTEX.x, s=VERTEX.y; lay=VERTEX.z; vec2 a,b; float xx=side_x(d); float p;
	vec3 P0=wave_pos(xx,VTIP,a,p,b); float e=max(-d-0.75,0.0);
	float hit=smoothstep(2.30,2.72,p);
	// lay 0..2 = lado de dentro (baixo e delicado), 3..6 = lado de fora (explosao)
	float ins=1.0-step(2.5,lay); float k=ins>0.5?(2.0-lay)/2.0:(lay-3.0)/3.0;
	float h=ins>0.5?H*(0.13+0.30*smoothstep(0.1,2.6,e))*(1.0-0.40*k):H*(0.16+0.80*smoothstep(0.4,4.2,e))*(1.0-0.35*k);
	float zo=ins>0.5?-(0.02+0.17*k):(0.02+0.42*k*smoothstep(0.0,3.0,e)+0.06*k);
	float n=textureLod(foam_tex,vec2(P0.x*0.045+lay*0.23,t*0.11+lay*0.31),2.0).g;
	float n2=textureLod(foam_tex,vec2(P0.x*0.16+lay*0.41,t*0.33+lay*0.17),1.0).g;
	float hh=h*(0.35+0.95*n+0.55*(n2-0.4));
	vec3 P=vec3(P0.x,0.0,P0.z+zo*H); P.y=-0.03*H+s*hh; P.z+=(ins>0.5?-0.35:0.40)*s*hh+(n2-0.5)*0.10*H*s;
	s01=s; yy=s*hh; amt=gap_ok(d)*hit*smoothstep(0.05*H,0.20*H,hh)*smoothstep(0.35,1.3,e)*(1.0-smoothstep(4.6,5.6,p)); wp=P; VERTEX=P; NORMAL=vec3(0.0,0.0,1.0);
}
void fragment(){
	float o=lay*0.271; float rise=t*(1.3+0.22*lay);
	vec2 u=vec2(wp.x*0.20+o,(yy-rise)*0.24);
	u+=0.10*(texture(foam_tex,u*0.7+o).ga-0.5);
	float a=texture(foam_tex,u).g, b=texture(foam_tex,u*3.1+0.3).g, c=texture(foam_tex,u*8.0+0.1).b;
	float n=a*0.52+b*0.34+c*0.20;
	float cut=mix(0.18,0.86,pow(s01,0.75));
	float al=smoothstep(cut,cut+0.36,n+0.06)*(1.0-smoothstep(0.35,1.0,s01))*smoothstep(0.0,0.38,s01);
	float ins=1.0-step(2.5,lay);
	al*=mix(0.80,0.62,ins)*amt*smoothstep(0.25,1.6,length(CAMERA_POSITION_WORLD-wp));
	vec3 V=normalize(CAMERA_POSITION_WORLD-wp); float thr=pow(clamp(dot(-V,sun_dir)*0.5+0.5,0.0,1.0),4.0);
	ALBEDO=(sky_col*vec3(0.86,0.95,0.96)*0.86+sun_col*vec3(1.0,0.97,0.90)*(0.34+0.55*thr))*(0.50+0.85*n);
	ALPHA=clamp(al,0.0,0.95);
}
