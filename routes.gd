extends RefCounted
# ============================================================================
# routes.gd —— 全局时间最优自动寻路引擎（Global Time-Optimal Pathfinding）
# 以「真实通行耗时」为唯一最优标准：每个 1536×1024 导航格的单位距离耗时
#   cost(t) = 1.0 / ground_speed(t)（与 simulation.gd 的 ground_speed 表严格对齐）。
# 拓扑：东西圆柱世界（x = 0 ↔ 64000 首尾相接）。
# 四路候选（直达 / 局部精确格网 8 邻域时间加权 A* / 全局区域图 TimeAStar（纯陆+两栖）/
# 公路网高速通道拼接）全部用 path_time() 精确裁决，胜出者再做保优时间拉直。
# ============================================================================

const WORLD_W=64000.0
const WORLD_H=40000.0
const HALF_W=32000.0
const STEP=Vector2(64000.0/1536,40000.0/1024)
const DIM=Vector2i(1536,1024)
const GRID_W=1536
const GRID_H=1024
const GRID_N=1572864
const MAX_SPEED=1.34
# 单步最短跨度（纵向格高）与对角格心距，用于格网 A* 的严格可采纳启发下界。
const STEP_MIN=39.0625
const DIAG_LEN=57.1131341
const OCTILE_UNIT=39.0625/1.34
const SQRT2=1.4142135623730951
# 地形编号与 simulation.gd 的 BIOME / ground_speed 表一致：
# 0 平原 1 海洋 2 雪原 3 沙漠 4 浅水/河 5 道路 6 山脉(不可通行) 7 林地 8 桥梁
# cost = 1 / [1.0,.72,.78,.9,.67,1.34,.61,.8,1.34]
const COST=[1.0/1.0,1.0/0.72,1.0/0.78,1.0/0.9,1.0/0.67,1.0/1.34,1.0e9,1.0/0.8,1.0/1.34]
const NDX=[1,1,0,-1,-1,-1,0,1]
const NDY=[0,1,1,1,0,-1,-1,-1]
const NDIAG=[false,true,false,true,false,true,false,true]
const CACHE_CAP=2048
const PATH_CACHE_CAP=1536
const EPS_T=1.0e-4
# 区域图节点（同地形可通行细区按连通关系聚合成的紧凑簇）的目标格数预算。
# 簇面积均衡，既保证 TimeAStar 查询只有约 1.7k 节点，又保证簇内细区连通可绕行。
const CLUSTER_CELLS=1800

# 区域图加权 A*：边权在 prepare() 预计算（簇质心 → 门户格 → 邻簇质心 的真实地形耗时），
# 启发函数取环绕距离 / 1.34（世界最高速度），绝不大于真实剩余耗时，保证 A* 最优性。
class TimeAStar extends AStar2D:
 var weights={}
 var half_w=32000.0
 var full_w=64000.0
 func _compute_cost(u:int,v:int)->float:
  var w=float(weights.get((u<<16)|v,-1.0))
  if w<0.0:return 1.0e15
  return w
 func _estimate_cost(u:int,v:int)->float:
  var a=get_point_position(u)
  var b=get_point_position(v)
  var dx=absf(b.x-a.x)
  if dx>half_w:dx=full_w-dx
  var dy=b.y-a.y
  return sqrt(dx*dx+dy*dy)/1.34

var dry=TimeAStar.new()
var fleet=TimeAStar.new()
var weights={}
var features:PackedByteArray
var zone=PackedInt32Array()
var gates={}
var paths={}
# 区域图（簇）结构
var region_cluster=PackedInt32Array()
var cluster_count=0
var cluster_zone=PackedInt32Array()
var zone_type=PackedInt32Array()
# 细区邻接 CSR（prepare 时由 atlas 门户边构建，供簇内绕行与簇构建使用）
var fine_head=PackedInt32Array()
var fine_to=PackedInt32Array()
var fine_self=PackedInt32Array()
var fine_other=PackedInt32Array()
# 公路网（官道折线，十字路口拆边）
var trade=AStar2D.new()
var junctions={}
var trade_ids=PackedInt64Array()
var trade_rev=0
# 路线结果 LRU 缓存：key → [PackedVector2Array 航点, float 耗时]
var cache={}
var cache_order=[]
# 局部格网 A* 的扁平复用数组（按代次戳避免每次清空 150 万格）
var _gcost=PackedFloat64Array()
var _gpar=PackedInt32Array()
var _gstamp=PackedInt32Array()
var _gstate=PackedByteArray()
var _gen=0
var _hf=PackedFloat64Array()
var _hc=PackedInt32Array()
var _hsize=0
var _pop_f=0.0
var _grid_calls=0
# 每格通行代价（COST[terrain]，山脉=1e9；dry 版海洋亦为 1e9），供格网 A* 热循环直接读取。
var _cell_cost=PackedFloat32Array()
var _cell_cost_dry=PackedFloat32Array()

# ---------------------------------------------------------------- 基础原语

func wrap_dx(from_x:float,to_x:float)->float:
 return fposmod(to_x-from_x+HALF_W,WORLD_W)-HALF_W

func wrap_delta(d:Vector2)->Vector2:
 return Vector2(fposmod(d.x+HALF_W,WORLD_W)-HALF_W,d.y)

func wrap_dist(p:Vector2,q:Vector2)->float:
 var dx=wrap_dx(p.x,q.x)
 var dy=q.y-p.y
 return sqrt(dx*dx+dy*dy)

func region(c:Vector2i)->int:
 var k=4*(GRID_W*clampi(c.y,0,GRID_H-1)+clampi(c.x,0,GRID_W-1))
 return (features[k+1]<<8)|features[k+2]

func cell(p:Vector2)->Vector2i:
 return Vector2i(p/STEP).clamp(Vector2i.ZERO,DIM-Vector2i.ONE)

func center(v:Vector2i)->Vector2:
 return (Vector2(v)+Vector2.ONE*.5)*STEP

func center_cell(k:int)->Vector2:
 return center(Vector2i(k%GRID_W,k/GRID_W))

func at(v:Vector2i)->int:
 return features[(clampi(v.y,0,GRID_H-1)*GRID_W+clampi(v.x,0,GRID_W-1))<<2]

func cost_of(t:int)->float:
 if t<0 or t>8:return 1.0
 return COST[t]

func _bad(t:int,mode:int)->bool:
 if t==6:return true
 if mode==1:return t==1
 if mode==2:return t!=5 and t!=8
 return false

# 把不可通行目标点（山脉格）重定位到最近可落脚格；
# 传入 from 时优先选择「朝向 from 一侧」且直线可达的最近落脚点，避免落到山脊背面。
func valid(p:Vector2,from:Vector2=Vector2.INF)->Vector2:
 var q=Vector2(clampf(p.x,6.0,WORLD_W-6.0),clampf(p.y,6.0,WORLD_H-6.0))
 var a=cell(q)
 if at(a)!=6:return q
 var has_from=from!=Vector2.INF and is_finite(from.x) and is_finite(from.y)
 var dir=Vector2.ZERO
 if has_from:
  var dv=wrap_delta(Vector2(fposmod(from.x,WORLD_W),clampf(from.y,0.0,WORLD_H))-q)
  if dv.length_squared()>1.0e-6:dir=dv.normalized()
  else:has_from=false
 var best1=INF
 var r1=q
 var best2=INF
 var r2=q
 var best3=INF
 var r3=q
 for n in range(1,61):
  if (n-1)*STEP.y>best3:break
  if has_from and best1<INF and (n-1)*STEP.y>best1:break
  for j in range(-n,n+1):
   for t in [Vector2i(j,n),Vector2i(j,-n),Vector2i(n,j),Vector2i(-n,j)]:
    var b=a+t
    if not Rect2i(Vector2i.ZERO,DIM).has_point(b) or at(b)==6:continue
    var c=center(b)
    var rel=wrap_delta(c-q)
    var d=rel.length()
    if d>=best3 and (not has_from or (d>=best2 and d>=best1)):continue
    if d<best3:
     best3=d
     r3=c
    if has_from:
     var side=rel.dot(dir)
     if side>=-0.5*STEP.y:
      if d<best2:
       best2=d
       r2=c
      if d<best1 and clear_wrapped(from,c):
       best1=d
       r1=c
 if not has_from:return r3
 if best1<INF:return r1
 if best2<INF:return r2
 return r3

# 精确 DDA：mode 0=全通行(仅禁山) 1=仅陆(禁海+山) 2=仅最快路面(道路/桥)。
# measure=false 返回 0.0(可通) / INF(不可通)；measure=true 返回沿格实际穿过长度 × cost(terrain) 的耗时。
# 严格防斜角穿山缝：对角跨格时若两条正交相邻格均不可通行则判堵。
func _dda_scan(ax:float,ay:float,bx:float,by:float,mode:int,measure:bool)->float:
 var feats=features
 var sx=STEP.x
 var sy=STEP.y
 var cx=clampi(int(floor(ax/sx)),0,GRID_W-1)
 var cy=clampi(int(floor(ay/sy)),0,GRID_H-1)
 var ex=clampi(int(floor(bx/sx)),0,GRID_W-1)
 var ey=clampi(int(floor(by/sy)),0,GRID_H-1)
 var m1=mode==1
 var m2=mode==2
 var t=feats[(cy*GRID_W+cx)<<2]
 if t==6 or (m1 and t==1) or (m2 and t!=5 and t!=8):return INF
 var dxw=bx-ax
 var dyw=by-ay
 var seglen=0.0
 if measure:seglen=sqrt(dxw*dxw+dyw*dyw)
 var acc=0.0
 var tprev=0.0
 var dirx=0
 var diry=0
 var tdx=INF
 var tdy=INF
 var tmx=INF
 var tmy=INF
 if dxw>0.0:
  dirx=1
  tdx=sx/dxw
  tmx=((cx+1)*sx-ax)/dxw
 elif dxw<0.0:
  dirx=-1
  tdx=-sx/dxw
  tmx=(cx*sx-ax)/dxw
 if dyw>0.0:
  diry=1
  tdy=sy/dyw
  tmy=((cy+1)*sy-ay)/dyw
 elif dyw<0.0:
  diry=-1
  tdy=-sy/dyw
  tmy=(cy*sy-ay)/dyw
 var cur_cost=COST[t]
 var guard=0
 while (cx!=ex or cy!=ey) and guard<4200:
  guard+=1
  if cx==ex:
   if measure:
    var tc0=tmy if tmy<1.0 else 1.0
    if tc0>tprev:acc+=(tc0-tprev)*seglen*cur_cost
    tprev=tc0
   cy+=diry
   tmy+=tdy
  elif cy==ey:
   if measure:
    var tc1=tmx if tmx<1.0 else 1.0
    if tc1>tprev:acc+=(tc1-tprev)*seglen*cur_cost
    tprev=tc1
   cx+=dirx
   tmx+=tdx
  elif tmx<tmy-1.0e-9:
   if measure:
    var tc2=tmx if tmx<1.0 else 1.0
    if tc2>tprev:acc+=(tc2-tprev)*seglen*cur_cost
    tprev=tc2
   cx+=dirx
   tmx+=tdx
  elif tmy<tmx-1.0e-9:
   if measure:
    var tc3=tmy if tmy<1.0 else 1.0
    if tc3>tprev:acc+=(tc3-tprev)*seglen*cur_cost
    tprev=tc3
   cy+=diry
   tmy+=tdy
  else:
   if measure:
    var tc4=tmx if tmx<1.0 else 1.0
    if tc4>tprev:acc+=(tc4-tprev)*seglen*cur_cost
    tprev=tc4
   var tx=feats[((cy*GRID_W)+(cx+dirx))<<2]
   if tx==6 or (m1 and tx==1) or (m2 and tx!=5 and tx!=8):
    var ty=feats[((cy+diry)*GRID_W+cx)<<2]
    if ty==6 or (m1 and ty==1) or (m2 and ty!=5 and ty!=8):return INF
   cx+=dirx
   cy+=diry
   tmx+=tdx
   tmy+=tdy
  t=feats[(cy*GRID_W+cx)<<2]
  if t==6 or (m1 and t==1) or (m2 and t!=5 and t!=8):return INF
  cur_cost=COST[t]
 if measure and tprev<1.0:acc+=(1.0-tprev)*seglen*cur_cost
 return acc if measure else 0.0

# 热路径特化：全通行(mode 0)的耗时 DDA（segment_time 默认路径），比通用版本少分支。
func _dda_time0(ax:float,ay:float,bx:float,by:float)->float:
 var feats=features
 var sx=STEP.x
 var sy=STEP.y
 var cx=clampi(int(floor(ax/sx)),0,GRID_W-1)
 var cy=clampi(int(floor(ay/sy)),0,GRID_H-1)
 var ex=clampi(int(floor(bx/sx)),0,GRID_W-1)
 var ey=clampi(int(floor(by/sy)),0,GRID_H-1)
 var t=feats[(cy*GRID_W+cx)<<2]
 if t==6:return INF
 var dxw=bx-ax
 var dyw=by-ay
 var seglen=sqrt(dxw*dxw+dyw*dyw)
 var acc=0.0
 var tprev=0.0
 var dirx=0
 var diry=0
 var tdx=INF
 var tdy=INF
 var tmx=INF
 var tmy=INF
 if dxw>0.0:
  dirx=1
  tdx=sx/dxw
  tmx=((cx+1)*sx-ax)/dxw
 elif dxw<0.0:
  dirx=-1
  tdx=-sx/dxw
  tmx=(cx*sx-ax)/dxw
 if dyw>0.0:
  diry=1
  tdy=sy/dyw
  tmy=((cy+1)*sy-ay)/dyw
 elif dyw<0.0:
  diry=-1
  tdy=-sy/dyw
  tmy=(cy*sy-ay)/dyw
 var cur_cost=COST[t]
 var guard=0
 while (cx!=ex or cy!=ey) and guard<4200:
  guard+=1
  if cx==ex:
   var tc0=tmy if tmy<1.0 else 1.0
   if tc0>tprev:acc+=(tc0-tprev)*seglen*cur_cost
   tprev=tc0
   cy+=diry
   tmy+=tdy
  elif cy==ey:
   var tc1=tmx if tmx<1.0 else 1.0
   if tc1>tprev:acc+=(tc1-tprev)*seglen*cur_cost
   tprev=tc1
   cx+=dirx
   tmx+=tdx
  elif tmx<tmy-1.0e-9:
   var tc2=tmx if tmx<1.0 else 1.0
   if tc2>tprev:acc+=(tc2-tprev)*seglen*cur_cost
   tprev=tc2
   cx+=dirx
   tmx+=tdx
  elif tmy<tmx-1.0e-9:
   var tc3=tmy if tmy<1.0 else 1.0
   if tc3>tprev:acc+=(tc3-tprev)*seglen*cur_cost
   tprev=tc3
   cy+=diry
   tmy+=tdy
  else:
   var tc4=tmx if tmx<1.0 else 1.0
   if tc4>tprev:acc+=(tc4-tprev)*seglen*cur_cost
   tprev=tc4
   if feats[((cy*GRID_W)+(cx+dirx))<<2]==6 and feats[((cy+diry)*GRID_W+cx)<<2]==6:return INF
   cx+=dirx
   cy+=diry
   tmx+=tdx
   tmy+=tdy
  t=feats[(cy*GRID_W+cx)<<2]
  if t==6:return INF
  cur_cost=COST[t]
 if tprev<1.0:acc+=(1.0-tprev)*seglen*cur_cost
 return acc

# 热路径特化：全通行(mode 0)的可通性 DDA。
func _dda_ok0(ax:float,ay:float,bx:float,by:float)->bool:
 var feats=features
 var sx=STEP.x
 var sy=STEP.y
 var cx=clampi(int(floor(ax/sx)),0,GRID_W-1)
 var cy=clampi(int(floor(ay/sy)),0,GRID_H-1)
 var ex=clampi(int(floor(bx/sx)),0,GRID_W-1)
 var ey=clampi(int(floor(by/sy)),0,GRID_H-1)
 if feats[(cy*GRID_W+cx)<<2]==6:return false
 var dxw=bx-ax
 var dyw=by-ay
 var dirx=0
 var diry=0
 var tdx=INF
 var tdy=INF
 var tmx=INF
 var tmy=INF
 if dxw>0.0:
  dirx=1
  tdx=sx/dxw
  tmx=((cx+1)*sx-ax)/dxw
 elif dxw<0.0:
  dirx=-1
  tdx=-sx/dxw
  tmx=(cx*sx-ax)/dxw
 if dyw>0.0:
  diry=1
  tdy=sy/dyw
  tmy=((cy+1)*sy-ay)/dyw
 elif dyw<0.0:
  diry=-1
  tdy=-sy/dyw
  tmy=(cy*sy-ay)/dyw
 var guard=0
 while (cx!=ex or cy!=ey) and guard<4200:
  guard+=1
  if cx==ex:
   cy+=diry
   tmy+=tdy
  elif cy==ey:
   cx+=dirx
   tmx+=tdx
  elif tmx<tmy-1.0e-9:
   cx+=dirx
   tmx+=tdx
  elif tmy<tmx-1.0e-9:
   cy+=diry
   tmy+=tdy
  else:
   if feats[((cy*GRID_W)+(cx+dirx))<<2]==6 and feats[((cy+diry)*GRID_W+cx)<<2]==6:return false
   cx+=dirx
   cy+=diry
   tmx+=tdx
   tmy+=tdy
  if feats[(cy*GRID_W+cx)<<2]==6:return false
 return true

# 热路径分派：mode 0 走特化 DDA，其余模式走通用 DDA。
func _dda_fast(ax:float,ay:float,bx:float,by:float,mode:int,measure:bool)->float:
 if mode==0:
  if measure:return _dda_time0(ax,ay,bx,by)
  return 0.0 if _dda_ok0(ax,ay,bx,by) else INF
 return _dda_scan(ax,ay,bx,by,mode,measure)

# 普通直线检测（不跨缝；越界坐标按边界钳制，保持旧行为）。
func clear(a:Vector2,b:Vector2,land_only=false)->bool:
 return _dda_scan(clampf(a.x,0.0,WORLD_W),clampf(a.y,0.0,WORLD_H),clampf(b.x,0.0,WORLD_W),clampf(b.y,0.0,WORLD_H),1 if land_only else 0,false)<INF

# 跨东西接缝感知的精确段检测/计时：按最短环绕位移，若跨 x=0↔64000 则拆成两段分别扫描。
func _wrapped_scan(a:Vector2,b:Vector2,mode:int,measure:bool)->float:
 var ax=fposmod(a.x,WORLD_W)
 var ay=clampf(a.y,0.0,WORLD_H)
 var dx=wrap_dx(ax,b.x)
 var dy=clampf(b.y,0.0,WORLD_H)-ay
 var bxw=ax+dx
 var by=clampf(ay+dy,0.0,WORLD_H)
 if bxw>=0.0 and bxw<=WORLD_W:
  return _dda_fast(ax,ay,clampf(bxw,0.0,WORLD_W),by,mode,measure)
 if bxw<0.0:
  var denom=ax-bxw
  var t=ax/denom if denom>0.0 else 0.0
  var ys=clampf(ay+dy*t,0.0,WORLD_H)
  var total=0.0
  if t>1.0e-12:
   var ta=_dda_fast(ax,ay,0.0,ys,mode,measure)
   if ta>=INF:return INF
   total+=ta
  var tb=_dda_fast(WORLD_W,ys,clampf(bxw+WORLD_W,0.0,WORLD_W),by,mode,measure)
  if tb>=INF:return INF
  return total+tb
 var denom2=bxw-ax
 var t2=(WORLD_W-ax)/denom2 if denom2>0.0 else 0.0
 var ys2=clampf(ay+dy*t2,0.0,WORLD_H)
 var total2=0.0
 if t2>1.0e-12:
  var ta2=_dda_fast(ax,ay,WORLD_W,ys2,mode,measure)
  if ta2>=INF:return INF
  total2+=ta2
 var tb2=_dda_fast(0.0,ys2,clampf(bxw-WORLD_W,0.0,WORLD_W),by,mode,measure)
 if tb2>=INF:return INF
 return total2+tb2

func clear_wrapped(a:Vector2,b:Vector2,land_only=false)->bool:
 return _wrapped_scan(a,b,1 if land_only else 0,false)<INF

# 单段真实通行耗时：沿 DDA 精确累加每格穿过长度 × cost(terrain)，不可通行返回 INF；支持跨缝分段累计。
func segment_time(a:Vector2,b:Vector2,land_only=false)->float:
 return _wrapped_scan(a,b,1 if land_only else 0,true)

# 整条路径耗时（绝对裁判函数）：start → waypoints... → goal，逐段 segment_time 求和；任一段不可通返回 INF。
func path_time(start:Vector2,waypoints,goal:Vector2,land_only=false)->float:
 var total=0.0
 var prev=start
 for p in waypoints:
  var v:Vector2=p
  var d=segment_time(prev,v,land_only)
  if d>=INF:return INF
  total+=d
  prev=v
 var last=segment_time(prev,goal,land_only)
 if last>=INF:return INF
 return total+last

func _line_all_fast(a:Vector2,b:Vector2)->bool:
 return _wrapped_scan(a,b,2,false)<INF

# ---------------------------------------------------------------- 建图

func prepare(data,image):
 features=image.get_data()
 var n_nodes:int=data.nodes.size()
 var feats=features
 # 1) 统计每个细区（land.png 的 G/B 字节分量）的格数与格心累加，得到质心。
 var accx=PackedFloat64Array()
 var accy=PackedFloat64Array()
 var accn=PackedInt32Array()
 accx.resize(n_nodes)
 accy.resize(n_nodes)
 accn.resize(n_nodes)
 _cell_cost.resize(GRID_N)
 _cell_cost_dry.resize(GRID_N)
 for y in GRID_H:
  var row=y*GRID_W
  for x in GRID_W:
   var idx=row+x
   var k=idx<<2
   var tt=feats[k]
   var ct=COST[tt]
   _cell_cost[idx]=ct
   _cell_cost_dry[idx]=1.0e9 if tt==1 else ct
   var rid=(feats[k+1]<<8)|feats[k+2]
   if rid>0 and rid<n_nodes:
    accx[rid]+=x+0.5
    accy[rid]+=y+0.5
    accn[rid]+=1
 # 2) 由 atlas 节点读入区划与细区邻接 CSR（每条门户边：两侧细区 + 两侧门户格）。
 zone.resize(n_nodes)
 var zmax=0
 for id in range(1,n_nodes):
  var z=int(data.nodes[id][3])
  zone[id]=z
  if z>zmax:zmax=z
 zone_type.resize(zmax+1)
 for id in range(1,n_nodes):
  var z2=zone[id]
  if zone_type[z2]==0:zone_type[z2]=int(data.nodes[id][2])+1
 var deg=PackedInt32Array()
 deg.resize(n_nodes)
 for edge in data.edges:
  deg[int(edge[0])]+=1
  deg[int(edge[1])]+=1
 fine_head.resize(n_nodes+1)
 var acc=0
 for i in range(n_nodes):
  fine_head[i]=acc
  acc+=deg[i]
 fine_head[n_nodes]=acc
 var total_e=acc
 fine_to.resize(total_e)
 fine_self.resize(total_e)
 fine_other.resize(total_e)
 var cursor=fine_head.duplicate()
 for edge in data.edges:
  var ea=int(edge[0])
  var eb=int(edge[1])
  var eg1=int(edge[2])
  var eg2=int(edge[3])
  var p=cursor[ea]
  fine_to[p]=eb
  fine_self[p]=eg1
  fine_other[p]=eg2
  cursor[ea]=p+1
  p=cursor[eb]
  fine_to[p]=ea
  fine_self[p]=eg2
  fine_other[p]=eg1
  cursor[eb]=p+1
 # 3) 按面积预算把同 zone 连通的细区贪心聚成紧凑簇：簇内细区连通、无山脉、面积均衡。
 var cl=PackedInt32Array()
 cl.resize(n_nodes)
 var keys=PackedInt64Array()
 keys.resize(n_nodes-1)
 for rid in range(1,n_nodes):
  var ccx=accx[rid]/accn[rid]
  var ccy=accy[rid]/accn[rid]
  keys[rid-1]=((int(ccy)*GRID_W+int(ccx))<<15)|rid
 keys.sort()
 var cwx=PackedFloat64Array()
 var cwy=PackedFloat64Array()
 var czone=PackedInt32Array()
 cwx.append(0.0)
 cwy.append(0.0)
 czone.append(0)
 var cid=0
 var queue=PackedInt32Array()
 for kk in keys:
  var seed=int(kk)&32767
  if cl[seed]!=0:continue
  cid+=1
  var zz=zone[seed]
  cl[seed]=cid
  queue.resize(0)
  queue.append(seed)
  var qh=0
  var area=float(accn[seed])
  var csx=accx[seed]
  var csy=accy[seed]
  var cnum=float(accn[seed])
  while qh<queue.size() and area<CLUSTER_CELLS:
   var u=queue[qh]
   qh+=1
   var e0=fine_head[u]
   var e1=fine_head[u+1]
   for ei in range(e0,e1):
    var v=fine_to[ei]
    if cl[v]!=0 or zone[v]!=zz:continue
    cl[v]=cid
    queue.append(v)
    area+=accn[v]
    csx+=accx[v]
    csy+=accy[v]
    cnum+=accn[v]
    if area>=CLUSTER_CELLS:break
  cwx.append(csx/cnum*STEP.x)
  cwy.append(csy/cnum*STEP.y)
  czone.append(zz)
 region_cluster=cl
 cluster_count=cid
 cluster_zone=czone
 # 4) 建加权区域图（簇为节点，质心为节点位置；门户边权按真实穿越地形耗时估算）。
 weights.clear()
 dry=TimeAStar.new()
 fleet=TimeAStar.new()
 dry.weights=weights
 fleet.weights=weights
 dry.reserve_space(cid+1)
 fleet.reserve_space(cid+1)
 for c in range(1,cid+1):
  var pos=Vector2(cwx[c],cwy[c])
  fleet.add_point(c,pos)
  if zone_type[czone[c]]-1==0:dry.add_point(c,pos)
 gates={}
 var geo_best={}
 var edge_first=PackedInt64Array()
 for edge in data.edges:
  var fa=int(edge[0])
  var fb=int(edge[1])
  var ca=cl[fa]
  var cb=cl[fb]
  if ca==cb:continue
  var ga=int(edge[2])
  var gb=int(edge[3])
  var key=(ca<<16)|cb
  var pa=center_cell(ga)
  var pb=center_cell(gb)
  var cross=wrap_dist(pa,pb)
  var dax=cwx[ca]-pa.x
  var day=cwy[ca]-pa.y
  var dbx=cwx[cb]-pb.x
  var dby=cwy[cb]-pb.y
  var la=sqrt(dax*dax+day*day)
  var lb=sqrt(dbx*dbx+dby*dby)
  var cA=COST[feats[ga<<2]]
  var cB=COST[feats[gb<<2]]
  # 门户选择按「质心→门户→质心」地形加权耗时最小，仅对更优候选做真实地形 DDA 计时
  var geo=la*cA+cross*(cA+cB)*0.5+lb*cB
  if geo>=float(geo_best.get(key,1.0e30))-1.0e-6:continue
  geo_best[key]=geo
  var land_edge=zone_type[czone[ca]]==1 and zone_type[czone[cb]]==1
  var emode=1 if land_edge else 0
  var w_a=_dda_scan(cwx[ca],cwy[ca],pa.x,pa.y,emode,true)
  if w_a>=INF:w_a=cA*la
  var w_b=_dda_scan(pb.x,pb.y,cwx[cb],cwy[cb],emode,true)
  if w_b>=INF:w_b=cB*lb
  var wgt=w_a+cross*(cA+cB)*0.5+w_b
  if not weights.has(key):edge_first.append(key)
  weights[key]=wgt
  weights[(cb<<16)|ca]=wgt
  gates[key]=ga|(gb<<21)
  gates[(cb<<16)|ca]=gb|(ga<<21)
 for key in edge_first:
  var ca2=int(key)>>16
  var cb2=int(key)&65535
  fleet.connect_points(ca2,cb2)
  if dry.has_point(ca2) and dry.has_point(cb2):dry.connect_points(ca2,cb2)
 # 5) 跨东西接缝直连边
 _build_seam_edges(cwx,cwy)
 data.erase("nodes")
 data.erase("edges")
 cache.clear()
 cache_order.clear()
 paths.clear()

# 扫描西缘 x=0 与东缘 x=1535 列的可通行海域区域，对 y 相近的东西边界簇建立跨接缝直连边。
func _build_seam_edges(cwx:PackedFloat64Array,cwy:PackedFloat64Array):
 var feats=features
 var n_cl=cluster_count
 var best={}
 for y in GRID_H:
  var kw=region_cluster[region(Vector2i(0,y))]
  var ke=region_cluster[region(Vector2i(GRID_W-1,y))]
  if kw==ke or kw<=0 or ke<=0 or kw>n_cl or ke>n_cl:continue
  if feats[(y*GRID_W)<<2]==6 or feats[(y*GRID_W+GRID_W-1)<<2]==6:continue
  var cw=COST[feats[(y*GRID_W)<<2]]
  var ce=COST[feats[(y*GRID_W+GRID_W-1)<<2]]
  var yc=(y+0.5)*STEP.y
  var xw=0.5*STEP.x
  var xe=(GRID_W-0.5)*STEP.x
  var d1x=cwx[kw]-xw
  var d1y=cwy[kw]-yc
  var d2x=cwx[ke]-xe
  var d2y=cwy[ke]-yc
  var la=sqrt(d1x*d1x+d1y*d1y)
  var lb=sqrt(d2x*d2x+d2y*d2y)
  var geo=la+STEP.x+lb
  var key=(kw<<16)|ke
  if best.has(key) and geo>=float(best[key][0])-1.0e-6:continue
  var w_a=_dda_scan(cwx[kw],cwy[kw],xw,yc,0,true)
  if w_a>=INF:w_a=cw*la
  var w_b=_dda_scan(xe,yc,cwx[ke],cwy[ke],0,true)
  if w_b>=INF:w_b=ce*lb
  var wgt=w_a+(cw+ce)*0.5*STEP.x+w_b
  best[key]=[geo,y,wgt]
 for key in best:
  var kw=int(key)>>16
  var ke=int(key)&65535
  var y=int(best[key][1])
  var wgt2=float(best[key][2])
  var old=weights.get(key,-1.0)
  if old>=0.0 and old<=wgt2:continue
  if old<0.0:fleet.connect_points(kw,ke)
  weights[key]=wgt2
  weights[(ke<<16)|kw]=wgt2
  gates[key]=(y*GRID_W)|((y*GRID_W+GRID_W-1)<<21)
  gates[(ke<<16)|kw]=(y*GRID_W+GRID_W-1)|((y*GRID_W)<<21)

# ---------------------------------------------------------------- 局部精确格网 A*

func _heap_clear():
 _hsize=0

func _heap_push(f:float,c:int):
 if _hsize>=_hf.size():
  var ns=maxi(512,_hf.size()*2)
  _hf.resize(ns)
  _hc.resize(ns)
 var hf=_hf
 var hc=_hc
 var i=_hsize
 _hsize+=1
 while i>0:
  var p=(i-1)>>1
  if hf[p]<=f:break
  hf[i]=hf[p]
  hc[i]=hc[p]
  i=p
 hf[i]=f
 hc[i]=c

# 弹出堆顶并写入 _pop_f；返回格索引。
func _heap_pop()->int:
 var hf=_hf
 var hc=_hc
 var top=hc[0]
 _pop_f=hf[0]
 var last=_hsize-1
 var f=hf[last]
 var c=hc[last]
 _hsize=last
 if last>0:
  var i=0
  while true:
   var l=(i<<1)+1
   if l>=last:break
   var r=l+1
   var m=l
   if r<last and hf[r]<hf[l]:m=r
   if hf[m]>=f:break
   hf[i]=hf[m]
   hc[i]=hc[m]
   i=m
  hf[i]=f
  hc[i]=c
 return top

func _grid_alloc():
 if _gstamp.size()!=GRID_N:
  _gcost.resize(GRID_N)
  _gpar.resize(GRID_N)
  _gstamp.resize(GRID_N)
  _gstate.resize(GRID_N)
  _gstamp.fill(0)
  _gstate.fill(0)
  _gen=0

# 在原生 1536×1024 网格上跑 8 邻域时间加权 A*（X 轴 mod 1536 环绕、禁止对角穿山/穿海角）。
# 手写紧凑二叉堆 + 扁平 Packed 数组（代次戳复用，避免每次清空）。
# 返回 {ok, poly: 含起终点的可行折线（格心序列压缩共线后）, expanded}。
func _grid_route(a:Vector2,b:Vector2,land_only:bool,max_exp:int)->Dictionary:
 var fail={"ok":false,"poly":PackedVector2Array(),"expanded":0}
 _grid_alloc()
 _grid_calls+=1
 _gen+=1
 if _gen>=2000000000:
  _gstamp.fill(0)
  _gstate.fill(0)
  _gen=1
 var gen=_gen
 var cost_arr=_cell_cost_dry if land_only else _cell_cost
 var gs_arr=_gcost
 var par_arr=_gpar
 var stamp_arr=_gstamp
 var state_arr=_gstate
 var sa=cell(Vector2(fposmod(a.x,WORLD_W),clampf(a.y,0.0,WORLD_H)))
 var sb=cell(Vector2(fposmod(b.x,WORLD_W),clampf(b.y,0.0,WORLD_H)))
 var sc=sa.y*GRID_W+sa.x
 var gc=sb.y*GRID_W+sb.x
 var gx=sb.x
 var gy=sb.y
 if cost_arr[sc]>=1.0e8 or cost_arr[gc]>=1.0e8:return fail
 if sc==gc:
  var poly0=PackedVector2Array()
  poly0.append(a)
  poly0.append(center(sa))
  poly0.append(b)
  return {"ok":true,"poly":_compress_polyline(poly0),"expanded":0}
 _heap_clear()
 stamp_arr[sc]=gen
 state_arr[sc]=0
 gs_arr[sc]=0.0
 par_arr[sc]=-1
 var hdx=absi(sa.x-gx)
 if hdx>768:hdx=GRID_W-hdx
 var hdy=absi(sa.y-gy)
 var hmin=hdx if hdx<hdy else hdy
 _heap_push(((hdx+hdy)+(SQRT2-2.0)*hmin)*OCTILE_UNIT,sc)
 var expanded=0
 var found=false
 var hx=STEP.x*0.5
 var hy=STEP.y*0.5
 var hd=DIAG_LEN*0.5
 while _hsize>0 and expanded<max_exp:
  var c=_heap_pop()
  if state_arr[c]==1:continue
  state_arr[c]=1
  expanded+=1
  if c==gc:
   found=true
   break
  var cx=c%GRID_W
  var cy=c/GRID_W
  var cc=cost_arr[c]
  var cg=gs_arr[c]
  var crow=cy*GRID_W
  for k in 8:
   var ox=NDX[k]
   var oy=NDY[k]
   var ny=cy+oy
   if ny<0 or ny>=GRID_H:continue
   var nx=cx+ox
   if nx<0:nx+=GRID_W
   elif nx>=GRID_W:nx-=GRID_W
   var nrow=ny*GRID_W
   var ni=nrow+nx
   var ct=cost_arr[ni]
   if ct>=1.0e8:continue
   var hlen=hy
   if ox!=0:
    hlen=hx
    if oy!=0:
     # 严格防斜角穿缝：两条正交相邻格任一不可通行都禁止对角切入
     if cost_arr[crow+nx]>=1.0e8:continue
     if cost_arr[nrow+cx]>=1.0e8:continue
     hlen=hd
   var ng=cg+(cc+ct)*hlen
   var st=stamp_arr[ni]
   if st==gen:
    if state_arr[ni]==1:continue
    if ng>=gs_arr[ni]-1.0e-7:continue
   else:
    stamp_arr[ni]=gen
    state_arr[ni]=0
   gs_arr[ni]=ng
   par_arr[ni]=c
   var ddx=absi(nx-gx)
   if ddx>768:ddx=GRID_W-ddx
   var ddy=absi(ny-gy)
   var dm=ddx if ddx<ddy else ddy
   _heap_push(ng+((ddx+ddy)+(SQRT2-2.0)*dm)*OCTILE_UNIT,ni)
 if not found:
  return {"ok":false,"poly":PackedVector2Array(),"expanded":expanded}
 var cells=PackedInt32Array()
 var cur=gc
 var guard=0
 while cur!=sc and cur>=0 and guard<GRID_N:
  cells.append(cur)
  cur=par_arr[cur]
  guard+=1
 if cur!=sc:return {"ok":false,"poly":PackedVector2Array(),"expanded":expanded}
 cells.append(sc)
 var poly=PackedVector2Array()
 poly.append(a)
 for i in range(cells.size()-1,-1,-1):
  var ci=cells[i]
  poly.append(center(Vector2i(ci%GRID_W,ci/GRID_W)))
 poly.append(b)
 return {"ok":true,"poly":_compress_polyline(poly),"expanded":expanded}

# 去掉重复点与严格共线的中间点（保持折线几何不变）。
func _compress_polyline(P:PackedVector2Array)->PackedVector2Array:
 var out=PackedVector2Array()
 for p in P:
  if out.size()>0 and wrap_dist(out[out.size()-1],p)<0.05:continue
  out.append(p)
  while out.size()>=3:
   var n=out.size()
   var p0=out[n-3]
   var p1=out[n-2]
   var p2=out[n-1]
   var d1=wrap_delta(p1-p0)
   var d2=wrap_delta(p2-p1)
   var l1=d1.length()
   var l2=d2.length()
   if l1<1.0e-6 or l2<1.0e-6:
    out.remove_at(n-2)
    continue
   if absf(d1.cross(d2))/(l1*l2)<1.0e-6 and d1.dot(d2)>0.0:
    out.remove_at(n-2)
   else:break
 return out

func _inner_of(poly:PackedVector2Array)->PackedVector2Array:
 var inner=PackedVector2Array()
 for i in range(1,poly.size()-1):inner.append(poly[i])
 return inner

# ---------------------------------------------------------------- 全局区域图走廊

func _region_ids(u:int,v:int,land_only:bool)->PackedInt64Array:
 var key=(u<<16)|v
 if land_only:key=key|(1<<31)
 if paths.has(key):return paths[key]
 var star=dry if land_only else fleet
 var ids=star.get_id_path(u,v)
 if paths.size()>=PATH_CACHE_CAP:
  var keys=paths.keys()
  for i in range(keys.size()/2):paths.erase(keys[i])
 paths[key]=ids
 return ids

# 把区域（簇）走廊展开为可行折线：
# 每段门户先在簇内用直线连接；若被山挡住，则用簇内细区 BFS（保证同簇连通）绕行，再穿过相邻门户格。
func _corridor_build(a:Vector2,b:Vector2,ids:PackedInt64Array,land_only:bool)->PackedVector2Array:
 var bad=PackedVector2Array()
 if ids.size()<2:return bad
 var raw=PackedVector2Array()
 raw.append(a)
 for j in range(1,ids.size()):
  var pu=ids[j-1]
  var pv=ids[j]
  var packed=int(gates.get((pu<<16)|pv,-1))
  if packed<0:return bad
  var ga=packed&2097151
  var gb=packed>>21
  var P=center_cell(ga)
  if not _reach_in_cluster(raw,P,pu,land_only):return bad
  raw.append(center_cell(gb))
 if not _reach_in_cluster(raw,b,ids[ids.size()-1],land_only):return bad
 return _compress_polyline(raw)

# 在指定簇内从 raw 末端走到 target：直线可通即直达；否则用簇内细区 BFS（同簇细区由建簇保证连通）绕行，
# 极端情况（同一细区但不通等）退回局部格网修补。
func _reach_in_cluster(raw:PackedVector2Array,target:Vector2,cluster:int,land_only:bool)->bool:
 var cur=raw[raw.size()-1]
 if wrap_dist(cur,target)<0.05:return true
 if clear_wrapped(cur,target,land_only):
  raw.append(target)
  return true
 var r0=region(cell(cur))
 var r1=region(cell(target))
 if r0==r1 or r0<=0 or r1<=0 or fine_head.is_empty():
  return _append_seg(raw,target,land_only)
 var parent={}
 parent[r0]=null
 var q=PackedInt32Array()
 q.append(r0)
 var qh=0
 var found=false
 while qh<q.size():
  var u=q[qh]
  qh+=1
  if u==r1:
   found=true
   break
  for ei in range(fine_head[u],fine_head[u+1]):
   var v=fine_to[ei]
   if region_cluster[v]!=cluster or parent.has(v):continue
   parent[v]=[u,ei]
   q.append(v)
 if not found:return _append_seg(raw,target,land_only)
 var chain=PackedInt32Array()
 var c=r1
 var guard=0
 while c!=r0 and parent[c]!=null and guard<4096:
  chain.append(c)
  c=int(parent[c][0])
  guard+=1
 if c!=r0:return _append_seg(raw,target,land_only)
 chain.append(r0)
 # 反转：r0 → ... → r1；逐细区门户格心追加（相邻细区门户格相邻，天然可通）
 for i in range(chain.size()-1,0,-1):
  var info=parent[chain[i-1]]
  var ei=int(info[1])
  var g_prev=center_cell(int(fine_self[ei]))
  var g_cur=center_cell(int(fine_other[ei]))
  if not _append_seg(raw,g_prev,land_only):return false
  if not _append_seg(raw,g_cur,land_only):return false
 return _append_seg(raw,target,land_only)

func _append_seg(raw:PackedVector2Array,target:Vector2,land_only:bool)->bool:
 var cur=raw[raw.size()-1]
 if wrap_dist(cur,target)<0.05:return true
 if clear_wrapped(cur,target,land_only):
  raw.append(target)
  return true
 var g=_grid_route(cur,target,land_only,16000)
 if not g.ok:return false
 var poly:PackedVector2Array=g.poly
 if poly.size()<2:return false
 for i in range(1,poly.size()):raw.append(poly[i])
 return true

func _corridor_candidate(a:Vector2,b:Vector2,land_only:bool)->Dictionary:
 var fail={"t":INF,"pts":PackedVector2Array(),"kind":"none"}
 var u=region_cluster[region(cell(a))]
 var v=region_cluster[region(cell(b))]
 if u<=0 or v<=0 or u==v:return fail
 var star=dry if land_only else fleet
 if not star.has_point(u) or not star.has_point(v):return fail
 var ids=_region_ids(u,v,land_only)
 if ids.size()<2:return fail
 var raw=_corridor_build(a,b,ids,land_only)
 if raw.size()<2:return fail
 var inner=_inner_of(raw)
 var t=path_time(a,inner,b)
 if t>=INF:return fail
 var all_land=true
 if not land_only:
  # 走廊若全程只经过陆地图块，则纯陆图不可能更快（dry 图是 fleet 图的陆上子图），可省去 dry 查询
  for k in range(ids.size()):
   if zone_type[cluster_zone[int(ids[k])]]!=1:
    all_land=false
    break
 return {"t":t,"pts":inner,"kind":"dry" if land_only else "fleet","all_land":all_land}

# ---------------------------------------------------------------- 公路网高速通道

func _nearest_trade(p:Vector2,k:int,maxd:float)->Array:
 var found=[]
 if trade_ids.is_empty():return found
 for id in trade_ids:
  var q=trade.get_point_position(id)
  var d=wrap_dist(p,q)
  if d>maxd:continue
  if found.size()<k:
   found.append([d,int(id)])
   found.sort_custom(func(x,y):return x[0]<y[0])
  elif d<found[k-1][0]:
   found[k-1]=[d,int(id)]
   found.sort_custom(func(x,y):return x[0]<y[0])
 var out=[]
 for e in found:out.append(int(e[1]))
 return out

# 端点接驳：直达优先，否则局部精确格网寻路（半径内 ≤2200px）。
func _connector(start:Vector2,target:Vector2)->Dictionary:
 var fail={"t":INF,"pts":PackedVector2Array()}
 if wrap_dist(start,target)<0.75:return {"t":0.0,"pts":PackedVector2Array()}
 if clear_wrapped(start,target):
  var td=segment_time(start,target)
  if td<INF:return {"t":td,"pts":PackedVector2Array()}
 var g=_grid_route(start,target,false,8000)
 if not g.ok:return fail
 var inner=_inner_of(g.poly)
 var t=path_time(start,inner,target)
 if t>=INF:return fail
 return {"t":t,"pts":inner}

func _highway_candidate(a:Vector2,b:Vector2)->Dictionary:
 var fail={"t":INF,"pts":PackedVector2Array(),"kind":"none"}
 if trade.get_point_count()<2 or trade_ids.is_empty():return fail
 var na=_nearest_trade(a,2,2200.0)
 if na.is_empty():return fail
 var nb=_nearest_trade(b,2,2200.0)
 if nb.is_empty():return fail
 var con_a={}
 for id in na:con_a[id]=_connector(a,trade.get_point_position(id))
 var con_b={}
 for id in nb:con_b[id]=_connector(b,trade.get_point_position(id))
 var best=fail
 for ia in na:
  var A:Dictionary=con_a[ia]
  if float(A.t)>=INF:continue
  for ib in nb:
   if ia==ib:continue
   var B:Dictionary=con_b[ib]
   if float(B.t)>=INF:continue
   var rp=trade.get_point_path(ia,ib)
   if rp.size()<2:continue
   var pts=PackedVector2Array()
   pts.append_array(A.pts)
   for i in range(1,rp.size()-1):pts.append(rp[i])
   var bp:PackedVector2Array=B.pts
   for i in range(bp.size()-1,-1,-1):pts.append(bp[i])
   var t=path_time(a,pts,b)
   if t<best.t:best={"t":t,"pts":pts,"kind":"highway"}
 return best

# ---------------------------------------------------------------- 保优时间拉直（Time-Aware Any-Angle Smoothing）

# 判断能否用直连段 P[i]→P[k] 替换原折线：必须可通且直连耗时 <= 原折线累计耗时。
# 先用「环绕直线距离 / 1.34」下界剪枝，再调用 segment_time（兼作可通性检测）。
func _jump_ok(P:PackedVector2Array,i:int,k:int,pref:PackedFloat64Array)->bool:
 var budget=pref[k]-pref[i]
 if wrap_dist(P[i],P[k])*(1.0/1.34)>budget+EPS_T:return false
 var st=segment_time(P[i],P[k])
 return st<=budget+EPS_T

# 贪心时间感知拉直：倍增试探 + 小范围前探，单次拉直到可达最远折点，避免 O(m²) 长段 DDA。
func _pull_time_aware(P:PackedVector2Array)->PackedVector2Array:
 var n=P.size()
 if n<=2:return P
 var pref=PackedFloat64Array()
 pref.resize(n)
 pref[0]=0.0
 for i in range(1,n):
  var st=segment_time(P[i-1],P[i])
  if st>=INF:return P
  pref[i]=pref[i-1]+st
 var out=PackedVector2Array()
 out.append(P[0])
 var last=n-1
 var i=0
 while i<last:
  var best=i+1
  var step=2
  while i+step<=last:
   if _jump_ok(P,i,i+step,pref):
    best=i+step
    step*=2
   else:break
  if i+step>last and best<last:
   if _jump_ok(P,i,last,pref):best=last
  out.append(P[best])
  i=best
 return out

# 精细拉直（用于已初步拉直的小规模折线）：向后再多看 extra 个折点，取可无增耗时直达的最远者。
func _pull_exhaustive(P:PackedVector2Array,extra:int)->PackedVector2Array:
 var n=P.size()
 if n<=2:return P
 var pref=PackedFloat64Array()
 pref.resize(n)
 pref[0]=0.0
 for i in range(1,n):
  var st=segment_time(P[i-1],P[i])
  if st>=INF:return P
  pref[i]=pref[i-1]+st
 var out=PackedVector2Array()
 out.append(P[0])
 var last=n-1
 var i=0
 while i<last:
  var best=i+1
  var k=i+2
  var stop=i+extra
  if stop>last:stop=last
  while k<=stop:
   if _jump_ok(P,i,k,pref):
    best=k
    stop=k+extra
    if stop>last:stop=last
   k+=1
  out.append(P[best])
  i=best
 return out

# 折点二分微调：把每个拐点沿「拐点→前后邻点连线投影」方向二分推进，只接受更直且不更慢的位置。
func _bisect_corners(P:PackedVector2Array)->PackedVector2Array:
 var m=P.size()
 if m<=2:return P
 for j in range(1,m-1):
  var prev=P[j-1]
  var cur=P[j]
  var nxt=P[j+1]
  var ab=wrap_delta(nxt-prev)
  var l2=ab.length_squared()
  if l2<1.0e-6:continue
  var ac=wrap_delta(cur-prev)
  # 已经近乎共线则跳过，省掉无意义 DDA
  if absf(ac.cross(ab))/(sqrt(ac.length_squared()*l2)+1.0e-9)<0.035:continue
  var tt=ac.dot(ab)/l2
  tt=clampf(tt,0.0,1.0)
  var proj=prev+ab*tt
  var off=wrap_delta(proj-cur)
  if off.length_squared()<1.0:continue
  var t1=segment_time(prev,cur)
  if t1>=INF:continue
  var t2=segment_time(cur,nxt)
  if t2>=INF:continue
  var t_cur=t1+t2
  var lo=0.0
  var hi=1.0
  var bestc=cur
  for it in 2:
   var mid=(lo+hi)*0.5
   var c=cur+off*mid
   var ta=segment_time(prev,c)
   if ta<INF:
    var tb=segment_time(c,nxt)
    if tb<INF and ta+tb<=t_cur+1.0e-5:
     bestc=c
     lo=mid
     continue
   hi=mid
  P[j]=bestc
 return P

# 保优拉直入口：返回 {pts, t}；仅在折线合法且耗时 <= 原候选时采用。
func _refine_path(a:Vector2,pts:PackedVector2Array,b:Vector2,best_t:float)->Dictionary:
 var P=PackedVector2Array()
 P.append(a)
 for p in pts:P.append(p)
 P.append(b)
 P=_compress_polyline(P)
 if P.size()<=2:
  if wrap_dist(a,b)>=0.75 and not clear_wrapped(a,b):return {"pts":pts,"t":best_t,"ok":false}
  var td=segment_time(a,b)
  if td<=best_t+1.0e-3:return {"pts":PackedVector2Array(),"t":td,"ok":true}
  return {"pts":pts,"t":best_t,"ok":false}
 P=_pull_time_aware(P)
 if P.size()<=16:P=_pull_exhaustive(P,7)
 P=_bisect_corners(P)
 var inner=_inner_of(P)
 if inner.size()==pts.size() and inner==pts:return {"pts":pts,"t":best_t,"ok":false}
 # 拉直/微调每一步都以「直连段可通且耗时 <= 原折线累计」为接受条件，故新折线天然合法且总耗时 <= best_t，
 # 无需再重复整条 path_time 校验（省一次全路径 DDA）。
 return {"pts":inner,"t":best_t,"ok":true}

# ---------------------------------------------------------------- LRU 缓存

func _cache_key(ca:Vector2i,cb:Vector2i,refine:bool)->int:
 var ia=ca.y*GRID_W+ca.x
 var ib=cb.y*GRID_W+cb.x
 return (int(trade_rev)<<43)|(int(ia)<<22)|(int(ib)<<1)|(1 if refine else 0)

func _cache_touch(k:int):
 var n=cache_order.size()
 if n==0:return
 if cache_order[n-1]==k:return
 var idx=cache_order.find(k)
 if idx>=0:
  cache_order.remove_at(idx)
  cache_order.append(k)

func _cache_put(k:int,entry:Array):
 if not cache.has(k) and cache_order.size()>=CACHE_CAP:
  # 半淘汰：丢弃最久未使用的一半，保留另一半避免缓存抖动
  var drop=cache_order.size()/2
  for i in range(drop):cache.erase(cache_order[i])
  cache_order=cache_order.slice(drop)
 cache[k]=entry
 var idx=cache_order.find(k)
 if idx>=0:cache_order.remove_at(idx)
 cache_order.append(k)

# 缓存命中前做一次轻量合法性校验：端点在同格内微移后首末段仍须可通。
func _cached_still_valid(a:Vector2,b:Vector2,pts:PackedVector2Array)->bool:
 var prev=a
 for p in pts:
  if not clear_wrapped(prev,p):return false
  prev=p
 return clear_wrapped(prev,b)

# ---------------------------------------------------------------- 主入口 route

# 返回最优路径的中间航点（不含起点 a 与终点 b）；空数组表示直达/无需转折。
func route(a:Vector2,b:Vector2,refine:=true)->PackedVector2Array:
 if features.is_empty():return PackedVector2Array()
 var aa=Vector2(fposmod(a.x,WORLD_W),clampf(a.y,0.0,WORLD_H))
 var bb=Vector2(fposmod(b.x,WORLD_W),clampf(b.y,0.0,WORLD_H))
 # 不可通行目标：升级版 valid 优先选朝向起点一侧且可达的最近落脚点
 if at(cell(bb))==6:bb=valid(bb,aa)
 if at(cell(aa))==6:aa=valid(aa,bb)
 var ca=cell(aa)
 var cb=cell(bb)
 if ca==cb and wrap_dist(aa,bb)<0.75:return PackedVector2Array()
 var key=_cache_key(ca,cb,refine)
 if cache.has(key):
  var entry:Array=cache[key]
  var cpts:PackedVector2Array=entry[0]
  if _cached_still_valid(aa,bb,cpts):
   _cache_touch(key)
   return cpts
 var res=_route_impl(aa,bb,refine)
 var rpts:PackedVector2Array=res.pts
 if float(res.t)<INF:
  _cache_put(key,[rpts,float(res.t)])
 return rpts

func _route_impl(a:Vector2,b:Vector2,refine:bool)->Dictionary:
 var ca=cell(a)
 var cb=cell(b)
 var u=region(ca)
 var v=region(cb)
 var dist=wrap_dist(a,b)
 if dist<0.75:return {"t":0.0,"pts":PackedVector2Array()}
 if u<=0 or v<=0 or u>=region_cluster.size() or v>=region_cluster.size():
  var gz=_grid_route(a,b,false,40000)
  if gz.ok:
   var iz=_inner_of(gz.poly)
   var tz=path_time(a,iz,b)
   if tz<INF:return {"t":tz,"pts":iz}
  return {"t":INF,"pts":PackedVector2Array()}
 var cands=[]
 # 候选 1：直达基准（含跨东西接缝直线）
 if clear_wrapped(a,b):
  var td=segment_time(a,b)
  if td<INF:
   if dist<220.0 or _line_all_fast(a,b):
    return {"t":td,"pts":PackedVector2Array()}
   cands.append({"t":td,"pts":PackedVector2Array(),"kind":"direct"})
 var near=dist<=4200.0
 var cu=region_cluster[u]
 var cv=region_cluster[v]
 var local_solved=false
 # 候选 2：局部精确格网时间加权 8 邻域 A*
 if near or cu==cv:
  var g=_grid_route(a,b,false,12000)
  if not g.ok:g=_grid_route(a,b,false,40000)
  if g.ok:
   var inner=_inner_of(g.poly)
   var tg=path_time(a,inner,b)
   if tg<INF:
    cands.append({"t":tg,"pts":inner,"kind":"grid"})
    local_solved=true
 # 候选 3：全局区域图时间加权 A*（陆海两栖 fleet + 纯陆 dry 双跑取优）
 if not local_solved:
  var cf=_corridor_candidate(a,b,false)
  if float(cf.t)<INF:cands.append(cf)
  if not bool(cf.get("all_land",false)) and at(ca)!=1 and at(cb)!=1 and cu>0 and cv>0 and dry.has_point(cu) and dry.has_point(cv):
   var cd=_corridor_candidate(a,b,true)
   if float(cd.t)<INF:cands.append(cd)
 # 候选 4：公路网高速通道拼接（起点→入路点 + 官道干线 + 出路点→终点）
 if dist>900.0 and trade.get_point_count()>=2:
  var hw=_highway_candidate(a,b)
  if float(hw.t)<INF:cands.append(hw)
 # 兜底：四路皆空时用大上限格网 A*
 if cands.is_empty():
  var g2=_grid_route(a,b,false,80000)
  if g2.ok:
   var in2=_inner_of(g2.poly)
   var t2=path_time(a,in2,b)
   if t2<INF:cands.append({"t":t2,"pts":in2,"kind":"grid_fallback"})
 if cands.is_empty():return {"t":INF,"pts":PackedVector2Array()}
 # 绝对裁判：严格取 path_time 最小者；并列取航点更少者
 var best:Dictionary=cands[0]
 for i in range(1,cands.size()):
  var c:Dictionary=cands[i]
  var ct=float(c.t)
  var bt=float(best.t)
  if ct<bt-1.0e-5 or (absf(ct-bt)<=1.0e-5 and c.pts.size()<best.pts.size()):best=c
 var pts:PackedVector2Array=best.pts
 var t:float=float(best.t)
 if refine and pts.size()>0 and t<INF:
  var rr=_refine_path(a,pts,b,t)
  if bool(rr.ok):
   pts=rr.pts
   t=float(rr.t)
 return {"t":t,"pts":pts}

# 单位卡死/被挤偏时的局部脱困重算：优先局部精确格网 A*（高扩展上限），再退回全局时间最优。
func route_rescue(a:Vector2,b:Vector2)->PackedVector2Array:
 if features.is_empty():return PackedVector2Array()
 var aa=Vector2(fposmod(a.x,WORLD_W),clampf(a.y,0.0,WORLD_H))
 var bb=Vector2(fposmod(b.x,WORLD_W),clampf(b.y,0.0,WORLD_H))
 if at(cell(bb))==6:bb=valid(bb,aa)
 if at(cell(aa))==6:aa=valid(aa,bb)
 if wrap_dist(aa,bb)<0.75:return PackedVector2Array()
 if clear_wrapped(aa,bb):return PackedVector2Array()
 var g=_grid_route(aa,bb,false,12000)
 if not g.ok:g=_grid_route(aa,bb,false,60000)
 if g.ok:
  var inner=_inner_of(g.poly)
  var t=path_time(aa,inner,bb)
  if t<INF:
   var rr=_refine_path(aa,inner,bb,t)
   if bool(rr.ok):return rr.pts
   return inner
 return route(aa,bb,true)

func cache_size()->int:
 return cache.size()

# ---------------------------------------------------------------- 移动取点 next

func next(u,goal:Vector2,manual=false)->Vector2:
 if not u.has("nav"):u.nav=PackedVector2Array()
 if manual:
  u.erase("nav_goal")
  u.nav=PackedVector2Array()
  return goal
 var gx=goal
 var stalled=int(u.get("rescue_n",0))>8 and u.has("nav_goal") and wrap_dist(u.nav_goal,gx)>0.5
 if not u.has("nav_goal") or wrap_dist(u.nav_goal,gx)>30.0 or stalled or (u.nav.is_empty() and u.get("nav_goal",Vector2.ZERO)!=gx and not clear_wrapped(u.p,gx)):
  u.nav_goal=gx
  u.nav=route(u.p,gx,u.get("kind","")=="hero")
  u.stuck=0
  u.rescue_n=0
  u.rescue_at=-99.0
 while not u.nav.is_empty() and wrap_dist(u.p,u.nav[0])<0.1:
  u.nav.remove_at(0)
 return u.nav[0] if not u.nav.is_empty() else gx

# ---------------------------------------------------------------- 公路网（官道）

# 用地图绘制的同一批折线建路网。在十字路口拆边，避免在拐角抄近路。
func junction(p):
 var key=Vector2i(p.round())
 if not junctions.has(key):
  var id=junctions.size()+1
  junctions[key]=id
  trade.add_point(id,p)
 return junctions[key]

func build_trade(lines):
 trade.clear()
 junctions.clear()
 trade_ids=PackedInt64Array()
 var edges=[]
 for line in lines:
  for j in range(1,line.size()):
   var a=Vector2(line[j-1][0],line[j-1][1])
   var b=Vector2(line[j][0],line[j][1])
   if a.distance_squared_to(b)<.01:continue
   var e=[a,b]
   for prev in edges:
    var hit=Geometry2D.segment_intersects_segment(a,b,prev[0],prev[1])
    if hit!=null:
     prev.append(hit)
     e.append(hit)
   edges.append(e)
 for edge in edges:
  var origin=edge[0]
  edge.sort_custom(func(a,b):return origin.distance_squared_to(a)<origin.distance_squared_to(b))
  var last=junction(origin)
  for p in edge:
   var id=junction(p)
   if last!=id and not trade.are_points_connected(last,id):trade.connect_points(last,id)
   last=id
 trade_ids=trade.get_point_ids()
 trade_rev+=1

func trade_path(a,b):
 var empty=PackedVector2Array()
 if trade.get_point_count()==0:return empty
 var start=trade.get_closest_point(a)
 var end=trade.get_closest_point(b)
 if start==end or trade.get_point_position(start).distance_to(a)>64 or trade.get_point_position(end).distance_to(b)>64:return empty
 return trade.get_point_path(start,end)

# 商队目标：优先走 trade 官道；若某段道路断链/跨海/穿山，自动无缝退回时间最优 route()（由 next/walk 接管）。
func cart_target(u):
 if not u.has("trade_dest") or u.trade_dest!=u.dest:
  u.trade_dest=u.dest
  var line=trade_path(u.p,u.dest)
  if line.size()>=2:
   for i in range(1,line.size()):
    if not clear_wrapped(line[i-1],line[i],true):
     line=PackedVector2Array()
     break
  else:line=PackedVector2Array()
  u.itinerary=line
  u.via=0
  u.erase("nav_goal")
 while u.via<u.itinerary.size() and wrap_dist(u.p,u.itinerary[u.via])<.1:
  u.via+=1
  u.erase("nav_goal")
 if u.via>=u.itinerary.size():return u.dest
 var here=u.p
 for i in range(u.via,u.itinerary.size()):
  if not clear_wrapped(here,u.itinerary[i],true):return u.dest
  here=u.itinerary[i]
 return u.itinerary[u.via]
