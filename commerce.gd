extends RefCounted
# 市场没有地图占地。商人及其载货、合约和往返进度随单位存档。
const TAX=[.1,.2,.4]
const SPEED=104.0
const FEE=30
var g
var s:
 get:return g.s
var estimates={}
func bind(game):
 g=game
 estimates.clear()
 for a in s.n:a.merge({arrears=0,receipts=[],today=0.0})

func revenue(c):
 var a=s.n[c.f]
 # 仓储律法（agri_2）：全国税收 +15%；国策永久加成：税收 / 商贸收益。
 var tax=c.pop*TAX[a.tax]*g.tech_tree.tax_mult(c.f)*g.focus_tree.tax_mult(c.f)
 if g.court.trait_at(c)=="trade":tax*=1.0+0.15*g.court.trait_power(c)
 if c.f==1 and s.who==1 and g.domestic():tax*=1.3
 var n=c.pop
 var market=0
 for k in [1,10,20,30,40,60,80,100]:
  if n>=k:market+=1
 var multiplier=1.3 if c.mood>=90 else (1.1 if c.mood>=70 else (1.0 if c.mood>=50 else (.7 if c.mood>=30 else (.4 if c.mood>=10 else 0.0))))
 # 商贸理财：市场收入 +30%；科技通商法典 / 契约摩拉票号等市场加成（market_mult）。
 var gross=[0,1,2,4,6,8,10,12,15][market]*multiplier*(1.30 if c.policy==5 else 1.0)*g.tech_tree.market_mult(c.f)
 if g.crises.liyue_boom():
  tax*=1.2
  gross*=1.2
 # 璃月 · 群玉阁总部：全国税收 +25%
 tax*=g.progression.wonder_tax_mult(c.f)
 # 国策 · 商贸收益加成（市集与商路）与科技通商分支（驿道邮传 / 市舶通商 / 万邦来朝 / 自由之翼）。
 gross*=g.focus_tree.trade_mult(c.f)*g.tech_tree.trade_mult(c.f)
 return [tax,5 if g.seat(c.f)==c.p and n>0 else 0,gross]

func worker(u):
 return u.get("merchant",false) or u.kind=="scholar" or (u.kind=="officer" and u.post==1)
func extras(f,city=-1):
 var amount=0
 for u in s.units:
  if u.f!=f or u.hp<=0 or not worker(u):continue
  if city<0:
   amount+=1
   continue
  var base=u.city if u.kind=="officer" else u.base
  if base<0 or s.cities[base].f!=f:base=g.homes(f)[0].idx
  if base==city:amount+=1
 return amount

func ledger(f):
 var b={tax=0.0,capital=0,market=0.0,army=0,merc=0,merchants=0,scholars=0,governors=0,buildings=0,trade=0.0}
 var a=s.n[f]
 for c in g.homes(f):
  if c.idx in s.decisions:continue
  var income=revenue(c)
  b.tax+=income[0]
  b.capital+=income[1]
  b.market+=income[2]
  b.buildings+=c.build[5]+c.build[4]+2*c.build[7]
 for u in s.units:
  if u.f!=f or u.hp<=0:continue
  if u.kind=="army":
   if u.get("mercenary",false):b.merc+=6
   else:b.army+=3
  elif u.kind=="scholar":b.scholars+=2
  elif u.kind=="officer" and u.post==1:b.governors+=3
  elif u.get("merchant",false):b.merchants+=1
 for n in a.receipts:b.trade+=n
 b.trade/=maxi(1,a.receipts.size())
 b.expense=b.army+b.merc+b.merchants+b.scholars+b.governors+b.buildings
 b.net=b.tax+b.capital+b.market-b.expense
 return b

func dismissal_city(u):
 if u==null or u.kind!="army" or u.hp<=0 or u.f>=8:return null
 var idx=g.territory(u.p)
 if idx<0 or s.cities[idx].f!=u.f:return null
 return s.cities[idx]

func dismiss(u,desert=false):
 if u==null or u.hp<=0 or u.kind!="army" or u.f>=8:return false
 var town=dismissal_city(u)
 if not desert and not u.get("mercenary",false):
  if town==null:
   if u.f==s.who:g.hint("正规军须先回到本国城市领土内")
   return false
  town.pop+=1
  g.towns.sync_people(town)
 if u.f==s.who and not desert:
  for item in u.gear:
   if item>=0:s.bag[item]+=1
  g.hint("已解雇，装备已归还" if u.get("mercenary",false) else g.CAPS[town.idx]+" 增加 1 名居民，装备已归还")
 u.member=false
 u.assist=false
 u.hp=0
 u.walk=false
 s.units.erase(u)
 g.rebuild_scan()
 return true

func settle(f,b):
 var a=s.n[f]
 a.receipts.append(a.today)
 if a.receipts.size()>7:a.receipts.pop_front()
 a.today=0.0
 var overdue=a.arrears
 a.arrears=overdue+1 if a.r[0]+.00001<b.expense else 0
 a.r[0]=maxf(0,snappedf(a.r[0]-b.expense,.000001))
 var days=a.arrears
 if days==0:
  if overdue and f==s.who:g.note("财政恢复 · 日常开支已付清")
  return
 if f==s.who and days in [1,3,5,7,10]:
  g.note("财政危机 · 连续欠薪 %d 天，"%days+{1:"请增加收入或裁军",3:"军队士气开始下降",5:"科研暂停，满意度下降",7:"雇佣兵开始离队",10:"正规军开始逃亡"}[days])
 if days>=3:
  for u in g.troops(f):u.morale=maxf(0,u.morale-5)
 if days>=5:
  for c in g.homes(f):
   c.mood=maxf(0,c.mood-2)
   if c.mood<=0:g.capture(c,8)
 for kind in [true,false]:
  if days<(7 if kind else 10):continue
  for u in g.troops(f):
   if u.get("mercenary",false)==kind:
    dismiss(u,true)
    if f==s.who:g.note("欠薪 · 一名雇佣兵离队" if kind else "欠薪 · 一名正规军逃亡")
    break
 if f!=s.who:
  a.tax=1 if g.homes(f).any(func(c):return c.mood<60) else 2
  if days>=2:
   var army=g.troops(f)
   if army.size()>g.homes(f).size():
    for u in army:
     if dismissal_city(u)!=null:
      dismiss(u)
      break
  if days<=2:
   for target in 7:
    if target==s.who or target==f or g.enemy(f,target) or g.homes(target).is_empty():continue
    if s.n[target].r[0]>=40 and a.r[2]>=30:
     order(g.homes(f)[0] if not g.homes(f).is_empty() else null,target,2,20,false)
     break

func record(f,amount):
 # 璃月 · 群玉阁总部：跨国商路收益 +30%；国策商贸收益加成与科技国政通商分支加成。
 amount*=g.progression.wonder_trade_mult(f)*g.focus_tree.trade_mult(f)*g.tech_tree.trade_mult(f)
 var a=s.n[f]
 a.r[0]+=amount
 a.today+=amount
 if f==s.who:s.profit+=amount

func merchant(c):
 for u in s.units:
  if u.get("merchant",false) and not u.get("retire",false) and u.base==c.idx and u.hp>0 and u.f==c.f:return u
 return null
func recruit(c):
 if c.f>=8 or c.hp<=0 or merchant(c)!=null:return null
 if c.pop<2:
  if c.f==s.who:g.hint("招募商人后至少保留 1 名居民")
  return null
 if not g.pay(c.f,[FEE]):return null
 g.lose(c,1)
 g.towns.sync_people(c)
 var u=g.spawn(c.f,c.p,"cart")
 u.base=c.idx
 u.mission="商人"
 u.merge({merchant=true,returning_trade=false,partner=-1,shipment=0.0,trips=0,earned=0,claim=0})
 return u

func valid(c,d):
 return c.idx!=d.idx and c.f<8 and d.f<8 and c.hp>0 and d.hp>0 and not g.enemy(c.f,d.f)
func estimate(c,d):
 # 以实际路网长度与地形估算，不使用运行计时器。新路落成后重新计算。
 var key=Vector3i(c.idx,d.idx,s.get("links",[]).size())
 if estimates.has(key):return estimates[key]
 var line=g.roads.trade_path(c.p,d.p)
 if line.is_empty():line=g.roads.route(c.p,d.p,false)
 line.append(d.p)
 var at=c.p
 var secs=0.0
 for p in line:
  var steps=maxi(1,ceili(at.distance_to(p)/65.0))
  var dist=at.distance_to(p)/steps
  for j in steps:secs+=dist/(SPEED*g.ground_speed(g.terrain(at.lerp(p,(j+.5)/steps))))
  at=p
 estimates[key]=secs*2
 return secs*2

func relations(f,i):
 if f==i:return ["国内",6]
 if g.friend(f,i):return ["同盟",35]
 var bond=g.bond(f,i)
 if bond>=50:return ["亲密",30]
 if bond>=20:return ["友好",25]
 if bond< -19:return ["冷淡",10]
 return ["中立",20]
func quote(c,d):
 var rel=relations(c.f,d.f)
 var secs=estimate(c,d)
 var ratio=clampf(secs/(3*g.DAY),1,5) if c.f!=d.f else 1.0
 # 商贸理财：商路收益 +20%。
 return {seconds=secs,rate=ratio,amount=roundi(rel[1]*ratio*(1.2 if c.policy==5 else 1.0)),relation=rel[0]}

func load_grain(c,d):
 if c.f!=d.f:return 0.0
 g.reconcile(c.f)
 var demand=c.pop+g.army_rations(c)+extras(c.f,c.idx)
 var need=d.pop+g.army_rations(d)+extras(d.f,d.idx)
 var incoming=0.0
 for u in s.units:
  if u.f==c.f and u.hp>0 and u.get("shipment",0)>0 and (u.base if u.back else u.target)==d.idx:incoming+=u.shipment
 var days=clampf(estimate(c,d)/(2*g.DAY),0,5)
 var net=need-g.harvest(d)
 var projected=d.stock[1]+incoming-days*maxf(0,net)
 var emergency=projected<need*2
 var reserve=((2 if projected<need else 3) if emergency else 6)*demand+days*maxf(0,demand-g.harvest(c))
 var surplus=maxf(0,c.stock[1]-reserve)
 var target=(5 if net>0 else 3)*need
 var load=floorf(minf(surplus,clampf(target-projected,0,clampf(2*need,16,120))))
 c.stock[1]-=load
 s.n[c.f].r[1]-=load
 return load

func depart(u,d):
 var c=s.cities[u.base]
 if u.f!=c.f or u.hp<=0 or not valid(c,d) or u.back or u.target>=0:return false
 u.target=d.idx
 u.partner=d.f
 u.dest=d.p
 u.price=quote(c,d).amount
 u.shipment=load_grain(c,d)
 return true

func recall(u):
 u.returning_trade=true
 u.back=true
 u.dest=s.cities[u.base].p

func trade_tick(u,dt):
 var c=s.cities[u.base]
 if c.f!=u.f or c.hp<=0:
  var refuge=g.closest(u.p,g.homes(u.f).filter(func(t):return t.hp>0))
  if refuge==null:
   u.hp=0
   return
  u.base=refuge.idx
  u.retire=true
  recall(u)
 if u.target<0 and not u.back:
  u.walk=false
  return
 if not u.returning_trade:
  var d=s.cities[u.target]
  if d.f!=u.partner or not valid(c,d):recall(u)
 g.walk(u,g.roads.cart_target(u),dt,SPEED)
 if u.p.distance_to(u.dest)>=2:return
 u.p=u.dest
 if u.shipment>0 and (u.back or s.cities[u.target].f==u.f):
  var port=c if u.back else s.cities[u.target]
  port.stock[1]+=u.shipment
  s.n[u.f].r[1]+=u.shipment
  u.shipment=0.0
 if not u.back:
  u.claim=u.price
  if u.f==s.who and u.partner!=s.who and u.partner<7 and g.any_intel():u.claim=int(round(u.claim*1.15))
  u.shipment=load_grain(s.cities[u.target],c)
  u.back=true
  u.dest=c.p
  return
 if u.claim>0:
  record(u.f,u.claim)
  u.earned+=u.claim
  u.trips+=1
  if u.f==s.who and u.partner!=s.who and u.partner<7:g.credit(u.partner,1,2)
  # 尤里卡统计：完成一次跨国贸易往返（agri_5 trade_route_3 / u_mond_1 mond_trade_2）。
  if u.partner!=u.f and u.f>=0 and u.f<8:s.n[u.f].stat_trade=int(s.n[u.f].get("stat_trade",0))+1
  u.claim=0
 var stop=u.returning_trade
 var target=u.target
 u.returning_trade=false
 u.target=-1
 u.back=false
 u.walk=false
 if u.get("retire",false):
  c.pop+=1
  g.towns.sync_people(c)
  u.hp=0
 elif not stop:depart(u,s.cities[target])
 elif u.f==s.who:g.note(g.CAPS[c.idx]+"商人已安全返城，可重新指派")

# 单次买卖使用临时货车。出发先扣本方货物，目的国实际收货时支付。
func manual_price(f,i,item,qty,buy):
 var sale=g.price(i,item) if f==s.who else 15
 var unit=maxi(sale+4,roundi(12+s.n[f].r[item]*.01)) if buy else sale
 return maxi(1,ceili(unit*qty/20.0) if buy else floori(unit*qty/20.0))

func order(c,i,item,qty,buy):
 if c==null or c.f>=8 or i<0 or i>=7 or c.f==i or item not in [1,2,3] or qty not in [10,20,50]:return false
 var f=c.f
 if g.homes(i).is_empty() or g.enemy(f,i) or (f!=s.who and i==s.who):
  if f==s.who:g.hint("对方已灭国或双方正在交战")
  return false
 if s.units.any(func(v):return v.hp>0 and v.f==f and v.target==i and v.has("purchase") and not v.back):
  if f==s.who:g.hint("前一笔交易尚未交货")
  return false
 var price=manual_price(f,i,item,qty,buy)
 if s.n[i].r[item if buy else 0]<(qty if buy else price):
  if f==s.who:g.hint("对方现有库存或金币不足")
  return false
 var cost=[0,0,0,0]
 cost[0 if buy else item]=price if buy else qty
 if not g.pay(f,cost):return false
 g.reconcile(f)
 var u=g.spawn(f,c.p,"cart")
 u.mission="采购商队" if buy else "出口商队"
 u.base=c.idx
 u.purchase=buy
 u.qty=qty
 u.price=price
 u.goods=item
 u.target=i
 u.dest=g.seat(i)
 u.exchanged=false
 if f==s.who:g.hint("商队已出发，安全返程后入库")
 return true

func exchange(u):
 var i=u.target
 var f=u.f
 var dst=s.n[i]
 if not u.back:
  var allowed=not g.enemy(f,i) and not g.homes(i).is_empty() and u.dest==g.seat(i)
  if allowed and dst.r[u.goods if u.purchase else 0]>=(u.qty if u.purchase else u.price):
   var sign_=-1 if u.purchase else 1
   dst.r[u.goods]+=sign_*u.qty
   dst.r[0]-=sign_*u.price
   u.exchanged=true
   g.reconcile(i)
   if f==s.who:g.credit(i,1,8)
  elif f==s.who:g.note("交易未成交，商队携原物返程")
  if f==s.who:g.crises.on_cart_arrived(u)
  u.back=true
  u.dest=s.cities[u.base].p if s.cities[u.base].f==f else g.seat(f)
  return
 # 采购成功或出口失败时返还货物，其他情况带回金币。
 if u.purchase==u.exchanged:
  s.n[f].r[u.goods]+=u.qty
  var port=s.cities[u.base]
  if port.f==f:port.stock[u.goods]+=u.qty
 elif u.exchanged:record(f,u.price)
 else:s.n[f].r[0]+=u.price
 g.reconcile(f)
 if f==s.who:g.note(("完成交易 · " if u.exchanged else "退回 · ")+("%d "%u.qty+g.GOODS[u.goods] if u.purchase==u.exchanged else "%d 金"%u.price))
 u.hp=0

func assign_ai(f):
 var cs=g.homes(f)
 if cs.is_empty() or s.n[f].arrears>0:return
 # 缺粮时，富余城市的空闲商人优先建立国内粮路。
 var poor=null
 var rich=null
 for city in cs:
  var demand=city.pop+g.army_rations(city)+extras(f,city.idx)
  if city.stock[1]<demand*2 and g.harvest(city)<demand and (poor==null or city.stock[1]<poor.stock[1]):poor=city
  if city.stock[1]>demand*3 and (rich==null or city.stock[1]>rich.stock[1]):rich=city
 if poor!=null and rich!=null and valid(rich,poor):
  var supplier=merchant(rich)
  if supplier==null and rich.pop>=18 and s.n[f].r[0]>=85:supplier=recruit(rich)
  if supplier!=null and supplier.target<0 and not supplier.back:depart(supplier,poor)
 var src=cs[0]
 var u=merchant(src)
 if u==null and src.pop>=18 and s.n[f].r[0]>=85 and src.stock[1]>src.pop:u=recruit(src)
 if u==null or u.target>=0 or u.back:return
 var choices=s.cities.filter(func(d):return d.idx<7 and d.f!=f and d.f!=s.who and valid(src,d))
 var dest=g.closest(src.p,choices)
 if dest!=null:depart(u,dest)

