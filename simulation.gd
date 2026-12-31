extends Node2D

# 所有位置均使用底图像素坐标。存档只保存可序列化的模拟状态。
const NAMES = ["蒙德","璃月","稻妻","须弥","枫丹","纳塔","至冬","星旅盟","荒野","天理"]
const Frontier=preload("res://frontier_rules.gd")
const DAY=30.0
const MARCH_SPEED=80.0
var wild=preload("res://frontier91.gd").new()
var industry=preload("res://industry.gd").new()
var trade=preload("res://commerce.gd").new()
const FOLLOW_LIMIT=8
const SCHOLAR_GOLD=200
const FREE_CITY=7
const INIT_NAMES = ["蒙德城","璃月港","稻妻城","须弥城","枫丹廷","圣火城","至冬宫","星渡城"]
const POOL = [["清泉镇","风车镇","荆夫港","晨曦镇","摘星镇","蒲公英港"],["翘英庄","轻策庄","遗珑埠","明蕴镇","望舒客栈","孤云阁"],["鸣神大社","离岛","绀田村","九条阵屋","越石村","绯木村","珊瑚宫"],["化城郭","阿如村","禅那园","维摩庄","喀万驿","奥摩斯港"],["白露港","柔灯镇","苍晶镇","清泉港","沫芒镇","湖光镇"],["回声之子","花羽会","烟谜主","流泉之众","悬木人","沃陆之邦"],["新基捷城","大枢纽","贝洛沃迪港","海屑镇","彩冰镇","凝露镇"]]
var regions=preload("res://regions.gd").new()
var sight=preload("res://sight.gd").new()
var roads=preload("res://routes.gd").new()
var CAPS=INIT_NAMES.duplicate()
var towns=preload("res://settlement.gd").new()
const TOUCH=15.0
const ELE = ["风","岩","雷","草","水","火","冰","星"]
const TRAIT = ["自由商路 · 行军加速","契约金库 · 税收提高","永恒军阵 · 征训加速","智慧学府 · 研究加速","正义工坊 · 建造加速","荣火战誓 · 攻击增强","冰原远征 · 军粮耐用","无主之地 · 独行与斡旋"]
const POWER = ["风压击退","岩铠减伤","雷霆震慑","草木复苏","水疗波动","烈焰爆破","霜寒冻结","星辉冲击"]
const ERA = ["和平年代","列国纷争","灾厄前兆","最后准备","文明终焉"]
const GODS = ["时间","空间","生","死","天理"]
const BIOME = ["平原","海域","雪原","沙漠","河流","驿道","山地","密林","桥梁"]
const GOODS = ["金钱","粮食","木材","矿石"]
const BUILD = ["农场","伐木场","冶矿厂","住宅","城墙","兵营","","研究所","",""]
const KINDS=[0,1,2,3,4,5,7]
const IMPACT = ["粮食增产","木材增产","矿石增产","人口上限 +20","耐久 +1000","驻军 +5","", "加快研究"]
const TROOP = ["正规步兵","正规弓兵"]
const TAX = ["低税收","均衡税收","高税收"]
const ORDERS = ["驻守","跟随","行军","撤退","巡逻","护送","进攻"]
const PORT = ["强袭","攻城","侵蚀"]
const LEGACY_FILE = "user://epoch_v09.save"
const FILE = "user://epoch_v091.save"
const MERC_PRICE=90
var court=preload("res://court.gd").new()
var tech_tree=preload("res://tech_tree.gd").new()
# 144 节点 HOI4 国策树（focus_tree.gd）：focus 为同一实例的兼容别名，统一以 focus.mod(key, f) 读取国策修正。
var focus_tree=preload("res://focus_tree.gd").new()
var focus=focus_tree
const SIZE=Vector2(64000,40000)
const LOTS=[Vector2(-128,-76),Vector2(-188,44),Vector2(157,-82),Vector2(-86,113),Vector2(-32,-169),Vector2(112,36),Vector2(-93,23),Vector2(25,-94),Vector2(35,135),Vector2(192,89),Vector2(106,145),Vector2(-165,126),Vector2(-218,-42),Vector2(-126,-156),Vector2(80,-177),Vector2(185,-151),Vector2(218,4),Vector2(-19,207),Vector2(-99,196),Vector2(84,214)]
# 旧物品编号保留空位，避免旧档中的坐骑、箭矢与武器错位。
const BASICS=[0,1,3,4,5]
const WINDS=[11,12,14]
const ITEMS=["铁剑","铁甲","","铁靴","破界刃","星幕甲","火箭","水箭","冰箭","雷箭","战马","西风剑","西风弓","","西风甲"]
const COSTS=[38,44,0,26,90,100,45,45,45,45,75]
const SLOT=[0,1,-1,2,0,1,3,3,3,3,2,0,0,-1,1]
const EVENTS=[
 {id="harvest",title="丰收节庆",min=0,text="风调雨顺，各地粮仓充盈。是否举办全国丰收庆典，与民同乐？",opts=[["举办全国庆典（-30 金）","全国城市满意度 +8"],["简办节庆，余粮入库","粮食 +20"]]},
 {id="caravan_raid",title="商路遇劫求援",min=0,text="一支商队在官道遭劫，商会请求国库先行垫付赎金护货。",opts=[["垫付赎金（-35 金）","货队获救返库 +45 金，并提升他国好感"],["婉拒商会请求","无消耗"]]},
 {id="mine_find",title="矿脉新发现",min=0,text="勘探队在首都附近发现一条伴生矿脉，是否立即组织开采？",opts=[["全力开采（矿石 +45）","首都满意度 -3"],["稳步开采（矿石 +20）","无副作用"]]},
 {id="cold_wave",title="寒潮粮荒",min=0,text="寒潮南下，边城存粮告急。朝廷需尽快决定应对之策。",opts=[["开仓赈济（-30 粮）","全国城市满意度 +12"],["加价购粮（-40 金）","粮食 +30"]]},
 {id="ley_tide",title="地脉元素潮汐",min=0,text="地脉潮汐涌动，元素之力短暂漫溢。是汲取潮汐还是稳固地脉？",opts=[["汲取潮汐","元素结晶 +6，在研科技推进 25 秒"],["稳固地脉","金 +25，粮 +25"]]},
 {id="stele",title="古龙残碑破译",min=0,text="学者们在荒野发现一块古龙残碑，碑文记载着久远的纪年。",opts=[["组织破译（残碑）","遗迹成果 +15，世界论文 +15"],["拓印封存（矿石 +20）","无副作用"]]},
 {id="adventurer",title="流浪冒险家投奔",min=0,text="一名带着旧弓的流浪冒险家希望投奔麾下，愿以微薄军饷效力。",opts=[["招募冒险家（-45 金）","首都获得一名 Lv.2 弓兵"],["婉拒并赠粮（+15 粮）","粮食 +15"]]},
 {id="ally_aid_req",title="友邦军援请求",min=0,text="一纸求援信自友邦送来：边境吃紧，请我国伸出援手。",opts=[["慷慨援助（-30 金）","该国好感 +20"],["婉拒求援","该国好感 -8"]]},
 {id="border",title="边境摩擦调停",min=0,text="两国边民因水源起衅，请我国出面调停或置身事外。",opts=[["出面调停（-20 金）","国际威胁 -4，目标国好感 +6"],["不介入","国际威胁 +2"]]},
 {id="ultimatum",title="敌国最后通牒",min=0,text="一封措辞强硬的通牒送到案前：赔款，还是强硬回应？",opts=[["强硬回应","国际威胁 +3，全国满意度 +6"],["赔款息事（-40 金）","国际威胁 -6"]]},
 {id="abyss_seep",title="深渊异常渗透",min=2,text="天钉附近测到深渊异常渗透，魔物活动骤然频繁。",opts=[["派兵清剿（-25 金）","元素结晶 +4，国际威胁 -4"],["封锁消息","全国满意度 -8，国际威胁 +2"]]},
 {id="nail_warn",title="天钉共振预警",min=2,text="观测台预警：天钉正在共振，终局攻势或将提前到来。",opts=[["提前稳固天钉（-15 矿石）","削弱终局 Boss 首波血量 8%"],["静观其变","无消耗"]]}
]
var battle=preload("res://combat.gd").new()
var story=preload("res://story_events.gd").new()
var crises=preload("res://crises.gd").new()
var progression=preload("res://progression.gd").new()
var boss_alive=[false,false,false,false,false]
var by_id={}
var local_targets={}
var danger_bits={}
var hostile=[]
var clusters={}
var nearby_armies={}
var unit_groups={}
var observers={}
var cached_crowds={}
var adjacencies={}
var reachable={}
func bucket(p):return int(p.x/64)+int(p.y/64)*1024
func crowd(p):
 var key=bucket(p)
 if cached_crowds.has(key):return cached_crowds[key]
 var list=[]
 for d in [0,-1024,-1,1,1024,-1025,-1023,1023,1025]:
  if clusters.has(key+d):list.append_array(clusters[key+d])
 cached_crowds[key]=list
 return list
var scan_next=0.0
func sector(p):return int(p.x/256)+int(p.y/256)*256
const OFFSETS=[0,-1,1,-256,256,-257,-255,255,257]
func around(p):
 var id=sector(p)
 if adjacencies.has(id):return adjacencies[id]
 var list=[]
 for d in OFFSETS:
  if local_targets.has(id+d):list.append_array(local_targets[id+d])
 adjacencies[id]=list
 return list
func in_range(p,r):
 var arr=[]
 for u in (around(p) if r<=200 else s.units):
  if u.hp>0 and u.p.distance_squared_to(p)<=r*r:arr.append(u)
 return arr
func rebuild_scan():
 local_targets.clear()
 observers.clear()
 adjacencies.clear()
 reachable.clear()
 cached_crowds.clear()
 clusters.clear()
 nearby_armies.clear()
 unit_groups.clear()
 danger_bits.clear()
 hostile.clear()
 for a in 10:
  var bits=0
  for b in 10:
   if enemy(a,b):bits|=1<<b
  hostile.append(bits)
 by_id.clear()
 scan_next=s.t+.13
 for u in s.units:
  by_id[u.uid]=u
  if u.hp<=0 or u.get("asleep",false) or (u.kind=="officer" and (u.post<0 or u.wounds>0 or (u.ready and u.post>0))):continue
  var key=bucket(u.p)
  if not clusters.has(key):clusters[key]=[]
  clusters[key].append(u)
  var battle_cell=int(u.p.x/128)+int(u.p.y/128)*512
  if not unit_groups.has(battle_cell):unit_groups[battle_cell]={}
  var teams=unit_groups[battle_cell]
  if not teams.has(u.f):teams[u.f]=[]
  teams[u.f].append(u)
  var cell=sector(u.p)
  if not local_targets.has(cell):local_targets[cell]=[]
  local_targets[cell].append(u)
  danger_bits[cell]=danger_bits.get(cell,0)|(1<<u.f)
  if u.f==s.who:
   if not observers.has(cell):observers[cell]=[]
   observers[cell].append(u)
 for cell in local_targets:
  var flags=0
  for d in OFFSETS:flags|=danger_bits.get(cell+d,0)
  reachable[cell]=flags
func potential(p,f):
 return (reachable.get(sector(p),1023)&hostile[f])!=0
func targets_for(p:Vector2,f:int):
 var cell=int(p.x/128)+int(p.y/128)*512
 var key=cell*10+f
 if nearby_armies.has(key):return nearby_armies[key]
 var list=[]
 var bits=hostile[f]
 for d in [0,-1,1,-512,512,-513,-511,511,513,-2,2,-1024,1024,-514,-510,510,514,-1023,-1025,1023,1025,-1026,-1022,1022,1026]:
  var teams=unit_groups.get(cell+d)
  if teams==null:continue
  for team in teams:
   if (bits&(1<<team))!=0:list.append_array(teams[team])
 nearby_armies[key]=list
 return list
func init_session():
 s.merge({relations={}})
 if not s.has("seals"):s.seals=mini(3,s.spots.filter(func(z):return z.get("sealed",false)).size())
 roads.build_trade(atlas.lines+s.get("links",[]))
 sight.reset(s)
 index_decks()
 by_id.clear()
 for u in s.units:by_id[u.uid]=u
 wild.bind(self)
 # Restore shared references after binary deserialization.
 s.expedition=s.spots.filter(func(z):return z.kind=="ruin")
 battle.bind(self)
 story.bind(self)
 crises.bind(self)
 progression.bind(self)
 # 旧档兼容：主角 / 执政神仍为旧版 1000 血上限时，按当前血量比例平滑抬升至 2000 / 2200。
 battle.ensure_leaders()
 for u in s.units:battle.check_rank(u)
 industry.g=self
 towns.bind(self)
 focus_tree.bind(self)
 tech_tree.bind(self)
 court.bind(self)
 industry.bind(self)
 trade.bind(self)
 for c in s.cities:sync_work(c)
 sight.scan(self)
 rebuild_scan()
var s = {}
var atlas = {}
var mask: Image
var flash = ""
var show_for = 0.0
var fx = []
var player:
 get: return s.units[0]
var me:
 get: return s.n[s.who]

func setup():
 atlas=load("res://atlas.json").data
 mask=load("res://art/land.png").get_image()
 if mask.is_compressed(): mask.decompress()
 mask.convert(Image.FORMAT_RGBA8)
 roads.prepare(atlas,mask)
 for i in load("res://lakes.json").data:lakes[int(i)]=true
 for j in range(roads.cell(SOUTH_A).y,roads.cell(SOUTH_B).y+1):
  for i in range(-1,2):
   var v=Vector2i(roads.cell(SOUTH_A).x+i,j)
   roads.features[(v.y*1536+v.x)*4]=8

func pos(v):
 return Vector2(v[0],v[1])

const SOUTH_A=Vector2(53438,16353)
const SOUTH_B=Vector2(53438,16820)
var lakes={}
func lake(p):
 var cell=roads.cell(p)
 return lakes.has(cell.y*1536+cell.x) or (roads.at(cell)==1 and p.distance_to(Vector2(53438,15957))<1280)
func reach_at(c,p,t):
 if t==6:return -1.0
 if t==1 and not lake(p):return -1.0
 if t in [1,4]:return radius(c)*.64
 return radius(c)
var deck_cells={}
func index_decks():
 deck_cells.clear()
 for span in s.get("bridges",[]):
  for p in span:
   var v=roads.cell(p)
   if roads.at(v)==4:deck_cells[v]=true
func terrain(p):
 if absf(p.x-53425)<=60 and p.y>=SOUTH_A.y and p.y<=SOUTH_B.y:return 8
 var v=roads.cell(p)
 return 8 if not deck_cells.is_empty() and deck_cells.has(v) else roads.at(v)

# 浅水/河畔：河流地形（4）或 27px 内贴邻海域（1）。供地形×元素「潮湿」判定使用。
func shallow_water(p):
 if terrain(p)==4:return true
 for d in [Vector2(27,0),Vector2(-27,0),Vector2(0,27),Vector2(0,-27)]:
  if terrain(p+d)==1:return true
 return false

func note(msg,important=true,to_feed=true,focus_pos=Vector2.ZERO):
 var line="第%d日  %s" % [int(s.t/DAY)+1,msg]
 s.logbook.push_front(line)
 if s.logbook.size()>500:s.logbook.pop_back()
 if not to_feed:return
 s.feed.push_front(line)
 if s.feed.size()>500:s.feed.pop_back()
 s.news_id=s.get("news_id",0)+1
 if important:s.last_important=s.news_id
 if typeof(focus_pos)==TYPE_VECTOR2 and focus_pos!=Vector2.ZERO:
  if not s.has("feed_pos") or typeof(s.feed_pos)!=TYPE_DICTIONARY:s.feed_pos={}
  s.feed_pos[str(s.news_id)]=[focus_pos.x,focus_pos.y]

func hint(msg):
 flash=msg
 show_for=3.6

func start(id,limit):
 deck_cells.clear()
 CAPS.assign(INIT_NAMES)
 s={serial=0,soil_seed=randi(),who=id,limit=limit,t=0.0,era=0,n=[],cities=[],units=[],spots=[],wars=[],first_hits={},friends=[],logbook=[],evidence=0,won="",offer=false,route=0,threat=0,meeting=0.0,waves=0,bosses=0,final_time=-1.0,kills=0,loss=0,fights=0,profit=0.0,owned=false,uid=0,relic=0,refuge=0,peace=0.0,fields=[],shots=[],dots=[],reactions=0,results=0,bag=[0,0,0,0,0,0,0,0,0,0,0],crystals=0,papers=0,built=0,nests=0,diplo=0,paper_tier=0,taught_founded=false,taught_scholar=false,seals=0,formation=0,event_cd=7*DAY,event="",event_target=-1,tele_cd=0.0,pop_peak=0,bosses_killed=0,codex_recorded=false}
 battle.bind(self)
 by_id.clear()
 fx.clear()
 for i in 9:
  s.n.append({r=[360.0,90.0,160.0,100.0],demand=6.0,cover=75.0,ore_progress=0.0,founded=0,tax=1,tech=[0,0,0,0,0],tech_done=[],research_id="",tech_clock=0.0,eureka_done=[],focus_done=[],focus_current="",focus_clock=0.0,focus_mods={},auto=i!=id,credit=[0,0,0,0,0],ally=i==id,helped=false,ai=4+i,truce=0.0,trade=false})
 # 降临者开荒补给：支付 80 金 30 粮接管、55 金启动首项科研后仍够建首座建筑。
 if id==7: me.r=[200.0,80.0,100.0,30.0]
 var loc=atlas.capital+[atlas.free]+atlas.towns
 for j in loc.size():
  var f=8 if j==FREE_CITY else (j if j<7 else int((j-8)/2))
  var capital=j<7
  var hp=2500 if capital else 1000
  s.cities.append({idx=j,f=f,p=pos(loc[j]),pop=30 if capital else 20,cap=50 if capital else 30,mood=78.0,hp=float(hp),maxhp=float(hp),build=[1,1,1,0,0,1,0,0,0,0],stock=[180.0,40.0,80.0,50.0] if capital else [90.0,25.0,40.0,25.0],militia=0,task=-1,clock=0.0,workers=[12,6,6] if capital else [8,4,4],waiting=0.0,birth=0.0,prior=0,fire=0.0,occupied=0.0})
  if j>=8:s.cities.back().title=POOL[f][(j-8)%2]
 spawn(id,s.cities[id if id<7 else FREE_CITY].p+Vector2(0,11),"hero")
 for f in 7:
  if f==id:continue
  var ruler=spawn(f,s.cities[f].p+Vector2(-40,30),"ruler")
  ruler.vision=true
  ruler.base=f
  ruler.life=12+f*4
  ruler.em=100
 for j in loc.size():
  if j==FREE_CITY:continue
  var c=s.cities[j]
  for k in (2 if j<7 else 1):
   var u=spawn(c.f,c.p+Vector2.from_angle(k*1.28+.64)*(78 if k%2 else 146),"army",k%2)
   u.base=j
 s.feed=[]
 s.decisions=[]
 s.expedition=[]
 for k in ["nail","box"]:
  for j in atlas[k].size():
   s.spots.append({kind=k,p=pos(atlas[k][j]),i=j,done=false,sealed=false,seen=true})
 wildlands()
 note("天理将在 %d 日后苏醒。派学者调查遗迹，收集重启证据。" % int(limit/DAY),false)
 show_for=0.0
 init_session()

func boss_hp(job):
 # 终局 Boss 基础血量随执政序号递增，并按局时档位（50/100/200/500 天）与玩家军力适度缩放。
 var base=(2400.0+job*400.0) if job<4 else 8000.0
 var days=s.limit/DAY
 var tier=1.0
 if days>=500:tier=1.35
 elif days>=200:tier=1.2
 elif days>=100:tier=1.1
 var military=1.0+minf(0.30,0.015*troops(s.who).size())
 return roundf(base*tier*military*crises.diff_boss_hp_mul())
func spawn(f,p,kind,job=0):
 if kind=="army" and job not in [0,1]:return null
 p=roads.valid(p)
 var hero=kind=="hero"
 # 领导者无双强化：主角初始生命上限 2000、七国执政神 2200（旧档 1000 血由 battle.ensure_leaders() 按比例抬升）。
 var hp=([180,125][job] if kind=="army" else {"hero":2000,"ruler":2200,"settler":360,"scholar":95,"spirit":133,"den":320,"beast":138,"envoy":80,"cart":105,"shade":190,"boss":760,"folk":50,"civilian":50}.get(kind,90))
 if kind=="boss":
  hp=boss_hp(job)
  if job<4 and int(s.get("seal_bonus",0))>0:hp=ceilf(hp*maxf(0.6,1.0-0.08*int(s.get("seal_bonus",0))))
 s.uid+=1
 var u={manual=false,uid=s.uid,f=f,p=p,home=p,dest=p,kind=kind,job=job,hp=float(hp),maxhp=float(hp),order=0,cd=0.0,morale=100.0,food=75.0,xp=0,vision=hero,tag="",stun=0.0,skill=0.0,stamina=100.0,mark=-1,wet=0.0,escort=-1,mission="",target=-1,back=false,price=0,goods=1,walk=false}
 battle.init(u)
 u.member=false
 u.lock_uid=-1
 u.lock_city=-1
 u.bias=Vector2.ZERO
 u.step_at=s.t+(u.uid%6)*.05
 u.scan=s.t+(u.uid%5)*.05
 u.last_p=p
 u.moved_at=s.t
 u.motion_dt=.05
 u.element=-1
 u.last_raid=-100.0
 u.base=-1
 u.roll=s.t+randf_range(12,22)
 u.born=s.t
 u.fortune=0.0
 u.chance=0.0
 u.returning=false
 by_id[u.uid]=u
 s.units.append(u)
 return u

func homes(f):
 return s.cities.filter(func(c):return c.f==f)
func troops(f):
 return s.units.filter(func(u):return u.f==f and u.kind=="army" and u.hp>0)
func pair(a,b):return mini(a,b)*10+maxi(a,b)
func war(a,b):return pair(a,b) in s.wars
func enemy(a,b):
 if a==b:return false
 if s.route==2 and (a==s.who or b==s.who):return (b if a==s.who else a)!=9
 if ((a==s.who and b==6) or (b==s.who and a==6)) and s.t<float(s.get("fatui_hostile_until",0.0)) and not (s.who<7 and bool(s.n[6].get("ally",false))):
  return true
 if a>=8 or b>=8:return true
 return war(a,b)
func friend(a,b):
 if a==b:return true
 if a>=8 or b>=8:return false
 if a==s.who or b==s.who:return s.n[b if a==s.who else a].ally or pair(a,b) in s.friends
 return pair(a,b) in s.friends
func begin_war(a,b):
 if war(a,b) or friend(a,b) or s.peace>s.t or s.cooldown.get(pair(a,b),0)>s.t:return false
 if s.n[a].ally and s.n[b].ally:return false
 if s.who in [a,b] and (s.n[a].truce>s.t or s.n[b].truce>s.t):return false
 if s.who in [a,b]:s.first_hits.erase(b if a==s.who else a)
 s.started[pair(a,b)]=s.t
 s.wars.append(pair(a,b))
 s.fights+=1
 note(NAMES[a]+"向"+NAMES[b]+"宣战",true,s.who in [a,b])
 return true
func affinity(i):
 var v=s.n[i].credit
 return clampi(v[0]+v[1]+v[2]+v[3]+v[4]+s.get("relations",{}).get(pair(s.who,i),0)-s.threat-(55 if war(i,s.who) else 0),-100,100)
func credit(i,k,v):
 if i>=7 or i==s.who:return
 s.n[i].credit[k]=mini([20,15,25,40,30][k],s.n[i].credit[k]+v)
func closest(p,arr):
 var best=null
 var dd=INF
 for z in arr:
  var dist=p.distance_squared_to(z.p)
  if dist<dd:
   dd=dist
   best=z
 return best
func seat(i):
 var cities=homes(i)
 if i<7 and s.cities[i].f==i:return s.cities[i].p
 if cities.size()>0:return cities[0].p
 if i==s.who:return player.p
 return s.cities[i].p

func pay(f,cost):
 for j in cost.size():
  if s.n[f].r[j]<cost[j]:
   if f==s.who:hint(GOODS[j]+"不足")
   return false
 for j in cost.size():s.n[f].r[j]-=cost[j]
 return true
func expense(k,f=-1):
 var base=[]
 if k<10:base=[20,0,80 if k<4 else 100,12 if k>=4 else 0]
 elif k in [10,11]:base=[[22,14,0,70],[26,14,10,60]][k-10]
 else:return []
 # 建造费修正：预制工坊（ind_4）−12%、契约金库（nat_1）−15% 与国策 build_cost 相乘。
 if f<0:f=s.who
 var mult=tech_tree.build_cost_mult(f)*focus.mod("build_cost",f)
 if is_equal_approx(mult,1.0):return base
 var out=[]
 for v in base:out.append(roundi(float(v)*mult))
 return out
func idle(c):return c.pop-c.workers[0]-c.workers[1]-c.workers[2]
func lose(c,n):
 c.pop=maxi(0,c.pop-n)
 while idle(c)<0:
  var j=c.workers.find(c.workers.max())
  c.workers[j]-=1
func capacity(c):return mini(4,1+floori(c.pop/20.0))
func work_used(c):
 var total=0
 for w in c.works:
  if not w.hold:total+=w.cost
 return total
func pending(c,k):
 var n=0
 for w in c.works:
  if w.kind==k:n+=1
 return n
func weight(c,k):
 if k>=10 and k<17:return 0
 return 1
func schedule(c):
 var free=capacity(c)
 var training=false
 var running={}
 for w in c.works:
  w.hold=true
  if w.get("paused",false):continue
  if w.cost==0:
   w.hold=training
   training=true
  elif free>0 and (w.kind!=4 or not running.has(w.kind)):
   w.hold=false
   free-=1
   running[w.kind]=true

func sync_work(c):
 schedule(c)
 if c.works.is_empty():
  c.task=-1;c.clock=0.0;c.jobsite=-1
 else:
  var w=c.works[0]
  for item in c.works:
   if not item.hold:w=item;break
  c.task=w.kind;c.clock=industry.eta(c,w);c.jobsite=w.site
func beds(c):return (5 if c.idx<7 else 3)+5*c.build[5]+progression.wonder_beds_bonus(c)
func slots_used(c):
 var n=pending(c,10)+pending(c,11)
 # 远征、随行及外地旅人雇走的士兵也保留编制，阵亡或调防后才腾出名额。
 for u in s.units:
  if u.kind=="army" and u.base==c.idx and u.hp>0:n+=1
 return n

func hire_guard(c,escort=false):
 if c.hp<=0 or c.f==9 or (not escort and c.f!=s.who):return null
 if c.f<8 and enemy(s.who,c.f):return null
 var used=slots_used(c)
 if used>=beds(c):
  hint("驻军名额已满（含在训），增建兵营可增加 5 个名额")
  return null
 if not pay(s.who,[MERC_PRICE]):return null
 reconcile(s.who)
 # 让增援分散在市政厅前，避免叠在同一个位置或落在水上。
 var at=c.p
 for j in 16:
  var a=(used+j)*2.4
  var p=c.p+Vector2(cos(a)*76,68+sin(a)*32)
  if terrain(p) not in [1,4,6] and territory(p)==c.idx and roads.clear(c.p,p,true):
   at=p
   break
 var u=spawn(s.who,at,"army",0)
 u.base=c.idx
 u.mercenary=true
 scan_next=s.t
 hint("%s · 雇佣兵已%s，花费 %d 金，名额 %d/%d"%[CAPS[c.idx],"入队" if escort else "驻防",MERC_PRICE,used+1,beds(c)])
 return u

func facility(c,k):
 var found=c.plots.find(k)
 return plot(c,found) if found>=0 else c.p
func site_error(c,p):
 if c.f>=8 or territory((p/40).floor()*40+Vector2(20,20))!=c.idx or territory(p)!=c.idx or terrain(p) in [1,4,5,6,8]:return "请在本城领土的陆地上选址"
 if (c.p.distance_to(p)<66 or (c.idx<7 and Rect2(c.p-Vector2(122,194),Vector2(244,238)).has_point(p))):return "与市政府重叠"
 for i in c.plots.size():
  if c.plots[i]>=0 and plot(c,i).distance_to(p)<57:return "与已有建筑重叠"
 for w in c.works:
  if w.site>=0 and plot(c,w.site).distance_to(p)<57:return "与工地重叠"
 return ""
func place_building(c,k,p):
 if k not in KINDS or k==4 or c.f!=s.who:return false
 var err=site_error(c,p)
 if err!="":hint(err);return false
 var i=c.plots.size()
 c.positions.append(p)
 c.plots.append(-1)
 c.land.append(towns.soil(p))
 if queue(c,k,i):return true
 c.positions.pop_back()
 c.plots.pop_back()
 c.land.pop_back()
 return false
func queue(c,k,site=-1,automatic=false):
 var f=c.f
 if f>=8 or (k not in KINDS and k not in [10,11]):return false
 var train=k>=10 and k<17
 if k in industry.TYPES and industry.used(c)>=industry.limit(c):
  if f==s.who and not automatic:hint("功能用地已满，每增加 10 人可再建一座")
  return false
 var cost=weight(c,k)
 if automatic:
  if train and c.works.any(func(w):return w.cost==0):return false
  if not train and (c.works.any(func(w):return w.cost>0 and (w.hold or w.kind==k)) or work_used(c)+cost>capacity(c)):return false
 if train:
  if slots_used(c)>=beds(c):
   if f==s.who:hint("驻军名额已满，增建兵营可增加 5 队")
   return false
  if c.pop<2 or c.build[5]==0:
   if f==s.who:hint("需要兵营并留守至少 1 名居民")
   return false
 elif cost>capacity(c):
  if f==s.who:hint("本项需要 %d 个建筑名额，先增加人口"%cost)
  return false
 if not train and k!=4:
  if k in towns.RAW and c.build[k]+pending(c,k)>=3:
   if f==s.who:hint("每城同类生产建筑上限为 3 座")
   return false
  if site==-1:
   var choices=towns.places(c,k)
   if choices.is_empty():return false
   site=choices[0]
  elif site<0 or site>=c.plots.size() or site_error(c,plot(c,site))!="":return false
 if k<10 and c.build[k]+pending(c,k)>=5:
  if f==s.who:hint("建筑已达 5 级上限")
  return false
 if not pay(f,expense(k,f)):return false
 reconcile(f)
 var duration=industry.price(k,1 if train else c.build[k]+pending(c,k)+1)
 if train:
  lose(c,1)
  towns.sync_people(c)
 var starter=k==0 and c.build[0]==0 and pending(c,0)==0 and not c.works.any(func(t):return t.get("urgent",false))
 c.works.append({kind=k,site=site,cost=cost,time=duration,total=duration,hold=false,urgent=starter})
 if starter:c.works.push_front(c.works.pop_back())
 sync_work(c)
 if f==s.who and not automatic:hint(towns.name(k)+(" · 已付费排队" if c.works.back().hold else " · 已开工"))
 return true

func work_tick(c):
 schedule(c)
 var completed=[]
 for w in c.works:
  if w.hold:continue
  w.time-=industry.speed(c,w)
  if w.time<=.00001:completed.append(w)
 for w in completed:finish(c,w)
 sync_work(c)

func finish(c,w=null):
 if w==null:
  if c.works.is_empty():return
  w=c.works[0]
 var k=w.kind
 c.jobsite=w.site
 c.works.erase(w)
 if k==progression.WONDER_KIND:
  progression.complete_wonder(c)
  sync_work(c)
  return
 elif k>=10 and k<17:
  var u=spawn(c.f,facility(c,5)+Vector2(0,33),"army",k-10)
  u.base=c.idx
  if court.trait_at(c)=="martial":u.training_atk=int(round(10.0*court.trait_power(c)))
  industry.train(c,u)
  # 训练初阶等级：常备军制（mil_4）/ 不灭圣火（nat_5）与国策 train_level 让新兵自 Lv.2+ 起训；纳塔圣火祭坛保底 Lv.3 老兵。
  var start_lv=1+tech_tree.train_level_bonus(c.f)+int(focus.mod("train_level",c.f))
  if c.f==s.who and progression.wonder_active(5):start_lv=maxi(3,start_lv)
  if int(u.get("level",1))<start_lv:
   u.level=start_lv
   u.xp=0
  battle.check_rank(u)
  # 尤里卡统计：累计训练正规士兵（train_2 / train_3_barracks_2 / nat_train_3 / mond_westwind_2）。
  s.n[c.f].stat_trained=int(s.n[c.f].get("stat_trained",0))+1
  # 至冬专属「邪眼量产工艺」（u_sne_2）：新训士兵自带 25% 冰元素觉醒。
  var ice_chance=tech_tree.recruit_ice_awaken(c.f)
  if ice_chance>0.0 and not u.vision and randf()<ice_chance:
   u.vision=true
   u.element=6
   u.em=maxi(int(u.get("em",10)),100)
 else:
  towns.on_complete(c,k)
  if k<10:c.build[k]+=1
  if k==3:c.cap+=20
  if k==4:
   c.maxhp+=1000
   c.hp+=1000
  # 尤里卡埋点：建成 2 座农场 → farm_2（梯田灌溉）；冶矿厂 ≥2 → refinery_2（晶核工坊）；兵营 → barracks_1（军阵操典）。
  if k==0:
   var farms_total=0
   for cc in homes(c.f):farms_total+=int(cc.build[0])
   if farms_total>=2:tech_tree.trigger_eureka(c.f,"farm_2")
  elif k==2:
   var mine_total=0
   for cc in homes(c.f):mine_total+=int(cc.build[2])
   if mine_total>=2:tech_tree.trigger_eureka(c.f,"refinery_2")
  elif k==5:tech_tree.trigger_eureka(c.f,"barracks_1")
 sync_work(c)
 if c.f==s.who:
  note(CAPS[c.idx]+"完成了"+towns.name(k))
  if k<10:
   s.built=int(s.get("built",0))+1
   wild.teach("built")

# 愿望瞬间：士兵残血或正在对抗执政/深渊时，觉醒率 ×3（由 settlement.vision 调用）。
func wish_moment(u):
 if u.kind!="army" or u.vision:return false
 if u.hp<float(u.maxhp)*0.4:return true
 if s.t-float(u.get("hit_at",-99.0))<2.0 and (int(s.get("bosses",0))>0 or float(u.get("angry",0.0))>s.t):return true
 return false

func awaken(u):
 if u.vision:return
 var peril=wish_moment(u)
 u.vision=true
 u.element=randi_range(0,6) if u.kind=="army" else (u.f if u.f<7 else u.uid%7)
 u.tag=["苍羽","星砂","苍岚","远松","幽蓝","赤焰","霜弦","星野"][u.f]+str(u.uid)
 u.maxhp+=45
 u.hp+=45
 if peril:
  u.hp=u.maxhp
  battle.ward(u,80.0,14.0)
  note("【愿望瞬间】%s 在绝境中觉醒%s元素神之眼！生命回满并展开护盾"%[u.tag,ELE[u.element]],true,true)
 elif u.f==s.who:
  note(u.tag+" 觉醒了"+ELE[u.element]+"元素神之眼",false,true)

func capture(c,f):
 c.damage={}
 var old=c.f
 if old<8:
  reconcile(old)
  for j in 4:
   s.n[old].r[j]=maxf(0,s.n[old].r[j]-c.stock[j])
   if f<8:s.n[f].r[j]+=c.stock[j]
   else:c.stock[j]=0.0
 court.displace(c,old)
 court.ceasefire(old,f)
 c.policy=1 if f<8 and (f!=s.who or s.n[f].get("auto",false)) else 0
 c.record="政权更替，待重新部署"
 c.reports=[]
 if old<8:
  for guard in troops(old):
   if guard.base==c.idx:
    guard.base=-1
    guard.returning=false
 var killed=mini(8,c.pop)
 lose(c,killed)
 s.loss+=killed
 if old<8 and c.pop>0:
  towns.sync_people(c)
  var count=mini(c.pop,6 if f!=9 else maxi(6,ceili(c.pop*.4)))
  for k in count:
   var person=c.people.pop_back()
   towns.clear_job(person)
   var origin=c.p+Vector2.from_angle(k*2.4)*(18+k%5*7)
   var refugee=spawn(old,origin,"folk")
   refugee.person=person
   refugee.hp=person.hp
   refugee.base=c.idx
   refugee.rejected=[]
   refugee.depart=s.t+k*.19
   refugee.retry=s.t
   refugee.next_check=s.t+1
   redirect(refugee)
  lose(c,count)
  if old==s.who:note(CAPS[c.idx]+"失守，"+str(count)+" 名居民正在逃难")
 c.f=f
 border_dirty=true
 c.hp=c.maxhp*0.52 if f!=9 else 0.0
 c.mood=34.0
 if f==9:
  s.loss+=c.pop
  c.pop=0
  c.people.clear()
  c.build.fill(0)
  c.workers.fill(0)
  c.stock.fill(0.0)
 c.occupied=s.t+40
 c.works.clear()
 sync_work(c)
 tech_tree.sync_city(c)
 if f==s.who:
  s.owned=true
  if old<7:s.threat+=10
  if not s.get("taught_founded",false):
   s.taught_founded=true
   wild.teach("founded")
 if f==8 and not c.get("sacked",false):spawn(8,c.p+Vector2(19,2),"beast")
 if old<8 and homes(old).is_empty() and old!=s.who:s.n[old].ally=false
 note(CAPS[c.idx]+(" 沦为废墟" if f==9 else " 易主 · "+NAMES[f]),true,s.who in [old,f])
 if c.idx<7 and old<7 and old!=f:story.on_capital_captured(c,old,f)
 crises.on_captured(c,old,f)
 if old<8 and homes(old).is_empty():note(NAMES[old]+"最后一城陷落，国家灭亡")

# 城市先供养居民和所属部队，再将余粮投入可跨日累积的人口增长。
func housing_factor(room):
 return 0.0 if room<=0 else (.25 if room<5 else (.5 if room<10 else 1.0))
func threshold(pop):
 return 20.0 if pop<20 else 20.0+pop*.5
func growth_rate(c):
 return industry.growth(c)*housing_factor(c.cap-c.pop)*(.1 if c.mood<30 else (.7 if c.mood<60 else 1.0))
func harvest(c):
 var farms=c.build[0]
 if c.pop<=0 or farms==0:return 0.0
 var quality=0.0
 for j in c.plots.size():
  if c.plots[j]==0:quality+=towns.factor(0,c.land[j])
 # 一天内的轮班交接不影响日终岗位。多建农场要有人手才能发挥产能。
 var hands=mini(c.pop,c.workers[0])+c.militia
 var slots=towns.farm_slots(c)
 var base=slots*minf(1.0,float(hands)/(farms*3))+(25.0*farms+(13 if c.idx<7 else 0)-slots)*minf(1.0,float(hands)/slots)
 return wild.impairment(c,0)*industry.harvest(c)*base*quality/farms*tech_tree.food_mult(c.f)*focus_tree.food_mult(c.f)*((1.0+0.2*court.trait_power(c)) if court.trait_at(c)=="harvest" else 1.0)*story.abyss_food_mult()*crises.food_mult(c)
func army_rations(c):
 var cost=0
 var capital=seat(c.f)==c.p
 for u in troops(c.f):
  if u.base==c.idx or (capital and (u.base<0 or s.cities[u.base].f!=c.f)):cost+=3
 return cost
func invest_food(c,delta,demand):
 c.growth=growth_rate(c)
 c.invested=0.0
 c.newborn=0
 if c.pop==0 or c.growth<=0 or delta<0:return
 var extra=maxf(0,c.stock[1]-10*demand)
 var budget=minf(delta*.60+extra*.15,c.stock[1])
 # 高库存可以连续跨过多个门槛。逐人重算住宅折扣，预留下一日口粮。
 while budget>.0001 and c.newborn<3 and c.pop<c.cap:
  var rate=growth_rate(c)
  var need=threshold(c.pop)
  var cost=minf(budget,maxf(0,need-c.birth)/rate)
  c.birth+=cost*rate
  c.invested+=cost
  budget-=cost
  if c.birth+.0001<need:break
  c.birth=maxf(0,c.birth-need)
  c.pop+=1
  c.newborn+=1
 c.stock[1]=maxf(0,c.stock[1]-c.invested)
 if c.newborn:towns.sync_people(c)
func ice_home():
 for u in s.units:
  if u.kind in ["hero","ruler"] and u.f==6 and u.hp>0:
   var i=territory(u.p)
   if i>=0 and s.cities[i].f==6:return true
 return false
func famine(c,missing):
 var loss=minf(c.pop,missing)*.4+c.hunger
 var n=mini(c.pop,floori(loss+.00001))
 c.hunger=loss-n
 if n==0:return
 towns.sync_people(c)
 var dead=floori((n+1-c.odd)*.5)
 c.odd=(c.odd+n)%2
 var fleeing=n-dead
 for k in fleeing:
  var person=c.people.pop_back()
  towns.clear_job(person)
  var u=spawn(c.f,c.p+Vector2.from_angle(k*2.4)*22,"folk")
  u.merge({person=person,hp=person.hp,base=c.idx,rejected=[],depart=s.t+k*.19,retry=s.t,next_check=s.t+1},true)
  redirect(u)
 lose(c,n)
 towns.sync_people(c)
 s.loss+=dead
 if dead:note("%s 发生饥荒 · 饿死 %d 人，出逃 %d 人"%[CAPS[c.idx],dead,fleeing])
func settle_day(c,ice):
 var f=c.f
 var a=s.n[f]
 var n=c.pop
 var rev=trade.revenue(c)
 var gold=rev[0]+rev[1]+rev[2]
 var rations=army_rations(c)+trade.extras(f,c.idx)
 var demand=n+rations
 var produced=harvest(c)
 var delta=produced-demand
 # 尤里卡统计：累计收获粮食（harvest_500）。
 a.stat_harvest=float(a.get("stat_harvest",0.0))+maxf(0.0,produced)
 var balance=c.stock[1]+delta
 var previous=c.stock[1]
 c.stock[0]+=gold
 c.stock[1]=maxf(0,balance)
 a.r[0]+=gold
 if f==s.who:s.profit+=gold
 c.output[0]=delta
 c.unpaid=minf(rations,maxf(0,-balance))
 var change=[2,0,-3][a.tax]+(3 if f==6 and ice else 0)-(5 if delta<0 else 0)+tech_tree.mood_day(f)+focus_tree.mood_day(f)
 if court.trait_at(c)=="care":change+=2.0*court.trait_power(c)
 # 安抚民生：满意度恢复加速（正向变化 ×1.5 并额外 +1；负向变化也减免 +1）。
 if c.policy==6:change=change*1.5+1.0 if change>0.0 else change+1.0
 if c.occupied>s.t:change-=2
 c.mood=clampf(c.mood+change,0,100)
 invest_food(c,delta,demand)
 if balance+rations<0:famine(c,-balance-rations)
 a.r[1]=maxf(0,a.r[1]+c.stock[1]-previous)
 if c.mood<=0:capture(c,8)
func day_end():
 var totals=[]
 for f in 8:
  reconcile(f)
  totals.append(trade.ledger(f))
 var ice=ice_home()
 for c in s.cities:
  if c.f<8 and c.idx not in s.decisions:settle_day(c,ice)
 # 本地口粮不足的驻军从国库补扣，避免重复计费。无领地的军队由背包供给。
 for f in 8:
  var a=s.n[f]
  var cs=homes(f)
  var missing=0.0
  for c in cs:missing+=c.get("unpaid",0.0) if c.idx not in s.decisions else army_rations(c)+trade.extras(f,c.idx)
  a.r[1]=maxf(0,a.r[1]-(3*troops(f).size()+trade.extras(f) if cs.is_empty() else missing))
  trade.settle(f,totals[f])
  reconcile(f)
  if f!=s.who:trade.assign_ai(f)

func economy(c):
 var f=c.f
 if f>=8 or c.idx in s.decisions:return
 var a=s.n[f]
 var b=c.build
 var r=a.r
 var prev=r.duplicate()
 var home=f==s.who and domestic()
 tech_tree.sync_city(c)
 c.militia=0
 if f==5 and s.who==5:
  for u in around(c.p):
   if u.f==f and u.kind=="army" and u.order==0 and u.aim==-1 and territory(u.p)==c.idx:c.militia+=1
 if c.has("damage") and not c.damage.is_empty() and s.t-c.fire>=30:c.damage.clear()
 if not c.works.is_empty():work_tick(c)
 # 军事要塞：城防恢复 +30%（5.0 → 6.5）。
 # 城防自修：基础 5.0（要塞方针 6.5）× 奇观 × 科技（机关城垣 ind_5 / 招贤纳士 dip_3 / 律法齿轮 nat_4）× 国策 repair。
 if c.pop>0 and c.hp<c.maxhp and s.t-c.fire>=20:c.hp=minf(c.maxhp,c.hp+(6.5 if c.policy==4 else 5.0)*progression.wonder_repair_mult(c.f)*tech_tree.repair_mult(c.f)*focus.mod("repair",c.f))
 towns.balance(c,a)
 towns.shift(c)
 var civic_trait=court.trait_at(c)
 var eff=1.2 if c.mood>=90 else (1.1 if c.mood>=70 else (1.0 if c.mood>=50 else (0.85 if c.mood>=30 else (0.6 if c.mood>=10 else 0.14))))
 var industry_bonus=industry.output(c)*((1.0+0.15*court.trait_power(c)) if civic_trait=="industry" else 1.0)*tech_tree.resource_mult(f)
 if f==3 and c.workers[1]>0:eff*=1.04
 r[2]+=wild.impairment(c,1)*industry_bonus*eff*c.actual[1]*(.32/DAY)*sqrt(float(b[1]))
 r[3]+=wild.impairment(c,2)*industry_bonus*eff*c.actual[2]*(.22/DAY)*(1.3 if home and f==1 else 1.0)*tech_tree.ore_mult(f)*sqrt(float(b[2]))
 towns.refine(c,a)
 # 尤里卡统计：累计开采矿石（ore_150 / ina_ore_200）。
 if r[3]>prev[3]:a.stat_ore=float(a.get("stat_ore",0.0))+(r[3]-prev[3])
 c.output=[c.output[0],(r[2]-prev[2])*DAY,(r[3]-prev[3])*DAY]
 for j in 4:c.stock[j]=maxf(0,c.stock[j]+r[j]-prev[j])
 # 全国科技树：每座城市（含研究所）各自贡献科研速度，汇总推进当前在研节点。
 tech_tree.advance(f,c)

func price(i,g):
 return roundi(clampf(24-s.n[i].r[g]*0.034+(3 if s.n[i].trade else 0),10,30))
func send(i,what,g=1):
 if homes(i).is_empty() or i==s.who:return
 if s.units.any(func(u):return u.f==s.who and u.target==i and u.mission==what and not u.back):
  hint("已有同类使团在途中")
  return
 if war(i,s.who) and what!="议和":
  hint("交战中，只能派遣和谈信使")
  return
 if what=="购心":
  if i<0 or i>6 or story.holder(i)!=i:
   hint("对方并未持有自己的神之心（或已失落、已归还古龙）")
   return
 if what in ["交好","离间","结盟"]:
  if what=="交好" and s.n[i].get("amity_cd",0)>s.t:
   hint("交好使团尚未归国，%d 天后可再派"%ceili((s.n[i].amity_cd-s.t)/DAY))
   return
  if what=="结盟" and (friend(i,s.who) or affinity(i)<30):
   hint("已有联盟或好感不足 30")
   return
  if what=="离间" and (g==i or (g!=s.who and homes(g).is_empty())):return
  if what!="结盟" and not pay(s.who,[20 if what=="交好" else 35]):return
 if what=="赠礼" and not pay(s.who,[25]):return
 if what=="商队":
  if not homes(s.who).is_empty():trade.order(homes(s.who)[0],i,g,20,false)
  else:hint("建国后可以派遣货车")
  return
 var u=spawn(s.who,seat(s.who),"envoy")
 u.mission=what
 if what=="议和":u.war_date=s.started.get(pair(i,s.who),0)
 u.target=i
 u.dest=seat(i)
 u.goods=g
 u.price=price(i,g) if what=="商队" else (story.player_buy_price() if what=="购心" else 0)
 s.diplo=int(s.get("diplo",0))+1
 # 尤里卡统计：累计派遣使团（u_sne_3 sne_envoy_3）。
 if s.who>=0 and s.who<8:me.stat_envoy=int(me.get("stat_envoy",0))+1
 wild.teach("diplomacy")
 hint(what+"已出发，目的地为"+NAMES[i])

func deliver(u):
 var i=u.target
 var a=s.n[i]
 if u.back:
  if u.kind=="cart":
   s.n[u.f].r[0]+=u.price
   if u.f==s.who:
    s.profit+=u.price
    s.n[u.f].today+=u.price
    note("商队回城，入库 %d 金"%u.price)
  u.hp=0
  return
 if u.mission=="购心":
  story.envoy_arrive(u)
  return
 if homes(i).is_empty():
  u.hp=0
  return
 var msg=NAMES[i]+" · "
 match u.mission:
  "商队":
   if u.f!=s.who:
    if a.r[0]<u.price or i==s.who:
     s.n[u.f].r[u.goods]+=20
     u.hp=0
     return
    a.r[0]-=u.price
   a.r[u.goods]+=20
   if u.f==s.who:credit(i,1,8)
   msg+="已交货，商队返程"
  "赠礼":
   a.r[0]+=25
   change_bond(i,s.who,10)
   msg+="接受赠礼，好感升至 %d"%affinity(i)
  "示警":
   credit(i,2,(6+2*mini(s.evidence,3))*credit_mult())
   msg+="收到预警，好感度 %d"%affinity(i)
  "通商":
   a.trade=affinity(i)>=10
   msg+="同意通商" if a.trade else "拒绝通商，需好感 10"
  "联合":
   if affinity(i)>=30:
    a.ally=true
    msg+="加入文明联盟"
   else:msg+="拒绝联合，需好感 30"
  "议和":
   if war(i,s.who) and u.get("war_date",s.started.get(pair(i,s.who),0))==s.started.get(pair(i,s.who),0):
    settle_war(i,false)
    msg+="同意停火 20 天"
   else:msg+="战争已结束"
  "交好","离间","结盟":
   if war(i,s.who):msg+="战事爆发，使团未能会谈"
   elif u.mission=="离间":
    if u.goods!=s.who and homes(u.goods).is_empty():msg+="离间对象已灭亡"
    else:
     change_bond(i,u.goods,-15)
     msg+="与"+NAMES[u.goods]+"的好感 −15，现为 %d"%bond(i,u.goods)
   elif u.mission=="交好":
    credit(i,0,10)
    s.n[i].amity_cd=s.t+10*DAY
    msg+="使团抵达，好感升至 %d"%affinity(i)
   elif affinity(i)>=30 and not friend(i,s.who):
    var k=pair(i,s.who)
    s.friends.append(k)
    s.pacts[k]=s.t+30*DAY
    msg+="签订 30 天军事同盟"
   else:msg+="未签约，好感不足或已结盟"
 if u.kind=="cart" and u.f==s.who:crises.on_cart_arrived(u)
 if u.f==s.who:note(msg)
 u.dest=seat(u.f)
 u.back=true

func alive(k):
 for u in s.units:
  if u.kind=="boss" and u.job==k and u.hp>0:return true
 return false
func hit(u,v,amount):
 if u.kind=="tower":hurt(u,v,amount*100.0/(100.0+wild.defense(v)))
 else:battle.deal(u,v,amount,u.f if u.kind=="officer" and u.f<7 else -1)
# 高威胁攻击者判定（豁免「凡俗减伤」）：Boss、执政神、深渊使徒 / 侵蚀者、精锐、深渊精英与古代机械。
func leader_threat(u):
 if u==null:return false
 var kind=str(u.get("kind",""))
 if kind in ["boss","ruler","shade"]:return true
 if bool(u.get("elite",false)) or bool(u.get("abyss",false)):return true
 if str(u.get("species","")) in ["machine","dragon"]:return true
 return false
func hurt(u,v,amount,reaction_hit=false):
 if v.hp<=0:return
 if amount>0 and v.kind=="army" and authorized(u,v.f):first_strike(u,v.f)
 if not reaction_hit and terrain(v.p)==6:amount*=.78
 # 天穹解析：对天理（f=9）与深渊阵营（abyss 标记单位）伤害 +18%；并叠加科技新节点（星渊屏障 / 神座共鸣）与国策对天理增伤。
 if u.f>=0 and u.f<8 and (v.f==9 or bool(v.get("abyss",false))):amount*=tech_tree.celestia_mult(u.f)*focus.mod("celestia",u.f)
 # 神明威压：主角被 8 名以上敌人近身包围时，大幅减免所受伤害。
 if v.kind=="hero" and v.uid==player.uid and u.f!=s.who and enemy(u.f,s.who) and progression.awe_active():
  amount*=progression.awe_damage_mult()
 if not reaction_hit and v.kind=="hero" and u.f==9:amount*=maxf(.67,1.0-.04*s.evidence)
 if u.f==9 and v.f==s.who:amount*=1.0-0.07*float(int(s.get("ward",0)))
 if u.f==s.who and v.f==9 and u.kind in ["hero","army"]:amount*=1.0+0.06*float(int(s.get("paper_tier",0)))
 if u.kind=="boss":amount*=maxf(0.5,1.0-0.10*mini(3,int(s.get("seals",0))))
 if v.kind=="boss" and v.job==4 and v.hp>0:amount*=story.final_damage_mult(u,v)
 if v.get("wither",0.0)>s.t:amount*=1.2
 # 神明威压 · 凡俗减伤：主角 / 执政神受到非 Boss、非精英（普通丘丘人、野兽、普通士兵、普通城防箭等）的伤害时，
 # 最终伤害强制 ×0.30，且单次不超过自身最大生命的 2.5%（绝不会被小怪群秒或磨死）；Boss / 执政 / 深渊使徒保持正常高威胁。
 if (v.kind=="hero" or v.kind=="ruler") and amount>0.0 and not leader_threat(u):
  amount=minf(amount*0.30,float(v.maxhp)*0.025)
 if amount>0:
  v.hit_at=s.t
  v.hurt_at=s.t
  crises.on_damaged(v,u)
 wild.contact(u,v,amount)
 v.hp-=amount
 if v.kind=="civilian":
  var city=s.cities[v.base]
  for person in city.people:
   if person.id!=v.resident:continue
   person.hp=v.hp
   if v.hp<=0:
    city.people.erase(person)
    lose(city,1)
    s.loss+=1
   break
 v.morale-=amount*0.19

 # 绝境神佑：主角血量跌破 25% 且冷却就绪（45 秒）时，立即触发护盾 + 无敌帧 + 神威冲击波。
 if v.kind=="hero" and v.uid==player.uid and v.hp>0 and v.hp<float(v.maxhp)*0.25 and s.t>=float(v.get("aegis_cd",0.0)):
  battle.aegis_burst(v)
 if v.hp>0:return
 if v.kind=="officer":
  court.wound(v)
  return
 if v.kind=="army":
  s.loss+=1
  crises.on_unit_killed(v,u)
 if v.kind=="folk":s.loss+=1
 if v.kind=="cart" and v.has("passengers"):
  for person in v.passengers:
   var survivor=spawn(v.f,v.p,"folk")
   survivor.person=person
   survivor.hp=person.hp
   survivor.rejected=[]
   survivor.next_check=s.t
   survivor.depart=s.t
   survivor.retry=s.t
   redirect(survivor)
  v.passengers.clear()
 if v.kind=="ruler":note(NAMES[v.f]+"的"+ELE[v.f]+"神阵亡")
 if v.kind=="settler":
  s.loss+=32
  note(NAMES[v.f]+"拓城队遇袭覆灭",true,v.f==s.who,v.p)
 if v.kind=="den" and not v.get("cave",false):clear_nest(v,u.f)
 if v.kind=="envoy":story.fatui_killed(v,u)
 if u.kind=="hero" and s.who==7:battle.heal(u,48)
 # 击杀续命：主角击杀任意敌方单位立即回复 6% 最大生命 + 40 点元素护盾（清野怪越打越满血）。
 if u.kind=="hero" and u.uid==player.uid and enemy(u.f,v.f):battle.kill_leech(u)
 # 纳塔专属「圣火古名刻录」（u_nat_2）：击杀敌人回复 10% 生命（英雄 / 部队 / 人才通用）。
 if u.kind in ["hero","army","officer"] and u.f>=0 and u.f<8 and enemy(u.f,v.f):
  var kh=tech_tree.kill_heal_pct(u.f)
  if kh>0.0:battle.heal(u,float(u.maxhp)*kh)
 # 尤里卡统计：各势力累计击败敌方单位数（kill_10 / sne_awaken_3）。
 if u.f>=0 and u.f<8 and v.kind not in ["folk","civilian"]:s.n[u.f].stat_kills=int(s.n[u.f].get("stat_kills",0))+1
 if v.kind=="boss":
  battle.hitstop_boss()
  if u.f>=0 and u.f<8:tech_tree.trigger_eureka(u.f,"boss_1")
  if u.f==s.who:s.bosses_killed=int(s.get("bosses_killed",0))+1
  if v.job<4:
   s.boss_clear=s.t
   player.hp=minf(player.maxhp,player.hp+115)
   player.ec=s.t
   player.qc=s.t
   note(GODS[v.job]+"执政被击败 · 回复 115 生命，技能冷却重置")
  else:note("天理被击败")
 if v.kind=="army" and u.kind=="army" and float(u.get("atk_aura",0.0))>0.0 and s.t<=float(u.get("aura_expire",0.0)):
  u.morale=minf(100.0,u.morale+8.0)
 if v.get("merchant",false):
  s.loss+=1
  if v.f==s.who:note(CAPS[v.base]+"商人遇袭身亡，可在该城重新招募",true,true,v.p)
 elif v.f==s.who and v.kind in ["cart","envoy"]:note(v.mission+"途中遭到截击",true,true,v.p)
 if u.f==s.who:
  s.kills+=1
  me.r[0]+=5
  if s.t<=float(s.get("trade_aura_until",0.0)):me.r[0]+=roundi(float(s.get("trade_aura_gold",3.0)))
  if v.f>=8:
   var c=closest(v.p,s.cities)
   credit(c.f,4,10)
 if v.has("species"):crises.on_kill(v,u)
 wild.defeated(u,v)
 if u.kind=="army" and not u.vision:u.roll=minf(u.roll,s.t+1)
 if u.uid==player.uid:progression.add_fury(10.0,"击破敌军")
 progression.on_kill_enemy(u,v)

func ground_speed(t):return [1.0,.72,.78,.9,.67,1.34,.61,.8,1.34][t]
# 东西圆柱世界：把世界坐标差折算为最短有向位移（±SIZE.x / 2 内），供跨接缝寻路与移动使用。
func wrap_delta(d:Vector2) -> Vector2:
 return Vector2(fposmod(d.x+SIZE.x*0.5,SIZE.x)-SIZE.x*0.5,d.y)

func walk(u,to,dt,speed,manual=false):
 var t=terrain(u.p)
 var rate=ground_speed(t)
 # 空间执政光环：存活的「空间」执政使我方单位移速 −12%。
 if boss_alive[1] and u.f==s.who and u.kind in ["hero","army"]:rate*=.88
 if u.kind=="army" and u.f==0 and (u.get("elite",false) or crises.mondstadt_blessing()):rate*=1.15
 if u.kind in ["hero","army","officer"]:
  rate*=progression.speed_bonus(u)
  # 行军移速：科技（跨海铁甲舰队 mil_6 / 蒲公英风帆商道 u_mond_1 / 精锐速度）与国策 speed_mult。
  if u.f>=0 and u.f<8:
   rate*=tech_tree.move_speed_mult(u.f)
   var sp=float(focus.mod("speed_mult",u.f))
   if sp>0.0:rate*=1.0+sp
 if float(u.get("ration_save",0.0))>s.t:rate*=1.0
 if u.food<=0:rate*=.55
 if wild.set_bonus(u):rate*=1.30
 if u.kind in ["envoy","scholar"]:rate*=5.0
 elif u.kind=="ruler" and u.aim<0 and u.p.distance_to(to)>310:rate*=3.2
 elif u.kind in ["boss","shade","beast"] and u.aim<0 and u.dest.distance_to(u.p)>360:rate*=3.6
 if u.vision and u.kind in ["envoy","scholar","settler"]:rate*=1.2
 if u.frost_slow>s.t:rate*=.5
 elif u.slow>s.t:rate*=.42
 if u.haste>s.t:rate*=1.48
 if u.kind=="army":
  if u.gear[2]==10:rate*=1.35
 elif u.kind=="hero" and u.gear[2]==3:rate*=1.2
 # 到达判定环绕化：跨接缝目标按最短环绕位移比较
 if roads.wrap_dist(u.p,to)<0.1:
  u.walk=false
  u.erase("nav_goal")
  u.stuck=0
  u.rescue_n=0
  return
 if not manual and terrain(to)==6:
  var safe=roads.valid(to,u.p)
  if u.dest==to:u.dest=safe
  to=safe
 var goal=to
 # 航点取点：roads.next 内部按量化格缓存时间最优路径，并按环绕位移判定航点抵达
 var aim=roads.next(u,goal,manual)
 var old=u.p
 var d=roads.wrap_delta(aim-old)
 var dlen=d.length()
 var budget=dt*speed*rate
 var step=old
 if dlen<=budget:step=old+d
 elif dlen>1.0e-9:step=old+d*(budget/dlen)
 # 跨东西海缝无缝环绕：raw.x 越界不再局限于 x<=8 的窄边，任意位置越过 0 / SIZE.x 都按 fposmod 环绕，
 # 同步平移 u.last_p.x（±SIZE.x），避免 smooth() 插值横穿全图与方向判定反向。
 var raw=step
 if raw.x<0.0 or raw.x>=SIZE.x:
  if raw.x<0.0:u.last_p.x+=SIZE.x
  else:u.last_p.x-=SIZE.x
  step.x=fposmod(raw.x,SIZE.x)
 step.y=clampf(step.y,6.0,SIZE.y-6.0)
 if roads.clear_wrapped(old,step):
  u.walk=true
  u.p=step
  u.stuck=0
  u.rescue_n=0
  return
 # ---------------- 被阻挡：手动模式切向滑行后停下；自动模式切向微滑 + 局部脱困重算 ----------------
 u.erase("nav_goal")
 if manual:
  var lateral=Vector2(step.x,old.y)
  if roads.wrap_dist(old,lateral)<1.0e-4 or not roads.clear_wrapped(old,lateral):lateral=Vector2(old.x,step.y)
  if roads.wrap_dist(old,lateral)>1.0e-4 and roads.clear_wrapped(old,lateral):
   u.p=lateral
   u.last_p.x=fposmod(u.last_p.x,SIZE.x)
   u.walk=true
  else:
   u.walk=false
  u.dest=u.p
  u.stuck=0
  u.rescue_n=0
  return
 # 1) 切向微滑：X / Y 分量滑行 + 行进方向 ±45° 偏转试探，解决贴山角/贴障碍浮点擦边
 var stuck=int(u.get("stuck",0))+1
 u.stuck=stuck
 if stuck>40 or int(u.get("rescue_n",0))>8:
  # 连续多次脱困仍无法推进（目标确实被完全封闭）：安全停下，等待新目标（next() 重算会重置计数）
  u.walk=false
  u.nav=PackedVector2Array()
  u.nav_goal=goal
  return
 var dir=Vector2.ZERO
 if dlen>1.0e-9:dir=d/dlen
 var try_len=minf(dlen,budget)
 var moved=false
 var best_prog=0.0
 var slips=[Vector2(step.x,old.y),Vector2(old.x,step.y)]
 if try_len>1.0e-4:
  slips.append(old+dir.rotated(PI*0.25)*try_len)
  slips.append(old+dir.rotated(-PI*0.25)*try_len)
 for cand in slips:
  var cc=Vector2(fposmod(cand.x,SIZE.x),clampf(cand.y,6.0,SIZE.y-6.0))
  var prog=absf(roads.wrap_dx(old.x,cc.x))+absf(cc.y-old.y)
  if prog<1.0e-4 or prog<=best_prog:continue
  if roads.clear_wrapped(old,cc):
   best_prog=prog
   step=cc
   moved=true
 if moved:u.p=step
 # 2) 立即强制重算（并用局部精确格网脱困寻路从新位置重建航点；短冷却避免每帧重复 A*）
 u.nav_goal=goal
 var now=s.t
 if now-float(u.get("rescue_at",-99.0))>0.25:
  u.rescue_at=now
  u.rescue_n=int(u.get("rescue_n",0))+1
  u.nav=roads.route_rescue(u.p,goal)
  u.nav_goal=goal
 u.walk=true

func actor(u,dt,dir,run):
 if u.hp<=0 or not battle.status(u,dt):return
 match u.kind:
  "settler":towns.settle_move(u,dt)
  "officer":court.move(u,dt)
  "civilian":return
  "folk":evacuate(u,dt)
  "envoy","cart":
   if u.get("merchant",false):
    trade.trade_tick(u,dt)
    return
   if u.kind=="cart":walk(u,roads.cart_target(u),dt,trade.SPEED)
   else:
    if u.get("wait_at",false):
     u.walk=false
     return
    if u.p.distance_to(u.dest)<60:
     if u.back:u.dest=seat(u.f)
     elif not homes(u.target).is_empty():u.dest=seat(u.target)
    walk(u,u.dest,dt,146)
   if u.p.distance_to(u.dest)<2:
    if u.has("passengers"):unload(u)
    elif u.has("purchase"):trade.exchange(u)
    else:deliver(u)
  "scholar":
   if u.p.distance_squared_to(u.dest)>4:walk(u,u.dest,dt,106)
   else:u.walk=false
  "hero":
   if u.f==5 and u.active>s.t+14.64:return
   var moving=dir!=Vector2.ZERO
   # v1.0-rc2：无限体力 —— 长按 Shift 全图无限疾跑，不再消耗体力。
   # 自动寻路途中长按 Shift 同样按疾跑速度沿最优路径加速（不打断自动寻路）。
   u.stamina=100.0
   var sprint=run
   if moving:
    # 东西圆柱：玩家方向移动不再把 X 锁死在 [5, SIZE.x-5]；在最东/最西海域越过接缝时目标同步环绕。
    var nd=u.p+dir*14
    if nd.x<5.0 and u.p.x<=8.0:nd.x=fposmod(nd.x,SIZE.x)
    elif nd.x>SIZE.x-5.0 and u.p.x>=SIZE.x-8.0:nd.x=fposmod(nd.x,SIZE.x)
    else:nd.x=clampf(nd.x,5.0,SIZE.x-5.0)
    u.dest=Vector2(nd.x,clampf(nd.y,5.0,SIZE.y-5.0))
   walk(u,u.dest,dt,(120 if u.f==0 else 98)*(1.65 if sprint else 1.0),moving)
  _:battle.fight(u,dt)

func supply():
 var vitality=alive(2)
 var death=alive(3)
 for gi in 5:boss_alive[gi]=alive(gi)
 var allies=[]
 for i in 8:allies.append(s.cities.filter(func(z):return friend(z.f,i)))
 for u in s.units:
  if u.hp<=0:continue
  if u.get("aid_until",0.0)>0.0 and s.t>=u.aid_until:
   u.hp=0
   continue
  if u.f==9:
   if vitality:u.hp=minf(u.maxhp,u.hp+4.0*maxf(0.2,1.0-0.12*mini(3,int(s.get("seals",0)))))
   continue
  if u.kind not in ["hero","army","ruler"]:continue
  if u.kind=="army" and u.f==0 and u.hp<u.maxhp and s.t-float(u.get("hit_at",-99))>5.0 and (u.get("elite",false) or crises.mondstadt_blessing()):u.hp=minf(u.maxhp,u.hp+3.0)
  var c=closest(u.p,allies[u.f] if u.kind=="army" else s.cities.filter(func(z):return not enemy(z.f,u.f)))
  var near=c!=null and u.p.distance_to(c.p)<radius(c)-30
  # 领导者脱战续航：主角与七国执政神脱离战斗（3 秒内未受击）后每秒高速自然回血 +48。
  if u.kind in ["hero","ruler"] and u.hp<u.maxhp and s.t-float(u.get("hit_at",-99.0))>3.0:u.hp=minf(u.maxhp,float(u.hp)+48.0)
  if u.kind=="hero":
   u.hp=minf(u.maxhp,u.hp+((10 if near else 2) * (0.4 if death else 1.0)))
  if u.kind in ["hero","ruler"]:continue
  var a=s.n[u.f]
  u.food=maxf(0,u.food-(.34 if u.order in [2,3,6] and u.p.distance_to(u.dest)>300 else 1.0)*(1.75 if terrain(u.p)==3 else (.64 if u.f==6 else 1.0))*(0.75 if float(u.get("ration_save",0.0))>s.t else 1.0))
  if ((u.f==7 and homes(7).is_empty()) or u.escort==-2) and u.p.distance_to(player.p)<85:near=true
  if near and a.r[1]>0:
   u.food=minf(75,u.food+5)
   if a.arrears<3:u.morale=minf(maxf(100,u.morale),u.morale+6)
   if u.order==3 and not u.returning and u.hp>u.maxhp*.8:u.order=0
  elif u.food<=0:
   u.morale-=2
   u.hp-=1.25
   if u.hp<=0:s.loss+=1
  if a.arrears<3 and u.p.distance_to(player.p)<95 and u.f==s.who:u.morale=minf(maxf(100,u.morale),u.morale+2)
  if u.morale<24 and c!=null and not u.returning:
   u.lock_uid=-1
   u.lock_city=-1
   u.order=3
   u.route_points=[]
   u.dest=c.p
 for c in s.cities:
  if c.f>=8:continue
  var dmg=10.0*((1.0+0.2*court.trait_power(c)) if court.trait_at(c)=="defense" else 1.0)*tech_tree.tower_mult(c.f)
  var foes=around(c.p).filter(func(u):return u.hp>0 and u.kind not in ["folk","civilian","officer","den"] and enemy(c.f,u.f))
  # 稻妻 · 鸣神雷光炮台：首都城防炮变为 3 目标连锁雷弧并附雷。
  if progression.wonder_active(2) and progression.capital_of(c):
   var extra=[]
   for v in foes:
    if v.p.distance_to(c.p)<150.0:extra.append(v)
   extra.sort_custom(func(a,b):return a.p.distance_squared_to(c.p)<b.p.distance_squared_to(c.p))
   if not extra.is_empty():
    var src={f=c.f,p=c.p,xp=0,kind="tower",vision=false,gear=[-1,-1,-1],uid=-1,em=10,insight=0,reaction_bonus=0.0,hp=1}
    for k in mini(3,extra.size()):
     var v=extra[k]
     battle.effect(c.p,0,2,"弧",.24,v.p)
     battle.deal(src,v,dmg*1.15,2)
    continue
  var victim=closest(c.p,foes)
  if victim!=null and victim.p.distance_to(c.p)<98:
   hit({f=c.f,p=c.p,xp=0,kind="tower",vision=false,gear=[-1,-1,-1],uid=-1,em=10,insight=0,reaction_bonus=0.0,hp=1},victim,dmg)

func interact(z):
 if z.kind not in ["nail","box"] or player.p.distance_to(z.p)>TOUCH:return false
 var i=z.i
 if z.kind=="nail" and s.era==4:
  if s.route==2:
   hint("代行者不能封印天钉")
   return true
  if s.units.any(func(u):return u.f==9 and u.hp>0 and u.p.distance_to(z.p)<65):hint("请先击败附近守卫")
  elif s.evidence<2:hint("需 2 份证据，请派学者或调查天钉")
  elif pay(s.who,[0,0,0,18]):
   z.sealed=true
   z.done=true
   s.seals=mini(3,int(s.get("seals",0))+1)
   note(PORT[i]+"传送门已封印 · 天钉 %d/3，终局 Boss 伤害 -%d%%"%[s.seals,s.seals*10])
   story.add_abyss(-5.0,"封印天钉传送门")
   story.nudge_awaken(-0.03,"封印天钉")
   # 尤里卡：封印天钉或清剿深渊传送门 → 天穹解析（nail_1）；封印寒天之钉 → 天钉共振仪（seal_nail_1）。
   tech_tree.trigger_eureka(s.who,"nail_1")
   tech_tree.trigger_eureka(s.who,"seal_nail_1")
  return true
 z.done=true
 if z.kind=="box":
  wild.loot()
 else:
  s.evidence+=1
  s.relic+=1
  me.r[3]+=26
  wild.teach("evidence")
  note("证据 +1  矿石 +26  攻击与天理抗性提升")
 return true

func council():
 if s.meeting>s.t:
  hint("会议冷却中")
  return
 var voters=[]
 var yes=[]
 for j in 7:
  if homes(j).is_empty():continue
  var a=s.n[j]
  voters.append(j)
  if not war(s.who,j) and (affinity(j)>=15 or friend(s.who,j)):yes.append(j)
 if voters.size()<3:
  hint("至少需要三个独立国家参加会议")
  return
 s.meeting=s.t+35
 if yes.size()*2>voters.size():
  s.wars.clear()
  s.peace=s.t+15*DAY
  for j in yes:
   s.n[j].ally=true
  note("会议通过 · %d 国联合，停战 15 天"%yes.size())
 else:note("会议未通过 · 赞成 %d / %d"%[yes.size(),voters.size()])

func choose(k):
 s.offer=false
 s.route=k
 if k==2:
  for i in 7:
   if i!=s.who:s.n[i].ally=false
  for i in 4:
   var guard=spawn(s.who,player.p+Vector2(16*i,22),"army",i%2)
   guard.order=1
   guard.member=s.units.filter(func(z):return z.member and z.hp>0).size()<follow_limit(s.who)
   guard.assist=guard.member
   if not guard.member:guard.order=0
   guard.vision=true
   guard.element=randi_range(0,6)
  note("投向天理 · 肃清其他国家")
 elif k==3:
  s.evidence+=2
  player.maxhp-=85
  player.hp=minf(player.hp,player.maxhp)
  note("佯降窃取证据 · 生命上限 -85")
 else:
  note("拒绝天理 · 准备迎战")

func phase():
 var lim=story.awaken_limit()
 var ratio=float(s.t)/lim
 var stage=int(ratio>=.2)+int(ratio>=.5)+int(ratio>=.8)+int(ratio>=1)
 if bool(s.get("endless",false)) and not bool(s.get("endless_final",false)) and stage>3:stage=3
 if stage!=s.era:
  s.era=stage
  note("进入"+ERA[stage])
  if stage==3:s.offer=true
  if stage==4:
   s.wars.clear()
   s.peace=s.t+99999
   if not bool(s.get("prep_brief_done",false)):
    s.prep_brief_done=true
    if DisplayServer.get_name()=="headless":s.prep_brief=false
    else:s.prep_brief=true
   # 联合国派出一支已完成集结的亲卫队，其余援军从各自领地行军。
   if s.route!=2:
    var count=0
    for nation in 7:
     if nation==s.who or not s.n[nation].ally or homes(nation).is_empty():continue
     var city=homes(nation)[0]
     if city.pop<2:continue
     lose(city,1)
     towns.sync_people(city)
     var squad=spawn(nation,player.p+Vector2.from_angle(nation*TAU/7)*32,"army",count%2)
     squad.order=1
     squad.escort=-2
     squad.vision=true
     squad.element=randi_range(0,6)
     count+=1
    if count>0:note("联盟先遣队已到达 · %d 支部队随你参战"%count)
    story.final_guardians()
    crises.final_support()
 if stage<4:return
 var elapsed=s.t-lim
 if elapsed>=s.waves:
  s.waves=elapsed+(12 if alive(0) else 21)
  for z in s.spots:
   if z.kind!="nail" or z.sealed:continue
   for k in (3 if z.i==0 else 2):
    spawn(9,z.p+Vector2(k*9,4),"shade",z.i)
   if z.i==2:
    var c=closest(z.p,s.cities)
    c.mood=maxf(0,c.mood-7)
 if s.route==2:
  if s.cities.all(func(c):return c.f>=8 or c.f==s.who):s.won="天理的代行者"
  return
 if s.bosses<4:
  # 每 1.5 个游戏日降临一位执政；上一位被击破后最快 0.75 日提前触发。
  var due=(s.bosses+1)*1.5*DAY
  if s.bosses>0 and s.get("boss_clear",-1)>=0:
   due=minf(due,(s.boss_clear-lim)+0.75*DAY)
  if elapsed>=due:
   var i=s.bosses
   var p=pos(atlas.nail[i%3])
   if i==1:p=seat(s.who)+Vector2(-90,-30)
   spawn(9,p,"boss",i)
   s.bosses+=1
   s.boss_clear=-1
   note(GODS[i]+"执政降临")
 if s.bosses==4 and not s.units.any(func(u):return u.kind=="boss" and u.hp>0):
  if s.final_time<0:
   s.final_time=s.t+2*DAY
   note("四执政已败 · 2 天后天理降临")
  elif s.t>=s.final_time:
   spawn(9,(player.p+Vector2(100,-55)).clamp(Vector2(15,15),SIZE-Vector2(20,20)),"boss",4)
   s.bosses=5
   note("天理降临 · 向最后一战进军")
 if s.bosses==5 and not alive(4) and not bool(s.get("endless_cleared",false)):
  var left=0
  var allies=0
  for i in 7:
   if not homes(i).is_empty():
    left+=1
    if s.n[i].ally:allies+=1
  s.won="文明联盟"
  if story.dragon_count()>=2:s.won="古龙复权 · 无神之世"
  elif story.count_player()>=5:s.won="冬之黎明 · 铁血弑神"
  elif s.who==7 and not s.owned and allies>0:s.won="无冕之王"
  elif allies==7:s.won="七国同心"
  elif s.cities.slice(0,7).all(func(cap):return cap.f==s.who) and s.cities.all(func(town):return town.f==s.who or town.f>=8):s.won="唯一帝国"
  elif left<=1:s.won="最后的文明"
  elif s.loss>=600:s.won="惨胜"
  elif allies<=1:s.won="孤星破晓"

# ---------------- 文明 6 式尤里卡（灵感）自动触发扫描 ----------------
# 每秒遍历 8 个势力，覆盖全部 54 项灵感条件（30 公共 + 24 本国专属）：
# 建造农场/伐木场/冶矿厂/城墙/兵营/研究所、人口/满意度/生产力、国库/粮储、累计收成/采矿/结晶、
# 训练/击杀/元素反应、老兵/觉醒者/部队数、神之心/古龙/记忆碎片/商路/使团/建城/探索海域等。
func eureka_scan():
 if s.is_empty() or not s.has("n"):return
 var tt=tech_tree
 # 探索海域或河流（主角足迹覆盖 3 个不同水域格）→ explore_sea_3。
 if player!=null and player.hp>0 and terrain(player.p) in [1,4]:
  if not s.has("sea_cells") or typeof(s.sea_cells)!=TYPE_DICTIONARY:s.sea_cells={}
  s.sea_cells[str(roads.cell(player.p))]=true
 # 单次遍历全部己方单位，按势力汇总：部队数 / 老兵数 / 精锐数 / 觉醒者数。
 var tallies={}
 for u in s.units:
  if u.hp<=0 or u.f<0 or u.f>=8:continue
  if u.kind not in ["hero","army","officer"]:continue
  if not tallies.has(u.f):tallies[u.f]={army=0,vet=0,elite=0,awaken=0}
  var t=tallies[u.f]
  if u.kind=="army":
   t.army+=1
   if int(u.get("level",1))>=3:t.vet+=1
   if bool(u.get("elite",false)):t.elite+=1
  if bool(u.get("vision",false)):t.awaken+=1
 for f in 8:
  if f!=s.who and homes(f).is_empty():continue
  var a=s.n[f]
  var cs=homes(f)
  var farms=0
  var lumber=0
  var mines=0
  var walls=0
  var barracks=0
  var labs=0
  var funcs=0
  var max_pop=0
  var max_power=0.0
  var mood_sum=0.0
  var grain=float(a.r[1])
  for c in cs:
   farms+=int(c.build[0])
   lumber+=int(c.build[1])
   mines+=int(c.build[2])
   walls+=int(c.build[4])
   barracks+=int(c.build[5])
   labs+=int(c.build[7])
   funcs+=int(c.build[0])+int(c.build[1])+int(c.build[2])+int(c.build[5])+int(c.build[7])
   if int(c.pop)>max_pop:max_pop=int(c.pop)
   var pw=industry.power(c)
   if pw>max_power:max_power=pw
   mood_sum+=float(c.mood)
   grain+=float(c.stock[1])
  var avg_mood=mood_sum/maxf(1.0,float(cs.size()))
  if farms>=2:tt.trigger_eureka(f,"farm_2")
  if lumber>=2:tt.trigger_eureka(f,"lumber_2")
  if mines>=2:tt.trigger_eureka(f,"refinery_2")
  if walls>=3:tt.trigger_eureka(f,"wall_3")
  if barracks>=1:tt.trigger_eureka(f,"barracks_1")
  if f==6 and barracks>=2:tt.trigger_eureka(f,"sne_barracks_2")
  if f==3 and labs>=2:tt.trigger_eureka(f,"sum_lab_2")
  if f==4 and funcs>=4:tt.trigger_eureka(f,"fon_build_4")
  if max_pop>=40:tt.trigger_eureka(f,"city_pop_40")
  if f==3 and farms>=3 and avg_mood>=70.0:tt.trigger_eureka(f,"sum_farm_3")
  if cs.size()>=5 and avg_mood>=80.0:tt.trigger_eureka(f,"city_5_mood_80")
  if f==4 and cs.size()>0 and avg_mood>=80.0:tt.trigger_eureka(f,"fon_mood_80")
  if max_power>=60.0:tt.trigger_eureka(f,"city_power_60")
  if float(a.r[0])>=800.0:tt.trigger_eureka(f,"gold_800")
  if f==1 and float(a.r[0])>=500.0:tt.trigger_eureka(f,"liyue_gold_500")
  if grain>=300.0:tt.trigger_eureka(f,"grain_stock_300")
  if float(a.get("stat_harvest",0.0))>=500.0:tt.trigger_eureka(f,"harvest_500")
  if float(a.get("stat_ore",0.0))>=150.0:tt.trigger_eureka(f,"ore_150")
  if f==2 and float(a.get("stat_ore",0.0))>=200.0:tt.trigger_eureka(f,"ina_ore_200")
  var tal=tallies.get(f,{army=0,vet=0,elite=0,awaken=0})
  if int(tal.army)>=6:tt.trigger_eureka(f,"army_6")
  if int(tal.vet)>=2:tt.trigger_eureka(f,"veteran_2")
  if f==5 and int(tal.vet)>=2:tt.trigger_eureka(f,"nat_veteran_2")
  if int(tal.awaken)>=5:tt.trigger_eureka(f,"awaken_5")
  if f==6 and int(tal.awaken)>=3:tt.trigger_eureka(f,"sne_awaken_3")
  if f==2 and int(tal.elite)>=2 and (f!=s.who or int(s.get("constellation",0))>=5 or int(player.get("level",1))>=5):tt.trigger_eureka(f,"ina_hero_lv5")
  var trained=int(a.get("stat_trained",0))
  if trained>=2:tt.trigger_eureka(f,"train_2")
  if trained>=3 and barracks>=2:tt.trigger_eureka(f,"train_3_barracks_2")
  if f==0 and trained>=3:tt.trigger_eureka(f,"mond_westwind_2")
  var kills=int(a.get("stat_kills",0))
  if kills>=10:tt.trigger_eureka(f,"kill_10")
  if f==6 and kills>=20:tt.trigger_eureka(f,"sne_awaken_3")
  var reacts=int(a.get("stat_react",0))
  if reacts>=5:tt.trigger_eureka(f,"reaction_5")
  if reacts>=30:tt.trigger_eureka(f,"reaction_30")
  if f==2 and int(a.get("stat_electro",0))>=20:tt.trigger_eureka(f,"ina_electro_20")
  if f==5 and int(a.get("stat_pyro",0))>=20:tt.trigger_eureka(f,"nat_pyro_20")
  if int(a.get("stat_trade",0))>=3:tt.trigger_eureka(f,"trade_route_3")
  if f==0 and int(a.get("stat_trade",0))>=2:tt.trigger_eureka(f,"mond_trade_2")
  if f==6 and (int(a.get("stat_envoy",0))>=3 or story.count_for(6)>=1):tt.trigger_eureka(f,"sne_envoy_3")
  if story.count_for(f)>=3 or story.dragon_count()>=1:tt.trigger_eureka(f,"gnosis_3")
  if f==7 and int(a.get("stat_founded",0))>=1:tt.trigger_eureka(f,"trav_city_1")
  if f==7 and int(s.get("stat_ally_aid",0))>=1 and story.count_alliance()>=3:tt.trigger_eureka(f,"trav_ally_2")
  if f==0 and int(a.get("stat_anemo",0))>=15:tt.trigger_eureka(f,"mond_anchor_3")
  if f==5 and int(s.get("stat_burst",0))>=3 and trained>=3:tt.trigger_eureka(f,"nat_train_3")
  if f==1 and walls>=2 and int(a.get("stat_repel",0))>=1:tt.trigger_eureka(f,"liyue_wall_2")
  if f==s.who:
   if int(s.get("stat_crystal",0))>=5:tt.trigger_eureka(f,"crystal_5")
   if f==4 and int(s.get("stat_crystal",0))>=6:tt.trigger_eureka(f,"fon_crystal_6")
   if int(s.get("memories",0))>=2:tt.trigger_eureka(f,"trav_memory_2")
   if s.has("sea_cells") and typeof(s.sea_cells)==TYPE_DICTIONARY and s.sea_cells.size()>=3:tt.trigger_eureka(f,"explore_sea_3")

func tick(dt,dir=Vector2.ZERO,run=false):
 var old=int(s.t)
 s.t+=dt
 focus_tree.tick(dt)
 if s.t>=sight.next:sight.scan(self)
 if int(s.t)!=old:
  phase()
  towns.provisions()
  for u in s.units:
   if u.hp<=0:continue
   if u.kind=="ruler":towns.govern(u)
   else:towns.vision(u)
  for c in s.cities:
   economy(c)
   if c.get("arrivals",0)>0 and s.t>=c.announce:
    if c.f==s.who:note(CAPS[c.idx]+"接纳了 %d 名难民"%c.arrivals)
    c.arrivals=0
  if s.cities[FREE_CITY].f==8:towns.shift(s.cities[FREE_CITY])
  if int(s.t)%int(DAY)==0:
   day_end()
   s.grow_index=0
   migration_routes()
   story.tick_day()
   crises.daily()
  court.housekeep()
  focus_tree.housekeep()
  eureka_scan()
  supply()
  battle.second()
  wild.second()
  scholarship()
  var total_pop=0
  for c in s.cities:
   if c.f<8:total_pop+=c.pop
  s.pop_peak=maxi(int(s.get("pop_peak",0)),total_pop)
  if s.won=="" and not s.offer and s.decisions.is_empty() and s.get("event","")=="" and s.era<=3 and s.t>=float(s.get("event_cd",7*DAY)):
   begin_event()
 # 每天分帧刷新城市半径，避免几十座城市在同一帧重建边界。
 if s.get("grow_index",9999)<s.cities.size():
  grow_land(s.grow_index)
  s.grow_index+=1
 if border_dirty:define_borders()
 if s.t>=scan_next:
  if s.t>=s.get("commute_scan",0):
   commuter_targets()
   s.commute_scan=s.t+.36
  rebuild_scan()
  discover()
  wild.explore()
 wild.guide(dt)
 battle.step(dt)
 story.tick(dt)
 crises.tick(dt)
 progression.tick(dt)
 var busy=s.units.size()>350
 var lane=roundi(s.t*20)&1
 for u in s.units:
  var stagger=busy and u.kind in ["army","beast","shade"] and not u.assist
  if stagger and (u.uid&1)!=lane:continue
  u.last_p=u.p
  u.motion_dt=clampf(s.t-u.moved_at,dt,.1) if stagger else dt
  u.moved_at=s.t
  actor(u,u.motion_dt,dir,run)
 s.units=s.units.filter(func(u):return u.hp>0 or u.kind=="hero")
 if player.hp<=0 or (s.era==4 and s.cities.all(func(c):return c.f>=8) and s.route!=2):s.won="文明终焉"
 if s.won!="":
  if not s.get("_end_noted",false):
   note("纪元落幕 · "+s.won)
   s._end_noted=true
  if not s.get("codex_recorded",false):
   record_codex(s.won)
   s.codex_recorded=true


const CAP_LOTS=[Vector2(-151,-80),Vector2(-254,51),Vector2(198,-115),Vector2(-120,151),Vector2(-92,-270),Vector2(159,55),Vector2(-153,30),Vector2(33,-254),Vector2(35,176),Vector2(260,117),Vector2(164,191),Vector2(-218,174),Vector2(-291,-56),Vector2(-201,-206),Vector2(132,-245),Vector2(243,-203),Vector2(291,-5),Vector2(0,286),Vector2(-150,260),Vector2(124,268)]
var border_dirty=false
func define_borders():border_dirty=false
func core_radius(c):return 400 if c.idx<7 else 264
func land_limit(c):return 2640.0 if c.idx<7 else 264.0*sqrt(10.0)
func radius(c):return c.get("reach",core_radius(c))
func infrastructure(c):
 var level=0
 for n in c.build:level+=n
 return level
func grow_land(index=-1):
 for c in (s.cities if index<0 else [s.cities[index]]):
  if c.f>=8:continue
  var limit=land_limit(c)
  var old=radius(c)
  if old>=limit:continue
  if c.pop<=0:continue
  var near=INF
  for other in s.cities:
   if other.f==c.f and other.idx!=c.idx:near=minf(near,c.p.distance_to(other.p))
  var pull=clampf((2050.0-near)/1400.0,0.0,1.0)
  var gain=(20.0 if c.idx==0 and old<920 else 12.0)*sqrt(c.pop/30.0)*core_radius(c)/old*(1.0+pull*.4)
  var next=minf(limit,old+gain)
  if next>old:
   c.reach=next
   border_dirty=true
func plot(c,k):return c.positions[k]
func territory(p):
 var t=terrain(p)
 if t==6 or (t==1 and not lake(p)):return -1
 var winner=-1
 var best=INF
 for c in s.cities:
  if c.f>=9:continue
  var d=c.p.distance_squared_to(p)
  if d<best and d<=pow(reach_at(c,p,t),2):
   best=d
   winner=c.idx
 return winner
func domestic():
 var i=territory(player.p)
 return i!=-1 and s.cities[i].f==s.who
func reconcile(f):
 var cs=homes(f)
 if cs.is_empty() or f>=8:return
 for j in 4:
  var total=0.0
  for c in cs:total+=c.stock[j]
  if total<=s.n[f].r[j]:cs[0].stock[j]+=s.n[f].r[j]-total
  else:
   for c in cs:c.stock[j]*=s.n[f].r[j]/total
func sponsor(c,i,f):
 if f==s.who and not s.expedition[i].seen:
  hint("先亲自靠近古龙遗迹，再派遣学者")
  return false
 if c.pop<2 or c.f>=8 or (c.f!=f and (f!=7 or enemy(c.f,f))) or enemy(i,f) or (c.f!=f and enemy(i,c.f)):
  if f==s.who:hint("缺少平民、城市无主或遗迹处于敌对国")
  return false
 if s.units.any(func(u):return u.f==f and u.kind=="scholar" and u.target==i and not u.back):
  if f==s.who:hint("本方已有学者负责此处")
  return false
 if not pay(f,[SCHOLAR_GOLD]):return false
 lose(c,1)
 var u=spawn(f,facility(c,7),"scholar")
 u.target=i
 u.base=c.idx
 u.dest=s.expedition[i].p
 if f==s.who:
  note("学者出发，前往"+NAMES[i]+"遗迹")
  s.taught_scholar=true
  wild.teach("scholar")
 return true

# 全局科技树底部学者栏：自动从人口最充裕的己方城市派出学者（保留 1 名居民）。
func sponsor_auto(ruin_i):
 var cs=homes(s.who)
 if cs.is_empty():
  hint("尚无城市：可前往友邦市政厅「资助学者」")
  return false
 var best=null
 for c in cs:
  if c.pop>=2 and (best==null or c.pop>best.pop):best=c
 if best==null:
  hint("没有人口充裕的城市（至少保留 1 名居民）")
  return false
 return sponsor(best,ruin_i,s.who)
func scholarship():
 for f in 7:
  reconcile(f)
  if f!=s.who and int(s.t)==32+f*12 and s.cities[f].f==f:sponsor(s.cities[f],f,f)
 if s.who==7:reconcile(7)
 for u in s.units:
  if u.kind!="scholar" or u.hp<=0:continue
  if enemy(u.f,u.target) or enemy(u.f,s.cities[u.base].f):u.back=true
  if u.back:
   var cs=homes(u.f)
   var home=closest(u.p,cs) if not cs.is_empty() else s.cities[u.base]
   u.dest=home.p
   if u.p.distance_to(u.dest)<4:
    home.pop+=1
    u.hp=0
   continue
  if u.ice>s.t or u.p.distance_squared_to(u.dest)>9:continue
  var reps=1
  # 须弥 · 教令院智慧穹顶：遗迹学者产出 +50%（每 2 次交付额外结算 1 篇）。
  if u.f==s.who and progression.wonder_active(3):
   u.scholar_acc=float(u.get("scholar_acc",0.0))+0.5
   if float(u.scholar_acc)>=1.0:
    u.scholar_acc=float(u.scholar_acc)-1.0
    reps+=1
  # 地脉共鸣（ele_2 +25%）/ 世界树解构学（ele_5 +30%）：遗迹学者论文产出提升。
  if u.f>=0 and u.f<8:
   var paper_extra=tech_tree.paper_mult(u.f)-1.0
   if paper_extra>0.0001:
    u.paper_acc=float(u.get("paper_acc",0.0))+paper_extra
    while float(u.paper_acc)>=1.0:
     u.paper_acc=float(u.paper_acc)-1.0
     reps+=1
  for rep in reps:
   _scholar_deliver(u)

func _scholar_deliver(u):
 s.papers+=1
 if u.f==s.who:progression.add_starlight(2.0,"遗迹研究")
 var tier=int(s.get("paper_tier",0))
 # 学界里程碑门槛：受古龙论文门槛修正（地脉共鸣 ele_2 / 星渊屏障 ele_4 / 智慧之种 nat_3 / 国策 paper_threshold）影响。
 var marks=[paper_need(100),paper_need(250),paper_need(500)]
 while tier<marks.size() and s.papers>=marks[tier]:
  tier+=1
  s.paper_tier=tier
  note("世界论文突破 %d 篇 · 学界回响：全国科研 +%d%%、对天理增伤 +%d%%"%[marks[tier-1],tier*8,tier*6])
 if u.f==s.who:
  s.results+=1
  # 尤里卡：完成 1 次古龙遗迹研究 → 地脉共鸣（ele_2，条件码 ruin_1）；世界论文达到 100 篇 → 世界树解构学（ele_5，paper_100）。
  if s.results>=1:tech_tree.trigger_eureka(s.who,"ruin_1")
  if s.papers>=100:tech_tree.trigger_eureka(s.who,"paper_100")
  if s.results%20==0:
   s.evidence+=1
   wild.teach("evidence")
   credit(u.target,2,8)
  if s.results in [20,40]:note("遗迹研究解锁 · "+{20:"破界刃",40:"星幕甲"}[s.results])


# The seven regional hinterlands use nearest original settlements, independently
# of later annexation. Never place a site in water, under a city or on a pass.
func wildlands():
 for i in 7:
  var cap=s.cities[i].p
  for n in 7:
   var far=n<2
   var best=null
   var score=-INF
   for attempt in 800:
    var p=cap+Vector2.from_angle(randf()*TAU)*randf_range(2900 if far else 1750,6700 if far else 4750)
    if not Rect2(Vector2(200,200),SIZE-Vector2(400,400)).has_point(p):continue
    if terrain(p) not in [0,2,3,7]:continue
    var city=closest(p,s.cities)
    if city.f!=i or city.p.distance_to(p)<(900 if far else 540):continue
    if not far and near_capital(p):continue
    if s.spots.any(func(z):return z.p.distance_squared_to(p)<520*520):continue
    var clearance=0
    for k in 8:
     if terrain(p+Vector2.from_angle(k*PI/4)*68) not in [1,4,6]:clearance+=1
    var value=clearance+randf()
    if value>score:
     best=p
     score=value
    if clearance==8:break
   if best==null:
    # Deterministic recovery for unusually sparse island coastlines.
    for j in 16000:
     var offset=Vector2.from_angle(j*2.399963)*sqrt(850*850+float(j)*2600)
     if offset.length()<(2900 if far else 1750):continue
     var q=cap+offset
     if not Rect2(Vector2(200,200),SIZE-Vector2(400,400)).has_point(q) or terrain(q) not in [0,2,3,7]:continue
     var city=closest(q,s.cities)
     if city.f!=i or q.distance_to(city.p)<540 or (not far and near_capital(q)):continue
     if s.spots.any(func(other):return q.distance_to(other.p)<520):continue
     best=q
     break
   assert(best!=null,"Missing hinterland "+NAMES[i])
   var z={kind="ruin" if n==0 else ("abyss" if n==1 else "camp"),p=best,i=i,done=false,sealed=false,seen=false}
   s.spots.append(z)
   if n==0:
    s.expedition.append(z)
    continue
   var den=spawn(8,best,"den",i)
   den.abyss=n==1
   den.raider=den.abyss or randf()<.5
   den.serial=0
   den.seen=false
   den.hp=1650.0 if den.abyss else float(randi_range(700,1000))
   den.maxhp=den.hp
   z.uid=den.uid
   den.life=randf_range(28,55)
   if not den.abyss:
    for k in 3:spawn_guard(den)

func spawn_guard(d,random_role=false):
 var role=randi_range(0,2) if random_role else d.serial%3
 d.serial+=1
 var p=d.p+Vector2.from_angle(d.serial*2.4)*48
 var u=spawn(8,p if terrain(p) not in [1,4,6] else d.p,"beast",role)
 u.home=d.p
 u.base=d.uid
 u.abyss=d.abyss
 u.hp=([355,263,284] if d.abyss else [100,80,80])[role]
 u.maxhp=u.hp
 u.element=[-1,[2,6][randi()%2],5][role]
 u.em=95 if d.abyss else 10
 return u

func discover():
 sight.reveal(player.uid,player.p,8)
 for z in s.spots:
  if z.seen or z.done or z.p.distance_squared_to(player.p)>290*290:continue
  z.seen=true
  if z.has("uid") and by_id.has(z.uid):by_id[z.uid].seen=true
  wild.teach(z.kind)
  note("发现 · "+NAMES[z.i]+"境内的"+{"ruin":"古龙遗迹","abyss":"深渊传送门","camp":"小型魔物巢穴","box":"宝箱"}[z.kind],true,true,z.p)
  crises.on_discover(z)
  # 尤里卡：发现 1 处古龙遗迹 → 地脉共鸣（ruin_1：遗迹研究灵感）。
  if z.kind=="ruin":tech_tree.trigger_eureka(s.who,"ruin_1")

func clear_nest(v,f):
 crises.on_nest_cleared(v,f)
 # 尤里卡：清剿深渊传送门 → 天穹解析（nail_1）；累计清剿 3 处深渊巢穴 → 赤王古机关矩阵（sum_abyss_3）。
 if f>=0 and f<8 and v.get("abyss",false):
  s.n[f].stat_abyss_nest=int(s.n[f].get("stat_abyss_nest",0))+1
  tech_tree.trigger_eureka(f,"nail_1")
  if int(s.n[f].stat_abyss_nest)>=3:tech_tree.trigger_eureka(f,"sum_abyss_3")
 if f==s.who:
  var reward=3 if v.get("abyss",false) else 1
  s.crystals+=reward
  s.stat_crystal=int(s.get("stat_crystal",0))+reward
  s.nests=int(s.get("nests",0))+1
  wild.teach("nest")
  note("清剿战利品 · 元素结晶 +%d"%reward)
  progression.add_starlight(40.0 if v.get("abyss",false) else 25.0,"清剿巢穴")
  if v.get("abyss",false):progression.try_relic_drop(0.35,"深渊传送门")
 for z in s.spots:
  if z.get("uid",-1)==v.uid:z.done=true
 if v.get("abyss",false):
  for c in homes(v.job):c.mood=minf(100,c.mood+32)
  if f==s.who:
   credit(v.job,3,28*credit_mult())
   me.r[0]+=65
   story.add_abyss(-8.0,"清剿深渊传送门")
   story.nudge_awaken(-0.02,"清剿深渊传送门")
  if f==s.who or v.job==s.who:note(NAMES[v.job]+"深渊传送门瓦解 · 全国满意度 +32")
 else:
  for c in s.cities:
   if c.f<8 and c.p.distance_to(v.p)<=maxf(800,radius(c)+250):
    c.mood=minf(100,c.mood+10)
    if c.f==s.who or f==s.who:note(CAPS[c.idx]+"附近的巢穴已清除 · 满意度 +10")
  if f==s.who:
   var nc=closest(v.p,s.cities)
   if nc!=null and nc.f<8:credit(nc.f,3,8*credit_mult())

func raid_alarm(c):
 if c.f!=s.who or c.get("alarm",-1)>s.t:return
 c.alarm=s.t+20
 note("警报 · "+CAPS[c.idx]+"遭到魔物袭击",true,true,c.p)

func damage_city(c,u,damage):
 if c.hp<=0 or c.f>=8 or damage<=0:return
 if not enemy(c.f,u.f) and not first_strike(u,c.f):return
 if c.f==2 and crises.inazuma_eternity(2):damage*=0.5
 if u.kind=="beast":raid_alarm(c)
 c.hp=maxf(0,c.hp-damage)
 c.fire=s.t
 if c.f==s.who:c.attack_at=s.t
 crises.on_city_damaged(c)
 if c.hp>0:
  # 尤里卡统计：击退 1 次魔物攻城（u_liyue_2 liyue_wall_2）。
  if u.kind=="beast" and int(u.get("order",0))==6 and c.f>=0 and c.f<8:s.n[c.f].stat_repel=int(s.n[c.f].get("stat_repel",0))+1
  return
 if u.f==s.who:
  reconcile(c.f)
  s.decisions.append(c.idx)
 else:capture(c,u.f)

func verdict(choice):
 if s.decisions.is_empty():return
 var c=s.cities[s.decisions.pop_front()]
 var old=c.f
 if choice==1:
  reconcile(old)
  var loot=c.stock.duplicate()
  c.sacked=true
  capture(c,8)
  for j in 4:me.r[j]+=loot[j]
  var life=minf(160,loot[1]*.45)
  var count=0
  for u in troops(s.who):
   if u.p.distance_to(c.p)<=radius(c) and u.hp<u.maxhp:
    battle.heal(u,life)
    count+=1
  if old<7:s.threat+=8
  note("掠夺"+CAPS[c.idx]+" · 金%d 粮%d 木%d 矿%d"%loot+" · %d 队恢复"%count)
 elif choice==2:
  c.sacked=false
  capture(c,s.who)
 else:
  capture(c,9)
  s.threat+=16
 reconcile(s.who)


func near_capital(p):
 for i in 7:
  if s.cities[i].p.distance_squared_to(p)<1750*1750:return true
 return false

# Live destinations double as reservations. A dead or rerouted refugee
# immediately releases its place, without an independent counter in the save.
func accommodation(c,u):
 var reserved=0
 for v in s.units:
  if v.kind=="cart" and v.has("passengers") and v.hp>0 and v.target==c.idx:reserved+=v.passengers.size()
  if v.kind=="folk" and v.uid!=u.uid and v.hp>0 and v.target==c.idx:reserved+=1
 return {id=c.idx,f=c.f,alive=c.hp>0,pop=c.pop,cap=c.cap,food=c.stock[1],reserved=reserved,
  danger=c.fire>0 and s.t-c.fire<12,reachable=true,distance=u.p.distance_to(c.p)}

func redirect(u):
 u.target=-1
 var options=[]
 for c in s.cities:
  if c.idx==u.base or c.f>=8 or c.hp<=0 or c.idx in u.rejected:continue
  var snapshot=accommodation(c,u)
  if not Frontier.can_accept(snapshot):continue
  options.append(snapshot)
 while not options.is_empty():
  var id=Frontier.next_city(u.base,options,u.rejected)
  if id<0:break
  var goal=s.cities[id].p
  if roads.clear(u.p,goal) or not roads.route(u.p,goal,false).is_empty():
   u.target=id
   u.dest=goal
   u.erase("nav_goal")
   return
  u.rejected.append(id)
 u.dest=u.p
 u.retry=s.t+DAY
 u.walk=false

func evacuate(u,dt):
 if s.t<u.depart:return
 if u.target<0:
  if s.t>=u.retry:
   u.rejected.clear()
   redirect(u)
  return
 var city=s.cities[u.target]
 var arrived=u.p.distance_squared_to(city.p)<16*16
 if arrived or u.next_check<=s.t:
  u.next_check=s.t+2
  if not Frontier.can_accept(accommodation(city,u)):
   u.rejected.append(city.idx)
   redirect(u)
   return
  if arrived:
   towns.sync_people(city)
   u.person.hp=u.hp
   city.people.append(u.person)
   city.pop+=1
   u.hp=0
   u.target=-1
   s.refuge+=1
   if city.f==s.who:
    city.arrivals=city.get("arrivals",0)+1
    city.announce=s.t+1.5
   return
 walk(u,u.dest,dt,80)


func war_barrier(f):
 if friend(s.who,f):return "军事同盟"
 if s.cooldown.get(pair(s.who,f),0)>s.t or s.peace>s.t or s.n[f].truce>s.t or s.n[s.who].truce>s.t:return "停战期"
 return ""

func authorized(u,f):
 if f>=8 or u.get("first_target",-1)!=f or u.f!=s.who or u.kind!="army":return false
 return u.order==6 and u.lock_city>=0 and s.cities[u.lock_city].f==f and not enemy(u.f,f) and war_barrier(f)=="" and u.get("campaign",-1)==s.started.get(pair(u.f,f),-2)

func first_strike(u,f):
 if not authorized(u,f) or not begin_war(u.f,f):return false
 s.first_hits[f]={mode="wait",since=s.t}
 s.n[f].ai=s.t
 s.threat+=6
 return true

func force_value(u):
 return u.hp*clampf(u.morale*.01,.15,1)*(1.25 if u.vision else 1.0)

func front_strength(f,foe):
 var cs=homes(f)
 var n=s.n[f]
 var stats={cities=cs.size(),population=0,gold=n.r[0],food_days=n.cover/DAY,tech=tech_tree.military_level(f),ready_power=0.0,home_power=0.0,other_wars=0}
 for i in 8:
  if i!=foe and war(i,f):stats.other_wars+=1
 for c in cs:stats.population+=c.pop
 for u in troops(f):
  var power=force_value(u)
  stats.ready_power+=power
  if cs.size() and u.p.distance_to(cs[0].p)<380:stats.home_power+=power
 return stats

func response(f):
 if not s.first_hits.has(f) or not war(f,s.who):return null
 var last=s.first_hits[f]
 var own=front_strength(f,s.who)
 var rival=front_strength(s.who,f)
 var front=0.0
 var threatened=false
 var towns_here=homes(f)
 for u in troops(s.who):
  var town=closest(u.p,towns_here)
  if town!=null and u.p.distance_to(town.p)<440:
   front+=force_value(u)
   if town.idx==f:threatened=true
 var stance=Frontier.response(own,rival,{first_hit=true,at_war=true,capital_danger=threatened,front_power=front,previous=last.mode,elapsed_days=(s.t-last.since)/DAY,has_target=rival.cities>0})
 if last.mode!=stance.mode:
  last.mode=stance.mode
  last.since=s.t
 stance.budget=own.ready_power*stance.send_ratio
 return stance


# Capital spokes can be over water. Additional connections use road endpoints.
func migration_routes():
 var links=[]
 for j in range(8,mini(22,s.cities.size())):links.append([int((j-8)/2),j])
 for line in atlas.lines+s.get("links",[]):
  var a=closest(pos(line.front()),s.cities)
  var b=closest(pos(line.back()),s.cities)
  if a.idx!=b.idx and a.p.distance_to(pos(line.front()))<64 and b.p.distance_to(pos(line.back()))<64:links.append([a.idx,b.idx])
 var busy={}
 for u in s.units:
  if u.hp>0 and u.has("passengers"):
   busy[u.target]=true
   busy[u.base]=true
 for pair_ in links:
  var a=s.cities[pair_[0]]
  var b=s.cities[pair_[1]]
  if a.f!=b.f or a.f>=8 or a.hp<=0 or b.hp<=0 or busy.has(a.idx) or busy.has(b.idx):continue
  var src=a if a.pop>b.pop else b
  var dst=b if src.idx==a.idx else a
  if src.pop<17 or dst.pop*2>=src.pop or dst.cap-dst.pop<16:continue
  var wagon=spawn(src.f,src.p,"cart")
  wagon.mission="迁居商队"
  wagon.passengers=[]
  wagon.base=src.idx
  wagon.target=dst.idx
  wagon.dest=dst.p
  towns.sync_people(src)
  for k in 16:
   var person=src.people.pop_back()
   towns.clear_job(person)
   wagon.passengers.append(person)
  lose(src,16)
  busy[src.idx]=true
  busy[dst.idx]=true
  if src.f==s.who:note(CAPS[src.idx]+"商队护送 16 人迁往"+CAPS[dst.idx],false)

func unload(u):
 var town=s.cities[u.target]
 if town.f!=u.f or town.hp<=0 or town.cap-town.pop<u.passengers.size():
  var dst=closest(u.p,homes(u.f).filter(func(c):return c.hp>0 and c.cap-c.pop>=u.passengers.size()))
  if dst!=null:
   u.target=dst.idx
   u.dest=dst.p
  return
 towns.sync_people(town)
 town.pop+=u.passengers.size()
 town.people.append_array(u.passengers)
 u.passengers.clear()
 u.hp=0
 if u.f==s.who:note(CAPS[town.idx]+"已接纳 16 名迁居居民",false)


# Only expose workers outside a building to combat near monsters.
func commuter_targets():
 var present={}
 var threats=[]
 for u in s.units:
  if u.kind=="civilian" and u.hp>0:
   present[u.resident]=u
  elif u.kind=="beast" and u.hp>0 and not u.get("asleep",false):threats.append(u.p)
 for c in s.cities:
  if c.f>=8 or not threats.any(func(p):return c.p.distance_squared_to(p)<pow(radius(c)+280,2)):continue
  for a in c.people:
   if a.mode not in [1,3,5,6,7]:continue
   var pos_=towns.location(a)
   var target=present.get(a.id)
   if target==null:
    target=spawn(c.f,pos_,"civilian")
    target.resident=a.id
   else:present.erase(a.id)
   target.base=c.idx
   target.f=c.f
   target.hp=a.hp
   target.p=pos_
 for actor_ in present.values():actor_.hp=0

func bond(a,b):
 if a==b:return 100
 if a==s.who or b==s.who:return affinity(b if a==s.who else a)
 return clampi(s.relations.get(pair(a,b),0)-(55 if war(a,b) else 0),-100,100)

func change_bond(a,b,delta):
 var key=pair(a,b)
 s.relations[key]=clampi(s.relations.get(key,0)+delta,-100,100)
 if bond(a,b)<0 and key in s.friends:
  s.friends.erase(key)
  s.pacts.erase(key)
  note(NAMES[a]+"与"+NAMES[b]+"解除军事同盟")

func settle_war(i,surrender):
 if not war(i,s.who):return
 var k=pair(i,s.who)
 if surrender:
  var amount=maxi(0,floori(me.r[0]*.25))
  me.r[0]-=amount
  s.n[i].r[0]+=amount
  note("向"+NAMES[i]+"投降，赔付 %d 金，停战 30 天"%amount)
 s.wars.erase(k)
 s.first_hits.erase(i)
 s.cooldown[k]=s.t+(30 if surrender else 20)*DAY
 for u in s.units:
  if u.kind!="army" or u.f not in [s.who,i]:continue
  var other=i if u.f==s.who else s.who
  if u.get("first_target",-1)==other:u.first_target=-1
  if u.get("lock_city",-1)>=0 and s.cities[u.lock_city].f==other:
   u.order=0
   u.lock_city=-1
   u.dest=u.p


func credit_mult():
 return 2 if s.who==7 and homes(7).is_empty() else 1

# 编队上限：基础 8 + 科技（常备军制 / 全民皆兵 / 自由之翼）+ 国策（follow 加算键）。
func follow_limit(f=-1):
 if f<0:f=s.who
 return FOLLOW_LIMIT+tech_tree.follow_bonus(f)+int(focus.mod("follow",f))

# 古龙论文门槛：世界论文里程碑（100/250/500）与归还古龙大权门槛（60 篇）按科技 / 国策折扣换算。
func paper_need(base):
 return maxi(1,roundi(float(base)*tech_tree.paper_threshold_mult(s.who)*focus.mod("paper_threshold",s.who)))

func any_intel():
 for i in 7:
  if i!=s.who and s.n[i].get("intel",false):return true
 return false

func share_intel(i):
 if i==s.who or homes(i).is_empty() or enemy(i,s.who):
  hint("请选择未交战的他国")
  return false
 if not (friend(i,s.who) or s.n[i].ally):
  hint("需先与其结盟或加入文明联合")
  return false
 if affinity(i)<25:
  hint("好感不足 25")
  return false
 if s.n[i].get("intel",false):
  hint("已与该国共享情报")
  return false
 s.n[i].intel=true
 for c in homes(i):sight.reveal(-700-i,c.p,26)
 for z in s.spots:
  if z.get("i",-1)==i:z.seen=true
 for u in s.units:
  if u.kind=="den" and u.f==8:
   var ci=closest(u.p,s.cities)
   if ci!=null and ci.f==i:u.seen=true
 note("与"+NAMES[i]+"共享情报 · 全境视野揭示，跨国商路收益 +15%")
 return true

func request_aid(i):
 if i==s.who or homes(i).is_empty():
  hint("请选择仍然存续的盟国")
  return false
 if not (friend(i,s.who) or s.n[i].ally):
  hint("仅可向同盟或文明联合求援")
  return false
 if affinity(i)<40:
  hint("好感不足 40")
  return false
 var cd=float(s.n[i].get("aid_cd",0.0))
 if s.t<cd:
  hint("盟军整备中，%d 天后可再次求援"%ceili((cd-s.t)/DAY))
  return false
 s.n[i].aid_cd=s.t+12*DAY
 for k in 4:
  var p=(player.p+Vector2.from_angle(k*TAU/4.0+s.t)*58.0).clamp(Vector2(12,12),SIZE-Vector2(12,12))
  var u=spawn(i,p,"army",k%2)
  u.level=3
  u.xp=0
  u.dest=p
  u.order=1
  u.member=false
  u.ally_aid=true
  u.aid_until=s.t+4*DAY
  u.vision=true
  u.element=[2,5,4,6][k%4]
  u.tag="盟军"
  battle.check_rank(u)
 note(NAMES[i]+"派出 4 名精锐盟军驰援（4 天）")
 s.stat_ally_aid=int(s.get("stat_ally_aid",0))+1
 return true


func event_by_id(id):
 for e in EVENTS:
  if e.id==id:return e
 return null

func events_pool():
 var arr=[]
 for e in EVENTS:
  if s.era<int(e.get("min",0)) or s.era>3:continue
  if e.id in ["ally_aid_req","border"]:
   var has_other=false
   for i in 7:
    if i!=s.who and not homes(i).is_empty():has_other=true
   if not has_other:continue
  arr.append(e)
 return arr

func begin_event():
 var pool=events_pool()
 if pool.is_empty():
  s.event_cd=s.t+7*DAY
  return
 var e=pool[randi()%pool.size()]
 s.event=e.id
 s.event_target=-1
 if e.id in ["ally_aid_req","border"]:
  var others=[]
  for i in 7:
   if i!=s.who and not homes(i).is_empty():others.append(i)
  if others.is_empty():
   s.event=""
   s.event_cd=s.t+7*DAY
   return
  s.event_target=others[randi()%others.size()]
 if DisplayServer.get_name()=="headless" or bool(s.get("auto_events",false)):
  resolve_event(0)
 else:
  hint("国政抉择 · "+e.title)

func event_apply_mood(delta):
 for c in homes(s.who):c.mood=clampf(c.mood+delta,0,100)

func resolve_event(choice):
 var id=str(s.get("event",""))
 if id=="":return
 var e=event_by_id(id)
 if e==null:
  s.event=""
  return
 var target=int(s.get("event_target",-1))
 var opt=int(choice)%e.opts.size()
 match id:
  "harvest":
   if opt==0:
    if pay(s.who,[30]):event_apply_mood(8)
   else:me.r[1]+=20
  "caravan_raid":
   if opt==0:
    if pay(s.who,[35]):me.r[0]+=45
   # opt1 无消耗
  "mine_find":
   if opt==0:
    me.r[3]+=45
    if not homes(s.who).is_empty():homes(s.who)[0].mood=clampf(homes(s.who)[0].mood-3,0,100)
   else:me.r[3]+=20
  "cold_wave":
   if opt==0:
    if me.r[1]>=30:
     me.r[1]-=30
     event_apply_mood(12)
   else:
    if pay(s.who,[40]):me.r[1]+=30
  "ley_tide":
   if opt==0:
    s.crystals+=6
    if str(me.get("research_id",""))!="":me.tech_clock=maxf(1.0,float(me.tech_clock)-25.0)
   else:
    me.r[0]+=25
    me.r[1]+=25
  "stele":
   if opt==0:
    s.results+=15
    s.papers+=15
   else:me.r[3]+=20
  "adventurer":
   if opt==0:
    if pay(s.who,[45]) and not homes(s.who).is_empty():
     var c0=homes(s.who)[0]
     var u=spawn(s.who,c0.p+Vector2(24,18),"army",1)
     u.level=2
     u.xp=0
     u.base=c0.idx
     u.dest=c0.p
     battle.check_rank(u)
     note("流浪冒险家加入 · Lv.2 弓兵")
   else:me.r[1]+=15
  "ally_aid_req":
   if target>=0 and target<7:
    if opt==0:
     if pay(s.who,[30]):change_bond(target,s.who,20)
    else:change_bond(target,s.who,-8)
  "border":
   if opt==0:
    if pay(s.who,[20]):
     s.threat=maxi(0,s.threat-4)
     if target>=0 and target<7:change_bond(target,s.who,6)
   else:s.threat+=2
  "ultimatum":
   if opt==0:
    s.threat+=3
    event_apply_mood(6)
   else:
    if pay(s.who,[40]):s.threat=maxi(0,s.threat-6)
  "abyss_seep":
   if opt==0:
    if pay(s.who,[25]):
     s.crystals+=4
     s.threat=maxi(0,s.threat-4)
   else:
    event_apply_mood(-8)
    s.threat+=2
  "nail_warn":
   if opt==0:
    if me.r[3]>=15:
     me.r[3]-=15
     s.seal_bonus=int(s.get("seal_bonus",0))+1
   # opt1 无消耗
 var chosen=e.opts[opt]
 note("国政抉择 · "+e.title+"："+chosen[0])
 s.event=""
 s.event_target=-1
 s.event_cd=s.t+randf_range(6*DAY,9*DAY)
 reconcile(s.who)
 hint("已决定："+chosen[0])


const CODEX_PATH="user://codex.cfg"
const ENDINGS=["七国同心","文明联盟","无冕之王","唯一帝国","孤星破晓","最后的文明","惨胜","天理的代行者","文明终焉","古龙复权 · 无神之世","冬之黎明 · 铁血弑神"]
func record_codex(name):
 if not name in ENDINGS:return
 var cf=ConfigFile.new()
 cf.load(CODEX_PATH)
 cf.set_value("endings",name,true)
 cf.save(CODEX_PATH)
