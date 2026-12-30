extends RefCounted

const GRID=Vector2i(1600,1000)
const CELL=40.0
var veil:Image
var tex:ImageTexture
var tracks={}
var dirty=true
var revision=0
var next=0.0

func reset(state):
 tracks.clear()
 next=0
 if state.has("surveyed"):
  var bytes=state.surveyed
  # 新档为 ZSTD 压缩字节；旧档（v0.82–v0.91）保持未压缩 LA8，两种都兼容。
  if state.get("surveyed_compressed",false):
   bytes=bytes.decompress(GRID.x*GRID.y*2,FileAccess.COMPRESSION_ZSTD)
  veil=Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_LA8,bytes)
  state.erase("surveyed")
  state.erase("surveyed_compressed")
 else:
  veil=Image.create(GRID.x,GRID.y,false,Image.FORMAT_LA8)
  veil.fill(Color("cbcbcb72"))
 tex=ImageTexture.create_from_image(veil)
 dirty=true

func cell(p):
 return Vector2i(p/CELL).clamp(Vector2i.ZERO,GRID-Vector2i.ONE)

func known(p):
 var a=cell(p)
 return veil.get_pixel(a.x,a.y).a<.01

func clear_tile(tile):
 if tile.x>=0 and tile.y>=0 and tile.x<GRID.x and tile.y<GRID.y and veil.get_pixel(tile.x,tile.y).a>.01:
  veil.set_pixel(tile.x,tile.y,Color.TRANSPARENT)
  dirty=true
  revision+=1

func reveal(id,p,r):
 var origin=cell(p)
 if tracks.get(id,null)==origin:return
 tracks[id]=origin
 for y in range(-r,r+1):
  var half=floori(sqrt(r*r-y*y))
  for x in range(-half,half+1):clear_tile(origin+Vector2i(x,y))

func scan(game):
 var s=game.s
 var factor=game.progression.wonder_vision_mult()
 for c in s.cities:
  if c.f==s.who or c.p.distance_squared_to(game.player.p)<=290*290:c.visited=true
 for u in s.units:
  if u.f!=s.who or u.hp<=0:continue
  reveal(u.uid,u.p,roundi((8 if u.kind=="hero" else 5)*factor))
 for c in game.homes(s.who):
  for a in c.people:
   if a.mode in [1,3,5,6,7]:reveal(-a.id,game.towns.location(a),2)
 next=s.t+.2
func texture():
 if dirty:
  tex.update(veil)
  dirty=false
 return tex