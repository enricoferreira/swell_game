shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
#include "wave.gdshaderinc"
uniform vec3 sun_dir=vec3(0.5,0.4,0.5); uniform vec3 sun_col=vec3(1.0); uniform vec3 sky_col=vec3(0.4,0.6,0.9);
varying vec2 q; varying float s01; varying float lay; varying float amt; varying vec3 wp; varying float ell; varying float touch;
void vertex(){
	float d=VERTEX.x, s=VERTEX.y; lay=VERTEX.z; vec2 a,b; float xx=side_x(d); float p,pb;
	vec3 P0=wave_pos(xx,VTIP+0.003*(lay-1.0),a,p,b); vec3 Pa=wave_pos(xx,VTIP-0.030,a,pb,b);
	vec3 dn=normalize(P0-Pa); float grow=smoothstep(2.02,2.85,p);
	float full=max(P0.y+0.04*H,0.0); float L=mix(0.10*H,full,grow*grow); L=min(L,full+0.05*H);
	float up=0.20*H*smoothstep(2.0,2.4,p);                     // sobe um pouco sobre a lamina, para nao haver linha de emenda
	float e=mix(-up,L,s); ell=e;
	vec3 P=P0;
	if(e<0.0){ float kv=0.15*(-e/H); float vq=lay<0.5?VTIP+kv:VTIP-kv; P=wave_pos(xx,vq,a,pb,b); P+=(lay<0.5?vec3(0.0,-0.012,-0.018):vec3(0.0,0.012,0.014)*lay)*H; }
	if(e>0.0){ float k=e/max(H,0.1); vec3 dv=normalize(mix(dn,vec3(0.0,-1.0,0.0),clamp(k*3.0,0.0,0.85))); P=P0+dv*e/max(-dv.y,0.45)*0.9; P.y=P0.y-e; }
	float w=(n1(P.x*0.9+lay*7.0+t*0.8)-0.5)*0.10*H*max(e,0.0)/H*3.0;
	P.z+=e>0.0?(lay-1.0)*0.030*H*clamp(e/(0.1*H),0.0,1.0)+w:0.0; 
	amt=gap_ok(d)*smoothstep(2.0,2.35,p)*(1.0-smoothstep(3.9,4.7,p)); touch=smoothstep(0.55,0.95,grow); s01=s; q=vec2(P.x,0.0); wp=P; VERTEX=P;
	NORMAL=vec3(0.0,0.0,1.0);
}
void fragment(){
	float fall=ell-t*(8.4+0.9*lay); float k=clamp(ell/(0.36*H),0.0,1.0); float o=lay*0.37;
	float a=texture(foam_tex,vec2(q.x*0.10+o,fall*0.020)).g;             // cortinas largas
	float b=texture(foam_tex,vec2(q.x*0.47+o,fall*0.045)).g;             // fios
	float c=texture(foam_tex,vec2(q.x*0.95+o,fall*0.30)).b;              // gotas
	float body=a*0.45+b*0.65; float th=mix(0.40,0.66,k)+0.06*lay+0.10*(1.0-touch);
	float dens=smoothstep(th,th+0.42,body+0.05);
	dens*=mix(1.0,0.45+0.9*c,smoothstep(0.25,0.9,k));
	float base=smoothstep(0.55,1.0,k)*0.42*smoothstep(0.25,0.75,b*0.6+a*0.5); // nevoa ao tocar a agua
	float top=smoothstep(0.0,0.42,s01); float end=mix(1.0-smoothstep(0.30,0.98,s01+0.35*(b-0.5)),1.0,touch); 
	vec3 V=normalize(CAMERA_POSITION_WORLD-wp); float thr=pow(clamp(dot(-V,sun_dir)*0.5+0.5,0.0,1.0),4.0);
	float al=clamp((dens*0.62+base)*top*end*amt*mix(0.6,1.0,touch),0.0,0.88);
	if(CAMERA_POSITION_WORLD.z<wp.z&&lay>0.5) al*=smoothstep(0.0,0.16*H,ell);
	al*=smoothstep(0.15,0.9,length(CAMERA_POSITION_WORLD-wp));
	vec3 thin=mix(vec3(0.42,0.78,0.80),vec3(1.0),smoothstep(0.15,0.8,dens));
	ALBEDO=(sky_col*vec3(0.80,0.92,0.94)*0.72+sun_col*vec3(1.0,0.98,0.92)*(0.24+0.62*thr))*(0.66+0.50*b)*thin;
	ALPHA=al;
}
