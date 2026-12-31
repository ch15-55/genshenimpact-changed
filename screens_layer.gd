# screens_layer.gd —— 弹窗与面板层（结算、图鉴、内政、外交、军务等界面）（里程碑 0 从 main.gd 拆出）
extends "res://civ_city_layer.gd"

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
 if sub==0:
  civ_city_view()
  return
 var c=s.cities[city]
 drawer_frame(DRAWER_NARROW,CAPS[city]+"   /   科研与学者",10)
 if c.f==s.who:drawer_header_btn(DRAWER_NARROW,"v:science","返回科技树",62,150,false,false,13)
 else:drawer_header_btn(DRAWER_NARROW,"municipal","市政首页",62,124,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 city_metrics(c,130,116,624)
 if c.f!=s.who:
  card(130,188,624,84,"paper_card")
  txt("资助当地平民成为独立学者，前往非敌对国遗迹。",146,230,15,JADE)
  scholar_controls(c,282)
  return
 card(202,214,480,172,"paper_card")
 txt("全国科研已迁移至左侧「科研」全局科技树。",442,250,18,JADE,1)
 txt("所有己方城市与研究所共同推进；",442,288,14,DIM,1)
 txt("底部「古龙遗迹学者」可一键派遣。",442,310,14,DIM,1)
 button("v:science","打开全局科技树",292,332,300,44,false,true,15)

func tax_row(y,x0=130):
 for j in 3:
  var x=x0+j*210
  button("tax"+str(j),TAX[j],x,y,200,40,me.tax==j)
  inspect_number(Rect2(x,y,200,40),TAX[j]+"  ·  全国生效",["每人每日 %.1f 金"%trade.TAX[j],["每天满意度 +2","满意度不变","每天满意度 −3"][j]])

func diplomacy():
 var i=nation
 var a=s.n[i]
 drawer_frame(DRAWER_NARROW,"七国外交   /   文明联合",12)
 drawer_sheet(DRAWER_NARROW)
 for j in 7:button("v:partner:"+str(j),NAMES[j],130+j*90,114,84,32,i==j)
 for j in 7:draw_circle(Vector2(130+j*90+13,130),3.0,colour(j))
 var own=i==s.who
 var state="中立"
 if own:state="本国"
 elif homes(i).is_empty():state="已覆灭"
 elif a.ally:state="已联合"
 elif war(i,s.who):state="交战中"
 elif s.cooldown.get(pair(i,s.who),0)>s.t:state="停战 · %d 天"%ceili((s.cooldown[pair(i,s.who)]-s.t)/DAY)
 elif friend(i,s.who):state="同盟 · %d 天"%ceili((s.pacts.get(pair(i,s.who),s.t)-s.t)/DAY)
 elif a.trade:state="通商"
 draw_style_box(ui["paper_card"],Rect2(130,156,624,58))
 txt(NAMES[i],146,186,18,RED if war(i,s.who) else colour(i))
 var nw=font.get_string_size(NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
 var stc=RED if war(i,s.who) else (JADE if (a.ally or friend(i,s.who) or a.trade) else DIM)
 pill(state,146+nw+10,185,stc,12,0)
 txt("好感 %+d   威胁 %d"%[affinity(i),s.threat],738,178,13,GOLD,2)
 bar(462,199,276,5,clampf((affinity(i)+100)/200.0,0,1),JADE if affinity(i)>=0 else RED)
 txt(TRAIT[i],132,226,13,DIM)
 for j in 3:button("v:diptab:"+str(j),["邦交与情报","通商与商队","战争与同盟"][j],130+j*170,244,160,34,sub==j,false,14)
 if own or homes(i).is_empty():
  txt("请选择仍然独立的其他国家。" if own else "该国已覆灭，无法进行外交。",442,360,17,DIM,1)
  return
 if sub==0:
  var cool=ceili(maxf(0,s.n[i].get("amity_cd",0)-s.t)/DAY)
  button("v:amity","派使交好  ·  20 金",130,294,142,36)
  button("v:gift","赠礼  ·  25 金",282,294,128,36)
  button("v:warn","递送示警",420,294,142,36)
  button("v:trade_pact","申请通商",572,294,182,36)
  button("v:ally","邀请联合（文明联合）",130,338,244,34,false,affinity(i)>=30 and not s.n[i].ally)
  button("v:treaty","邀请军事同盟",384,338,204,34,false,affinity(i)>=30 and not friend(i,s.who))
  inspect_number(Rect2(130,294,142,36),"派使交好 · 20 金",["抵达后好感 +10（该项上限 20，10 天一次）。",("冷却中：%d 天后可再派"%cool) if cool>0 else "当前可派遣。"])
  inspect_number(Rect2(282,294,128,36),"赠礼 · 25 金",["抵达后好感 +10，可突破 20 上限。"])
  inspect_number(Rect2(420,294,142,36),"递送示警",["使团抵达后按证据提升好感（+6~+12，上限 25）。","与交好、赠礼互不占用冷却。"])
  inspect_number(Rect2(572,294,182,36),"申请通商",["好感 ≥ 10 时对方才会同意通商。"])
  inspect_number(Rect2(130,338,244,34),"邀请联合 · 文明联合",["好感 ≥ 30 时加入文明联合，与盟友共同进退。"])
  inspect_number(Rect2(384,338,204,34),"邀请军事同盟",["好感 ≥ 30 签订 30 天军事同盟，双方共享补给。"])
  txt("交好：+10 上限20且10天一次；赠礼：+10可破上限；联合/军事同盟需好感≥30。"+(("  交好冷却 %d 天"%cool) if cool>0 else ""),132,388,12,DIM)
  txt("秘密离间   /   选择与"+NAMES[i]+"疏远的一方",132,414,14,GOLD)
  var pos=0
  for j in 8:
   if j==i or (j!=s.who and homes(j).is_empty()):continue
   button("v:other:"+str(j),NAMES[j],130+pos*86,432,82,28,j==partner_id,false,13)
   pos+=1
  txt("两国好感 %+d    秘密行动 35 金：使者抵达后两国好感 −15"%bond(i,partner_id),132,478,13,PAPER)
  button("v:plot","秘密行动  ·  35 金",550,464,204,32)
  var travelling=[]
  for u in s.units:
   if u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back:travelling.append(u.mission)
  txt("在途使者   "+("、".join(travelling.slice(0,6)) if travelling.size() else "无"),132,510,13,JADE)
 elif sub==1:
  txt("通商状态："+("已通商，可派遣贸易货车" if s.n[i].trade else "未通商（好感≥10 可申请）"),132,292,15,PAPER)
  txt("申请通商需使者抵达；好感不足 10 会被拒绝。",132,318,13,DIM)
  for g in range(1,4):
   button("v:cart:"+str(g),"出售 20 "+GOODS[g]+"   +%d 金"%price(i,g),130+(g-1)*210,344,200,38)
  txt("委托货车单次往返，不占商人名额；货款返程后入账，遭截击将丢失财物。",132,402,13,DIM)
  txt("商队送达可提升对方好感（每次 +8，上限 20）。",132,426,13,DIM)
  txt("在途使者   "+("、".join(s.units.filter(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back).map(func(u):return u.mission).slice(0,6)) if s.units.any(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back) else "无"),132,464,13,JADE)
 elif sub==2:
  var fighting=war(i,s.who)
  if decision!="":
   txt("投降将立即赔付 %d 金，保留领土并停战 30 天。"%maxi(0,floori(me.r[0]*.25)) if decision=="投降" else "向"+NAMES[i]+"宣战后立即进入战争，国际威胁增加 6。",442,310,16,GOLD,1)
   button("v:undo","取消",336,354,204,44)
   button("v:confirm","确认"+decision,552,354,200,44,false,true)
  elif fighting:
   txt("交战中：议和需使者安全抵达（停战 20 天）；投降立即生效。",132,300,15,PAPER)
   button("v:peace","派遣议和使者",130,340,304,45,false,true)
   button("v:yield","投降",450,340,304,45)
  else:
   txt("当前关系："+state,132,296,14,PAPER)
   button("v:ally","邀请联合",130,322,200,36,false,affinity(i)>=30 and not s.n[i].ally)
   button("v:treaty","邀请军事同盟",340,322,200,36,false,affinity(i)>=30 and not friend(i,s.who))
   button("v:war","宣战",550,322,200,36)
   button("v:aid","请求盟军驰援",130,368,240,34,false,false,13)
   button("v:intel","情报共享 · 联合通商",382,368,240,34,false,false,13)
   button("v:buygnosis","求购神之心",634,368,118,34,false,false,12,story.holder(i)!=i or i>=7)
   inspect_number(Rect2(130,368,240,34),"请求盟军驰援",["需同盟/文明联合且好感≥40，冷却 12 天。","派出 4 名精锐盟军协战 4 天。"])
   inspect_number(Rect2(382,368,240,34),"情报共享 · 联合通商",["需同盟/联合且好感≥25。","揭示其全境视野与遗迹巢穴，跨国商路收益 +15%。"])
   inspect_number(Rect2(634,368,118,34),"求购神之心 · 360 金",["派出购心使团；抵达时好感≥30（或≥15 有一半机会）且未交战，即花 360 金买下对方神之心。","对方已失去或已归还神之心时不可用。"])
   txt("好感 %+d    国际威胁 %d    好感≥30 可联合/结盟；好感≥40 可请盟军驰援。"%[affinity(i),s.threat],132,424,12,DIM)
   txt("情报共享后：揭示该国全境视野与遗迹巢穴，跨国商路 +15%。",132,444,12,DIM)
 box(130,566,624,1,RIM)
 txt("至少三国存续即可开会，友方或好感达 15 的非交战国赞成。",132,588,13,DIM)
 button("vote","召开会议" if s.t>=s.meeting else clockstr(s.meeting-s.t),592,576,161,36,false,true)

func army_view():
 wide_frame("全国军务   /   现役军令",13)
 drawer_header_btn(DRAWER_WIDE,"army_tab0","征募与雇佣",202,140,false,false,14)
 drawer_header_btn(DRAWER_WIDE,"army_tab1","现役军令",62,132,true,false,14)
 var team=troops(s.who)
 var u=unit_by_id()
 if team.size()>0:
  if u==null:u=team[0]
  card(130,122,1120,190,"paper_card")
  draw_style_box(ui["slot"],Rect2(146,138,112,158))
  soldier(u.f,u.job,Vector2(202,282),2.5)
  txt((u.tag+"  " if u.vision else "")+soldier_name(u)+"   #"+str(u.uid),276,152,19,JADE,0,true)
  pill(ORDERS[u.order],1228,152,GOLD,12,2)
  txt("生命 %d/%d     士气 %d     补给 %d     Lv.%d"%[u.hp,u.maxhp,u.morale,u.food,u.get("level",1)],276,190,15)
  inspect_number(Rect2(276,172,560,36),soldier_name(u),["攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"经验 %d"%u.xp])
  pill(("神之眼 · "+ELE[u.element]) if u.vision else "觉醒率 %.1f%%"%(u.chance*100),276,228,colour(u.element) if u.vision else GOLD,12,0)
  var rtxt="军衔："+battle.rank_name(u)
  if u.get("elite",false):rtxt+="  ·  "+battle.elite_name(u.f)+"（"+battle.elite_desc(u.f)+"）"
  elif int(u.get("level",1))<5:rtxt+="  ·  Lv.5 解锁 "+battle.elite_name(u.f)
  txt(rtxt,276,264,13,JADE)
  for j in 3:button("army"+str(j),["上一队","下一队","定位"][j],876+j*108,252,98,34)
  for j in 7:
   var ox=130+j*160
   if j==1 and not u.member:
    card(ox,382,152,46,"paper_soft")
    txt("未入队",ox+76,405,13,DIM,1)
   else:button("order"+str(j),ORDERS[j],ox,382,152,46,u.order==j)
  var res=progression.resonance()
  if res.is_empty():
   txt("元素共鸣：未激活 · 定向觉醒可凑齐双元素 / 四色编队共鸣",132,336,13,JADE)
  else:
   var rn=[]
   var rdesc=[]
   for rid in res:
    rn.append(progression.res_name(rid))
    rdesc.append(progression.res_desc(rid))
   txt("元素共鸣："+" + ".join(rn),132,336,13,JADE)
   inspect_number(Rect2(130,322,1120,18),"编队元素共鸣",rdesc)
  txt("贴近士兵按 F 加入编队。左键点选或框选，右键行军、驻防或攻击。",132,360,12,DIM)
  button("rally","编队跟随",130,446,220,46,false,true)
  button("return","全军撤回",362,446,220,46)
  button("deploy","全军集结",594,446,220,46)
  card(130,516,1120,76,"paper_soft")
  txt("回归编制会自动分配各城驻防。",146,554,15,GOLD)
  button("muster","回归编制",1050,534,184,42)
 else:
  card(130,240,1120,200,"paper_card")
  txt("暂无直属部队",690,310,26,GOLD,1,true)
  txt("切到「征募与雇佣」选择兵种与城市；或在己方兵营按 F 快速征募。",690,362,15,DIM,1)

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
 ["移动","WASD 移动，长按 Shift 无限疾跑，短按 Shift 元素闪避（无体力消耗 · 0.35 秒无敌 · 1.3 秒冷却）。右键自动绕山，海上自动换船。"],
 ["镜头","C 切换观察 / 操纵；M 列国全图；V 世界局势（神之心 / 深渊 / 七国危机）；T 地块属性。"],
 ["时间","P 暂停，1 至 4 调速（双击 1-3 或 Alt+1-3 召回编组）。F5 保存，F9 读取。"],
 ["政务","左侧政务栏六键：城市（方针定位）/ 建造 / 军队（征募与现役军令）/ 科研（全局科技树与遗迹学者）/ 人才（人才列传）/ 外交。市政厅只办理本城市场、装备、财政（含全国税率）与拓城。首都可建专属奇观。"],
 ["战斗","空格普攻，Q 选点后左键确认。战意满 100 按 R 或点战意条释放「天命共鸣 · 全军总攻」。Ctrl+1/2/3 存编组，Alt+1/2/3 召回；短按 A 再左键攻击移动。"],
 ["E 技",battle.SK_E[s.who]+"   "+battle.NOTES[s.who][0]+"   /   %d 秒"%battle.E_CD[s.who]],
 ["Q 技",battle.SK_Q[s.who]+"   "+battle.NOTES[s.who][1]+"   /   %d 秒"%battle.Q_CD[s.who]],
 ["被动",battle.NOTES[s.who][2]],
 ["研究","点击左侧「科研」打开全局科技树，12 项节点由全国城市与研究所汇总推进；底部「古龙遗迹学者」可一键派学者 200 金（无地降临者可在友邦市政厅资助学者）。"],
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
 # 5 键等距排布：356..924（间距 7px，宽 108 / 128 / 104 / 100 / 100），全部落在卡片内不溢出不重叠。
 button("fullscreen","全屏 " + ("开" if cfg_fullscreen else "关"),356,278,108,34,cfg_fullscreen,false,13)
 button("res","分辨率 %d×%d"%[RESOLUTIONS[cfg_res].x,RESOLUTIONS[cfg_res].y],471,278,128,34,false,false,13)
 button("quality","画质 " + ("精致" if cfg_quality == 1 else "标准"),606,278,104,34,cfg_quality == 1,false,13)
 button("fog","迷雾 " + ("开" if fog else "关"),717,278,100,34,fog,false,13)
 button("shake","震动 " + ("开" if cfg_shake else "关"),824,278,100,34,cfg_shake,13)
 inspect_number(Rect2(606,278,104,34),"画质模式",["精致 HD-2D：开启 32× 细腻地形、像素抖动云雾、七国氛围微粒与动态时代光影；标准像素：更轻量，适合低配或偏好极简像素。"])
 inspect_number(Rect2(717,278,100,34),"敌军迷雾",["关闭后可直接看到全图敌军与单位。"])
 inspect_number(Rect2(824,278,100,34),"镜头震动",["主角 Q 爆发与 Boss 预警引爆时轻微震屏（3–5px / 0.16s）。","写入 settings.cfg，可随时开关。"])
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
 var cd_len=progression.wonder_teleport_cd()
 s.tele_cd=s.t+cd_len
 rebuild_scan()
 follow=true
 cam=player.p
 detach()
 hint("传送至 "+CAPS[c.idx]+" · 下次传送冷却 %d 秒"%roundi(cd_len))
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

func drawer_sheet(rect):
 card(rect.position.x+10,rect.position.y+56,rect.size.x-20,rect.size.y-66,"paper_card")
 paper_mode=true

func wide_frame(title,sigil_idx=11):
 drawer_frame(DRAWER_WIDE,title,sigil_idx)
 drawer_sheet(DRAWER_WIDE)

func council_page():
 wide_frame("人才列传   /   "+NAMES[s.who],11)
 paper_mode=false
 txt("国库  %d 金"%me.r[0],1080,78,15,GOLD,2)
 resource_tip(0,Rect2(940,62,150,32))
 paper_mode=true
 if homes(s.who).is_empty():
  actor_icon(7,0,Vector2(690,350),2.4)
  txt("尚无领地",690,408,28,GOLD,1,true)
  txt("可前往星渡城按 F 接管，建国后将有本国人才到访。",690,460,17,DIM,1)
  button("capital","前往星渡城",590,512,200,46,false,true)
 else:
  talent_page()
 if show_for>0:toast_bar(flash,690)

func talent_page():
 var available=court.available(false)
 var staff=court.available(true)
 var visible_slots=staff if enlisted else available
 button("pool_list","可招募    "+str(available.size()),130,120,146,38,not enlisted)
 button("staff_list","已招募    "+str(staff.size()),284,120,146,38,enlisted)
 var when="本国人才已全部到访"
 if s.route==2:when="当前路线暂停招募"
 elif s.who==7 and homes(7).is_empty():when="建国后开启招募"
 elif s.open_slots<court.pool.size():when="下一位到访    第 %d 日"%(floori(s.next_arrival/DAY)+1)
 txt(NAMES[s.who]+"    /    第 %d 日    ·    "%(floori(s.t/DAY)+1)+when,1246,138,16,DIM,2)
 draw_style_box(ui["paper_card"],Rect2(130,170,300,516))
 draw_style_box(ui["paper_card"],Rect2(446,170,804,516))
 draw_rect(Rect2(446,170,804,3),colour(s.who))
 if visible_slots.is_empty():
  person=-1
  txt("暂无人选",280,400,19,DIM,1)
  sigil(15,848,300,78)
  txt("尚未招募人才" if enlisted else "静候贤才",848,390,29,GOLD,1,true)
  txt("从可招募名单邀请人才后，在此派任总督。" if enlisted else "新人才到访时会发来消息。招募需支付 60 金。",848,446,17,PAPER,1)
  return
 if person not in visible_slots:
  person=visible_slots[0]
  dossier=0
 for j in visible_slots.size():
  var i=visible_slots[j]
  var y=176+54*j
  if y+51>680:break
  var p=court.pool[i]
  var r=Rect2(134,y,292,51)
  hot.append([r,"person"+str(i)])
  draw_style_box(ui["paper_card_hover"] if i==person else (ui["item_hover"] if r.has_point(mouse) else ui["paper_soft"]),Rect2(134,y,292,51))
  if i==person:draw_rect(Rect2(136,y+7,3,37),Color("0f5f5c"))
  portrait(i,144,y+6,39)
  txt(p.name,194,y+25,16,PAPER)
  txt(p.trait_name,411,y+25,15,GOLD,2)
 var d=court.pool[person]
 var h=court.officer(person)
 # 64px 像素头像嵌入深青鎏金八角徽章，保持像素锐利
 var oc=Vector2(532,249)
 var oc_pts=PackedVector2Array()
 for k in 8:oc_pts.append(oc+Vector2.from_angle(PI/8.0+k*PI/4.0)*48.0)
 draw_colored_polygon(oc_pts,Color("0b2832"))
 var oc_line=oc_pts.duplicate()
 oc_line.append(oc_pts[0])
 draw_polyline(oc_line,Color("cfa860"),2.0,true)
 draw_arc(oc,40,0,TAU,40,Color("77e5c74d"),1.2,true)
 portrait(person,500,217,64)
 txt(d.name,611,220,26,PAPER,0,true)
 txt(NAMES[s.who],611,268,14,DIM)
 var namew=font.get_string_size(NAMES[s.who],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
 pill(d.title,611+namew+10,265,GOLD,12,0)
 pill("可招募" if h==null else post_text(h),1244,218,JADE,13,2)
 var bl=wrap_px(d.bio,700,15)
 for li in mini(2,bl.size()):txt(bl[li],476,312+li*22,15,PAPER)
 draw_style_box(ui["paper_soft"],Rect2(474,351,756,80))
 var trw=pill(d.trait_name,488,369,GOLD,13,0)
 txt(d.effect,488+trw+10,369,13,JADE)
 txt("总督  "+court.office_desc(person),488,398,12,PAPER)
 txt("随行  "+court.aura_desc(person),488,417,12,DIM)
 if not enlisted:
  txt("受邀后可随行，也可以派往一座本国城市任总督。",477,462,16,PAPER)
  txt("随行光环作用于主角周围 180px 内友军；总督特质每级效果 +3%。",477,492,14,DIM)
  button("invite","招募    60 金",1010,552,224,49,false,me.r[0]>=60,18)
  return
 pick_city(0)
 if district>=0:
  button("backcity","‹",640,470,40,32)
  txt(CAPS[district],848,486,16,PAPER,1)
  button("nextcity","›",976,470,40,32)
  button("post1","派任总督",744,520,190,34,false,true,13)
  button("post0","召回随行",948,520,176,34,false,false,13)
  var other=court.stationed(district)
  var msg="暂无总督" if other==null else other.tag+" · "+post_text(other)
  txt("驻地    "+msg,477,540,14,DIM)
 else:txt("取得本国城市后可派任",477,486,16,DIM)
 box(474,570,760,1,RIM)
 txt("履历   /   Lv.%d"%h.rank,477,592,15,GOLD)
 var need=maxi(1,int(h.rank)*12)
 var exp_ratio=1.0 if h.rank>=5 else clampf(float(h.renown)/60.0,0.0,1.0)
 bar(630,587,150,6,exp_ratio,JADE)
 txt("已满级" if h.rank>=5 else "总督历练 %d / 60"%int(h.renown),790,592,12,DIM)
 button("hprev","‹",1150,576,42,28)
 button("hnext","›",1200,576,42,28)
 for j in 2:
  var idx=dossier*2+j
  if idx<h.history.size():txt(h.history[idx],477,622+j*24,13,PAPER if j==0 else DIM)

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
 # 所有己方 / 无主 / 友邦 / 敌对市政交互统一由 civ_city_layer.gd 的 civ_city_view() 呈现。
 civ_city_view()
 return

# ============================ 左侧「城市」→ 城市方针（7 种统一城市定位） ============================
func city_policy_page():
 wide_frame("城市方针   /   "+NAMES[s.who],8)
 paper_mode=false
 txt("国库  %d 金"%me.r[0],1080,78,15,GOLD,2)
 resource_tip(0,Rect2(940,62,150,32))
 paper_mode=true
 var cities=homes(s.who)
 if cities.is_empty():
  card(410,250,560,176,"paper_card")
  txt("尚未建国",690,294,24,GOLD,1,true)
  txt("前往星渡城靠近市政厅按 F 和平接管（80 金 30 粮），建国后即可为每座城市设定方针。",690,338,14,DIM,1)
  button("capital","前往星渡城",550,376,280,44,false,true,15)
  return
 if district<0 or district>=s.cities.size() or s.cities[district].f!=s.who:district=cities[0].idx
 # 顶部快捷：全部均衡 / 全部手动
 button("policy_all:1","全部均衡方针",130,120,124,32,false,false,12)
 button("policy_all:0","全部改为手动",258,120,132,32,false,false,12)
 inspect_number(Rect2(130,120,260,32),"全国方针",["全部均衡方针：所有己方城市改为「均衡发展」并自动补齐建设与驻防。","全部改为手动：所有己方城市改为「手动管理」，停止自动下单。"])
 txt("己方城市  %d / 8"%cities.size(),130,176,13,DIM)
 # 左侧城市列表
 for j in 8:
  if j>=cities.size():break
  var cc=cities[j]
  var y=186+j*55
  var r=Rect2(130,y,260,51)
  hot.append([r,"policy_sel:"+str(cc.idx)])
  var sel=cc.idx==district
  card(130,y,260,51,"paper_card_sel" if sel else ("paper_card_hover" if r.has_point(mouse) else "paper_card"))
  draw_rect(Rect2(133,y+9,3,33),colour(cc.f))
  txt(CAPS[cc.idx],144,y+18,15,JADE if sel else PAPER,0,true)
  pill(court.POLICY[int(cc.policy)],384,y+18,GOLD if cc.policy!=0 else DIM,10,2)
  var gov=court.stationed(cc.idx)
  var gname=gov.tag if gov!=null else "无总督"
  txt("%d/%d · 满意%d · %s · 队列%d"%[cc.pop,cc.cap,int(cc.mood),gname,cc.works.size()],144,y+38,11,DIM)
 # 右侧选中城市概览
 var c=s.cities[district]
 card(402,120,848,108,"paper_card")
 draw_rect(Rect2(405,132,3,84),Color("0f5f5c88"))
 var officer=court.advisors.get(district)
 draw_style_box(ui["slot"],Rect2(414,132,84,84))
 if officer!=null:portrait(officer.pid,422,140,68)
 else:actor_icon(mini(c.f,7),0,Vector2(456,200),1.05)
 txt(CAPS[district],512,150,20,PAPER,0,true)
 var od=court.pool[officer.pid] if officer!=null else null
 if od!=null:
  pill(officer.tag+" · "+od.trait_name,664,148,GOLD,12,0)
 else:
  pill("暂无主官",664,148,DIM,12,0)
 txt("人口 %d / %d    存粮 %d    城防 %d    日生产力 %.1f"%[c.pop,c.cap,int(c.stock[1]),int(c.hp),industry.power(c)],512,180,14,PAPER)
 if officer!=null:
  txt("总督特质  "+od.effect+"（每级 +3%）",512,206,12,JADE)
 else:
  txt("可在左侧「人才」派任总督获得城市特质加成。",512,206,12,DIM)
 txt("当前施工",1012,150,12,GOLD,0,true)
 var task_txt="暂无施工任务"
 if not c.works.is_empty():task_txt="队列 %d 项  ·  首项 %s"%[c.works.size(),towns.name(c.task) if c.task>=0 else "—"]
 txt(task_txt,1012,172,13,PAPER)
 txt("可用地块 %d / %d    待业 %d 人"%[industry.limit(c)-industry.used(c),industry.limit(c),idle(c)],1012,196,12,DIM)
 txt("城市定位 / 方针   ·   点击立即生效",414,248,14,GOLD,0,true)
 # 3 × 3 网格：7 张方针卡 + 劳力分配优先 + 快捷操作
 var gx=[402,690,978]
 var gy=[262,358,454]
 for j in 7:
  var x=gx[j%3]
  var y=gy[floori(j/3.0)]
  var r=Rect2(x,y,272,86)
  hot.append([r,"policy_set:"+str(j)])
  var sel=int(c.policy)==j
  card(x,y,272,86,"paper_card_sel" if sel else ("paper_card_hover" if r.has_point(mouse) else "paper_card"))
  if sel:draw_rect(Rect2(x+3,y+3,266,80),Color("0f5f5c"),false,1.6)
  txt(str(j)+"  "+court.POLICY[j],x+12,y+24,15,GOLD if sel else JADE,0,true)
  if sel:pill("当前",x+260,y+20,JADE,11,2)
  var lines=wrap_px(court.POLICY_DESC[j],246,11)
  for li in mini(3,lines.size()):txt(lines[li],x+12,y+46+li*15,11,DIM if not sel else PAPER)
  inspect_number(r,court.POLICY[j]+"  ·  城市方针",wrap_px(court.POLICY_DESC[j],270,14))
 # 劳力分配优先（自动 / 粮 / 木 / 矿）
 card(690,454,272,86,"paper_soft")
 txt("劳力分配优先",704,474,13,GOLD,0,true)
 var pri=["自动","粮","木","矿"]
 for p in 4:
  button("policy_prior:"+str(p),pri[p],704+p*62,490,54,34,int(c.prior)==p,false,12)
 inspect_number(Rect2(690,454,272,86),"劳力分配优先",["自动：按城市方针与粮食缺口自动调配。","粮 / 木 / 矿：待业人口优先补入对应岗位。"])
 # 本城快捷操作
 card(978,454,272,86,"paper_soft")
 txt("本城快捷操作",992,474,13,GOLD,0,true)
 button("policy_build:"+str(c.idx),"进入本城建设",990,490,124,36,false,true,12)
 button("policy_demolish:"+str(c.idx),"拆除建筑",1124,490,114,36,false,false,12)
 # 最近政报（3–4 条）
 card(402,550,848,132,"paper_card")
 txt("最近政报",416,572,15,GOLD,0,true)
 if not c.has("reports") or c.reports.is_empty():
  txt("尚无自动政报。选择非「手动管理」方针后，官员会在这里说明自动订单。",416,610,13,DIM)
 else:
  for j in mini(4,c.reports.size()):
   txt(str(c.reports[j]),416,596+j*20,12,PAPER if j==0 else DIM)

# ============================ 左侧「科研」→ 全局可视化科技树 ============================
func tech_tree_view():
 wide_frame("科研   /   全局科技树",10)
 paper_mode=false
 txt("国库  %d 金"%me.r[0],1080,78,15,GOLD,2)
 resource_tip(0,Rect2(940,62,150,32))
 paper_mode=true
 var f=s.who
 var rate=tech_tree.rate(f)
 txt("全国科研速度  %.2f / 秒"%rate,140,148,14,JADE,0,true)
 inspect_number(Rect2(136,132,230,26),"全国科研速度",["全国所有己方城市与研究所的科研速率自动汇总。","每座城市基础 0.55 / 秒；研究所每级 +0.25 / 秒。","总督（博学）、须弥、学界里程碑、危机、奇观与时间执政共同修正。"])
 txt("已研  %d / 12"%tech_tree.count(f),390,148,13,DIM)
 var rid=str(me.get("research_id",""))
 if rid!="" and tech_tree.by_id.has(rid):
  txt("在研  "+str(tech_tree.node(rid).name)+"  ·  剩余 %d 秒"%ceili(float(me.get("tech_clock",0.0))),620,148,14,GOLD,0,true)
 else:
  txt("未选择研究：点击可研节点（暖象牙色）直接开研",620,148,13,DIM)
 var colx=[140,470,800]
 var rowy=[178,268,358,448]
 var bcol=[Color("0f7a72"),Color("a06a14"),Color("b83226"),Color("6b4fb8")]
 var colnames=["阶层 I","阶层 II","阶层 III"]
 for ci in 3:txt(colnames[ci],colx[ci]+134,166,12,DIM,1)
 # 前置连线（先画线，再画节点卡覆盖端点）
 for nd in tech_tree.NODES:
  var np=Vector2(colx[int(nd.tier)],rowy[int(nd.branch)]+36)
  for rq in nd.req:
   var rn=tech_tree.node(rq)
   var pp=Vector2(colx[int(rn.tier)]+268,rowy[int(rn.branch)]+36)
   var lc=Color("0f7a72") if tech_tree.has(f,rq) else Color("b08b5299")
   if int(rn.branch)==int(nd.branch):
    draw_line(pp,np,lc,3.0,true)
    draw_circle(np,3.2,lc)
   else:
    # 跨分支汇聚（ele_3 ← ele_2 + ind_2）：从前置右侧出线，沿两列间隙折向目标行左侧。
    var midx=float(colx[int(nd.tier)]-22)
    draw_polyline(PackedVector2Array([pp,Vector2(midx,pp.y),Vector2(midx,np.y),np]),lc,3.0,true)
    draw_circle(np,3.2,lc)
 # 节点卡片：4 种清晰状态
 for nd in tech_tree.NODES:
  var id=str(nd.id)
  var x=int(colx[int(nd.tier)])
  var y=int(rowy[int(nd.branch)])
  var r=Rect2(x,y,268,72)
  var is_done=tech_tree.has(f,id)
  var is_res=tech_tree.researching(f,id)
  var miss=tech_tree.missing(f,id)
  var hov=r.has_point(mouse)
  if is_done:
   card(x,y,268,72,"paper_card")
   draw_rect(Rect2(x+.75,y+.75,266.5,70.5),JADE,false,2.2)
  elif is_res:
   card(x,y,268,72,"paper_card_sel")
   draw_rect(Rect2(x+.5,y+.5,267,71),GOLD,false,2.6)
  elif miss.is_empty():
   hot.append([r,"tech_start:"+id])
   card(x,y,268,72,"paper_card_hover" if hov else "paper_card")
  else:
   card(x,y,268,72,"paper_soft")
   draw_rect(Rect2(x,y,268,72),Color(0.45,0.42,0.38,0.20))
  var bc=bcol[int(nd.branch)]
  if miss.is_empty() or is_done or is_res:draw_rect(Rect2(x+10,y+10,3,14),bc)
  txt(tech_tree.BRANCH[int(nd.branch)]+" · "+colnames[int(nd.tier)],x+19,y+17,10,bc if (miss.is_empty() or is_done or is_res) else DIM)
  txt(str(nd.name),x+12,y+38,15,JADE if is_done else (GOLD if is_res else (PAPER if miss.is_empty() else DIM)),0,true)
  if is_done:
   txt("✓ 已研",x+256,y+38,13,JADE,2)
   txt("效果已生效",x+12,y+60,11,DIM)
  elif is_res:
   txt("在研",x+256,y+38,12,GOLD,2)
   bar(x+12,y+48,244,6,tech_tree.progress(f),GOLD)
   txt("剩余 %d 秒"%ceili(float(me.get("tech_clock",0.0))),x+256,y+65,10,GOLD,2)
  elif miss.is_empty():
   txt("%d 金"%int(nd.cost),x+256,y+38,13,GOLD,2)
   txt("基础 %d 秒 · 点击开研"%int(nd.time),x+12,y+60,11,DIM)
  else:
   txt("锁定",x+256,y+38,12,DIM,2)
   txt("需前置："+" + ".join(miss),x+12,y+60,11,DIM)
  if hov:
   var rows=[str(nd.desc),"费用 %d 金  ·  基础耗时 %d 秒"%[int(nd.cost),int(nd.time)]]
   if nd.req.is_empty():rows.append("前置：无")
   else:
    var names=[]
    for rq in nd.req:names.append(str(tech_tree.node(rq).name)+("（已研）" if tech_tree.has(f,rq) else "（未研）"))
    rows.append("前置："+" + ".join(names))
   if rate>0.0:rows.append("按当前全国科研速度 %.2f / 秒，预计 %d 秒完成"%[rate,ceili(float(nd.time)/maxf(0.01,rate))])
   else:rows.append("尚无城市 / 研究所提供科研速度")
   rows.append("状态："+("已研" if is_done else ("在研" if is_res else ("可研 · 点击开研" if miss.is_empty() else "锁定"))))
   inspect_number(r,str(nd.name)+"  ·  "+str(int(nd.cost))+" 金",rows)
 # 右侧图例
 card(1140,178,110,126,"paper_soft")
 txt("图例",1152,198,12,GOLD,0,true)
 txt("✓ 已研",1152,222,11,JADE)
 txt("● 在研",1152,242,11,GOLD)
 txt("○ 可研",1152,262,11,PAPER)
 txt("× 锁定",1152,282,11,DIM)
 # 底部：古龙遗迹学者横栏
 card(130,530,1120,136,"paper_card")
 draw_rect(Rect2(133,540,3,114),Color("0f5f5c88"))
 sigil(10,166,562,26)
 txt("古龙遗迹学者",186,562,16,GOLD,0,true)
 txt("本国成果  %d     世界论文  %d     学界里程碑  %d/3"%[s.results,s.papers,int(s.get("paper_tier",0))],356,562,14,JADE)
 inspect_number(Rect2(130,536,1120,34),"古龙遗迹学者",["每名在岗学者每秒提交 1 篇；每 20 篇本国成果获得 1 份证据。","世界论文 100 / 250 / 500 篇触发全提瓦特回响：全国科研 +8% / +16% / +24%，对天理增伤 +6% / +12% / +18%。","地脉共鸣（ele_2）使遗迹学者论文产出 +25%。"])
 var known=known_ruins()
 if known.is_empty():
  txt("尚未发现古龙遗迹。亲自前往远离首都的荒野探索，发现后即可在此一键派遣学者。",146,612,14,JADE)
 else:
  if ruin_id not in known:ruin_id=known[0]
  var msg=""
  for u in s.units:
   if u.kind=="scholar" and u.f==s.who and u.target==ruin_id:
    msg="返程中" if u.back else ("研究中 · 每秒 1 篇" if u.p.distance_to(u.dest)<3 else "赶路中")
  button("cycle_ruin",NAMES[ruin_id]+"遗迹  ›",146,596,150,38,false,false,13)
  var has_city=false
  for cc in homes(s.who):
   if cc.pop>=2:has_city=true
  var can_sp=has_city and me.r[0]>=SCHOLAR_GOLD and msg==""
  button("tech_scholar","派遣学者  %d 金"%SCHOLAR_GOLD,304,596,186,38,false,true,14,not can_sp)
  if not can_sp:
   var why="已在研究" if msg!="" else ("尚无城市" if not has_city else "金币不足")
   inspect_number(Rect2(304,596,186,38),"派遣学者",[why,"自动从人口最充裕的己方城市派出（至少保留 1 名居民）。","无地降临者可在友邦市政厅「资助学者」。"])
  else:
   inspect_number(Rect2(304,596,186,38),"派遣学者",["自动从人口最充裕的己方城市派出（至少保留 1 名居民）。","每 20 篇成果得 1 份证据；研究进度可在遗迹页召回。"])
  button("tech_inspect","进度与召回",498,596,130,38,false,false,13)
  txt(msg if msg!="" else "选择已发现遗迹后点击「派遣学者」，自动从人口最充裕的己城出人。",644,604,12,DIM)
  txt("无地降临者仍可前往友邦市政厅「资助学者」。",644,628,12,DIM)

# ============================ 左侧「军队」→ 全国军务（征募与雇佣 / 现役军令） ============================
func army_desk():
 if army_tab==1:
  army_view()
  return
 wide_frame("全国军务   /   征募与雇佣",13)
 paper_mode=false
 txt("国库  %d 金"%me.r[0],540,78,15,GOLD,2)
 resource_tip(0,Rect2(400,62,150,32))
 paper_mode=true
 drawer_header_btn(DRAWER_WIDE,"army_tab0","征募与雇佣",202,140,true,false,14)
 drawer_header_btn(DRAWER_WIDE,"army_tab1","现役军令",62,132,false,false,14)
 recruit_view()

func recruit_block(c,kind):
 if c==null:return "城市无效"
 if kind==12:
  if c.hp<=0 or c.f==9:return "城市不可用"
  if c.f<8 and enemy(s.who,c.f):return "交战中"
  if slots_used(c)>=beds(c):return "驻军名额已满（%d/%d），增建兵营可增加 5 个名额"%[slots_used(c),beds(c)]
  if me.r[0]<MERC_PRICE:return "金币不足（需 %d，现有 %d）"%[MERC_PRICE,int(me.r[0])]
  return ""
 if kind not in [10,11]:return "未知兵种"
 if c.f!=s.who:return "仅可在己方城市训练"
 if c.hp<=0:return "城市不可用"
 if c.build[5]<1:return "需要先建兵营"
 if slots_used(c)>=beds(c):return "驻军名额已满（%d/%d），增建兵营可增加 5 个名额"%[slots_used(c),beds(c)]
 if c.pop<2:return "人口不足（需至少保留 1 名居民）"
 var cost=expense(kind)
 for j in 4:
  if me.r[j]<cost[j]:return ("金币" if j==0 else GOODS[j])+"不足（需 %d，现有 %d）"%[cost[j],int(me.r[j])]
 return ""

func recruit_eta(c,kind):
 if kind==12:return 0
 var w={kind=kind,cost=0,time=industry.price(kind,1),total=industry.price(kind,1),hold=false}
 return industry.eta(c,w)

func recruit_cities():
 var arr=homes(s.who).duplicate()
 if army_focus_city>=0 and army_focus_city<s.cities.size():
  var fc=s.cities[army_focus_city]
  if fc.hp>0 and fc.f<8 and not enemy(s.who,fc.f):
   arr.erase(fc)
   arr.push_front(fc)
 if arr.is_empty():
  for c in s.cities:
   if c.build[5]>=1 and c.hp>0 and c.f<8 and c.f!=s.who and not enemy(s.who,c.f):arr.append(c)
 return arr

func recruit_view():
 var kinds=[10,11,12]
 var unames=["正规步兵","正规弓兵","雇佣步兵"]
 var roles=["近战 · 前排承伤","远程 · 可配元素箭","即刻到岗 · 不占人口"]
 # 上半区：3 张横排兵种卡
 for i in 3:
  var kind=int(kinds[i])
  var x=130+i*372
  var y=124
  var r=Rect2(x,y,356,138)
  hot.append([r,"army_kind:"+str(kind)])
  var sel=army_kind==kind
  card(x,y,356,138,"paper_card_sel" if sel else ("paper_card_hover" if r.has_point(mouse) else "paper_card"))
  if sel:draw_rect(Rect2(x+3,y+3,350,132),Color("0f5f5c"),false,2.0)
  if kind==12:sigil(13,x+36,y+40,32)
  else:soldier(s.who,kind-10,Vector2(x+38,y+92),1.12)
  txt(unames[i],x+68,y+30,18,GOLD if sel else JADE,0,true)
  txt(roles[i],x+68,y+52,12,DIM)
  var lines=[]
  if kind==12:
   lines=["造价 90 金  ·  不占人口，立刻到岗驻防","维护 6 金 3 粮 / 日  ·  占 1 个驻军名额"]
  else:
   var cost=expense(kind)
   lines=["造价 %d 金 / %d 粮 / %d 木 / %d 矿  ·  消耗 1 人口"%[cost[0],cost[1],cost[2],cost[3]],"维护 3 金 3 粮 / 日  ·  "+("近战定位" if kind==10 else "远程定位（可配元素箭）")]
  for li in lines.size():
   if kind==12:txt(lines[li],x+16,y+80+li*20,12,PAPER)
   else:txt(lines[li],x+62,y+79+li*20,11,PAPER)
  var el=wrap_px(("不享 Lv.5 精锐词条；可在友邦兵营随行雇佣。" if kind==12 else "Lv.5 精锐："+battle.elite_name(s.who)+"（"+battle.elite_desc(s.who)+"）"),320,11)
  txt(el[0],x+16,y+122,11,JADE)
  inspect_number(r,unames[i],lines+[el[0]])
 # 汇总条
 var payroll=trade.ledger(s.who)
 var cnt=troops(s.who).size()
 card(130,276,1120,36,"paper_soft")
 txt("全国现役  %d 队"%cnt,146,294,14,JADE,0,true)
 txt("日军饷  %d 金"%int(payroll.army+payroll.merc),300,294,14,GOLD)
 txt("日军粮  %d 粮"%int(cnt*3),470,294,14,GOLD)
 inspect_number(Rect2(130,276,430,36),"全国军务汇总",["正规军每日 3 金，雇佣兵每日 6 金；每名士兵每日消耗 3 粮。","训练与建造可同时进行；训练速度受兵营等级、军事要塞方针与军阵操典影响。"])
 var landless=homes(s.who).is_empty()
 if landless:
  txt("尚未建国：可前往星渡城和平接管建国，或在友邦城市兵营随行雇佣。",600,294,12,JADE)
  button("capital","前往星渡城建国",1110,279,132,30,false,true,12)
 else:
  txt("已选兵种：%s"%unames[kinds.find(army_kind)],600,294,14,PAPER)
  txt("点击下方城市行按钮下单",1236,294,12,DIM,2)
 # 下半区：选择目标城市（支持翻页）
 var cities=recruit_cities()
 txt("目标城市  ·  兵营 / 驻军名额 / 在训 / 可用人口 / 预计耗时",132,336,12,DIM)
 var pages=maxi(1,ceili(cities.size()/7.0))
 recruit_page=clampi(recruit_page,0,pages-1)
 for i in 7:
  var n=recruit_page*7+i
  if n>=cities.size():break
  var c=cities[n]
  var y=350+i*42
  var row=Rect2(130,y,1120,37)
  card(130,y,1120,37,"paper_card_hover" if row.has_point(mouse) and c.f==s.who else "item")
  if c.idx==army_focus_city:draw_rect(Rect2(131,y+.5,1118,36),Color("d9a441"),false,2.0)
  draw_rect(Rect2(133,y+8,3,21),colour(c.f))
  txt(CAPS[c.idx],146,y+19,14,JADE if c.f==s.who else PAPER,0,true)
  txt("兵营 Lv.%d"%c.build[5],276,y+19,12,DIM)
  txt("名额 %d / %d"%[slots_used(c),beds(c)],390,y+19,13,PAPER)
  txt("在训 %d"%[pending(c,10)+pending(c,11)],522,y+19,12,DIM)
  txt("人口 %d"%c.pop,622,y+19,13,PAPER)
  var eta=recruit_eta(c,army_kind)
  txt("立刻到岗" if army_kind==12 else ("约 %d 秒"%eta if eta>0 else "—"),722,y+19,13,JADE)
  var btn=Rect2(1084,y+3,156,31)
  if c.f==s.who:
   var block=recruit_block(c,army_kind)
   var label="在此雇佣" if army_kind==12 else "在此训练"
   button(("rec_hire:" if army_kind==12 else "rec_train:%d:"%army_kind)+str(c.idx),label,1084,y+3,156,31,false,army_kind!=12,13,block!="")
   if block!="":inspect_number(btn,label+"  ·  条件不足",[block])
   else:
    if army_kind==12:inspect_number(btn,"在此雇佣  ·  "+CAPS[c.idx],["立刻到岗驻防，不占人口，花费 90 金。","每日维护 6 金、3 粮；占 1 个驻军名额。"])
    else:inspect_number(btn,"在此训练  ·  "+CAPS[c.idx],["消耗 1 人口，费用 %d 金 / %d 粮 / %d 木 / %d 矿。"%expense(army_kind),"预计 %d 秒完成（受训练速度加成）。"%eta])
  else:
   var eblock=""
   if c.build[5]<1:eblock="需要先建兵营"
   elif slots_used(c)>=beds(c):eblock="驻军名额已满（%d/%d）"%[slots_used(c),beds(c)]
   elif me.r[0]<MERC_PRICE:eblock="金币不足（需 %d）"%MERC_PRICE
   elif roster_army().size()>=FOLLOW_LIMIT:eblock="随从部队已满（%d 队）"%FOLLOW_LIMIT
   button("rec_escort:"+str(c.idx),"随行雇佣 90 金",1084,y+3,156,31,false,false,12,eblock!="")
   if eblock!="":inspect_number(btn,"随行雇佣  ·  条件不足",[eblock])
   else:inspect_number(btn,"随行雇佣  ·  "+CAPS[c.idx],["不扣当地人口，占当地 1 个驻军名额，花费 90 金。","立刻加入随从编队并跟随主角。"])
 if cities.is_empty():
  card(130,350,1120,140,"paper_card")
  txt("暂无可征募的城市。",690,406,16,DIM,1)
  if landless:txt("前往星渡城和平接管建国，或靠近友邦城市兵营按 F 使用随行雇佣。",690,440,13,JADE,1)
 # 翻页
 if recruit_page>0:button("army_cpage:"+str(recruit_page-1),"上一页",984,652,110,32,false,false,13)
 if recruit_page<pages-1:button("army_cpage:"+str(recruit_page+1),"下一页",1104,652,110,32,false,false,13)
 txt("第 %d / %d 页"%[recruit_page+1,pages],940,668,12,DIM,1)
 txt("训练与建造可同时进行；悬停按钮可查看预计耗时与拦截原因。",132,660,12,DIM)

func scholar_controls(c,y0=282):
 card(130,y0,624,102,"paper_card")
 txt("遗迹成果  %d     世界论文  %d     学界里程碑 %d/3"%[s.results,s.papers,int(s.get("paper_tier",0))],144,y0+24,14,GOLD)
 inspect_number(Rect2(130,y0,624,40),"遗迹成果",["每名在岗学者每秒提交 1 篇。","每 20 篇本国成果可获得 1 份证据。","世界论文 100 / 250 / 500 篇触发全提瓦特回响。"])
 var known=known_ruins()
 if known.is_empty():txt("尚未发现古龙遗迹。亲自前往远离首都的荒野探索。",144,y0+68,15,JADE)
 else:
  if ruin_id not in known:ruin_id=known[0]
  button("cycle_ruin",NAMES[ruin_id]+"遗迹  ›",144,y0+48,150,40)
  button("scholar","平民转学者并派遣  200 金",302,y0+48,252,40,false,true)
  button("inspect","进度与召回",562,y0+48,180,40)
 card(130,y0+112,624,42,"paper_soft")
 txt("科技「晶核工坊」解锁后，每座在岗冶矿厂每 5 天产出 1 枚元素结晶。",144,y0+133,14,JADE)
 inspect_number(Rect2(130,y0+112,624,42),"元素结晶",["全局科技树「工业与筑城」分支的晶核工坊（ind_3）解锁产出。","每座在岗冶矿厂每 5 天产出 1 枚。"])

func ruin_view():
 heading(NAMES[ruin_id]+"    /    古龙遗迹")
 if ruin_back==32:header_btn("back_tech","返回科技树",760,136)
 elif hall>=0:header_btn("municipal","市政首页",760,136)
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
 # 顶部结晶横幅（v1.0-rc2 压缩高度，为底部圣遗物兑换条留位）
 draw_style_box(ui["paper_card"],Rect2(329,152,618,48))
 draw_rect(Rect2(332,162,3,28),Color("0f5f5caa"))
 txt("元素结晶",346,164,11,GOLD)
 txt(str(s.crystals),346,185,20,JADE)
 txt("来自宝箱、巢穴、耕地机与晶核工坊；在此兑换觉醒、元素箭、淬炼、天理抗性与圣遗物套装。",420,176,11,DIM)
 var cw=303.0
 var ch=132.0
 # 1 定向觉醒
 var x=329.0
 var y=208.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(11,x+24,y+22,26)
 txt("定向觉醒神之眼",x+44,y+22,14,GOLD)
 txt("为所选或首支未觉醒部队定向觉醒",x+12,y+48,11,DIM)
 txt("+45 生命上限，普攻附带元素",x+12,y+64,11,DIM)
 txt("定向觉醒可凑齐双元素编队共鸣",x+12,y+80,11,JADE)
 txt("消耗 30 结晶",x+12,y+114,12,JADE)
 var target=null
 for u in troops(s.who):
  if not u.vision and (u.uid==selected or target==null):target=u
 button("crystal_awaken",("觉醒  #"+str(target.uid)) if target!=null else "暂无可觉醒单位",x+162,y+100,130,28,target!=null,s.crystals>=30 and target!=null,12)
 # 2 元素箭
 x=644.0
 y=208.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(2,x+24,y+22,26)
 txt("合成元素箭",x+44,y+22,14,GOLD)
 txt("5 结晶 / 支 · 供弓兵或英雄使用（计入编队元素）",x+12,y+44,11,DIM)
 for i in 4:
  var it=6+i
  var bx=x+12+(i%2)*141
  var by=y+56+floori(i/2.0)*34
  button("crystal_arrow:"+str(it),ITEMS[it]+" ×%d"%s.bag[it],bx,by,132,29,s.bag[it]>0,false,12,s.crystals<5)
 # 3 西风淬炼
 x=329.0
 y=348.0
 var wf=int(s.get("wf_rank",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(0,x+24,y+22,26)
 txt("西风淬炼",x+44,y+22,14,GOLD)
 txt("每级：西风武器攻击 +6、西风甲防御 +6",x+12,y+46,11,DIM)
 txt("需至少持有一件西风装备",x+12,y+62,11,DIM)
 for k in 3:draw_circle(Vector2(x+18+k*17,y+104),4.5,GOLD if k<wf else Color("c9b48d"))
 txt("Lv.%d / 3"%wf,x+64,y+104,11,DIM)
 button("crystal_forge","淬炼 · 12",x+166,y+90,126,30,wf>=3,false,12,s.crystals<12 or wf>=3)
 # 4 天理抗性
 x=644.0
 y=348.0
 var ward=int(s.get("ward",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(7,x+24,y+22,26)
 txt("天理抗性",x+44,y+22,14,GOLD)
 txt("每级：己方受到天理阵营伤害 −7%",x+12,y+46,11,DIM)
 txt("当前减免 %d%%"%((ward*7)),x+12,y+62,11,DIM)
 for k in 3:draw_circle(Vector2(x+18+k*17,y+104),4.5,GOLD if k<ward else Color("c9b48d"))
 txt("Lv.%d / 3"%ward,x+64,y+104,11,DIM)
 button("crystal_ward","强化 · 20",x+166,y+90,126,30,ward>=3,false,12,s.crystals<20 or ward>=3)
 # 5 圣遗物套装兑换（25 结晶定向兑换未解锁套装；已解锁点击装备/卸下）
 draw_style_box(ui["paper_soft"],Rect2(329,488,618,58))
 txt("圣遗物套装  ·  25 结晶定向兑换未解锁套装 / 点击已解锁套装装备",342,502,11,GOLD)
 for i in progression.RELICS.size():
  var rel=progression.RELICS[i]
  var unlocked=progression.relic_unlocked(i)
  var active=progression.has_relic(i)
  var bx=336+i*101
  button("crystal_relic:"+str(i),str(rel.name) if unlocked else ("兑换 "+str(rel.name)),bx,510,98,30,active,false,12,(not unlocked and s.crystals<progression.RELIC_COST))
  inspect_number(Rect2(bx,510,98,30),str(rel.name)+("  ·  已装备" if active else ("  ·  已解锁" if unlocked else "  ·  25 结晶兑换")),[str(rel.desc)])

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
 drawer_frame(DRAWER_NARROW,"市政市场    /    "+CAPS[city],11)
 drawer_header_btn(DRAWER_NARROW,"municipal","市政首页",62,124,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 var tx=130
 if c.f==s.who:
  button("market","自动商路",tx,116,118,36,sub==4)
  tx+=124
 button("manual_trade","资源买卖",tx,116,118,36,sub==0)
 tx+=124
 button("equipment_shop","装备交易",tx,116,118,36,sub==1)
 pill("%.1f 金"%me.r[0],738,134,GOLD,13,2)
 resource_tip(0,Rect2(632,116,112,36))
 if sub==4:
  routes_panel(c)
  return
 if sub==0:
  orders_panel(c)
  return
 button("shop_next","基础装备  ›" if shop_page else "箭矢与坐骑  ›",498,116,128,36,false,false,13)
 for row in 5:
  var j=row+6 if shop_page else BASICS[row]
  var y=166+row*60
  var r=Rect2(130,y,624,52)
  card(130,y,624,52,"item_hover" if r.has_point(mouse) else "item")
  if j<6:tile(16+j,Vector2(162,y+34),.72)
  elif j<10:
   var col=colour([5,4,6,2][j-6])
   draw_line(Vector2(152,y+34),Vector2(174,y+12),col,3)
   draw_line(Vector2(162,y+12),Vector2(175,y+12),col,3)
   draw_line(Vector2(175,y+11),Vector2(175,y+24),col,3)
  else:pill("骑",162,y+26,GOLD,13,1)
  txt(ITEMS[j],194,y+18,15,PAPER)
  txt(INFO[j],194,y+38,12,DIM)
  inspect_number(r,ITEMS[j],[INFO[j],"购入 %d 金    出售 %d 金"%[COSTS[j],int(COSTS[j]/2)]])
  if j in [4,5] and s.results<(j-3)*20:
   pill("需遗迹成果 %d"%((j-3)*20),738,y+26,GOLD,12,2)
   continue
  txt("×%d"%s.bag[j],470,y+26,15,JADE)
  button("buy"+str(j),"购入 "+str(COSTS[j]),516,y+7,108,38)
  button("sell"+str(j),"出售 "+str(COSTS[j]/2),630,y+7,108,38)
 txt("I 打开自己的装备栏，靠近友军按 F 分配装备。",132,486,14,GOLD)

func equipment():
 var u=by_id.get(equip_id)
 if u==null:return
 heading("个人物品栏    /    装备")
 # 顶部：角色状态 + 6 颗命之座星芒（v1.0-rc2）
 card(328,152,622,46,"paper_soft")
 txt("生命 %d / %d   精通 %d   护盾 %d   附着 %s"%[u.hp,u.maxhp,battle.mastery(u),u.shield,ELE[u.mark] if u.mark>=0 else "无"],342,174,11,JADE)
 var clv=progression.constellation()
 txt("星辉 %d  C%d/6"%[int(s.starlight),clv],734,173,11,GOLD,2)
 for i in 6:
  var cx=754.0+i*31.0
  var cy=172.0
  var lit=i<clv
  var sr=Rect2(cx-12,cy-13,24,26)
  if lit:
   draw_circle(Vector2(cx,cy),10.5,Color("ffce7833"))
   ring(Vector2(cx,cy),10.0,Color("ffce78"))
   mark(cx,cy,Color("ffe3a3"),7)
   mark(cx,cy,Color("fff8e8"),3)
  else:
   draw_circle(Vector2(cx,cy),7.5,Color("071920aa"))
   draw_arc(Vector2(cx,cy),7.5,0,TAU,20,Color("6f8a8a"),1.4,true)
   mark(cx,cy,Color("6f8a8a"),3)
  var need=int(progression.CONSTELLATION_NEED[i])
  var rows=["%s"%progression.CONSTELLATION_DESC[i],"解锁需要星辉 %d（当前 %d）"%[need,int(s.starlight)]]
  if lit:rows.append("已解锁")
  inspect_number(sr,"C%d · %s"%[i+1,progression.CONSTELLATION_NAMES[i]],rows)
 # 三件装备（压缩为 40px 行，为圣遗物栏腾出空间）
 for j in 3:
  var y=204+j*44
  var it=u.gear[j]
  var label=["武器","铠甲","战靴"][j]
  card(328,y,622,40,"paper_card")
  pill(label,342,y+20,GOLD,12,0)
  if it>=0:
   if it>=11:sprite91(it+1,Vector2(418,y+22),29)
   else:tile(16+it,Vector2(418,y+36),.60)
   txt(ITEMS[it],452,y+14,14,PAPER)
   txt(INFO[it],452,y+30,11,DIM)
   inspect_number(Rect2(392,y,436,40),ITEMS[it],[INFO[it]])
   button("remove"+str(j),"卸下",848,y+5,92,30,false,false,13)
  else:txt("未装备",410,y+20,14,DIM)
 # 背包快速穿戴
 card(328,338,622,86,"paper_soft")
 for i in BASICS.size():
  var j=BASICS[i]
  inspect_number(Rect2(336+i*122,346,116,34),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,346,116,34,s.bag[j]>0,false,12)
 for i in WINDS.size():
  var j=WINDS[i]
  inspect_number(Rect2(336+i*122,386,116,34),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,386,116,34,s.bag[j]>0,false,12)
 pill("西风两件 · 移速 ×1.3" if wild.set_bonus(u) else "西风两件可加速 30%",938,403,JADE if wild.set_bonus(u) else DIM,11,2)
 # 6 套圣遗物套装：一键装备 / 卸下，悬停查看整套效果
 card(328,430,622,102,"paper_soft")
 txt("圣遗物套装  ·  整套生效（点击装备 / 卸下）",342,447,12,GOLD)
 txt("已解锁 %d / 6"%s.get("relic_sets",[]).size(),936,447,11,DIM,2)
 for i in progression.RELICS.size():
  var rel=progression.RELICS[i]
  var unlocked=progression.relic_unlocked(i)
  var active=progression.has_relic(i)
  var col=i%3
  var row=floori(i/3.0)
  var rx=336+col*202
  var ry=452+row*34
  button("relic_equip"+str(i),("◆ " if active else "")+"%s · %s"%[str(rel.name),str(rel.tag)],rx,ry,196,30,active,false,12,not unlocked)
  var rows2=[str(rel.desc)]
  if active:rows2.append("当前已装备 · 点击卸下")
  elif unlocked:rows2.append("已解锁 · 点击装备")
  else:rows2.append("未解锁 · 可在结晶工坊用 %d 结晶定向兑换"%progression.RELIC_COST)
  inspect_number(Rect2(rx,ry,196,30),str(rel.name)+"（%s）"%str(rel.tag),rows2)
 txt("防御 %d  ·  元素箭与战马在编队中分配  ·  星辉来自击败敌人 / 清剿 / 悬赏 / 危机 / 遗迹与启示之花"%wild.defense(u),331,545,11,DIM)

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
 drawer_frame(DRAWER_NARROW,CAPS[city]+"   /   组建拓城队",1)
 drawer_header_btn(DRAWER_NARROW,"municipal","市政首页",62,124,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 card(130,116,624,142,"paper_card")
 piece(1,Vector2(214,240),2.7)
 txt("迁出 32 人",330,148,22,GOLD,0,true)
 txt("原城留守 %d 人   ·   至少保留 8 人"%maxi(0,c.pop-32),330,186,15)
 txt("已有 %d 城  /  上限 8    ·    同时仅能派出一支拓城队"%homes(s.who).size(),330,222,14,DIM)
 for j in 4:
  var x=130+j*158
  card(x,272,150,80,"paper_card")
  sigil(j,x+24,296,24)
  txt(GOODS[j],x+44,296,13,DIM)
  inspect_number(Rect2(x,272,150,80),GOODS[j]+"  ·  拓城队",["国库 %d    携带 %d"%[me.r[j],towns.CARGO[j]],"派出后余量 %d"%int(me.r[j]-towns.CARGO[j])])
  txt("%d  /  %d"%[me.r[j],towns.CARGO[j]],x+14,332,19,JADE if me.r[j]>=towns.CARGO[j] else RED)
 card(130,366,624,50,"paper_soft")
 txt("新城仅有市政厅。悬停查看选址条件（距普通城≥600，距首都≥700，距己城≤2350）。",144,391,14,DIM)
 inspect_number(Rect2(130,366,624,50),"开拓条件",["距普通城至少 600，距首都至少 700。","距己方城市至多 2350。"])
 txt("携带 4 天口粮，先建农场与住宅",132,452,15,JADE)
 if homes(s.who).size()>=8:
  txt("已达建城上限",442,512,16,GOLD,1)
  return
 button("embark","派出拓城队" if towns.convoy(s.who)==null else "已有队伍在外",282,508,320,48,false,true,16)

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
 txt(flash if show_for>0 else "WASD 移动视角    ·    左键确认    ·    右键或 Esc 取消    ·    滚轮缩放    ·    完成后返回城市视图",640,674,15,RED if show_for>0 else PAPER,1)

func tasks_view():
 var c=s.cities[city]
 drawer_frame(DRAWER_NARROW,CAPS[city]+"  /  施工进度",9)
 drawer_header_btn(DRAWER_NARROW,"backworks","返回",62,96,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 card(130,116,624,38,"paper_soft")
 sigil(4,148,135,22)
 txt("日生产力 %.1f"%industry.power(c),172,135,15,JADE)
 production_tip(c,Rect2(130,116,185,38))
 txt("施工 %d / %d     训练独立进行"%[work_used(c),capacity(c)],738,135,14,DIM,2)
 if c.works.is_empty():
  card(162,240,560,100,"paper_card")
  txt("暂无施工和训练任务",442,290,17,DIM,1)
 for j in 7:
  var index=works_page*7+j
  if index>=c.works.size():break
  var w=c.works[index]
  var y=170+j*50
  var id=str(index)
  card(130,y,624,44,"item")
  txt(towns.name(w.kind),142,y+22,14,PAPER)
  var frac=clampf(1-w.time/w.total,0,1)
  txt("%d%%"%floori(frac*100),310,y+17,13,GOLD,1)
  bar(276,y+28,86,4,frac,JADE)
  inspect_number(Rect2(132,y,280,44),towns.name(w.kind),["剩余 %.1f / %.1f"%[w.time,w.total],"时间按当前速度估算，优先工程分得 75% 产能。"])
  var eta=industry.eta(c,w)
  txt("已暂停" if w.get("paused",false) else ("等待" if w.hold else (clockstr(eta) if eta>0 else "停工")),412,y+22,13,JADE,1)
  button("v:rush:"+id,"优先",448,y+6,86,32,w.get("urgent",false),false,13)
  button("v:pause:"+id,"继续" if w.get("paused",false) else "暂停",542,y+6,86,32,false,false,13)
  button("v:cancel:"+id,"取消",636,y+6,98,32,false,false,13)
 txt("优先工程分得 75% 产能，取消退还未完成部分。",132,572,13,DIM)
 if works_page>0:button("workprev","上一页",520,540,100,38,false,false,14)
 if (works_page+1)*7<c.works.size():button("worknext","下一页",632,540,100,38,false,false,14)

func soil_tip():
 if not soil_view or tab>=0 or mouse.y<62 or mouse.y>(720 if observing else 610) or current_rail_rect().has_point(mouse) or news_rect().has_point(mouse):return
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
 drawer_frame(DRAWER_NARROW,"国家财政    /    "+NAMES[s.who],14)
 if finance_from==8:drawer_header_btn(DRAWER_NARROW,"municipal","返回市政厅",62,132,false,false,13)
 else:drawer_header_btn(DRAWER_NARROW,"trade_list","商路总览",62,124,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 var net=b.net+b.trade
 for i in 3:
  var x=130+i*212
  var rect=Rect2(x,118,200,82)
  card(x,118,200,82,"paper_card_hover" if rect.has_point(mouse) else "paper_card")
  txt(["国库余额","每日固定结余","预计七日后"][i],x+15,140,13,DIM)
  var num=[me.r[0],b.net,maxf(0,me.r[0]+7*net)][i]
  txt(("%+.1f" if i==1 else "%.1f")%num,x+15,176,24,RED if num<0 else (JADE if i==1 else GOLD))
  if i==0:resource_tip(0,rect)
  if i==1:inspect_number(rect,"每日固定结余",["固定收入 %.1f"%(b.tax+b.capital+b.market),"固定开支 %.1f"%(b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors),"不计商路回款和一次性消费。"])
  if i==2:inspect_number(rect,"七日后估算",["固定结余 %+.1f"%b.net,"近七日商路日均 %+.1f"%b.trade,"未扣除建设等一次性支出。"])
 var income=b.tax+b.capital+b.market
 var spent=b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors
 for j in 3:
  var y=214+j*52
  var r=Rect2(130,y,624,46)
  card(130,y,624,46,"item_hover" if r.has_point(mouse) else "item")
  sigil([14,12,13][j],156,y+23,28)
  var label=["每日固定收入","商路日均回款","每日固定支出"][j]
  txt(label,190,y+23,16)
  txt("%+.1f 金"%[income,b.trade,-spent][j],738,y+23,17,JADE if j<2 else RED,2)
  var rows=[["人口税收 +%.1f"%b.tax,"首都 +%.1f    市场 +%.1f"%[b.capital,b.market]],["近七日贸易回款的日均值。","结算时以商队实际返程为准。"],["正规军 −%.1f    雇佣兵 −%.1f"%[b.army,b.merc],"兵营、城墙和研究所 −%.1f"%b.buildings,"商人 −%.1f    学者 −%.1f"%[b.merchants,b.scholars],"总督 −%.1f"%b.governors]][j]
  inspect_number(r,label,rows)
 txt("连续欠薪 %d 天，请削减开支。"%me.arrears if me.arrears else "悬停查看收支明细",132,396,14,RED if me.arrears else DIM)
 tax_row(416)
 txt("全国税率    ·    "+TAX[me.tax],132,486,14,DIM)
 if finance_from==8:button("trade_list","商路总览",598,528,156,40,false,false,14)

func routes_summary():
 drawer_frame(DRAWER_NARROW,"商路总览",12)
 drawer_header_btn(DRAWER_NARROW,"finance_back","返回财政",62,124,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 var cs=homes(s.who)
 txt("出发城市",140,124,13,DIM)
 txt("商人去向",330,124,13,DIM)
 txt("往返次数",548,124,13,DIM,1)
 txt("累计收入",738,124,13,DIM,2)
 route_page=clampi(route_page,0,maxi(0,(cs.size()-1)/7))
 for i in 7:
  var n=route_page*7+i
  if n>=cs.size():break
  var c=cs[n]
  var u=trade.merchant(c)
  var y=146+i*52
  card(130,y,624,42,"item" if i%2==0 else "paper_soft")
  txt(CAPS[c.idx],142,y+22,15)
  txt(route_status(u),330,y+22,14,JADE if u!=null else DIM)
  if u!=null:
   txt(u.trips,548,y+22,14,PAPER,1)
   txt("%d 金"%u.earned,738,y+22,14,GOLD,2)
 txt("在本城市政市场招募商人、指派目的地或召回。",132,548,13,DIM)
 if route_page>0:button("route_prev","上一页",520,580,100,38,false,false,14)
 if 7*(route_page+1)<cs.size():button("route_next","下一页",632,580,100,38,false,false,14)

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
 card(130,164,624,74,"paper_card")
 txt(CAPS[c.idx]+"   ·   一级集市",146,188,16,GOLD)
 txt("每日收入 %.1f 金     商人 %d / 1"%[income[2],int(u!=null)],146,218,14)
 pill(route_status(u),340,188,JADE if u!=null else DIM,12,0)
 inspect_number(Rect2(130,164,624,74),"市政市场",["商人每日维护 1 金、1 粮。","市场收入受人口及满意度影响。"])
 if u==null:button("merchant_new","招募 · 30 金 1 人",574,180,160,42,false,true,14)
 elif u.target>=0 and not u.returning_trade:button("merchant_home","召回商人",574,180,160,42)
 elif u.target<0:button("merchant_retire","转回平民",574,180,160,42)
 if u!=null and (u.target>=0 or u.back):
  var d=s.cities[u.target] if u.target>=0 else c
  card(130,250,624,214,"paper_soft")
  txt("已完成 %d 趟       累计回款 %d 金       生命 %d / %d"%[u.trips,u.earned,u.hp,u.maxhp],146,286,16,PAPER)
  if d!=c:
   var quote=trade.quote(c,d)
   txt("预计往返 %.1f 天     本趟 %d 金"%[quote.seconds/DAY,u.claim if u.returning_trade else u.price],146,332,16,GOLD)
   inspect_number(Rect2(140,312,604,44),"本趟商路",["距离系数 ×%.2f"%quote.rate,"扣薪日均 %+.1f 金"%(u.price*DAY/maxf(quote.seconds,.1)-1) if not u.returning_trade else "正在召回"])
  txt("随车粮食 %.1f     ·     安全返城后结算"%u.shipment,146,378,15,JADE)
  txt("国内往返自动调粮，按路程、两地口粮与在途存粮决定数量。",146,420,14,DIM)
  button("find_merchant","查看位置",132,484,170,40,false,false,14)
  return
 var options=route_choices(c)
 route_page=clampi(route_page,0,maxi(0,(options.size()-1)/4))
 for i in 4:
  var n=route_page*4+i
  if n>=options.size():break
  var d=options[n]
  var q=trade.quote(c,d)
  var y=252+50*i
  var r=Rect2(130,y,624,45)
  card(130,y,624,45,"item_hover" if r.has_point(mouse) else "item")
  txt(CAPS[d.idx],142,y+22,15,PAPER)
  txt(NAMES[d.f]+" · "+q.relation,262,y+22,13,DIM)
  txt("%.1f 天"%(q.seconds/DAY),406,y+22,14)
  txt("%+.1f 金 / 日"%(q.amount*DAY/maxf(q.seconds,.1)-1),590,y+22,14,JADE,2)
  inspect_number(Rect2(130,y,470,45),CAPS[d.idx]+"  ·  "+q.relation,["往返 %.1f 天    回款 %d 金"%[q.seconds/DAY,q.amount],"距离系数 ×%.2f"%q.rate,"日均收益已扣工资，不含招募费。"])
  if not trade.valid(c,d):pill("交战中",686,y+22,RED,12,1)
  elif u==null:txt("招募后指派",686,y+22,13,DIM,1)
  else:button("route_to_"+str(d.idx),"开通商路",608,y+5,136,35,false,false,14)
 if options.is_empty():txt("暂无已知城市可供通商",142,320,16,DIM)
 txt("国内自动调粮。悬停查看单趟收益。",132,560,13,DIM)
 if route_page>0:button("route_prev","上一页",520,556,100,38,false,false,14)
 if 4*(route_page+1)<options.size():button("route_next","下一页",632,556,100,38,false,false,14)

func orders_panel(c):
 for i in 7:button("nation"+str(i),NAMES[i],130+i*90,164,84,34,i==nation)
 if nation==s.who or homes(nation).is_empty() or enemy(nation,s.who):
  card(130,220,624,120,"paper_soft")
  txt("请选择仍然独立且未交战的其他国家。",442,280,16,DIM,1)
  return
 card(130,214,624,48,"paper_soft")
 txt("交易数量",146,238,14,DIM)
 for j in 3:
  var count=[10,20,50][j]
  button("qty_"+str(count),str(count),230+j*72,220,66,34,count==trade_quantity)
 txt("每种资源按所选数量报价",738,238,13,DIM,2)
 for j in range(1,4):
  var y=276+(j-1)*62
  card(130,y,624,54,"item")
  sigil(j,146,y+27,24)
  txt("%s   %.1f"%[GOODS[j],me.r[j]],168,y+27,15)
  button("export_"+str(j),"卖出   +%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,false),352,y+8,190,38)
  button("import_"+str(j),"买入   −%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,true),550,y+8,194,38)
 txt("委托货车单次往返，不占商人名额。货物或货款先扣，返程后入库。",132,486,13,DIM)
 txt("成交时对方支付或交货。商队遭截击将丢失所载财物。",132,512,13,GOLD)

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

const SIDE_ENTRIES=[["v:cities","城  市",8],["v:build","建  造",9],["v:army","军  队",13],["v:science","科  研",10],["v:talents","人  才",15],["v:foreign","外  交",12]]
const SIDE_PANEL=RAIL_RECT
const SIDE_EXTRA=[["world","局势 V",31],["overview","全图 M",6],["tab3","纪事 L",3],["tab4","手册 H",4],["journal","见闻",28]]

func side_menu_rects():
 var arr=[]
 for j in SIDE_ENTRIES.size():
  arr.append(Rect2(12,94+j*42,82,36))
 return arr

func side_extra_rects():
 var arr=[]
 for j in SIDE_EXTRA.size():
  arr.append(Rect2(12,362+j*40,82,34))
 return arr

func side_active_key():
 match tab:
  33:return "v:cities"
  23,0,8:return "v:build"
  2:return "v:army"
  32:return "v:science"
  7:return "v:talents"
  1,25:return "v:foreign"
  31:return "world"
  6:return "overview"
  3:return "tab3"
  4:return "tab4"
  28:return "journal"
 return ""

func side_menu():
 var was=paper_mode
 paper_mode=false
 if not drawer:
  button("v:bar","政务  ›",6,54,72,34,false,false,13)
  paper_mode=was
  return
 draw_style_box(ui["glass"],SIDE_PANEL)
 button("v:bar","政务 ‹",12,60,82,28,true,false,12)
 var active=side_active_key()
 var rects=side_menu_rects()
 for j in SIDE_ENTRIES.size():
  var e=SIDE_ENTRIES[j]
  var r=rects[j]
  var on=str(e[0])==active
  button(e[0],"      "+e[1],r.position.x,r.position.y,r.size.x,r.size.y,on,false,13)
  sigil(int(e[2]),r.position.x+17,r.position.y+18,20)
  if on:draw_rect(Rect2(r.position.x+3,r.position.y+8,3,r.size.y-16),Color("ffe08a"))
 draw_rect(Rect2(14,352,78,1),Color("cfa86066"))
 var erects=side_extra_rects()
 for j in SIDE_EXTRA.size():
  var e=SIDE_EXTRA[j]
  var r=erects[j]
  var on=str(e[0])==active
  button(e[0],e[1],r.position.x,r.position.y,r.size.x,r.size.y,on,false,13)
  if str(e[0])=="journal":
   txt(str(s.lessons.size()),r.end.x-7,r.position.y+17,10,JADE if on else DIM,2)
 paper_mode=was

func city_desk():
 var cities=homes(s.who)
 drawer_frame(DRAWER_NARROW,"城市建设    /    选择城市",8)
 drawer_sheet(DRAWER_NARROW)
 txt("城市与当前方针",132,124,14,GOLD)
 for j in 4:txt(["人口","日生产力","功能用地","等待与在建"][j],[420,512,600,710][j],124,14,GOLD,1)
 for j in 7:
  var index=j+desk_page*7
  if index>=cities.size():break
  var c=cities[index]
  var y=148+47*j
  var r=Rect2(130,y,624,41)
  hot.append([r,"v:visit:"+str(c.idx)])
  card(130,y,624,41,"item_hover" if r.has_point(mouse) else "item")
  draw_rect(Rect2(133,y+7,3,27),colour(c.f))
  txt(CAPS[c.idx],148,y+20,15,colour(c.f))
  var title=industry.title(c)
  txt(title if title!="" else court.POLICY[int(c.policy)],290,y+20,14,JADE)
  txt(str(c.pop),420,y+20,14,PAPER,1)
  sigil(4,486,y+20,22)
  txt("%.1f"%industry.power(c),522,y+20,14,GOLD,1)
  production_tip(c,Rect2(460,y,90,41))
  inspect_number(Rect2(386,y,68,41),"人口 %d / %d"%[c.pop,c.cap],["上日增长 %d 人"%c.newborn,"待业 %d 人"%idle(c)])
  inspect_number(Rect2(558,y,84,41),"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
  txt("%d / %d"%[industry.used(c),industry.limit(c)],600,y+20,14,PAPER,1)
  txt("%d  ›"%c.works.size(),710,y+20,14,JADE,1)
 if cities.is_empty():
  card(162,240,560,176,"paper_card")
  txt("尚未建国。可前往友邦城市的市政厅「资助学者」，或在星渡城和平接管建国。",442,278,15,DIM,1)
  txt("降临者：前往星渡城，靠近市政厅按 F 和平接管（80 金 30 粮）。",442,310,14,JADE,1)
  button("capital","前往星渡城接管（80 金 30 粮）",302,350,280,44,false,true,15)
 txt("点击城市可远程办理建设与拆除。按 C 返回角色。",132,548,14,DIM)
 if desk_page>0:button("v:prev","上一页",520,580,100,38,false,false,14)
 if (desk_page+1)*7<cities.size():button("v:next","下一页",632,580,100,38,false,false,14)

func buildings_desk():
 var c=s.cities[city]
 drawer_frame(DRAWER_NARROW,CAPS[city]+"   /   产业与用地",9)
 drawer_header_btn(DRAWER_NARROW,"v:back","返回建设",62,116,false,false,13)
 drawer_sheet(DRAWER_NARROW)
 var captions=["2 / 3 座增产 10% / 25%，3 座人口增长 +15%","伐木与冶矿共 3 至 6 座，木矿增产 10% 至 40%","工业共 5 / 6 座，生产力再加 10% / 15%","2 座士气 +5，3 / 4 座攻击 +3 / +5，5 座生命 +20","3 座可获科研中心称号，研究规则沿用原版"]
 for j in 5:
  var k=industry.TYPES[j]
  var y=118+j*62
  var r=Rect2(130,y,624,54)
  card(130,y,624,54,"item_hover" if r.has_point(mouse) else "item")
  txt(BUILD[k]+" ×"+str(c.build[k]),146,y+28,15,GOLD)
  if k==2:sigil(4,256,y+27,22)
  txt(["粮食与人口","工业产出","工业生产力","士兵训练","科研中心"][j],276,y+28,14,PAPER)
  inspect_number(Rect2(130,y,540,54),BUILD[k]+"  ·  规模加成",[captions[j]])
  if c.build[k]>0:button("v:drop:"+str(k),"拆除",664,y+9,86,36,false,false,14)
 if teardown>=0:
  card(130,446,624,68,"paper_card")
  txt("确认拆除一座"+BUILD[teardown]+"？返还一半木材和矿石。",146,480,15,GOLD)
  button("v:undo","保留",546,462,88,38,false,false,14)
  button("v:remove","确定",642,462,96,38,false,true,14)
 else:
  txt("先完成或取消同类工程，再拆除一座。驻军需有足够名额。",132,470,14,DIM)
  txt("农业、工业、军事方针分别配合 3 座农场、4 座工厂或 3 座兵营获得称号。",132,502,13,JADE)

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
 drawer_frame(DRAWER_NARROW,"世界局势",11)
 drawer_header_btn(DRAWER_NARROW,"world_tab0","神心与深渊",194,116,world_page==0,false,13)
 drawer_header_btn(DRAWER_NARROW,"world_tab1","七国危机",62,124,world_page>=1,false,13)
 drawer_sheet(DRAWER_NARROW)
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
 txt("深渊侵蚀度",132,128,16,GOLD,0,true)
 txt("%d%%"%roundi(ab),132,156,30,RED if tier>=1 else JADE,0,true)
 pill(story.abyss_tier_name(),232,164,RED if tier>=2 else (GOLD if tier==1 else JADE),12,0)
 bar(132,192,292,8,ab/100.0,RED if tier>=1 else JADE)
 var dlt=story.abyss_delta()
 txt("每日变化  %+.2f%%/日"%dlt,132,218,13,GOLD if dlt<=0.0 else PAPER)
 txt("来源：深渊传送门 %d 座 +%.2f%% · 危机压力 +%.2f%%"%[open,0.06*open,pressure],132,238,11,DIM)
 txt("稳固：已清传送门 %d 座 -%.2f%% · 天钉 %d/3 -%.2f%%"%[cleared,0.05*cleared,seals,0.08*seals],132,256,11,DIM)
 txt("　　　古龙印记 %d 枚 -%.2f%%"%[dg,0.03*dg],132,274,11,DIM)
 box(132,294,292,1,RIM)
 txt("≥35%  地脉紊乱：全图粮食 -10%，兽境猎犬袭城",132,314,12,RED if tier>=1 else DIM)
 txt("≥70%  深渊大潮：深渊使徒率魔潮冲击各国边境",132,334,12,RED if tier>=2 else DIM)
 box(132,354,292,1,RIM)
 txt("天理苏醒节奏 ×%.2f · 约第 %d 日进入终局"%[float(s.get("awaken_factor",1.0)),ceili(story.awaken_limit()/DAY)],132,374,13,GOLD)
 txt("清剿传送门、封印天钉、归还古龙大权可降低侵蚀。",132,396,12,DIM)
 txt("侵蚀越高，终局越可能面对「深渊大潮 + 四执政」夹击。",132,414,12,DIM)
 txt("按 Esc 关闭 · 顶部切换「七国危机」",132,444,12,DIM)
 txt("在「七国危机」中查看并发危机与驰援。",132,462,12,DIM)
 if bool(s.get("endless",false)) and int(s.era)==3 and not bool(s.get("endless_final",false)):
  button("endless_final","迎接终局（无尽模式）",132,492,230,34,false,true,13)
  inspect_number(Rect2(132,492,230,34),"无尽模式 · 迎接终局",["关闭天理倒计时后不会自动进入终幕；点击后立刻推进至第 4 幕并开始终局决战。"])
 # ---- 右列：神之心 ----
 txt("神之心",446,128,16,GOLD,0,true)
 txt("联盟 %d/7 · 己方 %d/7"%[story.count_alliance(),story.count_player()],754,130,11,DIM,2)
 for i in 7:
  var y=152+i*28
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
  draw_circle(Vector2(452,y),4.0,colour(i))
  txt("%s · %s之神之心"%[NAMES[i],story.ELE_NAMES[i]],464,y,13,colour(i))
  txt(stt,754,y,11,sc,2)
 box(446,350,308,1,RIM)
 var red=story.shield_reduction()
 var rb=story.rebel_tier()
 var route_a="A 尘世同心：已接受敕令（天理代行者路线）" if int(s.get("route",0))==2 else (("A 尘世同心：联盟神心 %d/7 · 屏障减伤 %d%%"%[story.count_alliance(),roundi(red*100.0)]) if red>0.0 else "A 尘世同心：七国全联，虚假之天已破！")
 txt(route_a,446,368,11,JADE if red<=0.0 else PAPER)
 txt("B 冬之筹谋：己方神心 %d/7 · 反叛 %d 档（真伤 +%d%%）"%[story.count_player(),rb,roundi(story.rebel_bonus()*100.0)],446,386,11,PAPER)
 txt("C 古龙复权：古龙印记 %d/7 · 无视屏障真伤 +%d%%"%[dg,roundi(story.dragon_bonus()*100.0)],446,404,11,PAPER)
 txt("古龙共鸣：持神之心且论文≥60，在该国古龙遗迹按 F。",446,428,11,DIM)
 txt("购心：外交 → 战争与同盟 → 求购神之心（360 金）。",446,446,11,DIM)
 txt("攻陷他国首都、拦截愚人众使团也能夺取神之心。",446,464,11,DIM)

# ============================ 里程碑 2：七国危机 / 抉择弹窗 / 备战总览 ============================
func crisis_list_body():
 txt("七国危机动态",132,124,15,GOLD,0,true)
 txt("坎瑞亚记忆碎片 %d/%d · 已化解 %d/6 · 悬赏完成 %d"%[int(s.get("memories",0)),crises.LOOM_NEED,crises.resolved_count(),int(s.get("bounty_done",0))],742,125,11,DIM,2)
 for i in 6:
  var c=crises._c(i)
  var st=int(c.state)
  var y=152+i*76
  draw_style_box(ui["paper_card"] if st==1 else ui["paper_soft"],Rect2(130,y,624,66))
  draw_rect(Rect2(130,y+10,3,46),RED if st==3 else colour(i))
  txt(crises.COUNTRIES[i]+" · "+crises.TITLES[i],142,y+23,14,RED if st==3 else (colour(i) if st!=0 else DIM),0,true)
  var stcol=JADE if st in [2,4] else (RED if st==3 else (GOLD if st==1 else DIM))
  pill(crises.state_text(i),390,y+14,stcol,11,0)
  txt(crises.status_line(i),142,y+50,11,PAPER if st==1 else DIM)
  button("cr_go"+str(i),"定位",552,y+11,56,28,false,false,12)
  button("cr_tp"+str(i),"传送",614,y+11,60,28,false,anchor_on(s.cities[i]),12)
  inspect_number(Rect2(614,y+11,60,28),"锚点传送",["一键传送至该国首都（需已解锁传送锚点并在冷却外）。"])
  button("cr_view"+str(i),"查看",680,y+11,62,28,false,st==1,12)
 txt("「定位」聚焦事发地 ·「传送」直达已解锁锚点首都",442,620,11,DIM,1)
 txt("「查看」可净化 / 治水 / 粉碎神座 / 净化世界树 / 派援军",442,636,11,DIM,1)

func crisis_detail_body():
 var i=clampi(crisis_focus,0,5)
 var c=crises._c(i)
 var st=int(c.state)
 txt(crises.COUNTRIES[i]+" · "+crises.TITLES[i],132,124,18,RED if st==3 else GOLD,0,true)
 var stcol=JADE if st in [2,4] else (RED if st==3 else (GOLD if st==1 else DIM))
 pill(crises.state_text(i),742,122,stcol,12,2)
 txt(crises.status_line(i),132,154,14,PAPER)
 var dl=crises.effect_lines(i)
 var ytxt=186
 for k in mini(3,dl.size()):
  var lines=wrap_px(dl[k],604,12)
  for li in mini(2,lines.size()):
   txt(lines[li],132,ytxt+li*15,12,DIM)
  ytxt+=34
 var y0=322
 match i:
  0:
   if st==1:
    button("cr_mond_purify","交付 15 结晶 · 净化东风毒血",132,y0,282,38,false,s.crystals>=15,13)
    inspect_number(Rect2(132,y0,282,38),"净化东风毒血",["消耗 15 元素结晶：立即化解蒙德危机（东风的庇佑生效）。","当前结晶：%d"%s.crystals])
  1:
   if st==1:
    txt("清剿来袭的漩涡魔物，守住璃月港城防 50% 以上即可化解。",132,y0+10,13,JADE)
    txt("已现身至第 %d/3 波 · 剩余 %d 天"%[int(c.wave),crises.days_left(1)],132,y0+34,12,DIM)
  2:
   if st==1 and s.who!=2:
    var okp=friend(2,s.who) or bool(s.n[2].ally)
    button("cr_inazuma_press","外交施压 · 废除眼狩令",132,y0,250,38,false,okp,13)
    inspect_number(Rect2(132,y0,250,38),"外交施压",["需与稻妻结盟（同盟）或邀请其加入文明联合。","或直接清剿踏鞴砂炉心巢穴。"])
    txt("当前：%s"%("可施压" if okp else "需先结盟/联合"),396,y0+24,12,JADE if okp else DIM)
  3:
   if st==1:
    var okc=int(s.papers)>=40 or crises.shrine_abyss_cleared()
    button("cr_sumeru_clean","关闭虚空 · 净化世界树",132,y0,282,38,false,okc,13)
    inspect_number(Rect2(132,y0,282,38),"净化世界树",["需清理须弥深渊传送门 或 世界论文≥40。","效果：深渊侵蚀 -22%、重启证据 +1、深渊压力消除。","当前论文 %d / 40"%int(s.papers)])
  4:
   if st==1:
    var okw=me.r[0]>=280.0 and s.crystals>=35
    button("cr_font_water","治水 · 280 金 + 35 结晶",132,y0,250,38,false,okw,13)
    inspect_number(Rect2(132,y0,250,38),"倾国治水",["投入 280 金与 35 结晶堵住胎海裂隙，保住水神之心与水神神座。","当前：%d 金 / %d 结晶"%[int(me.r[0]),s.crystals]])
    var okd=story.holder(4)==4 and not story.dragon_returned(4)
    button("cr_font_dragon","粉碎神座 · 归还古龙大权",392,y0,278,38,false,okd,13)
    inspect_number(Rect2(392,y0,278,38),"粉碎水神神座",["水神之心直接归还古龙（跳过论文门槛），获得古龙印记。","立刻解除胎海危机、人口与满意度上升，终局获 2 支潮汐龙裔亲卫。"])
    button("cr_font_wait","放任不管",132,y0+46,150,32,false,false,12)
  5:
   if st==1:
    button("cr_natlan_aid","派遣援军 · 50 金",132,y0,250,38,false,me.r[0]>=50.0,13)
    inspect_number(Rect2(132,y0,250,38),"派遣援军",["花费 50 金：2 名精锐抵达圣火城协防 4 天，并获得「无人独自战斗」资格。","主角或部队直接攻击深渊潮同样视为驰援。"])
    txt("剩余深渊潮单位 %d · 剩余 %d 天"%[crises.crisis_units(5).size(),crises.days_left(5)],396,y0+24,12,JADE)
 var tc=crises.COUNTRIES[i]+"首都"
 button("cr_go"+str(i),"定位事发地",132,480,118,34,false,false,13)
 if st==1:
  var can_tp=anchor_on(s.cities[i])
  button("cr_tp"+str(i),"传送至"+tc,260,480,160,34,false,can_tp,12)
  inspect_number(Rect2(260,480,160,34),"锚点传送",["需已解锁该国首都传送锚点（到访过或与其交好）并在传送冷却外。"])
 button("cr_back","← 返回危机列表",624,480,130,34,false,false,13)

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
