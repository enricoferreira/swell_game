shader_type particles;
render_mode keep_data;
#include "wave.gdshaderinc"
// gotas e nevoa nascem da propria onda e da prancha, em rajadas irregulares (dedos e filetes), e sofrem arrasto do ar
uniform int modo=0; uniform float s0=0.004; uniform float s1=0.012; uniform float arrasto=1.0; uniform float vento=-2.0; uniform float forca=1.0; uniform float life=1.2; uniform float espalha=1.0;
uniform vec3 pos=vec3(0.0); uniform vec3 dir=vec3(0.0,0.0,1.0); uniform vec3 vel=vec3(0.0,1.0,0.0); uniform vec3 nor=vec3(0.0,1.0,0.0); uniform float comp=0.6; uniform vec3 base=vec3(0.0);
float rn(inout uint s){ s=s*747796405u+2891336453u; uint w=((s>>((s>>28u)+4u))^s)*277803737u; return float((w>>22u)^w)/4294967295.0; }
vec3 rv(inout uint s){ float z=rn(s)*2.0-1.0,a=rn(s)*TAU,r=sqrt(1.0-z*z); return vec3(r*cos(a),z,r*sin(a)); }
float n2(vec2 p){ return textureLod(foam_tex,p,0.0).g; }
void start(){
	uint s=NUMBER*1973u+RANDOM_SEED*9277u+uint(TIME*1000.0)*26699u; rn(s); float r0=rn(s),r1=rn(s),r2=rn(s),r3=rn(s); vec3 P=vec3(0.0),V=vec3(0.0); float ok=1.0; float hs=sqrt(max(H,0.3)/2.5); vec2 a,b; float p; float sz=mix(s0,s1,pow(r3,3.0)); float cc=sqrt(9.81*2.0*max(H,0.3));
	if(modo==0){ // vento arrancando a crista
		float d=mix(-7.0,0.9,r0); float x=side_x(d); P=wave_pos(x,VTIP-0.004-0.05*r1*r1,a,p,b); float g=n2(vec2(x*0.033,TIME*0.31))*1.3+n2(vec2(x*0.21,TIME*0.9))*0.7; ok=step(1.05+0.45*r2,g*1.35)*gap_ok(d)*smoothstep(1.4,2.0,p)*(1.0-smoothstep(4.0,5.0,p)); V=vec3((r1-0.5)*1.2,(1.0+3.0*g*r2)*hs,cc*0.80-1.5*r2)+rv(s)*0.7*espalha; }
	else if(modo==1){ // o lip explode ao bater na base
		float d=mix(-6.5,-0.95,pow(r0,0.8)); float x=side_x(d); vec3 Q=wave_pos(x,VTIP,a,p,b); P=vec3(x,0.02,Q.z+(0.02+0.10*r1)*H); float g=n2(vec2(x*0.045,TIME*0.55)); float fi=n2(vec2(x*0.31+3.0,TIME*2.2)); float hit=smoothstep(2.35,2.8,p)*(1.0-smoothstep(4.2,5.2,p)); ok=step(0.30+0.55*r2,g*0.75+fi*0.55)*hit*gap_ok(d);
		float up=(1.5+6.8*g*fi*2.0)*(0.35+0.75*r1)*hs*forca; float out_=mix(-0.45,1.0,pow(r3,0.6)); V=vec3((fi-0.5)*2.6+(r2-0.5)*1.2,up,cc*0.86+out_*(1.2+3.4*g)*hs)+rv(s)*0.8*espalha; }
	else if(modo==2){ // massa de espuma que avanca
		float d=mix(-34.0,-4.6,pow(r0,0.7)); float x=side_x(d); float vv=mix(0.44,0.76,r1); P=wave_pos(x,vv,a,p,b); P.y+=0.10*H; float g=n2(vec2(x*0.05,TIME*0.5)),fi=n2(vec2(x*0.27,TIME*1.7+vv)); ok=step(0.45+0.45*r2,g*0.7+fi*0.6)*gap_ok(d)*smoothstep(3.0,3.8,p); V=vec3((fi-0.5)*3.0,(0.6+5.0*g*fi)*hs*forca*(0.4+0.8*r2),cc*(0.70+0.45*r3))+rv(s)*0.9*espalha; }
	else if(modo==3){ // franja delicada na base, por dentro
		float d=mix(-4.8,-0.8,r0); float x=side_x(d); vec3 Q=wave_pos(x,VTIP,a,p,b); P=vec3(x,0.0,Q.z-(0.01+0.05*r1)*H); float fi=n2(vec2(x*0.45,TIME*2.0)); ok=step(0.35+0.5*r2,fi*1.15)*smoothstep(2.35,2.8,p)*(1.0-smoothstep(3.8,4.6,p))*gap_ok(d); V=vec3((r3-0.5)*0.9,(0.7+3.2*fi*r1)*hs,cc*0.90-(0.4+1.2*r2)*hs)+rv(s)*0.35*espalha; }
	else if(modo==4){ // baforada
		float d=mix(-4.4,-2.6,r0); float x=side_x(d); vec3 Q=wave_pos(x,0.70,a,p,b); P=Q+vec3(0.0,(0.05+0.42*r1)*H,(0.15+0.55*r2)*H); V=vec3(side*(6.5+9.0*r3),0.3*(r1-0.4),cc*0.95)+rv(s)*1.1*espalha; }
	else if(modo==5){ // borda da prancha: leque com dedos
		float e=r0; float tt=TIME*21.0; float g=textureLod(foam_tex,vec2(e*0.10+0.3,TIME*0.9),0.0).g, fi=textureLod(foam_tex,vec2(e*0.55+TIME*1.3,TIME*2.7),0.0).g; ok=step(0.22+0.62*r2,g*0.55+fi*0.75); P=pos+dir*(e-0.35)*comp+nor*0.015; float k=(0.35+1.05*fi)*(0.45+0.70*r1); V=base+vel*k+nor*length(vel)*0.22*(g-0.35)+dir*(e-0.5)*length(vel)*0.25+rv(s)*(0.35+0.07*length(vel))*espalha; }
	else { vec3 q=rv(s); q.y=abs(q.y); float g=n2(vec2(atan(q.x,q.z)*0.11,TIME*0.8)); P=pos+q*vec3(0.5,0.1,0.5)*comp; V=base+q*vec3(2.6,5.5,2.6)*(0.3+1.3*g)*(0.4+0.8*r1)*forca+rv(s)*0.6; } // vaca e mergulho
	if(ok<0.5||P.y<-0.4){ ACTIVE=false; P=vec3(0.0,-500.0,0.0); }
	VELOCITY=V; CUSTOM=vec4(r2,0.0,sz,r1); COLOR=vec4(1.0); TRANSFORM=mat4(vec4(V,0.0),vec4(0.0,sz,0.0,0.0),vec4(0.0,0.0,1.0,0.0),vec4(P,1.0)); TRANSFORM=EMISSION_TRANSFORM*TRANSFORM;
}
void process(){
	CUSTOM.y+=DELTA/LIFETIME; vec3 P=TRANSFORM[3].xyz; float ag=CUSTOM.y*LIFETIME;
	vec3 air=vec3(0.6*sin(P.y*1.7+P.z*0.9+TIME*2.1)+0.4*sin(P.z*3.1+CUSTOM.x*2.0),0.5*sin(P.x*1.9+TIME*1.7)+0.35*sin(P.z*2.7+P.x),vento+0.6*sin(P.x*1.3+TIME*1.3));
	float k=arrasto*0.0065/max(CUSTOM.z,0.0015); VELOCITY+=(air-VELOCITY)*(1.0-exp(-k*DELTA)); VELOCITY.y-=9.81*DELTA*clamp(CUSTOM.z*140.0,0.10,1.0);
	TRANSFORM[0].xyz=VELOCITY; if(TRANSFORM[3].y<-0.06&&VELOCITY.y<0.0) ACTIVE=false;
}
