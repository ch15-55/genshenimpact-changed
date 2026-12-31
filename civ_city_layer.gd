# civ_city_layer.gd —— Wave 1 · 文明 6 分体式实景城市视图
# 继承链：ui_kit.gd -> render_layer.gd -> hud_layer.gd -> civ_city_layer.gd -> screens_layer.gd -> main.gd
# 只绘制三块独立面板（顶部标题条 CIV_TOP / 左下概览条 CIV_BOTTOM / 右侧建造抽屉 CIV_RIGHT），
# 中央实景地图完全敞开；所有绘制均在 paper_mode=false 的深海磨砂玻璃语言下完成。
extends "res://hud_layer.gd"

func civ_city_rects():
 if not s.has("cities") or s.cities.is_empty():return []
 var i=clampi(city,0,s.cities.size()-1)
 var c=s.cities[i]
 if c.f==s.who:return [CIV_TOP,CIV_BOTTOM,CIV_RIGHT]
 return [CIV_TOP,CIV_BOTTOM]

func civ_city_view():
 if not s.has("cities") or s.cities.is_empty():return
 var was_paper=paper_mode
 paper_mode=false
 var i=clampi(city,0,s.cities.size()-1)
 var c=s.cities[i]
 _civ_top(c)
 _civ_bottom(c)
 if c.f==s.who:_civ_right(c)
 paper_mode=was_paper

# ============================ 基础样式与文本工具 ============================

func _civ_sb(key,bg,border=Color(0,0,0,0),bw=1,radius=8,sh=0,shc=Color(0,0,0,0),sho=Vector2.ZERO):
 var k="civ_"+key
 if not ui.has(k):
  var sb=StyleBoxFlat.new()
  sb.bg_color=bg
  if border.a>0.0:
   sb.border_color=border
   sb.set_border_width_all(bw)
  sb.set_corner_radius_all(radius)
  if sh>0:
   sb.shadow_color=shc
   sb.shadow_size=sh
   sb.shadow_offset=sho
  sb.anti_aliasing=true
  ui[k]=sb
 return ui[k]

func _civ_fit(text,maxw,sz=12,fancy=false):
 var ft=titlefont if fancy else font
 var t=str(text)
 if ft.get_string_size(t,0,-1,sz).x<=maxw:return t
 while t.length()>1 and ft.get_string_size(t+"…",0,-1,sz).x>maxw:
  t=t.left(t.length()-1)
 return t+"…"

func _civ_cap_w(text,sz=12):
 return font.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+18.0

# 胶囊标签：hover 时提亮，可附带 hot 键（如方针胶囊 -> v:cities）。
func _civ_cap(text,x,cy,accent,sz=12,align=0,key="",hover=false):
 var s=str(text)
 var w=_civ_cap_w(s,sz)
 var h=float(maxi(sz+10,22))
 var px=x if align==0 else (x-w*.5 if align==1 else x-w)
 var r=Rect2(px,cy-h*.5,w,h)
 if key!="":hot.append([r,key])
 var hx=accent.to_html()
 var sb
 if hover:sb=_civ_sb("pillh_"+hx,Color(accent.r,accent.g,accent.b,.36),Color(accent.r,accent.g,accent.b,.96),1,11)
 else:sb=_civ_sb("pill_"+hx,Color(accent.r,accent.g,accent.b,.18),Color(accent.r,accent.g,accent.b,.60),1,11)
 draw_style_box(sb,r)
 var tc=Color("fffaf0") if hover else accent.lightened(.42)
 draw_string(font,Vector2(px+9.0,cy+sz*.36),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tc)
 return w

# 公开指标卡：与 city_metrics 的暗底高对比胶囊同款（ui["cap"] / ui["cap_h"]）。
func _civ_metric(x,y,w,h,sig,label,value,bar_frac=-1.0,bar_col=null,value_col=null):
 if bar_col==null:bar_col=JADE
 if value_col==null:value_col=PAPER
 var r=Rect2(x,y,w,h)
 var hov=r.has_point(mouse)
 draw_style_box(ui["cap_h"] if hov else ui["cap"],r)
 sigil(sig,x+25,y+h*.5,30)
 txt(label,x+43,y+16,12,DIM)
 txt(value,x+43,y+(37 if bar_frac>=0.0 else 40),17,value_col.lightened(.22) if hov else value_col)
 if bar_frac>=0.0:bar(x+12,y+h-8,w-24,4,clampf(bar_frac,0.0,1.0),bar_col)

func _civ_notice(r,title,sub,bg,bd,tc,sc,key):
 if typeof(bg)==TYPE_STRING:bg=Color(str(bg))
 if typeof(bd)==TYPE_STRING:bd=Color(str(bd))
 if typeof(tc)==TYPE_STRING:tc=Color(str(tc))
 if typeof(sc)==TYPE_STRING:sc=Color(str(sc))
 draw_style_box(_civ_sb("notice_"+key,bg,bd,1,10),r)
 var cx=r.position.x+r.size.x*.5
 txt(title,cx,r.position.y+21,17,tc,1,true)
 txt(sub,cx,r.position.y+42,12,sc,1)

# ============================ 1. 顶部居中城市标题条 CIV_TOP ============================

func _civ_top(c):
 var r=CIV_TOP
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 draw_style_box(_civ_sb("bar",Color("0a222df2"),Color("d8b46a8c"),1,12,10,Color(0,0,0,0.42),Vector2(0,3)),r)
 draw_line(Vector2(x+14,y+1.5),Vector2(x+w-14,y+1.5),Color(1,1,1,0.07),1.0)
 var own=c.f==s.who
 var close_x=x+w-8.0-30.0
 var zone_l=x+14.0
 var zone_r=close_x-8.0
 if own:
  var prev_x=x+8.0
  var next_x=close_x-4.0-30.0
  button("city_prev","‹",prev_x,y+7,30,30,false,false,20)
  button("city_next","›",next_x,y+7,30,30,false,false,20)
  inspect_number(Rect2(prev_x,y+7,30,30),"上一座己方城市",["切换查看并管理上一座己方城市。"])
  inspect_number(Rect2(next_x,y+7,30,30),"下一座己方城市",["切换查看并管理下一座己方城市。"])
  zone_l=prev_x+30.0+4.0
  zone_r=next_x-4.0
 button("close","×",close_x,y+7,30,30,false,false,20)
 var cy=y+h*.5
 var zone_w=zone_r-zone_l
 var nm=CAPS[c.idx]
 if own:
  var fs=18
  var nw=titlefont.get_string_size(nm,0,-1,fs).x
  while nw>150.0 and fs>14:
   fs-=1
   nw=titlefont.get_string_size(nm,0,-1,fs).x
  var pi=clampi(int(c.get("policy",0)),0,court.POLICY.size()-1)
  var pol=str(court.POLICY[pi])
  var ttl=str(industry.title(c))
  var raw=((ttl+" · "+pol) if ttl!="" else pol)
  var capword="首都" if progression.capital_of(c) else "城镇"
  var capw=_civ_cap_w(capword,12)
  var max_pol=maxf(72.0,zone_w-nw-10.0-capw-8.0-6.0)
  var plabel=_civ_fit(raw,max_pol-30.0,12)+" ›"
  var polw=_civ_cap_w(plabel,12)
  var total=nw+10.0+capw+8.0+polw
  var gx=zone_l+maxf(0.0,(zone_w-total)*.5)
  txt(nm,gx,cy,fs,Color("ffe7ad"),0,true)
  gx+=nw+10.0
  _civ_cap(capword,gx,cy,GOLD if capword=="首都" else Color("9fc3c6"),12,0,"",false)
  gx+=capw+8.0
  var pol_rect=Rect2(gx,cy-11.0,polw,22.0)
  var pol_hover=pol_rect.has_point(mouse)
  var pol_acc=JADE if pi>0 else Color("8fb3b6")
  _civ_cap(plabel,gx,cy,pol_acc,12,0,"v:cities",pol_hover)
  var ptip=["当前方针："+pol]
  if pi>=0 and pi<court.POLICY_DESC.size():ptip.push_front(str(court.POLICY_DESC[pi]))
  if ttl!="":ptip.append("城市称号："+ttl)
  ptip.append("点击打开城市方针页，可切换 7 种定位。")
  inspect_number(pol_rect,"城市方针 · "+pol,ptip)
 else:
  var nw=titlefont.get_string_size(nm,0,-1,18).x
  var own_txt=NAMES[c.f] if c.f<7 else ("无主之城" if c.f==8 else "废墟")
  var own_acc=colour(c.f) if c.f<7 else (JADE if c.f==8 else Color("a89a90"))
  var capw=_civ_cap_w(own_txt,12)
  var nm_fit=_civ_fit(nm,maxf(90.0,zone_w-12.0-capw),18,true)
  var nw2=titlefont.get_string_size(nm_fit,0,-1,18).x
  var total=nw2+12.0+capw
  var gx=zone_l+maxf(0.0,(zone_w-total)*.5)
  txt(nm_fit,gx,cy,18,Color("ffe7ad"),0,true)
  gx+=nw2+12.0
  _civ_cap(own_txt,gx,cy,own_acc,12,0,"",false)

# ============================ 2. 左下角城市概览与市政条 CIV_BOTTOM ============================

func _civ_bottom(c):
 var r=CIV_BOTTOM
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var fc=colour(clampi(c.f,0,FLAG.size()-1)) if c.f<9 else Color("7a8b90")
 draw_style_box(_civ_sb("bpanel",Color("0a222df2"),Color("d8b46a86"),1,12,10,Color(0,0,0,0.42),Vector2(0,3)),r)
 draw_line(Vector2(x+14,y+1.5),Vector2(x+w-14,y+1.5),Color(1,1,1,0.07),1.0)
 # 顶部 3px 势力色条 + 1px 柔光
 draw_rect(Rect2(x+12,y+1,w-24,3),Color(fc.r,fc.g,fc.b,0.95))
 draw_rect(Rect2(x+12,y+4,w-24,1),Color(fc.r,fc.g,fc.b,0.22))
 if c.f==s.who:_civ_bottom_own(c)
 elif c.f==8:_civ_bottom_free(c)
 elif c.f>=9:_civ_bottom_ruin(c)
 elif enemy(s.who,c.f):_civ_bottom_hostile(c)
 else:_civ_bottom_foreign(c)

func _civ_bottom_own(c):
 var x=CIV_BOTTOM.position.x
 var y=CIV_BOTTOM.position.y
 var w=CIV_BOTTOM.size.x
 city_metrics(c,x+12,y+10,w-24)
 var by=y+73.0
 var gap=8.0
 var bw=(w-24.0-gap*5.0)/6.0
 var acts=[["market","市政市场"],["equipment_shop","装备交易"],["finance","国家财政"],["charter","组建拓城队"],["v:details","产业与拆除"],["v:cities","城市方针"]]
 for i in acts.size():
  var bx=x+12.0+i*(bw+gap)
  button(acts[i][0],acts[i][1],bx,by,bw,34,false,false,14)
  var br=Rect2(bx,by,bw,34)
  match acts[i][0]:
   "market":inspect_number(br,"市政市场",["安排自动商路、招募商人与资源买卖。","可在本城市场调节余缺、开通自动商路。"])
   "equipment_shop":inspect_number(br,"装备交易",["买卖武器、铠甲、箭矢与坐骑。","可为角色与士兵配置元素箭与装备。"])
   "finance":inspect_number(br,"国家财政",["查看收支明细、商路总览与全国税率。","低税提升满意度，高税增加金币收入。"])
   "charter":inspect_number(br,"组建拓城队",["迁出 32 人与 70 金 / 128 粮 / 160 木 / 36 矿。","在距己城 600–2350 的陆地选址建城。"])
   "v:details":inspect_number(br,"产业与拆除",["查看建筑加成说明，拆除多余的功能建筑。","拆除会返还部分木材与矿石。"])
   "v:cities":inspect_number(br,"城市方针",["切换 7 种统一城市定位：","手动 / 均衡 / 农业 / 工业 / 军事 / 商贸 / 民生。"])
 # 最底一行：全国四资源储备 + 每日结余（干净留白）
 var mr=Rect2(x+12,y+111,w-24,24)
 draw_style_box(_civ_sb("micro",Color("06161ecc"),Color("ffffff12"),1,8),mr)
 var slab="全国储备"
 txt(slab,mr.position.x+12,y+123,12,Color("8fa9ad"))
 var lw=font.get_string_size(slab,0,-1,12).x
 var sx0=mr.position.x+12.0+lw+19.0
 var xs=[sx0,sx0+118.0,sx0+236.0,sx0+354.0]
 for j in 4:
  var sx=float(xs[j])
  var hr=Rect2(sx-12,y+112,104,22)
  var hov=hr.has_point(mouse)
  if hov:draw_style_box(ui["cap_h"],hr)
  sigil(j,sx,y+123,18)
  txt(str(int(me.r[j])),sx+12,y+123,13,JADE if hov else PAPER)
  resource_tip(j,hr)
 var net=float(trade.ledger(s.who).get("net",0.0))
 txt("每日结余 %+.1f 金"%net,mr.end.x-12,y+123,12,JADE if net>=0.0 else RED,2)
 inspect_number(Rect2(mr.end.x-134,y+111,122,24),"全国财政每日结余",["税收、市场与贸易收入减去军饷、建筑维护、商人与学者开支后的固定结余。","点击「国家财政」查看完整收支明细与全国税率。"])

func _civ_bottom_free(c):
 var x=CIV_BOTTOM.position.x
 var y=CIV_BOTTOM.position.y
 var w=CIV_BOTTOM.size.x
 var cw=(w-24.0-22.0)/3.0
 var cy0=y+10.0
 var gap=11.0
 var xs=[x+12.0,x+12.0+cw+gap,x+12.0+(cw+gap)*2.0]
 _civ_metric(xs[0],cy0,cw,58,5,"人口","%d / %d"%[c.pop,c.cap])
 _civ_metric(xs[1],cy0,cw,58,1,"存粮","%d"%int(c.stock[1]))
 var ratio=clampf(c.hp/maxf(1.0,c.maxhp),0.0,1.0)
 _civ_metric(xs[2],cy0,cw,58,7,"城防","%d / %d"%[int(c.hp),int(c.maxhp)],ratio,JADE if ratio>=.6 else (GOLD if ratio>=.3 else RED))
 inspect_number(Rect2(xs[0],cy0,cw,58),"人口  %d / %d"%[c.pop,c.cap],["星渡城现有居民 %d 人，容量 %d 人。"%[c.pop,c.cap],"和平接管后全部转为己方人口。"])
 inspect_number(Rect2(xs[1],cy0,cw,58),"存粮  %d"%int(c.stock[1]),["无主之城存粮为公开储量。","和平接管后库存重置，归接管者所有。"])
 var ct=("完好" if ratio>=.95 else ("受损" if c.hp>0 else "已破"))
 inspect_number(Rect2(xs[2],cy0,cw,58),"城防  %d / %d"%[int(c.hp),int(c.maxhp)],["城墙等级 %d · %s"%[c.build[4],ct],"城防越高，攻防战中越难被攻破。"])
 var by=y+73.0
 var bw1=290.0
 var bw2=170.0
 var bg=14.0
 var total=bw1+bw2+bg
 var bx=x+(w-total)*.5
 button("found","和平接管 · 80 金 30 粮",bx,by,bw1,36,false,true,15)
 button("equipment_shop","装备交易",bx+bw1+bg,by,bw2,36,false,false,15)
 inspect_number(Rect2(bx,by,bw1,36),"和平接管 · 星渡城",["交付 80 金 30 粮，和平接管星渡城。","城市、领土、建筑与居民全部归你所有。","需亲临市政厅（靠近 15 步内）办理。","国库现有 %d 金、%d 粮。"%[int(me.r[0]),int(me.r[1])]])
 inspect_number(Rect2(bx+bw1+bg,by,bw2,36),"装备交易",["买卖武器、铠甲、箭矢与坐骑。"])
 var mr=Rect2(x+12,y+111,w-24,24)
 draw_style_box(_civ_sb("micro",Color("06161ecc"),Color("ffffff12"),1,8),mr)
 var ok=me.r[0]>=80 and me.r[1]>=30
 var msg="和平接管后，城市、领土、建筑与居民全部归你所有" if ok else "国库不足：接管需 80 金 30 粮（现有 %d 金 %d 粮）"%[int(me.r[0]),int(me.r[1])]
 txt(msg,x+w*.5,y+123,12,Color("9fb9bc") if ok else RED,1)

func _civ_bottom_hostile(c):
 var x=CIV_BOTTOM.position.x
 var y=CIV_BOTTOM.position.y
 var w=CIV_BOTTOM.size.x
 var cw=(w-24.0-22.0)/3.0
 var cy0=y+10.0
 var gap=11.0
 var xs=[x+12.0,x+12.0+cw+gap,x+12.0+(cw+gap)*2.0]
 _civ_metric(xs[0],cy0,cw,58,5,"人口","%d / %d"%[c.pop,c.cap])
 var ratio=clampf(c.hp/maxf(1.0,c.maxhp),0.0,1.0)
 _civ_metric(xs[1],cy0,cw,58,7,"城防","%d / %d"%[int(c.hp),int(c.maxhp)],ratio,JADE if ratio>=.6 else (GOLD if ratio>=.3 else RED))
 var g=garrison(c)
 _civ_metric(xs[2],cy0,cw,58,13,"驻军","%d 队"%g)
 inspect_number(Rect2(xs[0],cy0,cw,58),"人口  %d / %d"%[c.pop,c.cap],["交战国城市人口为公开情报。"])
 var ct=("完好" if ratio>=.95 else ("受损" if c.hp>0 else "已破"))
 inspect_number(Rect2(xs[1],cy0,cw,58),"城防  %d / %d"%[int(c.hp),int(c.maxhp)],["城墙等级 %d · %s"%[c.build[4],ct]])
 inspect_number(Rect2(xs[2],cy0,cw,58),"驻军  %d 队"%g,["仅统计当前位于城内的%s守军。"%NAMES[c.f],"野外部队另计。"])
 var nr=Rect2(x+42,y+76,w-84,56)
 _civ_notice(nr,"交战中，暂停访问","可通过外交议和 / 停战，或攻占该城后恢复往来","34161ad9","ff927d99",RED,"ffb3a6","war")
 var days=0
 if s.get("started",{}).has(pair(s.who,c.f)):days=maxi(0,floori((s.t-float(s.started.get(pair(s.who,c.f),s.t)))/DAY))
 inspect_number(nr,"交战中，暂停访问",["与%s处于战争状态，已持续约 %d 天。"%[NAMES[c.f],days],"外交议和、停战或攻占该城后可恢复往来。"])

func _civ_bottom_ruin(c):
 var x=CIV_BOTTOM.position.x
 var y=CIV_BOTTOM.position.y
 var w=CIV_BOTTOM.size.x
 var nr=Rect2(x+42,y+44,w-84,62)
 _civ_notice(nr,"城市已成废墟，无法访问","废墟不计入任何势力，周边领土已归还荒野","141c20d9","ffffff22","c9d4d2","8ea4a6","ruin")

func _civ_bottom_foreign(c):
 var x=CIV_BOTTOM.position.x
 var y=CIV_BOTTOM.position.y
 var w=CIV_BOTTOM.size.x
 var gap=8.0
 var cw=(w-24.0-gap*3.0)/4.0
 var cy0=y+10.0
 var xs=[x+12.0,x+12.0+(cw+gap),x+12.0+(cw+gap)*2.0,x+12.0+(cw+gap)*3.0]
 var aff=affinity(c.f)
 var ratio=clampf(c.hp/maxf(1.0,c.maxhp),0.0,1.0)
 var dfc=JADE if ratio>=.6 else (GOLD if ratio>=.3 else RED)
 _civ_metric(xs[0],cy0,cw,58,5,"人口","%d / %d"%[c.pop,c.cap])
 _civ_metric(xs[1],cy0,cw,58,1,"存粮","%d"%int(c.stock[1]))
 _civ_metric(xs[2],cy0,cw,58,7,"城防","%d / %d"%[int(c.hp),int(c.maxhp)],ratio,dfc)
 _civ_metric(xs[3],cy0,cw,58,6,"好感","%+d"%aff,clampf((aff+100.0)/200.0,0.0,1.0),JADE if aff>=0 else RED,JADE if aff>=0 else RED)
 inspect_number(Rect2(xs[0],cy0,cw,58),"人口  %d / %d"%[c.pop,c.cap],["%s · %s"%[NAMES[c.f],"首都" if c.idx<7 else "城镇"],"外邦城市人口为公开情报。"])
 inspect_number(Rect2(xs[1],cy0,cw,58),"存粮  %d"%int(c.stock[1]),["外邦公开储量；内部库存明细保密。"])
 var ct=("完好" if ratio>=.95 else ("受损" if c.hp>0 else "已破"))
 inspect_number(Rect2(xs[2],cy0,cw,58),"城防  %d / %d"%[int(c.hp),int(c.maxhp)],["城墙等级 %d · %s"%[c.build[4],ct]])
 inspect_number(Rect2(xs[3],cy0,cw,58),"%s 对本国的好感  %+d / 100"%[NAMES[c.f],aff],["好感 ≥ 10 可申请通商；≥ 30 可邀请联合或结盟。","派使交好、赠礼、示警可提升好感。","宣战与威胁会降低好感。"])
 var visitor=s.who==7 and homes(7).is_empty() and c.f<7 and not enemy(s.who,7)
 var acts=[["market","国家贸易",false],["equipment_shop","装备交易",false]]
 if visitor:
  acts.append(["sponsor_visit","资助学者",false])
  if c.idx<7:
   acts.append(["lobby","游说联军",true])
   acts.append(["capital","前往星渡城接管",true])
 var n=acts.size()
 var g=8.0
 var bw=minf(190.0,(w-24.0-g*(n-1))/float(n))
 var total=n*bw+g*(n-1)
 var bx0=x+(w-total)*.5
 var by=y+73.0
 for i in n:
  var bx=bx0+i*(bw+g)
  var br=Rect2(bx,by,bw,36)
  button(acts[i][0],acts[i][1],bx,by,bw,36,false,acts[i][2],14)
  match acts[i][0]:
   "market":inspect_number(br,"国家贸易",["与%s开展进出口贸易，派遣商队与采购。"%NAMES[c.f],"可在此买卖紧缺物资，增进双边往来。"])
   "equipment_shop":inspect_number(br,"装备交易",["买卖武器、铠甲、箭矢与坐骑。"])
   "sponsor_visit":inspect_number(br,"资助学者 · 200 金",["资助当地平民成为独立学者，前往古龙遗迹研究。","每 20 篇成果获得 1 份重启证据。"])
   "lobby":inspect_number(br,"游说联军",["游说%s借出协战卫队（需好感 ≥ 20）。"%NAMES[c.f],"成功后获得 3 名 Lv.3 联军随行 4 天，冷却 15 天。"])
   "capital":inspect_number(br,"前往星渡城接管",["自动前往星渡城。","靠近市政厅按 F 和平接管（80 金 30 粮）。"])
 # 最底一行：邦交状态微条
 var mr=Rect2(x+12,y+111,w-24,24)
 draw_style_box(_civ_sb("micro",Color("06161ecc"),Color("ffffff12"),1,8),mr)
 var rel="中立"
 if s.n[c.f].get("ally",false):rel="文明联合"
 elif friend(s.who,c.f):rel="军事同盟"
 elif s.n[c.f].get("trade",false):rel="通商"
 elif aff>=20:rel="友好"
 var rel_col=JADE if (rel!="中立" or aff>=20) else (GOLD if aff>=0 else RED)
 txt("邦交  %s    ·    好感 %+d"%[rel,aff],mr.position.x+12,y+123,12,rel_col)
 var note="外邦内政与建设请在本国城市办理"
 var note_col=DIM
 if visitor and c.idx<7:
  note="游说联军需好感 ≥ 20（当前 %+d）"%aff
  note_col=JADE if aff>=20 else RED
 elif visitor:note="可资助学者研究古龙遗迹"
 txt(note,mr.end.x-12,y+123,12,note_col,2)

# ============================ 3. 右侧竖向建造与施工队列抽屉 CIV_RIGHT ============================

func _civ_right(c):
 var r=CIV_RIGHT
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 draw_style_box(_civ_sb("drawer",Color("0a222df2"),Color("d8b46a8c"),1,10,12,Color(0,0,0,0.42),Vector2(5,2)),r)
 draw_line(Vector2(x+12,y+1.5),Vector2(x+w-12,y+1.5),Color(1,1,1,0.06),1.0)
 # 左侧 2px 鎏金边
 draw_rect(Rect2(x+1.0,y+13.0,2.0,h-26.0),Color("e0ba6ce0"))
 draw_rect(Rect2(x+1.0,y+13.0,1.0,h-26.0),Color("fff1c866"))
 _civ_queue(c)
 _civ_builds(c)
 _civ_footer(c)

# ---- 区块 A：施工与训练队列（y ≈ 62..200） ----
func _civ_queue(c):
 var x0=CIV_RIGHT.position.x+12.0
 var x1=CIV_RIGHT.position.x+CIV_RIGHT.size.x-12.0
 var w=x1-x0
 txt("施工队列",x0,74,16,GOLD,0,true)
 var gw=work_used(c)
 var cap=capacity(c)
 var glabel="施工 %d/%d"%[gw,cap]
 _civ_cap(glabel,x0+68.0,74,GOLD if gw>=cap else JADE,12,0,"",false)
 inspect_number(Rect2(x0+68.0,63.0,_civ_cap_w(glabel,12),22.0),"施工名额",["占用 %d / %d 个施工名额（训练不占名额）。"%[gw,cap],"施工名额 = 1 + 人口 ÷ 20，最多 4 个。","优先工程独得 75% 产能，暂停可让出名额。"])
 var bw=60.0
 var br=Rect2(x1-bw,62.0,bw,24.0)
 button("worklist","全部 ›",br.position.x,br.position.y,bw,24,false,false,12)
 inspect_number(br,"施工队列",["查看本城全部施工与训练任务，","可逐项优先、暂停或取消。","优先工程独得 75% 产能，取消按进度返还资源。"])
 if c.works.size()>2:txt("共 %d 项"%c.works.size(),x1-bw-8.0,74,11,DIM,2)
 draw_line(Vector2(x0,201),Vector2(x1,201),Color("cfa86026"),1.0)
 if c.works.is_empty():
  draw_style_box(_civ_sb("empty",Color("06151db8"),Color("ffffff12"),1,8),Rect2(x0,93.0,w,92.0))
  txt("暂无施工任务",x0+w*.5,128,13,Color("a9c0c2"),1)
  txt("在下方点选建筑直接落点",x0+w*.5,150,12,Color("7f9a9e"),1)
  return
 for i in mini(2,c.works.size()):
  _civ_task_row(c,i,x0,90.0+i*50.0,w)

func _civ_task_row(c,i,x,ry,w):
 var wk=c.works[i]
 var r=Rect2(x,ry,w,48)
 var hov=r.has_point(mouse)
 var paused=wk.get("paused",false)
 var urgent=wk.get("urgent",false)
 var hold=wk.get("hold",false)
 var state="task"
 var bg=Color("071b24cc")
 var bd=Color("ffffff16")
 if paused:
  state="task_p"
  bg=Color("211a1ee0")
  bd=Color("ff927d66")
 elif urgent:
  state="task_u"
  bg=Color("152b2fee")
  bd=Color("e0ba6c99")
 elif hov:
  state="task_h"
  bg=Color("123744ee")
  bd=Color("e0ba6ccc")
 draw_style_box(_civ_sb(state,bg,bd,1,8),r)
 if hov and not paused and not urgent:draw_rect(Rect2(x+1.5,ry+9,2,30),Color("ffce78cc"))
 var nm=_civ_fit(towns.name(wk.kind),92,13)
 txt(nm,x+9,ry+14,13,GOLD if urgent else (DIM if paused else PAPER))
 if urgent:
  var nw=font.get_string_size(nm,0,-1,13).x
  mark(x+9+nw+9,ry+14,GOLD,3)
  txt("优先",x+9+nw+15,ry+14,11,GOLD)
 var frac=clampf(1.0-wk.time/maxf(0.001,wk.total),0.0,1.0)
 txt("%d%%"%roundi(frac*100.0),x+214,ry+14,12,GOLD if not paused else DIM,2)
 bar(x+9,ry+24,100,5,frac,GOLD if urgent and not paused else (DIM if paused else JADE))
 var eta=int(industry.eta(c,wk))
 var stxt="已暂停"
 var scol=RED
 if not paused:
  if hold:
   stxt="排队等待"
   scol=DIM
  elif eta>0:
   stxt="剩 "+clockstr(eta)
   scol=GOLD if urgent else Color("9fe7d8")
  else:
   stxt="停工"
   scol=RED
 txt(stxt,x+114,ry+35,11,scol)
 var bx=x+222.0
 var by=ry+10.0
 button("v:rush:"+str(i),"优",bx,by,30,28,urgent,false,12)
 button("v:pause:"+str(i),"续" if paused else "停",bx+34,by,30,28,paused,false,12)
 button("v:cancel:"+str(i),"×",bx+68,by,30,28,false,false,14)
 inspect_number(Rect2(x,ry,218,48),towns.name(wk.kind),["进度 %d%%    剩余 %.1f / %.1f 秒"%[roundi(frac*100.0),maxf(0.0,wk.time),float(wk.total)],"优先工程独得 75% 产能，同类仅一项优先。","取消任务按未完成进度返还已投入资源。"])
 inspect_number(Rect2(bx,by,30,28),"优先施工",["已设为优先，再次点击取消优先。" if urgent else "设为优先：独得 75% 产能并移至队首。"])
 inspect_number(Rect2(bx+34,by,30,28),"继续施工" if paused else "暂停施工",["继续施工并恢复占用施工名额。" if paused else "暂停后让出施工名额，已完成进度保留。"])
 inspect_number(Rect2(bx+68,by,30,28),"取消任务",["取消并按未完成进度返还已投入资源。","奇观按未完成进度退还金 / 木 / 矿。"])

# ---- 区块 B：城市建设列表（y ≈ 208..578） ----
func _civ_builds(c):
 var x0=CIV_RIGHT.position.x+12.0
 var x1=CIV_RIGHT.position.x+CIV_RIGHT.size.x-12.0
 var w=x1-x0
 txt("城市建设",x0,221,16,GOLD,0,true)
 var wl="木材 %d"%int(me.r[2])
 var tw=font.get_string_size(wl,0,-1,13).x
 var wr=Rect2(x1-tw-28.0,208.0,tw+28.0,26.0)
 if wr.has_point(mouse):draw_style_box(ui["cap_h"],wr)
 sigil(2,x1-tw-16.0,221,20)
 txt(wl,x1-4.0,221,13,GOLD,2)
 resource_tip(2,wr)
 var y0=240.0
 for j in KINDS.size():
  var k=int(KINDS[j])
  var ry=y0+j*46.0
  var rr=Rect2(x0,ry,w,46.0)
  hot.append([rr,"job"+str(k)])
  var cost=expense(k)
  var why=site_block(c,k)
  if k==4:
   if why=="":
    var cc=expense(k)
    for gi in 4:
     if me.r[gi]<cc[gi]:
      why=GOODS[gi]+"不足（需 %d，现有 %d）"%[cc[gi],int(me.r[gi])]
      break
   if why=="" and c.build[4]+pending(c,4)>=5:why="建筑已达 5 级上限"
  var blocked=why!=""
  var hov=rr.has_point(mouse)
  if hov:hover_build_kind=k
  var state="brow"
  var bg=Color("071b24b8")
  var bd=Color("ffffff14")
  if blocked:
   if hov:
    state="brow_bad_h"
    bg=Color("281d20f0")
    bd=Color("ff927d99")
   else:
    state="brow_bad"
    bg=Color("15191de0")
    bd=Color("ffffff0f")
  elif hov:
   state="brow_h"
   bg=Color("143845f2")
   bd=Color("e3c07dcc")
  var cr=Rect2(x0,ry+1.0,w,44.0)
  draw_style_box(_civ_sb(state,bg,bd,1,8),cr)
  if hov and not blocked:draw_rect(Rect2(x0+1.5,ry+9.0,2.0,28.0),Color("ffce78cc"))
  tile(k,Vector2(x0+24.0,ry+37.0),0.60)
  var btitle=str(BUILD[k])
  txt(btitle,x0+50.0,ry+23,15,Color("a8f5e1") if hov and not blocked else (JADE if not blocked else DIM))
  var nw=font.get_string_size(btitle,0,-1,15).x
  var cnt=("%d/3" if k in towns.RAW else "Lv.%d")%c.build[k]
  txt(cnt,x0+50.0+nw+7.0,ry+24,12,DIM if blocked else Color("9db8bb"))
  var wood_ok=me.r[2]>=cost[2]
  var wood_txt="木 %d"%cost[2]
  txt(wood_txt,x1-10.0,ry+23,14,GOLD if wood_ok else RED,2)
  if blocked:
   var stag="锁定"
   var scol=Color("e6b98c")
   if "金钱不足" in why:
    stag="缺金 %d"%ceili(cost[0]-me.r[0])
    scol=RED
   elif "粮食不足" in why:
    stag="缺粮 %d"%ceili(cost[1]-me.r[1])
    scol=RED
   elif "木材不足" in why:
    stag="缺木 %d"%ceili(cost[2]-me.r[2])
    scol=RED
   elif "矿石不足" in why:
    stag="缺矿 %d"%ceili(cost[3]-me.r[3])
    scol=RED
   elif "上限" in why:
    stag="已达上限"
    scol=Color("e6c07f")
   elif "功能用地" in why:
    stag="用地已满"
    scol=Color("e6c07f")
   elif "施工名额" in why:
    stag="名额已满"
    scol=Color("e6c07f")
   var wcostw=font.get_string_size(wood_txt,0,-1,14).x
   txt(stag,x1-10.0-wcostw-9.0,ry+24,11,scol,2)
  if hov:
   var price=industry.price(k,c.build[k]+pending(c,k)+1)
   var rate=industry.rate(c,k)
   var rows=[]
   if blocked:rows.append("无法施工："+why)
   rows.append("造价  %d 金  %d 粮  %d 木  %d 矿"%[cost[0],cost[1],cost[2],cost[3]])
   rows.append(str(IMPACT[k])+"    需 %.0f 生产力"%price)
   if k==4:rows.append("无需选址；升级后城防上限 +1000 并补满耐久。")
   else:rows.append("点击后在领土内选择地块落点。")
   if rate>0.0:
    var eta_s=ceili(price/maxf(.01,rate))
    rows.append("预计独立耗时约 %d 秒（%s）"%[eta_s,clockstr(eta_s)])
   else:rows.append("当前日生产力为 0，暂无法估算耗时。")
   inspect_number(rr,btitle+" · "+cnt,rows)

# ---- 区块 C：首都奇观鎏金卡 + 用地底条（y ≈ 584..700） ----
func _civ_footer(c):
 var x0=CIV_RIGHT.position.x+12.0
 var x1=CIV_RIGHT.position.x+CIV_RIGHT.size.x-12.0
 var w=x1-x0
 draw_line(Vector2(x0,573),Vector2(x1,573),Color("cfa86026"),1.0)
 var wy=584.0
 if progression.capital_of(c):_civ_wonder(c,Rect2(x0,wy,w,74.0))
 else:
  var gr=Rect2(x0,wy,w,74.0)
  draw_style_box(_civ_sb("ghost",Color("06161e99"),Color("cfa86028"),1,10),gr)
  sigil(11,x0+30.0,wy+37.0,30)
  var pc=progression.player_capital()
  var cname=CAPS[pc.idx] if pc!=null else "首都"
  txt("城镇不设首都奇观",x0+54.0,wy+29.0,13,DIM)
  txt(_civ_fit("专属奇观仅可建于首都 · "+cname,258.0,11),x0+54.0,wy+50.0,11,Color("7f999d"))
 var br=Rect2(x0,666.0,w,32.0)
 draw_style_box(_civ_sb("foot",Color("06161ecc"),Color("ffffff14"),1,8),br)
 var lim=industry.limit(c)
 var used=industry.used(c)
 var avail=maxi(0,lim-used)
 txt("可用功能用地 %d / %d"%[avail,lim],x0+10.0,682,12,PAPER if avail>0 else RED)
 inspect_number(Rect2(x0,666.0,198.0,32.0),"功能用地",["可用 %d / 共 %d 处（已占用 %d 处，含在建）。"%[avail,lim,used],"基础 4 处；七国首都额外 +3 处；每 10 人口再 +1 处。","仅农场、伐木场、冶矿厂、兵营与研究所占用。","住宅与城墙不占用功能用地。"])
 var dr=Rect2(x1-6.0-112.0,669.0,112.0,26.0)
 button("v:details","加成与拆除 ›",dr.position.x,dr.position.y,112,26,false,false,12)
 inspect_number(dr,"产业与拆除",["查看建筑加成说明，拆除多余的功能建筑。","拆除会返还部分木材与矿石。"])

func _civ_wonder(c,wr):
 var wi=int(s.who)
 var wname=str(progression.wonder_name(wi))
 var active=progression.wonder_active(wi)
 var pending=progression.wonder_pending(c)
 var hov=wr.has_point(mouse)
 hot.append([wr,"wonder"])
 if hov:draw_style_box(_civ_sb("wonder_h",Color("223b41f4"),Color("ffe3a3"),2,10,6,Color(0,0,0,0.28),Vector2(0,1)),wr)
 else:draw_style_box(_civ_sb("wonder",Color("14272eee"),Color("d9ae5ad9"),2,10),wr)
 draw_rect(Rect2(wr.position.x+9.0,wr.position.y+10.0,3.0,54.0),Color("ffcf7a"))
 sigil(11,wr.position.x+30.0,wr.position.y+37.0,32)
 txt("首都奇观",wr.position.x+54.0,wr.position.y+21.0,11,GOLD)
 txt(_civ_fit(wname,158.0,17,true),wr.position.x+54.0,wr.position.y+47.0,17,Color("ffe9b0"),0,true)
 var frac=0.0
 if pending:
  for wk in c.works:
   if int(wk.get("kind",-1))==progression.WONDER_KIND:
    frac=clampf(1.0-wk.time/maxf(0.001,wk.total),0.0,1.0)
    break
 var sx1=wr.end.x-10.0
 var wc=progression.WONDER_COST
 if active:_civ_cap("已落成",sx1,wr.position.y+21.0,JADE,11,2)
 elif pending:
  _civ_cap("施工中",sx1,wr.position.y+21.0,GOLD,11,2)
  bar(sx1-88.0,wr.position.y+37.0,88.0,5,frac,GOLD)
 else:
  var afford=me.r[0]>=wc[0] and me.r[2]>=wc[2] and me.r[3]>=wc[3]
  txt("400金 250木 180矿",sx1,wr.position.y+21.0,12,GOLD if afford else RED,2)
 var rows=[str(progression.wonder_desc(wi)),"造价 400 金 / 250 木 / 180 矿 · 工期 45 秒。","不占用功能用地，每势力限 1 座。"]
 if active:rows.append("已落成，奇观效果已生效。")
 elif pending:rows.append("正在首都施工中（进度 %d%%）。"%roundi(frac*100.0))
 else:
  var lack=[]
  var gshort=["金","粮","木","矿"]
  for gj in [0,2,3]:
   if me.r[gj]<wc[gj]:lack.append("%s %d"%[gshort[gj],ceili(wc[gj]-me.r[gj])])
  if not lack.is_empty():rows.append("资源不足：尚缺 "+"、".join(lack)+"。")
  elif work_used(c)>=capacity(c):rows.append("施工名额已满，需等待现有工程完成。")
  else:
   rows.append("点击开始建造（45 秒完成）。")
   rows.append("可在施工队列优先、暂停或取消。")
 inspect_number(wr,"首都奇观 · "+wname,rows)
