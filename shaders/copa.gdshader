shader_type spatial;
render_mode cull_disabled, diffuse_burley, shadows_disabled;
// arvores distantes (impostores): cada arvore foi fotografada de 8 angulos; aqui entram as duas fotos mais proximas da posicao da camera
uniform sampler2D a : source_color, filter_linear_mipmap, repeat_disable; uniform vec3 hz : source_color=vec3(0.62,0.75,0.88); uniform float cut=0.0; varying float seed; varying vec3 nn; varying float far_k; varying float hgt; varying float cell; varying float va;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; vec2 t=normalize(CAMERA_POSITION_WORLD.xz-o.xz+vec2(0.001)); vec3 r=vec3(t.y,0.0,-t.x); vec3 f=vec3(t.x,0.0,t.y); cell=INSTANCE_CUSTOM.x; seed=INSTANCE_CUSTOM.y; float s=INSTANCE_CUSTOM.z; float asp=cell<4.5?0.625:1.0; va=fract((atan(t.x,t.y)-INSTANCE_CUSTOM.w)/TAU)*8.0;
	float sw=sin(TIME*0.8+o.x*0.06+o.z*0.04)*0.012*UV.y; vec2 q=vec2(UV.x-0.5+sw,1.0-UV.y); vec3 w=o+r*q.x*s+vec3(0.0,q.y*s*asp,0.0);
	nn=normalize(r*(UV.x-0.5)*2.2+vec3(0.0,0.30+(cell<4.5?1.5*(q.y-0.35):1.3*(q.y-0.6)),0.0)+f*0.75); hgt=q.y; far_k=length(CAMERA_POSITION_WORLD-w); VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
	float c=floor(cell+0.5); vec2 u=clamp(UV,0.006,0.994); vec2 sz=c<4.5?vec2(0.125,200.0/1960.0):vec2(0.125,320.0/1960.0); float y0=c<4.5?c*200.0/1960.0:(1000.0+(c-5.0)*320.0)/1960.0;
	float i0=floor(va), m=smoothstep(0.30,0.70,va-i0); vec2 gx=dFdx(UV)*sz, gy=dFdy(UV)*sz; vec4 k0=textureGrad(a,vec2((mod(i0,8.0)+u.x)*0.125,y0+u.y*sz.y),gx,gy), k1=textureGrad(a,vec2((mod(i0+1.0,8.0)+u.x)*0.125,y0+u.y*sz.y),gx,gy);
	vec4 k=vec4((k0.rgb*k0.a*(1.0-m)+k1.rgb*k1.a*m)/max(k0.a*(1.0-m)+k1.a*m,0.001),mix(k0.a,k1.a,m)); float lod=max(0.5*log2(max(dot(gx*2560.0,gx*2560.0),dot(gy*1960.0,gy*1960.0))),0.0); if(k.a*(1.0+lod*0.30)<0.42) discard;
	vec3 g=k.rgb*mix(vec3(0.72,0.80,0.70),vec3(1.22,1.10,0.92),seed); g*=c<4.5?mix(0.50,2.0,smoothstep(0.12,0.85,hgt)):1.25; float f=1.0-exp(-far_k/8500.0);
	ALBEDO=mix(g*1.15,vec3(0.0),f); EMISSION=hz*f*0.62; NORMAL=normalize((VIEW_MATRIX*vec4(nn,0.0)).xyz); ROUGHNESS=0.75; SPECULAR=0.15; BACKLIGHT=g*0.30*(1.0-f);
}
