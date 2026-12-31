extends RefCounted

# 城市居民按秒轮班，通勤和外出在屏幕上用模拟时间插值。
const CARGO=[70,128,160,36]
const MIN_DIST=600
const MAX_DIST=2350
const TYPES=["沃土","林地","矿山","平原","恶土"]
const RAW=[0,1,2]
const MODE=["候工","上工","在岗","下班","休息","采风","返城","驻足"]
var g
var s:
 get:return g.s
func bind(game):
 g=game
 g.CAPS.assign(g.INIT_NAMES)
 for c in s.cities:
  if not c.has("plots"):prepare(c)
  baseline(c)
  if c.idx>=g.INIT_NAMES.size():g.CAPS.append(c.title)
func baseline(c):
 if c.has("initial_pop"):return
 c.initial_pop=c.pop
 c.initial_build=g.infrastructure(c)
 c.reach=float(g.core_radius(c))
# Each macrocell shares a draw, with a noisy fringe. Regional thresholds
# apply after clustering so there is no redistribution across biomes.
func classify(f,desert,roll):
 var cut=[500,1000,1500,9500]
 if f==6:cut=[500,1333,2167,9167]
 if f==1:cut=[667,1333,2833,9333]
 if f==3:cut=[1000,1000,2000,5000] if desert else [500,3000,3500,9500]
 for i in 4:
  if roll<cut[i]:return i
 return 4
func soil(p):
 var id=Vector2i((p/40).floor())
 var mid=Vector2(id)*40+Vector2(20,20)
 var salt=s.get("soil_seed",0)
 var h=hash(Vector3i(id.x,id.y,salt&0x7fffffff))
 var group=Vector2i((id.x+int(h%7==1))/3,(id.y+int(h%11==1))/3)
 var roll=h if h%9==0 else hash(Vector3i(group.x,group.y,(salt>>1)&0x7fffffff))
 return classify(g.regions.location(mid),g.terrain(mid)==3,posmod(roll,10000))
func land_name(t,p):
 if t==3:
  var mid=(p/40).floor()*40+Vector2(20,20)
  var f=g.regions.location(mid)
  if f==6:return "雪原"
  if f==3 and g.terrain(mid)==3:return "沙地"
 return TYPES[t]
func good(k,t):
 return (k==0 and t==0) or (k==1 and t==1) or (k==2 and t==2)
func factor(k,t):
 if k not in RAW:return 1.0
 return .5 if t==4 else (1.30 if good(k,t) else 1.0)
func bonus(k,t):
 if factor(k,t)<1:return "   产出 -50%"
 if good(k,t):return "   产出 +30%"
 return ""
func name(k):
 if k>=100:return "首都奇观"
 return g.BUILD[k] if k<10 else g.TROOP[k-10]
func places(c,k):
 var a=[]
 for j in g.LOTS.size():
  if c.plots[j]==-1 and g.site_error(c,g.plot(c,j))=="":a.append(j)
 a.sort_custom(func(i,j):return weight(c,i,k)>weight(c,j,k))
 return a
func weight(c,i,k):
 return factor(k,c.land[i])*10.0+(.1 if i==k else 0.0)
func can_add(c,k):
 return k in RAW and c.plots.count(k)+g.pending(c,k)<3 and not places(c,k).is_empty()
func prepare(c):
 g.industry.prepare(c)
 c.merge({newborn=0,invested=0.0,positions=[],hunger=0.0,odd=0,works=[],people=[],plots=[],land=[],jobs=[0,0,0],live=[0,0,0],actual=[0.0,0.0,0.0],commute=0,rest=0,eyes=0,jobsite=-1,output=[0.0,0.0,0.0],pasture=[],veins=[],food_delta=0.0,growth=0.0})
 for j in g.LOTS.size():
  var k=-1
  if j<10 and j!=4 and c.build[j]>0:k=j
  c.positions.append(c.p+(g.CAP_LOTS[j] if c.idx<7 else g.LOTS[j]))
  c.plots.append(k)
  c.land.append(soil(g.plot(c,j)))
 # 初始农场优先落在正常耕地。交换空地坐标，保留地块属性。
 if c.build[0]>0 and c.land[0]==4:
  for i in c.plots.size():
   if c.plots[i]!=-1 or c.land[i]==4 or g.terrain(c.positions[i]) in [1,4,6,8]:continue
   var original=c.positions[0]
   c.positions[0]=c.positions[i]
   c.positions[i]=original
   c.land[0]=c.land[i]
   c.land[i]=4
   break
 for i in 12:
  var p=c.p+Vector2.from_angle(i*TAU/12)*220
  if g.terrain(p) in [1,4,6]:continue
  if soil(p)==1 or g.terrain(p)==7:c.pasture.append(p)
  if soil(p)==2 or g.terrain(p)==6:c.veins.append(p)
 sync_people(c)
 var j=0
 for k in 3:
  for n in c.workers[k]:
   var a=c.people[j]
   a.mode=2
   a.job=k
   a.site=k
   a.due=s.t+2+(j*17)%36
   j+=1
 shift(c)
func sync_people(c):
 while c.people.size()<c.pop:
  s.serial+=1
  c.people.append({id=s.serial,hp=50.0,em=10,mode=0,job=-1,site=-1,at=s.t,due=s.t,origin=c.p,goal=c.p,vision=false,work=0,fortune=0.0,chance=0.0})
 if c.people.size()>c.pop:c.people.resize(c.pop)
func walk(a,mode,src,dst):
 a.mode=mode
 a.origin=src
 a.goal=dst
 a.at=s.t
 a.due=s.t+maxf(1.0,src.distance_to(dst)/randf_range(31,45))
func location(a):
 return a.origin.lerp(a.goal,clampf((s.t-a.at)/maxf(.01,a.due-a.at),0,1))
func clear_job(a):
 a.job=-1
 a.site=-1
 a.mode=0
 a.due=s.t
func shift(c):
 sync_people(c)
 var slots=[[],[],[]]
 for i in c.plots.size():
  var k=c.plots[i]
  if k in [0,1,2]:slots[k].append(i)
 var staff={}
 var assigned={}
 var live=[0,0,0]
 var sent=[0,0,0]
 var actual=[0.0,0.0,0.0]
 var reserve=[]
 var resting=0
 var eyes=0
 var transit=0
 for a in c.people:
  if a.vision:eyes+=1
  if a.due<=s.t:
   match a.mode:
    1:
     a.mode=2
     a.due=s.t+randf_range(32,52)
    2:walk(a,3,g.plot(c,a.site),c.p)
    3:
     a.mode=4
     a.due=s.t+randf_range(4,8)
    4,6:
     var rest=a.mode==4
     clear_job(a)
     if rest and randf()<.26:g.wild.stroll(c,a,c.p,1)
    5:
     a.mode=7
     a.origin=a.goal
     a.due=s.t+randf_range(2,6)
    7:
     if a.get("stops",0)<=0 or not g.wild.stroll(c,a,a.goal,0):walk(a,6,a.goal,c.p)
  if a.mode==0:
   reserve.append(a)
   continue
  if a.mode==4:resting+=1
  if a.mode not in [1,2]:continue
  var k=a.job
  if sent[k]>=c.workers[k]:
   walk(a,3,g.plot(c,a.site) if a.mode==2 else location(a),c.p)
   continue
  sent[k]+=1
  assigned[a.site]=assigned.get(a.site,0)+1
  if a.mode==1:
   transit+=1
   continue
  a.work+=1
  if not a.vision and a.work%30==0:
   a.chance=clampf(.0015+a.fortune+a.work*.000009+(g.tech_tree.resident_awaken_bonus(c.f) if c.f<8 else 0),.001,.045)
   if randf()<a.chance:
    a.vision=true
    if c.f==s.who:g.note(g.CAPS[c.idx]+" · 居民 #%d 觉醒神之眼，岗位效率 +65%%"%a.id,false)
   else:a.fortune+=.0006
  staff[a.site]=staff.get(a.site,0)+1
  live[k]+=1
  actual[k]+=factor(k,c.land[a.site])*(1.65 if a.vision else 1.0)
 for k in 3:
  if slots[k].is_empty():continue
  while sent[k]<c.workers[k] and not reserve.is_empty():
   var a=reserve.pop_back()
   a.job=k
   a.site=slots[k][0]
   for slot in slots[k]:
    if assigned.get(slot,0)<assigned.get(a.site,0):a.site=slot
   assigned[a.site]=assigned.get(a.site,0)+1
   walk(a,1,c.p,g.plot(c,a.site))
   sent[k]+=1
   transit+=1
 for a in reserve:
  if randf()<.058:g.wild.stroll(c,a,c.p,randi_range(0,2))
 c.live=live
 c.actual=actual
 c.commute=transit
 c.rest=resting
 c.eyes=eyes
func farm_slots(c):
 return 8*c.build[0]+(4 if c.idx<7 and c.build[0]>0 else 0)
func balance(c,a):
 # 预留换班人口。平民生产不再等同于名义岗位。
 var low=a.r[1]<maxf(60,a.demand*g.DAY*2) or c.stock[1]<2*c.pop
 # 农业产粮方针保证农工比例；工业产能方针压低农工占比。
 var farm=mini(farm_slots(c),ceili(c.pop*(.60 if low or c.policy==2 else (.38 if c.policy==3 else .44))))
 for k in 3:
  if c.build[k]==0:c.workers[k]=0
 # 军事要塞方针压缩总在岗比例，给练兵留人。
 var cap=maxi(1,int(c.pop*(.72 if c.policy==4 else .80)))
 while c.workers[0]+c.workers[1]+c.workers[2]>cap:
  var k=1 if c.workers[1]>=c.workers[2] else 2
  if c.workers[k]==0:k=0
  c.workers[k]-=1
 if c.policy!=2 and not low and a.cover>3*g.DAY and c.prior==0 and c.workers[0]>ceili(c.pop*.44) and int(s.t)%6==0:
  c.workers[0]-=1
  var dst=1 if c.workers[1]<c.workers[2] else 2
  if c.build[dst]>0:c.workers[dst]+=1
 if (low or c.prior==0) and c.build[0]>0 and c.workers[0]<farm:
  for i in 3:
   if g.idle(c)<=c.pop-cap:
    var from=1 if c.workers[1]>=c.workers[2] else 2
    if c.workers[from]==0:break
    c.workers[from]-=1
   c.workers[0]+=1
   if c.workers[0]>=farm:break
 if g.idle(c)>c.pop-cap:
  c.waiting+=1
  if c.waiting>=10:
   c.waiting=0
   var k=c.prior-1
   if k<0 or c.build[k]==0:k=0 if c.workers[0]<farm else (1 if c.workers[1]<=c.workers[2] else 2)
   for n in 3:
    var j=(k+n)%3
    if c.build[j]>0:
     c.workers[j]+=1
     break
func on_complete(c,k):
 if k in RAW:
  c.plots[c.jobsite]=k
  c.jobsite=-1
  if k<3 and c.workers[k]==0:
   c.workers[k]=mini(g.idle(c),ceili(c.pop*(.45 if k==0 else .16)))
 elif k!=4 and k<10:c.plots[c.jobsite]=k
func provisions():
 for f in 8:
  var a=s.n[f]
  a.demand=0.0
  for c in g.homes(f):a.demand+=c.pop/g.DAY
  a.demand+=(g.troops(f).size()*3.0+g.trade.extras(f))/g.DAY
  a.cover=a.r[1]/maxf(.01,a.demand)
func refine(c,a):
 # 晶核工坊（ind_3）：在岗冶矿厂每 5 天产出 1 枚元素结晶。
 # 科技：机关枢纽工坊（ind_5）效率 ×1.5；结晶精炼流水线（ind_6）周期 −25%；荒芒能量核（u_fon_3）周期减半。
 if c.f!=s.who or not g.tech_tree.crystal_unlocked(c.f) or c.live[2]<=0:return
 var cycle=5.0*g.DAY*g.tech_tree.crystal_cycle_mult(c.f)
 var rate=(1.5 if g.tech_tree.has(c.f,"ind_5") else 1.0)
 a.ore_progress+=mini(c.live[2],c.build[2])*rate
 while a.ore_progress>=cycle:
  a.ore_progress-=cycle
  s.crystals+=1
  # 尤里卡：累计产出 5 枚元素结晶 → 结晶精炼流水线（ind_6，条件码 crystal_5）。
  g.tech_tree.trigger_eureka(s.who,"crystal_5")
func vision(u):
 if u.f>=8 or u.vision or u.kind not in ["army","envoy","cart","scholar","settler","officer"]:return
 if g.crises.no_awaken(u.f):return
 if g.crises.no_awaken(u.f):return
 if s.t<u.roll:return
 u.roll=s.t+15
 var a=s.n[u.f]
 var battle=u.angry+12>s.t and u.angry>0
 var service=minf(.025,(s.t-u.born)*.00004)
 var base_chance=.008+service+g.tech_tree.awaken_bonus(u.f)+minf(.08,(u.get("level",1)-1)*.018+u.xp*.001)+(.055 if battle else 0)+(.02 if u.morale>85 else 0)+u.fortune
 if u.get("elite",false):base_chance*=2.0
 u.chance=minf(.64 if u.get("elite",false) else .32,base_chance)
 var am=g.crises.awaken_mult(u.f)
 if am>1.0:u.chance=minf(.75,u.chance*am)
 # 愿望瞬间：残血守城或对抗执政/深渊时，神之眼觉醒概率 ×3（上限 75%）。
 var wish=false
 if u.hp<float(u.maxhp)*0.4:wish=true
 elif s.t-float(u.get("hit_at",-99.0))<2.0 and (int(s.get("bosses",0))>0 or float(u.get("angry",0.0))>s.t):wish=true
 if wish:u.chance=minf(.75,u.chance*3.0)
 if randf()<u.chance:
  g.awaken(u)
  u.em+=45
 else:u.fortune=minf(.08,u.fortune+.003)

func convoy(f):
 for u in s.units:
  if u.kind=="settler" and u.hp>0 and u.f==f:return u
 return null
func embark(c):
 var f=c.f
 if f>=8:return
 if g.homes(f).size()>=8:
  if f==s.who:g.hint("已拥有 8 座或更多城市，不能派出拓城队")
  return
 if convoy(f)!=null:
  if f==s.who:g.hint("已有一支拓城队在外")
  return
 if c.pop<40:
  if f==s.who:g.hint("至少需要 40 名居民，出发后保留 8 人")
  return
 if not g.pay(f,CARGO):return
 g.reconcile(f)
 sync_people(c)
 var u=g.spawn(f,c.p+Vector2(36,23),"settler")
 u.base=c.idx
 u.payload=CARGO.duplicate()
 u.people=[]
 for i in 32:
  var a=c.people.pop_back()
  clear_job(a)
  u.people.append(a)
 g.lose(c,32)
 u.order=1 if f==s.who else 2
 u.retry=s.t
 if f==s.who:g.note("拓城队已随行 · 距离己方城市 600 至 2350 可建城")
func transfer(c):
 if c.f!=s.who:return
 g.reconcile(c.f)
 for j in 4:
  for other in g.homes(c.f):
   if other.idx==c.idx:continue
   var amount=minf(other.stock[j],maxf(0,CARGO[j]-c.stock[j]))
   other.stock[j]-=amount
   c.stock[j]+=amount
 g.hint("已从其他城市调拨可用物资，国库总量不变")
func check(f,p):
 if g.homes(f).size()>=8:return "已达到 8 城上限"
 if p.x<300 or p.y<300 or p.x>g.SIZE.x-300 or p.y>g.SIZE.y-300:return "过于靠近世界边缘"
 var own=g.closest(p,g.homes(f))
 if own==null or own.p.distance_to(p)>MAX_DIST:return "距己城超过 2350"
 for c in s.cities:
  if c.p.distance_to(p)<maxf(MIN_DIST,g.core_radius(c)+300):return "距离已有城市太近"
 for z in s.spots:
  if not z.done and z.p.distance_to(p)<300:return "避开遗迹、宝箱、天钉和巢穴"
 # 检查覆盖圆内每一格，城内道路也不能落在河湖上。
 for i in range(-14,15):
  for j in range(-14,15):
   if i*i+j*j<=200 and g.terrain(p+Vector2(i,j)*20) in [1,4,6,8]:return "辖区需要连续陆地"
 return ""
func colonize(u):
 if u==null or u.hp<=0:return false
 var f=u.f
 var p=u.p.round()
 var problem=check(f,p)
 if not problem.is_empty():
  if f==s.who:g.hint(problem)
  return false
 var idx=s.cities.size()
 var ordinal=s.n[f].founded
 var prefix=["风铃","石榴","落樱","翠叶","蓝泉","霞火","银霜","星芒"][f]
 var title=prefix+["镇","谷","堡","湾","岭","原"][ordinal%6]+(str(1+ordinal/6) if ordinal>=6 else "")
 if f<7:
  for proposed in g.POOL[f]:
   if proposed not in g.CAPS:
    title=proposed
    break
 while title in g.CAPS:title+="新"
 var c={idx=idx,title=title,p=p,f=f,pop=32,cap=30,mood=75.0,hp=1000.0,maxhp=1000.0,build=[0,0,0,0,0,0,0,0,0,0],stock=u.payload.duplicate(),militia=0,task=-1,clock=0.0,workers=[0,0,0],waiting=0.0,birth=0.0,prior=0,fire=0.0,occupied=0.0,policy=0 if f==s.who else 1,record="新城初立",reports=[],aid_time=0.0,last_order=-1.0}
 s.n[f].founded+=1
 for j in 4:s.n[f].r[j]+=u.payload[j]
 s.cities.append(c)
 # 尤里卡统计：建立新城（u_trav_1 trav_city_1）。
 s.n[f].stat_founded=int(s.n[f].get("stat_founded",0))+1
 g.CAPS.append(title)
 c.people=u.people
 prepare(c)
 baseline(c)
 g.tech_tree.sync_city(c)
 u.people=[]
 u.payload=[]
 u.hp=0
 g.add_connection(c)
 g.define_borders()
 g.note(title+"建成 · 32 人，先建农场与住宅",f==s.who,f==s.who)
 return true
func settle_move(u,dt):
 if u.f==s.who:
  if u.order==1:
   var h=g.player
   var dist=u.p.distance_to(h.p)
   if dist>38:u.dest=h.p+h.p.direction_to(u.p)*27
   else:u.dest=u.p
   g.walk(u,u.dest,dt,310 if dist>135 else 140)
  else:u.walk=false
  return
 if u.p.distance_to(u.dest)<3 and u.retry<=s.t:
  if u.dest!=u.home and colonize(u):return
  u.retry=s.t+8
  var best=-INF
  for i in 32:
   var p=(u.home+Vector2.from_angle(randf()*TAU)*randf_range(830,2030)).round()
   if check(u.f,p)!="":continue
   if g.in_range(p,660).any(func(v):return v.f>=8 and v.kind in ["beast","den"]):continue
   var score=0.0
   for k in 8:score+=[4,2,2,1,-2][soil(p+Vector2.from_angle(k*PI/4)*160)]
   if score>best:
    best=score
    u.dest=p
 g.walk(u,u.dest,dt,115)
func govern(u):
 if u.ice>s.t:return
 var f=u.f
 var cs=g.homes(f)
 if cs.is_empty():return
 var c=g.closest(u.p,cs)
 if c.p.distance_to(u.p)<240:
  u.hp=minf(u.maxhp,u.hp+8)
  c.mood=minf(100,c.mood+.12)
 if g.wild.protect(u,cs):return
 if u.life>s.t:return
 u.life=s.t+randf_range(15,24)
 var target=cs[0]
 var priority=-INF
 for z in cs:
  var need=100-z.mood+randf_range(0,20)+(40 if s.t-z.fire<15 else 0)+(10 if z.task>=0 else 0)
  if need>priority:
   priority=need
   target=z
 u.base=target.idx
 u.dest=target.p+Vector2(-40,30)
 var a=s.n[f]
 if s.t>110+f*15 and cs.size()<8 and a.r[1]>260 and a.r[0]>160 and convoy(f)==null:
  var source=cs[0]
  for z in cs:
   if z.pop>source.pop:source=z
  if source.pop>=44 and source.mood>=55 and not cs.any(func(city):return city.pop<12 or city.fire>0 and s.t-city.fire<25):
   if a.r[2]>=CARGO[2] and a.r[3]>=CARGO[3]:embark(source)
func muster(units):
 if units.is_empty():
  g.hint("没有可归队的部队")
  return
 var faction=units[0].f
 var cities=g.homes(faction)
 if cities.is_empty():
  g.hint("没有可驻防的城市")
  return
 var loads={}
 var moved=0
 var roster={}
 for u in units:roster[u.uid]=true
 for c in cities:
  loads[c.idx]=g.pending(c,10)+g.pending(c,11)
 for u in g.troops(faction):
  if not roster.has(u.uid) and loads.has(u.base):loads[u.base]+=1
 units.sort_custom(func(a,b):return a.uid<b.uid)
 for u in units:
  var best=null
  var score=INF
  for c in cities:
   if loads[c.idx]>=g.beds(c):continue
   var weight=(loads[c.idx]+1.0)/(1.4 if c.idx<7 else 1.0)+minf(1.5,u.p.distance_to(c.p)/8000.0)
   if weight<score:
    best=c
    score=weight
  if best==null:
   u.base=-1
   continue
  moved+=1
  var n=loads[best.idx]
  loads[best.idx]+=1
  u.returning=true
  u.member=false
  u.lock_city=-1
  u.lock_uid=-1
  u.assist=false
  u.escort=-1
  u.base=best.idx
  u.order=3
  u.manual=true
  u.route_points=[]
  u.home=best.p+Vector2.from_angle(.95+n*2.4)*(78+27*(n%4))
  u.dest=u.home
 if faction==s.who:g.hint("已调配 %d 队返回驻防"%moved+(" · 剩余 %d 队暂无空位"%(units.size()-moved) if moved<units.size() else ""))
