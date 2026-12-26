shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// cabelo, sobrancelhas e cilios
uniform int kind=0; uniform float face=0.0; uniform sampler2D n : filter_linear_mipmap, repeat_enable; uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nm : hint_normal, filter_linear_mipmap; uniform float wet=0.0; uniform float near_cut=0.0;
void fragment(){ vec4 c=texture(a,UV); float s=texture(n,UV*vec2(9.0,2.0)).b; ALBEDO=c.rgb*mix(1.0,0.45,wet)*(0.75+0.5*s); ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=kind==0?0.32:0.22; ROUGHNESS=mix(0.55,0.28,wet); SPECULAR=0.45; if(kind==0){ NORMAL_MAP=texture(nm,UV).rgb; NORMAL_MAP_DEPTH=1.2; } }
