# screens_layer.gd —— 弹窗与面板层（结算、图鉴、内政、外交、军务等界面）（里程碑 0 从 main.gd 拆出）
extends "res://hud_layer.gd"

func cover():
 draw_texture_rect(dawn,Rect2(0,0,1280,720),false)
 for j in 46:
  var x=fmod(j*131.23+time*7,1100)
  var y=720-fmod(j*47.32+time*(8+j%5),520)
  mark(x,y,Color(1,.85,.4,.40+sin(time+j)*.30),1+j%3)
 if front_step==0:
  paper_mode=false
  # 平滑多顶点渐变蒙版：左侧保留像素风景，右侧沉入深海青墨
  draw_polygon(PackedVector2Array([Vector2(420,-10),Vector2(1290,-10),Vector2(1290,730),Vector2(420,730)]),PackedColorArray([Color(0.02,0.075,0.10,0.0),Color(0.02,0.075,0.10,0.93),Color(0.02,0.075,0.10,0.93),Color(0.02,0.075,0.10,0.0)]))
  draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1280,0),Vector2(1280,170),Vector2(0,170)]),PackedColorArray([Color(0.01,0.04,0.06,0.38),Color(0.01,0.04,0.06,0.38),Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.0)]))
  draw_polygon(PackedVector2Array([Vector2(0,600),Vector2(1280,600),Vector2(1280,720),Vector2(0,720)]),PackedColorArray([Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.42),Color(0.01,0.04,0.06,0.42)]))
  draw_circle(Vector2(1000,122),46,Color(1,0.84,0.5,0.055+0.02*sin(time*1.5)))
  draw_arc(Vector2(1000,122),52,0,TAU,48,Color(0.84,0.66,0.39,0.28),1.0,true)
  for dx in [-1,1]:
   draw_line(Vector2(1000+dx*26,122),Vector2(1000+dx*122,122),Color("c0955270"),1)
   mark(1000+dx*70,122,BRASS,3)
  mark(1000,122,GOLD,34)
  mark(1000,122,INK,29)
  mark(1000,122,SEAL,24)
  draw_colored_polygon(PackedVector2Array([Vector2(1000,76),Vector2(1009,122),Vector2(1000,168),Vector2(991,122)]),GOLD)
  mark(1000,122,PAPER,8)
  txt("提瓦特",1000,188,21,Color("e8c98a"),1,true)
  txt("终焉纪元",1003,272,70,Color("06141c88"),1,true)
  txt("终焉纪元",1000,264,70,Color("fff3d8"),1,true)
  draw_line(Vector2(800,324),Vector2(1200,324),Color("c0955233"),1.0)
  mark(1000,324,GOLD,6)
  for j in [-1,1]:
   draw_line(Vector2(1000+j*18,324),Vector2(1000+j*122,324),Color("c09552aa"),1.0)
   mark(1000+j*126,324,BRASS,3)
  for j in 3:
   var key=["new_campaign","load","exit"][j]
   var label=["开始游戏","读取存档","退出游戏"][j]
   button(key,label,856,368+j*70,288,52,false,j==0,20)
  if show_for>0:toast_bar(flash,632)
  button("codex","结局图鉴 %d/%d"%[codex_count(),ENDINGS.size()],40,652,132,32,false,false,12)
  txt("非商业同人作品 · 与版权方无关 · 仅供学习交流，请勿商用",640,700,12,Color(0.80,0.84,0.84,0.62),1)
  return
 # ---------------- 选角页 ----------------
 var ea=modal_anim*modal_anim*(3.0-2.0*modal_anim)
 box(0,0,1280,720,Color(0.016,0.070,0.098,0.72*ea))
 var sc=lerpf(0.985,1.0,ea)
 if sc<0.9995:draw_set_transform(Vector2(640*(1.0-sc),360*(1.0-sc)),0,Vector2(sc,sc))
 panel(233,62,814,612)
 txt("选择操纵角色",640,146,30,GOLD,1,true)
 txt("选择你的开局势力，开启终焉纪元",640,170,13,DIM,1)
 for j in 8:
  var i=[7,0,1,2,3,4,5,6][j]
  var x=295+(j%4)*175
  var y=186+floori(j/4.0)*82
  var r=Rect2(x,y,165,74)
  hot.append([r,"role"+str(i)])
  var sel=id==i
  draw_style_box(ui["paper_card_sel"] if sel else (ui["paper_card_hover"] if r.has_point(mouse) else ui["paper_card"]),r)
  var ec=Color(FLAG[i if i<7 else 7])
  draw_rect(Rect2(x+12,y+5,141,3),Color(ec.r,ec.g,ec.b,0.88 if sel else 0.55))
  if sel:mark(x+152,y+16,GOLD,4)
  draw_hero_bust(i,Vector2(x+34,y+38),24)
  paper_mode=true
  if i==7:
   txt("降临者",x+66,y+31,17,PAPER)
   var nw=font.get_string_size("降临者",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
   pill("高难",x+66+nw+6,y+26,RED,12,0)
   txt("独行开局",x+66,y+55,13,GOLD)
  else:
   txt(NAMES[i],x+66,y+30,18,PAPER)
   txt(ELE[i]+"神",x+66,y+54,13,GOLD)
  paper_mode=true
 var desc="独自启程，可雇佣士兵、建立国家或游说七国。" if id==7 else "统领一座首都与两座城镇，率军抵抗天理。"
 for k in 3:
  var cx=295+k*235
  card(cx,364,220,68,"paper_soft")
  if k==0:
   txt("E 技",cx+12,382,12,GOLD)
   txt(battle.SK_E[id],cx+12,406,16,PAPER)
   txt("冷却 %d 秒"%battle.E_CD[id],cx+208,406,12,DIM,2)
  elif k==1:
   txt("Q 技",cx+12,382,12,GOLD)
   txt(battle.SK_Q[id],cx+12,406,16,PAPER)
   txt("冷却 %d 秒"%battle.Q_CD[id],cx+208,406,12,DIM,2)
  else:
   txt("国家特性",cx+12,382,12,GOLD)
   var dl=wrap_px(desc,196,13)
   txt(dl[0],cx+12,402,13,PAPER)
   if dl.size()>1:txt(dl[1],cx+12,418,13,PAPER)
 box(295,443,690,1,RIM)
 txt("天理苏醒",301,472,14,GOLD)
 for j in 4:button("len"+str(j),str(int(LEN[j]/DAY))+" 天",429+j*141,450,131,40,j==length_id,false,14)
 inspect_number(Rect2(295,445,700,52),"距离天理苏醒",["正常速度下，每个游戏日为 30 秒。","本局约 %d 分钟后进入终局。"%roundi(LEN[length_id]/60.0)])
 txt("难度",299,516,14,GOLD)
 for j in 3:button("diff"+str(j),["休闲","标准","终焉"][j],350+j*92,495,84,34,diff_id==j,false,13)
 inspect_number(Rect2(350,493,268,38),"难度",["休闲：敌军侵蚀较慢、危机期限更宽、巢穴增援更慢、Boss 血量 ×0.8。","标准：默认体验。","终焉：侵蚀更快、危机期限更短、巢穴增援更快、Boss 血量 ×1.3 且技能更频繁。"])
 button("endless","无尽模式：" + ("开" if endless_sel else "关"),646,495,339,34,endless_sel,false,13)
 inspect_number(Rect2(646,493,339,38),"无尽模式",["开启后关闭天理苏醒倒计时（时间到也不会自动进入终幕），可在第 3 幕从「世界局势 → 神心与深渊」迎接终局。","通关后结算页可继续游玩沙盒。"])
 button("back_title","返回",295,552,148,46,false,false,15)
 button("go","开启纪元",716,552,267,46,false,true,19)
 paper_mode=false
 if sc<0.9995:draw_set_transform(Vector2.ZERO)
 if intro_age<0:
  draw_details()
  return
 hot.clear()
 box(0,0,1280,720,Color(0,0,0,smoothstep(0,.95,intro_age)))
 if intro_age<1.0:return
 var offset=0
 for j in PROLOGUE.size():
  var row=PROLOGUE[j]
  var x=640-titlefont.get_string_size(row,0,-1,28).x*.5
  var partial=written(row,intro_age-1.0-offset/10.0,10)
  txt(partial,x,238+j*65+(20 if j>1 else 0),28,GOLD if j==3 else PAPER,0,true)
  offset+=row.length()+2
 if intro_age>1.15:
  mark(640,151,BRASS,5)
  txt("点击继续" if intro_age>=7.5 else "点击显示全文",640,628,15,DIM,1)

func city_view():
 var c=s.cities[city]
 var title=("兵营" if sub==1 else ["城市建设","","科研与学者","人口与税收"][clampi(sub,0,3)])
 heading(CAPS[city]+"   /   "+title)
 if sub==0:header_btn("v:build","返回选城",760,136)
 elif sub==2:
  if c.f==s.who:header_btn("v:science","返回选城",760,136)
  else:header_btn("municipal","市政首页",760,136)
 elif sub==3:header_btn("municipal","市政首页",760,136)
 elif sub==1:
  if observing or hall==city:header_btn("municipal","市政首页",760,136)
  else:header_btn("orders","军令与雇佣",756,140)
 city_metrics(c,327,150,626)
 if c.f!=s.who and sub==2:
  card(328,224,622,100,"paper_card")
  txt("资助当地平民成为独立学者，前往非敌对国遗迹。",344,256,15,JADE)
  scholar_controls(c,334)
  return
 if sub==1:
  if c.f!=s.who:
   card(356,286,568,176,"paper_card")
   txt("外地旅人可雇佣士兵随行，占用当地驻军名额，不扣人口。",640,336,16,DIM,1)
   button("orders","军令与雇佣",534,386,212,44,false,true)
   return
  txt("驻军名额  %d / %d"%[slots_used(c),beds(c)],332,238,15,GOLD)
  inspect_number(Rect2(328,217,259,39),"驻军名额",["包括在训人员，每座兵营增加 5 个名额。","现有元素结晶 %d"%s.crystals])
  txt("征募消耗人口，费用在入队时预扣。",946,238,13,DIM,2)
 if sub<2:
  var ybase=224 if sub==0 else 260
  for j in (KINDS.size() if sub==0 else TROOP.size()):
   var k=KINDS[j] if sub==0 else 10+j
   var x=328+j%2*318
   var y=ybase+floori(j/2.0)*46
   var cost=expense(k)
   var r=Rect2(x,y,304,41)
   hot.append([r,"job"+str(k)])
   var btitle=BUILD[k] if sub==0 else TROOP[j]
   var why=""
   if sub==0:
    why=site_block(c,k)
    if k==4 and why=="":
     var cc=expense(k)
     for gi in 4:
      if me.r[gi]<cc[gi]:why=GOODS[gi]+"不足"
   elif c.build[5]<1:why="需要先建兵营"
   elif slots_used(c)>=beds(c):why="驻军名额已满"
   var blocked=why!=""
   card(x,y,304,41,"paper_soft" if blocked else ("item_hover" if r.has_point(mouse) else "item"))
   if sub==0:tile(k,Vector2(x+25,y+37),.58)
   else:soldier(c.f,j,Vector2(x+25,y+37),.88)
   txt(btitle,x+52,y+21,15,DIM if blocked else JADE)
   txt(("%d / 3" if k<3 else "Lv.%d")%c.build[k] if sub==0 else ["近战","远程"][j],x+138,y+21,13,DIM)
   sigil(2 if sub==0 else 3,x+232,y+20,22)
   txt(cost[2] if sub==0 else cost[3],x+288,y+21,15,RED if blocked else GOLD,2)
   if r.has_point(mouse):
    var price=industry.price(k,c.build[k]+pending(c,k)+1 if sub==0 else 1)
    var rows=["%d 金  %d 粮  %d 木  %d 矿"%cost]
    if sub==0:
     rows.append(IMPACT[k]+"    需 %.0f 生产力"%price)
     rows.append("升级城墙" if k==4 else "点击后在领土内选择地块。")
    else:rows.append("征用 1 人，每天维护 3 金、3 粮。")
    rows.append("独立完成约 %d 秒"%ceili(price/maxf(.01,industry.rate(c,k))))
    if blocked:rows.push_front(why)
    inspect_number(r,btitle,rows)
  if sub==1:
   var payroll=trade.ledger(c.f)
   for j in 3:
    var x=328+j*211
    card(x,332,200,98,"paper_card")
    sigil([13,0,1][j],x+34,381,34)
    txt(["全国现役","日军饷","日军粮"][j],x+64,364,13,DIM)
    txt([troops(c.f).size(),payroll.army+payroll.merc,troops(c.f).size()*3][j],x+64,398,20,JADE)
   inspect_number(Rect2(328,332,622,98),"全国士兵维护",["正规军每日 3 金，雇佣兵每日 6 金。","每名士兵每日消耗 3 粮。"])
   txt("训练与建造可同时进行，悬停兵种查看预计用时。",330,468,14,DIM)
  else:
   var r=Rect2(646,398,304,41)
   card(646,398,304,41,"paper_soft")
   txt("可用地块   %d / %d"%[industry.limit(c)-industry.used(c),industry.limit(c)],660,419,14,DIM)
   inspect_number(r,"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
   txt("选择建筑后，在地图上选址。",330,469,14,DIM)
   button("v:focus","城市发展  ·  "+industry.MODES[c.focus]+"  ›",719,450,231,38,false,true)
  button("worklist","施工 %d/%d   ·   队列 %d 项  ›"%[work_used(c),capacity(c),c.works.size()],328,507,288,37,false,false,15)
  card(632,507,158,37,"paper_soft")
  sigil(2,652,525,22)
  txt("木材  %d"%me.r[2],670,525,15,GOLD)
  resource_tip(2,Rect2(632,507,158,37))
  button("delegate","委托 · "+court.PLAN[c.plan],803,507,147,37,c.plan>0,false,14)
 elif sub==2:
  card(328,224,622,102,"paper_soft")
  for j in 5:
   button("tech"+str(j),TECH[j]+" "+str(me.tech[j])+"/3",336+122*j,234,114,38,me.research==j,false,14)
   inspect_number(Rect2(336+122*j,230,114,68),TECH[j],["完成全部研究" if me.tech[j]>=3 else "基础耗时 %d 秒"%(120+60*me.tech[j]),"全国城市共同推进研究。"])
   txt(str(research_cost(s.who,j))+" 金" if me.tech[j]<3 else "已完成",393+j*122,286,13,GOLD,1)
  txt("选择一项技术开始全国研究。" if me.research<0 else "在研   "+TECH[me.research]+"    剩余进度  %d"%ceili(me.clock),338,312,15,JADE)
  scholar_controls(c,334)
  button("worklist","施工 %d/%d   ·   队列 %d 项  ›"%[work_used(c),capacity(c),c.works.size()],328,506,288,37,false,false,15)
  card(632,506,158,37,"paper_soft")
  sigil(2,652,524,22)
  txt("木材  %d"%me.r[2],670,524,15,GOLD)
  resource_tip(2,Rect2(632,506,158,37))
  button("delegate","委托 · "+court.PLAN[c.plan],803,506,147,37,c.plan>0,false,14)
 else:
  for j in 3:
   var y=226+j*44
   card(328,y,622,38,"item")
   txt(GOODS[j+1]+"  在岗 %d/%d"%[c.live[j],c.workers[j]],342,y+19,15)
   button("less"+str(j),"−",478,y+3,42,32)
   button("more"+str(j),"+",526,y+3,42,32)
   bar(592,y+15,342,8,float(c.live[j])/maxi(1,c.workers[j]),JADE)
  card(328,360,622,42,"paper_soft")
  txt("待业  %d 人"%idle(c),342,381,15,DIM)
  txt("分配优先",712,381,14,DIM)
  button("prior",["自动平衡","粮食","木材","矿石"][c.prior]+"   ›",786,364,154,34)
  tax_row(404)
  card(328,452,622,52,"paper_card")
  txt("人口增长  %.1f / %.1f"%[c.birth,threshold(c.pop)],342,470,15,JADE)
  txt("上日新增 %d 人"%c.newborn,936,470,14,DIM,2)
  bar(342,490,594,6,c.birth/threshold(c.pop),JADE)
  inspect_number(Rect2(328,452,622,52),"人口增长",["增长系数 %d%%"%(growth_rate(c)*100),"上日增长用粮 %.1f"%c.invested,"上日净粮 %+.1f"%(c.output[0]-c.invested),"每日最多新增 3 人。"])

func tax_row(y):
 for j in 3:
  button("tax"+str(j),TAX[j],329+j*210,y,199,38,me.tax==j)
  inspect_number(Rect2(329+j*210,y,199,38),TAX[j]+"  ·  全国生效",["每人每日 %.1f 金"%trade.TAX[j],["每天满意度 +2","满意度不变","每天满意度 −3"][j]])

func diplomacy():
 var i=nation
 var a=s.n[i]
 heading("七国外交   /   文明联合")
 for j in 7:button("v:partner:"+str(j),NAMES[j],329+j*90,152,82,32,i==j)
 for j in 7:draw_circle(Vector2(329+j*90+12,168),3.0,colour(j))
 var own=i==s.who
 var state="中立"
 if own:state="本国"
 elif homes(i).is_empty():state="已覆灭"
 elif a.ally:state="已联合"
 elif war(i,s.who):state="交战中"
 elif s.cooldown.get(pair(i,s.who),0)>s.t:state="停战 · %d 天"%ceili((s.cooldown[pair(i,s.who)]-s.t)/DAY)
 elif friend(i,s.who):state="同盟 · %d 天"%ceili((s.pacts.get(pair(i,s.who),s.t)-s.t)/DAY)
 elif a.trade:state="通商"
 draw_style_box(ui["paper_card"],Rect2(330,190,619,50))
 txt(NAMES[i],346,214,18,RED if war(i,s.who) else colour(i))
 var nw=font.get_string_size(NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
 var stc=RED if war(i,s.who) else (JADE if (a.ally or friend(i,s.who) or a.trade) else DIM)
 pill(state,346+nw+10,213,stc,12,0)
 txt("好感 %+d   威胁 %d"%[affinity(i),s.threat],933,210,13,GOLD,2)
 bar(648,230,285,4,clampf((affinity(i)+100)/200.0,0,1),JADE if affinity(i)>=0 else RED)
 txt(TRAIT[i],332,256,13,DIM)
 for j in 3:button("v:diptab:"+str(j),["邦交与情报","通商与商队","战争与同盟"][j],330+j*170,272,160,32,sub==j,false,14)
 if own or homes(i).is_empty():
  txt("请选择仍然独立的其他国家。" if own else "该国已覆灭，无法进行外交。",640,360,17,DIM,1)
  return
 if sub==0:
  var cool=ceili(maxf(0,s.n[i].get("amity_cd",0)-s.t)/DAY)
  button("v:amity","派使交好  ·  20 金",330,310,142,36)
  button("v:gift","赠礼  ·  25 金",478,310,128,36)
  button("v:warn","递送示警",612,310,142,36)
  button("v:trade_pact","申请通商",760,310,187,36)
  button("v:ally","邀请联合（文明联合）",330,350,240,34,false,affinity(i)>=30 and not s.n[i].ally)
  button("v:treaty","邀请军事同盟",578,350,196,34,false,affinity(i)>=30 and not friend(i,s.who))
  inspect_number(Rect2(330,310,142,36),"派使交好 · 20 金",["抵达后好感 +10（该项上限 20，10 天一次）。",("冷却中：%d 天后可再派"%cool) if cool>0 else "当前可派遣。"])
  inspect_number(Rect2(478,310,128,36),"赠礼 · 25 金",["抵达后好感 +10，可突破 20 上限。"])
  inspect_number(Rect2(612,310,142,36),"递送示警",["使团抵达后按证据提升好感（+6~+12，上限 25）。","与交好、赠礼互不占用冷却。"])
  inspect_number(Rect2(760,310,187,36),"申请通商",["好感 ≥ 10 时对方才会同意通商。"])
  inspect_number(Rect2(330,350,240,34),"邀请联合 · 文明联合",["好感 ≥ 30 时加入文明联合，与盟友共同进退。"])
  inspect_number(Rect2(578,350,196,34),"邀请军事同盟",["好感 ≥ 30 签订 30 天军事同盟，双方共享补给。"])
  txt("交好：+10 上限20且10天一次；赠礼：+10可破上限；联合/军事同盟需好感≥30。"+(("  交好冷却 %d 天"%cool) if cool>0 else ""),332,396,12,DIM)
  txt("秘密离间   /   选择与"+NAMES[i]+"疏远的一方",332,414,14,GOLD)
  var pos=0
  for j in 8:
   if j==i or (j!=s.who and homes(j).is_empty()):continue
   button("v:other:"+str(j),NAMES[j],330+pos*86,428,82,28,j==partner_id,false,13)
   pos+=1
  txt("两国好感 %+d    秘密行动 35 金：使者抵达后两国好感 −15"%bond(i,partner_id),332,478,13,PAPER)
  button("v:plot","秘密行动  ·  35 金",744,462,204,32)
  var travelling=[]
  for u in s.units:
   if u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back:travelling.append(u.mission)
  txt("在途使者   "+("、".join(travelling.slice(0,6)) if travelling.size() else "无"),332,496,13,JADE)
 elif sub==1:
  txt("通商状态："+("已通商，可派遣贸易货车" if s.n[i].trade else "未通商（好感≥10 可申请）"),332,318,15,PAPER)
  txt("申请通商需使者抵达；好感不足 10 会被拒绝。",332,342,13,DIM)
  for g in range(1,4):
   button("v:cart:"+str(g),"出售 20 "+GOODS[g]+"   +%d 金"%price(i,g),330+(g-1)*209,374,201,38)
  txt("委托货车单次往返，不占商人名额；货款返程后入账，遭截击将丢失财物。",332,430,13,DIM)
  txt("商队送达可提升对方好感（每次 +8，上限 20）。",332,454,13,DIM)
  txt("在途使者   "+("、".join(s.units.filter(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back).map(func(u):return u.mission).slice(0,6)) if s.units.any(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back) else "无"),332,492,13,JADE)
 elif sub==2:
  var fighting=war(i,s.who)
  if decision!="":
   txt("投降将立即赔付 %d 金，保留领土并停战 30 天。"%maxi(0,floori(me.r[0]*.25)) if decision=="投降" else "向"+NAMES[i]+"宣战后立即进入战争，国际威胁增加 6。",640,360,16,GOLD,1)
   button("v:undo","取消",392,400,232,44)
   button("v:confirm","确认"+decision,651,400,232,44,false,true)
  elif fighting:
   txt("交战中：议和需使者安全抵达（停战 20 天）；投降立即生效。",334,322,15,PAPER)
   button("v:peace","派遣议和使者",330,368,304,45,false,true)
   button("v:yield","投降",643,368,304,45)
  else:
   txt("当前关系："+state,334,318,14,PAPER)
   button("v:ally","邀请联合",330,340,190,36,false,affinity(i)>=30 and not s.n[i].ally)
   button("v:treaty","邀请军事同盟",530,340,200,36,false,affinity(i)>=30 and not friend(i,s.who))
   button("v:war","宣战",740,340,180,36)
   button("v:aid","请求盟军驰援",330,386,240,34,false,false,13)
   button("v:intel","情报共享 · 联合通商",580,386,240,34,false,false,13)
   button("v:buygnosis","求购神之心",830,386,120,34,false,false,12,story.holder(i)!=i or i>=7)
   inspect_number(Rect2(330,386,240,34),"请求盟军驰援",["需同盟/文明联合且好感≥40，冷却 12 天。","派出 4 名精锐盟军协战 4 天。"])
   inspect_number(Rect2(580,386,240,34),"情报共享 · 联合通商",["需同盟/联合且好感≥25。","揭示其全境视野与遗迹巢穴，跨国商路收益 +15%。"])
   inspect_number(Rect2(830,386,120,34),"求购神之心 · 360 金",["派出购心使团；抵达时好感≥30（或≥15 有一半机会）且未交战，即花 360 金买下对方神之心。","对方已失去或已归还神之心时不可用。"])
   txt("好感 %+d    国际威胁 %d    好感≥30 可联合/结盟；好感≥40 可请盟军驰援。"%[affinity(i),s.threat],332,442,12,DIM)
   txt("情报共享后：揭示该国全境视野与遗迹巢穴，跨国商路 +15%。",332,462,12,DIM)
 box(329,506,620,1,RIM)
 txt("至少三国存续即可开会，友方或好感达 15 的非交战国赞成。",329,528,13,DIM)
 button("vote","召开会议" if s.t>=s.meeting else clockstr(s.meeting-s.t),786,514,161,36,false,true)

func army_view():
 heading("军令   /   "+NAMES[s.who])
 var team=troops(s.who)
 var source=s.cities[city]
 header_btn("hire","随行雇佣 %d 金 · %d/%d"%[MERC_PRICE,slots_used(source),beds(source)],646,250,false,false,13)
 var u=unit_by_id()
 if team.size()>0:
  if u==null:u=team[0]
  card(328,156,622,148,"paper_card")
  draw_style_box(ui["slot"],Rect2(342,170,104,120))
  soldier(u.f,u.job,Vector2(394,274),2.15)
  txt((u.tag+"  " if u.vision else "")+soldier_name(u)+"   #"+str(u.uid),464,184,18,JADE,0,true)
  pill(ORDERS[u.order],936,184,GOLD,12,2)
  txt("生命 %d/%d     士气 %d     补给 %d     Lv.%d"%[u.hp,u.maxhp,u.morale,u.food,u.get("level",1)],464,222,15)
  inspect_number(Rect2(464,204,476,36),soldier_name(u),["攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"经验 %d"%u.xp])
  pill(("神之眼 · "+ELE[u.element]) if u.vision else "觉醒率 %.1f%%"%(u.chance*100),464,264,colour(u.element) if u.vision else GOLD,12,0)
  var rtxt="军衔："+battle.rank_name(u)
  if u.get("elite",false):rtxt+="  ·  "+battle.elite_name(u.f)+"（"+battle.elite_desc(u.f)+"）"
  elif int(u.get("level",1))<5:rtxt+="  ·  Lv.5 解锁 "+battle.elite_name(u.f)
  txt(rtxt,464,296,13,JADE)
  for j in 3:button("army"+str(j),["上一队","下一队","定位"][j],635+j*103,250,95,34)
  for j in 7:
   if j==1 and not u.member:
    card(330+j*89,318,82,42,"paper_soft")
    txt("未入队",371+j*89,339,13,DIM,1)
   else:button("order"+str(j),ORDERS[j],330+j*89,318,82,42,u.order==j)
  txt("贴近士兵按 F 加入编队。左键点选或框选，右键行军、驻防或攻击。",330,388,14,DIM)
  button("rally","编队跟随",330,422,195,42,false,true)
  button("return","全军撤回",538,422,195,42)
  button("deploy","全军集结",746,422,195,42)
  card(328,486,622,56,"paper_soft")
  txt("回归编制会自动分配各城驻防。",342,514,15,GOLD)
  button("muster","回归编制",739,494,202,40)
 else:
  card(360,248,560,150,"paper_card")
  txt("暂无直属部队",640,296,24,GOLD,1,true)
  txt("可使用右上角按钮雇佣士兵，或进入己方兵营征召士兵。",640,348,15,DIM,1)

func unit_by_id():
 for u in troops(s.who):
  if u.uid==selected:return u
 return null

func history():
 heading("世界纪事" if s.won=="" else "结局   /   "+s.won)
 var people=0
 for c in s.cities:
  if c.f<8:people+=c.pop
 card(328,154,622,38,"paper_soft")
 txt("人口 %d    损失 %d    战争 %d    迁入 %d    收入 %d 金"%[people,s.loss,s.fights,s.refuge,s.profit],342,173,15,JADE)
 for i in 8:
  var j=i+page*8
  if j>=s.logbook.size():break
  card(328,200+i*35,622,31,"item" if i%2==0 else "paper_soft")
  txt(s.logbook[j],340,216+i*35,14,PAPER)
 button("newer","较新",330,499,99)
 button("older","较早",439,499,99)
 txt("第 %d 页"%(page+1),571,516,15,DIM)
 if s.won!="":
  button("ending_back","返回结算",640,493,160,40,false,true,14)
  button("menu","返回标题",808,493,140,40,false,false,14)

func help():
 heading("冒险手册")
 header_btn("elements","元素反应表",764,132)
 header_btn("town_help","拓城手册",620,134)
 var rows=[
 ["移动","WASD 移动，长按 Shift 疾跑，短按 Shift 冲刺闪避（25 体力 · 0.35 秒无敌 · 1.8 秒冷却）。右键自动绕山，海上自动换船。"],
 ["镜头","C 切换观察 / 操纵；M 列国全图；V 世界局势（神之心 / 深渊 / 七国危机）；T 地块属性。"],
 ["时间","P 暂停，1 至 4 调速（双击 1-3 或 Alt+1-3 召回编组）。F5 保存，F9 读取。"],
 ["政务","左侧政务栏：建造 / 外交 / 科研 / 人才；市政厅只办理本城事务。框选士兵点入队，最多随行 8 队。"],
 ["战斗","空格普攻，Q 选点后左键确认。Ctrl+1/2/3 存编组，Alt+1/2/3 召回；短按 A 再左键攻击移动。"],
 ["E 技",battle.SK_E[s.who]+"   "+battle.NOTES[s.who][0]+"   /   %d 秒"%battle.E_CD[s.who]],
 ["Q 技",battle.SK_Q[s.who]+"   "+battle.NOTES[s.who][1]+"   /   %d 秒"%battle.Q_CD[s.who]],
 ["被动",battle.NOTES[s.who][2]],
 ["研究","发现古龙遗迹后，在左侧「科研」选城并花 200 金派学者（无地降临者可在友邦市政厅资助学者）。"],
 ["终局","按 F 封印天钉（需 2 证据+18 矿）；V 看神心 / 深渊 / 危机，击败四执政与天理。"]]
 for j in rows.size():
  var y=156+39*j
  card(328,y,622,35,"item" if j%2==0 else "paper_soft")
  pill(rows[j][0],338,y+17,GOLD,12,0)
  var body=str(rows[j][1])
  if font.get_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>540:
   var cut=wrap_px(body,540,12)
   for k in mini(2,cut.size()):txt(cut[k],404,y+(11 if k==0 else 25),12,PAPER)
  else:txt(body,404,y+17,14,PAPER)

func system_menu():
 heading("纪元设置")
 card(340,166,600,72,"paper_card")
 txt("存档与进度",356,188,12,GOLD)
 button("save","保存进度 F5",356,198,176,34,false,false,14)
 button("load","读取存档 F9",540,198,184,34,false,false,14)
 button("slots","存档管理",732,198,192,34,false,false,14)
 card(340,246,600,72,"paper_card")
 txt("画面显示",356,268,12,GOLD)
 button("fullscreen","全屏 " + ("开" if cfg_fullscreen else "关"),356,278,136,34,cfg_fullscreen,false,13)
 button("res","分辨率 %d×%d"%[RESOLUTIONS[cfg_res].x,RESOLUTIONS[cfg_res].y],500,278,190,34,false,false,13)
 button("fog","敌军迷雾 " + ("开" if fog else "关"),698,278,110,34,fog,false,13)
 button("shake","镜头震动 " + ("开" if cfg_shake else "关"),816,278,112,34,cfg_shake,13)
 inspect_number(Rect2(698,278,110,34),"敌军迷雾",["关闭后可直接看到全图敌军与单位。"])
 inspect_number(Rect2(816,278,112,34),"镜头震动",["主角 Q 爆发与 Boss 预警引爆时轻微震屏（3–5px / 0.16s）。","写入 settings.cfg，可随时开关。"])
 card(340,326,600,72,"paper_card")
 txt("音频设置",356,348,12,GOLD)
 button("sound","音乐 " + ("开" if sound else "关"),356,358,150,34,sound,false,14)
 button("musicvol","音乐音量 %d%%"%roundi(cfg_music*100),514,358,190,34,false,false,14)
 button("sfxvol","音效音量 %d%%"%roundi(cfg_sfx*100),712,358,210,34,false,false,14)
 card(340,406,600,56,"paper_card")
 button("menu","返回标题",356,418,260,34,false,false,14)
 button("exit","退出游戏",646,418,260,34,false,false,14)
 var cue="同一乐区覆盖画面 50%% 并停留 %d 秒后播放，短暂离开可续播"%roundi(music.DELAY)
 if not sound:cue="音乐已关闭"
 elif music.current in range(7):
  var deck=music.decks[music.current]
  cue="正在播放   /   "+NAMES[music.current]+"     "+clockstr(deck.get_playback_position())+"   /   "+clockstr(deck.stream.get_length())
 elif music.candidate>=0:cue=NAMES[music.candidate]+"    ·    %d 秒后播放"%ceili(maxf(0,music.DELAY-music.elapsed))
 txt(cue,640,484,13,JADE,1)
 txt("F11 / Alt+Enter 切换全屏 · 离开前请手动存档 · 读档将替换当前进度",640,500,12,DIM,1)
 button("close","返回战局",493,514,294,36,false,true,15)

func slot_label(i):return "自动存档" if i>=SLOT_COUNT else "槽位 %d"%(i+1)

func meta_era(era):return ERA[clampi(int(era),0,ERA.size()-1)]

func event_panel():
 var e=null
 for it in EVENTS:
  if it.id==s.get("event",""):e=it;break
 if e==null:return
 heading("国政抉择 · "+e.title)
 var lines=wrap_px(e.text,600,15)
 for i in mini(3,lines.size()):txt(lines[i],336,174+i*24,15,PAPER)
 var y=248
 for j in e.opts.size():
  var o=e.opts[j]
  card(328,y,622,66,"paper_soft")
  pill(str(j+1),350,y+33,GOLD,13,0)
  txt(o[0],384,y+26,16,GOLD)
  txt(o[1],384,y+48,13,JADE if j==0 else DIM)
  button("event"+str(j+1),"采纳",842,y+16,96,34,false,j==0,13)
  y+=78
 txt("按 1 / 2 / 3 或点击「采纳」做出抉择；抉择期间时间暂停。",640,516,12,DIM,1)

func lobby(c):
 if not (s.who==7 and homes(7).is_empty() and c.f<7 and c.idx<7 and not enemy(c.f,7)):
  return false
 if affinity(c.f)<20:
  hint("需要该国好感达到 20")
  return false
 var cd=float(s.n[c.f].get("lobby_cd",0.0))
 if s.t<cd:
  hint("游说冷却中，还需 %d 天"%ceili((cd-s.t)/DAY))
  return false
 s.n[c.f].lobby_cd=s.t+15*DAY
 for k in 3:
  var pp=(player.p+Vector2.from_angle(k*TAU/3.0+s.t)*58.0).clamp(Vector2(12,12),SIZE-Vector2(12,12))
  var u=spawn(c.f,pp,"army",k%2)
  u.level=3
  u.xp=0
  u.order=1
  u.member=false
  u.ally_aid=true
  u.aid_until=s.t+4*DAY
  u.vision=true
  u.element=[2,5,4][k]
  u.tag="联军"
  battle.check_rank(u)
 note("游说"+NAMES[c.f]+"联军成功 · 3 名协战卫队随行 4 天")
 return true

func offer():
 heading("天理的信使")
 card(340,164,600,64,"paper_soft")
 txt("「当最后一颗星辰坠落，你愿替谁执剑？」",640,196,20,PAPER,1,true)
 for i in 3:
  var y=252+i*84
  card(340,y,600,70,"paper_card")
  button("choose"+str(i+1),["1  反抗天理","2  接受敕令","3  假意归顺"][i],354,y+11,176,48,false,i==0)
  txt(["拒绝重启，率军抵抗天理","获得四支卫队，协助天理消灭其余国家","重启证据 +2，永久损失 85 生命上限"][i],552,y+35,15,RED if i==2 else PAPER)

func set_order_pointer(mode):
 if mode==pointer_mode or DisplayServer.get_name()=="headless":return
 pointer_mode=mode
 if mode==0:
  Input.set_custom_mouse_cursor(null)
  return
 if pointers.is_empty():
  for glyph in [["..#########..",".#+++++++++#.","#++.......++#","#++...+...++#","#++.+++++.++#",".++...+...++.","..++.....++..","...++...++...","....++.++....",".....+++.....","......+......"],["..........+++",".........++++","........+++..",".......+++...","..+...+++....","..++.+++.....","...++++......","....++.......","...++++......","..++..++.....",".++..........","++..........."]]:
   var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
   for y in glyph.size():
    for x in glyph[y].length():
     if glyph[y][x]=="+":img.fill_rect(Rect2i(x*2+1,y*2+1,6,6),INK)
   for y in glyph.size():
    for x in glyph[y].length():
     if glyph[y][x]=="+":img.fill_rect(Rect2i(x*2+2,y*2+2,3,3),JADE if pointers.is_empty() else RED)
   pointers.append(ImageTexture.create_from_image(img))
 Input.set_custom_mouse_cursor(pointers[mode-1],Input.CURSOR_ARROW,Vector2(14,12))

func war_dialog():
 var c=s.cities[ultimatum]
 var block=war_barrier(c.f)
 hot.clear()
 box(0,0,1280,720,Color("061220ac"))
 panel(310,184,660,352)
 sigil(13,925,235,55)
 txt("军事命令     /     "+NAMES[c.f],354,229,15,GOLD)
 txt("进攻"+CAPS[c.idx]+"？",354,274,28,PAPER,0,true)
 pill("关系 · "+(block if block!="" else ("友好" if affinity(c.f)>=20 else ("冷淡" if affinity(c.f)<-19 else "中立"))),354,322,RED if block!="" else JADE,13,0)
 pill("好感 %+d"%affinity(c.f),520,322,GOLD,13,0)
 card(354,352,572,66,"paper_soft")
 txt("盟约或停战期内无法下令进攻。" if block!="" else "仅派遣选中的本国士兵。首次击伤对方守军或城市后，双方开战。",370,385,15,RED if block!="" else PAPER)
 button("war_no","取消   Esc",354,441,264,50,false,false,16)
 if block=="":button("war_yes","确认进攻   Enter",652,441,264,50,false,true,16)

func teleport_to_city(c):
 if not anchor_on(c):
  hint("该城尚未解锁传送锚点")
  return false
 var cd=float(s.get("tele_cd",0.0))
 if s.t<cd:
  hint("传送冷却中，还需 %d 秒"%ceili(cd-s.t))
  return false
 if c.f!=s.who and (c.f>=8 or enemy(c.f,s.who)):
  hint("交战中无法传送至该国")
  return false
 var base=roads.valid((c.p+Vector2(0,18)).clamp(Vector2(10,10),SIZE-Vector2(10,10)))
 var go=[]
 for u in roster_army():
  if u.p.distance_to(player.p)<=160.0:go.append(u)
 player.p=base
 player.dest=player.p
 player.walk=false
 for k in go.size():
  var u=go[k]
  var pp=(base+Vector2.from_angle(k*TAU/maxi(1,go.size()))*26.0).clamp(Vector2(8,8),SIZE-Vector2(8,8))
  u.p=roads.valid(pp)
  u.dest=u.p
  u.last_p=u.p
  u.walk=false
  u.order=1 if u.member else 0
 s.tele_cd=s.t+45.0
 rebuild_scan()
 follow=true
 cam=player.p
 detach()
 hint("传送至 "+CAPS[c.idx]+" · 下次传送冷却 45 秒")
 return true

func cabinet(page_id):
 chamber=page_id
 enlisted=false
 person=-1
 tab=7
 dossier=0
 order=-1
 if s.cities[city].f==s.who:district=city
 pick_city(0)

func pick_city(direction):
 var available=homes(s.who)
 if available.is_empty():
  district=-1
  return
 var index=available.find(s.cities[district]) if district>=0 else -1
 district=available[posmod(maxi(0,index)+direction,available.size())].idx

func post_text(h):
 if h.wounds>0:return "休养 %d 秒"%ceili(h.wounds)
 if h.post==-1:return "在野"
 if not h.ready:return "行军中"
 if h.post==0:return "随行"
 return CAPS[h.city]+" "+court.POSTS[h.post]

func council_page():
 panel(112,53,1056,612)
 paper_mode=false
 draw_style_box(ui["header"],Rect2(124,65,1032,62))
 sigil(11,163,97,40)
 txt("议政厅",194,96,25,Color("fff1cf"),0,true)
 for i in (3 if not homes(s.who).is_empty() else 2):button("cab"+str(i),["人才列传","城市委托","国策路线"][i],332+143*i,76,134,40,chamber==i,false,16)
 txt("国库  %d 金"%me.r[0],930,96,15,GOLD,2)
 resource_tip(0,Rect2(770,77,165,38))
 if hall>=0 and not remote_active:button("municipal","市政首页",959,77,104,38,false,false,14)
 button("close","×",1080,77,56,38,false,false,21)
 paper_mode=true
 if chamber==0:talent_page()
 elif homes(s.who).is_empty():
  actor_icon(7,0,Vector2(640,355),2.4)
  txt("尚无领地",640,413,28,GOLD,1,true)
  txt("可前往星渡城按 F 接管，建国后将有本国人才到访。",640,465,17,DIM,1)
  button("capital","前往星渡城",540,517,200,46,false,true)
 elif chamber==1:mandates()
 else:doctrines()
 if show_for>0:toast_bar(flash,690)

func talent_page():
 var available=court.available(false)
 var staff=court.available(true)
 var visible_slots=staff if enlisted else available
 button("pool_list","可招募    "+str(available.size()),140,145,146,40,not enlisted)
 button("staff_list","已招募    "+str(staff.size()),294,145,146,40,enlisted)
 var when="本国人才已全部到访"
 if s.route==2:when="当前路线暂停招募"
 elif s.who==7 and homes(7).is_empty():when="建国后开启招募"
 elif s.open_slots<court.pool.size():when="下一位到访    第 %d 日"%(floori(s.next_arrival/DAY)+1)
 txt(NAMES[s.who]+"    /    第 %d 日    ·    "%(floori(s.t/DAY)+1)+when,1134,165,16,DIM,2)
 draw_style_box(ui["paper_card"],Rect2(140,200,300,438))
 draw_style_box(ui["paper_card"],Rect2(456,200,680,438))
 draw_rect(Rect2(456,200,680,3),colour(s.who))
 if visible_slots.is_empty():
  person=-1
  txt("暂无人选",290,420,19,DIM,1)
  sigil(15,796,333,78)
  txt("尚未招募人才" if enlisted else "静候贤才",796,423,29,GOLD,1,true)
  txt("从可招募名单邀请人才后，在此派任总督。" if enlisted else "新人才到访时会发来消息。招募需支付 60 金。",796,473,17,PAPER,1)
  return
 if person not in visible_slots:
  person=visible_slots[0]
  dossier=0
 for j in visible_slots.size():
  var i=visible_slots[j]
  var y=204+54*j
  var p=court.pool[i]
  var r=Rect2(144,y,292,51)
  hot.append([r,"person"+str(i)])
  draw_style_box(ui["paper_card_hover"] if i==person else (ui["item_hover"] if r.has_point(mouse) else ui["paper_soft"]),Rect2(144,y,292,51))
  if i==person:draw_rect(Rect2(146,y+7,3,37),Color("0f5f5c"))
  portrait(i,154,y+6,39)
  txt(p.name,204,y+25,16,PAPER)
  txt(p.trait_name,421,y+25,15,GOLD,2)
 var d=court.pool[person]
 var h=court.officer(person)
 # 64px 像素头像嵌入深青鎏金八角徽章，保持像素锐利
 var oc=Vector2(542,279)
 var oc_pts=PackedVector2Array()
 for k in 8:oc_pts.append(oc+Vector2.from_angle(PI/8.0+k*PI/4.0)*48.0)
 draw_colored_polygon(oc_pts,Color("0b2832"))
 var oc_line=oc_pts.duplicate()
 oc_line.append(oc_pts[0])
 draw_polyline(oc_line,Color("cfa860"),2.0,true)
 draw_arc(oc,40,0,TAU,40,Color("77e5c74d"),1.2,true)
 portrait(person,510,247,64)
 txt(d.name,621,250,26,PAPER,0,true)
 txt(NAMES[s.who],621,298,14,DIM)
 var namew=font.get_string_size(NAMES[s.who],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
 pill(d.title,621+namew+10,295,GOLD,12,0)
 pill("可招募" if h==null else post_text(h),1108,248,JADE,13,2)
 var bl=wrap_px(d.bio,600,15)
 for li in mini(2,bl.size()):txt(bl[li],486,342+li*22,15,PAPER)
 draw_style_box(ui["paper_soft"],Rect2(484,381,623,80))
 var trw=pill(d.trait_name,498,399,GOLD,13,0)
 txt(d.effect,498+trw+10,399,13,JADE)
 txt("总督  "+court.office_desc(person),498,428,12,PAPER)
 txt("随行  "+court.aura_desc(person),498,447,12,DIM)
 if not enlisted:
  txt("受邀后可随行，也可以派往一座本国城市任总督。",487,490,16,PAPER)
  txt("随行光环作用于主角周围 180px 内友军；总督特质每级效果 +3%。",487,518,14,DIM)
  button("invite","招募    60 金",882,558,224,49,false,me.r[0]>=60,18)
  return
 pick_city(0)
 if district>=0:
  button("backcity","‹",485,470,40,32)
  txt(CAPS[district],631,486,16,PAPER,1)
  button("nextcity","›",735,470,40,32)
  button("post1","派任总督",790,470,160,32,false,true,13)
  button("post0","召回随行",965,470,142,32,false,false,13)
  var other=court.stationed(district)
  var msg="暂无总督" if other==null else other.tag+" · "+post_text(other)
  txt("驻地    "+msg,487,520,14,DIM)
 else:txt("取得本国城市后可派任",487,486,16,DIM)
 box(484,536,624,1,RIM)
 txt("履历   /   Lv.%d"%h.rank,487,556,15,GOLD)
 var need=maxi(1,int(h.rank)*12)
 var exp_ratio=1.0 if h.rank>=5 else clampf(float(h.renown)/60.0,0.0,1.0)
 bar(640,551,150,6,exp_ratio,JADE)
 txt("已满级" if h.rank>=5 else "总督历练 %d / 60"%int(h.renown),800,556,12,DIM)
 button("hprev","‹",1015,545,42,28)
 button("hnext","›",1065,545,42,28)
 for j in 2:
  var idx=dossier*2+j
  if idx<h.history.size():txt(h.history[idx],487,586+j*25,13,PAPER if j==0 else DIM)

func mandates():
 pick_city(0)
 var c=s.cities[district]
 var cities=homes(s.who)
 button("backcity","‹",141,151,43,38)
 txt(CAPS[district],259,169,22,PAPER,1,true)
 button("nextcity","›",332,151,43,38)
 txt("%d / %d 城"%( [cities.find(c)+1,cities.size()]),400,170,15,DIM)
 button("manage","进入城政",507,151,111,38)
 button("staff","任命人才",628,151,111,38)
 button("autoon","全国均衡托管",811,151,155,38)
 button("autooff","全部改为手动",976,151,160,38)
 card(141,207,995,105,"paper_card")
 var officer=court.advisors.get(district)
 if officer!=null:
  draw_style_box(ui["slot"],Rect2(154,219,80,80))
  portrait(officer.pid,162,227,64)
 else:actor_icon(mini(c.f,7),0,Vector2(195,288),1.12)
 txt("暂无主官" if officer==null else officer.tag+"  ·  "+court.POSTS[officer.post],254,238,18,JADE,0,true)
 txt("人口 %d / %d    满意度 %d    城防 %d"%[c.pop,c.cap,c.mood,c.hp],254,277,15,PAPER)
 txt("全国上一日净收支",648,234,14,DIM)
 for i in 4:
  var x=648+121*i
  card(x-4,256,114,38,"paper_soft")
  sigil(i,x+14,275,24)
  resource_tip(i,Rect2(x-4,256,114,38))
  txt("%+.1f"%me.net[i],x+34,275,14,RED if me.net[i]<0 else JADE)
 txt("本城方针",143,340,16,GOLD,0,true)
 txt(("总督按储备与本城需求决策，选手动管理暂停自动下单。" if officer!=null and c.plan!=0 else court.DESC[c.plan]),1135,340,14,DIM,2)
 for i in 7:button("plan"+str(i),court.PLAN[i],141+i*143,364,136,40,c.plan==i)
 card(141,414,995,38,"paper_soft")
 txt("当前执行",156,433,14,DIM)
 var q=c.task
 var msg=c.record
 if q>=0:msg="排程 %d 项   /   任务 %d · %d   /   首项 "%[c.works.size(),work_used(c),capacity(c)]+towns.name(q)
 txt(msg,246,433,15,PAPER)
 card(141,464,218,176,"paper_card")
 txt("全国授权",156,486,16,GOLD,0,true)
 for j in 3:
  var on=[me.levy,me.science,me.guard][j]
  button("auth"+str(j),["税率调整","科技研究","闲军守边"][j]+("  开" if on else "  关"),154,510+40*j,192,34,on,false,14)
 card(372,464,764,176,"paper_card")
 txt("最近政报",388,486,16,GOLD,0,true)
 if me.report.is_empty():txt("开启委托后，官员会在这里说明决策。",388,536,15,DIM)
 for j in mini(4,me.report.size()):
  txt(me.report[j],388,522+j*29,14,PAPER if j==0 else DIM)

func doctrines():
 txt(NAMES[s.who]+"   /   国家发展路线",147,169,21,PAPER,0,true)
 txt("首项立案后锁定路线，三项效果依次叠加。",1130,170,14,DIM,2)
 for i in 2:
  var y=209+i*184
  var adult=me.branch<0 or me.branch==i
  var accent=(GOLD if i==0 else JADE) if adult else DIM
  card(142,y,993,164,"paper_card" if adult else "paper_soft")
  draw_rect(Rect2(145,y+10,4,144),accent)
  txt(["商业繁荣","强军备战"][i],226,y+63,20,accent,1,true)
  pill("可立案" if me.branch<0 else ("执行中" if adult and me.progress<3 else ("已达成" if adult else "锁定")),226,y+104,accent,12,1)
  for j in 3:
   var x=316+274*j
   var done=adult and me.progress>j
   var pending=adult and j==me.progress and me.policy_time>0
   var slot=i*3+j
   if j>0:txt("›",x-15,y+79,24,accent,1)
   card(x,y+14,244,135,"paper_card_sel" if done else ("item" if adult else "paper_soft"))
   txt(court.PATH[slot],x+122,y+39,18,accent if done else PAPER,1,true)
   txt(court.EFFECT[slot],x+122,y+72,14,DIM,1)
   if pending:
    bar(x+22,y+108,200,6,1-me.policy_time/(25.0+15*j),JADE)
    txt("剩余 "+clockstr(me.policy_time),x+122,y+128,13,JADE,1)
   elif adult and me.progress==j:
    button("path"+str(i),"立案  %d 金 · %d 秒"%[70+j*40,25+j*15],x+13,y+93,218,38,false,true,14)
   else:pill("已生效" if done else "尚未解锁",x+122,y+116,JADE if done else DIM,12,1)
 card(142,584,993,42,"paper_soft")
 txt("每项另需 30 木材和 15 矿石。日常国策请在首都「市政厅 → 民生政令」调整。",158,605,14,DIM)
 txt("储备   %d 木   %d 矿"%[me.r[2],me.r[3]],1118,605,15,GOLD,2)

func hall_access(c):
 return hall==c.idx and city==hall and (c.f==s.who if observing else c.p.distance_to(player.p)<=TOUCH)

func capital_right():
 if hall<0 or city!=hall:return false
 var cs=homes(s.who)
 var c=s.cities[city]
 if not hall_access(c):return false
 if cs.is_empty():return city<7 and c.f<7 and not enemy(c.f,s.who)
 return seat(s.who)==c.p

func municipal():
 var c=s.cities[city]
 var own=c.f==s.who
 var visitor=s.who==7 and homes(7).is_empty() and c.f<7 and not enemy(c.f,7)
 var cap=capital_right()
 heading(CAPS[city]+"   ·   市政厅")
 paper_mode=false
 txt(("首都" if cap else "城镇")+"  /  "+(industry.title(c) if industry.title(c)!="" else industry.MODES[c.focus]) if own else NAMES[c.f],896,116,14,Color("9ff0df"),2)
 paper_mode=true
 city_metrics(c,327,154,626)
 box(327,221,625,1,RIM)
 if c.f==8:
  card(329,264,621,196,"paper_card")
  txt("无主之城    /    交付 80 金和 30 粮可接管城市。",640,320,17,DIM,1)
  button("found","和平接管",444,386,184,44,false,true)
  button("equipment_shop","装备交易",644,386,184,44)
  return
 if enemy(s.who,c.f):
  card(360,316,560,120,"paper_card")
  txt("交战中，暂停访问。",640,376,18,RED,1)
  return
 if not own:
  card(329,240,621,268,"paper_card")
  txt("来访事务",640,270,20,JADE,1,true)
  button("market","国家贸易",444,308,190,46)
  button("equipment_shop","装备交易",644,308,190,46)
  if visitor:button("sponsor_visit","资助学者",545,366,190,42)
  if s.who==7 and homes(7).is_empty():
   if visitor and c.idx<7:
    button("lobby","游说联军",431,420,199,38,false,true,14)
    button("capital","前往星渡城接管（80 金 30 粮）",640,420,270,38,false,true,13)
   else:
    button("capital","前往星渡城接管（80 金 30 粮）",515,420,270,38,false,true,13)
  else:
   txt("建造、外交、科研、人才请通过左侧政务栏办理。",640,486,13,DIM,1)
  return
 var y0=281
 for j in 3:
  var y=y0+61*j
  button("hall_"+str(j),"      "+["民生政令","军务拓城","商贸财政"][j],329,y,166,49,j==hall_section,false,16)
  sigil([8,13,12][j],359,y+24,29)
 var actions=[]
 match hall_section:
  0:
   actions=[["v:focus","发展方向",industry.MODES[c.focus]],["sub3","人口与税收","分配劳力，调整税率"]]
   if cap:actions.append(["policies","日常国策","调整全国日常施政重心"])
   else:txt("日常国策仅在首都「民生政令」中调整。",544,y0+2*61+18,13,DIM)
  1:
   if c.build[5]>0:actions.append(["local_training","训练士兵","已用名额 %d / %d"%[slots_used(c),beds(c)]])
   var label="名额已满" if slots_used(c)>=beds(c) else ("金币不足" if me.r[0]<MERC_PRICE else "立即驻防")
   actions.append(["hire_guard","雇佣步兵","%d 金   ·   "%MERC_PRICE+label])
   actions.append(["charter","组建拓城队","携带人口和物资建城"])
  2:
   actions=[["market","市政市场","安排商队和国家贸易"],["equipment_shop","装备交易","买卖武器、防具和箭矢"],["finance","国家财政","查看收支与商路"]]
 for j in actions.size():
  var a=actions[j]
  var y=y0+j*61
  var r=Rect2(514,y,436,49)
  hot.append([r,a[0]])
  card(514,y,436,49,"item_hover" if r.has_point(mouse) else "item")
  txt(a[1],534,y+24,17,JADE)
  txt(a[2],904,y+24,13,DIM,2)
  txt("›",928,y+22,22,GOLD,1)
  if a[0]=="hire_guard":inspect_number(r,"雇佣步兵",["立刻到岗，不占人口，需一个驻军名额。","每日维护 6 金、3 粮。"])
 card(329,504,621,46,"paper_soft")
 txt("全国储备",344,527,14,DIM)
 for j in 4:
  var x=448+j*126
  sigil(j,x,527,25)
  txt(str(int(me.r[j])),x+22,527,16,PAPER)
  resource_tip(j,Rect2(x-16,508,116,38))

func policies():
 heading("首都    /    国策")
 header_btn("municipal","市政首页",760,136)
 card(328,162,622,158,"paper_card")
 txt("选择全国日常施政重心",344,184,14,DIM)
 for j in 7:button("policy"+str(j),FOCUS[j],340+j%4*152,202+floori(j/4.0)*52,144,42,me.policy==j)
 card(328,334,622,64,"paper_soft")
 txt(["不额外调整生产。","农场增产 25%，更易达到增长门槛。","征兵加速，生产效率降低。","商队售价提高。","增产矿石，农业效率下降。","提高满意度。","征兵加速，满意度持续下降。"][me.policy],344,366,16,GOLD)
 button("doctrine","进入国策路线",328,418,224,46,false,true)

func scholar_controls(c,y0=368):
 card(328,y0,622,102,"paper_card")
 txt("遗迹成果  %d     世界论文  %d     学界里程碑 %d/3"%[s.results,s.papers,int(s.get("paper_tier",0))],342,y0+22,14,GOLD)
 inspect_number(Rect2(328,y0,622,36),"遗迹成果",["每名在岗学者每秒提交 1 篇。","每 20 篇本国成果可获得 1 份证据。","世界论文 100 / 250 / 500 篇触发全提瓦特回响。"])
 var known=known_ruins()
 if known.is_empty():txt("尚未发现古龙遗迹。亲自前往远离首都的荒野探索。",342,y0+66,15,JADE)
 else:
  if ruin_id not in known:ruin_id=known[0]
  button("cycle_ruin",NAMES[ruin_id]+"遗迹  ›",342,y0+46,138,40)
  button("scholar","平民转学者并派遣  200 金",488,y0+46,236,40,false,true)
  button("inspect","进度与召回",732,y0+46,204,40)
 card(328,y0+112,622,42,"paper_soft")
 txt("工业满级可生产元素结晶（每座在岗冶矿厂每 5 天产出 1 枚）。",342,y0+133,14,JADE)
 inspect_number(Rect2(328,y0+112,622,42),"元素结晶",["每座在岗冶矿厂每 5 天产出 1 枚。"])

func ruin_view():
 heading(NAMES[ruin_id]+"    /    古龙遗迹")
 if hall>=0:header_btn("municipal","市政首页",760,136)
 card(328,158,622,174,"paper_card")
 tile(10,Vector2(414,302),2.4)
 var msg="尚未派出学者，请前往市政府。"
 for u in s.units:
  if u.kind=="scholar" and u.f==s.who and u.target==ruin_id:
   msg="返程中" if u.back else ("研究中  ·  每秒 1 篇" if u.p.distance_to(u.dest)<3 else "赶路中  ·  剩余 %d"%u.p.distance_to(u.dest))
   if not u.back:button("recall","召回学者",770,276,156,36)
 txt(msg,524,196,17,PAPER)
 txt("本方成果 %d    /    世界论文 %d"%[s.results,s.papers],524,238,16,JADE)
 bar(524,262,396,8,s.results/40.0,GOLD)
 for j in 2:
  var y=350+52*j
  card(328,y,622,44,"item" if s.results>=20*(j+1) else "paper_soft")
  pill("%d 篇"%((j+1)*20),342,y+22,JADE if s.results>=20*(j+1) else DIM,12,0)
  txt(["破界刃    精通 +55，强化对天理军的伤害","星幕甲    降低天理军造成的伤害"][j],412,y+22,15,JADE if s.results>=20*(j+1) else DIM)

func crystal_view():
 heading("结晶工坊")
 # 顶部结晶横幅
 draw_style_box(ui["paper_card"],Rect2(329,154,618,58))
 draw_rect(Rect2(332,166,3,34),Color("0f5f5caa"))
 txt("元素结晶",348,172,12,GOLD)
 txt(str(s.crystals),348,200,24,JADE)
 txt("来自宝箱、巢穴、耕地机与满级工业；在此消耗获得长期作战收益。",446,184,12,DIM)
 var cw=303.0
 var ch=150.0
 # 1 定向觉醒
 var x=329.0
 var y=222.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(11,x+26,y+27,28)
 txt("定向觉醒神之眼",x+46,y+27,15,GOLD)
 txt("为所选或首支未觉醒部队定向觉醒",x+14,y+56,12,DIM)
 txt("+45 生命上限，普攻附带元素",x+14,y+73,12,DIM)
 txt("消耗 30 结晶",x+14,y+112,13,JADE)
 var target=null
 for u in troops(s.who):
  if not u.vision and (u.uid==selected or target==null):target=u
 button("crystal_awaken",("觉醒  #"+str(target.uid)) if target!=null else "暂无可觉醒单位",x+164,y+104,126,32,target!=null,s.crystals>=30 and target!=null,13)
 # 2 元素箭
 x=644.0
 y=222.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(2,x+26,y+27,26)
 txt("合成元素箭",x+46,y+27,15,GOLD)
 txt("5 结晶 / 支 · 供弓兵或英雄使用",x+14,y+52,12,DIM)
 for i in 4:
  var it=6+i
  var bx=x+12+(i%2)*141
  var by=y+68+floori(i/2.0)*37
  button("crystal_arrow:"+str(it),ITEMS[it]+" ×%d"%s.bag[it],bx,by,132,31,s.bag[it]>0,false,13,s.crystals<5)
 # 3 西风淬炼
 x=329.0
 y=384.0
 var wf=int(s.get("wf_rank",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(0,x+26,y+27,26)
 txt("西风淬炼",x+46,y+27,15,GOLD)
 txt("每级：西风武器攻击 +6、西风甲防御 +6",x+14,y+56,12,DIM)
 txt("需至少持有一件西风装备",x+14,y+74,12,DIM)
 for k in 3:draw_circle(Vector2(x+22+k*18,y+112),5.0,GOLD if k<wf else Color("c9b48d"))
 txt("Lv.%d / 3"%wf,x+72,y+112,12,DIM)
 button("crystal_forge","淬炼 · 12",x+168,y+98,122,34,wf>=3,false,13,s.crystals<12 or wf>=3)
 # 4 天理抗性
 x=644.0
 y=384.0
 var ward=int(s.get("ward",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(7,x+26,y+27,26)
 txt("天理抗性",x+46,y+27,15,GOLD)
 txt("每级：己方受到天理阵营伤害 −7%",x+14,y+56,12,DIM)
 txt("当前减免 %d%%"%((ward*7)),x+14,y+74,12,DIM)
 for k in 3:draw_circle(Vector2(x+22+k*18,y+112),5.0,GOLD if k<ward else Color("c9b48d"))
 txt("Lv.%d / 3"%ward,x+72,y+112,12,DIM)
 button("crystal_ward","强化 · 20",x+168,y+98,122,34,ward>=3,false,13,s.crystals<20 or ward>=3)

func has_wind_gear():
 for j in WINDS:
  if s.bag[j]>0:return true
 for u in s.units:
  if u.hp>0 and u.f==s.who and u.kind in ["hero","army"]:
   for it in u.gear:
    if it in WINDS:return true
 return false

func market():
 var c=s.cities[city]
 heading("市政市场    /    "+CAPS[city])
 header_btn("municipal","市政首页",760,136)
 if c.f==s.who:button("market","自动商路",330,156,107,36,sub==4)
 button("manual_trade","资源买卖",443,156,107,36,sub==0)
 button("equipment_shop","装备交易",556,156,107,36,sub==1)
 pill("%.1f 金"%me.r[0],948,174,GOLD,13,2)
 resource_tip(0,Rect2(827,156,122,36))
 if sub==4:
  routes_panel(c)
  return
 if sub==0:
  orders_panel(c)
  return
 button("shop_next","基础装备  ›" if shop_page else "箭矢与坐骑  ›",682,156,127,36,false,false,13)
 for row in 5:
  var j=row+6 if shop_page else BASICS[row]
  var y=206+row*58
  var r=Rect2(328,y,622,50)
  card(328,y,622,50,"item_hover" if r.has_point(mouse) else "item")
  if j<6:tile(16+j,Vector2(358,y+46),.80)
  elif j<10:
   var col=colour([5,4,6,2][j-6])
   draw_line(Vector2(348,y+34),Vector2(370,y+12),col,3)
   draw_line(Vector2(358,y+12),Vector2(371,y+12),col,3)
   draw_line(Vector2(371,y+11),Vector2(371,y+24),col,3)
  else:pill("骑",358,y+25,GOLD,13,1)
  txt(ITEMS[j],388,y+17,15,PAPER)
  txt(INFO[j],388,y+37,12,DIM)
  inspect_number(r,ITEMS[j],[INFO[j],"购入 %d 金    出售 %d 金"%[COSTS[j],int(COSTS[j]/2)]])
  if j in [4,5] and s.results<(j-3)*20:
   pill("需遗迹成果 %d"%((j-3)*20),936,y+25,GOLD,12,2)
   continue
  txt("×%d"%s.bag[j],665,y+25,15,JADE)
  button("buy"+str(j),"购入 "+str(COSTS[j]),705,y+6,114,38)
  button("sell"+str(j),"出售 "+str(COSTS[j]/2),829,y+6,114,38)
 txt("I 打开自己的装备栏，靠近友军按 F 分配装备。",331,528,14,GOLD)

func equipment():
 var u=by_id.get(equip_id)
 if u==null:return
 heading("个人物品栏    /    装备")
 card(328,154,622,38,"paper_soft")
 txt("生命 %d / %d      精通 %d      护盾 %d     附着 %s"%[u.hp,u.maxhp,battle.mastery(u),u.shield,ELE[u.mark] if u.mark>=0 else "无"],342,173,15,JADE)
 for j in 3:
  var y=204+j*66
  var it=u.gear[j]
  var label=["武器","铠甲","战靴"][j]
  card(328,y,622,56,"paper_card")
  pill(label,342,y+28,GOLD,13,0)
  if it>=0:
   if it>=11:sprite91(it+1,Vector2(420,y+28),37)
   else:tile(16+it,Vector2(420,y+50),.85)
   txt(ITEMS[it],456,y+20,15,PAPER)
   txt(INFO[it],456,y+40,12,DIM)
   inspect_number(Rect2(394,y,420,56),ITEMS[it],[INFO[it]])
   button("remove"+str(j),"卸下",844,y+9,96,38)
  else:txt("未装备",412,y+28,15,DIM)
 card(328,408,622,114,"paper_soft")
 for i in BASICS.size():
  var j=BASICS[i]
  inspect_number(Rect2(336+i*122,418,116,38),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,418,116,38,s.bag[j]>0,false,13)
 for i in WINDS.size():
  var j=WINDS[i]
  inspect_number(Rect2(336+i*122,468,116,38),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,468,116,38,s.bag[j]>0,false,13)
 pill("西风两件 · 移速 ×1.3" if wild.set_bonus(u) else "西风两件可加速 30%",828,487,JADE if wild.set_bonus(u) else DIM,12,1)
 txt("防御 %d  ·  元素箭与战马在编队中分配  ·  西风系列仅由宝箱产出"%wild.defense(u),331,539,13,DIM)

func outfit(team,nearby=false):
 if team.is_empty():
  hint("没有可装备的士兵，请先选择部队")
  return
 gear_ids=team.map(func(u):return u.uid)
 equip_id=gear_ids[0]
 gear_page=0
 nearby_unit=nearby
 gear_slot=-1
 tab=15

func options_for(u,k):
 if k==1:return [1,5,14]
 if k==2:return [10]
 if k==3:return [6,7,8,9] if u.job==1 else []
 return [0,4,12] if u.job==1 else [0,4,11]

func put_item(u,k,item):
 if u==null or k<0 or k>=u.gear.size():return
 if item!=-1 and (item not in options_for(u,k) or s.bag[item]<=0):
  hint("西风装备只能通过宝箱获得" if item>=11 else "请先在市政市场的装备交易页购买")
  return
 if u.gear[k]>=0:s.bag[u.gear[k]]+=1
 u.gear[k]=item
 if item>=0:s.bag[item]-=1

func loadout():
 heading("军备选配    /    %d 队"%gear_ids.size())
 var current=by_id.get(equip_id)
 if current==null:return
 if nearby_unit:header_btn("assist","离开编队" if current.member else "协战 · 加入编队",742,154,current.member,true)
 elif gear_ids.size()>5:
  header_btn("gear_prev","上一页",722,82)
  header_btn("gear_next","下一页",813,82)
 txt("部队   ·   驻地",333,166,14,DIM)
 for j in 4:txt(["武器","坐骑","防具","弓箭"][j],576+106*j,166,14,GOLD,1)
 for j in 5:
  var index=gear_page*5+j
  if index>=gear_ids.size():break
  var u=by_id.get(gear_ids[index])
  if u==null:continue
  var y=183+j*47
  var base=CAPS[u.base] if u.base>=0 and s.cities[u.base].f==u.f else "在野"
  card(329,y,188,42,"paper_card_sel" if equip_id==u.uid else "item")
  txt(soldier_name(u)+"  #"+str(u.uid),339,y+12,14,PAPER)
  txt(base+"   Lv."+str(u.get("level",1)),339,y+31,12,DIM)
  inspect_number(Rect2(329,y,188,42),soldier_name(u),["驻地   "+base,"生命  %d / %d"%[u.hp,u.maxhp],"攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"服役经验 %d"%u.xp])
  for i in 4:
   if i==3 and u.job!=1:
    txt("—",894,y+20,14,DIM,1)
    continue
   var k=[0,2,1,3][i]
   var it=u.gear[k]
   button("slot_%d_%d"%[u.uid,k],ITEMS[it] if it>=0 else "＋",525+i*106,y,101,41,u.uid==equip_id and gear_slot==k,false,15)
   if it>=0 and Rect2(525+i*106,y,101,41).has_point(mouse):mouse_tip=INFO[it]
 var lv=current.get("level",1)
 var exp_text="满级" if lv==8 else "%d/%d"%[current.xp,lv*15]
 card(329,420,620,34,"paper_soft")
 txt("生命 %d/%d    攻击 %d    防御 %d    精通 %d    经验 %s"%[current.hp,current.maxhp,battle.army_damage(current),wild.defense(current),battle.mastery(current),exp_text],340,437,14,JADE)
 inspect_number(Rect2(329,420,620,34),soldier_name(current),["护盾 %d    士气 %d    补给 %d"%[current.shield,current.morale,current.food],"等级 %d    经验 %s"%[lv,exp_text]])
 if gear_slot==-1:
  txt("点击槽位更换装备。正规军需回到本国城内解散。",332,501,14,DIM)
  if current.f==s.who:button("dismiss_one","解散该单位",795,481,151,40)
  return
 var items=options_for(current,gear_slot)
 txt("背包    /    "+["武器","防具","坐骑","弓箭"][gear_slot]+"     ·     替换时原装备自动归还",332,471,13,GOLD)
 for i in items.size():
  var it=items[i]
  button("put_"+str(it),ITEMS[it]+" ×"+str(s.bag[it]),329+i*131,494,125,40,s.bag[it]>0,false,14)
  inspect_number(Rect2(329+i*131,494,125,40),ITEMS[it],[INFO[it]])
 button("put_-1","卸下",870,494,78,40)

func reactions_page():
 heading("元素反应    /    战斗手册")
 header_btn("tab4","返回手册",760,136)
 txt("附着持续 20 秒。每段伤害为倍率 × 触发者精通 ×（1 + 个人反应加成）。",329,169,14,JADE)
 var rows=[
 ["草 + 火","燃烧","1.2 倍，连续灼烧 3 次"],
 ["草 + 水","绽放","3 倍，草种子 3 秒后爆炸"],
 ["草 + 雷","激化","1.1 倍，2 格内敌人受伤 2 次"],
 ["水 + 雷","感电","1.2 倍 × 3 次，传至 2 格内附水敌人"],
 ["火 + 雷","超载","2 倍范围爆炸"],
 ["冰 + 雷","超导","1.5 倍，传至 2 格内附冰敌人"],
 ["水 + 冰","冻结","持续附冰 5 秒，解冻碎冰 2 倍"],
 ["水 + 火","蒸发","2 倍单体伤害"],
 ["火 + 冰","熔化","2 倍单体伤害"],
 ["岩 + 雷水火冰","结晶","精通 × 2 护盾，持续 20 秒，间隔 10 秒"],
 ["风 + 雷水火冰","扩散","1.5 倍，向 2 格内扩散另一元素"]]
 for j in rows.size():
  var x=329+int(j/6)*315
  var y=195+(j%6)*57
  card(x,y,306,52,"paper_card")
  txt(rows[j][0],x+12,y+15,13,DIM)
  pill(rows[j][1],x+294,y+15,GOLD,12,2)
  txt(rows[j][2],x+12,y+37,13,PAPER)
 card(644,480,306,52,"paper_soft")
 txt("碎冰后 12 秒内再冻结减速 50%，伤害 1.1 倍。",656,506,13,JADE)

func charter_page():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   组建拓城队")
 header_btn("municipal","市政首页",760,136)
 card(329,156,621,142,"paper_card")
 piece(1,Vector2(424,284),2.7)
 txt("迁出 32 人",540,188,22,GOLD,0,true)
 txt("原城留守 %d 人   ·   至少保留 8 人"%maxi(0,c.pop-32),540,226,15)
 txt("已有 %d 城  /  上限 8    ·    同时仅能派出一支拓城队"%homes(s.who).size(),540,262,14,DIM)
 for j in 4:
  var x=329+j*157
  card(x,312,149,78,"paper_card")
  sigil(j,x+24,334,24)
  txt(GOODS[j],x+44,334,13,DIM)
  inspect_number(Rect2(x,312,149,78),GOODS[j]+"  ·  拓城队",["国库 %d    携带 %d"%[me.r[j],towns.CARGO[j]],"派出后余量 %d"%int(me.r[j]-towns.CARGO[j])])
  txt("%d  /  %d"%[me.r[j],towns.CARGO[j]],x+14,368,19,JADE if me.r[j]>=towns.CARGO[j] else RED)
 card(329,404,621,50,"paper_soft")
 txt("新城仅有市政厅。悬停查看选址条件（距普通城≥600，距首都≥700，距己城≤2350）。",344,429,14,DIM)
 inspect_number(Rect2(329,404,621,50),"开拓条件",["距普通城至少 600，距首都至少 700。","距己方城市至多 2350。"])
 txt("携带 4 天口粮，先建农场与住宅",333,501,15,JADE)
 if homes(s.who).size()>=8:
  txt("已达建城上限",783,502,16,GOLD,1)
  return
 button("embark","派出拓城队" if towns.convoy(s.who)==null else "已有队伍在外",614,480,334,48,false,true,16)

func site_view():
 var c=s.cities[city]
 var p=world(mouse)
 var err=site_error(c,p)
 var scale_=clampf(zoom*1.09,.4,3.54)
 var tint=Color(.12,.55,2.7,.83)
 var tex=small if plot_kind==2 else tiles
 var size_=48 if plot_kind==2 else 64
 var z=scale_*(1.16 if plot_kind==2 else .87)
 var corner=Vector2(24,42) if plot_kind==2 else Vector2(32,54)
 draw_texture_rect_region(tex,Rect2(mouse-corner*z,Vector2.ONE*size_*z),Rect2(plot_kind*size_,0,size_,size_),tint)
 draw_circle(mouse,27*zoom,Color("2784ff42"))
 ring(mouse,27*zoom,Color("99e5ff") if err=="" else RED)
 var label=towns.land_name(towns.soil(p),p)+towns.bonus(plot_kind,towns.soil(p)) if err=="" else err
 tag(label,mouse+Vector2(0,25),JADE if err=="" else RED,15)
 panel(314,621,652,73)
 txt(CAPS[city]+"    /    "+BUILD[plot_kind]+"      ·      "+str(expense(plot_kind)[2])+" 木材",640,643,18,GOLD,1)
 txt(flash if show_for>0 else "WASD 移动视角    ·    左键确认    ·    右键或 Esc 取消    ·    滚轮缩放",640,674,15,RED if show_for>0 else PAPER,1)

func tasks_view():
 var c=s.cities[city]
 heading(CAPS[city]+"  /  施工进度")
 header_btn("backworks","返回",790,106)
 card(328,152,622,34,"paper_soft")
 sigil(4,348,169,24)
 txt("日生产力 %.1f"%industry.power(c),370,169,15,JADE)
 production_tip(c,Rect2(328,152,185,34))
 txt("施工 %d / %d     训练独立进行"%[work_used(c),capacity(c)],938,169,14,DIM,2)
 if c.works.is_empty():
  card(360,262,560,100,"paper_card")
  txt("暂无施工和训练任务",640,312,17,DIM,1)
 for j in 7:
  var index=works_page*7+j
  if index>=c.works.size():break
  var w=c.works[index]
  var y=194+j*42
  var id=str(index)
  card(329,y,620,38,"item")
  txt(towns.name(w.kind),340,y+19,14,PAPER)
  var frac=clampf(1-w.time/w.total,0,1)
  txt("%d%%"%floori(frac*100),485,y+15,13,GOLD,1)
  bar(442,y+27,86,4,frac,JADE)
  inspect_number(Rect2(330,y,310,38),towns.name(w.kind),["剩余 %.1f / %.1f"%[w.time,w.total],"时间按当前速度估算，优先工程分得 75% 产能。"])
  var eta=industry.eta(c,w)
  txt("已暂停" if w.get("paused",false) else ("等待" if w.hold else (clockstr(eta) if eta>0 else "停工")),585,y+19,13,JADE,1)
  button("v:rush:"+id,"优先",649,y+3,91,32,w.get("urgent",false),false,13)
  button("v:pause:"+id,"继续" if w.get("paused",false) else "暂停",748,y+3,91,32,false,false,13)
  button("v:cancel:"+id,"取消",847,y+3,94,32,false,false,13)
 txt("优先工程分得 75% 产能，取消退还未完成部分。",331,519,13,DIM)
 if works_page>0:button("workprev","上一页",737,500,98,36)
 if (works_page+1)*7<c.works.size():button("worknext","下一页",846,500,98,36)

func soil_tip():
 if not soil_view or tab>=0 or mouse.y<62 or mouse.y>(720 if observing else 610) or MINI.has_point(mouse):return
 var p=world(mouse)
 if not Rect2(Vector2.ZERO,SIZE).has_point(p):return
 if not sight.known(p):
  mouse_tip="未知区域 · 派遣本国单位探索"
  return
 var t=terrain(p)
 var k=towns.soil(p)
 var msg=""
 if t==6:msg="山脉 · 禁止通行"
 elif t==1:msg="水域 · 乘船通过"
 elif t==8:msg="桥梁 · 步行通行并享受道路加速；驻守单位防御 +25%（隘口死守）"
 elif t==4:msg="河流（浅水/河畔）· 每 3 秒自动附着 4 秒水元素（潮湿）"
 else:
  msg=towns.land_name(k,p)+" · "+SUIT[k]
  if t==2:msg+="    |    雪原：冰系反应（冻结/超导/熔化）+15%"
  elif t==3:msg+="    |    沙漠：火系反应（蒸发/超载/燃烧）+15%"
  if shallow_water(p):msg+="    |    近海：每 3 秒附着水元素（潮湿）"
 if zoom<.62:msg+="    放大查看格网"
 if mouse_tip=="":mouse_tip=msg

func known_ruins():
 var ids=[]
 for z in s.expedition:
  if z.seen:ids.append(z.i)
 return ids

func music_country():
 if tab==6:return -1
 var size_=Vector2(1280,548)/zoom
 return regions.country(Rect2(cam-size_*.5,size_))

func add_connection(c):
 var others=homes(c.f).filter(func(x):return x.idx!=c.idx)
 if others.is_empty():return
 var src=closest(c.p,others).p
 var path=Array(roads.route(src,c.p))
 path.push_front(src)
 path.append(c.p)
 var deck=[]
 for i in range(1,path.size()):
  var a=path[i-1]
  var b=path[i]
  if not roads.clear(a,b,true):return
  var n=maxi(1,ceili(a.distance_to(b)/18))
  for j in n:
   var p=a.lerp(b,float(j)/n)
   var q=a.lerp(b,float(j+1)/n)
   if terrain(p)==4 or terrain(q)==4:deck.append([p,q])
 if not s.has("links"):s.links=[];s.bridges=[]
 s.links.append(path.map(func(p):return [p.x,p.y]))
 s.bridges.append_array(deck)
 roads.build_trade(atlas.lines+s.links)
 index_decks()
 road_cache()

func treasury_view():
 var b=trade.ledger(s.who)
 heading("国家财政    /    "+NAMES[s.who])
 if finance_from==8:header_btn("municipal","返回市政厅",752,144)
 else:header_btn("trade_list","商路总览",752,144)
 var net=b.net+b.trade
 for i in 3:
  var x=328+i*210
  var rect=Rect2(x,158,200,74)
  card(x,158,200,74,"paper_card_hover" if rect.has_point(mouse) else "paper_card")
  txt(["国库余额","每日固定结余","预计七日后"][i],x+15,178,13,DIM)
  var num=[me.r[0],b.net,maxf(0,me.r[0]+7*net)][i]
  txt(("%+.1f" if i==1 else "%.1f")%num,x+15,210,22,RED if num<0 else (JADE if i==1 else GOLD))
  if i==0:resource_tip(0,rect)
  if i==1:inspect_number(rect,"每日固定结余",["固定收入 %.1f"%(b.tax+b.capital+b.market),"固定开支 %.1f"%(b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors),"不计商路回款和一次性消费。"])
  if i==2:inspect_number(rect,"七日后估算",["固定结余 %+.1f"%b.net,"近七日商路日均 %+.1f"%b.trade,"未扣除建设等一次性支出。"])
 var income=b.tax+b.capital+b.market
 var spent=b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors
 for j in 3:
  var y=248+j*48
  var r=Rect2(328,y,622,42)
  card(328,y,622,42,"item_hover" if r.has_point(mouse) else "item")
  sigil([14,12,13][j],356,y+21,28)
  var label=["每日固定收入","商路日均回款","每日固定支出"][j]
  txt(label,390,y+21,16)
  txt("%+.1f 金"%[income,b.trade,-spent][j],932,y+21,17,JADE if j<2 else RED,2)
  var rows=[["人口税收 +%.1f"%b.tax,"首都 +%.1f    市场 +%.1f"%[b.capital,b.market]],["近七日贸易回款的日均值。","结算时以商队实际返程为准。"],["正规军 −%.1f    雇佣兵 −%.1f"%[b.army,b.merc],"兵营、城墙和研究所 −%.1f"%b.buildings,"商人 −%.1f    学者 −%.1f"%[b.merchants,b.scholars],"总督 −%.1f"%b.governors]][j]
  inspect_number(r,label,rows)
 txt("连续欠薪 %d 天，请削减开支。"%me.arrears if me.arrears else "悬停查看收支明细",330,414,14,RED if me.arrears else DIM)
 tax_row(444)
 txt("全国税率    ·    "+TAX[me.tax],330,524,14,DIM)
 if finance_from==8:button("trade_list","商路总览",803,510,146,36)

func routes_summary():
 heading("商路总览")
 header_btn("finance_back","返回财政",754,142)
 var cs=homes(s.who)
 txt("出发城市",336,174,13,DIM)
 txt("商人去向",500,174,13,DIM)
 txt("往返次数",740,174,13,DIM,1)
 txt("累计收入",930,174,13,DIM,2)
 route_page=clampi(route_page,0,maxi(0,(cs.size()-1)/7))
 for i in 7:
  var n=route_page*7+i
  if n>=cs.size():break
  var c=cs[n]
  var u=trade.merchant(c)
  var y=194+i*42
  card(328,y,622,36,"item" if i%2==0 else "paper_soft")
  txt(CAPS[c.idx],338,y+18,15)
  txt(route_status(u),500,y+18,14,JADE if u!=null else DIM)
  if u!=null:
   txt(u.trips,740,y+18,14,PAPER,1)
   txt("%d 金"%u.earned,930,y+18,14,GOLD,2)
 txt("在本城市政市场招募商人、指派目的地或召回。",331,520,13,DIM)
 if route_page>0:button("route_prev","上一页",752,502,90)
 if 7*(route_page+1)<cs.size():button("route_next","下一页",852,502,90)

func route_status(u):
 if u==null:return "待招募"
 if u.returning_trade:return "召回途中"
 if u.target<0:return "城内待命"
 return ("返程 · " if u.back else "前往 · ")+CAPS[u.target]

func route_choices(c):
 var list=s.cities.filter(func(d):return d.idx!=c.idx and d.f<8 and d.hp>0 and known_city(d))
 list.sort_custom(func(a,b):return (a.f==c.f) if (a.f==c.f)!=(b.f==c.f) else c.p.distance_squared_to(a.p)<c.p.distance_squared_to(b.p))
 return list

func routes_panel(c):
 var u=trade.merchant(c)
 var income=trade.revenue(c)
 card(328,204,622,68,"paper_card")
 txt(CAPS[c.idx]+"   ·   一级集市",342,226,16,GOLD)
 txt("每日收入 %.1f 金     商人 %d / 1"%[income[2],int(u!=null)],342,254,14)
 pill(route_status(u),616,226,JADE if u!=null else DIM,12,0)
 inspect_number(Rect2(328,204,622,68),"市政市场",["商人每日维护 1 金、1 粮。","市场收入受人口及满意度影响。"])
 if u==null:button("merchant_new","招募 · 30 金 1 人",780,217,156,42,false,true,14)
 elif u.target>=0 and not u.returning_trade:button("merchant_home","召回商人",794,217,140,42)
 elif u.target<0:button("merchant_retire","转回平民",794,217,140,42)
 if u!=null and (u.target>=0 or u.back):
  var d=s.cities[u.target] if u.target>=0 else c
  card(328,284,622,204,"paper_soft")
  txt("已完成 %d 趟       累计回款 %d 金       生命 %d / %d"%[u.trips,u.earned,u.hp,u.maxhp],344,316,16,PAPER)
  if d!=c:
   var quote=trade.quote(c,d)
   txt("预计往返 %.1f 天     本趟 %d 金"%[quote.seconds/DAY,u.claim if u.returning_trade else u.price],344,358,16,GOLD)
   inspect_number(Rect2(340,338,596,40),"本趟商路",["距离系数 ×%.2f"%quote.rate,"扣薪日均 %+.1f 金"%(u.price*DAY/maxf(quote.seconds,.1)-1) if not u.returning_trade else "正在召回"])
  txt("随车粮食 %.1f     ·     安全返城后结算"%u.shipment,344,400,15,JADE)
  txt("国内往返自动调粮，按路程、两地口粮与在途存粮决定数量。",344,446,14,DIM)
  button("find_merchant","查看位置",330,500,160,39)
  return
 var options=route_choices(c)
 route_page=clampi(route_page,0,maxi(0,(options.size()-1)/4))
 for i in 4:
  var n=route_page*4+i
  if n>=options.size():break
  var d=options[n]
  var q=trade.quote(c,d)
  var y=286+49*i
  var r=Rect2(328,y,622,43)
  card(328,y,622,43,"item_hover" if r.has_point(mouse) else "item")
  txt(CAPS[d.idx],340,y+21,15,PAPER)
  txt(NAMES[d.f]+" · "+q.relation,459,y+21,13,DIM)
  txt("%.1f 天"%(q.seconds/DAY),587,y+21,14)
  txt("%+.1f 金 / 日"%(q.amount*DAY/maxf(q.seconds,.1)-1),782,y+21,14,JADE,2)
  inspect_number(Rect2(328,y,475,43),CAPS[d.idx]+"  ·  "+q.relation,["往返 %.1f 天    回款 %d 金"%[q.seconds/DAY,q.amount],"距离系数 ×%.2f"%q.rate,"日均收益已扣工资，不含招募费。"])
  if not trade.valid(c,d):pill("交战中",882,y+21,RED,12,1)
  elif u==null:txt("招募后指派",882,y+21,13,DIM,1)
  else:button("route_to_"+str(d.idx),"开通商路",809,y+4,132,35,false,false,14)
 if options.is_empty():txt("暂无已知城市可供通商",338,351,16,DIM)
 txt("国内自动调粮。悬停查看单趟收益。",330,516,13,DIM)
 if route_page>0:button("route_prev","上一页",752,502,90)
 if 4*(route_page+1)<options.size():button("route_next","下一页",852,502,90)

func orders_panel(c):
 for i in 7:button("nation"+str(i),NAMES[i],329+i*90,206,82,34,i==nation)
 if nation==s.who or homes(nation).is_empty() or enemy(nation,s.who):
  card(328,260,622,120,"paper_soft")
  txt("请选择仍然独立且未交战的其他国家。",640,320,16,DIM,1)
  return
 card(328,254,622,46,"paper_soft")
 txt("交易数量",342,277,14,DIM)
 for j in 3:
  var count=[10,20,50][j]
  button("qty_"+str(count),str(count),424+j*71,260,64,34,count==trade_quantity)
 txt("每种资源按所选数量报价",936,277,13,DIM,2)
 for j in range(1,4):
  var y=312+(j-1)*56
  card(328,y,622,48,"item")
  sigil(j,352,y+24,24)
  txt("%s   %.1f"%[GOODS[j],me.r[j]],374,y+24,15)
  button("export_"+str(j),"卖出   +%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,false),516,y+5,201,38)
  button("import_"+str(j),"买入   −%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,true),735,y+5,206,38)
 txt("委托货车单次往返，不占商人名额。货物或货款先扣，返程后入库。",330,498,13,DIM)
 txt("成交时对方支付或交货。商队遭截击将丢失所载财物。",330,524,13,GOLD)

func dismissal_panel():
 heading("解散部队")
 var count=0
 var hires=0
 var blocked=0
 for id_ in dismiss_ids:
  var u=by_id.get(id_)
  if u==null or u.hp<=0 or u.f!=s.who:continue
  if u.get("mercenary",false):hires+=1
  elif trade.dismissal_city(u)!=null:count+=1
  else:blocked+=1
 card(328,172,622,248,"paper_card")
 txt("回城正规军  %d 人       雇佣兵  %d 人"%[count,hires],348,210,20,GOLD,0,true)
 txt("解散后，正规军转为所在城市的居民，雇佣兵离队且不退金币。",348,266,15)
 txt("装备退回背包，日军饷减少 %d 金，日口粮净减 %d 粮。"%[count*3+hires*6,2*count+3*hires],348,310,15,JADE)
 if blocked:txt("%d 名正规军还在城外，本次保留。"%blocked,348,360,15,RED)
 button("close","取消",330,480,288,44)
 if count+hires>0:button("dismiss_yes","确认解散 %d 人"%(count+hires),646,480,292,44,false,true)

func side_menu():
 var y=236 if stats else 200
 if not drawer:
  button("v:bar","政务  ›",10,y,78,35,false,false,14)
  return
 panel(14,y,117,208)
 draw_rect(Rect2(17,y+10,3,188),Color("ffce78aa"))
 button("v:bar","政务    ‹",23,y+7,101,31,true)
 for j in 4:
  button(["v:build","v:foreign","v:science","v:talents"][j],"      "+["建  造","外  交","科  研","人才"][j],23,y+44+j*40,101,35)
  sigil(8+j,44,y+61+j*40,24)

func city_desk():
 var cities=homes(s.who)
 heading(("城市建设" if tab==23 else "科研与学者")+"    /    选择城市")
 txt("城市与发展方向",343,171,14,GOLD)
 for j in 4:txt(["人口","日生产力","功能用地","等待与在建"][j],[620,705,800,902][j],171,14,GOLD,1)
 for j in 7:
  var index=j+desk_page*7
  if index>=cities.size():break
  var c=cities[index]
  var y=192+43*j
  var r=Rect2(329,y,620,38)
  hot.append([r,"v:visit:"+str(c.idx)])
  card(329,y,620,38,"item_hover" if r.has_point(mouse) else "item")
  draw_rect(Rect2(332,y+7,3,24),colour(c.f))
  txt(CAPS[c.idx],346,y+19,15,colour(c.f))
  var title=industry.title(c)
  txt(title if title!="" else industry.MODES[c.focus],483,y+19,14,JADE)
  txt(str(c.pop),620,y+19,14,PAPER,1)
  sigil(4,685,y+19,22)
  txt("%.1f"%industry.power(c),723,y+19,14,GOLD,1)
  production_tip(c,Rect2(660,y,92,38))
  inspect_number(Rect2(588,y,70,38),"人口 %d / %d"%[c.pop,c.cap],["上日增长 %d 人"%c.newborn,"待业 %d 人"%idle(c)])
  inspect_number(Rect2(755,y,92,38),"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
  txt("%d / %d"%[industry.used(c),industry.limit(c)],800,y+19,14,PAPER,1)
  txt("%d  ›"%c.works.size(),912,y+19,14,JADE,1)
 if cities.is_empty():
  card(360,248,560,176,"paper_card")
  txt("尚未建国。可前往友邦城市的市政厅「资助学者」。",640,286,16,DIM,1)
  txt("降临者：前往星渡城，靠近市政厅按 F 和平接管（80 金 30 粮）。",640,318,14,JADE,1)
  button("capital","前往星渡城接管（80 金 30 粮）",500,352,280,44,false,true,15)
 txt("点击城市可远程办理。按 C 返回角色。",333,521,14,DIM)
 if desk_page>0:button("v:prev","上一页",743,503,93)
 if (desk_page+1)*7<cities.size():button("v:next","下一页",847,503,93)

func specialization():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   城市发展")
 header_btn("v:back","返回建设",780,116)
 var label=industry.title(c)
 var days=ceili((c.change_at-s.t)/DAY)
 txt(("发展方向可每 10 天调整一次" if days<=0 else "%d 天后可调整发展方向"%days),336,168,14,DIM)
 pill(label if label!="" else "发展中",944,168,GOLD,12,2)
 for j in 5:
  var y=190+j*41
  card(329,y,621,36,"paper_card_sel" if j==c.focus else "item")
  button("v:mode:"+str(j),industry.MODES[j],335,y+3,110,30,j==c.focus,false,14)
  txt(["平衡各项产出","增加粮食，促进人口增长","加快建设，增加木材与矿石","加快征兵与城防修复","提升市场收入与商路收益"][j],462,y+18,14,JADE if j==c.focus else PAPER)
  inspect_number(Rect2(329,y,621,36),industry.MODES[j]+"方向",[industry.DESC[j]])
 card(329,404,304,84,"paper_card")
 sigil(4,366,446,40)
 txt("日生产力",402,430,13,DIM)
 txt("%.1f"%industry.power(c),402,458,21,JADE)
 production_tip(c,Rect2(329,404,304,84))
 card(646,404,304,84,"paper_card")
 sigil(14,683,446,40)
 txt("功能用地",719,430,13,DIM)
 txt("%d / %d"%[industry.used(c),industry.limit(c)],719,458,21,GOLD)
 inspect_number(Rect2(646,404,304,84),"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
 button("v:details","查看加成与拆除建筑  ›",329,502,621,38,false,true)

func buildings_desk():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   产业与用地")
 header_btn("v:focus","返回发展",780,116)
 var captions=["2 / 3 座增产 10% / 25%，3 座人口增长 +15%","伐木与冶矿共 3 至 6 座，木矿增产 10% 至 40%","工业共 5 / 6 座，生产力再加 10% / 15%","2 座士气 +5，3 / 4 座攻击 +3 / +5，5 座生命 +20","3 座可获科研中心称号，研究规则沿用原版"]
 for j in 5:
  var k=industry.TYPES[j]
  var y=160+j*59
  var r=Rect2(329,y,621,51)
  card(329,y,621,51,"item_hover" if r.has_point(mouse) else "item")
  txt(BUILD[k]+" ×"+str(c.build[k]),344,y+25,15,GOLD)
  txt(["粮食与人口","工业产出","工业生产力","士兵训练","科研中心"][j],466,y+25,14,PAPER)
  if k==2:sigil(4,444,y+25,22)
  inspect_number(Rect2(329,y,526,51),BUILD[k]+"  ·  规模加成",[captions[j]])
  if c.build[k]>0:button("v:drop:"+str(k),"拆除",868,y+8,70,35)
 if teardown>=0:
  card(329,472,621,56,"paper_card")
  txt("确认拆除一座"+BUILD[teardown]+"？返还一半木材和矿石。",344,500,15,GOLD)
  button("v:undo","保留",745,483,88,34)
  button("v:remove","确定",843,483,96,34,false,true)
 else:
  txt("先完成或取消同类工程，再拆除一座。驻军需有足够名额。",333,488,14,DIM)
  txt("农业、工业、军事方向分别配合 3 座农场、4 座工厂或 3 座兵营获得称号。",333,520,13,JADE)

func foreign_desk():
 diplomacy()

func lesson_box():
 var t=wild.TIPS[s.dialogs.front()]
 box(0,0,1280,720,Color("041323ad"))
 panel(349,181,582,352)
 pill("荒野见闻 · 时间暂停",640,218,JADE,13,1)
 txt(t[0],640,264,28,GOLD,1,true)
 card(382,298,516,122,"paper_soft")
 var l1=wrap_px(t[1],484,16)
 for i in mini(2,l1.size()):txt(l1[i],640,326+i*22,16,PAPER,1)
 var l2=wrap_px(t[2],484,14)
 for i in mini(2,l2.size()):txt(l2[i],640,378+i*20,14,DIM,1)
 button("ack","确  认",522,448,236,46,false,true,17)

func lessons():
 heading("旅途手册    /    "+str(s.lessons.size())+" 条见闻")
 lesson_index=clampi(lesson_index,0,maxi(0,s.lessons.size()-1))
 var max_vis=10
 var start_i=clampi(lesson_index-4,0,maxi(0,s.lessons.size()-max_vis))
 for row in mini(max_vis,s.lessons.size()-start_i):
  var j=start_i+row
  button("review_"+str(j),wild.TIPS[s.lessons[j]][0],328,154+row*37,172,33,j==lesson_index,false,14)
 if s.lessons.size()>max_vis:
  txt("%d / %d"%[lesson_index+1,s.lessons.size()],414,536,12,DIM,1)
 card(512,154,438,390,"paper_card")
 var key=s.lessons[lesson_index]
 var t=wild.TIPS[key]
 match key:
  "ruin":tile(10,Vector2(732,262),1.55)
  "camp","nest":tile(11,Vector2(732,262),1.55)
  "nail","evidence":actor_icon(2,4,Vector2(732,258),2.3)
  "abyss":abyss_art(Vector2(732,262),1.05)
  "founded":actor_icon(mini(s.who,7),0,Vector2(732,258),1.65)
  "built":tile(0,Vector2(732,258),1.55)
  "research","scholar":draw_enemy_sprite(10,Vector2(732,272),86.0)
  "talent":draw_hero_bust(s.who,Vector2(732,226),42)
  "diplomacy":sigil(9,732,226,64)
  _:
   var icon={"start":12,"box":11,"cave":3,"bear":0,"machine":4,"pillar":8,"spirit":10}.get(key,12)
   sprite91(icon,Vector2(732,226),100)
 txt(t[0],732,302,22,GOLD,1,true)
 card(526,326,410,144,"paper_soft")
 var r1=wrap_px(t[1],384,15)
 for k in mini(3,r1.size()):txt(r1[k],540,350+k*21,15,PAPER)
 var r2=wrap_px(t[2],384,14)
 for k in mini(3,r2.size()):txt(r2[k],540,418+k*20,14,DIM)
 if not observing:button("guide","追踪主线目标",564,486,336,40,false,true)
 else:button("close","返回观察",564,486,336,40)

func codex_load_cf():
 var cf=ConfigFile.new()
 cf.load(CODEX_PATH)
 return cf

func codex_unlocked(name):
 var cf=codex_load_cf()
 return bool(cf.get_value("endings",name,false))

func codex_count():
 var cf=codex_load_cf()
 var n=0
 for e in ENDINGS:
  if bool(cf.get_value("endings",e,false)):n+=1
 return n

func ending_grade():
 var score=0
 if int(s.get("reactions",0))>=12:score+=1
 if int(s.get("bosses_killed",0))>=4:score+=1
 if int(s.get("nests",0))>=1:score+=1
 if s.n.slice(0,7).filter(func(a):return a.ally).size()>=2:score+=1
 if s.evidence>=2:score+=1
 if score>=5:return "S"
 if score>=3:return "A"
 if score>=1:return "B"
 return "C"

func ending_comment():
 match s.won:
  "古龙复权 · 无神之世":return "神座崩解，古龙大权重归大地。不再有神被钉上高天，提瓦特由人自己守望。"
  "冬之黎明 · 铁血弑神":return "七枚神之心尽归一人之手，至冬的铁血最终刺穿了虚假之天。"
  "七国同心":return "七国旗帜并肩而立，提瓦特的黎明由所有人共同守候。"
  "文明联盟":return "松散的盟约凝成了真正的文明共同体，历史翻开了新页。"
  "无冕之王":return "没有一寸领土的旅者，却赢得了整个提瓦特的敬意。"
  "唯一帝国":return "七国尽归麾下，新的秩序将由你一人书写。"
  "孤星破晓":return "长夜将尽，孤星划破天际，残存的文明仍在呼吸。"
  "最后的文明":return "废墟之上只剩最后的灯火，但火种未曾熄灭。"
  "惨胜":return "胜利的代价沉重得令人窒息，可文明终究延续了下来。"
  "天理的代行者":return "你以代行者之名肃清了反抗者，天理的秩序得以延续。"
  "文明终焉":return "文明在重启的轮回里归于沉寂，只余史书上的残页。"
 return "纪元落幕。"

func ending_view():
 heading("终局结算   /   "+s.won)
 card(329,160,300,110,"paper_card")
 txt("结局称号",344,180,12,GOLD)
 txt(str(s.won),344,214,24,PAPER,0,true)
 var gr=ending_grade()
 pill("评级 "+gr,544,202,RED if gr=="S" else GOLD,14,1)
 txt("已解锁结局 %d / %d"%[codex_count(),ENDINGS.size()],344,248,12,DIM)
 card(642,160,305,110,"paper_soft")
 var cl=wrap_px(ending_comment(),278,14)
 for i in mini(4,cl.size()):txt(cl[i],658,186+i*23,14,PAPER)
 var pop_peak=maxi(int(s.get("pop_peak",0)),s.cities.reduce(func(v,c):return v+(c.pop if c.f<8 else 0),0))
 var maxlv=1
 for u in s.units:
  if u.kind=="army" and u.f==s.who:maxlv=maxi(maxlv,int(u.get("level",1)))
 var allies=s.n.slice(0,7).filter(func(a):return a.ally).size()
 var stats=[["耗时天数",str(int(s.t/DAY)+1)+" 天"],["总人口峰值",str(pop_peak)],["元素反应次数",str(int(s.reactions))],["清剿巢穴数",str(int(s.get("nests",0)))],["击破执政数",str(int(s.get("bosses_killed",0)))],["文明联合国家",str(allies)+" 国"],["最高功勋等级","Lv."+str(maxlv)],["重启证据",str(s.evidence)+" / 2"],["化解危机国家",str(crises.resolved_count())+" / 6"],["神之心（己方 / 联盟）","%d / %d"%[story.count_player(),story.count_alliance()]],["古龙印记",str(story.dragon_count())+" / 7"],["完成悬赏",str(int(s.get("bounty_done",0)))+" 次"]]
 for i in stats.size():
  var sx=329+(i%4)*156
  var sy=280+floori(i/4.0)*58
  card(sx,sy,149,52,"paper_soft")
  txt(stats[i][0],sx+10,sy+16,11,DIM)
  txt(stats[i][1],sx+10,sy+38,15,JADE)
 button("ending_history","查看世界纪事",329,470,210,42,false,false,14)
 button("go_new_era","开启新纪元",554,470,210,42,false,true,14)
 button("menu","返回标题",779,470,168,42,false,false,14)
 if bool(s.get("endless",false)) and s.won!="":
  button("endless_continue","继续游玩 · 无尽模式",478,514,324,36,false,true,14)
 else:
  txt("结局已记录至 user://codex.cfg · 可在标题页「结局图鉴」查看全部结局",640,529,12,DIM,1)

func codex_view():
 heading("结局图鉴   %d / %d"%[codex_count(),ENDINGS.size()])
 var descs={"七国同心":"七国联合并击败天理","文明联盟":"击败天理且至少有盟国","无冕之王":"降临者无领地击败天理","唯一帝国":"七国首都尽归己手","孤星破晓":"击败天理但盟友凋零","最后的文明":"击败天理仅余最后文明","惨胜":"击败天理但伤亡惨重","天理的代行者":"接受敕令，肃清诸国","文明终焉":"主角倒下或城市尽失","古龙复权 · 无神之世":"归还 ≥2 枚古龙大权并击败天理","冬之黎明 · 铁血弑神":"独持 ≥5 枚神之心并击败天理"}
 for i in ENDINGS.size():
  var nm=ENDINGS[i]
  var un=codex_unlocked(nm)
  var bx=329+(i%2)*314
  var by=154+floori(i/2.0)*54
  draw_style_box(ui["paper_card"] if un else ui["paper_soft"],Rect2(bx,by,304,48))
  pill("已解锁" if un else "未解锁",bx+12,by+24,JADE if un else DIM,12,0)
  txt(nm,bx+86,by+20,14,GOLD if un else DIM)
  txt(str(descs.get(nm,"")),bx+86,by+37,11,PAPER if un else DIM)
 box(329,486,620,1,RIM)
 button("codex_close","返回标题",493,497,294,34,false,true,14)

# ============================ 里程碑 1：世界局势面板 & 至冬购心弹窗 ============================
func story_offer_panel():
 var o=s.get("story_offer",{})
 var i=int(o.get("gnosis",-1))
 var price=int(o.get("price",400))
 var ele=story.ELE_NAMES[i] if i>=0 and i<7 else "?"
 var nat=NAMES[i] if i>=0 and i<7 else "?"
 heading("至冬使团 · 购心之约")
 card(340,164,600,70,"paper_soft")
 txt("「冰之女皇愿以重金收购 %s之神之心。一纸契约，是换取军费，还是留给终局？」"%ele,640,192,16,PAPER,1)
 txt("出价 %d 金    ·    %s之神之心（%s）"%[price,ele,nat],640,218,13,DIM,1)
 card(340,252,600,84,"paper_card")
 txt("出售神之心",358,274,16,GOLD)
 txt("立即获得 %d 金；此心归至冬。联盟神心 -1、己方可集神心 -1。"%price,358,298,13,PAPER)
 button("so0","出售  +%d 金"%price,812,272,112,40,false,false,13)
 card(340,350,600,84,"paper_soft")
 txt("拒绝出售",358,372,16,GOLD)
 txt("保留神之心；国际威胁 +2，至冬好感 -6。可留作联盟共享或归还古龙。",358,396,13,PAPER)
 button("so1","拒绝",812,370,112,40,false,true,13)
 txt("按 1 出售 / 2 拒绝；抉择期间时间暂停。",640,466,12,DIM,1)
 txt("当前：联盟神心 %d/7 · 己方神心 %d/7 · 古龙印记 %d/7"%[story.count_alliance(),story.count_player(),story.dragon_count()],640,492,12,JADE,1)

func world_panel():
 heading("世界局势")
 header_btn("world_tab0","神心与深渊",636,126,world_page==0,false,13)
 header_btn("world_tab1","七国危机",766,122,world_page>=1,false,13)
 paper_mode=true
 if world_page==2:
  crisis_detail_body()
  return
 if world_page==1:
  crisis_list_body()
  return
 # ---- 左列：深渊侵蚀度 ----
 var ab=story.abyss()
 var tier=story.abyss_tier()
 var open=story.open_abyss_dens()
 var cleared=story.abyss_cleared()
 var seals=mini(3,int(s.get("seals",0)))
 var dg=story.dragon_count()
 var pressure=float(s.get("abyss_pressure",0.0))
 txt("深渊侵蚀度",336,166,16,GOLD,0,true)
 txt("%d%%"%roundi(ab),336,190,30,RED if tier>=1 else JADE,0,true)
 pill(story.abyss_tier_name(),434,200,RED if tier>=2 else (GOLD if tier==1 else JADE),12,0)
 bar(336,230,286,8,ab/100.0,RED if tier>=1 else JADE)
 var dlt=story.abyss_delta()
 txt("每日变化  %+.2f%%/日"%dlt,336,256,13,GOLD if dlt<=0.0 else PAPER)
 txt("来源：深渊传送门 %d 座 +%.2f%% · 危机压力 +%.2f%%"%[open,0.06*open,pressure],336,276,12,DIM)
 txt("稳固：已清传送门 %d 座 -%.2f%% · 天钉 %d/3 -%.2f%%"%[cleared,0.05*cleared,seals,0.08*seals],336,292,12,DIM)
 txt("　　　古龙印记 %d 枚 -%.2f%%"%[dg,0.03*dg],336,308,12,DIM)
 box(336,326,286,1,RIM)
 txt("≥35%  地脉紊乱：全图粮食 -10%，兽境猎犬袭城",336,346,12,RED if tier>=1 else DIM)
 txt("≥70%  深渊大潮：深渊使徒率魔潮冲击各国边境",336,366,12,RED if tier>=2 else DIM)
 box(336,384,286,1,RIM)
 txt("天理苏醒节奏 ×%.2f · 约第 %d 日进入终局"%[float(s.get("awaken_factor",1.0)),ceili(story.awaken_limit()/DAY)],336,404,13,GOLD)
 txt("清剿传送门、封印天钉、归还古龙大权可降低侵蚀。",336,426,12,DIM)
 txt("侵蚀越高，终局越可能面对「深渊大潮 + 四执政」夹击。",336,444,12,DIM)
 txt("按 Esc 关闭 · 顶部切换「七国危机」查看并发危机与驰援。",336,478,12,DIM)
 if bool(s.get("endless",false)) and int(s.era)==3 and not bool(s.get("endless_final",false)):
  button("endless_final","迎接终局（无尽模式）",336,500,230,34,false,true,13)
  inspect_number(Rect2(336,500,230,34),"无尽模式 · 迎接终局",["关闭天理倒计时后不会自动进入终幕；点击后立刻推进至第 4 幕并开始终局决战。"])
 # ---- 右列：神之心 ----
 txt("神之心",648,166,16,GOLD,0,true)
 txt("联盟 %d/7 · 己方 %d/7"%[story.count_alliance(),story.count_player()],952,166,12,DIM,2)
 for i in 7:
  var y=196+i*30
  var h=story.holder(i)
  var stt=""
  var sc=DIM
  if story.dragon_returned(i):
   stt="已归还古龙";sc=JADE
  elif h==s.who:
   stt="己方持有";sc=GOLD
  elif h==9:
   stt="失落";sc=RED
  elif h>=0 and h<7:
   var al=story.holder_allied(h)
   stt=NAMES[h]+(" · 联盟" if al else "");sc=JADE if al else PAPER
  else:stt=story.holder_name(h)
  draw_circle(Vector2(656,y),4.0,colour(i))
  txt("%s · %s之神之心"%[NAMES[i],story.ELE_NAMES[i]],668,y,14,colour(i))
  txt(stt,952,y,12,sc,2)
 box(648,406,304,1,RIM)
 var red=story.shield_reduction()
 var rb=story.rebel_tier()
 var route_a="A 尘世同心：已接受敕令（天理代行者路线）" if int(s.get("route",0))==2 else (("A 尘世同心：联盟神心 %d/7 · 屏障减伤 %d%%"%[story.count_alliance(),roundi(red*100.0)]) if red>0.0 else "A 尘世同心：七国全联，虚假之天已破！")
 txt(route_a,648,424,12,JADE if red<=0.0 else PAPER)
 txt("B 冬之筹谋：己方神心 %d/7 · 反叛 %d 档（真伤 +%d%%）"%[story.count_player(),rb,roundi(story.rebel_bonus()*100.0)],648,442,12,PAPER)
 txt("C 古龙复权：古龙印记 %d/7 · 无视屏障真伤 +%d%%"%[dg,roundi(story.dragon_bonus()*100.0)],648,460,12,PAPER)
 txt("古龙共鸣：持神之心且论文≥60，在该国古龙遗迹按 F。",648,484,12,DIM)
 txt("购心：外交 → 战争与同盟 → 求购神之心（360 金）。",648,500,12,DIM)
 txt("攻陷他国首都、拦截愚人众使团也能夺取神之心。",648,516,12,DIM)

# ============================ 里程碑 2：七国危机 / 抉择弹窗 / 备战总览 ============================
func crisis_list_body():
 var sy=158
 txt("七国危机动态",336,sy+4,15,GOLD,0,true)
 txt("坎瑞亚记忆碎片 %d/%d · 已化解 %d/6 · 悬赏完成 %d"%[int(s.get("memories",0)),crises.LOOM_NEED,crises.resolved_count(),int(s.get("bounty_done",0))],952,sy+4,12,DIM,2)
 for i in 6:
  var c=crises._c(i)
  var st=int(c.state)
  var y=186+i*55
  draw_style_box(ui["paper_card"] if st==1 else ui["paper_soft"],Rect2(336,y,616,49))
  draw_rect(Rect2(336,y+8,3,33),RED if st==3 else colour(i))
  txt(crises.COUNTRIES[i]+" · "+crises.TITLES[i],348,y+18,14,RED if st==3 else (colour(i) if st!=0 else DIM),0,true)
  var stcol=JADE if st in [2,4] else (RED if st==3 else (GOLD if st==1 else DIM))
  pill(crises.state_text(i),596,y+8,stcol,11,0)
  txt(crises.status_line(i),348,y+38,11,PAPER if st==1 else DIM)
  button("cr_go"+str(i),"定位",782,y+11,50,27,false,false,12)
  button("cr_tp"+str(i),"传送",836,y+11,50,27,false,anchor_on(s.cities[i]),12)
  inspect_number(Rect2(836,y+11,50,27),"锚点传送",["一键传送至该国首都（需已解锁传送锚点并在冷却外）。"])
  button("cr_view"+str(i),"查看",890,y+11,50,27,false,st==1,12)
 txt("「定位」聚焦事发地，「传送」直达已解锁锚点首都，「查看」可净化 / 治水 / 粉碎神座 / 净化世界树 / 派援军。",640,522,11,DIM,1)

func crisis_detail_body():
 var i=clampi(crisis_focus,0,5)
 var c=crises._c(i)
 var st=int(c.state)
 txt(crises.COUNTRIES[i]+" · "+crises.TITLES[i],336,166,18,RED if st==3 else GOLD,0,true)
 var stcol=JADE if st in [2,4] else (RED if st==3 else (GOLD if st==1 else DIM))
 pill(crises.state_text(i),952,162,stcol,12,2)
 txt(crises.status_line(i),336,196,14,PAPER)
 var dl=crises.effect_lines(i)
 var ytxt=226
 for k in mini(3,dl.size()):
  var lines=wrap_px(dl[k],604,12)
  for li in mini(2,lines.size()):
   txt(lines[li],336,ytxt+li*15,12,DIM)
  ytxt+=32
 var y0=400
 match i:
  0:
   if st==1:
    button("cr_mond_purify","交付 15 结晶 · 净化东风毒血",336,y0,282,38,false,s.crystals>=15,13)
    inspect_number(Rect2(336,y0,282,38),"净化东风毒血",["消耗 15 元素结晶：立即化解蒙德危机（东风的庇佑生效）。","当前结晶：%d"%s.crystals])
  1:
   if st==1:
    txt("清剿来袭的漩涡魔物，守住璃月港城防 50% 以上即可化解。",336,y0+10,13,JADE)
    txt("已现身至第 %d/3 波 · 剩余 %d 天"%[int(c.wave),crises.days_left(1)],336,y0+34,12,DIM)
  2:
   if st==1 and s.who!=2:
    var okp=friend(2,s.who) or bool(s.n[2].ally)
    button("cr_inazuma_press","外交施压 · 废除眼狩令",336,y0,250,38,false,okp,13)
    inspect_number(Rect2(336,y0,250,38),"外交施压",["需与稻妻结盟（同盟）或邀请其加入文明联合。","或直接清剿踏鞴砂炉心巢穴。"])
    txt("当前：%s"%("可施压" if okp else "需先结盟/联合"),600,y0+24,12,JADE if okp else DIM)
  3:
   if st==1:
    var okc=int(s.papers)>=40 or crises.shrine_abyss_cleared()
    button("cr_sumeru_clean","关闭虚空 · 净化世界树",336,y0,282,38,false,okc,13)
    inspect_number(Rect2(336,y0,282,38),"净化世界树",["需清理须弥深渊传送门 或 世界论文≥40。","效果：深渊侵蚀 -22%、重启证据 +1、深渊压力消除。","当前论文 %d / 40"%int(s.papers)])
  4:
   if st==1:
    var okw=me.r[0]>=280.0 and s.crystals>=35
    button("cr_font_water","治水 · 280 金 + 35 结晶",336,y0,250,38,false,okw,13)
    inspect_number(Rect2(336,y0,250,38),"倾国治水",["投入 280 金与 35 结晶堵住胎海裂隙，保住水神之心与水神神座。","当前：%d 金 / %d 结晶"%[int(me.r[0]),s.crystals]])
    var okd=story.holder(4)==4 and not story.dragon_returned(4)
    button("cr_font_dragon","粉碎神座 · 归还古龙大权",596,y0,278,38,false,okd,13)
    inspect_number(Rect2(596,y0,278,38),"粉碎水神神座",["水神之心直接归还古龙（跳过论文门槛），获得古龙印记。","立刻解除胎海危机、人口与满意度上升，终局获 2 支潮汐龙裔亲卫。"])
    button("cr_font_wait","放任不管",336,y0+46,150,32,false,false,12)
  5:
   if st==1:
    button("cr_natlan_aid","派遣援军 · 50 金",336,y0,250,38,false,me.r[0]>=50.0,13)
    inspect_number(Rect2(336,y0,250,38),"派遣援军",["花费 50 金：2 名精锐抵达圣火城协防 4 天，并获得「无人独自战斗」资格。","主角或部队直接攻击深渊潮同样视为驰援。"])
    txt("剩余深渊潮单位 %d · 剩余 %d 天"%[crises.crisis_units(5).size(),crises.days_left(5)],600,y0+24,12,JADE)
 var tc=crises.COUNTRIES[i]+"首都"
 button("cr_go"+str(i),"定位事发地",336,486,118,34,false,false,13)
 if st==1:
  var can_tp=anchor_on(s.cities[i])
  button("cr_tp"+str(i),"传送至"+tc,464,486,150,34,false,can_tp,12)
  inspect_number(Rect2(464,486,150,34),"锚点传送",["需已解锁该国首都传送锚点（到访过或与其交好）并在传送冷却外。"])
 button("cr_back","← 返回危机列表",824,486,128,34,false,false,13)

func crisis_offer_panel():
 var o=s.get("crisis_offer",{})
 var i=int(o.get("crisis",-1))
 if i==2:
  heading("稻妻抉择 · 眼狩令与炉心")
  txt("眼狩令已下，稻妻站在命运的岔路。你选择——",640,168,15,PAPER,1)
  card(340,196,600,116,"paper_card")
  txt("废除眼狩令 · 千手百眼",358,222,17,GOLD)
  txt("全军神之眼觉醒率 ×2；每名觉醒士兵使雷神 Q 雷刃伤害 +4%（最多 +80%）。",358,250,13,PAPER)
  txt("士兵保留愿望与觉醒，稻妻走向开放。",358,274,12,JADE)
  button("co0","废除眼狩令",812,232,112,40,false,true,13)
  card(340,326,600,116,"paper_soft")
  txt("坚持永恒 · 眼狩令",358,352,17,GOLD)
  txt("雷神个人伤害 +40%、城防翻倍；士兵不再觉醒神之眼。",358,380,13,PAPER)
  txt("国内满意度 +6，锁国体制延续。",358,404,12,DIM)
  button("co1","坚持永恒",812,362,112,40,false,false,13)
  txt("按 1 废除眼狩令 / 2 坚持永恒；抉择期间时间暂停。",640,472,12,DIM,1)
 elif i==3:
  heading("须弥抉择 · 虚空与禁忌知识")
  card(340,176,600,96,"paper_card")
  txt("关闭虚空 · 净化世界树",358,202,17,GOLD)
  txt("深渊侵蚀立刻 -22%、重启证据 +1、深渊压力消除；失去虚空科研极速。",358,230,13,PAPER)
  button("co0","关闭虚空",812,204,112,40,false,true,13)
  card(340,286,600,96,"paper_soft")
  txt("继续压榨虚空",358,312,17,GOLD)
  txt("科研速度保持 ×1.55，但每日 +0.18% 深渊压力持续推高侵蚀。",358,340,13,PAPER)
  button("co1","继续压榨",812,314,112,40,false,false,13)
  txt("按 1 净化世界树 / 2 继续压榨；抉择期间时间暂停。",640,420,12,DIM,1)
  txt("当前：论文 %d / 40 · 须弥深渊传送门已清：%s"%[int(s.papers),("是" if crises.shrine_abyss_cleared() else "否")],640,448,12,JADE,1)
 elif i==4:
  heading("枫丹抉择 · 原始胎海预言")
  var okw=me.r[0]>=280.0 and s.crystals>=35
  card(340,160,600,88,"paper_card")
  txt("倾国治水 · 280 金 + 35 结晶",358,184,16,GOLD)
  txt("堵住胎海裂隙，保住水神之心与水神神座。",358,208,13,PAPER)
  button("co0","治水",812,184,112,38,false,okw,13)
  card(340,256,600,88,"paper_soft")
  txt("粉碎水神神座 · 归还古龙大权",358,280,16,GOLD)
  txt("立刻解除危机、枫丹人口与满意度上升；失去水神之心，终局获 2 支潮汐龙裔亲卫。",358,302,12,PAPER)
  button("co1","粉碎神座",812,280,112,38,false,false,13)
  card(340,352,600,74,"paper_soft")
  txt("暂缓决定",358,376,15,GOLD)
  txt("保留当前局势，可稍后在「世界局势 → 枫丹」再选；超时沿海城镇人口减半。",358,398,11,DIM)
  button("co2","暂缓",812,372,112,36,false,false,12)
  txt("按 1 治水 / 2 粉碎神座 / 3 暂缓；抉择期间时间暂停。",640,450,12,DIM,1)
  txt("当前：%d 金 / %d 结晶 · 水神之心归属：%s"%[int(me.r[0]),s.crystals,story.holder_name(story.holder(4))],640,474,12,JADE,1)

func prep_brief_panel():
 heading("诸神黄昏 · 备战总览")
 paper_mode=true
 txt("第 4 幕 · 文明终焉",336,164,15,GOLD,0,true)
 txt("天理即将降临，前 3 幕的所有选择都将在此兑现。",336,186,12,DIM)
 var rows_=[["联盟神心","%d / 7"%story.count_alliance()],["己方直接持有神心","%d / 7"%story.count_player()],["古龙印记","%d / 7"%story.dragon_count()],["已封印天钉","%d / 3"%mini(3,int(s.get("seals",0)))],["深渊侵蚀度","%d%%（%s）"%[roundi(story.abyss()),story.abyss_tier_name()]],["已化解危机国家","%d / 6"%crises.resolved_count()],["坎瑞亚记忆碎片","%d / 4"%int(s.get("memories",0))],["冒险悬赏完成","%d 次"%int(s.get("bounty_done",0))]]
 for k in rows_.size():
  var y=212+k*32
  draw_style_box(ui["paper_soft"],Rect2(336,y,292,28))
  txt(rows_[k][0],348,y+19,12,DIM)
  txt(rows_[k][1],616,y+19,13,JADE,2)
 txt("终局专属支援",648,164,15,GOLD,0,true)
 var lines=crises.support_lines()
 var extra=[]
 if story.dragon_count()>=2:extra.append("古龙共鸣：对天理真伤 +%d%%"%roundi(story.dragon_bonus()*100.0))
 if story.rebel_tier()>0:extra.append("反叛武装：%d 支重甲精锐"%story.rebel_tier())
 var ally_n=s.n.slice(0,7).filter(func(a):return a.ally).size()
 if ally_n>0:extra.append("文明联合先遣队：%d 国盟军随你参战"%ally_n)
 var all_lines=[]
 all_lines.append_array(lines)
 all_lines.append_array(extra)
 if all_lines.is_empty():all_lines=["暂无额外终局支援——孤军奋战。"]
 for k in mini(8,all_lines.size()):
  var y=188+k*29
  card(648,y,304,25,"paper_soft")
  txt(all_lines[k],658,y+17,11,PAPER)
 var red=story.shield_reduction()
 txt("虚假之天：当前屏障减伤 %d%%（联盟神心 %d/7 · 反叛 %d 档 · 古龙印记 %d）"%[roundi(red*100.0),story.count_alliance(),story.rebel_tier(),story.dragon_count()],336,480,12,JADE,0)
 txt("点击下方按钮出征；进入第 4 幕后天理四执政将依次降临。",640,510,12,DIM,1)
 button("prep_go","出征 · 迎接诸神黄昏",490,524,300,38,false,true,15)
