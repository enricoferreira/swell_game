class_name Wave extends RefCounted
# Uma onda. A mesma conta do shader, na CPU: e aqui que a prancha anda
const V0:=-7.0
const V1:=4.0
const VTIP:=0.5197
static var nv:=0; static var np:=0; static var pr:PackedFloat32Array
var H0:=2.6; var H:=1.0; var p1:=0.0; var p2:=0.0; var pcap:=0.3; var crest_z:=-600.0; var zb:=-650.0; var zf:=-550.0; var x0:=0.0; var age:=0.0; var ridden:=false; var hold:=0.0; var id:=0
static func init() -> void:
	if nv==0:
		var b:=FileAccess.get_file_as_bytes("res://data/wave_profile.bin"); nv=b.decode_s32(0); np=b.decode_s32(4); pr=b.slice(8).to_float32_array()
static func ss(a:float,b:float,x:float) -> float: var k:=clampf((x-a)/(b-a),0,1); return k*k*(3-2*k)
static func fr(x:float) -> float: return x-floorf(x)
static func h11(x:float) -> float: var h:=fr(x*0.1031); h*=h+33.33; h*=h+h; return fr(h)
static func n1(x:float) -> float: var i:=floorf(x); var f:=x-i; f=f*f*(3-2*f); return lerpf(h11(i),h11(i+1),f)
static func phase(d:float) -> float:
	if d>=0.0: return 2.0*exp(-d/2.3)
	var e:=-d; return 2.0+(1.0-exp(-0.95*e))+ss(3.4,7.0,e)+ss(6.5,12.0,e)+ss(12.0,55.0,e)
func dc(x:float) -> float: return maxf(x-p1,p2-x)/maxf(H,0.2)
func ph(x:float) -> float: var d:=dc(x); return minf(phase(d+0.26*(n1(x/2.9+200.0)-0.5)*(1.0-ss(-1.0,3.0,d))),pcap)
func bend(d:float) -> float: return -1.1*(1.0-exp(-pow(d/9.0,2)))-0.02*absf(d)
func raw(v:float,p:float) -> Vector2:
	var qx:=clampf(v,0,1)*(nv-1); var qy:=clampf(p/6.0,0,1)*(np-1); var i:=mini(int(qx),nv-2); var j:=mini(int(qy),np-2); var fx:=qx-i; var fy:=qy-j; var o:=(j*nv+i)*4; var o2:=o+nv*4
	return Vector2(lerpf(lerpf(pr[o],pr[o+4],fx),lerpf(pr[o2],pr[o2+4],fx),fy),lerpf(lerpf(pr[o+1],pr[o+5],fx),lerpf(pr[o2+1],pr[o2+5],fx),fy))
func pos(x:float,v:float) -> Vector3:
	var d:=dc(x); var s:=raw(v,ph(x)); var a:=lerpf(0.42,1.0,exp(-pow(d/22.0,2)))
	return Vector3(x,s.y*a*H,crest_z+(s.x+bend(d)*exp(-pow(maxf(absf(s.x)-2.0,0.0)/14.0,2)))*H)
func normal(x:float,v:float) -> Vector3: return (pos(x,v+0.004)-pos(x,v-0.004)).cross(pos(x+0.12,v)-pos(x-0.12,v)).normalized()
func local_z(x:float,z:float) -> float: return (z-crest_z)/H-bend(dc(x))
# superficie vista de cima (para quem rema): devolve v
func v_at(x:float,z:float) -> float:
	var p:=ph(x); var zl:=local_z(x,z); var a:=0.0; var b:=1.0
	if p>1.9:
		if zl<raw(VTIP,p).x: b=VTIP
		else: a=0.74
	for i in 18:
		var m:=(a+b)*0.5
		if raw(m,p).x<zl: a=m
		else: b=m
	return (a+b)*0.5
func mat(x:float,v:float) -> float: # coordenada que acompanha a agua (igual ao shader)
	var p:=ph(x); var q:=clampf(v,0,1)*(nv-1); var i:=mini(int(q),nv-2); var qy:=clampf(p/6.0,0,1)*(np-1); var j:=mini(int(qy),np-2); var o:=(j*nv+i)*4; var o2:=o+nv*4; var fx:=q-i; var fy:=qy-j
	var arc:=lerpf(lerpf(pr[o+3],pr[o+7],fx),lerpf(pr[o2+3],pr[o2+7],fx),fy); return pos(x,v).z-(arc-(V1-raw(v,p).x))*H

func v_front(x:float,z:float) -> float: # base da onda, por baixo do lip
	var zl:=local_z(x,z); var p:=ph(x); var a:=0.74; var b:=1.0
	for i in 16:
		var m:=(a+b)*0.5
		if raw(m,p).x<zl: a=m
		else: b=m
	return (a+b)*0.5
func roof(x:float,z:float) -> float: # teto do tubo sobre um ponto; 999 se for ceu aberto
	var p:=ph(x)
	if p<1.75 or p>4.3: return 999.0
	var zl:=local_z(x,z); var best:=999.0; var a:=lerpf(0.42,1.0,exp(-pow(dc(x)/22.0,2)))
	var last:=raw(VTIP+0.002,p)
	for i in 16:
		var q:=raw(VTIP+0.014+i*0.012,p); var under:=q.x<last.x-0.002; last=q      # so conta o que olha para baixo
		if under and absf(q.x-zl)<0.10: best=minf(best,q.y*a*H)
	return best
