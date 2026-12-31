extends RefCounted
# progression.gd —— v1.0-rc2 成长与探索扩展
# 承载：无限体力 / 元素战意（战意槽 + R 天命共鸣全军总攻）、双元素/四色编队共鸣、
#       6 套圣遗物与主角 1–6 命之座（星辉）、大世界地脉之花（藏金/启示）、
#       八势力首都奇观与终局配乐相关状态。
# 由 simulation.gd 持有：var progression=preload("res://progression.gd").new()
# 所有新状态都放在 s 字典里，旧档通过 bind()->ensure() 自动补齐，读取统一走 .get()。

const RELICS=[
 {id=0,name="翠绿之影",elem=0,tag="风",desc="触发扩散后，使目标 8 秒内受到的元素伤害 +25%。"},
 {id=1,name="悠古的磐岩",elem=1,tag="岩",desc="获得护盾或触发结晶后，周围 220px 友军元素伤害 +20%（10 秒）。"},
 {id=2,name="炽烈的炎之魔女",elem=5,tag="火",desc="蒸发 / 熔化 / 超载伤害 +30%。"},
 {id=3,name="如雷的盛怒",elem=2,tag="雷",desc="感电 / 超载 / 激化 / 超导额外缩减主角 E 冷却 1.0 秒（2 秒冷却）。"},
 {id=4,name="冰风迷途的勇士",elem=6,tag="冰",desc="对冻结或附冰的敌人，普攻与技能伤害 ×1.45。"},
 {id=5,name="深林的记忆",elem=3,tag="草",desc="草元素伤害与绽放 / 激化 / 燃烧无视目标 25% 防御。"}
]
const RELIC_COST=25
const CONSTELLATION_NEED=[100.0,260.0,480.0,760.0,1100.0,1500.0]
const CONSTELLATION_NAMES=["星辉初现","闪避余韵","战技精通","护盾星环","爆发精通","众星拱月"]
const CONSTELLATION_DESC=[
 "C1 · 普攻攻击范围 +20%，命中额外 +2 战意。",
 "C2 · 元素闪避后 3 秒内，下一次普攻必附带本国元素并增伤 +35%。",
 "C3 · E 技能伤害 / 护盾 / 治疗效能 +25%。",
 "C4 · 释放 E 技能时，自身获得 90 点护盾（8 秒）。",
 "C5 · Q 技能伤害 / 治疗效能 +30%。",
 "C6 · 击败敌人或执政时立即返还 Q 冷却 15%，且主角 240px 内全军攻击 +12%。"
]
const WONDERS=[
 {f=0,name="摘星风塔",desc="全国友军移速 +15%；落成时所有城市满意度 +10。"},
 {f=1,name="群玉阁总部",desc="全国税收 +25%，跨国商路收益 +30%。"},
 {f=2,name="鸣神雷光炮台",desc="首都城防炮同时打击 3 个目标，并以雷元素连锁施放雷弧。"},
 {f=3,name="教令院智慧穹顶",desc="全国科研速度 +40%，遗迹学者产出 +50%。"},
 {f=4,name="发条律庭枢纽",desc="全国城市日生产力 +25%，城防自动修复速度翻倍。"},
 {f=5,name="圣火燃素祭坛",desc="全国新训士兵出场即为 Lv.3 老兵；古名巡礼周期缩短至 6 日。"},
 {f=6,name="北国冰钢兵工厂",desc="全军基础防御 +18，每座兵营额外 +3 驻军名额。"},
 {f=7,name="星界观测塔",desc="全图传送锚点冷却减半（45 秒 → 22 秒），全单位视野 +40%。"}
]
const WONDER_KIND=100
const WONDER_COST=[400,0,250,180]
const WONDER_TIME=45.0
const LEY_COUNT=4
const LEY_NAMES=["藏金之花","启示之花"]
const LEY_GOLD=160
const LEY_CRYSTALS=5
const LEY_XP=45
const LEY_STARLIGHT=60
const LEY_LIMIT=30.0
const LEY_RESPAWN=5.0*30.0
const LEY_RELIC_CHANCE=0.45
const RESONANCE_NAMES=["迅捷之风","坚定之岩","强能之雷","蔓生之草","愈疗之水","热诚之火","粉碎之冰","交织之护"]
const RESONANCE_DESC=[
 "双风：编队全员移速 +12%，技能冷却 -10%。",
 "双岩：护盾强效 +25%，持盾时伤害 +15%。",
 "双雷：元素反应使 chain_feedback 额外再减 0.3 秒 E/Q 冷却，并多充 6 点战意。",
 "双草：编队全员元素精通 +80。",
 "双水：编队全员生命上限与治疗效果 +25%。",
 "双火：编队全员攻击 +20%。",
 "双冰：对冻结或附冰敌人的伤害 +25%。",
 "四色不同：编队全员全抗性 +15%（受到的伤害 -15%）。"
]
const RESONANCE_COLORS=["7fd7c4","e2b55c","b58cff","9be06a","6ec3ff","ff8f6e","b8ecff","ffe6a8"]
const ELEM_CYCLE=[4,5,6,2,3,0,1]

var g
var rng=RandomNumberGenerator.new()

func bind(game):
 g=game
 rng.seed=20261230+int(g.s.get("soil_seed",0))
 ensure()
 _ensure_ley()
 sync_resonance()

# ============================ 旧档兼容 ============================
func ensure():
 var s=g.s
 if not s.has("relic_sets") or typeof(s.get("relic_sets"))!=TYPE_ARRAY:s.relic_sets=[]
 else:
  var clean=[]
  for v in s.relic_sets:
   var i=int(v)
   if i>=0 and i<RELICS.size() and not (i in clean):clean.append(i)
  clean.sort()
  s.relic_sets=clean
 if not s.has("active_relic"):s.active_relic=-1
 s.active_relic=int(s.get("active_relic",-1))
 if s.active_relic<0 or s.active_relic>=RELICS.size() or not (s.active_relic in s.relic_sets):s.active_relic=-1
 if not s.has("starlight"):s.starlight=0.0
 s.starlight=maxf(0.0,float(s.get("starlight",0.0)))
 s.constellation=constellation_level(float(s.starlight))
 if not s.has("wonders") or typeof(s.get("wonders"))!=TYPE_ARRAY or s.wonders.size()!=8:
  var old=s.get("wonders",[]) if typeof(s.get("wonders"))==TYPE_ARRAY else []
  var arr=[]
  for i in 8:arr.append(bool(old[i]) if i<old.size() else false)
  s.wonders=arr
 if not s.has("ley") or typeof(s.get("ley"))!=TYPE_ARRAY:s.ley=[]
 for z in s.ley:
  if typeof(z)!=TYPE_DICTIONARY:continue
  var defaults={kind=0,p=Vector2.ZERO,state="idle",guards=[],deadline=0.0,at=0.0,born=0.0}
  for k in defaults:
   if not z.has(k):z[k]=defaults[k]
 if not s.has("burst_until"):s.burst_until=0.0
 if not s.has("burst_ele"):s.burst_ele=-1
 if not s.has("resonance") or typeof(s.get("resonance"))!=TYPE_ARRAY:s.resonance=[]
 if not s.has("prog_scan"):s.prog_scan=0.0
 if not s.has("relic_thunder_cd"):s.relic_thunder_cd=0.0
 if not s.get("units",[]).is_empty():
  var h=g.player
  if not h.has("fury"):h.fury=0.0
  h.fury=clampf(float(h.get("fury",0.0)),0.0,100.0)
  if not h.has("dash_at"):h.dash_at=-99.0
  if not h.has("fury_guard"):h.fury_guard=-99.0
  h.stamina=100.0

# ============================ 命之座 · 星辉 ============================
func constellation_level(value=-1.0):
 if value<0.0:value=float(g.s.get("starlight",0.0))
 var n=0
 for need in CONSTELLATION_NEED:
  if value+0.0001>=float(need):n+=1
 return n

func constellation():
 return constellation_level()

func has_constellation(n):
 return constellation_level()>=int(n)

func constellation_progress():
 var lv=constellation_level()
 if lv>=6:return 1.0
 var lo=0.0 if lv==0 else float(CONSTELLATION_NEED[lv-1])
 var hi=float(CONSTELLATION_NEED[lv])
 return clampf((float(g.s.get("starlight",0.0))-lo)/maxf(1.0,hi-lo),0.0,1.0)

func next_constellation_need():
 var lv=constellation_level()
 return -1.0 if lv>=6 else float(CONSTELLATION_NEED[lv])

func add_starlight(amount, reason=""):
 if amount<=0.0 or g.s.get("won","")!="":return
 var s=g.s
 var old=int(s.get("constellation",constellation_level()))
 s.starlight=maxf(0.0,float(s.get("starlight",0.0))+float(amount))
 var lv=constellation_level()
 s.constellation=lv
 if lv>old:
  for i in range(old,lv):
   var msg="命之座突破 · C%d %s"%[i+1,CONSTELLATION_NAMES[i]]
   g.note(msg,true,true,g.player.p)
   g.hint(msg)
   g.chime(1)

# 命座 / 共鸣 数值辅助
func atk_range_mult():
 return 1.2 if has_constellation(1) else 1.0

func normal_fury_gain():
 return 6.0 if has_constellation(1) else 4.0

func e_mult():
 return 1.25 if has_constellation(3) else 1.0

func q_mult():
 return 1.3 if has_constellation(5) else 1.0

func on_normal_hit():
 add_fury(normal_fury_gain(), "普攻命中")

# ============================ 圣遗物 ============================
func relic_unlocked(i):
 return i>=0 and i<RELICS.size() and (int(i) in g.s.get("relic_sets",[]))

func has_relic(i):
 return int(g.s.get("active_relic",-1))==int(i) and relic_unlocked(i)

func set_active_relic(i):
 i=int(i)
 if i<0 or i>=RELICS.size() or not relic_unlocked(i):
  g.hint("尚未解锁该圣遗物套装")
  return false
 if int(g.s.get("active_relic",-1))==i:
  g.s.active_relic=-1
  g.hint("已卸下圣遗物 · "+str(RELICS[i].name))
  return true
 g.s.active_relic=i
 g.hint("已装备圣遗物 · "+str(RELICS[i].name))
 return true

func grant_relic(i, source=""):
 i=int(i)
 if i<0 or i>=RELICS.size():return false
 if not relic_unlocked(i):
  if typeof(g.s.get("relic_sets"))!=TYPE_ARRAY:g.s.relic_sets=[]
  g.s.relic_sets.append(i)
  g.s.relic_sets.sort()
  g.note("获得圣遗物套装 · %s%s"%[RELICS[i].name,("（"+source+"）") if source!="" else ""],true,true,g.player.p)
  g.hint("圣遗物套装解锁："+str(RELICS[i].name))
  g.chime(2)
  return true
 add_starlight(12.0,"圣遗物重复")
 return false

func grant_random_relic(source=""):
 var locked=[]
 for i in RELICS.size():
  if not relic_unlocked(i):locked.append(i)
 if locked.is_empty():
  add_starlight(12.0,"圣遗物重复")
  return -1
 var pick=int(locked[rng.randi_range(0,locked.size()-1)])
 grant_relic(pick,source)
 return pick

func try_relic_drop(chance, source=""):
 if rng.randf()>=chance:return -1
 return grant_random_relic(source)

func exchange_relic(i):
 i=int(i)
 if i<0 or i>=RELICS.size():return false
 if relic_unlocked(i):return set_active_relic(i)
 if int(g.s.get("crystals",0))<RELIC_COST:
  g.hint("元素结晶不足（定向兑换需 %d）"%RELIC_COST)
  return false
 g.s.crystals=int(g.s.crystals)-RELIC_COST
 grant_relic(i,"结晶工坊定向兑换")
 set_active_relic(i)
 return true

# 圣遗物战斗钩子
func fire_relic_mult(u):
 return 1.3 if (u!=null and u.uid==g.player.uid and has_relic(2)) else 1.0

func on_hero_shield():
 if not has_relic(1):return
 var h=g.player
 var s=g.s
 for w in s.units:
  if w.hp<=0:continue
  if w.uid==h.uid or (w.f==s.who and w.kind in ["army","officer"]):
   if w.p.distance_to(h.p)<=220.0:w.relic_geo_until=s.t+10.0
 h.relic_geo_until=s.t+10.0
 g.battle.effect(h.p,220,1,"波",.35)

func on_hero_swirl(v):
 if not has_relic(0):return
 v.relic_swirl_until=g.s.t+8.0

func on_hero_thunder(u):
 if not has_relic(3):return
 var s=g.s
 var h=g.player
 if u==null:return
 if not (u.uid==h.uid or (u.f==s.who and u.p.distance_to(h.p)<=220.0)):return
 if s.t<float(s.get("relic_thunder_cd",0.0)):return
 s.relic_thunder_cd=s.t+2.0
 h.ec=maxf(s.t,float(h.ec)-1.0)

func relic_ice_mult(u,v):
 if u==null or v==null:return 1.0
 var icy=v.ice>g.s.t or (int(v.get("mark",-1))==6 and float(v.get("aura_end",0.0))>g.s.t)
 if not icy:return 1.0
 var m=1.0
 if u.uid==g.player.uid and has_relic(4):m*=1.45
 return m

func on_kill_enemy(u,v):
 if u==null or v==null:return
 var s=g.s
 if u.f!=s.who:return
 var gain=2.0
 if v.kind=="boss":gain=80.0
 elif v.kind=="ruler":gain=60.0
 elif v.kind=="beast" and v.get("abyss",false):gain=6.0
 elif v.kind=="army":gain=3.0
 add_starlight(gain,"击败敌人")
 # 命之座 C6：击败敌人或执政时立即返还 Q 冷却 15%
 if has_constellation(6):
  var h=g.player
  h.qc=maxf(s.t,float(h.qc)-float(g.battle.Q_CD[s.who])*0.15)

# ============================ 元素战意（R 天命共鸣） ============================
func fury():
 return clampf(float(g.player.get("fury",0.0)),0.0,100.0)

func add_fury(n, reason=""):
 var h=g.player
 if h.hp<=0:return
 var had=fury()
 # 战意获取修正：科技（全民皆兵 / 神座共鸣 / 自由之翼 / 不灭圣火 / 天外归客）与国策 fury 相乘。
 var gain_mult=1.0
 if g.get("tech_tree")!=null:gain_mult*=g.tech_tree.fury_mult(g.s.who)
 if g.get("focus_tree")!=null:gain_mult*=g.focus_tree.mod("fury",g.s.who)
 h.fury=clampf(had+float(n)*gain_mult,0.0,100.0)
 if had<100.0 and h.fury>=99.999:
  g.hint("元素战意已满 · 按 R 释放「天命共鸣 · 全军总攻」")
  g.note("元素战意满溢 · 天命共鸣已就绪（R）",false,true,h.p)
  g.chime(1)

func burst_active():
 return g.s.t<float(g.s.get("burst_until",0.0))

func burst_left():
 return maxf(0.0,float(g.s.get("burst_until",0.0))-g.s.t)

func burst_element():
 return clampi(int(g.s.get("burst_ele",-1)),0,6)

func burst_radius():
 return 260.0

func in_aura(u):
 if u==null or not burst_active():return false
 if u.uid==g.player.uid:return true
 if u.hp<=0 or u.kind not in ["army","officer"]:return false
 return g.friend(u.f,g.s.who) and u.p.distance_to(g.player.p)<=burst_radius()

func hero_nation_element():
 if int(g.s.who)<7:return int(g.s.who)
 return int(ELEM_CYCLE[int(g.player.get("cycle",0))%ELEM_CYCLE.size()])

func start_burst():
 g.s.burst_until=g.s.t+8.0
 g.s.burst_ele=hero_nation_element()

# ============================ 编队元素共鸣 ============================
func in_team(u):
 if u==null:return false
 if u.uid==g.player.uid:return true
 if u.get("hp",0)<=0:return false
 if u.kind=="army" and bool(u.get("member",false)) and g.friend(u.f,g.s.who):return true
 if u.kind=="officer" and u.f==g.s.who and int(u.get("post",1))==0 and float(u.get("wounds",0.0))<=0.0 and bool(u.get("ready",false)):return true
 return false

func unit_element(u):
 if u==null:return -1
 if u.uid==g.player.uid:return hero_nation_element()
 if u.kind=="army":
  if int(u.get("job",0))==1 and u.gear.size()>3 and int(u.gear[3]) in [6,7,8,9]:return [5,4,6,2][int(u.gear[3])-6]
  if bool(u.get("vision",false)):
   var e=int(u.get("element",-1))
   if e>=0 and e<7:return e
   if u.f<7:return int(u.f)
  return -1
 if u.kind=="officer":
  if u.f==g.s.who:return hero_nation_element()
  return int(u.f) if u.f<7 else -1
 return -1

func resonance_dev():
 var counts=[0,0,0,0,0,0,0]
 var s=g.s
 if s.has("units"):
  for u in s.units:
   if not in_team(u):continue
   var e=unit_element(u)
   if e>=0 and e<7:counts[e]+=1
 var distinct=0
 for c in counts:
  if c>0:distinct+=1
 var pairs=[]
 for i in 7:
  if counts[i]>=2:pairs.append(i)
 pairs.sort_custom(func(a,b):return counts[a]>counts[b] or (counts[a]==counts[b] and a<b))
 var out=[]
 for i in pairs:
  if out.size()<2:out.append(i)
 if distinct>=4 and out.size()<2:out.append(7)
 return {counts=counts,distinct=distinct,pairs=pairs,active=out.slice(0,2)}

func resonance():
 return resonance_dev().active

func res_has(id):
 return int(id) in g.s.get("resonance",[])

func sync_resonance():
 var s=g.s
 if s.is_empty() or not s.has("units"):return
 var res=resonance()
 s.resonance=res
 var water=4 in res
 for u in s.units:
  var want=water and in_team(u)
  var has=bool(u.get("res_hp",false))
  if want and not has:
   var bonus=float(u.maxhp)*0.25
   u.maxhp=float(u.maxhp)+bonus
   if float(u.get("hp",0.0))>0.0:u.hp=minf(float(u.maxhp),float(u.hp)+bonus)
   u.res_hp=true
   u.res_hp_bonus=bonus
  elif not want and has:
   var bonus=float(u.get("res_hp_bonus",0.0))
   if bonus<=0.0:bonus=float(u.maxhp)*0.2
   u.maxhp=maxf(1.0,float(u.maxhp)-bonus)
   u.hp=minf(float(u.hp),float(u.maxhp))
   u.res_hp=false
   u.erase("res_hp_bonus")
  if u.get("hp",0.0)<=0.0 and not want:u.res_hp=false

func res_name(id):
 id=int(id)
 return str(RESONANCE_NAMES[id]) if id>=0 and id<RESONANCE_NAMES.size() else ""

func res_desc(id):
 id=int(id)
 return str(RESONANCE_DESC[id]) if id>=0 and id<RESONANCE_DESC.size() else ""

func res_color(id):
 id=clampi(int(id),0,RESONANCE_COLORS.size()-1)
 return Color(str(RESONANCE_COLORS[id]))

# 速度 / 攻速 / 冷却
func speed_bonus(u):
 var m=1.0
 if res_has(0) and in_team(u):m*=1.12
 if in_aura(u):m*=1.15
 if wonder_active(0) and u.f<8 and (u.f==g.s.who or g.friend(u.f,g.s.who)):m*=1.15
 return m

func attack_interval_mult(u):
 var m=0.8 if in_aura(u) else 1.0
 # 稻妻专属「天守御前刀术」（u_ina_3）：主角与精锐部队攻击速度 +25%。
 if g.get("tech_tree")!=null and u!=null and (u.kind=="hero" or u.get("elite",false)):
  m/=g.tech_tree.attack_speed_mult(u.f)
 return maxf(0.25,m)

func skill_cd_mult():
 # 技能冷却修正：双风共鸣 0.9 × 科技（神座共鸣 / 永恒雷光）× 国策 cooldown。
 var m=0.9 if res_has(0) else 1.0
 if g.get("tech_tree")!=null:m*=g.tech_tree.cooldown_mult(g.s.who)
 if g.get("focus_tree")!=null:m*=g.focus_tree.mod("cooldown",g.s.who)
 return maxf(0.35,m)

func shield_mult(u):
 return 1.25 if (res_has(1) and in_team(u)) else 1.0

func lightning_aura_bonus(u):
 if u!=null and u.kind=="army" and u.f==g.s.who and has_constellation(6) and u.p.distance_to(g.player.p)<=240.0:return 1.12
 return 1.0

func fire_res_mult(u):
 return 1.2 if (res_has(5) and in_team(u)) else 1.0

# ============================ 首都奇观 ============================
func wonder_name(i):
 return str(WONDERS[i].name) if i>=0 and i<WONDERS.size() else ""

func wonder_desc(i):
 return str(WONDERS[i].desc) if i>=0 and i<WONDERS.size() else ""

func wonder_active(i):
 var arr=g.s.get("wonders",[])
 return i>=0 and i<arr.size() and bool(arr[i])

func player_capital():
 var s=g.s
 var cs=g.homes(s.who)
 if cs.is_empty():return null
 if s.who<7:
  for c in cs:
   if c.idx==s.who:return c
  return null
 for c in cs:
  if c.idx==g.FREE_CITY:return c
 return cs[0]

func capital_of(c):
 if c==null:return false
 var cap=player_capital()
 return cap!=null and cap.idx==c.idx

func wonder_pending(c):
 if c==null:return false
 for w in c.works:
  if int(w.get("kind",-1))==WONDER_KIND:return true
 return false

func start_wonder(c):
 var s=g.s
 if c==null or c.f!=s.who or s.who>7:
  g.hint("只有己方首都才能建造专属奇观")
  return false
 if not capital_of(c):
  g.hint("专属奇观只能建在己方首都")
  return false
 if wonder_active(s.who):
  g.hint("本国首都奇观已建成")
  return false
 if wonder_pending(c):
  g.hint("首都奇观正在施工")
  return false
 if int(c.pop)<=0:
  g.hint("城市无人无法施工")
  return false
 if g.work_used(c)+1>g.capacity(c):
  g.hint("施工名额已满，等待现有工程完成")
  return false
 # 奇观费用：金融票号（agri_6）/ 天工奇观总纲（ind_7）/ 群玉阁浮空工法（u_liyue_3）与国策 build_cost 修正。
 var cost_mult=g.tech_tree.wonder_cost_mult(s.who)*g.focus.mod("build_cost",s.who)
 var cost=[]
 for v in WONDER_COST:cost.append(roundi(float(v)*cost_mult))
 if not g.pay(s.who,cost):return false
 g.reconcile(s.who)
 c.works.append({kind=WONDER_KIND,site=-1,cost=1,time=WONDER_TIME,total=WONDER_TIME,hold=false,urgent=false})
 g.sync_work(c)
 g.note("%s · 奇观「%s」开始建造（45 秒）"%[g.CAPS[c.idx],wonder_name(s.who)],true,true,c.p)
 g.hint("首都奇观「%s」开始建造"%wonder_name(s.who))
 return true

func complete_wonder(c):
 var s=g.s
 var i=int(s.who)
 if i<0 or i>=8:return
 if wonder_active(i):return
 s.wonders[i]=true
 if i==0:
  for ci in g.homes(s.who):ci.mood=minf(100.0,float(ci.mood)+10.0)
 g.note("首都奇观落成 · %s（%s）"%[wonder_name(i),wonder_desc(i)],true,true,c.p if c!=null else g.player.p)
 g.hint("奇观落成："+wonder_name(i))
 g.chime(1)
 # 尤里卡：建成任意 1 座首都奇观 → 天工奇观总纲（wonder_1）；璃月专属 → 群玉阁浮空工法（liyue_wonder_1）。
 if g.get("tech_tree")!=null:
  g.tech_tree.trigger_eureka(i,"wonder_1")
  if i==1:g.tech_tree.trigger_eureka(1,"liyue_wonder_1")

func wonder_research_mult(f):
 return 1.4 if (int(f)==int(g.s.who) and wonder_active(3)) else 1.0

func wonder_repair_mult(f):
 return 2.0 if (int(f)==int(g.s.who) and wonder_active(4)) else 1.0

func wonder_tax_mult(f):
 return 1.25 if (int(f)==int(g.s.who) and wonder_active(1)) else 1.0

func wonder_trade_mult(f):
 return 1.3 if (int(f)==int(g.s.who) and wonder_active(1)) else 1.0

func wonder_beds_bonus(c):
 if c!=null and c.f==g.s.who and wonder_active(6):return 3*int(c.build[5])
 return 0

func wonder_defense_bonus(u):
 if u!=null and u.kind=="army" and u.f==g.s.who and wonder_active(6):return 18
 return 0

func wonder_teleport_cd():
 return 22.0 if (int(g.s.who)==7 and wonder_active(7)) else 45.0

func wonder_vision_mult():
 return 1.4 if (int(g.s.who)==7 and wonder_active(7)) else 1.0

func wonder_scholar_mult():
 return 1.5 if wonder_active(3) else 1.0

func wonder_natlan_cycle():
 return 6.0 if wonder_active(5) else 10.0

# ============================ 地脉之花 ============================
func _taken_points():
 var arr=[]
 for z in g.s.get("ley",[]):
  if typeof(z)==TYPE_DICTIONARY:arr.append(z.get("p",Vector2.ZERO))
 for z in g.s.get("spots",[]):
  if typeof(z)==TYPE_DICTIONARY:arr.append(z.get("p",Vector2.ZERO))
 return arr

func _make_ley(kind, slot):
 var avoid=_taken_points()
 var p=Vector2.ZERO
 for attempt in 28:
  var origin=g.s.cities[(slot*3+kind*2+int(g.s.who)+attempt)%7].p
  p=g.wild.random_land(origin,1050.0,2600.0,480.0,avoid)
  if p!=Vector2.ZERO and p.distance_squared_to(g.player.p)>520.0*520.0:break
  p=Vector2.ZERO
 if p==Vector2.ZERO:p=g.wild.random_land(g.player.p,900.0,2600.0,300.0,avoid)
 if p==Vector2.ZERO:
  var hs=g.homes(g.s.who)
  p=(hs[0].p if not hs.is_empty() else g.player.p)+Vector2(760,0)
 return {kind=kind,p=p,state="idle",guards=[],deadline=0.0,at=0.0,born=float(g.s.t)}

func _ensure_ley():
 var s=g.s
 if typeof(s.get("ley"))!=TYPE_ARRAY:s.ley=[]
 var kept=[[],[]]
 for z in s.ley:
  if typeof(z)!=TYPE_DICTIONARY:continue
  var p=z.get("p",Vector2.ZERO)
  if typeof(p)!=TYPE_VECTOR2 or p==Vector2.ZERO:continue
  var k=clampi(int(z.get("kind",0)),0,1)
  if kept[k].size()<2:kept[k].append(z)
 s.ley=[]
 for k in [0,1]:
  for z in kept[k]:s.ley.append(z)
 for k in [0,1]:
  while kept[k].size()<2:
   s.ley.append(_make_ley(k,s.ley.size()))
   kept[k].append(s.ley.back())

func ley_name(kind):
 return str(LEY_NAMES[clampi(int(kind),0,1)])

func ley_at(i):
 var arr=g.s.get("ley",[])
 return arr[i] if i>=0 and i<arr.size() else null

func activate_ley(i):
 var s=g.s
 if i<0 or i>=s.ley.size():return false
 var z=s.ley[i]
 if typeof(z)!=TYPE_DICTIONARY:return false
 if str(z.get("state","idle"))!="idle":
  g.hint("这朵地脉之花正在沉寂")
  return false
 if g.player.hp<=0:return false
 if g.player.p.distance_to(z.p)>g.TOUCH+32.0:
  g.hint("靠近地脉之花再按 F 激活")
  return false
 z.state="active"
 z.deadline=s.t+LEY_LIMIT
 z.guards=[]
 var count=3+(1 if rng.randf()<0.55 else 0)
 for k in count:
  var ang=float(k)*TAU/float(count)+rng.randf_range(-0.3,0.3)
  var pp=(z.p+Vector2.from_angle(ang)*rng.randf_range(36.0,58.0)).clamp(Vector2(10,10),g.SIZE-Vector2(10,10))
  if g.terrain(pp) in [1,4,6]:pp=z.p
  var u=g.spawn(8,pp,"beast",k%3)
  if u==null:continue
  u.ley_guard=true
  u.ley_id=i
  var hp=150.0+20.0*float(k%3)
  u.hp=hp
  u.maxhp=hp
  u.base=0
  u.home=z.p
  u.dest=z.p
  u.order=0
  u.vision=true
  u.seen=true
  u.em=45
  u.element=[5,2,4][k%3]
  u.aggro=g.player.uid
  u.angry=s.t+10.0
  z.guards.append(u.uid)
 if z.guards.is_empty():
  z.state="idle"
  return false
 g.note("%s苏醒 · %d 只荒野守卫现身，30 秒内清剿"%[ley_name(z.kind),z.guards.size()],true,true,z.p)
 g.hint("%s：30 秒内击败全部荒野守卫"%ley_name(z.kind))
 return true

func ley_scan():
 var s=g.s
 if typeof(s.get("ley"))!=TYPE_ARRAY:return
 for i in s.ley.size():
  var z=s.ley[i]
  if typeof(z)!=TYPE_DICTIONARY:continue
  var st=str(z.get("state","idle"))
  if st=="active":
   var alive=false
   for uid in z.get("guards",[]):
    var u=g.by_id.get(int(uid))
    if u!=null and u.hp>0 and bool(u.get("ley_guard",false)):alive=true;break
   if not alive:_complete_ley(i)
   elif s.t>=float(z.get("deadline",0.0)):_timeout_ley(i)
  elif st=="cleared":
   if s.t>=float(z.get("at",0.0)):_relocate_ley(z)

func _timeout_ley(i):
 var s=g.s
 var z=s.ley[i]
 for uid in z.get("guards",[]):
  var u=g.by_id.get(int(uid))
  if u!=null and u.hp>0 and bool(u.get("ley_guard",false)):u.hp=0
 z.state="idle"
 z.guards=[]
 z.deadline=0.0
 g.note("地脉之花沉寂 · 未能在 30 秒内清剿守卫，气息散去",false,true,z.p)

func _complete_ley(i):
 var s=g.s
 var z=s.ley[i]
 var p=z.p
 z.state="cleared"
 z.guards=[]
 z.deadline=0.0
 z.at=s.t+LEY_RESPAWN
 var msg=""
 if int(z.get("kind",0))==0:
  g.me.r[0]+=LEY_GOLD
  s.crystals=int(s.get("crystals",0))+LEY_CRYSTALS
  msg="藏金之花绽放 · 金币 +%d · 元素结晶 +%d"%[LEY_GOLD,LEY_CRYSTALS]
  g.note(msg,true,true,p)
  g.hint(msg)
  try_relic_drop(LEY_RELIC_CHANCE,"藏金之花")
 else:
  var cnt=0
  for u in s.units:
   if u.kind=="army" and u.f==s.who and u.hp>0 and u.p.distance_to(g.player.p)<=260.0:
    g.wild.grant(u,LEY_XP)
    cnt+=1
  add_starlight(float(LEY_STARLIGHT),"启示之花")
  msg="启示之花绽放 · 周围 %d 支己方部队 +%d 经验 · 星辉 +%d"%[cnt,LEY_XP,LEY_STARLIGHT]
  g.note(msg,true,true,p)
  g.hint(msg)
 g.note("地脉之花将在 5 日后于他处重新绽放",false,true,p)

func _relocate_ley(z):
 var s=g.s
 var old=z.p
 z.state="idle"
 z.guards=[]
 z.deadline=0.0
 z.at=0.0
 z.born=s.t
 var avoid=[]
 for other in s.ley:
  if other!=z and typeof(other)==TYPE_DICTIONARY:avoid.append(other.get("p",Vector2.ZERO))
 for sp in s.get("spots",[]):
  if typeof(sp)==TYPE_DICTIONARY:avoid.append(sp.get("p",Vector2.ZERO))
 var p=Vector2.ZERO
 for attempt in 20:
  var origin=s.cities[(attempt+int(z.kind)*2+int(s.who))%7].p
  p=g.wild.random_land(origin,1050.0,2600.0,480.0,avoid)
  if p!=Vector2.ZERO and p.distance_squared_to(old)>900.0*900.0:break
  p=Vector2.ZERO
 if p==Vector2.ZERO:p=g.wild.random_land(g.player.p,900.0,2400.0,300.0,avoid)
 if p!=Vector2.ZERO:z.p=p

# ============================ 神明威压：被群敌围困时的神性压制 ============================
# 当主角 160px 内被至少 AWE_NEED 个敌对单位近身包围时触发：
# 受到的所有敌方伤害大幅减免、缓慢回复生命，并周期性震退并震慑周围敌人。
# 科技「神威禁军」与国策「军事与神明翼」可进一步强化减伤。
const AWE_RADIUS=165.0
const AWE_NEED=8
const AWE_CD=2.2
const AWE_PULSE_RADIUS=190.0

func awe_count():
 var h=g.player
 var n=0
 for v in g.around(h.p):
  if v.uid==h.uid or v.hp<=0:continue
  if v.kind not in ["beast","shade","army","boss"]:continue
  if not g.enemy(v.f,g.s.who):continue
  if v.p.distance_squared_to(h.p)<=AWE_RADIUS*AWE_RADIUS:n+=1
 return n

func awe_active():
 var h=g.player
 if h.hp<=0 or h.get("asleep",false):return false
 return awe_count()>=AWE_NEED

func awe_damage_mult():
 # 基础承受 22% 伤害；神威禁军 + 国策威压加成继续降低（下限 8%）。
 var cut=0.22
 var bonus=0.0
 if g.get("focus_tree")!=null:bonus+=g.focus_tree.awe_bonus(g.s.who)
 if g.get("tech_tree")!=null:bonus+=g.tech_tree.awe_bonus(g.s.who)
 cut-=minf(0.14,bonus*0.7)
 return maxf(0.08,cut)

func awe_tick(dt):
 var s=g.s
 if s.get("won","")!="":return
 var h=g.player
 if h.hp<=0:return
 var n=awe_count()
 if n<AWE_NEED:return
 s.awe_until=s.t+0.45
 s.awe_close=n
 # 神明威压下的缓慢自愈：每帧微量回血，保证被围殴时仍能稳住血线。
 if h.hp<h.maxhp:g.battle.heal(h,(2.0+h.maxhp*0.03)*dt)
 if s.t>=float(s.get("awe_shock_at",0.0)):
  s.awe_shock_at=s.t+AWE_CD
  s.awe_pulses=int(s.get("awe_pulses",0))+1
  var ele=hero_nation_element()
  g.battle.effect(h.p,AWE_PULSE_RADIUS,ele,"爆",.5)
  g.battle.label(h.p+Vector2(0,-46.0),"神明威压",ele,true)
  g.shake(2.2)
  for v in g.battle.each(h.p,AWE_PULSE_RADIUS,s.who):
   v.stun=maxf(float(v.get("stun",0.0)),1.15)
   var push=v.p-h.p
   if push.length_squared()<1.0:push=Vector2.from_angle(float(v.uid)*1.7)
   v.kick=push.normalized()*9.0
   if v.get("species",null)==null:
    v.attack_at=s.t
    v.aim=-1

# ============================ 周期驱动 ============================
func tick(dt):
 var s=g.s
 if s.get("won","")!="":return
 awe_tick(dt)
 if s.t>=float(s.get("prog_scan",0.0)):
  s.prog_scan=s.t+0.2
  ley_scan()
  sync_resonance()
 # 靠近七天神像缓慢回充战意（神像祈福本身可一次回满）
 var h=g.player
 if h.hp>0 and fury()<100.0:
  for i in 7:
   var c=s.cities[i]
   if c.f>=8 or not g.story.holder_allied(c.f):continue
   if c.p.distance_squared_to(h.p)<=72.0*72.0:
    add_fury(6.0*dt)
    break
