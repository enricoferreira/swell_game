shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, skip_vertex_transform;
// respingo simulado: 8 filmes de 36 quadros, escolhidos ao acaso, com luz propria
uniform sampler2DArray filme : filter_linear_mipmap, repeat_disable; uniform sampler2D prof_t : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_dir=vec3(0.5,0.4,0.5); uniform vec3 sun_col=vec3(1.0); uniform vec3 sky_col=vec3(0.4,0.6,0.9); uniform float tam=1.4; uniform float op=0.8; uniform int de=0; uniform int qt=4; uniform float gira=0.4; uniform float solta=0.4; uniform float t0=0.0; uniform vec3 base=vec3(0.0);
varying vec2 q; varying float fr; varying float cam; varying float al; varying vec3 lt; varying vec3 lb;
void vertex(){
	vec3 C=MODEL_MATRIX[3].xyz; vec3 V=MODEL_MATRIX[0].xyz-base; float r=INSTANCE_CUSTOM.x, life=clamp(INSTANCE_CUSTOM.y,0.0,1.0); float r2=fract(r*7.31+INSTANCE_CUSTOM.w*3.7); float s=tam*(0.55+0.95*r2)*(0.75+0.55*sqrt(life)); vec3 c=(VIEW_MATRIX*vec4(C,1.0)).xyz; vec2 v=(VIEW_MATRIX*vec4(V,0.0)).xy;
	float a=(r-0.5)*2.0*gira+atan(-v.x,max(abs(v.y),0.6))*0.35*step(float(de),5.0); float fl=fract(r*13.7)<0.5?-1.0:1.0; vec2 p=vec2(VERTEX.x*(0.85+0.4*r2),VERTEX.y+0.36); p=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p*s; q=vec2(UV.x*fl+(fl<0.0?1.0:0.0),UV.y); fr=min(t0+life*(1.0-t0),0.999)*35.0; cam=float(de)+floor(fract(r*5.37)*float(qt)); float dist=length(C-CAMERA_POSITION_WORLD); al=op*smoothstep(0.25,1.3,dist)*smoothstep(0.0,0.04,life);
	vec3 vd=normalize(C-CAMERA_POSITION_WORLD); float f=max(dot(vd,sun_dir),0.0); lt=sun_col*(0.62+1.5*pow(f,6.0)); lb=sky_col*vec3(0.90,0.98,1.0); VERTEX=c+vec3(p,0.0); NORMAL=vec3(0.0,0.0,1.0);
}
vec2 qd(float k){ return (vec2(mod(k,6.0),floor(k/6.0))+clamp(q,0.01,0.99))/6.0; }
void fragment(){
	float k=floor(fr); vec4 A=texture(filme,vec3(qd(k),cam)),B=texture(filme,vec3(qd(min(k+1.0,35.0)),cam)); vec4 c=mix(A,B,fr-k); float z=texture(prof_t,SCREEN_UV).r; vec4 w=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0); float dz=-w.z/w.w+VERTEX.z;
	ALBEDO=lb*(0.62+0.42*c.g)+lt*c.g*c.g; ALPHA=c.r*al*clamp(dz/solta,0.0,1.0);
}
