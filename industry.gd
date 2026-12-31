extends RefCounted
# 功能建筑类型：农场 / 伐木场 / 冶矿厂 / 兵营 / 研究所（住宅、城墙不占功能用地）。
const TYPES=[0,1,2,5,7]
var g
func bind(game):
 g=game
 for c in g.s.cities:
  prepare(c)
  var ordinals=c.build.duplicate()
  for w in c.works:
   if w.kind<10:ordinals[w.kind]+=1
   if w.has("total"):continue
   var old=60.0*w.cost if w.cost>0 else 13.0/(1+c.build[5]*.25)
   w.total=price(w.kind,ordinals[w.kind] if w.kind<10 else 1)
   w.time=w.total*clampf(w.time/old,0,1)
   w.cost=int(w.kind<10)
func prepare(c):
 c.merge({shifts=[],labor=0.0})
func limit(c):
 var extra=0
 # 须弥专属「赤王古机关矩阵」（u_sum_3）：每座城市额外 +2 功能用地。
 if c.f>=0 and c.f<8 and g.get("tech_tree")!=null:extra+=g.tech_tree.land_bonus(c.f)
 return 4+floori(c.pop/10.0)+(3 if c.idx<7 else 0)+extra
func used(c):
 var n=0
 for k in TYPES:n+=c.build[k]+g.pending(c,k)
 return n
func title(c):
 var b=c.build
 if b[5]>=3 and b[4]>=3:return "军事要塞"
 if b[0]>=3 and c.policy==2:return "农业重镇"
 if b[1]+b[2]>=4 and c.policy==3:return "工业重镇"
 if b[5]>=3 and c.policy==4:return "军事重镇"
 if c.policy==5 and g.s.units.any(func(u):return u.kind=="cart" and u.get("base",-1)==c.idx and u.get("partner",c.f)!=c.f and u.target>=0 and u.hp>0):return "商贸中心"
 if b[7]>=3:return "科研中心"
 return "大都会" if c.pop>=100 else ""
# 统一城市方针的产出修正（索引对应 court.POLICY 0..6）。
func harvest(c):return [1,1,1.10,1.25][mini(3,c.build[0])]*[1.0,1.0,1.25,0.80,1.0,1.0,1.0][clampi(int(c.policy),0,6)]
func growth(c):
 var m=(1.15 if c.build[0]>=3 else 1.0)*(1.20 if c.policy==2 else 1.0)*g.tech_tree.growth_mult(c.f)
 # 国策人口增长加成（national_focus growth_mult 持续修正）。
 if g.get("focus_tree")!=null:
  var fg=float(g.focus_tree.mod("growth_mult",c.f))
  if fg>0.0:m*=1.0+fg
 return m
func output(c):return (1.0+.1*maxi(0,c.build[1]+c.build[2]-2))*[1.0,1.0,0.85,1.25,1.0,0.85,1.0][clampi(int(c.policy),0,6)]
func train(c,u):
 var b=c.build[5]
 if b>=2:u.morale+=5
 u.training_atk=u.get("training_atk",0)+(5 if b>=4 else (3 if b>=3 else 0))
 if b>=5:
  u.maxhp+=20
  u.hp+=20
func mood(c):
 return 1.15 if c.mood>=90 else (1.0 if c.mood>=70 else (.9 if c.mood>=50 else (.75 if c.mood>=30 else (.5 if c.mood>=10 else .25))))
func labor(c,staff=null):
 var totals=[0,0,0]
 var result=0.0
 for i in c.plots.size():
  var k=c.plots[i]
  if k not in [1,2]:continue
  var count=staff.get(i,0) if staff!=null else float(c.workers[k])/maxi(1,c.build[k])
  result+=[5,3,2][mini(2,totals[k])]*g.towns.factor(k,c.land[i])*minf(1,count*.25)
  totals[k]+=1
 return result
func sample(c,staff):
 var n=labor(c,staff)
 c.shifts.append(n)
 c.labor+=n
 if c.shifts.size()>30:c.labor-=c.shifts.pop_front()
func average(c):return c.labor/c.shifts.size() if not c.shifts.is_empty() else labor(c)
func power(c):
 if c.f>=8 or c.pop<=0:return 0.0
 var n=c.build[1]+c.build[2]
 var base=(15+.25*mini(c.pop,40)+average(c))*mood(c)*(1.15 if c.policy==3 else 1.0)*(1.15 if n>=6 else (1.1 if n==5 else 1.0))
 # 枫丹 · 发条律庭枢纽：全国城市日生产力 +25%
 if c.f==g.s.who and g.progression.wonder_active(4):base*=1.25
 # 晶核工坊（ind_3）：全国生产力 +20%；国策永久加成：全国生产力。
 base*=g.tech_tree.productivity_mult(c.f)*g.focus_tree.production_mult(c.f)
 return base
func price(k,n):
 if k>=10:return 20.0 if k==10 else 25.0
 if k<3:return float([45,60,75][k]*n)
 if k==4:return 120.0+60*(n-1)
 return {3:60.0,5:90.0,7:150.0}[k]*(1+.2*(n-1))
func rate(c,k):
 var f=c.f
 if f>=8:return 0.0
 var p=power(c)/g.DAY
 var bonus=.65 if g.alive(0) else 1.0
 if g.s.who==2 and f==2 and k in [5,10,11]:bonus*=1.5
 if k>=10 and k<17:
  # 军事要塞：训练速度 +25%；军阵操典（mil_2）等科技训练加成与国策 train_speed 修正。
  bonus*=[0,1,1.2,1.35,1.45,1.5][c.build[5]]*(1.25 if c.policy==4 else 1.0)*g.tech_tree.train_speed_mult(f)
  if g.get("focus_tree")!=null:
   var ft=float(g.focus_tree.mod("train_speed",f))
   if ft>0.0:bonus*=1.0+ft
  return minf(2.5,sqrt(p)*bonus*g.wild.impairment(c,5))
 # 水车锯木（ind_1）：全国施工与建造速度 +20%；国策建造速度加成。
 bonus*=g.tech_tree.build_speed(f)*g.focus_tree.build_mult(f)*(1.4 if f==4 else 1.0)
 if g.court.trait_at(c)=="craft":bonus*=1.0+0.15*g.court.trait_power(c)
 # 军事要塞：民用施工（非城墙/兵营）−20%。
 if c.policy==4 and k not in [4,5]:bonus*=.8
 return p*bonus
func speed(c,w):
 if w.hold:return 0.0
 var v=rate(c,w.kind)
 if w.cost==0:return v
 var n=g.work_used(c)
 if n<2:return v
 if w.get("urgent",false):return v*.75
 for j in c.works:
  if not j.hold and j.get("urgent",false) and j.cost>0:return v*.25/(n-1)
 return v/n
func eta(c,w):
 var v=speed(c,w)
 return ceili(w.time/v) if v>0 else 0
func adjust(c,i,action):
 if i<0 or i>=c.works.size():return
 var w=c.works[i]
 match action:
  "pause":w.paused=not w.get("paused",false)
  "rush":
   var flag=not w.get("urgent",false)
   for t in c.works:
    if t.cost==w.cost:t.urgent=false
   w.paused=false
   w.urgent=flag
   if flag:
    c.works.push_front(c.works.pop_at(i))
  "cancel":
   # 首都奇观：按未完成进度退还 金/木/矿
   if w.kind==g.progression.WONDER_KIND:
    var frac=clampf(w.time/maxf(0.001,w.total),0,1)
    for j in 4:g.s.n[c.f].r[j]+=float(g.progression.WONDER_COST[j])*frac
    c.works.remove_at(i)
    g.sync_work(c)
    return
   if w.cost==0 and c.pop>=c.cap:
    g.hint("住房已满，无法安置退训居民")
    return
   var cost=g.expense(w.kind)
   for j in 4:g.s.n[c.f].r[j]+=cost[j]*clampf(w.time/w.total,0,1)
   if w.cost==0:
    c.pop+=1
    g.towns.sync_people(c)
   c.works.remove_at(i)
   if w.kind<10:
    var replacement=null
    for task in c.works:
     if task.kind==w.kind and task.total>w.total and (replacement==null or task.total>replacement.total):replacement=task
    if replacement!=null:
     replacement.time=maxf(.001,w.total-(replacement.total-replacement.time))
     replacement.total=w.total
   g.reconcile(c.f)
 g.sync_work(c)
func demolish(c,k):
 if k not in TYPES or c.build[k]<1 or g.pending(c,k)>0:return false
 if k==5 and (g.slots_used(c)>g.beds(c)-5 or (c.build[k]==1 and (g.pending(c,10)+g.pending(c,11)>0))):return false
 var site=c.plots.rfind(k)
 if site<0:return false
 for a in c.people:
  if a.site==site:g.towns.clear_job(a)
 if c.has("damage"):c.damage.erase(site)
 c.plots[site]=-1
 c.build[k]-=1
 if k<3:c.workers[k]=mini(c.workers[k],c.build[k]*8)
 c.shifts.clear()
 c.labor=0.0
 for j in [2,3]:g.s.n[c.f].r[j]+=.5*g.expense(k)[j]
 g.reconcile(c.f)
 return true
