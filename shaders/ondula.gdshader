shader_type canvas_item;
render_mode unshaded, blend_disabled;
// agua viva em volta da prancha: equacao da onda + espuma que e empurrada, estica e some. R altura, G velocidade, B espuma, A turbulencia
uniform sampler2D prev : filter_linear, repeat_disable; uniform sampler2D esp : filter_linear_mipmap, repeat_enable;
uniform vec2 shift=vec2(0.0); uniform float size=20.0; uniform float dt=0.008; uniform float t=0.0; uniform vec2 ctr=vec2(0.0);
uniform vec4 bpos=vec4(0.0,0.0,1.0,0.0); uniform vec4 bpo=vec4(0.0,0.0,1.0,0.0); uniform vec4 hull=vec4(0.9,0.24,0.0,0.0); // posicao agora e antes; meia medida, forca, borda(-1..1)
uniform float speed=0.0; uniform vec4 blob=vec4(0.0); // respingo: posicao, raio, forca
float sq(float x){ return x*x; }
void fragment(){
	vec2 px=TEXTURE_PIXEL_SIZE; vec2 uv=UV+shift; vec4 c=texture(prev,uv); float dx=size*px.x;
	float l=texture(prev,uv-vec2(px.x,0.0)).r,r=texture(prev,uv+vec2(px.x,0.0)).r,u=texture(prev,uv-vec2(0.0,px.y)).r,d=texture(prev,uv+vec2(0.0,px.y)).r;
	float dg=texture(prev,uv+px).r+texture(prev,uv-px).r+texture(prev,uv+vec2(px.x,-px.y)).r+texture(prev,uv+vec2(-px.x,px.y)).r;
	float lap=((l+r+u+d)*0.6667+dg*0.1667-c.r*3.3333)/(dx*dx); vec2 gr=vec2(r-l,d-u)/(2.0*dx);
	float v=c.g+dt*(2.1*lap-5.0*c.r); v*=exp(-dt*0.75); float h=c.r+v*dt; h=mix(h,(l+r+u+d)*0.25,0.012);
	vec2 m=ctr+(UV-0.5)*size;
	// espuma: arrastada pela agua agitada
	float e=0.35/size; vec2 q=m*0.05+vec2(t*0.021,-t*0.017); float n0=texture(esp,q).a,nx=texture(esp,q+vec2(0.012,0.0)).a,ny=texture(esp,q+vec2(0.0,0.012)).a; float a0=texture(esp,m*0.31-vec2(t*0.05)).g,ax=texture(esp,(m+vec2(0.05,0.0))*0.31-vec2(t*0.05)).g,ay=texture(esp,(m+vec2(0.0,0.05))*0.31-vec2(t*0.05)).g;
	vec2 fl=vec2(ny-n0,-(nx-n0))*(0.8+5.0*c.a)+vec2(ay-a0,-(ax-a0))*(0.2+3.2*c.a)-gr*2.2;
	vec2 b=uv-fl*dt/size; float foam=texture(prev,b).b; float tb=texture(prev,b).a;
	foam*=exp(-dt*(0.30+0.55*(1.0-smoothstep(0.0,0.8,foam)))); tb*=exp(-dt*0.95);
	if(hull.z>0.0){ // casco: empurra a agua para baixo e para os lados, no caminho todo entre um passo e outro
		vec2 dn=normalize(bpos.zw); vec2 mv=bpos.xy-bpo.xy; float L2=max(dot(mv,mv),1e-6); float k=clamp(dot(m-bpo.xy,mv)/L2,0.0,1.0); vec2 o=m-bpo.xy-mv*k; vec2 g=vec2(dot(o,dn),dot(o,vec2(-dn.y,dn.x))); float al=g.x/hull.x; float hw=hull.y*sqrt(max(1.0-sq(al*0.97),0.0));
		float rl=clamp(g.y/max(hw,0.02),-1.0,1.0)*hull.w; float inn=(1.0-smoothstep(hw*0.72,hw*1.02+0.015,abs(g.y)))*(1.0-smoothstep(0.90,1.02,abs(al)));
		float dep=hull.z*(0.028+0.012*min(speed,9.0)*0.35+0.085*max(rl,0.0))*(0.55+0.75*smoothstep(0.75,-0.7,al)); h=mix(h,-dep,inn*0.45); v*=1.0-inn*0.5;
		float od=abs(g.y)-hw; float rim=exp(-sq((od-0.055)/0.055))*(1.0-smoothstep(0.85,1.05,abs(al))); float eng=0.35+1.9*max(sign(g.y)*hull.w,0.0); v+=rim*hull.z*eng*min(speed,11.0)*dt*4.2*smoothstep(0.7,-0.5,al);
		float ns=0.35+1.3*texture(esp,m*0.6+vec2(t*0.4,0.0)).g; float sp=smoothstep(1.0,8.0,speed); foam+=dt*hull.z*ns*(rim*(1.4+16.0*sp*eng*smoothstep(0.45,-0.6,al))+inn*9.0*sp*smoothstep(-0.35,-0.95,al)); tb+=dt*hull.z*sp*(rim*eng*7.0+inn*5.0)*smoothstep(0.2,-0.9,al);
	}
	if(blob.w>0.0){ float g=exp(-dot(m-blob.xy,m-blob.xy)/sq(blob.z)); float ns=texture(esp,m*0.22+t*0.1).g; v+=g*blob.w*dt*(ns-0.45)*26.0; foam+=dt*g*blob.w*5.0*ns; tb+=dt*g*blob.w*5.0; }
	vec2 bd=min(UV,1.0-UV); float edge=smoothstep(0.0,0.05,min(bd.x,bd.y)); if(uv.x<0.0||uv.y<0.0||uv.x>1.0||uv.y>1.0) edge=0.0;
	h=clamp(h,-0.28,0.28); v=clamp(v,-3.0,3.0); COLOR=vec4(h*edge,v*edge,clamp(foam,0.0,1.5)*edge,clamp(tb,0.0,1.5)*edge);
}
