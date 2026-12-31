extends RefCounted
# 时间均为模拟时间。单位只存 ID，不在存档里形成引用环。
const SK_E=["长风令","磐石垒","惊雷","丰穗","潮灵","圣火","冰冠","星门突袭"]
const SK_Q=["风暴眼","陨星","雷刃","森罗界","海潮","逐日","极夜冰矢","群星坠落"]
const E_CD=[14,12,12,7,18,36,15,5]
const Q_CD=[20,18,16,20,36,17,38,12]
const RANGE=[400,355,0,0,0,470,1020,520]
const RADIUS=[154,125,127,195,260,148,163,175]
const NOTES=[
 ["近友移速与攻速提高 10 秒","选点生成 9 秒减速风场","步速为步兵的 1.5 倍，附近友军回血"],
 ["友军获得 10 秒护盾，近敌受岩伤","选点落下陨石，造成重型岩伤","在本国辖区时，税收与矿产提高 30%"],
 ["持续 8 秒电击周围敌人","强化 10 秒，反复按 Q 朝鼠标斩击","近军增伤 30%，全国兵营建设与训练加速"],
 ["前方扇形草伤，扫过农场收粮","生成精通领域，持续给敌人附草","在国内科研加快 40%，研究费用降低 25%"],
 ["召唤三只水精灵并少量回血","范围友军持续回复 30 秒","本国单位生命上限提高 25%"],
 ["友军获 30 秒祝福，每 3 秒协同火击","选点跃击，无敌 3 秒，15 秒内再按返回","驻军可在辖区兼做农工，保留驻防能力"],
 ["冰冠持续 15 秒，自行发射冰刺","远程冰箭轰击指定区域","身在国内，全国城市每天满意度 +3"],
 ["向鼠标突进、护盾与范围水击","选点引发雷火星暴，爆炸后恢复生命","高精通，普攻轮转七元素，击破敌人回血"]]
var g
var s:
 get:return g.s
var hero:
 get:return g.player
var labels=[]
var reactions=[]
var visuals=[]
var focus=-1
var defend=-1
var until=0.0
func bind(game):
 g=game
 labels.clear()
 reactions.clear()
 visuals.clear()
 focus=-1
 defend=-1
 until=0
func init(u):
 u.merge({level=1,defense=0,gear=[-1,-1,-1] if u.kind=="hero" or (u.kind=="army" and u.job==0) else [-1,-1,-1,-1],frost_slow=0.0,em=100 if u.kind in ["hero","ruler"] else 10,reaction_bonus=0.0,crystal_ready=0.0,aura_end=0.0,ice=0.0,immune_ice=0.0,ice_power=0.0,ice_owner=-1,slow=0.0,shield=0.0,shield_end=0.0,haste=0.0,blessing=0.0,flame=0.0,regen=0.0,insight=0.0,invul=0.0,ec=0.0,qc=0.0,active=0.0,return_to=u.p,cycle=0,life=0.0,assist=false,aim=-1,scan=0.0,aggro=-1,angry=0.0,working=false,kick=Vector2.ZERO,step_at=0.0,base_hp=u.maxhp,dash_cd=0.0,wither=0.0,water_next=0.0,fury=0.0,dash_at=-99.0,cast_at=-99.0,res_hp=false})
 # 领导者无双强化：主角初始生命上限 2000、七国执政神 2200（先定基础值，再结算枫丹 +25% 等阵营加成）。
 if u.kind in ["hero","ruler"]:
  u.maxhp=2000.0 if u.kind=="hero" else 2200.0
  u.leader_tier=2
  if not u.has("aegis_cd"):u.aegis_cd=0.0
 if u.f==4 and g.s.who==4 and u.kind not in ["hero","folk","civilian"]:u.maxhp*=1.25
 # 科技兵员体质：跨海铁甲舰队（mil_6）+15%、燃素锻体仪式（u_nat_1）+25% 提高新训部队生命上限。
 if u.kind=="army" and u.f>=0 and u.f<8 and g!=null and g.get("tech_tree")!=null and not g.s.is_empty():
  var hm=g.tech_tree.unit_hp_mult(u.f)
  if hm!=1.0:u.maxhp=float(u.maxhp)*hm
 if u.kind=="hero" and u.f==7:u.em=210
 u.hp=u.maxhp

# 旧档兼容：主角 / 执政神若仍为旧版 1000 血上限（或 630 的降临者），按当前血量比例平滑抬升至 2000 / 2200。
# 已带有重生 / 共鸣等额外上限加成的旧单位按原加成比例放大，并在抬升后写入 leader_tier=2 防止重复结算。
func ensure_leaders():
 if g==null or g.s==null:return
 var units=g.s.get("units",[])
 for u in units:
  if u.get("kind","") not in ["hero","ruler"]:continue
  if u.get("hp",0.0)<=0.0:continue
  if int(u.get("leader_tier",1))>=2:continue
  var old_base=1000.0 if u.kind=="ruler" else (630.0 if int(u.get("f",0))==7 else 1000.0)
  var new_base=2200.0 if u.kind=="ruler" else 2000.0
  var old_max=maxf(1.0,float(u.get("maxhp",old_base)))
  var ratio_old=clampf(old_max/old_base,0.5,2.5)
  var new_max=roundf(new_base*maxf(1.0,ratio_old))
  var hp_ratio=clampf(float(u.get("hp",old_max))/old_max,0.0,1.0)
  u.maxhp=new_max
  u.hp=clampf(roundf(new_max*hp_ratio),1.0,new_max)
  u.base_hp=new_max
  if not u.has("aegis_cd"):u.aegis_cd=0.0
  u.leader_tier=2

# 击杀续命：主角击杀任意敌方单位后立即回复 6% 最大生命并获得 40 点元素护盾（12 秒）。
func kill_leech(hero_u):
 if hero_u==null or hero_u.hp<=0:return
 var heal=float(hero_u.maxhp)*0.06
 hero_u.hp=minf(float(hero_u.maxhp),float(hero_u.hp)+heal)
 ward(hero_u,40.0,12.0)
 label(hero_u.p,"+%d"%ceili(heal),3)

# 绝境神佑：主角血量跌破 25% 时爆发（冷却 45 秒）——
# 立即获得 35% 最大生命元素护盾 + 1.2 秒无敌帧，并向四周 140px 释放本元素神威冲击波（击退并眩晕非 Boss 敌人 1.5 秒）。
const AEGIS_CD=45.0
const AEGIS_RADIUS=140.0
func aegis_burst(u):
 if u==null or u.hp<=0:return false
 u.aegis_cd=s.t+AEGIS_CD
 var el=int(u.get("element",-1))
 if u.f>=0 and u.f<7:el=u.f
 elif el<0:el=int(u.get("cycle",0))%7
 ward(u,float(u.maxhp)*0.35,12.0)
 u.invul=maxf(float(u.invul),s.t+1.2)
 effect(u.p,AEGIS_RADIUS,el,"爆",.55)
 effect(u.p,AEGIS_RADIUS*0.62,el,"波",.4)
 label(u.p,"绝境神佑",el,true)
 # 直接遍历全场单位（不依赖空间缓存），保证触发当帧即可击退 / 眩晕 140px 内的非 Boss 敌人。
 for v in g.s.units:
  if v.uid==u.uid or v.hp<=0 or v.get("asleep",false):continue
  if not g.enemy(u.f,v.f) or v.p.distance_to(u.p)>AEGIS_RADIUS:continue
  if v.kind=="boss":continue
  v.stun=maxf(float(v.get("stun",0.0)),1.5)
  var push=v.p-u.p
  if push.length_squared()<1.0:push=Vector2.from_angle(float(v.uid)*1.7)
  v.kick=push.normalized()*34.0
  v.angry=0.0
 hitstop_boss()
 g.note("⚡ 神明威压爆发 · 击退群敌！",true,true,u.p)
 g.hint("⚡ 神明威压爆发 · 击退群敌！")
 return true

func effect(p,r,e,kind="波",length=.36,other=Vector2.ZERO):
 if visuals.size()<180:visuals.append([p,r,e,kind,s.t,length,other])
func reaction(p,msg,e):
 if reactions.size()>=180:reactions.pop_front()
 var lane=0
 for z in reactions:
  if s.t-z[3]<.5 and z[0].distance_squared_to(p)<3600:lane+=1
 reactions.append([p,msg,e,s.t,lane%4,randf_range(-10,10)])
 # 刚由同一元素反应结算出的近距伤害数字升级为金边大字（解决多段伤害重叠糊成一团）
 _boost_reaction_labels(p)
func _boost_reaction_labels(p):
 for i in range(labels.size()-1,-1,-1):
  var z=labels[i]
  if s.t-float(z[3])>0.035:break
  if absf(float(z[0].x)-p.x)<=32.0 and absf(float(z[0].y)+28.0-p.y)<=38.0:
   z[5]=true
   z[4]=randf_range(-14.0,14.0)
   z[7]=randf_range(-4.0,1.0)
func label(p,msg,e,strong=false):
 var txt_=str(msg)
 var big=strong or (txt_.is_valid_int() and int(txt_)>=80)
 var entry=[p+Vector2(0,-28),txt_,e,s.t,randf_range(-13.0,13.0) if big else randf_range(-5.0,5.0),big,randf()*TAU,randf_range(-3.5,1.5)]
 if labels.size()>=140:labels.pop_front()
 labels.append(entry)
func hitstop_boss():
 if g!=null and g.has_method("request_hitstop"):g.request_hitstop(0.045)

func each(p,r,f,ally=false):
 var arr=[]
 for v in g.in_range(p,r):
  if v.get("asleep",false) or v.hp<=0 or (v.kind in ["folk","civilian"] and f!=8) or (v.kind=="officer" and (v.wounds>0 or v.post<0 or (v.post>0 and v.ready))):continue
  if (g.friend(f,v.f) if ally else g.enemy(f,v.f)):arr.append(v)
 return arr
func ward(u,value,duration):
 if u.kind=="boss":value*=maxf(0.2,1.0-0.12*mini(3,int(s.get("seals",0))))
 if u.f==s.who and s.t<=float(s.get("trade_aura_until",0.0)):value*=1.0+float(s.get("trade_aura_shield",0.0))
 if u.kind=="army" and u.get("elite",false) and u.f==1:value*=1.15
 # 编队共鸣 · 双岩：护盾强效 +25%
 if u.uid==hero.uid or (u.f==s.who and u.kind in ["army","officer"]):value*=g.progression.shield_mult(u)
 # 璃月专属「群玉阁浮空工法」（u_liyue_3）：岩元素护盾厚度 +40%。
 if u.f>=0 and u.f<8 and u.kind in ["hero","army","officer"]:value*=g.tech_tree.geo_shield_mult(u.f)
 if u.shield_end>s.t and u.shield>value:return
 u.shield=value
 u.shield_end=s.t+duration
 effect(u.p,25,1)
 # 圣遗物 · 悠古的磐岩：主角获得护盾后强化周围友军元素伤害
 if u.uid==hero.uid:g.progression.on_hero_shield()
func mastery(u):
 # 元素感知（ele_1）+20 / 天穹解析（ele_3）再 +40：本国全员元素精通。
 var tech_em=g.tech_tree.mastery_bonus(u.f) if u.f>=0 and u.f<8 else 0.0
 return u.em+tech_em+(90 if u.insight>s.t else 0)+(55 if u.gear[0]==4 else 0)+(60 if u.kind=="army" and u.get("elite",false) and u.f==3 else 0)+(80 if g.progression.res_has(3) and g.progression.in_team(u) else 0)
func power(u):
 var rb=float(u.get("reaction_bonus",0.0))
 if s.t>float(s.get("craft_aura_until",0.0)):rb=0.0
 # 地脉共鸣（ele_2）：元素反应伤害 +15%。
 var react=g.tech_tree.reaction_mult(u.f) if u.f>=0 and u.f<8 else 1.0
 return mastery(u)*(1.0+rb)*react
func source(id,f):
 var u=g.by_id.get(id)
 if u!=null:return u
 return {uid=-1,kind="echo",p=Vector2.ZERO,f=f,xp=0,vision=false,gear=[-1,-1,-1,-1],em=0,insight=0}
func thaw(v):
 if v.ice<=0:return
 v.ice=0.0
 v.mark=-1
 v.immune_ice=s.t+12
 reaction(v.p,"碎冰",6)
 effect(v.p,44,6)
 g.request_hitstop(0.03)
 raw(source(v.ice_owner,v.ice_team),v,2.0*v.ice_power,false,true)
 _boost_reaction_labels(v.p)
func _icy(v):
 return v.ice>s.t or (int(v.get("mark",-1))==6 and float(v.get("aura_end",0.0))>s.t)
func _dodge_credit(v):
 if v==null or v.uid!=hero.uid:return
 if s.t-float(v.get("dash_at",-99.0))<=0.42 and s.t>=float(v.get("dodge_fury_at",0.0)):
  v.dodge_fury_at=s.t+0.5
  g.progression.add_fury(20.0,"闪避无敌帧")
func raw(u,v,damage,physical=false,reaction_hit=true,pierce=0.0):
 if v.get("asleep",false) or v.hp<=0 or damage<=0:return
 if v.invul>s.t:
  _dodge_credit(v)
  return
 if v.kind=="officer" and (v.wounds>0 or v.post<0 or (v.post>0 and v.ready)):return
 var prog=g.progression
 if not reaction_hit:
  var armor=g.wild.defense(v)
  if pierce>0.0:armor*=1.0-pierce
  if u.kind=="army" and u.get("elite",false) and u.f==4:armor*=0.88
  if g.terrain(v.p)==8 and int(v.get("order",0))==0 and v.kind in ["army","hero"]:armor*=1.25
  damage*=100.0/(100.0+armor)
  if u.f==9 and v.gear[1]==5:damage*=.57
  if v.f==9 and u.gear[0]==4:damage*=1.48
 if v.kind=="army" and v.get("elite",false) and v.f in [1,6]:damage*=.85
 if u.kind=="army" and u.get("elite",false) and u.f==7 and v.f>=8:damage*=1.2
 if int(s.get("formation",0))==1 and v.kind=="army" and v.get("member",false) and v.job==0:damage*=.88
 if int(s.get("formation",0))==2 and v.kind=="army" and v.get("member",false):damage*=.85
 # ---- v1.0-rc2：圣遗物与编队共鸣增伤 / 减伤（元素伤害均走此处）----
 if not physical:
  if prog.has_relic(0) and float(v.get("relic_swirl_until",0.0))>s.t:damage*=1.25
  if float(u.get("relic_geo_until",0.0))>s.t and prog.has_relic(1) and u.f==s.who and u.kind!="tower":damage*=1.2
 if prog.has_relic(4) and u.uid==hero.uid and _icy(v):damage*=1.45
 if prog.res_has(6) and prog.in_team(u) and _icy(v):damage*=1.25
 if prog.res_has(1) and prog.in_team(u) and float(u.get("shield",0.0))>0.0 and float(u.get("shield_end",0.0))>s.t:damage*=1.15
 if prog.res_has(7) and prog.in_team(v):damage*=0.85
 if v.shield_end>s.t and v.shield>0:
  var cost=minf(v.shield,damage)
  damage-=cost
  v.shield-=cost
 if damage<=0:return
 if u.kind=="beast" and v.kind in ["cart","civilian","folk"]:
  u.victim=v.f
  u.alarm_end=s.t+4
 if v.kind!="den":
  v.kick=u.p.direction_to(v.p)*minf(15,damage*.13)
  v.aggro=u.uid
  v.angry=s.t+3
 if v.uid==hero.uid:
  defend=u.uid
  until=s.t+5
 if u.uid==hero.uid:
  focus=v.uid
  until=s.t+5
 if damage>5 and (v.uid==hero.uid or u.uid==hero.uid):label(v.p,str(ceili(damage)),9 if v.uid==hero.uid else 7)
 g.hurt(u,v,damage,reaction_hit)
func deal(u,v,dmg,e=-1,proc=true):
 if v.get("asleep",false) or v.hp<=0 or (v.kind=="officer" and (v.post<0 or v.wounds>0 or (v.post>0 and v.ready))):return
 if v.invul>s.t:
  _dodge_credit(v)
  return
 if v.ice>0 and v.ice<=s.t:thaw(v)
 if v.hp<=0:return
 if e>=0 and e<7:attach(u,v,e)
 if v.hp>0:
  var mult=1.0
  var pierce=0.0
  # 编队共鸣 · 双火：主角攻击 +20%（部队在 army_damage 中结算）
  if u.uid==hero.uid and g.progression.res_has(5):mult*=1.2
  # 圣遗物 · 深林的记忆：主角草元素伤害无视 25% 防御
  if e==3 and u.uid==hero.uid and g.progression.has_relic(5):pierce=0.25
  raw(u,v,dmg*mult,e<0,false,pierce)
 if proc and dmg>0 and u.get("blessing",0)>s.t and u.flame<=s.t and v.hp>0:
  u.flame=s.t+3
  effect(v.p,32,5)
  deal(u,v,24,5,false)
func ongoing(u,v,key,n,amount):
 s.dots.append({id=u.uid,f=u.f,target=v.uid,kind=key,left=n,at=s.t+.22,dmg=amount})
func attach(u,v,e,propagate=true,swirl=true):
 if v.ice>0 and v.ice<=s.t:thaw(v)
 if v.hp<=0:return
 var frozen=v.ice>s.t
 if frozen:
  v.mark=6
  v.aura_end=v.ice
  if e==6:return
 var old=v.mark if v.aura_end>s.t else -1
 if old<0 or old==e:
  v.mark=e
  v.aura_end=s.t+20.0
  return
 v.mark=6 if frozen else -1
 v.aura_end=v.ice if frozen else 0
 var k=mini(old,e)*10+maxi(old,e)
 var scale=power(u)
 var pyro_boost=g.progression.fire_relic_mult(u)
 var result=""
 var other=old if e in [0,1] else e
 match k:
  35:
   result="燃烧"
   ongoing(u,v,35,3,1.2*scale*(1.15 if g.terrain(v.p)==3 else 1.0))
  34:
   result="绽放"
   field(u,v.p,86,"seed",3,3,3.0*scale,3)
  23:
   result="激化"
   ongoing(u,v,23,2,1.1*scale)
   for w in each(v.p,80,u.f):
    if w.uid!=v.uid:ongoing(u,w,23,2,1.1*scale)
  12,14,15,16:
   if u.get("crystal_ready",0.0)>s.t or not u.has("shield"):return
   u.crystal_ready=s.t+10
   result="结晶"
   ward(u,2.0*mastery(u),20)
  24:
   result="感电"
   ongoing(u,v,24,3,1.2*scale)
  25:
   result="超载"
   var ol=(1.15 if g.terrain(v.p)==3 else 1.0)*pyro_boost
   effect(v.p,92,5,"超载",.63)
   for w in each(v.p,92,u.f):
    if w.uid!=v.uid:raw(u,w,2.0*scale*ol)
   raw(u,v,2.0*scale*ol)
  26:
   result="超导"
   raw(u,v,1.5*scale*(1.15 if g.terrain(v.p)==2 else 1.0))
  46:
   if frozen or v.immune_ice>s.t or (v.get("elite",false) and v.kind=="army" and v.f==6):
    result="寒滞"
    v.frost_slow=s.t+2.5
    raw(u,v,1.1*scale*(1.15 if g.terrain(v.p)==2 else 1.0))
   else:
    result="冻结"
    v.ice=s.t+5
    v.ice_owner=u.uid
    v.ice_team=u.f
    v.ice_power=scale
    v.mark=6
    v.aura_end=v.ice
  45,56:
   result="蒸发" if k==45 else "熔化"
   raw(u,v,2.0*scale*pyro_boost*(1.15 if (k==45 and g.terrain(v.p)==3) or (k==56 and g.terrain(v.p)==2) else 1.0))
  2,4,5,6:
   result="扩散"
   raw(u,v,1.5*scale)
   if swirl:
    for w in each(v.p,80,u.f):
     if w.uid==v.uid:continue
     effect(v.p,0,other,"弧",.24,w.p)
     attach(u,w,other,true,false)
 # An electric pulse only propagates once, even in a dense group.
 if propagate and k in [24,26]:
  var conductor=4 if k==24 else 6
  for w in each(v.p,80,u.f):
   if w.uid==v.uid or w.aura_end<=s.t or w.mark!=conductor:continue
   effect(v.p,0,2,"弧",.19,w.p)
   attach(u,w,2,false,false)
 if result!="":
  reaction(v.p,result,e)
  if result in ["超载","蒸发","熔化","碎冰"] and v.p.distance_to(hero.p)<=360.0:
   g.request_hitstop(0.034 if result=="超载" else 0.028)
  effect(v.p,36,e)
  s.reactions+=1
  # 尤里卡统计：按势力累计元素反应 / 雷系 / 火系 / 风系反应次数（reaction_5、reaction_30、ina_electro_20、nat_pyro_20、mond_anchor_3）。
  if u.f>=0 and u.f<8:
   var an=s.n[u.f]
   an.stat_react=int(an.get("stat_react",0))+1
   if result=="扩散":an.stat_anemo=int(an.get("stat_anemo",0))+1
   if result in ["感电","超载","激化","超导"]:an.stat_electro=int(an.get("stat_electro",0))+1
   if result in ["燃烧","超载","蒸发","熔化"]:an.stat_pyro=int(an.get("stat_pyro",0))+1
  # 圣遗物钩子：翠绿之影（扩散减抗）/ 如雷的盛怒（雷系反应缩 E 冷却）
  if result=="扩散" and u.uid==hero.uid:g.progression.on_hero_swirl(v)
  if result in ["感电","超载","激化","超导"]:g.progression.on_hero_thunder(u)
  if u.f==s.who:g.crises.on_reaction()
  if u.uid==hero.uid or (u.f==s.who and u.p.distance_to(hero.p)<=220.0):chain_feedback()
func dots():
 for i in range(s.dots.size()-1,-1,-1):
  var z=s.dots[i]
  if z.at>s.t:continue
  var v=g.by_id.get(z.target)
  if v==null or v.hp<=0:
   s.dots.remove_at(i)
   continue
  var u=source(z.id,z.f)
  z.at+=.28
  z.left-=1
  raw(u,v,z.dmg)
  effect(v.p,19,5 if z.kind==35 else 2)
  if z.left<=0:s.dots.remove_at(i)
func field(u,p,r,kind,duration,period,dmg,ele,qmult=1.0):
 # 兼容字典施法源（部分系统以 {id, f, p} 轻量字典传入）：缺 uid 时回退 id，缺 p 时以落点 / 原点代替。
 var src_id=u.get("uid",u.get("id",-1)) if typeof(u)==TYPE_DICTIONARY else u.uid
 var src_p=u.get("p",p) if typeof(u)==TYPE_DICTIONARY else u.p
 s.fields.append({id=src_id,f=u.f,p=p,from=src_p,r=r,kind=kind,start=s.t,stop=s.t+duration,at=s.t+period,gap=period,dmg=dmg,e=ele,q5=qmult})
func areas():
 for i in range(s.fields.size()-1,-1,-1):
  var z=s.fields[i]
  if z.at>s.t+.00001 and z.stop>s.t+.00001:continue
  var u=source(z.id,z.f)
  if z.kind in ["crown","storm"]:z.p=u.p
  z.at+=z.gap
  if z.kind=="seed":
   effect(z.p,z.r,3)
   for v in each(z.p,z.r,z.f):raw(u,v,z.dmg)
  elif z.kind=="crown":
   var v=g.closest(z.p,each(z.p,z.r,z.f))
   if v!=null:shoot(u,v,z.dmg,6,470)
  elif z.kind=="garden":
   for w in each(z.p,z.r,z.f,true):w.insight=s.t+1.1
   for w in each(z.p,z.r,z.f):attach(u,w,3)
  elif z.kind.begins_with("b_"):
   boss_field(z,u)
  else:
   if z.kind=="leap":
    u.p=z.p
    u.dest=z.p
    g.rebuild_scan()
   if z.kind in ["meteor","arrow","nova","leap","sky"]:
    effect(z.p,z.r,z.e,"爆",.56)
   for v in each(z.p,z.r,z.f):
    if z.kind=="wind":v.slow=s.t+1.3
    if z.kind=="storm":effect(u.p,0,2,"弧",.23,v.p)
    deal(u,v,z.dmg,z.e)
    if z.kind=="nova" and v.hp>0:deal(u,v,74.0*float(z.get("q5",1.0)),5)
   if z.kind=="nova":heal(u,135.0*float(z.get("q5",1.0)))
   if z.kind in ["meteor","nova","arrow"]:siege(u,z.p,z.r,z.dmg*.42)
  if z.stop<=s.t+.00001:s.fields.remove_at(i)
func heal(u,n):
 if u.get("wither",0.0)>s.t:return
 # 编队共鸣 · 双水：编队全员治疗效果 +25%
 if g.progression.res_has(4) and g.progression.in_team(u):n*=1.25
 if u.has("hp") and u.hp>0:u.hp=minf(u.maxhp,u.hp+n)
# Predict an intercept at release. Once fired, the landing point is fixed.
func shoot(u,v,dmg,e,speed,city=false):
 var velocity=Vector2.ZERO
 if not city and v.walk:
  velocity=((v.p-v.last_p)/maxf(.01,v.motion_dt)).limit_length(180)
 var travel=.0
 var aim=v.p
 for j in 4:
  travel=clampf(u.p.distance_to(aim)/speed,.19,1.8)
  aim=v.p+velocity*travel
 var bomb=u.kind=="beast" and u.job==2
 s.shots.append({id=u.uid,f=u.f,to=v.idx if city else v.uid,city=city,p=u.p,origin=u.p,aim=aim,dmg=dmg,e=e,bomb=bomb,age=0.0,travel=travel,height=clampf(aim.distance_to(u.p)*(.42 if bomb else .26),15,105)})
func projectiles(dt):
 for i in range(s.shots.size()-1,-1,-1):
  var z=s.shots[i]
  z.age+=dt
  z.p=z.origin.lerp(z.aim,minf(1,z.age/z.travel))
  if z.age<z.travel:continue
  var archer=source(z.id,z.f)
  if z.has("site"):
   g.wild.strike(s.cities[z.to],z.site,z.dmg)
  elif z.city:
   g.damage_city(s.cities[z.to],archer,z.dmg)
  elif not z.bomb:
   var v=g.by_id.get(z.to)
   if v!=null and v.hp>0 and (g.enemy(z.f,v.f) or g.authorized(archer,v.f)) and v.p.distance_squared_to(z.aim)<=26*26:
    deal(archer,v,z.dmg,z.e)
    if z.get("normal_hit",false) and z.id==hero.uid:g.progression.on_normal_hit()
  if z.bomb:
   for v in each(z.aim,32 if z.get("rocket",false) else 52,z.f):
    if not z.get("rocket",false) or v.kind!="den":deal(archer,v,z.dmg,5)
  effect(z.aim,32 if z.get("rocket",false) else (52 if z.bomb else 14),z.e if z.e>=0 else 7)
  s.shots.remove_at(i)
func siege(u,p,r,dmg):
 for c in s.cities:
  if c.f<8 and g.enemy(u.f,c.f) and p.distance_to(c.p)<r+12:
   g.damage_city(c,u,dmg)
# 割草顺劈：主角普攻对普通小怪（非精锐士兵）/ 普通野兽 / 巢穴伤害 ×1.6（Boss、执政、精锐与深渊精英保持原倍率）。
func cleave_mult(v):
 if v.kind=="den":return 1.6
 if v.kind=="beast" and not v.get("abyss",false) and not v.get("elite",false) and str(v.get("species",""))!="machine":return 1.6
 if v.kind=="army" and not v.get("elite",false):return 1.6
 return 1.0
func swing(dir,r,dmg,e,arc,is_normal=false):
 var p=hero.p
 effect(p,r,e if e>=0 else 7,"斩",.21,dir)
 for v in each(p,r,s.who):
  if p.direction_to(v.p).dot(dir)>=arc or p.distance_to(v.p)<15:
   var hit_dmg=dmg
   if is_normal:hit_dmg*=cleave_mult(v)
   deal(hero,v,hit_dmg,e)
   if is_normal:g.progression.on_normal_hit()
 siege(hero,p+dir*r*.58,r*.47,dmg*.25)
func normal(dir):
 var h=hero
 var prog=g.progression
 if h.cd>0 or h.ice>s.t or h.stun>0:return
 h.cd=(.38 if h.haste>s.t else .51)*prog.attack_interval_mult(h)
 h.attack_at=s.t
 g.chime(3)
 var e=-1
 if s.who==7:
  e=[4,5,6,2,3,0,1][h.cycle%7]
  h.cycle+=1
 elif prog.burst_active():
  # 天命共鸣：普攻附带主角当前国家元素
  e=prog.burst_element()
 # 命之座 C2：元素闪避后 3 秒内下一次普攻必附带本国元素并增伤 +35%
 var c2=prog.has_constellation(2) and s.t<=float(h.get("c2_until",0.0))
 if c2:
  h.c2_until=-1.0
  if e<0:e=prog.hero_nation_element()
 var damage=(53 if s.who==7 else 40)+s.relic*4+arm(h)+(26 if s.route==2 else 0)
 if c2:damage*=1.35
 if s.who==2:damage*=g.crises.raiden_mult(h)
 if h.gear[0] in g.WINDS:damage+=6*int(s.get("wf_rank",0))
 if s.t<=float(h.get("aura_expire",0.0)):damage*=1.0+float(h.get("atk_aura",0.0))
 if h.gear[0]==12:
  h.cd=(.66 if h.haste>s.t else 1.0)*prog.attack_interval_mult(h)
  var best=null
  var score=INF
  for v in each(h.p,280,h.f):
   var dotp=h.p.direction_to(v.p).dot(dir)
   if dotp<.91 and h.p.distance_to(v.p)>18:continue
   var offset=h.p.distance_to(v.p)+maxf(0,1.0-dotp)*1200
   if offset<score:
    best=v
    score=offset
  if best!=null:
   shoot(h,best,damage,e,520)
   if not s.shots.is_empty():s.shots.back().normal_hit=true
  else:
   var city=null
   for c in s.cities:
    if c.f<8 and g.enemy(h.f,c.f) and h.p.distance_to(c.p)<280 and h.p.direction_to(c.p).dot(dir)>.91:
     city=c
     break
   if city!=null:
    shoot(h,city,damage*.25,e,520,true)
    if not s.shots.is_empty():s.shots.back().normal_hit=true
   else:s.shots.append({id=h.uid,f=h.f,to=-1,city=false,p=h.p,origin=h.p,aim=h.p+dir*280,dmg=damage,e=e,bomb=false,age=0.0,travel=.54,height=50,normal_hit=true})
  return
 # 割草顺劈：主角普攻顺劈范围与扇角同时放宽 +25%（88/108 → ×1.25；半角 acos(0.22)≈77° → ≈97°，dot 阈值 0.22 → −0.115）。
 swing(dir,(108 if s.who==7 else 88)*1.25*prog.atk_range_mult(),damage,e,-0.1153,true)
func arm(u):return 28 if u.gear[0] in [11,12] else (23 if u.gear[0]==4 else (13 if u.gear[0]==0 else 0))

func cast_e(dir):
 var h=hero
 var f=s.who
 var prog=g.progression
 if h.ec>s.t or h.ice>s.t:return false
 h.ec=s.t+E_CD[f]*prog.skill_cd_mult()
 h.attack_at=s.t
 h.cast_at=s.t
 var e3=prog.e_mult()
 var p=h.p
 effect(p,130,f)
 match f:
  0:
   for v in each(p,205,f,true):v.haste=s.t+10
  1:
   for v in each(p,178,f,true):ward(v,100*e3,10)
   for v in each(p,99,f):deal(h,v,47*e3,1)
  2:field(h,p,151,"storm",8,.65,18.0*g.crises.raiden_mult(h)*e3,2)
  3:
   swing(dir,190,68*e3,3,.44)
   for c in s.cities:
    for j in c.plots.size():
     if c.plots[j]!=0:continue
     var farm=g.plot(c,j)
     if farm.distance_to(p)<=190 and p.direction_to(farm).dot(dir)>=.44:
      g.me.r[1]+=12
      label(farm,"粮食 +12",3)
  4:
   for u in s.units:
    if u.kind=="spirit":u.hp=0
   for j in 3:
    var pet=g.spawn(f,p+Vector2.from_angle(j*TAU/3)*40,"spirit",j)
    pet.life=s.t+24
    pet.vision=true
   heal(h,74*e3)
  5:
   for v in each(p,220,f,true):v.blessing=s.t+30
  6:field(h,p,245,"crown",15,.75,27*e3,6)
  7:
   var dash=(p+dir*205).clamp(Vector2(6,6),g.SIZE-Vector2(6,6))
   if g.roads.clear(h.p,dash):h.p=dash
   h.dest=h.p
   g.rebuild_scan()
   ward(h,105*e3,5)
   effect(h.p,148,4)
   for v in each(h.p,148,f):deal(h,v,86*e3,4)
 # 命之座 C4：释放 E 技能时自身获得 90 点护盾（8 秒）。
 if prog.has_constellation(4):ward(h,90.0,8.0)
 return true
func cast_q(p):
 var h=hero
 var f=s.who
 var prog=g.progression
 if h.qc>s.t or h.ice>s.t:return false
 var q5=prog.q_mult()
 if h.active>s.t:
  if f==2:
   if h.skill>0:return false
   h.skill=.27
   h.attack_at=s.t
   swing(h.p.direction_to(p),134,68*(1.0+g.crises.handou_bonus())*g.crises.raiden_mult(h)*q5,2,-.08)
   g.shake(3.0)
  elif f==5:
   if h.active>s.t+14.64:return false
   effect(h.p,75,5)
   h.p=h.return_to
   h.dest=h.p
   h.active=0
   h.qc=s.t+Q_CD[f]*prog.skill_cd_mult()
  return true
 if RANGE[f]>0 and p.distance_to(h.p)>RANGE[f]:return false
 if f==5 and not g.roads.clear(h.p,p):return false
 h.qc=s.t+Q_CD[f]*prog.skill_cd_mult()
 h.attack_at=s.t
 h.cast_at=s.t
 g.shake(4.0)
 g.request_hitstop(0.045)
 var r=RADIUS[f]
 match f:
  0:field(h,p,r,"wind",9,.5,15*q5,0)
  1:field(h,p,r,"meteor",.85,.85,205*q5,1)
  2:
   h.active=s.t+10
   h.qc=0
   effect(h.p,95,2)
  3:
   field(h,h.p,r,"garden",15,.8,0,3)
   for w in each(h.p,r,f,true):w.insight=s.t+1.1
   for w in each(h.p,r,f):attach(h,w,3)
  4:
   effect(h.p,r,4)
   for v in each(h.p,r,f,true):v.regen=s.t+30
  5:
   h.return_to=h.p
   h.active=s.t+15
   h.invul=s.t+3
   h.qc=0
   h.dest=p
   field(h,p,r,"leap",.36,.36,185*q5,5)
  6:
   var travel=maxf(.32,h.p.distance_to(p)/690)
   field(h,p,r,"arrow",travel,travel,180*q5,6)
  7:field(h,p,r,"nova",.47,.47,195*q5,2,q5)
 return true

func step(dt):
 if hero.active>0 and hero.active<=s.t:
  hero.qc=hero.active+Q_CD[s.who]*g.progression.skill_cd_mult()
  hero.active=0
 dots()
 areas()
 projectiles(dt)
func second():
 for u in s.units:
  if u.hp<=0:continue
  if u.get("aid_until",0.0)>0.0 and s.t>=u.aid_until:
   u.hp=0
   continue
  if u.kind=="civilian":continue
  # 地形 × 元素：站在浅水/河畔（terrain==4 或贴邻海域）每 3 秒自动附着 4 秒水元素。
  if not u.has("species"):
   if s.t>=float(u.get("water_next",0.0)):
    u.water_next=s.t+3.0
    if g.shallow_water(u.p):
     if u.aura_end<=s.t or u.mark<0 or u.mark==4:
      u.mark=4
      u.aura_end=s.t+4.0
  if u.regen>s.t:heal(u,15.0*(1.3 if g.progression.has_constellation(5) and u.f==s.who else 1.0))
  if s.who==0 and g.friend(u.f,0) and u.p.distance_squared_to(hero.p)<190*190:heal(u,5)
  if u.has("species"):continue
  if u.kind=="beast" and u.base>0:
   if u.order==6:
    var target_city=s.cities[u.lock_city]
    if target_city.f>=8:continue
    elif target_city.f==s.who and target_city.get("alarm",-1)<=s.t:
     for witness in g.around(u.p):
      if witness.f==s.who and witness.kind=="army" and witness.hp>0 and witness.p.distance_squared_to(u.p)<=165*165:
       g.raid_alarm(target_city)
       break
   elif u.aim==-1 and not u.get("leashed",false) and u.life<=s.t:
    u.life=s.t+randf_range(2.5,5.5)
    var dest=u.home+Vector2.from_angle(randf()*TAU)*randf_range(18,82)
    u.dest=dest if g.terrain(dest) not in [1,4,6] else u.home
  if u.kind=="den" and s.t>=u.life:reinforce(u)

func reinforce(d):
 if d.has("crisis") or d.get("cave",false) or (d.abyss and not d.get("opened",false)) or d.get("surge",0)>0:return
 var local=[]
 var outbound=0
 for v in s.units:
  if v.kind!="beast" or v.base!=d.uid or v.hp<=0:continue
  if v.order==6:outbound+=1
  elif not v.get("leashed",false) and v.p.distance_to(d.p)<=260:local.append(v)
  else:outbound+=1
 d.life=s.t+(randf_range(18,32) if d.abyss else randf_range(26,45))*[1.35,1.0,0.75][g.crises.difficulty()]
 if local.size()<5 and outbound==0:local.append(g.spawn_guard(d))
 if local.size()<5 or outbound>0 or not d.seen or not d.raider:return
 var c=g.closest(d.p,s.cities.filter(func(x):return x.f<8 and x.hp>0 and (d.abyss or x.idx>=7)))
 if c==null or d.p.distance_to(c.p)>(2400 if d.abyss else RAID):return
 d.last_raid=s.t
 for v in local:
  v.order=6
  v.lock_city=c.idx
  v.raid_owner=c.f
  v.leashed=false
  v.dest=c.p
  v.aim=-1

func status(u,dt):
 u.cd-=dt
 u.skill-=dt
 u.stun-=dt
 if u.ice>0:
  if u.ice>s.t:
   u.walk=false
   return false
  thaw(u)
 if u.mark!=-1 and u.aura_end<=s.t:u.mark=-1
 if u.shield>0 and u.shield_end<=s.t:u.shield=0
 if u.stun>0 or u.hp<=0:return false
 if u.kick.length_squared()>1:
  var moved=(u.p+u.kick*.47).clamp(Vector2(6,6),g.SIZE-Vector2(6,6))
  if g.roads.clear(u.p,moved):u.p=moved
  u.kick*=.53
 return true
const RAID=800.0
func in_raid(u,v):
 if u.kind!="beast" or u.order!=6:return true
 var city=s.cities[u.lock_city]
 if v.p.distance_squared_to(city.p)>RAID*RAID or u.p.distance_squared_to(city.p)>RAID*RAID:return false
 if city.hp<=0 or city.f>=8 or city.f!=u.get("raid_owner",city.f):
  return v.kind in ["army","folk"] and u.p.distance_squared_to(v.p)<=196*196
 return true

func auto_allowed(u,v):
 if u.has("species") and v.kind=="den":return false
 if not in_raid(u,v):return false
 if u.kind!="army":return true
 if v.kind=="den":return u.lock_uid==v.uid or (u.assist and until>s.t and focus==v.uid)
 if v.kind!="beast":return true
 if u.lock_uid==v.uid or (u.assist and until>s.t and v.uid in [focus,defend]):return true
 if v.uid==u.aggro and u.angry>s.t:return true
 var victim=g.by_id.get(v.aim)
 if victim!=null and victim.f==u.f and victim.kind in ["cart","civilian","folk"]:return true
 if v.get("victim",-1)==u.f and v.get("alarm_end",0)>s.t:return true
 var idx=g.territory(v.p)
 return idx>=0 and s.cities[idx].f==u.f

func available(u,v):
 if v==null or v.get("asleep",false) or v.hp<=0 or v.uid==u.uid or (v.kind in ["folk","civilian"] and u.kind!="beast") or (v.kind=="officer" and (v.wounds>0 or v.post<0 or (v.post>0 and v.ready))):return false
 return g.enemy(u.f,v.f) and auto_allowed(u,v)
func target(u,r):
 var prev=g.by_id.get(u.aim)
 if u.kind=="beast" and u.order==6 and prev!=null and not in_raid(u,prev):
  u.aim=-1
  u.angry=0
  u.scan=0
  prev=null
 if u.scan>s.t and (prev==null or (available(u,prev) and prev.p.distance_squared_to(u.p)<r*r*1.35)):return prev
 if prev!=null and not u.assist and available(u,prev) and prev.p.distance_squared_to(u.p)<2401:
  u.scan=s.t+.2
  return prev
 u.scan=s.t+.18+(u.uid%5)*.037
 u.aim=-1
 var best=null
 var score:float=r*r
 var p:Vector2=u.p
 var ids=[u.aggro] if u.angry>s.t else []
 if (u.assist or u.kind=="spirit") and until>s.t:ids=[focus,defend]+ids
 for id in ids:
  var z=g.by_id.get(id)
  if available(u,z) and z.p.distance_squared_to(u.p)<maxf(score,300*300):
   u.aim=z.uid
   return z
 if not g.potential(p,u.f):return null
 var scan_list:Array=g.targets_for(p,u.f)
 var budget=36
 var my_e=-1
 if u.kind=="army":
  if u.job==1 and u.gear.size()>3 and u.gear[3] in [6,7,8,9]:my_e=[5,4,6,2][u.gear[3]-6]
  elif u.vision and u.get("element",-1)>=0:my_e=u.element
 for v:Dictionary in scan_list:
  var pos:Vector2=v.p
  var dd:float=pos.distance_squared_to(p)
  if my_e>=0 and v.get("aura_end",0.0)>s.t and v.get("mark",-1)>=0 and v.mark!=my_e:dd*=0.78
  if best!=null:
   budget-=1
   if budget<=0:break
  if dd>score or v.hp<=0 or (v.kind in ["folk","civilian"] and u.kind!="beast"):continue
  if not available(u,v):continue
  if v.kind=="den":dd*=1.35
  if dd<=score:
   best=v
   score=dd
   if dd<484:break
 if best!=null and available(u,best):u.aim=best.uid
 else:return null
 return best
func steer(u,dest,dt,speed):
 var bias:=Vector2.ZERO
 if u.p.distance_squared_to(dest)<25:
  u.walk=false
  return
 if u.step_at<=s.t:
  u.step_at=s.t+.26
  var count=0
  var p:Vector2=u.p
  for other:Dictionary in g.crowd(p):
   var vec:Vector2=p-other.p
   var dd:float=vec.length_squared()
   if other.uid==u.uid or dd>=26*26:continue
   bias+=vec.normalized()*(26-sqrt(dd)) if dd>0 else Vector2.from_angle(u.uid*2.4)*15
   count+=1
   if count>=5:break
  u.bias=bias.limit_length(30)
 var point=dest
 if u.p.distance_squared_to(dest)<120*120 and u.p.distance_squared_to(dest)>35*35 and u.bias.length_squared()>1:
  var nearby=dest+u.bias
  if g.roads.clear(u.p,nearby):point=nearby
 g.walk(u,point,dt,speed)

func go_home(u):
 u.order=0
 u.aim=-1
 u.lock_city=-1
 u.dest=u.home
 u.leashed=true
 u.scan=0

func fight(u,dt):
 if u.has("species"):
  g.wild.hunt(u,dt)
  return
 if u.kind=="den" and (u.get("cave",false) or (u.abyss and not u.opened)):return
 if u.kind=="ruler" and u.hp<u.maxhp*.22:
  var towns=g.homes(u.f)
  if not towns.is_empty():
   steer(u,g.closest(u.p,towns).p,dt,115)
   return
 if u.returning:
  if s.cities[u.base].f!=u.f:
   u.returning=false
   var own=g.homes(u.f)
   if not own.is_empty():g.towns.muster([u])
   else:u.order=0;u.dest=u.p
  elif u.p.distance_to(u.home)<=6:
   u.order=0
   u.returning=false
 var army=u.kind=="army"
 var lord=u.kind=="boss"
 if lord and u.hp>0:lord_skill(u)
 var pet=u.kind=="spirit"
 var den=u.kind=="den"
 var beast=u.kind=="beast"
 var patrol=beast and u.base>0 and u.order!=6
 if patrol:
  if u.p.distance_squared_to(u.home)>240*240:u.leashed=true
  if u.get("leashed",false):
   u.aim=-1
   u.dest=u.home
   u.angry=0
   if u.p.distance_squared_to(u.home)<35*35:u.leashed=false
   else:
    steer(u,u.home,dt,83)
    return
 var fallen=false
 if beast and u.order==6:
  var target_city=s.cities[u.lock_city]
  fallen=target_city.hp<=0 or target_city.f>=8 or target_city.f!=u.get("raid_owner",target_city.f)
  u.dest=target_city.p
  if u.p.distance_squared_to(u.dest)>RAID*RAID:
   if fallen:go_home(u)
   else:
    u.aim=-1
    steer(u,u.dest,dt,80)
   return
 if pet:
  if u.life<=s.t:
   u.hp=0
   return
  u.dest=hero.p+Vector2.from_angle(s.t*.95+u.job*TAU/3)*49
  if u.p.distance_to(hero.p)>335:u.p=g.roads.valid(u.dest)
 if u.member and (not g.friend(u.f,s.who) or g.enemy(u.f,s.who)):
  u.member=false
  u.assist=false
  u.order=0
  u.dest=u.home
 if army and u.order==1 and u.f==s.who and not u.member:u.order=0;u.dest=u.p
 if u.order==1:
  var form=int(s.get("formation",0))
  var fdir=Vector2.RIGHT
  if g.player.dest!=g.player.p:fdir=g.player.p.direction_to(g.player.dest)
  else:fdir=g.player.p.direction_to(g.world(g.mouse))
  if fdir.length()<0.1:fdir=Vector2.RIGHT
  if form==1:
   if army and u.job==0:u.dest=hero.p+fdir*38.0+fdir.orthogonal()*float(u.uid%5-2)*9.0
   else:u.dest=hero.p-fdir*(72.0+float(u.uid%3)*10.0)
  elif form==2:u.dest=hero.p+Vector2.from_angle(u.uid*2.4)*(78.0+float(u.uid%4)*8.0)
  else:u.dest=hero.p+Vector2.from_angle(u.uid*2.4)*(50.0+u.uid%4*11.0)
 if u.order==5:
  var escort=g.by_id.get(u.escort)
  if escort!=null:u.dest=escort.p
  else:u.order=1 if u.member else 0
 if u.order==4 and u.p.distance_to(u.dest)<7:
  var swap=u.home
  u.home=u.dest
  u.dest=swap
 var forced=null
 var siege_city=null
 if army and u.order==6 and (u.lock_uid>=0 or u.lock_city>=0):
  if u.lock_uid>=0:
   var focus_unit=g.by_id.get(u.lock_uid)
   if available(u,focus_unit):
    u.dest=focus_unit.p
    if u.p.distance_squared_to(u.dest)<230*230:forced=focus_unit
  elif u.lock_city<s.cities.size():
   var focus_city=s.cities[u.lock_city]
   if focus_city.f<8 and (g.enemy(u.f,focus_city.f) or g.authorized(u,focus_city.f)):
    siege_city=focus_city
    u.dest=siege_city.p
  if siege_city==null and (u.lock_uid<0 or not available(u,g.by_id.get(u.lock_uid))):
   u.lock_uid=-1
   u.lock_city=-1
   u.dest=u.p
   u.aim=-1
 if u.order in [2,6] and forced==null and siege_city==null and u.p.distance_to(u.dest)<7:
  if not u.get("route_points",[]).is_empty():u.dest=u.route_points.pop_front()
  elif army:u.order=0
 var radius=[33,164][u.job] if army else (168 if pet else (92 if lord or den else 36))
 if army and u.job==1 and u.get("elite",false) and u.f==4:radius*=1.2
 if beast:radius=[36,152,122][u.job]
 var search=radius if den or pet else maxf(radius,196)
 var v=forced
 if siege_city!=null and u.get("first_target",-1)==siege_city.f:
  var faction=siege_city.f
  v=g.closest(u.p,g.around(u.p).filter(func(other):return other.kind=="army" and other.f==faction and other.hp>0 and other.p.distance_squared_to(u.p)<=search*search))
  if v!=null:siege_city=null
 if siege_city!=null and u.p.distance_to(siege_city.p)>230:siege_city=null
 if siege_city!=null and u.p.distance_to(siege_city.p)>radius+30:
  steer(u,siege_city.p,dt,74)
  return
 if v==null and siege_city==null and u.order!=3 and u.get("march",0)<=s.t:v=target(u,search)
 if patrol and v!=null and v.p.distance_squared_to(u.home)>260*260:
  u.leashed=true
  u.aim=-1
  u.dest=u.home
  v=null
 if beast and u.order==6 and not fallen and g.wild.raid_building(u,s.cities[u.lock_city],v,radius,dt):return
 if beast and u.order==6 and fallen and v==null:
  u.scan=0
  v=target(u,196)
  if v==null:
   go_home(u)
   return
 if forced!=null:u.aim=forced.uid
 if v!=null and u.p.distance_squared_to(v.p)>(radius+6)*(radius+6):
  if not pet and not den:
   var previous=u.p
   steer(u,v.p,dt,91 if beast else 74)
   if beast and u.order==6 and u.p.distance_squared_to(s.cities[u.lock_city].p)>RAID*RAID:
    u.p=previous
    u.aim=-1
    u.angry=0
   return
  v=null
 var city=siege_city
 if city==null and v==null and not fallen and not patrol and not den and not pet and u.order!=3 and (u.f>=8 or s.route==2 or s.wars.size()>0):
  for c in s.cities:
   if c.f<8 and not (u.get("defensive",false) and c.f==s.who) and (not beast or u.order!=6 or u.lock_city==c.idx) and g.enemy(u.f,c.f) and u.p.distance_squared_to(c.p)<(radius+30)*(radius+30):
    city=c
    break
 if pet:g.walk(u,u.dest,dt,225)
 if v==null and city==null:
  if den or pet:return
  if u.f==9 and (u.life<=s.t or (lord and u.job==4)):
   u.life=s.t+2
   var aim=g.closest(u.p,s.cities.filter(func(z):return z.f<8 and not (s.route==2 and z.f==s.who)))
   u.dest=hero.p if aim==null or (lord and u.job==4) else aim.p
  if u.order==1 and u.p.distance_to(hero.p)>110:steer(u,u.dest,dt,122)
  elif u.p.distance_squared_to(u.dest)>25:steer(u,u.dest,dt,56 if u.f==9 else g.MARCH_SPEED)
  else:u.walk=false
  return
 if not pet:u.walk=false
 if u.cd>0:return
 u.attack_at=s.t
 u.cd=([.88,1.0][u.job] if army else (2.1 if den else 1.16))*(.66 if u.haste>s.t else 1.0)
 if army:
  u.cd*=g.progression.attack_interval_mult(u)
  if u.get("elite",false) and u.f==2:u.cd*=0.82
 var dmg=([25,30][u.job] if army else (13 if pet else (6 if den else (13 if u.kind=="beast" else (52 if lord and u.job==4 else (32 if lord else 21))))))
 if lord:dmg*=maxf(0.5,1.0-0.10*mini(3,int(s.get("seals",0))))
 if beast:
  dmg=[20,30,25][u.job]*(2.25 if u.get("abyss",false) else 1.0)
  u.cd=[1.1,1.0,2.05][u.job]
 if den and u.get("abyss",false):dmg=27
 if army:
  dmg=army_damage(u)
 if u.kind=="ruler":
  dmg=40*g.crises.raiden_mult(u)
  if v!=null and u.skill<=0:
   u.skill=12
   effect(u.p,108,u.f)
   for foe in each(u.p,108,u.f):deal(u,foe,45,u.f)
   if v.hp<=0:return
 if v!=null:
  var e=4 if pet else (u.f if u.vision and u.f<7 else -1)
  if u.kind=="beast" or (army and u.vision):e=u.element
  if army and u.job==1 and u.gear[3] in [6,7,8,9]:e=[5,4,6,2][u.gear[3]-6]
  if lord:e=[6,2,3,5,1][u.job]
  # 天命共鸣：260px 内友军普攻附带主角当前国家元素
  if e<0 and army and g.progression.in_aura(u):e=g.progression.burst_element()
  if radius>=70:shoot(u,v,dmg,e,340 if beast else 460)
  else:
   effect(u.p,31,u.f,"斩",.20,u.p.direction_to(v.p))
   deal(u,v,dmg,e)
 else:
  if (army and u.job==1) or (beast and u.job>0):
   shoot(u,city,dmg,u.element,385,true)
  else:
   g.damage_city(city,u,dmg*(4 if u.kind=="shade" and u.job==1 else 1))
   effect(u.p,0,u.f,"弧",.23,city.p)

func army_damage(u):
 var dmg=[25,30][u.job]
 dmg=(dmg+arm(u)+u.get("training_atk",0))*(1+.06*(u.get("level",1)-1))
 if u.gear[0] in g.WINDS:dmg+=6*int(s.get("wf_rank",0))
 if u.vision:dmg*=1.25
 if u.food<=0:dmg*=.5
 if s.who==2 and u.f==2 and u.p.distance_squared_to(hero.p)<195*195:dmg*=1.3
 # 精钢锻造（mil_1）攻击 +12%；破阵军械（mil_3）伤害再 +18%；国策永久加成：部队攻击 / 精锐攻击。
 dmg*=g.tech_tree.atk_mult(u.f)*g.tech_tree.damage_mult(u.f)*g.focus_tree.army_atk_mult(u.f)*(1.22 if u.f==5 else 1.0)
 if u.f>=0 and u.f<8 and u.get("elite",false):
  var ea=float(g.focus.mod("elite_atk",u.f))
  if ea>0.0:dmg*=1.0+ea
 if g.terrain(u.p)==4:dmg*=.72
 if u.get("elite",false) and u.f==5 and u.hp<u.maxhp*0.5:dmg*=1.3
 if s.t<=float(u.get("aura_expire",0.0)):dmg*=1.0+float(u.get("atk_aura",0.0))
 if u.get("ancient",false):dmg*=1.2
 # v1.0-rc2：编队共鸣 · 双火（攻击 +20%）/ 命之座 C6（主角 240px 内全军攻击 +12%）
 if g.progression.res_has(5) and g.progression.in_team(u):dmg*=1.2
 dmg*=g.progression.lightning_aura_bonus(u)
 return dmg


var chain_cd=0.0
func chain_feedback():
 if s.t<chain_cd:return
 chain_cd=s.t+1.0
 var h=hero
 var prog=g.progression
 var electro=prog.res_has(2)
 var cut=0.4+(0.3 if electro else 0.0)
 # 战意充能：元素反应 +12（双雷 +6），并缩减 E/Q 冷却（双雷额外再减 0.3 秒）
 prog.add_fury(12.0+(6.0 if electro else 0.0),"元素反应")
 h.ec=maxf(s.t,h.ec-cut)
 h.qc=maxf(s.t,h.qc-cut)
 for w in s.units:
  if w.uid==h.uid or w.hp<=0 or w.f!=s.who or w.kind not in ["army","officer"]:continue
  if w.p.distance_to(h.p)>220.0:continue
  w.stamina=100.0
  w.ec=maxf(s.t,float(w.get("ec",0.0))-cut)
  w.qc=maxf(s.t,float(w.get("qc",0.0))-cut)

func cast_burst():
 var h=hero
 var prog=g.progression
 if h.hp<=0:return false
 if prog.burst_active():
  g.hint("天命共鸣仍在持续")
  return false
 if h.ice>s.t or h.stun>0:return false
 if prog.fury()<99.999:
  g.hint("元素战意未满（%d / 100）"%int(prog.fury()))
  return false
 h.fury=0.0
 prog.start_burst()
 # 尤里卡统计：释放天命共鸣次数（u_nat_1 nat_train_3）。
 s.stat_burst=int(s.get("stat_burst",0))+1
 var e=prog.burst_element()
 h.attack_at=s.t
 h.cast_at=s.t
 g.shake(3.0)
 effect(h.p,180.0,e,"爆",.55)
 # 范围元素冲击波
 for v in each(h.p,180.0,s.who):
  deal(h,v,70.0+mastery(h)*0.8,e)
 for w in each(h.p,prog.burst_radius(),s.who,true):
  if w.kind in ["hero","army","officer"]:effect(w.p,30,e,"波",.4)
 g.note("【天命共鸣 · 全军总攻】8 秒内主角与 260px 友军攻速 +25%%、移速 +15%%，普攻附带%s元素"%g.ELE[e],true,true,h.p)
 g.hint("天命共鸣 · 全军总攻！")
 return true

func dash(dir):
 var h=hero
 if h.hp<=0:return false
 if s.t<float(h.get("dash_cd",0.0)):return false
 # v1.0-rc2：无限体力 —— 闪避不再检查或消耗体力（冷却 1.3 秒，无敌帧 0.35 秒）。
 if dir.length_squared()<0.01:dir=Vector2.RIGHT
 dir=dir.normalized()
 var from=h.p
 var to=(h.p+dir*75.0).clamp(Vector2(6,6),g.SIZE-Vector2(6,6))
 if g.roads.clear(h.p,to):h.p=to
 if from.distance_to(h.p)>6.0:
  # 视觉残影由 render_layer 在起点到终点间绘制 3 个 0.25 秒渐隐的青金/元素色分身。
  g.dash_ghosts.append([from,h.p,g.time,s.who])
  if g.dash_ghosts.size()>12:g.dash_ghosts.pop_front()
 h.dest=h.p
 h.walk=false
 h.stamina=100.0
 h.dash_cd=s.t+1.3
 h.dash_at=s.t
 h.invul=s.t+0.35
 h.kick=Vector2.ZERO
 # 命之座 C2：闪避后 3 秒内下次普攻元素附魔并增伤
 if g.progression.has_constellation(2):h.c2_until=s.t+3.0
 effect(from,24,s.who,"波",.28)
 effect(h.p,30,s.who,"斩",.25,h.p-dir*26.0)
 label(h.p,"闪避",0)
 g.rebuild_scan()
 return true

func check_rank(u):
 if u==null or u.kind!="army":return
 if int(u.get("level",1))>=3 and not u.get("veteran",false):
  u.veteran=true
  var bm=u.maxhp*0.15
  u.maxhp+=bm
  u.hp=minf(u.maxhp,u.hp+bm)
  u.defense=int(u.get("defense",0))+8
 if int(u.get("level",1))>=5 and not u.get("elite",false):
  u.elite=true
  u.chance=float(u.get("chance",0.0))*2.0
 # 纳塔专属「圣火古名刻录」（u_nat_2）：部队 Lv.3 即晋升精锐。
 if int(u.get("level",1))>=3 and not u.get("elite",false) and u.f>=0 and u.f<8 and g!=null and g.get("tech_tree")!=null and g.tech_tree.elite_at_lv3(u.f):
  u.elite=true

func rank_name(u):
 var lv=int(u.get("level",1))
 return "国卫精锐" if lv>=5 else ("老兵" if lv>=3 else "新兵")
func elite_name(f):
 return ["西风疾行","千岩不动","雷霆拔刀","学府秘识","律庭火器","燃素战魂","愚人严阵","群星游侠"][clampi(int(f),0,7)]
func elite_desc(f):
 return ["移速+15%且脱战回复生命","减伤+15%，护盾效果+15%","攻速+18%","元素精通+60","射程+20%，破甲+12%","低血时伤害+30%","免疫冻结，减伤+15%","对荒野/天理伤害+20%"][clampi(int(f),0,7)]

func tele(u,p,r,kind,dmg,ele,delay=1.2,extra={}):
 # 敌方 Boss 释放红圈预警大招：同步写入施法时间戳，驱动浮空施法与符文爆发姿态。
 u.cast_at=s.t
 var z={id=u.uid,f=u.f,p=p,from=u.p,r=r,kind=kind,start=s.t,stop=s.t+delay,at=s.t+delay,gap=99999.0,dmg=dmg,e=ele}
 z.merge(extra,true)
 s.fields.append(z)

func boss_wait(a,b):
 return randf_range(a,b)*g.crises.diff_boss_cd_mul()

func lord_skill(u):
 var nx=float(u.get("boss_next",0.0))
 if nx<=0.0:
  u.boss_next=s.t+boss_wait(3.0,5.0)
  return
 if s.t<nx:return
 var j=int(u.job)
 if j==0:
  var p=hero.p
  var arr=g.troops(s.who)
  if randf()<0.45 and not arr.is_empty():p=arr[randi()%arr.size()].p
  tele(u,p,95.0,"b_time",82.0,1)
  u.boss_next=s.t+boss_wait(8.5,11.5)
 elif j==1:
  var dir=u.p.direction_to(hero.p)
  var old=u.p
  var to=(u.p-dir*150.0).clamp(Vector2(20,20),g.SIZE-Vector2(20,20))
  tele(u,old,82.0,"b_space",68.0,2)
  if g.roads.clear(u.p,to):
   u.p=to
   u.dest=to
   u.walk=false
   g.rebuild_scan()
   tele(u,u.p,82.0,"b_space",68.0,2)
  else:tele(u,hero.p,88.0,"b_space",68.0,2)
  u.boss_next=s.t+boss_wait(8.0,10.5)
 elif j==2:
  tele(u,hero.p,78.0,"b_life",26.0,3)
  for k in 2:
   var gp=(u.p+Vector2.from_angle(k*PI+s.t)*52.0).clamp(Vector2(14,14),g.SIZE-Vector2(14,14))
   var sh=g.spawn(9,gp,"shade",k%2)
   sh.life=s.t+16.0
   sh.dest=hero.p
  u.boss_next=s.t+boss_wait(9.5,12.0)
 elif j==3:
  var dir=u.p.direction_to(hero.p)
  tele(u,(u.p+dir*132.0).clamp(Vector2(10,10),g.SIZE-Vector2(10,10)),128.0,"b_death",72.0,4,1.2,{"dir":dir})
  u.boss_next=s.t+boss_wait(8.0,10.5)
 else:
  if not u.get("phase2",false):
   if u.hp<=u.maxhp*0.5:
    u.phase2=true
    u.boss_mode=0
    g.note("天理维系者进入「终焉裁决」· 红黑方块与十字红莲射线将交替降临！")
    u.boss_next=s.t+1.4
    return
   tele(u,hero.p,78.0,"b_cube",60.0,5)
   u.boss_next=s.t+boss_wait(8.0,10.0)
  else:
   var mode=int(u.get("boss_mode",0))
   if mode==0:
    var pts=[hero.p,hero.p+Vector2(118,42),hero.p+Vector2(-118,-42)]
    for pt in pts:tele(u,pt.clamp(Vector2(20,20),g.SIZE-Vector2(20,20)),58.0,"b_cube",80.0,5,1.4)
    u.boss_mode=1
    u.boss_next=s.t+5.0
   else:
    tele(u,hero.p,320.0,"b_ray",68.0,5,1.4)
    u.boss_mode=0
    u.boss_next=s.t+5.0

func boss_field(z,u):
 if g.player.p.distance_to(z.p)<900.0:g.shake(4.0)
 var hm=maxf(0.2,1.0-0.12*mini(3,int(s.get("seals",0))))
 match z.kind:
  "b_time":
   effect(z.p,z.r,1,"爆",.5)
   for v in each(z.p,z.r,z.f):
    v.slow=s.t+3.0
    deal(u,v,z.dmg,1)
   s.worker_freeze=s.t+3.0
  "b_space":
   effect(z.p,z.r,2,"爆",.5)
   for v in each(z.p,z.r,z.f):deal(u,v,z.dmg,2)
  "b_life":
   effect(z.p,z.r,3,"爆",.5)
   for v in each(z.p,z.r,z.f):deal(u,v,z.dmg,3)
   for v in each(z.p,z.r+40.0,z.f,true):
    if v.f==9:heal(v,v.maxhp*0.08*hm)
  "b_death":
   var dv=z.get("dir",Vector2.RIGHT)
   effect(z.p,z.r,4,"斩",.4,z.p+dv*z.r)
   for v in each(z.p,z.r+160.0,z.f):
    var to=v.p-z.from
    if to.length()<=z.r+40.0 and absf(dv.angle_to(to))<=0.68:
     v.wither=s.t+4.0
     deal(u,v,z.dmg,4)
  "b_cube":
   effect(z.p,64.0,5,"爆",.5)
   for v in each(z.p,62.0,z.f):deal(u,v,z.dmg,5)
  "b_ray":
   effect(z.p,80.0,5,"爆",.45)
   for v in each(z.p,z.r,z.f):
    if absf(v.p.x-z.p.x)<=58.0 or absf(v.p.y-z.p.y)<=58.0:deal(u,v,z.dmg,5)
 z.stop=s.t-0.02
