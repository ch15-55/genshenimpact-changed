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

# ============================ 深色插画风抽屉共用小件（维多利亚 3 装帧） ============================
# 深青鎏金抽屉底板：外框鎏金 + 深青竖向渐变 + 黄铜四角；返回可绘制内区。
func _ornate_canvas(rect):
 paper_mode=false
 dpanel(rect,Color("081b26"),Color("d7ae6280"),8,1.2,10,Color(0,0,0,0.46),Vector2(0,4))
 var inner=rect.grow(-5.0)
 dgrad_v(inner,Color("0a2230"),Color("0c2a38"))
 draw_rect(inner,Color(0.85,0.68,0.40,0.28),false,1.0)
 draw_ornate_corners(rect,Color("d7ae62c8"),10.0)
 return inner

# 面板左上角徽记：深色圆底 + 金环 + sigil 图标 + 可选标题。
func _panel_crest(rect,sigil_idx,tint=Color("123845"),title=""):
 var c=Vector2(rect.position.x+22.0,rect.position.y+1.0)
 draw_circle(c,13.0,Color("081b26"))
 draw_circle(c,11.5,tint)
 draw_arc(c,13.0,0,TAU,22,Color("e0ba6c"),1.6,true)
 sigil(sigil_idx,c.x,c.y,17)
 if title!="":dtxt(title,rect.position.x+42.0,rect.position.y-7.5,13.0,Color("fff0cc"),0,true)

# 彩色好感双极刻度条（-100 .. +100）：中点为零，正为翡翠 / 负为绯红，菱形指针。
func _diplo_affinity_gauge(x0,x1,y,val):
 var w=x1-x0
 var mid=x0+w*.5
 dpanel(Rect2(x0,y,w,10.0),Color(0.02,0.055,0.08,0.96),Color(0.85,0.68,0.40,0.44),5,1.0)
 draw_rect(Rect2(x0+1.5,y+1.5,w*.5-3.0,7.0),Color(0.85,0.32,0.28,0.16))
 draw_rect(Rect2(mid+1.5,y+1.5,w*.5-3.0,7.0),Color(0.36,0.85,0.72,0.14))
 for k in range(-4,5):
  if k==0:continue
  var tx=mid+w*.5*float(k)/4.0
  var major=(k%2==0)
  draw_line(Vector2(tx,y+(1.0 if major else 3.0)),Vector2(tx,y+9.0),Color(0.90,0.82,0.65,0.30 if major else 0.16),1.0)
 draw_line(Vector2(mid,y+0.5),Vector2(mid,y+9.5),Color("ffe3a3"),1.6)
 var v=clampf(float(val),-100.0,100.0)
 var px=mid+w*.5*v/100.0
 if absf(v)>=1.0:
  var fa=clampf(absf(v)/100.0,0.0,1.0)
  if v>=0.0:dgrad_h(Rect2(mid+1.0,y+2.0,maxf(2.0,(w*.5-1.0)*fa),6.0),Color("2fae90"),Color("8ff5dc"))
  else:dgrad_h(Rect2(px,y+2.0,maxf(2.0,mid-px-1.0),6.0),Color("ff8a76"),Color("c2413a"))
 var pc=Color("7ff0d6") if v>=0.0 else Color("ff9c8a")
 draw_circle(Vector2(px,y+5.0),6.0,Color(pc.r,pc.g,pc.b,0.24))
 mark(px,y+5.0,Color("fff6e0"),4.6)
 mark(px,y+5.0,pc,3.0)
 dtxt("-100",x0,y+11.5,8.0,Color("7f97a3"))
 dtxt("0",mid,y+11.5,8.0,Color("c9b98f"),1)
 dtxt("+100",x1,y+11.5,8.0,Color("7f97a3"),2)

func diplomacy():
 var i=clampi(nation,0,6)
 var a=s.n[i]
 drawer_frame(DRAWER_NARROW,"七国外交   /   文明联合",12)
 _ornate_canvas(Rect2(118,110,648,592))
 var own=i==s.who
 var state="中立"
 if own:state="本国"
 elif homes(i).is_empty():state="已覆灭"
 elif a.ally:state="已联合"
 elif war(i,s.who):state="交战中"
 elif s.cooldown.get(pair(i,s.who),0)>s.t:state="停战 · %d 天"%ceili((s.cooldown[pair(i,s.who)]-s.t)/DAY)
 elif friend(i,s.who):state="同盟 · %d 天"%ceili((s.pacts.get(pair(i,s.who),s.t)-s.t)/DAY)
 elif a.trade:state="通商"
 var stc=RED if war(i,s.who) else (JADE if (a.ally or friend(i,s.who) or a.trade) else DIM)
 # ===== 顶部 7 国页签：每格加对应国色小徽条 =====
 for j in 7:
  var tx=130.0+float(j)*89.0
  var tr=Rect2(tx,116,85,36)
  var sel=j==i
  var hov=tr.has_point(mouse)
  hot.append([tr,"v:partner:"+str(j)])
  var jc=colour(j)
  if sel:
   dpanel(tr,Color(jc.r*0.20,jc.g*0.20,jc.b*0.20,0.98),Color("ffe09a"),6,1.5,5,Color(jc.r,jc.g,jc.b,0.24),Vector2(0,1))
  else:
   dpanel(tr,Color("143342") if hov else Color("0d2431"),Color("e0ba6c") if hov else Color(0.85,0.68,0.40,0.42),6,1.0)
  draw_rect(Rect2(tx+6.0,116.0,73.0,3.0),Color(jc.r,jc.g,jc.b,0.95 if sel else 0.62))
  if homes(j).is_empty():draw_rect(Rect2(tx+3.0,120.5,79.0,29.0),Color(0,0,0,0.36))
  dtxt(NAMES[j],tx+42.5,125.5,12.0 if sel else 11.5,Color("fff2d8") if sel else (Color("d7c7a5") if not homes(j).is_empty() else Color("7c8f9c")),1,sel)
  if sel:mark(tx+42.5,149.0,Color("ffe09a"),3.0)
 # ===== 108px 国君会晤插画横幅：垂挂丝绸国旗 + 执政神全身立绘 + 宫殿剪影 + 关系/好感/神之心 =====
 var br=Rect2(130,152,624,108)
 draw_hero_banner_header(br,i,NAMES[i],str(TRAIT[i]))
 # 右上：关系状态大胶囊
 dchip(state,br.end.x-16.0,br.position.y+23.0,stc,12.5,2,war(i,s.who),Color("fff6e6") if war(i,s.who) else stc.lightened(0.45))
 # 右侧：神之心归属小徽章
 var h=story.holder(i)
 var gtxt="神之心："
 var gcol=Color("ffd27a")
 if story.dragon_returned(i):gtxt="神之心：已归还古龙";gcol=Color("77e5c7")
 elif h==s.who:gtxt="神之心：己方持有";gcol=Color("ffd27a")
 elif h==9:gtxt="神之心：失落";gcol=Color("e0605a")
 elif h==i:gtxt="神之心：本国持有";gcol=colour(i).lightened(0.2)
 elif h>=0 and h<7:gtxt="神之心："+NAMES[h]+"持有";gcol=Color("b7c9d2")
 else:gtxt="神之心："+str(story.holder_name(h));gcol=Color("b7c9d2")
 dchip(gtxt,br.end.x-16.0,br.position.y+47.0,gcol,9.5,2,false,gcol.lightened(0.28))
 # 好感数值 + 双极刻度条
 dtxt("好感 %+d  ·  威胁 %d"%[affinity(i),s.threat],br.position.x+470.0,br.position.y+66.0,9.5,Color("ffe6b0"),2)
 _diplo_affinity_gauge(br.position.x+168.0,br.position.x+470.0,br.position.y+80.0,affinity(i))
 # ===== 三大分区页签 =====
 for j in 3:button("v:diptab:"+str(j),["邦交与情报","通商与商队","战争与同盟"][j],130.0+float(j)*210.0,264,200,30,sub==j,false,13)
 if own or homes(i).is_empty():
  var er=Rect2(130,308,624,274)
  dpanel(er,Color("0b2230"),Color(0.85,0.68,0.40,0.50),8,1.0)
  draw_ornate_corners(er,Color("d7ae62a8"),9.0)
  draw_silk_banner(148,342,56,92,i)
  dtxt("请选择仍然独立的其他国家。" if own else "该国已覆灭，无法进行外交。",460,418,16.5,Color("ffe6b0"),1,true)
  dtxt("可在上方 7 国页签切换会晤对象；已覆灭国家不再派出使团。" if own else "其神之心归属与领土变化已记入世界局势。",460,448,11.5,Color("a9c4d0"),1)
  paper_mode=false
  return
 var p=Rect2(130,308,624,274)
 dpanel(p,Color("0b2230"),Color(0.85,0.68,0.40,0.52),8,1.0,6,Color(0,0,0,0.3),Vector2(0,2))
 draw_ornate_corners(p,Color("d7ae62a8"),9.0)
 if sub==0:
  _panel_crest(p,11,Color("123845"),"邦交使团")
  var cool=ceili(maxf(0,s.n[i].get("amity_cd",0)-s.t)/DAY)
  button("v:amity","派使交好  ·  20 金",146,340,146,34)
  button("v:gift","赠礼  ·  25 金",300,340,130,34)
  button("v:warn","递送示警",438,340,140,34)
  button("v:trade_pact","申请通商",586,340,152,34)
  inspect_number(Rect2(146,340,146,34),"派使交好 · 20 金",["抵达后好感 +10（该项上限 20，10 天一次）。",("冷却中：%d 天后可再派"%cool) if cool>0 else "当前可派遣。"])
  inspect_number(Rect2(300,340,130,34),"赠礼 · 25 金",["抵达后好感 +10，可突破 20 上限。"])
  inspect_number(Rect2(438,340,140,34),"递送示警",["使团抵达后按证据提升好感（+6~+12，上限 25）。","与交好、赠礼互不占用冷却。"])
  inspect_number(Rect2(586,340,152,34),"申请通商",["好感 ≥ 10 时对方才会同意通商。"])
  button("v:ally","邀请联合（文明联合）",146,382,240,34,false,affinity(i)>=30 and not s.n[i].ally)
  button("v:treaty","邀请军事同盟",396,382,200,34,false,affinity(i)>=30 and not friend(i,s.who))
  inspect_number(Rect2(146,382,240,34),"邀请联合 · 文明联合",["好感 ≥ 30 时加入文明联合，与盟友共同进退。"])
  inspect_number(Rect2(396,382,200,34),"邀请军事同盟",["好感 ≥ 30 签订 30 天军事同盟，双方共享补给。"])
  dtxt("交好：+10 上限20且10天一次；赠礼：+10可破上限；联合/军事同盟需好感≥30。"+(("  交好冷却 %d 天"%cool) if cool>0 else ""),148,426,10.0,Color("a9c4d0"))
  ddivider(146,738,442,Color("d7ae6270"),true)
  dtxt("秘密离间   /   选择与"+NAMES[i]+"疏远的一方",148,450,12.5,Color("ffd480"),0,true)
  var pos=0
  for j in 8:
   if j==i or (j!=s.who and homes(j).is_empty()):continue
   button("v:other:"+str(j),NAMES[j],146.0+float(pos)*75.0,472,68,28,j==partner_id,false,11.5)
   pos+=1
  dtxt("两国好感 %+d    秘密行动 35 金：使者抵达后两国好感 −15"%bond(i,partner_id),148,512,10.8,Color("e8dcc4"))
  button("v:plot","秘密行动  ·  35 金",580,520,164,32)
  var travelling=[]
  for u in s.units:
   if u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back:travelling.append(u.mission)
  dtxt("在途使者   "+("、".join(travelling.slice(0,6)) if travelling.size() else "无"),148,554,10.8,JADE)
 elif sub==1:
  _panel_crest(p,12,Color("3a2c16"),"通商与商队")
  # 背景插画：HD 商队马车 + 海船（淡入）
  dsheet("props_hd",PROPS_HD_TEX,4,2,2,Rect2(600,334,112,112),Color(1,1,1,0.28))
  dsheet("props_hd",PROPS_HD_TEX,4,2,4,Rect2(506,394,92,92),Color(1,1,1,0.18))
  dtxt("通商状态："+("已通商，可派遣贸易货车" if s.n[i].trade else "未通商（好感≥10 可申请）"),148,342,14.0,Color("fff2d8"),0,true)
  dtxt("申请通商需使者抵达；好感不足 10 会被拒绝。",148,368,11.5,Color("a9c4d0"))
  for g in range(1,4):
   button("v:cart:"+str(g),"出售 20 "+GOODS[g]+"   +%d 金"%price(i,g),146.0+float(g-1)*196.0,394,190,38)
  dtxt("委托货车单次往返，不占商人名额；货款返程后入账，遭截击将丢失财物。",148,452,11.5,Color("a9c4d0"))
  dtxt("商队送达可提升对方好感（每次 +8，上限 20）。",148,476,11.5,Color("a9c4d0"))
  ddivider(146,738,496,Color("d7ae6270"))
  var tv=[]
  for u in s.units:
   if u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back:tv.append(u.mission)
  dtxt("在途使者   "+("、".join(tv.slice(0,6)) if tv.size() else "无"),148,514,11.5,JADE)
  dtxt("提示：可在外交「战争与同盟 → 求购神之心」向该国购买神之心（360 金）。",148,542,10.5,Color("8aa3af"))
 elif sub==2:
  _panel_crest(p,13,Color("3a1a1a"),"战争与同盟")
  var fighting=war(i,s.who)
  if decision!="":
   dtxt("投降将立即赔付 %d 金，保留领土并停战 30 天。"%maxi(0,floori(me.r[0]*.25)) if decision=="投降" else "向"+NAMES[i]+"宣战后立即进入战争，国际威胁增加 6。",442,352,14.0,Color("ffe6b0"),1,true)
   button("v:undo","取消",336,398,204,44)
   button("v:confirm","确认"+decision,552,398,200,44,false,true)
  elif fighting:
   dtxt("交战中：议和需使者安全抵达（停战 20 天）；投降立即生效。",148,348,13.5,Color("ffd6cc"),0,true)
   button("v:peace","派遣议和使者",146,388,296,44,false,true)
   button("v:yield","投降",452,388,296,44)
  else:
   dtxt("当前关系："+state,148,342,13.5,Color("fff2d8"))
   button("v:ally","邀请联合",146,368,196,36,false,affinity(i)>=30 and not s.n[i].ally)
   button("v:treaty","邀请军事同盟",350,368,196,36,false,affinity(i)>=30 and not friend(i,s.who))
   button("v:war","宣战",554,368,194,36)
   button("v:aid","请求盟军驰援",146,414,190,34,false,false,12.5)
   button("v:intel","情报共享 · 联合通商",344,414,198,34,false,false,12.5)
   button("v:buygnosis","求购神之心",550,414,198,34,false,false,12.5,story.holder(i)!=i or i>=7)
   inspect_number(Rect2(146,414,190,34),"请求盟军驰援",["需同盟/文明联合且好感≥40，冷却 12 天。","派出 4 名精锐盟军协战 4 天。"])
   inspect_number(Rect2(344,414,198,34),"情报共享 · 联合通商",["需同盟/联合且好感≥25。","揭示其全境视野与遗迹巢穴，跨国商路收益 +15%。"])
   inspect_number(Rect2(550,414,198,34),"求购神之心 · 360 金",["派出购心使团；抵达时好感≥30（或≥15 有一半机会）且未交战，即花 360 金买下对方神之心。","对方已失去或已归还神之心时不可用。"])
   dtxt("好感 %+d    国际威胁 %d    好感≥30 可联合/结盟；好感≥40 可请盟军驰援。"%[affinity(i),s.threat],148,466,10.8,Color("a9c4d0"))
   dtxt("情报共享后：揭示该国全境视野与遗迹巢穴，跨国商路 +15%。",148,490,10.8,Color("a9c4d0"))
 # ===== 底部议事脚栏 =====
 var frect=Rect2(130,590,624,52)
 dpanel(frect,Color(0.035,0.105,0.145,0.92),Color(0.85,0.68,0.40,0.45),6,1.0)
 dtxt("至少三国存续即可开会，友方或好感达 15 的非交战国赞成。",146,611,11.5,Color("a9c4d0"))
 button("vote","召开会议" if s.t>=s.meeting else clockstr(s.meeting-s.t),600,598,142,34,false,true)
 dtxt("派使、赠礼、通商与结盟均需使者抵达后生效  ·  按 C 返回角色",130,660,10.5,Color("7f9aa8"))
 paper_mode=false

func army_view():
 wide_frame("全国军务   /   现役军令",13)
 _ornate_canvas(Rect2(118,110,1144,592))
 paper_mode=false
 drawer_header_btn(DRAWER_WIDE,"army_tab0","征募与雇佣",202,140,false,false,14)
 drawer_header_btn(DRAWER_WIDE,"army_tab1","现役军令",62,132,true,false,14)
 var team=troops(s.who)
 var u=unit_by_id()
 if team.size()>0:
  if u==null:u=team[0]
  var r=Rect2(130,122,1116,192)
  dpanel(r,Color("0c2330"),Color(0.85,0.68,0.40,0.52),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
  draw_ornate_corners(r,Color("d7ae62b8"),9.0)
  # 加大部队立绘展示框：阵营丝绸竖旗背景 + 大幅高清兵种立绘（轻微呼吸）
  var fr=Rect2(142,132,142,172)
  dpanel(fr,Color("07161f"),Color(0.85,0.68,0.40,0.55),7,1.2)
  draw_silk_banner(fr.position.x+38.0,fr.position.y+8.0,66.0,156.0,u.f)
  var bob=sin(time*2.4)*1.5
  var spc=Vector2(fr.position.x+71.0,fr.position.y+94.0+bob)
  draw_circle(spc,47.0,Color(0,0,0,0.24))
  draw_arc(spc,47.0,0,TAU,36,Color(0.85,0.68,0.40,0.55),1.4,true)
  draw_arc(spc,50.0,0,TAU,36,Color(0.36,0.85,0.72,0.34),1.0,true)
  var trow=1 if int(u.job)==1 else 0
  dsheet("troops",TROOPS_TEX,8,2,trow*8+clampi(int(u.f),0,7),Rect2(spc.x-65.0,spc.y-66.0,130,130))
  # 文字详情
  dtxt((u.tag+"  " if u.vision else "")+soldier_name(u)+"   #"+str(u.uid),298,138,19,Color("fff0cc"),0,true)
  dchip(str(ORDERS[u.order]),1230,148,Color("ffd27a"),11,2,false,Color("ffe6b0"))
  dtxt("生命 %d/%d     士气 %d     补给 %d     Lv.%d"%[u.hp,u.maxhp,u.morale,u.food,u.get("level",1)],298,176,13.0,Color("e8dcc4"))
  inspect_number(Rect2(298,158,560,36),soldier_name(u),["攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"经验 %d"%u.xp])
  dchip(("神之眼 · "+ELE[int(u.element)]) if u.vision else "觉醒率 %.1f%%"%(u.chance*100),298,216,colour(int(u.element)) if u.vision else Color("ffd27a"),10.5,0,false,Color("fff0cc"))
  var rtxt="军衔："+battle.rank_name(u)
  if u.get("elite",false):rtxt+="  ·  "+battle.elite_name(u.f)+"（"+battle.elite_desc(u.f)+"）"
  elif int(u.get("level",1))<5:rtxt+="  ·  Lv.5 解锁 "+battle.elite_name(u.f)
  var rsz=fit_txt(rtxt,600,11.2,9.2)
  dtxt(rtxt,298,242,rsz,Color("8ff0d6"))
  for j in 3:button("army"+str(j),["上一队","下一队","定位"][j],896.0+float(j)*108.0,264,98,34,false,false,12.5)
  var res=progression.resonance()
  if res.is_empty():
   dtxt("元素共鸣：未激活 · 定向觉醒可凑齐双元素 / 四色编队共鸣",132,330,12.0,Color("ffd27a"))
  else:
   var rn=[]
   var rdesc=[]
   for rid in res:
    rn.append(progression.res_name(rid))
    rdesc.append(progression.res_desc(rid))
   dtxt("元素共鸣："+" + ".join(rn),132,330,12.0,JADE,0,true)
   inspect_number(Rect2(130,318,1120,24),"编队元素共鸣",rdesc)
  dtxt("贴近士兵按 F 加入编队。左键点选或框选，右键行军、驻防或攻击。",132,352,10.8,Color("a9c4d0"))
  for j in 7:
   var ox=132.0+float(j)*155.0
   if j==1 and not u.member:
    dpanel(Rect2(ox,372,148,46),Color("0b1d28"),Color(0.85,0.68,0.40,0.28),6,1.0)
    dtxt("未入队",ox+74.0,386.0,11.5,Color("7f97a3"),1)
   else:button("order"+str(j),ORDERS[j],ox,372,148,46,u.order==j,false,13)
  button("rally","编队跟随",130,434,220,44,false,true,14)
  button("return","全军撤回",362,434,220,44,false,false,14)
  button("deploy","全军集结",594,434,220,44,false,false,14)
  var br=Rect2(130,494,1116,76)
  dpanel(br,Color("0d2532"),Color(0.85,0.68,0.40,0.36),6,1.0)
  sigil(11,154,532,22)
  dtxt("回归编制会自动分配各城驻防。",174,520,12.5,Color("ffd480"),0,true)
  dtxt("各城兵营等级决定驻军名额；退役士兵将回到城市人口。",174,543,10.5,Color("a9c4d0"))
  button("muster","回归编制",1042,512,184,40,false,false,14)
  # 作战指令速查（填充下半区，保持作战室氛围）
  var tip=Rect2(130,588,1116,86)
  dpanel(tip,Color(0.03,0.09,0.125,0.9),Color(0.85,0.68,0.40,0.30),6,1.0)
  draw_ornate_corners(tip,Color("d7ae6290"),8.0)
  sigil(13,152,612,20)
  dtxt("作战指令速查",166,600,11.5,Color("ffd480"),0,true)
  dtxt("左键点选或框选部队，右键行军 / 驻防 / 攻击；贴近士兵按 F 加入或移出编队。",166,622,10.8,Color("a9c4d0"))
  dtxt("「跟随」命令让部队贴身护卫主角；「编队跟随 / 全军集结」自动分配出征与城防。",166,644,10.8,Color("8aa3af"))
 else:
  var er=Rect2(130,238,1116,210)
  dpanel(er,Color("0b2230"),Color(0.85,0.68,0.40,0.50),8,1.2)
  draw_ornate_corners(er,Color("d7ae62b0"),10.0)
  draw_silk_banner(er.position.x+34.0,er.position.y+48.0,64,110,s.who)
  dtxt("暂无直属部队",690,284,26,Color("ffe6b0"),1,true)
  dtxt("切到「征募与雇佣」选择兵种与城市；或在己方兵营按 F 快速征募。",690,340,13.5,Color("a9c4d0"),1)
 paper_mode=false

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
 card(340,154,600,70,"paper_card")
 txt("存档与进度",356,175,12,GOLD)
 button("save","保存进度 F5",356,184,176,34,false,false,14)
 button("load","读取存档 F9",540,184,184,34,false,false,14)
 button("slots","存档管理",732,184,192,34,false,false,14)
 card(340,232,600,110,"paper_card")
 txt("画面显示",356,254,12,GOLD)
 # 7 键分两行 4+3 等距排布：两行均严格铺满 356..924（568px，间距 4px），零重叠零截断；卡片 +38px 后整页仍在卷轴框内零溢出。
 button("fullscreen","全屏 " + ("开" if cfg_fullscreen else "关"),356,264,126,34,cfg_fullscreen,false,13)
 button("res","分辨率 %d×%d"%[RESOLUTIONS[cfg_res].x,RESOLUTIONS[cfg_res].y],486,264,170,34,false,false,13)
 button("quality","画质 " + ("精致" if cfg_quality == 1 else "标准"),660,264,122,34,cfg_quality == 1,false,13)
 button("daynight","昼夜光影 " + ("开" if cfg_daynight else "关"),786,264,138,34,cfg_daynight,false,13)
 button("fog","迷雾 " + ("开" if fog else "关"),356,302,186,34,fog,false,13)
 button("shake","震动 " + ("开" if cfg_shake else "关"),546,302,186,34,cfg_shake,false,13)
 button("edge_pan","边缘滚屏 " + ("开" if cfg_edge_pan else "关"),736,302,188,34,cfg_edge_pan,false,13)
 inspect_number(Rect2(660,264,122,34),"画质模式",["精致 HD-2D：开启 32× 细腻地形、像素抖动云雾、七国氛围微粒与动态时代光影；标准像素：更轻量，适合低配或偏好极简像素。"])
 inspect_number(Rect2(786,264,138,34),"昼夜光影",["按每个游戏日 30 秒循环清晨 / 正午 / 黄昏 / 暮夜柔和光色。","黄昏左上金光增强、投影略拉长；暮夜深蓝轻罩不透明度 ≤ 14%，永不压暗战场。","黄昏与夜晚自动点亮主城、城镇、冶矿厂、璃月大桥、地脉之花与仙灵柱的柔和灯火。","写入 settings.cfg，可随时开关。"])
 inspect_number(Rect2(356,302,186,34),"敌军迷雾",["关闭后可直接看到全图敌军与单位。"])
 inspect_number(Rect2(546,302,186,34),"镜头震动",["主角 Q 爆发与 Boss 预警引爆时轻微震屏（3–5px / 0.16s）。","写入 settings.cfg，可随时开关。"])
 inspect_number(Rect2(736,302,188,34),"边缘滚屏",["鼠标贴近屏幕四边时镜头自动朝边缘平移，越靠边越快（基础 720 px/s，对角归一化，0.35×→1.0× 渐进加速）。","方向键 ← ↑ ↓ → 随时自由平移镜头；普通地图下持续按 WASD 超过 0.15 秒或按 C / 定位自己 一键回锁跟随主角。","写入 settings.cfg，可随时开关。"])
 card(340,350,600,70,"paper_card")
 txt("音频设置",356,371,12,GOLD)
 button("sound","音乐 " + ("开" if sound else "关"),356,380,150,34,sound,false,14)
 button("musicvol","音乐音量 %d%%"%roundi(cfg_music*100),514,380,190,34,false,false,14)
 button("sfxvol","音效音量 %d%%"%roundi(cfg_sfx*100),712,380,210,34,false,false,14)
 card(340,428,600,50,"paper_card")
 button("menu","返回标题",356,436,260,34,false,14)
 button("exit","退出游戏",646,436,260,34,false,14)
 var cue="同一乐区覆盖画面 50%% 并停留 %d 秒后播放，短暂离开可续播"%roundi(music.DELAY)
 if not sound:cue="音乐已关闭"
 elif music.current in range(7):
  var deck=music.decks[music.current]
  cue="正在播放   /   "+NAMES[music.current]+"     "+clockstr(deck.get_playback_position())+"   /   "+clockstr(deck.stream.get_length())
 elif music.candidate>=0:cue=NAMES[music.candidate]+"    ·    %d 秒后播放"%ceili(maxf(0,music.DELAY-music.elapsed))
 txt(cue,640,492,13,JADE,1)
 txt("F11 / Alt+Enter 切换全屏 · 离开前请手动存档 · 读档将替换当前进度",640,508,12,DIM,1)
 button("close","返回战局",493,520,294,34,false,true,15)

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

# ============================ 人才列传（tab 7）→ 华丽人物档案礼堂 ============================
func _talent_trait_col(p):
 var pal=[Color("57d6b6"),Color("f0a44e"),Color("b48cf0"),Color("7fd0f5"),Color("ffd27a"),Color("f07a6e")]
 var key=str(p.get("trait_id",p.get("trait_name","")))
 var h=0
 for i in key.length():h=(h*131+key.unicode_at(i))%9973
 return pal[h%pal.size()]

func council_page():
 drawer_frame(DRAWER_WIDE,"人才列传   /   "+NAMES[s.who],11)
 _ornate_canvas(Rect2(118,110,1144,592))
 dtxt("国库  %d 金"%me.r[0],1206,76,12.5,GOLD,2,true)
 resource_tip(0,Rect2(1060,62,140,32))
 paper_mode=false
 if homes(s.who).is_empty():
  var er=Rect2(372,206,636,300)
  dpanel(er,Color("0b2230"),Color(0.85,0.68,0.40,0.58),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
  draw_ornate_corners(er,Color("d7ae62c8"),11.0)
  draw_silk_banner(er.position.x+26.0,er.position.y+34.0,68,110,s.who)
  draw_hero_bust(7,Vector2(er.end.x-84.0,er.position.y+92.0),42)
  dtxt("尚无领地",er.position.x+330.0,er.position.y+62.0,28,Color("ffe6b0"),1,true)
  dtxt("可前往星渡城按 F 接管，建国后将有本国人才到访。",er.position.x+330.0,er.position.y+116.0,12.0,Color("c4d7de"),1)
  button("capital","前往星渡城",er.position.x+230.0,er.position.y+190.0,200,44,false,true,15)
 else:
  talent_page()
 if show_for>0:toast_bar(flash,690)
 paper_mode=false

# 空列表态：本国宫廷礼堂迎宾画框（深青鎏金框 + 主城水印 + 黄铜四角 + 到访进度条 + 3 张图文说明卡）
func _talent_empty_hall(enlisted):
 var f=clampi(s.who,0,7)
 var ec=colour(f)
 var hall=Rect2(130,160,1132,540)
 dpanel(hall,Color("0a202c"),Color("d7ae62b0"),10,1.4,10,Color(0,0,0,0.4),Vector2(0,4))
 var hin=hall.grow(-6.0)
 dgrad_h(hin,Color("0b2533"),Color(ec.r*0.24,ec.g*0.24,ec.b*0.24))
 # 本国主城高清水印（右侧淡入）
 dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,f,Rect2(790,164,400,400),Color(1,1,1,0.15))
 dgrad_h(Rect2(hin.position.x,hin.position.y,240,hin.size.y),Color(0.04,0.12,0.17,0.42),Color(0.04,0.12,0.17,0.0))
 draw_rect(hin,Color(0.85,0.68,0.40,0.34),false,1.0)
 draw_ornate_corners(hall,Color("e2bb70d8"),14.0)
 # 左侧垂挂丝绸国旗
 draw_silk_banner(164,186,70,124,f)
 # 标题与副标
 dtxt("尚未招募人才" if enlisted else "静候贤才",268,206,34,Color("fff0cc"),0,true)
 var sub="已招募名册暂无人才 · 请在「可招募」名单中邀请贤才加入" if enlisted else "新贤才到访时会发来消息 · 支付 60 金即可招募入册，随后可派任总督或留在身边随行"
 dtxt(sub,270,262,12.0,Color("e9d6a8"))
 ddivider(270,1226,284,Color("d7ae62a0"),true)
 # 下一位贤才到访的实时天数进度条
 var next_txt=""
 var frac=0.0
 if s.route==2:next_txt="当前路线暂停招募"
 elif s.who==7 and homes(7).is_empty():next_txt="建国后开启招募"
 elif s.open_slots<court.pool.size():
  var remain=maxf(0.0,float(s.next_arrival)-float(s.t))
  next_txt="下一位贤才到访  ·  第 %d 日  ·  还有 %.1f 日"%[floori(float(s.next_arrival)/DAY)+1.0,remain/DAY]
  frac=clampf(1.0-remain/(6.0*DAY),0.04,1.0)
 else:next_txt="本国人才已全部到访 · 请查看「可招募」名单"
 dtxt("到访进度",270,300,11.0,Color("8fb6c4"))
 dtxt(next_txt,336,299,13.0,JADE if frac>0.0 else Color("a9c4d0"),0,true)
 var pbar=Rect2(270,330,560,10)
 dpanel(pbar,Color(0.02,0.055,0.08,0.95),Color(0.85,0.68,0.40,0.45),5,1.0)
 if frac>0.01:
  dgrad_h(Rect2(271.5,331.5,(pbar.size.x-3.0)*frac,7.0),Color("2f9f8a"),Color("8ff2d8"))
  var gx=pbar.position.x+1.5+(pbar.size.x-3.0)*frac
  var gl=0.5+0.5*sin(time*4.0)
  draw_circle(Vector2(gx,335),7.0,Color(0.55,0.95,0.84,0.22+0.12*gl))
  draw_circle(Vector2(gx,335),3.0,Color("eafff8"))
 for k in range(1,4):draw_line(Vector2(270.0+560.0*k/4.0,330),Vector2(270.0+560.0*k/4.0,340),Color(0.05,0.10,0.14,0.55),1.0)
 dtxt("%d%%"%roundi(frac*100.0),838,324,13.0,Color("ffe6b0"),2,true)
 dtxt("可招募 %d 人  ·  已招募 %d 人  ·  名册共 %d 人"%[court.available(false).size(),court.available(true).size(),court.pool.size()],270,352,10.5,Color("9fb6c0"))
 # 3 张图文小卡：总督系统 / 随行系统 / 招贤纳士
 var c_titles=["总督系统","随行系统","招贤纳士"]
 var c_tags=["派任城市","贴身光环","60 金 / 人"]
 var c_desc=[
  "派任本国城市担任总督，按等级提供城市特质加成（每级 +3%）。",
  "留在主角身边随行，光环作用于周围 180px 内友军，可随行军与战斗成长。",
  "贤才到访后发来消息，支付 60 金即可招募入册；名册可切换查看可招募与已招募。"
 ]
 var c_cols=[Color("57d6b6"),Color("f0a44e"),Color("ffd27a")]
 for ci in 3:
  var cd_col=c_cols[ci]
  var cr=Rect2(162.0+float(ci)*356.0,438,340,200)
  dpanel(cr,Color(0.035,0.10,0.14,0.92),Color(cd_col.r,cd_col.g,cd_col.b,0.58),8,1.2,6,Color(0,0,0,0.35),Vector2(0,2))
  draw_ornate_corners(cr,Color(cd_col.r,cd_col.g,cd_col.b,0.74),8.0)
  var ir=Rect2(cr.position.x+12.0,cr.position.y+14.0,86,86)
  dpanel(ir,Color("06141d"),Color(cd_col.r,cd_col.g,cd_col.b,0.55),6,1.0)
  draw_circle(Vector2(ir.position.x+43.0,ir.position.y+45.0),33.0,Color(cd_col.r,cd_col.g,cd_col.b,0.17))
  if ci==0:dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,f,Rect2(ir.position.x+5.0,ir.position.y+6.0,76,76))
  elif ci==1:dsheet("troops",TROOPS_TEX,8,2,f,Rect2(ir.position.x+8.0,ir.position.y+8.0,70,70))
  else:dsheet("court_hd",COURT_HD_TEX,8,1,f,Rect2(ir.position.x+6.0,ir.position.y+6.0,74,74))
  dtxt(c_titles[ci],cr.position.x+110.0,cr.position.y+14.0,16.0,Color("fff0cc"),0,true)
  dchip(c_tags[ci],cr.position.x+110.0,cr.position.y+52.0,cd_col,9.5,0,false,cd_col.lightened(0.32))
  var dl=wrap_px(c_desc[ci],214,11.0)
  for li in mini(4,dl.size()):dtxt(dl[li],cr.position.x+110.0,cr.position.y+70.0+float(li)*17.0,11.0,Color("c9d8de"))
 dtxt("提示：在「可招募」名册中选中贤才 → 招募，然后可派任总督或留在身边随行。",270,660,10.8,Color("8aa3af"))

func talent_page():
 var available=court.available(false)
 var staff=court.available(true)
 var visible_slots=staff if enlisted else available
 button("pool_list","可招募    "+str(available.size()),130,113,146,32,not enlisted,false,13)
 button("staff_list","已招募    "+str(staff.size()),284,113,146,32,enlisted,false,13)
 var when="本国人才已全部到访"
 if s.route==2:when="当前路线暂停招募"
 elif s.who==7 and homes(7).is_empty():when="建国后开启招募"
 elif s.open_slots<court.pool.size():when="下一位到访    第 %d 日"%(floori(s.next_arrival/DAY)+1)
 dtxt(NAMES[s.who]+"    /    第 %d 日    ·    "%(floori(s.t/DAY)+1)+when,1250,128,11.5,Color("a9c4d0"),2)
 if visible_slots.is_empty():
  person=-1
  _talent_empty_hall(enlisted)
  return
 # ===== 左侧名册（44×44 高清 court_hd 头像 + 金边细框 + 特质彩色微胶囊） =====
 var lp=Rect2(130,162,300,538)
 dpanel(lp,Color("0a1f2b"),Color(0.85,0.68,0.40,0.52),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
 draw_ornate_corners(lp,Color("d7ae62b8"),9.0)
 _panel_crest(lp,5,Color("123845"),"名册  %d / %d"%[visible_slots.size(),court.pool.size()])
 if person not in visible_slots:
  person=visible_slots[0]
  dossier=0
 for j in visible_slots.size():
  var i=visible_slots[j]
  var y=178.0+float(j)*60.0
  if y+54.0>692.0:break
  var p=court.pool[i]
  var r=Rect2(136,y,288,54)
  var sel=i==person
  var hov=r.has_point(mouse)
  hot.append([r,"person"+str(i)])
  var tc=_talent_trait_col(p)
  if sel:
   dpanel(r,Color(tc.r*0.20,tc.g*0.20,tc.b*0.20,0.95),Color("ffe09a"),6,1.5,4,Color(tc.r,tc.g,tc.b,0.20),Vector2(0,1))
   draw_rect(Rect2(136,y+5,4,44),Color(tc.r,tc.g,tc.b,0.95))
  else:
   dpanel(r,Color("13313f") if hov else Color("0d2431"),Color("e0ba6c") if hov else Color(0.85,0.68,0.40,0.30),6,1.0)
  # 44×44 高清 court_hd 头像 + 金边细框
  draw_rect(Rect2(147,y+4,48,48),Color(0.03,0.08,0.11,1.0))
  portrait(i,149,y+6,44)
  draw_rect(Rect2(147.5,y+4.5,47,47),Color("e0ba6c") if sel else Color(0.85,0.68,0.40,0.62),false,1.4)
  mark(149,y+6,Color("ffe6ad"),1.8)
  mark(193,y+6,Color("ffe6ad"),1.8)
  mark(149,y+50,Color("ffe6ad"),1.8)
  mark(193,y+50,Color("ffe6ad"),1.8)
  dtxt(p.name,202,y+8.0,14.0,Color("fff2d8"),0,true)
  dchip(p.trait_name,202,y+33.0,tc,8.8,0,false,tc.lightened(0.34))
  var h_o=court.officer(i)
  var stt="可招募" if h_o==null else post_text(h_o)
  dtxt(stt,419,y+12.0,8.8,Color("7fe6cd") if h_o==null else Color("ffd27a"),2)
 # ===== 右侧人物档案礼堂 =====
 var d=court.pool[person]
 var h=court.officer(person)
 var tc2=_talent_trait_col(d)
 var ec=colour(s.who)
 var dr=Rect2(446,162,816,538)
 dpanel(dr,Color("0a1f2b"),Color(0.85,0.68,0.40,0.52),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
 draw_ornate_corners(dr,Color("d7ae62b8"),9.0)
 # 顶部国色礼堂丝绸横幅
 var hb=Rect2(454,168,800,102)
 dpanel(hb,Color("0c2532"),Color(ec.r,ec.g,ec.b,0.55),7,1.2)
 var hi_=hb.grow(-2.0)
 dgrad_h(hi_,Color(0.05,0.13,0.18),Color(ec.r*0.30,ec.g*0.30,ec.b*0.30))
 # 主城水印（淡入）
 dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,s.who,Rect2(986,170,98,98),Color(1,1,1,0.15))
 # 左侧垂挂丝绸国旗
 draw_silk_banner(462,173,44,90,s.who)
 # 92×92 鎏金八角画框高清肖像（court_hd）
 var oc=Vector2(562,217)
 var oR=52.0
 var oct_pts=PackedVector2Array()
 var oct_in=PackedVector2Array()
 for k in 8:
  var ang=PI/8.0+float(k)*PI/4.0
  oct_pts.append(oc+Vector2(cos(ang),sin(ang))*oR)
  oct_in.append(oc+Vector2(cos(ang),sin(ang))*(oR-3.2))
 draw_colored_polygon(oct_pts,Color("07161e"))
 draw_colored_polygon(oct_in,Color(ec.r*0.18+0.03,ec.g*0.18+0.04,ec.b*0.18+0.05))
 var pl1=oct_pts.duplicate()
 pl1.append(oct_pts[0])
 draw_polyline(pl1,Color("e8c47a"),2.4,true)
 var pl2=oct_in.duplicate()
 pl2.append(oct_in[0])
 draw_polyline(pl2,Color(1,0.92,0.72,0.44),1.0,true)
 portrait(person,oc.x-33.0,oc.y-33.0,66)
 for k in [0,2,4,6]:
  var an2=PI/8.0+float(k)*PI/4.0
  mark(oc.x+cos(an2)*(oR+1.2),oc.y+sin(an2)*(oR+1.2),Color("ffe6ad"),2.8)
 # 右侧动态将领全身像素小人（troops_sheet，轻微呼吸动画）
 var sp_c=Vector2(1142,212)
 var breath=sin(time*2.6)
 var bob=breath*1.4
 draw_set_transform(Vector2(sp_c.x,sp_c.y+41.0),0,Vector2(1.0,0.32))
 draw_circle(Vector2.ZERO,28.0,Color(0,0,0,0.42))
 draw_set_transform(Vector2.ZERO)
 draw_circle(sp_c,37.0,Color(ec.r,ec.g,ec.b,0.10+0.04*sin(time*2.6+0.8)))
 draw_arc(sp_c,37.0,0,TAU,36,Color(0.85,0.68,0.40,0.58),1.3,true)
 draw_arc(sp_c,40.0,0,TAU,36,Color(ec.r,ec.g,ec.b,0.42),1.0,true)
 draw_set_transform(Vector2(sp_c.x,sp_c.y+42.0+bob),0,Vector2(1.0,1.0+0.014*breath))
 dsheet("troops",TROOPS_TEX,8,2,s.who,Rect2(-42.0,-84.0,84,84))
 draw_set_transform(Vector2.ZERO)
 dtxt("将领风采",sp_c.x,258.0,8.2,Color("c9b98f"),1)
 # 姓名 / 国度与头衔 / 特质 / 状态
 dtxt(d.name,628,179,25,Color("fff0cc"),0,true)
 dtxt(NAMES[s.who]+"   ·   "+d.title,628,215,11.5,Color("e6d3a8"))
 dchip(d.trait_name,628,243,tc2,10.0,0,true,Color("14100a"))
 dchip("可招募" if h==null else post_text(h),1246,183,Color("7fe6cd") if h==null else Color("ffd27a"),10.0,2,true,Color("14100a"))
 # 生平
 var bl=wrap_px(d.bio,726,13.0)
 for li in mini(2,bl.size()):dtxt(bl[li],474,282.0+float(li)*22.0,13.0,Color("e8dcc4"))
 # 特质 / 总督 / 随行 三行说明
 var sr=Rect2(474,332,776,86)
 dpanel(sr,Color(0.03,0.095,0.135,0.9),Color(0.85,0.68,0.40,0.40),6,1.0)
 draw_rect(Rect2(474,338,3,74),Color(tc2.r,tc2.g,tc2.b,0.85))
 var trw=dchip(d.trait_name,488,354,tc2,10,0,false,tc2.lightened(0.32))
 var el=fit_txt(d.effect,748,11.5,9.5)
 dtxt(d.effect,494+trw,347,el,Color("8ff0d6"))
 dtxt("总督",488,370,9.5,Color("ffd480"))
 dtxt(court.office_desc(person),522,368,11.0,Color("e8dcc4"))
 dtxt("随行",488,391,9.5,Color("ffd480"))
 dtxt(court.aura_desc(person),522,389,11.0,Color("a9c4d0"))
 if not enlisted:
  dtxt("受邀后可随行，也可以派往一座本国城市任总督。",474,432,13.0,Color("fff2d8"))
  dtxt("随行光环作用于主角周围 180px 内友军；总督特质每级效果 +3%。",474,456,11.3,Color("a9c4d0"))
  button("invite","招募    60 金",1010,442,234,46,false,me.r[0]>=60,16)
 else:
  pick_city(0)
  if district>=0:
   button("backcity","‹",474,430,40,32)
   dtxt(CAPS[district],618,436,14.0,Color("fff2d8"),1,true)
   button("nextcity","›",722,430,40,32)
   button("post1","派任总督",790,430,190,34,false,true,13)
   button("post0","召回随行",990,430,180,34,false,false,13)
   var other=court.stationed(district)
   var msg="暂无总督" if other==null else other.tag+" · "+post_text(other)
   dtxt("驻地    "+msg,474,478,11.5,Color("a9c4d0"))
  else:dtxt("取得本国城市后可派任总督。",474,446,13.0,Color("a9c4d0"))
 # 尚未招募的人才没有履历 / 星级记录（h==null），提前返回避免空引用。
 if h==null:
  dtxt("受邀招募后可查看履历、星级与总督经验。",476,532,12.0,Color("a9c4d0"))
  return
 # 履历 / 星级 / 总督经验条 / 翻页
 ddivider(474,1240,514,Color("d7ae6270"),true)
 dtxt("履历",476,528,14.0,Color("ffd480"),0,true)
 for k in 5:
  var on=k<h.rank
  mark(532.0+float(k)*15.0,537.0,Color("ffd27a") if on else Color(0.40,0.50,0.56,0.70),4.0 if on else 3.2)
 dtxt("Lv.%d"%h.rank,616,528,12.0,Color("fff2d8"),0,true)
 var exp_ratio=1.0 if h.rank>=5 else clampf(float(h.renown)/60.0,0.0,1.0)
 var eb=Rect2(476,551,360,8)
 dpanel(eb,Color(0.02,0.055,0.08,0.95),Color(0.85,0.68,0.40,0.35),4,1.0)
 if exp_ratio>0.01:dgrad_h(Rect2(477.5,552.5,357.0*exp_ratio,5.0),Color("2f9f8a"),Color("8ff2d8"))
 dtxt("已满级" if h.rank>=5 else "总督历练 %d / 60"%int(h.renown),846,548,10.5,Color("a9c4d0"))
 button("hprev","‹",1148,530,42,28)
 button("hnext","›",1200,530,42,28)
 for j in 2:
  var idx=dossier*2+j
  if idx<h.history.size():dtxt("· "+str(h.history[idx]),476,574.0+float(j)*24.0,11.5,Color("e8dcc4") if j==0 else Color("9fb6c0"))
 dtxt("提示：派任总督后该城获得对应城市特质加成；留在身边随行则为主体与周围友军提供光环。",476,646,10.3,Color("7f9aa8"))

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

# ============================ 左侧「城市」→ 城市方针（图文融合的城政规划图） ============================
const POLICY_ICON_KIND=["town","emblem","farm","mine","barracks","caravan","house"]
const POLICY_COL=[Color("8fa7b3"),Color("57d6b6"),Color("8fcf62"),Color("f0a44e"),Color("ee6a5e"),Color("ffd27a"),Color("f08a9e")]

func _city_is_capital(cc):
 var f=int(cc.get("f",8))
 if f<0 or f>=8:return false
 return Vector2(cc.p).distance_to(seat(f))<1.0

# 城市高清微缩图：首都 capitals_hd / 城镇 towns_sheet（星渡城 → capitals_hd 第 8 格）
func _city_hd_cell(cc):
 var f=int(cc.get("f",8))
 if _city_is_capital(cc):return ["capitals_hd",4,2,clampi(f,0,7)]
 if f>=0 and f<7:return ["towns",4,2,f]
 if int(cc.idx)==7:return ["capitals_hd",4,2,7]
 return ["towns",4,2,7]

func _dsheet_city(cell,rect,mod=Color.WHITE):
 if String(cell[0])=="capitals_hd":dsheet("capitals_hd",CAPITALS_HD_TEX,int(cell[1]),int(cell[2]),int(cell[3]),rect,mod)
 else:dsheet("towns",TOWNS_TEX,int(cell[1]),int(cell[2]),int(cell[3]),rect,mod)

func _draw_city_thumb(cc,rect):
 dpanel(rect,Color(0.025,0.075,0.105,0.98),Color(0.85,0.68,0.40,0.58),5,1.0)
 var pad=rect.grow(-3.0)
 var ec=colour(clampi(int(cc.get("f",0)),0,7))
 dgrad_v(pad,Color(0.08,0.17,0.22,0.95),Color(0.04,0.10,0.14,0.95))
 draw_circle(pad.get_center()+Vector2(0,-2),pad.size.x*0.40,Color(ec.r,ec.g,ec.b,0.16))
 _dsheet_city(_city_hd_cell(cc),pad.grow(-1.0))

# 7 张城市方针卡的左侧高清视觉图标：手动→市政厅、均衡→水车徽章、农业→HD 风车农场、工业→双囱冶矿厂、军事→兵营堡垒、商贸→商队马车、安抚→暖灯住宅
func _draw_policy_icon(j,x,y,size,f):
 var col=POLICY_COL[clampi(int(j),0,POLICY_COL.size()-1)]
 var c=Vector2(x+size*.5,y+size*.5)
 draw_circle(c,size*0.46,Color(col.r,col.g,col.b,0.13))
 draw_arc(c,size*0.46,0,TAU,30,Color(col.r,col.g,col.b,0.36),1.2,true)
 var ir=Rect2(x+size*.10,y+size*.10,size*.80,size*.80)
 match int(j):
  0:dsheet("towns",TOWNS_TEX,4,2,clampi(int(f),0,6),ir)
  1:draw_tech_emblem(0,c,size*0.74)
  2:dsheet("buildings",BUILDINGS_TEX,4,2,0,ir)
  3:dsheet("buildings",BUILDINGS_TEX,4,2,2,ir)
  4:dsheet("buildings",BUILDINGS_TEX,4,2,5,ir)
  5:dsheet("props_hd",PROPS_HD_TEX,4,2,2,ir)
  6:dsheet("buildings",BUILDINGS_TEX,4,2,3,ir)

func city_policy_page():
 wide_frame("城市方针   /   "+NAMES[s.who],8)
 _ornate_canvas(Rect2(118,110,1144,592))
 dtxt("国库  %d 金"%me.r[0],1206,76,12.5,GOLD,2,true)
 resource_tip(0,Rect2(1060,62,140,32))
 paper_mode=false
 var f=clampi(s.who,0,7)
 var cities=homes(s.who)
 if cities.is_empty():
  var er=Rect2(340,210,600,290)
  dpanel(er,Color("0b2230"),Color(0.85,0.68,0.40,0.55),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
  draw_ornate_corners(er,Color("d7ae62c0"),11.0)
  draw_silk_banner(er.position.x+28,er.position.y+36,64,104,s.who)
  dtxt("尚未建国",er.position.x+360,er.position.y+62,26,Color("ffe6b0"),1,true)
  dtxt("前往星渡城靠近市政厅按 F 和平接管（80 金 30 粮），",er.position.x+360,er.position.y+110,12,Color("c4d7de"),1)
  dtxt("建国后即可为每座城市设定方针。",er.position.x+360,er.position.y+132,12,Color("c4d7de"),1)
  button("capital","前往星渡城",er.position.x+250,er.position.y+196,280,44,false,true,15)
  paper_mode=false
  return
 if district<0 or district>=s.cities.size() or s.cities[district].f!=s.who:district=cities[0].idx
 # 顶部快捷：全部均衡 / 全部手动
 button("policy_all:1","全部均衡方针",128,114,124,30,false,false,12)
 button("policy_all:0","全部改为手动",256,114,132,30,false,false,12)
 inspect_number(Rect2(128,114,260,30),"全国方针",["全部均衡方针：所有己方城市改为「均衡发展」并自动补齐建设与驻防。","全部改为手动：所有己方城市改为「手动管理」，停止自动下单。"])
 dtxt("己方城市  %d / 8  ·  点击左侧城市切换"%cities.size(),414,122,11.5,Color("a9c4d0"))
 # ===== 左侧城市列表：每行左侧嵌迷你高清建筑缩略图 =====
 var lp=Rect2(124,158,268,536)
 dpanel(lp,Color("0a1f2b"),Color(0.85,0.68,0.40,0.52),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
 draw_ornate_corners(lp,Color("d7ae62b8"),9.0)
 _panel_crest(lp,8,Color("123845"),"城市列表")
 for j in 8:
  if j>=cities.size():break
  var cc=cities[j]
  var y=174.0+float(j)*62.5
  if y+58.0>690.0:break
  var r=Rect2(130,y,256,56)
  hot.append([r,"policy_sel:"+str(cc.idx)])
  var sel=cc.idx==district
  var hov=r.has_point(mouse)
  var cf=colour(cc.f)
  if sel:
   dpanel(r,Color(cf.r*0.20,cf.g*0.20,cf.b*0.20,0.95),Color("ffe09a"),6,1.5,4,Color(cf.r,cf.g,cf.b,0.20),Vector2(0,1))
   draw_rect(Rect2(130,y+5,4,46),Color(cf.r,cf.g,cf.b,0.95))
  else:
   dpanel(r,Color("13313f") if hov else Color("0d2431"),Color("e0ba6c") if hov else Color(0.85,0.68,0.40,0.30),6,1.0)
  _draw_city_thumb(cc,Rect2(139,y+5,46,46))
  dtxt(CAPS[cc.idx],194,y+9.5,13.8,Color("fff2d8") if sel else Color("e6d9bd"),0,true)
  var pidx=clampi(int(cc.policy),0,6)
  dchip(str(court.POLICY[pidx]),387,y+19.5,POLICY_COL[pidx],8.2,2,sel,Color("14100a") if sel else POLICY_COL[pidx].lightened(0.34))
  var gov=court.stationed(cc.idx)
  var gname=gov.tag if gov!=null else "无总督"
  var info="%d/%d · 满意%d · %s · 队列%d"%[cc.pop,cc.cap,int(cc.mood),gname,cc.works.size()]
  var isz=fit_txt(info,240,10.0,8.6)
  dtxt(info,194,y+34.5,isz,Color("a9c4d0"))
 # ===== 右上：深青鎏金城景横幅（真实高清城市建模 + 圆形总督小头像 + 5 项图标指标胶囊） =====
 var c=s.cities[district]
 var bnr=Rect2(402,116,850,116)
 var cf2=colour(c.f)
 dpanel(bnr,Color("0a212d"),Color("d7ae6290"),8,1.2,8,Color(0,0,0,0.4),Vector2(0,3))
 var bi=bnr.grow(-3.0)
 dgrad_h(bi,Color("0b2735"),Color(cf2.r*0.26,cf2.g*0.26,cf2.b*0.26))
 var wm=_city_hd_cell(c)
 _dsheet_city(wm,Rect2(bnr.end.x-168,122,152,152),Color(1,1,1,0.15))
 dgrad_h(Rect2(bnr.end.x-240,120,120,106),Color(0.06,0.14,0.18,0.0),Color(0.06,0.14,0.18,0.36))
 draw_rect(bi,Color(0.85,0.68,0.40,0.30),false,1.0)
 draw_ornate_corners(bnr,Color("e2bb70c8"),10.0)
 # 左侧真实高清城市建模
 var cr=Rect2(410,124,98,98)
 dpanel(cr,Color(0.025,0.075,0.105,0.95),Color(cf2.r,cf2.g,cf2.b,0.55),6,1.0)
 draw_circle(cr.get_center()+Vector2(0,4),42,Color(cf2.r,cf2.g,cf2.b,0.16))
 _dsheet_city(wm,cr.grow(-4.0))
 # 驻城总督：圆形小头像（court_hd）
 var officer=court.advisors.get(district)
 var av=Vector2(538,136)
 draw_circle(av,23.0,Color(0.02,0.06,0.085,0.95))
 draw_circle(av,20.0,Color(cf2.r*0.22,cf2.g*0.22,cf2.b*0.22))
 if officer!=null:portrait(officer.pid,av.x-16.0,av.y-16.0,32)
 else:sigil(14,av.x,av.y,24)
 draw_arc(av,21.5,0,TAU,28,Color("e0ba6c") if officer!=null else Color(0.55,0.62,0.68,0.6),1.6,true)
 draw_arc(av,24.0,0,TAU,28,Color(cf2.r,cf2.g,cf2.b,0.55),1.0,true)
 dtxt("主官",av.x,160.0,8.2,Color("a9c4d0"),1)
 # 城名 + 总督与特质
 dtxt(CAPS[district],576,126,21,Color("fff0cc"),0,true)
 var od=court.pool[officer.pid] if officer!=null else null
 if od!=null:
  dchip(officer.tag+" · "+od.trait_name,692,141,Color("ffd27a"),9.5,0,false,Color("ffe6b8"))
  var eff_txt=od.effect+"（每级 +3%）"
  var esz=fit_txt(eff_txt,570,10.2,8.8)
  dtxt(eff_txt,576,158.0,esz,Color("8ff0d6"))
 else:
  dchip("暂无主官",692,141,Color("8fa7b3"),9.5,0,false,Color("c7d6dc"))
  dtxt("可在左侧「人才」派任总督获得城市特质加成。",576,158.0,10.2,Color("a9c4d0"))
 # 右侧：当前施工
 var task_txt="暂无施工任务"
 if not c.works.is_empty():task_txt="队列 %d 项  ·  首项 %s"%[c.works.size(),towns.name(c.task) if c.task>=0 else "—"]
 dtxt("当前施工",bnr.end.x-14.0,124,10.5,Color("ffd480"),2,true)
 var tsz2=fit_txt(task_txt,184,11.0,8.8)
 dtxt(task_txt,bnr.end.x-14.0,144,tsz2,Color("fff2d8"),2)
 dtxt("待业 %d 人 · 可用地块 %d/%d"%[idle(c),industry.limit(c)-industry.used(c),industry.limit(c)],bnr.end.x-14.0,163,9.3,Color("a9c4d0"),2)
 # 5 项带图标指标胶囊
 var caps=[
  [5,"人口","%d/%d"%[c.pop,c.cap],Color("57d6b6")],
  [1,"存粮","%d"%int(c.stock[1]),Color("8fcf62")],
  [7,"城防","%d"%int(c.hp),Color("7fd0f5")],
  [4,"生产力","%.1f"%industry.power(c),Color("f0a44e")],
  [8,"地块","%d/%d"%[industry.limit(c)-industry.used(c),industry.limit(c)],Color("ffd27a")]
 ]
 var cap_x=576.0
 for cap in caps:
  var cw_=dtw(str(cap[2]),10.2)+dtw(str(cap[1]),9.6)+32.0
  var cy_=207.0
  dpanel(Rect2(cap_x,195.0,cw_,24.0),Color(0.025,0.075,0.105,0.92),Color(cap[3].r,cap[3].g,cap[3].b,0.50),12,1.0)
  sigil(int(cap[0]),cap_x+13.0,cy_,15)
  dtxt(str(cap[1]),cap_x+23.0,200.4,9.6,Color("a9c4d0"))
  dtxt(str(cap[2]),cap_x+26.0+dtw(str(cap[1]),9.6),200.2,10.2,Color("fff2d8"),0,true)
  cap_x+=cw_+7.0
 # ===== 城市定位 / 7 张图文融合方针卡 =====
 dtxt("城市定位 / 方针",406,244,13.0,Color("ffd480"),0,true)
 dtxt("·  点击立即生效  ·  选中项亮金描边并带左上角勾徽",520,245,10.3,Color("a9c4d0"))
 var gx=[402,690,978]
 var gy=[268,362,456]
 for j in 7:
  var x=float(gx[j%3])
  var y=float(gy[floori(j/3.0)])
  var r=Rect2(x,y,272,84)
  hot.append([r,"policy_set:"+str(j)])
  var sel=int(c.policy)==j
  var hov=r.has_point(mouse)
  var pcol=POLICY_COL[j]
  if sel:
   var pls=0.5+0.5*sin(time*3.6)
   dpanel(r,Color(pcol.r*0.16,pcol.g*0.16,pcol.b*0.16,0.96),Color("ffe08a"),8,2.0,8,Color(1.0,0.80,0.36,0.20+0.12*pls),Vector2(0,1))
  else:
   dpanel(r,Color("14313f") if hov else Color("0e2634"),Color("e0ba6c") if hov else Color(0.85,0.68,0.40,0.34),8,1.2 if hov else 1.0)
  _draw_policy_icon(j,x+6.0,y+6.0,72.0,f)
  dtxt(str(j)+"  "+str(court.POLICY[j]),x+84.0,y+12.0,14.0,Color("ffe08a") if sel else Color("fff2d8"),0,true)
  if sel:
   var bc=Vector2(x+13.0,y+13.0)
   draw_circle(bc,9.0,Color("164b44"))
   draw_arc(bc,9.0,0,TAU,20,Color("ffe08a"),1.6,true)
   dtxt("✓",bc.x,bc.y-5.0,10.5,Color("ffe6a6"),1,false,Color(0,0,0,0.0))
  var lines=wrap_px(court.POLICY_DESC[j],172,10.0)
  for li in mini(3,lines.size()):dtxt(lines[li],x+84.0,y+35.0+float(li)*14.5,10.0,Color("e8dcc4") if sel else Color("a8c2ce"))
  inspect_number(r,court.POLICY[j]+"  ·  城市方针",wrap_px(court.POLICY_DESC[j],270,14))
 # 劳力分配优先
 var pr=Rect2(690,456,272,84)
 dpanel(pr,Color("0d2532"),Color(0.85,0.68,0.40,0.36),8,1.0)
 _panel_crest(pr,4,Color("123845"),"劳力分配优先")
 var pri=["自动","粮","木","矿"]
 for p in 4:button("policy_prior:"+str(p),pri[p],704.0+float(p)*62.0,492,56,32,int(c.prior)==p,false,12)
 inspect_number(pr,"劳力分配优先",["自动：按城市方针与粮食缺口自动调配。","粮 / 木 / 矿：待业人口优先补入对应岗位。"])
 # 本城快捷操作
 var qr=Rect2(978,456,272,84)
 dpanel(qr,Color("0d2532"),Color(0.85,0.68,0.40,0.36),8,1.0)
 _panel_crest(qr,8,Color("3a2c16"),"本城快捷操作")
 button("policy_build:"+str(c.idx),"进入本城建设",990,500,124,34,false,true,12)
 button("policy_demolish:"+str(c.idx),"拆除建筑",1122,500,116,34,false,false,12)
 # ===== 最近政报 =====
 var rp=Rect2(402,552,850,140)
 dpanel(rp,Color("0a1f2b"),Color(0.85,0.68,0.40,0.50),8,1.0,6,Color(0,0,0,0.3),Vector2(0,2))
 draw_ornate_corners(rp,Color("d7ae62a8"),8.0)
 _panel_crest(rp,9,Color("123845"),"最近政报")
 if not c.has("reports") or c.reports.is_empty():
  dtxt("尚无自动政报。选择非「手动管理」方针后，官员会在这里说明自动订单。",418,598,11.5,Color("a9c4d0"))
 else:
  for j in mini(4,c.reports.size()):
   var ry=580.0+float(j)*23.0
   draw_line(Vector2(420.0,ry+6.0),Vector2(431.0,ry+6.0),Color(0.36,0.85,0.72,0.6),1.4,true)
   dtxt(str(c.reports[j]),440.0,ry,11.2,Color("e8dcc4") if j==0 else Color("9fb6c0"))
 paper_mode=false

# ============================ 左侧「科研」→ 文明 6 星图观测室 × 全局科技树 ============================
# 深空星图观测室：5 大时代竖带 + 顶部 5 面时代彩旗横标 + 4 分支 × 7 阶层公共科技 + 底部本国专属特色星带。
# 节点卡片：左侧 48px 鎏金彩绘圆徽章（已完成翠玉金环 / 在研旋转金弧进度环 / 锁定压暗去饱和）、
# 右上《维多利亚 3》生产方式小缎带、左下尤里卡闪电胶囊、底部在研进度条；底部为「古龙遗迹学者」插画横栏。
const TECH_VIEW=Rect2(124,116,1132,580)
const TECH_BAR_RECT=Rect2(820,138,428,8)
# 默认「一屏尽览」使用紧凑列距 141px；一旦滚轮/拖拽/时代旗触发卷轴，切到宽列距 160px 并平移 tech_scroll_x。
const TECH_SCROLL_MAX=134.0
const TECH_NODE_W=132.0
const TECH_NODE_H=70.0
const TECH_COL_X0=130.0
const TECH_COL_PITCH=141.0
const TECH_COL_X0_WIDE=134.0
const TECH_COL_PITCH_WIDE=160.0
const TECH_ROW_Y0=180.0
const TECH_ROW_PITCH=76.0
const TECH_UNIQ_Y=487.0
const TECH_ERA_X=[124.0,407.0,689.5,971.5,1112.5,1256.0]
const TECH_ERA_ROMAN=["I","II","III","IV","V"]
const TECH_ERA_TAG=["拓荒与启蒙","城邦与工艺","列国与战阵","秘境与深渊","弑神与终焉"]
const TECH_BRANCH_DARK=[Color("5fd6b0"),Color("f0a44e"),Color("f07068"),Color("b28cf0")]

var _tech_star_cache=[]

# ---- 科技树横向卷轴接口（时代卷轴：鼠标拖拽 / 滚轮左右平移 / 顶部时代旗跳转 / 顶部滚动条） ----
func _tech_scrolling():return tech_scroll_x>0.01 or tech_drag
func _tech_x0():return TECH_COL_X0_WIDE if _tech_scrolling() else TECH_COL_X0
func _tech_pitch():return TECH_COL_PITCH_WIDE if _tech_scrolling() else TECH_COL_PITCH
func _tech_scroll_limit():return 134.0
func tech_content_width():return TECH_VIEW.size.x+_tech_scroll_limit()
func tech_scroll_max():return _tech_scroll_limit()
func clamp_tech_scroll():
 tech_scroll_x=clampf(tech_scroll_x,0.0,_tech_scroll_limit())
 return tech_scroll_x
func tech_era_scroll(i):
 var units=[0,2,4,6,7]
 return clampf(float(units[clampi(int(i),0,4)])*TECH_COL_PITCH_WIDE-8.0,0.0,_tech_scroll_limit())
func tech_era_scroll_row(_i):return 0.0
func tech_unit_x(unit,scroll=-1.0):
 if scroll>=0.0:return TECH_COL_X0_WIDE+float(clampi(int(unit),0,7))*TECH_COL_PITCH_WIDE-float(scroll)
 return _tech_x0()+float(clampi(int(unit),0,7))*_tech_pitch()-tech_scroll_x
func tech_col_x(col,scroll=-1.0):return tech_unit_x(col,scroll)
func tech_row_y(row):return TECH_ROW_Y0+float(clampi(int(row),0,3))*TECH_ROW_PITCH
# 卷轴视口内的完整节点才绘制/命中（卷轴平移时两端节点依次进出视口，绝不溢出抽屉）。
func _tech_visible(r):return r.position.x>=TECH_VIEW.position.x-0.6 and r.end.x<=TECH_VIEW.end.x+0.6

func fit_font_size(text,maxw,base,min_sz=9):
 return fit_txt(text,maxw,base,min_sz)

func _tech_era_name(e):
 return str(tech_tree.ERAS[clampi(int(e),0,4)])

func _tech_branch_col(b):
 return TECH_BRANCH_DARK[clampi(int(b),0,3)]

func _tech_pm_color(nd):
 # 生产方式小缎带配色：生产方式 / 制度 / 兵种 / 战法 四类高辨识度色（维多利亚 3 风格）。
 var tag=str(nd.get("pm_tag",""))
 var base=Color("d09a48")
 if tag.begins_with("制度"):base=Color("3f86ad")
 elif tag.begins_with("兵种"):base=Color("bf5948")
 elif tag.begins_with("战法"):base=Color("8a63be")
 return base

func _tech_stars():
 if _tech_star_cache.is_empty():
  var rng=RandomNumberGenerator.new()
  rng.seed=20261231
  for i in 120:
   _tech_star_cache.append([rng.randf_range(130.0,1250.0),rng.randf_range(120.0,690.0),rng.randf_range(0.6,1.8),rng.randf_range(0.0,TAU),rng.randf_range(0.5,2.1)])
 return _tech_star_cache

# 节点所在列：T0..T3→0..3，T4 默认→4（mil_6 / ele_6 双线并行→5），T5→6，T6→7。
func _tech_col_of(nd):
 var t=int(nd.tier)
 var id=str(nd.id)
 if t>=5:return t+1
 if t==4 and (id=="mil_6" or id=="ele_6"):return 5
 return t

func _tech_node_rect(nd):
 var col=_tech_col_of(nd)
 var x=tech_unit_x(col)
 if int(nd.branch)==4:return Rect2(x,TECH_UNIQ_Y,TECH_NODE_W,TECH_NODE_H)
 return Rect2(x,TECH_ROW_Y0+float(int(nd.branch))*TECH_ROW_PITCH,TECH_NODE_W,TECH_NODE_H)

# 前置连线折线路由：同排直线 / 跨分支沿列间缝隙折线 / 同排分叉与跨空列绕行排间缝隙。
func _tech_edge_points(rq,nd):
 var ar=_tech_node_rect(rq)
 var br=_tech_node_rect(nd)
 var ac=Vector2(ar.end.x,ar.position.y+TECH_NODE_H*.5)
 var bc=Vector2(br.position.x,br.position.y+TECH_NODE_H*.5)
 var did=str(nd.id)
 if int(rq.branch)!=int(nd.branch):
  var lane=br.position.x-4.5
  return PackedVector2Array([ac,Vector2(lane,ac.y),Vector2(lane,bc.y-8.0),Vector2(bc.x,bc.y-8.0)])
 if did in ["mil_6","ele_6"]:
  var gy=ar.end.y+3.0
  var lane1=ar.end.x+4.5
  var lane2=br.position.x-4.5
  return PackedVector2Array([Vector2(ac.x,ar.position.y+22.0),Vector2(lane1,ar.position.y+22.0),Vector2(lane1,gy),Vector2(lane2,gy),Vector2(lane2,br.position.y+22.0),Vector2(bc.x,br.position.y+22.0)])
 if did in ["mil_7","ele_7"] and absf(ac.y-bc.y)<1.0:
  var gy2=ar.end.y+3.0
  var la=ac.x+4.5
  var lb=bc.x-4.5
  return PackedVector2Array([Vector2(ac.x,ar.position.y+48.0),Vector2(la,ar.position.y+48.0),Vector2(la,gy2),Vector2(lb,gy2),Vector2(lb,br.position.y+48.0),Vector2(bc.x,br.position.y+48.0)])
 return PackedVector2Array([ac,bc])

func _tech_tip_rows(f,id,rate):
 var nd=tech_tree.node(id)
 if nd.is_empty():return []
 var miss=tech_tree.missing(f,id)
 var is_done=tech_tree.has(f,id)
 var is_res=tech_tree.researching(f,id)
 var ready=tech_tree.eureka_done(f,id)
 var cost=tech_tree.cost(f,id)
 var et=tech_tree.effective_time(f,id)
 var bt=float(nd.time)
 var rows=[str(nd.desc)]
 rows.append("🏷 "+str(nd.get("pm_tag","")))
 if is_done:
  rows.append("⚡ 灵感（尤里卡）：已研完该项科技")
 elif ready:
  rows.append("⚡ 灵感已触发：研究耗时 −40%%（%d → %d 秒）"%[int(bt),ceili(et)])
 else:
  rows.append("⚡ 灵感未触发：%s（触发后耗时 −40%%）"%str(nd.get("eureka_desc","")))
 rows.append("费用 %d 金  ·  基础耗时 %d 秒%s"%[cost,int(bt),("  ·  当前 %d 秒"%ceili(et)) if ready and not is_done else ""])
 if nd.req.is_empty():rows.append("前置：无")
 else:
  var names=[]
  for rq in nd.req:names.append(str(tech_tree.node(rq).name)+("（已研）" if tech_tree.has(f,rq) else "（未研）"))
  rows.append("前置："+" + ".join(names))
 if rate>0.0:rows.append("按当前科研速度 %.2f / 秒，预计 %d 秒完成"%[rate,ceili(et/maxf(0.01,rate))])
 else:rows.append("尚无城市 / 研究所提供科研速度")
 rows.append("纪元：%s  ·  %s"%[str(tech_tree.ERAS[clampi(int(nd.get("era",0)),0,4)]),("已进入" if tech_tree.era_ready(f,id) else "尚未进入（不阻挡研究）")])
 rows.append("状态："+("已研" if is_done else ("在研 · %d%%"%roundi(tech_tree.progress(f)*100.0) if is_res else ("可研 · 点击开研" if miss.is_empty() else "锁定 · 需前置 "+" + ".join(miss)))))
 if str(nd.get("flavor",""))!="":rows.append("「"+str(nd.flavor)+"」")
 return rows

func _tech_draw_node(nd,r,f,hov):
 var id=str(nd.id)
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 var is_done=tech_tree.has(f,id)
 var is_res=tech_tree.researching(f,id)
 var miss=tech_tree.missing(f,id)
 var avail=miss.is_empty() and not is_done and not is_res
 var uniq=int(nd.branch)==4
 var bc=_tech_branch_col(nd.branch)
 var pulse=0.5+0.5*sin(time*4.2)
 # ---- 卡片底：4 种清晰状态 ----
 if is_done:
  dpanel(r,Color("0a2a30"),Color("55d9b6"),7,1.5,5,Color(0.25,0.80,0.68,0.16),Vector2(0,1))
 elif is_res:
  dpanel(r,Color("113039"),Color("ffd684"),7,1.8,8,Color(1.0,0.78,0.34,0.20+0.12*pulse),Vector2(0,1))
 elif avail:
  if uniq:
   dpanel(r,Color("1b2c34"),Color("ffe09a") if hov else Color("e6b45c"),7,2.0 if hov else 1.4,6,Color(1.0,0.80,0.42,0.24 if hov else 0.12),Vector2(0,1))
  else:
   dpanel(r,Color("16414f") if hov else Color("123543"),Color("ffe3a3") if hov else Color("cfa860"),7,2.0 if hov else 1.3,6,Color(0,0,0,0.4),Vector2(0,1))
 else:
  dpanel(r,Color("0c1f2a"),Color("2c4554"),7,1.0,0)
 # 顶部内高光
 draw_line(Vector2(x+8.0,y+1.8),Vector2(x+w-8.0,y+1.8),Color(1,1,1,0.10 if (is_done or is_res or avail) else 0.04),1.0)
 # ---- 左侧 48×48 鎏金彩绘圆徽章 + 状态光环 ----
 var ec=Vector2(x+28.0,y+35.0)
 if is_done:draw_circle(ec,27.5,Color(0.30,0.88,0.74,0.16))
 elif is_res:draw_circle(ec,28.5,Color(1.0,0.80,0.36,0.14+0.08*pulse))
 elif avail:draw_circle(ec,26.0,Color(bc.r,bc.g,bc.b,0.18 if uniq else 0.11))
 var tint=Color.WHITE if (is_done or is_res or avail) else Color(0.40,0.45,0.52,0.58)
 var icon_slot=int(nd.icon) if nd.has("icon") else int(nd.branch)*4+int(nd.era)
 draw_tech_emblem(icon_slot,ec,48.0,tint)
 if is_done:
  draw_arc(ec,25.5,0,TAU,40,Color(0.36,0.90,0.76,0.95),2.2,true)
  draw_arc(ec,28.2,0,TAU,40,Color(1.0,0.86,0.52,0.72),1.2,true)
 elif is_res:
  var prg=tech_tree.progress(f)
  draw_arc(ec,26.8,0,TAU,40,Color(0.04,0.10,0.14,0.88),3.4,true)
  draw_arc(ec,26.8,-PI/2.0,-PI/2.0+TAU*clampf(prg,0.03,1.0),40,Color("ffe08a"),3.2,true)
  var ra=time*2.6
  draw_arc(ec,29.8,ra,ra+1.3,14,Color(1.0,0.96,0.78,0.90),2.0,true)
  var endp=ec+Vector2(cos(-PI/2.0+TAU*clampf(prg,0.0,1.0)),sin(-PI/2.0+TAU*clampf(prg,0.0,1.0)))*26.8
  draw_circle(endp,3.4,Color(1.0,0.95,0.72,0.95))
 elif avail:
  draw_arc(ec,25.0,0,TAU,36,Color(bc.r,bc.g,bc.b,0.85 if uniq else 0.62),1.4,true)
 else:
  draw_arc(ec,24.5,0,TAU,32,Color(0.35,0.48,0.58,0.45),1.2,true)
 if uniq and (is_done or is_res or avail):
  mark(x+9.5,y+10.0,Color("ffe08a"),3.2)
 # ---- 右上《维多利亚 3》生产方式小缎带（pm_tag） ----
 var pm=str(nd.get("pm_tag",""))
 if pm!="":
  var short_pm=pm.get_slice("：",1) if "：" in pm else pm
  if short_pm=="":short_pm=pm
  var pmc=_tech_pm_color(nd)
  var rsz=8.6
  var rtxt_s=short_pm
  if dtw(rtxt_s,rsz)>66.0:rtxt_s=rtxt_s.left(7)
  var rw_=dtw(rtxt_s,rsz)+14.0
  var rx=x+w-5.0-rw_
  var ry=y-5.0
  var rh=13.0
  var ribbon=PackedVector2Array([Vector2(rx+5.0,ry),Vector2(rx+rw_,ry),Vector2(rx+rw_,ry+rh),Vector2(rx+2.0,ry+rh),Vector2(rx,ry+rh*.5)])
  var sh_p=PackedVector2Array()
  for p in ribbon:sh_p.append(p+Vector2(0.8,1.6))
  draw_colored_polygon(sh_p,Color(0,0,0,0.38))
  draw_colored_polygon(ribbon,pmc.darkened(0.10 if (is_done or is_res or avail) else 0.42))
  draw_polyline(PackedVector2Array([ribbon[0],ribbon[1],ribbon[2],ribbon[3],ribbon[4],ribbon[0]]),Color(minf(1.0,pmc.r+0.22),minf(1.0,pmc.g+0.22),minf(1.0,pmc.b+0.22),0.62 if (is_done or is_res or avail) else 0.30),1.0,true)
  dtxt(rtxt_s,rx+rw_*.5+1.5,ry+2.4,rsz,Color("fff6e2") if (is_done or is_res or avail) else Color("a8b8c2"),1,false,Color(0,0,0,0.6))
 # ---- 名称与状态行 ----
 var tx_=x+55.0
 var tw_=w-59.0
 var nm=str(nd.name)
 var nsz=fit_txt(nm,tw_,12.0,8.5)
 var ncol=Color("8ff0d6") if is_done else (Color("ffe08a") if is_res else (Color("fff3dc") if avail else Color("7f97a3")))
 dtxt(nm,tx_,y+12.5,nsz,ncol,0,true,Color(0,0,0,0.6))
 if is_done:
  dtxt("✓ 已研",tx_,y+29.0,9.0,Color("7fe6cd"))
 elif is_res:
  dtxt("在研 %d%% · 剩%d秒"%[roundi(tech_tree.progress(f)*100.0),ceili(float(me.get("tech_clock",0.0)))],tx_,y+29.0,8.6,Color("ffd27a"))
 elif avail:
  dtxt("%d金 · %d秒"%[tech_tree.cost(f,id),int(tech_tree.effective_time(f,id))],tx_,y+29.0,9.0,Color("ffe6b0"))
 else:
  dtxt("锁定",tx_,y+29.0,9.0,Color("7f97a3"))
 # ---- 左下：尤里卡闪电胶囊（已触发亮金发光 ⚡ -40% / 未触发淡青标示条件 / 已研暗翡翠） ----
 var ek_id=str(nd.get("eureka_id",""))
 if ek_id!="":
  var ready=tech_tree.eureka_done(f,id)
  var py=y+51.5
  if ready and is_done:
   dpanel(Rect2(tx_,py-7.5,52.0,15.0),Color(0.09,0.27,0.26,0.95),Color(0.42,0.82,0.72,0.75),7,1.0)
   dtxt("⚡ 已触发",tx_+26.0,py-4.8,8.4,Color("8fead6"),1,false,Color(0,0,0,0.0))
  elif ready:
   var gl=0.5+0.5*sin(time*4.0+float(nd.tier))
   dpanel(Rect2(tx_,py-7.5,46.0,15.0),Color("f6c655"),Color("fff0b8"),7,1.0,4,Color(1.0,0.82,0.32,0.30+0.20*gl),Vector2.ZERO)
   dtxt("⚡ -40%",tx_+23.0,py-4.8,8.6,Color("3a2304"),1,false,Color(0,0,0,0.0))
  else:
   var c_ek=Color("9ad0de") if avail else Color("6c8794")
   dpanel(Rect2(tx_,py-7.5,54.0,15.0),Color(0.05,0.16,0.21,0.92),Color(c_ek.r,c_ek.g,c_ek.b,0.52),7,1.0)
   dtxt("⚡ 未触发",tx_+27.0,py-4.8,8.2,c_ek,1,false,Color(0,0,0,0.0))
 # ---- 在研节点底部进度条 / 已研与可研节点底部色线 ----
 if is_res:
  var prg2=tech_tree.progress(f)
  dpanel(Rect2(x+8.0,y+h-7.5,w-16.0,3.6),Color(0.02,0.05,0.08,0.95),Color(0,0,0,0),2,1)
  dgrad_h(Rect2(x+9.0,y+h-6.6,maxf(2.0,(w-18.0)*clampf(prg2,0.0,1.0)),1.8),Color("ffcf6a"),Color("ffe9ad"))
 elif is_done:
  draw_line(Vector2(x+12.0,y+h-3.0),Vector2(x+w-12.0,y+h-3.0),Color(0.36,0.88,0.74,0.55),1.4,true)
 elif avail:
  draw_line(Vector2(x+12.0,y+h-3.0),Vector2(x+w-12.0,y+h-3.0),Color(bc.r,bc.g,bc.b,0.72),1.4,true)
 if avail:hot.append([r,"tech_start:"+id])

func tech_tree_view():
 wide_frame("科研   /   全局科技树",10)
 paper_mode=false
 var f=clampi(s.who,0,7)
 clamp_tech_scroll()
 var cv=TECH_VIEW
 # ===== 深空星图观测室底板：#081924 → #0d2839 =====
 dpanel(cv,Color("081924"),Color("d7ae6290"),8,1.2,10,Color(0,0,0,0.48),Vector2(0,4))
 var inner=Rect2(124,116,1132,580)
 dgrad_v(inner,Color("0a2030"),Color("0e2a3a"))
 draw_rect(inner,Color(0.85,0.68,0.40,0.30),false,1.0)
 # 星云与闪烁星点
 draw_circle(Vector2(1052,214),150,Color(0.20,0.48,0.66,0.055))
 draw_circle(Vector2(236,566),132,Color(0.42,0.34,0.70,0.050))
 draw_circle(Vector2(704,338),190,Color(0.12,0.42,0.42,0.036))
 for st in _tech_stars():
  var tw=0.35+0.55*(0.5+0.5*sin(time*float(st[4])+float(st[3])))
  draw_circle(Vector2(st[0],st[1]),float(st[2]),Color(0.95,0.90,0.74,0.30*tw))
 # 极淡金色经纬格网
 for gx in range(160,1256,64):
  draw_line(Vector2(gx,178),Vector2(gx,693),Color(0.85,0.70,0.42,0.055),1.0)
 for gy in range(180,694,52):
  draw_line(Vector2(124,gy),Vector2(1256,gy),Color(0.85,0.70,0.42,0.055),1.0)
 # 时代垂直分区竖带（5 段）
 for e in 5:
  var ex0=float(TECH_ERA_X[e])
  var ex1=float(TECH_ERA_X[e+1])
  var ecol=Color(tech_tree.ERA_COL[e])
  draw_rect(Rect2(ex0,178.0,ex1-ex0,514.0),Color(ecol.r,ecol.g,ecol.b,0.085 if e%2==0 else 0.048))
  if e>0:draw_line(Vector2(ex0,178),Vector2(ex0,692),Color(0.85,0.70,0.42,0.16),1.0)
 # 右下角 10% 透明度本国高清主城星图水印
 dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,f,Rect2(1000,446,256,256),Color(1,1,1,0.10))
 # ===== 顶部摘要行 =====
 var rate=tech_tree.rate(f)
 var total=tech_tree.nodes_for(f).size()
 var done_n=tech_tree.count(f)
 var rid=str(me.get("research_id",""))
 dtxt("科研速率",133,118.5,10.5,Color("8fb6c4"))
 dtxt("%.2f / 秒"%rate,188,117.5,13,JADE,0,true)
 draw_line(Vector2(294,121),Vector2(294,137),Color(0.85,0.68,0.40,0.30),1.0)
 dtxt("已研",306,118.5,10.5,Color("8fb6c4"))
 dtxt("%d / %d"%[done_n,total],336,117.5,13,Color("fff2d6"),0,true)
 draw_line(Vector2(408,121),Vector2(408,137),Color(0.85,0.68,0.40,0.30),1.0)
 if rid!="" and tech_tree.by_id.has(rid):
  dtxt("在研  %s  ·  %d%%  ·  剩余 %d 秒"%[str(tech_tree.node(rid).name),roundi(tech_tree.progress(f)*100.0),ceili(float(me.get("tech_clock",0.0)))],420,117.5,12.5,GOLD,0,true)
 else:
  dtxt("点击可研节点开研  ·  悬停查看条件、灵感与生产方式",420,118.5,11.5,Color("a9c4d0"))
 # 右侧图例
 var lg=[["● 已研",Color("6fe6cb")],["◐ 在研",Color("ffd27a")],["○ 可研",Color("fff2d6")],["✕ 锁定",Color("7f97a3")]]
 var lx=1248.0
 for k in range(lg.size()-1,-1,-1):
  var lw_=dtw(lg[k][0],10.0)
  dtxt(lg[k][0],lx-lw_,121.0,10.0,lg[k][1])
  lx-=lw_+12.0
 # ===== 顶部 5 时代彩旗横标（吞尾横旗，当前时代高亮金边） =====
 var cur_era=int(s.get("era",0))
 for e in 5:
  var px0=float(TECH_ERA_X[e])+2.0
  var px1=float(TECH_ERA_X[e+1])-2.0
  var pr=Rect2(px0,147.0,px1-px0,28.0)
  hot.append([Rect2(pr.position.x,pr.position.y,pr.size.x-12.0,pr.size.y),"tech_era:"+str(e)])
  var ecol2=Color(tech_tree.ERA_COL[e])
  var cur=e==cur_era
  var base_p=ecol2.darkened(0.22 if cur else 0.46)
  var notch=12.0
  var cloth=PackedVector2Array([Vector2(pr.position.x,pr.position.y),Vector2(pr.end.x-notch,pr.position.y),Vector2(pr.end.x,pr.position.y+14.0),Vector2(pr.end.x-notch,pr.end.y),Vector2(pr.position.x,pr.end.y)])
  draw_colored_polygon(PackedVector2Array([Vector2(pr.position.x+1.5,pr.position.y+2.0),Vector2(pr.end.x-notch+1.5,pr.position.y+2.0),Vector2(pr.end.x+1.5,pr.position.y+16.0),Vector2(pr.end.x-notch+1.5,pr.end.y+2.0),Vector2(pr.position.x+1.5,pr.end.y+2.0)]),Color(0,0,0,0.32))
  draw_colored_polygon(cloth,base_p)
  draw_colored_polygon(PackedVector2Array([Vector2(pr.position.x,pr.position.y),Vector2(pr.end.x-notch,pr.position.y),Vector2(pr.end.x-notch,pr.position.y+9.0),Vector2(pr.position.x,pr.position.y+9.0)]),Color(1,1,1,0.10 if cur else 0.06))
  var edge_c=Color("ffe3a3") if cur else Color(ecol2.r*0.75+0.2,ecol2.g*0.75+0.2,ecol2.b*0.75+0.2,0.55)
  draw_polyline(PackedVector2Array([cloth[0],cloth[1],cloth[2],cloth[3],cloth[4],cloth[0]]),edge_c,1.6 if cur else 1.0,true)
  if cur:
   draw_line(Vector2(pr.position.x+4.0,pr.end.y-2.5),Vector2(pr.end.x-notch,pr.end.y-2.5),Color(1.0,0.9,0.62,0.85),1.6,true)
  var ncol=Color("fff6e0") if cur else Color("e8dcc4")
  dtxt(TECH_ERA_ROMAN[e],pr.position.x+11.0,pr.position.y+7.0,13.5,Color("ffe3a3") if cur else ncol,0,true)
  dtxt(str(tech_tree.ERAS[e]),pr.position.x+27.0,pr.position.y+7.4,12.5,ncol,0,true)
  if cur:
   mark(pr.end.x-16.0,pr.position.y+12.0,Color("ffe08a"),3.4)
  inspect_number(pr,str(tech_tree.ERAS[e])+"  ·  第 %d 幕"%[e+1],["时代底色："+str(TECH_ERA_TAG[e]),("世界已进入该时代" if cur else "当前世界幕次：%s"%str(ERA[clampi(cur_era,0,ERA.size()-1)])),"该时代的科技不设硬锁，满足前置即可研究。"])
 # ===== 底部本国专属特色科技星带（淡金流光星带 + 左侧本国丝绸国旗） =====
 dpanel(Rect2(126,484,1128,74),Color(0.115,0.105,0.072,0.82),Color(0.95,0.78,0.42,0.58),7,1.2,6,Color(0.95,0.72,0.3,0.12),Vector2.ZERO)
 dgrad_h(Rect2(131,489,1118,64),Color(0.95,0.74,0.32,0.10),Color(0.30,0.55,0.75,0.05))
 for k in 14:
  var sx=180.0+fposmod(time*(14.0+float(k)*2.4)+float(k)*83.0,1060.0)
  var sy=493.0+fposmod(float(k)*29.0,54.0)
  var sa=0.16+0.32*(0.5+0.5*sin(time*3.0+float(k)*1.7))
  draw_circle(Vector2(sx,sy),1.5,Color(1.0,0.88,0.55,sa))
 draw_silk_banner(132,490,44,64,f)
 dtxt(NAMES[f],184,497,12.5,Color("fff0cc"),0,true)
 dtxt("专属科技",184,516,10.5,Color("ffd480"))
 dtxt("3 项",184,535,9.0,Color("9fb6c0"))
 inspect_number(Rect2(130,487,132,68),"本国专属特色科技 · "+NAMES[f],["每国 3 项专属科技（T1 / T3 / T5），仅本国可研。","完成本国专属科技可解锁独有兵种、制度与战法，形成不可复制的国家路线。"])
 # ===== 4 条公共分支的淡色行底带 =====
 for b in 4:
  var bc2=_tech_branch_col(b)
  var ry0=TECH_ROW_Y0+float(b)*TECH_ROW_PITCH
  dpanel(Rect2(126,ry0-4.0,1128,76.0),Color(bc2.r,bc2.g,bc2.b,0.058),Color(bc2.r,bc2.g,bc2.b,0.16),7,1.0)
  draw_rect(Rect2(126,ry0-1.0,3.0,64.0),Color(bc2.r,bc2.g,bc2.b,0.80))
 # ===== 前置能量连线（先画线，卡片覆盖端点；卷轴视口外节点不绘制） =====
 var all_nodes=tech_tree.nodes_for(f)
 for nd in all_nodes:
  var did=str(nd.id)
  var nd_r=_tech_node_rect(nd)
  if not _tech_visible(nd_r):continue
  for rq in nd.req:
   var rq_id=str(rq)
   if not tech_tree.by_id.has(rq_id):continue
   var rn=tech_tree.node(rq_id)
   if rn.is_empty():continue
   if int(rn.branch)==4 and int(rn.nation)!=f:continue
   if not _tech_visible(_tech_node_rect(rn)):continue
   var pts=_tech_edge_points(rn,nd)
   var c_done=tech_tree.has(f,did)
   var c_res=tech_tree.researching(f,did)
   var p_done=tech_tree.has(f,rq_id)
   if c_done:
    draw_flow_line(pts,Color("58e0bb"),false,true)
   elif c_res:
    draw_flow_line(pts,Color("ffcf6a"),true,false)
   elif p_done:
    draw_polyline(pts,Color(0.95,0.80,0.46,0.62),1.8,true)
    var pe=pts[pts.size()-1]
    draw_circle(pe,4.0,Color(1.0,0.82,0.42,0.18))
    draw_circle(pe,2.2,Color(1.0,0.88,0.55,0.85))
   else:
    draw_flow_line(pts,Color(0.38,0.55,0.65,0.50),false,false)
 # ===== 科技节点卡片 =====
 for nd in all_nodes:
  var r=_tech_node_rect(nd)
  if not _tech_visible(r):continue
  var hov=r.has_point(mouse)
  _tech_draw_node(nd,r,f,hov)
  if hov:inspect_number(r,"科技 · "+str(nd.name),_tech_tip_rows(f,str(nd.id),rate))
 # ===== 横向时代卷轴滚动条（一屏完整展示 33 项科技时自动隐藏；兼容时代旗跳转与滚轮 / 拖拽接口） =====
 var tmax=tech_scroll_max()
 if _tech_scrolling():
  var trk=TECH_BAR_RECT
  dtxt("◀ 拖拽 / 滚轮平移 ▶",trk.position.x-10.0,trk.position.y-2.0,9.2,Color("8fb6c4"),2)
  dpanel(Rect2(trk.position.x,trk.position.y,trk.size.x,trk.size.y),Color(0.02,0.055,0.08,0.96),Color(0.85,0.68,0.40,0.45),4,1.0)
  var thumb_w=maxf(40.0,trk.size.x*TECH_VIEW.size.x/tech_content_width())
  var usable=maxf(1.0,trk.size.x-thumb_w)
  var thumb_x=trk.position.x+usable*clampf(tech_scroll_x/tmax,0.0,1.0)
  dgrad_h(Rect2(thumb_x+1.0,trk.position.y+1.5,thumb_w-2.0,trk.size.y-3.0),Color("d7a752"),Color("ffe3a3"))
  draw_rect(Rect2(thumb_x+thumb_w*.5-9.0,trk.position.y+3.0,3.0,2.0),Color("2a1d13"))
  draw_rect(Rect2(thumb_x+thumb_w*.5-3.0,trk.position.y+3.0,6.0,2.0),Color("2a1d13"))
  draw_rect(Rect2(thumb_x+thumb_w*.5+5.0,trk.position.y+3.0,3.0,2.0),Color("2a1d13"))
 # ===== 底部：古龙遗迹学者插画横栏 =====
 var sb_rect=Rect2(126,562,1128,134)
 dpanel(sb_rect,Color(0.035,0.105,0.145,0.92),Color("d7ae6280"),8,1.2,8,Color(0,0,0,0.35),Vector2(0,3))
 draw_ornate_corners(sb_rect,Color("d7ae62b0"),10.0)
 # 左：高清古龙遗迹神殿图（buildings_sheet 第 8 格）+ 鎏金画框
 var fr=Rect2(138,572,102,102)
 dpanel(fr,Color(0.02,0.055,0.08,0.96),Color("d7ae62b0"),6,1.4)
 draw_circle(Vector2(fr.position.x+51.0,fr.position.y+54.0),43.0,Color(0.32,0.75,0.85,0.10+0.04*sin(time*2.0)))
 dsheet("buildings",BUILDINGS_TEX,4,2,7,Rect2(fr.position.x+3.0,fr.position.y+4.0,96,96))
 draw_ornate_corners(fr,Color("d7ae62cc"),7.0)
 # 学者小人预览（citizens_sheet 第 6 格：绿袍学者）+ 轻微浮动
 var sp=Vector2(286.0,611.0)
 draw_circle(sp,30.0,Color(0.04,0.12,0.16,0.92))
 draw_arc(sp,30.0,0,TAU,32,Color(0.85,0.68,0.40,0.62),1.4,true)
 draw_arc(sp,33.0,0,TAU,32,Color(0.45,0.85,0.72,0.24+0.12*sin(time*2.2)),1.4,true)
 var bob=sin(time*2.4)*1.6
 dpanel(Rect2(sp.x-14.0,sp.y+22.0,28.0,5.0),Color(0,0,0,0.35),Color(0,0,0,0),3,1)
 dsheet("citizens",CITIZENS_TEX,4,2,5,Rect2(sp.x-28.0,sp.y-33.0+bob,56,56))
 dtxt("遗迹学者",sp.x,650.0,9.5,Color("a9c3cc"),1)
 # 中：标题、统计与学界里程碑条
 dtxt("古龙遗迹学者",312,570,16,Color("fff0cc"),0,true)
 dtxt("本国成果 %d    世界论文 %d    学界里程碑 %d/3"%[s.results,s.papers,int(s.get("paper_tier",0))],312,594,11.5,JADE)
 var mx=312.0
 var my=617.0
 var mw=252.0
 dpanel(Rect2(mx,my,mw,7.0),Color(0.02,0.06,0.085,0.95),Color(0.85,0.68,0.4,0.35),4,1)
 var paper_f=clampf(float(s.papers)/500.0,0.0,1.0)
 if paper_f>0.01:dgrad_h(Rect2(mx+1.5,my+1.5,maxf(2.0,(mw-3.0)*paper_f),4.0),Color("4fbfa6"),Color("ffd27a"))
 for mk in [100,250,500]:
  var tkn=mx+mw*float(mk)/500.0
  var reached=int(s.papers)>=int(mk)
  draw_line(Vector2(tkn,my-2.0),Vector2(tkn,my+9.0),Color("fff0cc") if reached else Color("8fa7b3"),1.4)
  dtxt(str(mk),tkn,my+10.0,8.5,Color("ffd480") if reached else Color("7f97a3"),1)
 inspect_number(Rect2(308,564,360,62),"古龙遗迹学者",["每名在岗学者每秒提交 1 篇；每 20 篇本国成果获得 1 份证据。","世界论文 100 / 250 / 500 篇触发全提瓦特回响：全国科研 +8% / +16% / +24%，对天理增伤 +6% / +12% / +18%。","地脉共鸣（ele_2）使遗迹学者论文产出 +25%。"])
 # 派遣操作
 var known=known_ruins()
 var msg=""
 if not known.is_empty():
  if ruin_id not in known:ruin_id=known[0]
  for u in s.units:
   if u.kind=="scholar" and u.f==s.who and u.target==ruin_id:
    msg="返程中" if u.back else ("研究中 · 每秒 1 篇" if u.p.distance_to(u.dest)<3 else "赶路中")
  button("cycle_ruin",NAMES[ruin_id]+"遗迹  ›",312,646,156,36,false,false,13)
  var has_city=false
  for cc in homes(s.who):
   if cc.pop>=2:has_city=true
  var can_sp=has_city and me.r[0]>=SCHOLAR_GOLD and msg==""
  button("tech_scholar","派遣学者  %d 金"%SCHOLAR_GOLD,476,646,196,36,false,true,13,not can_sp)
  if not can_sp:
   var why="已在研究" if msg!="" else ("尚无城市" if not has_city else "金币不足")
   inspect_number(Rect2(476,646,196,36),"派遣学者",[why,"自动从人口最充裕的己方城市派出（至少保留 1 名居民）。","无地降临者可在友邦市政厅「资助学者」。"])
  else:
   inspect_number(Rect2(476,646,196,36),"派遣学者",["自动从人口最充裕的己方城市派出（至少保留 1 名居民）。","每 20 篇成果得 1 份证据；研究进度可在遗迹页召回。"])
  button("tech_inspect","进度与召回",680,646,124,36,false,false,13)
 else:
  dtxt("尚未发现古龙遗迹。亲自前往远离首都的荒野探索，发现后即可在此一键派遣学者。",312,654,12.5,Color("ffd27a"))
 # 右侧说明 / 当前研究状态
 var info_x=820.0
 if known.is_empty():
  dtxt("尚未发现古龙遗迹。",info_x,576,13,Color("ffd27a"),0,true)
  dtxt("亲自前往远离首都的荒野探索，发现后即可在此一键派遣学者。",info_x,600,11.5,Color("c4d7de"))
 else:
  dtxt("当前研究："+(msg if msg!="" else "未派遣"),info_x,576,12.5,JADE if msg!="" else Color("a9c3cc"),0,true)
  var hint_lines=wrap_px("选择遗迹后点「派遣学者」，自动从人口最充裕的己城出人；每 20 篇成果得 1 份证据。",424,10.5)
  for li in mini(2,hint_lines.size()):dtxt(hint_lines[li],info_x,600+li*16,10.5,Color("a9c4d0"))
  dtxt("无地降临者仍可前往友邦市政厅「资助学者」。",info_x,650,10.5,Color("8aa3af"))
 paper_mode=false

# ============================ 左侧「国策」→ 钢铁雄心 4 三翼作战室国策树 ============================
const FOCUS_MOD_LABEL={
 "gold_mult":"全国税收","food_mult":"粮食产出","wood_mult":"木材产出","ore_mult":"矿石产出",
 "prod_mult":"全国生产力","build_speed":"建造速度","research_mult":"科研速度","trade_mult":"商贸收益",
 "growth_mult":"人口增长","mood_day":"每日满意度","crystal_gain":"结晶额外产出",
 "diplo_mult":"外交好感","affinity_day":"每日好感","ally_atk":"盟军攻击","ally_def":"盟军防御",
 "awaken_slow":"天理苏醒减缓","abyss_resist":"深渊增速抑制","gnosis_power":"神之心威力","shield_break":"破盾加成",
 "threat_down":"威胁日减","atk_mult":"全军攻击","def_mult":"全军防御","hp_mult":"全军生命",
 "train_speed":"训练速度","siege_mult":"攻城伤害","speed_mult":"行军速度",
 "elite_atk":"精锐攻击","elite_def":"精锐防御","elite_hp":"精锐生命","elite_cap":"精锐编制",
 "elem_mult":"元素伤害","mastery_flat":"元素精通","defense_flat":"全军防御",
 "god_power":"神明强度","god_regen":"神明回复","hero_atk":"主角攻击","boss_dmg":"对天理伤害"
}
const FOCUS_PCT_KEYS=["gold_mult","food_mult","wood_mult","ore_mult","prod_mult","build_speed","research_mult","trade_mult","growth_mult","diplo_mult","ally_atk","ally_def","atk_mult","def_mult","hp_mult","train_speed","siege_mult","speed_mult","elite_atk","elite_def","elite_hp","elem_mult","god_power","god_regen","hero_atk","boss_dmg"]
const FOCUS_REWARD_LABEL={"gold":"金币","food":"粮食","wood":"木材","ore":"矿石","crystals":"元素结晶","starlight":"星辉","memories":"记忆碎片","mood":"全国满意度","abyss_delta":"深渊侵蚀","all_affinity":"各国好感","spawn_elite":"国策精锐","unlock_flag":"解锁标记","dragon_return":"归还古龙大权"}

# 每次可选国家 18 项专属国策，固定铺在 6 层 × 7 列内，分为三条战略翼：
#   左翼 内政与经济（col 0–1）· 中轴 政治与命运道路（col 2–4，含互斥分叉）· 右翼 军事与神明（col 5–6）。
# 顶部：draw_hero_banner_header 国策统帅横幅（国旗 + 执政神立绘 + 主城剪影 + 当前推进大徽章进度 + 核心加成徽标）。
const FOCUS_VIEW=Rect2(118,210,1144,490)
const FOCUS_BANNER=Rect2(120,112,1140,92)
const FOCUS_COLS=7
const FOCUS_ROWS=6
const FOCUS_CARD_W=140.0
const FOCUS_CARD_H=68.0
# 默认紧凑六层全览（248/75）；进入纵向卷轴后切换到舒展排版（250/83）并平移 focus_scroll.y（0..33），六层仍全程可见。
const FOCUS_ROW_Y0=248.0
const FOCUS_ROW_PITCH=75.0
const FOCUS_ROW_Y0_WIDE=252.0
const FOCUS_ROW_PITCH_WIDE=90.0
const FOCUS_SCROLL_MAX=74.0
const FOCUS_CLIP_TOP=242.0
const FOCUS_COL_X=[134.0,284.0,434.0,620.0,806.0,956.0,1106.0]
const FOCUS_WING_COL=[Color("48cfae"),Color("f0bc5a"),Color("ee6a5e")]
const FOCUS_WING_TITLE=["内政与经济","政治与命运道路","军事与神明"]
const FOCUS_WING_SUB=["左翼 · 富国强兵","中轴 · 三路择一","右翼 · 军势神威"]
const FOCUS_WING_TINT=[Color("2f9a7c"),Color("d9a845"),Color("d05a52")]
const FOCUS_WING_SIGIL=[4,1,13]
const FOCUS_WING_TINTS=["e3f1e6","f7edd8","f7e4e0"]
const FOCUS_WING_SHORT=["内政经济翼","政治道路中轴","军事与神明翼"]

func focus_content_size():return Vector2(FOCUS_VIEW.size.x,FOCUS_ROW_Y0_WIDE+float(FOCUS_ROWS-1)*FOCUS_ROW_PITCH_WIDE+FOCUS_CARD_H-FOCUS_VIEW.position.y)
func _focus_scroll_limit():return 74.0
func focus_scroll_max():return Vector2(0.0,_focus_scroll_limit())
func clamp_focus_scroll():
 focus_scroll=Vector2(0.0,clampf(focus_scroll.y,0.0,_focus_scroll_limit()))
 return focus_scroll
func _focus_scrolling():return focus_scroll.y>0.01 or focus_drag

func _focus_card_rect(nd,_scroll=null):
 var col=clampi(int(nd.get("col",0)),0,FOCUS_COLS-1)
 var row=clampi(int(nd.get("row",0)),0,FOCUS_ROWS-1)
 var sc=focus_scroll.y if _scroll==null else float(_scroll.y)
 var wide=_focus_scrolling()
 var y0=FOCUS_ROW_Y0_WIDE if wide else FOCUS_ROW_Y0
 var pitch=FOCUS_ROW_PITCH_WIDE if wide else FOCUS_ROW_PITCH
 return Rect2(FOCUS_COL_X[col],y0+float(row)*pitch-sc,FOCUS_CARD_W,FOCUS_CARD_H)

# 只有完整落在作战室视口内的国策节点才绘制/命中；纵向拖拽时上/下层依次进出视口，不溢出面板。
func _focus_visible(r):
 return r.position.x>=FOCUS_VIEW.position.x-0.6 and r.end.x<=FOCUS_VIEW.end.x+0.6 and r.position.y>=FOCUS_CLIP_TOP-0.6 and r.end.y<=FOCUS_VIEW.end.y+0.6

# 国策节点徽章槽位：按翼别 / 路线 / 层级映射到 tech_emblems 16 槽，复用鎏金彩绘圆徽。
func _focus_emblem(nd):
 var route=int(nd.get("route",0))
 if route>0:
  if route==1:return 2
  if route==2:return 8
  return 14
 var wing=int(nd.get("wing",0))
 var row=int(nd.get("row",0))
 if wing==0:return [0,4,6,3,1,5][clampi(row,0,5)]
 if wing==2:return [5,11,10,14,13,15][clampi(row,0,5)]
 return 1 if row==0 else 6

func _focus_link_points(pr,tr):
 var x0=pr.position.x+pr.size.x*.5
 var y0=pr.position.y+66.0
 var x1=tr.position.x+tr.size.x*.5
 var y1=tr.position.y-4.0
 if absf(x0-x1)<1.0:return PackedVector2Array([Vector2(x0,y0),Vector2(x1,y1)])
 var ym=(y0+y1)*.5 if y1-y0<=24.0 else y1-6.0
 return PackedVector2Array([Vector2(x0,y0),Vector2(x0,ym),Vector2(x1,ym),Vector2(x1,y1)])

func _focus_effect_text(eff,limit=99):
 var parts=[]
 for k in FOCUS_MOD_LABEL:
  if not eff.has(k):continue
  var v=float(eff[k])
  if absf(v)<0.0001:continue
  var label=str(FOCUS_MOD_LABEL[k])
  if k in FOCUS_PCT_KEYS:
   if absf(v)>=0.1 and absf(v-roundf(v))<0.04 and k in ["defense_flat","mastery_flat"]:
    parts.append("%s %+d"%[label,roundi(v)])
   elif k in ["elite_cap","crystal_gain"]:
    parts.append("%s %+d"%[label,roundi(v)])
   else:
    var pct=roundi(v*100.0)
    parts.append("%s %s%d%%"%[label,"+" if pct>=0 else "",pct])
  else:
   if k in ["elite_cap","crystal_gain","affinity_day"]:
    parts.append("%s %+d"%[label,roundi(v)])
   elif absf(v-roundf(v))<0.05:
    parts.append("%s %+d"%[label,roundi(v)])
   else:
    parts.append("%s %+.1f"%[label,v])
  if parts.size()>=limit:break
 return "  ·  ".join(parts)

func _focus_reward_text(oc):
 var parts=[]
 for k in ["gold","food","wood","ore","crystals","starlight"]:
  if oc.has(k) and int(oc[k])!=0:
   parts.append("%s +%d"%[FOCUS_REWARD_LABEL[k],int(oc[k])])
 if oc.has("memories") and int(oc.memories)!=0:parts.append("记忆碎片 +%d"%int(oc.memories))
 if oc.has("mood") and absf(float(oc.mood))>0.001:parts.append("全国满意度 %+d"%roundi(float(oc.mood)))
 if oc.has("all_affinity") and absf(float(oc.all_affinity))>0.001:parts.append("各国好感 %+d"%roundi(float(oc.all_affinity)))
 if oc.has("abyss_delta") and absf(float(oc.abyss_delta))>0.001:parts.append("深渊侵蚀 %+d"%roundi(float(oc.abyss_delta)))
 if oc.has("dragon_return") and int(oc.dragon_return)>0:parts.append("归还古龙大权")
 if oc.has("spawn_elite"):
  var se=oc.spawn_elite
  if typeof(se)==TYPE_DICTIONARY:
   parts.append("国策精锐 ×%d（Lv.%d · %s）"%[int(se.get("n",1)),int(se.get("level",5)),str(se.get("tag","精锐"))])
  else:parts.append("国策精锐 ×%d"%int(se))
 if oc.has("unlock_flag"):
  var fl=oc.unlock_flag
  var n=fl.size() if typeof(fl)==TYPE_ARRAY else 1
  parts.append("解锁国策标记 ×%d"%n)
 return "  ·  ".join(parts) if not parts.is_empty() else "无"

func _focus_cond_text(cond):
 if typeof(cond)!=TYPE_DICTIONARY or cond.is_empty():return ""
 var out=[]
 for k in cond:
  match str(k):
   "min_cities":out.append("至少 %d 座城市"%int(cond[k]))
   "min_era":out.append("进入第 %d 幕（%s）"%[int(cond[k])+1,str(ERA[clampi(int(cond[k]),0,ERA.size()-1)])])
   "min_allies":out.append("至少 %d 个盟友"%int(cond[k]))
   "min_tech":out.append("完成至少 %d 项科技"%int(cond[k]))
   "min_days":out.append("坚持到第 %d 日"%int(cond[k]))
   "min_gnosis":out.append("持有至少 %d 枚神之心"%int(cond[k]))
   "min_papers":out.append("世界论文 ≥ %d"%int(cond[k]))
   "max_abyss":out.append("深渊侵蚀 ≤ %d%%"%int(cond[k]))
   "min_memories":out.append("记忆碎片 ≥ %d"%int(cond[k]))
   "min_pop":out.append("总人口 ≥ %d"%int(cond[k]))
   "flag":out.append("需要标记 "+str(cond[k]))
 return "、".join(out)

func _focus_tip_rows(f,id):
 var nd=focus_tree.node(f,id)
 if nd.is_empty():return []
 var st=focus_tree.state(f,id)
 var cur_id=str(focus_tree.current(f))
 var cur=focus_tree.node(f,cur_id) if cur_id!="" else {}
 var rows=[]
 match st:
  "done":rows.append("状态：✓ 已完成（永久加成与奖励均已生效）")
  "active":rows.append("状态：推进中 · %d%% · 剩余约 %d 日"%[roundi(focus_tree.progress(f)*100.0),focus_tree.days_left(f)])
  "exclusive":
   var cf=focus_tree.conflict(f,id)
   rows.append("状态：⚔ 互斥锁死（已走「%s」，本道路永久关闭）"%str(focus_tree.node(f,cf).get("name",cf)))
  "locked":
   var ms=focus_tree.missing(f,id)
   var cb=focus_tree.cond_block(f,id)
   if not ms.is_empty():rows.append("状态：前置未满 · 需先完成："+"、".join(ms))
   elif cb!="":rows.append("状态：条件未满 · "+cb)
   else:rows.append("状态：未满足开启条件")
  _:
   rows.append("状态：○ 可选 · 点击开始推进（无需金币，与科研并行）")
   if cur_id!="":rows.append("提示：当前正推进「%s」，需完成或中止后才能启动下一项。"%str(cur.get("name","")))
 rows.append("机制："+str(nd.get("desc","")))
 rows.append("永久加成："+_focus_effect_text(nd.get("effects",{})))
 rows.append("一次性奖励："+_focus_reward_text(nd.get("on_complete",{})))
 rows.append("推进耗时：%d 日（%d 秒）  ·  第 %d 层  ·  %s"%[int(nd.get("days",0)),int(nd.get("days",0))*int(DAY),int(nd.get("row",0))+1,FOCUS_WING_SHORT[clampi(int(nd.get("wing",0)),0,2)]])
 var req=nd.get("req",[])
 if not req.is_empty():
  var names=[]
  for rid in req:names.append(str(focus_tree.node(f,str(rid)).get("name",rid))+("（已完成）" if focus_tree.has(f,str(rid)) else "（未完成）"))
  rows.append("前置国策："+" + ".join(names))
 var mut=nd.get("mutex",[])
 if not mut.is_empty():
  var mn=[]
  for mid in mut:
   var mnode=focus_tree.node(f,str(mid))
   var mstat="已完成 · 已锁死本项" if focus_tree.has(f,str(mid)) else ("推进中" if cur_id==str(mid) else "未选择")
   mn.append(str(mnode.get("name",mid))+"（"+mstat+"）")
  rows.append("⚔ 互斥道路（择一后其余永久锁死）："+" / ".join(mn))
 var ct=_focus_cond_text(nd.get("cond",{}))
 if ct!="":rows.append("额外条件："+ct)
 rows.append("「"+str(nd.get("flavor",""))+"」")
 return rows

# 核心加成徽标列：汇总已完成国策的百分比类永久修正，取绝对值最大的前 max_n 项。
func _focus_bonus_chips(f,max_n=4):
 var sums={}
 for id in focus_tree.done(f):
  var nd=focus_tree.node(f,id)
  var eff=nd.get("effects",{})
  for k in eff:
   var v=float(eff[k])
   if absf(v)<=0.0001:continue
   sums[k]=float(sums.get(k,0.0))+v
 var out=[]
 for k in FOCUS_PCT_KEYS:
  if not sums.has(k):continue
  var v=float(sums[k])
  var pct=roundi(v*100.0)
  if pct==0:continue
  out.append([str(FOCUS_MOD_LABEL.get(k,k))+" %+d%%"%pct,absf(v)])
 out.sort_custom(func(a,b):return float(a[1])>float(b[1]))
 var res=[]
 for i in mini(max_n,out.size()):res.append(out[i][0])
 return res

# 互斥分支：红金双向锁链 + 中央圆盾「⚔ 互斥」锁徽。
func _draw_mutex_chain(x1,x2,cy,decided):
 var xm=(x1+x2)*.5
 var red=Color("8a2a26") if decided else Color("d24a3e")
 var gold=Color("c9a45c") if decided else Color("ffd27a")
 var pulse=0.5+0.5*sin(time*4.6)
 # 红金底线与外晕
 draw_line(Vector2(x1,cy),Vector2(x2,cy),Color(red.r,red.g,red.b,0.34),6.0,true)
 draw_line(Vector2(x1,cy-3.2),Vector2(x2,cy-3.2),Color(red.r,red.g,red.b,0.84),1.2,true)
 draw_line(Vector2(x1,cy+3.2),Vector2(x2,cy+3.2),Color(red.r,red.g,red.b,0.84),1.2,true)
 draw_line(Vector2(x1,cy),Vector2(x2,cy),Color(gold.r,gold.g,gold.b,0.92),1.8,true)
 # 双向箭头
 draw_colored_polygon(PackedVector2Array([Vector2(x1,cy),Vector2(x1+10.0,cy-6.0),Vector2(x1+10.0,cy+6.0)]),gold)
 draw_colored_polygon(PackedVector2Array([Vector2(x2,cy),Vector2(x2-10.0,cy-6.0),Vector2(x2-10.0,cy+6.0)]),gold)
 # 锁链环节
 var span=x2-x1-34.0
 if span>40.0:
  var links=maxi(2,int(span/26.0))
  for k in range(1,links):
   var lx=x1+17.0+span*float(k)/float(links)
   if absf(lx-xm)<36.0:continue
   draw_circle(Vector2(lx,cy),4.2,Color(0.20,0.06,0.07,0.95))
   draw_arc(Vector2(lx,cy),4.2,0,TAU,14,gold,1.5,true)
   draw_circle(Vector2(lx,cy),1.3,gold.lightened(0.3))
 # 中央圆盾「⚔ 互斥」锁徽
 var bw=46.0
 var bh=24.0
 var pr=Rect2(xm-bw*.5,cy-bh*.5,bw,bh)
 dpanel(pr,Color("3c1216"),Color(gold.r,gold.g,gold.b,0.80+0.18*pulse),12,1.6,5,Color(0.85,0.25,0.18,0.26+0.16*pulse),Vector2.ZERO)
 # 盾顶尖角与铆钉
 draw_colored_polygon(PackedVector2Array([Vector2(xm-5.0,pr.position.y),Vector2(xm,pr.position.y-5.0),Vector2(xm+5.0,pr.position.y)]),gold)
 mark(pr.position.x+8.0,cy,gold,2.0)
 mark(pr.end.x-8.0,cy,gold,2.0)
 dtxt("⚔ 互斥",xm,cy-5.2,10.0,Color("ffe6a6"),1,true,Color(0,0,0,0.5))

func _focus_draw_node(nd,r,f,hovered):
 var id=str(nd.get("id",""))
 var st=focus_tree.state(f,id)
 var wing=int(nd.get("wing",0))
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var wcol=FOCUS_WING_COL[clampi(wing,0,2)]
 var ec=Color(FLAG[clampi(f,0,7)])
 var pulse=0.5+0.5*sin(time*4.6+float(nd.get("row",0))*0.8)
 var ecp=Vector2(x+w*.5,y+21.0)
 # ---- 上半部：居中悬浮的 52×52 立体徽章（国色金属外框 + 顶部宝石光点） ----
 if st=="done":draw_circle(ecp,31.0,Color(0.28,0.86,0.72,0.18))
 elif st=="active":draw_circle(ecp,33.0,Color(1.0,0.80,0.36,0.16+0.10*pulse))
 elif st=="available":draw_circle(ecp,30.0,Color(wcol.r,wcol.g,wcol.b,0.13+0.05*pulse))
 var tint=Color.WHITE
 if st=="locked":tint=Color(0.40,0.44,0.50,0.58)
 elif st=="exclusive":tint=Color(0.58,0.32,0.32,0.55)
 var ring_c=Color(ec.r,ec.g,ec.b,0.95) if st in ["done","active","available"] else Color(0.30,0.42,0.50,0.70)
 draw_circle(ecp,29.0,Color(0.035,0.085,0.115,0.97))
 draw_arc(ecp,27.2,0,TAU,40,Color(0.02,0.05,0.07,0.92),4.0,true)
 draw_arc(ecp,27.2,0,TAU,40,ring_c,2.2,true)
 draw_arc(ecp,27.2,PI*0.86,PI*1.42,10,Color(1,0.96,0.82,0.62 if st in ["done","active","available"] else 0.22),1.4,true)
 var gem_c=wcol if st in ["done","active","available"] else Color(0.42,0.52,0.58,0.8)
 draw_circle(ecp+Vector2(0,-29.0),4.4,Color(gem_c.r,gem_c.g,gem_c.b,0.32+0.12*pulse))
 draw_circle(ecp+Vector2(0,-29.0),2.4,gem_c.lightened(0.25))
 draw_circle(ecp+Vector2(-0.8,-29.8),1.0,Color(1,1,1,0.78))
 draw_tech_emblem(_focus_emblem(nd),ecp,48.0,tint)
 if st=="done":
  draw_arc(ecp,28.6,0,TAU,40,Color(0.40,0.92,0.78,0.95),1.8,true)
  draw_arc(ecp,31.0,0,TAU,40,Color(1.0,0.86,0.52,0.68),1.0,true)
 elif st=="active":
  var prg=clampf(focus_tree.progress(f),0.0,1.0)
  draw_arc(ecp,30.2,0,TAU,40,Color(0.03,0.08,0.11,0.88),3.6,true)
  draw_arc(ecp,30.2,-PI/2,-PI/2+TAU*clampf(prg,0.03,1.0),40,Color("ffe08a"),3.4,true)
  var ra=time*2.8
  draw_arc(ecp,33.0,ra,ra+1.2,12,Color(1.0,0.96,0.80,0.9),2.0,true)
 # ---- 下半部：雕花金属铭牌（国策名 + 耗时天数小标 + 底部定位色条） ----
 var pl=Rect2(x+4.0,y+32.0,w-8.0,34.0)
 var pl_bg=Color("0d2732")
 var pl_bd=Color("3a5a68")
 var nc=Color("c7d6dc")
 var strip=wcol
 if st=="done":
  pl_bg=Color("0c3533");pl_bd=Color("55d9b6");nc=Color("a8f5e2");strip=Color("55d9b6")
 elif st=="active":
  pl_bg=Color("132f3c");pl_bd=Color("ffd684");nc=Color("fff0cc");strip=Color("ffd684")
 elif st=="available":
  pl_bg=Color("123a49") if hovered else Color("0f3140")
  pl_bd=Color("ffe3a3") if hovered else Color("c99e54")
  nc=Color("fff4e0")
 elif st=="exclusive":
  pl_bg=Color("2a1318");pl_bd=Color("a8403c");nc=Color("caa0a0");strip=Color("8a3434")
 var sh_sz=0
 var sh_c=Color(0,0,0,0)
 if st=="active":
  sh_sz=4;sh_c=Color(1.0,0.80,0.36,0.26+0.14*pulse)
 elif st=="done":
  sh_sz=4;sh_c=Color(0.25,0.80,0.68,0.20)
 dpanel(pl,pl_bg,pl_bd,5,1.8 if (st=="active" or (st=="available" and hovered)) else 1.2,sh_sz,sh_c,Vector2(0,1))
 draw_line(Vector2(pl.position.x+6.0,pl.position.y+1.6),Vector2(pl.end.x-6.0,pl.position.y+1.6),Color(1,1,1,0.16),1.0)
 # 底部定位色条（在研时为亮金进度条）
 if st=="active":
  var prg2=clampf(focus_tree.progress(f),0.0,1.0)
  draw_rect(Rect2(pl.position.x+2.0,pl.end.y-4.5,pl.size.x-4.0,2.6),Color(0.03,0.08,0.10,0.9))
  draw_rect(Rect2(pl.position.x+2.0,pl.end.y-4.5,maxf(2.0,(pl.size.x-4.0)*prg2),2.6),Color("ffcf6a"))
 else:
  draw_rect(Rect2(pl.position.x+4.0,pl.end.y-4.0,pl.size.x-8.0,2.4),Color(strip.r,strip.g,strip.b,0.88 if st in ["done","available"] else 0.42))
 # 国策名（居中偏左，给右侧天数小标让位）+ 耗时天数小标
 var nm=str(nd.get("name",""))
 var days_lb="%d日"%int(nd.get("days",0))
 var nsz=fit_txt(nm,w-46.0,11.0,8.5)
 dtxt(nm,x+w*.5-7.0,y+49.0,nsz,nc,1,true,Color(0,0,0,0.62))
 dtxt(days_lb,pl.end.x-7.0,y+51.2,8.2,Color("ffd480") if st in ["done","active","available"] else Color("70889a"),2,false,Color(0,0,0,0.5))
 # 状态角标
 if st=="done":
  var bc1=ecp+Vector2(21.0,13.0)
  draw_circle(bc1,7.0,Color("164b44"))
  draw_arc(bc1,7.0,0,TAU,18,Color("6fe6cb"),1.5,true)
  dtxt("✓",bc1.x,bc1.y-4.0,9.0,Color("d6fff4"),1,false,Color(0,0,0,0.0))
 elif st=="exclusive":
  var bc2=ecp+Vector2(21.0,13.0)
  draw_circle(bc2,7.0,Color("3a1418"))
  draw_arc(bc2,7.0,0,TAU,18,Color("d05a52"),1.4,true)
  dtxt("✕",bc2.x,bc2.y-4.2,8.6,Color("ffc9c2"),1,false,Color(0,0,0,0.0))
 if st=="available":hot.append([r,"focus_start:"+id])

func focus_tree_view():
 wide_frame("国家国策   /   "+NAMES[s.who],14)
 paper_mode=false
 var f=clampi(s.who,0,7)
 focus_scroll=clamp_focus_scroll()
 var cur_id=str(focus_tree.current(f))
 var cur=focus_tree.node(f,cur_id) if cur_id!="" else {}
 var done_n=focus_tree.count(f)
 var total_n=18
 # ===== 顶部国策统帅横幅（丝绸国旗 + 执政神全身立绘 + 主城剪影 + 黄铜四角 + 奶金标题） =====
 var bn=FOCUS_BANNER
 draw_hero_banner_header(bn,f,NAMES[f]+" · "+ELE[f]+"之国","国家国策  ·  已完成 %d / %d  ·  第 %d 日"%[done_n,total_n,floori(s.t/DAY)+1])
 # 横幅右侧内嵌：当前推进国策大徽章进度卡 + 核心加成徽标列
 var ov=Rect2(bn.position.x+bn.size.x-468.0,bn.position.y+8.0,452.0,bn.size.y-16.0)
 dpanel(ov,Color(0.02,0.065,0.095,0.84),Color(0.85,0.68,0.40,0.46),6,1.0)
 var ec=Vector2(ov.position.x+34.0,ov.position.y+37.0)
 var pls=0.5+0.5*sin(time*4.0)
 if cur_id!="":
  var prg=clampf(focus_tree.progress(f),0.0,1.0)
  draw_circle(ec,31.0,Color(1.0,0.80,0.36,0.12+0.08*pls))
  draw_circle(ec,28.5,Color(0.035,0.09,0.13,0.96))
  draw_tech_emblem(_focus_emblem(cur),ec,52.0)
  draw_arc(ec,28.8,0,TAU,40,Color(0.03,0.09,0.13,0.9),3.4,true)
  draw_arc(ec,28.8,-PI/2.0,-PI/2.0+TAU*clampf(prg,0.03,1.0),40,Color("ffd87a"),3.2,true)
  var ep=ec+Vector2(cos(-PI/2.0+TAU*prg),sin(-PI/2.0+TAU*prg))*28.8
  draw_circle(ep,3.2,Color("fff4d0"))
  dtxt("%d%%"%roundi(prg*100.0),ec.x,ov.position.y+69.0,8.2,Color("ffe3a3"),1)
 else:
  draw_circle(ec,29.0,Color(0.05,0.13,0.17,0.95))
  draw_arc(ec,28.6,0,TAU,40,Color(0.50,0.62,0.68,0.50),1.8,true)
  draw_tech_emblem(6,ec,48.0,Color(0.55,0.62,0.70,0.70))
 # 当前推进文本 + 亮金进度条 + 中止按钮
 var tx=ov.position.x+72.0
 if cur_id!="":
  dtxt("当前推进  ·  "+str(cur.get("name","")),tx,ov.position.y+7.0,11.2,Color("ffe3a3"),0,true)
  var prg2=clampf(focus_tree.progress(f),0.0,1.0)
  var bar_x=tx
  var bar_y=ov.position.y+26.0
  var bar_w=184.0
  dpanel(Rect2(bar_x,bar_y,bar_w,9.0),Color(0.02,0.05,0.08,0.95),Color(0.85,0.68,0.40,0.42),4,1.0)
  if prg2>0.01:dgrad_h(Rect2(bar_x+1.5,bar_y+1.5,maxf(2.0,(bar_w-3.0)*prg2),6.0),Color("ffbe4d"),Color("ffe9ad"))
  for k in range(1,4):draw_line(Vector2(bar_x+bar_w*k/4.0,bar_y),Vector2(bar_x+bar_w*k/4.0,bar_y+9.0),Color(0.05,0.10,0.14,0.55),1.0)
  dtxt("%d%%  ·  剩余约 %d 日 / 共 %d 日"%[roundi(prg2*100.0),focus_tree.days_left(f),int(cur.get("days",1))],tx,ov.position.y+40.0,9.3,Color("d9c79e"))
  button("focus_cancel","中止",tx+192.0,ov.position.y+21.0,42,25,false,false,11)
  inspect_number(Rect2(tx+192.0,ov.position.y+21.0,42,25),"中止当前国策",["中止后当前国策已投入的进度作废。","互斥分叉一旦选定并推进，另一方将永久锁死。"])
 else:
  dtxt("尚未推进国策",tx,ov.position.y+7.0,11.8,Color("ffe3a3"),0,true)
  dtxt("点击「可选」节点开始推进 · 与科研并行、无需金币",tx,ov.position.y+25.0,9.3,Color("b9cad2"))
  dtxt("完成国策可获得永久加成与一次性奖励。",tx,ov.position.y+41.0,9.3,Color("8fa7b3"))
 # 右侧：已解锁国策核心加成徽标列
 var bx=ov.position.x+318.0
 draw_line(Vector2(bx-9.0,ov.position.y+7.0),Vector2(bx-9.0,ov.end.y-7.0),Color(0.85,0.68,0.40,0.34),1.0)
 dtxt("核心加成 %d 项"%done_n,bx,ov.position.y+4.5,9.3,Color("ffd480"),0,true)
 var chips=_focus_bonus_chips(f,4)
 if chips.is_empty():
  dtxt("完成国策后在此",bx,ov.position.y+20.0,8.8,Color("8fa7b3"))
  dtxt("汇总永久加成徽标",bx,ov.position.y+34.0,8.8,Color("8fa7b3"))
 else:
  var cx2=bx
  var cy2=ov.position.y+24.5
  for i in chips.size():
   var cw_=dtw(chips[i],8.4)+12.0
   if cx2+cw_>ov.end.x-4.0:
    cx2=bx
    cy2+=17.0
   if cy2>ov.end.y-6.0:break
   dchip(chips[i],cx2,cy2,Color("e0b25a"),8.4,0,false,Color("ffecc0"))
   cx2+=cw_+4.0
 # ===== 三翼分区作战室底板 =====
 var board=FOCUS_VIEW
 dpanel(board,Color("07161f"),Color("d7ae6278"),8,1.2,10,Color(0,0,0,0.46),Vector2(0,4))
 var bin=board.grow(-3.0)
 dgrad_v(bin,Color("0a1e2a"),Color("07151d"))
 # 作战室战术网格
 for gx in range(150,1256,48):draw_line(Vector2(gx,214),Vector2(gx,695),Color(0.55,0.72,0.82,0.032),1.0)
 for gy in range(220,696,48):draw_line(Vector2(122,gy),Vector2(1258,gy),Color(0.55,0.72,0.82,0.032),1.0)
 # 三翼底板：左 翡翠金底晕 / 中 皇家暖金深蓝底晕 / 右 微绯红玄铁底晕
 var wing_rects=[Rect2(126,214,302,482),Rect2(430,214,520,482),Rect2(952,214,304,482)]
 var wing_bases=[Color(0.035,0.145,0.128,0.88),Color(0.085,0.095,0.155,0.92),Color(0.155,0.062,0.07,0.88)]
 for wi in 3:
  var wr=wing_rects[wi]
  var wt=FOCUS_WING_TINT[wi]
  dpanel(wr,wing_bases[wi],Color(wt.r,wt.g,wt.b,0.46),7,1.0)
  dgrad_h(Rect2(wr.position.x+2.0,wr.position.y+2.0,wr.size.x-4.0,24.0),Color(wt.r,wt.g,wt.b,0.44),Color(wt.r,wt.g,wt.b,0.10))
  # 顶栏徽记 + 翼名
  draw_circle(Vector2(wr.position.x+21.0,226.0),11.0,Color(0.03,0.08,0.11,0.88))
  draw_arc(Vector2(wr.position.x+21.0,226.0),11.0,0,TAU,20,Color(wt.r,wt.g,wt.b,0.92),1.4,true)
  sigil(int(FOCUS_WING_SIGIL[wi]),wr.position.x+21.0,226.0,15)
  dtxt(str(FOCUS_WING_TITLE[wi]),wr.position.x+39.0,219.0,13.5,Color("fff0cc"),0,true)
  dtxt(str(FOCUS_WING_SUB[wi]),wr.end.x-10.0,220.0,10.0,Color(wt.r*0.5+0.5,wt.g*0.5+0.46,wt.b*0.5+0.42,0.95),2)
  draw_line(Vector2(wr.position.x+6.0,238.0),Vector2(wr.end.x-6.0,238.0),Color(wt.r,wt.g,wt.b,0.58),1.2,true)
  draw_ornate_corners(wr,Color(0.85,0.70,0.42,0.58),8.0)
 var nodes=focus_tree.tree_for(f)
 # ===== 前置拓扑连线（先画线，再画节点；req 与 req_any 严格接入；视口外节点不绘制） =====
 for nd in nodes:
  var did=str(nd.get("id",""))
  var tr=_focus_card_rect(nd)
  if not _focus_visible(tr):continue
  var c_st=focus_tree.state(f,did)
  var links=[]
  for rid in nd.get("req",[]):links.append([str(rid),false])
  for rid in nd.get("req_any",[]):links.append([str(rid),true])
  for lk in links:
   var rq_id=str(lk[0])
   var pn=focus_tree.node(f,rq_id)
   if pn.is_empty():continue
   var pr=_focus_card_rect(pn)
   if not _focus_visible(pr):continue
   var pts=_focus_link_points(pr,tr)
   var p_done=focus_tree.has(f,rq_id)
   var is_any=bool(lk[1])
   if c_st=="done":
    draw_flow_line(pts,Color("58e0bb") if not is_any else Color("7fe6d0"),false,true)
   elif c_st=="active":
    draw_flow_line(pts,Color("ffcf6a"),true,false)
   elif p_done:
    draw_polyline(pts,Color(0.95,0.80,0.46,0.68) if not is_any else Color(0.82,0.66,0.44,0.46),2.0,true)
    var pe=pts[pts.size()-1]
    draw_circle(pe,4.0,Color(1.0,0.82,0.42,0.18))
    draw_circle(pe,2.3,Color(1.0,0.88,0.55,0.9))
   else:
    draw_flow_line(pts,Color(0.40,0.56,0.66,0.50) if not is_any else Color(0.45,0.52,0.62,0.30),false,false)
 # ===== 互斥分支：红金双向锁链 + 中央圆盾「⚔ 互斥」锁徽 =====
 var row2=[]
 for nd in nodes:
  if int(nd.get("row",0))==2 and int(nd.get("route",0))>0:row2.append(nd)
 row2.sort_custom(func(a,b):return int(a.get("col",0))<int(b.get("col",0)))
 for k in range(row2.size()-1):
  var na=row2[k]
  var nb=row2[k+1]
  var ra=_focus_card_rect(na)
  var rb=_focus_card_rect(nb)
  if not _focus_visible(ra) or not _focus_visible(rb):continue
  var cy=ra.position.y+21.0
  var ax=ra.position.x+ra.size.x*.5+31.0
  var bxm=rb.position.x+rb.size.x*.5-31.0
  if bxm-ax<30.0:continue
  var decided=focus_tree.has(f,str(na.get("id",""))) or focus_tree.has(f,str(nb.get("id",""))) or str(na.get("id",""))==cur_id or str(nb.get("id",""))==cur_id
  _draw_mutex_chain(ax,bxm,cy,decided)
 # ===== HOI4 立体国策节点 =====
 for nd in nodes:
  var r=_focus_card_rect(nd)
  if not _focus_visible(r):continue
  var hit=Rect2(r.position.x-3.0,r.position.y-10.0,r.size.x+6.0,80.0)
  var hov=hit.has_point(mouse)
  _focus_draw_node(nd,r,f,hov)
  if hov:inspect_number(hit,"国策 · "+str(nd.get("name","")),_focus_tip_rows(f,str(nd.get("id",""))))
 # ===== 纵向作战卷轴滚动条（卷轴浏览时显示右侧细金轨；一屏全览时自动隐藏） =====
 if _focus_scrolling():
  var ftrack=Rect2(1257.0,218.0,4.0,474.0)
  dpanel(ftrack,Color(0.02,0.05,0.075,0.85),Color(0.85,0.68,0.40,0.30),2,1.0)
  var fth=474.0*FOCUS_VIEW.size.y/(FOCUS_VIEW.size.y+_focus_scroll_limit())
  var fty=218.0+(474.0-fth)*clampf(focus_scroll.y/_focus_scroll_limit(),0.0,1.0)
  dgrad_v(Rect2(1257.0,fty,4.0,fth),Color("ffe3a3"),Color("c99a45"))
 paper_mode=false

# ============================ 左侧「军队」→ 全国军务（征募与雇佣 / 现役军令） ============================
func army_desk():
 if army_tab==1:
  army_view()
  return
 wide_frame("全国军务   /   征募与雇佣",13)
 _ornate_canvas(Rect2(118,110,1144,592))
 paper_mode=false
 dtxt("国库  %d 金"%me.r[0],548,78,13.0,GOLD,2,true)
 resource_tip(0,Rect2(420,62,140,32))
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
 paper_mode=false
 var kinds=[10,11,12]
 var unames=["正规步兵","正规弓兵","雇佣步兵"]
 var roles=["近战 · 前排承伤","远程 · 可配元素箭","即刻到岗 · 不占人口"]
 var stats=[[74,84,34],[80,50,38],[70,62,66]]
 var scol=[Color("57d6b6"),Color("7fb8f5"),Color("f0a44e")]
 # ===== 上半区：3 张兵种招募卡（阵营丝绸竖旗底 + 放大高清兵种立绘 + 攻/防/维护 3 项图标属性条） =====
 for i in 3:
  var kind=int(kinds[i])
  var x=130.0+float(i)*376.0
  var y=120.0
  var r=Rect2(x,y,364,160)
  hot.append([r,"army_kind:"+str(kind)])
  var sel=army_kind==kind
  var hov=r.has_point(mouse)
  var sc=scol[i]
  if sel:
   var pls=0.5+0.5*sin(time*3.6)
   dpanel(r,Color(sc.r*0.16,sc.g*0.16,sc.b*0.16,0.96),Color("ffe08a"),8,2.0,8,Color(1.0,0.80,0.36,0.18+0.12*pls),Vector2(0,1))
  else:
   dpanel(r,Color("14313f") if hov else Color("0e2634"),Color("e0ba6c") if hov else Color(0.85,0.68,0.40,0.34),8,1.2 if hov else 1.0)
  # 阵营丝绸竖旗底
  draw_silk_banner(x+8.0,y+7.0,56.0,146.0,s.who)
  # 放大高清兵种立绘（troops_sheet 82px，轻微浮动呼吸；雇佣兵用 props_hd 愚人众立绘）
  var bob=sin(time*2.2+float(i)*1.1)*1.6
  var sp_c=Vector2(x+36.0,y+82.0+bob)
  draw_set_transform(Vector2(sp_c.x,sp_c.y+38.0),0,Vector2(1.0,0.32))
  draw_circle(Vector2.ZERO,27.0,Color(0,0,0,0.42))
  draw_set_transform(Vector2.ZERO)
  draw_circle(sp_c,37.0,Color(sc.r,sc.g,sc.b,0.14))
  draw_arc(sp_c,37.0,0,TAU,30,Color(sc.r,sc.g,sc.b,0.58),1.5,true)
  draw_arc(sp_c,40.0,0,TAU,30,Color("d7ae62aa"),1.0,true)
  if kind==12:dsheet("props_hd",PROPS_HD_TEX,4,2,6,Rect2(sp_c.x-41.0,sp_c.y-41.0,82,82))
  else:dsheet("troops",TROOPS_TEX,8,2,(0 if kind==10 else 8)+clampi(s.who,0,7),Rect2(sp_c.x-41.0,sp_c.y-41.0,82,82))
  # 文本区
  var tx=x+76.0
  dtxt(unames[i],tx,y+10.0,18.0,Color("ffe08a") if sel else Color("fff2d8"),0,true)
  dtxt(roles[i],tx,y+34.0,10.8,Color("b6cdd8"))
  # 攻 / 防 / 维护 3 项小图标属性条
  var rows=[["攻",13,stats[i][0],Color("ee6a5e")],["防",7,stats[i][1],Color("57d6b6")],["维",0,stats[i][2],Color("ffd27a")]]
  for k in 3:
   var ry=y+54.0+float(k)*20.0
   sigil(int(rows[k][1]),tx+8.0,ry+6.0,15)
   dtxt(str(rows[k][0]),tx+19.0,ry-0.5,10.0,Color("a9c4d0"))
   var bw=150.0
   dpanel(Rect2(tx+34.0,ry+2.0,bw,8.0),Color(0.02,0.055,0.08,0.95),Color(0.85,0.68,0.40,0.25),4,1.0)
   var frac=float(rows[k][2])/100.0
   if frac>0.01:
    var rc=Color(rows[k][3])
    dgrad_h(Rect2(tx+35.5,ry+3.5,maxf(2.0,bw*frac-3.0),5.0),Color(rc.r*0.62,rc.g*0.62,rc.b*0.62),rc)
   dtxt(str(rows[k][2]),tx+34.0+bw+6.0,ry-0.5,9.5,Color("e8dcc4"))
  var cost_line=""
  var sub_line=""
  if kind==12:
   cost_line="造价 90 金 · 立刻到岗 · 占 1 驻军名额"
   sub_line="维护 6 金 3 粮 / 日 · 不享 Lv.5 精锐词条；可在友邦兵营随行雇佣"
  else:
   var cost=expense(kind)
   cost_line="造价 %d金 / %d粮 / %d木 / %d矿 · 消耗 1 人口"%[cost[0],cost[1],cost[2],cost[3]]
   sub_line="维护 3 金 3 粮 / 日 · Lv.5 精锐："+battle.elite_name(s.who)+"（"+battle.elite_desc(s.who)+"）"
  var csz=fit_txt(cost_line,282,10.0,8.6)
  dtxt(cost_line,tx,y+120.0,csz,Color("e8dcc4"))
  var ssz=fit_txt(sub_line,282,9.6,8.0)
  dtxt(sub_line,tx,y+138.0,ssz,Color("8ff0d6"))
  inspect_number(r,unames[i],["维护 "+(("6 金 3 粮 / 日" if kind==12 else "3 金 3 粮 / 日")+"  ·  "+roles[i]),cost_line,sub_line])
 # ===== 汇总条 =====
 var payroll=trade.ledger(s.who)
 var cnt=troops(s.who).size()
 dpanel(Rect2(130,288,1116,34),Color(0.035,0.10,0.14,0.92),Color(0.85,0.68,0.40,0.45),6,1.0)
 sigil(13,148,305,18)
 dtxt("全国现役  %d 队"%cnt,162,298.5,12.5,JADE,0,true)
 dtxt("日军饷  %d 金"%int(payroll.army+payroll.merc),310,298.5,12.0,Color("ffd27a"))
 dtxt("日军粮  %d 粮"%int(cnt*3),472,298.5,12.0,Color("ffd27a"))
 inspect_number(Rect2(130,288,430,34),"全国军务汇总",["正规军每日 3 金，雇佣兵每日 6 金；每名士兵每日消耗 3 粮。","训练与建造可同时进行；训练速度受兵营等级、军事要塞方针与军阵操典影响。"])
 var landless=homes(s.who).is_empty()
 if landless:
  dtxt("尚未建国：可前往星渡城和平接管建国，或在友邦城市兵营随行雇佣。",612,299.5,10.5,JADE)
  button("capital","前往星渡城建国",1102,291,136,28,false,true,12)
 else:
  dtxt("已选兵种：%s"%unames[maxi(0,kinds.find(army_kind))],616,298.5,12.0,Color("fff2d8"),0,true)
  dtxt("点击下方城市行按钮下单",1232,299.5,10.5,Color("a9c4d0"),2)
 # ===== 下半区：选择目标城市（支持翻页） =====
 var cities=recruit_cities()
 dtxt("目标城市  ·  兵营 / 驻军名额 / 在训 / 可用人口 / 预计耗时",132,330,10.8,Color("a9c4d0"))
 var pages=maxi(1,ceili(cities.size()/7.0))
 recruit_page=clampi(recruit_page,0,pages-1)
 for i in 7:
  var n=recruit_page*7+i
  if n>=cities.size():break
  var c=cities[n]
  var y=346+float(i)*42.0
  var row=Rect2(130.0,y,1140.0,37.0)
  var hov=row.has_point(mouse) and c.f==s.who
  dpanel(row,Color("14313f") if hov else Color("0c2330"),Color("e0ba6c") if c.idx==army_focus_city else (Color(0.85,0.68,0.40,0.36) if hov else Color(0.85,0.68,0.40,0.22)),6,1.6 if c.idx==army_focus_city else 1.0)
  draw_rect(Rect2(133,y+7,3,23),colour(c.f))
  _draw_city_thumb(c,Rect2(141,y+6,26,26))
  dtxt(CAPS[c.idx],176,y+11.0,12.5,JADE if c.f==s.who else Color("fff2d8"),0,true)
  dtxt("兵营 Lv.%d"%c.build[5],276,y+12.0,10.8,Color("a9c4d0"))
  dtxt("名额 %d / %d"%[slots_used(c),beds(c)],384,y+11.5,11.5,Color("e8dcc4"))
  dtxt("在训 %d"%[pending(c,10)+pending(c,11)],512,y+12.0,10.8,Color("a9c4d0"))
  dtxt("人口 %d"%c.pop,608,y+11.5,11.5,Color("e8dcc4"))
  var eta=recruit_eta(c,army_kind)
  dtxt("立刻到岗" if army_kind==12 else ("约 %d 秒"%eta if eta>0 else "—"),700,y+11.5,11.5,JADE)
  var btn=Rect2(1096,y+3,162,31)
  if c.f==s.who:
   var block=recruit_block(c,army_kind)
   var label="在此雇佣" if army_kind==12 else "在此训练"
   button(("rec_hire:" if army_kind==12 else "rec_train:%d:"%army_kind)+str(c.idx),label,1096,y+3,162,31,false,army_kind!=12,12.5,block!="")
   if block!="":inspect_number(btn,label+"  ·  条件不足",[block])
   else:
    if army_kind==12:inspect_number(btn,"在此雇佣  ·  "+CAPS[c.idx],["立刻到岗驻防，不占人口，花费 90 金。","每日维护 6 金、3 粮；占 1 个驻军名额。"])
    else:inspect_number(btn,"在此训练  ·  "+CAPS[c.idx],["消耗 1 人口，费用 %d 金 / %d 粮 / %d 木 / %d 矿。"%expense(army_kind),"预计 %d 秒完成（受训练速度加成）。"%eta])
  else:
   var eblock=""
   if c.build[5]<1:eblock="需要先建兵营"
   elif slots_used(c)>=beds(c):eblock="驻军名额已满（%d/%d）"%[slots_used(c),beds(c)]
   elif me.r[0]<MERC_PRICE:eblock="金币不足（需 %d）"%MERC_PRICE
   elif roster_army().size()>=follow_limit(s.who):eblock="随从部队已满（%d 队）"%follow_limit(s.who)
   button("rec_escort:"+str(c.idx),"随行雇佣 90 金",1096,y+3,162,31,false,false,12,eblock!="")
   if eblock!="":inspect_number(btn,"随行雇佣  ·  条件不足",[eblock])
   else:inspect_number(btn,"随行雇佣  ·  "+CAPS[c.idx],["不扣当地人口，占当地 1 个驻军名额，花费 90 金。","立刻加入随从编队并跟随主角。"])
 if cities.is_empty():
  dpanel(Rect2(130,346,1140,140),Color("0b2230"),Color(0.85,0.68,0.40,0.45),8,1.0)
  dtxt("暂无可征募的城市。",700,398,15.0,Color("ffe6b0"),1,true)
  if landless:dtxt("前往星渡城和平接管建国，或靠近友邦城市兵营按 F 使用随行雇佣。",700,432,11.5,JADE,1)
 # 翻页与提示
 if recruit_page>0:button("army_cpage:"+str(recruit_page-1),"上一页",1004,650,110,30,false,false,12)
 if recruit_page<pages-1:button("army_cpage:"+str(recruit_page+1),"下一页",1124,650,110,30,false,false,12)
 dtxt("第 %d / %d 页"%[recruit_page+1,pages],964,659,10.5,Color("a9c4d0"),1)
 dtxt("训练与建造可同时进行；悬停按钮可查看预计耗时与拦截原因。",132,659,10.5,Color("8aa3af"))
 paper_mode=false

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
 var tint=Color(.45,.88,1.25,.85) if err=="" else Color(1.25,.42,.42,.82)
 var bslot={0:0,1:1,2:2,3:3,4:4,5:5,7:6}.get(plot_kind,-1)
 if bslot>=0:draw_building_hd(bslot,mouse,64.0*scale_,tint)
 else:tile(plot_kind,mouse,scale_*.87)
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

const SIDE_ENTRIES=[["v:cities","城  市",8],["v:build","建  造",9],["v:army","军  队",13],["v:science","科  研",10],["v:focus","国  策",14],["v:talents","人  才",15],["v:foreign","外  交",12]]
const SIDE_PANEL=RAIL_RECT
const SIDE_EXTRA=[["world","局势 V",31],["overview","全图 M",6],["tab3","纪事 L",3],["tab4","手册 H",4],["journal","见闻",28]]

func side_menu_rects():
 # 7 项主入口：35px 行高 × 40px 行距，y=92..367，全部稳落 SIDE_PANEL 内。
 var arr=[]
 for j in SIDE_ENTRIES.size():
  arr.append(Rect2(12,92+j*40,82,35))
 return arr

func side_extra_rects():
 # 5 项次入口：36px 行高 × 44px 行距，y=382..594，底部留 18px 安全边距。
 var arr=[]
 for j in SIDE_EXTRA.size():
  arr.append(Rect2(12,382+j*44,82,36))
 return arr

func side_active_key():
 match tab:
  33:return "v:cities"
  23,0,8:return "v:build"
  2:return "v:army"
  32:return "v:science"
  34:return "v:focus"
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
 draw_rect(Rect2(14,374,78,1),Color("cfa86066"))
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

func _draw_medal(cx,cy,col,sigil_idx,size=18.0):
 draw_circle(Vector2(cx,cy),size*.56,Color(col.r,col.g,col.b,0.24))
 draw_circle(Vector2(cx,cy),size*.46,Color(col.r*0.30,col.g*0.30,col.b*0.30,0.96))
 draw_arc(Vector2(cx,cy),size*.49,0,TAU,22,col,1.8,true)
 sigil(sigil_idx,cx,cy,size*.64)

# 深渊侵蚀度仪表盘：0..100% 精致刻度 + 35%/70% 警戒红线 + 分段色带 + 菱形游标。
func _draw_abyss_gauge(x,y,w,h,val):
 var seg=[Color("3fae92"),Color("f0b04a"),Color("d8504a")]
 dpanel(Rect2(x,y,w,h),Color(0.02,0.05,0.075,0.96),Color(0.85,0.68,0.40,0.50),h*.5,1.2)
 var zones=[[0.0,0.35,Color(0.25,0.72,0.60,0.20)],[0.35,0.70,Color(0.94,0.68,0.28,0.16)],[0.70,1.0,Color(0.85,0.30,0.28,0.22)]]
 for z in zones:
  draw_rect(Rect2(x+2.0+w*float(z[0])+1.0,y+2.0,maxf(1.0,w*(float(z[1])-float(z[0]))-2.0),h-4.0),z[2])
 var frac=clampf(float(val)/100.0,0.0,1.0)
 if frac>0.005:
  var c0=seg[0].lerp(seg[1],clampf(frac/0.5,0.0,1.0)) if frac<0.5 else seg[1].lerp(seg[2],clampf((frac-0.5)/0.4,0.0,1.0))
  dgrad_h(Rect2(x+2.0,y+2.0,maxf(2.0,(w-4.0)*frac),h-4.0),c0.darkened(0.28),c0.lightened(0.12))
  draw_line(Vector2(x+6.0,y+3.2),Vector2(x+2.0+(w-4.0)*frac-4.0,y+3.2),Color(1,1,1,0.28),1.4,true)
 for k in range(0,101,10):
  var tx=x+2.0+(w-4.0)*float(k)/100.0
  var major=(k%20==0)
  draw_line(Vector2(tx,y+h+1.0),Vector2(tx,y+h+(6.0 if major else 3.5)),Color(0.9,0.8,0.62,0.62 if major else 0.34),1.2)
 # 35% / 70% 警戒红线
 for warn in [[0.35,Color("ff6b5e")],[0.70,Color("ff4a44")]]:
  var wx=x+2.0+(w-4.0)*float(warn[0])
  var wc=Color(warn[1])
  draw_line(Vector2(wx,y-5.0),Vector2(wx,y+h+7.0),Color(wc.r,wc.g,wc.b,0.32),5.0,true)
  draw_line(Vector2(wx,y-5.0),Vector2(wx,y+h+7.0),wc,1.8,true)
  draw_colored_polygon(PackedVector2Array([Vector2(wx,y-10.0),Vector2(wx-4.5,y-3.0),Vector2(wx+4.5,y-3.0)]),wc)
 var vx=x+2.0+(w-4.0)*frac
 var vc=seg[0] if frac<0.35 else (seg[1] if frac<0.70 else seg[2])
 draw_circle(Vector2(vx,y+h*.5),h*.80,Color(vc.r,vc.g,vc.b,0.26))
 mark(vx,y+h*.5,Color("fff6e0"),h*.74)
 mark(vx,y+h*.5,vc.darkened(0.06),h*.54)
 mark(vx-h*.10,y+h*.5-h*.14,Color(1,1,1,0.85),h*.16)

# 神之心元素晶石：己持→金辉脉冲 / 盟友→翡翠环 / 归还古龙→青龙光纹 / 失落→暗红裂隙。
func _draw_gnosis_crystal(cx,cy,size,ec,state,pulse):
 var hw=size*.52
 var hh=size*.62
 var top=Vector2(cx,cy-hh)
 var bot=Vector2(cx,cy+hh)
 var lf=Vector2(cx-hw,cy-hh*.12)
 var rt=Vector2(cx+hw,cy-hh*.12)
 var mid=Vector2(cx,cy+hh*.10)
 var lit=ec.lightened(0.32)
 var dim=ec.darkened(0.42)
 if state=="own":
  var gl=0.55+0.45*pulse
  draw_circle(Vector2(cx,cy),size*1.02,Color(1.0,0.82,0.40,0.12+0.10*gl))
  draw_circle(Vector2(cx,cy),size*.76,Color(1.0,0.88,0.55,0.10+0.08*gl))
  draw_arc(Vector2(cx,cy),size*.90,0,TAU,28,Color(1.0,0.86,0.48,0.55+0.35*gl),1.8,true)
 elif state=="ally":
  draw_arc(Vector2(cx,cy),size*.90,0,TAU,28,Color(0.42,0.92,0.78,0.88),2.0,true)
  draw_arc(Vector2(cx,cy),size*1.05,-0.6,0.6,10,Color(0.70,1.0,0.90,0.78),1.4,true)
  draw_arc(Vector2(cx,cy),size*1.05,PI-0.6,PI+0.6,10,Color(0.70,1.0,0.90,0.78),1.4,true)
 elif state=="dragon":
  draw_arc(Vector2(cx,cy),size*.92,0,TAU,28,Color(0.36,0.84,0.92,0.88),1.8,true)
  draw_arc(Vector2(cx,cy),size*1.08,time*1.4,time*1.4+2.0,14,Color(0.62,0.95,1.0,0.88),1.6,true)
  draw_arc(Vector2(cx,cy),size*1.08,time*1.4+PI,time*1.4+PI+2.0,14,Color(0.62,0.95,1.0,0.88),1.6,true)
 elif state=="lost":
  draw_circle(Vector2(cx,cy),size*.92,Color(0.55,0.12,0.18,0.24))
  draw_arc(Vector2(cx,cy),size*.92,0,TAU,24,Color(0.86,0.26,0.30,0.78),1.4,true)
 var ct=lit.lerp(Color.WHITE,0.12) if state!="lost" else Color(0.42,0.22,0.26)
 var cm=ec if state!="lost" else Color(0.40,0.18,0.22)
 var cb=dim if state!="lost" else Color(0.20,0.08,0.10)
 draw_colored_polygon(PackedVector2Array([top,rt,mid,lf]),ct)
 draw_colored_polygon(PackedVector2Array([mid,rt,bot,lf]),cb)
 draw_colored_polygon(PackedVector2Array([top,rt,mid]),cm)
 draw_colored_polygon(PackedVector2Array([top,lf,mid]),cm.lightened(0.16))
 draw_colored_polygon(PackedVector2Array([rt,bot,mid]),cb.darkened(0.12))
 draw_colored_polygon(PackedVector2Array([lf,bot,mid]),cb)
 draw_polyline(PackedVector2Array([top,rt,bot,lf,top]),Color(1,0.95,0.85,0.55 if state!="lost" else 0.28),1.1,true)
 draw_line(top,mid,Color(1,1,1,0.38),1.0,true)
 draw_line(lf,rt,Color(1,1,1,0.18),1.0,true)
 draw_circle(Vector2(cx-size*.16,cy-size*.24),maxf(1.0,size*.12),Color(1,1,1,0.78 if state!="lost" else 0.25))
 if state=="lost":
  draw_line(lf,rt,Color(1.0,0.46,0.40,0.88),1.6,true)
  draw_polyline(PackedVector2Array([top+Vector2(1.0,-2.5),Vector2(cx+1.5,cy),bot+Vector2(-1.0,2.5)]),Color(0.10,0.03,0.05,0.92),1.6,true)

func world_panel():
 drawer_frame(DRAWER_NARROW,"世界局势",11)
 drawer_header_btn(DRAWER_NARROW,"world_tab0","神心与深渊",194,116,world_page==0,false,13)
 drawer_header_btn(DRAWER_NARROW,"world_tab1","七国危机",62,124,world_page>=1,false,13)
 _ornate_canvas(Rect2(118,110,648,592))
 paper_mode=false
 if world_page==2:
  crisis_detail_body()
  return
 if world_page==1:
  crisis_list_body()
  return
 var ab=story.abyss()
 var tier=story.abyss_tier()
 var open_d=story.open_abyss_dens()
 var cleared=story.abyss_cleared()
 var seals=mini(3,int(s.get("seals",0)))
 var dg=story.dragon_count()
 var pressure=float(s.get("abyss_pressure",0.0))
 # ===== 左列：深渊侵蚀度仪表盘（淡紫暗纹底卡 + 35%/70% 警戒红线） =====
 var lc=Rect2(130,116,302,446)
 dpanel(lc,Color("0d1322"),Color(0.58,0.45,0.82,0.55),8,1.2,8,Color(0.25,0.15,0.45,0.22),Vector2(0,2))
 draw_circle(Vector2(lc.end.x-46.0,lc.position.y+64.0),76.0,Color(0.36,0.22,0.62,0.16))
 draw_circle(Vector2(lc.end.x-46.0,lc.position.y+64.0),48.0,Color(0.20,0.10,0.42,0.22))
 for k in 3:
  draw_arc(Vector2(lc.end.x-46.0,lc.position.y+64.0),22.0+float(k)*11.0,time*0.5+float(k),time*0.5+float(k)+3.4,18,Color(0.62,0.42,0.92,0.14),1.2,true)
 draw_ornate_corners(lc,Color(0.72,0.58,0.90,0.62),9.0)
 dtxt("深渊侵蚀度",146,125,14.5,Color("efe4ff"),0,true)
 dchip(story.abyss_tier_name(),420,136,Color("e0605a") if tier>=2 else (Color("ffd27a") if tier==1 else Color("6fe6cb")),10.5,2,tier>=1,Color("1a0c0c") if tier>=1 else Color("0e2a2a"))
 dtxt("%d%%"%roundi(ab),146,150,40,Color("ff8f80") if tier>=1 else Color("8ff2d8"),0,true)
 dtxt("当前侵蚀度 · 每 30 秒为 1 日",258,178,9.8,Color("b9a9d6"))
 _draw_abyss_gauge(146,210,270,20,ab)
 dtxt("0",146,240,8.2,Color("8f84a8"))
 dtxt("35%",146+270*.35,240,8.2,Color("ff8f80"),1)
 dtxt("70%",146+270*.70,240,8.2,Color("ff6b5e"),1)
 dtxt("100%",416,240,8.2,Color("8f84a8"),2)
 var dlt=story.abyss_delta()
 dtxt("每日变化  %+.2f%% / 日"%dlt,146,254,11.8,Color("ffd27a") if dlt<=0.0 else Color("ffe8dc"),0,true)
 dtxt("来源：深渊传送门 %d 座 +%.2f%% · 危机压力 +%.2f%%"%[open_d,0.06*open_d,pressure],146,274,9.8,Color("c4b8dc"))
 dtxt("稳固：已清传送门 %d 座 -%.2f%% · 天钉 %d/3 -%.2f%%"%[cleared,0.05*cleared,seals,0.08*seals],146,290,9.8,Color("c4b8dc"))
 dtxt("　　　古龙印记 %d 枚 -%.2f%%"%[dg,0.03*dg],146,306,9.8,Color("c4b8dc"))
 ddivider(146,416,321,Color(0.72,0.58,0.90,0.42),true)
 dtxt("≥35%  地脉紊乱：全图粮食 -10%，兽境猎犬袭城",146,330,10.2,Color("ffa093") if tier>=1 else Color("a99cc4"))
 dtxt("≥70%  深渊大潮：深渊使徒率魔潮冲击各国边境",146,348,10.2,Color("ff8a7e") if tier>=2 else Color("a99cc4"))
 ddivider(146,416,368,Color(0.72,0.58,0.90,0.42),true)
 dtxt("天理苏醒节奏 ×%.2f · 约第 %d 日进入终局"%[float(s.get("awaken_factor",1.0)),ceili(story.awaken_limit()/DAY)],146,380,11.0,Color("ffe6b0"),0,true)
 dtxt("侵蚀越高，终局越可能面对「深渊大潮 + 四执政」夹击。",146,398,9.6,Color("b9a9d6"))
 ddivider(146,416,418,Color(0.72,0.58,0.90,0.42),false)
 dtxt("稳固地脉 · 降低侵蚀增速",146,428,10.5,Color("c7b6f0"),0,true)
 dtxt("· 清剿深渊传送门：每座 −0.05% / 日",146,446,9.6,Color("b9a9d6"))
 dtxt("· 封印寒天之钉：每枚 −0.08% / 日（上限 3 枚）",146,462,9.6,Color("b9a9d6"))
 dtxt("· 归还古龙大权：每枚 −0.03% / 日（上限 7 枚）",146,478,9.6,Color("b9a9d6"))
 dtxt("· 科技「星渊屏障」与国策可抑制侵蚀增速",146,494,9.6,Color("b9a9d6"))
 dtxt("· 「七国危机」中化解/驰援可消除危机压力",146,510,9.6,Color("b9a9d6"))
 # ===== 右列：7 枚神之心晶石槽 + 三条终局路线勋章 =====
 var rc=Rect2(442,116,312,446)
 dpanel(rc,Color("091c28"),Color("d7ae6278"),8,1.2,8,Color(0,0,0,0.35),Vector2(0,2))
 draw_ornate_corners(rc,Color("d7ae62b0"),9.0)
 dtxt("神之心",456,126,14.5,Color("fff0cc"),0,true)
 dtxt("联盟 %d/7 · 己方 %d/7"%[story.count_alliance(),story.count_player()],740,130,10.0,Color("b9cad2"),2)
 var pulse=0.5+0.5*sin(time*3.2)
 for i in 7:
  var y=148.0+float(i)*29.0
  var hh=story.holder(i)
  var elc=colour(i)
  var slot=Rect2(450,y,296,26)
  var stt=""
  var sc=Color("b9cad2")
  var state="other"
  if story.dragon_returned(i):stt="已归还古龙";sc=Color("77e5c7");state="dragon"
  elif hh==s.who:stt="己方持有";sc=Color("ffd27a");state="own"
  elif hh==9:stt="失落";sc=Color("ff8a80");state="lost"
  elif hh>=0 and hh<7:
   var al=story.holder_allied(hh)
   stt=NAMES[hh]+(" · 联盟" if al else "");sc=Color("8ff0d6") if al else Color("e8dcc4");state="ally" if al else "other"
  else:stt=str(story.holder_name(hh));state="other"
  var s_bg=Color(0.05,0.13,0.18,0.82)
  if state=="own":s_bg=Color(0.24,0.19,0.08,0.72)
  elif state=="ally":s_bg=Color(0.07,0.20,0.18,0.78)
  elif state=="dragon":s_bg=Color(0.06,0.18,0.24,0.78)
  elif state=="lost":s_bg=Color(0.22,0.07,0.10,0.72)
  dpanel(slot,s_bg,Color(sc.r,sc.g,sc.b,0.42 if state!="other" else 0.18),5,1.0)
  _draw_gnosis_crystal(468.0,y+13.0,12.5,elc,state,pulse)
  dtxt(NAMES[i],484,y+7.0,11.0,elc.lightened(0.22),0,true)
  dtxt("· "+str(story.ELE_NAMES[i])+"之神之心",524,y+7.6,8.6,Color("a9c4d0"))
  dtxt(stt,740,y+7.6,8.8,sc,2,state in ["own","lost"])
  inspect_number(slot,NAMES[i]+" · "+str(story.ELE_NAMES[i])+"之神之心",["当前归属："+stt,"晶石状态：己持→金辉脉冲 · 盟友→翡翠环 · 归还古龙→青龙光纹 · 失落→暗红裂隙。","七国神之心的归属决定三条终局路线的强度。"])
 ddivider(450,744,358,Color("d7ae6270"),true)
 var red=story.shield_reduction()
 var rb=story.rebel_tier()
 var rA="A 尘世同心：已接受敕令（天理代行者路线）" if int(s.get("route",0))==2 else (("A 尘世同心：联盟神心 %d/7 · 屏障减伤 %d%%"%[story.count_alliance(),roundi(red*100.0)]) if red>0.0 else "A 尘世同心：七国全联，虚假之天已破！")
 var rB="B 冬之筹谋：己方神心 %d/7 · 反叛 %d 档（真伤 +%d%%）"%[story.count_player(),rb,roundi(story.rebel_bonus()*100.0)]
 var rC="C 古龙复权：古龙印记 %d/7 · 无视屏障真伤 +%d%%"%[dg,roundi(story.dragon_bonus()*100.0)]
 var routes=[[Color("ffd27a"),11,rA],[Color("ff8a7e"),13,rB],[Color("77e5c7"),7,rC]]
 for k in 3:
  var ry=366.0+float(k)*21.0
  _draw_medal(461.0,ry+5.0,routes[k][0],int(routes[k][1]),18.0)
  var rsz=fit_txt(str(routes[k][2]),262,10.0,8.4)
  dtxt(str(routes[k][2]),477.0,ry,rsz,Color("ffe6c4") if k==0 else (Color("ffe0d8") if k==1 else Color("d6fff4")))
 ddivider(450,744,434,Color("d7ae6270"),false)
 dtxt("· 古龙共鸣：持神之心且论文≥60，在该国古龙遗迹按 F。",450,446,9.3,Color("9fb6c0"))
 dtxt("· 购心：外交 → 战争与同盟 → 求购神之心（360 金）。",450,462,9.3,Color("9fb6c0"))
 dtxt("· 攻陷他国首都、拦截愚人众使团也能夺取神之心。",450,478,9.3,Color("9fb6c0"))
 dtxt("· 归还古龙大权可累积古龙印记，削弱「虚假之天」屏障。",450,494,9.3,Color("9fb6c0"))
 dtxt("· 七国危机中驰援与化解危机，可避免深渊压力叠加。",450,510,9.3,Color("9fb6c0"))
 # ===== 底部提示 =====
 ddivider(130,754,578,Color("d7ae6270"),true)
 dtxt("按 Esc 关闭  ·  顶部切换「七国危机」查看并发危机与驰援  ·  V 键随时打开本面板",442,590,10.5,Color("a9c4d0"),1)
 if bool(s.get("endless",false)) and int(s.era)==3 and not bool(s.get("endless_final",false)):
  button("endless_final","迎接终局（无尽模式）",322,622,240,36,false,true,13)
  inspect_number(Rect2(322,622,240,36),"无尽模式 · 迎接终局",["关闭天理倒计时后不会自动进入终幕；点击后立刻推进至第 4 幕并开始终局决战。"])
 else:
  dtxt("机制：深渊侵蚀 ≥35% 触发地脉紊乱，≥70% 触发深渊大潮。",442,626,10.2,Color("8aa3af"),1)
 paper_mode=false

# ============================ 里程碑 2：七国危机 / 抉择弹窗 / 备战总览 ============================
func crisis_list_body():
 # 七国危机列表：每行左侧嵌对应国家主城高清缩略图（capitals_hd），爆发中带红金呼吸警报框
 _panel_crest(Rect2(130,119,624,72),15,Color("3a1418"))
 dtxt("七国危机动态",172,116,14.5,Color("fff0cc"),0,true)
 dtxt("记忆碎片 %d/%d · 已化解 %d/6 · 悬赏完成 %d"%[int(s.get("memories",0)),crises.LOOM_NEED,crises.resolved_count(),int(s.get("bounty_done",0))],754,121,9.6,Color("a9c4d0"),2)
 var pulse=0.5+0.5*sin(time*5.2)
 for i in 6:
  var c=crises._c(i)
  var st=int(c.state)
  var y=144.0+float(i)*82.0
  var r=Rect2(130,y,624,74)
  var alert=st==3
  if alert:
   dpanel(r,Color(0.18,0.07,0.07,0.95),Color(1.0,0.72,0.36,0.72+0.24*pulse),7,1.8,8,Color(0.95,0.25,0.18,0.24+0.18*pulse),Vector2(0,1))
  elif st==1:
   var ic=colour(i)
   dpanel(r,Color("102a36"),Color(ic.r,ic.g,ic.b,0.58),7,1.2)
  else:
   dpanel(r,Color("0b202b"),Color(0.85,0.68,0.40,0.26),7,1.0)
  # 主城高清缩略图
  draw_rect(Rect2(138,y+11,54,54),Color(0.02,0.06,0.08,0.96))
  dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,i,Rect2(140,y+13,50,50),Color(1,1,1,0.96 if st in [1,3] else 0.60))
  draw_rect(Rect2(138.5,y+11.5,53,53),Color(1.0,0.78,0.45,0.88) if alert else Color(0.85,0.68,0.40,0.55),false,1.2)
  if alert:
   draw_circle(Vector2(140,y+13),4.4,Color(1.0,0.80,0.40,0.45+0.45*pulse))
   draw_circle(Vector2(140,y+13),2.2,Color("fff2d0"))
  dtxt(crises.COUNTRIES[i]+" · "+str(crises.TITLES[i]),204,y+7.0,12.6,Color("ffd6cc") if alert else (colour(i).lightened(0.22) if st!=0 else Color("d7c7a5")),0,true)
  var stcol=Color("6fe6cb") if st in [2,4] else (Color("ff8a7e") if st==3 else (Color("ffd27a") if st==1 else Color("8fa7b3")))
  dchip(crises.state_text(i),204,y+35.0,stcol,8.8,0,alert,Color("1a0808") if alert else stcol.lightened(0.3))
  var sl=fit_txt(crises.status_line(i),350,9.2,7.8)
  dtxt(crises.status_line(i),204,y+50.0,sl,Color("c4d4dc") if st==1 else Color("8fa7b3"))
  button("cr_go"+str(i),"定位",548,y+9,56,27,false,false,11)
  button("cr_tp"+str(i),"传送",606,y+9,62,27,false,anchor_on(s.cities[i]),11)
  inspect_number(Rect2(606,y+9,62,27),"锚点传送",["一键传送至该国首都（需已解锁传送锚点并在冷却外）。"])
  button("cr_view"+str(i),"查看",670,y+9,72,27,false,st==1,11.5)
 dtxt("「定位」聚焦事发地 ·「传送」直达已解锁锚点首都 ·「查看」可净化 / 治水 / 粉碎神座 / 净化世界树 / 派援军",442,646,9.8,Color("a9c4d0"),1)
 dtxt("危机爆发会推高深渊压力；及时化解可获得重启证据与全国增益。",442,664,9.6,Color("8aa3af"),1)
 paper_mode=false

func crisis_detail_body():
 var i=clampi(crisis_focus,0,5)
 var c=crises._c(i)
 var st=int(c.state)
 dtxt(crises.COUNTRIES[i]+" · "+str(crises.TITLES[i]),132,118,16.0,Color("ffd6cc") if st==3 else Color("fff0cc"),0,true)
 var stcol=Color("6fe6cb") if st in [2,4] else (Color("ff8a7e") if st==3 else (Color("ffd27a") if st==1 else Color("8fa7b3")))
 dchip(crises.state_text(i),752,128,stcol,11.0,2,st==3,Color("1a0808") if st==3 else stcol.lightened(0.3))
 # 主城缩略图 + 状态 + 效果
 dpanel(Rect2(130,148,624,192),Color("0d2230"),Color(0.85,0.68,0.40,0.50),7,1.1)
 dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,i,Rect2(140,158,78,78),Color(1,1,1,0.96))
 draw_rect(Rect2(140,158,78,78),Color(0.85,0.68,0.40,0.58),false,1.2)
 var sl=wrap_px(crises.status_line(i),508,11.6)
 for li in mini(2,sl.size()):dtxt(sl[li],232,157.0+float(li)*18.0,11.6,Color("e8dcc4"))
 var dl=crises.effect_lines(i)
 var ytxt=238.0
 for k in mini(3,dl.size()):
  var lines=wrap_px(str(dl[k]),592,10.0)
  for li in mini(2,lines.size()):dtxt(lines[li],146,ytxt+float(li)*15.0,10.0,Color("a9c4d0"))
  ytxt+=30.0
 var y0=354.0
 match i:
  0:
   if st==1:
    button("cr_mond_purify","交付 15 结晶 · 净化东风毒血",132,y0,282,38,false,s.crystals>=15,12.5)
    inspect_number(Rect2(132,y0,282,38),"净化东风毒血",["消耗 15 元素结晶：立即化解蒙德危机（东风的庇佑生效）。","当前结晶：%d"%s.crystals])
  1:
   if st==1:
    dtxt("清剿来袭的漩涡魔物，守住璃月港城防 50% 以上即可化解。",132,y0+10,12.0,Color("8ff0d6"))
    dtxt("已现身至第 %d/3 波 · 剩余 %d 天"%[int(c.wave),crises.days_left(1)],132,y0+34,11.0,Color("a9c4d0"))
  2:
   if st==1 and s.who!=2:
    var okp=friend(2,s.who) or bool(s.n[2].ally)
    button("cr_inazuma_press","外交施压 · 废除眼狩令",132,y0,250,38,false,okp,12.5)
    inspect_number(Rect2(132,y0,250,38),"外交施压",["需与稻妻结盟（同盟）或邀请其加入文明联合。","或直接清剿踏鞴砂炉心巢穴。"])
    dtxt("当前：%s"%("可施压" if okp else "需先结盟/联合"),396,y0+24,11.5,Color("8ff0d6") if okp else Color("8fa7b3"))
  3:
   if st==1:
    var okc=int(s.papers)>=40 or crises.shrine_abyss_cleared()
    button("cr_sumeru_clean","关闭虚空 · 净化世界树",132,y0,282,38,false,okc,12.5)
    inspect_number(Rect2(132,y0,282,38),"净化世界树",["需清理须弥深渊传送门 或 世界论文≥40。","效果：深渊侵蚀 -22%、重启证据 +1、深渊压力消除。","当前论文 %d / 40"%int(s.papers)])
  4:
   if st==1:
    var okw=me.r[0]>=280.0 and s.crystals>=35
    button("cr_font_water","治水 · 280 金 + 35 结晶",132,y0,250,38,false,okw,12.5)
    inspect_number(Rect2(132,y0,250,38),"倾国治水",["投入 280 金与 35 结晶堵住胎海裂隙，保住水神之心与水神神座。","当前：%d 金 / %d 结晶"%[int(me.r[0]),s.crystals]])
    var okd=story.holder(4)==4 and not story.dragon_returned(4)
    button("cr_font_dragon","粉碎神座 · 归还古龙大权",392,y0,278,38,false,okd,12.5)
    inspect_number(Rect2(392,y0,278,38),"粉碎水神神座",["水神之心直接归还古龙（跳过论文门槛），获得古龙印记。","立刻解除胎海危机、人口与满意度上升，终局获 2 支潮汐龙裔亲卫。"])
    button("cr_font_wait","放任不管",132,y0+46,150,32,false,false,12)
  5:
   if st==1:
    button("cr_natlan_aid","派遣援军 · 50 金",132,y0,250,38,false,me.r[0]>=50.0,12.5)
    inspect_number(Rect2(132,y0,250,38),"派遣援军",["花费 50 金：2 名精锐抵达圣火城协防 4 天，并获得「无人独自战斗」资格。","主角或部队直接攻击深渊潮同样视为驰援。"])
    dtxt("剩余深渊潮单位 %d · 剩余 %d 天"%[crises.crisis_units(5).size(),crises.days_left(5)],396,y0+24,11.5,Color("8ff0d6"))
 var tc=crises.COUNTRIES[i]+"首都"
 button("cr_go"+str(i),"定位事发地",132,486,118,34,false,false,12.5)
 if st==1:
  var can_tp=anchor_on(s.cities[i])
  button("cr_tp"+str(i),"传送至"+tc,260,486,160,34,false,can_tp,11.5)
  inspect_number(Rect2(260,486,160,34),"锚点传送",["需已解锁该国首都传送锚点（到访过或与其交好）并在传送冷却外。"])
 button("cr_back","← 返回危机列表",624,486,130,34,false,false,12.5)
 dtxt("提示：危机持续恶化将推高深渊压力；及时化解可获得重启证据与全国增益。",132,544,9.8,Color("8aa3af"))
 paper_mode=false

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
