extends RefCounted
# story_events.gd —— 世界剧情与三大全局系统（里程碑 1 落地）
# 承载：神之心账本、深渊侵蚀度（0-100）、至冬使团购心 / 玩家求购、
#       古龙大权归还、天理苏醒节奏修正、终局「虚假之天」破盾结算。
# 由 simulation.gd 持有：var story=preload("res://story_events.gd").new()
# 里程碑 2 的七国并发危机 / 冒险家协会悬赏 / 终局结算细节通过这里暴露的 API 接入。

const DAY=30.0
const ELE_NAMES=["风","岩","雷","草","水","火","冰"]
const ABYSS_START=15.0
const ABYSS_WARN=35.0
const ABYSS_TIDE=70.0
const GNOSIS_LOST=9
const FATUI_PRICE=400
const PLAYER_BUY_PRICE=360
const DRAGON_PAPERS=60

var g

func bind(game):
 g=game
 ensure()

# 兼容新档与旧存档：缺失字段就地补齐，已有值原样保留。
func ensure():
 var s=g.s
 if not s.has("gnosis") or typeof(s.gnosis)!=TYPE_ARRAY or s.gnosis.size()!=7:
  s.gnosis=[0,1,2,3,4,5,6]
 if not s.has("dragon") or typeof(s.dragon)!=TYPE_ARRAY or s.dragon.size()!=7:
  s.dragon=[false,false,false,false,false,false,false]
 if not s.has("abyss"):s.abyss=ABYSS_START
 s.abyss=clampf(float(s.abyss),0.0,100.0)
 if not s.has("abyss_tier"):s.abyss_tier=abyss_tier()
 if not s.has("abyss_pressure"):s.abyss_pressure=0.0
 if not s.has("abyss_hound_at"):s.abyss_hound_at=s.t+4*DAY
 if not s.has("abyss_tide_at"):s.abyss_tide_at=s.t+2*DAY
 if not s.has("awaken_factor"):s.awaken_factor=1.0
 s.awaken_factor=clampf(float(s.awaken_factor),0.8,1.2)
 if not s.has("fatui_next"):s.fatui_next=s.t+6*DAY
 if not s.has("fatui_hostile_until"):s.fatui_hostile_until=0.0
 if not s.has("story_offer"):s.story_offer={}
 if not s.has("story_scan"):s.story_scan=0.0
 if not s.has("difficulty"):s.difficulty=1
 if not s.has("endless"):s.endless=false
 if not s.has("shield_break_bonus"):s.shield_break_bonus=0.0

# ============================ 深渊侵蚀度 ============================
func abyss():
 return float(g.s.get("abyss",ABYSS_START))

func abyss_tier():
 var v=abyss()
 return 2 if v>=ABYSS_TIDE else (1 if v>=ABYSS_WARN else 0)

func abyss_tier_name():
 return ["平息","地脉紊乱","深渊大潮"][abyss_tier()]

func abyss_food_mult():
 return 0.9 if abyss_tier()>=1 else 1.0

func open_abyss_dens():
 var n=0
 for u in g.s.units:
  if u.kind=="den" and u.hp>0 and u.get("abyss",false):n+=1
 return n

func abyss_cleared():
 var n=0
 for z in g.s.spots:
  if z.kind=="abyss" and z.done:n+=1
 return n

# 每日净变化：开放传送门推高，清剿/封印天钉/古龙印记压低；里程碑 2 危机可叠加 abyss_pressure。
func abyss_delta():
 var s=g.s
 var open=open_abyss_dens()
 var cleared=abyss_cleared()
 var seals=mini(3,int(s.get("seals",0)))
 var relief=0.05*cleared+0.08*seals+0.03*dragon_count()
 # 深渊抑制：星旅盟·坎瑞亚星界解析（u_trav_3）使封印 / 清剿 / 古龙归还的抑制效果翻倍；国策 abyss 修正在此叠加。
 var suppress=1.0
 if g.get("tech_tree")!=null:suppress*=g.tech_tree.abyss_suppress_mult(s.who)
 if g.get("focus")!=null:suppress*=g.focus.mod("abyss",s.who) if float(g.focus.mod("abyss",s.who))>0.0 else 1.0
 relief*=suppress
 var d=0.06*open+float(s.get("abyss_pressure",0.0))-relief
 if d>0.0:d*=g.crises.abyss_diff_mul()
 return clampf(d,-0.6,1.2)

func update_abyss_tier(announce=true):
 var s=g.s
 var t=abyss_tier()
 var old=int(s.get("abyss_tier",0))
 if t==old:return
 s.abyss_tier=t
 if not announce:return
 if t>old:
  if t==1:g.note("【地脉紊乱】深渊侵蚀度突破 35% · 全图粮食减产 10%，兽境猎犬开始袭城",true,true)
  elif t==2:g.note("【深渊大潮】深渊侵蚀度突破 70% · 深渊使徒率魔物大潮定期冲击各国边境",true,true)
 elif t<old:
  g.note("【秩序稳固】深渊侵蚀度回落至 %d%% 以下"%roundi(ABYSS_WARN if t<1 else ABYSS_TIDE),false,true)

func add_abyss(delta,reason="",quiet=false):
 var s=g.s
 var prev=abyss()
 # 正向侵蚀增量受深渊抑制修正（星旅盟 u_trav_3 抑制翻倍；国策 abyss 修正同向叠加）；负向净化不受影响。
 if delta>0.0 and not s.is_empty():
  var suppress=1.0
  if g.get("tech_tree")!=null:suppress*=g.tech_tree.abyss_suppress_mult(s.who)
  if g.get("focus")!=null:
   var fm=float(g.focus.mod("abyss",s.who))
   if fm>0.0:suppress*=fm
  delta/=maxf(0.1,suppress)
 var now=clampf(prev+delta,0.0,100.0)
 s.abyss=now
 if not quiet and reason!="" and absf(now-prev)>=0.05:
  g.note("深渊侵蚀度 %+.1f%% → %.0f%%（%s）"%[now-prev,now,reason],delta>=5.0,true)
 update_abyss_tier(true)

func set_abyss_pressure(v,reason=""):
 var s=g.s
 var old=float(s.get("abyss_pressure",0.0))
 s.abyss_pressure=clampf(v,-0.5,1.2)
 if reason!="" and absf(s.abyss_pressure-old)>=0.001:
  g.note("深渊压力 %.2f%%/日（%s）"%[s.abyss_pressure,reason],s.abyss_pressure>old,true)

# 兽境猎犬（≥35%）与深渊大潮（≥70%）的周期袭城。
func raid_cities():
 return g.s.cities.filter(func(c):return c.f<8 and c.hp>0 and c.pop>0)

func spawn_abyss_beast(c,job,hp):
 var s=g.s
 var a=randf()*TAU
 var r=g.radius(c)
 var p=(c.p+Vector2.from_angle(a)*randf_range(r+160.0,r+300.0)).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
 var u=g.spawn(8,g.roads.valid(p),"beast",job%3)
 if u==null:return null
 u.abyss=true
 u.hp=float(hp)
 u.maxhp=float(hp)
 u.order=6
 u.lock_city=c.idx
 u.raid_owner=c.f
 u.dest=c.p
 u.leashed=false
 u.base=-1
 u.seen=true
 u.vision=true
 u.tide=true
 return u

func hound_raid(n):
 var s=g.s
 var cities=raid_cities()
 if cities.is_empty():return
 var names=[]
 for k in n:
  var c=cities[randi()%cities.size()]
  var u=spawn_abyss_beast(c,k,230)
  if u!=null and not names.has(g.CAPS[c.idx]):names.append(g.CAPS[c.idx])
 if not names.is_empty():g.note("地脉紊乱 · 兽境猎犬袭击 "+"、".join(names),true,true)

func tide_raid():
 var s=g.s
 var cities=raid_cities()
 if cities.is_empty():return
 var target=cities[randi()%cities.size()]
 for k in 4:
  spawn_abyss_beast(target,k,320)
 for k in 2:
  var a=randf()*TAU
  var p=(target.p+Vector2.from_angle(a)*(g.radius(target)+260.0)).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
  var sh=g.spawn(9,g.roads.valid(p),"shade",k)
  if sh!=null:
   sh.life=s.t+24.0
   sh.dest=target.p
   sh.hp=380.0
   sh.maxhp=380.0
 g.note("深渊大潮 · 深渊使徒率魔物大潮冲击 "+g.CAPS[target.idx],true,true)

# ============================ 神之心账本 ============================
# 约定：s.gnosis[i] = 第 i 国神之心的当前持有势力（0..7；9 = 已归还古龙/失落）。
func holder(i):
 var arr=g.s.get("gnosis",[0,1,2,3,4,5,6])
 return int(arr[clampi(int(i),0,6)])

func holding(f):
 var out=[]
 for i in 7:
  if holder(i)==f:out.append(i)
 return out

func count_for(f):return holding(f).size()

func count_player():return count_for(int(g.s.who))

func holder_name(h):
 if h>=0 and h<8:return g.NAMES[h]
 if h==GNOSIS_LOST:return "归还古龙"
 return "无主"

func holder_allied(h):
 var s=g.s
 if h==s.who:return true
 if h<0 or h>=7:return false
 if g.homes(h).is_empty():return false
 return bool(s.n[h].ally) or g.friend(h,s.who)

# 路线 A：玩家与仍存续的联盟/同盟国所握神之心合计。
func count_alliance():
 var s=g.s
 var n=0
 for i in 7:
  var h=holder(i)
  if h==s.who:n+=1
  elif holder_allied(h):n+=1
 return n

# 路线 C：已归还古龙大权数。
func dragon_returned(i):
 var arr=g.s.get("dragon",[false,false,false,false,false,false,false])
 return bool(arr[clampi(int(i),0,6)])

func dragon_count():
 var n=0
 for i in 7:
  if dragon_returned(i):n+=1
 return n

func transfer(i,to_f,reason=""):
 var s=g.s
 var old=holder(i)
 if old==to_f:return
 s.gnosis[i]=to_f
 var line="%s之神之心：%s → %s"%[ELE_NAMES[i],holder_name(old),holder_name(to_f)]
 if reason!="":line+="（"+reason+"）"
 g.note(line,true,old==s.who or to_f==s.who)
 if to_f==s.who:g.hint("获得 %s之神之心 · 己方神之心 %d/7"%[ELE_NAMES[i],count_player()])
 elif old==s.who:g.hint("失去 %s之神之心"%ELE_NAMES[i])

# 首都陷落时夺取 / 失落神之心；玩家武力攻陷会加速天理注视。
func on_capital_captured(c,old,f):
 if c.idx>=7 or old>=7 or old==f:return
 if holder(old)==old:
  if f<8:transfer(old,f,"首都陷落，神之心被夺取")
  else:transfer(old,GNOSIS_LOST,"首都沦陷于深渊，神之心失落")
 if f==g.s.who:nudge_awaken(0.015,"武力攻陷他国首都")

# 路线 C：持有该国神之心 + 世界论文≥60，在该国古龙遗迹按 F 归还大权。
func can_return_dragon(i):
 var s=g.s
 if dragon_returned(i):return false
 if holder(i)!=s.who:return false
 # 古龙论文门槛：科技（地脉共鸣 / 星渊屏障 / 智慧之种）与国策的 paper_threshold 修正共同降低所需论文数。
 return int(s.get("papers",0))>=g.paper_need(DRAGON_PAPERS)

func return_to_dragon(i,force=false):
 var s=g.s
 if not force and not can_return_dragon(i):return false
 if dragon_returned(i):return false
 s.gnosis[i]=GNOSIS_LOST
 s.dragon[i]=true
 if not force:s.papers=maxi(0,int(s.papers)-30)
 add_abyss(-12.0,"归还古龙大权")
 nudge_awaken(-0.03,"归还古龙大权")
 g.note("归还古龙大权 · %s古龙印记 %d/7（终局对天理追加无视屏障的古龙真伤）"%[ELE_NAMES[i],dragon_count()],true,true)
 for c in g.homes(s.who):c.mood=minf(100.0,c.mood+6.0)
 return true

# 天理苏醒节奏：0.8 ~ 1.2 倍。
func nudge_awaken(delta,reason=""):
 var s=g.s
 var prev=float(s.get("awaken_factor",1.0))
 s.awaken_factor=clampf(prev+delta,0.8,1.2)
 if absf(s.awaken_factor-prev)>0.0005 and reason!="":
  g.hint("天理注视被%s · 苏醒节奏 ×%.2f（%s）"%[("激化" if delta>0 else "安抚"),s.awaken_factor,reason])

func awaken_limit():
 return g.s.limit*clampf(float(g.s.get("awaken_factor",1.0)),0.8,1.2)

# ============================ 终局：虚假之天 ============================
# 基础 50% 减伤；路线 A 每 1 枚联盟神之心削弱 7%，七国全联直接破盾。
func shield_reduction():
 if int(g.s.get("route",0))==2:return 0.5
 var a=count_alliance()
 if a>=7:return 0.0
 # 超越虚假之天（ele_8）与坎瑞亚星界解析（u_trav_3）：无视虚假之天屏障（barrier_ignore）。
 var pierce=0.0
 if g.get("tech_tree")!=null:pierce=g.tech_tree.barrier_ignore(g.s.who)
 return clampf(0.5-0.07*float(a)-float(g.s.get("shield_break_bonus",0.0))-pierce,0.0,0.5)

# 路线 B：己方直接掌握 2/4/6/7 枚神之心 → 愚人众反叛武装 1~4 档。
func rebel_tier():
 var n=count_player()
 if n>=7:return 4
 if n>=6:return 3
 if n>=4:return 2
 if n>=2:return 1
 return 0

func rebel_bonus():
 return [0.0,0.10,0.22,0.36,0.55][rebel_tier()]

# 路线 C：每枚古龙印记 +12% 无视屏障的龙伤。
func dragon_bonus():
 return 0.12*float(dragon_count())

# 在 simulation.hurt 中对天理维系者（boss job=4）的最终伤害倍率。
func final_damage_mult(u,v):
 var s=g.s
 if int(s.get("route",0))==2:return 1.0
 var red=shield_reduction()
 var exposed=bool(v.get("exposed",false)) or red<=0.0 or rebel_tier()>=4
 if exposed and not v.get("exposed",false):
  v.exposed=true
  g.note("虚假之天屏障崩碎！天理维系者暴露真身，伤害不再受屏障削减",true,true)
 var mult=1.0 if exposed else maxf(0.0,1.0-red)
 if u!=null and u.f==s.who:mult+=rebel_bonus()+dragon_bonus()
 return mult

# ============================ 至冬使团 / 购心 ============================
func fatui_envoy_active():
 for u in g.s.units:
  if u.kind=="envoy" and u.get("fatui",false) and u.hp>0:return true
 return false

func fatui_dispatch():
 var s=g.s
 if g.homes(6).is_empty():return false
 var targets=[]
 for i in 7:
  if i==6 or holder(i)!=i:continue
  if g.homes(i).is_empty():continue
  if g.war(6,i) or g.friend(6,i):continue
  if s.t<float(s.n[i].get("fatui_cd",0.0)):continue
  targets.append(i)
 if targets.is_empty():
  s.fatui_next=s.t+4*DAY
  return false
 var target=targets[randi()%targets.size()]
 var home=g.seat(6)
 var start=g.roads.valid((home+Vector2(0,26)).clamp(Vector2(10,10),g.SIZE-Vector2(10,10)))
 var u=g.spawn(6,start,"envoy")
 if u==null:return false
 u.fatui=true
 u.fatui_ambush=false
 u.mission="购心"
 u.target=target
 u.goods=target
 u.dest=g.seat(target)
 u.price=FATUI_PRICE
 u.plan=0
 u.vision=true
 u.carry_gnosis=-1
 u.wait_at=false
 for k in 2:
  var pp=g.roads.valid((start+Vector2.from_angle(k*PI+s.t)*20).clamp(Vector2(8,8),g.SIZE-Vector2(8,8)))
  var guard=g.spawn(6,pp,"army",k%2)
  if guard!=null:
   guard.fatui=true
   guard.fatui_guard=true
   guard.order=5
   guard.escort=u.uid
   guard.dest=u.p
   guard.vision=true
   guard.hp=230.0
   guard.maxhp=230.0
 s.n[target].fatui_cd=s.t+20*DAY
 s.fatui_next=s.t+11*DAY
 g.note("愚人众使团自至冬宫启程，目标："+g.NAMES[target]+"的神之心",true,true)
 return true

# simulation.deliver 的入口：u.mission=="购心" 时交由这里处理。
func envoy_arrive(u):
 if u.f==6 and u.get("fatui",false):fatui_arrive(u)
 else:
  player_offer(u,u.target)
  u.dest=g.seat(u.f)
  u.back=true

func fatui_arrive(u):
 var s=g.s
 var i=int(u.target)
 if i<0 or i>6 or holder(i)!=i or g.homes(i).is_empty():
  u.dest=g.seat(6)
  u.back=true
  return
 if i==s.who:
  if DisplayServer.get_name()=="headless":
   s.threat+=2
   g.note("你拒绝了至冬使团的购心请求",true,true)
   u.dest=g.seat(6)
   u.back=true
   return
  s.story_offer={kind="gnosis_buy",gnosis=i,price=FATUI_PRICE,envoy=u.uid}
  u.wait_at=true
  u.walk=false
  u.dest=u.p
  g.hint("愚人众使团抵达，请求重金收购你的%s之神之心"%ELE_NAMES[i])
  return
 var accept=randf()<0.70 and s.n[6].r[0]>=FATUI_PRICE
 if accept:
  s.n[6].r[0]-=FATUI_PRICE
  s.n[i].r[0]+=FATUI_PRICE
  transfer(i,6,"至冬使团重金购得")
  u.carry_gnosis=i
  u.fatui_ambush=true
 else:
  g.note(g.NAMES[i]+"拒绝了至冬使团的购心请求",false,true)
 u.dest=g.seat(6)
 u.back=true

func resolve_story_offer(choice):
 var s=g.s
 var o=s.get("story_offer",{})
 if typeof(o)!=TYPE_DICTIONARY or o.is_empty():return
 s.story_offer={}
 var i=int(o.get("gnosis",-1))
 var price=int(o.get("price",FATUI_PRICE))
 var u=g.by_id.get(int(o.get("envoy",-1)))
 var valid=i>=0 and i<7 and holder(i)==i and i==s.who
 if choice==0 and valid:
  g.me.r[0]+=price
  transfer(i,6,"你与至冬使团达成交易")
  g.note("你以 %d 金将 %s之神之心出售给至冬"%[price,ELE_NAMES[i]],true,true)
 else:
  s.threat+=2
  g.change_bond(6,s.who,-6)
  g.note("你拒绝了至冬对 %s之神之心的收购（国际威胁 +2）"%ELE_NAMES[i],true,true)
 if u!=null:
  u.wait_at=false
  u.dest=g.seat(6)
  u.back=true
  u.carry_gnosis=-1
  u.fatui_ambush=false
  u.mission="购心返程"

# 购心折扣：至冬专属「愚人众情报霸权」（u_sne_3，heart_cost_mult 0.60）与国策 gnosis_price 修正相乘，最低 40%。
func player_buy_price():
 var s=g.s
 var mult=clampf(g.tech_tree.heart_cost_mult(s.who)*float(g.focus.mod("gnosis_price",s.who)),0.4,1.0)
 return maxi(1,roundi(float(PLAYER_BUY_PRICE)*mult))

# 玩家主动派往他国求购神之心的使团（基础 360 金，受购心折扣影响，抵达时结算）。
func player_offer(u,target):
 var s=g.s
 var i=int(target)
 var af=g.affinity(i)
 var ok=false
 if i>=0 and i<7 and holder(i)==i and not g.homes(i).is_empty() and not g.war(s.who,i):
  ok=af>=30 or (af>=15 and randf()<0.5)
 if not ok:
  g.note(g.NAMES[i]+"婉拒了你的购心提议（需好感≥30且未交战）",false,true)
  g.hint("购心失败：%s 拒绝出售（当前好感 %d）"%[g.NAMES[i],af])
  return
 var price=g.story.player_buy_price()
 if g.me.r[0]<price:
  g.hint("国库不足 %d 金，购心使团无功而返"%price)
  return
 g.me.r[0]-=price
 s.n[i].r[0]+=price
 transfer(i,s.who,"重金购得")

func fatui_killed(v,u):
 if not v.get("fatui",false):return
 var s=g.s
 var carry=int(v.get("carry_gnosis",-1))
 if carry>=0:
  if u!=null and u.f==s.who:
   s.gnosis[carry]=s.who
   g.note("拦截成功 · 从愚人众手中夺回 %s之神之心！"%ELE_NAMES[carry],true,true)
   g.hint("夺回 %s之神之心 · 己方神之心 %d/7"%[ELE_NAMES[carry],count_player()])
  else:
   s.gnosis[carry]=carry
   g.note("愚人众使团遇袭 · %s神之心被原主夺回"%ELE_NAMES[carry],false,true)
 else:
  if u!=null and u.f==s.who:g.note("你击退了愚人众使团 · 至冬震怒",true,true)
  else:g.note("愚人众使团在途中覆灭",false,true)
 if u!=null and u.f==s.who:
  s.threat+=4
  g.change_bond(6,s.who,-12)
  if s.who<7:s.n[6].ally=false
  nudge_awaken(0.02,"武力拦截至冬使团")
  s.fatui_hostile_until=0.0
 for gd in s.units:
  if gd.hp>0 and gd.get("fatui_guard",false):
   gd.order=3
   gd.dest=g.seat(6)
   gd.lock_uid=-1
   gd.lock_city=-1

# 进入终局（第 4 幕）时的路线武装兑现：路线 B 愚人众反叛军 / 路线 C 古龙元素亲卫。
func final_guardians():
 var s=g.s
 if int(s.get("route",0))==2:return
 var hero=g.player
 var rebel=rebel_tier()
 var added_r=0
 for k in rebel:
  var p=(hero.p+Vector2.from_angle(k*TAU/maxi(1,rebel)+0.6)*64.0).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
  var u=g.spawn(s.who,g.roads.valid(p),"army",k%2)
  if u==null:continue
  u.order=1
  u.member=true
  u.escort=-2
  u.vision=true
  u.elite=true
  u.veteran=true
  u.maxhp*=1.8
  u.hp=u.maxhp
  u.defense=int(u.get("defense",0))+12
  u.element=randi_range(0,6)
  u.em=int(u.get("em",10))+60
  u.tag="愚人众反叛军"
  u.rebel_unit=true
  added_r+=1
 if added_r>0:g.note("愚人众反叛武装响应 · %d 支重甲精锐加入决战（反叛 %d 档）"%[added_r,rebel],true,true)
 var dn=mini(4,dragon_count())
 var elems=[]
 for i in 7:
  if dragon_returned(i):elems.append(i)
 var added_d=0
 for k in dn:
  var p=(hero.p+Vector2.from_angle(k*TAU/maxi(1,dn)-0.8)*80.0).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
  var u=g.spawn(s.who,g.roads.valid(p),"army",k%2)
  if u==null:continue
  u.order=1
  u.member=true
  u.escort=-2
  u.vision=true
  u.elite=true
  u.veteran=true
  u.maxhp*=1.6
  u.hp=u.maxhp
  u.em=int(u.get("em",10))+80
  u.element=elems[k%elems.size()] if not elems.is_empty() else 4
  u.tag="古龙亲卫"
  u.dragon_guard=true
  added_d+=1
 if added_d>0:g.note("古龙元素亲卫响应 · %d 支龙裔部队加入决战（古龙印记 %d/7）"%[added_d,dragon_count()],true,true)

# 七天神像：靠近己方/友邦首都（前 7 城）时驱散侵蚀并回满体力（30 秒一次）。
func statue_blessing():
 var s=g.s
 if s.t<float(s.get("statue_cd",0.0)):return
 var hero=g.player
 for i in 7:
  var c=s.cities[i]
  if c.f>=8 or not holder_allied(c.f):continue
  if c.p.distance_to(hero.p)>72.0:continue
  # v1.0-rc2：体力恒满不再参与判定，改为检查血量 / 负面状态 / 战意未满。
  var dirty=hero.hp<hero.maxhp or float(hero.get("fury",0.0))<99.999 or float(hero.get("slow",0.0))>s.t or float(hero.get("wither",0.0))>s.t or float(hero.get("frost_slow",0.0))>s.t
  if not dirty:return
  s.statue_cd=s.t+30.0
  hero.stamina=100.0
  hero.fury=100.0
  hero.slow=0.0
  hero.wither=0.0
  hero.frost_slow=0.0
  g.battle.heal(hero,40.0)
  g.hint("七天神像 · 驱散侵蚀，生命回复、战意回满")
  return

# ============================ 周期驱动 ============================
# simulation.tick 每帧调用：靠近愚人众使团时短暂开放拦截窗口；途经神像祈福。
func tick(dt):
 var s=g.s
 if s.get("won","")!="":return
 if s.t>=float(s.get("story_scan",0.0)):
  s.story_scan=s.t+0.2
  var hero=g.player
  for u in s.units:
   if u.kind!="envoy" or not u.get("fatui",false) or u.hp<=0:continue
   if u.p.distance_to(hero.p)<=230.0:
    s.fatui_hostile_until=s.t+0.8
    if not u.get("warned",false):
     u.warned=true
     g.hint("愚人众使团就在眼前！靠近并攻击即可拦截（至冬将震怒）")
  statue_blessing()

# simulation.tick 的每日结算调用。
func tick_day():
 var s=g.s
 if s.get("won","")!="":return
 s.abyss=clampf(abyss()+abyss_delta(),0.0,100.0)
 update_abyss_tier(true)
 if s.era<4:
  if abyss()>=ABYSS_WARN and s.t>=float(s.get("abyss_hound_at",0.0)):
   s.abyss_hound_at=s.t+(4.0 if abyss()<ABYSS_TIDE else 2.5)*DAY
   hound_raid(2 if abyss()<ABYSS_TIDE else 3)
  if abyss()>=ABYSS_TIDE and s.t>=float(s.get("abyss_tide_at",0.0)):
   s.abyss_tide_at=s.t+(6.0 if abyss()<90.0 else 4.0)*DAY
   tide_raid()
  if s.who!=6 and s.era<=3 and s.t>=float(s.get("fatui_next",6*DAY)) and not fatui_envoy_active():
   fatui_dispatch()
