shader_type sky;
// ceu fotografado (HDRI): metade de cima, sol no meio da foto
uniform sampler2D ceu : filter_linear, repeat_enable; uniform vec3 sun_dir=vec3(0.5,0.4,0.5); uniform vec3 disc_dir=vec3(0.5,0.4,0.5); uniform vec3 sun_col=vec3(1.0); uniform vec3 hz=vec3(0.6,0.75,0.85); uniform float disc=1.0; uniform float az=0.0; uniform float gain=1.0; uniform float tm=0.0;
vec3 tx(vec2 p,ivec2 o){ ivec2 q=ivec2(p)+o; q.x=(q.x+4096)%2048; q.y=clamp(q.y,0,511); return min(texelFetch(ceu,q,0).rgb,vec3(9.0)); }
vec3 photo(vec3 d,bool hq){
	float u=0.5+(atan(d.x,d.z)-az)/TAU; float v=acos(clamp(d.y,0.0,1.0))/(PI*0.5);
	if(!hq) return min(textureLod(ceu,vec2(u,min(v,0.998)),0.0).rgb,vec3(9.0));
	vec2 p=vec2(fract(u)*2048.0,v*512.0)-0.5; vec2 f=fract(p); p=floor(p); // cubica: sem quadradinhos ao ampliar
	vec2 w0=f*(-0.5+f*(1.0-0.5*f)),w1=1.0+f*f*(-2.5+1.5*f),w2=f*(0.5+f*(2.0-1.5*f)),w3=f*f*(-0.5+0.5*f); vec3 c=vec3(0.0); vec4 X=vec4(w0.x,w1.x,w2.x,w3.x),Y=vec4(w0.y,w1.y,w2.y,w3.y);
	for(int j=0;j<4;j++) for(int i=0;i<4;i++) c+=tx(p,ivec2(i-1,j-1))*X[i]*Y[j];
	return max(c,vec3(0.0));
}
void sky(){
	vec3 d=EYEDIR; vec3 e=normalize(vec3(d.x,max(abs(d.y),0.002),d.z)); float a=tm*0.0006; vec3 col=photo(e,!AT_CUBEMAP_PASS)*gain;
	col=mix(col,hz,0.55*exp(-e.y*38.0));
	if(!AT_CUBEMAP_PASS){ float s=dot(d,disc_dir); col+=sun_col*disc*(16.0*smoothstep(0.99988,0.99995,s)+0.9*pow(max(s,0.0),1800.0)); }
	if(d.y<0.0) col=mix(col*0.55,vec3(0.02,0.09,0.12)*(0.25+max(sun_dir.y,0.0)),smoothstep(0.0,-0.25,d.y));
	COLOR=col;
}
