# render_layer.gd —— 地图 / 单位 / 场景美术渲染层（里程碑 0 从 main.gd 拆出）
extends "res://ui_kit.gd"

func actor_icon(i,row,p,k=1.0):
 draw_texture_rect_region(sprites,Rect2((p-Vector2(32,61)*k).round(),Vector2(64,64)*k),Rect2(64*i,64*row,64,64))

func face_dir(u,fallback=1.0):
 if u==null:return fallback
 var uid=int(u.uid)
 var dx=0.0
 var atk_age=s.t-float(u.get("attack_at",-99.0))
 if atk_age>=0.0 and atk_age<0.45:
  if u.uid==player.uid:dx=world(mouse).x-u.p.x
  else:
   var tv=by_id.get(u.get("aim",-1))
   if tv!=null:dx=tv.p.x-u.p.x
 if absf(dx)<1.0:
  var mdx=u.p.x-u.last_p.x
  if absf(mdx)>0.18:dx=mdx
  elif u.get("walk",false) and absf(u.dest.x-u.p.x)>2.0:dx=u.dest.x-u.p.x
 if absf(dx)>0.18:
  var dir=1.0 if dx>0.0 else -1.0
  unit_facing[uid]=dir
  return dir
 return float(unit_facing.get(uid,fallback))

func draw_unit_sheet(tex,src_rect,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var facing=face_dir(u,1.0)
 var uid=int(u.uid) if u!=null else 0
 var walking=(u!=null and bool(u.get("walk",false)) and not paused)
 var bob=0.0
 var rot=0.0
 var sx=facing
 var sy=1.0
 var off=Vector2.ZERO
 if floating:
  bob=4.5+sin(time*3.2+uid*.7)*3.2
 elif walking:
  bob=absf(sin(time*10.5+uid))*3.8
  rot=sin(time*10.5+uid)*0.065*facing
 elif u!=null and not paused:
  var br=sin(time*3.0+uid*1.13)
  sy=1.0+0.024*br
  sx=facing*(1.0-0.012*br)
 if u!=null:
  var atk_age=s.t-float(u.get("attack_at",-99.0))
  if atk_age>=0.0 and atk_age<0.22:
   var pulse=sin((atk_age/0.22)*PI)
   off.x+=facing*pulse*7.5*(draw_size/48.0)
   rot+=facing*pulse*0.13
   sx*=(1.0+0.07*pulse)
   sy*=(1.0-0.04*pulse)
 draw_set_transform((p+off-Vector2(0,bob)).round(),rot,Vector2(sx,sy))
 draw_texture_rect_region(tex,Rect2(-draw_size*.5,-draw_size,draw_size,draw_size),src_rect,tint)
 draw_set_transform(Vector2.ZERO)

func draw_hero_sprite(who,p,k,u=null,aura=false):
 var idx=clampi(who,0,7)
 if aura:
  var ec=colour(idx)
  draw_set_transform(p,0,Vector2(1,.42))
  draw_circle(Vector2.ZERO,k*15.5,Color(ec.r,ec.g,ec.b,0.14+0.05*sin(time*2.6)))
  draw_arc(Vector2.ZERO,k*15.0,0,TAU,32,Color(ec.r,ec.g,ec.b,0.48+0.16*sin(time*3.2)),1.5,true)
  draw_set_transform(Vector2.ZERO)
  for mi in 3:
   var ang=time*1.6+mi*TAU/3.0+idx
   var mp=p+Vector2(cos(ang)*16.0*k,sin(ang)*6.2*k-7.0*k)
   draw_circle(mp,2.0*clampf(k,.7,1.6),Color(ec.r,ec.g,ec.b,0.72))
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_unit_sheet(HEROES_TEX,src,p,48.0*k,u)

func draw_hero_bust(who,center,radius):
 var idx=clampi(who,0,7)
 var ec=colour(idx)
 draw_circle(center,radius,Color("081b23"))
 draw_circle(center,radius-2.0,Color(ec.r,ec.g,ec.b,0.14))
 draw_arc(center,radius,0,TAU,44,Color("d7b06a"),2.0,true)
 draw_arc(center,radius-3.2,0,TAU,44,Color(ec.r,ec.g,ec.b,0.45),1.2,true)
 var sz=radius*2.04
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_texture_rect_region(HEROES_TEX,Rect2((center-Vector2(sz*.5,sz*.52)).round(),Vector2(sz,sz)),src)

func draw_enemy_sprite(slot,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var idx=clampi(slot,0,11)
 var src=Rect2((idx%4)*112,floori(idx/4.0)*112,112,112)
 draw_unit_sheet(ENEMIES_TEX,src,p,draw_size,u,tint,floating)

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

func point(p):return (p-cam)*zoom+Vector2(640,334)+shake_vec

func world(p):return ((p-Vector2(640,334)-shake_vec)/zoom+cam).clamp(Vector2(6,6),SIZE-Vector2(6,6))

func ring(p,r,c):
 draw_arc(p,r,0,TAU,40,c,2.0)

func tag(msg,p,c,sz=14):
 var previous=paper_mode
 paper_mode=false
 var w=font.get_string_size(msg,0,-1,sz).x+16
 box(roundf(p.x-w*.5),p.y-12,w,24,Color("0a1d2aee"),Color("678088"))
 txt(msg,p.x,p.y,sz,c,1)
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

func map_draw():
 selected_ids.clear()
 for uid in group_ids:selected_ids[uid]=true
 shore.position=point(Vector2.ZERO)
 shore.scale=SIZE*zoom/land.get_size()
 shore.material.set_shader_parameter("magnification",zoom)
 ground_art()
 highways()
 draw_districts()
 draw_texture_rect(sight.texture(),Rect2(point(Vector2.ZERO),SIZE*zoom),false)
 ground_lens()
 field_art()
 var a=point(player.p)
 if a.distance_to(point(player.dest))>24 and not observing:
  var prev=a
  var trail=player.get("nav",PackedVector2Array())
  if player.get("nav_goal",Vector2.ZERO)!=player.dest:
   var dest=roads.valid(player.dest)
   if trail_target!=dest or trail_origin!=player.p:
    trail_target=dest
    trail_origin=player.p
    trail_cache=roads.route(player.p,dest)
   trail=trail_cache
  for waypoint in trail:
   var next=point(waypoint)
   trail_segment(prev,next,PAPER)
   prev=next
  var end=point(roads.valid(player.dest))
  trail_segment(prev,end,PAPER)
  ring(end,8,GOLD)
 for c in s.cities:
  if not known_city(c):continue
  var p=point(c.p).round()
  if not Rect2(-740,-690,2760,2100).has_point(p):continue
  var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
  if c.f==9:
   actor_icon(0,4,p,k)
   continue
  if zoom>=.49 and (c.f==s.who or c.get("visited",false)):
   for j in c.plots.size():
    var kind=occupant(c,j)
    if kind<0 or not sight.known(plot(c,j)):continue
    var b=point(plot(c,j)).round()
    if not Rect2(-90,0,1460,810).has_point(b):continue
    var title=towns.name(kind)
    var loss=c.get("damage",{}).get(j,0)
    if loss>0:
     bar(b.x-23,b.y-52*k,46,4,1-loss/180.0,RED)
     if loss>=180:title+=" · 受损"
    if kind==2:piece(2,b,k*1.16)
    else:tile(kind,b,k*.87)
    var hover=mouse.distance_to(b-Vector2(0,18*k))<23*k
    if zoom>=1.05 or hover or kind==5 and zoom>.78:tag(title,b+Vector2(0,12),JADE if kind==5 else PAPER,13)
    if hover and sight.known(plot(c,j)):mouse_tip=title+"  ·  "+towns.land_name(c.land[j],plot(c,j))+towns.bonus(kind,c.land[j])+"   ·   "+CAPS[c.idx]
   for w in c.works:
    if w.site<0 or not sight.known(plot(c,w.site)):continue
    var build=point(plot(c,w.site))
    ring(build,20*zoom,GOLD)
    tag(towns.name(w.kind)+(" · 待建" if w.hold else "施工中"),build-Vector2(0,28),GOLD,13)
  if c.idx<7:palace(c.idx,p,k)
  else:actor_icon(mini(c.f,7),0,p,k)
  if anchor_on(c):mark(p.x+(40.0 if c.idx<7 else 16.0)*k,p.y-(118.0 if c.idx<7 else 30.0)*k,Color("8fd8ff"),maxi(3,int(4*k)))
  if c.build[4]>0:piece(0,p+Vector2(0,6*k),k*(3.75 if c.idx<7 else 1.53))
  if zoom>.68 and (c.f==s.who or c.get("visited",false)):citizens(c)
  var py=p.y-(178 if c.idx<7 else 53)*k-12
  if c.idx<7 and p.y>122 and p.y<560 and py<78:py=p.y+24+12*k
  if zoom>.14 or c.idx<7 or c.idx==FREE_CITY or mouse.distance_to(p)<18:
   tag(("◆ " if c.idx<7 else "")+CAPS[c.idx]+"  "+str(c.pop)+"人"+((" · "+industry.title(c)) if zoom>=.85 and industry.title(c)!="" else (" · 市政府" if zoom>=1.04 else "")),Vector2(p.x,py),colour(c.f),15 if c.idx<7 else 14)
   if c.hp<c.maxhp:bar(p.x-32,py+13,64,4,c.hp/c.maxhp,RED)
  if city_hit(c,mouse):mouse_tip=CAPS[c.idx]+" · "+NAMES[c.f]+("   点击查看" if observing else "   靠近按 F 进入市政府")
 pillar_art()
 for z in s.spots:
  if not z.seen or (z.kind=="box" and not chest_visible(z)):continue
  if z.sealed or (z.done and (z.kind!="nail" or s.era<4)):continue
  var p=point(z.p)
  if not Rect2(-90,0,1460,810).has_point(p):continue
  var k=clampf(zoom,.64,2.8)
  if z.kind=="nail":
   ring(p,13*k+sin(time*3)*3,RED if s.era==4 else Color("b65cf9"))
   p.y+=sin(time*2)*4
  if z.kind in ["abyss","camp"]:continue
  if z.kind=="ruin":
   tile(10,p,k)
   if zoom>=.78:tag("古龙遗迹",p+Vector2(0,16),JADE)
  elif z.kind=="box":sprite91(11,p-Vector2(0,10*k),33*k)
  else:actor_icon({"box":1,"nail":2}[z.kind],4,p,k)
  if mouse.distance_to(p-Vector2(0,10))<32:mouse_tip=site_name(z)+" · 右键前往"
  if z.kind=="nail" and zoom>1:tag(site_name(z),p+Vector2(0,19),RED if s.era==4 else PAPER)
 # v1.0-rc2：大世界地脉之花（4 朵常驻：2 藏金 / 2 启示）
 for li in s.get("ley",[]).size():
  var lz=s.ley[li]
  if typeof(lz)!=TYPE_DICTIONARY:continue
  var lstate=str(lz.get("state","idle"))
  if lstate=="cleared":continue
  var lp=point(lz.p)
  if not Rect2(-80,-30,1440,810).has_point(lp):continue
  var lk=clampf(zoom,.62,2.4)
  var remain=maxf(0.0,float(lz.get("deadline",0.0))-s.t)
  ley_art(int(lz.get("kind",0)),lp,lk,lstate,remain,lstate=="active")
  if lstate=="active":
   tag("%s · %d 秒"%[progression.ley_name(lz.kind),ceili(remain)],lp-Vector2(0,48*lk),GOLD,13)
   if mouse.distance_to(lp-Vector2(0,16*lk))<34*lk:mouse_tip="%s · 清剿剩余荒野守卫（%d 秒）"%[progression.ley_name(lz.kind),ceili(remain)]
  else:
   if zoom>=.5 or mouse.distance_to(lp-Vector2(0,16*lk))<30*lk:
    tag(progression.ley_name(lz.kind),lp-Vector2(0,48*lk),Color("ffd36b") if int(lz.kind)==0 else Color("8fe2ff"),13)
   if mouse.distance_to(lp-Vector2(0,16*lk))<34*lk:
    mouse_tip="%s · 靠近按 F 激活，30 秒内清剿守卫可获奖励"%progression.ley_name(lz.kind)
 for index in range(1,s.units.size()+1):
  var u=s.units[index%s.units.size()]
  if u.hp<=0:continue
  var p=point(smooth(u)).round()
  if not Rect2(-60,-5,1400,795).has_point(p) or not visible_unit(u):continue
  var hero=u.uid==player.uid
  if s.units.size()>290 and u.kind=="army" and u.mark<0 and u.shield<=0 and mouse.distance_squared_to(p)>1100:
   var scale=clampf(zoom,.78,2.6)*.85
   if u.walk:p.y-=absf(sin(time*10+u.uid))*3
   soldier(u.f,u.job,p,scale)
   if selected_ids.has(u.uid):box(p.x-11,p.y,22,2,JADE)
   if u.hp<u.maxhp:bar(p.x-10,p.y+2,20,3,u.hp/u.maxhp,colour(u.f))
   else:box(p.x-5,p.y+1,10,2,colour(u.f))
   continue
  if hero and u.f==5 and u.active>s.t+14.64:continue
  if u.kind=="den":
   if u.get("cave",false):sprite91(3,p-Vector2(0,23*zoom),76*zoom)
   elif u.abyss:
    if u.opened:abyss_art(p,zoom)
    else:
     sprite91(16,p-Vector2(0,33*zoom),80*zoom)
     ring(p-Vector2(0,49*zoom),16*zoom,Color("9475d7"))
   else:tile(11,p,clampf(zoom*.74,.52,2.1))
   bar(p.x-31,p.y+4,62,5,u.hp/u.maxhp,RED)
   tag(("棕熊山洞 " if u.get("cave",false) else (("深渊传送门 " if u.opened else "封闭的深渊门 ") if u.abyss else ("袭击型巢穴 " if u.raider else "留守型巢穴 ")))+str(ceili(u.hp)),p-Vector2(0,(82 if u.abyss else 39)*zoom+12),RED,14)
   if u.mark>=0:tag(ELE[u.mark],p-Vector2(0,48*zoom),colour(u.mark))
   continue
  if zoom<.48 and not hero and u.kind!="boss":
   draw_circle(p,3,colour(u.f))
   continue
  var k=clampf(zoom,.98,2.6)*(1.28 if hero or u.kind=="boss" else .85)
  var c=colour(u.f)
  draw_set_transform(p,0,Vector2(1,.42))
  draw_circle(Vector2.ZERO,k*(12.0 if hero or u.kind=="boss" else 10.0),Color("0d232578"))
  if hero or u.uid==selected or selected_ids.has(u.uid):ring(Vector2.ZERO,k*13,JADE if selected_ids.has(u.uid) else GOLD)
  draw_set_transform(Vector2.ZERO)
  # 天命共鸣 · 全军总攻：主角与 260px 内友军脚下的金色共鸣光环
  if progression.burst_active() and (hero or (u.kind in ["army","officer"] and u.f<8 and friend(u.f,s.who))) and (u.uid==player.uid or u.p.distance_to(player.p)<=progression.burst_radius()):
   draw_set_transform(p,0,Vector2(1,.42))
   var bcol=Color(1.0,0.86,0.45,0.52+0.24*sin(time*6.0+u.uid))
   draw_arc(Vector2.ZERO,k*22.0,0,TAU,36,bcol,2.2,true)
   draw_arc(Vector2.ZERO,k*29.0,0,TAU,36,Color(1.0,0.72,0.3,0.26),1.4,true)
   draw_set_transform(Vector2.ZERO)
  if u.has("species"):
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*4
   frontier_unit(u,p,k)
   continue
  if u.kind=="settler":
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   if terrain(u.p)==1:actor_icon(6,4,p,k*1.45)
   else:piece(1,p,k*1.7)
   tag("拓城队 · 32人",p-Vector2(0,68*k),GOLD)
  elif u.kind=="ruler":
   draw_hero_sprite(u.f,p,k*1.42,u,true)
   mark(p.x,p.y-k*70,colour(u.f),7)
   tag(ELE[u.f]+"神",p-Vector2(0,70*k+18),colour(u.f),14)
  elif u.kind=="scholar":draw_enemy_sprite(10,p,42.0*k,u)
  elif u.kind=="spirit":
   draw_circle(p-Vector2(0,16*k),14*k,Color("48d8ff28"))
   draw_enemy_sprite(11,p,38.0*k,u,Color.WHITE,true)
  elif terrain(u.p)==1:
   if u.walk and not paused:p.y-=absf(sin(time*8+u.uid))*2.5
   actor_icon(6,4,p,k)
  elif hero:draw_hero_sprite(s.who,p,k,u,true)
  elif u.kind=="army":soldier(u.f,u.job,p,k,u)
  elif u.kind=="beast":
   if u.get("abyss",false):
    var aslot=[9,8,7][clampi(u.job,0,2)]
    draw_enemy_sprite(aslot,p,52.0*k,u,Color.WHITE,u.job==1)
   else:
    draw_enemy_sprite(4+clampi(u.job,0,2),p,44.0*k,u)
  elif u.kind=="folk":
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   local_sprite(16+4*(u.uid%2)+(int(s.t*8+u.uid)%4 if u.walk else 1),p,k*.91,u.dest.x<u.p.x)
  elif u.kind=="officer":soldier(u.f,7,p,k*1.12,u)
  elif u.kind=="boss":draw_boss_sprite(u,p,k)
  elif u.kind=="shade":draw_enemy_sprite(7,p,46.0*k,u)
  else:
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   actor_icon({"cart":4,"envoy":5}.get(u.kind,4),4,p,k)
  if u.get("merchant",false) and u.f==s.who and zoom>=.66:tag("商人",p-Vector2(0,34*k),GOLD,13)
  if u.kind=="cart" and u.has("passengers"):tag("迁居  16 人",p-Vector2(0,34*k),GOLD,13)
  if u.kind=="envoy" and u.get("fatui",false):
   var et="愚人众使团"
   if int(u.get("carry_gnosis",-1))>=0:et="愚人众 · 携带"+story.ELE_NAMES[u.carry_gnosis]+"神之心"
   tag(et,p-Vector2(0,40*k),Color("d48cff"),13)
  if u.kind=="beast" and u.element>=0:mark(p.x-15*k,p.y-30*k,colour(u.element),4)
  if u.shield>0:ring(p-Vector2(0,18*k),21*k,GOLD)
  if u.mark>=0:tag(ELE[u.mark],p+Vector2(16*k,-34*k),colour(u.mark),13)
  if u.ice>s.t:
   var mid=p-Vector2(0,20*k)
   var ice_points=PackedVector2Array()
   for i in 6:ice_points.append(mid+Vector2.from_angle(i*PI/3-PI/2)*Vector2(19,27)*k)
   draw_colored_polygon(ice_points,Color("70caff99"))
   ice_points.append(ice_points[0])
   draw_polyline(ice_points,Color("d9ffff"),maxf(1,k*1.3))
   draw_line(ice_points[5],ice_points[0],Color.WHITE,2)
   draw_line(ice_points[4],ice_points[1],Color("e0ffff99"),1)
  if u.blessing>s.t or u.haste>s.t or u.regen>s.t:mark(p.x-15*k,p.y-24*k,colour(5 if u.blessing>s.t else (0 if u.haste>s.t else 4)),6)
  if hero:
   mark(p.x,p.y-53*k+sin(time*3)*3,INK,9)
   mark(p.x,p.y-53*k+sin(time*3)*3,GOLD,6)
  elif u.kind=="officer":
   if (u.f==s.who or not fog) and zoom>=1.3 and (u.p.distance_to(player.p)>32 or u.wounds>0):tag(u.tag if u.wounds<=0 else "休养",p+Vector2(0,17),colour(u.f),13)
  elif u.kind=="boss":tag(GODS[u.job],p-Vector2(0,(70 if u.job==4 else 62)*k),RED)
  elif u.kind=="army":
   bar(p.x-12,p.y+4,24,4,u.hp/u.maxhp,c)
   if u.vision:mark(p.x,p.y-42*k,colour(u.element))
  if u.hp<u.maxhp:
   var bh=66 if (u.kind=="boss" and u.job==4) else (58 if u.kind=="boss" else (50 if hero else (48 if u.kind=="beast" else 40)))
   bar(p.x-18,p.y-bh*k,36,4,u.hp/u.maxhp,RED if enemy(u.f,s.who) else JADE)
  if s.t-float(u.get("hurt_at",-99.0))<0.06 and not paused:
   draw_circle(p-Vector2(0,16*k),13*k,Color(1,1,1,0.32))
   ring(p-Vector2(0,16*k),13*k,Color(1,1,1,0.55))
  if mouse.distance_to(p-Vector2(0,9*k))<20:
   mouse_tip=NAMES[u.f]+" · "+(soldier_name(u) if u.kind=="army" else {"settler":"拓城队","ruler":"执政神","spirit":"水精灵","scholar":"学者","officer":u.tag,"beast":(["深渊斗士","深渊弓手","深渊投手"] if u.get("abyss",false) else ["丘丘人","丘丘人弓箭手","丘丘人投掷手"])[mini(u.job,2)],"boss":GODS[mini(u.job,4)],"envoy":"信使","cart":"迁居商队 · 16 人" if u.has("passengers") else "商队","hero":"旅者","folk":"难民","shade":"侵蚀者"}[u.kind])+"   生命 %d"%u.hp+("  "+battle.rank_name(u)+("·"+battle.elite_name(u.f) if u.get("elite",false) else "") if u.kind=="army" else "")+("   "+ELE[u.mark]+"附着 %ds"%ceili(u.aura_end-s.t) if u.mark>=0 else "")
 if s.t<bounty_pin_until and bounty_pin!=Vector2.ZERO and not paused:
  var bp=point(bounty_pin)
  var pu=0.5+0.5*sin(time*6.0)
  draw_arc(bp,22.0+6.0*pu,0,TAU,32,Color(1.0,0.82,0.45,0.85),2.5,true)
  draw_arc(bp,32.0+8.0*pu,0,TAU,32,Color(1.0,0.82,0.45,0.35),1.5,true)
  tag("悬赏目标",bp-Vector2(0,46),GOLD,13)
 combat_art()

func soldier_name(u):
 return "雇佣兵" if u.get("mercenary",false) else TROOP[u.job]

func district_known(info):
 var c=s.cities[info[1]]
 return c.f==s.who or (c.get("visited",false) and sight.known(info[0].get_center()))

func draw_districts():
 var bounds=Rect2(cam-Vector2(680,375)/zoom,Vector2(1360,750)/zoom)
 for key in chunks:
  if not bounds.intersects(Rect2(Vector2(key)*640,Vector2(640,640))):continue
  for info in chunks[key]:
   if not bounds.intersects(info[0]) or not district_known(info):continue
   var col=colour(s.cities[info[1]].f)
   var r=Rect2(point(info[0].position),info[0].size*zoom)
   draw_rect(r,Color(col,.135))
   if zoom>.7:
    draw_line(r.position,Vector2(r.end.x,r.position.y),Color("243f3922"),1)
    for x in int(info[0].size.x/40):
     var start=r.position+Vector2(40*zoom*x,0)
     draw_line(start,start+Vector2(0,r.size.y),Color("243f3922"),1)
   for e in info[2]:
    draw_line(point(e[0]),point(e[1]),Color("17303dd9"),4.5)
    draw_line(point(e[0]),point(e[1]),col,2.2)
 for c in s.cities:
  if not c.get("visited",false) or c.f>=9 or zoom<.54 or not bounds.grow(220).has_point(c.p):continue
  for j in c.plots.size():
   if occupant(c,j)<0 or not sight.known(plot(c,j)):continue
   var a=c.p
   draw_line(point(a),point(plot(c,j)),Color("866b43ab"),8*zoom)
   draw_line(point(a),point(plot(c,j)),Color("e6bd7fef"),6*zoom)

func anchor_on(c):
 if c.f==s.who:return true
 if c.idx<7 and c.f<8 and c.get("visited",false) and not enemy(c.f,s.who):return true
 return false

func portrait(i,x,y,w):
 draw_texture_rect_region(PORTRAITS,Rect2(x,y,w,w),Rect2(40*i,0,40,40))

func soldier(i,j,p,k,u=null):
 var fac=clampi(i,0,7)
 var officer=j==7
 var row=1 if j==1 else 0
 if officer:
  draw_set_transform(p,0,Vector2(1,.42))
  draw_arc(Vector2.ZERO,k*13.0,0,TAU,24,Color("ffce78aa"),1.6,true)
  draw_set_transform(Vector2.ZERO)
 var src=Rect2(fac*96,row*96,96,96)
 draw_unit_sheet(TROOPS_TEX,src,p,38.0*k,u)
 if officer:mark(p.x,p.y-42.0*k,GOLD,5)

func tile(i,p,k):
 draw_texture_rect_region(tiles,Rect2((p-Vector2(32,54)*k).round(),Vector2(64,64)*k),Rect2((i%8)*64,floori(i/8.0)*64,64,64))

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
    tag("%.1f"%maxf(0.0,z.stop-s.t),p-Vector2(0,r+14),Color("ffb4a4"),13)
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

func combat_art():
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
   var angle=z[6].angle()+t*1.4-.7
   draw_arc(p,z[1]*zoom*(.62+.38*t),angle-1.12,angle+1.12,9,c,5)
   if s.units.size()>330 and z[1]<45:continue
   draw_arc(p,z[1]*zoom*(.55+.38*t),angle-.88,angle+.88,20,Color(PAPER,1-t),2)
  else:
   if s.units.size()>330 and z[1]<=20:
    draw_arc(p,z[1]*zoom*t,0,TAU,9,c,1.8)
    continue
   draw_circle(p,z[1]*zoom*t,Color(c,.24*(1-t)))
   ring(p,z[1]*zoom*t,c)
 for z in battle.labels:
  var p=point(z[0])-Vector2(0,52*(s.t-z[3]))
  txt(z[1],p.x+1,p.y+2,17,INK,1)
  txt(z[1],p.x,p.y,17,colour(z[2]),1)
 for z in battle.reactions:
  var age=s.t-z[3]
  var p=point(z[0])-Vector2(0,32*zoom+21+age*30+21*z[4])
  if not Rect2(-60,40,1400,690).has_point(p):continue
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

func garrison(c):
 var n=0
 for u in around(c.p):
  if u.kind=="army" and u.f==c.f and territory(u.p)==c.idx:n+=1
 return n

func piece(i,p,k):
 draw_texture_rect_region(small,Rect2((p-Vector2(24,42)*k).round(),Vector2(48,48)*k),Rect2((i%8)*48,floori(i/8.0)*48,48,48))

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

func ground_art():
 if zoom<.42:return
 var region=Rect2(world(Vector2(0,20)),world(Vector2(1280,682))-world(Vector2(0,20)))
 if not decor_bounds.encloses(region):
  decor_bounds=region.grow(155)
  generate_art()
 for item in cached_decor:
  if not sight.known(item[0]):continue
  var q=point(item[0])
  if not Rect2(-30,40,1340,640).has_point(q):continue
  if item[1]==-1:box(q.x,q.y,10*zoom,2*zoom,Color("85eee758"))
  elif item[1]==-2:box(q.x,q.y,3*zoom,2*zoom,Color("315a4033"))
  elif item[1]==-3:
   var h=item[2]
   var dark=Color("15253855")
   for j in 3:
    var x=q.x+((h>>(j*4))%19-9)*zoom
    var y=q.y+((h>>(j*3))%23-11)*zoom
    var size=(3+(h>>(j+4))%9)*zoom
    box(x,y,size,2*zoom,dark)
    box(x+size-2*zoom,y-zoom*3,2*zoom,3*zoom,dark)
    box(x,y-2*zoom,size-zoom,2*zoom,Color("fbeeba50"))
  else:local_sprite(item[1],q,zoom*item[2])

func generate_art():
 cached_decor.clear()
 var a=decor_bounds.position/48
 var b=decor_bounds.end/48
 for y in range(floori(a.y),ceili(b.y)):
  for x in range(floori(a.x),ceili(b.x)):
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

func prepare_sheets():
 local_sprites.clear()
 for name_ in ["trees","decor","refugees"]:
  var img=load("res://art/"+name_+".png").get_image()
  if img.is_compressed():img.decompress()
  img.convert(Image.FORMAT_RGBA8)
  var dim=32 if name_=="refugees" else 48
  var anchors=SHEET_ANCHORS[name_]
  for j in 8:
   var tile_=img.get_region(Rect2i((j%4)*dim,int(j/4.0)*dim,dim,dim))
   local_sprites.append([ImageTexture.create_from_image(tile_),Vector2(anchors[j][0],anchors[j][1])])

func local_sprite(index,p,k,flip=false):
 var art=local_sprites[index]
 var dim=art[0].get_width()
 var anchor=art[1]
 if flip:anchor.x=dim-anchor.x
 var rect=Rect2((p-anchor*k).round(),Vector2(-dim if flip else dim,dim)*k)
 draw_texture_rect(art[0],rect,false)

func citizens(c):
 for a in c.people:
  if a.mode not in [1,3,5,6,7]:continue
  var loc=towns.location(a)
  if c.f!=s.who and not sight.known(loc):continue
  if c.idx<7 and Rect2(c.p-Vector2(90,173),Vector2(180,168)).has_point(loc):continue
  var p=point(loc)
  if a.hp<50:bar(p.x-12,p.y-20*zoom,24,3,a.hp/50.0,RED)
  if not Rect2(-25,42,1330,600).has_point(p):continue
  p+=Vector2(a.id%9-4,(0 if a.mode==7 else absf(sin(s.t*8+a.id))*2)+(a.id%5-2))
  piece(3+a.id%6,p,zoom*.79)
  if a.vision:mark(p.x,p.y-16*zoom,GOLD,4)
  if mouse.distance_to(p-Vector2(0,6))<8:mouse_tip="居民 %d · "%a.id+towns.MODE[a.mode]+"  生命 %d / 50"%a.hp+("  神之眼" if a.vision else "")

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

func highways():
 explored_roads()
 var bounds=Rect2(cam-Vector2(665,368)/zoom,Vector2(1330,736)/zoom)
 draw_set_transform(point(Vector2.ZERO),0,Vector2(zoom,zoom))
 for item in routes:
  if not bounds.intersects(item[1]):continue
  draw_polyline(item[0],Color("926940"),maxf(12,1.7/zoom))
  draw_polyline(item[0],Color("e8bd7b"),maxf(9,1.15/zoom))
  if zoom>.35:draw_polyline(item[0],Color("f4d695"),4)
 if bounds.grow(560).has_point(SOUTH_A):great_bridge()
 for span in atlas.bridges:
  if bounds.grow(60).has_point(pos(span[0])) and sight.known(pos(span[0])) and sight.known(pos(span[1])):bridge(pos(span[0]),pos(span[1]))
 if s.has("bridges"):
  for span in s.bridges:
   if bounds.grow(60).has_point(span[0]) and sight.known(span[0]) and sight.known(span[1]):bridge(span[0],span[1])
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
 draw_texture_rect_region(PALACE,Rect2((p-Vector2(96,181)*k).round(),Vector2(192,192)*k),Rect2(i*192,0,192,192))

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
 var a=world(Vector2(0,50))/40
 var b=world(Vector2(1280,720))/40
 if zoom>=.62:
  for x in range(floori(a.x),ceili(b.x)):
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
 draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
 draw_texture_rect_region(FAUNA if POSES.has(i) else WILD_ATLAS,Rect2(-dims*.5,dims),r)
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

func pillar_art():
 if zoom<.33:return
 for w in s.wisps:
  var p=point(w.home)
  var k=clampf(zoom,.65,2.5)
  if Rect2(-80,-80,1440,880).has_point(p) and (w.seen or sight.known(w.home)):
   sprite91(9 if w.mode==2 else 8,p-Vector2(0,32*k),72*k)
   if w.mode==2:
    var core=p-Vector2(0,49*k)
    draw_circle(core,(15+2*sin(time*2.4))*k,Color("14eaff28"))
    draw_circle(core,7*k,Color("9effff52"))
   if w.mode!=2:
    var direction=w.home.direction_to(w.p)
    for i in 6:
     var x=p-Vector2(0,49*k)+direction*k*(12+i*8+fmod(time*18,8))
     draw_circle(x,5*k,Color("43ddff42"))
     draw_circle(x,2*k,Color("9dffff"))
   if zoom>.74:tag("仙灵柱",p+Vector2(0,14),JADE,13)
  var pt=point(w.p)
  if w.mode!=2 and sight.known(w.p) and Rect2(-80,-80,1440,880).has_point(pt):
   var center=pt-Vector2(0,(26+sin(time*3.4)*4)*k)
   var left=w.p.x>w.home.x
   draw_circle(center,18*k,Color("1be9ff29"))
   for j in 4:
    var d=fmod(time*12+j*5,20)
    var trail=center+Vector2((1 if left else -1)*(13+d),sin(d*.28+j)*6+4)*k
    draw_circle(trail,k*(2.0-d*.06),Color("afffffaa"))
   sprite91(10,center,47*k,left)
   if zoom>.85:tag("仙灵",pt+Vector2(0,10),JADE,13)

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
 var top=p-Vector2(0,height+10)
 if not machine and u.p.distance_to(u.home)<53:top=p+Vector2(0,19)
 tag(("耕地机" if machine else "棕熊")+"  %d"%ceili(u.hp),top,RED,14)
 bar(p.x-25,top.y+12,50,4,u.hp/u.maxhp,RED)
