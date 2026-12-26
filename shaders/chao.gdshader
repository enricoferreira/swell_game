shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D n : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec3 hz : source_color=vec3(0.62,0.75,0.88);
uniform sampler2D s1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D s1n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D s2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D s2n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gr : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rk : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rkn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 w; varying vec3 wn;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; }
vec3 lum1(vec3 c,vec3 m){ return c/m; }
void fragment(){
	mat2 R=mat2(vec2(0.8,0.6),vec2(-0.6,0.8)); vec2 r1=R*w.xz; float dd=length(CAMERA_POSITION_WORLD-w); float nr=exp(-dd/22.0);
	float a=texture(n,w.xz*0.00087).g,b=texture(n,r1*0.0113).g*0.6+texture(n,w.xz*0.0047).g*0.4,c=texture(n,r1*0.071).g*0.5+texture(n,w.zx*0.0293).g*0.5;
	// areia: foto de perto + foto aerea, giradas para nao repetir
	vec3 A=texture(s1,w.xz*0.55).rgb/vec3(0.382,0.308,0.162); vec3 A2=texture(s1,r1*0.171).rgb/vec3(0.382,0.308,0.162); vec3 B=texture(s2,r1*0.083).rgb/vec3(0.283,0.238,0.195); vec3 B2=texture(s2,w.xz*0.021).rgb/vec3(0.283,0.238,0.195);
	vec3 det=mix(mix(B,B2,0.45),A*mix(vec3(1.0),A2,0.5),0.35+0.45*nr); det=mix(vec3(dot(det,vec3(0.333))),det,0.45); vec3 sand=mix(vec3(0.50,0.40,0.27),vec3(0.62,0.52,0.375),clamp(b*0.7+a*0.5,0.0,1.0))*mix(vec3(1.0),det,0.85);
	float wet=1.0-smoothstep(0.10,0.75,w.y+0.35*(b-0.5)); sand*=mix(vec3(1.0),vec3(0.46,0.45,0.46),wet);
	vec3 G=texture(gr,w.xz*0.11).rgb*0.6+texture(gr,r1*0.031).rgb*0.4; float gl=dot(G,vec3(0.3,0.6,0.1)); vec3 low=mix(G*vec3(0.55,0.80,0.75),vec3(0.13,0.105,0.06)*(0.6+2.0*gl),0.35);
	vec3 can=vec3(0.030,0.062,0.018)*(0.45+7.0*gl*(0.5+c))*mix(0.42,1.0,smoothstep(700.0,1700.0,dd)); can=mix(can,can*vec3(1.7,1.35,1.0),smoothstep(0.45,0.8,a)); vec3 veg=mix(low,can,smoothstep(8.0,20.0,w.y)*0.0+smoothstep(50.0,160.0,dd));
	vec3 bl=pow(abs(wn),vec3(4.0)); bl/=bl.x+bl.y+bl.z; vec3 rock=(texture(rk,w.zy*0.045).rgb*bl.x+texture(rk,w.xz*0.045).rgb*bl.y+texture(rk,w.xy*0.045).rgb*bl.z)*vec3(0.95,0.85,1.05);
	float sl=1.0-wn.y; vec3 land=mix(veg,rock,smoothstep(0.44,0.62,sl+0.22*(c-0.5)));
	float g=smoothstep(3.1,4.7,w.y+2.6*(b-0.5)+1.2*(c-0.5)); vec3 col=mix(sand,land,g); float f=1.0-exp(-dd/8500.0);
	vec3 n1=texture(s1n,w.xz*0.55).rgb*2.0-1.0,n2=texture(s2n,r1*0.083).rgb*2.0-1.0; n2.xy=n2.xy*R; vec2 bump=(n1.xy*0.55*nr+n2.xy*0.75)*(1.0-0.75*wet)*(1.0-g)+(texture(rkn,w.xz*0.09).xy*2.0-1.0)*g*0.7;
	vec3 nn=normalize(wn+vec3(bump.x,0.0,-bump.y)+vec3(b-0.5,0.0,c-0.5)*g*0.7);
	ALBEDO=mix(col,vec3(0.0),f); EMISSION=hz*f*0.62; ROUGHNESS=mix(0.93,0.17,wet*(1.0-g)); SPECULAR=mix(0.25,0.5,wet)*(1.0-f); NORMAL=normalize((VIEW_MATRIX*vec4(nn,0.0)).xyz);
}
