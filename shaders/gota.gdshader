shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, skip_vertex_transform;
// cada gota e um risco curto na direcao em que voa; nunca some por ser menor que um pixel, so fica mais transparente
uniform vec3 sun_dir=vec3(0.5,0.4,0.5); uniform vec3 sun_col=vec3(1.0); uniform vec3 sky_col=vec3(0.4,0.6,0.9); uniform float obt=0.0075; uniform vec3 base=vec3(0.0); uniform float op=0.9;
varying float al; varying vec3 col; varying vec2 q; varying float asp;
void vertex(){
	vec3 C=MODEL_MATRIX[3].xyz; vec3 V=MODEL_MATRIX[0].xyz-base; float sz=length(MODEL_MATRIX[1].xyz); float dist=length(C-CAMERA_POSITION_WORLD); vec3 c=(VIEW_MATRIX*vec4(C,1.0)).xyz; vec3 v=(VIEW_MATRIX*vec4(V*obt,0.0)).xyz;
	float px=2.0*dist/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y); float w=max(sz*0.55,px*0.60); vec2 d=v.xy; float L=length(d); vec2 dn=L>1e-5?d/L:vec2(1.0,0.0); float hl=0.5*L+w; vec2 o=dn*VERTEX.x*2.0*hl+vec2(-dn.y,dn.x)*VERTEX.y*2.0*w;
	float life=INSTANCE_CUSTOM.y; al=op*min(1.0,(sz*sz*0.5+sz*L*0.30)/(w*w)*1.15)*smoothstep(0.0,0.05,life)*(1.0-smoothstep(0.70,1.0,life))*smoothstep(0.35,1.5,dist); al=clamp(al,0.0,1.0);
	vec3 vd=normalize(C-CAMERA_POSITION_WORLD); float f=max(dot(vd,sun_dir),0.0); col=sky_col*vec3(0.86,0.97,1.0)*0.95+sun_col*(0.42+2.6*pow(f,10.0)+0.8*INSTANCE_CUSTOM.x*INSTANCE_CUSTOM.x); col*=0.62+0.5*INSTANCE_CUSTOM.w; al*=0.45+0.55*INSTANCE_CUSTOM.x; q=VERTEX.xy*2.0; asp=hl/w; VERTEX=c+vec3(o,0.0); NORMAL=vec3(0.0,0.0,1.0);
}
void fragment(){ vec2 e=vec2(max(abs(q.x)*asp-(asp-1.0),0.0),q.y); float r=length(e); ALBEDO=col; ALPHA=al*(1.0-smoothstep(0.10,1.0,r)); }
