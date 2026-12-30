extends RefCounted
# 单位的位置以世界像素计。军队、商旅和玩家共用一张按航行模式切换的寻路网格。
const STEP=Vector2(64000.0/1536,40000.0/1024)
const DIM=Vector2i(1536,1024)
var dry=AStar2D.new()
var fleet=AStar2D.new()
var features:PackedByteArray
var zone=PackedInt32Array()
var gates={}
var paths={}
func prepare(data,image):
 features=image.get_data()
 dry.reserve_space(data.nodes.size())
 fleet.reserve_space(data.nodes.size())
 zone.resize(data.nodes.size())
 for id in range(1,data.nodes.size()):
  var row=data.nodes[id]
  var pos=Vector2(row[0],row[1])
  fleet.add_point(id,pos)
  if int(row[2])==0:dry.add_point(id,pos)
  zone[id]=int(row[3])
 for edge in data.edges:
  var a=int(edge[0])
  var b=int(edge[1])
  fleet.connect_points(a,b)
  if dry.has_point(a) and dry.has_point(b):dry.connect_points(a,b)
  gates[(a<<16)|b]=int(edge[2])
  gates[(b<<16)|a]=int(edge[3])
 data.erase("nodes")
 data.erase("edges")
func region(c:Vector2i)->int:
 var k=4*(1536*c.y+c.x)
 return (features[k+1]<<8)|features[k+2]
func cell(p:Vector2)->Vector2i:
 return Vector2i(p/STEP).clamp(Vector2i.ZERO,DIM-Vector2i.ONE)
func center(v:Vector2i)->Vector2:
 return (Vector2(v)+Vector2.ONE*.5)*STEP
func at(v:Vector2i)->int:
 return features[(v.y*1536+v.x)*4]
func valid(p:Vector2)->Vector2:
 p=p.clamp(Vector2(6,6),Vector2(63994,39994))
 var a=cell(p)
 if at(a)!=6:return p
 var best=INF
 var result=p
 for n in range(1,60):
  if (n-1)*STEP.y>best:break
  for j in range(-n,n+1):
   for t in [Vector2i(j,n),Vector2i(j,-n),Vector2i(n,j),Vector2i(-n,j)]:
    var b=a+t
    if not Rect2i(Vector2i.ZERO,DIM).has_point(b) or at(b)==6:continue
    var d=p.distance_to(center(b))
    if d<best:best=d;result=center(b)
 return result
func clear(a:Vector2,b:Vector2,land_only=false)->bool:
 var c=cell(a)
 var goal=cell(b)
 if c==goal:return at(c)!=6
 var dir=(b-a)/STEP
 var step=Vector2i(signf(dir.x),signf(dir.y))
 var delta=Vector2(1.0/absf(dir.x) if dir.x!=0 else INF,1.0/absf(dir.y) if dir.y!=0 else INF)
 var edge=Vector2(c)+Vector2(1 if dir.x>0 else 0,1 if dir.y>0 else 0)
 var t=(edge-a/STEP).abs()*delta
 while c!=goal:
  if c.y==goal.y or (c.x!=goal.x and t.x<t.y):
   c.x+=step.x
   t.x+=delta.x
  else:
   if c.x!=goal.x and is_equal_approx(t.x,t.y) and at(c+Vector2i(step.x,0))==6:return false
   c.y+=step.y
   t.y+=delta.y
  var val=at(c)
  if val==6 or (land_only and val==1):return false
 return true
func route(a:Vector2,b:Vector2,refine=true)->PackedVector2Array:
 var from=cell(a)
 var dest=cell(b)
 var u=region(from)
 var v=region(dest)
 var path=PackedVector2Array()
 if u==v or not u or not v:return path
 var land_only=zone[u]==zone[v] and at(from)!=1
 if clear(a,b,land_only):return path
 var key=(u<<16)|v
 if not paths.has(key):
  var ids=(dry if land_only else fleet).get_id_path(u,v)
  if paths.size()>2048:paths.clear()
  paths[key]=ids
 var ids=paths[key]
 # Two points straddle each shared boundary. Only skip a portal after testing the actual segment.
 var origin=a
 var previous=a
 for j in range(1,ids.size()):
  var incoming=(ids[j-1]<<16)|ids[j]
  var outgoing=(ids[j]<<16)|ids[j-1]
  var k=gates[outgoing]
  var target=center(Vector2i(k%1536,k/1536))
  if origin.distance_squared_to(previous)>160000 or not clear(origin,target,land_only):
   if previous!=origin:
    path.append(previous)
    origin=previous
   if not clear(origin,target,land_only):
    var r=gates[incoming]
    origin=center(Vector2i(r%1536,r/1536))
    path.append(origin)
  previous=target
 if not clear(origin,b,land_only):path.append(previous)
 # Shorten the visible hero path inside the same corridor, validating every replacement.
 if refine and path.size()>0:
  var pivot=a
  var j=0
  while j<path.size():
   var after=b if j+1==path.size() else path[j+1]
   if clear(pivot,after,land_only):
    path.remove_at(j)
    continue
   var near=path[j]
   var far=(pivot+after)*.5
   for iteration in 3:
    var mid=(near+far)*.5
    if clear(pivot,mid,land_only) and clear(mid,after,land_only):near=mid
    else:far=mid
   path[j]=near
   pivot=near
   j+=1
 return path
func next(u,goal:Vector2,manual=false)->Vector2:
 if manual:
  u.erase("nav_goal")
  u.nav=PackedVector2Array()
  return goal
 if not u.has("nav_goal") or u.nav_goal.distance_squared_to(goal)>900 or (u.nav.is_empty() and u.nav_goal!=goal and not clear(u.p,goal)):
  u.nav_goal=goal
  u.nav=route(u.p,goal,u.kind=="hero")
 while not u.nav.is_empty() and u.p.distance_squared_to(u.nav[0])<.01:u.nav.remove_at(0)
 return u.nav[0] if not u.nav.is_empty() else goal

# 用地图绘制的同一批折线建路网。在十字路口拆边，避免在拐角抄近路。
var trade=AStar2D.new()
var junctions={}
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

func trade_path(a,b):
 var empty=PackedVector2Array()
 if trade.get_point_count()==0:return empty
 var start=trade.get_closest_point(a)
 var end=trade.get_closest_point(b)
 if start==end or trade.get_point_position(start).distance_to(a)>64 or trade.get_point_position(end).distance_to(b)>64:return empty
 return trade.get_point_path(start,end)

func cart_target(u):
 if u.get("trade_dest",Vector2.INF)!=u.dest:
  u.trade_dest=u.dest
  u.itinerary=trade_path(u.p,u.dest)
  u.via=0
  u.erase("nav_goal")
 while u.via<u.itinerary.size() and u.itinerary[u.via].distance_to(u.p)<.1:
  u.via+=1
  u.erase("nav_goal")
 return u.itinerary[u.via] if u.via<u.itinerary.size() else u.dest
