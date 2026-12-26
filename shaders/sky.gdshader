shader_type sky;
render_mode use_half_res_pass;
uniform sampler3D cloud_tex : filter_linear, repeat_enable;
uniform vec3 sun_dir=vec3(0.5,0.4,0.5);
uniform vec3 sun_col=vec3(1.0);
uniform float cover=0.45; uniform int steps_hi=40; uniform float ct=0.0; uniform float haze=0.3; uniform float night=0.0;
uniform vec3 moon_dir=vec3(0.0,-1.0,0.0); uniform float moon_phase=0.5;
vec3 air(vec3 d){
	float mu=max(d.y,0.0); float sy=clamp(sun_dir.y,-0.2,1.0);
	float day=smoothstep(-0.16,0.22,sy);
	float low=1.0-smoothstep(0.02,0.42,sy);
	vec3 zen=mix(vec3(0.012,0.02,0.05),vec3(0.045,0.155,0.47),day);
	vec3 hor=mix(vec3(0.03,0.045,0.09),vec3(0.42,0.62,0.86),day);
	float c=max(dot(d,sun_dir),0.0);
	hor=mix(hor,vec3(1.05,0.52,0.24)*day,low*day*(0.25+0.75*pow(c,3.0)));
	zen=mix(zen,vec3(0.16,0.20,0.42)*day,low*day*0.5);
	vec3 col=mix(hor,zen,pow(clamp(mu*1.05,0.0,1.0),0.42));
	col+=sun_col*(0.10*pow(c,8.0)+0.25*pow(c,64.0))*(0.4+haze);
	return mix(col,hor*0.95,haze*exp(-mu*7.0));
}
float dens(vec3 p,float lod){
	float b=textureLod(cloud_tex,p*vec3(0.00021,0.00030,0.00021)+vec3(ct*0.0004,0.0,0.0),lod).r;
	float d2=textureLod(cloud_tex,p*0.0011+vec3(ct*0.0010,0.3,0.0),lod).r;
	float h=(p.y-1100.0)/1500.0;
	float sh=smoothstep(0.0,0.10,h)*(1.0-smoothstep(0.25,1.0,h));
	float c=b*sh-(0.86-cover*0.78);
	return clamp(c*7.0-(1.0-d2)*0.85,0.0,1.0);
}
vec4 clouds(vec3 d,int steps,float jit){
	if(d.y<0.012) return vec4(0.0);
	float a=1100.0/d.y,b=min(2600.0/d.y,a+9000.0); if(a>42000.0) return vec4(0.0);
	float st=(b-a)/float(steps); float T=1.0; vec3 C=vec3(0.0);
	float mu=dot(d,sun_dir); float ph=0.55+0.9*pow(max(mu,0.0),6.0)+1.6*pow(max(mu,0.0),40.0);
	vec3 amb=air(vec3(0.0,1.0,0.0))*0.9+air(normalize(vec3(d.x,0.12,d.z)))*0.45;
	for(int i=0;i<steps;i++){
		vec3 p=d*(a+(float(i)+jit)*st); float r=dens(p,0.0);
		if(r>0.01){
			float s=0.0; for(int k=1;k<=4;k++) s+=dens(p+normalize(sun_dir+vec3(0.0,0.05,0.0))*float(k*k)*42.0,0.5)*float(k);
			float l=exp(-s*0.55)*0.85+exp(-s*0.12)*0.22;
			float powd=1.0-0.6*exp(-r*5.0);
			vec3 e=sun_col*l*ph*powd*1.25+amb*(0.45+0.4*clamp((p.y-1100.0)/1100.0,0.0,1.0));
			float o=1.0-exp(-r*st*0.011); C+=T*o*e; T*=1.0-o; if(T<0.02) break;
		}
	}
	float f=exp(-a/17000.0); return vec4(mix(air(d),C/max(1.0-T,1e-3),f),(1.0-T)*smoothstep(0.012,0.05,d.y));
}
void sky(){
	vec3 d=EYEDIR; vec3 e=vec3(d.x,abs(d.y),d.z);
	if(AT_HALF_RES_PASS){ vec4 c=clouds(d,steps_hi,0.35+0.3*fract(52.98*fract(dot(FRAGCOORD.xy,vec2(0.0671,0.00584))))); COLOR=c.rgb; ALPHA=c.a; }
	else{
		vec3 col=air(e);
		vec4 c=AT_CUBEMAP_PASS?clouds(e,14,0.5):HALF_RES_COLOR;
		if(!AT_CUBEMAP_PASS){
			float s=dot(d,sun_dir); col+=sun_col*14.0*smoothstep(0.99990,0.99996,s);
			if(night>0.01){
				vec3 g=floor(d*260.0); float r=fract(sin(dot(g,vec3(12.98,78.2,37.7)))*43758.5); vec3 q=fract(d*260.0)-0.5;
				col+=night*smoothstep(0.9975,1.0,r)*smoothstep(0.35,0.0,length(q))*1.2*smoothstep(0.0,0.2,d.y);
			}
			float ms=dot(d,moon_dir);
			if(ms>0.9996){ vec3 u=normalize(cross(vec3(0.0,1.0,0.0),moon_dir)); vec3 w=cross(moon_dir,u); vec2 q=vec2(dot(d,u),dot(d,w))/0.0125; float r2=dot(q,q); if(r2<1.0){ vec3 n=vec3(q,sqrt(1.0-r2)); float an=(moon_phase*2.0-1.0)*3.14159; vec3 l=vec3(sin(an),0.0,cos(an)); col+=vec3(0.95,0.95,0.88)*max(dot(n,l),0.0)*(0.5+1.5*night);} }
		}
		col=mix(col,c.rgb,c.a);
		if(d.y<0.0) col=mix(col*0.55,vec3(0.02,0.09,0.12)*(0.25+max(sun_dir.y,0.0)),smoothstep(0.0,-0.25,d.y));
		COLOR=col;
	}
}
