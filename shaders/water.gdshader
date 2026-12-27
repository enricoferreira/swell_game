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
uniform sampler2D esp : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler3D sdf : filter_linear, repeat_disable; uniform sampler2DArray cau : filter_linear_mipmap, repeat_enable;
uniform sampler2D simt : filter_linear, repeat_disable; uniform vec4 simw=vec4(0.0); uniform int fino=2; // agua viva em volta da prancha; nivel de luz no tubo
uniform vec4 wtrail[24]; uniform float wake_w=0.22; uniform vec4 bpos=vec4(0.0); uniform vec4 bs=vec4(0.0); // prancha: centro e direcao / meia medida e forca
   // x, material z, instante, forca
float whitewater(float d,float v,float p){
	float w=smoothstep(3.25,4.3,p)*smoothstep(0.30,0.42,v)*(1.0-smoothstep(0.965,1.0,v));
	w*=mix(smoothstep(3.75,4.8,p),1.0,smoothstep(0.52,0.60,v)); return w*(1.0-0.45*smoothstep(5.0,6.0,p));
}
// distancia ate a agua (em H) num ponto do mundo: negativo = dentro da agua
float sd(vec3 P){ float d=dcoord(P.x); float p=min(phase_of(d),pcap); float zz=(P.z-crest_z)/H-crest_bend(d), y=P.y/(H*crest_amp(d)); vec3 u=vec3((zz+3.0)/6.0,(y+0.25)/1.5,(p-1.0)/4.0*(48.0/49.0)+0.5/49.0); return textureLod(sdf,clamp(u,vec3(0.002,0.008,0.01),vec3(0.998,0.992,0.99)),0.0).r; }
vec2 caust(vec2 u,float sp){ float fr=mod(t*sp,32.0),a=floor(fr); return vec2(mix(texture(cau,vec3(u,a)).r,texture(cau,vec3(u,mod(a+1.0,32.0))).r,fr-a)*5.0,0.0); }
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
	if(simw.w>0.5&&far<30.0){ vec2 su=(mm-simw.xy)/simw.z+0.5; if(su.x>0.0&&su.y>0.0&&su.x<1.0&&su.y<1.0) P+=N*textureLod(simt,su,0.0).r*0.9; }
	// massa de espuma: relevo turbulento
	vec2 q=mm*vec2(0.085,0.085);
	float b1=textureLod(foam_tex,q+vec2(t*0.05,-t*0.16),3.0).g, b2=textureLod(foam_tex,q*2.7+vec2(-t*0.13,-t*0.3),5.4).g, b3=textureLod(foam_tex,q*0.31+vec2(0.0,-t*0.05),2.0).g;
	float b4=textureLod(foam_tex,q*7.1+vec2(t*0.21,-t*0.62),6.4).g; float bump=(b3*0.9+b1*0.85+b2*0.50+b4*0.10*exp(-far/40.0)-0.93);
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
	float sa=texture(foam_tex,vec2(m.x*0.047,m.y*0.009)).g; s.x+=(st2-st)*(0.8+2.4*sa*sa)*face*exp(-dist/70.0);
	{ float ra=(vv<VTIP)?arcm+t*8.4:arcm-t*8.4; float pr=smoothstep(2.0,2.8,ph)*(1.0-smoothstep(4.0,4.6,ph))*core*(1.0-smoothstep(0.62,0.76,vv))*smoothstep(0.38,0.44,vv);
	float g0=texture(foam_tex,vec2(m.x*0.10,ra*0.018)).g, g1=texture(foam_tex,vec2(m.x*0.10+0.012,ra*0.018)).g; s=mix(s,s*0.45+vec2((g1-g0)*3.2,0.0),pr); }
	vec4 S=vec4(0.0); float simk=0.0;
	if(simw.w>0.5&&dist<45.0){ vec2 su=(m-simw.xy)/simw.z+0.5; vec2 bb=min(su,1.0-su); simk=smoothstep(0.0,0.06,min(bb.x,bb.y)); if(simk>0.0){ vec2 e=1.0/vec2(textureSize(simt,0)); S=textureLod(simt,su,0.0)*simk; vec2 g=vec2(textureLod(simt,su+vec2(e.x,0.0),0.0).r-textureLod(simt,su-vec2(e.x,0.0),0.0).r,textureLod(simt,su+vec2(0.0,e.y),0.0).r-textureLod(simt,su-vec2(0.0,e.y),0.0).r)/(2.0*e*simw.z); s+=clamp(g,-1.6,1.6)*simk*1.25; } }
	float hull=0.0, ring=0.0;
	if(bs.z>0.0&&dist<40.0){ vec2 dr=m-bpos.xy; vec2 dn=normalize(bpos.zw); vec2 e=vec2(dot(dr,dn),dot(dr,vec2(-dn.y,dn.x))); float al=e.x/bs.x; float hw=bs.y*sqrt(max(1.0-sq(al*0.96),0.0)); float o=abs(e.y)-hw; if(abs(al)>1.0) o=max(o,(abs(al)-1.0)*bs.x);
		hull=exp(-max(o,0.0)/0.10)*bs.z; ring=exp(-sq((o-0.03)/(0.045+0.05*smoothstep(0.6,-1.0,al))))*bs.z*(0.45+0.55*smoothstep(0.9,-0.6,al)); s+=vec2(-dn.y,dn.x)*sign(e.y)*exp(-sq((o-0.10)/0.09))*0.22*bs.z; }
	float fade=1.0/(1.0+dist*0.0016);
	vec3 Nn=normalize(N-T*s.x*fade-B*s.y*fade);
	// --- espuma ---
	vec4 f1=texture(foam_tex,m*0.055), f2=texture(foam_tex,m*0.17+0.3), f3=texture(foam_tex,m*vec2(0.021,0.013)+0.7);
	vec2 wob=(vec2(texture(foam_tex,m*0.09+vec2(t*0.013,0.0)).g,texture(foam_tex,m*0.09+vec2(0.4,t*0.012)).g)-0.5)*0.55; vec2 me=m+wob; // a renda se deforma o tempo todo
	vec4 E1=texture(esp,me*0.118), E2=texture(esp,me*0.37+0.31), E3=texture(esp,m*1.35+0.17);
	vec4 f4=texture(foam_tex,m*0.61+0.13); float nr=exp(-dist/18.0);
	float nm=exp(-dist/26.0); float lace=max(E1.r*1.15,E2.r*mix(0.45,0.85,nm)*(0.55+0.6*E1.a))*mix(1.0,0.72+0.55*E3.r,nr); float mass=E1.g*0.55+E2.g*0.45;
		float pit=smoothstep(2.0,2.8,ph)*(1.0-smoothstep(4.0,4.6,ph))*core;
	float roof=pit*(1.0-smoothstep(0.66,0.80,vv))*smoothstep(0.36,0.42,vv);
	float amb=smoothstep(0.42,0.85,f3.a)*0.50*(1.0-smoothstep(8.0,30.0,abs(wp.z-crest_z)/H))*(1.0-0.80*roof);
	// fios de agua na lamina, sempre correndo para a borda
	float run=(vv<VTIP)?arcm+t*8.4:arcm-t*8.4;
	float fa=texture(foam_tex,vec2(m.x*0.10,run*0.018)).g, fb=texture(foam_tex,vec2(m.x*0.43+0.2,run*0.045)).g, fc=texture(foam_tex,vec2(m.x*0.9,run*0.12)).b;
	float behind=smoothstep(3.2,4.4,ph)*(1.0-smoothstep(0.30,0.45,vv));                    // rastro atras da onda
	float trail=exp(-max(crest_z-wp.z,0.0)/(9.0*max(H,0.8))); behind*=trail;
	float edge=pit*smoothstep(2.15,2.70,ph)*exp(-abs(vv-VTIP)/mix(0.022,0.050,fa));
	float veil=0.55*pit*smoothstep(0.30,0.44,vv)*step(vv,VTIP)*smoothstep(0.58,0.86,fa*0.55+fb*0.60)+smoothstep(0.30,1.05,edge*0.95+edge*(fa*0.8+fb*0.7-0.55)+roof*0.10*smoothstep(0.55,0.8,fb));
	float lz=(wp.z-crest_z)/H-1.21+1.1*(1.0-exp(-sq(dd/9.0)));
	float boil=texture(foam_tex,vec2(m.x*0.07,t*0.10)).g;
	float land=core*smoothstep(0.72,0.80,vv)*smoothstep(2.30,2.75,ph)*(1.0-smoothstep(4.6,5.4,ph))*exp(-sq((lz-0.05*smoothstep(2.6,3.4,ph))/(0.10+0.16*boil+0.10*smoothstep(2.8,3.6,ph))));
	float cap=smoothstep(1.2,1.9,ph)*(1.0-smoothstep(0.0,0.035,abs(vv-0.40)))*0.35;
	float cov=clamp(amb+behind*0.80+land*1.05+cap,0.0,1.0);
	float foam=smoothstep(0.98-cov,1.42-cov*0.78,lace*0.8+mass*0.30)*step(0.02,cov);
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
		wk*=1.0-simk; foam=max(foam,smoothstep(1.0-wk,1.30-wk*0.9,lace*0.6+mass*0.55+0.15*f2.b)*step(0.03,wk)); cov=max(cov,wk*0.6);
	}
	if(S.b>0.01){ float d=clamp(S.b,0.0,1.2); float pat=lace*0.62+mass*0.34+0.16*E3.r; float fs=smoothstep(0.96-d*0.96,1.36-d*0.72,pat); foam=max(foam,fs); cov=max(cov,d*0.8); }
	foam=max(foam,smoothstep(1.05-ring*0.8,1.30-ring*0.7,lace*0.55+mass*0.45)*step(0.03,ring)*0.8);
	// --- luz: caminho do sol pela agua, ceu visivel e reflexo dentro do tubo ---
	vec3 L=normalize(sun_dir); float ao=1.0, sunw=0.0, hitk=0.0; vec3 hitc=vec3(0.0); float a_=max(H,0.2); float nearw=core*smoothstep(0.9,1.3,ph)*(1.0-smoothstep(4.6,5.2,ph))*(1.0-smoothstep(70.0,110.0,dist))*step(0.55,H);
	float ign=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); const vec3 ABS=vec3(1.25,0.30,0.235);
	if(fino>0&&nearw>0.0){
		float oc=1.0; float tt=0.05; for(int i=0;i<5;i++){ float q=sd(wp+(N*0.75+vec3(0.0,0.35,0.0))*tt*a_); oc=min(oc,0.5+0.5*clamp(q/(tt*0.62),-1.0,1.0)); tt*=2.05; } ao=mix(1.0,mix(0.10,1.0,oc*oc*(3.0-2.0*oc)),nearw);
		int ns=fino>2?22:(fino>1?14:9); float stp=2.3/float(ns); float ins=0.0; for(int i=0;i<ns;i++){ float k=(float(i)+0.25+0.5*ign)*stp; vec3 q=wp+N*0.012*a_+L*k*a_; if(q.y>1.2*H) break; ins+=smoothstep(0.035,-0.035,sd(q))*stp; } sunw=ins*a_*nearw;
		if(fino>1){ // reflexo de verdade: o raio anda dentro do tubo ate achar parede
			vec3 Rr=reflect(-V,Nn); float k=0.04; float q=1.0, qm=1.0; int nr2=fino>2?20:12; for(int i=0;i<nr2;i++){ q=sd(wp+N*0.02*a_+Rr*k*a_); qm=min(qm,q/(0.10+k*0.16)); if(q<0.012||k>3.2) break; k+=max(q*0.80,0.018); }
			if(qm<1.0){ vec3 hp=wp+N*0.02*a_+Rr*k*a_; float w2=0.0; for(int i=0;i<6;i++){ w2+=smoothstep(0.02,-0.02,sd(hp+L*(float(i)+0.5)*0.18*a_))*0.18; } float cy=clamp(hp.y/H,0.0,1.0); hitc=glow_col*(sun_col*exp(-w2*a_*ABS)*1.05+sky_col*0.26)*(0.45+0.6*cy)+deep_col*sky_col*0.25; hitk=nearw*(1.0-smoothstep(0.05,1.0,qm))*(1.0-smoothstep(2.0,3.2,k)); }
		}
	}
	vec3 sunT=exp(-sunw*ABS)*exp(-max(sunw-0.15,0.0)*0.55);
	// --- volume da agua ---
	float up=0.5+0.5*Nn.y;
	float through=pow(clamp(dot(-V,L)*0.5+0.5,0.0,1.0),4.0);
	vec3 trans=exp(-max(thick,0.0)*vec3(1.15,0.40,0.34));
	float height=clamp(wp.y/H,0.0,1.0);
	vec3 body=deep_col*(sky_col*0.55*up*mix(1.0,ao,0.85)+sun_col*0.20*max(L.y,0.0)*mix(vec3(1.0),sunT,nearw));
	float shallow=smoothstep(-210.0,-25.0,wp.z)*(1.0-0.75*core*smoothstep(0.1,0.4,wp.y/H));
	body=mix(body,glow_col*0.42*(sky_col*0.4+sun_col*0.35*max(L.y,0.05)),shallow*0.75);
	vec3 bott=sand_col*(sky_col*0.55+sun_col*0.75*max(L.y,0.08))*exp(-dep*vec3(0.95,0.20,0.15))*(0.86+0.28*f2.g)*mix(1.0,0.62+0.62*caust(m*0.21,8.0).x,exp(-dep*0.8)*(1.0-exp(-dep*4.0))*exp(-dist/60.0));
	body=mix(body,bott*0.80+glow_col*(sky_col*0.48+sun_col*0.24)*(1.0-exp(-dep*1.3)),exp(-dep*0.40)*step(-60.0,wp.z));
	vec3 sss=glow_col*trans*(sun_col*(0.10+0.95*through)+sky_col*0.30)*smoothstep(0.02,0.75,height)*core;
	float deepin=smoothstep(2.4,3.6,ph)*(1.0-smoothstep(4.2,4.8,ph))*core*smoothstep(0.52,0.60,vv);
	if(fino>0){ // sol filtrado pela lamina, com o desenho das causticas correndo na agua
		float run2=(vv<VTIP)?arcm+t*8.4:arcm-t*8.4; vec2 cu=vec2(m.x*0.62,run2*0.17); float cs=caust(cu,9.0).x*0.62+caust(cu*vec2(2.1,1.7)+0.37,12.0).x*0.38; cs=mix(1.0,cs,0.62*exp(-dist/45.0)); float back=clamp(-dot(Nn,L)*0.95+0.45,0.0,1.25); float sc2=0.16+0.85*through;
		vec3 s2=glow_col*(sun_col*sunT*(0.20+1.15*sc2*mix(0.55,1.0,back))*mix(1.0,cs,smoothstep(0.05,0.6,sunw+0.4*roof))+sky_col*0.34*mix(0.45,1.0,ao)*(0.55+0.9*up))*smoothstep(0.0,0.55,height+0.12)*core*mix(vec3(1.0),trans,0.35);
		sss=mix(sss,s2,nearw);
	} else { sss*=mix(1.0,0.50,deepin); body*=mix(1.0,0.55,deepin); }
	float outer=pit*smoothstep(0.26,0.40,vv)*step(vv,VTIP); sss*=1.0+roof*(0.9*(fa-0.5)+0.7*(fb-0.5))+outer*(0.75*(fa-0.5)+0.65*(fb-0.5)+0.35*(fc-0.5));
	sss+=roof*sun_col*vec3(0.10,0.30,0.24)*exp(-abs(vv-VTIP)/0.05)*(0.35+0.8*through);
	vec3 vol=(body+sss)*(1.0-0.55*hull);
	float inside=core*smoothstep(1.9,2.8,ph)*(1.0-smoothstep(4.0,4.8,ph))*smoothstep(0.52,0.58,vv)*(1.0-smoothstep(0.80,0.92,vv));
	// bolhas claras sob a espuma
	vol+=glow_col*sky_col*0.22*smoothstep(0.0,0.7,cov)*(1.0-foam)*mass;
	vec3 milk=(sky_col*vec3(0.62,0.80,0.84)*0.62+sun_col*vec3(0.62,0.80,0.76)*(0.20+0.75*through))*(0.72+0.42*fb+0.2*fc);
	vol=mix(vol,milk,film*0.72*(1.0-foam));
	// sombra da espuma sobre a agua: a renda parece ter altura
	if(cov>0.02&&dist<60.0){ vec2 ls=normalize(vec2(dot(L,T),dot(L,B))+vec2(1e-4)); float sh=texture(esp,(me+ls*0.055)*0.118).r; vol*=1.0-0.38*smoothstep(0.35,0.85,sh*0.9+cov*0.25-0.1)*(1.0-foam)*exp(-dist/40.0); }
	float bubk=mix(0.75,E3.b,exp(-dist/7.0)); float dens=clamp(foam*(0.55+0.55*mass)+0.30*ww,0.0,1.0); float thinf=smoothstep(0.85,0.10,dens)*(1.0-ww); // espuma rala deixa ver a agua
	vec3 fcol=mix(vec3(0.60,0.76,0.80),vec3(0.96,0.975,0.98),smoothstep(0.10,0.80,mass*0.65+lace*0.35))*mix(0.66,1.04,bubk); float fo=foam*mix(1.0,0.50,thinf);
	ALBEDO=mix(vec3(0.0),fcol,fo);
	vec3 famb=sky_col*mix(0.05,0.16,1.0-ao)*vec3(0.80,1.0,1.02)+sun_col*sunT*glow_col*(0.55*nearw*smoothstep(0.05,0.5,sunw))+inside*(sky_col*0.12+sun_col*0.10)*vec3(0.72,0.95,0.97)*trans.g;
	float fres=0.02+0.98*pow(1.0-clamp(dot(Nn,V),0.0,1.0),5.0); vol=mix(vol,hitc,hitk*fres*0.92); 
	EMISSION=mix(vol,famb*fcol,fo);
	ROUGHNESS=mix(mix(clamp(0.045+dist*0.0007,0.045,0.32),0.42,film),0.92,fo);
	SPECULAR=mix(0.36*(1.0-0.65*hull),0.2,fo)*(1.0-hitk)*mix(1.0,ao,0.6*nearw); METALLIC=0.0;
	AO=ao*mix(1.0,0.75+0.25*bubk,fo); AO_LIGHT_AFFECT=0.0;
	vec3 wn=Nn;
	if(foam>0.01){ // relevo da espuma: massa, renda e bolhas
		float e=0.035; vec2 dx_=vec2(e,0.0),dy_=vec2(0.0,e); vec4 X1=texture(esp,(me+dx_)*0.118),Y1=texture(esp,(me+dy_)*0.118),X2=texture(esp,(me+dx_)*0.37+0.31),Y2=texture(esp,(me+dy_)*0.37+0.31); float h0=E1.r*0.05+E1.g*0.16+E2.g*0.075+E2.r*0.03; vec2 g=vec2(X1.r*0.05+X1.g*0.16+X2.g*0.075+X2.r*0.03-h0,Y1.r*0.05+Y1.g*0.16+Y2.g*0.075+Y2.r*0.03-h0)/e*(0.85+1.1*ww);
		if(ww>0.02){ vec2 r1=m*0.21+vec2(t*0.11,-t*0.37),r2=m*0.63+vec2(-t*0.23,-t*0.71); float k0=texture(foam_tex,r1).g+0.42*texture(foam_tex,r2).g; vec2 kg=vec2(texture(foam_tex,r1+vec2(0.012,0.0)).g+0.42*texture(foam_tex,r2+vec2(0.036,0.0)).g-k0,texture(foam_tex,r1+vec2(0.0,0.012)).g+0.42*texture(foam_tex,r2+vec2(0.0,0.036)).g-k0); g+=kg*3.2*ww; }
		vec2 bx=vec2(texture(esp,(m+vec2(0.006,0.0))*1.35+0.17).b-E3.b,texture(esp,(m+vec2(0.0,0.006))*1.35+0.17).b-E3.b)*1.5*exp(-dist/4.0);
		wn=normalize(mix(Nn,normalize(N-T*(g.x*exp(-dist/220.0)+bx.x)-B*(g.y*exp(-dist/220.0)+bx.y)),foam));
	}
	NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	if(dot(NORMAL,VIEW)<0.0){ NORMAL=normalize(NORMAL-VIEW*(dot(NORMAL,VIEW)*1.02)); }
}
