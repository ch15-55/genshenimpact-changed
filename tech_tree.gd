extends RefCounted
# 全局科技树：4 条分支 × 3 阶层共 12 个节点（含跨分支双前置 ele_3 ← ele_2 + ind_2）。
# 数据、前置校验、研究推进与数值加成统一在此管理；界面绘制在 screens_layer.gd，输入路由在 main.gd。
# 国家状态字段：a.tech_done（已研节点 id 数组）、a.research_id（在研节点 id，空为无）、a.tech_clock（在研剩余秒）。
# 旧存档兼容：保留 a.tech 作为 [农,工,军,行,元] 等级镜像；旧档 tech[0..4]/research/clock 自动换算迁移。

const BRANCH=["农耕与民生","工业与筑城","军事与武备","元素与奥秘"]
const BRANCH_SIGIL=[8,12,13,11]
const NODES=[
 {id="agri_1",branch=0,tier=0,name="梯田灌溉",cost=55,time=60.0,req=[],desc="农场粮食产量 +15%"},
 {id="agri_2",branch=0,tier=1,name="仓储律法",cost=85,time=90.0,req=["agri_1"],desc="全国税收 +15%、人口增长速度 +15%"},
 {id="agri_3",branch=0,tier=2,name="丰饶盛世",cost=130,time=120.0,req=["agri_2"],desc="全城人口上限 +15、粮食产量再 +15%、全城每日满意度 +1"},
 {id="ind_1",branch=1,tier=0,name="水车锯木",cost=55,time=60.0,req=[],desc="全国施工与建造速度 +20%"},
 {id="ind_2",branch=1,tier=1,name="深井冶炼",cost=90,time=90.0,req=["ind_1"],desc="木材与矿石产出 +20%、城市城防上限 +20%"},
 {id="ind_3",branch=1,tier=2,name="晶核工坊",cost=140,time=120.0,req=["ind_2"],desc="解锁在岗冶矿厂每 5 天产出 1 枚元素结晶；全国生产力 +20%"},
 {id="mil_1",branch=2,tier=0,name="精钢锻造",cost=60,time=60.0,req=[],desc="全体部队攻击 +12%"},
 {id="mil_2",branch=2,tier=1,name="军阵操典",cost=95,time=90.0,req=["mil_1"],desc="全国训练速度 +25%、部队防御 +10"},
 {id="mil_3",branch=2,tier=2,name="破阵军械",cost=145,time=120.0,req=["mil_2"],desc="全体部队伤害再 +18%、城防炮伤害 +40%"},
 {id="ele_1",branch=3,tier=0,name="元素感知",cost=60,time=60.0,req=[],desc="神之眼觉醒率提升、全员元素精通 +20"},
 {id="ele_2",branch=3,tier=1,name="地脉共鸣",cost=100,time=95.0,req=["ele_1"],desc="元素反应伤害 +15%、遗迹学者论文产出 +25%"},
 {id="ele_3",branch=3,tier=2,name="天穹解析",cost=160,time=130.0,req=["ele_2","ind_2"],desc="对天理与深渊阵营伤害 +18%、全员精通再 +40、觉醒率大幅提升"}
]
# AI 各国分支偏好：[农,工,军,元]
const AI_WEIGHT=[[3,2,2,3],[2,3,3,2],[2,2,4,2],[3,2,1,4],[2,4,2,2],[3,2,4,1],[2,3,4,1]]

var by_id={}
var g
var s:
 get:return g.s

func _init():
 for n in NODES:by_id[n.id]=n

func bind(game):
 g=game
 for f in s.n.size():ensure_nation(f)
 for c in s.cities:sync_city(c)

func node(id):
 return by_id.get(id,{})

# ---------------- 旧档迁移与字段保障 ----------------

func ensure_nation(f):
 var a=s.n[f]
 if not a.has("tech_done") or typeof(a.tech_done)!=TYPE_ARRAY:
  var old=a.get("tech",[0,0,0,0,0])
  var lv=[0,0,0,0,0]
  if typeof(old)==TYPE_ARRAY:
   for j in mini(5,old.size()):lv[j]=int(old[j])
  var done=[]
  var ids=[["agri_1","agri_2","agri_3"],["ind_1","ind_2","ind_3"],["mil_1","mil_2","mil_3"],[],["ele_1","ele_2","ele_3"]]
  # 农业 / 工业 / 军事 / 元素：旧 0~3 级直接换算为对应分支 1~3 层。
  for j in [0,1,2,4]:
   for k in mini(3,lv[j]):_add_with_reqs(done,ids[j][k])
  # 旧「行政」科技并入民生分支：1 级→仓储律法，2 级→丰饶盛世，3 级→深井冶炼。
  if lv[3]>=1:_add_with_reqs(done,"agri_2")
  if lv[3]>=2:_add_with_reqs(done,"agri_3")
  if lv[3]>=3:_add_with_reqs(done,"ind_2")
  a.tech_done=done
  # 旧在研项目：沿旧分支顺序落到下一项未研节点。
  var rid=""
  var old_research=int(a.get("research",-1))
  if old_research>=0 and old_research<5:
   for id in ids[old_research]:
    if not a.tech_done.has(id) and missing(f,id).is_empty():
     rid=id
     break
  a.research_id=rid
  a.tech_clock=clampf(float(a.get("clock",0.0)),1.0,float(by_id[rid].time)) if rid!="" else 0.0
 else:
  if not a.has("research_id") or typeof(a.research_id)!=TYPE_STRING:a.research_id=""
  if not a.has("tech_clock"):a.tech_clock=0.0
  if str(a.research_id)!="" and (not by_id.has(str(a.research_id)) or a.tech_done.has(str(a.research_id))):
   a.research_id=""
   a.tech_clock=0.0
  if str(a.research_id)=="":a.tech_clock=0.0
 # 旧国策 / 旧自动授权字段一律清理，不再生效。
 for key in ["policy","branch","progress","policy_time","levy","science","guard","research","clock"]:
  a.erase(key)
 sync_legacy(f)

func _add_with_reqs(out,id):
 if not by_id.has(id) or id in out:return
 for r in by_id[id].req:_add_with_reqs(out,r)
 out.append(id)

func close_prereqs(list):
 var out=[]
 for id in list:_add_with_reqs(out,str(id))
 return out

# 同步 a.tech 旧数组镜像：[农业, 工业, 军事, 行政, 元素]，等级 0~3。
func sync_legacy(f):
 var a=s.n[f]
 var c=[0,0,0,0,0]
 for n in NODES:
  if a.tech_done.has(n.id):
   match int(n.branch):
    0:c[0]+=1
    1:c[1]+=1
    2:c[2]+=1
    3:c[4]+=1
 c[3]=(1 if a.tech_done.has("agri_2") else 0)+(1 if a.tech_done.has("agri_3") else 0)
 a.tech=c

# 城防上限 +20%（ind_2）与人口上限 +15（agri_3）在城市层面按差额同步，兼容旧档 / 新城 / 易主。
func sync_city(c):
 if c==null:return
 var f=int(c.get("f",8))
 var want_def=0.0
 var want_cap=0.0
 if f>=0 and f<8:
  if has(f,"ind_2"):want_def=0.2*(float(c.maxhp)-float(c.get("tech_def_bonus",0.0)))
  if has(f,"agri_3"):want_cap=15.0
 var old_def=float(c.get("tech_def_bonus",0.0))
 if not is_equal_approx(want_def,old_def):
  c.maxhp=maxf(1.0,float(c.maxhp)-old_def+want_def)
  c.hp=clampf(float(c.hp)+(want_def-old_def),0.0,float(c.maxhp))
  c.tech_def_bonus=want_def
 var old_cap=float(c.get("tech_cap_bonus",0.0))
 if not is_equal_approx(want_cap,old_cap):
  c.cap=maxi(1,int(c.cap)-int(old_cap)+int(want_cap))
  c.tech_cap_bonus=want_cap

# ---------------- 查询与前置校验 ----------------

func has(f,id):
 return f>=0 and f<s.n.size() and id in s.n[f].get("tech_done",[])

func done(f):
 return s.n[f].get("tech_done",[]) if f>=0 and f<s.n.size() else []

func count(f):return done(f).size()

func missing(f,id):
 var out=[]
 if not by_id.has(id):return out
 for r in by_id[id].req:
  if not has(f,r):out.append(str(node(r).get("name",r)))
 return out

func available(f,id):
 if f<0 or f>=8 or not by_id.has(id) or has(f,id):return false
 return missing(f,id).is_empty()

func researching(f,id):
 return f>=0 and f<s.n.size() and str(s.n[f].get("research_id",""))==id

func progress(f):
 var a=s.n[f]
 var rid=str(a.get("research_id",""))
 if rid=="" or not by_id.has(rid):return 0.0
 return clampf(1.0-float(a.get("tech_clock",0.0))/maxf(0.001,float(by_id[rid].time)),0.0,1.0)

func start(f,id):
 if f<0 or f>=8 or not by_id.has(id):return false
 var a=s.n[f]
 var me=f==s.who
 if has(f,id):
  if me:g.hint("该项科技已完成")
  return false
 if str(a.get("research_id",""))!="":
  if me:g.hint("已有在研科技，请先完成当前节点")
  return false
 var miss=missing(f,id)
 if not miss.is_empty():
  if me:g.hint("缺少前置科技："+"、".join(miss))
  return false
 var n=by_id[id]
 if not g.pay(f,[int(n.cost)]):return false
 a.research_id=id
 a.tech_clock=float(n.time)
 if me:
  g.hint("开始研究 · "+str(n.name))
  g.wild.teach("research")
 return true

# ---------------- 全国科研汇总推进 ----------------

# 单座城市每秒贡献：基础 0.55，研究所每级 +0.25；总督（博学）、须弥、学界里程碑、危机、奇观与时间执政共同修正。
func city_rate(c):
 var f=int(c.get("f",8))
 if f>=8 or f<0:return 0.0
 var a=s.n[f]
 if int(a.get("arrears",0))>=5:return 0.0
 var trait_mult=1.0
 if g.court.trait_at(c)=="scholar":trait_mult*=1.0+0.2*g.court.trait_power(c)
 var r=(0.55+0.25*float(int(c.build[7])))*trait_mult
 if f==3:r*=1.55
 if f==s.who and f==3 and g.domestic():r*=1.4
 if not g.alive(0):r*=0.65
 r*=(1.0+0.08*float(int(s.get("paper_tier",0))))
 r*=g.crises.research_mult(f)
 r*=g.progression.wonder_research_mult(f)
 return r

# 全国总科研速度 = 所有己方城市与研究所贡献之和。
func rate(f):
 if f<0 or f>=8:return 0.0
 var total=0.0
 for c in g.homes(f):total+=city_rate(c)
 return total

func advance(f,c):
 var a=s.n[f]
 var rid=str(a.get("research_id",""))
 if rid=="" or not by_id.has(rid):return
 var amount=city_rate(c)
 if amount<=0.0:return
 a.tech_clock=float(a.get("tech_clock",0.0))-amount
 if a.tech_clock<=0.0:finish(f)

func finish(f):
 var a=s.n[f]
 var id=str(a.get("research_id",""))
 if not by_id.has(id):
  a.research_id=""
  a.tech_clock=0.0
  return
 if not a.tech_done.has(id):a.tech_done.append(id)
 a.research_id=""
 a.tech_clock=0.0
 sync_legacy(f)
 if id in ["ind_2","agri_3"]:
  for c in g.homes(f):sync_city(c)
 if f==s.who:g.note("科技研究完成 · "+str(by_id[id].name))

# ---------------- 12 项效果查询 ----------------

func food_mult(f):return 1.0+(0.15 if has(f,"agri_1") else 0.0)+(0.15 if has(f,"agri_3") else 0.0)
func growth_mult(f):return 1.15 if has(f,"agri_2") else 1.0
func tax_mult(f):return 1.15 if has(f,"agri_2") else 1.0
func mood_day(f):return 1.0 if has(f,"agri_3") else 0.0
func build_speed(f):return 1.2 if has(f,"ind_1") else 1.0
func resource_mult(f):return 1.2 if has(f,"ind_2") else 1.0
func crystal_unlocked(f):return has(f,"ind_3")
func productivity_mult(f):return 1.2 if has(f,"ind_3") else 1.0
func atk_mult(f):return 1.12 if has(f,"mil_1") else 1.0
func train_speed_mult(f):return 1.25 if has(f,"mil_2") else 1.0
func defense_bonus(f):return 10.0 if has(f,"mil_2") else 0.0
func damage_mult(f):return 1.18 if has(f,"mil_3") else 1.0
func tower_mult(f):return 1.4 if has(f,"mil_3") else 1.0
func awaken_bonus(f):return (0.014 if has(f,"ele_1") else 0.0)+(0.028 if has(f,"ele_3") else 0.0)
func resident_awaken_bonus(f):return (0.001 if has(f,"ele_1") else 0.0)+(0.002 if has(f,"ele_3") else 0.0)
func mastery_bonus(f):return (20.0 if has(f,"ele_1") else 0.0)+(40.0 if has(f,"ele_3") else 0.0)
func reaction_mult(f):return 1.15 if has(f,"ele_2") else 1.0
func paper_mult(f):return 1.25 if has(f,"ele_2") else 1.0
func celestia_mult(f):return 1.18 if has(f,"ele_3") else 1.0

func branch_level(f,b):
 var n=0
 for nd in NODES:
  if int(nd.branch)==b and has(f,nd.id):n+=1
 return n

func military_level(f):return branch_level(f,2)

# ---------------- AI 自动研发 ----------------

func ai_score(f,nd):
 var bi=int(nd.branch)
 var w=float(AI_WEIGHT[clampi(f,0,6)][bi])
 var era=int(s.get("era",0))
 if era>=3 and bi==2:w+=2.0
 if era>=2 and bi==0:w+=1.0
 return w*10.0-float(nd.tier)*3.0-float(nd.cost)*0.02

func ai_research(f):
 if f<0 or f>=7:return false
 var a=s.n[f]
 if str(a.get("research_id",""))!="":return false
 if int(a.get("arrears",0))>0:return false
 if float(a.r[1])<60.0:return false
 var reserve=30.0
 for c in g.homes(f):
  if int(c.get("policy",0))==5:
   reserve=120.0
   break
 var best=null
 var best_score=-INF
 for nd in NODES:
  if not available(f,nd.id):continue
  if float(a.r[0])<reserve+float(nd.cost):continue
  var sc=ai_score(f,nd)
  if sc>best_score:
   best_score=sc
   best=nd
 if best==null:return false
 return start(f,best.id)
