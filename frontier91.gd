extends RefCounted
var g
var s:
 get:return g.s
const TIPS={
 "nail":["天钉","靠近天钉按 F，调查遗留证据。","天理苏醒后，清除守卫并消耗矿石封印天钉。"],
 "ruin":["古龙遗迹","在左侧政务栏「科研」底部的「古龙遗迹学者」派遣学者研究遗迹（无地者可在友邦市政厅资助）。","每 20 点成果获得证据，还能解锁对抗天理的装备。"],
 "camp":["丘丘人巢穴","当巢穴生命首次跌破一半，五名增援会陆续赶来。","先集结士兵，选中部队后右键巢穴集中进攻。"],
 "abyss":["深渊传送门","封闭的门不会出兵。遭到攻击后，它会开启并召唤守军。","摧毁传送门可以提高所在国各城的满意度。"],
 "box":["野外宝箱","靠近宝箱按 F 开启。西风装备只能在宝箱里找到。","装备两件西风装备后，移动速度提高 30%。"],
 "cave":["棕熊山洞","洞中的棕熊可能正在睡觉，攻击洞口会惊醒它。","棕熊会追逐附近的单位。摧毁山洞可以阻止它重生。"],
 "bear":["棕熊","它会在山洞附近游荡，击败后能获得食物和经验。","不要让平民或商人独自靠近。"],
 "machine":["耕地机","远离它的铁拳，看到地面出现红圈时立刻移动。","它会停下齐射五枚火箭。击败它可获得元素结晶。"],
 "pillar":["仙灵柱","沿着柱顶的蓝光寻找仙灵，靠近它便会出发。","跟随它回到柱边，途中走得太远，仙灵会停下等你。"],
 "spirit":["迷路的仙灵","跟着蓝色仙灵前进，让它抵达自己的石柱。","抵达后会出现一只新宝箱，靠近按 F 领取。"],
 "start":["旅途开始","WASD 移动，靠近目标按 F 互动；降临者需先到星渡城和平接管建国。","三步开局：① 接管/进入城市 ② 左侧政务栏「建造」首座建筑、「科研」打开全局科技树开启研究 ③ 「人才」招募人才、出城探索。"],
 "founded":["建立国家","接管星渡城后，可在左侧「政务」栏远程管理国家。","「城市 / 建造 / 军队 / 科研 / 人才 / 外交」是六大中枢；市政厅只办理本城市场、装备、财政与拓城。"],
 "built":["首座建筑","在左侧「建造」选城后安排建筑，并在领土内选址。","地块加成与在岗人数会明显影响产出。"],
 "research":["全国科研","点击左侧「科研」打开全局科技树，选择一项节点开始研究。","全国所有城市与研究所共同推进，完成后再选下一项。"],
 "talent":["招募人才","在左侧「人才」打开人才列传邀请人才，可随行或任总督。","总督为所在城市提供特质加成，城市按方针自动管理；随行则提供光环。"],
 "scholar":["派遣学者","亲自发现古龙遗迹后，在左侧「科研」底部「古龙遗迹学者」花 200 金派遣（无地降临者可在友邦市政厅「资助学者」）。","在岗学者每秒提交论文，每 20 篇成果得 1 份证据。"],
 "nest":["清剿巢穴","集结士兵后右键巢穴进攻，或点右侧「讨伐巢穴」。","清剿可得元素结晶，并提升附近城市满意度。"],
 "diplomacy":["七国外交","在左侧「外交」交好、赠礼或通商；同盟需好感 30。","七国会议可联合多国，证据越多示警越有效。"],
 "evidence":["重启证据","2 份证据可封印天钉传送门，终局须击败四执政与天理。","证据来自古龙遗迹成果与天钉调查。"]
}
func teach(key):
 if not TIPS.has(key) or key in s.lessons:return
 s.lessons.push_front(key)
 s.dialogs.append(key)
func bind(game):
 g=game
 var first=not s.has("lessons")
 s.merge({lessons=["start"],dialogs=[],wisps=[]})
 s.erase("events")
 for a in s.n:
  for key in ["aware","crisis","strain"]:a.erase(key)
 while s.bag.size()<15:s.bag.append(0)
 # Previous V9.1 saves used [weapon, armor, head, boots]. Only the hero changes.
 var h=g.player
 if h.gear.size()==4:
  if h.gear[2] in [2,13]:s.bag[h.gear[2]]+=1
  h.gear.remove_at(2)
 if s.bag[2]>0 or s.bag[13]>0:
  var refund=22*s.bag[2]
  var plates=s.bag[13]
  g.me.r[0]+=refund
  s.bag[14]+=plates
  s.bag[2]=0
  s.bag[13]=0
  g.note("旧装备已折换 · 金币 +%d，西风甲 +%d"%[refund,plates])
 for u in s.units:
  if u.kind=="army":
   if u.job==1 and u.gear.size()==3:
    u.gear.append(-1)
    if u.gear[0] in [6,7,8,9]:
     u.gear[3]=u.gear[0]
     u.gear[0]=-1
   if first:
    var base=[180,125][u.job]
    if u.base_hp<base:
     var boost=(base-u.base_hp)*(1.25 if u.f==4 and s.who==4 else 1.0)
     u.maxhp+=boost
     u.hp+=boost
     u.base_hp=base
    u.xp=0
  if u.kind in ["hero","ruler"]:u.xp=0
  if u.kind=="den":
   if u.abyss:
    u.merge({opened=u.hp<u.maxhp})
   elif u.maxhp<700:
    var ratio=u.hp/u.maxhp
    u.maxhp=float(randi_range(700,1000))
    u.hp=u.maxhp*ratio
 if first:
  for u in s.units:
   if u.kind=="beast" and u.get("abyss",false) and u.base>0:
    var d=g.by_id.get(u.base)
    if d==null:
     for v in s.units:
      if v.uid==u.base:d=v;break
    if d!=null and not d.opened:u.hp=0
  populate()

func random_land(origin,lo,hi,min_clear,avoid=[]):
 for i in 140:
  var p=origin+Vector2.from_angle(randf()*TAU)*randf_range(lo,hi)
  if not Rect2(Vector2(100,100),g.SIZE-Vector2(200,200)).has_point(p) or g.terrain(p) not in [0,2,3,7]:continue
  var c=g.closest(p,s.cities)
  if p.distance_to(c.p)<g.core_radius(c)+min_clear:continue
  if avoid.any(func(q):return q.distance_squared_to(p)<300*300):continue
  return p
 return Vector2.ZERO
func populate():
 var spirits=[]
 var taken=s.spots.map(func(z):return z.p)
 var dens=[]
 for u in s.units:
  if u.kind=="den" and not u.abyss:dens.append(u.p)
 for c in s.cities:
  if c.f>=7:continue
  if c.idx<7 or randf()<.55:
   var p=random_land(c.p,800,2400,475,taken)
   if p!=Vector2.ZERO:
    var d=g.spawn(8,p,"den",c.f)
    d.merge({cave=true,abyss=false,seen=false,raider=false,respawn=0.0,bear=-1},true)
    d.hp=800.0
    d.maxhp=800.0
    dens.append(p)
    taken.append(p)
    spawn_bear(d)
  if c.idx<7 or randf()<.28:
   var p=random_land(c.p,1450,3450,780,taken)
   if p!=Vector2.ZERO:
    var u=g.spawn(8,p,"beast")
    u.species="machine"
    u.hp=600.0
    u.maxhp=600.0
    u.life=0.0
    u.skill=2.0
    taken.append(p)
  if c.idx<7 or randf()<.48:
   var near_danger=randf()<.78 and not dens.is_empty()
   var from=g.closest(c.p,dens.map(func(p):return {p=p})).p if near_danger else c.p
   for trial in 14:
    var risky=near_danger and trial<9
    var spark=random_land(from if risky else c.p,80 if risky else 420,195 if risky else 1180,10,spirits)
    if spark==Vector2.ZERO:continue
    var home=random_land(spark,320,740,-185,taken)
    if home==Vector2.ZERO or not g.roads.clear(spark,home,trial<11):continue
    s.wisps.append({p=spark,home=home,mode=0,seen=false,origin=spark})
    taken.append(home)
    spirits.append(spark)
    break
 for i in 2:
  var c=s.cities.pick_random()
  var p=random_land(c.p,620,1800,35,taken)
  if p!=Vector2.ZERO:
   chest(p,c.f,false)
   taken.append(p)
func chest(p,f,seen):
 s.spots.append({kind="box",p=p,i=mini(f,6),done=false,sealed=false,seen=seen})
func spawn_bear(d):
 var u=g.spawn(8,d.p+Vector2(0,16),"beast")
 u.species="bear"
 u.base=d.uid
 u.home=d.p
 u.hp=300.0
 u.maxhp=300.0
 u.life=s.t+2
 u.rest=s.t+randf_range(28,52)
 d.bear=u.uid
 d.respawn=0.0
func explore():
 var p=g.player.p
 for z in s.spots:
  if z.kind in ["box","nail"] and not z.done and p.distance_to(z.p)<170:teach(z.kind)
 for u in g.in_range(p,255):
  if u.get("cave",false):
   u.seen=true
   teach("cave")
  if u.has("species") and not u.get("asleep",false):teach(u.species)
 for w in s.wisps:
  if w.mode==2:continue
  if w.home.distance_to(p)<275:
   w.seen=true
   teach("pillar")
  if p.distance_to(w.p)<175:teach("spirit")
  if w.mode==0 and p.distance_to(w.p)<85:w.mode=1
func guide(dt):
 for w in s.wisps:
  if w.mode!=1 or w.p.distance_to(g.player.p)>145:continue
  w.p=w.p.move_toward(w.home,dt*90)
  if w.p==w.home:
   w.mode=2
   w.seen=true
   var drop=w.home
   for i in 12:
    var point=w.home+Vector2.from_angle(i*TAU/12)*66
    if g.terrain(point) in [0,2,3,7] and g.roads.clear(w.home,point,true) and point.distance_to(g.player.p)>45:
     drop=point
     break
   chest(drop,g.closest(w.home,s.cities).f,true)
   g.note("仙灵归位 · 石柱旁出现了宝箱")
func loot():
 g.me.r[0]+=65
 g.me.r[1]+=45
 g.me.r[2]+=35
 g.me.r[3]+=22
 s.crystals+=2
 var msg="宝箱 · 65 金 45 粮 35 木 22 矿 结晶 ×2"
 if randf()<.52:
  var item=g.WINDS.pick_random()
  s.bag[item]+=1
  msg+=" · "+g.ITEMS[item]
 g.note(msg)
 g.hint(msg)
 # v1.0-rc2：野外宝箱概率掉落未解锁的圣遗物套装
 g.progression.try_relic_drop(0.22,"野外宝箱")
func set_bonus(u):
 if u.kind not in ["hero","army"]:return false
 var n=0
 for k in u.gear:
  if k in g.WINDS:n+=1
 return n>=2
func defense(u):
 var points=u.get("defense",0)
 if u.kind=="army":points+=10 if u.job==0 else 5
 # 军阵操典（mil_2）：本国部队防御 +10。
 if u.kind=="army" and u.f>=0 and u.f<8:points+=g.tech_tree.defense_bonus(u.f)+g.focus_tree.army_def_bonus(u.f)
 # 领导者无双强化：主角与七国执政神基础防御 +18（原 +10 → +28）。
 if u.kind in ["hero","ruler"]:points+=28
 if u.gear[1] in [1,5]:points+=27
 if u.gear[1]==14:points+=42+6*int(s.get("wf_rank",0))
 # 至冬 · 北国冰钢兵工厂：全军基础防御 +18
 points+=g.progression.wonder_defense_bonus(u)
 return points
func contact(u,v,n):
 if n<=0:return
 v.hit_at=s.t
 u.attack_at=s.t
 if v.kind=="army":v.still=0
 if u.kind=="army":
  u.still=0
  if not v.has("creditors"):v.creditors={}
  v.creditors[u.uid]=s.t
 if v.kind=="den":
  v.seen=true
  if v.get("cave",false):
   var bear=g.by_id.get(v.bear)
   if bear!=null:
    g.scan_next=0
    bear.asleep=false
    bear.rest=s.t+35
    bear.aggro=u.get("uid",-1)
    bear.angry=s.t+5
    bear.scan=0
    bear.life=0
  elif v.abyss:
   if not v.opened:
    v.opened=true
    v.life=s.t+12
    for i in 3:g.spawn_guard(v)
    if u.f==s.who:g.note("深渊传送门已开启")
  elif v.hp-n<v.maxhp*.5 and not v.has("surge"):
   v.surge=5
   v.next_guard=s.t+.5
func grant(u,n):
 if u.kind!="army" or u.hp<=0:return
 # 老兵教导团（mil_5）：老兵经验获取 +20%。
 if u.f>=0 and u.f<8 and g.get("tech_tree")!=null:n=roundi(float(n)*g.tech_tree.xp_mult(u.f))
 u.xp+=n
 var lv=u.get("level",1)
 while lv<8 and u.xp>=15*lv:
  u.xp-=15*lv
  lv+=1
  u.maxhp+=12
  u.hp+=12
  u.defense=u.get("defense",0)+2
  if u.f==s.who:g.battle.label(u.p,"Lv."+str(lv),7)
 u.level=lv
 g.battle.check_rank(u)
 if lv>=8:u.xp=0
func defeated(u,v):
 var value=8
 if v.get("species","")=="bear":
  value=38
  var d=g.by_id.get(v.base)
  if d!=null:d.respawn=s.t+180
  if u.f<8:
   s.n[u.f].r[1]+=12
   if u.f==s.who:g.note("击败棕熊 · 食物 +12")
 elif v.get("species","")=="machine":
  value=65
  if u.f==s.who:
   s.crystals+=4
   g.note("击败耕地机 · 元素结晶 +4")
   g.progression.try_relic_drop(0.28,"耕地机")
 elif v.kind in ["boss","den","ruler"]:value=24
 if v.kind in ["folk","civilian"] or u.f>=8:return
 if u.kind=="army":grant(u,value)
 for id in v.get("creditors",{}):
  var ally=g.by_id.get(id)
  if ally!=null and ally!=u and g.friend(ally.f,u.f) and s.t-v.creditors[id]<=12:grant(ally,ceili(value*.5))

func safe_rest(u):
 if u.get("still",0)==0:u.rest_at=u.p
 var idle=not u.walk and u.aim<0 and maxf(u.get("attack_at",-99),u.get("hit_at",-99))<=s.t-1
 if not idle or u.p.distance_to(u.get("rest_at",u.p))>1:
  u.still=0
  u.rest_at=u.p
  return
 var i=g.territory(u.p)
 if i<0 or not g.friend(u.f,s.cities[i].f) or (s.cities[i].fire>0 and s.t-s.cities[i].fire<8):
  u.still=0
  return
 u.still=u.get("still",0)+1
 if u.still>=8:u.hp=minf(u.maxhp,u.hp+20)
func second():
 for u in s.units:
  if u.hp<=0:continue
  if u.kind=="army":
   if u.hp<u.maxhp:safe_rest(u)
   else:u.still=0
  elif u.kind=="den":
   if u.get("cave",false) and u.respawn>0 and s.t>=u.respawn:spawn_bear(u)
   if u.get("surge",0)>0 and s.t>=u.next_guard:
    g.spawn_guard(u,true)
    u.surge-=1
    u.next_guard=s.t+1
   if s.t-u.get("hit_at",0)>=25 and u.aim<0:u.hp=minf(u.maxhp,u.hp+8)
  elif u.kind=="beast" and u.hp<u.maxhp:
   if u.aim>=0:u.spotted=s.t
   if s.t-maxf(u.get("hit_at",0),maxf(u.get("attack_at",0),u.get("spotted",0)))>=10:u.hp=minf(u.maxhp,u.hp+50)
func stroll(c,a,origin,stops):
 var extent=int(g.radius(c)*.9)
 for k in 10:
  var x=floori((c.p.x+randi_range(-extent,extent))/48)
  var y=floori((c.p.y+randi_range(-extent,extent))/48)
  var h=absi((x*234323)^(y*1184533))
  var p=Vector2(x*48+6+h%36,y*48+6+(h>>5)%36)
  var t=g.terrain(p)
  if t not in [0,2,3,7] or (h%5>1 and t!=7) or g.territory(p)!=c.idx or not g.roads.clear(origin,p,true):continue
  a.stops=stops
  g.towns.walk(a,5,origin,p)
  return true
 return false
func protect(u,cities):
 var dest=null
 var best=INF
 for c in cities:
  for v in g.in_range(c.p,g.radius(c)+70):
   if v.kind in ["den","folk","civilian"] or not g.enemy(u.f,v.f) or v.get("asleep",false):continue
   var score=u.p.distance_to(v.p)- (800 if c.idx<7 else 0)
   if score<best:
    dest=v
    best=score
 if dest!=null and u.hp>u.maxhp*.22:
  u.dest=dest.p
  u.aggro=dest.uid
  u.angry=s.t+2
  u.life=s.t+3
  return true
 if u.hp<u.maxhp*.30:
  u.dest=g.closest(u.p,cities).p
  u.life=s.t+3
  return true
 return false

func hunt(u,dt):
 var bear=u.species=="bear"
 var den=g.by_id.get(u.base)
 if u.get("asleep",false):
  if s.t<u.rest and den!=null:return
  u.asleep=false
  u.rest=s.t+randf_range(36,65)
  u.life=0
 if u.get("firing",0)>s.t:
  u.walk=false
  return
 var leash=310 if bear else 640
 if u.p.distance_to(u.home)>leash:u.leashed=true
 if u.get("leashed",false):
  u.aim=-1
  u.angry=0
  if u.p.distance_to(u.home)<35:u.leashed=false
  else:
   g.walk(u,u.home,dt,70 if bear else 38)
   return
 var v=g.battle.target(u,184 if bear else 245)
 if v!=null and v.p.distance_to(u.home)>leash:
  u.aim=-1
  u.leashed=true
  return
 if v==null:
  if bear and den!=null and den.hp>0 and s.t>=u.rest:
   if u.p.distance_to(u.home)<15:
    u.asleep=true
    u.walk=false
    u.rest=s.t+randf_range(12,22)
    g.scan_next=0
   else:g.walk(u,u.home,dt,58)
   return
  if u.life<=s.t:
   u.life=s.t+randf_range(5,11)
   var p=u.home+Vector2.from_angle(randf()*TAU)*randf_range(30,140 if bear else 345)
   u.dest=p if g.terrain(p) in [0,2,3,7] and g.roads.clear(u.p,p,true) else u.home
  g.walk(u,u.dest,dt,37 if bear else 23)
  return
 u.spotted=s.t
 if not bear and u.skill<=0:
  u.firing=s.t+1.65
  u.skill=10
  u.walk=false
  var a=randf()*TAU
  for i in 5:
   var impact=v.p if i==0 else v.p+Vector2.from_angle(a+i*PI/2)*randf_range(56,75)
   s.shots.append({rocket=true,id=u.uid,f=u.f,to=-1,city=false,p=u.p,origin=u.p,aim=impact,dmg=60,e=5,bomb=true,age=0.0,travel=1.05+i*.14,height=120+8*i})
  return
 if u.p.distance_to(v.p)>(36 if bear else 53):
  g.walk(u,v.p,dt,88 if bear else 45)
  return
 u.walk=false
 if u.cd>0:return
 u.cd=1.35 if bear else 2.1
 u.punch=s.t+.42
 if bear:
  g.battle.deal(u,v,30)
  g.battle.effect(v.p,24,7)
 else:
  var p=v.p
  g.battle.effect(p,56,1,"爆",.48)
  for foe in g.battle.each(p,56,u.f):
   if foe.kind!="den":g.battle.deal(u,foe,50)
func raid_building(u,c,v,r,dt):
 if not c.has("damage"):c.damage={}
 var target=-1
 var dist=minf(216.0,u.p.distance_to(v.p) if v!=null else INF)
 for i in c.plots.size():
  if c.plots[i]<0 or c.damage.get(i,0)>=180:continue
  var d=u.p.distance_to(g.plot(c,i))
  if d<dist:
   target=i
   dist=d
 if target<0:return false
 var p=g.plot(c,target)
 if dist>r+14:
  g.battle.steer(u,p,dt,80)
  return true
 u.walk=false
 if u.cd<=0:
  u.cd=[1.1,1.0,2.05][u.job]
  var damage=[20,30,25][u.job]*(2.25 if u.get("abyss",false) else 1.0)
  u.attack_at=s.t
  if u.job>0:
   g.battle.shoot(u,c,damage,u.element,385,true)
   var z=s.shots.back()
   z.aim=p
   z.site=target
  else:
   g.battle.effect(p,32,5)
   strike(c,target,damage)
 return true
func strike(c,i,damage):
 if c.f>=8 or not c.has("damage") or i>=c.plots.size() or c.plots[i]<0:return
 c.fire=s.t
 g.raid_alarm(c)
 c.damage[i]=minf(180,c.damage.get(i,0)+damage)
 if c.damage[i]>=180:g.battle.label(g.plot(c,i),"受损",5)
func impairment(c,k):
 if not c.has("damage") or c.damage.is_empty():return 1.0
 var down=0
 for i in c.damage:
  if c.plots[i]==k and c.damage[i]>=180:down+=1
 return 1.0-.5*down/maxi(1,c.build[k])

