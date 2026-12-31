# render_layer.gd —— 地图 / 单位 / 场景美术渲染层（里程碑 0 从 main.gd 拆出）
# Wave 1：Sharp-Bilinear 像素升精 / 统一左上光源投影 + 视口内实体 Y-Sort / 道路与领土精修 /
# 对象池战斗像素粒子 / 七国生态微粒与时代·深渊电影感调色。
extends "res://ui_kit.gd"

# ---- 渲染层私有复用缓冲与对象池状态（预分配，逐帧零内存抖动） ----
const FX_MAX=180
const FX_SPARK=Color(1.0,0.95,0.80,1.0)
const FX_EMBER=Color(1.0,0.80,0.46,1.0)
var overlay_buf=[]
var _fx_ready=false
var _fx_cursor=0
var _fx_react_time=-1.0
var _fx_react_dup=0
var _fx_vis_time=-1.0
var _fx_vis_dup=0
var _fx_clock=0.0
var _vg_ready=false
var _vg_l1=PackedVector2Array()
var _vg_l2=PackedVector2Array()
var _vg_r1=PackedVector2Array()
var _vg_r2=PackedVector2Array()
var _vg_t1=PackedVector2Array()
var _vg_t2=PackedVector2Array()
var _vg_b1=PackedVector2Array()
var _vg_b2=PackedVector2Array()
var _vg_sun1=PackedVector2Array()
var _vg_sun2=PackedVector2Array()
var _vg_sun3=PackedVector2Array()

# ---- v1.1 活态世界私有状态：昼夜相位 / 灯火 / 领土缓存 / 尘土与残影 ----
const DN_NIGHT=[Vector2(0.0,0.0),Vector2(0.80,0.0),Vector2(0.82,0.20),Vector2(0.89,1.0),Vector2(0.96,1.0),Vector2(1.0,0.0)]
const DN_SUNSET=[Vector2(0.0,0.0),Vector2(0.20,0.0),Vector2(0.60,0.0),Vector2(0.66,0.34),Vector2(0.74,0.72),Vector2(0.82,1.0),Vector2(0.87,0.45),Vector2(0.92,0.0),Vector2(1.0,0.0)]
const DN_MORNING=[Vector2(0.0,0.85),Vector2(0.05,0.68),Vector2(0.12,0.30),Vector2(0.20,0.0),Vector2(1.0,0.0)]
# 新 HD 主城贴图（256 格按 204k 绘制，锚点 -(102,191.76)k）下的窗格 / 尖塔相对偏移（×k）。
const PALACE_WINDOWS=[
 [Vector2(0.0,-76.2),Vector2(-38.2,-91.4),Vector2(38.2,-91.4),Vector2(-33.5,-22.8),Vector2(33.5,-22.8),Vector2(0.0,-13.3)],
 [Vector2(0.0,-126.4),Vector2(-36.7,-85.0),Vector2(0.0,-85.0),Vector2(36.7,-85.0),Vector2(-25.5,-45.1),Vector2(25.5,-45.1),Vector2(-86.1,-72.2),Vector2(86.1,-72.2)],
 [Vector2(1.6,-128.0),Vector2(-30.3,-91.4),Vector2(1.6,-89.8),Vector2(33.5,-91.4),Vector2(-31.9,-61.1),Vector2(1.6,-61.1),Vector2(35.1,-61.1)],
 [Vector2(0.0,-54.7),Vector2(0.0,-12.5),Vector2(-28.7,-27.6),Vector2(28.7,-27.6),Vector2(-12.8,-100.9),Vector2(12.8,-100.9),Vector2(-47.8,-43.5),Vector2(47.8,-43.5)],
 [Vector2(0.0,-134.4),Vector2(0.0,-64.3),Vector2(0.0,-18.0),Vector2(-46.2,-56.3),Vector2(46.2,-56.3),Vector2(-60.6,-21.2),Vector2(60.6,-21.2)],
 [Vector2(-1.6,-151.9),Vector2(-41.4,-16.4),Vector2(41.4,-16.4),Vector2(-22.3,-45.1),Vector2(0.0,-38.8),Vector2(22.3,-45.1)],
 [Vector2(0.0,-64.3),Vector2(-33.5,-40.4),Vector2(33.5,-40.4),Vector2(0.0,-126.4),Vector2(-22.3,-10.1),Vector2(22.3,-10.1)],
 [Vector2(0.0,-129.6),Vector2(0.0,-64.3),Vector2(-19.1,-64.3),Vector2(19.1,-64.3),Vector2(-52.6,-89.8),Vector2(52.6,-89.8),Vector2(0.0,-37.2)]]
const PALACE_SPIRES=[
 [Vector2(-35.1,-171.8),Vector2(0.0,-175.8),Vector2(35.1,-171.8)],
 [Vector2(0.0,-171.0),Vector2(-25.5,-156.7),Vector2(25.5,-156.7)],
 [Vector2(-25.5,-177.4),Vector2(25.5,-177.4)],
 [Vector2(0.0,-185.4),Vector2(-41.4,-156.7),Vector2(39.8,-156.7)],
 [Vector2(0.0,-180.6),Vector2(-55.8,-115.3),Vector2(55.8,-115.3)],
 [Vector2(0.0,-172.6)],
 [Vector2(0.0,-167.9),Vector2(-57.4,-108.9),Vector2(57.4,-108.9)],
 [Vector2(0.0,-171.0),Vector2(-51.0,-182.2),Vector2(51.0,-182.2)]]
const BARACK_WAVES=[[0.0,0.0,0.0],[0.0,-1.2,0.35],[0.0,0.85,-0.35]]
const LABEL_OUTLINE=[Vector2(-1.6,0),Vector2(1.6,0),Vector2(0,-1.6),Vector2(0,1.6),Vector2(-1.3,-1.3),Vector2(1.3,-1.3),Vector2(-1.3,1.3),Vector2(1.3,1.3)]
var _dn_phase=0.0
var _dn_night=0.0
var _dn_sunset=0.0
var _dn_morning=0.0
var _dn_shadow=1.0
var _civ_shift=Vector2.ZERO
var _civ_edge_cache={}
var _chunk_rect_cache={}
var _fx_dust_at=0.0
var _fx_cav_at=0.0
var _fx_dash_seen=-99.0
# ---- 最优路径预览（draw_trail）缓存：按起点/终点所在量化格与路网版本重建 ----
var _trail_ready=false
var _trail_cell=Vector2i(-1,-1)
var _trail_dest=Vector2.ZERO
var _trail_dest_cell=Vector2i(-1,-1)
var _trail_rev=-1
var _trail_eta=0.0
var _trail_end=Vector2.ZERO
var _trail_runs=[]

func actor_icon(i,row,p,k=1.0):
 var tex=hd_tex.get("sprites",null)
 var m=PX_SCALE if tex!=null else 1
 if tex==null:tex=sprites
 draw_texture_rect_region(tex,Rect2((p-Vector2(32,61)*k).round(),Vector2(64,64)*k),Rect2(64*i*m,64*row*m,64*m,64*m))

func face_dir(u,fallback=1.0):
 if u==null:return fallback
 var uid=int(u.uid)
 var dx=0.0
 var atk_age=s.t-float(u.get("attack_at",-99.0))
 if atk_age>=0.0 and atk_age<0.45:
  # 东西循环：目标 / 鼠标方向按最短环绕位移计算，跨接缝时不会反向。
  if u.uid==player.uid:dx=wrap_dx(world(mouse).x,u.p.x)
  else:
   var tv=by_id.get(u.get("aim",-1))
   if tv!=null:dx=wrap_dx(tv.p.x,u.p.x)
 if absf(dx)<1.0:
  var mdx=wrap_dx(u.p.x,u.last_p.x)
  if absf(mdx)>0.18:dx=mdx
  elif u.get("walk",false) and absf(u.dest.x-u.p.x)>2.0:dx=wrap_dx(u.dest.x,u.p.x)
 if absf(dx)>0.18:
  var dir=1.0 if dx>0.0 else -1.0
  unit_facing[uid]=dir
  return dir
 return float(unit_facing.get(uid,fallback))

# ============================ Wave 1：人物全状态程序化动画引擎 ============================
func _sstep(v):
 var t=clampf(v,0.0,1.0)
 return t*t*(3.0-2.0*t)

# 锐利元素色月牙：外缘亮、内缘透、尾端渐隐（返回 [顶点, 顶点色]）。
func _slash_crescent(r_out,r_in,a0,a1,head,tail,n=16):
 var pts=PackedVector2Array()
 var cols=PackedColorArray()
 for i in n+1:
  var f=float(i)/float(n)
  var ang=lerpf(a0,a1,f)
  pts.append(Vector2(cos(ang),sin(ang))*r_out)
  cols.append(tail.lerp(head,f*f))
 for i in n+1:
  var f=1.0-float(i)/float(n)
  var ang=lerpf(a0,a1,f)
  pts.append(Vector2(cos(ang),sin(ang))*r_in)
  var c=tail.lerp(head,f*f)
  cols.append(Color(c.r,c.g,c.b,c.a*0.22))
 return [pts,cols]

# 0.10s 元素色闪光斩痕：奇=上劈（竖向月牙），偶=横斩（水平月牙）。
func _slash_flash(origin,k,facing,ec,par,prog):
 var alpha=clampf((1.0-prog)*1.2,0.0,1.0)
 if alpha<=0.01:return
 var center=origin-Vector2(0,23.0*k)
 draw_set_transform(center,0,Vector2(facing,1))
 var head=Color(ec.r,ec.g,ec.b,0.96*alpha).lerp(Color(1.0,1.0,1.0,0.98*alpha),0.25)
 var tail=Color(ec.r,ec.g,ec.b,0.0)
 var core_head=Color(1.0,0.99,0.92,alpha)
 var core_tail=Color(ec.r,ec.g,ec.b,0.06*alpha)
 if par==1:
  var R=30.0*k
  var a0=lerpf(-2.35,-2.02,prog)
  var a1=lerpf(-0.95,-0.42,clampf(prog*1.25,0.0,1.0))
  var outer=_slash_crescent(R+2.5*k,R-8.5*k,a0,a1,head,tail)
  draw_polygon(outer[0],outer[1])
  var core=_slash_crescent(R,R-4.5*k,a0+0.10,a1-0.06,core_head,core_tail,14)
  draw_polygon(core[0],core[1])
  var tip=Vector2(cos(a1),sin(a1))*R
  draw_colored_polygon(PackedVector2Array([tip+Vector2(-3.0*k,-1.0*k),tip+Vector2(9.0*k,0.0),tip+Vector2(-3.0*k,1.0*k),tip+Vector2(-0.5*k,0.0)]),Color(1,1,1,alpha))
 else:
  var R2=28.0*k
  var b0=lerpf(-1.12,-0.92,prog)
  var b1=lerpf(0.55,1.14,clampf(prog*1.25,0.0,1.0))
  var outer2=_slash_crescent(R2+2.5*k,R2-8.5*k,b0,b1,head,tail)
  draw_polygon(outer2[0],outer2[1])
  var core2=_slash_crescent(R2,R2-4.5*k,b0+0.12,b1-0.06,core_head,core_tail,14)
  draw_polygon(core2[0],core2[1])
  var tip2=Vector2(cos(b1),sin(b1))*R2
  draw_colored_polygon(PackedVector2Array([tip2+Vector2(-1.0*k,-3.6*k),tip2+Vector2(9.0*k,0.0),tip2+Vector2(-1.0*k,3.6*k),tip2+Vector2(0.0,0.0)]),Color(1,1,1,alpha))
 draw_set_transform(Vector2.ZERO)

# 施法脚下双层元素符文爆发光环（地面椭圆，画在角色背后）。
func _cast_halo_back(p,k,ec,age):
 var prog=clampf(age/0.42,0.0,1.0)
 var fade=pow(1.0-prog,1.35)
 if fade<=0.01:return
 draw_set_transform(p,0,Vector2(1,0.42))
 var grow=1.0-pow(1.0-prog,2.0)
 var r1=(15.0+42.0*grow)*k
 var r2=(7.0+25.0*grow)*k
 draw_circle(Vector2.ZERO,r2,Color(ec.r,ec.g,ec.b,0.18*fade))
 draw_arc(Vector2.ZERO,r1,0,TAU,40,Color(ec.r,ec.g,ec.b,0.88*fade),maxf(1.4,3.2*k*(0.4+0.6*fade)),true)
 draw_arc(Vector2.ZERO,r2,0,TAU,32,Color(1.0,0.97,0.88,0.80*fade),maxf(1.2,2.0*k),true)
 var n=8
 for i in n:
  var ang=time*1.8+float(i)*TAU/float(n)+prog*2.2
  var q=Vector2(cos(ang),sin(ang))*r1
  var s=(2.4+1.5*fade)*k
  draw_colored_polygon(PackedVector2Array([q+Vector2(0,-s),q+Vector2(s,0),q+Vector2(0,s),q+Vector2(-s,0)]),Color(1.0,0.98,0.9,0.92*fade))
 for i in 8:
  var ang2=float(i)*TAU/8.0+0.39
  var d0=r1+3.0*k
  var d1=d0+(6.0+10.0*fade)*k
  draw_line(Vector2(cos(ang2),sin(ang2))*d0,Vector2(cos(ang2),sin(ang2))*d1,Color(ec.r,ec.g,ec.b,0.55*fade),maxf(1.0,1.8*k))
 draw_set_transform(Vector2.ZERO)

# 施法身周符文环（画在角色身前，随躯干悬空）。
func _cast_halo_front(center,k,ec,age):
 var prog=clampf(age/0.42,0.0,1.0)
 var fade=pow(1.0-prog,1.5)
 if fade<=0.01:return
 draw_set_transform(center,0,Vector2(1,0.92))
 var rr=(20.0+8.0*sin(prog*PI))*k
 draw_arc(Vector2.ZERO,rr,0,TAU,36,Color(ec.r,ec.g,ec.b,0.55*fade),maxf(1.2,2.0*k),true)
 var rot=time*2.3
 draw_arc(Vector2.ZERO,rr*1.18,rot,rot+1.5,14,Color(1.0,0.97,0.88,0.8*fade),maxf(1.2,2.4*k),true)
 draw_arc(Vector2.ZERO,rr*1.18,rot+PI,rot+PI+1.5,14,Color(1.0,0.97,0.88,0.8*fade),maxf(1.2,2.4*k),true)
 for i in 4:
  var ang=time*2.6+float(i)*TAU/4.0
  var q=Vector2(cos(ang),sin(ang))*rr*1.18
  var s=3.0*k
  draw_colored_polygon(PackedVector2Array([q+Vector2(0,-s),q+Vector2(s,0),q+Vector2(0,s),q+Vector2(-s,0)]),Color(1,1,1,0.9*fade))
 draw_set_transform(Vector2.ZERO)

# 冲刺闪避身侧 2 条白色风压流线（短促渐隐）。
func _dash_wind(origin,k,facing,age):
 var prog=clampf(age/0.28,0.0,1.0)
 var a=clampf(1.0-prog*1.1,0.0,1.0)
 if a<=0.01:return
 for i in 2:
  var fi=float(i)
  var y=origin.y-(11.0+fi*12.0)*k
  var x0=origin.x-facing*(8.0+fi*3.0)*k
  var len_=(16.0+fi*5.0+10.0*prog)*k
  var x1=x0-facing*len_
  var dy=(-2.0+fi*4.0)*k
  draw_line(Vector2(x0,y),Vector2(x1,y+dy),Color(1.0,1.0,1.0,0.78*a),maxf(1.4,(2.6-fi*0.7)*k),true)
  draw_line(Vector2(x1,y+dy),Vector2(x1-facing*6.0*k,y+dy*1.6),Color(1.0,1.0,1.0,0.35*a),maxf(1.0,1.3*k),true)

# Q 持续态（雷电将军雷刃 / 玛薇卡爆发等）：轻盈浮空的元素能量拖尾。
func _q_trail(origin,k,facing,ec,uid,inten):
 var it=clampf(inten,0.2,1.0)
 for i in 5:
  var fi=float(i)
  var ph=fposmod(time*2.6+fi/5.0+float(uid)*0.17,1.0)
  var pos=origin+Vector2(-facing*(6.0+ph*30.0)*k,(-5.0-ph*15.0+sin(time*5.0+fi)*2.0)*k)
  var s=(4.6*(1.0-ph)*it+1.2)*k
  var c=Color(ec.r,ec.g,ec.b,0.56*(1.0-ph)*it).lerp(Color(1.0,0.96,0.82,0.58*(1.0-ph)*it),0.35)
  draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-s),pos+Vector2(s*0.8,0),pos+Vector2(0,s),pos+Vector2(-s*0.8,0)]),c)
 draw_arc(origin-Vector2(0,22.0*k),20.0*k+sin(time*4.0+float(uid))*1.5*k,0.2*PI,0.8*PI,12,Color(ec.r,ec.g,ec.b,0.42*it),maxf(1.2,2.0*k),true)

# 主角按住 Shift 疾跑：脚底扬起细小像素尘土（3 粒循环相位，向后上方飘散并淡出）。
func _sprint_dust(origin,k,facing,uid):
 for i in 3:
  var fi=float(i)
  var ph=fposmod(time*5.2+fi/3.0+float(uid)*0.37,1.0)
  var px=origin.x-facing*(5.0+ph*17.0)*k+sin(ph*7.0+fi*2.1)*1.6*k
  var py=origin.y-(1.0+ph*5.5)*k
  var sz=maxf(1.6,(3.4-1.8*ph)*k)
  draw_rect(Rect2(roundf(px-sz*.5),roundf(py-sz*.5),roundf(sz),roundf(sz)),Color(0.90,0.86,0.77,0.62*(1.0-ph)))

# 兼容 HEROES_TEX / TROOPS_TEX / ENEMIES_TEX 的原签名：按状态合成平滑变换与视觉反馈。
func draw_unit_sheet(tex,src_rect,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var facing=face_dir(u,1.0)
 var uid=int(u.uid) if u!=null else 0
 var k=draw_size/48.0
 var anim=not paused
 var ph=float(uid)*1.37
 var bob=0.0
 var rot=0.0
 var sx=1.0
 var sy=1.0
 var off=Vector2.ZERO
 var atk_age=-99.0
 var cast_age=-99.0
 var dash_age=-99.0
 var hurt_age=-99.0
 var q_on=false
 var ec=Color("fff1cf")
 if u!=null:
  atk_age=s.t-float(u.get("attack_at",-99.0))
  cast_age=s.t-float(u.get("cast_at",-99.0))
  dash_age=s.t-float(u.get("dash_at",-99.0))
  hurt_age=s.t-float(u.get("hurt_at",-99.0))
  ec=colour(clampi(int(u.get("f",0)),0,FLAG.size()-1))
  q_on=float(u.get("active",0.0))>s.t and (u.kind=="hero" or u.kind=="ruler")
 var walking=(u!=null and bool(u.get("walk",false)) and not paused)
 var sprint=(walking and u.uid==player.uid and Input.is_key_pressed(KEY_SHIFT))
 var in_dash=(u!=null and dash_age>=0.0 and dash_age<0.28)
 var in_cast=(u!=null and cast_age>=0.0 and cast_age<0.42)
 var in_atk=(u!=null and atk_age>=0.0 and atk_age<0.34)
 # 1) 待机：双频自然呼吸（胸廓起伏 + 极轻重心左右微晃），不同 uid 错开相位。
 if anim:
  var chest=sin(time*2.7+ph)*0.70+sin(time*1.13+ph*1.61+0.9)*0.30
  var sway=sin(time*0.86+ph*0.63+1.7)
  bob+=chest*0.55*k
  rot+=sway*0.016*facing
  sx=1.0-0.012*chest
  sy=1.0+0.026*chest
  off.x+=sway*0.9*k
 if floating:
  bob+=4.5+sin(time*3.2+float(uid)*0.7)*3.2
  rot+=sin(time*1.7+float(uid)*0.9)*0.03*facing
 # Q 持续态（雷电将军雷刃 / 玛薇卡爆发等）：保持轻盈浮空，能量拖尾在绘制后叠加。
 if q_on and not in_dash and not in_cast and not in_atk and anim:
  bob+=(3.4+sin(time*3.8+float(uid))*1.8)*k
  rot+=sin(time*2.1+float(uid)*0.6)*0.035*facing
 # 2) 行走 / 疾跑：落地压缩（sy=0.92, sx=1.07）→ 腾空伸展（bob=5.5px, sy=1.05, sx=0.96）的弹性两拍步态。
 if walking and not floating and not in_dash and not in_cast and not in_atk and anim:
  var cad=15.6 if sprint else 10.5
  var wph=time*cad+float(uid)*1.7
  var land=0.5+0.5*cos(2.0*wph)
  var air=1.0-land
  bob+=air*(6.4 if sprint else 5.5)*k
  sy=1.0+0.05*air-0.08*land
  sx=1.0-0.04*air+0.07*land
  rot+=(facing*(0.14+sin(wph)*0.02)) if sprint else (facing*(0.04+sin(wph)*0.045))
 # 3) 动作姿态：冲刺闪避 > 施法 > 三段式攻击（相对待机基准叠加，入场/退场零跳变）。
 var slash_par=-1
 var slash_prog=0.0
 var cast_active=false
 var cast_glow=0.0
 var hurt_fade=0.0
 if in_dash:
  var de=clampf((0.28-dash_age)/0.05,0.0,1.0)
  rot+=facing*0.30*de
  sx=lerpf(sx,1.24,de)
  sy=lerpf(sy,0.84,de)
  bob*=0.4
  off.x+=facing*3.0*k*de
 elif in_cast:
  # E / Q / R 技能施法姿态：跃起浮空 + 后仰蓄能 → 前倾释放 + 双层符文爆发光环 + 0.18s 高光轮廓。
  cast_active=true
  var cp=clampf(cast_age/0.42,0.0,1.0)
  bob+=sin(cp*PI)*12.0*k
  if cp<0.35:rot+=facing*(-0.13)*_sstep(cp/0.35)
  elif cp<0.65:rot+=facing*lerpf(-0.13,0.16,_sstep((cp-0.35)/0.30))
  else:rot+=facing*lerpf(0.16,0.0,_sstep((cp-0.65)/0.35))
  sy+=0.05*sin(cp*PI)
  sx-=0.03*sin(cp*PI)
  if cast_age<0.18:cast_glow=1.0-cast_age/0.18
 elif in_atk:
  # 三段式攻击：0.00–0.07 蓄力后拉 → 0.07–0.16 迅猛挥斩 → 0.16–0.34 弹性回势。
  var par=int(floor(float(u.get("attack_at",0.0))*10.0))%2
  var a=atk_age
  if a<0.07:
   var e=_sstep(a/0.07)
   off.x-=facing*5.0*k*e
   rot-=facing*0.16*e
   sx+=0.06*e
   sy-=0.08*e
  elif a<0.16:
   var w=clampf((a-0.07)/0.09,0.0,1.0)
   var l=1.0-pow(1.0-w,3.0)
   off.x+=facing*lerpf(-5.0,13.0,l)*k
   rot+=facing*lerpf(-0.16,0.24,l)
   sx+=lerpf(0.06,0.15,l)
   sy-=lerpf(0.08,0.09,l)
   # 连招奇偶交替微弧：奇=上劈（先扬后劈），偶=横斩（重心略沉）。
   if par==1:off.y-=sin(w*PI)*3.6*k
   else:off.y+=sin(w*PI)*1.4*k
  else:
   var w2=clampf((a-0.16)/0.18,0.0,1.0)
   var eb=cos(w2*PI*1.5)*pow(1.0-w2,2.0)
   off.x+=facing*13.0*k*eb
   rot+=facing*0.24*eb
   sx+=0.15*eb
   sy-=0.09*eb
  if a>=0.07 and a<0.17:
   slash_par=par
   slash_prog=clampf((a-0.07)/0.10,0.0,1.0)
 # 受击硬直与后仰：瞬间向后震退抖动 + 后仰 + 受击压缩 + 短暂高光闪白。
 if u!=null and hurt_age>=0.0 and hurt_age<0.18 and anim:
  var hf=1.0-clampf(hurt_age/0.18,0.0,1.0)
  off.x-=facing*5.0*k*hf
  rot-=facing*0.22*hf
  sx*=1.0-0.12*hf
  sy*=1.0+0.12*hf
  hurt_fade=hf
 var origin=(p+off-Vector2(0,bob)).round()
 var dst=Rect2(-draw_size*.5,-draw_size,draw_size,draw_size)
 # 施法脚下双层符文爆发光环（角色背后、贴地铺开）。
 if cast_active:_cast_halo_back(p,k,ec,cast_age)
 # 施法 0.18s 柔亮高光轮廓：放大叠层柔光剪影。
 if cast_glow>0.01:
  draw_set_transform(origin,rot,Vector2(facing*sx*1.11,sy*1.11))
  draw_texture_rect_region(tex,dst,src_rect,Color(ec.r,ec.g,ec.b,0.24*cast_glow))
  draw_set_transform(origin,rot,Vector2(facing*sx*1.055,sy*1.055))
  draw_texture_rect_region(tex,dst,src_rect,Color(1.0,0.97,0.88,0.36*cast_glow))
 draw_set_transform(origin,rot,Vector2(facing*sx,sy))
 draw_texture_rect_region(tex,dst,src_rect,tint)
 if hurt_fade>0.01:
  draw_texture_rect_region(tex,dst,src_rect,Color(1.0,0.98,0.95,0.62*clampf(hurt_fade*1.25,0.0,1.0)))
 draw_set_transform(Vector2.ZERO)
 # 身前叠加：冲刺风压流线 / 身周符文环 / 元素斩痕 / Q 能量拖尾 / 疾跑尘土。
 if in_dash:_dash_wind(origin,k,facing,dash_age)
 if cast_active:_cast_halo_front(origin-Vector2(0,24.0*k),k,ec,cast_age)
 if slash_par>=0:_slash_flash(origin,k,facing,ec,slash_par,slash_prog)
 if q_on:_q_trail(origin,k,facing,ec,uid,clampf(float(u.get("active",0.0))-s.t,0.0,0.5)/0.5)
 if sprint and not in_dash:_sprint_dust(origin,k,facing,uid)

func draw_hero_sprite(who,p,k,u=null,aura=false):
 var idx=clampi(who,0,7)
 var ec=colour(idx)
 if aura:
  draw_set_transform(p,0,Vector2(1,.42))
  draw_circle(Vector2.ZERO,k*15.5,Color(ec.r,ec.g,ec.b,0.14+0.05*sin(time*2.6)))
  draw_arc(Vector2.ZERO,k*15.0,0,TAU,32,Color(ec.r,ec.g,ec.b,0.48+0.16*sin(time*3.2)),1.5,true)
  draw_set_transform(Vector2.ZERO)
  # 3D 景深环绕光点：后半圈（sin(ang)<0）先画在角色背后，前半圈在角色绘制后叠加到身前。
  _hero_motes(p,k,idx,ec,false)
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_unit_sheet(hd_tex.get("heroes",HEROES_TEX),src,p,48.0*k,u)
 if aura:_hero_motes(p,k,idx,ec,true)

# 七神与主角周围的元素光点为 3D 景深环绕：按 sin(ang) 判定前后层级，并随景深缩放半径与亮度。
func _hero_motes(p,k,idx,ec,front):
 var n=6
 for mi in n:
  var ang=time*1.6+float(mi)*TAU/float(n)+float(idx)
  var depth=sin(ang)
  if (depth>=0.0)!=front:continue
  var mp=p+Vector2(cos(ang)*17.5*k,depth*6.8*k-7.0*k)
  var near=clampf((depth+1.0)*0.5,0.0,1.0)
  var r=(1.6+1.5*near)*clampf(k,.7,1.7)
  var a=0.40+0.52*near
  draw_circle(mp,r*1.9,Color(ec.r,ec.g,ec.b,0.20*a))
  draw_circle(mp,r,Color(ec.r,ec.g,ec.b,a))
  if front:draw_circle(mp,r*0.45,Color(1.0,0.98,0.9,0.85*a))

func draw_hero_bust(who,center,radius):
 var idx=clampi(who,0,7)
 var ec=colour(idx)
 draw_circle(center,radius,Color("081b23"))
 draw_circle(center,radius-2.0,Color(ec.r,ec.g,ec.b,0.14))
 draw_arc(center,radius,0,TAU,44,Color("d7b06a"),2.0,true)
 draw_arc(center,radius-3.2,0,TAU,44,Color(ec.r,ec.g,ec.b,0.45),1.2,true)
 var sz=radius*2.04
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 # 修长比例的 4 位女神（雷电将军 / 芙宁娜 / 玛薇卡 / 冰之女皇）：精准裁切上半身特写，让脸部与服饰填满圆形徽章。
 if idx in [2,4,5,6]:
  src=Rect2((idx%4)*128+18,floori(idx/4.0)*128+2,92,92)
 draw_texture_rect_region(hd_tex.get("heroes",HEROES_TEX),Rect2((center-Vector2(sz*.5,sz*.52)).round(),Vector2(sz,sz)),src)

func draw_enemy_sprite(slot,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var idx=clampi(slot,0,11)
 var src=Rect2((idx%4)*112,floori(idx/4.0)*112,112,112)
 draw_unit_sheet(hd_tex.get("enemies",ENEMIES_TEX),src,p,draw_size,u,tint,floating)

func draw_boss_sprite(u,p,k):
 var job=clampi(u.job,0,4)
 var ac=[Color("f7cf78"),Color("a97dff"),Color("6ef2ad"),Color("df698b"),Color("ff3d54")][job]
 draw_set_transform(p,0,Vector2(1,.42))
 draw_circle(Vector2.ZERO,k*(22.0 if job==4 else 18.0),Color(ac.r,ac.g,ac.b,0.18+0.06*sin(time*3.2)))
 draw_arc(Vector2.ZERO,k*(21.0 if job==4 else 17.5),0,TAU,36,Color(ac.r,ac.g,ac.b,0.72),2.0,true)
 draw_set_transform(Vector2.ZERO)
 if job==4:
  for ci in 5:
   var ang=time*1.35+ci*TAU/5.0
   var cp=p+Vector2(cos(ang)*26.0*k,sin(ang)*9.0*k-30.0*k+sin(time*2.8+ci)*4.0*k)
   var cs=5.0*clampf(k,.75,1.8)
   draw_rect(Rect2(cp-Vector2(cs*.5,cs*.5),Vector2(cs,cs)),Color("1a060e"))
   draw_rect(Rect2(cp-Vector2(cs*.5,cs*.5),Vector2(cs,cs)),Color("ff2b4a"),false,1.4)
  draw_enemy_sprite(0,p,64.0*k,u,Color.WHITE,true)
 elif job==0:draw_enemy_sprite(1,p,56.0*k,u,Color.WHITE,true)
 elif job==1:draw_enemy_sprite(2,p,56.0*k,u,Color.WHITE,true)
 elif job==2:draw_enemy_sprite(3,p,56.0*k,u,Color("d8ffea"),true)
 else:draw_enemy_sprite(3,p,56.0*k,u,Color("f0c6f5"),true)

func colour(f):return Color(FLAG[f])

func clockstr(t):
 var secs=maxi(0,ceili(t))
 return "%02d:%02d"%[secs/60,secs%60]

# Civ 6 分体视图的视觉取景偏移：把城市从整屏中心移到「左导航条—右侧建造抽屉」之间的亮堂中央区域。
func update_civ_shift():
 _civ_shift=Vector2(-128.0,-6.0) if screen=="map" and tab>=0 and panel_style(tab)=="civ_city" else Vector2.ZERO

# 东西向圆柱世界投影：X 轴以相机为参考按 SIZE.x 首尾循环（wrap_dx），Y 轴线性。
func point(p):return Vector2(wrap_dx(p.x, cam.x), p.y - cam.y) * zoom + Vector2(640.0, 334.0) + shake_vec + _civ_shift
func world(p):
 var w=(p - Vector2(640.0, 334.0) - shake_vec - _civ_shift) / zoom + cam
 return Vector2(fposmod(w.x, SIZE.x), clampf(w.y, 6.0, SIZE.y - 6.0))

func ring(p,r,c):
 draw_arc(p,r,0,TAU,40,c,2.0)

# ---- Wave 1：世界浮标改用深海磨砂玻璃微胶囊（圆角 + 淡金边 + 微投影），保持可读且不压场景 ----
func tag(msg,p,c,sz=14,hi=false):
 var previous=paper_mode
 paper_mode=false
 var text_=str(msg)
 var tw=font.get_string_size(text_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 if not ui.has("tag_pill"):
  var w=tw+16.0
  box(roundf(p.x-w*.5),p.y-12.0,w,24.0,Color("0a1d2aee"),Color("678088"))
  txt(text_,p.x,p.y,sz,c,1)
  paper_mode=previous
  return
 var pad=10.0 if sz>=15 else 8.0
 var w=tw+pad*2.0
 var h=maxf(23.0,float(sz)+11.0)
 var r=Rect2(roundf(p.x-w*.5),roundf(p.y-h*.5),roundf(w)+1.0,h)
 draw_style_box(ui["tag_pill_hi"] if hi else ui["tag_pill"],r)
 var tc=c
 if tc.v<0.42 and tc.a>0.5:tc=tc.lightened(0.52)
 draw_string(font,Vector2(roundf(p.x-tw*.5),roundf(p.y+sz*.36)),text_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tc)
 paper_mode=previous

func known_city(c):
 return c.f==s.who or c.idx<7 or c.get("visited",false)

func visible_unit(u):
 if u.get("asleep",false):return false
 if u.kind=="officer" and (u.post<0 or u.wounds>0 or (u.post>0 and u.ready)):return false
 if u.kind=="civilian":return false
 if u.f!=s.who and u.kind!="boss" and not sight.known(u.p):return false
 if u.kind=="den":return u.get("seen",false) and (u.get("abyss",false) or zoom>=.65)
 if u.kind=="beast" and u.base>0 and u.order!=6 and u.aim<0 and u.p.distance_squared_to(player.p)>200*200:
  var den=by_id.get(u.base)
  if den!=null and den.hp>0 and (not den.seen or (zoom<.65 and not den.abyss)):return false
 if u.kind=="ruler" or (u.kind=="envoy" and u.get("fatui",false)) or not fog or u.f>=8 or friend(s.who,u.f) or u.kind in ["cart","folk"]:return true
 var key=sector(u.p)
 for d in OFFSETS:
  if not observers.has(key+d):continue
  for z in observers[key+d]:
   var vr=260.0*progression.wonder_vision_mult()
   if z.p.distance_squared_to(u.p)<vr*vr:return true
 return false

func site_name(z):
 match z.kind:
  "nail":return PORT[z.i]+"之钉" if s.era<4 else PORT[z.i]+"传送门"
  "box":return "宝箱"
  "camp":return "小型魔物巢穴"
  "abyss":return "深渊传送门"
 return "古龙遗迹"

func smooth(u):
 if paused or tab>=0 or s.offer or s.won!="" or u.last_p.distance_squared_to(u.p)>800:return u.p
 return u.last_p.lerp(u.p,clampf((s.t-u.moved_at+rem)/u.motion_dt,0,1))

# ============================ Wave 1：HD-2D 纹理升精与统一投影 ============================
# 启动时执行一次（兼容 headless）：高精缩放素材走 Mipmap，低分原生像素素材 3× NEAREST 锐利升精后再生成 Mipmap。
func prepare_hd_textures():
 if not hd_tex.is_empty():return
 var hi={"heroes":HEROES_TEX,"troops":TROOPS_TEX,"enemies":ENEMIES_TEX,"palace":PALACE,"capitals_hd":CAPITALS_HD_TEX,"buildings":BUILDINGS_TEX,"towns":TOWNS_TEX,"citizens":CITIZENS_TEX,"props_hd":PROPS_HD_TEX,"court_hd":COURT_HD_TEX,"tech_emblems":TECH_EMBLEMS_TEX,"fauna":FAUNA,"wild":WILD_ATLAS}
 for key in hi:
  var t=make_mip_tex(hi[key])
  if t!=null:hd_tex[key]=t
 var lo={"tiles":tiles,"small":small,"sprites":sprites,"portraits":PORTRAITS}
 for key in lo:
  var t2=make_sharp_pixel_tex(lo[key],PX_SCALE)
  if t2!=null:hd_tex[key]=t2

func draw_prop_hd(slot,p,draw_size,flip=false,tint=Color.WHITE):
 var idx=clampi(slot,0,7)
 var tex=hd_tex.get("props_hd",PROPS_HD_TEX)
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_set_transform(p.round(),0,Vector2(-1.0 if flip else 1.0,1.0))
 draw_texture_rect_region(tex,Rect2(-draw_size*.5,-draw_size*.95,draw_size,draw_size),src,tint)
 draw_set_transform(Vector2.ZERO)

func draw_building_hd(slot,p,draw_size,tint=Color.WHITE):
 var idx=clampi(slot,0,7)
 var tex=hd_tex.get("buildings",BUILDINGS_TEX)
 var src=Rect2((idx%4)*160,floori(idx/4.0)*160,160,160)
 draw_texture_rect_region(tex,Rect2((p-Vector2(draw_size*.5,draw_size*.95)).round(),Vector2(draw_size,draw_size)),src,tint)

func draw_town_hd(slot,p,draw_size,tint=Color.WHITE):
 var idx=clampi(slot,0,7)
 var tex=hd_tex.get("towns",TOWNS_TEX)
 var src=Rect2((idx%4)*160,floori(idx/4.0)*160,160,160)
 draw_texture_rect_region(tex,Rect2((p-Vector2(draw_size*.5,draw_size*.95)).round(),Vector2(draw_size,draw_size)),src,tint)

func draw_citizen_hd(slot,p,draw_size,flip=false,tint=Color.WHITE,rot=0.0,sx=1.0,sy=1.0):
 var idx=clampi(slot,0,7)
 var tex=hd_tex.get("citizens",CITIZENS_TEX)
 var src=Rect2((idx%4)*96,floori(idx/4.0)*96,96,96)
 draw_set_transform(p.round(),rot,Vector2((-1.0 if flip else 1.0)*sx,sy))
 draw_texture_rect_region(tex,Rect2(-draw_size*.5,-draw_size*.95,draw_size,draw_size),src,tint)
 draw_set_transform(Vector2.ZERO)

# 统一左上光源地面投影：外层淡扩散 + 内层实接触影，自动随 zoom 缩放；rx/ry/offset 均为 zoom=1 时的逻辑像素。
func ground_shadow(p,rx,ry,alpha=0.34,offset=Vector2(4,2)):
 var a=clampf(alpha,0.0,1.0)
 if a<=0.01 or rx<=0.01 or ry<=0.01:return
 var zk=clampf(zoom,.55,3.4)
 var orx=rx+3.4
 var ory=ry+1.7
 var soff=offset*_dn_shadow
 draw_set_transform(p+soff*.72*zk,0,Vector2(1.0,ory/orx))
 draw_circle(Vector2.ZERO,orx*zk,Color(0.032,0.088,0.112,a*0.30))
 draw_set_transform(p+soff*zk,0,Vector2(1.0,ry/rx))
 draw_circle(Vector2.ZERO,rx*zk,Color(0.026,0.074,0.098,a))
 draw_set_transform(Vector2.ZERO)

# v1.0-rc2：大世界地脉之花（藏金 / 启示）——发光元素花瓣旋涡
func ley_art(kind, p, k, state, left, active):
 var col=Color("ffd36b") if int(kind)==0 else Color("7fd8ff")
 var col2=Color("fff3c4") if int(kind)==0 else Color("d8f4ff")
 var pulse=0.5+0.5*sin(time*2.6)
 draw_set_transform(p,0,Vector2(1,.55))
 draw_circle(Vector2.ZERO,(30.0+4.0*pulse)*k,Color(col.r,col.g,col.b,0.16+0.06*pulse))
 draw_arc(Vector2.ZERO,(32.0+5.0*pulse)*k,0,TAU,36,Color(col.r,col.g,col.b,0.55),2.0,true)
 draw_set_transform(Vector2.ZERO)
 for i in 6:
  var ang=time*0.9+i*TAU/6.0
  var r=(10.0+3.0*sin(time*2.0+i))*k
  var pp=p+Vector2(cos(ang)*r,sin(ang)*r*0.55-16.0*k+sin(time*2.4+i)*2.0*k)
  draw_set_transform(pp,ang,Vector2(1.0,0.55))
  draw_circle(Vector2.ZERO,5.2*k,Color(col.r,col.g,col.b,0.72))
  draw_circle(Vector2.ZERO,2.6*k,Color(col2.r,col2.g,col2.b,0.9))
  draw_set_transform(Vector2.ZERO)
 draw_line(p+Vector2(0,2*k),p-Vector2(0,14*k),Color(col.r,col.g,col.b,0.8),2.2*k)
 draw_circle(p-Vector2(0,15*k),5.0*k,col2)
 draw_circle(p-Vector2(0,15*k),2.4*k,Color("fff8e8"))
 if active:
  var frac=clampf(left/30.0,0.0,1.0)
  draw_arc(p-Vector2(0,6*k),26.0*k,-PI/2.0,-PI/2.0+TAU*frac,36,Color("ff9a6b"),3.0*k,true)

# ============================ 地图主绘制：地面层 → Y-Sort 实体层 → 顶层覆盖 ============================
func map_draw():
 selected_ids.clear()
 for uid in group_ids:selected_ids[uid]=true
 overlay_buf.clear()
 # 先同步昼夜相位与 Civ 6 取景偏移：投影 / 画面 / 悬停预览共用同一帧状态（不依赖调用顺序）。
 update_civ_shift()
 _daynight_update()
 var shm=shore.material as ShaderMaterial
 # 东西向圆柱循环：中/左/右三份底图与迷雾克隆分别放在 base_x / base_x - span_x / base_x + span_x，
 # 仅对与 [0..1280] 视口相交的副本设为 visible（极远缩小也严丝合缝无黑边）；列国全图（tab==6）全部隐藏。
 var base_x=(0.0 - cam.x) * zoom + 640.0 + shake_vec.x + _civ_shift.x
 var span_x=SIZE.x * zoom
 var base_y=(0.0 - cam.y) * zoom + 334.0 + shake_vec.y + _civ_shift.y
 var shore_scale=SIZE*zoom/land.get_size()
 var fog_scale=SIZE*zoom/Vector2(sight.GRID)
 var show_base=(tab!=6)
 # 数组顺序 [左克隆, 本体, 右克隆] 对应偏移 -span_x / 0 / +span_x：本体恒在 base_x，左克隆在 base_x - span_x，右克隆在 base_x + span_x。
 var shore_copies=[shore_l,shore,shore_r]
 for i in 3:
  var sp: Sprite2D=shore_copies[i]
  var sx=base_x+float(i-1)*span_x
  var svis=show_base and sx<1280.0 and sx+span_x>0.0
  sp.visible=svis
  if svis:
   sp.position=Vector2(sx,base_y)
   sp.scale=shore_scale
 if shm!=null:
  shm.set_shader_parameter("magnification",zoom)
  shm.set_shader_parameter("elapsed_time",time)
  shm.set_shader_parameter("detail_level",1.0 if cfg_quality>=1 else 0.0)
 # 战争迷雾已由 z_index=-1 的 fog_sprite 统一渲染（不再在地图里叠 40px 锯齿方块）；这里同步三份投影与共享着色器参数。
 var fog_copies=[fog_l,fog_sprite,fog_r]
 for i in 3:
  var fp: Sprite2D=fog_copies[i]
  var fx=base_x+float(i-1)*span_x
  var fvis=show_base and fx<1280.0 and fx+span_x>0.0
  fp.visible=fvis
  if fvis:
   fp.position=Vector2(fx,base_y)
   fp.scale=fog_scale
 var fgm=fog_sprite.material as ShaderMaterial
 if fgm!=null:
  fgm.set_shader_parameter("veil_tex",sight.texture())
  fgm.set_shader_parameter("elapsed_time",time)
  fgm.set_shader_parameter("detail_level",1.0 if cfg_quality>=1 else 0.0)
 # —— 地面层（贴地纹理与预警）——
 ground_art()
 highways()
 draw_districts()
 civ_territory_art()
 ground_lens()
 field_art()
 draw_trail()
 # —— Y-Sort 实体层（视口内全部立体对象按 sort_y 升序统一绘制）——
 collect_ysort()
 ysort_buf.sort_custom(_ysort_cmp)
 for item in ysort_buf:draw_ysort_item(item)
 # —— 顶层覆盖（名称浮标 / 血条 / 元素附着 / 悬赏定位 / 战斗弹道与像素粒子）——
 draw_overlay()
 civ_plot_preview()
 if s.t<bounty_pin_until and bounty_pin!=Vector2.ZERO and not paused:
  var bp=point(bounty_pin)
  var pu=0.5+0.5*sin(time*6.0)
  draw_arc(bp,22.0+6.0*pu,0,TAU,32,Color(1.0,0.82,0.45,0.85),2.5,true)
  draw_arc(bp,32.0+8.0*pu,0,TAU,32,Color(1.0,0.82,0.45,0.35),1.5,true)
  tag("悬赏目标",bp-Vector2(0,46),GOLD,13,true)
 combat_art()

# 最优路径预览（地面层）：
# - 陆地/普通地形：柔和鎏金虚线 + 星光点；公路高速段：更亮的暖金；跨海段：通透海蓝虚线；
# - 跨东西海缝按接缝交点拆段绘制，绝不画横穿大陆的错位直线；终点柔和呼吸光圈 + 预计抵达时间 ETA 胶囊。
func draw_trail():
 if observing:return
 var dest=roads.valid(player.dest,player.p)
 if roads.wrap_dist(player.p,dest)<12.0:return
 if last_hero!=Vector2.ZERO:return
 if point(player.p).distance_to(point(dest))<=24.0:return
 var c_now=roads.cell(player.p)
 var c_dest=roads.cell(dest)
 if not _trail_ready or _trail_cell!=c_now or _trail_dest_cell!=c_dest or roads.wrap_dist(_trail_dest,dest)>20.0 or _trail_rev!=roads.trade_rev:
  _trail_rebuild(dest,c_now,c_dest)
 if _trail_runs.is_empty():return
 var pulse=0.84+0.16*sin(time*3.2)
 for run in _trail_runs:
  _trail_piece(point(run[0]),point(run[1]),int(run[2]),pulse)
 var end=point(_trail_end)
 if Rect2(-40.0,-40.0,1360.0,800.0).has_point(end):
  var br=0.5+0.5*sin(time*3.4)
  draw_circle(end,12.0+4.0*br,Color(1.0,0.86,0.55,0.08+0.08*(1.0-br)))
  draw_arc(end,9.0+3.5*br,0.0,TAU,36,Color(1.0,0.88,0.58,0.50+0.38*(1.0-br)),2.0,true)
  draw_arc(end,4.6,0.0,TAU,24,Color(0.48,0.80,0.95,0.88),1.6,true)
  draw_circle(end,2.3,Color(1.0,0.95,0.82,0.96))
  if _trail_eta>0.0:
   var secs=maxi(1,roundi(_trail_eta))
   var etxt=("预计 %ds"%secs) if secs<60 else ("预计 %d分%02d秒"%[secs/60,secs%60])
   tag(etxt,Vector2(clampf(end.x,86.0,1194.0),clampf(end.y-36.0,88.0,694.0)),Color("ffe2a8"),12,false)

func _trail_rebuild(dest,c_now,c_dest):
 _trail_ready=true
 _trail_cell=c_now
 _trail_dest_cell=c_dest
 _trail_dest=dest
 _trail_rev=roads.trade_rev
 _trail_end=dest
 _trail_eta=0.0
 _trail_runs=[]
 var start=player.p
 var wps=roads.route(start,dest,true)
 trail_cache=wps
 trail_target=dest
 trail_origin=start
 var t=roads.path_time(start,wps,dest)
 if t>=INF:return
 _trail_eta=t/(120.0 if player.f==0 else 98.0)
 # 把路径展开为连续世界折线（跨缝处按最短环绕位移衔接），再按接缝交点与地形类型切段缓存
 var poly=PackedVector2Array()
 poly.append(start)
 var prev=start
 for p in wps:
  prev=prev+roads.wrap_delta(p-prev)
  poly.append(prev)
 prev=prev+roads.wrap_delta(dest-prev)
 poly.append(prev)
 _trail_end=prev
 var runs=[]
 for i in range(1,poly.size()):
  var a=poly[i-1]
  var b=poly[i]
  if a.distance_squared_to(b)<0.01:continue
  var parts=[]
  var k0=int(floor(a.x/SIZE.x))
  var k1=int(floor(b.x/SIZE.x))
  if k0!=k1 and absi(k1-k0)<=4 and absf(b.x-a.x)>0.001:
   var cur=a
   var ck=k0
   while ck!=k1:
    var nk=ck+(1 if k1>ck else -1)
    var seam_x=float(nk)*SIZE.x
    var tt=(seam_x-a.x)/(b.x-a.x)
    var sy=a.y+(b.y-a.y)*tt
    parts.append([cur,Vector2(seam_x,sy)])
    cur=Vector2(seam_x,sy)
    ck=nk
   parts.append([cur,b])
  else:parts.append([a,b])
  for part in parts:
   var pa:Vector2=part[0]
   var pb:Vector2=part[1]
   var seglen=pa.distance_to(pb)
   if seglen<0.5:continue
   var n=maxi(1,ceili(seglen/140.0))
   var run_start=pa
   var run_kind=-1
   for ci in n:
    var m=pa.lerp(pb,(float(ci)+0.5)/float(n))
    var tt2=roads.at(roads.cell(Vector2(fposmod(m.x,SIZE.x),clampf(m.y,0.0,SIZE.y))))
    var kind=0
    if tt2==1:kind=2
    elif tt2==5 or tt2==8:kind=1
    if kind!=run_kind:
     if run_kind>=0:runs.append([run_start,pa.lerp(pb,float(ci)/float(n)),run_kind])
     run_start=pa.lerp(pb,float(ci)/float(n))
     run_kind=kind
   runs.append([run_start,pb,run_kind])
 _trail_runs=runs

# 单段预览绘制：按地形类型配色（0 陆地/1 公路/2 海面），在接缝边缘自然收束，附星光流动点。
func _trail_piece(a:Vector2,b:Vector2,kind:int,pulse:float):
 var len=a.distance_to(b)
 if len<0.5:return
 if not Rect2(-28.0,-28.0,1336.0,776.0).intersects(Rect2(a,b-a).abs().grow(8.0)):return
 var base:Color
 var glow:Color
 var mote:Color
 var speed=34.0
 if kind==2:
  base=Color(0.30,0.76,1.0,0.92*pulse)
  glow=Color(0.04,0.20,0.40,0.38)
  mote=Color(0.76,0.95,1.0,0.95)
  speed=40.0
 elif kind==1:
  base=Color(1.0,0.80,0.36,0.98*pulse)
  glow=Color(0.46,0.28,0.05,0.42)
  mote=Color(1.0,0.94,0.72,1.0)
  speed=52.0
 else:
  base=Color(0.96,0.88,0.68,0.86*pulse)
  glow=Color(0.15,0.20,0.16,0.30)
  mote=Color(1.0,0.96,0.84,0.86)
  speed=34.0
 draw_line(a,b,glow,4.0)
 if len<3600.0:draw_dashed_line(a,b,base,2.4 if kind==1 else 2.0,7.0)
 else:draw_line(a,b,base,2.2)
 # 星光流动点（随 time 沿路径缓缓推进，公路段更亮更密）
 var dir=(b-a)/len
 var spacing=44.0 if kind==1 else 58.0
 var pos=fposmod(time*speed+float(absi(hash(Vector2i(a.round())))%17),spacing)
 while pos<len:
  var q=a+dir*pos
  draw_circle(q,1.55 if kind==1 else 1.15,mote)
  pos+=spacing

func _ysort_cmp(a,b):
 return float(a[0])<float(b[0])

# 收集当前视口裁剪框内全部立体对象：ysort_buf = [sort_y, kind, payload]
func collect_ysort():
 ysort_buf.clear()
 # 1) 树木与自然装饰（cached_decor 中 art >= 0）
 if zoom>=.42:
  for item in cached_decor:
   if int(item[1])<0:continue
   if not sight.known(item[0]):continue
   var q=point(item[0])
   if not Rect2(-30,40,1340,640).has_point(q):continue
   ysort_buf.append([item[0].y,"decor",item])
 # 2) 城市的城建建筑 / 施工工地 / 主城宫殿与城墙 / 居民
 for c in s.cities:
  if not known_city(c):continue
  var p=point(c.p).round()
  if not Rect2(-740,-690,2760,2100).has_point(p):continue
  var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
  if c.f==9:
   ysort_buf.append([c.p.y,"city_ruin",[c,p,k]])
   continue
  ysort_buf.append([c.p.y,"city",[c,p,k]])
  if zoom>=.49 and (c.f==s.who or c.get("visited",false)):
   for j in c.plots.size():
    var kind=occupant(c,j)
    if kind<0 or not sight.known(plot(c,j)):continue
    var b=point(plot(c,j)).round()
    if not Rect2(-90,0,1460,810).has_point(b):continue
    ysort_buf.append([plot(c,j).y,"plot",[c,j,kind,b,k]])
    var title=towns.name(kind)
    var loss=c.get("damage",{}).get(j,0)
    if loss>0:
     overlay_buf.append(["bar",b.x-23,b.y-52*k,46,4,1-loss/180.0,RED])
     if loss>=180:title+=" · 受损"
    var hover=mouse.distance_to(b-Vector2(0,18*k))<23*k
    if zoom>=1.05 or hover or kind==5 and zoom>.78:overlay_buf.append(["tag",title,Vector2(b.x,b.y+12),JADE if kind==5 else PAPER,13,false])
    if hover and sight.known(plot(c,j)):mouse_tip=title+"  ·  "+towns.land_name(c.land[j],plot(c,j))+towns.bonus(kind,c.land[j])+"   ·   "+CAPS[c.idx]
   for w in c.works:
    if w.site<0 or not sight.known(plot(c,w.site)):continue
    var build=point(plot(c,w.site))
    if not Rect2(-90,0,1460,810).has_point(build):continue
    ysort_buf.append([plot(c,w.site).y,"work",[w,build,zoom]])
    overlay_buf.append(["tag",towns.name(w.kind)+(" · 待建" if w.hold else "施工中"),build-Vector2(0,28),GOLD,13,false])
  if anchor_on(c):
   overlay_buf.append(["mark",p.x+(40.0 if c.idx<7 else 16.0)*k,p.y-(118.0 if c.idx<7 else 30.0)*k,Color("8fd8ff"),maxi(3,int(4*k))])
  if zoom>.68 and (c.f==s.who or c.get("visited",false)):
   collect_citizens(c)
  var civ_mode=tab>=0 and panel_style(tab)=="civ_city"
  var py=p.y-(178 if c.idx<7 else 53)*k-12
  if c.idx<7 and py<78:
   if zoom>=1.35:py=maxf(py,58.0)
   elif p.y>122 and p.y<560:py=p.y+24+12*k
  # Civ 6 城市视图去重：顶部 CIV_TOP 已完整展示当前聚焦城市，地图中央不再重复悬浮大名牌。
  if (zoom>.14 or c.idx<7 or c.idx==FREE_CITY or mouse.distance_to(p)<18) and not (civ_mode and c.idx==clampi(city,0,s.cities.size()-1)):
   overlay_buf.append(["tag",("◆ " if c.idx<7 else "")+CAPS[c.idx]+"  "+str(c.pop)+"人"+((" · "+industry.title(c)) if zoom>=.85 and industry.title(c)!="" else (" · 市政府" if zoom>=1.04 else "")),Vector2(p.x,py),colour(c.f),15 if c.idx<7 else 14,c.idx<7])
   if c.hp<c.maxhp:overlay_buf.append(["bar",p.x-32,py+13,64,4,c.hp/c.maxhp,RED])
  if city_hit(c,mouse):mouse_tip=CAPS[c.idx]+" · "+NAMES[c.f]+("   点击查看" if observing else "   靠近按 F 进入市政府")
 # 3) 仙灵柱与仙灵
 if zoom>=.33:
  for w in s.wisps:
   var wp=point(w.home)
   var wk=clampf(zoom,.65,2.5)
   if Rect2(-80,-80,1440,880).has_point(wp) and (w.seen or sight.known(w.home)):
    ysort_buf.append([w.home.y,"pillar",[w,wp,wk]])
    if zoom>.74:overlay_buf.append(["tag","仙灵柱",wp+Vector2(0,14),JADE,13,false])
   var pt=point(w.p)
   if w.mode!=2 and sight.known(w.p) and Rect2(-80,-80,1440,880).has_point(pt):
    ysort_buf.append([w.p.y,"wisp",[w,pt,wk]])
    if zoom>.85:overlay_buf.append(["tag","仙灵",pt+Vector2(0,10),JADE,13,false])
 # 4) 古龙遗迹 / 宝箱 / 天钉
 for z in s.spots:
  if not z.seen or (z.kind=="box" and not chest_visible(z)):continue
  if z.sealed or (z.done and (z.kind!="nail" or s.era<4)):continue
  var sp=point(z.p)
  if not Rect2(-90,0,1460,810).has_point(sp):continue
  var sk=clampf(zoom,.64,2.8)
  var sbob=0.0
  if z.kind=="nail":sbob=sin(time*2.0)*4.0
  if z.kind in ["abyss","camp"]:continue
  var spb=Vector2(sp.x,sp.y+sbob)
  if z.kind=="ruin":
   ysort_buf.append([z.p.y,"spot_ruin",[z,sp,sk]])
   if zoom>=.78:overlay_buf.append(["tag","古龙遗迹",sp+Vector2(0,16),JADE,14,false])
  elif z.kind=="box":
   ysort_buf.append([z.p.y,"spot_box",[z,sp,sk]])
  else:
   ysort_buf.append([z.p.y,"spot_nail",[z,sp,sk]])
  if mouse.distance_to(spb-Vector2(0,10))<32:mouse_tip=site_name(z)+" · 右键前往"
  if z.kind=="nail" and zoom>1:overlay_buf.append(["tag",site_name(z),spb+Vector2(0,19),RED if s.era==4 else PAPER,14,true])
 # 5) 大世界地脉之花（4 朵常驻：2 藏金 / 2 启示）
 for li in s.get("ley",[]).size():
  var lz=s.ley[li]
  if typeof(lz)!=TYPE_DICTIONARY:continue
  var lstate=str(lz.get("state","idle"))
  if lstate=="cleared":continue
  var lp=point(lz.p)
  if not Rect2(-80,-30,1440,810).has_point(lp):continue
  var lk=clampf(zoom,.62,2.4)
  var remain=maxf(0.0,float(lz.get("deadline",0.0))-s.t)
  ysort_buf.append([lz.p.y,"ley",[lz,lp,lk,lstate,remain]])
  var lname=progression.ley_name(lz.kind)
  var lcol=Color("ffd36b") if int(lz.get("kind",0))==0 else Color("8fe2ff")
  if lstate=="active":
   overlay_buf.append(["tag","%s · %d 秒"%[lname,ceili(remain)],lp-Vector2(0,48*lk),GOLD,13,true])
   if mouse.distance_to(lp-Vector2(0,16*lk))<34*lk:mouse_tip="%s · 清剿剩余荒野守卫（%d 秒）"%[lname,ceili(remain)]
  else:
   if zoom>=.5 or mouse.distance_to(lp-Vector2(0,16*lk))<30*lk:
    overlay_buf.append(["tag",lname,lp-Vector2(0,48*lk),lcol,13,false])
   if mouse.distance_to(lp-Vector2(0,16*lk))<34*lk:
    mouse_tip="%s · 靠近按 F 激活，30 秒内清剿守卫可获奖励"%lname
 # 6) 所有可见单位（英雄 / 士兵 / 执政神 / 怪物 / Boss / 商队 / 信使 / 拓城队 / 学者 / 棕熊 / 耕地机等；居民已随城建收集）
 collect_units()

func collect_citizens(c):
 for a in c.people:
  if a.mode not in [1,3,5,6,7]:continue
  var loc=towns.location(a)
  if c.f!=s.who and not sight.known(loc):continue
  if c.idx<7 and Rect2(c.p-Vector2(90,173),Vector2(180,168)).has_point(loc):continue
  var p=point(loc)
  if a.hp<50:overlay_buf.append(["bar",p.x-12,p.y-20*zoom,24,3,a.hp/50.0,RED])
  if not Rect2(-25,42,1330,600).has_point(p):continue
  ysort_buf.append([loc.y,"citizen",[a,p]])
  var pj=p+Vector2(a.id%9-4,(0 if a.mode==7 else absf(sin(s.t*8+a.id))*2)+(a.id%5-2))
  if a.vision:overlay_buf.append(["mark",pj.x,pj.y-16*zoom,GOLD,4])
  if mouse.distance_to(pj-Vector2(0,6))<8:mouse_tip="居民 %d · "%a.id+towns.MODE[a.mode]+"  生命 %d / 50"%a.hp+("  神之眼" if a.vision else "")

# 单位 LOD 判定：1=超大规模军团简化绘制；-1=腾空隐身；2=极小缩放色点；0=完整绘制（巢穴/深渊门始终完整）
func unit_lod(u,p,hero):
 if s.units.size()>290 and u.kind=="army" and u.mark<0 and u.shield<=0 and mouse.distance_squared_to(p)>1100:return 1
 if hero and u.f==5 and u.active>s.t+14.64:return -1
 if zoom<.48 and not hero and u.kind!="boss" and u.kind!="den":return 2
 return 0

func collect_units():
 for u in s.units:
  if u.hp<=0:continue
  var wp=smooth(u)
  var p=point(wp).round()
  if not Rect2(-60,-5,1400,795).has_point(p) or not visible_unit(u):continue
  var hero=u.uid==player.uid
  var lod=unit_lod(u,p,hero)
  if lod<0:continue
  ysort_buf.append([wp.y,"unit",u])
  if lod==1:
   var bp=p
   if u.walk:bp.y-=absf(sin(time*10.0+u.uid))*3.0
   if selected_ids.has(u.uid):overlay_buf.append(["rect",bp.x-11,bp.y,22,2,JADE])
   if u.hp<u.maxhp:overlay_buf.append(["bar",bp.x-10,bp.y+2,20,3,u.hp/u.maxhp,colour(u.f)])
   else:overlay_buf.append(["rect",bp.x-5,bp.y+1,10,2,colour(u.f)])
   continue
  if lod==2:continue
  if u.kind=="den":
   var z=zoom
   var d_abyss=bool(u.get("abyss",false))
   overlay_buf.append(["bar",p.x-31,p.y+4,62,5,u.hp/u.maxhp,RED])
   overlay_buf.append(["tag",("棕熊山洞 " if u.get("cave",false) else (("深渊传送门 " if u.get("opened",false) else "封闭的深渊门 ") if d_abyss else ("袭击型巢穴 " if u.get("raider",false) else "留守型巢穴 ")))+str(ceili(u.hp)),p-Vector2(0,(82 if d_abyss else 39)*z+12),RED,14,false])
   if u.mark>=0:overlay_buf.append(["elem",p-Vector2(0,48*z),u.mark,clampf(z,.85,1.30)])
   continue
  collect_unit_overlay(u,p,hero)

# 单位本体绘制类别（与原始地图绘制分支一一对应，供绘制与顶层浮标共用同一落点）
func unit_body_kind(u,hero):
 if u.has("species"):return "species"
 match u.kind:
  "settler":return "settler"
  "ruler":return "ruler"
  "scholar":return "scholar"
  "spirit":return "spirit"
 if terrain(u.p)==1:return "water"
 if hero:return "hero"
 match u.kind:
  "army":return "army"
  "beast":return "beast"
  "folk":return "folk"
  "officer":return "officer"
  "boss":return "boss"
  "shade":return "shade"
 return "traveler"

# 行走起伏（只影响屏幕绘制点，不改世界 sort_y）
func unit_bob_p(u,bk,p):
 match bk:
  "species":
   if u.walk and not paused:p.y-=absf(sin(time*10.0+u.uid))*4.0
  "settler","folk","traveler":
   if u.walk and not paused:p.y-=absf(sin(time*10.0+u.uid))*3.0
  "water":
   if u.walk and not paused:p.y-=absf(sin(time*8.0+u.uid))*2.5
 return p

# 浮空强度 0..1：用于缩小并淡化浮空单位的地面接触影
func unit_float_hover(u):
 var h=clampf((4.5+sin(time*3.2+int(u.uid)*0.7)*3.2)/7.7,0.0,1.0)
 match u.kind:
  "spirit","boss":return h
  "beast":return h if (u.get("abyss",false) and int(u.job)==1) else 0.0
  "den":return 0.5 if u.get("abyss",false) else 0.0
 return 0.0

func collect_unit_overlay(u,p,hero):
 var z=zoom
 var k=clampf(z,.98,2.6)*(1.28 if hero or u.kind=="boss" else .85)
 var c=colour(u.f)
 if u.has("species"):
  frontier_overlay(u,unit_bob_p(u,"species",p),k)
  return
 var bk=unit_body_kind(u,hero)
 var bp=unit_bob_p(u,bk,p)
 if u.get("merchant",false) and u.f==s.who and z>=.66:overlay_buf.append(["tag","商人",bp-Vector2(0,34.0*k),GOLD,13,false])
 if u.kind=="cart" and u.has("passengers"):overlay_buf.append(["tag","迁居  16 人",bp-Vector2(0,34.0*k),GOLD,13,false])
 if u.kind=="envoy" and u.get("fatui",false):
  var et="愚人众使团"
  if int(u.get("carry_gnosis",-1))>=0:et="愚人众 · 携带"+story.ELE_NAMES[u.carry_gnosis]+"神之心"
  overlay_buf.append(["tag",et,bp-Vector2(0,40.0*k),Color("d48cff"),13,false])
 if u.kind=="beast" and u.element>=0:overlay_buf.append(["mark",bp.x-15.0*k,bp.y-30.0*k,colour(u.element),4])
 if u.mark>=0:overlay_buf.append(["elem",bp+Vector2(16.0*k,-34.0*k),u.mark,clampf(k,.85,1.30)])
 if u.blessing>s.t or u.haste>s.t or u.regen>s.t:overlay_buf.append(["mark",bp.x-15.0*k,bp.y-24.0*k,colour(5 if u.blessing>s.t else (0 if u.haste>s.t else 4)),6])
 if hero:
  overlay_buf.append(["mark",bp.x,bp.y-53.0*k+sin(time*3.0)*3.0,INK,9])
  overlay_buf.append(["mark",bp.x,bp.y-53.0*k+sin(time*3.0)*3.0,GOLD,6])
  if progression.awe_active():
   overlay_buf.append(["tag","神明威压",bp-Vector2(0,88.0*k+10.0),Color("ffd77a"),13,true])
 elif u.kind=="officer":
  if (u.f==s.who or not fog) and z>=1.3 and (u.p.distance_to(player.p)>32 or u.wounds>0):overlay_buf.append(["tag",(u.tag if u.wounds<=0 else "休养"),bp+Vector2(0,17),colour(u.f),13,false])
 elif u.kind=="boss":overlay_buf.append(["tag",GODS[u.job],bp-Vector2(0,(70 if u.job==4 else 62)*k),RED,14,true])
 if u.kind=="settler":overlay_buf.append(["tag","拓城队 · 32人",bp-Vector2(0,68.0*k),GOLD,14,false])
 elif u.kind=="ruler":
  overlay_buf.append(["mark",bp.x,bp.y-k*70.0,colour(u.f),7])
  overlay_buf.append(["tag",ELE[u.f]+"神",bp-Vector2(0,70.0*k+18.0),colour(u.f),14,false])
 if u.kind=="army":
  overlay_buf.append(["bar",bp.x-12,bp.y+4,24,4,u.hp/u.maxhp,c])
  if u.vision:overlay_buf.append(["mark",bp.x,bp.y-42.0*k,colour(u.element),5])
 if u.hp<u.maxhp:
  var bh=66.0 if (u.kind=="boss" and u.job==4) else (58.0 if u.kind=="boss" else (50.0 if hero else (48.0 if u.kind=="beast" else 40.0)))
  overlay_buf.append(["bar",bp.x-18.0,bp.y-bh*k,36,4,u.hp/u.maxhp,RED if enemy(u.f,s.who) else JADE])
 if mouse.distance_to(bp-Vector2(0,9.0*k))<20:
  mouse_tip=NAMES[u.f]+" · "+(soldier_name(u) if u.kind=="army" else {"settler":"拓城队","ruler":"执政神","spirit":"水精灵","scholar":"学者","officer":u.tag,"beast":(["深渊斗士","深渊弓手","深渊投手"] if u.get("abyss",false) else ["丘丘人","丘丘人弓箭手","丘丘人投掷手"])[mini(u.job,2)],"boss":GODS[mini(u.job,4)],"envoy":"信使","cart":"迁居商队 · 16 人" if u.has("passengers") else "商队","hero":"旅者","folk":"难民","shade":"侵蚀者"}[u.kind])+"   生命 %d"%u.hp+("  "+battle.rank_name(u)+("·"+battle.elite_name(u.f) if u.get("elite",false) else "") if u.kind=="army" else "")+("   "+ELE[u.mark]+"附着 %ds"%ceili(u.aura_end-s.t) if u.mark>=0 else "")

# 顶层覆盖绘制（后画，不被树/屋顶遮挡）
func draw_overlay():
 for o in overlay_buf:
  match o[0]:
   "tag":tag(o[1],o[2],o[3],o[4],o[5])
   "elem":elem_badge(o[1],o[2],o[3])
   "bar":bar(o[1],o[2],o[3],o[4],o[5],o[6])
   "mark":mark(o[1],o[2],o[3],o[4])
   "rect":box(o[1],o[2],o[3],o[4],o[5])

# 元素附着徽标：元素色菱形 + 短字（替代生硬文字框，混战时不挡角色）
func elem_badge(p,mark_id,sc=1.0):
 var idx=clampi(int(mark_id),0,ELE.size()-1)
 var c=colour(idx)
 var pp=p.round()
 var r=8.4*clampf(sc,.78,1.28)
 var outer=PackedVector2Array([pp+Vector2(0,-r-1.8),pp+Vector2(r+1.8,0),pp+Vector2(0,r+1.8),pp+Vector2(-r-1.8,0),pp+Vector2(0,-r-1.8)])
 draw_colored_polygon(PackedVector2Array([outer[0],outer[1],outer[2],outer[3]]),Color(0.035,0.09,0.125,0.94))
 draw_polyline(outer,c,1.8,true)
 var ri=r-2.6
 var inner=PackedVector2Array([pp+Vector2(0,-ri),pp+Vector2(ri,0),pp+Vector2(0,ri),pp+Vector2(-ri,0)])
 draw_colored_polygon(inner,Color(c.r,c.g,c.b,0.94))
 draw_line(pp+Vector2(-ri*.42,-ri*.42),pp+Vector2(0,-ri+1.4),Color(1,1,1,0.48),1.0)
 var fs=maxi(9,int(roundf(11.0*clampf(sc,.85,1.20))))
 var ch=ELE[idx]
 var tw=font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 draw_string(font,Vector2(roundf(pp.x-tw*.5),roundf(pp.y+fs*.36)),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("071a23"))

# ============================ Y-Sort 实体绘制分发 ============================
func draw_ysort_item(item):
 match item[1]:
  "decor":draw_decor_entity(item[2])
  "plot":draw_plot_entity(item[2])
  "work":draw_work_entity(item[2])
  "city":draw_city_entity(item[2])
  "city_ruin":draw_city_ruin_entity(item[2])
  "citizen":draw_citizen_entity(item[2])
  "spot_ruin":draw_spot_ruin(item[2])
  "spot_box":draw_spot_box(item[2])
  "spot_nail":draw_spot_nail(item[2])
  "ley":draw_ley_entity(item[2])
  "pillar":draw_pillar_entity(item[2])
  "wisp":draw_wisp_entity(item[2])
  "unit":draw_unit_entity(item[2])

func draw_decor_entity(item):
 var p=point(item[0])
 var sc=float(item[2])
 ground_shadow(p,12.0*sc,4.6*sc,0.30,Vector2(3.2*sc+0.6,1.4*sc+0.4))
 local_sprite(int(item[1]),p,zoom*sc)

func draw_plot_entity(pl):
 var kind=int(pl[2])
 var b=pl[3]
 var k=float(pl[4])
 ground_shadow(b,22.0,8.5,0.32,Vector2(4.6,2.0))
 var bslot={0:0,1:1,2:2,3:3,4:4,5:5,7:6}.get(kind,-1)
 if bslot>=0:draw_building_hd(bslot,b,64.0*k)
 else:tile(kind,b,k*.87)
 # v1.1 活态城建微动效（纯像素绘制，零额外贴图；仅精致画质）
 if cfg_quality>=1:
  if kind==0:_farm_fx(b,k)
  elif kind==2:_mine_fx(b,k)
  elif kind==5:_barracks_fx(b,k)

# HD 烘焙建筑格为 160×160，以 64k 绘制：锚点左上角 = b + (-32,-60.8)k，瓦片坐标 → b + (0.4u-32, 0.4v-60.8)k。
func _mine_fx(b,k):
 # 炉口呼吸暖光 + 双烟囱持续飘出的 3 颗像素烟缕（灰白渐暖橙）
 var pulse=0.5+0.5*sin(time*3.6+b.x*0.031)
 draw_set_transform(b+Vector2(-3.4*k,-12.5*k),0,Vector2(1,0.58))
 draw_circle(Vector2.ZERO,20.0*k,Color(1.0,0.55,0.22,0.09+0.05*pulse))
 draw_circle(Vector2.ZERO,11.5*k,Color(1.0,0.80,0.42,0.12+0.06*pulse))
 draw_set_transform(Vector2.ZERO)
 for i in 3:
  var ph=fposmod(time*0.33+float(i)/3.0+b.x*0.021+b.y*0.017,1.0)
  var left_chimney=(i%2==0)
  var cx=(-8.0 if left_chimney else 3.8)*k+sin(ph*5.2+i*1.7+time*0.8)*3.4*k*ph
  var cy=-50.5*k-ph*22.0*k
  var sz=lerpf(2.1,4.3,ph)*k
  var col=Color(0.90,0.92,0.90).lerp(Color(0.98,0.70,0.44),clampf(1.0-ph*1.7,0.0,1.0)*0.62)
  col.a=(1.0-ph)*0.62
  var sxp=roundf(b.x+cx-sz*.5)
  var syp=roundf(b.y+cy-sz*.5)
  draw_rect(Rect2(sxp,syp,maxf(2.0,roundf(sz)),maxf(2.0,roundf(sz))),col)
  if ph<0.55:
   draw_rect(Rect2(sxp-sz*.35,syp+sz*.2,maxf(1.0,roundf(sz*.55)),maxf(1.0,roundf(sz*.5))),Color(col.r,col.g,col.b,col.a*0.6))

func _farm_fx(b,k):
 # 像素风车微影：绕风车轴缓缓旋转的四叶草白帆，半透明叠加在 HD 风车上
 var hub=b+Vector2(-15.6*k,-41.8*k)
 var ang=time*1.15+b.x*0.017
 var bl=17.2*k
 for i in 4:
  var a=ang+float(i)*PI*.5
  var dir=Vector2(cos(a),sin(a))
  var tip=hub+dir*bl
  draw_line(hub+Vector2(0.8*k,1.2*k),tip+Vector2(0.8*k,1.2*k),Color(0.08,0.15,0.18,0.18),maxf(1.0,2.8*k))
  draw_line(hub,tip,Color(0.97,0.93,0.82,0.40),maxf(1.0,2.0*k))
  var side=dir.orthogonal()
  draw_line(hub+dir*bl*.36-side*2.4*k,hub+dir*bl*.70+side*2.4*k,Color(0.93,0.89,0.78,0.26),maxf(1.0,1.5*k))
  draw_rect(Rect2(roundf(tip.x-1.1*k),roundf(tip.y-1.1*k),maxf(1.5,2.2*k),maxf(1.5,2.2*k)),Color(1.0,0.96,0.84,0.46))
 draw_rect(Rect2(roundf(hub.x-1.7*k),roundf(hub.y-1.7*k),maxf(2.0,3.4*k),maxf(2.0,3.4*k)),Color("6b4c32"))
 draw_rect(Rect2(roundf(hub.x-0.8*k),roundf(hub.y-0.8*k),maxf(1.0,1.6*k),maxf(1.0,1.6*k)),Color("d7b277"))
 # 麦浪微光点：随轻风起伏明灭
 for w in 3:
  var wph=sin(time*1.7+float(w)*2.1+b.x*0.03)
  var gx=b.x+(-23.0+float(w)*11.0)*k+sin(time*1.05+float(w)+b.y*0.02)*1.8*k
  var gy=b.y+(-9.0-absf(wph)*3.2+float(w)*1.5)*k
  draw_rect(Rect2(roundf(gx),roundf(gy),maxf(1.0,1.6*k),maxf(1.0,1.6*k)),Color(1.0,0.88,0.46,0.26+0.30*(0.5+0.5*wph)))

func _barracks_fx(b,k):
 # 兵营顶部 3 帧像素小旗：随风摆动并覆盖烘焙静态旗面
 var fr=int(floor(fposmod(time*5.4+b.x*0.023,3.0)))
 var waves=BARACK_WAVES[fr]
 var px=b.x+0.2*k
 var py=b.y-58.6*k
 draw_rect(Rect2(roundf(px-1.0*k),roundf(py-1.5*k),maxf(1.5,2.0*k),12.8*k),Color("4a3a32"))
 draw_rect(Rect2(roundf(px-1.0*k),roundf(py-2.4*k),maxf(2.0,2.8*k),maxf(2.0,2.8*k)),Color("ffd57c"))
 var cloth=Color("d94b4c")
 var cloth_lit=Color("ef6b5c")
 var gold=Color("ffd07c")
 for seg in 3:
  var wv=float(waves[seg])
  var sx=px+0.6*k+float(seg)*4.8*k
  var sy=py+wv*k
  var sh=10.4*k
  draw_rect(Rect2(roundf(sx),roundf(sy),maxf(2.0,5.0*k),maxf(2.0,sh)),cloth_lit if seg==1 else cloth)
  draw_rect(Rect2(roundf(sx),roundf(sy),maxf(2.0,5.0*k),maxf(1.0,1.4*k)),gold)
  draw_rect(Rect2(roundf(sx),roundf(sy+sh-maxf(1.0,1.2*k)),maxf(2.0,5.0*k),maxf(1.0,1.2*k)),Color(0.55,0.16,0.14,0.62))
 # 白色小徽记像素
 draw_rect(Rect2(roundf(px+7.0*k),roundf(py+3.8*k+float(waves[1])*0.5*k),maxf(1.5,2.4*k),maxf(1.5,2.4*k)),Color(1.0,0.95,0.86,0.92))

func draw_work_entity(wk):
 var w=wk[0]
 var build=wk[1]
 var z=float(wk[2])
 ground_shadow(build,14.0,5.6,0.22,Vector2(3.2,1.4))
 var pu=0.5+0.5*sin(time*3.4+build.x*0.045)
 draw_set_transform(build,0,Vector2(1,0.55))
 draw_circle(Vector2.ZERO,(14.0+3.0*pu)*z,Color(1.0,0.81,0.47,0.10))
 draw_set_transform(Vector2.ZERO)
 ring(build,20.0*z,GOLD)
 # 轻量脚手架像素：三根木桩 + 上下横梁 + 小旗（待建为青灰旗、施工中为金旗），位于标签下方
 var u=z
 var wood=Color("7d5a37")
 box(build.x-15.0*u,build.y-8.5*u,3.4*u,10.5*u,wood)
 box(build.x-1.7*u,build.y-9.5*u,3.4*u,11.5*u,wood)
 box(build.x+11.6*u,build.y-8.5*u,3.4*u,10.5*u,wood)
 box(build.x-16.5*u,build.y-10.5*u,33.0*u,2.8*u,Color("c79a5e"))
 box(build.x-12.5*u,build.y-6.5*u,25.0*u,2.0*u,Color("9a7146"))
 box(build.x+15.2*u,build.y-13.5*u,1.8*u,14.5*u,Color("5c4530"))
 box(build.x+16.6*u,build.y-13.5*u,8.0*u,5.0*u,Color("b4c6cc") if w.hold else Color("ffce78"))

func draw_city_entity(ct):
 var c=ct[0]
 var p=ct[1]
 var k=float(ct[2])
 var cap=c.idx<7
 if cap:
  ground_shadow(p-Vector2(0,3.0*k),66.0,22.0,0.34,Vector2(7.0,3.0))
  palace(c.idx,p,k)
 elif c.idx==FREE_CITY:
  ground_shadow(p-Vector2(0,2.0*k),36.0,13.0,0.32,Vector2(5.2,2.2))
  palace(7,p,k*.56)
 else:
  var reg=c.f if c.f<7 else clampi(regions.location(c.p),0,6)
  ground_shadow(p-Vector2(0,1.5*k),26.0,10.0,0.32,Vector2(4.5,2.0))
  draw_town_hd(reg,p,78.0*k)
 if c.build[4]>0:
  var wp=p+Vector2(0,8.0*k)
  if cap:
   ground_shadow(wp-Vector2(0,2.0*k),40.0,13.0,0.24,Vector2(5.0,2.2))
   draw_building_hd(4,wp,94.0*k)
  else:
   ground_shadow(wp-Vector2(0,1.0*k),24.0,9.0,0.24,Vector2(4.0,1.8))
   draw_building_hd(4,wp,60.0*k)

func draw_city_ruin_entity(ct):
 var p=ct[1]
 var k=float(ct[2])
 ground_shadow(p,24.0,9.2,0.28,Vector2(4.4,1.9))
 draw_prop_hd(0,p,72.0*k)

func draw_citizen_entity(cz):
 var a=cz[0]
 var p=cz[1]+Vector2(a.id%9-4,a.id%5-2)
 ground_shadow(p,6.2,2.6,0.25,Vector2(2.2,1.0))
 var cslot=a.id%7
 if a.mode==5:cslot=5
 elif a.mode==3:cslot=[0,1,2][a.id%3]
 var flip=((a.id+int(s.t*0.25))%2)==1 if a.mode!=7 else (a.id%2==1)
 var bob=0.0
 var rot=0.0
 var sx=1.0
 var sy=1.0
 if paused:bob=0.0
 elif a.mode==3:
  # 劳作状态：节奏性弯腰 / 挥锤前倾（一拍 0.63s：抬身蓄力 → 前倾落下 → 回弹起身）。
  var wp=fposmod(s.t*1.58+float(a.id)*0.37,1.0)
  var strike=wp*wp*(3.0-2.0*wp) if wp<0.62 else 1.0-(wp-0.62)/0.38
  rot=(-1.0 if flip else 1.0)*0.21*strike
  bob=sin(wp*PI)*1.3
  sy=1.0-0.065*strike
  sx=1.0+0.05*strike
 elif a.mode!=7:
  # 行走状态：双拍步态 + 弹性落地微压缩（落脚瞬间压低拉宽再回弹）。
  var bobs=absf(sin(s.t*8.5+float(a.id)))
  var land=1.0-bobs
  bob=bobs*2.4
  sy=1.0-0.055*land*land
  sx=1.0+0.045*land*land
 draw_citizen_hd(cslot,p-Vector2(0,bob),28.0*zoom,flip,Color.WHITE,rot,sx,sy)

func draw_spot_ruin(sp):
 var p=sp[1]
 ground_shadow(p,20.0,8.0,0.28,Vector2(4.2,1.8))
 tile(10,p,float(sp[2]))

func draw_spot_box(sp):
 var p=sp[1]
 var k=float(sp[2])
 ground_shadow(p,8.6,3.5,0.28,Vector2(2.8,1.2))
 sprite91(11,p-Vector2(0,10.0*k),33.0*k)

func draw_spot_nail(sp):
 var p=sp[1]
 var k=float(sp[2])
 var bp=p+Vector2(0,sin(time*2.0)*4.0)
 ground_shadow(p,10.0,4.0,0.22,Vector2(2.0,1.0))
 ring(bp,14.0*k+sin(time*3.0)*3.0,RED if s.era==4 else Color("77e5ff"))
 draw_prop_hd(1,bp,70.0*k)

func draw_ley_entity(ld):
 var lz=ld[0]
 var lp=ld[1]
 var lk=float(ld[2])
 var lstate=str(ld[3])
 ground_shadow(lp,15.0,6.2,0.26,Vector2(3.6,1.6))
 ley_art(int(lz.get("kind",0)),lp,lk,lstate,float(ld[4]),lstate=="active")

func draw_pillar_entity(pd):
 var w=pd[0]
 var p=pd[1]
 var k=float(pd[2])
 ground_shadow(p,14.0,5.6,0.26,Vector2(3.6,1.6))
 sprite91(9 if w.mode==2 else 8,p-Vector2(0,32.0*k),72.0*k)
 if w.mode==2:
  var core=p-Vector2(0,49.0*k)
  draw_circle(core,(15.0+2.0*sin(time*2.4))*k,Color("14eaff28"))
  draw_circle(core,7.0*k,Color("9effff52"))
 if w.mode!=2:
  var direction=w.home.direction_to(w.p)
  for i in 6:
   var x=p-Vector2(0,49.0*k)+direction*k*(12+i*8+fmod(time*18,8))
   draw_circle(x,5.0*k,Color("43ddff42"))
   draw_circle(x,2.0*k,Color("9dffff"))

func draw_wisp_entity(wd):
 var w=wd[0]
 var pt=wd[1]
 var k=float(wd[2])
 var center=pt-Vector2(0,(26.0+sin(time*3.4)*4.0)*k)
 var left=w.p.x>w.home.x
 ground_shadow(pt,7.0,2.9,0.16,Vector2(1.8,0.9))
 draw_circle(center,18.0*k,Color("1be9ff29"))
 for j in 4:
  var d=fmod(time*12+j*5,20)
  var trail=center+Vector2((1 if left else -1)*(13+d),sin(d*.28+j)*6+4)*k
  draw_circle(trail,k*(2.0-d*.06),Color("afffffaa"))
 sprite91(10,center,47.0*k,left)

func draw_den_entity(u,p):
 var z=zoom
 if u.get("cave",false):
  ground_shadow(p,19.0,7.6,0.30,Vector2(4.2,1.8))
  sprite91(3,p-Vector2(0,23.0*z),76.0*z)
 elif bool(u.get("abyss",false)):
  ground_shadow(p,19.0,7.5,0.26,Vector2(3.8,1.7))
  if bool(u.get("opened",false)):abyss_art(p,z)
  else:
   draw_prop_hd(7,p,78.0*z)
   ring(p-Vector2(0,46.0*z),16.0*z,Color("9475d7"))
 else:
  ground_shadow(p,16.0,6.4,0.30,Vector2(3.8,1.6))
  tile(11,p,clampf(z*.74,.52,2.1))

func draw_unit_entity(u):
 var p=point(smooth(u)).round()
 var hero=u.uid==player.uid
 var lod=unit_lod(u,p,hero)
 if lod<0:return
 if lod==1:
  var scale=clampf(zoom,.78,2.6)*.85
  var gp=p
  if u.walk:p.y-=absf(sin(time*10.0+u.uid))*3.0
  ground_shadow(gp,7.6,3.2,0.28,Vector2(2.6,1.1))
  soldier(u.f,u.job,p,scale)
  return
 if lod==2:
  draw_circle(p,3,colour(u.f))
  return
 if u.kind=="den":
  draw_den_entity(u,p)
  return
 var k=clampf(zoom,.98,2.6)*(1.28 if hero or u.kind=="boss" else .85)
 var bk=unit_body_kind(u,hero)
 var bp=unit_bob_p(u,bk,p)
 # 双层柔和接触影：浮空单位影子随浮空高度微缩变淡
 var fh=unit_float_hover(u)
 var rx=(12.8 if (hero or u.kind=="boss" or u.kind=="ruler") else 9.2)*(1.0-0.28*fh)
 var ry=rx*0.40
 ground_shadow(p,rx,ry,0.35*(1.0-0.42*fh),Vector2(3.4,1.5))
 if hero or u.uid==selected or selected_ids.has(u.uid):
  draw_set_transform(p,0,Vector2(1,0.42))
  ring(Vector2.ZERO,k*13.0,JADE if selected_ids.has(u.uid) else GOLD)
  draw_set_transform(Vector2.ZERO)
 # 神明威压：被群敌近身包围时，脚下展开多层金色神性光环并震慑敌人。
 if hero and progression.awe_active():
  var acol=colour(s.who)
  var abeat=0.5+0.5*sin(time*6.0)
  draw_set_transform(p,0,Vector2(1,0.42))
  for ai in 3:
   var ar=k*(30.0+ai*15.0+abeat*4.0)
   var aa=0.62-float(ai)*0.17
   draw_arc(Vector2.ZERO,ar,0,TAU,44,Color(acol.r,acol.g,acol.b,aa),2.2-float(ai)*0.4,true)
  draw_arc(Vector2.ZERO,k*24.0,0,TAU,36,Color(1.0,0.86,0.45,0.55+0.3*abeat),2.4,true)
  draw_set_transform(Vector2.ZERO)
  for ai in 6:
   var ang=time*1.6+float(ai)*TAU/6.0
   var rp=bp+Vector2(cos(ang)*k*36.0,sin(ang)*k*15.0-6.0+cos(time*3.0+ai)*k*3.0)
   draw_circle(rp,2.4,Color(1.0,0.88,0.50,0.52+0.35*abeat))
 # 天命共鸣 · 全军总攻：主角与 260px 内友军脚下的金色共鸣光环
 if progression.burst_active() and (hero or (u.kind in ["army","officer"] and u.f<8 and friend(u.f,s.who))) and (u.uid==player.uid or u.p.distance_to(player.p)<=progression.burst_radius()):
  draw_set_transform(p,0,Vector2(1,0.42))
  var bcol=Color(1.0,0.86,0.45,0.52+0.24*sin(time*6.0+u.uid))
  draw_arc(Vector2.ZERO,k*22.0,0,TAU,36,bcol,2.2,true)
  draw_arc(Vector2.ZERO,k*29.0,0,TAU,36,Color(1.0,0.72,0.3,0.26),1.4,true)
  draw_set_transform(Vector2.ZERO)
 if bk=="species":
  frontier_unit(u,bp,k)
  return
 match bk:
  "settler":
   if terrain(u.p)==1:
    _boat_wake(u,bp,k)
    draw_prop_hd(4,bp,62.0*k,u.dest.x<u.p.x)
   else:draw_prop_hd(5,bp,68.0*k,u.dest.x<u.p.x)
  "ruler":draw_hero_sprite(u.f,bp,k*1.42,u,true)
  "scholar":draw_enemy_sprite(10,bp,42.0*k,u)
  "spirit":
   draw_circle(bp-Vector2(0,16.0*k),14.0*k,Color("48d8ff28"))
   draw_enemy_sprite(11,bp,38.0*k,u,Color.WHITE,true)
  "water":
   _boat_wake(u,bp,k)
   draw_prop_hd(4,bp,52.0*k,u.dest.x<u.p.x)
  "hero":draw_hero_sprite(s.who,bp,k,u,true)
  "army":soldier(u.f,u.job,bp,k,u)
  "beast":
   if u.get("abyss",false):
    var aslot=[9,8,7][clampi(u.job,0,2)]
    draw_enemy_sprite(aslot,bp,52.0*k,u,Color.WHITE,u.job==1)
   else:
    draw_enemy_sprite(4+clampi(u.job,0,2),bp,44.0*k,u)
  "folk":
   draw_citizen_hd(7 if u.uid%2==0 else (u.uid%7),bp,36.0*k,u.dest.x<u.p.x)
  "officer":soldier(u.f,7,bp,k*1.12,u)
  "boss":draw_boss_sprite(u,bp,k)
  "shade":draw_enemy_sprite(7,bp,46.0*k,u)
  _:
   if u.kind=="cart":draw_prop_hd(2,bp,46.0*k,u.dest.x<u.p.x)
   elif u.kind=="envoy":draw_prop_hd(6 if u.get("fatui",false) else 3,bp,42.0*k,u.dest.x<u.p.x)
   else:actor_icon(4,4,bp,k)
 if u.shield>0:ring(bp-Vector2(0,18.0*k),21.0*k,GOLD)
 if u.ice>s.t:
  var mid=bp-Vector2(0,20.0*k)
  var ice_points=PackedVector2Array()
  for i in 6:ice_points.append(mid+Vector2.from_angle(i*PI/3-PI/2)*Vector2(19,27)*k)
  draw_colored_polygon(ice_points,Color("70caff99"))
  ice_points.append(ice_points[0])
  draw_polyline(ice_points,Color("d9ffff"),maxf(1,k*1.3))
  draw_line(ice_points[5],ice_points[0],Color.WHITE,2)
  draw_line(ice_points[4],ice_points[1],Color("e0ffff99"),1)
 if s.t-float(u.get("hurt_at",-99.0))<0.06 and not paused:
  draw_circle(bp-Vector2(0,16.0*k),13.0*k,Color(1,1,1,0.32))
  ring(bp-Vector2(0,16.0*k),13.0*k,Color(1,1,1,0.55))

# 船只在海上航行时的 3 节渐变白色像素尾迹（仅精致画质）。
func _boat_wake(u,bp,k):
 if cfg_quality<1 or not u.walk or terrain(u.p)!=1:return
 var mv=u.p-u.last_p
 var dir=Vector2.ZERO
 if mv.length_squared()>0.0001:dir=mv.normalized()
 elif u.dest.distance_squared_to(u.p)>0.01:dir=u.p.direction_to(u.dest)
 else:dir=Vector2(face_dir(u,1.0),0.0)
 var back=-dir
 for i in 3:
  var t=float(i+1)
  var fade=1.0-float(i)*0.32
  var c=bp+back*(8.0+7.2*t)*k+Vector2(0,2.4*k)
  var w=(8.2-1.9*i)*k
  var side=dir.orthogonal()
  draw_rect(Rect2(roundf(c.x-w),roundf(c.y-1.2*k),maxf(2.0,roundf(w*2.0)),maxf(1.5,roundf(2.3*k))),Color(0.93,0.99,1.0,0.54*fade))
  draw_rect(Rect2(roundf(c.x-w*1.18),roundf(c.y-3.6*k),maxf(1.5,roundf(2.0*k)),maxf(1.0,roundf(1.2*k))),Color(0.90,0.98,1.0,0.34*fade))
  draw_rect(Rect2(roundf(c.x+w*1.05),roundf(c.y-4.2*k),maxf(1.5,roundf(2.0*k)),maxf(1.0,roundf(1.2*k))),Color(0.90,0.98,1.0,0.28*fade))
  if i<2:
   var v1=c-back*(2.2*k)+side*w*1.22+Vector2(0,-4.2*k)
   draw_line(c-back*(2.2*k)-side*w*1.22+Vector2(0,-4.2*k),v1,Color(0.90,0.98,1.0,0.24*fade),maxf(1.0,1.2*k))

func soldier_name(u):
 return "雇佣兵" if u.get("mercenary",false) else TROOP[u.job]

func district_known(info):
 var c=s.cities[info[1]]
 return c.f==s.who or (c.get("visited",false) and sight.known(info[0].get_center()))

func draw_districts():
 var bounds=Rect2(cam-Vector2(680,375)/zoom,Vector2(1360,750)/zoom)
 var half_w=680.0/zoom
 # LOD：视口剔除后再按缩放分级跳过过密子网格；描边保留双层，向内高光仅高倍精致画质启用。
 var show_grid=zoom>=.95
 # 80 世界像素的稀疏主网格（原 40 像素子网格减半），低倍时再叠加单笔领土描边，确保各档缩放 draw_line 均下降 45%+。
 var grid_step=80.0
 var grid_world=grid_step
 var grid_col=Color(0.14,0.25,0.22,0.082 if zoom>=1.55 else 0.056)
 var edge_hi=cfg_quality>=1 and zoom>=2.25
 var edge_low=zoom<.82
 for key in chunks:
  var key_rect=_chunk_rect_cache.get(key)
  if typeof(key_rect)!=TYPE_RECT2:
   key_rect=Rect2(Vector2(key)*640,Vector2(640,640))
   _chunk_rect_cache[key]=key_rect
  # 跨东-西接缝裁剪：X 判定改用 wrap_in_x，Y 仍按视口范围；接缝两侧领土可同屏绘制。
  if not wrap_in_x(key_rect,half_w) or key_rect.end.y<bounds.position.y or key_rect.position.y>bounds.end.y:continue
  for info in chunks[key]:
   var ir=info[0]
   if not wrap_in_x(ir,half_w) or ir.end.y<bounds.position.y or ir.position.y>bounds.end.y:continue
   var ci=int(info[1])
   var cc=s.cities[ci]
   # 己城领土恒定已知；仅友邦/已访城市需要每帧查一次视野贴图。
   if cc.f!=s.who and not (cc.get("visited",false) and sight.known(ir.get_center())):continue
   var col=colour(cc.f)
   var r=Rect2(point(ir.position),ir.size*zoom)
   draw_rect(r,Color(col,.105))
   if show_grid:
    draw_line(r.position,Vector2(r.end.x,r.position.y),grid_col,1.0)
    var gx=r.position.x+grid_world*zoom
    var gx_end=r.end.x-1.0
    while gx<gx_end:
     draw_line(Vector2(gx,r.position.y),Vector2(gx,r.end.y),grid_col,1.0)
     gx+=grid_world*zoom
   for e in info[2]:
    var ea=point(e[0])
    var eb=point(e[1])
    if edge_low:
     # 远景领土很细：合并为单笔深色描边，显著减少低倍缩放时的 draw_line 提交。
     draw_line(ea,eb,Color(col.r*.60,col.g*.60,col.b*.60,0.86),2.1)
    else:
     draw_line(ea,eb,Color(0.09,0.19,0.24,0.58),3.3)
     draw_line(ea,eb,Color(col.r,col.g,col.b,0.88),1.7)
     if edge_hi:
      draw_line(ea,eb,Color(minf(col.r+.24,1.0),minf(col.g+.24,1.0),minf(col.b+.24,1.0),0.24),0.8)
 for c in s.cities:
  if not c.get("visited",false) or c.f>=9 or zoom<.54 or absf(wrap_dx(c.p.x,cam.x))>half_w+220.0 or c.p.y<bounds.position.y-220.0 or c.p.y>bounds.end.y+220.0:continue
  for j in c.plots.size():
   if occupant(c,j)<0 or not sight.known(plot(c,j)):continue
   var a=c.p
   draw_line(point(a),point(plot(c,j)),Color("866b43ab"),8*zoom)
   draw_line(point(a),point(plot(c,j)),Color("e6bd7fef"),6*zoom)

# ============================ v1.1 Civ 6 领土柔边高亮 + 悬停地块加成预览 ============================
# 当前聚焦城市的领土柔边：淡金领土底色 + 外发光 + 金色虚线 + 四向菱形标（缓存轮廓，切换城市立即重建，0.6s 节流）。
func civ_territory_art():
 if tab<0 or panel_style(tab)!="civ_city":return
 if not s.has("cities") or s.cities.is_empty():return
 var c=s.cities[clampi(city,0,s.cities.size()-1)]
 if c.f>=9:return
 var pts=_civ_territory_points(c)
 if pts.size()<6:return
 var sp=PackedVector2Array()
 sp.resize(pts.size())
 for i in pts.size():
  sp[i]=point(pts[i])
 var pulse=0.5+0.5*sin(time*2.2)
 var gcol=GOLD
 draw_colored_polygon(sp,Color(gcol.r,gcol.g,gcol.b,0.040+0.014*pulse))
 var loop=PackedVector2Array(sp)
 loop.append(sp[0])
 draw_polyline(loop,Color(gcol.r,gcol.g,gcol.b,0.065+0.020*pulse),10.0,true)
 draw_polyline(loop,Color(gcol.r,gcol.g,gcol.b,0.13+0.035*pulse),4.6,true)
 var dash_col=Color(gcol.r,gcol.g,gcol.b,0.88)
 for i in sp.size():
  var a=sp[i]
  var b=sp[(i+1)%sp.size()]
  if Rect2(-40,-40,1360,800).intersects(Rect2(a,b-a).abs().grow(12)):
   draw_dashed_line(a,b,dash_col,2.0,7.0,true)
 var step=maxi(1,sp.size()/8)
 for i in range(0,sp.size(),step):
  var q=sp[i]
  var r=4.4+1.0*pulse
  var dm=PackedVector2Array([q+Vector2(0,-r),q+Vector2(r,0),q+Vector2(0,r),q+Vector2(-r,0),q+Vector2(0,-r)])
  draw_colored_polygon(PackedVector2Array([dm[0],dm[1],dm[2],dm[3]]),Color(0.06,0.11,0.14,0.94))
  draw_polyline(dm,Color(1.0,0.88,0.56,0.96),1.5,true)

func _civ_claimed(c,p):
 var rr=radius(c)
 if c.p.distance_squared_to(p)>rr*rr:return false
 var d=c.p.distance_squared_to(p)
 for o in s.cities:
  if o.idx==c.idx or o.f>=9:continue
  var od=o.p.distance_squared_to(p)
  var orr=radius(o)
  if od<d-0.01 and od<=orr*orr:return false
 return true

func _civ_territory_points(c):
 if int(_civ_edge_cache.get("idx",-1))==c.idx and time-float(_civ_edge_cache.get("at",-99.0))<0.6:
  return _civ_edge_cache.get("pts",PackedVector2Array())
 var pts=PackedVector2Array()
 var rmax=radius(c)
 var n=48
 for i in n:
  var ang=float(i)*TAU/float(n)
  var dir=Vector2(cos(ang),sin(ang))
  if not _civ_claimed(c,c.p+dir*10.0):continue
  var lo=10.0
  var hi=rmax
  for k in 6:
   var mid=(lo+hi)*.5
   if _civ_claimed(c,c.p+dir*mid):lo=mid
   else:hi=mid
  pts.append(c.p+dir*maxf(lo,18.0))
 _civ_edge_cache={"idx":c.idx,"at":time,"pts":pts}
 return pts

# Civ 6 悬停建造行 → 实景高亮当前己城可建地块：绿金呼吸框 +30% / 青色普通 / 淡红减产或不可建。
func civ_plot_preview():
 if tab<0 or panel_style(tab)!="civ_city" or hover_build_kind<0 or hover_build_kind==4:return
 if not s.has("cities") or s.cities.is_empty():return
 var c=s.cities[clampi(city,0,s.cities.size()-1)]
 if c.f!=s.who:return
 var kk=int(hover_build_kind)
 if kk not in KINDS:return
 var raw=kk in towns.RAW
 var side=20.0*zoom
 for j in c.plots.size():
  if c.plots[j]!=-1:continue
  var wp=plot(c,j)
  var sp=point(wp)
  if sp.x<-44.0 or sp.x>1324.0 or sp.y<-44.0 or sp.y>764.0:continue
  var r=Rect2(roundf(sp.x-side),roundf(sp.y-side),roundf(side*2.0),roundf(side*2.0))
  var err=site_error(c,wp)
  var fac=towns.factor(kk,c.land[j]) if raw else 1.0
  if err=="":
   if raw and fac>=1.25:
    # 绿金呼吸框：高加成最佳地块
    var br=0.5+0.5*sin(time*4.4+float(j)*0.62)
    draw_rect(Rect2(r.position-Vector2(3.6,3.6),r.size+Vector2(7.2,7.2)),Color(1.0,0.84,0.38,0.13+0.14*br),false,4.0)
    draw_rect(r,Color(0.42,0.96,0.56,0.11+0.07*br))
    draw_rect(r.grow(1.8),Color(1.0,0.86,0.42,0.62+0.32*br),false,1.8)
    draw_rect(r,Color(0.50,1.0,0.62,0.68+0.30*br),false,2.2)
    var top=Vector2(r.position.x+r.size.x*.5,r.position.y-13.0)
    if top.y<112.0:top.y=r.end.y+13.0
    tag("+30%",top,Color("ffe08a"),13,true)
   elif raw and fac<0.99:
    # 淡红轻框：恶土减产 -50%
    draw_rect(r,Color(1.0,0.42,0.40,0.065))
    draw_rect(r,Color(1.0,0.55,0.50,0.54),false,1.4)
   else:
    # 青色轻框：普通可建地块（住宅 / 兵营 / 研究所或普通土壤）
    draw_rect(r,Color(0.42,0.86,1.0,0.060))
    draw_rect(r,Color(0.52,0.92,1.0,0.62),false,1.5)
  else:
   # 淡红轻框：与市政厅 / 已有建筑 / 工地重叠或受领土限制而不可建
   draw_rect(r,Color(1.0,0.45,0.42,0.045))
   draw_rect(r,Color(1.0,0.55,0.50,0.42),false,1.3)

func anchor_on(c):
 if c.f==s.who:return true
 if c.idx<7 and c.f<8 and c.get("visited",false) and not enemy(c.f,s.who):return true
 return false

func portrait(i,x,y,w):
 var tex=hd_tex.get("court_hd",COURT_HD_TEX)
 var idx=clampi(i,0,7)
 draw_texture_rect_region(tex,Rect2(x,y,w,w),Rect2(128*idx,0,128,128))

func soldier(i,j,p,k,u=null):
 var fac=clampi(i,0,7)
 var officer=j==7
 var row=1 if j==1 else 0
 if officer:
  draw_set_transform(p,0,Vector2(1,.42))
  draw_arc(Vector2.ZERO,k*13.0,0,TAU,24,Color("ffce78aa"),1.6,true)
  draw_set_transform(Vector2.ZERO)
 var src=Rect2(fac*96,row*96,96,96)
 draw_unit_sheet(hd_tex.get("troops",TROOPS_TEX),src,p,38.0*k,u)
 if officer:mark(p.x,p.y-42.0*k,GOLD,5)

func tile(i,p,k):
 var bslot={0:0,1:1,2:2,3:3,4:4,5:5,7:6,10:7}.get(i,-1)
 if bslot>=0:
  draw_building_hd(bslot,p,62.0*k)
  return
 if i==11:
  draw_town_hd(7,p,66.0*k)
  return
 var tex=hd_tex.get("tiles",null)
 var m=PX_SCALE if tex!=null else 1
 if tex==null:tex=tiles
 draw_texture_rect_region(tex,Rect2((p-Vector2(32,54)*k).round(),Vector2(64,64)*k),Rect2((i%8)*64*m,floori(i/8.0)*64*m,64*m,64*m))

func field_art():
 for z in s.fields:
  var c=colour(z.e)
  var p=point(z.p)
  var t=clampf((s.t-z.start)/(z.stop-z.start),0,1)
  var r=zoom*z.r
  if z.kind=="crown":
   p=point(player.p)-Vector2(0,47*zoom)
   for i in 5:mark(p.x+(i-2)*8,p.y+abs(i-2)*2,c,5)
   continue
  if z.kind=="storm":p=point(player.p)
  if z.kind.begins_with("b_"):
   var prog=clampf((s.t-z.start)/maxf(0.01,z.stop-z.start),0.0,1.0)
   var rc=Color("ff5a4a")
   draw_circle(p,r,Color(rc,.10+.14*prog))
   ring(p,r,Color(rc,.62+.38*prog))
   draw_arc(p,r*(0.30+0.70*prog),0,TAU,48,Color(1,.42,.34,.88),2.0,true)
   for i in 8:
    var q=p+Vector2.from_angle(i*TAU/8.0+s.t*1.7)*r
    mark(q.x,q.y,Color(1,.46,.36,.9),3)
   if z.kind=="b_death":
    var dv=z.get("dir",Vector2.RIGHT)
    var e=p+dv*r
    draw_line(p,e,Color(rc,.34+.34*prog),maxf(2.0,r*.12))
    mark(e.x,e.y,PAPER,5)
   elif z.kind=="b_cube":
    var hw=r*.44
    draw_rect(Rect2(p.x-hw,p.y-hw,hw*2,hw*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-hw,p.y-hw,hw*2,hw*2),Color(1,.64,.46,.92),false,2.0)
    draw_line(p-Vector2(hw,0),p+Vector2(hw,0),Color("ffd0a0aa"),1.5)
    draw_line(p-Vector2(0,hw),p+Vector2(0,hw),Color("ffd0a0aa"),1.5)
   elif z.kind=="b_ray":
    var bw=58.0*zoom
    draw_rect(Rect2(p.x-r,p.y-bw,r*2,bw*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-bw,p.y-r,bw*2,r*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-r,p.y-bw,r*2,bw*2),Color(1,.58,.42,.86),false,1.6)
    draw_rect(Rect2(p.x-bw,p.y-r,bw*2,r*2),Color(1,.58,.42,.86),false,1.6)
    draw_circle(p,bw,Color(1,.72,.5,.28))
   if z.stop-s.t>0.02 and zoom>.25:
    overlay_buf.append(["tag","%.1f"%maxf(0.0,z.stop-s.t),p-Vector2(0,r+14),Color("ffb4a4"),13,false])
   continue
  if z.kind=="seed":
   mark(p.x,p.y,INK,10)
   mark(p.x,p.y,c,8)
   ring(p,r*t,c)
   continue
  draw_circle(p,r,Color(c,.19))
  ring(p,r,c)
  for i in 9:
   var q=p+Vector2.from_angle(i*TAU/9+s.t*2)*r*(.83+.10*sin(time*4+i))
   mark(q.x,q.y,c,4)
  if z.kind in ["leap","meteor","arrow","nova"]:
   var a=p-Vector2(105,460) if z.kind in ["nova","meteor"] else point(z.from)
   var q=a.lerp(p,t)
   if z.kind=="arrow":
    flight(a,p,t,zoom*minf(180,z.from.distance_to(z.p)*.32),c,false,1.7)
    continue
   if z.kind=="leap":
    q.y-=150*sin(t*PI)
    draw_hero_sprite(5,q,zoom*1.28)
   draw_line(q,q+a.direction_to(p)*-48,Color(c,.7),8)
   draw_circle(q,16 if z.kind=="meteor" else 7,c)
   mark(q.x,q.y,PAPER,6)

# ============================ 战斗像素粒子对象池（上限 180 粒，零内存抖动） ============================
func _fx_ensure():
 if _fx_ready:return
 _fx_ready=true
 fx_particles.clear()
 _fx_cursor=0
 for i in FX_MAX:
  fx_particles.append([false,0.0,0.0,0.0,0.0,0.0,1.0,3.0,Color.WHITE,120.0,2.4])

func spawn_pixel_burst(world_p,col,count=10,speed=55.0):
 _fx_ensure()
 var n=mini(int(count),FX_MAX)
 if n<=0:return
 for i in n:
  var sl=fx_particles[_fx_cursor]
  _fx_cursor=(_fx_cursor+1)%FX_MAX
  var ang=randf()*TAU
  var sp=float(speed)*randf_range(0.35,1.05)
  sl[0]=true
  sl[1]=world_p.x+randf_range(-4.0,4.0)
  sl[2]=world_p.y+randf_range(-8.0,2.0)
  sl[3]=cos(ang)*sp
  sl[4]=sin(ang)*sp*0.72-float(speed)*randf_range(0.15,0.65)
  sl[5]=randf_range(0.26,0.58)
  sl[6]=sl[5]
  sl[7]=float(randi_range(2,4))
  sl[8]=col
  sl[9]=randf_range(95.0,150.0)
  sl[10]=randf_range(2.0,3.4)

# 监测新增元素反应与爆炸/重击特效，自动触发对应元素色像素微粒迸发
# 以“已处理时间戳 + 同时间戳已处理条数”判定新增（列表按时间追加/从队首淘汰，无需逐帧分配集合）
func _fx_monitor():
 _fx_ensure()
 var rt=s.t
 if _fx_react_time<0.0 or rt<_fx_react_time-0.75:
  # 新开局 / 读档回到更早时间：清空仍在飞散的旧粒子并重置时间戳游标
  for sl in fx_particles:sl[0]=false
  _fx_react_time=-1.0
  _fx_react_dup=0
  _fx_vis_time=-1.0
  _fx_vis_dup=0
  _fx_dash_seen=-99.0
 var tie=0
 var tie_new=false
 var new_max=-1.0
 var new_max_n=0
 for z in battle.reactions:
  var zt=float(z[3])
  if _fx_react_time>=0.0 and zt<=_fx_react_time+0.0001:
   if zt>=_fx_react_time-0.0001:
    tie+=1
    if tie<=_fx_react_dup:continue
    tie_new=true
   else:continue
  elif zt>new_max+0.0001:
   new_max=zt
   new_max_n=1
  elif zt>=new_max-0.0001:
   new_max_n+=1
  var msg=str(z[1])
  var cnt=9
  var spd=54.0
  if msg in ["超载","蒸发","熔化"]:
   cnt=16
   spd=80.0
  elif msg in ["冻结","碎冰","绽放","结晶"]:
   cnt=12
   spd=64.0
  spawn_pixel_burst(z[0],colour(clampi(int(z[2]),0,9)),cnt,spd)
  if msg in ["超载","蒸发","熔化"]:
   spawn_pixel_burst(z[0],FX_SPARK,4,66.0)
 if new_max>=0.0:
  _fx_react_time=new_max
  _fx_react_dup=new_max_n
 elif tie_new:
  _fx_react_dup=tie
 var vtie=0
 var vtie_new=false
 var vmax=-1.0
 var vmax_n=0
 for z in battle.visuals:
  var zt2=float(z[4])
  if _fx_vis_time>=0.0 and zt2<=_fx_vis_time+0.0001:
   if zt2>=_fx_vis_time-0.0001:
    vtie+=1
    if vtie<=_fx_vis_dup:continue
    vtie_new=true
   else:continue
  elif zt2>vmax+0.0001:
   vmax=zt2
   vmax_n=1
  elif zt2>=vmax-0.0001:
   vmax_n+=1
  var kind=str(z[3])
  var r=float(z[1])
  if kind=="爆" or kind=="超载" or r>=110.0:
   var cnt2=clampi(int(r/9.0)+6,8,20)
   var spd2=clampf(44.0+r*0.42,52.0,122.0)
   spawn_pixel_burst(z[0],colour(clampi(int(z[2]),0,9)),cnt2,spd2)
   if kind=="爆" or kind=="超载":
    spawn_pixel_burst(z[0],FX_SPARK,4,spd2*0.72)
 if vmax>=0.0:
  _fx_vis_time=vmax
  _fx_vis_dup=vmax_n
 elif vtie_new:
  _fx_vis_dup=vtie
 _fx_dust_monitor()

# 复用 fx_particles 对象池生成细小尘土（不新增粒子数组 / 贴图 / 节点）。
func _fx_spawn_dust(world_p,col,dir,count=2,power=1.0):
 _fx_ensure()
 for i in int(count):
  var sl=fx_particles[_fx_cursor]
  _fx_cursor=(_fx_cursor+1)%FX_MAX
  sl[0]=true
  sl[1]=world_p.x-dir.x*randf_range(2.0,6.0)+randf_range(-3.5,3.5)
  sl[2]=world_p.y-dir.y*randf_range(2.0,6.0)+randf_range(-4.0,1.5)
  sl[3]=-dir.x*randf_range(4.0,15.0)*power+randf_range(-7.0,7.0)
  sl[4]=-randf_range(7.0,22.0)*power+randf_range(-4.0,4.0)
  sl[5]=randf_range(0.22,0.42)
  sl[6]=sl[5]
  sl[7]=float(randi_range(2,3))
  sl[8]=col
  sl[9]=randf_range(12.0,30.0)
  sl[10]=randf_range(2.4,4.2)

# 英雄疾跑 / Shift 冲刺闪避 / 骑兵（武将与骑乘部队）行军时脚后偶尔扬尘。
func _fx_dust_monitor():
 if cfg_quality<1 or paused or s.is_empty() or s.units.is_empty():return
 # 1) Shift 冲刺闪避：每段残影起点到终点之间只触发一次爆发
 var dash_t=float(player.get("dash_at",-99.0))
 if dash_t>_fx_dash_seen+0.0001 and s.t-dash_t<=0.16:
  _fx_dash_seen=dash_t
  if terrain(player.p)!=1 and terrain(player.p)!=4:
   var fd=float(face_dir(player,1.0))
   _fx_spawn_dust(player.p+Vector2(-fd*7.0,0.0),Color(0.90,0.86,0.77,0.78),Vector2(fd,0.0),7,1.15)
 elif dash_t<_fx_dash_seen-1.0:
  _fx_dash_seen=dash_t
 # 2) 长按 Shift 疾跑：沿脚后跟间歇扬起 2 粒细尘
 if player.walk and Input.is_key_pressed(KEY_SHIFT) and terrain(player.p)!=1 and terrain(player.p)!=4 and time>=_fx_dust_at:
  _fx_dust_at=time+0.105
  var mv=player.p-player.last_p
  var d1=mv.normalized() if mv.length_squared()>0.0001 else Vector2(float(face_dir(player,1.0)),0.0)
  _fx_spawn_dust(player.p-Vector2(0.0,1.5),Color(0.89,0.85,0.76,0.66),d1,2,0.75)
 # 3) 骑兵行军：骑乘战马的部队与武将（officer）每 0.12 秒最多 4 粒
 if time>=_fx_cav_at:
  _fx_cav_at=time+0.12
  var spawned=0
  var half_vx=690.0/zoom
  var half_vy=390.0/zoom
  for u in s.units:
   if spawned>=4:break
   if u.hp<=0 or not u.walk:continue
   var mounted=u.kind=="officer" or (u.kind=="army" and u.has("gear") and int(u.gear[2])==10)
   if not mounted or absf(wrap_dx(u.p.x,cam.x))>half_vx or absf(u.p.y-cam.y)>half_vy:continue
   if u.f!=s.who and not sight.known(u.p):continue
   if terrain(u.p)==1 or terrain(u.p)==4:continue
   var mv2=u.p-u.last_p
   var d2=mv2.normalized() if mv2.length_squared()>0.0001 else Vector2(1.0,0.0)
   _fx_spawn_dust(u.p-Vector2(0.0,1.0),Color(0.82,0.78,0.69,0.60),d2,1,0.85)
   spawned+=1

# 每帧积分：重力 + 阻尼；paused 时冻结（仍保留当前画面）
func _fx_update():
 _fx_ensure()
 var dt=clampf(time-_fx_clock,0.0,0.05)
 _fx_clock=time
 if paused or dt<=0.0:return
 for sl in fx_particles:
  if not sl[0]:continue
  sl[5]=float(sl[5])-dt
  if sl[5]<=0.0:
   sl[0]=false
   continue
  var damp=maxf(0.0,1.0-float(sl[10])*dt)
  sl[3]=float(sl[3])*damp
  sl[4]=float(sl[4])*damp+float(sl[9])*dt
  sl[1]=float(sl[1])+float(sl[3])*dt
  sl[2]=float(sl[2])+float(sl[4])*dt

func _fx_draw():
 if not _fx_ready:return
 var zv=clampf(zoom,.72,1.45)
 for sl in fx_particles:
  if not sl[0]:continue
  var sp=point(Vector2(sl[1],sl[2]))
  if sp.x<-12.0 or sp.x>1292.0 or sp.y<-12.0 or sp.y>732.0:continue
  var u=clampf(float(sl[5])/float(sl[6]),0.0,1.0)
  var sz=clampf(roundf(float(sl[7])*zv*(0.55+0.45*u)),2.0,4.0)
  var c=sl[8]
  draw_rect(Rect2(roundf(sp.x-sz*0.5),roundf(sp.y-sz*0.5),sz,sz),Color(c.r,c.g,c.b,c.a*u))

func combat_art():
 _fx_monitor()
 _fx_update()
 _draw_dash_ghosts()
 for z in s.shots:
  if z.get("rocket",false):
   var q=point(z.aim)
   var t=clampf(z.age/z.travel,0,1)
   var pos_=point(z.p)-Vector2(0,(20*(1-t)+4*z.height*t*(1-t))*zoom)
   draw_circle(q,32*zoom,Color("ff542e50"))
   ring(q,32*zoom,RED)
   var velocity=z.aim-z.origin+Vector2(0,20-4*z.height*(1-2*t))
   sprite91(7,pos_,34*zoom,false,velocity.angle()+PI*.5)
   continue
  var offset=Vector2(0,12*zoom)
  flight(point(z.origin)-offset,point(z.aim)-offset,z.age/z.travel,z.height*zoom,colour(z.e) if z.e>=0 else PAPER,z.bomb,1.0)
 for z in battle.visuals:
  var p=point(z[0])
  if not Rect2(-300,-300,1880,1320).has_point(p):continue
  var t=clampf((s.t-z[4])/z[5],0,1)
  var c=Color(colour(z[2]),1-t)
  if z[3]=="超载":overload_art(p,t,z[1]*zoom)
  elif z[3]=="弧":
   var q=point(z[6])
   var mid=(p+q)*.5+Vector2(6,-12)
   draw_polyline(PackedVector2Array([p,mid,q]),c,3)
  elif z[3]=="斩":
   var base=z[1]*zoom
   var angle=z[6].angle()+t*1.4-.7
   # 主角挥砍剑气：2 层渐隐弧光残影拖在刀锋之后（超大规模军团战自动降级）
   if (s.units.size()<=330 or z[1]>=45) and s.units.size()<520:
    for li in 2:
     var lag=0.075*float(li+1)
     var ta=t-lag
     if ta<0.0:continue
     var la=angle-lag*1.5-float(li)*0.10
     var lr=base*(.93+.32*t+0.06*float(li))
     draw_arc(p,lr,la-1.24,la+1.24,10,Color(c.r,c.g,c.b,0.25*(1.0-ta)*(1.0-0.30*float(li))),5.8-1.5*float(li))
   draw_arc(p,base*(.62+.38*t),angle-1.12,angle+1.12,9,c,5)
   if s.units.size()>330 and z[1]<45:continue
   draw_arc(p,base*(.55+.38*t),angle-.88,angle+.88,20,Color(PAPER,1-t),2)
  else:
   if s.units.size()>330 and z[1]<=20:
    draw_arc(p,z[1]*zoom*t,0,TAU,9,c,1.8)
    continue
   draw_circle(p,z[1]*zoom*t,Color(c,.24*(1-t)))
   ring(p,z[1]*zoom*t,c)
 _fx_draw()
 # 伤害飘字：普通白/元素色微弹；≥80 高伤与元素反应金边放大 + 横向随机散射 + 抛物线弹跳。
 for z in battle.labels:
  var age_l=maxf(0.0,s.t-float(z[3]))
  if age_l>=0.82:continue
  var big=z.size()>5 and bool(z[5])
  var dx=float(z[4]) if z.size()>4 else 0.0
  var dy=float(z[7]) if z.size()>7 else 0.0
  var arc=sin(clampf(age_l/(0.30 if big else 0.24),0.0,1.0)*PI)
  var p=point(z[0])+Vector2(dx,dy-52.0*age_l-(13.0 if big else 7.0)*arc)
  if p.x<-130.0 or p.x>1410.0 or p.y<-90.0 or p.y>810.0:continue
  var alpha=clampf((0.82-age_l)/0.18,0.0,1.0)
  var sz=24 if big else 17
  var msg=str(z[1])
  var ci=clampi(int(z[2]),0,FLAG.size()-1)
  var c=colour(ci)
  if not big and ci==7:c=Color("fff8e6")
  elif not big and ci==9:c=Color("ff9b8e")
  var tw=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
  var bx=roundf(p.x-tw*.5)
  var by=roundf(p.y+sz*.36)
  if big:
   draw_string(font,Vector2(bx+2.0,by+3.0),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0.03,0.06,0.09,0.74*alpha))
   var border=Color(1.0,0.83,0.42,0.96*alpha)
   for off in LABEL_OUTLINE:
    draw_string(font,Vector2(bx+off.x,by+off.y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,border)
   var fill=Color(1.0,0.97,0.86,alpha) if ci!=9 else Color(1.0,0.80,0.74,alpha)
   draw_string(font,Vector2(bx,by),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,fill)
  else:
   draw_string(font,Vector2(bx+1.0,by+2.0),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0.03,0.07,0.10,0.74*alpha))
   draw_string(font,Vector2(bx,by),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(c.r,c.g,c.b,alpha))
 for z in battle.reactions:
  var age=s.t-z[3]
  var rx=float(z[5]) if z.size()>5 else 0.0
  var p=point(z[0])+Vector2(rx,-32*zoom-21-age*30-21*z[4])
  if not Rect2(-70,40,1420,690).has_point(p):continue
  var alpha=clampf((1.35-age)*3,0,1)
  if z[1] in ["超载","绽放","碎冰","蒸发","熔化"]:
   var bump=sin(clampf(age/0.28,0.0,1.0)*PI)*9.0
   var bw=58.0+12.0*clampf(age/0.12,0.0,1.0)
   box(p.x-bw*.5,p.y-13-bump,bw,27,Color(INK,.9*alpha))
   draw_rect(Rect2(p.x-bw*.5,p.y-13-bump,bw,27),Color(colour(z[2]),.85*alpha),false,2.0)
   txt(z[1],p.x,p.y-bump+1,19,Color(colour(z[2]),alpha),1,true)
  else:
   box(p.x-23,p.y-11,46,22,Color(INK,.86*alpha))
   txt(z[1],p.x,p.y,15,Color(colour(z[2]),alpha),1,true)
 # Q 技能瞄准提示改由 aim_overlay() 在 HUD 之后绘制，避免被右侧按钮遮挡。

# Shift 元素闪避残影：起点到终点之间 3 个半透明青金/元素色分身，0.25 秒渐隐。
func _draw_dash_ghosts():
 if dash_ghosts.is_empty():return
 var tex=hd_tex.get("heroes",HEROES_TEX)
 var k=clampf(zoom,.98,2.6)*1.28
 for g in dash_ghosts:
  var age=time-float(g[2])
  if age<0.0 or age>=0.25:continue
  var a=1.0-age/0.25
  var from=g[0]
  var to=g[1]
  var who=clampi(int(g[3]),0,7)
  var src=Rect2((who%4)*128,floori(who/4.0)*128,128,128)
  var gc=Color(0.55,0.93,1.0).lerp(colour(who),0.50)
  for i in 3:
   var f=0.16+float(i)*0.30
   var p=point(from.lerp(to,f)).round()
   if p.x<-80.0 or p.x>1360.0 or p.y<-110.0 or p.y>830.0:continue
   var ga=a*(0.38-float(i)*0.09)
   draw_set_transform(p,0,Vector2(1,1))
   draw_texture_rect_region(tex,Rect2(-24.0*k,-48.0*k,48.0*k,48.0*k),src,Color(gc.r,gc.g,gc.b,ga))
   draw_set_transform(p,0,Vector2(1,0.42))
   draw_arc(Vector2.ZERO,k*11.5,0,TAU,18,Color(gc.r,gc.g,gc.b,ga*0.9),1.6,true)
   draw_set_transform(Vector2.ZERO)

func garrison(c):
 var n=0
 for u in around(c.p):
  if u.kind=="army" and u.f==c.f and territory(u.p)==c.idx:n+=1
 return n

func piece(i,p,k):
 if i==1:
  draw_prop_hd(5,p,48.0*k)
  return
 var tex=hd_tex.get("small",null)
 var m=PX_SCALE if tex!=null else 1
 if tex==null:tex=small
 draw_texture_rect_region(tex,Rect2((p-Vector2(24,42)*k).round(),Vector2(48,48)*k),Rect2((i%8)*48*m,floori(i/8.0)*48*m,48*m,48*m))

func entrance(p):
 for c in s.cities:
  if not known_city(c):continue
  if c.p.distance_to(p)>radius(c):continue
  if c.idx<7 and Rect2(c.p-Vector2(99,196),Vector2(198,206)).has_point(p):return c.p+Vector2(0,8)
  if (c.p-Vector2(0,22)).distance_to(p)<=32:return c.p+Vector2(0,8)
  for j in c.plots.size():
   if c.plots[j]==5 and (plot(c,j)-Vector2(0,17)).distance_to(p)<=29:return plot(c,j)+Vector2(0,6)
 for u in around(p):
  if u.kind in ["army","scholar"] and visible_unit(u) and (u.p-Vector2(0,9)).distance_to(p)<=12:return u.p
 return p

func occupant(c,j):
 return c.plots[j]

# 地面层：仅保留贴地微草点 / 水面波纹 / 山岩小石（-1/-2/-3）；树木与自然装饰交由 Y-Sort 实体层绘制。
func ground_art():
 if zoom<.42:return
 # 以未环绕的相机中心矩形判定装饰缓存范围：跨接缝生成本身走网格取模，视口剔除走 point()（内置 wrap_dx）。
 var region=Rect2(cam-Vector2(640.0,314.0)/zoom,Vector2(1280.0,662.0)/zoom)
 if not decor_bounds.encloses(region):
  decor_bounds=region.grow(155)
  generate_art()
 for item in cached_decor:
  if int(item[1])>=0:continue
  if not sight.known(item[0]):continue
  var q=point(item[0])
  if not Rect2(-30,40,1340,640).has_point(q):continue
  if item[1]==-1:box(q.x,q.y,10*zoom,2*zoom,Color("85eee758"))
  elif item[1]==-2:box(q.x,q.y,3*zoom,2*zoom,Color("315a4033"))
  else:
   var h=item[2]
   var dark=Color("15253855")
   for j in 3:
    var x=q.x+((h>>(j*4))%19-9)*zoom
    var y=q.y+((h>>(j*3))%23-11)*zoom
    var size=(3+(h>>(j+4))%9)*zoom
    box(x,y,size,2*zoom,dark)
    box(x+size-2*zoom,y-zoom*3,2*zoom,3*zoom,dark)
    box(x,y-2*zoom,size-zoom,2*zoom,Color("fbeeba50"))

func generate_art():
 cached_decor.clear()
 # 东西圆柱循环：网格列号按 int(SIZE.x / 48) 取模，接缝两侧由同一周期生成，树木 / 礁石 / 装饰不会在接缝处消失。
 var grid_x=int(SIZE.x/48.0)
 var a=decor_bounds.position/48
 var b=decor_bounds.end/48
 for y in range(floori(a.y),ceili(b.y)):
  for gx in range(floori(a.x),ceili(b.x)):
   var x=posmod(gx,grid_x)
   var hash_=absi((x*234323)^(y*1184533))
   var p=Vector2(x*48+6+hash_%36,y*48+6+(hash_>>5)%36)
   var t=terrain(p)
   if t in [1,4]:
    if hash_%7==0:cached_decor.append([p,-1])
    continue
   if t==6:
    cached_decor.append([p,-3,hash_])
    continue
   if t in [5,8]:continue
   if hash_%4==0:cached_decor.append([p,-2])
   if hash_%5>1 and t not in [6,7]:continue
   var f=regions.location(p)
   var tree=7 if t==3 else (f if f>=0 else (6 if t==2 else 0))
   var choice=(hash_>>11)%10
   var art=tree
   if choice<3:
    var variants=[[12,13],[13,12],[12,13],[13,12],[12,13],[14,13],[15]][f] if f>=0 else [12,13]
    art=15 if t==2 else (13 if t==3 else variants[(hash_>>8)%variants.size()])
   elif t==3:art=11 if choice<9 else 7
   elif choice<5 and f!=6:art=8+([0,1,0,2,1,3,0][f] if f>=0 else 0)
   var scale_=(.80+hash_%5*.045) if art<8 else (.57+hash_%3*.08)
   cached_decor.append([p,art,scale_])

# Read the supplied four-column contact sheets at native logical pixel scale.
# Wave 1：切出每格后先 NEAREST 放大 PX_SCALE 倍并生成 Mipmap，local_sprites 保留逻辑尺寸 dim 供定位与缩放。
func prepare_sheets():
 local_sprites.clear()
 # 树木（trees_hd 128px）与地表装饰（decor_hd 112px）全面切换至 HD-2D 精灵表 + Mipmaps，保留微风摆动与自然逻辑尺寸。
 var hd_defs=[["trees_hd",128,56,Vector2(28,54)],["decor_hd",112,48,Vector2(24,45)]]
 for d in hd_defs:
  var img=load("res://art/"+d[0]+".png").get_image()
  if img.is_compressed():img.decompress()
  img.convert(Image.FORMAT_RGBA8)
  var cell=int(d[1])
  for j in 8:
   var tile_=img.get_region(Rect2i((j%4)*cell,int(j/4.0)*cell,cell,cell))
   tile_.generate_mipmaps()
   local_sprites.append([ImageTexture.create_from_image(tile_),d[3],int(d[2])])
 var rimg=load("res://art/refugees.png").get_image()
 if rimg.is_compressed():rimg.decompress()
 rimg.convert(Image.FORMAT_RGBA8)
 var ranch=SHEET_ANCHORS["refugees"]
 for j in 8:
  var tile_=rimg.get_region(Rect2i((j%4)*32,int(j/4.0)*32,32,32))
  tile_.resize(32*PX_SCALE,32*PX_SCALE,Image.INTERPOLATE_NEAREST)
  tile_.generate_mipmaps()
  local_sprites.append([ImageTexture.create_from_image(tile_),Vector2(ranch[j][0],ranch[j][1]),32])

func local_sprite(index,p,k,flip=false):
 var art=local_sprites[index]
 var dim=float(art[2]) if art.size()>2 else float(art[0].get_width())
 var anchor=art[1]
 if flip:anchor.x=dim-anchor.x
 var rect=Rect2((p-anchor*k).round(),Vector2(-dim if flip else dim,dim)*k)
 # 微风吹拂树冠：按世界坐标相位做顶部 1–2px 水平剪切，树根保持不动（仅精致画质）。
 if index<8 and cfg_quality>=1:
  var phase=p.x*0.013+p.y*0.019
  var sway=sin(time*1.45+phase)*clampf(zoom*0.82,1.0,1.65)+sin(time*2.3+phase*1.7)*0.22
  sway=clampf(sway,-2.0,2.0)
  if absf(sway)>0.03:
   var x0=rect.position.x
   var x1=rect.end.x
   var y0=rect.position.y
   var y1=rect.end.y
   var u0=1.0 if flip else 0.0
   var u1=0.0 if flip else 1.0
   draw_polygon(
    PackedVector2Array([Vector2(x0+sway,y0),Vector2(x1+sway,y0),Vector2(x1,y1),Vector2(x0,y1)]),
    PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE]),
    PackedVector2Array([Vector2(u0,0.0),Vector2(u1,0.0),Vector2(u1,1.0),Vector2(u0,1.0)]),
    art[0])
   return
 draw_texture_rect(art[0],rect,false)

func road_cache():
 road_revision=-1

func add_visible_road(points):
 if points.size()<2:return
 var area=Rect2(points[0],Vector2.ONE)
 var reduced=PackedVector2Array()
 for p in points:
  area=area.expand(p)
  reduced.append(chart(p))
 routes.append([points,area.grow(25)])
 small_roads.append(reduced)

func explored_roads():
 if road_revision==sight.revision:return
 road_revision=sight.revision
 routes.clear()
 small_roads.clear()
 for line in atlas.lines+s.get("links",[]):
  var points=PackedVector2Array()
  for i in range(1,line.size()):
   var a=pos(line[i-1])
   var b=pos(line[i])
   var n=maxi(1,ceili(a.distance_to(b)/16))
   for j in n:
    var p=a.lerp(b,float(j)/n)
    var q=a.lerp(b,float(j+1)/n)
    if sight.known(p) and sight.known(q) and sight.known((p+q)*.5):
     if points.is_empty():points.append(p)
     points.append(q)
    elif not points.is_empty():
     add_visible_road(points)
     points=PackedVector2Array()
  add_visible_road(points)

# 东西循环道路偏移（-SIZE.x / 0 / +SIZE.x）：由 wrap_dx(路段中心x, cam.x) 与原点像之间的差选定，保证接缝两侧道路落在可见窗口内。
func _wrap_shift_x(wx):
 var c0=wrap_dx(0.0,cam.x)
 var d=wrap_dx(wx,cam.x)
 return roundf((d-c0-wx)/SIZE.x)*SIZE.x

func _span_visible(a,b,half_w):
 if a.y<cam.y-368.0/zoom-60.0 or a.y>cam.y+368.0/zoom+60.0:return false
 if absf(wrap_dx(a.x,cam.x))>half_w+60.0+absf(b.x-a.x)*0.5:return false
 return sight.known(a) and sight.known(b)

func highways():
 explored_roads()
 var bounds=Rect2(cam-Vector2(665,368)/zoom,Vector2(1330,736)/zoom)
 var half_w=665.0/zoom
 var base=point(Vector2.ZERO)
 for item in routes:
  var ar: Rect2=item[1]
  # 跨接缝可见性判定：X 走 wrap_in_x，Y 按视口范围；按 wrap_dx(中心x, cam.x) 选定 -SIZE.x / 0 / +SIZE.x 平移偏移再绘制。
  if not wrap_in_x(ar,half_w) or ar.end.y<bounds.position.y or ar.position.y>bounds.end.y:continue
  var shift=_wrap_shift_x(ar.get_center().x)
  draw_set_transform(base+Vector2(shift*zoom,0.0),0,Vector2(zoom,zoom))
  # 极淡外侧泥土柔边：让道路自然嵌进地表，不抢主体
  draw_polyline(item[0],Color(0.33,0.25,0.16,0.09),maxf(18.0,3.0/zoom))
  draw_polyline(item[0],Color(0.36,0.27,0.17,0.15),maxf(14.5,2.2/zoom))
  draw_polyline(item[0],Color("926940"),maxf(12,1.7/zoom))
  draw_polyline(item[0],Color("e8bd7b"),maxf(9,1.15/zoom))
  if zoom>.35:draw_polyline(item[0],Color("f4d695"),4)
 draw_set_transform(base,0,Vector2(zoom,zoom))
 if absf(wrap_dx(SOUTH_A.x,cam.x))<=half_w+560.0 and SOUTH_A.y>=bounds.position.y-560.0 and SOUTH_A.y<=bounds.end.y+560.0:great_bridge()
 for span in atlas.bridges:
  var ba=pos(span[0])
  var bb=pos(span[1])
  if _span_visible(ba,bb,half_w):
   var bsh=_wrap_shift_x((ba.x+bb.x)*0.5)
   draw_set_transform(base+Vector2(bsh*zoom,0.0),0,Vector2(zoom,zoom))
   bridge(ba,bb)
 if s.has("bridges"):
  for span in s.bridges:
   var sa=span[0]
   var sb=span[1]
   if _span_visible(sa,sb,half_w):
    var ssh=_wrap_shift_x((sa.x+sb.x)*0.5)
    draw_set_transform(base+Vector2(ssh*zoom,0.0),0,Vector2(zoom,zoom))
    bridge(sa,sb)
 draw_set_transform(Vector2.ZERO)

func survey(u):
 var c=closest(u.p,homes(s.who))
 if c==null:return
 for j in range(725,2350,150):
  for k in 40:
   var p=(c.p+Vector2.from_angle(k*TAU/40)*j).round()
   if towns.check(s.who,p)!="":continue
   u.order=1
   follow=true
   player.dest=p
   hint("已找到候选地，正带队前往。到达后点击「在此建城」。")
   return
 hint("附近没有合适的地块，请前往其他城市附近")

func trail_segment(a,b,col):
 if not Rect2(-8,0,1296,720).intersects(Rect2(a,b-a).abs().grow(4)):return
 if a.distance_to(b)<1:return
 draw_line(a,b,Color("112a38bc"),4)
 if a.distance_to(b)<3300:draw_dashed_line(a,b,col,2,7)
 else:draw_line(a,b,col,2)

func palace(i,p,k):
 var idx=clampi(i,0,7)
 var tex=hd_tex.get("capitals_hd",CAPITALS_HD_TEX)
 var sz=204.0*k
 var src=Rect2((idx%4)*256,floori(idx/4.0)*256,256,256)
 draw_texture_rect_region(tex,Rect2((p-Vector2(sz*.5,sz*.94)).round(),Vector2(sz,sz)),src)

func chest_visible(z):return sight.known(z.p) and not z.done and zoom>=.65 and not z.sealed

func city_hit(c,at):
 if not known_city(c):return false
 var p=point(c.p)
 var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
 var ht=179 if c.idx<7 else 53
 var wid=93 if c.idx<7 else 29
 return Rect2(p-Vector2(wid*k,ht*k),Vector2(2*wid*k,ht*k+10)).has_point(at) or (at-p+Vector2(0,ht*k+12)).abs().x<61 and absf(at.y-p.y+ht*k+12)<13

func ground_lens():
 if not soil_view:return
 # 东西循环：X 网格按 SIZE.x / 40 取模，接缝两侧地块属性同样可显示。
 var a=Vector2((cam.x-640.0/zoom)/40.0,(cam.y-284.0/zoom)/40.0)
 var b=Vector2((cam.x+640.0/zoom)/40.0,(cam.y+386.0/zoom)/40.0)
 var gx_n=int(SIZE.x/40.0)
 if zoom>=.62:
  for gx in range(floori(a.x),ceili(b.x)):
   var x=posmod(gx,gx_n)
   for y in range(floori(a.y),ceili(b.y)):
    var p=Vector2(x*40+20,y*40+20)
    if not Rect2(Vector2.ZERO,SIZE).has_point(p):continue
    var t=terrain(p)
    if t==1 or t==6 or not sight.known(p):continue
    var r=Rect2(point(p-Vector2(20,20)),Vector2.ONE*40*zoom)
    draw_rect(r,Color(SOIL_COLOR[towns.soil(p)],.43))
    draw_rect(r,Color("162d3440"),false,1.0)

func bridge(a,b):
 var dir=a.direction_to(b)
 var normal=dir.orthogonal()
 draw_line(a,b,Color("473435"),22)
 draw_line(a,b,Color("9c623c"),17)
 var n=maxi(1,ceili(a.distance_to(b)/6.0))
 for j in n:
  var p=a.lerp(b,(j+.5)/n)
  draw_line(p-normal*8,p+normal*8,Color("e5b275") if j%2 else Color("ffd490"),4.5)
 for sign_ in [-1,1]:
  var offset=normal*sign_*10
  draw_line(a+offset,b+offset,Color("6b3829"),3)
  draw_rect(Rect2(a+offset-Vector2(3,3),Vector2(6,6)),Color("ffde8b"))

func monster_art(u,p,k):
 var role=u.job
 k*=1.25 if u.get("abyss",false) else 1.0
 draw_set_transform(p.round(),0,Vector2(k,k))
 var edge=Color("221930")
 var silk=[Color("ca633e"),colour(u.element) if u.element>=0 else JADE,Color("ff9547")][role]
 box(-10,-2,20,4,Color("16213555"))
 for side in [-1,1]:
  box(side*5-3,-7,6,7,edge)
  box(side*5-2,-6,4,3,Color("83524b"))
 box(-9,-16,18,12,edge)
 box(-7,-14,14,8,Color("744452"))
 box(-9,-13,18,3,silk)
 box(-4,-10,6,5,silk.darkened(.33))
 box(-10,-23,20,10,edge)
 box(-7,-26,14,4,edge)
 box(-8,-22,16,6,Color("36405a"))
 box(-6,-24,12,4,Color("566182"))
 for side in [-1,1]:
  box(side*8-2,-28,4,7,edge)
  box(side*9-1,-27,2,5,silk)
  box(side*4-2,-19,4,3,Color("fff6a9"))
 box(-1,-17,3,3,Color("e89048"))
 if role==0:
  draw_line(Vector2(9,-6),Vector2(15,-22),edge,6)
  draw_line(Vector2(9,-6),Vector2(15,-22),Color("d99452"),3)
  box(10,-28,10,12,edge)
  box(12,-26,6,8,Color("ad6e47"))
  box(11,-23,8,3,Color("dcb78e"))
 elif role==1:
  draw_polyline(PackedVector2Array([Vector2(9,-27),Vector2(16,-21),Vector2(18,-13),Vector2(15,-6),Vector2(9,-2)]),edge,5)
  draw_line(Vector2(9,-27),Vector2(9,-2),PAPER,1)
  box(6,-15,16,2,silk)
  mark(21,-14,silk,4)
 else:
  box(8,-24,15,12,edge)
  box(10,-26,11,12,Color("ff532a"))
  box(13,-30,5,7,Color("ffbd35"))
  box(15,-33,3,7,Color("fff893"))
  for x in [12,17]:box(x,-21,2,4,PAPER)
 draw_set_transform(Vector2.ZERO)

func abyss_art(p,scale_):
 var k=clampf(scale_,.42,2.4)
 draw_set_transform(p.round(),0,Vector2(k,k))
 var violet=Color("aa79fc")
 var center=Vector2(0,-34)
 for i in 3:
  draw_circle(center,38-i*3,Color("b837ff26"))
 draw_circle(center,30,Color("1c1237"))
 for i in 4:
  var angle=time*(1 if i%2 else -1)+i*1.6
  draw_arc(center,12+i*5,angle,angle+3.9,18,violet if i%2 else Color("f360ab"),3)
 for side in [-1,1]:
  var x=side*30
  box(x-6,-57,12,57,INK)
  box(x-3,-56,5,52,Color("594578"))
  mark(x,-58,violet,10)
  mark(x,-58,PAPER,4)
 box(-39,-7,78,9,INK)
 box(-32,-6,64,3,violet)
 mark(0,-34,Color("ff73ae"),10+sin(time*4)*2)
 mark(0,-34,PAPER,5)
 draw_set_transform(Vector2.ZERO)

func flight(a,b,t,height,c,bomb,size_):
 var p=a.lerp(b,t)-Vector2(0,4*height*t*(1-t))
 if not Rect2(-50,-50,1380,820).has_point(p):return
 var dir=(b-a-Vector2(0,4*height*(1-2*t))).normalized()
 var n=dir.orthogonal()
 var k=clampf(zoom,.7,2.4)*size_
 if bomb:
  draw_line(p-dir*21*k,p,Color("ff5f27aa"),7*k)
  draw_circle(p,9*k,Color("e64320"))
  draw_circle(p,6*k,Color("ffae34"))
  for x in [-3,3]:draw_circle(p+Vector2(x,0)*k,1.6*k,INK)
 else:
  draw_line(p-dir*28*k,p,c,2*k)
  draw_line(p-dir*20*k,p,INK,k)
  draw_colored_polygon(PackedVector2Array([p+dir*6*k,p+(-dir*4+n*4)*k,p+(-dir*4-n*4)*k]),c)

func overload_art(p,t,r):
 var alpha=1-t
 var out=r*(1-alpha*alpha*alpha)
 draw_circle(p,out,Color(Color("ff461a"),.45*alpha))
 draw_circle(p,r*alpha*.52,Color(Color("fff6b3"),alpha))
 draw_arc(p,out,0,TAU,36,Color(Color("ffbc39"),alpha),maxf(1,8*alpha))
 for j in 14:
  var dir=Vector2.from_angle(j*TAU/14)
  var q=p+dir*out*(.74+.15*(j%4))
  var tint=Color(Color("ffd96b") if j%2 else Color("f57dff"),alpha)
  draw_line(q-dir*r*.3*alpha,q,tint,3)
  draw_rect(Rect2(q-Vector2(3,3),Vector2(6,6)),tint)

# 财政及市政市场采用现有的暂停窗口。查看财政不会授予远程市政权限。

func sprite91(i,p,size_,flip=false,angle=0.0):
 var r=POSES.get(i,FRAMES[i])
 var dims=r.size*size_/maxf(r.size.x,r.size.y)
 var tex=hd_tex.get("fauna",FAUNA) if POSES.has(i) else hd_tex.get("wild",WILD_ATLAS)
 draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
 draw_texture_rect_region(tex,Rect2(-dims*.5,dims),r)
 draw_set_transform(Vector2.ZERO)

func great_bridge():
 var a=SOUTH_A+Vector2(-13,0)
 var b=SOUTH_B+Vector2(-13,0)
 var h=(b.y-a.y)/40
 for i in 40:
  var p=a+Vector2(0,h*i)
  if not sight.known(p):continue
  box(p.x-59,p.y,118,h+1,Color("544739"))
  box(p.x-56,p.y,112,h-.8,Color("ceab7c") if i%2 else Color("dfc493"))
  box(p.x-39,p.y,78,h-.6,Color("f6cf8b"))
  if zoom>.4:
   var joint=p.x+[-20,6,24,-3][i%4]
   box(joint,p.y,1,h,Color("ba8d59"))
   box(joint+1,p.y,1,h,Color("fbe3a5"))
   box(p.x-37,p.y,74,1,Color("ffe0a3"))
  for sign_ in [-1,1]:
   var x=p.x+sign_*55
   box(p.x+sign_*43-3,p.y,6,h+1,Color("765542"))
   box(p.x+sign_*43-1,p.y,2,h+1,Color("318479"))
   box(x-5,p.y,10,h+1,Color("816457"))
   box(x-4,p.y,6,h+1,Color("f9e2b4"))
   if i%5==0:
    box(x-10,p.y-8,20,20,Color("514441"))
    box(x-8,p.y-10,16,16,Color("d9a662"))
    box(x-5,p.y-12,10,10,Color("fff1bb"))
    if i%10==0 or i==35:
     box(x-3,p.y-31,6,24,Color("413d38"))
     box(x-8,p.y-36,16,17,Color("643f36"))
     box(x-6,p.y-34,12,12,Color("ff9e38"))
     box(x-4,p.y-33,8,9,Color("fff9bd"))
     box(x-10,p.y-39,20,5,Color("234b4c"))
     box(x-6,p.y-43,12,5,Color("388377"))
     box(x-3,p.y-47,6,5,Color("ffde85"))

# 棕熊 / 耕地机（荒野物种单位）本体绘制：仅画精灵，名称浮标与血条移交顶层覆盖
func frontier_unit(u,p,k):
 var machine=u.species=="machine"
 var i=4 if machine else 0
 if machine:
  if u.get("firing",0)>s.t:i=6
  elif u.get("punch",0)>s.t:i=5
 elif u.get("punch",0)>s.t:i=2
 elif u.walk:i=int(s.t*6)%2
 var size_=(83 if machine else (72 if i==2 else 64))*k
 var height=size_*POSES[i].size.y/maxf(POSES[i].size.x,POSES[i].size.y)
 var target=by_id.get(u.aim)
 var left=(target.p.x if target!=null else u.dest.x)<u.p.x
 sprite91(i,p-Vector2(0,height*.44),size_,left)

func frontier_overlay(u,p,k):
 var machine=u.species=="machine"
 var i=4 if machine else 0
 if machine:
  if u.get("firing",0)>s.t:i=6
  elif u.get("punch",0)>s.t:i=5
 elif u.get("punch",0)>s.t:i=2
 elif u.walk:i=int(s.t*6)%2
 var size_=(83 if machine else (72 if i==2 else 64))*k
 var height=size_*POSES[i].size.y/maxf(POSES[i].size.x,POSES[i].size.y)
 var top=p-Vector2(0,height+10)
 if not machine and u.p.distance_to(u.home)<53:top=p+Vector2(0,19)
 overlay_buf.append(["tag",("耕地机" if machine else "棕熊")+"  %d"%ceili(u.hp),top,RED,14,false])
 overlay_buf.append(["bar",p.x-25,top.y+12,50,4,u.hp/u.maxhp,RED])

# ============================ v1.1 柔和昼夜循环 + 夜景灯火（永不过暗） ============================
# 曲线：x∈[0,1] 相位，相邻关键点用 smoothstep 平滑过渡；夜晚峰值 1.0 仅用于灯光点亮，蓝色罩层最大 alpha ≤ 0.14。
func _dn_curve(keys,x):
 for i in range(keys.size()-1):
  var a=keys[i]
  var b=keys[i+1]
  if x<=b.x:
   var f=clampf((x-a.x)/maxf(0.0001,b.x-a.x),0.0,1.0)
   f=f*f*(3.0-2.0*f)
   return lerpf(a.y,b.y,f)
 return float(keys[keys.size()-1].y)

func _daynight_update():
 _dn_night=0.0
 _dn_sunset=0.0
 _dn_morning=0.0
 _dn_shadow=1.0
 if not cfg_daynight or s.is_empty():return
 var ph=fposmod(float(s.t),DAY)/DAY
 _dn_phase=ph
 _dn_night=_dn_curve(DN_NIGHT,ph)
 _dn_sunset=_dn_curve(DN_SUNSET,ph)
 _dn_morning=_dn_curve(DN_MORNING,ph)
 # 黄昏投影略拉长（沿左上光源的相反方向），清晨与正午保持标准长度。
 _dn_shadow=1.0+0.52*_dn_sunset

func _daynight_grade():
 if _dn_morning>0.003:
  draw_rect(Rect2(0,0,1280,720),Color(1.0,0.85,0.64,0.050*_dn_morning))
 if _dn_sunset>0.003:
  draw_rect(Rect2(0,0,1280,720),Color(1.0,0.56,0.25,0.12*_dn_sunset))
 if _dn_night>0.003:
  # 暮夜深蓝轻罩：最大不透明度 0.14，保证战场 100% 清晰可读。
  draw_rect(Rect2(0,0,1280,720),Color(0.055,0.11,0.46,0.14*_dn_night))

# 多层半透明暖光晕（外层柔扩散 → 中层光雾 → 内层亮芯），以叠层近似 Additive 泛光质感。
func _light_glow(p,r,col,a,core=null):
 if a<=0.004 or r<=0.4:return
 if core==null:core=Color(1.0,0.95,0.80)
 draw_circle(p,r*2.65,Color(col.r,col.g,col.b,a*0.10))
 draw_circle(p,r*1.65,Color(col.r,col.g,col.b,a*0.17))
 draw_circle(p,r*0.92,Color(col.r,col.g,col.b,a*0.27))
 draw_circle(p,r*0.42,Color(core.r,core.g,core.b,a*0.62))

func _night_lights():
 var nk=clampf((_dn_night-0.10)/0.30,0.0,1.0)
 if nk<=0.0:return
 var warm=Color(1.0,0.76,0.40)
 var warm_core=Color(1.0,0.95,0.78)
 # 1) 主城窗格与尖塔 / 城镇市政厅
 for c in s.cities:
  if c.f>=9 or not known_city(c):continue
  var p=point(c.p)
  if p.x<-420.0 or p.x>1700.0 or p.y<-700.0 or p.y>1320.0:continue
  var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
  if c.idx==FREE_CITY:
   var fk=k*.56
   var base0=nk*(0.94+0.06*sin(time*2.2+7.0))
   for off in PALACE_WINDOWS[7]:
    _light_glow(p+off*fk, maxf(4.0,6.2*fk), warm, 0.68*base0, warm_core)
   for off in PALACE_SPIRES[7]:
    _light_glow(p+off*fk, maxf(3.2,4.6*fk), Color(1.0,0.82,0.48), 0.52*base0, warm_core)
  elif c.idx<7:
   var base=nk*(0.94+0.06*sin(time*2.2+float(c.idx)*1.3))
   var wl=PALACE_WINDOWS[c.idx]
   for wi in wl.size():
    var off=wl[wi]
    _light_glow(p+off*k, 6.8*k*(0.92+0.08*sin(time*3.1+float(wi)*0.9+c.idx)), warm, 0.72*base, warm_core)
   var sl=PALACE_SPIRES[c.idx]
   for si in sl.size():
    _light_glow(p+sl[si]*k, 4.8*k, Color(1.0,0.82,0.48), 0.58*base, warm_core)
  else:
   if c.f>=7 and zoom<.42:continue
   _light_glow(p+Vector2(0,-33.0*k), 10.0*k, warm, 0.68*nk, warm_core)
   _light_glow(p+Vector2(-17.0*k,-19.0*k), 5.2*k, warm, 0.42*nk, warm_core)
   _light_glow(p+Vector2(17.0*k,-19.0*k), 5.2*k, warm, 0.42*nk, warm_core)
 # 2) 冶矿厂炉口（含在建？仅已落成 plot kind==2）
 for c in s.cities:
  if c.f>=9:continue
  if c.f!=s.who and not (c.get("visited",false) and known_city(c)):continue
  if absf(wrap_dx(c.p.x,cam.x))>radius(c)+760.0/maxf(zoom,.3) or absf(c.p.y-cam.y)>radius(c)+760.0/maxf(zoom,.3):continue
  var kk=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
  for j in c.plots.size():
   if c.plots[j]!=2 or not sight.known(plot(c,j)):continue
   var b=point(plot(c,j))
   if b.x<-70.0 or b.x>1350.0 or b.y<-40.0 or b.y>780.0:continue
   var pul=0.5+0.5*sin(time*4.2+float(j)*1.7+b.x*0.013)
   _light_glow(b+Vector2(-3.4*kk,-12.5*kk), 15.5*kk, Color(1.0,0.56,0.24), (0.42+0.15*pul)*nk, Color(1.0,0.88,0.56))
 # 3) 璃月大桥灯柱（与 great_bridge 的 i%10==0 或 i==35 灯位一致）
 var ba=SOUTH_A+Vector2(-13.0,0.0)
 var bb=SOUTH_B+Vector2(-13.0,0.0)
 var bh=(bb.y-ba.y)/40.0
 var bz=clampf(zoom,.6,2.4)
 for i in 40:
  if not (i%10==0 or i==35):continue
  var bpw=ba+Vector2(0.0,bh*float(i))
  if not sight.known(bpw):continue
  for sign_ in [-1,1]:
   var lsp=point(Vector2(bpw.x+float(sign_)*55.0,bpw.y-29.0))
   if lsp.x<-40.0 or lsp.x>1320.0 or lsp.y<-30.0 or lsp.y>760.0:continue
   _light_glow(lsp, 11.5*bz, Color(1.0,0.68,0.30), (0.64+0.07*sin(time*5.2+float(i)+float(sign_)))*nk, Color(1.0,0.92,0.66))
 # 4) 地脉之花（藏金暖金 / 启示清蓝）
 for lz in s.get("ley",[]):
  if typeof(lz)!=TYPE_DICTIONARY:continue
  if str(lz.get("state","idle"))=="cleared":continue
  var lp=point(lz.p)
  if lp.x<-70.0 or lp.x>1350.0 or lp.y<-60.0 or lp.y>800.0:continue
  var lk=clampf(zoom,.62,2.4)
  var lkind=int(lz.get("kind",0))
  var lcol=Color(1.0,0.80,0.40) if lkind==0 else Color(0.42,0.78,1.0)
  var lcore=Color(1.0,0.93,0.72) if lkind==0 else Color(0.86,0.97,1.0)
  _light_glow(lp+Vector2(0,-15.0*lk), 21.0*lk, lcol, (0.64+0.10*sin(time*2.6+float(lkind)))*nk, lcore)
 # 5) 仙灵柱
 for w in s.wisps:
  if not (w.seen or sight.known(w.home)):continue
  var wp=point(w.home)
  if wp.x<-60.0 or wp.x>1340.0 or wp.y<-30.0 or wp.y>780.0:continue
  var wk=clampf(zoom,.65,2.5)
  _light_glow(wp+Vector2(0,-34.0*wk), 15.0*wk, Color(0.38,0.86,1.0), (0.46+0.08*sin(time*2.2+w.home.x*0.01))*nk, Color(1.0,0.93,0.72))

# ============================ Wave 1：世界层动态光影调色与七国生态微粒 ============================
func world_atmosphere():
 if screen!="map" or tab==6:return
 if DisplayServer.get_name()=="headless":return
 if s.is_empty():return
 var era=int(s.get("era",0))
 var abyss=float(s.get("abyss",0.0))
 if cfg_quality>=1:_atmo_vignette(era,abyss)
 if cfg_daynight:
  _daynight_grade()
  if _dn_night>0.10:_night_lights()
 if cfg_quality>=1:_atmo_particles(regions.location(cam),era)

func _atmo_prep():
 if _vg_ready:return
 _vg_ready=true
 var w=1280.0
 var h=720.0
 _vg_l1=PackedVector2Array([Vector2(0,0),Vector2(112,0),Vector2(112,h),Vector2(0,h)])
 _vg_l2=PackedVector2Array([Vector2(112,0),Vector2(286,0),Vector2(286,h),Vector2(112,h)])
 _vg_r1=PackedVector2Array([Vector2(w-120,0),Vector2(w,0),Vector2(w,h),Vector2(w-120,h)])
 _vg_r2=PackedVector2Array([Vector2(w-300,0),Vector2(w-120,0),Vector2(w-120,h),Vector2(w-300,h)])
 _vg_t1=PackedVector2Array([Vector2(112,0),Vector2(w-120,0),Vector2(w-120,76),Vector2(112,76)])
 _vg_t2=PackedVector2Array([Vector2(112,76),Vector2(w-120,76),Vector2(w-120,206),Vector2(112,206)])
 _vg_b1=PackedVector2Array([Vector2(112,h-82),Vector2(w-120,h-82),Vector2(w-120,h),Vector2(112,h)])
 _vg_b2=PackedVector2Array([Vector2(112,h-214),Vector2(w-120,h-214),Vector2(w-120,h-82),Vector2(112,h-82)])
 _vg_sun1=PackedVector2Array([Vector2(0,0),Vector2(640,0),Vector2(0,500)])
 _vg_sun2=PackedVector2Array([Vector2(0,0),Vector2(300,0),Vector2(0,250)])
 _vg_sun3=PackedVector2Array([Vector2(0,0),Vector2(130,0),Vector2(0,110)])

# 电影感暗角（最大 alpha ≤ 0.16，绝不压暗 HUD/抽屉）+ 左上暖阳微光（时代推进 / 深渊压迫调色）
func _atmo_vignette(era,abyss):
 _atmo_prep()
 var danger=abyss>=70.0 or era>=4
 var pulse=0.5+0.5*sin(time*0.9)
 # 外带 ea 与内带 emid 叠加后的角部合成上限 ≤ 0.16（1-(1-ea)(1-emid) ≤ 0.158）
 var ea=0.106+(0.006*pulse if danger else 0.0)
 var emid=0.052
 var ec=Color(0.027,0.075,0.11,1.0)
 if danger:
  var mixv=clampf(abyss/100.0,0.0,1.0)
  ec=Color(0.17,0.045,0.14,1.0).lerp(Color(0.24,0.055,0.10,1.0),mixv)
 elif era>=2:
  ec=Color(0.05,0.072,0.095,1.0)
 if _dn_night>0.01:
  ec=ec.lerp(Color(0.018,0.040,0.150,1.0),clampf(_dn_night*0.85,0.0,0.85))
 var c_out=Color(ec.r,ec.g,ec.b,ea)
 var c_mid=Color(ec.r,ec.g,ec.b,emid)
 var c_in=Color(ec.r,ec.g,ec.b,0.0)
 draw_polygon(_vg_l1,PackedColorArray([c_out,c_mid,c_mid,c_out]))
 draw_polygon(_vg_l2,PackedColorArray([c_mid,c_in,c_in,c_mid]))
 draw_polygon(_vg_r1,PackedColorArray([c_mid,c_out,c_out,c_mid]))
 draw_polygon(_vg_r2,PackedColorArray([c_in,c_mid,c_mid,c_in]))
 draw_polygon(_vg_t1,PackedColorArray([c_out,c_out,c_mid,c_mid]))
 draw_polygon(_vg_t2,PackedColorArray([c_mid,c_mid,c_in,c_in]))
 draw_polygon(_vg_b1,PackedColorArray([c_mid,c_mid,c_out,c_out]))
 draw_polygon(_vg_b2,PackedColorArray([c_in,c_in,c_mid,c_mid]))
 var sun_a=0.072
 var sc=Color(1.0,0.95,0.82,1.0)
 if danger:
  sun_a=0.040+0.010*pulse
  sc=Color(1.0,0.56,0.44,1.0).lerp(Color(0.84,0.40,0.64,1.0),clampf((abyss-60.0)/40.0,0.0,1.0))
 elif era>=2:
  sun_a=0.056
  sc=Color(1.0,0.82,0.56,1.0)
 # 昼夜：黄昏琥珀夕阳增强左上金光（投影同步在 ground_shadow 中略拉长）；暮夜改为淡蓝月辉；清晨微暖。
 if _dn_sunset>0.001:
  sun_a=maxf(sun_a,0.072)+0.135*_dn_sunset
  sc=sc.lerp(Color(1.0,0.66,0.30,1.0),clampf(_dn_sunset*0.88,0.0,0.88))
 elif _dn_night>0.01:
  sun_a=maxf(0.050,sun_a*(1.0-0.45*_dn_night))
  sc=sc.lerp(Color(0.58,0.70,1.0,1.0),clampf(_dn_night*0.86,0.0,0.86))
 if _dn_morning>0.001:
  sun_a+=0.036*_dn_morning
  sc=sc.lerp(Color(1.0,0.86,0.64,1.0),clampf(_dn_morning*0.55,0.0,0.55))
 draw_polygon(_vg_sun1,PackedColorArray([Color(sc.r,sc.g,sc.b,sun_a*0.30),Color(sc.r,sc.g,sc.b,0.0),Color(sc.r,sc.g,sc.b,0.0)]))
 draw_polygon(_vg_sun2,PackedColorArray([Color(sc.r,sc.g,sc.b,sun_a*0.45),Color(sc.r,sc.g,sc.b,0.0),Color(sc.r,sc.g,sc.b,0.0)]))
 draw_polygon(_vg_sun3,PackedColorArray([Color(sc.r,sc.g,sc.b,sun_a*0.70),Color(sc.r,sc.g,sc.b,sun_a*0.20),Color(sc.r,sc.g,sc.b,0.0)]))

# 七国生态像素微粒：屏幕空间确定性循环 32 颗（零分配）；按 regions.location(cam) 切换地域特征
func _atmo_particles(reg,era):
 var w=1280.0
 var h=720.0
 var t=time
 for i in 32:
  var fi=float(i)
  var a=fposmod(fi*0.6180339887+0.137,1.0)
  var b=fposmod(fi*0.7548776662+0.421,1.0)
  var c=fposmod(fi*0.3819660113+0.733,1.0)
  var d=fposmod(fi*0.2360679775+0.091,1.0)
  if reg==0:
   # 蒙德 · 蒲公英绒絮：轻盈右飘的白色绒球与小伞絮
   var x=fposmod(a*(w+90.0)+t*(10.0+16.0*c),w+90.0)-45.0+sin(t*0.8+fi*1.7)*12.0
   var y=fposmod(b*(h+70.0)-t*(5.0+7.0*d),h+70.0)-35.0+sin(t*1.1+fi*2.3)*10.0
   var al=0.34+0.34*(0.5+0.5*sin(t*1.5+fi*2.1))
   var s=3.0 if c<0.45 else 2.0
   draw_rect(Rect2(roundf(x)-1.5,roundf(y)-1.5,s+3.0,s+3.0),Color(0.93,0.98,1.0,al*0.18))
   draw_rect(Rect2(roundf(x),roundf(y),s,s),Color(0.96,0.99,1.0,al))
   draw_rect(Rect2(roundf(x)+s,roundf(y)-1.0,1.0,2.0),Color(0.96,0.99,1.0,al*0.6))
   if i%4==0:
    draw_rect(Rect2(roundf(x)-2.0,roundf(y)+1.0,2.0,1.0),Color(0.96,0.99,1.0,al*0.5))
  elif reg==1:
   if i%3==0:
    # 璃月 · 枫叶：沿暖风斜落并左右翻飞
    var x=fposmod(a*(w+60.0)+t*(24.0+18.0*c),w+60.0)-30.0+sin(t*1.6+fi*1.9)*20.0
    var y=fposmod(b*(h+60.0)+t*(17.0+14.0*d),h+60.0)-30.0
    var al=0.50+0.28*(0.5+0.5*sin(t*1.2+fi*1.3))
    var leaf=Color(0.95,0.48,0.20,al) if d<0.5 else Color(0.85,0.29,0.19,al)
    if sin(t*2.0+fi*1.7)>0.0:
     draw_rect(Rect2(roundf(x),roundf(y),4.0,3.0),leaf)
     draw_rect(Rect2(roundf(x)+4.0,roundf(y)+1.0,1.0,1.0),Color(0.66,0.20,0.13,al))
     draw_rect(Rect2(roundf(x)+1.0,roundf(y)+1.0,2.0,1.0),Color(1.0,0.66,0.34,al*0.75))
    else:
     draw_rect(Rect2(roundf(x),roundf(y),3.0,4.0),leaf)
     draw_rect(Rect2(roundf(x)+1.0,roundf(y)-1.0,1.0,1.0),Color(0.66,0.20,0.13,al))
     draw_rect(Rect2(roundf(x)+1.0,roundf(y)+1.0,1.0,2.0),Color(1.0,0.66,0.34,al*0.75))
   else:
    # 璃月 · 暖金光尘：缓缓上浮的琥珀光点
    var x=fposmod(a*(w+40.0)+t*(9.0+10.0*c),w+40.0)-20.0+sin(t*0.9+fi*2.0)*8.0
    var y=fposmod(b*(h+40.0)-t*(10.0+12.0*d),h+40.0)-20.0
    var al=0.36+0.36*(0.5+0.5*sin(t*2.2+fi*2.7))
    draw_rect(Rect2(roundf(x)-1.0,roundf(y)-1.0,4.0,4.0),Color(1.0,0.82,0.44,al*0.22))
    draw_rect(Rect2(roundf(x),roundf(y),2.0,2.0),Color(1.0,0.86,0.48,al))
    if i%5==0:draw_rect(Rect2(roundf(x)-1.0,roundf(y)-1.0,4.0,1.0),Color(1.0,0.90,0.60,al*0.65))
  elif reg==2:
   # 稻妻 · 粉紫樱花瓣：斜落翻飞的两片式花瓣
   var x=fposmod(a*(w+50.0)-t*(15.0+13.0*c),w+50.0)-25.0+sin(t*1.2+fi*1.8)*16.0
   var y=fposmod(b*(h+50.0)+t*(18.0+14.0*d),h+50.0)-25.0
   var al=0.44+0.28*(0.5+0.5*sin(t*1.4+fi*2.2))
   var col=Color(1.0,0.70,0.82,al) if i%4!=0 else Color(0.84,0.62,0.95,al)
   if sin(t*1.8+fi*1.3)>0.0:
    draw_rect(Rect2(roundf(x),roundf(y),4.0,3.0),col)
    draw_rect(Rect2(roundf(x)+1.0,roundf(y)+3.0,2.0,1.0),Color(1.0,0.84,0.91,al*0.75))
   else:
    draw_rect(Rect2(roundf(x),roundf(y),3.0,4.0),col)
    draw_rect(Rect2(roundf(x)+3.0,roundf(y)+1.0,1.0,2.0),Color(1.0,0.84,0.91,al*0.75))
  elif reg==3:
   # 须弥 · 翠绿孢子：林间缓慢漂浮、明灭呼吸的荧光孢子
   var x=a*w+sin(t*0.6+fi*1.9)*24.0+cos(t*0.37+fi)*10.0
   var y=fposmod(b*(h+40.0)-t*(7.0+8.0*c),h+40.0)-20.0+cos(t*0.8+fi*1.1)*8.0
   var al=0.36+0.44*(0.5+0.5*sin(t*1.7+fi*2.4))
   var col=Color(0.62,0.98,0.52,al) if i%3!=0 else Color(0.84,1.0,0.60,al)
   if i%2==0:draw_rect(Rect2(roundf(x)-1.5,roundf(y)-1.5,5.0,5.0),Color(0.58,0.95,0.48,al*0.26))
   var cs=3.0 if i%3==0 else 2.0
   draw_rect(Rect2(roundf(x),roundf(y),cs,cs),col)
  elif reg==4:
   # 枫丹 · 淡蓝水汽微珠：斜向上浮的透明水珠与高光
   var x=fposmod(a*(w+40.0)+t*(13.0+9.0*c),w+40.0)-20.0
   var y=fposmod(b*(h+40.0)-t*(6.0+9.0*d),h+40.0)-20.0+sin(t*1.4+fi)*6.0
   var al=0.36+0.34*(0.5+0.5*sin(t*1.9+fi*2.0))
   draw_rect(Rect2(roundf(x)-1.5,roundf(y)-1.0,6.0,6.0),Color(0.62,0.86,1.0,al*0.18))
   draw_rect(Rect2(roundf(x),roundf(y),3.0,4.0),Color(0.70,0.90,1.0,al))
   draw_rect(Rect2(roundf(x)+1.0,roundf(y),1.0,2.0),Color(0.96,0.99,1.0,al*0.9))
   if i%3==0:draw_rect(Rect2(roundf(x)-1.0,roundf(y)+1.0,5.0,2.0),Color(0.66,0.88,1.0,al*0.30))
  elif reg==5:
   # 纳塔 · 上升暖红余烬：快速升腾、闪烁并带一点亮芯的火星
   var x=fposmod(a*(w+30.0)+t*(10.0+11.0*c)+sin(t*1.7+fi*2.3)*22.0,w+30.0)-15.0
   var y=fposmod(b*(h+60.0)-t*(40.0+44.0*d),h+60.0)-30.0
   var fl=0.5+0.5*sin(t*4.2+fi*3.1)
   var al=(0.40+0.48*fl)*(0.55+0.45*clampf(y/(h*0.35),0.0,1.0))
   draw_rect(Rect2(roundf(x)-1.0,roundf(y)-1.0,5.0,5.0),Color(1.0,0.42,0.18,al*0.22))
   draw_rect(Rect2(roundf(x),roundf(y),3.0,3.0),Color(1.0,0.46,0.22,al))
   if i%2==0:draw_rect(Rect2(roundf(x)+1.0,roundf(y)+1.0,1.0,1.0),Color(1.0,0.86,0.50,minf(1.0,al*1.25)))
  elif reg==6:
   # 至冬 · 双层斜飘雪花：远层细慢小雪粒 + 近层大而快的十字晶芒雪花
   if i%2==0:
    var x=fposmod(a*(w+50.0)-t*(16.0+8.0*c),w+50.0)-25.0+sin(t*0.9+fi*1.6)*8.0
    var y=fposmod(b*(h+50.0)+t*(22.0+10.0*d),h+50.0)-25.0
    var al=0.40+0.24*(0.5+0.5*sin(t*1.3+fi*2.0))
    draw_rect(Rect2(roundf(x),roundf(y),2.0,2.0),Color(0.86,0.94,1.0,al))
   else:
    var x=fposmod(a*(w+70.0)-t*(42.0+16.0*c),w+70.0)-35.0+sin(t*1.2+fi*1.9)*12.0
    var y=fposmod(b*(h+70.0)+t*(52.0+20.0*d),h+70.0)-35.0
    var al=0.62+0.26*(0.5+0.5*sin(t*1.6+fi*2.4))
    var px=roundf(x)
    var py=roundf(y)
    draw_rect(Rect2(px,py,3.0,3.0),Color(0.95,0.98,1.0,al))
    draw_rect(Rect2(px-2.0,py+1.0,2.0,1.0),Color(0.86,0.94,1.0,al*0.75))
    draw_rect(Rect2(px+3.0,py+1.0,2.0,1.0),Color(0.86,0.94,1.0,al*0.75))
    draw_rect(Rect2(px+1.0,py+3.0,1.0,2.0),Color(0.86,0.94,1.0,al*0.6))
  else:
   # 海域 / 边境：清透的海风微尘
   var x=fposmod(a*(w+80.0)+t*(12.0+10.0*c),w+80.0)-40.0
   var y=fposmod(b*(h+60.0)-t*(4.0+6.0*d),h+60.0)-30.0+sin(t*1.0+fi*1.5)*10.0
   var al=0.24+0.24*(0.5+0.5*sin(t*1.3+fi*2.0))
   draw_rect(Rect2(roundf(x),roundf(y),2.0,2.0),Color(0.76,0.93,0.97,al))
