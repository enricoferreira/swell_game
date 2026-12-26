// Geometria da onda, comum a todos os passes
uniform sampler2D prof : filter_nearest, repeat_disable;
uniform sampler2DArray sea : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float H = 2.6;           // altura da face (m), ja com o fundo
uniform float p1 = 0.0;          // frente de quebra que corre para +x (esquerdas)
uniform float p2 = 0.0;          // frente que corre para -x (direitas)
uniform float pcap = 0.0;        // quanto a onda ja quebrou no pico (0..6)
uniform float crest_z = 0.0;
uniform float zb = -50.0;        // limites da faixa de mar desta onda
uniform float zf = 50.0;
uniform float cx = 0.0;          // centro da malha
uniform float sheet = 0.0;       // 1 = mar aberto, sem onda propria
uniform float lambda = 95.0;
uniform float chop = 0.25;
uniform float t = 0.0;
uniform float side = 1.0;        // lado do veu/nevoa
const float VTIP = 0.5197;
const float V0 = -7.0; const float V1 = 4.0;

float h11(float x){ float h=fract(x*0.1031); h*=h+33.33; h*=h+h; return fract(h); }
float n1(float x){ float i=floor(x), f=fract(x); f=f*f*(3.0-2.0*f); return mix(h11(i),h11(i+1.0),f); }

float phase_of(float d){
	if(d>=0.0) return 2.0*exp(-d/2.3);
	float e=-d;
	return 2.0+(1.0-exp(-0.95*e))+smoothstep(3.4,7.0,e)+smoothstep(6.5,12.0,e)+smoothstep(12.0,55.0,e);
}
float sq(float x){ return x*x; }
float crest_amp(float d){ return mix(0.42,1.0,exp(-sq(d/22.0))); }
float crest_bend(float d){ return -1.1*(1.0-exp(-sq(d/9.0)))-0.02*abs(d); }
vec4 prof_at(float v,float p){
	ivec2 s=textureSize(prof,0);
	vec2 q=vec2(clamp(v,0.0,1.0)*float(s.x-1), clamp(p/6.0,0.0,1.0)*float(s.y-1));
	ivec2 i=ivec2(floor(q)); vec2 f=q-vec2(i); ivec2 j=min(i+1,s-1);
	return mix(mix(texelFetch(prof,i,0),texelFetch(prof,ivec2(j.x,i.y),0),f.x),
	           mix(texelFetch(prof,ivec2(i.x,j.y),0),texelFetch(prof,j,0),f.x),f.y);
}
vec4 sea_at(vec2 m,float scale,float speed){
	float fr=mod(t*speed/6.4*32.0,32.0); float a=floor(fr);
	return mix(texture(sea,vec3(m/scale,a)),texture(sea,vec3(m/scale,mod(a+1.0,32.0))),fr-a);
}
vec4 sea_lod(vec2 m,float scale,float l){
	float fr=mod(t/6.4*32.0,32.0); float a=floor(fr);
	return mix(textureLod(sea,vec3(m/scale,a),l),textureLod(sea,vec3(m/scale,mod(a+1.0,32.0)),l),fr-a);
}
float dcoord(float x){ return max(x-p1,p2-x)/max(H,0.2); }
float phase_x(float x){ float d=dcoord(x); return min(phase_of(d+0.26*(n1(x/2.9+200.0)-0.5)*(1.0-smoothstep(-1.0,3.0,d))),pcap); }
float side_x(float d){ return side>0.0?p1+d*H:p2-d*H; }
float gap_ok(float d){ return smoothstep(-0.3,0.4,d+(p1-p2)/(2.0*max(H,0.2))); }
// x: mundo, v: secao (0..1 nucleo; <0 atras; >1 frente). mat = coordenada material da agua
vec3 wave_pos(float x,float v,out vec2 mat,out float p,out vec2 th){
	if(sheet>0.5){
		float z=zb-4200.0*pow(-v,3.2); float k=(z-crest_z)/lambda; float c=0.5+0.5*cos(6.28318*k+0.4*sin(x*0.009));
		float y=c*c*c*0.42*H*smoothstep(0.0,-0.8*lambda,z-zb)*exp((z-zb)/1500.0); p=0.0; th=vec2(6.0,20.0); mat=vec2(x,z); return vec3(x,y,z);
	}
	p=phase_x(x); float d=dcoord(x); float a=crest_amp(d);
	vec4 s=prof_at(v,p); float b=crest_bend(d);
	float z=s.x, y=s.y*a, arc=s.w;
	float bb=b*exp(-sq(max(abs(z)-2.0,0.0)/14.0));
	float wz=crest_z+(z+bb)*H; float extra=arc-(V1-z);
	mat=vec2(x,wz-extra*H);
	if(v<0.0){ wz=mix(wz,zb,-v); mat.y=wz-extra*H*(1.0+v); y*=1.0+v; }
	if(v>1.0){ wz=mix(wz,zf,v-1.0); mat.y=wz; y*=2.0-v; }
	float yy=y*H;
	yy+=smoothstep(-26.0,-1.0,wz)*(0.10+0.16*sin(t*0.52+x*0.013+1.3*n1(x*0.03)));      // lambida na areia
	float ed=exp(-sq((v-VTIP)/0.020))*smoothstep(1.9,2.4,p)*(1.0-smoothstep(3.6,4.2,p));
	if(ed>0.001) yy-=ed*H*(0.050*n1(x*1.15)+0.018*n1(x*2.6+t*0.5)-0.02);
	th=vec2(s.z,arc);
	return vec3(x,yy,wz);
}
