extends RefCounted
# crises.gd —— 里程碑 2：七国并发原著危机（蒙德/璃月/稻妻/须弥/枫丹/纳塔）、
# 冒险家协会悬赏、降临者命运织机暗线、终局备战与难度/无尽缩放。
# 由 simulation.gd 持有：var crises=preload("res://crises.gd").new()
# 状态全部保存在 s 字典（crises / crisis_plan / bounties / memories / ...），旧档在 bind()->ensure() 自动补齐。

const DAY=30.0
const COUNTRIES=["蒙德","璃月","稻妻","须弥","枫丹","纳塔"]
const TITLES=["东风毒血","漩涡魔神袭港","眼狩令与炉心","虚空与禁忌知识","原始胎海预言","夜神之国深渊大潮"]
const STATE_NAMES=["未触发","进行中","已化解","失控","特殊分支"]
const LOOM_NEED=4
const BOUNTY_SLOTS=3
const FATUI_NO=6

var g

func bind(game):
 g=game
 ensure()
 if not g.s.has("bounties") or typeof(g.s.bounties)!=TYPE_ARRAY or g.s.bounties.size()!=BOUNTY_SLOTS:
  g.s.bounties=[]
  for i in BOUNTY_SLOTS:g.s.bounties.append({})
  for i in BOUNTY_SLOTS:_new_bounty(g.s.bounties[i])
 else:
  for i in BOUNTY_SLOTS:
   if typeof(g.s.bounties[i])!=TYPE_DICTIONARY:g.s.bounties[i]={}
   if str(g.s.bounties[i].get("state",""))=="":_new_bounty(g.s.bounties[i])

func ensure():
 var s=g.s
 if not s.has("crises") or typeof(s.crises)!=TYPE_DICTIONARY:s.crises={}
 for i in 6:
  if not s.crises.has(i):
   s.crises[i]={state=0,started=0.0,deadline=0.0,branch="",wave=0,next_wave=0.0,next_names=0.0,den_uid=-1,helped=false,rescuer=-1,reason="",resolved_at=0.0,offered=false,offered_day=-1,guardians_spawned=false,wins=0}
  else:
   if typeof(s.crises[i])!=TYPE_DICTIONARY:s.crises[i]={}
   var c=s.crises[i]
   var defaults={state=0,started=0.0,deadline=0.0,branch="",wave=0,next_wave=0.0,next_names=0.0,den_uid=-1,helped=false,rescuer=-1,reason="",resolved_at=0.0,offered=false,offered_day=-1,guardians_spawned=false,wins=0}
   for k in defaults:
    if not c.has(k):c[k]=defaults[k]
 if not s.has("crisis_plan") or typeof(s.crisis_plan)!=TYPE_DICTIONARY:s.crisis_plan={}
 if not s.has("memories"):s.memories=0
 if not s.has("memories_found"):s.memories_found=0
 if not s.has("bounty_done"):s.bounty_done=0
 if not s.has("bounty_seq"):s.bounty_seq=0
 if not s.has("crisis_offer") or typeof(s.crisis_offer)!=TYPE_DICTIONARY:s.crisis_offer={}
 if not s.has("rebirths") or typeof(s.rebirths)!=TYPE_ARRAY:s.rebirths=[]
 if not s.has("shield_break_bonus"):s.shield_break_bonus=0.0
 if not s.has("loom_used"):s.loom_used=false
 if not s.has("crisis_scan"):s.crisis_scan=0.0
 if not s.has("prep_brief"):s.prep_brief=false
 if not s.has("prep_brief_done"):s.prep_brief_done=false
 if not s.has("index_prep"):s.index_prep=false
 if not s.has("crisis_scan"):s.crisis_scan=0.0
 if not s.has("liyue_sky_at"):s.liyue_sky_at=0.0
 if not s.has("feed_pos") or typeof(s.feed_pos)!=TYPE_DICTIONARY:s.feed_pos={}
 if not s.has("squads") or typeof(s.squads)!=TYPE_ARRAY or s.squads.size()!=3:s.squads=[[],[],[]]
 if not s.has("difficulty"):s.difficulty=1
 if not s.has("endless"):s.endless=false
 if not s.has("endless_final"):s.endless_final=false
 if not s.has("endless_cleared"):s.endless_cleared=false

# 纳塔古名巡礼周期：默认 10 日；圣火燃素祭坛建成后缩短至 6 日。
func _ancient_cycle():
 return (6.0 if g.progression.wonder_active(5) else 10.0)*DAY

func _c(i):
 var s=g.s
 if not s.has("crises") or typeof(s.crises)!=TYPE_DICTIONARY:s.crises={}
 if not s.crises.has(i) or typeof(s.crises[i])!=TYPE_DICTIONARY:
  s.crises[i]={state=0,started=0.0,deadline=0.0,branch="",wave=0,next_wave=0.0,next_names=0.0,den_uid=-1,helped=false,rescuer=-1,reason="",resolved_at=0.0,offered=false,offered_day=-1,guardians_spawned=false,wins=0}
 return s.crises[i]

func difficulty():return clampi(int(g.s.get("difficulty",1)),0,2)
func diff_deadline_mul():return [1.25,1.0,0.8][difficulty()]
func diff_boss_hp_mul():return [0.8,1.0,1.3][difficulty()]
func diff_boss_cd_mul():return [1.25,1.0,0.8][difficulty()]
func abyss_diff_mul():return [0.7,1.0,1.35][difficulty()]

# ============================ 通用 ============================
func state_text(i):
 var c=_c(i)
 var st=int(c.get("state",0))
 if i==2 and st==4:return "坚持永恒"
 if st==4:return "特殊分支"
 return STATE_NAMES[clampi(st,0,4)]

func days_left(i):
 var c=_c(i)
 return ceili(maxf(0.0,float(c.get("deadline",0.0))-g.s.t)/DAY)

func crisis_units(i):
 var out=[]
 for u in g.s.units:
  if u.hp>0 and int(u.get("crisis",-1))==i:out.append(u)
 return out

func resolved_count():
 var n=0
 for i in 6:
  if int(_c(i).get("state",0)) in [2,4]:n+=1
 return n

func abroad_resolved_count():
 var n=0
 for i in 6:
  if i!=g.s.who and int(_c(i).get("state",0)) in [2,4]:n+=1
 return n

func _rescue_reward(i,by,reason=""):
 var s=g.s
 if by==s.who and s.who!=i:
  add_memory("化解"+COUNTRIES[i]+"危机")
  g.note("跨国驰援 · %s危机化解（%s），坎瑞亚记忆碎片 %d/%d"%[COUNTRIES[i],reason,int(s.get("memories",0)),LOOM_NEED],false,true)

func add_memory(reason):
 var s=g.s
 if int(s.get("memories",0))>=LOOM_NEED:return
 s.memories=int(s.get("memories",0))+1
 g.note("坎瑞亚记忆碎片 %d/%d（%s）"%[s.memories,LOOM_NEED,reason],true,true)

# ============================ 难度 / 联动开关 ============================
func mondstadt_blessing():return int(_c(0).state)==2
func liyue_boom():return int(_c(1).state)==2
func food_mult(c):
 if c!=null and c.f==0 and int(_c(0).state)==1:return 0.85
 return 1.0

func inazuma_eternity(f=2):
 return f==2 and g.s.who==2 and int(_c(2).state)==4 and str(_c(2).branch)=="eternity"
func inazuma_abolish(f=2):
 return f==2 and int(_c(2).state)==2 and str(_c(2).branch)=="abolish"
func no_awaken(f):
 if f!=2:return false
 var c=_c(2)
 if int(c.state)==1 and str(c.branch)=="eyehunt":return true
 return g.s.who==2 and int(c.state)==4 and str(c.branch)=="eternity"
func awaken_mult(f):
 if f==2 and int(_c(2).state)==2 and str(_c(2).branch)=="abolish":return 2.0
 return 1.0
func raiden_mult(u):
 if u==null or u.f!=2:return 1.0
 var c=_c(2)
 if u.kind=="ruler":
  if int(c.state)==1 and str(c.branch)=="eyehunt":return 1.3
  return 1.0
 if u.kind=="hero" and g.s.who==2:
  if int(c.state)==4 and str(c.branch)=="eternity":return 1.4
 return 1.0
func handou_bonus():
 if g.s.who!=2 or int(_c(2).state)!=2 or str(_c(2).branch)!="abolish":return 0.0
 var n=0
 for u in g.s.units:
  if u.kind=="army" and u.f==2 and u.hp>0 and u.vision:n+=1
 return 0.04*float(mini(n,20))
func research_mult(f):
 if f!=3:return 1.0
 var c=_c(3)
 if int(c.state)==1:return 1.35
 if int(c.state)==4 and str(c.branch)=="void":return 1.55
 return 1.0
func shrine_abyss_cleared():
 for z in g.s.spots:
  if z.kind=="abyss" and int(z.i)==3 and z.done:return true
 return false

func sync_pressure():
 var s=g.s
 var p=0.0
 var c3=_c(3)
 if int(c3.state)==1 or (int(c3.state)==4 and str(c3.branch)=="void"):p+=0.18
 g.story.set_abyss_pressure(p,"须弥虚空抽取世界树" if p>0.0 else "")

# ============================ 每日驱动 ============================
func daily():
 var s=g.s
 if s.get("won","")!="":return
 _plan_daily()
 _daily_bounties()
 for i in 6:_daily_crisis(i)

func _plan_daily():
 var s=g.s
 if int(s.era)>=1 and int(s.era)<=3 and s.crisis_plan.is_empty():
  s.crisis_plan={0:s.t+1.0*DAY,1:s.t+3.0*DAY,2:s.t+5.0*DAY,3:s.t+6.0*DAY,5:s.t+8.0*DAY}
  _c(5).next_names=s.t+_ancient_cycle()
 if int(s.era)>=2 and not s.crisis_plan.has(4):s.crisis_plan[4]=s.t+1.0*DAY
 if int(s.era)>=4:return
 for i in [0,1,2,3,4,5]:
  if s.crisis_plan.has(i) and s.t>=float(s.crisis_plan[i]) and int(_c(i).state)==0:trigger(i)

func _daily_crisis(i):
 var s=g.s
 var c=_c(i)
 match i:
  0:
   if int(c.state)==1 and s.t>=float(c.deadline):fail(0,"毒风笼罩北境")
  1:_daily_liyue(c)
  2:_daily_inazuma(c)
  3:_daily_sumeru(c)
  4:
   if int(c.state)==1 and s.t>=float(c.deadline):fail(4,"胎海淹没沿海城镇")
  5:_daily_natlan(c)

# ============================ 通用结算 ============================
func resolve(i, final_state=2, reason="", by=-1):
 var s=g.s
 var c=_c(i)
 if i==2 and final_state==2:
  _inazuma_abolish(by,reason); return
 if i==5:return
 if int(c.state) in [2,4]:return
 c.state=final_state
 c.reason=reason
 c.resolved_at=s.t
 if by>=0:c.rescuer=by
 for u in s.units:
  if u.hp>0 and int(u.get("crisis",-1))==i:u.hp=0
 match i:
  0:
   s.cities[0].visited=true
   for ci in g.homes(0):ci.mood=minf(100.0,ci.mood+10.0)
   g.note("蒙德危机化解 · 东风庇佑：蒙德全军移速 +15%%、脱战回血；风神锚点已解锁（%s）"%reason,true,true,s.cities[0].p)
   if by==s.who and s.who!=0:g.change_bond(0,s.who,35)
  1:
   for ci in g.homes(1):ci.mood=minf(100.0,ci.mood+15.0)
   g.note("璃月危机化解 · 人治时代：群玉阁升空（全图商路 +20%，终局每 25 秒岩枪支援）",true,true,s.cities[1].p)
   if by==s.who and s.who!=1:g.change_bond(1,s.who,25)
  3:
   g.story.add_abyss(-22.0,"世界树净化")
   s.evidence=int(s.evidence)+1
   for ci in g.homes(3):ci.mood=minf(100.0,ci.mood+15.0)
   g.note("须弥危机化解 · 关闭虚空、净化世界树：深渊侵蚀 -22%，重启证据 +1，深渊压力消除",true,true,s.cities[3].p)
   if by==s.who and s.who!=3:g.change_bond(3,s.who,25)
  4:
   if final_state==4:
    for ci in g.homes(4):
     g.towns.sync_people(ci)
     ci.pop=mini(ci.cap,ci.pop+8)
     g.towns.sync_people(ci)
     ci.mood=minf(100.0,ci.mood+15.0)
    g.note("枫丹危机化解 · 粉碎水神神座、归还古龙大权：古龙印记 %d/7，终局将获潮汐龙裔亲卫"%g.story.dragon_count(),true,true,s.cities[4].p)
   else:
    for ci in g.homes(4):ci.mood=minf(100.0,ci.mood+12.0)
    g.note("枫丹危机化解 · 倾国治水：水神神座与水神之心得以保全",true,true,s.cities[4].p)
   if by==s.who and s.who!=4:g.change_bond(4,s.who,20)
 sync_pressure()
 if by==s.who and i in [0,1,2,3,4]:g.progression.add_starlight(60.0,"化解"+COUNTRIES[i]+"危机")
 _rescue_reward(i,by,reason)

func fail(i, reason=""):
 var s=g.s
 var c=_c(i)
 if int(c.state)!=1:return
 c.state=3
 c.reason=reason
 c.resolved_at=s.t
 for u in s.units:
  if u.hp>0 and int(u.get("crisis",-1))==i:u.hp=0
 match i:
  0:
   for ci in g.homes(0):ci.mood=clampf(ci.mood-20.0,0.0,100.0)
   g.note("蒙德危机失控 · 东风毒血蔓延：蒙德各城满意度 -20",true,true,s.cities[0].p)
  1:
   for ci in g.homes(1):ci.mood=clampf(ci.mood-(25.0 if ci.idx==1 else 10.0),0.0,100.0)
   g.note("璃月危机失控 · 漩涡重创璃月港：满意度骤降，璃月元气大伤",true,true,s.cities[1].p)
  2:
   for ci in g.homes(2):ci.mood=clampf(ci.mood-25.0,0.0,100.0)
   g.note("稻妻危机失控 · 眼狩令与炉心怨气蔓延：满意度 -25",true,true,s.cities[2].p)
  3:
   for ci in g.homes(3):
    ci.mood=clampf(ci.mood-25.0,0.0,100.0)
    var cut=floori(ci.pop*0.15)
    if cut>0:
     g.lose(ci,cut)
     g.towns.sync_people(ci)
   g.story.add_abyss(6.0,"禁忌知识反噬")
   g.note("须弥危机失控 · 禁忌知识反噬：人口流失、满意度 -25，深渊侵蚀 +6",true,true,s.cities[3].p)
  4:
   var lost=0
   for ci in g.homes(4):
    if ci.idx==4:continue
    var keep=ceili(ci.pop*0.5)
    var cut=ci.pop-keep
    if cut>0:
     g.lose(ci,cut)
     g.towns.sync_people(ci)
     lost+=cut
   for ci in g.homes(4):ci.mood=clampf(ci.mood-(10.0 if ci.idx==4 else 20.0),0.0,100.0)
   g.note("枫丹危机失控 · 原始胎海淹没沿海城镇：非首都城镇人口减半（-%d 人），国力暴跌"%lost,true,true,s.cities[4].p)
 sync_pressure()

# ============================ 触发 ============================
func _duration(i):
 var s=g.s
 var days=s.limit/DAY
 var dm=diff_deadline_mul()
 match i:
  0:return clampf(days*0.16,6.0,90.0)*DAY*dm
  1:return clampf(days*0.14,6.0,80.0)*DAY*dm
  2:return clampf(days*0.16,7.0,90.0)*DAY*dm
  3:return clampf(days*0.22,9.0,110.0)*DAY*dm
  4:return 10.0*DAY
  5:return 6.0*DAY
 return 8.0*DAY

func trigger(i):
 var s=g.s
 var c=_c(i)
 if int(c.state)!=0 or int(s.era)>=4:return
 c.state=1
 c.started=s.t
 c.branch=""
 c.rescuer=-1
 c.reason=""
 c.wave=0
 c.helped=false
 c.offered=false
 c.den_uid=-1
 c.deadline=s.t+_duration(i)
 c.sites=[]
 match i:
  0:_trigger_mond(c)
  1:_trigger_liyue(c)
  2:_trigger_inazuma(c)
  3:_trigger_sumeru(c)
  4:_trigger_fontaine(c)
  5:_trigger_natlan(c)

func _find_spot(origin,angle,rmin,rmax):
 var s=g.s
 for k in 60:
  var a=angle+randf_range(-0.7,0.7)
  var r=randf_range(rmin,rmax)
  var p=(origin+Vector2.from_angle(a)*r).clamp(Vector2(40,40),g.SIZE-Vector2(40,40))
  if g.terrain(p) in [0,2,3,7] and g.roads.clear(origin,p,true):
   var near=g.closest(p,s.cities)
   if near==null or near.p.distance_to(p)>380.0:return p
 var q=(origin+Vector2.from_angle(angle)*(rmin+rmax)*0.5).clamp(Vector2(40,40),g.SIZE-Vector2(40,40))
 return g.roads.valid(q)

func _spawn_raider(city,i,job,hp,angle=-99.0):
 var s=g.s
 var a=randf()*TAU if angle<-90.0 else angle
 var rr=float(g.radius(city))+randf_range(170.0,300.0)
 var p=(city.p+Vector2.from_angle(a)*rr).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
 p=g.roads.valid(p)
 var u=g.spawn(8,p,"beast",job%3)
 if u==null:return null
 u.abyss=true
 u.hp=float(hp)
 u.maxhp=float(hp)
 u.order=6
 u.lock_city=city.idx
 u.raid_owner=city.f
 u.dest=city.p
 u.leashed=false
 u.base=-1
 u.seen=true
 u.vision=true
 u.crisis=i
 u.tide=true
 return u

# ---------- 0 蒙德 · 东风毒血 ----------
func _trigger_mond(c):
 var s=g.s
 var city=s.cities[0]
 var p=_find_spot(city.p,-PI*0.5,float(g.radius(city))+230.0,float(g.radius(city))+520.0)
 c.sites=[[p.x,p.y]]
 var den=g.spawn(8,p,"den",0)
 if den!=null:
  den.abyss=false; den.cave=false; den.raider=false; den.opened=false
  den.crisis=0
  den.maxhp=1600.0; den.hp=1600.0
  den.seen=true
  den.life=s.t+1.0e9
  c.den_uid=den.uid
  den.serial=0
  for k in 3:
   var gd=g.spawn_guard(den)
   gd.crisis=0
   gd.seen=true
   gd.maxhp=280.0; gd.hp=280.0
 g.note("【危机】蒙德 · 东风毒血：北境浮现腐化风魔龙巢穴，周边减速毒风、产粮 -15%。清剿巢穴或交付 15 结晶净化（东风的庇佑：全军移速 +15% 与脱战回血）。",true,true,p)

func purify_mondstadt():
 var s=g.s
 var c=_c(0)
 if int(c.state)!=1:
  g.hint("蒙德危机已结束"); return false
 if s.crystals<15:
  g.hint("需要 15 元素结晶才能净化毒血"); return false
 s.crystals-=15
 var den=g.by_id.get(int(c.den_uid))
 if den!=null:den.hp=0
 resolve(0,2,"交付 15 元素结晶净化毒血",s.who)
 return true

func _mondstadt_wind():
 var s=g.s
 var c=_c(0)
 if int(c.state)!=1:return
 var den=g.by_id.get(int(c.den_uid))
 if den==null or den.hp<=0:return
 for u in g.in_range(den.p,650.0):
  if u.hp<=0 or u.f==8 or u.f==9:continue
  if u.kind in ["army","hero","ruler"]:u.slow=s.t+0.9

# ---------- 1 璃月 · 漩涡魔神袭港 ----------
func _trigger_liyue(c):
 var s=g.s
 var city=s.cities[1]
 _spawn_liyue_wave(c)
 c.wave=1
 c.next_wave=s.t+(float(c.deadline)-float(c.started))*0.32
 g.note("【危机】璃月 · 漩涡魔神袭港：三波精锐魔物自孤云阁海面直扑璃月港。城防保持 50% 以上即可守住，群玉阁将升空（商路 +20%，终局岩枪支援）！",true,true,city.p)

func _spawn_liyue_wave(c):
 var city=g.s.cities[1]
 var jobs=[0,1,1,2]
 for k in jobs.size():
  _spawn_raider(city,1,jobs[k],420.0,k*TAU/jobs.size()+0.5)

func _daily_liyue(c):
 var s=g.s
 if int(c.state)!=1:return
 var city=s.cities[1]
 if city.f!=1:
  fail(1,"璃月港失守"); return
 if city.hp<=city.maxhp*0.5:
  fail(1,"璃月港城防跌破 50%"); return
 if int(c.wave)<3 and s.t>=float(c.next_wave):
  _spawn_liyue_wave(c)
  c.wave=int(c.wave)+1
  c.next_wave=s.t+(float(c.deadline)-float(c.started))*0.32
  g.note("璃月 · 漩涡魔神第 %d 波魔物来袭！"%int(c.wave),true,true,city.p)
 if int(c.wave)>=3:
  if crisis_units(1).is_empty() or s.t>=float(c.deadline):
   resolve(1,2,"守住璃月港，群玉阁升空",s.who if bool(c.helped) else -1)
 elif s.t>=float(c.deadline):
  resolve(1,2,"城防尚存，魔神退去",s.who if bool(c.helped) else -1)

# ---------- 2 稻妻 · 眼狩令与炉心 ----------
func _trigger_inazuma(c):
 var s=g.s
 var p=s.cities[2].p
 if s.who==2:
  g.note("【危机】稻妻 · 眼狩令与炉心：请抉择——废除眼狩令（全军觉醒 ×2、千手百眼强化雷神 Q）或坚持永恒（雷神伤害 +40%、城防翻倍、士兵不再觉醒）。",true,true,p)
  offer_choice(2)
  return
 c.branch="eyehunt"
 s.n[2].trade=false
 _spawn_furnace(c)
 g.note("【危机】稻妻 · 眼狩令与炉心：锁国令下民怨累积、拒绝通商，雷神伤害 +30%。清剿踏鞴砂炉心巢穴，或与稻妻结盟/联合以外交施压迫使其废除眼狩令！",true,true,p)

func _spawn_furnace(c):
 var s=g.s
 var city=s.cities[2]
 var p=_find_spot(city.p,PI*0.25,float(g.radius(city))+200.0,float(g.radius(city))+460.0)
 c.sites=[[p.x,p.y]]
 var den=g.spawn(8,p,"den",0)
 if den!=null:
  den.abyss=true; den.opened=true; den.cave=false; den.raider=false
  den.crisis=2
  den.maxhp=1500.0; den.hp=1500.0
  den.seen=true
  den.life=s.t+1.0e9
  c.den_uid=den.uid
  den.serial=0
  for k in 2:
   var gd=g.spawn_guard(den)
   gd.crisis=2
   gd.seen=true
   gd.maxhp=320.0; gd.hp=320.0

func _daily_inazuma(c):
 var s=g.s
 if int(c.state)!=1:return
 if s.who!=2:
  for ci in g.homes(2):ci.mood=clampf(ci.mood-1.0,0.0,100.0)
  if g.friend(2,s.who) or bool(s.n[2].ally):
   resolve(2,2,"外交施压成功 · 废除眼狩令",s.who); return
  if s.t>=float(c.deadline):fail(2,"炉心怨气失控")

func _inazuma_abolish(by, reason):
 var s=g.s
 var c=_c(2)
 if int(c.state) in [2,4]:return
 c.state=2
 c.branch="abolish"
 c.reason=reason
 c.resolved_at=s.t
 if by>=0:c.rescuer=by
 for u in s.units:
  if u.hp>0 and int(u.get("crisis",-1))==2:u.hp=0
 for ci in g.homes(2):ci.mood=minf(100.0,ci.mood+18.0)
 s.cities[2].visited=true
 g.note("稻妻危机化解 · 废除眼狩令 · 千手百眼：全军觉醒率 ×2，每名觉醒士兵为雷神 Q 增伤 4%%（%s）"%reason,true,true,s.cities[2].p)
 if by==s.who and s.who!=2:g.change_bond(2,s.who,25)
 _rescue_reward(2,by,reason)

func _inazuma_choice(opt):
 var s=g.s
 var c=_c(2)
 if int(c.state)!=1:return
 if opt==1:
  c.state=4
  c.branch="eternity"
  c.reason="坚持永恒（眼狩令）"
  c.resolved_at=s.t
  for u in s.units:
   if u.hp>0 and int(u.get("crisis",-1))==2:u.hp=0
  for ci in g.homes(2):ci.mood=minf(100.0,ci.mood+6.0)
  g.note("稻妻 · 坚持永恒：雷神伤害 +40%、城防翻倍；士兵不再觉醒神之眼，国内进入锁国",true,true,s.cities[2].p)
 else:
  _inazuma_abolish(s.who if s.who!=2 else -1,"废除眼狩令 · 千手百眼")

# ---------- 3 须弥 · 虚空与禁忌知识 ----------
func _trigger_sumeru(c):
 var s=g.s
 sync_pressure()
 g.note("【危机】须弥 · 虚空与禁忌知识：虚空终端加速科研，却令深渊侵蚀每日 +0.18%。清理须弥深渊传送门或世界论文≥40 后，可关闭虚空、净化世界树（侵蚀 -22%，重启证据 +1）。",true,true,s.cities[3].p)

func _daily_sumeru(c):
 var s=g.s
 if int(c.state)!=1:return
 var cond=int(s.papers)>=40 or shrine_abyss_cleared()
 if cond and not bool(c.get("offered",false)):
  if s.who==3:
   c.offered=true
   offer_choice(3)
  else:
   resolve(3,2,"斡旋关闭虚空 · 净化世界树",s.who)
  return
 if s.t>=float(c.deadline):fail(3,"禁忌知识反噬")

func _sumeru_choice(opt):
 var s=g.s
 var c=_c(3)
 if int(c.state)!=1:return
 if opt==1:
  c.state=4
  c.branch="void"
  c.reason="继续压榨虚空"
  c.resolved_at=s.t
  g.note("须弥 · 继续压榨虚空：科研保持极速（×1.55），但深渊压力持续推高侵蚀",true,true,s.cities[3].p)
  sync_pressure()
  return
 resolve(3,2,"关闭虚空 · 净化世界树",s.who if s.who!=3 else -1)

# ---------- 4 枫丹 · 原始胎海预言 ----------
func _trigger_fontaine(c):
 var s=g.s
 var p=s.cities[4].p
 if s.who==4:
  g.note("【危机】枫丹 · 原始胎海预言：胎海涨潮将在 10 日内淹没沿海。请抉择：投入 280 金 + 35 结晶治水／粉碎水神神座·归还古龙大权／暂缓。",true,true,p)
  offer_choice(4)
 else:
  g.note("【危机】枫丹 · 原始胎海预言：胎海涨潮开始，10 日内不治水则非首都城镇人口减半。可在「世界局势 → 枫丹危机」出资治水，或推动粉碎神座归还古龙大权。",true,true,p)

func fontaine_choose(opt):
 var s=g.s
 var c=_c(4)
 if int(c.state)!=1 and int(c.state)!=2:return false
 if int(c.state)!=1:return false
 if opt==0:
  if g.me.r[0]<280.0:
   g.hint("国库不足 280 金"); return false
  if s.crystals<35:
   g.hint("元素结晶不足 35"); return false
  g.me.r[0]-=280.0
  s.crystals-=35
  resolve(4,2,"倾国治水 · 投入 280 金与 35 结晶",s.who if s.who!=4 else -1)
  return true
 elif opt==1:
  if g.story.holder(4)!=4 or g.story.dragon_returned(4):
   g.hint("水神之心已易主或已归还，无法再粉碎神座"); return false
  if not g.story.return_to_dragon(4,true):
   g.hint("归还古龙大权失败"); return false
  resolve(4,4,"粉碎水神神座 · 归还古龙大权",s.who if s.who!=4 else -1)
  return true
 return false

# ---------- 5 纳塔 · 夜神之国深渊大潮与归火巡礼 ----------
func _trigger_natlan(c):
 var s=g.s
 var city=s.cities[5]
 c.wave=int(c.get("wave",0))+1
 c.started=s.t
 c.deadline=s.t+6.0*DAY
 c.helped=false
 c.sites=[[city.p.x,city.p.y]]
 for k in 5:
  _spawn_raider(city,5,[0,1,2,0,1][k],380.0)
 for k in 2:
  var a=randf()*TAU
  var p=(city.p+Vector2.from_angle(a)*(float(g.radius(city))+randf_range(200.0,320.0))).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
  var sh=g.spawn(9,g.roads.valid(p),"shade",k)
  if sh!=null:
   sh.crisis=5
   sh.maxhp=440.0; sh.hp=440.0
   sh.life=s.t+30.0
   sh.dest=city.p
 g.note("【危机】纳塔 · 夜神之国深渊大潮：第 %d 波深渊潮冲击圣火城！派兵或亲自驰援击退，可触发「无人独自战斗」（七国好感 +10、结晶翻倍）。"%int(c.wave),true,true,city.p)

func _daily_natlan(c):
 var s=g.s
 if int(s.era)>=4:return
 if float(c.get("next_names",0.0))<=0.0:c.next_names=s.t+_ancient_cycle()
 if s.t>=float(c.next_names):
  c.next_names=s.t+_ancient_cycle()
  _grant_ancient()
 match int(c.state):
  0:
   if float(c.get("next_wave",0.0))>0.0 and s.t>=float(c.next_wave):_trigger_natlan(c)
  2,3:
   if s.t>=float(c.next_wave):_trigger_natlan(c)
  1:
   if s.t>=float(c.deadline) and not crisis_units(5).is_empty():
    c.state=3
    c.resolved_at=s.t
    c.next_wave=s.t+7.0*DAY
    for ci in g.homes(5):ci.mood=clampf(ci.mood-(15.0 if ci.idx==5 else 8.0),0.0,100.0)
    g.story.add_abyss(3.0,"纳塔深渊潮失控")
    g.note("纳塔深渊潮破城而过：圣火城满意度 -15，深渊侵蚀 +3",true,true,s.cities[5].p)

func _grant_ancient():
 var s=g.s
 var units=s.units.filter(func(u):return u.kind=="army" and u.f==5 and u.hp>0)
 if units.is_empty():return
 units.sort_custom(func(a,b):return int(a.get("level",1))+(2 if a.get("elite",false) else 0)-(1 if a.get("ancient",false) else 0) > int(b.get("level",1))+(2 if b.get("elite",false) else 0)-(1 if b.get("ancient",false) else 0))
 var names=[]
 for u in units:
  if names.size()>=2:break
  if u.get("ancient",false):continue
  u.ancient=true
  names.append(g.battle.rank_name(u)+" #"+str(u.uid))
 if names.is_empty():
  for u in units:
   if names.size()>=2:break
   names.append(g.battle.rank_name(u)+" #"+str(u.uid))
 g.note("归火圣夜巡礼 · 古名传承：%s 获赐古名（攻击 +20%%，阵亡 15 秒后于圣火城还魂）"%("、".join(names)),true,true,s.cities[5].p)

func _natlan_repelled():
 var s=g.s
 var c=_c(5)
 c.state=2
 c.resolved_at=s.t
 c.next_wave=s.t+9.0*DAY
 c.wins=int(c.get("wins",0))+1
 if bool(c.get("helped",false)) and s.who!=5:
  for i in 7:
   if i!=s.who and i<7 and not g.homes(i).is_empty():g.change_bond(i,s.who,10)
  s.crystals+=6
  g.note("「无人独自战斗」！七国驰援击退纳塔深渊潮：七国好感 +10，元素结晶奖励翻倍",true,true,s.cities[5].p)
  g.progression.add_starlight(40.0,"驰援纳塔击退深渊潮")
  if s.who==7:add_memory("驰援纳塔击退深渊潮")
 elif bool(c.get("helped",false)) and s.who==5:
  for ci in g.homes(5):ci.mood=minf(100.0,ci.mood+10.0)
  s.crystals+=6
  g.progression.add_starlight(40.0,"击退纳塔深渊潮")
  g.note("纳塔击退深渊大潮（第 %d 波）· 全国满意度 +10，元素结晶 +6"%int(c.wave),true,true,s.cities[5].p)
 else:
  g.note("纳塔独自击退了第 %d 波深渊潮（尚无外援）"%int(c.wave),false,true,s.cities[5].p)

func aid_natlan():
 var s=g.s
 var c=_c(5)
 if int(c.state)!=1:
  g.hint("当前没有进行中的纳塔深渊潮"); return false
 if g.me.r[0]<50.0:
  g.hint("国库不足 50 金"); return false
 g.me.r[0]-=50.0
 c.helped=true
 var city=s.cities[5]
 for k in 2:
  var p=(city.p+Vector2.from_angle(k*PI+0.6)*randf_range(40.0,72.0)).clamp(Vector2(16,16),g.SIZE-Vector2(16,16))
  var u=g.spawn(s.who,g.roads.valid(p),"army",k%2)
  if u==null:continue
  u.level=3; u.xp=0
  u.elite=true
  u.order=0
  u.ally_aid=true
  u.aid_until=s.t+4.0*DAY
  u.vision=true
  u.element=[2,5,4][k%3]
  u.tag="援军"
  g.battle.check_rank(u)
 g.note("派遣援军驰援纳塔（-50 金）· 2 名精锐抵达圣火城",false,true,city.p)
 return true

# ============================ 选择弹窗 ============================
func offer_choice(i):
 var s=g.s
 if i==4 and s.who!=4:return
 if DisplayServer.get_name()=="headless":
  var opt=0
  if i==4 and not (g.me.r[0]>=280.0 and s.crystals>=35):opt=1
  resolve_choice(i,opt)
  return
 s.crisis_offer={crisis=i}

func resolve_choice(i,opt):
 var s=g.s
 s.crisis_offer={}
 if i==2:_inazuma_choice(opt)
 elif i==3:_sumeru_choice(opt)
 elif i==4:fontaine_choose(opt)

# ============================ 对象事件钩子 ============================
func on_nest_cleared(v,f):
 var s=g.s
 if f==s.who:
  var ci=int(v.get("crisis",-1))
  if ci==0 and int(_c(0).state)==1:resolve(0,2,"武力清剿腐化风魔龙巢穴",s.who)
  elif ci==2 and int(_c(2).state)==1:resolve(2,2,"清剿踏鞴砂炉心巢穴",s.who)
  for slot in s.get("bounties",[]):
   if str(slot.get("state",""))=="active" and str(slot.get("kind",""))=="nest" and int(slot.get("target",-1))==v.uid:
    _complete(slot)

func on_kill(v,u):
 if u==null or u.f!=g.s.who or not v.has("species"):return
 var sp=str(v.species)
 if sp not in ["machine","bear"]:return
 for slot in g.s.get("bounties",[]):
  if str(slot.get("state",""))!="active" or str(slot.get("kind",""))!="hunt":continue
  if str(slot.get("species",""))!=sp:continue
  slot.progress=int(slot.get("progress",0))+1
  if int(slot.progress)>=int(slot.get("need",1)):_complete(slot)
  else:g.hint("悬赏进度 %d/%d"%[int(slot.progress),int(slot.get("need",1))])

func on_cart_arrived(u):
 if u==null or u.f!=g.s.who:return
 for slot in g.s.get("bounties",[]):
  if str(slot.get("state",""))=="active" and str(slot.get("kind",""))=="escort" and int(slot.get("target",-1))==u.uid:
   _complete(slot)

func on_discover(z):
 var s=g.s
 if z.kind in ["ruin","nail"]:
  s.memories_found=int(s.get("memories_found",0))+1
  if int(s.memories_found)%2==0:add_memory("探索遗迹与天钉 %d 处"%int(s.memories_found))
 if z.kind=="ruin":
  for slot in s.get("bounties",[]):
   if str(slot.get("state",""))=="active" and str(slot.get("kind",""))=="ruin":
    _complete(slot)

func on_reaction():
 var s=g.s
 for slot in s.get("bounties",[]):
  if str(slot.get("state",""))=="active" and str(slot.get("kind",""))=="react":
   slot.progress=mini(int(slot.get("need",8)),int(s.reactions)-int(slot.get("ref",0)))
   if int(slot.progress)>=int(slot.get("need",8)):_complete(slot)

func on_damaged(v,u):
 if u==null or u.f!=g.s.who:return
 var i=int(v.get("crisis",-1))
 if i>=0 and i<6:_c(i).helped=true

func on_unit_killed(v,u):
 var s=g.s
 if v.kind=="army" and v.get("ancient",false) and v.f==5:
  if not s.has("rebirths") or typeof(s.rebirths)!=TYPE_ARRAY:s.rebirths=[]
  s.rebirths.append({f=5,job=int(v.get("job",0)),level=int(v.get("level",1)),elite=bool(v.get("elite",false)),veteran=bool(v.get("veteran",false)),vision=bool(v.get("vision",false)),element=int(v.get("element",-1)),em=float(v.get("em",10)),at=s.t+15.0,tag=str(v.get("tag",""))})
  g.note("古名不灭 · %s 的魂火将在 15 秒后于圣火城重生"%("古名战士" if str(v.get("tag",""))=="" else str(v.tag)),true,true,v.p)

func on_city_damaged(c):
 if c.idx==1 and int(_c(1).state)==1 and c.f==1 and c.hp<=c.maxhp*0.5:fail(1,"璃月港城防跌破 50%")

func on_captured(c,old,f):
 if old==1 and c.idx==1 and int(_c(1).state)==1:fail(1,"璃月港失守")
 if old==2 and c.idx==2 and int(_c(2).state)==1:fail(2,"稻妻城失守")
 if old==3 and c.idx==3 and int(_c(3).state)==1:fail(3,"须弥城失守")
 if old==4 and c.idx==4 and int(_c(4).state)==1:fail(4,"枫丹廷失守")

# ============================ 周期 tick ============================
func tick(dt):
 var s=g.s
 if s.get("won","")!="":return
 if s.t<float(s.get("crisis_scan",0.0)):return
 s.crisis_scan=s.t+0.25
 _process_rebirths()
 _liyue_sky()
 _mondstadt_wind()
 var c5=_c(5)
 if int(c5.state)==1 and s.t>=float(c5.started)+0.6 and crisis_units(5).is_empty():_natlan_repelled()

func _process_rebirths():
 var s=g.s
 if typeof(s.get("rebirths"))!=TYPE_ARRAY or s.rebirths.is_empty():return
 for i in range(s.rebirths.size()-1,-1,-1):
  var r=s.rebirths[i]
  if s.t<float(r.get("at",0.0)):continue
  s.rebirths.remove_at(i)
  var city=s.cities[5] if s.cities[5].f==5 else null
  if city==null:
   var hs=g.homes(5)
   if hs.is_empty():continue
   city=hs[0]
  var p=g.roads.valid((city.p+Vector2.from_angle(randf()*TAU)*randf_range(24.0,64.0)).clamp(Vector2(12,12),g.SIZE-Vector2(12,12)))
  var u=g.spawn(5,p,"army",int(r.get("job",0)))
  if u==null:continue
  u.level=int(r.get("level",1)); u.xp=0
  u.veteran=bool(r.get("veteran",false)); u.elite=bool(r.get("elite",false))
  g.battle.check_rank(u)
  u.vision=bool(r.get("vision",false))
  u.element=int(r.get("element",-1))
  u.em=float(r.get("em",10))
  u.ancient=true
  u.reborn=true
  u.hp=u.maxhp*0.5
  u.tag=str(r.get("tag",""))
  u.order=0
  u.base=city.idx
  u.dest=u.p
  g.note("还魂诗 · %s 于%s半血重生！"%["古名战士" if str(u.tag)=="" else str(u.tag),g.CAPS[city.idx]],true,true,city.p)

func _liyue_sky():
 var s=g.s
 if int(s.era)<4 or int(_c(1).state)!=2:return
 var boss=null
 for u in s.units:
  if u.kind=="boss" and u.hp>0:boss=u;break
 if boss==null:return
 if s.t<float(s.get("liyue_sky_at",0.0)):return
 s.liyue_sky_at=s.t+25.0
 # field() 需要 uid 与 p：以玩家为施法源（字典 source 同时携带 uid / id / p，避免读 u.uid 报错）。
 var src={id=g.player.uid,uid=g.player.uid,f=s.who,p=g.player.p}
 g.battle.field(src,boss.p,150.0,"sky",0.9,0.9,260.0,1)
 g.note("群玉阁天降 · 岩枪支援轰击战场！",false,true,boss.p)

func final_support():
 var s=g.s
 var c4=_c(4)
 if int(c4.state)==4 and not bool(c4.get("guardians_spawned",false)):
  c4.guardians_spawned=true
  for k in 2:
   var p=(g.player.p+Vector2.from_angle(k*PI+0.9)*86.0).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
   var u=g.spawn(s.who,g.roads.valid(p),"army",k%2)
   if u==null:continue
   u.order=1; u.member=true; u.escort=-2; u.vision=true; u.elite=true; u.veteran=true
   u.maxhp*=2.2; u.hp=u.maxhp
   u.em=int(u.get("em",10))+100
   u.element=4
   u.tag="潮汐龙裔"
   u.dragon_tide=true
  g.note("枫丹 · 潮汐古龙亲卫响应：2 支潮汐龙裔加入终局决战",true,true)

func support_lines():
 var s=g.s
 var out=[]
 var c0=_c(0); var c1=_c(1); var c2=_c(2); var c3=_c(3); var c4=_c(4); var c5=_c(5)
 if int(c0.state)==2:out.append("蒙德 · 东风庇佑：移速 +15%、脱战回血")
 if int(c1.state)==2:out.append("璃月 · 群玉阁：商路 +20%、决战岩枪支援")
 if int(c2.state)==2:out.append("稻妻 · 千手百眼：觉醒 ×2、雷神 Q 增伤")
 elif int(c2.state)==4 and str(c2.branch)=="eternity":out.append("稻妻 · 坚持永恒：雷神 +40%、城防 ×2")
 if int(c3.state)==2:out.append("须弥 · 世界树净化：侵蚀 -22%、证据 +1")
 elif int(c3.state)==4 and str(c3.branch)=="void":out.append("须弥 · 虚空压榨：科研 ×1.55，侵蚀↑")
 if int(c4.state)==2:out.append("枫丹 · 倾国治水：水神之心保住")
 elif int(c4.state)==4:out.append("枫丹 · 潮汐龙裔：终局 2 支龙裔亲卫")
 if int(c5.get("wins",0))>0:out.append("纳塔 · 古名：攻 +20%、15 秒还魂")
 if int(s.get("memories",0))>=LOOM_NEED and s.who==7 and not bool(s.get("loom_used",false)):out.append("降临者 · 命运织机：终局可改写地脉")
 return out

# ============================ 降临者 · 命运织机 ============================
func can_loom():
 var s=g.s
 return s.who==7 and int(s.era)>=4 and int(s.get("memories",0))>=LOOM_NEED and not bool(s.get("loom_used",false)) and s.get("won","")==""

func use_loom():
 if not can_loom():return false
 var s=g.s
 s.loom_used=true
 s.shield_break_bonus=minf(0.5,float(s.get("shield_break_bonus",0.0))+0.25)
 var healed=0
 for u in s.units:
  if u.hp<=0:continue
  if u.uid==g.player.uid or (u.kind in ["army","officer"] and g.friend(u.f,s.who)):
   u.hp=minf(u.maxhp,u.hp+u.maxhp*0.5)
   healed+=1
 g.note("命运织机 · 改写地脉！%d 支友军回复 50%% 生命，虚假之天屏障额外削弱 25%%"%healed,true,true,g.player.p)
 return true

# ============================ 终局备战 / 无尽模式 ============================
func start_final():
 var s=g.s
 if not bool(s.get("endless",false)) or int(s.era)>=4:return false
 s.endless_final=true
 s.t=maxf(s.t,g.story.awaken_limit())
 g.phase()
 return int(s.era)>=4

# ============================ 冒险家协会悬赏 ============================
func _new_bounty(slot):
 var s=g.s
 if typeof(slot)!=TYPE_DICTIONARY:slot={}
 var order=["nest","hunt","escort","ruin","react"]
 order.shuffle()
 for kk in order:
  var b=_make_bounty(kk)
  if not b.is_empty():
   slot.clear()
   slot.merge(b,true)
   slot.state="active"
   slot.ready_at=0.0
   return true
 slot.clear()
 slot.merge({kind="react",state="active",ref=int(s.reactions),need=8,progress=0,desc="触发 8 次元素反应",title="元素共鸣",gold=60,crystals=3,nation=s.who if s.who<7 else 1,pos=g.player.p,ready_at=0.0},true)
 return true

func _make_bounty(kind):
 var s=g.s
 s.bounty_seq=int(s.get("bounty_seq",0))+1
 var seq=int(s.bounty_seq)
 match kind:
  "nest":
   var cands=[]
   for u in s.units:
    if u.kind=="den" and u.hp>0 and u.get("seen",false) and int(u.get("crisis",-1))<0 and not u.get("cave",false):cands.append(u)
   if cands.is_empty():return {}
   var d=cands[randi()%cands.size()]
   var nat=int(d.job) if int(d.job)<7 else 0
   return {kind="nest",title="清剿巢穴",desc="清剿 %s 的%s"%[g.CAPS[int(d.job)] if int(d.job)>=0 and int(d.job)<s.cities.size() else "荒野","深渊传送门" if d.get("abyss",false) else "魔物巢穴"],target=d.uid,need=1,progress=0,gold=randi_range(70,110),crystals=randi_range(4,7),nation=nat,pos=d.p}
  "hunt":
   var bear=null
   var mach=null
   for u in s.units:
    if u.hp>0 and u.has("species") and not u.get("asleep",false):
     if u.species=="bear" and bear==null:bear=u
     elif u.species=="machine" and mach==null:mach=u
   var pick_sp=""
   if mach!=null and (bear==null or randf()<0.5):pick_sp="machine"
   elif bear!=null:pick_sp="bear"
   if pick_sp=="":return {}
   var tgt=bear if pick_sp=="bear" else mach
   var near=g.closest(tgt.p,s.cities)
   var need=1 if pick_sp=="machine" else 2
   var nm="耕地机" if pick_sp=="machine" else "棕熊"
   return {kind="hunt",title="讨伐目标",desc="击败野外 %s ×%d（%d/%d）"%[nm,need,0,need],species=pick_sp,need=need,progress=0,gold=randi_range(65,105),crystals=randi_range(4,7),nation=near.f if near!=null and near.f<7 else 0,pos=tgt.p}
  "escort":
   var cart=null
   for u in s.units:
    if u.kind=="cart" and u.f==s.who and u.hp>0 and not u.back and int(u.target)>=0 and int(u.target)<7:
     cart=u; break
   if cart==null:return {}
   return {kind="escort",title="护送商队",desc="护送商队抵达 %s"%g.NAMES[int(cart.target)],target=cart.uid,need=1,progress=0,gold=randi_range(80,120),crystals=randi_range(5,8),nation=int(cart.target),pos=cart.p}
  "ruin":
   var ruins=[]
   for z in s.spots:
    if z.kind=="ruin" and not z.seen:ruins.append(z)
   if ruins.is_empty():return {}
   var z=ruins[randi()%ruins.size()]
   return {kind="ruin",title="古龙遗迹勘探",desc="发现 %s 的古龙遗迹"%g.NAMES[int(z.i)],target=-1,need=1,progress=0,gold=randi_range(75,115),crystals=randi_range(5,8),nation=int(z.i),pos=z.p}
  "react":
   return {kind="react",title="元素共鸣",desc="触发 8 次元素反应",ref=int(s.reactions),need=8,progress=0,gold=randi_range(60,90),crystals=randi_range(3,6),nation=s.who if s.who<7 else 0,pos=g.player.p}
 return {}

func _complete(slot):
 if str(slot.get("state",""))!="active":return
 var s=g.s
 slot.state="done_wait"
 slot.ready_at=s.t+2.0*DAY
 slot.done_at=s.t
 var gold=int(slot.get("gold",80))
 var cr=int(slot.get("crystals",4))
 var nat=int(slot.get("nation",-1))
 g.me.r[0]+=gold
 s.crystals+=cr
 if nat>=0 and nat<7 and nat!=s.who:g.change_bond(nat,s.who,8)
 s.bounty_done=int(s.get("bounty_done",0))+1
 g.progression.add_starlight(30.0,"冒险悬赏")
 g.progression.try_relic_drop(0.25,"悬赏完成")
 g.note("悬赏完成 · %s（+%d 金 · %d 结晶%s）"%[str(slot.get("title","")),gold,cr,(" · "+g.NAMES[nat]+"好感 +8") if nat>=0 and nat<7 and nat!=s.who else ""],true,true,bounty_pos(slot))
 g.hint("冒险悬赏完成：+%d 金 · +%d 结晶"%[gold,cr])

func _daily_bounties():
 var s=g.s
 if typeof(s.get("bounties"))!=TYPE_ARRAY or s.bounties.size()!=BOUNTY_SLOTS:
  s.bounties=[]
  for i in BOUNTY_SLOTS:s.bounties.append({})
  for i in BOUNTY_SLOTS:_new_bounty(s.bounties[i])
  return
 for i in BOUNTY_SLOTS:
  var slot=s.bounties[i]
  if typeof(slot)!=TYPE_DICTIONARY or str(slot.get("state",""))=="":
   _new_bounty(slot); continue
  if str(slot.get("state",""))=="done_wait":
   if s.t>=float(slot.get("ready_at",0.0)):_new_bounty(slot)
  elif str(slot.get("state",""))=="active":
   var kind=str(slot.get("kind",""))
   if kind in ["nest","escort"]:
    var u=g.by_id.get(int(slot.get("target",-1)))
    if u==null or u.hp<=0:_new_bounty(slot)
   elif kind=="hunt":
    var found=false
    for u in s.units:
     if u.hp>0 and str(u.get("species",""))==str(slot.get("species","")) and not u.get("asleep",false):found=true;break
    if not found:_new_bounty(slot)
   elif kind=="ruin":
    var any=false
    for z in s.spots:
     if z.kind=="ruin" and not z.seen:any=true;break
    if not any:_new_bounty(slot)

func bounty_pos(slot):
 var s=g.s
 var kind=str(slot.get("kind",""))
 if kind in ["nest","escort"]:
  var u=g.by_id.get(int(slot.get("target",-1)))
  if u!=null and u.hp>0:return u.p
 elif kind=="hunt":
  var best=null; var bd=INF
  for u in s.units:
   if u.hp>0 and str(u.get("species",""))==str(slot.get("species","")) and not u.get("asleep",false):
    var d=u.p.distance_squared_to(g.player.p)
    if d<bd:bd=d;best=u
  if best!=null:return best.p
 var p=slot.get("pos",Vector2.ZERO)
 if typeof(p)==TYPE_VECTOR2:return p
 if typeof(p)==TYPE_ARRAY and p.size()>=2:return Vector2(p[0],p[1])
 return g.player.p

func bounty_progress_text(slot):
 var kind=str(slot.get("kind",""))
 var st=str(slot.get("state",""))
 if st=="done_wait":return "已完成 · %d 天后刷新"%ceili(maxf(0.0,float(slot.get("ready_at",0.0))-g.s.t)/DAY)
 match kind:
  "hunt":return "进度 %d/%d"%[int(slot.get("progress",0)),int(slot.get("need",1))]
  "react":return "进度 %d/%d"%[mini(int(slot.get("need",8)),int(g.s.reactions)-int(slot.get("ref",0))),int(slot.get("need",8))]
 return "奖励 %d 金 · %d 结晶"%[int(slot.get("gold",0)),int(slot.get("crystals",0))]

# ============================ UI 辅助 ============================
func crisis_pos(i):
 var c=_c(i)
 if c.has("sites") and typeof(c.sites)==TYPE_ARRAY and c.sites.size()>0:
  var s0=c.sites[0]
  if typeof(s0)==TYPE_ARRAY and s0.size()>=2:return Vector2(s0[0],s0[1])
 return g.s.cities[clampi(i,0,5)].p

func status_line(i):
 var s=g.s
 var c=_c(i)
 var st=int(c.state)
 var dl=days_left(i)
 match i:
  0:
   if st==1:return "北境毒风扩散 · 产粮 -15%% · 剩余 %d 天"%dl
   if st==2:return "已化解 · 东风庇佑：蒙德移速 +15% 与脱战回血"
   if st==3:return "失控 · 蒙德各城满意度 -20"
  1:
   if st==1:return "漩涡魔神 第 %d/3 波 · 城防 %d%% · 剩余 %d 天"%[int(c.wave),roundi(s.cities[1].hp/s.cities[1].maxhp*100.0),dl]
   if st==2:return "已化解 · 人治时代：群玉阁升空（商路 +20%）"
   if st==3:return "失控 · 璃月港重创，满意度骤降"
  2:
   if st==1:return ("等待你的抉择（世界局势 → 稻妻）" if s.who==2 else "眼狩令锁国 · 民怨累积 · 剩余 %d 天"%dl)
   if st==2:return "已化解 · 废除眼狩令 · 千手百眼"
   if st==4:return "坚持永恒 · 雷神伤害 +40% · 城防翻倍"
   if st==3:return "失控 · 稻妻满意度 -25"
  3:
   if st==1:return "虚空抽树 · 深渊压力 +0.18%%/日 · 剩余 %d 天"%dl
   if st==2:return "已化解 · 世界树净化：侵蚀 -22% · 证据 +1"
   if st==4:return "继续压榨虚空 · 科研 ×1.55，深渊压力持续"
   if st==3:return "失控 · 禁忌知识反噬"
  4:
   if st==1:return "胎海涨潮 · 剩余 %d 天"%dl
   if st==2:return "已化解 · 倾国治水，水神之心保住"
   if st==4:return "已化解 · 粉碎水神神座，归还古龙大权"
   if st==3:return "失控 · 非首都城镇人口减半"
  5:
   if st==1:return "第 %d 波深渊潮 · 剩余 %d 天"%[int(c.wave),dl]
   if st==2:return "第 %d 波已击退（累计 %d 波）"%[int(c.wave),int(c.get("wins",0))]
   if st==3:return "上波失控 · 圣火城满意度 -15"
   return "夜神之国平静 · 古名每 10 日授予纳塔精锐"
 return ""

func effect_lines(i):
 var s=g.s
 var c=_c(i)
 var st=int(c.state)
 match i:
  0:
   return ["清剿北境巢穴，或在巢穴旁/世界局势交付 15 结晶净化。","化解：蒙德全军移速 +15%、脱战回血；救援者温迪好感 +35 并解锁风神锚点。","超时：蒙德各城满意度 -20。"]
  1:
   return ["三波精锐魔物自海面扑向璃月港，城防保持 50% 以上即可守住。","化解：全图商路收益 +20%，终局每 25 秒群玉阁岩枪支援。","城防跌破 50% 或首都被攻陷：璃月重创。"]
  2:
   return ["稻妻玩家开局抉择：废除眼狩令（觉醒 ×2、千手百眼）或坚持永恒（雷神 +40%、城防翻倍）。","他国玩家：清剿踏鞴砂炉心巢穴，或与其结盟/联合以外交施压迫使废除锁国。","AI 眼狩令期间：拒绝通商、雷神伤害 +30%、满意度每日 -1。"]
  3:
   return ["清理须弥深渊传送门，或世界论文 ≥40 后可关闭虚空。","化解：深渊侵蚀 -22%、重启证据 +1、深渊压力消除。","超时：禁忌知识反噬，须弥人口流失、满意度 -25、深渊侵蚀 +6。"]
  4:
   return ["十日内三选一：投入 280 金 + 35 结晶治水（保住水神之心）。","或「粉碎水神神座 · 归还古龙大权」：水之心直接归还（跳过论文门槛），终局获 2 支潮汐龙裔亲卫。","超时：枫丹非首都城镇人口减半、国力暴跌。"]
  5:
   return ["第 1–3 幕循环刷新深渊潮，每 10 日纳塔最高等级 2 队获赐古名（攻 +20%、阵亡 15 秒后于圣火城半血还魂）。","主角/部队协助击退深渊潮（或出资派遣援军）触发「无人独自战斗」：七国好感 +10、结晶奖励翻倍。"]
 if st==0:return ["时机成熟后自动触发。"]
 return []

func mediate_sumeru():
 var s=g.s
 var c=_c(3)
 if int(c.state)!=1:return false
 if not (int(s.papers)>=40 or shrine_abyss_cleared()):
  g.hint("尚未满足：清理须弥深渊传送门 或 世界论文≥40"); return false
 resolve(3,2,"斡旋关闭虚空 · 净化世界树",s.who if s.who!=3 else -1)
 return true

func press_inazuma():
 var s=g.s
 var c=_c(2)
 if int(c.state)!=1:return false
 if s.who==2:
  g.hint("请先做出眼狩令抉择"); return false
 if not (g.friend(2,s.who) or bool(s.n[2].ally)):
  g.hint("需先与稻妻结盟或邀请其加入文明联合，方可外交施压"); return false
 resolve(2,2,"外交施压成功 · 废除眼狩令",s.who)
 return true

# 供 HUD 定位/测试使用
func chain_for_test():pass
