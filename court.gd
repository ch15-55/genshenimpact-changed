extends RefCounted

const Rules=preload("res://talent_rules.gd")
const POSTS=["随行","总督"]
var pool=[]
const PLAN=["手动管理","均衡发展","保障粮食","优先征兵","商贸理财","安抚满意度","前线防御"]
const DESC=["由你安排工单，紧急时也不代管。","按缺口补足生产、住宅与驻防。","调拨农工，扩建农场，保留军粮。","优先建设兵营并补足野战军。","扩建林场，保留至少 120 金。","扩充住宅、拨粮安民、减轻税负。","扩建城墙，训练守城部队。"]
const PATH=["自由港","联合商路","万国商会","卫戍军","兵工总署","钢铁长城"]
const EFFECT=["税收 +20%","商队售价 +30%","科研 +40%","训练速度 +35%","部队伤害 +20%","城防炮伤害翻倍"]
var g
var s:
 get:return g.s
var heroes=[]
var advisors={}
func bind(game):
 g=game
 pool=Rules.roster(s.who)
 heroes.clear()
 advisors.clear()
 if s.has("edition"):
  for u in s.units:
   if u.kind=="officer":heroes.append(u)
  heroes.sort_custom(func(a,b):return a.pid<b.pid)
  refresh()
  return
 s.edition=91
 s.open_slots=0
 s.next_arrival=18.0
 s.cooldown={}
 s.started={}
 s.pacts={}
 for k in s.wars:s.started[k]=s.t
 for k in s.friends:s.pacts[k]=s.t+180
 for i in 9:
  var a=s.n[i]
  a.merge({branch=-1,progress=0,policy_time=0.0,science=a.auto,levy=a.auto,guard=i!=s.who,report=[],net=[0,0,0,0],last=a.r.duplicate(),message="暂时没有新政令",border=0.0})
 for c in s.cities:
  c.plan=0 if c.f>=8 or not s.n[c.f].auto else 1
  c.record="等待第一份政报"
  c.aid_time=0.0
  c.last_order=-1.0
 refresh()

func officer(slot):
 for h in heroes:
  if h.f==s.who and h.pid==slot:return h
 return null

func available(enlisted):
 var result=[]
 for slot in s.open_slots:
  if (officer(slot)!=null)==enlisted:result.append(slot)
 return result

func arrivals():
 if s.open_slots>=pool.size() or s.t<s.next_arrival or s.route==2:return
 if s.who==7 and g.homes(7).is_empty():return
 var p=pool[s.open_slots]
 s.open_slots+=1
 s.next_arrival=s.t+clampf(floorf(s.limit/72.0)*6,24,180)
 g.note("可招募 · "+p.name+"（"+p.trait_name+"）",true,true,g.seat(s.who))

func hire(slot):
 if slot<0 or slot>=s.open_slots or officer(slot)!=null or s.route==2:return false
 if not g.pay(s.who,[60]):return false
 var data=pool[slot]
 var h=g.spawn(s.who,g.player.p+Vector2(15,0),"officer")
 h.merge({pid=slot,profile=data.id,post=0,city=-1,ready=false,rank=1,renown=0,wounds=0.0,history=[],skill_time=0.0})
 h.maxhp=331.25 if s.who==4 else 265.0
 h.hp=h.maxhp
 h.tag=data.name
 h.vision=true
 heroes.append(h)
 chronicle(h,"应邀加入 · "+data.trait_name)
 g.note(h.tag+" 已加入，可派往城市担任总督")
 g.wild.teach("talent")
 return true

func stationed(index):
 for h in heroes:
  if h.post==1 and h.city==index and h.f==s.who:return h
 return null

func trait_at(c):
 var h=advisors.get(c.idx)
 return pool[h.pid].trait_id if h!=null and h.f==c.f and h.ready and h.wounds<=0 else ""

func trait_power(c):
 var h=advisors.get(c.idx)
 if h==null or h.f!=c.f or not h.ready or h.wounds>0:return 1.0
 return 1.0+0.03*float(maxi(1,int(h.rank))-1)

func aura_kind(h):
 if h==null or h.pid<0 or h.pid>=Rules.TRAIT_TABLE.size():return ""
 var tid=str(Rules.TRAIT_TABLE[h.pid][0])
 match tid:
  "martial":return "war"
  "harvest","care":return "farm"
  "craft","industry","scholar":return "craft"
  "trade":return "trade"
  "defense":return "defense"
 return ""

func aura_desc(pid):
 match pid:
  0:return "尚武：180px 内友军攻击 +8%~+20%，击杀回复士气"
  1,6:return "务农/仁政：180px 内友军每秒回复 3~7 生命，行军粮耗 -25%"
  2,7:return "营造/工匠：180px 内反应增伤与冷却缩减（+16%~+28%）"
  3:return "商贸：击杀金币 +50%，附近友军护盾效率 +25%"
  4:return "博学（随行按营造计）：180px 内反应增伤与冷却缩减"
  5:return "固守：每 14 秒为主角与友军施加 40~100 岩盾"
 return ""

func office_desc(pid):
 match pid:
  0:return "练兵攻击 +10（随等级每级 +3%）"
  1:return "农业产粮 +20%（每级 +3%）"
  2:return "建筑施工 +15%（每级 +3%）"
  3:return "税收 +15%（每级 +3%）"
  4:return "科研贡献 +20%（每级 +3%）"
  5:return "城防伤害 +20%（每级 +3%）"
  6:return "每日满意度 +2（随等级提升）"
  7:return "木材矿石 +15%（每级 +3%）"
 return ""

# 只把本城的合法选项交给规则模块，最终下单及国库扣费统一走游戏队列。
func administer(c,threat):
 var trait_id=trait_at(c)
 if trait_id=="" or c.f!=s.who or c.plan==0:return
 var count=0
 for u in g.troops(c.f):
  if u.base==c.idx and u.order==0 and not u.assist:count+=1
 var b=c.build.duplicate()
 var snapshot={f=c.f,pop=c.pop,cap=c.cap,mood=c.mood,build=b,stock=s.n[c.f].r,treasury=s.n[c.f].r,
  garrison=count,danger=threat,food_delta=c.output[0],build_busy=c.works.any(func(w):return w.cost>0),
  train_busy=c.works.any(func(w):return w.cost==0)}
 var opts=[]
 for k in g.KINDS+[10,11]:
  if k in g.industry.TYPES and g.industry.used(c)>=g.industry.limit(c):continue
  if k in range(10,17):
   if snapshot.train_busy or k>11:continue
  else:
   if snapshot.build_busy or g.weight(c,k)>g.capacity(c):continue
   if k<10 and c.build[k]>=5:continue
   if k in g.towns.RAW and not g.towns.can_add(c,k):continue
  opts.append({kind=k,price=g.expense(k)})
 var choice=Rules.decide(snapshot,opts,trait_id)
 var task_id=choice.kind
 if task_id<0:
  c.record=choice.reason
  return
 if g.queue(c,task_id,-1,true):
  report(c.f,c,choice.reason+" · "+g.towns.name(task_id))

func chronicle(u,msg):
 u.history.push_front("第 %d 日   "%(int(s.t/g.DAY)+1)+msg)
 if u.history.size()>14:u.history.pop_back()
func station(index):return s.cities[index].p
func refresh():
 advisors.clear()
 for h in heroes:
  if h.post>0 and h.ready and h.wounds<=0:advisors[h.city]=h
func train(h,points):
 if h.rank>=5:return
 h.renown+=points
 if h.renown>=60:
  h.renown-=60
  h.rank+=1
  h.maxhp+=24
  h.hp=minf(h.maxhp,h.hp+24)
  chronicle(h,"晋升至 "+str(h.rank)+" 级")
  if h.f==s.who:g.note(h.tag+" 晋升至 "+str(h.rank)+" 级")
func assign(h,role,index):
 if h==null or role not in [0,1] or h.f!=s.who or h.wounds>0:return
 if role>0:
  if index<0 or index>=s.cities.size() or s.cities[index].f!=s.who:
   g.hint("请先拥有一座城市")
   return
  for other in heroes:
   if other!=h and other.post>0 and other.city==index and other.f==h.f:
    g.hint("一城一职，请先召回"+other.tag)
    return
 if role==h.post and (role==0 or index==h.city):return
 if h.post==1 and h.city>=0:s.cities[h.city].plan=h.get("previous_plan",0)
 if role==1:
  h.previous_plan=s.cities[index].plan
  s.cities[index].plan=1
 h.post=role
 h.city=index if role else -1
 h.ready=false
 h.dest=station(index) if role else g.player.p
 var msg="召回前线" if role==0 else ("派往"+g.CAPS[index]+"任"+POSTS[role])
 chronicle(h,msg)
 g.note(h.tag+" · "+msg)
 refresh()
func wound(h):
 h.hp=1
 h.wounds=32.0
 h.ready=false
 h.walk=false
 chronicle(h,"负伤休养 32 秒")
 if h.f==s.who:g.note(h.tag+" 负伤，暂离岗位")
 refresh()
func ceasefire(old,f):
 if old>=8 or f>=8 or old==s.who or f==s.who or not g.war(old,f):return
 # 全面休战覆盖参战的协防国，保留玩家自行发动的战争。
 for key in s.wars.duplicate():
  var i=int(key/10)
  var j=key%10
  if i!=s.who and j!=s.who and (i in [old,f] or j in [old,f]):
   s.wars.erase(key)
   s.cooldown[key]=s.t+maxf(110,s.limit*.20)
 s.n[old].truce=s.t+maxf(75,s.limit*.16)
 s.n[f].truce=s.t+maxf(55,s.limit*.095)
 g.note(g.NAMES[f]+"与"+g.NAMES[old]+"停战整补",false,false)
func displace(c,old):
 for h in heroes:
  if h.f!=old or h.city!=c.idx:continue
  h.ready=false
  h.city=-1
  h.post=0 if h.f==s.who else -1
  if h.post<0:h.f=8
  chronicle(h,g.CAPS[c.idx]+"失守，离开岗位")
  if h.f==s.who:g.note(h.tag+" 正从"+g.CAPS[c.idx]+"撤离")
 refresh()
func move(h,dt):
 if h.wounds>0:
  h.wounds=maxf(0,h.wounds-dt)
  if h.wounds<=0:
   h.hp=h.maxhp
   chronicle(h,"结束休养，恢复行动")
  return
 if h.post<0:return
 var riding=h.post==0
 if riding and h.f!=s.who:return
 h.dest=g.player.p+Vector2.from_angle(h.pid*2.4+.6)*38 if riding else station(h.city)
 if not riding and h.ready:return
 g.walk(h,h.dest,dt,96 if riding else 62)
 if not h.ready and h.p.distance_to(h.dest)<(30 if riding else 2):
  h.ready=true
  if not riding:
   h.p=h.dest
   h.walk=false
  refresh()
  var msg="已抵达前线" if riding else g.CAPS[h.city]+" · "+POSTS[h.post]+"到任"
  chronicle(h,msg)
  if h.f==s.who:g.note(h.tag+" · "+msg)
 if not riding or h.cd>0:return
 var victim=null
 var d2=85*85
 for v in g.around(h.p):
  var dd=h.p.distance_squared_to(v.p)
  if dd>d2 or v.hp<=0 or v.kind=="folk" or (v.kind=="officer" and (v.wounds>0 or v.post!=0)):continue
  if g.enemy(v.f,h.f):
   d2=dd
   victim=v
 if victim!=null:
  h.cd=1.15
  var dmg=18+h.rank*5
  if h.pid in [2,5]:dmg+=9
  g.hit(h,victim,dmg)
  if victim.hp<=0:
   train(h,18)
   chronicle(h,"协助击败"+g.NAMES[victim.f]+"部队")

func report(i,c,msg):
 var a=s.n[i]
 c.record=msg
 c.last_order=s.t
 a.message=msg
 a.report.push_front("第 %d 日   %s  ·  %s"%[int(s.t/g.DAY)+1,g.CAPS[c.idx],msg])
 if a.report.size()>12:a.report.pop_back()
func choose_path(i,branch):
 var a=s.n[i]
 if g.homes(i).is_empty():
  if i==s.who:g.hint("需要拥有城市才能制定国策")
  return
 if (a.branch!=-1 and branch!=a.branch) or a.progress>=3 or a.policy_time>0:return
 if not g.pay(i,[70+40*a.progress,0,30,15]):return
 a.branch=branch
 a.policy_time=25.0+15*a.progress
 if i==s.who:g.note("启动国策 · "+PATH[a.branch*3+a.progress])
func active(i,b,p):
 return i<8 and s.n[i].branch==b and s.n[i].progress>=p
func set_plan(c,k):
 c.plan=k
 c.prior=1 if k==2 else 0
 var a=s.n[c.f]
 a.auto=g.homes(c.f).any(func(z):return z.plan!=0)
 a.ai=minf(s.t+1.0,a.ai)
 report(c.f,c,"方针改为"+PLAN[k])
func all_plans(k):
 for c in g.homes(s.who):set_plan(c,k)
 g.me.science=k!=0
 g.me.levy=k!=0
 g.me.guard=k!=0
 g.hint("全国已采用"+PLAN[k]+"方针")
func housekeep():
 arrivals()
 for h in heroes:
  if h.post<0 or h.wounds>0:continue
  if h.post>0 or h.p.distance_to(g.player.p)<105:h.hp=minf(h.maxhp,h.hp+4)
  if h.ready and h.post>0 and int(s.t)%int(g.DAY)==0:train(h,6)
  if h.post==0 and h.ready:
   var kind=aura_kind(h)
   var lvl=clampf(float(h.rank),1.0,5.0)
   var near=g.player.p.distance_to(h.p)<=180.0
   if kind=="war":
    for u in s.units:
     if u.f==s.who and u.kind in ["hero","army"] and u.hp>0 and u.p.distance_to(h.p)<=180.0:
      u.atk_aura=maxf(float(u.get("atk_aura",0.0)),0.08+0.03*(lvl-1.0))
      u.aura_expire=s.t+2.0
   elif kind=="farm":
    if near:
     s.farm_aura_until=s.t+2.0
     for u in s.units:
      if u.f==s.who and u.kind in ["hero","army"] and u.hp>0 and u.p.distance_to(h.p)<=180.0:
       u.ration_save=s.t+2.0
       if u.kind=="army" and u.hp<u.maxhp:u.hp=minf(u.maxhp,u.hp+3.0+(lvl-1.0))
       elif u.kind=="hero" and u.hp<u.maxhp:g.battle.heal(u,3.0+(lvl-1.0))
       u.food=minf(75.0,u.food+1.0)
   elif kind=="craft":
    if near:
     s.craft_aura_until=s.t+2.0
     var capv=0.16+0.03*(lvl-1.0)
     if g.player.ec>s.t:g.player.ec=maxf(s.t,g.player.ec-1.0)
     if g.player.qc>s.t:g.player.qc=maxf(s.t,g.player.qc-1.0)
     g.player.reaction_bonus=minf(capv,float(g.player.get("reaction_bonus",0.0))+0.01)
     for u in s.units:
      if u.f==s.who and u.kind in ["hero","army"] and u.hp>0 and u.p.distance_to(h.p)<=180.0:
       u.reaction_bonus=minf(capv,float(u.get("reaction_bonus",0.0))+0.005)
   elif kind=="trade":
    if near:
     s.trade_aura_until=s.t+2.0
     s.trade_aura_shield=0.15+0.025*(lvl-1.0)
     s.trade_aura_gold=3.0+0.75*(lvl-1.0)
     for u in s.units:
      if u.f==s.who and u.kind=="army" and u.hp>0 and u.p.distance_to(h.p)<=180.0:
       u.morale=minf(100.0,u.morale+2.0)
   elif kind=="defense":
    if near and s.t>=float(s.get("def_aura_cd",0.0)):
     s.def_aura_cd=s.t+14.0
     var sv=40.0+15.0*(lvl-1.0)
     for u in s.units:
      if u.f==s.who and u.kind in ["hero","army"] and u.hp>0 and u.p.distance_to(h.p)<=180.0:
       g.battle.ward(u,sv,8.0)
 for i in 8:
  var a=s.n[i]
  if int(s.t)%int(g.DAY)==0:
   for j in 4:a.net[j]=a.r[j]-a.last[j]
   a.last=a.r.duplicate()
  if a.policy_time>0 and not g.homes(i).is_empty():
   a.policy_time-=1
   if a.policy_time<=0:
    a.progress+=1
    var title=PATH[3*a.branch+a.progress-1]
    g.note(g.NAMES[i]+"完成国策 · "+title,i==s.who,i==s.who)
  if s.t>=a.ai and ((i==s.who and not advisors.is_empty()) or a.auto or a.levy or a.science or a.guard or i!=s.who):
   a.ai=s.t+randf_range(7,11)
   think(i)
 for key in s.friends.duplicate():
  if s.t>=s.pacts.get(key,0):
   s.friends.erase(key)
   s.pacts.erase(key)
 for key in s.wars.duplicate():
  var i=int(key/10)
  var j=key%10
  var out=(g.homes(i).is_empty() and i!=s.who) or (g.homes(j).is_empty() and j!=s.who)
  var age=s.t-s.started.get(key,s.t)
  if out or (age>85 and i!=s.who and j!=s.who):
   s.wars.erase(key)
   s.cooldown[key]=s.t+maxf(150,s.limit*.15)
   s.n[i].truce=s.t+maxf(32,s.limit*.07)
   s.n[j].truce=s.t+maxf(32,s.limit*.07)
   g.note(g.NAMES[i]+"与"+g.NAMES[j]+"结束交战",false,s.who in [i,j])
 if int(s.t)%60==0 and s.threat>0:s.threat-=1

func task(i,c,k,reason):
 if k<10 and c.build[k]>=5:return false
 if k in g.towns.RAW and not g.towns.can_add(c,k):return false
 if c.plan==4 and s.n[i].r[0]<120+g.expense(k)[0] and s.n[i].r[1]>=75:return false
 if g.queue(c,k,-1,true):
  var label=g.towns.name(k)
  report(i,c,reason+" · "+label)
  return true
 return false

func manage(i,c,a,team,threat):
 var r=a.r
 if i!=s.who and c.focus==0:
  var rank=g.homes(i).find(c)
  var focus=[1,3,2,4][rank%4]
  if focus!=2 or c.build[0]>=2 or c.stock[1]>=c.pop*4:g.industry.choose(c,focus)
 var plan=c.plan
 var emergency=r[1]<80 or c.workers[0]<c.pop*.34
 if emergency and c.pop>5:
  var src=1 if c.workers[1]>=c.workers[2] else 2
  var shift=mini(c.workers[src],mini(6,maxi(0,ceili(c.pop*.52)-c.workers[0])))
  if shift>0:
   c.workers[src]-=shift
   c.workers[0]+=shift
   report(i,c,"转调 %d 人务农"%shift)
  if r[1]<40 and r[0]>=26:
   r[0]-=26
   r[1]+=32
   report(i,c,"应急购粮 32")
 if c.mood<(70 if plan==5 else 48) and s.t>=c.aid_time and r[1]>65:
  r[1]-=18
  c.mood=minf(100,c.mood+12)
  c.aid_time=s.t+26
  report(i,c,"开仓赈济 · 满意度 +12")
 if i!=s.who and not threat:
  var cities=g.homes(i)
  var colony=cities.filter(func(z):return z.build[0]==0)
  if not colony.is_empty() and c.idx!=colony[0].idx:return
  if cities.size()<8 and s.t>110 and a.r[1]>230 and g.towns.convoy(i)==null and cities.any(func(z):return z.pop>=36 and z.mood>=55 and z.build[0]>=2 and z.cap>=44) and not cities.any(func(z):return z.pop<12) and colony.is_empty():
   if r[2]<215 or r[3]<68 or r[0]<205 or c.pop>=36:return
  if g.towns.convoy(i)!=null and r[2]<100:return
 if g.work_used(c)>=g.capacity(c):return
 if c.build[0]==0:
  if g.pending(c,0)==0:task(i,c,0,"开垦农田")
  return
 if c.build[1]==0 and task(i,c,1,"建立林场"):return
 if c.build[2]==0 and task(i,c,2,"开采矿脉"):return
 if c.build[0]<2 and c.pop>=20 and task(i,c,0,"储粮增户"):return
 if emergency and task(i,c,0,"应对粮荒"):return
 if c.focus==1 and c.build[0]<3 and task(i,c,0,"农业扩建"):return
 if c.focus==2 and c.build[1]+c.build[2]<5 and task(i,c,1 if c.build[1]<=c.build[2] else 2,"工业扩建"):return
 if c.focus==3 and c.build[5]<3 and not threat and task(i,c,5,"扩充军营"):return
 if plan==2 and c.build[0]<3 and task(i,c,0,"保障供给"):return
 var defensive=threat or s.era>=3 or plan==6
 if defensive and c.build[4]<2 and task(i,c,4,"加固城防"):return
 var military=plan==3 or (i!=s.who and i in [2,5,6])
 var desired=(8 if military or defensive or s.threat>=20 else 5)
 if plan in [2,4,5] and not threat:desired=3
 if (i==s.who or c.focus!=1 or threat or c.pop>=45) and team<desired and (threat or g.troops(i).size()*10+18<=g.homes(i).reduce(func(t,z):return t+z.pop,0)) and c.pop>=30 and r[1]>74 and c.mood>40:
  if c.build[5]==0:
   if task(i,c,5,"开办兵营"):return
  else:
   var kind=team%2
   if task(i,c,10+kind,"补足兵力"):return
 if c.pop>=c.cap-4 and c.build[3]<3 and task(i,c,3,"安置居民"):return
 var pref=[0,1,4,7,2,5,4,0][i]
 if plan>1:pref=[0,0,0,5,1,3,4][plan]
 if c.build[pref]<3 and task(i,c,pref,"执行方针"):return
 if r[2]<70 and task(i,c,1,"补充木材"):return
 if r[3]<70 and task(i,c,2,"补充矿石"):return
 var picks=[0,1,2,4,7]
 picks.sort_custom(func(x,y):return c.build[x]<c.build[y])
 for k in picks:
  if c.build[k]<2 and task(i,c,k,"均衡建设"):return

func think(i):
 var a=s.n[i]
 var cities=g.homes(i)
 if cities.is_empty():return
 var units=g.troops(i)
 var danger={}
 var weakest=cities[0]
 for c in cities:
  if c.mood<weakest.mood:weakest=c
  for v in g.around(c.p):
   if v.hp>0 and v.kind not in ["folk","civilian","den","officer","cart","envoy"] and g.enemy(i,v.f) and v.p.distance_squared_to(c.p)<38800:
    danger[c.idx]=v
    break
 var ai=i!=s.who
 var threshold=30.0
 for c in cities:
  if c.plan==4:threshold=120.0
 if a.levy:
  var tax=0 if weakest.mood<60 else (2 if weakest.mood>85 and a.r[0]<80 else 1)
  if ai and a.arrears>0:tax=1 if weakest.mood<60 else 2
  if tax!=a.tax:
   a.tax=tax
   report(i,weakest,"调整全国税率 · "+g.TAX[tax])
 var pending=units.size()
 for c in cities:
  if c.works.any(func(w):return w.cost==0):pending+=1
 cities.sort_custom(func(x,y):return (x.mood-(100 if danger.has(x.idx) else 0))<(y.mood-(100 if danger.has(y.idx) else 0)))
 for c in cities:
  if c.plan==0 or (ai and (a.arrears>0 or a.r[0]<40)):continue
  var free=not c.works.any(func(w):return w.cost==0)
  if i==s.who and stationed(c.idx)!=null:
   administer(c,danger.has(c.idx))
  else:manage(i,c,a,pending,danger.has(c.idx))
  if free and c.works.any(func(w):return w.cost==0):pending+=1
 if a.science and a.arrears==0 and a.research==-1 and a.r[0]>threshold+55 and a.r[1]>=60:
  var first=[0,3,2,4,1,2,2,0][i]
  if a.r[1]<100:first=0
  if s.era>=3:first=4
  for j in 5:
   var k=(first+j)%5
   if a.tech[k]>=3:continue
   if a.r[0]>=threshold+55+25*a.tech[k]:
    g.study(i,k)
    report(i,cities[0],"研究"+g.TECH[k]+"科技")
   break
 if ai and a.r[0]>240 and a.progress<3 and a.policy_time<=0:
  choose_path(i,1 if i in [2,5,6] else 0)
 if ai:
  a.policy=1 if a.r[1]<130 or cities.any(func(t):return t.output[0]<0) else (5 if weakest.mood<48 else (2 if danger.size()>0 else [3,3,0,1,4,2,4][i]))
  negotiate(i,a,cities,units)
 if not a.guard:return
 var target=g.closest(cities[0].p,s.cities.filter(func(z):return z.f<8 and g.war(z.f,i)))
 if s.era==4:target=g.closest(cities[0].p,s.units.filter(func(z):return z.f==9 and z.hp>0))
 if danger.size()>0:target=danger.values()[0]
 var stance=g.response(i) if ai and s.era<4 else null
 var rival=g.closest(cities[0].p,g.homes(s.who)) if stance!=null else null
 for j in units.size():
  var u=units[j]
  u.defensive=stance!=null
  if u.returning or (u.assist and g.friend(u.f,s.who)):continue
  if not ai and (u.order!=0 or u.get("manual",false)):continue
  if u.escort==-2:
   u.order=1
   continue
  if u.morale<34 or u.hp<u.maxhp*.38 or u.food<16:
   u.order=3
   u.dest=g.closest(u.p,cities).p
  elif stance!=null:
   u.lock_uid=-1
   u.lock_city=-1
   u.order=0
   if rival!=null and stance.mode=="counter" and stance.budget>=g.force_value(u) and u.p.distance_to(cities[0].p)>=380:
    stance.budget-=g.force_value(u)
    u.defensive=false
    u.order=6
    u.lock_city=rival.idx
    u.dest=rival.p
   elif danger.size()>0:u.dest=target.p
   else:u.dest=cities[j%cities.size()].p+Vector2.from_angle(j*2.4)*(70+j%3*34)
  elif ai and s.era==4 and a.ally and j>=1 and s.route!=2:u.order=1
  elif target!=null and (danger.size()>0 or (ai and j>0)):
   u.order=6 if ai else 0
   u.dest=target.p
  elif u.order!=3:
   u.order=0
   u.dest=cities[j%cities.size()].p+Vector2.from_angle(j*2.4+s.t*.032)*(68+j%3*32)

func negotiate(i,a,cs,units):
 if randf()<(.48 if i in [0,1] else .21):
  var dest=randi_range(0,6)
  if dest!=i and dest!=s.who and not g.homes(dest).is_empty() and not g.enemy(i,dest):
   var b=s.n[dest]
   var item=1 if b.r[1]<90 and a.r[1]>155 else (2 if a.r[2]>a.r[3] else 3)
   if a.r[item]>65 and b.r[0]>=24:
    g.trade.order(cs[0],dest,item,20,false)
    if dest!=s.who and not g.friend(i,dest) and g.bond(i,dest)>=0 and randf()<.33:
     var key=g.pair(i,dest)
     s.friends.append(key)
     s.pacts[key]=s.t+25*g.DAY
     g.note(g.NAMES[i]+"与"+g.NAMES[dest]+"签署 25 天共同防御条约",false,false)
 if s.era not in [1,2] or s.t<a.truce or s.t<s.peace or a.ally or a.r[1]<120 or units.size()<5 or cs[0].mood<54:return
 if i not in [5,6] and s.threat<20:return
 for key in s.wars:
  if int(key/10)==i or key%10==i:return
 var rival=-1
 var high=-INF
 for k in 8:
  if s.n[k].truce>s.t or k==i or g.friend(k,i) or g.homes(k).is_empty():continue
  if k==s.who and s.threat<20:continue
  var key=g.pair(i,k)
  if s.t<s.cooldown.get(key,0):continue
  var score=(0 if g.homes(k).size()>1 else -3)+units.size()-g.troops(k).size()-cs[0].p.distance_to(g.seat(k))*.0004
  score-=g.bond(i,k)*.12
  if k==s.who:score+=s.threat*.25
  if score>high:
   high=score
   rival=k
 if rival<0 or high < -4 or randf()>.27:return
 if g.begin_war(i,rival):
  for k in 7:
   if k in [i,rival,s.who] or g.homes(k).is_empty():continue
   if g.friend(rival,k) and not g.friend(k,i) and not g.war(i,k):
    if g.begin_war(k,i):break
