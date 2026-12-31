# hud_layer.gd —— HUD、顶部指挥通栏、右侧 Outliner、主线追踪、新闻与列国总览层（里程碑 0 从 main.gd 拆出）
# 坐标契约取自 ui_kit.gd：TOP_RECT / RAIL_RECT / OUTLINER_X / OUTLINER_W / outliner_y。
extends "res://render_layer.gd"

func lesson_text(value):
 if lesson_key!=s.lessons.front():
  lesson_key=s.lessons.front()
  lesson_time=time
 return written(value,time-lesson_time)

func resource_tip(j,rect):
 if not rect.has_point(mouse):return
 var rows=[]
 if j==0:
  var b=trade.ledger(s.who)
  rows=["税收 +%.1f    首都 +%.1f"%[b.tax,b.capital],"市场 +%.1f   商路日均 +%.1f"%[b.market,b.trade],"军饷 −%.1f    建筑 −%.1f"%[b.army+b.merc,b.buildings],"商人、学者与总督 −%.1f"%(b.merchants+b.scholars+b.governors),"每日固定结余 %+.1f"%b.net]
 else:
  var total=0.0
  for c in homes(s.who):
   var gain=harvest(c)-c.pop-army_rations(c)-trade.extras(c.f,c.idx) if j==1 else c.output[j-1]
   total+=gain
   rows.append("%s    %+.1f"%[CAPS[c.idx],gain])
  rows.push_front(("每日净粮（增长前）" if j==1 else "预计日产量")+"   %+.1f"%total)
 inspect_number(rect,"全国"+GOODS[j]+"   %.1f"%me.r[j],rows)

func built_count():return int(s.get("built",0))

func quest_state():
 var cs=homes(s.who)
 var built=built_count()
 var has_res=str(me.get("research_id",""))!="" or tech_tree.count(s.who)>0
 var has_talent=not court.heroes.is_empty()
 var has_scholar=bool(s.get("taught_scholar",false)) or s.results>0
 var nests=int(s.get("nests",0))
 var diplo=int(s.get("diplo",0))
 var city_p=cs[0].p if not cs.is_empty() else s.cities[FREE_CITY].p
 var steps=[]
 steps.append({"title":"接管星渡城，建立国家" if s.who==7 else "进入己方城市，熟悉市政厅","detail":("前往星渡城，靠近市政厅按 F 和平接管（80 金 30 粮）" if s.who==7 else "你已统领三城，可在左侧政务栏「城市 / 建造 / 军队 / 科研 / 人才 / 外交」开始经营"),"done":not cs.is_empty(),"target":city_p})
 steps.append({"title":"建造 2 座建筑","detail":"在左侧政务栏「建造」选城后安排建筑，并在领土内选址（%d/2）"%mini(built,2),"done":built>=2,"target":city_p})
 var res_line="点击左侧「科研」打开全局科技树，选择一项节点开始研究"
 if str(me.get("research_id",""))!="":res_line="在研 "+str(tech_tree.node(str(me.research_id)).get("name",""))
 elif has_res:res_line="已完成 %d 项科技"%tech_tree.count(s.who)
 steps.append({"title":"开启一项全国科研","detail":res_line,"done":has_res,"target":city_p})
 steps.append({"title":"招募 1 名人才","detail":("已招募 %d 名，可在左侧「人才」派任总督"%court.heroes.size()) if has_talent else "点击左侧「人才」打开人才列传，邀请一位人才（60 金）","done":has_talent,"target":city_p})
 var ruin_target=Vector2.ZERO
 if not s.expedition.is_empty():
  var near=null
  var nd=INF
  for z in s.expedition:
   var d=z.p.distance_squared_to(player.p)
   if z.seen and not z.done:d*=.25
   if d<nd:nd=d;near=z
  ruin_target=near.p
 steps.append({"title":"发现古龙遗迹并派学者","detail":("成果 %d · 每 20 篇得 1 份证据"%s.results) if has_scholar else "亲自走近古龙遗迹，再在左侧「科研」底部「古龙遗迹学者」花 200 金派学者（无地者可在友邦市政厅资助）","done":has_scholar,"target":ruin_target if ruin_target!=Vector2.ZERO else city_p})
 var den_t=Vector2.ZERO
 var dd=INF
 for u in s.units:
  if u.kind=="den" and u.hp>0:
   var d2=u.p.distance_squared_to(player.p)*(.3 if u.get("seen",false) and not u.get("cave",false) else 1.0)
   if d2<dd:dd=d2;den_t=u.p
 steps.append({"title":"清剿 1 个巢穴","detail":"集结士兵后右键巢穴进攻，或点右侧「讨伐巢穴」","done":nests>=1,"target":den_t if den_t!=Vector2.ZERO else city_p})
 var dip_t=Vector2.ZERO
 for i in 7:
  if i!=s.who and not homes(i).is_empty():
   var p0=seat(i)
   if dip_t==Vector2.ZERO or p0.distance_squared_to(player.p)<dip_t.distance_squared_to(player.p):dip_t=p0
 steps.append({"title":"触发 1 次外交","detail":"左侧「外交」交好/赠礼/通商，或召开七国会议","done":diplo>=1,"target":dip_t if dip_t!=Vector2.ZERO else city_p})
 var nail_t=Vector2.ZERO
 var nd2=INF
 for z in s.spots:
  if z.kind=="nail" and not z.sealed:
   var d3=z.p.distance_squared_to(player.p)
   if not z.done:d3*=.5
   if d3<nd2:nd2=d3;nail_t=z.p
 steps.append({"title":"收集 2 份重启证据","detail":("证据 %d / 2 · 遗迹成果与天钉调查可获得"%s.evidence) if s.evidence<2 else "证据已集齐，终局可封印天钉","done":s.evidence>=2,"target":nail_t if nail_t!=Vector2.ZERO else city_p})
 return steps

func quest_step():
 var steps=quest_state()
 for i in steps.size():
  if not steps[i].done:return i
 return steps.size()

func quest_target():
 var steps=quest_state()
 for st in steps:
  if not st.done:return st.target
 return steps[-1].target if not steps.is_empty() else Vector2.ZERO

# 右侧 Outliner：主线追踪面板（贴 OUTLINER_X，宽 OUTLINER_W；展开高 106，折叠高 28）
# 返回自身高度，由 hud() 累加到 outliner_y，下方悬赏面板自动上提。
func tracker_panel():
 var steps=quest_state()
 var done=0
 for st in steps:
  if st.done:done+=1
 var x=OUTLINER_X
 var oy=outliner_y
 if not track_open:
  button("track_fold","主线 %d / %d  ▸"%[done,steps.size()],x,oy,OUTLINER_W,28,false,false,13)
  return 28.0
 panel(x,oy,OUTLINER_W,106)
 draw_rect(Rect2(x+3,oy+10,3,86),Color("77e5c7cc"))
 txt("主线追踪",x+16,oy+16,15,GOLD,0,true)
 txt("%d / %d"%[done,steps.size()],x+194,oy+16,12,JADE,2)
 button("guide","指引",x+199,oy+5,46,22,false,false,12)
 button("track_fold","—",x+249,oy+5,24,22,false,false,14)
 bar(x+16,oy+33,OUTLINER_W-32,3,float(done)/maxi(1,steps.size()),JADE)
 var idx=quest_step()
 if idx>=steps.size():
  txt("前期目标已全部完成",x+16,oy+48,14,PAPER)
  txt("直指天理终局：集齐证据并封印天钉",x+16,oy+70,12,DIM)
  return 106.0
 var st=steps[idx]
 txt("%d. %s"%[idx+1,st.title],x+16,oy+48,14,PAPER)
 var lines=wrap_px(st.detail,OUTLINER_W-32,12)
 for li in mini(2,lines.size()):
  txt(lines[li],x+16,oy+67+li*15,12,DIM)
 return 106.0

func track_pointer():
 if tab>=0 or placing or s.offer or s.won!="" or not s.decisions.is_empty() or not s.dialogs.is_empty():return
 var target=quest_target()
 if target==Vector2.ZERO:return
 var p=point(target)
 var area=Rect2(130,120,820,470)
 if area.has_point(p):return
 var c0=area.get_center()
 var d=p-c0
 if d.length()<1:return
 d=d.normalized()
 var hw=area.size.x*.5
 var hh=area.size.y*.5
 var tx=hw/absf(d.x) if absf(d.x)>.0001 else INF
 var ty=hh/absf(d.y) if absf(d.y)>.0001 else INF
 var pos=c0+d*minf(tx,ty)
 var n=d.orthogonal()
 var tri=PackedVector2Array([pos+d*14,pos-d*9+n*7.5,pos-d*9-n*7.5])
 draw_colored_polygon(tri,Color("0a1d2acc"))
 draw_polyline(PackedVector2Array([tri[0],tri[1],tri[2],tri[0]]),GOLD,2.0,true)
 var dist=roundi(player.p.distance_to(target))
 var lp=pos-d*30
 lp.x=clampf(lp.x,210,870)
 lp.y=clampf(lp.y,150,560)
 tag("追踪目标  %d 步"%dist,lp,GOLD,13)

func aim_overlay():
 if not aiming:return
 var valid=world(mouse).distance_to(player.p)<=battle.RANGE[s.who]
 var c=colour(s.who) if valid else RED
 ring(point(player.p),zoom*battle.RANGE[s.who],Color(PAPER,.85))
 draw_circle(mouse,zoom*battle.RADIUS[s.who],Color(c,.25))
 ring(mouse,zoom*battle.RADIUS[s.who],c)
 tag("左键施放   /   右键取消" if valid else "超出射程",Vector2(640,597),c,16)

func skill_card(key,x,y,w,h,badge,sname,cd_left,tint):
 var r=Rect2(x,y,w,h)
 hot.append([r,key])
 var cur=move_toward(float(hover_t.get(key,0.0)),1.0 if r.has_point(mouse) else 0.0,0.16)
 hover_t[key]=cur
 var st=ui["anim_sb"]
 var ready=cd_left<=0.0
 st.bg_color=Color("0b222bd9").lerp(Color("143a44ee"),cur)
 st.border_color=(Color("cfa86070") if ready else Color("49666a70")).lerp(Color("ffe3a3"),cur)
 st.border_width_left=1
 st.border_width_right=1
 st.border_width_top=1
 st.border_width_bottom=1
 st.set_corner_radius_all(9)
 st.shadow_size=0
 draw_style_box(st,r)
 draw_rect(Rect2(x+9,y+6,w-18,3),Color(tint.r,tint.g,tint.b,0.78 if ready else 0.35))
 draw_style_box(ui["keycap"],Rect2(x+8,y+14,20,18))
 var bw=font.get_string_size(str(badge),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
 draw_string(font,Vector2(x+18-bw*.5,y+27.6),str(badge),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff1cf"))
 var s=str(sname)
 var fs=13
 var tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 if tw>w-12:fs=maxi(12,floori(fs*(w-12)/tw))
 tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 draw_string(font,Vector2(x+w*.5-tw*.5,y+h*.5+12),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("f4efe2") if ready else Color("b8c6c8"))
 if not ready:
  draw_style_box(ui["cd_mask"],Rect2(x+1,y+1,w-2,h-2))
  var t="%.1f"%cd_left
  var nw=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
  draw_string(font,Vector2(x+w*.5-nw*.5,y+h*.5+7),t,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff1cf"))

# 常驻顶部指挥通栏（48px）：徽记、日期/时代、4 资源胶囊、天理苏醒进度、暂停/四档倍速/存档/菜单。
# main.gd 在抽屉 / 城市视图下也会单独调用本函数，保持顶部通栏常驻。
func hud_topbar():
 # ---- 顶部 48px 深海玻璃通栏 ----
 box(0,0,1280,48,Color(0.027,0.102,0.133,0.93))
 draw_line(Vector2(0,48.5),Vector2(1280,48.5),Color("cfa86066"),1.0)
 draw_line(Vector2(0,1.0),Vector2(1280,1.0),Color(1,1,1,0.05),1.0)
 draw_texture_rect(crest,Rect2(12,6,36,36),false)
 txt("第 %d 日"%(int(s.t/DAY)+1),56,17,15,PAPER)
 pill(ERA[s.era],56,35,GOLD if s.era<3 else RED,12,0)
 for j in 4:
  var x=146+j*94
  var rect=Rect2(x,9,90,30)
  var hov=rect.has_point(mouse)
  draw_style_box(ui["cap_h"] if hov else ui["cap"],rect)
  sigil(j,x+18,24,22)
  txt(str(int(me.r[j])),x+33,24,15,PAPER)
  if j==0:hot.append([rect,"finance"])
  resource_tip(j,rect)
 var tcap=Rect2(534,7,400,34)
 draw_style_box(ui["cap"],tcap)
 var tc_label="天理苏醒" if s.era<4 else "终局决战"
 txt(tc_label,548,18,13,RED if s.era>=3 else GOLD)
 var lim=story.awaken_limit()
 txt("%d / %d 天"%[floori(s.t/DAY)+1,ceili(lim/DAY)],920,23,13,PAPER,2)
 bar(548,30,372,4,clampf(s.t/lim,0.0,1.0),RED if s.era>=3 else GOLD)
 inspect_number(tcap,"天理苏醒",["第 %d 日进入终局"%ceili(lim/DAY),"剩余时间  "+clockstr(maxf(0.0,lim-s.t)),"正常速度每 30 秒为一日。","苏醒节奏 ×%.2f（受神之心争夺 / 天钉封印 / 深渊侵蚀影响）"%float(s.get("awaken_factor",1.0))])
 button("pause","继续" if paused else "暂停",944,10,54,28,paused,false,13)
 for i in 4:button("speed"+str(i),["½×","1×","2×","4×"][i],1004+38*i,10,36,28,pace==i and not paused,false,13)
 button("save","存档",1162,10,50,28,false,false,13)
 button("sys","菜单",1218,10,50,28,false,false,13)

func hud():
 hud_topbar()
 # ---- 右侧 Outliner：自顶部通栏下方（y=56）竖向顺排，折叠时下方自动上提 ----
 outliner_y=56.0
 if tab<0:
  outliner_y+=news_panel()+8.0
 if observing:
  observe_hud()
  if tab<0:tactics_overlay()
  return
 if tab<0:
  outliner_y+=tracker_panel()+8.0
  outliner_y+=bounty_panel()+8.0
 if tab<0:
  if s.era==4 and s.route!=2:
   var bosses=s.units.filter(func(v):return v.kind=="boss")
   if not bosses.is_empty():
    var target=closest(player.p,bosses)
    draw_style_box(ui["glass"],Rect2(356,60,500,56))
    draw_rect(Rect2(359,70,3,36),Color("ff927dcc"))
    txt(GODS[target.job]+("执政" if target.job<4 else " · 最终决战")+"   %d / %d"%[target.hp,target.maxhp],372,80,15,PAPER)
    bar(668,74,172,5,target.hp/target.maxhp,RED)
    var seal_txt="已封印天钉 %d/3"%mini(3,int(s.get("seals",0)))
    if target.job==4:
     var sredux=story.shield_reduction()
     seal_txt=("虚假之天 减伤 %d%%"%roundi(sredux*100.0)) if sredux>0.0 else "虚假之天 已破"
    txt(seal_txt,842,88,12,JADE,2)
    var marks=[]
    for gi in 5:
     if bosses.any(func(v):return v.job==gi):marks.append(GODS[gi]+["·科研施工-35%","·移速-12%","·天理回血","·回复-60%",""][gi])
    txt("光环  "+("   ".join(marks) if not marks.is_empty() else "无"),372,101,12,GOLD)
    inspect_number(Rect2(356,60,500,56),"执政光环与击杀优先级",["时间：科研与施工速度 −35%","空间：我方单位移速 −12%","生：天理军每秒回复 4 生命（优先击杀）","死：我方自然回复 −60%"])
    hot.append([Rect2(356,60,500,56),"newsbackground"])
  # 精简世界局势芯片：紧贴左侧竖排导航条右侧（x=110..298），不压居中告警条
  button("world","深渊 %d%% · 神心 %d/7"%[roundi(story.abyss()),story.count_alliance()],110,56,188,28,false,story.abyss_tier()>=2,13)
  inspect_number(Rect2(110,56,188,28),"世界局势 · V",["深渊侵蚀度 %d%%（%s）" % [roundi(story.abyss()),story.abyss_tier_name()],"联盟神心 %d/7 · 己方神心 %d/7 · 古龙印记 %d/7"%[story.count_alliance(),story.count_player(),story.dragon_count()],"点击或按 V 打开世界局势面板。"])
  # 城防遇袭警示胶囊（己方城市 15 秒内遭攻击）
  var alarm_idx=-1
  var alarm_left=0.0
  for ci_ in s.cities:
   if ci_.f==s.who and ci_.hp>0 and s.t-float(ci_.get("attack_at",-999.0))<=15.0:
    var lft=15.0-(s.t-float(ci_.attack_at))
    if alarm_idx<0 or lft<alarm_left:alarm_idx=ci_.idx;alarm_left=lft
  if alarm_idx>=0:
   var has_boss=s.era==4 and s.route!=2 and s.units.any(func(v):return v.kind=="boss")
   var ay=122.0 if has_boss else 54.0
   var beat=0.5+0.5*sin(time*7.0)
   var ar=Rect2(506,ay,268,32)
   draw_style_box(ui["cap"],ar)
   draw_rect(Rect2(506,ay,3,32),Color(1.0,0.42,0.32,0.65+0.35*beat))
   draw_rect(ar,Color(1.0,0.55+0.25*beat,0.35,0.45+0.5*beat),false,1.5)
   txt("⚠ "+CAPS[alarm_idx]+" 遇袭 · 点击定位",640,ay+17,14,Color(1.0,0.84+0.12*beat,0.72,1.0),1,true)
   hot.append([ar,"alarm"])
   if ar.has_point(mouse):mouse_tip="城防正在遭受攻击！点击定位至 "+CAPS[alarm_idx]
  if crises.can_loom():
   button("loom","命运织机 · 改写地脉",300,96,176,30,false,true,13)
   inspect_number(Rect2(300,96,176,30),"命运织机 · 改写地脉（限一次）",["消耗 4 枚坎瑞亚记忆碎片：全体友军回复 50% 生命。","天理「虚假之天」屏障额外削弱 25%。"])
  tactics_overlay()
  # ---- 右下快捷地图工具条：Outliner 下方横向三胶囊（y=582..612）----
  button("soil","地块 T",OUTLINER_X,582,90,30,soil_view,false,13)
  button("hunt","讨伐巢穴",OUTLINER_X+95,582,92,30,false,false,13)
  button("track","定位自己",OUTLINER_X+192,582,90,30,false,false,13)
  var near=interactions()
  if near.size()>0 and not aiming:button("use","F    "+(near[0][0] if near.size()==1 else "选择交互对象   × "+str(near.size())),512,544,256,34,false,true,14)
  convoy_bar()
  if order>=0:tag("左键选择"+ORDERS[order]+"地点    ·    Esc 取消",Vector2(640,109),GOLD,16)
 # F3 性能统计条：左对齐锚定在左导航条右侧、世界局势芯片正下方（x=110 / y=140），避开世界芯片与「命运织机」按钮
 if stats:
  # F3 性能监控：FPS / 平滑帧耗时 ms / 存活单位数 / 当前 Y-Sort 实体数 / 活跃像素粒子数
  var pcount=0
  for sl in fx_particles:
   if sl[0]:pcount+=1
  var perf_msg="%d FPS  /  %.1f ms  /  单位 %d  /  Y-Sort %d  /  粒子 %d"%[int(Engine.get_frames_per_second()),perf_ms,s.units.size(),ysort_buf.size(),pcount]
  var perf_w=font.get_string_size(perf_msg,0,-1,13).x+16.0
  tag(perf_msg,Vector2(110.0+perf_w*.5,140.0),PAPER,13)
 if attack_move:tag("攻击移动 · 左键选择目标地点    ·    Esc 取消",Vector2(640,109),RED,16)
 # 神明威压：主角被 8 名以上敌人近身围困时，悬浮于底部中控台上方的高亮状态胶囊。
 if tab<0 and not observing and progression.awe_active():
  var awe_beat=0.5+0.5*sin(time*6.0)
  tag("神明威压  ·  震慑 %d 敌  ·  减伤 %d%%"%[progression.awe_count(),roundi((1.0-progression.awe_damage_mult())*100.0)],Vector2(335,608),Color(1.0,0.82+0.12*awe_beat,0.46),14,true)
 # ---- 底部居中悬浮中控台（三组圆角玻璃卡片，总宽 1040px，距底 10px） ----
 var f=s.who
 var active=player.active>s.t
 # 1) 角色 + E/Q 技能卡
 card(120,624,430,86,"glass")
 draw_rect(Rect2(123,634,3,66),Color(colour(f).r,colour(f).g,colour(f).b,0.82))
 draw_hero_bust(f,Vector2(158,667),31)
 txt("降临者" if f==7 else NAMES[f]+" · "+ELE[f]+"神",198,641,14,colour(f))
 txt("%d/%d"%[player.hp,player.maxhp],374,641,12,PAPER,2)
 bar(196,651,178,8,player.hp/player.maxhp,JADE)
 if player.shield>0:
  bar(196,651,178,3,clampf(player.shield/float(max(player.maxhp,1)),0,1),Color("bfe9ff"))
  txt("护盾 %d"%player.shield,374,685,12,Color("bfe9ff"),2)
 inspect_number(Rect2(134,630,244,72),"角色属性",["生命 %d / %d"%[player.hp,player.maxhp],"护盾 %d    防御 %d"%[player.shield,wild.defense(player)],"元素精通 %d"%battle.mastery(player)])
 # v1.0-rc2：原金色体力条位置升级为「元素战意槽」；满 100 脉冲并支持 R / 点击释放天命共鸣
 var burst_on=progression.burst_active()
 var fv=(progression.burst_left()/8.0) if burst_on else (progression.fury()/100.0)
 var fpulse=0.5+0.5*sin(time*7.0)
 var fury_rect=Rect2(194,658,182,18)
 if burst_on:
  bar(196,662,178,5,clampf(fv,0.0,1.0),Color("ffe08a"))
  txt("天命共鸣 %.1fs"%progression.burst_left(),374,674,10,GOLD,2)
 elif progression.fury()>=99.999:
  draw_rect(Rect2(196,660,178,8),Color(1.0,0.82+0.1*fpulse,0.45,0.22+0.22*fpulse),true)
  bar(196,662,178,5,1.0,Color("ffe08a"))
  txt("R 爆发就绪",374,674,11,GOLD,2)
 else:
  bar(196,662,178,5,progression.fury()/100.0,GOLD)
  txt("战意 %d / 100"%int(progression.fury()),374,674,10,DIM,2)
 hot.append([fury_rect,"burst"])
 inspect_number(fury_rect,"元素战意 · 天命共鸣（R）",["充能：普攻命中 +4、元素反应 +12、闪避无敌帧 +20、击破敌军 +10，靠近七天神像缓慢回充。","满 100 后按 R 或点击战意条：8 秒内主角与 260px 友军攻速 +25%、移速 +15%，普攻附带主角当前国家元素，并释放范围元素冲击波。","双雷共鸣使元素反应额外 +6 战意。"])
 txt("C 切换观察视角",196,688,11,DIM)
 skill_card("castE",386,636,64,62,"E",battle.SK_E[f],maxf(0.0,player.ec-s.t),colour(f))
 var q_name=("连斩" if f==2 else "返回") if active else battle.SK_Q[f]
 skill_card("castQ",456,636,64,62,"Q",q_name,(0.0 if active else maxf(0.0,player.qc-s.t)),colour(f))
 inspect_number(Rect2(386,636,64,62),battle.SK_E[f],[battle.NOTES[f][0],"冷却时间 %d 秒"%battle.E_CD[f]])
 inspect_number(Rect2(456,636,64,62),battle.SK_Q[f],[battle.NOTES[f][1],"冷却时间 %d 秒"%battle.Q_CD[f]])
 # 2) 物品栏卡
 card(558,624,336,86,"glass")
 draw_rect(Rect2(561,634,3,66),Color("ffce78aa"))
 txt("物品栏",574,641,13,GOLD,0,true)
 var crect=Rect2(720,629,88,24)
 button("crystal","结晶 %d"%s.crystals,720,629,88,24,false,false,12)
 inspect_number(crect,"元素结晶",["点击打开结晶工坊：觉醒、元素箭、西风淬炼、天理抗性。","来自宝箱、巢穴与耕地机。工业满级后也可冶炼获得。"])
 button("bag","装备 I",814,629,68,24,false,false,12)
 var bstep=62 if BASICS.size()<=5 else 51
 var bw=54 if BASICS.size()<=5 else 44
 for i in BASICS.size():
  var j=BASICS[i]
  var x=574+i*bstep
  var rect=Rect2(x,660,bw,42)
  draw_style_box(ui["slot"],rect)
  tile(16+j,Vector2(x+19,692),.66)
  txt(s.bag[j],x+bw-7,682,12,PAPER,2)
  hot.append([rect,"bag"])
  inspect_number(rect,ITEMS[j]+"  ×"+str(s.bag[j]),[INFO[j],"点击打开装备栏"])
 # 3) 编队卡
 card(902,624,258,86,"glass")
 draw_rect(Rect2(905,634,3,66),Color("77e5c7aa"))
 txt("编队 %d/%d"%[roster_army().size(),follow_limit(s.who)],916,641,13,GOLD)
 inspect_number(Rect2(912,626,72,20),"随从编队",["靠近士兵按 F，或框选后点入队。","全选仅选中编队内的随从。"])
 # v1.0-rc2：元素共鸣迷你色点徽章（最多 2 个，悬停查看效果）
 var rres=progression.resonance()
 for ri in rres.size():
  var rid=int(rres[ri])
  var bcol=progression.res_color(rid)
  var bx=924.0+ri*16.0
  var bpulse=0.5+0.5*sin(time*4.0+ri*1.7)
  draw_circle(Vector2(bx,653),6.4,Color(bcol.r,bcol.g,bcol.b,0.20+0.12*bpulse))
  draw_circle(Vector2(bx,653),4.2,bcol)
  draw_arc(Vector2(bx,653),6.4,0,TAU,18,Color(bcol.r,bcol.g,bcol.b,0.85),1.2,true)
  inspect_number(Rect2(bx-8,645,16,16),progression.res_name(rid),[progression.res_desc(rid)])
 button("formation_cycle",["均衡","方阵","散兵"][int(s.get("formation",0))],984,629,44,24,int(s.get("formation",0))==1,false,12)
 inspect_number(Rect2(984,629,44,24),"编队阵型",["均衡阵：圆周站位。","护卫方阵：近战前压 38px（防御+12%），弓兵后置 72px。","散兵抗爆阵：间距 78px，AOE 减伤 15%。"])
 button("observe","观察C",1032,629,56,24,false,false,12)
 button("gear_roster","装备",1092,629,56,24,false,false,12)
 var has_member=group_army().any(func(z):return z.member)
 for j in 3:
  var bx=[914,962,1010][j]
  if j==1 and not has_member:button("formation1","跟随",bx,660,44,36,false,false,12,true)
  else:button("formation"+str(j),["全选","跟随","驻守"][j],bx,660,44,36,false,false,12)
 button("muster","回归编制",1058,660,90,36,false,false,13)

var news_box=Rect2(OUTLINER_X,56.0,OUTLINER_W,148.0)

func news_rect():
 return news_box

# 右侧 Outliner·世界消息：贴 OUTLINER_X/outliner_y，宽 OUTLINER_W；高度随可见消息行数自适应（1 行 67 → 4 行 148）、折叠高 30。
# 返回自身高度，由 hud() 累加到 outliner_y，下方主线追踪 / 悬赏自动上提。
func news_panel():
 var current=s.get("news_id",0)
 if current!=news_count:
  for seq in news_times.keys():
   if seq<current-4:news_times.erase(seq)
  for seq in range(maxi(news_count+1,current-3),current+1):news_times[seq]=time
 if news_offset>0:news_offset+=maxi(0,current-news_count)
 news_count=s.get("news_id",0)
 news_offset=clampi(news_offset,0,maxi(0,s.feed.size()-4))
 var x=OUTLINER_X
 var oy=outliner_y
 if news_fold:
  news_box=Rect2(x,oy,OUTLINER_W,30)
  button("foldnews","世界消息  ＋",x,oy,OUTLINER_W,30,false,false,13)
  return 30.0
 var rows_vis=clampi(s.feed.size()-news_offset,1,4)
 var box_h=67.0+27.0*(rows_vis-1)
 news_box=Rect2(x,oy,OUTLINER_W,box_h)
 panel(x,oy,OUTLINER_W,box_h)
 draw_rect(Rect2(x+3,oy+10,3,box_h-20),Color("ffce78cc"))
 txt("世界消息",x+16,oy+15,16,GOLD,0,true)
 draw_line(Vector2(x+14,oy+31),Vector2(x+OUTLINER_W-14,oy+31),Color("cfa86044"),1.0)
 button("newsnow","最新" if news_offset else "实时",x+84,oy+4,44,22,news_offset==0,false,12)
 button("newsnew","较新",x+131,oy+4,44,22,false,false,12)
 button("newsold","较早",x+178,oy+4,44,22,false,false,12)
 button("foldnews","收起",x+225,oy+4,48,22,false,false,12)
 for j in 4:
  var n=news_offset+j
  if n>=s.feed.size():break
  var msg=s.feed[n]
  var my=oy+45+j*27
  var rid=news_count-n
  var pin=s.get("feed_pos",{}).get(str(rid),null)
  var has_pin=typeof(pin)==TYPE_ARRAY and pin.size()>=2
  var row=Rect2(x+10,my-12,OUTLINER_W-20,24)
  var hover=row.has_point(mouse)
  if hover:
   draw_rect(row,Color(1,1,1,0.06))
   mouse_tip=msg+("    ·    点击定位" if has_pin else "")
  var cut=str(msg).replace("\n"," ")
  var maxw=OUTLINER_W-40.0
  if font.get_string_size(cut,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>maxw:
   while cut.length()>1 and font.get_string_size(cut+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>maxw:
    cut=cut.left(cut.length()-1)
   cut+="…"
  txt(written(cut,time-news_times.get(news_count-n,-100.0),32) if not news_offset else cut,x+14,my,14,JADE if j==0 and not news_offset else PAPER)
  if has_pin:
   mark(x+OUTLINER_W-16,my-5,GOLD,3)
   hot.append([row,"newsgo"+str(j)])
 hot.append([news_rect(),"newsbackground"])
 return box_h

func detach():
 group_ids.clear()
 selecting=false

func group_army():
 var arr=[]
 for id_ in group_ids:
  var u=by_id.get(id_)
  if u!=null and u.hp>0 and (u.f==s.who or u.member) and u.kind=="army":arr.append(u)
 return arr

func roster_army():
 return s.units.filter(func(u):return u.kind=="army" and u.hp>0 and u.member and friend(u.f,s.who))

func tactics_overlay():
 if selecting and box_start.distance_to(mouse)>6:
  var r=Rect2(box_start,mouse-box_start).abs()
  draw_rect(r,Color("73eac235"))
  draw_rect(r,JADE,false,1.5)
 if group_ids.is_empty():return
 var team=group_army()
 if team.is_empty():
  detach()
  return
 for j in mini(18,team.size()):
  var u=team[j]
  var p=point(u.p)
  if u.order in [2,6]:
   if u.get("nav_goal",Vector2.ZERO).distance_to(u.dest)<30:
    for via in u.get("nav",PackedVector2Array()):
     var next=point(via)
     trail_segment(p,next,GOLD)
     p=next
   for dest in [u.dest]+u.get("route_points",[]):
    var end=point(dest)
    if p.distance_to(end)>3:
     draw_line(p,end,Color("112a38dc"),4.2)
     if p.distance_squared_to(end)<4000000:draw_dashed_line(p,end,Color("ffe3a1"),2,7)
     else:draw_line(p,end,Color("ffe3a1"),1.5)
    mark(end.x,end.y,INK,8)
    mark(end.x,end.y,GOLD,5)
    p=end
 panel(319,459,637,78)
 draw_rect(Rect2(322,469,3,58),Color("77e5c7cc"))
 txt("选中 %d 队"%team.size(),339,482,16,GOLD)
 txt("右键进军",339,514,13,DIM)
 button("dismiss_team","解散",430,492,88,34)
 button("gear_group","装备",537,478,76,39,false,true)
 for j in 3:
  if j==1 and not team.any(func(z):return z.member):txt("未入队",745,497,14,DIM,1)
  else:button("squad"+str(j),["入队","跟随","回城"][j],622+j*85,478,77,39)
 button("unselect","×",881,478,55,39,false,false,21)

func overview():
 draw_style_box(ui["glass"],Rect2(24,17,1232,682))
 paper_mode=false
 txt("列国疆域",93,46,21,PAPER,0,true)
 var tcd=maxf(0.0,float(s.get("tele_cd",0.0))-s.t)
 var tline="传送就绪" if tcd<=0.0 else ("传送冷却 %d 秒"%ceili(tcd))
 txt(("点击城市查看情报    /    M 返回" if observing else "点击已解锁锚点城市右键传送    /    M 返回")+"    ·    "+tline,965,47,13,DIM,2)
 button("close","×",1164,28,38,30,false,false,20)
 draw_rect(Rect2(OVER.position-Vector2(5,5),OVER.size+Vector2(10,10)),Color("0a1a22"),true)
 draw_texture_rect(land,OVER,false)
 for path in small_roads:draw_polyline(path,Color('efd196b5'),1.25)
 draw_texture_rect(sight.texture(),OVER,false)
 for info in borders:
  if not district_known(info):continue
  var col=colour(s.cities[info[1]].f)
  draw_rect(Rect2(chart(info[0].position),info[0].size*OVER.size/SIZE),Color(col,.32))
  for e in info[2]:draw_line(chart(e[0]),chart(e[1]),col,1.25)
 for z in s.spots:
  if not z.seen or z.kind=="camp" or z.sealed or (z.done and z.kind!="nail"):continue
  var p=chart(z.p)
  if z.kind=="nail":actor_icon(2,4,p,.85)
  elif z.kind=="ruin":tile(10,p,.48)
  elif z.kind=="box":continue
  else:abyss_art(p,.42)
 for c in s.cities:
  if not known_city(c):continue
  var p=chart(c.p)
  draw_circle(p,7,Color("05141a"))
  draw_circle(p,5,colour(c.f))
  if anchor_on(c):mark(p.x+9,p.y-6,Color("8fd8ff"),4)
  if c.idx<7 or c.idx==FREE_CITY or chart_hit(c,mouse):
   tag(CAPS[c.idx]+" "+str(c.pop)+"人" if c.f<9 else "废墟",p-Vector2(0,21),colour(c.f),13)
  else:draw_circle(p,2.6,Color("05141a"))
 for u in s.units:
  var p=chart(u.p)
  if u.hp<=0 or not visible_unit(u):continue
  if u.uid==player.uid:
   ring(p,10,PAPER)
   mark(p.x,p.y,GOLD,6)
  elif u.kind=="ruler":mark(p.x+5,p.y+6,colour(u.f),6)
  elif u.kind=="settler":ring(p,7,GOLD)
  elif u.kind=="boss":
   ring(p,11,RED)
   tag(GODS[u.job],p+Vector2(0,19),RED)
  elif u.kind=="officer" and u.f==s.who:mark(p.x,p.y,GOLD,5)
  elif u.kind=="envoy" and u.get("fatui",false):
   draw_circle(p,6,Color("2a1038"))
   ring(p,6,Color("d48cff"))
   mark(p.x,p.y-11,Color("f0b6ff"),4)
  elif u.kind in ["army","shade"] and visible_unit(u):
   box(p.x-3,p.y-3,6,6,colour(u.f),Color("05141a"))
 for ci_ in 6:
  if int(crises._c(ci_).state)==1:
   var ccp=chart(s.cities[ci_].p)
   var ph=fmod(time*0.85,1.0)
   draw_arc(ccp,9.0+ph*14.0,0,TAU,32,Color(1.0,0.36+0.18*ph,0.3,0.9*(1.0-ph)),2.6,true)
   draw_arc(ccp,7.0,0,TAU,24,Color("ff5a4a"),2.0,true)
 # v1.0-rc2：地脉之花全图星标
 for z in s.get("ley",[]):
  if typeof(z)==TYPE_DICTIONARY and str(z.get("state","idle"))!="cleared":
   var lcp=chart(z.p)
   mark(lcp.x,lcp.y,Color("ffd36b") if int(z.get("kind",0))==0 else Color("7fd8ff"),5)
   mark(lcp.x,lcp.y,Color("fff8e8"),2)
 if s.t<bounty_pin_until and bounty_pin!=Vector2.ZERO:
  var bcp=chart(bounty_pin)
  var bph=fmod(time*1.1,1.0)
  draw_arc(bcp,6.0+bph*10.0,0,TAU,24,Color(1.0,0.82,0.45,0.9*(1.0-bph)),2.2,true)
 # 双层古铜海图框
 draw_rect(Rect2(OVER.position-Vector2(4,4),OVER.size+Vector2(8,8)),Color("b28a52"),false,2.0)
 draw_rect(Rect2(OVER.position-Vector2(8,8),OVER.size+Vector2(16,16)),Color("e0ba6c55"),false,1.0)
 paper_mode=false
 txt("国势",1012,103,19,GOLD)
 txt("城池",1110,103,12,DIM,1)
 txt("好感",1160,103,12,DIM,1)
 txt("联合",1211,103,12,DIM,1)
 for j in 8:
  var y=141+j*55
  draw_style_box(ui["cap"],Rect2(1007,y-23,224,46))
  draw_rect(Rect2(1007,y-23,3,46),colour(j))
  txt(NAMES[j],1020,y,15,colour(j))
  txt(homes(j).size(),1110,y,14,PAPER,1)
  if j==s.who or j==7:txt("—",1160,y,13,DIM,1)
  else:
   var af=affinity(j)
   pill(("%+d"%af) if af!=0 else "0",1160,y,GOLD if af>=0 else RED,12,1)
  if j!=s.who and j<7 and s.n[j].ally:pill("联合",1211,y,JADE,12,1)
  else:txt("—",1211,y,12,DIM,1)
 txt("深渊侵蚀 %d%% · 联盟神心 %d/7 · 己方 %d/7"%[roundi(story.abyss()),story.count_alliance(),story.count_player()],1008,564,12,RED if story.abyss_tier()>=1 else JADE)
 txt("古龙印记 %d/7 · 天理苏醒 ×%.2f · 交战 %d"%[story.dragon_count(),float(s.get("awaken_factor",1.0)),s.wars.size()],1008,582,12,DIM)
 txt("按 V 查看世界局势 · 右键锚点城市传送",1008,602,12,DIM)
 var leg=[["白圈 自己",Color("fff3d8")],["红圈 执政",Color("ff927d")],["紫晶 天钉",Color("ef5cf7")],["石门 遗迹",Color("77e5c7")],["方块 可见部队",Color("ffce78")]]
 var lx=93.0
 for item in leg:
  draw_circle(Vector2(lx+5,668),4.0,item[1])
  txt(item[0],lx+16,668,13,PAPER)
  lx+=font.get_string_size(item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+38.0

# 人才列传与交互选项。所有任命都由 court 处理，界面只选择候选人和目标城市。

func interactions():
 var a=[]
 for c in s.cities:
  if c.f==9:continue
  if c.p.distance_to(player.p)<=TOUCH:a.append([CAPS[c.idx]+" · 市政府","hall",c.idx])
  if c.build[5] and player.p.distance_to(c.p)<=radius(c)+TOUCH and (c.f==8 or not enemy(c.f,s.who)):
   for j in c.plots.size():
    if c.plots[j]==5 and plot(c,j).distance_to(player.p)<=TOUCH:a.append([CAPS[c.idx]+" · 兵营","army",c.idx])
 for u in around(player.p):
  if u.hp<=0 or u.p.distance_to(player.p)>TOUCH:continue
  if u.kind=="army" and friend(u.f,s.who) and not enemy(u.f,s.who):a.append([NAMES[u.f]+" · "+soldier_name(u)+"  #"+str(u.uid)+("  已编队" if u.member else ""),"unit",u.uid])
  if u.kind=="scholar" and u.f==s.who:a.append(["学者  #"+str(u.uid),"scholar",u.target])
 for z in s.spots:
  if not z.seen or z.kind in ["camp","abyss"] or z.sealed or (z.done and (z.kind!="nail" or s.era<4)):continue
  if z.p.distance_to(player.p)<=TOUCH:a.append([site_name(z),"spot",z])
 for z in s.spots:
  if z.kind=="ruin" and z.seen and z.p.distance_to(player.p)<=TOUCH and story.can_return_dragon(z.i):
   a.append(["归还古龙大权 · "+story.ELE_NAMES[z.i],"dragon",z])
 if int(crises._c(0).state)==1:
  var pden=by_id.get(int(crises._c(0).get("den_uid",-1)))
  if pden!=null and pden.hp>0 and pden.p.distance_to(player.p)<=TOUCH+40.0:
   a.append(["交付 15 结晶 · 净化东风毒血","purify",0])
 # v1.0-rc2：大世界地脉之花（藏金 / 启示）
 for li in s.get("ley",[]).size():
  var lz=s.ley[li]
  if typeof(lz)==TYPE_DICTIONARY and str(lz.get("state","idle"))=="idle" and lz.p.distance_to(player.p)<=TOUCH+32.0:
   a.append([progression.ley_name(lz.kind)+" · 激活（30 秒守卫战）","ley",li])
 return a

func production_tip(c,r):
 if not r.has_point(mouse):return
 var n=c.build[1]+c.build[2]
 inspect_number(r,"日生产力   %.2f"%industry.power(c),[
  "基础 15    人口 +%.2f"%(.25*mini(c.pop,40)),
  "工业在岗贡献 +%.2f"%industry.average(c),
  "满意度 ×%.2f    城市方针 ×%.2f"%[industry.mood(c),1.15 if c.policy==3 else 1.0],
  "科技生产力 ×%.2f    产业规模 ×%.2f"%[tech_tree.productivity_mult(c.f),1.15 if n>=6 else (1.1 if n==5 else 1.0)],
  "本城独立结算，影响施工和练兵。"])

func city_metrics(c,x,y,w):
 var own=c.f==s.who
 var values=["%d/%d"%[c.pop,c.cap],"%d"%c.mood,"%d"%c.stock[1],"%d"%c.hp,"%.1f"%industry.power(c)]
 var step=w/5.0
 for j in 5:
  var left=x+step*j
  var rect=Rect2(left+3,y,step-6,58)
  if paper_mode:draw_style_box(ui["paper_card_hover"] if rect.has_point(mouse) else ui["paper_card"],rect)
  else:draw_style_box(ui["cap_h"] if rect.has_point(mouse) else ui["cap"],rect)
  sigil([5,6,1,7,4][j],left+25,y+29,30)
  txt(["人口","满意度","存粮","城防","日生产力"][j],left+43,y+16,12,DIM)
  txt(values[j],left+43,y+40,17,JADE if rect.has_point(mouse) else PAPER)
  if not rect.has_point(mouse) or c.f>=8:continue
  match j:
   0:inspect_number(rect,"人口  %d / %d"%[c.pop,c.cap],["待业 %d   通勤 %d   休息 %d"%[idle(c),c.commute,c.rest],"人口增长  %.1f / %.1f"%[c.birth,threshold(c.pop)],"上日新增 %d 人    觉醒 %d 人"%[c.newborn,c.eyes]])
   1:inspect_number(rect,"满意度  %d / 100"%c.mood,["生产力修正 ×%.2f"%industry.mood(c),"人口增长系数 %.0f%%"%(growth_rate(c)*100),"税收政策与粮食供给会影响满意度。"])
   2:
    var out=army_rations(c)
    var eats=c.pop+trade.extras(c.f,c.idx)
    inspect_number(rect,"粮食储备  %.1f"%c.stock[1],["每日收成 %.1f"%harvest(c),"民用 −%d    军粮 −%d"%[eats,out],"预计净粮 %+.1f"%(harvest(c)-eats-out),"上日增长用粮 %.1f"%c.invested])
   3:inspect_number(rect,"城防  %d / %d"%[c.hp,c.maxhp],["城墙等级  %d"%c.build[4],"驻军 %d 队"%garrison(c),"军营名额 %d / %d（含在训）"%[slots_used(c),beds(c)] if own else ""])
   4:production_tip(c,rect)

func site_block(c,job):
 if job not in KINDS or job==4:return ""
 var cost=expense(job)
 for j in 4:
  if me.r[j]<cost[j]:return GOODS[j]+"不足（需 %d，现有 %d）"%[cost[j],int(me.r[j])]
 if c.build[job]+pending(c,job)>=5:return "建筑已达 5 级上限"
 if job in towns.RAW and c.build[job]+pending(c,job)>=3:return "每城同类生产建筑上限为 3 座"
 if job in industry.TYPES and industry.used(c)>=industry.limit(c):return "功能用地已满，增加人口或拆除建筑后再建"
 if weight(c,job)>capacity(c):return "施工名额已满（%d/%d），等竣工或增加人口"%[work_used(c),capacity(c)]
 return ""

func convoy_bar():
 var u=towns.convoy(s.who)
 if u==null or not group_ids.is_empty():return
 var problem=towns.check(s.who,u.p.round())
 var c=closest(u.p,homes(s.who))
 var dist=roundi(u.p.distance_to(c.p)) if c!=null else 0
 panel(259,466,767,66)
 draw_rect(Rect2(262,476,3,46),Color("ffce78cc"))
 piece(1,Vector2(296,520),1.13)
 txt("拓城队 32人   ·   距己城 %d"%dist,335,486,16,GOLD)
 txt(problem if problem!="" else "此地可建城，携带物资将全部入库",335,512,14,RED if problem!="" else JADE)
 button("survey","寻址",606,479,62,40)
 button("find_wagon","定位",673,479,58,40)
 button("follow_wagon","停止跟随" if u.order==1 else "跟随我",736,479,115,40,u.order==1)
 button("settle","在此建城",862,479,145,40,false,problem=="",16)
 if u.p.distance_to(cam)*zoom<800:
  ring(point(u.p),23*zoom,JADE if problem=="" else GOLD)
  if zoom<.72:ring(point(u.p),264*zoom,Color(JADE if problem=="" else RED,.7))

func town_help():
 heading("拓城手册")
 header_btn("tab4","返回手册",760,136)
 var lines=[
 ["交互","近身按 F。左侧政务栏六键：城市 / 建造 / 军队 / 科研 / 人才 / 外交；C 切换观察。"],
 ["拓城","市政厅「组建拓城队」迁出 32 人与物资。在下方点击寻址，抵达后点击在此建城。"],
 ["驻防","左侧「军队」选兵种与城市训练/雇佣；「现役军令」回归编制分配各城驻防。"],
 ["选址","本国单位可探路。T 查看已知地块。左侧「城市」设定 7 种城市方针。"],
 ["冶炼","元素结晶在物品栏结晶工坊消耗；科技「晶核工坊」解锁后冶矿厂每 5 天产出 1 枚。"],
 ["迁居","相连本国城市人口相差超过一倍时，商队可迁入 16 人。"],
 ["粮食","净粮累积为增长进度，超过十天的存粮可加速增长，每天最多增 3 人。"],
 ["觉醒","军队的服役、战功、临战、士气和科技（元素感知 / 天穹解析）影响觉醒率。"],
 ["税率","全国税率在任意己方市政厅「国家财政」中手动调整：低税 +满意度、高税 +收入。"],
 ["长途","框选本国士兵，M 全图右键敌城。确认后首次造成伤害才开战。"]]
 for j in lines.size():
  var y=156+j*39
  card(328,y,622,35,"item" if j%2==0 else "paper_soft")
  pill(lines[j][0],338,y+17,GOLD,12,0)
  txt(lines[j][1],404,y+17,13,PAPER)

func observe_hud():
 if tab>=0:return
 # 观察提示卡：Rect2(108,56,256,94)，紧贴左侧竖排导航条右侧（x=6..100）
 panel(108,56,256,94)
 draw_rect(Rect2(111,64,3,78),Color("ffce78cc"))
 txt("观察模式",124,76,16,GOLD,0,true)
 txt("右键拖动 · 左键框选 · WASD",124,103,12,PAPER)
 button("journal","旅途手册 · "+lesson_text(wild.TIPS[s.lessons.front()][0]),121,116,230,26,false,false,12)
 button("soil","地块属性  T",1152,470,112,34,soil_view,false,13)
 button("overview","列国全图  M",1152,510,112,34,false,false,13)
 button("locate","定位自己  C",1152,550,112,34,false,false,13)
 # 左下角角色卡：贴底锚定 Rect2(108,616,274,88)，避开左侧竖排导航条
 panel(108,616,274,88)
 draw_rect(Rect2(111,626,3,68),Color(colour(s.who).r,colour(s.who).g,colour(s.who).b,0.82))
 draw_hero_bust(s.who,Vector2(148,660),29)
 txt("降临者" if s.who==7 else NAMES[s.who]+" · "+ELE[s.who]+"神",190,640,15,colour(s.who))
 bar(190,656,172,6,player.hp/player.maxhp,JADE)
 txt("点击卡片恢复角色控制",190,681,13,GOLD)
 hot.append([Rect2(108,616,274,88),"resume_hero"])
 if watching<0:return
 # 观察城市详报条：Rect2(394,556,672,152)，与角色卡 / 提示卡 / 右侧按钮零重叠
 var c=s.cities[watching]
 var own=c.f==s.who
 panel(394,556,672,152)
 draw_rect(Rect2(397,566,3,132),colour(c.f))
 txt(CAPS[c.idx]+"   /   "+NAMES[c.f],414,581,18,colour(c.f),0,true)
 pill("本国详报" if own else "公开情报",1002,581,JADE if own else GOLD,12,2)
 button("unwatch","×",1015,566,34,30)
 if own:
  city_metrics(c,409,599,638)
  txt("驻军 %d 队     施工 %d / %d"%[garrison(c),work_used(c),capacity(c)],417,679,14,DIM)
  inspect_number(Rect2(416,658,395,37),"城市辖区",["半径 %d"%radius(c),"队列任务 %d 项"%c.works.size()])
  button("remote","进入市政厅  ›",864,659,181,38,false,true,15)
 else:
  txt("人口 %d   ·   %s   ·   城防 %s"%[c.pop,"首都" if c.idx<7 else "城镇","完好" if c.hp>=c.maxhp*.95 else ("受损" if c.hp>0 else "废墟")],414,618,15)
  txt("外地城市的库存、驻军和建设进度保密。",414,648,13,DIM)

func verdict_panel():
 var c=s.cities[s.decisions.front()]
 hot.clear()
 box(0,0,1280,720,Color("041221bb"))
 panel(264,135,752,448)
 sigil(7,948,205,58)
 txt("攻城告捷     /     "+NAMES[c.f],307,180,15,GOLD)
 txt(CAPS[c.idx]+"城防已破",307,224,28,PAPER,0,true)
 txt("居民 %d 人     ·     存粮 %d     ·     等待军令"%[c.pop,c.stock[1]],307,264,15,DIM)
 var names=["1    掠夺","2    占领","3    毁灭"]
 var details=["带走全部库存，城内己军各回复 %d 生命，城归荒野"%int(minf(160,c.stock[1]*.45)),"接管领土、建筑与库存，初始满意度 34","摧毁城市与剩余库存，国际威胁 +16"]
 for j in 3:
  var y=300+j*78
  card(304,y,672,66,"paper_card")
  button("take"+str(j+1),names[j],318,y+8,148,50,false,j==1,16)
  txt(details[j],486,y+33,15,RED if j==2 else PAPER)

# ============================ 里程碑 2：冒险家协会悬赏面板 ============================
# 右侧 Outliner 第三块：贴 OUTLINER_X/outliner_y，宽 OUTLINER_W；折叠高 30，展开向下延伸至 142（留在 Outliner 内部，不再向左弹出遮挡地图）。
# 返回自身高度，由 hud() 累加到 outliner_y。
func bounty_panel():
 if tab>=0 or observing:return 0.0
 var x=OUTLINER_X
 var oy=outliner_y
 if not bounty_fold:
  button("bounty_fold","冒险家协会 · 悬赏  ▸",x,oy,OUTLINER_W,30,false,false,13)
  inspect_number(Rect2(x,oy,OUTLINER_W,30),"冒险家协会 · 悬赏",["最多 3 条滚动悬赏：清剿 / 讨伐 / 护送 / 勘探 / 元素反应。","点击展开后点选悬赏即可定位目标；完成后 2 日刷新。"])
  return 30.0
 button("bounty_fold","冒险家协会 · 悬赏  ▾",x,oy,OUTLINER_W,30,true,false,13)
 var px=x
 var py=oy+34
 panel(px,py,OUTLINER_W,108)
 draw_rect(Rect2(px+3,py+10,3,88),Color("ffce78aa"))
 if typeof(s.get("bounties"))!=TYPE_ARRAY:return 142.0
 for i in 3:
  if i>=s.bounties.size():break
  var slot=s.bounties[i]
  if typeof(slot)!=TYPE_DICTIONARY:continue
  var top=py+11+i*31
  var r=Rect2(px+6,top,OUTLINER_W-12,29)
  hot.append([r,"bounty"+str(i)])
  var done=str(slot.get("state",""))=="done_wait"
  if r.has_point(mouse):
   draw_rect(r,Color(1,1,1,0.07))
   mouse_tip="%s · %s（点击定位）"%[str(slot.get("desc","")),crises.bounty_progress_text(slot)]
  var desc=str(slot.get("desc","")).replace("\n"," ")
  var maxw=OUTLINER_W-28.0
  if font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>maxw:
   while desc.length()>1 and font.get_string_size(desc+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>maxw:
    desc=desc.left(desc.length()-1)
   desc+="…"
  txt(desc,px+14,top+5,13,DIM if done else PAPER)
  txt(crises.bounty_progress_text(slot),px+14,top+18,11,JADE if not done else DIM)
 return 142.0
