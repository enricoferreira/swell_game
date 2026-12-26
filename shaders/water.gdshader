shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "wave.gdshaderinc"
uniform vec3 sun_dir=vec3(0.5,0.4,0.5);
uniform vec3 sun_col=vec3(1.0);
uniform vec3 sky_col=vec3(0.4,0.6,0.9);
uniform vec3 deep_col : source_color = vec3(0.0,0.17,0.27);
uniform vec3 glow_col : source_color = vec3(0.09,0.62,0.63);
uniform vec3 sand_col : source_color=vec3(0.72,0.62,0.45);
varying vec2 m; varying float ph; varying float vv; varying float dd; varying float thick; varying float white; varying vec3 wp; varying vec3 T; varying vec3 B; varying float arcm;
uniform vec4 wtrail[24]; uniform float wake_w=0.22; uniform vec4 bpos=vec4(0.0); uniform vec4 bs=vec4(0.0); // prancha: centro e direcao / meia medida e forca
   // x, material z, instante, forca
float whitewater(float d,float v,float p){
	float w=smoothstep(3.25,4.3,p)*smoothstep(0.30,0.42,v)*(1.0-smoothstep(0.965,1.0,v));
	return w*(1.0-0.45*smoothstep(5.0,6.0,p));
}
void vertex(){
	float x=VERTEX.x+cx, v=VERTEX.z; vec2 mm,m2; float p,q2; vec2 th,tq;
	vec3 P=wave_pos(x,v,mm,p,th); float d=dcoord(x); if(sheet>0.5) d=60.0;
	float far=length(P-CAMERA_POSITION_WORLD);
	float ex=clamp(far*0.004,0.10,6.0), ev=(v<0.0||v>1.0)?0.012:0.006;
	vec3 Pu=wave_pos(x+ex,v,m2,q2,tq), Pd=wave_pos(x-ex,v,m2,q2,tq);
	vec3 Pv=wave_pos(x,v+(sheet>0.5?min(ev,-v):ev),m2,q2,tq), Pw=wave_pos(x,v-ev,m2,q2,tq);
	vec3 tx=normalize(Pu-Pd); vec3 tv=normalize(Pv-Pw+vec3(0.0,0.0,1e-5));
	vec3 N=normalize(cross(tv,tx));
	if(v<0.0||v>1.0) N*=sign(N.y+1e-5);
	T=tx; B=tv;
	white=whitewater(d,v,p);
	float sheltered=mix(1.0,0.22,smoothstep(-2.0,0.0,-abs(P.z-crest_z)/H+2.0)*step(0.0,v)*step(v,1.0));
	vec4 s1=sea_lod(mm,24.0,1.0+log2(1.0+far/60.0));
	float sh=(s1.b-0.5)*8.0*0.25*chop*sheltered*smoothstep(0.0,-22.0,P.z);
	P+=N*sh*exp(-far/900.0);
	// massa de espuma: relevo turbulento
	vec2 q=mm*vec2(0.085,0.085);
	float b1=textureLod(foam_tex,q+vec2(t*0.05,-t*0.16),1.0).g, b2=textureLod(foam_tex,q*2.7+vec2(-t*0.13,-t*0.3),1.0).g, b3=textureLod(foam_tex,q*0.31+vec2(0.0,-t*0.05),2.0).g;
	float bump=(b3*0.9+b1*0.75+b2*0.35-0.85);
	P+=(N*0.55+vec3(0.0,0.5,0.25))*bump*H*0.42*white;
	VERTEX=P; NORMAL=N; m=mm; ph=p; vv=v; dd=d; thick=th.x*H; arcm=th.y*H; wp=P;
}
void fragment(){
	vec3 N=normalize(cross(B,T)); if((vv<0.0||vv>1.0)) N*=sign(N.y+1e-5);
	vec3 V=normalize(CAMERA_POSITION_WORLD-wp);
	float dist=length(CAMERA_POSITION_WORLD-wp);
	float core=step(0.0,vv)*step(vv,1.0);
	float face=core*smoothstep(0.52,0.60,vv)*(1.0-smoothstep(0.86,0.97,vv));
	// ondulacao fina
	float calm=mix(1.0,0.34,face);
	vec2 s=(sea_at(m,24.0,1.0).rg-0.5)*0.62*calm*(0.5+chop);
	s+=(sea_at(m.yx+3.7,7.3,1.0).gr-0.5)*0.42*calm*(0.6+chop)*exp(-dist/160.0);
	s+=(sea_at(m*vec2(1.0,0.8)+9.1,2.1,1.0).rg-0.5)*0.30*mix(1.0,0.6,face)*exp(-dist/45.0);
	// estrias verticais: agua sugada para cima na face
	float st=texture(foam_tex,vec2(m.x*0.16,m.y*0.022)).g-0.5;
	float st2=texture(foam_tex,vec2(m.x*0.16+0.004,m.y*0.022)).g-0.5;
	float sa=texture(foam_tex,vec2(m.x*0.047,m.y*0.009)).g; s.x+=(st2-st)*(1.2+4.0*sa*sa)*face*exp(-dist/70.0);
	{ float ra=(vv<VTIP)?arcm+t*8.4:arcm-t*8.4; float pr=smoothstep(2.0,2.8,ph)*(1.0-smoothstep(4.0,4.6,ph))*core*(1.0-smoothstep(0.62,0.76,vv))*smoothstep(0.38,0.44,vv);
	float g0=texture(foam_tex,vec2(m.x*0.10,ra*0.018)).g, g1=texture(foam_tex,vec2(m.x*0.10+0.012,ra*0.018)).g; s=mix(s,s*0.45+vec2((g1-g0)*3.2,0.0),pr); }
	// sulco da prancha: a agua afunda no meio e levanta nas bordas
	if(dist<60.0){ vec2 gs=vec2(0.0);
		for(int i=0;i<14;i++){ vec4 A=wtrail[i],C=wtrail[i+1]; if(A.w<=0.0||C.w<=0.0) continue; vec2 ab=C.xy-A.xy; float L=dot(ab,ab); if(L>49.0||L<1e-5) continue; float h=dot(m-A.xy,ab)/L; if(h<0.0||h>1.0) continue; vec2 r=m-A.xy-ab*h; float ag=t-mix(A.z,C.z,h); float w=wake_w*0.9+0.34*ag; float q=length(r)/w; gs+=normalize(r+vec2(1e-5))*(q*exp(-q*q*1.4)*1.9-1.2*(q-1.5)*exp(-sq(q-1.5)*7.0))*exp(-ag*1.1)*min(A.w,C.w); }
		s+=gs*0.62*exp(-dist/40.0); }
	float hull=0.0, ring=0.0;
	if(bs.z>0.0&&dist<40.0){ vec2 dr=m-bpos.xy; vec2 dn=normalize(bpos.zw); vec2 e=vec2(dot(dr,dn),dot(dr,vec2(-dn.y,dn.x))); float al=e.x/bs.x; float hw=bs.y*sqrt(max(1.0-sq(al*0.96),0.0)); float o=abs(e.y)-hw; if(abs(al)>1.0) o=max(o,(abs(al)-1.0)*bs.x);
		hull=exp(-max(o,0.0)/0.10)*bs.z; ring=exp(-sq((o-0.03)/(0.045+0.05*smoothstep(0.6,-1.0,al))))*bs.z*(0.45+0.55*smoothstep(0.9,-0.6,al)); s+=vec2(-dn.y,dn.x)*sign(e.y)*exp(-sq((o-0.10)/0.09))*0.5*bs.z; }
	float fade=1.0/(1.0+dist*0.0016);
	vec3 Nn=normalize(N-T*s.x*fade-B*s.y*fade);
	// --- espuma ---
	vec4 f1=texture(foam_tex,m*0.055), f2=texture(foam_tex,m*0.17+0.3), f3=texture(foam_tex,m*vec2(0.021,0.013)+0.7);
	vec4 f4=texture(foam_tex,m*0.61+0.13); float nr=exp(-dist/18.0);
	float lace=max(f1.r,f2.r*0.72)*mix(1.0,0.62+0.62*f4.g,nr); float mass=f2.g*0.55+f1.g*0.45;
		float pit=smoothstep(2.0,2.8,ph)*(1.0-smoothstep(4.0,4.6,ph))*core;
	float roof=pit*(1.0-smoothstep(0.66,0.80,vv))*smoothstep(0.36,0.42,vv);
	float amb=smoothstep(0.42,0.80,f3.a)*0.62*(1.0-smoothstep(8.0,30.0,abs(wp.z-crest_z)/H))*(1.0-0.80*roof);
	// fios de agua na lamina, sempre correndo para a borda
	float run=(vv<VTIP)?arcm+t*8.4:arcm-t*8.4;
	float fa=texture(foam_tex,vec2(m.x*0.10,run*0.018)).g, fb=texture(foam_tex,vec2(m.x*0.43+0.2,run*0.045)).g, fc=texture(foam_tex,vec2(m.x*0.9,run*0.12)).b;
	float behind=smoothstep(3.2,4.4,ph)*(1.0-smoothstep(0.30,0.45,vv));                    // rastro atras da onda
	float trail=exp(-max(crest_z-wp.z,0.0)/(9.0*max(H,0.8))); behind*=trail;
	float edge=pit*smoothstep(2.15,2.70,ph)*exp(-abs(vv-VTIP)/mix(0.022,0.050,fa));
	float veil=smoothstep(0.30,1.05,edge*0.95+edge*(fa*0.8+fb*0.7-0.55)+roof*0.10*smoothstep(0.55,0.8,fb));
	float lz=(wp.z-crest_z)/H-1.21+1.1*(1.0-exp(-sq(dd/9.0)));
	float boil=texture(foam_tex,vec2(m.x*0.07,t*0.10)).g;
	float land=core*smoothstep(0.72,0.80,vv)*smoothstep(2.30,2.75,ph)*(1.0-smoothstep(4.6,5.4,ph))*exp(-sq((lz-0.05*smoothstep(2.6,3.4,ph))/(0.10+0.16*boil+0.10*smoothstep(2.8,3.6,ph))));
	float cap=smoothstep(1.2,1.9,ph)*(1.0-smoothstep(0.0,0.035,abs(vv-0.40)))*0.35;
	float cov=clamp(amb+behind*0.80+land*1.05+cap,0.0,1.0);
	float foam=smoothstep(1.0-cov,1.22-cov*0.9,lace*0.8+mass*0.28)*step(0.02,cov);
	float ww=smoothstep(0.22,0.62,white+0.55*(mass-0.5)*step(0.02,white));
	foam=clamp(max(foam*(0.55+0.45*f2.b),ww),0.0,1.0);
	foam=max(foam,smoothstep(0.62,0.95,sea_at(m,24.0,1.0).a)*smoothstep(0.35,1.0,chop)*0.8*lace);
	float film=clamp(veil,0.0,1.0);
	// renda de espuma na beira
	float dep=max(wp.y-wp.z*0.075,0.0);
	float lick=(1.0-smoothstep(0.02,0.10,wp.y-wp.z*0.075+0.05*(f2.g-0.5)));
	float edgeb=exp(-dep*3.0)*0.62+smoothstep(-34.0,-6.0,wp.z)*0.30*f3.a;
	float ef=smoothstep(1.0-edgeb,1.25-edgeb*0.8,lace*0.8+mass*0.3)*smoothstep(-60.0,-20.0,wp.z);
	foam=max(foam,max(ef,lick*0.75));
	// rastro da prancha e agitacao em volta do corpo
	if(dist<90.0){
		float wk=0.0;
		for(int i=0;i<23;i++){
			vec4 A=wtrail[i], C=wtrail[i+1]; if(A.w<=0.0||C.w<=0.0) continue;
			vec2 ab=C.xy-A.xy; float L=dot(ab,ab); if(L>49.0) continue;
			float h=clamp(dot(m-A.xy,ab)/max(L,1e-5),0.0,1.0); float ag=t-mix(A.z,C.z,h); float w=wake_w+0.30*ag; float q=length(m-A.xy-ab*h);
			float bd=exp(-sq(q/w)); float rim=exp(-sq((q-w*0.9)/(0.10+0.10*ag)));
			wk=max(wk,(bd*0.75+rim*0.55)*exp(-ag*0.75)*min(A.w,C.w));
		}
		foam=max(foam,smoothstep(1.0-wk,1.30-wk*0.9,lace*0.6+mass*0.55+0.15*f2.b)*step(0.03,wk)); cov=max(cov,wk*0.6);
	}
	foam=max(foam,smoothstep(1.02-ring,1.30-ring*0.8,lace*0.35+mass*0.45+0.40*f4.g)*step(0.03,ring));
	// --- volume da agua ---
	float up=0.5+0.5*Nn.y;
	vec3 L=normalize(sun_dir);
	float through=pow(clamp(dot(-V,L)*0.5+0.5,0.0,1.0),4.0);
	vec3 trans=exp(-max(thick,0.0)*vec3(1.15,0.40,0.34));
	float height=clamp(wp.y/H,0.0,1.0);
	vec3 body=deep_col*(sky_col*0.55*up+sun_col*0.20*max(L.y,0.0));
	float shallow=smoothstep(-210.0,-25.0,wp.z)*(1.0-0.75*core*smoothstep(0.1,0.4,wp.y/H));
	body=mix(body,glow_col*0.42*(sky_col*0.4+sun_col*0.35*max(L.y,0.05)),shallow*0.75);
	vec3 bott=sand_col*(sky_col*0.55+sun_col*0.75*max(L.y,0.08))*exp(-dep*vec3(0.95,0.20,0.15))*(0.86+0.28*f2.g);
	body=mix(body,bott*0.80+glow_col*(sky_col*0.48+sun_col*0.24)*(1.0-exp(-dep*1.3)),exp(-dep*0.40)*step(-60.0,wp.z));
	vec3 sss=glow_col*trans*(sun_col*(0.10+0.95*through)+sky_col*0.30)*smoothstep(0.02,0.75,height)*core;
	float deepin=smoothstep(2.4,3.6,ph)*(1.0-smoothstep(4.2,4.8,ph))*core*smoothstep(0.52,0.60,vv);
	sss*=mix(1.0,0.50,deepin); body*=mix(1.0,0.55,deepin);
	sss*=1.0+roof*(0.9*(fa-0.5)+0.7*(fb-0.5));
	sss+=roof*sun_col*vec3(0.10,0.30,0.24)*exp(-abs(vv-VTIP)/0.05)*(0.35+0.8*through);
	vec3 vol=(body+sss)*(1.0-0.55*hull);
	float inside=core*smoothstep(1.9,2.8,ph)*(1.0-smoothstep(4.0,4.8,ph))*smoothstep(0.52,0.58,vv)*(1.0-smoothstep(0.80,0.92,vv));
	// bolhas claras sob a espuma
	vol+=glow_col*sky_col*0.22*smoothstep(0.0,0.7,cov)*(1.0-foam)*mass;
	vec3 milk=(sky_col*vec3(0.62,0.80,0.84)*0.62+sun_col*vec3(0.62,0.80,0.76)*(0.20+0.75*through))*(0.72+0.42*fb+0.2*fc);
	vol=mix(vol,milk,film*0.72*(1.0-foam));
	ALBEDO=mix(vec3(0.0),vec3(0.90,0.93,0.94)*mix(0.72,1.0,f2.b*0.5+mass*0.5),foam);
	EMISSION=mix(vol,sky_col*0.06*vec3(0.85,1.0,1.02)+inside*(sky_col*0.22+sun_col*0.20)*vec3(0.72,0.95,0.97)*trans.g,foam);
	ROUGHNESS=mix(mix(clamp(0.05+dist*0.0007,0.05,0.32),0.42,film),0.95,foam);
	SPECULAR=mix(0.36*(1.0-0.65*hull),0.2,foam); METALLIC=0.0;
	AO=mix(1.0,0.22,inside); AO_LIGHT_AFFECT=0.0;
	vec3 wn=Nn;
	if(foam>0.01){ // relevo da espuma
		vec2 e=vec2(0.006,0.0); float g0=f2.g+f2.b*0.35+0.0*f4.g; vec4 gx=texture(foam_tex,m*0.17+0.3+e.xy), gy=texture(foam_tex,m*0.17+0.3+e.yx);
		vec2 g=vec2(gx.g+gx.b*0.35-g0,gy.g+gy.b*0.35-g0)*(1.6+2.4*ww)*exp(-dist/220.0);
		wn=normalize(mix(Nn,normalize(N-T*g.x-B*g.y),foam));
	}
	NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	if(dot(NORMAL,VIEW)<0.0){ NORMAL=normalize(NORMAL-VIEW*(dot(NORMAL,VIEW)*1.02)); }
}
