extends "res://simulation.gd"
const INK=Color("0c1e2b")
const DARK=Color("122b39")
const TILE=Color("1d3a48")
const RIM=Color("3d5961")
const PAPER=Color("fff3d8")
const DIM=Color("acc5c5")
const GOLD=Color("ffce78")
const JADE=Color("77e5c7")
const RED=Color("ff927d")
const FLAG=["69ebc6","ffc764","d4a0fb","b8ed69","72ccff","ff8963","b5e4ff","ffdc86","ff805f","ff6c91"]
const PACE=[.5,1.0,2.0,4.0]
const LEN=[50*DAY,100*DAY,200*DAY,500*DAY]
const MENU=["城政","外交","军令","纪事","手册"]
const MINI=Rect2(20,469,204,122)
var font=SystemFont.new()
var titlefont=SystemFont.new()
var sprites=preload("res://art/actors.png")
const HEROES_TEX=preload("res://art/heroes_sheet.png")
const TROOPS_TEX=preload("res://art/troops_sheet.png")
const ENEMIES_TEX=preload("res://art/enemies_sheet.png")
var dawn=preload("res://art/dawn.png")
var land=preload("res://art/world.png")
var crest=preload("res://art/crest.png")
var unit_facing={}
var hot=[]
var mouse=Vector2.ZERO
var time=0.0
var screen="title"
var id=0
var length_id=0
var tab=-1
var sub=0
var city=0
var nation=0
var selected=-1
var page=0
var pace=1
var paused=false
var cam=Vector2.ZERO
var follow=true
var zoom=1.9
var drag=false
var order=-1
var fog=true
var rem=0.0
var music=preload("res://score.gd").new()
var sound=true
var mouse_tip=""
var last_hero=Vector2.ZERO
var remote_active=false
var remote_prev_observing=false
var remote_prev_watching=-1
var save_slot=0
var last_seen_day=0
var last_auto_day=0
var slot_action=0
var slot_pending=-1
var slot_pending_action=""
var slot_pending_path=""
var title_slots=false
var taps=[]
var sfx_next=0
var sfx_react_count=0
var sfx_rocket_on=false
var sfx_feed_id=-1
var shift_down_at=-1.0
var title_codex=false
var ending_show_history=false
# ---- UI 设计系统配色与缓存 ----
const C_GLASS=Color("071a22e6")
const C_GLASS_SUB=Color("0d2630cc")
const C_GOLD_LINE=Color("cfa86068")
const C_GOLD_HI=Color("e0ba6c")
const C_IVORY=Color("f7eed8")
const C_SAND=Color("ecdfc0")
const C_BRONZE=Color("c2a26b88")
const C_INK_TXT=Color("2a1d13")
const C_MUTED=Color("6e563d")
const C_TEAL=Color("0a665f")
const C_AMBER=Color("9b5b14")
const C_RED=Color("b83226")
var ui={}
var hover_t={}
var press_at={}
var modal_anim=0.0
var anim_key=""
var scroll_small_tex=null
# 画面与音量设置持久化到 user://settings.cfg（不依赖第三方插件）。
const SETTINGS_PATH="user://settings.cfg"
const RESOLUTIONS=[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
const VOL_STEPS=[0.0,0.2,0.4,0.6,0.8,1.0]
var cfg_music=0.46
var cfg_sfx=0.55
var cfg_fullscreen=false
var cfg_res=0
func load_settings():
 var cf=ConfigFile.new()
 if cf.load(SETTINGS_PATH)==OK:
  cfg_music=clampf(float(cf.get_value("audio","music",cfg_music)),0.0,1.0)
  cfg_sfx=clampf(float(cf.get_value("audio","sfx",cfg_sfx)),0.0,1.0)
  cfg_fullscreen=bool(cf.get_value("video","fullscreen",cfg_fullscreen))
  cfg_res=int(cf.get_value("video","resolution",cfg_res))
 cfg_res=clampi(cfg_res,0,RESOLUTIONS.size()-1)
 apply_settings()
func save_settings():
 var cf=ConfigFile.new()
 cf.set_value("audio","music",cfg_music)
 cf.set_value("audio","sfx",cfg_sfx)
 cf.set_value("video","fullscreen",cfg_fullscreen)
 cf.set_value("video","resolution",cfg_res)
 cf.save(SETTINGS_PATH)
func apply_settings():
 music.volume=cfg_music
 if DisplayServer.get_name()=="headless":return
 if cfg_fullscreen:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
 else:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
  DisplayServer.window_set_size(RESOLUTIONS[cfg_res])
func toggle_fullscreen():
 cfg_fullscreen=not cfg_fullscreen
 apply_settings()
 save_settings()
func next_volume(v):
 for step in VOL_STEPS:
  if step>v+0.001:return step
 return VOL_STEPS[0]

var shore=Sprite2D.new()
func build_shore():
 # Blend the capital terrain patches with the original terrain. Water and mountain
 # navigation outside those patches is unchanged.
 var surface=land.get_image()
 if surface.is_compressed():surface.decompress()
 var palette=[["8ebc35","92bf39","87b331"],["8ebe34","90bf35","8bbc34"],["779e46","7ea54c","749c48"]]
 for tile_info in atlas.shore:
  var x=int(tile_info[0])
  var y=int(tile_info[1])
  var i=int(tile_info[2])
  var band=int(tile_info[3])
  var variation=posmod(floori(x/4.0)+floori(y/3.0)*2,3)
  var tint=Color(palette[i][variation])
  if band==2:tint=Color("e8cd83")
  elif band==1:tint=Color("a2b859" if i!=2 else "91ad62")
  surface.set_pixel(x,y,tint)
 land=ImageTexture.create_from_image(surface)
 shore.texture=land
 shore.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 shore.centered=false
 shore.z_index=-2
 shore.material=ShaderMaterial.new()
 shore.material.shader=preload("res://shore.gdshader")
 shore.material.set_shader_parameter("seabed",land)
 shore.material.set_shader_parameter("nav",ImageTexture.create_from_image(mask))
 add_child(shore)

func _ready():
 setup()
 load_settings()
 ui_ready()
 prepare_sheets()
 build_shore()
 road_cache()
 for slot in 4:
  var player=AudioStreamPlayer.new()
  add_child(player)
  taps.append(player)
 font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
 titlefont.font_names=PackedStringArray(["Noto Serif SC","STZhongsong","SimSun","Microsoft YaHei"])
 titlefont.font_weight=750
 add_child(music)
 get_tree().auto_accept_quit=false

func _exit_tree():
 music.stop()
 for p in taps:p.stop()

var ultimatum=-1
func enter():
 front_step=0
 intro_age=-1.0
 news_times.clear()
 lesson_key=""
 hall_section=0
 decision=""
 teardown=-1
 drawer=true
 ultimatum=-1
 observing=false
 remote_active=false
 title_slots=false
 title_codex=false
 ending_show_history=false
 watching=-1
 looking=false
 decor_bounds=Rect2()
 detach()
 screen="map"
 music.enter_game(s.get("music_marks",[]))
 road_cache()
 person=-1
 enlisted=false
 chamber=0
 dossier=0
 district=s.who if s.who!=7 else FREE_CITY
 last_hero=Vector2.ZERO
 border_state.clear()
 news_offset=0
 news_count=0
 define_borders()
 plot_kind=0
 placing=false
 soil_view=false
 paused=false
 tab=-1
 sub=0
 pace=1
 cam=player.p
 follow=true
 zoom=1.08
 aiming=false
 options.clear()
 hall=-1
 nation=0 if s.who!=0 else 1
 city=s.who if s.who<7 else FREE_CITY
 selected=-1
 order=-1
 drag=false
 rem=0.0
 fx.clear()
 last_seen_day=int(s.t/DAY)+1
 last_auto_day=last_seen_day
 sfx_react_count=battle.reactions.size()
 sfx_rocket_on=false
 sfx_feed_id=int(s.get("news_id",0))
 unit_facing.clear()

const SLOT_COUNT=5
const AUTO_PATH="user://epoch_v091_auto.save"
func slot_path(i):return "user://epoch_v091_slot%d.save"%(i+1)
func slot_file(i):return AUTO_PATH if i>=SLOT_COUNT else slot_path(i)
func save_slot_file(path,automatic=false):
 var file=FileAccess.open(path,FileAccess.WRITE)
 if file==null:
  hint("存档写入失败")
  return false
 # 视野数据用 ZSTD 压缩，单份存档由 ~4MB 降到百 KB 级；旧档未压缩字节仍由 sight.gd 兼容读取。
 s.surveyed=sight.veil.get_data().compress(FileAccess.COMPRESSION_ZSTD)
 s.surveyed_compressed=true
 s.music_marks=music.snapshot()
 var meta={who=s.who,day=int(s.t/DAY)+1,era=s.era,time=Time.get_datetime_string_from_system().replace("T"," "),version="0.9.1"}
 file.store_var({edition=91,meta=meta,payload=s})
 s.erase("surveyed")
 s.erase("surveyed_compressed")
 file.close()
 if automatic:hint("已自动存档  ·  第 %d 日"%meta.day)
 else:hint("进度已保存  ·  槽位 %d"%(save_slot+1))
 return true
func save_game(path=""):
 if path=="":path=slot_path(save_slot)
 return save_slot_file(path,false)
func legacy_save():
 for i in SLOT_COUNT:
  var sp=slot_path(i)
  if FileAccess.file_exists(sp):return sp
 if FileAccess.file_exists(AUTO_PATH):return AUTO_PATH
 for suffix in ["091","09","084","083","082"]:
  var path="user://epoch_v"+suffix+".save"
  if FileAccess.file_exists(path):return path
 return FILE
func legacy_files():
 var arr=[]
 for suffix in ["091","09","084","083","082"]:
  var p="user://epoch_v"+suffix+".save"
  if FileAccess.file_exists(p):arr.append(p)
 return arr
func read_save_meta(path):
 if not FileAccess.file_exists(path):return {}
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null:return {}
 var raw=f.get_var()
 f.close()
 if typeof(raw)!=TYPE_DICTIONARY:return {}
 if raw.has("payload"):
  var meta=raw.get("meta",{})
  return meta if typeof(meta)==TYPE_DICTIONARY else {}
 # 旧版存档没有 meta，按自身字段推导。
 if raw.has("who") and raw.has("cities"):
  return {who=int(raw.get("who",0)),day=int(float(raw.get("t",0.0))/DAY)+1,era=int(raw.get("era",0)),time="旧版存档",legacy=true}
 return {}
func restore(path=""):
 title_slots=false
 slot_pending=-1
 slot_pending_action=""
 slot_pending_path=""
 if path=="":
  path=slot_path(save_slot) if FileAccess.file_exists(slot_path(save_slot)) else legacy_save()
 if not FileAccess.file_exists(path):
  hint("尚无存档")
  return
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null:hint("无法打开存档");return
 var raw=f.get_var()
 f.close()
 var data=raw
 if typeof(raw)==TYPE_DICTIONARY and raw.has("payload"):data=raw.get("payload",{})
 if typeof(data)==TYPE_DICTIONARY and data.get("edition",0) in [82,83,84,90,91] and data.has("cities"):
  if not data.has("units") or data.units.is_empty():hint("存档数据不完整");return
  s=data
  s.edition=91
  init_session()
  enter()
  paused=true
  hint("已载入存档 · P 继续")
 else:hint("存档损坏或版本不兼容")

const SCROLL=preload("res://art/scroll.png")
const SIGILS=preload("res://art/sigils.png")
const SEAL=Color("0c5254")
const BRASS=Color("d7ae62")
const SCRIPT_INK=Color("2a1d13")
var paper_mode=false
var tip_rows=[]
var tip_title=""
var hall_section=0
var news_times={}
var lesson_key=""
var lesson_time=0.0

func _sb_flat(bg,border,bw,radius,sh=0,shc=Color(0,0,0,0),sho=Vector2.ZERO):
 var s=StyleBoxFlat.new()
 s.bg_color=bg
 if border.a>0.0:
  s.border_color=border
  s.set_border_width_all(bw)
 s.set_corner_radius_all(radius)
 if sh>0:
  s.shadow_color=shc
  s.shadow_size=sh
  s.shadow_offset=sho
 s.anti_aliasing=true
 return s

func ui_ready():
 ui.clear()
 hover_t.clear()
 press_at.clear()
 ui["glass"]=_sb_flat(C_GLASS,C_GOLD_LINE,1,10,8,Color(0,0,0,0.42),Vector2(0,3))
 ui["paper_card"]=_sb_flat(C_IVORY,C_BRONZE,1,8,3,Color("4a321625"),Vector2(0,1))
 ui["paper_card_hover"]=_sb_flat(Color("fff8e8"),Color("c8943c"),1,8,4,Color("4a321630"),Vector2(0,1))
 ui["paper_soft"]=_sb_flat(C_SAND,Color("c2a26b55"),1,7,0)
 ui["item"]=_sb_flat(Color("faf2df"),Color("c2a26b70"),1,7,0)
 ui["item_hover"]=_sb_flat(Color("fff8e8"),Color("c8943c"),1,7,2,Color("4a321624"),Vector2(0,1))
 var hsb=StyleBoxFlat.new()
 hsb.bg_color=Color("0b2832")
 hsb.set_corner_radius_all(9)
 hsb.corner_radius_bottom_left=0
 hsb.corner_radius_bottom_right=0
 hsb.border_width_bottom=2
 hsb.border_color=Color("d4ad63")
 hsb.anti_aliasing=true
 ui["header"]=hsb
 ui["toast"]=_sb_flat(Color(0.03,0.11,0.14,0.92),Color(0.83,0.69,0.41,0.85),1,17)
 ui["bar_bg"]=_sb_flat(Color("04161dcc"),Color("ffffff12"),0,3)
 ui["bar_bg_p"]=_sb_flat(Color("d8c6a6"),Color("b59a6e55"),0,3)
 for c in [JADE,GOLD,RED,C_TEAL,C_AMBER,C_RED]:
  ui["bar_"+c.to_html()]=_sb_flat(c,Color(0,0,0,0),0,3)
 for c in FLAG:
  ui["bar_"+Color(c).to_html()]=_sb_flat(Color(c),Color(0,0,0,0),0,3)
 ui["bar_white"]=_sb_flat(Color("fff1cf"),Color(0,0,0,0),0,3)
 ui["paper_card_sel"]=_sb_flat(Color("fff8e8"),Color("d9a441"),2,8,5,Color("c8943c55"),Vector2(0,0))
 ui["cap"]=_sb_flat(Color("0d2630cc"),Color("cfa86060"),1,15,0)
 ui["cap_h"]=_sb_flat(Color("123341e6"),Color("e3c07dcc"),1,15,2,Color(0,0,0,0.25),Vector2(0,1))
 ui["keycap"]=_sb_flat(Color("0b2832"),Color("cfa86080"),1,5,0)
 ui["cd_mask"]=_sb_flat(Color(0.02,0.055,0.075,0.66),Color(0,0,0,0),0,8)
 ui["slot"]=_sb_flat(Color("071920cc"),Color("cfa86055"),1,6,0)
 var anim=StyleBoxFlat.new()
 anim.anti_aliasing=true
 ui["anim_sb"]=anim
 ui["btn"]={
  "dark":{bg=Color("12333ee0"),bd=Color("5f8c8a80"),tx=PAPER,hbg=Color("1c4652f4"),hbd=Color("cfa860d9"),sh=0},
  "primary":{bg=Color("0f5f5c"),bd=Color("e0ba6c"),tx=Color("fff1cf"),hbg=Color("167873"),hbd=Color("ffe3a3"),sh=4},
  "active":{bg=Color("0f5957"),bd=Color("ffdc8a"),tx=Color("fff1cf"),hbg=Color("14706c"),hbd=Color("ffe9b0"),sh=0},
  "paper":{bg=Color("faf2df"),bd=Color("b9975c"),tx=C_INK_TXT,hbg=Color("fff8e8"),hbd=Color("c8943c"),sh=0},
  "paper_primary":{bg=Color("0f5957"),bd=Color("e0ba6c"),tx=Color("fff1cf"),hbg=Color("167873"),hbd=Color("ffe3a3"),sh=3},
  "paper_active":{bg=Color("0f5957"),bd=Color("e0ba6c"),tx=Color("fff1cf"),hbg=Color("167873"),hbd=Color("ffe3a3"),sh=0},
  "danger":{bg=Color("5c2020"),bd=Color("c46a5aaa"),tx=Color("ffe8e2"),hbg=Color("9c3228"),hbd=Color("ffb4a2"),sh=0},
  "disabled":{bg=Color("243138a8"),bd=Color("5c707366"),tx=Color("78909a"),hbg=Color("243138a8"),hbd=Color("5c707366"),sh=0},
  "disabled_p":{bg=Color("8c8173a8"),bd=Color("b5a58f88"),tx=Color("9a8b78"),hbg=Color("8c8173a8"),hbd=Color("b5a58f88"),sh=0}
 }
 # scroll.png 半分辨率九宫格：消除不同宽高弹窗的轴头与金边拉伸变形（只切一次，缓存复用）。
 var img=SCROLL.get_image()
 if img.is_compressed():img.decompress()
 img.convert(Image.FORMAT_RGBA8)
 img.resize(768,512,Image.INTERPOLATE_LANCZOS)
 scroll_small_tex=ImageTexture.create_from_image(img)
 var st=StyleBoxTexture.new()
 st.texture=scroll_small_tex
 st.texture_margin_left=72
 st.texture_margin_right=72
 st.texture_margin_top=66
 st.texture_margin_bottom=66
 st.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
 st.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
 ui["scroll"]=st

func card(x,y,w,h,variant="paper"):
 draw_style_box(ui[variant],Rect2(x,y,w,h))
func bar_style(fill):
 var key="bar_"+fill.to_html()
 if not ui.has(key):ui[key]=_sb_flat(fill,Color(0,0,0,0),0,3)
 return ui[key]
func pill(text,x,y,accent,sz=12,align=0):
 var s=str(text)
 var tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var w=tw+18.0
 var h=float(maxi(sz+10,22))
 var px=x if align==0 else (x-w*.5 if align==1 else x-w)
 var c=pigment(accent) if paper_mode else accent
 var key="pill_%s_%s"%[c.to_html(),"p" if paper_mode else "d"]
 if not ui.has(key):
  ui[key]=_sb_flat(Color(c.r,c.g,c.b,.16 if paper_mode else .20),Color(c.r,c.g,c.b,.55 if paper_mode else .68),1,10)
 draw_style_box(ui[key],Rect2(px,y-h*.5,w,h))
 var tc=c if paper_mode else c.lightened(.38)
 if paper_mode:tc=Color(c.r,c.g,c.b).darkened(.12)
 draw_string(font,Vector2(px+9,y+sz*.36),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tc)
 return w
func wrap_px(text,maxw,sz=15):
 var out=[]
 for para in str(text).split("\n"):
  var cur=""
  for ch in para:
   var test=cur+ch
   if cur!="" and font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>maxw:
    out.append(cur)
    cur=ch
   else:cur=test
  out.append(cur)
 return out

func sigil(index,x,y,diam=28):
 var u=SIGILS.get_width()/4.0
 var v=SIGILS.get_height()/4.0
 draw_texture_rect_region(SIGILS,Rect2(x-diam*.5,y-diam*.5,diam,diam),Rect2(u*(index%4),v*floori(index/4.0),u,v))
func pigment(c):
 if not paper_mode:return c
 if c==PAPER or c==INK:return C_INK_TXT
 if c==DIM:return C_MUTED
 if c==GOLD:return C_AMBER
 if c==JADE:return C_TEAL
 if c==RED:return C_RED
 return c.darkened(.45)
func box(x,y,w,h,c,border=null):
 if paper_mode:
  if c==RIM:c=Color("c2a26b88")
  elif c==TILE:c=C_SAND
  elif c.a>=.95 and (c==INK or c==DARK or c.v<.52):c=C_IVORY
  if border!=null:border=C_TEAL if border==JADE else Color("b08b52")
 draw_rect(Rect2(x,y,w,h),c)
 if border!=null:draw_rect(Rect2(x+.5,y+.5,w-1,h-1),border,false,1.0)
func panel(x,y,w,h):
 if h>=230 and w>=500:
  paper_mode=true
  var ex=minf(x,50 if w>1000 else 42)
  var ey=70 if w==1056 else minf(minf(y,720-y-h),57)
  draw_style_box(ui["scroll"],Rect2(x-ex,y-ey,w+2*ex,h+2*ey))
  return
 draw_style_box(ui["glass"],Rect2(x,y,w,h))
func txt(msg,x,y,sz=16,c=PAPER,align=0,fancy=false):
 var ft=titlefont if fancy else font
 var text=str(msg)
 var width=ft.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var point=Vector2(x-width*align*.5,y+sz*.36).round()
 if fancy:draw_string(ft,point+Vector2(1,2),text,0,-1,sz,Color("fffaf191") if paper_mode else Color("06131fab"))
 draw_string(ft,point,text,0,-1,sz,pigment(c))
func mark(x,y,c,size=5):
 draw_colored_polygon(PackedVector2Array([Vector2(x,y-size),Vector2(x+size,y),Vector2(x,y+size),Vector2(x-size,y)]),c)
func bevel(r,cut,fill,edge):
 var x=r.position.x
 var y=r.position.y
 var a=r.end.x
 var b=r.end.y
 var path=PackedVector2Array([Vector2(x+cut,y),Vector2(a-cut,y),Vector2(a,y+cut),Vector2(a,b-cut),Vector2(a-cut,b),Vector2(x+cut,b),Vector2(x,b-cut),Vector2(x,y+cut),Vector2(x+cut,y)])
 draw_colored_polygon(path,fill)
 draw_polyline(path,edge,1.0,true)
func button(key,label,x,y,w,h=34,on=false,prime=false,sz=15,dim=false):
 var r=Rect2(x,y,w,h)
 hot.append([r,key])
 var hovered=r.has_point(mouse) and not dim
 var cur=move_toward(float(hover_t.get(key,0.0)),1.0 if hovered else 0.0,0.16)
 hover_t[key]=cur
 var press=time-float(press_at.get(key,-9.0))<0.09
 var ry=y+(1.0 if press and hovered else 0.0)
 var danger=key in ["exit","v:remove","v:yield","v:war","war_yes","dismiss_yes","take3"] or key.begins_with("dismiss")
 var kind="dark"
 if dim:kind="disabled_p" if paper_mode else "disabled"
 elif danger:kind="danger"
 elif prime:kind="paper_primary" if paper_mode else "primary"
 elif on:kind="paper_active" if paper_mode else "active"
 else:kind="paper" if paper_mode else "dark"
 var st=ui["btn"][kind]
 var sb=ui["anim_sb"]
 sb.bg_color=st.bg.lerp(st.hbg,cur)
 sb.border_color=st.bd.lerp(st.hbd,cur)
 sb.border_width_left=1
 sb.border_width_right=1
 sb.border_width_top=1
 sb.border_width_bottom=1
 sb.set_corner_radius_all(7)
 if not dim and (st.sh>0 or cur>0.03):
  sb.shadow_color=Color(0,0,0,(0.10 if paper_mode else 0.20)*cur+(0.08 if st.sh>0 else 0.0))
  sb.shadow_size=int(round((st.sh if st.sh>0 else 4)*(0.55+0.45*cur)))
  sb.shadow_offset=Vector2(0,1 if paper_mode else 2)
 else:
  sb.shadow_size=0
  sb.shadow_color=Color(0,0,0,0)
 draw_style_box(sb,Rect2(x,ry,w,h))
 if prime and w>155 and not dim:
  var mk=Color("ffe6ad") if cur>0.5 else Color("ffdc8a")
  for px in [x+13,x+w-13]:mark(px,ry+h*.5,mk,3)
 if not dim and (prime or on or cur>0.06):
  draw_line(Vector2(x+8,ry+1.5),Vector2(x+w-8,ry+1.5),Color(1,1,1,0.10+0.08*cur),1.0)
 var tc=st.tx
 if not dim and cur>0.0 and (not paper_mode or kind in ["paper_primary","paper_active","danger"]):
  tc=st.tx.lerp(st.tx.lightened(0.12),cur)
 var was=paper_mode
 paper_mode=false
 var width=font.get_string_size(str(label),0,-1,sz).x
 if width>w-10:
  sz=maxi(12,floori(sz*(w-10)/width))
 var tw=font.get_string_size(str(label),0,-1,sz).x
 draw_string(font,Vector2(x+w*.5-tw*.5,ry+h*.5+sz*.36),str(label),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tc)
 paper_mode=was
func bar(x,y,w,h,value,c):
 var paper=paper_mode
 draw_style_box(ui["bar_bg_p"] if paper else ui["bar_bg"],Rect2(x,y,w,h))
 var fw=w*clampf(value,0,1)
 if fw>0.5:
  var col=c
  if paper:col=C_AMBER if c==GOLD else pigment(c)
  draw_style_box(bar_style(col),Rect2(x,y,maxf(fw,2.0),h))
  if fw>6.0 and h>=4.0:draw_line(Vector2(x+2.5,y+1.0),Vector2(x+fw-2.5,y+1.0),Color(1,1,1,0.22),1.0)
func written(full,age,cps=27):
 return full.left(clampi(floori(age*cps),0,full.length()))
func inspect_number(rect,caption,rows):
 if rect.has_point(mouse):
  tip_title=caption
  tip_rows=rows
func draw_details():
 if tip_title=="" and mouse_tip=="":return
 var title=tip_title if tip_title!="" else mouse_tip
 var maxw=286.0
 var rows=[]
 for row in tip_rows:
  for ln in wrap_px(str(row),maxw,14):rows.append(ln)
 var w=maxw+40.0
 var tw0=font.get_string_size(str(title),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
 w=maxf(w,tw0+40.0)
 for ln in rows:
  w=maxf(w,font.get_string_size(str(ln),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+40.0)
 var h=74.0+maxf(0,rows.size()-1)*22.0 if not rows.is_empty() else 64.0
 var x=clampf(mouse.x+18.0,10.0,1270.0-w)
 var y=mouse.y+22.0 if mouse.y+h<702.0 else maxf(10.0,mouse.y-h-16.0)
 draw_style_box(ui["glass"],Rect2(x,y,w,h))
 txt(title,x+18,y+26,15,GOLD,0,true)
 draw_line(Vector2(x+18,y+38),Vector2(x+w-18,y+38),Color("cfa86066"),1.0)
 for j in rows.size():
  txt(rows[j],x+18,y+60+j*22,14,PAPER)
func toast_bar(msg,y=593):
 var s=str(msg)
 var tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
 var w=tw+46.0
 var h=34.0
 var a=clampf(show_for/0.35,0,1)*clampf((3.6-show_for)/0.15,0,1)
 var sb=ui["toast"]
 sb.bg_color=Color(0.03,0.11,0.14,0.94*a)
 sb.border_color=Color(0.83,0.69,0.41,0.88*a)
 draw_style_box(sb,Rect2(640-w*.5,y-h*.5,w,h))
 draw_string(font,Vector2(640-tw*.5,y+5.5),s,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(1,0.94,0.82,a))

func actor_icon(i,row,p,k=1.0):
 draw_texture_rect_region(sprites,Rect2((p-Vector2(32,61)*k).round(),Vector2(64,64)*k),Rect2(64*i,64*row,64,64))
func face_dir(u,fallback=1.0):
 if u==null:return fallback
 var uid=int(u.uid)
 var dx=0.0
 var atk_age=s.t-float(u.get("attack_at",-99.0))
 if atk_age>=0.0 and atk_age<0.45:
  if u.uid==player.uid:dx=world(mouse).x-u.p.x
  else:
   var tv=by_id.get(u.get("aim",-1))
   if tv!=null:dx=tv.p.x-u.p.x
 if absf(dx)<1.0:
  var mdx=u.p.x-u.last_p.x
  if absf(mdx)>0.18:dx=mdx
  elif u.get("walk",false) and absf(u.dest.x-u.p.x)>2.0:dx=u.dest.x-u.p.x
 if absf(dx)>0.18:
  var dir=1.0 if dx>0.0 else -1.0
  unit_facing[uid]=dir
  return dir
 return float(unit_facing.get(uid,fallback))
func draw_unit_sheet(tex,src_rect,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var facing=face_dir(u,1.0)
 var uid=int(u.uid) if u!=null else 0
 var walking=(u!=null and bool(u.get("walk",false)) and not paused)
 var bob=0.0
 var rot=0.0
 var sx=facing
 var sy=1.0
 var off=Vector2.ZERO
 if floating:
  bob=4.5+sin(time*3.2+uid*.7)*3.2
 elif walking:
  bob=absf(sin(time*10.5+uid))*3.8
  rot=sin(time*10.5+uid)*0.065*facing
 elif u!=null and not paused:
  var br=sin(time*3.0+uid*1.13)
  sy=1.0+0.024*br
  sx=facing*(1.0-0.012*br)
 if u!=null:
  var atk_age=s.t-float(u.get("attack_at",-99.0))
  if atk_age>=0.0 and atk_age<0.22:
   var pulse=sin((atk_age/0.22)*PI)
   off.x+=facing*pulse*7.5*(draw_size/48.0)
   rot+=facing*pulse*0.13
   sx*=(1.0+0.07*pulse)
   sy*=(1.0-0.04*pulse)
 draw_set_transform((p+off-Vector2(0,bob)).round(),rot,Vector2(sx,sy))
 draw_texture_rect_region(tex,Rect2(-draw_size*.5,-draw_size,draw_size,draw_size),src_rect,tint)
 draw_set_transform(Vector2.ZERO)
func draw_hero_sprite(who,p,k,u=null,aura=false):
 var idx=clampi(who,0,7)
 if aura:
  var ec=colour(idx)
  draw_set_transform(p,0,Vector2(1,.42))
  draw_circle(Vector2.ZERO,k*15.5,Color(ec.r,ec.g,ec.b,0.14+0.05*sin(time*2.6)))
  draw_arc(Vector2.ZERO,k*15.0,0,TAU,32,Color(ec.r,ec.g,ec.b,0.48+0.16*sin(time*3.2)),1.5,true)
  draw_set_transform(Vector2.ZERO)
  for mi in 3:
   var ang=time*1.6+mi*TAU/3.0+idx
   var mp=p+Vector2(cos(ang)*16.0*k,sin(ang)*6.2*k-7.0*k)
   draw_circle(mp,2.0*clampf(k,.7,1.6),Color(ec.r,ec.g,ec.b,0.72))
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_unit_sheet(HEROES_TEX,src,p,48.0*k,u)
func draw_hero_bust(who,center,radius):
 var idx=clampi(who,0,7)
 var ec=colour(idx)
 draw_circle(center,radius,Color("081b23"))
 draw_circle(center,radius-2.0,Color(ec.r,ec.g,ec.b,0.14))
 draw_arc(center,radius,0,TAU,44,Color("d7b06a"),2.0,true)
 draw_arc(center,radius-3.2,0,TAU,44,Color(ec.r,ec.g,ec.b,0.45),1.2,true)
 var sz=radius*2.04
 var src=Rect2((idx%4)*128,floori(idx/4.0)*128,128,128)
 draw_texture_rect_region(HEROES_TEX,Rect2((center-Vector2(sz*.5,sz*.52)).round(),Vector2(sz,sz)),src)
func draw_enemy_sprite(slot,p,draw_size,u=null,tint=Color.WHITE,floating=false):
 var idx=clampi(slot,0,11)
 var src=Rect2((idx%4)*112,floori(idx/4.0)*112,112,112)
 draw_unit_sheet(ENEMIES_TEX,src,p,draw_size,u,tint,floating)
func draw_boss_sprite(u,p,k):
 var job=clampi(u.job,0,4)
 var ac=[Color("f7cf78"),Color("a97dff"),Color("6ef2ad"),Color("df698b"),Color("ff3d54")][job]
 draw_set_transform(p,0,Vector2(1,.42))
 draw_circle(Vector2.ZERO,k*(22.0 if job==4 else 18.0),Color(ac.r,ac.g,ac.b,0.18+0.06*sin(time*3.2)))
 draw_arc(Vector2.ZERO,k*(21.0 if job==4 else 17.5),0,TAU,36,Color(ac.r,ac.g,ac.b,0.72),2.0,true)
 draw_set_transform(Vector2.ZERO)
 if job==4:
  for ci in 5:
   var ang=time*1.35+ci*TAU/5.0
   var cp=p+Vector2(cos(ang)*26.0*k,sin(ang)*9.0*k-30.0*k+sin(time*2.8+ci)*4.0*k)
   var cs=5.0*clampf(k,.75,1.8)
   draw_rect(Rect2(cp-Vector2(cs*.5,cs*.5),Vector2(cs,cs)),Color("1a060e"))
   draw_rect(Rect2(cp-Vector2(cs*.5,cs*.5),Vector2(cs,cs)),Color("ff2b4a"),false,1.4)
  draw_enemy_sprite(0,p,64.0*k,u,Color.WHITE,true)
 elif job==0:draw_enemy_sprite(1,p,56.0*k,u,Color.WHITE,true)
 elif job==1:draw_enemy_sprite(2,p,56.0*k,u,Color.WHITE,true)
 elif job==2:draw_enemy_sprite(3,p,56.0*k,u,Color("d8ffea"),true)
 else:draw_enemy_sprite(3,p,56.0*k,u,Color("f0c6f5"),true)
func colour(f):return Color(FLAG[f])
func clockstr(t):
 var secs=maxi(0,ceili(t))
 return "%02d:%02d"%[secs/60,secs%60]

var front_step=0
var intro_age=-1.0
const PROLOGUE=["在双星未曾掠过的另一种可能性中，","沉睡的天理即将苏醒。","文明一步一步走向重启的世界下，","顺从或反抗，做出你的选择吧。"]
const INTRO_END=10.2
func launch_campaign():
 intro_age=-1.0
 hot.clear()
 start(id,LEN[length_id])
 enter()
func cover():
 draw_texture_rect(dawn,Rect2(0,0,1280,720),false)
 for j in 46:
  var x=fmod(j*131.23+time*7,1100)
  var y=720-fmod(j*47.32+time*(8+j%5),520)
  mark(x,y,Color(1,.85,.4,.40+sin(time+j)*.30),1+j%3)
 if front_step==0:
  paper_mode=false
  # 平滑多顶点渐变蒙版：左侧保留像素风景，右侧沉入深海青墨
  draw_polygon(PackedVector2Array([Vector2(420,-10),Vector2(1290,-10),Vector2(1290,730),Vector2(420,730)]),PackedColorArray([Color(0.02,0.075,0.10,0.0),Color(0.02,0.075,0.10,0.93),Color(0.02,0.075,0.10,0.93),Color(0.02,0.075,0.10,0.0)]))
  draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1280,0),Vector2(1280,170),Vector2(0,170)]),PackedColorArray([Color(0.01,0.04,0.06,0.38),Color(0.01,0.04,0.06,0.38),Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.0)]))
  draw_polygon(PackedVector2Array([Vector2(0,600),Vector2(1280,600),Vector2(1280,720),Vector2(0,720)]),PackedColorArray([Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.0),Color(0.01,0.04,0.06,0.42),Color(0.01,0.04,0.06,0.42)]))
  draw_circle(Vector2(1000,122),46,Color(1,0.84,0.5,0.055+0.02*sin(time*1.5)))
  draw_arc(Vector2(1000,122),52,0,TAU,48,Color(0.84,0.66,0.39,0.28),1.0,true)
  for dx in [-1,1]:
   draw_line(Vector2(1000+dx*26,122),Vector2(1000+dx*122,122),Color("c0955270"),1)
   mark(1000+dx*70,122,BRASS,3)
  mark(1000,122,GOLD,34)
  mark(1000,122,INK,29)
  mark(1000,122,SEAL,24)
  draw_colored_polygon(PackedVector2Array([Vector2(1000,76),Vector2(1009,122),Vector2(1000,168),Vector2(991,122)]),GOLD)
  mark(1000,122,PAPER,8)
  txt("提瓦特",1000,188,21,Color("e8c98a"),1,true)
  txt("终焉纪元",1003,272,70,Color("06141c88"),1,true)
  txt("终焉纪元",1000,264,70,Color("fff3d8"),1,true)
  draw_line(Vector2(800,324),Vector2(1200,324),Color("c0955233"),1.0)
  mark(1000,324,GOLD,6)
  for j in [-1,1]:
   draw_line(Vector2(1000+j*18,324),Vector2(1000+j*122,324),Color("c09552aa"),1.0)
   mark(1000+j*126,324,BRASS,3)
  for j in 3:
   var key=["new_campaign","load","exit"][j]
   var label=["开始游戏","读取存档","退出游戏"][j]
   button(key,label,856,368+j*70,288,52,false,j==0,20)
  if show_for>0:toast_bar(flash,632)
  button("codex","结局图鉴 %d/%d"%[codex_count(),ENDINGS.size()],40,652,132,32,false,false,12)
  txt("非商业同人作品 · 与版权方无关 · 仅供学习交流，请勿商用",640,700,12,Color(0.80,0.84,0.84,0.62),1)
  return
 # ---------------- 选角页 ----------------
 var ea=modal_anim*modal_anim*(3.0-2.0*modal_anim)
 box(0,0,1280,720,Color(0.016,0.070,0.098,0.72*ea))
 var sc=lerpf(0.985,1.0,ea)
 if sc<0.9995:draw_set_transform(Vector2(640*(1.0-sc),360*(1.0-sc)),0,Vector2(sc,sc))
 panel(253,101,774,518)
 txt("选择操纵角色",640,146,30,GOLD,1,true)
 txt("选择你的开局势力，开启终焉纪元",640,170,13,DIM,1)
 for j in 8:
  var i=[7,0,1,2,3,4,5,6][j]
  var x=295+(j%4)*175
  var y=186+floori(j/4.0)*82
  var r=Rect2(x,y,165,74)
  hot.append([r,"role"+str(i)])
  var sel=id==i
  draw_style_box(ui["paper_card_sel"] if sel else (ui["paper_card_hover"] if r.has_point(mouse) else ui["paper_card"]),r)
  var ec=Color(FLAG[i if i<7 else 7])
  draw_rect(Rect2(x+12,y+5,141,3),Color(ec.r,ec.g,ec.b,0.88 if sel else 0.55))
  if sel:mark(x+152,y+16,GOLD,4)
  draw_hero_bust(i,Vector2(x+34,y+38),24)
  paper_mode=true
  if i==7:
   txt("降临者",x+66,y+31,17,PAPER)
   var nw=font.get_string_size("降临者",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
   pill("高难",x+66+nw+6,y+26,RED,12,0)
   txt("独行开局",x+66,y+55,13,GOLD)
  else:
   txt(NAMES[i],x+66,y+30,18,PAPER)
   txt(ELE[i]+"神",x+66,y+54,13,GOLD)
  paper_mode=true
 var desc="独自启程，可雇佣士兵、建立国家或游说七国。" if id==7 else "统领一座首都与两座城镇，率军抵抗天理。"
 for k in 3:
  var cx=295+k*235
  card(cx,364,220,68,"paper_soft")
  if k==0:
   txt("E 技",cx+12,382,12,GOLD)
   txt(battle.SK_E[id],cx+12,406,16,PAPER)
   txt("冷却 %d 秒"%battle.E_CD[id],cx+208,406,12,DIM,2)
  elif k==1:
   txt("Q 技",cx+12,382,12,GOLD)
   txt(battle.SK_Q[id],cx+12,406,16,PAPER)
   txt("冷却 %d 秒"%battle.Q_CD[id],cx+208,406,12,DIM,2)
  else:
   txt("国家特性",cx+12,382,12,GOLD)
   var dl=wrap_px(desc,196,13)
   txt(dl[0],cx+12,402,13,PAPER)
   if dl.size()>1:txt(dl[1],cx+12,418,13,PAPER)
 box(295,443,690,1,RIM)
 txt("天理苏醒",301,472,14,GOLD)
 for j in 4:button("len"+str(j),str(int(LEN[j]/DAY))+" 天",429+j*141,450,131,40,j==length_id,false,14)
 inspect_number(Rect2(295,445,700,52),"距离天理苏醒",["正常速度下，每个游戏日为 30 秒。","本局约 %d 分钟后进入终局。"%roundi(LEN[length_id]/60.0)])
 button("back_title","返回",295,536,148,46,false,false,15)
 button("go","开启纪元",716,536,267,46,false,true,19)
 paper_mode=false
 if sc<0.9995:draw_set_transform(Vector2.ZERO)
 if intro_age<0:
  draw_details()
  return
 hot.clear()
 box(0,0,1280,720,Color(0,0,0,smoothstep(0,.95,intro_age)))
 if intro_age<1.0:return
 var offset=0
 for j in PROLOGUE.size():
  var row=PROLOGUE[j]
  var x=640-titlefont.get_string_size(row,0,-1,28).x*.5
  var partial=written(row,intro_age-1.0-offset/10.0,10)
  txt(partial,x,238+j*65+(20 if j>1 else 0),28,GOLD if j==3 else PAPER,0,true)
  offset+=row.length()+2
 if intro_age>1.15:
  mark(640,151,BRASS,5)
  txt("点击继续" if intro_age>=7.5 else "点击显示全文",640,628,15,DIM,1)
var selected_ids={}
func point(p):return (p-cam)*zoom+Vector2(640,334)
func world(p):return ((p-Vector2(640,334))/zoom+cam).clamp(Vector2(6,6),SIZE-Vector2(6,6))
func ring(p,r,c):
 draw_arc(p,r,0,TAU,40,c,2.0)
func tag(msg,p,c,sz=14):
 var previous=paper_mode
 paper_mode=false
 var w=font.get_string_size(msg,0,-1,sz).x+16
 box(roundf(p.x-w*.5),p.y-12,w,24,Color("0a1d2aee"),Color("678088"))
 txt(msg,p.x,p.y,sz,c,1)
 paper_mode=previous
func known_city(c):
 return c.f==s.who or c.idx<7 or c.get("visited",false)

func visible_unit(u):
 if u.get("asleep",false):return false
 if u.kind=="officer" and (u.post<0 or u.wounds>0 or (u.post>0 and u.ready)):return false
 if u.kind=="civilian":return false
 if u.f!=s.who and u.kind!="boss" and not sight.known(u.p):return false
 if u.kind=="den":return u.get("seen",false) and (u.get("abyss",false) or zoom>=.65)
 if u.kind=="beast" and u.base>0 and u.order!=6 and u.aim<0 and u.p.distance_squared_to(player.p)>200*200:
  var den=by_id.get(u.base)
  if den!=null and den.hp>0 and (not den.seen or (zoom<.65 and not den.abyss)):return false
 if u.kind=="ruler" or not fog or u.f>=8 or friend(s.who,u.f) or u.kind in ["cart","folk"]:return true
 var key=sector(u.p)
 for d in OFFSETS:
  if not observers.has(key+d):continue
  for z in observers[key+d]:
   if z.p.distance_squared_to(u.p)<26000:return true
 return false
func site_name(z):
 match z.kind:
  "nail":return PORT[z.i]+"之钉" if s.era<4 else PORT[z.i]+"传送门"
  "box":return "宝箱"
  "camp":return "小型魔物巢穴"
  "abyss":return "深渊传送门"
 return "古龙遗迹"

var stats=false
func smooth(u):
 if paused or tab>=0 or s.offer or s.won!="" or u.last_p.distance_squared_to(u.p)>800:return u.p
 return u.last_p.lerp(u.p,clampf((s.t-u.moved_at+rem)/u.motion_dt,0,1))
func map_draw():
 selected_ids.clear()
 for uid in group_ids:selected_ids[uid]=true
 shore.position=point(Vector2.ZERO)
 shore.scale=SIZE*zoom/land.get_size()
 shore.material.set_shader_parameter("magnification",zoom)
 ground_art()
 highways()
 draw_districts()
 draw_texture_rect(sight.texture(),Rect2(point(Vector2.ZERO),SIZE*zoom),false)
 ground_lens()
 field_art()
 var a=point(player.p)
 if a.distance_to(point(player.dest))>24 and not observing:
  var prev=a
  var trail=player.get("nav",PackedVector2Array())
  if player.get("nav_goal",Vector2.ZERO)!=player.dest:
   var dest=roads.valid(player.dest)
   if trail_target!=dest or trail_origin!=player.p:
    trail_target=dest
    trail_origin=player.p
    trail_cache=roads.route(player.p,dest)
   trail=trail_cache
  for waypoint in trail:
   var next=point(waypoint)
   trail_segment(prev,next,PAPER)
   prev=next
  var end=point(roads.valid(player.dest))
  trail_segment(prev,end,PAPER)
  ring(end,8,GOLD)
 for c in s.cities:
  if not known_city(c):continue
  var p=point(c.p).round()
  if not Rect2(-740,-690,2760,2100).has_point(p):continue
  var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
  if c.f==9:
   actor_icon(0,4,p,k)
   continue
  if zoom>=.49 and (c.f==s.who or c.get("visited",false)):
   for j in c.plots.size():
    var kind=occupant(c,j)
    if kind<0 or not sight.known(plot(c,j)):continue
    var b=point(plot(c,j)).round()
    if not Rect2(-90,0,1460,810).has_point(b):continue
    var title=towns.name(kind)
    var loss=c.get("damage",{}).get(j,0)
    if loss>0:
     bar(b.x-23,b.y-52*k,46,4,1-loss/180.0,RED)
     if loss>=180:title+=" · 受损"
    if kind==2:piece(2,b,k*1.16)
    else:tile(kind,b,k*.87)
    var hover=mouse.distance_to(b-Vector2(0,18*k))<23*k
    if zoom>=1.05 or hover or kind==5 and zoom>.78:tag(title,b+Vector2(0,12),JADE if kind==5 else PAPER,13)
    if hover and sight.known(plot(c,j)):mouse_tip=title+"  ·  "+towns.land_name(c.land[j],plot(c,j))+towns.bonus(kind,c.land[j])+"   ·   "+CAPS[c.idx]
   for w in c.works:
    if w.site<0 or not sight.known(plot(c,w.site)):continue
    var build=point(plot(c,w.site))
    ring(build,20*zoom,GOLD)
    tag(towns.name(w.kind)+(" · 待建" if w.hold else "施工中"),build-Vector2(0,28),GOLD,13)
  if c.idx<7:palace(c.idx,p,k)
  else:actor_icon(mini(c.f,7),0,p,k)
  if anchor_on(c):mark(p.x+(40.0 if c.idx<7 else 16.0)*k,p.y-(118.0 if c.idx<7 else 30.0)*k,Color("8fd8ff"),maxi(3,int(4*k)))
  if c.build[4]>0:piece(0,p+Vector2(0,6*k),k*(3.75 if c.idx<7 else 1.53))
  if zoom>.68 and (c.f==s.who or c.get("visited",false)):citizens(c)
  var py=p.y-(178 if c.idx<7 else 53)*k-12
  if c.idx<7 and p.y>122 and p.y<560 and py<78:py=p.y+24+12*k
  if zoom>.14 or c.idx<7 or c.idx==FREE_CITY or mouse.distance_to(p)<18:
   tag(("◆ " if c.idx<7 else "")+CAPS[c.idx]+"  "+str(c.pop)+"人"+((" · "+industry.title(c)) if zoom>=.85 and industry.title(c)!="" else (" · 市政府" if zoom>=1.04 else "")),Vector2(p.x,py),colour(c.f),15 if c.idx<7 else 14)
   if c.hp<c.maxhp:bar(p.x-32,py+13,64,4,c.hp/c.maxhp,RED)
  if city_hit(c,mouse):mouse_tip=CAPS[c.idx]+" · "+NAMES[c.f]+("   点击查看" if observing else "   靠近按 F 进入市政府")
 pillar_art()
 for z in s.spots:
  if not z.seen or (z.kind=="box" and not chest_visible(z)):continue
  if z.sealed or (z.done and (z.kind!="nail" or s.era<4)):continue
  var p=point(z.p)
  if not Rect2(-90,0,1460,810).has_point(p):continue
  var k=clampf(zoom,.64,2.8)
  if z.kind=="nail":
   ring(p,13*k+sin(time*3)*3,RED if s.era==4 else Color("b65cf9"))
   p.y+=sin(time*2)*4
  if z.kind in ["abyss","camp"]:continue
  if z.kind=="ruin":
   tile(10,p,k)
   if zoom>=.78:tag("古龙遗迹",p+Vector2(0,16),JADE)
  elif z.kind=="box":sprite91(11,p-Vector2(0,10*k),33*k)
  else:actor_icon({"box":1,"nail":2}[z.kind],4,p,k)
  if mouse.distance_to(p-Vector2(0,10))<32:mouse_tip=site_name(z)+" · 右键前往"
  if z.kind=="nail" and zoom>1:tag(site_name(z),p+Vector2(0,19),RED if s.era==4 else PAPER)
 for index in range(1,s.units.size()+1):
  var u=s.units[index%s.units.size()]
  if u.hp<=0:continue
  var p=point(smooth(u)).round()
  if not Rect2(-60,-5,1400,795).has_point(p) or not visible_unit(u):continue
  var hero=u.uid==player.uid
  if s.units.size()>290 and u.kind=="army" and u.mark<0 and u.shield<=0 and mouse.distance_squared_to(p)>1100:
   var scale=clampf(zoom,.78,2.6)*.85
   if u.walk:p.y-=absf(sin(time*10+u.uid))*3
   soldier(u.f,u.job,p,scale)
   if selected_ids.has(u.uid):box(p.x-11,p.y,22,2,JADE)
   if u.hp<u.maxhp:bar(p.x-10,p.y+2,20,3,u.hp/u.maxhp,colour(u.f))
   else:box(p.x-5,p.y+1,10,2,colour(u.f))
   continue
  if hero and u.f==5 and u.active>s.t+14.64:continue
  if u.kind=="den":
   if u.get("cave",false):sprite91(3,p-Vector2(0,23*zoom),76*zoom)
   elif u.abyss:
    if u.opened:abyss_art(p,zoom)
    else:
     sprite91(16,p-Vector2(0,33*zoom),80*zoom)
     ring(p-Vector2(0,49*zoom),16*zoom,Color("9475d7"))
   else:tile(11,p,clampf(zoom*.74,.52,2.1))
   bar(p.x-31,p.y+4,62,5,u.hp/u.maxhp,RED)
   tag(("棕熊山洞 " if u.get("cave",false) else (("深渊传送门 " if u.opened else "封闭的深渊门 ") if u.abyss else ("袭击型巢穴 " if u.raider else "留守型巢穴 ")))+str(ceili(u.hp)),p-Vector2(0,(82 if u.abyss else 39)*zoom+12),RED,14)
   if u.mark>=0:tag(ELE[u.mark],p-Vector2(0,48*zoom),colour(u.mark))
   continue
  if zoom<.48 and not hero and u.kind!="boss":
   draw_circle(p,3,colour(u.f))
   continue
  var k=clampf(zoom,.98,2.6)*(1.28 if hero or u.kind=="boss" else .85)
  var c=colour(u.f)
  draw_set_transform(p,0,Vector2(1,.42))
  draw_circle(Vector2.ZERO,k*(12.0 if hero or u.kind=="boss" else 10.0),Color("0d232578"))
  if hero or u.uid==selected or selected_ids.has(u.uid):ring(Vector2.ZERO,k*13,JADE if selected_ids.has(u.uid) else GOLD)
  draw_set_transform(Vector2.ZERO)
  if u.has("species"):
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*4
   frontier_unit(u,p,k)
   continue
  if u.kind=="settler":
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   if terrain(u.p)==1:actor_icon(6,4,p,k*1.45)
   else:piece(1,p,k*1.7)
   tag("拓城队 · 32人",p-Vector2(0,68*k),GOLD)
  elif u.kind=="ruler":
   draw_hero_sprite(u.f,p,k*1.42,u,true)
   mark(p.x,p.y-k*70,colour(u.f),7)
   tag(ELE[u.f]+"神",p-Vector2(0,70*k+18),colour(u.f),14)
  elif u.kind=="scholar":draw_enemy_sprite(10,p,42.0*k,u)
  elif u.kind=="spirit":
   draw_circle(p-Vector2(0,16*k),14*k,Color("48d8ff28"))
   draw_enemy_sprite(11,p,38.0*k,u,Color.WHITE,true)
  elif terrain(u.p)==1:
   if u.walk and not paused:p.y-=absf(sin(time*8+u.uid))*2.5
   actor_icon(6,4,p,k)
  elif hero:draw_hero_sprite(s.who,p,k,u,true)
  elif u.kind=="army":soldier(u.f,u.job,p,k,u)
  elif u.kind=="beast":
   if u.get("abyss",false):
    var aslot=[9,8,7][clampi(u.job,0,2)]
    draw_enemy_sprite(aslot,p,52.0*k,u,Color.WHITE,u.job==1)
   else:
    draw_enemy_sprite(4+clampi(u.job,0,2),p,44.0*k,u)
  elif u.kind=="folk":
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   local_sprite(16+4*(u.uid%2)+(int(s.t*8+u.uid)%4 if u.walk else 1),p,k*.91,u.dest.x<u.p.x)
  elif u.kind=="officer":soldier(u.f,7,p,k*1.12,u)
  elif u.kind=="boss":draw_boss_sprite(u,p,k)
  elif u.kind=="shade":draw_enemy_sprite(7,p,46.0*k,u)
  else:
   if u.walk and not paused:p.y-=absf(sin(time*10+u.uid))*3
   actor_icon({"cart":4,"envoy":5}.get(u.kind,4),4,p,k)
  if u.get("merchant",false) and u.f==s.who and zoom>=.66:tag("商人",p-Vector2(0,34*k),GOLD,13)
  if u.kind=="cart" and u.has("passengers"):tag("迁居  16 人",p-Vector2(0,34*k),GOLD,13)
  if u.kind=="beast" and u.element>=0:mark(p.x-15*k,p.y-30*k,colour(u.element),4)
  if u.shield>0:ring(p-Vector2(0,18*k),21*k,GOLD)
  if u.mark>=0:tag(ELE[u.mark],p+Vector2(16*k,-34*k),colour(u.mark),13)
  if u.ice>s.t:
   var mid=p-Vector2(0,20*k)
   var ice_points=PackedVector2Array()
   for i in 6:ice_points.append(mid+Vector2.from_angle(i*PI/3-PI/2)*Vector2(19,27)*k)
   draw_colored_polygon(ice_points,Color("70caff99"))
   ice_points.append(ice_points[0])
   draw_polyline(ice_points,Color("d9ffff"),maxf(1,k*1.3))
   draw_line(ice_points[5],ice_points[0],Color.WHITE,2)
   draw_line(ice_points[4],ice_points[1],Color("e0ffff99"),1)
  if u.blessing>s.t or u.haste>s.t or u.regen>s.t:mark(p.x-15*k,p.y-24*k,colour(5 if u.blessing>s.t else (0 if u.haste>s.t else 4)),6)
  if hero:
   mark(p.x,p.y-53*k+sin(time*3)*3,INK,9)
   mark(p.x,p.y-53*k+sin(time*3)*3,GOLD,6)
  elif u.kind=="officer":
   if (u.f==s.who or not fog) and zoom>=1.3 and (u.p.distance_to(player.p)>32 or u.wounds>0):tag(u.tag if u.wounds<=0 else "休养",p+Vector2(0,17),colour(u.f),13)
  elif u.kind=="boss":tag(GODS[u.job],p-Vector2(0,(70 if u.job==4 else 62)*k),RED)
  elif u.kind=="army":
   bar(p.x-12,p.y+4,24,4,u.hp/u.maxhp,c)
   if u.vision:mark(p.x,p.y-42*k,colour(u.element))
  if u.hp<u.maxhp:
   var bh=66 if (u.kind=="boss" and u.job==4) else (58 if u.kind=="boss" else (50 if hero else (48 if u.kind=="beast" else 40)))
   bar(p.x-18,p.y-bh*k,36,4,u.hp/u.maxhp,RED if enemy(u.f,s.who) else JADE)
  if mouse.distance_to(p-Vector2(0,9*k))<20:
   mouse_tip=NAMES[u.f]+" · "+(soldier_name(u) if u.kind=="army" else {"settler":"拓城队","ruler":"执政神","spirit":"水精灵","scholar":"学者","officer":u.tag,"beast":(["深渊斗士","深渊弓手","深渊投手"] if u.get("abyss",false) else ["丘丘人","丘丘人弓箭手","丘丘人投掷手"])[mini(u.job,2)],"boss":GODS[mini(u.job,4)],"envoy":"信使","cart":"迁居商队 · 16 人" if u.has("passengers") else "商队","hero":"旅者","folk":"难民","shade":"侵蚀者"}[u.kind])+"   生命 %d"%u.hp+("  "+battle.rank_name(u)+("·"+battle.elite_name(u.f) if u.get("elite",false) else "") if u.kind=="army" else "")+("   "+ELE[u.mark]+"附着 %ds"%ceili(u.aura_end-s.t) if u.mark>=0 else "")
 combat_art()

func minimap():
 panel(14,463,216,134)
 draw_texture_rect(land,MINI,false)
 draw_texture_rect(sight.texture(),MINI,false)
 draw_rect(MINI.grow(1),Color("cfa86077"),false,1.0)
 for c in s.cities:
  if not known_city(c):continue
  var p=MINI.position+c.p*MINI.size/SIZE
  draw_circle(p,4,INK)
  draw_circle(p,3,colour(c.f))
  if anchor_on(c):mark(p.x,p.y-6,Color("8fd8ff"),3)
 var target=quest_target()
 if target!=Vector2.ZERO:
  var pin=MINI.position+target*MINI.size/SIZE
  pin=Vector2(clampf(pin.x,MINI.position.x+3,MINI.end.x-3),clampf(pin.y,MINI.position.y+3,MINI.end.y-3))
  ring(pin,5.0+2.0*sin(time*4.0),GOLD)
 for z in s.spots:
  if z.kind in ["ruin","abyss"] and z.seen and not z.done:
   var pin=MINI.position+z.p*MINI.size/SIZE
   mark(pin.x,pin.y,JADE if z.kind=="ruin" else RED,3)
  if z.kind=="nail" and not z.sealed:
   var p=MINI.position+z.p*MINI.size/SIZE
   mark(p.x,p.y,Color("ef5cf7"),4)
 for u in s.units:
  if u.kind in ["hero","boss"]:
   var p=MINI.position+u.p*MINI.size/SIZE
   ring(p,6,RED if u.f==9 else Color.WHITE)
 var area=Rect2(MINI.position+world(Vector2(0,60))*MINI.size/SIZE,Vector2(1280,540)/zoom*MINI.size/SIZE)
 draw_rect(area.intersection(MINI),PAPER,false,1)

func lesson_text(value):
 if lesson_key!=s.lessons.front():
  lesson_key=s.lessons.front()
  lesson_time=time
 return written(value,time-lesson_time)
func resource_tip(j,rect):
 if not rect.has_point(mouse):return
 var rows=[]
 if j==0:
  var b=trade.ledger(s.who)
  rows=["税收 +%.1f    首都 +%.1f"%[b.tax,b.capital],"市场 +%.1f   商路日均 +%.1f"%[b.market,b.trade],"军饷 −%.1f    建筑 −%.1f"%[b.army+b.merc,b.buildings],"商人、学者与总督 −%.1f"%(b.merchants+b.scholars+b.governors),"每日固定结余 %+.1f"%b.net]
 else:
  var total=0.0
  for c in homes(s.who):
   var gain=harvest(c)-c.pop-army_rations(c)-trade.extras(c.f,c.idx) if j==1 else c.output[j-1]
   total+=gain
   rows.append("%s    %+.1f"%[CAPS[c.idx],gain])
  rows.push_front(("每日净粮（增长前）" if j==1 else "预计日产量")+"   %+.1f"%total)
 inspect_number(rect,"全国"+GOODS[j]+"   %.1f"%me.r[j],rows)
var track_open=true
var journal_fold=false
var minimap_fold=false
const TRACK_POS=Vector2(975,240)
func wrap_text(text,n):
 var out=[]
 var i=0
 while i<text.length():
  out.append(text.substr(i,n))
  i+=n
 return out
func built_count():return int(s.get("built",0))
func quest_state():
 var cs=homes(s.who)
 var built=built_count()
 var has_res=me.research>=0 or me.tech!=[0,0,0,0,0]
 var has_talent=not court.heroes.is_empty()
 var has_scholar=bool(s.get("taught_scholar",false)) or s.results>0
 var nests=int(s.get("nests",0))
 var diplo=int(s.get("diplo",0))
 var city_p=cs[0].p if not cs.is_empty() else s.cities[FREE_CITY].p
 var steps=[]
 steps.append({"title":"接管星渡城，建立国家" if s.who==7 else "进入己方城市，熟悉市政厅","detail":("前往星渡城，靠近市政厅按 F 和平接管（80 金 30 粮）" if s.who==7 else "你已统领三城，可先在市政府安排建设与科研"),"done":not cs.is_empty(),"target":city_p})
 steps.append({"title":"建造 2 座建筑","detail":"在市政府「城市建设」选择建筑，并在领土内选址（%d/2）"%mini(built,2),"done":built>=2,"target":city_p})
 steps.append({"title":"开启一项全国科研","detail":("在研 "+TECH[me.research]) if me.research>=0 else ("已完成科研" if has_res else "在市政府「科研与学者」选择一项技术"),"done":has_res,"target":city_p})
 steps.append({"title":"招募 1 名人才","detail":("已招募 %d 名，可在议政厅派任总督"%court.heroes.size()) if has_talent else "议政厅「人才列传」邀请一位人才（60 金）","done":has_talent,"target":city_p})
 var ruin_target=Vector2.ZERO
 if not s.expedition.is_empty():
  var near=null
  var nd=INF
  for z in s.expedition:
   var d=z.p.distance_squared_to(player.p)
   if z.seen and not z.done:d*=.25
   if d<nd:nd=d;near=z
  ruin_target=near.p
 steps.append({"title":"发现古龙遗迹并派学者","detail":("成果 %d · 每 20 篇得 1 份证据"%s.results) if has_scholar else "亲自走近古龙遗迹，再在市政府花 200 金派学者","done":has_scholar,"target":ruin_target if ruin_target!=Vector2.ZERO else city_p})
 var den_t=Vector2.ZERO
 var dd=INF
 for u in s.units:
  if u.kind=="den" and u.hp>0:
   var d2=u.p.distance_squared_to(player.p)*(.3 if u.get("seen",false) and not u.get("cave",false) else 1.0)
   if d2<dd:dd=d2;den_t=u.p
 steps.append({"title":"清剿 1 个巢穴","detail":"集结士兵后右键巢穴进攻，或点右侧「讨伐巢穴」","done":nests>=1,"target":den_t if den_t!=Vector2.ZERO else city_p})
 var dip_t=Vector2.ZERO
 for i in 7:
  if i!=s.who and not homes(i).is_empty():
   var p0=seat(i)
   if dip_t==Vector2.ZERO or p0.distance_squared_to(player.p)<dip_t.distance_squared_to(player.p):dip_t=p0
 steps.append({"title":"触发 1 次外交","detail":"左侧「外交」交好/赠礼/通商，或召开七国会议","done":diplo>=1,"target":dip_t if dip_t!=Vector2.ZERO else city_p})
 var nail_t=Vector2.ZERO
 var nd2=INF
 for z in s.spots:
  if z.kind=="nail" and not z.sealed:
   var d3=z.p.distance_squared_to(player.p)
   if not z.done:d3*=.5
   if d3<nd2:nd2=d3;nail_t=z.p
 steps.append({"title":"收集 2 份重启证据","detail":("证据 %d / 2 · 遗迹成果与天钉调查可获得"%s.evidence) if s.evidence<2 else "证据已集齐，终局可封印天钉","done":s.evidence>=2,"target":nail_t if nail_t!=Vector2.ZERO else city_p})
 return steps
func quest_step():
 var steps=quest_state()
 for i in steps.size():
  if not steps[i].done:return i
 return steps.size()
func quest_target():
 var steps=quest_state()
 for st in steps:
  if not st.done:return st.target
 return steps[-1].target if not steps.is_empty() else Vector2.ZERO
func tracker_panel():
 var steps=quest_state()
 var done=0
 for st in steps:
  if st.done:done+=1
 var tx=int(TRACK_POS.x)
 var ty=int(TRACK_POS.y)
 if not track_open:
  button("track_fold","主线 %d / %d  ▸"%[done,steps.size()],tx,ty,128,28,false,false,13)
  return
 panel(tx,ty,280,98)
 draw_rect(Rect2(tx+3,ty+10,3,78),Color("77e5c7cc"))
 txt("主线追踪",tx+16,ty+18,16,GOLD,0,true)
 txt("%d / %d"%[done,steps.size()],tx+226,ty+18,13,JADE,2)
 button("track_fold","—",tx+244,ty+5,24,22,false,false,14)
 bar(tx+16,ty+30,248,3,float(done)/maxi(1,steps.size()),JADE)
 var idx=quest_step()
 if idx>=steps.size():
  txt("前期目标已全部完成",tx+16,ty+48,15,PAPER)
  txt("直指天理终局：集齐证据并封印天钉",tx+16,ty+70,12,DIM)
  return
 var st=steps[idx]
 txt("%d. %s"%[idx+1,st.title],tx+16,ty+48,14,PAPER)
 var lines=wrap_text(st.detail,20)
 for li in mini(2,lines.size()):
  txt(lines[li],tx+16,ty+68+li*15,12,DIM)
func track_pointer():
 if tab>=0 or placing or s.offer or s.won!="" or not s.decisions.is_empty() or not s.dialogs.is_empty():return
 var target=quest_target()
 if target==Vector2.ZERO:return
 var p=point(target)
 var area=Rect2(310,240,640,350)
 if area.has_point(p):return
 var c0=area.get_center()
 var d=p-c0
 if d.length()<1:return
 d=d.normalized()
 var hw=area.size.x*.5
 var hh=area.size.y*.5
 var tx=hw/absf(d.x) if absf(d.x)>.0001 else INF
 var ty=hh/absf(d.y) if absf(d.y)>.0001 else INF
 var pos=c0+d*minf(tx,ty)
 var n=d.orthogonal()
 var tri=PackedVector2Array([pos+d*14,pos-d*9+n*7.5,pos-d*9-n*7.5])
 draw_colored_polygon(tri,Color("0a1d2acc"))
 draw_polyline(PackedVector2Array([tri[0],tri[1],tri[2],tri[0]]),GOLD,2.0,true)
 var dist=roundi(player.p.distance_to(target))
 var lp=pos-d*30
 lp.x=clampf(lp.x,390,870)
 lp.y=clampf(lp.y,262,574)
 tag("追踪目标  %d 步"%dist,lp,GOLD,13)

func aim_overlay():
 if not aiming:return
 var valid=world(mouse).distance_to(player.p)<=battle.RANGE[s.who]
 var c=colour(s.who) if valid else RED
 ring(point(player.p),zoom*battle.RANGE[s.who],Color(PAPER,.85))
 draw_circle(mouse,zoom*battle.RADIUS[s.who],Color(c,.25))
 ring(mouse,zoom*battle.RADIUS[s.who],c)
 tag("左键施放   /   右键取消" if valid else "超出射程",Vector2(640,597),c,16)

func skill_card(key,x,y,w,h,badge,sname,cd_left,tint):
 var r=Rect2(x,y,w,h)
 hot.append([r,key])
 var cur=move_toward(float(hover_t.get(key,0.0)),1.0 if r.has_point(mouse) else 0.0,0.16)
 hover_t[key]=cur
 var st=ui["anim_sb"]
 var ready=cd_left<=0.0
 st.bg_color=Color("0b222bd9").lerp(Color("143a44ee"),cur)
 st.border_color=(Color("cfa86070") if ready else Color("49666a70")).lerp(Color("ffe3a3"),cur)
 st.border_width_left=1
 st.border_width_right=1
 st.border_width_top=1
 st.border_width_bottom=1
 st.set_corner_radius_all(9)
 st.shadow_size=0
 draw_style_box(st,r)
 draw_rect(Rect2(x+9,y+6,w-18,3),Color(tint.r,tint.g,tint.b,0.78 if ready else 0.35))
 draw_style_box(ui["keycap"],Rect2(x+8,y+14,20,18))
 var bw=font.get_string_size(str(badge),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
 draw_string(font,Vector2(x+18-bw*.5,y+27.6),str(badge),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff1cf"))
 var s=str(sname)
 var fs=13
 var tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 if tw>w-12:fs=maxi(12,floori(fs*(w-12)/tw))
 tw=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 draw_string(font,Vector2(x+w*.5-tw*.5,y+h*.5+12),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("f4efe2") if ready else Color("b8c6c8"))
 if not ready:
  draw_style_box(ui["cd_mask"],Rect2(x+1,y+1,w-2,h-2))
  var t="%.1f"%cd_left
  var nw=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
  draw_string(font,Vector2(x+w*.5-nw*.5,y+h*.5+7),t,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff1cf"))

func hud():
 # ---- 顶部 48px 深海玻璃通栏 ----
 box(0,0,1280,48,Color(0.027,0.102,0.133,0.93))
 draw_line(Vector2(0,48.5),Vector2(1280,48.5),Color("cfa86066"),1.0)
 draw_line(Vector2(0,1.0),Vector2(1280,1.0),Color(1,1,1,0.05),1.0)
 draw_texture_rect(crest,Rect2(12,6,36,36),false)
 txt("第 %d 日"%(int(s.t/DAY)+1),56,17,15,PAPER)
 pill(ERA[s.era],56,35,GOLD if s.era<3 else RED,12,0)
 for j in 4:
  var x=146+j*94
  var rect=Rect2(x,9,90,30)
  var hov=rect.has_point(mouse)
  draw_style_box(ui["cap_h"] if hov else ui["cap"],rect)
  sigil(j,x+18,24,22)
  txt(str(int(me.r[j])),x+33,24,15,PAPER)
  if j==0:hot.append([rect,"finance"])
  resource_tip(j,rect)
 var tcap=Rect2(534,7,400,34)
 draw_style_box(ui["cap"],tcap)
 var tc_label="天理苏醒" if s.era<4 else "终局决战"
 txt(tc_label,548,18,13,RED if s.era>=3 else GOLD)
 txt("%d / %d 天"%[floori(s.t/DAY)+1,ceili(s.limit/DAY)],920,23,13,PAPER,2)
 bar(548,30,372,4,s.t/s.limit,RED if s.era>=3 else GOLD)
 inspect_number(tcap,"天理苏醒",["第 %d 日进入终局"%ceili(s.limit/DAY),"剩余时间  "+clockstr(s.limit-s.t),"正常速度每 30 秒为一日。"])
 button("pause","继续" if paused else "暂停",944,10,54,28,paused,false,13)
 for i in 4:button("speed"+str(i),["½×","1×","2×","4×"][i],1004+38*i,10,36,28,pace==i and not paused,false,13)
 button("save","存档",1162,10,50,28,false,false,13)
 button("sys","菜单",1218,10,50,28,false,false,13)
 if tab<0:news_panel()
 if observing:
  observe_hud()
  if tab<0:tactics_overlay()
  return
 # ---- 左侧旅途手册（玻璃卡片 + 青玉强调条） ----
 if journal_fold:
  button("jfold","手册 ▸",15,78,86,28,false,false,13)
 else:
  panel(15,78,280,107)
  draw_rect(Rect2(18,88,3,87),Color("69ebc6cc"))
  var topic=wild.TIPS[s.lessons.front()]
  txt("旅途手册",34,100,16,GOLD,0,true)
  txt("%d 条见闻"%s.lessons.size(),248,100,13,JADE,2)
  button("jfold","—",264,84,24,22,false,false,13)
  inspect_number(Rect2(24,83,258,51),"旅途进展",["重启证据 %d 份"%s.evidence,"文明联合 %d 国"%s.n.slice(0,7).filter(func(a):return a.ally).size()])
  txt(lesson_text(topic[0]),34,129,15)
  button("journal","回看教程",32,149,104,27,false,false,13)
  button("guide","主线指引",144,149,120,27,false,false,13)
 tracker_panel()
 if minimap_fold:
  button("mfold","小地图 ▸",14,592,96,28,false,false,13)
 else:
  minimap()
  button("mfold","—",204,467,22,20,false,false,13)
 if stats:tag("%d FPS   /   %d 单位   /   %d 居民"%[Engine.get_frames_per_second(),s.units.size(),s.cities.reduce(func(v,c):return v+c.people.size(),0)],Vector2(155,160),PAPER,13)
 if tab<0:
  if s.era==4 and s.route!=2:
   var bosses=s.units.filter(func(v):return v.kind=="boss")
   if not bosses.is_empty():
    var target=closest(player.p,bosses)
    draw_style_box(ui["glass"],Rect2(356,60,500,56))
    draw_rect(Rect2(359,70,3,36),Color("ff927dcc"))
    txt(GODS[target.job]+("执政" if target.job<4 else " · 最终决战")+"   %d / %d"%[target.hp,target.maxhp],372,80,15,PAPER)
    bar(668,74,172,5,target.hp/target.maxhp,RED)
    txt("已封印天钉 %d/3"%mini(3,int(s.get("seals",0))),842,88,12,JADE,2)
    var marks=[]
    for gi in 5:
     if bosses.any(func(v):return v.job==gi):marks.append(GODS[gi]+["·科研施工-35%","·移速-12%","·天理回血","·回复-60%",""][gi])
    txt("光环  "+("   ".join(marks) if not marks.is_empty() else "无"),372,101,12,GOLD)
    inspect_number(Rect2(356,60,500,56),"执政光环与击杀优先级",["时间：科研与施工速度 −35%","空间：我方单位移速 −12%","生：天理军每秒回复 4 生命（优先击杀）","死：我方自然回复 −60%"])
    hot.append([Rect2(356,60,500,56),"newsbackground"])
  tactics_overlay()
  for bi in 5:
   button(["soil","hunt","tab3","overview","track"][bi],["地块属性 T","讨伐巢穴","世界纪事 L","列国全图 M","定位自己"][bi],1152,400+38*bi,112,32,bi==0 and soil_view,false,13)
  var near=interactions()
  if near.size()>0 and not aiming:button("use","F    "+(near[0][0] if near.size()==1 else "选择交互对象   × "+str(near.size())),512,544,256,34,false,true,14)
  convoy_bar()
  if order>=0:tag("左键选择"+ORDERS[order]+"地点    ·    Esc 取消",Vector2(640,109),GOLD,16)
 # ---- 底部居中悬浮中控台（三组圆角玻璃卡片，总宽 1040px，距底 10px） ----
 var f=s.who
 var active=player.active>s.t
 # 1) 角色 + E/Q 技能卡
 card(120,624,430,86,"glass")
 draw_rect(Rect2(123,634,3,66),Color(colour(f).r,colour(f).g,colour(f).b,0.82))
 draw_hero_bust(f,Vector2(158,667),31)
 txt("降临者" if f==7 else NAMES[f]+" · "+ELE[f]+"神",198,641,14,colour(f))
 txt("%d/%d"%[player.hp,player.maxhp],374,641,12,PAPER,2)
 bar(196,651,178,8,player.hp/player.maxhp,JADE)
 if player.shield>0:
  bar(196,651,178,3,clampf(player.shield/float(max(player.maxhp,1)),0,1),Color("bfe9ff"))
  txt("护盾 %d"%player.shield,374,685,12,Color("bfe9ff"),2)
 bar(196,662,178,4,player.stamina/100.0,GOLD)
 txt("C 切换观察视角",196,685,12,DIM)
 inspect_number(Rect2(134,630,244,72),"角色属性",["生命 %d / %d"%[player.hp,player.maxhp],"护盾 %d    防御 %d"%[player.shield,wild.defense(player)],"元素精通 %d"%battle.mastery(player)])
 skill_card("castE",386,636,64,62,"E",battle.SK_E[f],maxf(0.0,player.ec-s.t),colour(f))
 var q_name=("连斩" if f==2 else "返回") if active else battle.SK_Q[f]
 skill_card("castQ",456,636,64,62,"Q",q_name,(0.0 if active else maxf(0.0,player.qc-s.t)),colour(f))
 inspect_number(Rect2(386,636,64,62),battle.SK_E[f],[battle.NOTES[f][0],"冷却时间 %d 秒"%battle.E_CD[f]])
 inspect_number(Rect2(456,636,64,62),battle.SK_Q[f],[battle.NOTES[f][1],"冷却时间 %d 秒"%battle.Q_CD[f]])
 # 2) 物品栏卡
 card(558,624,336,86,"glass")
 draw_rect(Rect2(561,634,3,66),Color("ffce78aa"))
 txt("物品栏",574,641,13,GOLD,0,true)
 var crect=Rect2(720,629,88,24)
 button("crystal","结晶 %d"%s.crystals,720,629,88,24,false,false,12)
 inspect_number(crect,"元素结晶",["点击打开结晶工坊：觉醒、元素箭、西风淬炼、天理抗性。","来自宝箱、巢穴与耕地机。工业满级后也可冶炼获得。"])
 button("bag","装备 I",814,629,68,24,false,false,12)
 var bstep=62 if BASICS.size()<=5 else 51
 var bw=54 if BASICS.size()<=5 else 44
 for i in BASICS.size():
  var j=BASICS[i]
  var x=574+i*bstep
  var rect=Rect2(x,660,bw,42)
  draw_style_box(ui["slot"],rect)
  tile(16+j,Vector2(x+19,692),.66)
  txt(s.bag[j],x+bw-7,682,12,PAPER,2)
  hot.append([rect,"bag"])
  inspect_number(rect,ITEMS[j]+"  ×"+str(s.bag[j]),[INFO[j],"点击打开装备栏"])
 # 3) 编队卡
 card(902,624,258,86,"glass")
 draw_rect(Rect2(905,634,3,66),Color("77e5c7aa"))
 txt("编队 %d/%d"%[roster_army().size(),FOLLOW_LIMIT],916,641,13,GOLD)
 inspect_number(Rect2(912,626,72,24),"随从编队",["靠近士兵按 F，或框选后点入队。","全选仅选中编队内的随从。"])
 button("formation_cycle",["均衡","方阵","散兵"][int(s.get("formation",0))],984,629,44,24,int(s.get("formation",0))==1,false,12)
 inspect_number(Rect2(984,629,44,24),"编队阵型",["均衡阵：圆周站位。","护卫方阵：近战前压 38px（防御+12%），弓兵后置 72px。","散兵抗爆阵：间距 78px，AOE 减伤 15%。"])
 button("observe","观察C",1032,629,56,24,false,false,12)
 button("gear_roster","装备",1092,629,56,24,false,false,12)
 var has_member=group_army().any(func(z):return z.member)
 for j in 3:
  var bx=[914,962,1010][j]
  if j==1 and not has_member:button("formation1","跟随",bx,660,44,36,false,false,12,true)
  else:button("formation"+str(j),["全选","跟随","驻守"][j],bx,660,44,36,false,false,12)
 button("muster","回归编制",1058,660,90,36,false,false,13)
func heading(t):
 panel(302,82,676,486)
 paper_mode=false
 draw_style_box(ui["header"],Rect2(324,94,632,50))
 sigil(11,352,119,28)
 txt(t,374,119,22,Color("fff1cf"),0,true)
 button("close","×",904,102,38,34,false,false,21)
 paper_mode=true
func header_btn(key,label,x,w,on=false,prime=false,sz=14):
 var was=paper_mode
 paper_mode=false
 button(key,label,x,102,w,34,on,prime,sz)
 paper_mode=was
func city_view():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   "+("兵营" if sub==1 else "市政府"))
 if sub!=1 or observing or hall==city:header_btn("municipal","市政首页",760,136)
 else:header_btn("orders","军令与雇佣",756,140)
 city_metrics(c,327,150,626)
 if c.f!=s.who and sub==2:
  card(328,224,622,250,"paper_card")
  txt("资助当地平民成为独立学者，前往非敌对国遗迹。",344,258,16,JADE)
  scholar_controls(c)
  return
 if sub==1:
  if c.f!=s.who:
   card(356,286,568,176,"paper_card")
   txt("外地旅人可雇佣士兵随行，占用当地驻军名额，不扣人口。",640,336,16,DIM,1)
   button("orders","军令与雇佣",534,386,212,44,false,true)
   return
  txt("驻军名额  %d / %d"%[slots_used(c),beds(c)],332,238,15,GOLD)
  inspect_number(Rect2(328,217,259,39),"驻军名额",["包括在训人员，每座兵营增加 5 个名额。","现有元素结晶 %d"%s.crystals])
  txt("征募消耗人口，费用在入队时预扣。",946,238,13,DIM,2)
 else:
  for j in 3:button("sub"+str([0,2,3][j]),["城市建设","科研与学者","人口税收"][j],328+j*211,216,200,34,sub==[0,2,3][j])
 if sub<2:
  for j in (KINDS.size() if sub==0 else TROOP.size()):
   var k=KINDS[j] if sub==0 else 10+j
   var x=328+j%2*318
   var y=260+floori(j/2.0)*46
   var cost=expense(k)
   var r=Rect2(x,y,304,41)
   hot.append([r,"job"+str(k)])
   var title=BUILD[k] if sub==0 else TROOP[j]
   var why=""
   if sub==0:
    why=site_block(c,k)
    if k==4 and why=="":
     var cc=expense(k)
     for gi in 4:
      if me.r[gi]<cc[gi]:why=GOODS[gi]+"不足"
   elif c.build[5]<1:why="需要先建兵营"
   elif slots_used(c)>=beds(c):why="驻军名额已满"
   var blocked=why!=""
   card(x,y,304,41,"paper_soft" if blocked else ("item_hover" if r.has_point(mouse) else "item"))
   if sub==0:tile(k,Vector2(x+25,y+37),.58)
   else:soldier(c.f,j,Vector2(x+25,y+37),.88)
   txt(title,x+52,y+21,15,DIM if blocked else JADE)
   txt(("%d / 3" if k<3 else "Lv.%d")%c.build[k] if sub==0 else ["近战","远程"][j],x+138,y+21,13,DIM)
   sigil(2 if sub==0 else 3,x+232,y+20,22)
   txt(cost[2] if sub==0 else cost[3],x+288,y+21,15,RED if blocked else GOLD,2)
   if r.has_point(mouse):
    var price=industry.price(k,c.build[k]+pending(c,k)+1 if sub==0 else 1)
    var rows=["%d 金  %d 粮  %d 木  %d 矿"%cost]
    if sub==0:
     rows.append(IMPACT[k]+"    需 %.0f 生产力"%price)
     rows.append("升级城墙" if k==4 else "点击后在领土内选择地块。")
    else:rows.append("征用 1 人，每天维护 3 金、3 粮。")
    rows.append("独立完成约 %d 秒"%ceili(price/maxf(.01,industry.rate(c,k))))
    if blocked:rows.push_front(why)
    inspect_number(r,title,rows)
  if sub==1:
   var payroll=trade.ledger(c.f)
   for j in 3:
    var x=328+j*211
    card(x,332,200,98,"paper_card")
    sigil([13,0,1][j],x+34,381,34)
    txt(["全国现役","日军饷","日军粮"][j],x+64,364,13,DIM)
    txt([troops(c.f).size(),payroll.army+payroll.merc,troops(c.f).size()*3][j],x+64,398,20,JADE)
   inspect_number(Rect2(328,332,622,98),"全国士兵维护",["正规军每日 3 金，雇佣兵每日 6 金。","每名士兵每日消耗 3 粮。"])
   txt("训练与建造可同时进行，悬停兵种查看预计用时。",330,468,14,DIM)
  else:
   var r=Rect2(646,398,304,41)
   card(646,398,304,41,"paper_soft")
   txt("可用地块   %d / %d"%[industry.limit(c)-industry.used(c),industry.limit(c)],660,419,14,DIM)
   inspect_number(r,"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
   txt("选择建筑后，在地图上选址。",330,469,14,DIM)
   button("v:focus","城市发展  ·  "+industry.MODES[c.focus]+"  ›",719,450,231,38,false,true)
  button("worklist","施工 %d/%d   ·   队列 %d 项  ›"%[work_used(c),capacity(c),c.works.size()],328,507,288,37,false,false,15)
  if sub!=1:
   card(632,507,158,37,"paper_soft")
   sigil(2,652,525,22)
   txt("木材  %d"%me.r[2],670,525,15,GOLD)
   resource_tip(2,Rect2(632,507,158,37))
   button("delegate","委托 · "+court.PLAN[c.plan],803,507,147,37,c.plan>0,false,14)
 elif sub==2:
  card(328,258,622,102,"paper_soft")
  for j in 5:
   button("tech"+str(j),TECH[j]+" "+str(me.tech[j])+"/3",336+122*j,268,114,38,me.research==j,false,14)
   inspect_number(Rect2(336+122*j,264,114,68),TECH[j],["完成全部研究" if me.tech[j]>=3 else "基础耗时 %d 秒"%(120+60*me.tech[j]),"全国城市共同推进研究。"])
   txt(str(research_cost(s.who,j))+" 金" if me.tech[j]<3 else "已完成",393+j*122,320,13,GOLD,1)
  txt("选择一项技术开始全国研究。" if me.research<0 else "在研   "+TECH[me.research]+"    剩余进度  %d"%ceili(me.clock),338,346,15,JADE)
  scholar_controls(c)
 else:
  for j in 3:
   var y=258+j*44
   card(328,y,622,38,"item")
   txt(GOODS[j+1]+"  在岗 %d/%d"%[c.live[j],c.workers[j]],342,y+19,15)
   button("less"+str(j),"−",478,y+3,42,32)
   button("more"+str(j),"+",526,y+3,42,32)
   bar(592,y+15,342,8,float(c.live[j])/maxi(1,c.workers[j]),JADE)
  card(328,392,622,42,"paper_soft")
  txt("待业  %d 人"%idle(c),342,413,15,DIM)
  txt("分配优先",712,413,14,DIM)
  button("prior",["自动平衡","粮食","木材","矿石"][c.prior]+"   ›",786,396,154,34)
  tax_row(444)
  card(328,492,622,52,"paper_card")
  txt("人口增长  %.1f / %.1f"%[c.birth,threshold(c.pop)],342,510,15,JADE)
  txt("上日新增 %d 人"%c.newborn,936,510,14,DIM,2)
  bar(342,530,594,6,c.birth/threshold(c.pop),JADE)
  inspect_number(Rect2(328,492,622,52),"人口增长",["增长系数 %d%%"%(growth_rate(c)*100),"上日增长用粮 %.1f"%c.invested,"上日净粮 %+.1f"%(c.output[0]-c.invested),"每日最多新增 3 人。"])

func tax_row(y):
 for j in 3:
  button("tax"+str(j),TAX[j],329+j*210,y,199,38,me.tax==j)
  inspect_number(Rect2(329+j*210,y,199,38),TAX[j]+"  ·  全国生效",["每人每日 %.1f 金"%trade.TAX[j],["每天满意度 +2","满意度不变","每天满意度 −3"][j]])
func diplomacy():
 var i=nation
 var a=s.n[i]
 heading("七国外交   /   文明联合")
 for j in 7:button("v:partner:"+str(j),NAMES[j],329+j*90,152,82,32,i==j)
 for j in 7:draw_circle(Vector2(329+j*90+12,168),3.0,colour(j))
 var own=i==s.who
 var state="中立"
 if own:state="本国"
 elif homes(i).is_empty():state="已覆灭"
 elif a.ally:state="已联合"
 elif war(i,s.who):state="交战中"
 elif s.cooldown.get(pair(i,s.who),0)>s.t:state="停战 · %d 天"%ceili((s.cooldown[pair(i,s.who)]-s.t)/DAY)
 elif friend(i,s.who):state="同盟 · %d 天"%ceili((s.pacts.get(pair(i,s.who),s.t)-s.t)/DAY)
 elif a.trade:state="通商"
 draw_style_box(ui["paper_card"],Rect2(330,190,619,50))
 txt(NAMES[i],346,214,18,RED if war(i,s.who) else colour(i))
 var nw=font.get_string_size(NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
 var stc=RED if war(i,s.who) else (JADE if (a.ally or friend(i,s.who) or a.trade) else DIM)
 pill(state,346+nw+10,213,stc,12,0)
 txt("好感 %+d   威胁 %d"%[affinity(i),s.threat],933,210,13,GOLD,2)
 bar(648,230,285,4,clampf((affinity(i)+100)/200.0,0,1),JADE if affinity(i)>=0 else RED)
 txt(TRAIT[i],332,256,13,DIM)
 for j in 3:button("v:diptab:"+str(j),["邦交与情报","通商与商队","战争与同盟"][j],330+j*170,272,160,32,sub==j,false,14)
 if own or homes(i).is_empty():
  txt("请选择仍然独立的其他国家。" if own else "该国已覆灭，无法进行外交。",640,360,17,DIM,1)
  return
 if sub==0:
  var cool=ceili(maxf(0,s.n[i].get("amity_cd",0)-s.t)/DAY)
  button("v:amity","派使交好  ·  20 金",330,310,142,36)
  button("v:gift","赠礼  ·  25 金",478,310,128,36)
  button("v:warn","递送示警",612,310,142,36)
  button("v:trade_pact","申请通商",760,310,187,36)
  button("v:ally","邀请联合（文明联合）",330,350,240,34,false,affinity(i)>=30 and not s.n[i].ally)
  button("v:treaty","邀请军事同盟",578,350,196,34,false,affinity(i)>=30 and not friend(i,s.who))
  inspect_number(Rect2(330,310,142,36),"派使交好 · 20 金",["抵达后好感 +10（该项上限 20，10 天一次）。",("冷却中：%d 天后可再派"%cool) if cool>0 else "当前可派遣。"])
  inspect_number(Rect2(478,310,128,36),"赠礼 · 25 金",["抵达后好感 +10，可突破 20 上限。"])
  inspect_number(Rect2(612,310,142,36),"递送示警",["使团抵达后按证据提升好感（+6~+12，上限 25）。","与交好、赠礼互不占用冷却。"])
  inspect_number(Rect2(760,310,187,36),"申请通商",["好感 ≥ 10 时对方才会同意通商。"])
  inspect_number(Rect2(330,350,240,34),"邀请联合 · 文明联合",["好感 ≥ 30 时加入文明联合，与盟友共同进退。"])
  inspect_number(Rect2(578,350,196,34),"邀请军事同盟",["好感 ≥ 30 签订 30 天军事同盟，双方共享补给。"])
  txt("交好：+10 上限20且10天一次；赠礼：+10可破上限；联合/军事同盟需好感≥30。"+(("  交好冷却 %d 天"%cool) if cool>0 else ""),332,396,12,DIM)
  txt("秘密离间   /   选择与"+NAMES[i]+"疏远的一方",332,414,14,GOLD)
  var pos=0
  for j in 8:
   if j==i or (j!=s.who and homes(j).is_empty()):continue
   button("v:other:"+str(j),NAMES[j],330+pos*86,428,82,28,j==partner_id,false,13)
   pos+=1
  txt("两国好感 %+d    秘密行动 35 金：使者抵达后两国好感 −15"%bond(i,partner_id),332,478,13,PAPER)
  button("v:plot","秘密行动  ·  35 金",744,462,204,32)
  var travelling=[]
  for u in s.units:
   if u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back:travelling.append(u.mission)
  txt("在途使者   "+("、".join(travelling.slice(0,6)) if travelling.size() else "无"),332,496,13,JADE)
 elif sub==1:
  txt("通商状态："+("已通商，可派遣贸易货车" if s.n[i].trade else "未通商（好感≥10 可申请）"),332,318,15,PAPER)
  txt("申请通商需使者抵达；好感不足 10 会被拒绝。",332,342,13,DIM)
  for g in range(1,4):
   button("v:cart:"+str(g),"出售 20 "+GOODS[g]+"   +%d 金"%price(i,g),330+(g-1)*209,374,201,38)
  txt("委托货车单次往返，不占商人名额；货款返程后入账，遭截击将丢失财物。",332,430,13,DIM)
  txt("商队送达可提升对方好感（每次 +8，上限 20）。",332,454,13,DIM)
  txt("在途使者   "+("、".join(s.units.filter(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back).map(func(u):return u.mission).slice(0,6)) if s.units.any(func(u):return u.hp>0 and u.f==s.who and u.kind=="envoy" and u.target==i and not u.back) else "无"),332,492,13,JADE)
 elif sub==2:
  var fighting=war(i,s.who)
  if decision!="":
   txt("投降将立即赔付 %d 金，保留领土并停战 30 天。"%maxi(0,floori(me.r[0]*.25)) if decision=="投降" else "向"+NAMES[i]+"宣战后立即进入战争，国际威胁增加 6。",640,360,16,GOLD,1)
   button("v:undo","取消",392,400,232,44)
   button("v:confirm","确认"+decision,651,400,232,44,false,true)
  elif fighting:
   txt("交战中：议和需使者安全抵达（停战 20 天）；投降立即生效。",334,322,15,PAPER)
   button("v:peace","派遣议和使者",330,368,304,45,false,true)
   button("v:yield","投降",643,368,304,45)
  else:
   txt("当前关系："+state,334,318,14,PAPER)
   button("v:ally","邀请联合",330,340,190,36,false,affinity(i)>=30 and not s.n[i].ally)
   button("v:treaty","邀请军事同盟",530,340,200,36,false,affinity(i)>=30 and not friend(i,s.who))
   button("v:war","宣战",740,340,180,36)
   button("v:aid","请求盟军驰援",330,386,240,34,false,false,13)
   button("v:intel","情报共享 · 联合通商",580,386,240,34,false,false,13)
   inspect_number(Rect2(330,386,240,34),"请求盟军驰援",["需同盟/文明联合且好感≥40，冷却 12 天。","派出 4 名精锐盟军协战 4 天。"])
   inspect_number(Rect2(580,386,240,34),"情报共享 · 联合通商",["需同盟/联合且好感≥25。","揭示其全境视野与遗迹巢穴，跨国商路收益 +15%。"])
   txt("好感 %+d    国际威胁 %d    好感≥30 可联合/结盟；好感≥40 可请盟军驰援。"%[affinity(i),s.threat],332,442,12,DIM)
   txt("情报共享后：揭示该国全境视野与遗迹巢穴，跨国商路 +15%。",332,462,12,DIM)
 box(329,506,620,1,RIM)
 txt("至少三国存续即可开会，友方或好感达 15 的非交战国赞成。",329,528,13,DIM)
 button("vote","召开会议" if s.t>=s.meeting else clockstr(s.meeting-s.t),786,514,161,36,false,true)

func soldier_name(u):
 return "雇佣兵" if u.get("mercenary",false) else TROOP[u.job]

func army_view():
 heading("军令   /   "+NAMES[s.who])
 var team=troops(s.who)
 var source=s.cities[city]
 header_btn("hire","随行雇佣 %d 金 · %d/%d"%[MERC_PRICE,slots_used(source),beds(source)],646,250,false,false,13)
 var u=unit_by_id()
 if team.size()>0:
  if u==null:u=team[0]
  card(328,156,622,148,"paper_card")
  draw_style_box(ui["slot"],Rect2(342,170,104,120))
  soldier(u.f,u.job,Vector2(394,274),2.15)
  txt((u.tag+"  " if u.vision else "")+soldier_name(u)+"   #"+str(u.uid),464,184,18,JADE,0,true)
  pill(ORDERS[u.order],936,184,GOLD,12,2)
  txt("生命 %d/%d     士气 %d     补给 %d     Lv.%d"%[u.hp,u.maxhp,u.morale,u.food,u.get("level",1)],464,222,15)
  inspect_number(Rect2(464,204,476,36),soldier_name(u),["攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"经验 %d"%u.xp])
  pill(("神之眼 · "+ELE[u.element]) if u.vision else "觉醒率 %.1f%%"%(u.chance*100),464,264,colour(u.element) if u.vision else GOLD,12,0)
  var rtxt="军衔："+battle.rank_name(u)
  if u.get("elite",false):rtxt+="  ·  "+battle.elite_name(u.f)+"（"+battle.elite_desc(u.f)+"）"
  elif int(u.get("level",1))<5:rtxt+="  ·  Lv.5 解锁 "+battle.elite_name(u.f)
  txt(rtxt,464,296,13,JADE)
  for j in 3:button("army"+str(j),["上一队","下一队","定位"][j],635+j*103,250,95,34)
  for j in 7:
   if j==1 and not u.member:
    card(330+j*89,318,82,42,"paper_soft")
    txt("未入队",371+j*89,339,13,DIM,1)
   else:button("order"+str(j),ORDERS[j],330+j*89,318,82,42,u.order==j)
  txt("贴近士兵按 F 加入编队。左键点选或框选，右键行军、驻防或攻击。",330,388,14,DIM)
  button("rally","编队跟随",330,422,195,42,false,true)
  button("return","全军撤回",538,422,195,42)
  button("deploy","全军集结",746,422,195,42)
  card(328,486,622,56,"paper_soft")
  txt("回归编制会自动分配各城驻防。",342,514,15,GOLD)
  button("muster","回归编制",739,494,202,40)
 else:
  card(360,248,560,150,"paper_card")
  txt("暂无直属部队",640,296,24,GOLD,1,true)
  txt("可使用右上角按钮雇佣士兵，或进入己方兵营征召士兵。",640,348,15,DIM,1)
func unit_by_id():
 for u in troops(s.who):
  if u.uid==selected:return u
 return null

func history():
 heading("世界纪事" if s.won=="" else "结局   /   "+s.won)
 var people=0
 for c in s.cities:
  if c.f<8:people+=c.pop
 card(328,154,622,38,"paper_soft")
 txt("人口 %d    损失 %d    战争 %d    迁入 %d    收入 %d 金"%[people,s.loss,s.fights,s.refuge,s.profit],342,173,15,JADE)
 for i in 8:
  var j=i+page*8
  if j>=s.logbook.size():break
  card(328,200+i*35,622,31,"item" if i%2==0 else "paper_soft")
  txt(s.logbook[j],340,216+i*35,14,PAPER)
 button("newer","较新",330,499,99)
 button("older","较早",439,499,99)
 txt("第 %d 页"%(page+1),571,516,15,DIM)
 if s.won!="":
  button("ending_back","返回结算",640,493,160,40,false,true,14)
  button("menu","返回标题",808,493,140,40,false,false,14)
func help():
 heading("冒险手册")
 header_btn("elements","元素反应表",764,132)
 header_btn("town_help","拓城手册",620,134)
 var rows=[
 ["移动","WASD 移动，长按 Shift 疾跑（消耗体力），短按 Shift 冲刺闪避（25 体力，1.8 秒冷却，0.35 秒无敌）。右键自动绕山，海上自动换船。"],
 ["镜头","C 切换观察与操纵。右键拖动，选址时 WASD 移动视角。"],
 ["时间","P 暂停，1 至 4 调速。F5 保存，F9 读取。界面内暂停，议政厅除外。"],
 ["交互","框选士兵后点入队，最多随行 8 队。回城会返回原驻地。"],
 ["战斗","空格朝鼠标普攻。Q 选点时左键确认，右键取消，滚轮拉远。"],
 ["E 技",battle.SK_E[s.who]+"   "+battle.NOTES[s.who][0]+"   /   %d 秒"%battle.E_CD[s.who]],
 ["Q 技",battle.SK_Q[s.who]+"   "+battle.NOTES[s.who][1]+"   /   %d 秒"%battle.Q_CD[s.who]],
 ["被动",battle.NOTES[s.who][2]],
 ["研究","亲自发现古龙遗迹后，在市政府花 200 金派一名平民研习。"],
 ["终局","持两份证据和 18 矿，清除守卫后按 F 封印天钉。击败执政与天理。"]]
 for j in rows.size():
  var y=156+39*j
  card(328,y,622,35,"item" if j%2==0 else "paper_soft")
  pill(rows[j][0],338,y+17,GOLD,12,0)
  txt(rows[j][1],404,y+17,14,PAPER)
func system_menu():
 heading("纪元设置")
 card(340,166,600,72,"paper_card")
 txt("存档与进度",356,188,12,GOLD)
 button("save","保存进度 F5",356,198,176,34,false,false,14)
 button("load","读取存档 F9",540,198,184,34,false,false,14)
 button("slots","存档管理",732,198,192,34,false,false,14)
 card(340,246,600,72,"paper_card")
 txt("画面显示",356,268,12,GOLD)
 button("fullscreen","全屏 " + ("开" if cfg_fullscreen else "关"),356,278,170,34,cfg_fullscreen,false,14)
 button("res","分辨率 %d×%d"%[RESOLUTIONS[cfg_res].x,RESOLUTIONS[cfg_res].y],534,278,200,34,false,false,14)
 button("fog","敌军迷雾 " + ("开" if fog else "关"),742,278,180,34,fog,false,14)
 card(340,326,600,72,"paper_card")
 txt("音频设置",356,348,12,GOLD)
 button("sound","音乐 " + ("开" if sound else "关"),356,358,150,34,sound,false,14)
 button("musicvol","音乐音量 %d%%"%roundi(cfg_music*100),514,358,190,34,false,false,14)
 button("sfxvol","音效音量 %d%%"%roundi(cfg_sfx*100),712,358,210,34,false,false,14)
 card(340,406,600,56,"paper_card")
 button("menu","返回标题",356,418,260,34,false,false,14)
 button("exit","退出游戏",646,418,260,34,false,false,14)
 var cue="同一乐区覆盖画面 50%% 并停留 %d 秒后播放，短暂离开可续播"%roundi(music.DELAY)
 if not sound:cue="音乐已关闭"
 elif music.current in range(7):
  var deck=music.decks[music.current]
  cue="正在播放   /   "+NAMES[music.current]+"     "+clockstr(deck.get_playback_position())+"   /   "+clockstr(deck.stream.get_length())
 elif music.candidate>=0:cue=NAMES[music.candidate]+"    ·    %d 秒后播放"%ceili(maxf(0,music.DELAY-music.elapsed))
 txt(cue,640,484,13,JADE,1)
 txt("F11 / Alt+Enter 切换全屏 · 离开前请手动存档 · 读档将替换当前进度",640,500,12,DIM,1)
 button("close","返回战局",493,514,294,36,false,true,15)
func slot_label(i):return "自动存档" if i>=SLOT_COUNT else "槽位 %d"%(i+1)
func meta_era(era):return ERA[clampi(int(era),0,ERA.size()-1)]
func slots_view():
 heading("读取存档" if screen=="title" else "存档管理")
 if screen=="title":
  button("slots_back","返回标题",816,150,132,34,false,false,14)
 else:
  button("slot_mode_save","保存进度",329,150,150,34,slot_action==0,false,14)
  button("slot_mode_load","读取进度",487,150,150,34,slot_action==1,false,14)
  button("slots_back","返回设置",816,150,132,34,false,false,14)
 if slot_pending>=0:
  var pm=slot_pending
  var legacy_pending=pm>SLOT_COUNT
  var pm_path=slot_pending_path if legacy_pending else slot_file(pm)
  var pm_name="旧版存档" if legacy_pending else slot_label(pm)
  var pm_meta=read_save_meta(pm_path)
  hot.clear()
  paper_mode=false
  box(0,0,1280,720,Color(0.015,0.045,0.065,0.58))
  draw_style_box(ui["glass"],Rect2(346,242,588,214))
  draw_rect(Rect2(349,254,3,190),Color("cfa860aa"))
  txt(("覆盖 %s？"%pm_name) if slot_pending_action=="save" else ("读取 %s？"%pm_name),640,286,21,GOLD,1,true)
  draw_line(Vector2(392,306),Vector2(888,306),Color("cfa86066"),1.0)
  if slot_pending_action=="save":
   txt("该槽位已有第 %d 日进度，将被当前进度覆盖。"%int(pm_meta.get("day",0)),640,342,14,PAPER,1)
  else:
   txt(("将读取第 %d 日进度，当前未保存的进度会被替换。"%int(pm_meta.get("day",1))) if not pm_meta.is_empty() else "当前未保存的进度将被替换，确定读取？",640,342,14,PAPER,1)
  button("slot_no","取消",406,394,194,42,false,false,15)
  button("slot_yes","确认",680,394,194,42,false,true,15)
  return
 for i in SLOT_COUNT+1:
  var path=slot_file(i)
  var meta=read_save_meta(path)
  var y=190+i*46
  draw_style_box(ui["item_hover"] if Rect2(329,y,620,42).has_point(mouse) else ui["item"],Rect2(329,y,620,42))
  pill("自" if i==SLOT_COUNT else str(i+1),340,y+21,JADE if i==SLOT_COUNT else GOLD,12,0)
  txt(slot_label(i),384,y+22,14,GOLD if not meta.is_empty() else DIM)
  if meta.is_empty():
   txt("— 空 —",454,y+22,13,DIM)
  else:
   var who=int(meta.get("who",0))
   draw_circle(Vector2(457,y+21),4.0,colour(clampi(who,0,7)))
   txt("%s · 第 %d 日 · %s"%[NAMES[clampi(who,0,7)],int(meta.get("day",1)),meta_era(meta.get("era",0))],468,y+22,13,PAPER)
   txt(str(meta.get("time","")),830,y+22,12,DIM,2)
  if screen!="title" and slot_action==0 and i<SLOT_COUNT:
   button("slot_save_"+str(i),("覆盖" if not meta.is_empty() else "保存"),842,y+4,92,34,i==save_slot,false,13)
  elif slot_action==1 or screen=="title":
   button("slot_load_"+str(i),"读取",842,y+4,92,34,false,false,13,meta.is_empty())
 var legacy=legacy_files()
 if slot_action==1 and not legacy.is_empty():
  var lm=read_save_meta(legacy[0])
  draw_style_box(ui["paper_soft"],Rect2(329,468,620,40))
  pill("旧",342,488,GOLD,12,0)
  txt("旧版存档",384,488,13,GOLD)
  if lm.is_empty():txt(str(legacy[0].get_file()),454,488,13,DIM)
  else:
   txt("%s · 第 %d 日 · %s"%[NAMES[clampi(int(lm.get("who",0)),0,7)],int(lm.get("day",1)),meta_era(lm.get("era",0))],468,488,13,PAPER)
   txt(str(lm.get("time","")),830,488,12,DIM,2)
  button("slot_load_legacy","读取",842,471,92,34,false,false,13)
 if show_for>0:txt(flash,332,526,12,RED)
 else:txt("自动存档每 5 个游戏日写入一次；F5 快速保存到当前槽位，F9 快速读取当前槽位。",332,526,12,DIM)

func event_panel():
 var e=null
 for it in EVENTS:
  if it.id==s.get("event",""):e=it;break
 if e==null:return
 heading("国政抉择 · "+e.title)
 var lines=wrap_px(e.text,600,15)
 for i in mini(3,lines.size()):txt(lines[i],336,174+i*24,15,PAPER)
 var y=248
 for j in e.opts.size():
  var o=e.opts[j]
  card(328,y,622,66,"paper_soft")
  pill(str(j+1),350,y+33,GOLD,13,0)
  txt(o[0],384,y+26,16,GOLD)
  txt(o[1],384,y+48,13,JADE if j==0 else DIM)
  button("event"+str(j+1),"采纳",842,y+16,96,34,false,j==0,13)
  y+=78
 txt("按 1 / 2 / 3 或点击「采纳」做出抉择；抉择期间时间暂停。",640,516,12,DIM,1)

func lobby(c):
 if not (s.who==7 and homes(7).is_empty() and c.f<7 and c.idx<7 and not enemy(c.f,7)):
  return false
 if affinity(c.f)<20:
  hint("需要该国好感达到 20")
  return false
 var cd=float(s.n[c.f].get("lobby_cd",0.0))
 if s.t<cd:
  hint("游说冷却中，还需 %d 天"%ceili((cd-s.t)/DAY))
  return false
 s.n[c.f].lobby_cd=s.t+15*DAY
 for k in 3:
  var pp=(player.p+Vector2.from_angle(k*TAU/3.0+s.t)*58.0).clamp(Vector2(12,12),SIZE-Vector2(12,12))
  var u=spawn(c.f,pp,"army",k%2)
  u.level=3
  u.xp=0
  u.order=1
  u.member=false
  u.ally_aid=true
  u.aid_until=s.t+4*DAY
  u.vision=true
  u.element=[2,5,4][k]
  u.tag="联军"
  battle.check_rank(u)
 note("游说"+NAMES[c.f]+"联军成功 · 3 名协战卫队随行 4 天")
 return true

func offer():
 heading("天理的信使")
 card(340,164,600,64,"paper_soft")
 txt("「当最后一颗星辰坠落，你愿替谁执剑？」",640,196,20,PAPER,1,true)
 for i in 3:
  var y=252+i*84
  card(340,y,600,70,"paper_card")
  button("choose"+str(i+1),["1  反抗天理","2  接受敕令","3  假意归顺"][i],354,y+11,176,48,false,i==0)
  txt(["拒绝重启，率军抵抗天理","获得四支卫队，协助天理消灭其余国家","重启证据 +2，永久损失 85 生命上限"][i],552,y+35,15,RED if i==2 else PAPER)
var news_offset=0
var news_count=0
var news_fold=false
func news_rect():
 return Rect2(861 if not news_fold else 1121,76,403 if not news_fold else 143,157 if not news_fold else 36)
func news_panel():
 var current=s.get("news_id",0)
 if current!=news_count:
  for seq in news_times.keys():
   if seq<current-4:news_times.erase(seq)
  for seq in range(maxi(news_count+1,current-3),current+1):news_times[seq]=time
 if news_offset>0:news_offset+=maxi(0,current-news_count)
 news_count=s.get("news_id",0)
 news_offset=clampi(news_offset,0,maxi(0,s.feed.size()-4))
 if news_fold:
  button("foldnews","世界消息  ＋",1121,76,143,36)
  return
 panel(861,76,403,157)
 draw_rect(Rect2(864,86,3,137),Color("ffce78cc"))
 txt("世界消息",878,97,16,GOLD,0,true)
 draw_line(Vector2(876,114),Vector2(1250,114),Color("cfa86044"),1.0)
 button("newsnow","最新" if news_offset else "实时",980,84,59,24,news_offset==0,false,12)
 button("newsnew","较新",1046,84,62,24,false,false,12)
 button("newsold","较早",1115,84,62,24,false,false,12)
 button("foldnews","收起",1184,84,65,24,false,false,12)
 for j in 4:
  var n=news_offset+j
  if n>=s.feed.size():break
  var msg=s.feed[n]
  var y=132+j*27
  var hover=Rect2(872,y-13,382,25).has_point(mouse)
  if hover:
   draw_rect(Rect2(872,y-12,382,24),Color(1,1,1,0.06))
   mouse_tip=msg
  var cut=msg
  if font.get_string_size(cut,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>368:
   cut=msg.left(24)+"…"
  txt(written(cut,time-news_times.get(news_count-n,-100.0),32) if not news_offset else cut,878,y,14,JADE if j==0 and not news_offset else PAPER)
 hot.append([news_rect(),"newsbackground"])

var pointer_mode=0
var pointers=[]
func set_order_pointer(mode):
 if mode==pointer_mode or DisplayServer.get_name()=="headless":return
 pointer_mode=mode
 if mode==0:
  Input.set_custom_mouse_cursor(null)
  return
 if pointers.is_empty():
  for glyph in [["..#########..",".#+++++++++#.","#++.......++#","#++...+...++#","#++.+++++.++#",".++...+...++.","..++.....++..","...++...++...","....++.++....",".....+++.....","......+......"],["..........+++",".........++++","........+++..",".......+++...","..+...+++....","..++.+++.....","...++++......","....++.......","...++++......","..++..++.....",".++..........","++..........."]]:
   var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
   for y in glyph.size():
    for x in glyph[y].length():
     if glyph[y][x]=="+":img.fill_rect(Rect2i(x*2+1,y*2+1,6,6),INK)
   for y in glyph.size():
    for x in glyph[y].length():
     if glyph[y][x]=="+":img.fill_rect(Rect2i(x*2+2,y*2+2,3,3),JADE if pointers.is_empty() else RED)
   pointers.append(ImageTexture.create_from_image(img))
 Input.set_custom_mouse_cursor(pointers[mode-1],Input.CURSOR_ARROW,Vector2(14,12))

func _draw():
 paper_mode=false
 tip_title=""
 tip_rows=[]
 shore.visible=screen=="map"
 var mode=0
 if ultimatum<0 and screen=="map" and tab==-1 and not s.offer and s.won=="" and not group_ids.is_empty() and not aiming and mouse.y>62 and mouse.y<608 and not news_rect().has_point(mouse) and not MINI.has_point(mouse):
  mode=command_target(world(mouse)).type
 if ultimatum<0 and screen=="map" and tab==6 and not observing and not group_ids.is_empty() and OVER.has_point(mouse):
  for c in s.cities:
   if known_city(c) and chart_hit(c,mouse):
    mode=1 if c.f==s.who else 2
    break
 set_order_pointer(mode)
 hot.clear()
 mouse_tip=""
 if screen=="title":
  if title_codex:
   cover()
   hot.clear()
   box(0,0,1280,720,Color(0.015,0.045,0.065,0.62))
   codex_view()
   paper_mode=false
   return
  if title_slots:
   cover()
   hot.clear()
   box(0,0,1280,720,Color(0.015,0.045,0.065,0.62))
   slots_view()
   paper_mode=false
   return
  cover()
  return
 map_draw()
 if s.get("event","")!="":
  hot.clear()
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62))
  event_panel()
  paper_mode=false
  if show_for>0:toast_bar(flash,593)
  draw_details()
  return
 if not s.dialogs.is_empty():
  hot.clear()
  lesson_box()
  return
 if placing and not s.offer and s.won=="" and s.decisions.is_empty():
  site_view()
  return
 if tab<0 and ultimatum<0 and not s.offer and s.won=="" and s.decisions.is_empty():
  hud()
  side_menu()
 if ultimatum>=0:
  war_dialog()
  return
 if not s.decisions.is_empty():
  verdict_panel()
  return
 if tab>=0 or s.offer or s.won!="":
  var ea=modal_anim*modal_anim*(3.0-2.0*modal_anim)
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62*ea))
  mouse_tip=""
  hot.clear()
  var ms=lerpf(0.97,1.0,ea)
  if ms<0.9995:draw_set_transform(Vector2(640*(1.0-ms),334*(1.0-ms)),0,Vector2(ms,ms))
  if s.won!="":
   if ending_show_history:history()
   else:ending_view()
  elif s.offer:offer()
  else:
   match tab:
    0:city_view()
    1:diplomacy()
    2:army_view()
    3:history()
    4:help()
    5:system_menu()
    6:overview()
    7:council_page()
    8:municipal()
    9:choices()
    10:equipment()
    11:market()
    12:ruin_view()
    13:policies()
    14:reactions_page()
    15:loadout()
    16:charter_page()
    17:town_help()
    19:tasks_view()
    20:treasury_view()
    21:routes_summary()
    22:dismissal_panel()
    23,24:city_desk()
    25:foreign_desk()
    26:specialization()
    27:buildings_desk()
    28:lessons()
    29:crystal_view()
    30:slots_view()
  if ms<0.9995:draw_set_transform(Vector2.ZERO)
 elif paused:tag("已暂停    P",Vector2(640,89),GOLD,16)
 paper_mode=false
 if tab<0 and not tip_title:soil_tip()
 if show_for>0 and tab not in [6,7,30] and s.won=="" and not s.offer:toast_bar(flash,593)
 if not s.offer and s.won=="":draw_details()
 if aiming:aim_overlay()
 if tab<0:track_pointer()
func focus(p):
 cam=p
 follow=false
 tab=-1
func open(j):
 aiming=false
 selecting=false
 if j==2:detach()
 tab=-1 if tab==j else j
 order=-1
 page=0
 if j==0 and homes(s.who).size()>0 and s.cities[city].f!=s.who:city=homes(s.who)[0].idx
func assign(u,k):
 if u==null:return
 if k==1 and not u.member:
  hint("仅编队成员可跟随，靠近士兵按 F 加入编队")
  return
 u.lock_uid=-1
 u.lock_city=-1
 u.aim=-1
 u.escort=-1
 if k==1:u.assist=true
 u.returning=false
 if k==3:
  var c=closest(u.p,homes(s.who))
  u.dest=player.p if c==null else c.p
 elif k==0:u.dest=u.p
 elif k==5:
  var z=closest(u.p,s.units.filter(func(v):return v.f==s.who and v.kind in ["envoy","cart"]))
  if z==null:
   hint("没有可护送的己方商队或信使")
   return
  u.escort=z.uid
 u.order=k
 if k!=1:u.assist=false
 u.route_points=[]
 u.manual=true
func command(key):
 if screen=="map" and not s.dialogs.is_empty():
  if key=="ack":
   s.dialogs.pop_front()
   hot.clear()
  return
 if key=="journal":lesson_index=0;tab=28;return
 if key.begins_with("review_"):lesson_index=int(key.substr(7));return
 var v=int(key.right(1)) if key.right(1).is_valid_int() else 0
 if screen=="map" and s.get("event","")!="":
  if key in ["event1","event2","event3"]:
   resolve_event(int(key.right(1))-1)
   hot.clear()
  return
 if screen=="map" and not s.decisions.is_empty():
  if key in ["take1","take2","take3"]:
   verdict(v)
   tab=-1
   aiming=false
   detach()
   rem=0
   hot.clear()
  return
 if screen=="map" and s.offer:
  if key in ["choose1","choose2","choose3"]:
   tab=-1
   order=-1
   detach()
   aiming=false
   choose(v)
   paused=false
   rem=0.0
   hot.clear()
  return
 match key:
  "sound":
   sound=not sound
   return
  "exit":shutdown();return
  "new_campaign":front_step=1;show_for=0;return
  "back_title":
   if title_slots:
    title_slots=false;slot_action=0;slot_pending=-1;slot_pending_path="";tab=-1;return
   front_step=0;show_for=0;return
  "go":intro_age=0.0;hot.clear();return
  "codex":
   if screen=="title" and not title_slots:
    title_codex=true
    tab=30
    hot.clear()
   return
  "codex_close":
   title_codex=false
   slot_action=0
   tab=-1
   hot.clear()
   return
  "ending_history":ending_show_history=true;return
  "ending_back":ending_show_history=false;return
  "go_new_era":
   title_codex=false
   title_slots=false
   ending_show_history=false
   screen="title"
   front_step=1
   tab=-1
   show_for=0
   hot.clear()
   return
  "load":
   slot_action=1
   slot_pending=-1
   slot_pending_path=""
   if screen=="title":
    title_slots=true
    tab=30
    hot.clear()
   else:open(30)
   return
  "capital":
   var free_city=s.cities[FREE_CITY]
   player.dest=free_city.p+Vector2(0,14)
   follow=true
   tab=-1
   hint("正前往星渡城，靠近市政厅按 F 和平接管")
   return
  "fullscreen":
   toggle_fullscreen()
   return
  "res":
   cfg_res=(cfg_res+1)%RESOLUTIONS.size()
   cfg_fullscreen=false
   apply_settings()
   save_settings()
   return
  "slots":
   slot_action=0
   slot_pending=-1
   slot_pending_path=""
   title_slots=false
   open(30)
   return
  "slots_back":
   slot_pending=-1
   slot_pending_path=""
   if screen=="title":
    title_slots=false
    slot_action=0
    tab=-1
   else:tab=5
   return
  "slot_mode_save":
   if screen=="title":return
   slot_action=0;slot_pending=-1;slot_pending_path="";return
  "slot_mode_load":slot_action=1;slot_pending=-1;slot_pending_path="";return
  "slot_no":slot_pending=-1;slot_pending_action="";slot_pending_path="";return
  "slot_yes":
   if slot_pending>=0:
    var spath=slot_pending_path if slot_pending>SLOT_COUNT else slot_file(slot_pending)
    if slot_pending_action=="save" and screen!="title":
     save_slot=mini(slot_pending,SLOT_COUNT-1)
     save_slot_file(spath,false)
    elif slot_pending_action=="load":restore(spath)
   slot_pending=-1
   slot_pending_action=""
   slot_pending_path=""
   return
  "musicvol":
   cfg_music=next_volume(cfg_music)
   music.volume=cfg_music
   save_settings()
   return
  "sfxvol":
   cfg_sfx=next_volume(cfg_sfx)
   save_settings()
   chime(0)
   return
  "menu":remote_active=false;title_slots=false;screen="title";front_step=0;show_for=0;hot.clear();return
 if key.begins_with("slot_save_"):
  if screen=="map":
   var si=int(key.get_slice("_",2))
   if si>=0 and si<SLOT_COUNT:
    if FileAccess.file_exists(slot_path(si)):
     slot_pending=si
     slot_pending_action="save"
     slot_pending_path=""
    else:
     save_slot=si
     save_slot_file(slot_path(si),false)
  return
 if key=="slot_load_legacy":
  var lf=legacy_files()
  if not lf.is_empty():
   slot_pending=SLOT_COUNT+1
   slot_pending_action="load"
   slot_pending_path=lf[0]
  else:hint("没有旧版存档")
  return
 if key.begins_with("slot_load_"):
  if screen=="map" or screen=="title":
   var li=int(key.get_slice("_",2))
   if li>=0 and li<=SLOT_COUNT and FileAccess.file_exists(slot_file(li)):
    slot_pending=li
    slot_pending_action="load"
    slot_pending_path=""
   else:hint("该槽位尚无存档")
  return
 if screen=="title":
  if key=="close":
   if title_slots:
    command("slots_back")
    return
   if title_codex:
    title_codex=false
    tab=-1
    hot.clear()
    return
  if key.begins_with("role"):id=v
  if key.begins_with("len"):length_id=v
  return
 var c=s.cities[city]
 if tab==8 and key.begins_with("hall_"):
  hall_section=clampi(v,0,3)
  return
 if key.begins_with("v:"):
  desk_action(key,c)
  return
 if (key in ["policies","envoys","cab2","doctrine"] or key.begins_with("path") or key.begins_with("policy")) and not capital_right():return
 if key.begins_with("tech") and (tab!=0 or hall!=city or sub!=2 or c.f!=s.who):return
 if commerce_action(key,c):return
 if modes(key,c):return
 if extra(key,v,c):return
 var u=unit_by_id()
 var team=troops(s.who)
 if u==null and team.size():u=team[0]
 match key:
  "sys":open(5)
  "overview":open(6)
  "unselect":detach()
  "squad0":enlist_selected()
  "squad1":
   for member in group_army():
    if member.member:assign(member,1)
  "squad2":send_home(group_army())
  "cabinet":cabinet(0)
  "delegate":cabinet(1)
  "doctrine":cabinet(2)
  "save":save_game()
  "pause":paused=not paused
  "fog":fog=not fog
  "track":follow=true;cam=player.p;tab=-1
  "close":
   if screen=="title" and title_slots:
    title_slots=false;slot_action=0;slot_pending=-1;slot_pending_path="";tab=-1
   elif s.won!="":screen="title"
   elif not s.offer:tab=-1
  "hunt":
   var den=closest(player.p,s.units.filter(func(z):return z.kind=="den" and z.hp>0 and z.seen))
   if den!=null:
    if group_ids.is_empty():
     player.dest=den.p+den.p.direction_to(player.p)*68
     follow=true
     hint("前往最近的巢穴。靠近后朝巢穴按住空格攻击。")
    else:
     arrange(den.p,false)
     hint("编队已接令，正在进攻最近的巢穴")
   else:hint("没有已发现的巢穴或传送门")
  "guide":
   if tab==28:tab=-1
   track_open=true
   journal_fold=false
   var qidx=quest_step()
   var qsteps=quest_state()
   if qidx>=qsteps.size():hint("前期目标已全部完成，直指天理终局")
   elif s.era==4:hint("终局：集齐证据并封印天钉，击败四执政与天理")
   else:hint("当前目标：%s"%qsteps[qidx].title)
   return
  "found":
   if c.p.distance_to(player.p)>TOUCH:hint("请先靠近此城，距离需在 15 内")
   elif c.f==8 and pay(s.who,[80,30]):
    c.stock=[0.0,0.0,0.0,0.0]
    c.f=s.who
    border_dirty=true
    c.mood=70
    c.plan=1 if me.auto else 0
    s.owned=true
    note("和平接管 · "+CAPS[c.idx])
    if not s.get("taught_founded",false):
     s.taught_founded=true
     wild.teach("founded")
  "auto":court.all_plans(0 if me.auto else 1)
  "prior":c.prior=(c.prior+1)%4
  "vote":council()
  "hire_guard":
   if tab==8 and hall_access(c) and c.f==s.who:
    hire_guard(c)
  "hire":
   if tab!=2 or observing or c.build[5]<1:return
   if roster_army().size()>=FOLLOW_LIMIT:
    hint("随从部队已满")
    return
   var recruit=hire_guard(c,true)
   if recruit!=null:
    recruit.member=true
    assign(recruit,1)
    selected=recruit.uid
  "rally","return":
   for member in (roster_army() if key=="rally" else team):assign(member,1 if key=="rally" else 3)
   hint("全军已接令")
  "deploy":order=2;selected=-1;tab=-1
  "newer":page=maxi(0,page-1)
  "older":page=mini(floori((s.logbook.size()-1)/8.0),page+1)
  _:
   if tab==7:deliberate(key,v)
   elif key.begins_with("tab"):open(v)
   elif key.begins_with("speed"):pace=v;paused=false
   elif key.begins_with("sub"):tab=0;sub=v
   elif key.begins_with("job") and tab==0 and c.f==s.who:
    var job=int(key.substr(3))
    if job in KINDS and job!=4:
     var block=site_block(c,job)
     if block!="":hint(block)
     else:begin_site(job)
    else:queue(c,job)
   elif key.begins_with("tech"):study(s.who,v)
   elif key.begins_with("policy"):me.policy=v
   elif key.begins_with("tax") and v<3:me.tax=v;me.levy=false
   elif key.begins_with("less"):c.workers[v]=maxi(0,c.workers[v]-1)
   elif key.begins_with("more") and idle(c)>0 and c.build[v]>0:c.workers[v]+=1
   elif key.begins_with("nation"):nation=v
   elif key.begins_with("cart"):send(nation,"商队",v)
   elif key.begins_with("send"):
    if v==4 and not war(s.who,nation):
     if war_barrier(nation)!="":hint("处于同盟或停战期")
     else:
      partner_id=s.who
      decision="宣战"
      tab=25
    else:send(nation,["赠礼","示警","通商","联合","议和"][v])
   elif key.begins_with("army") and u!=null:
    if v==2:focus(u.p)
    else:selected=team[posmod(team.find(u)+(-1 if v==0 else 1),team.size())].uid
   elif key.begins_with("order") and u!=null:
    selected=u.uid
    if v in [2,4,6]:
     order=v
     tab=-1
    else:assign(u,v)

# 屏幕空间框选，命令和路径点按世界坐标保存。
var group_ids=[]
var box_start=Vector2.ZERO
var selecting=false
func detach():
 group_ids.clear()
 selecting=false
func box_finish(a,b,add):
 var area=Rect2(a,b-a).abs()
 if not add:group_ids.clear()
 for u in troops(s.who):
  var p=point(u.p-Vector2(0,8))
  if area.has_point(p) and u.uid not in group_ids:group_ids.append(u.uid)
 selected=-1
 order=-1
 if group_ids.is_empty():hint("框内没有己方部队")
func group_army():
 var arr=[]
 for id_ in group_ids:
  var u=by_id.get(id_)
  if u!=null and u.hp>0 and (u.f==s.who or u.member) and u.kind=="army":arr.append(u)
 return arr
func enlist_selected():
 var slots=FOLLOW_LIMIT-roster_army().size()
 var joined=0
 var remaining=[]
 for u in group_army():
  if u.member:continue
  if slots<=0:
   remaining.append(u.uid)
   continue
  slots-=1
  joined+=1
  u.member=true
  assign(u,1)
 if remaining.size()>0:
  group_ids=remaining
  hint("随从部队已满 · 新增 %d 队，%d 队仍可临时调遣"%[joined,remaining.size()])
 else:hint("已加入 %d 队 · 随从 %d / %d"%[joined,roster_army().size(),FOLLOW_LIMIT])

func send_home(team):
 var count=0
 for u in team:
  var c=s.cities[u.base] if u.base>=0 and s.cities[u.base].f==u.f else closest(u.p,homes(u.f))
  if c==null:continue
  if u.base!=c.idx and slots_used(c)>=beds(c):
   c=closest(u.p,homes(u.f).filter(func(z):return slots_used(z)<beds(z)))
   if c==null:continue
  assign(u,3)
  u.member=false
  u.base=c.idx
  u.returning=true
  u.home=roads.valid(c.p+Vector2.from_angle(u.uid*2.4)*(65+u.uid%4*15))
  u.dest=u.home
  count+=1
 hint("%d 队正在返回原驻地，失守时改赴最近友城"%count if count>0 else "暂无可返回的城市")

func roster_army():
 return s.units.filter(func(u):return u.kind=="army" and u.hp>0 and u.member and friend(u.f,s.who))

func pick_soldier(at):
 var best=null
 var distance=16.0*clampf(zoom,.7,2.5)
 for u in troops(s.who):
  var d=(point(smooth(u))-Vector2(0,11*clampf(zoom,.7,2.5))).distance_to(at)
  if d<distance:
   best=u
   distance=d
 return best

func command_target(p):
 var target=null
 var best=INF
 for u in around(p):
  if u.hp<=0 or u.kind in ["folk","civilian"] or not enemy(u.f,s.who) or not visible_unit(u):continue
  if u.kind=="officer" and (u.wounds>0 or u.post<0):continue
  var den=u.kind=="den"
  var d=(p-u.p+Vector2(0,25 if den else 10)).length()
  if (d<=(39 if den else 17) or p==u.p) and d<best:
   target=u
   best=d
 if target!=null and tab!=6:return {type=2,uid=target.uid,city=-1,p=target.p}
 for c in s.cities:
  if c.f>=8 or not known_city(c):continue
  if p.distance_squared_to(c.p)<400 or (tab!=6 and city_hit(c,point(p))):
   return {type=1 if c.f==s.who else 2,uid=-1,city=c.idx,p=c.p}
 return {type=0,uid=-1,city=-1,p=p}

func arrange(p,append):
 var team=group_army()
 if team.is_empty():return
 var target=command_target(p)
 if target.city>=0 and target.type==2 and not enemy(s.who,s.cities[target.city].f):
  ultimatum=target.city
  tab=-1
  hot.clear()
  return
 issue_target(team,target,append)

func war_dialog():
 var c=s.cities[ultimatum]
 var block=war_barrier(c.f)
 hot.clear()
 box(0,0,1280,720,Color("061220ac"))
 panel(310,184,660,352)
 sigil(13,925,235,55)
 txt("军事命令     /     "+NAMES[c.f],354,229,15,GOLD)
 txt("进攻"+CAPS[c.idx]+"？",354,274,28,PAPER,0,true)
 pill("关系 · "+(block if block!="" else ("友好" if affinity(c.f)>=20 else ("冷淡" if affinity(c.f)<-19 else "中立"))),354,322,RED if block!="" else JADE,13,0)
 pill("好感 %+d"%affinity(c.f),520,322,GOLD,13,0)
 card(354,352,572,66,"paper_soft")
 txt("盟约或停战期内无法下令进攻。" if block!="" else "仅派遣选中的本国士兵。首次击伤对方守军或城市后，双方开战。",370,385,15,RED if block!="" else PAPER)
 button("war_no","取消   Esc",354,441,264,50,false,false,16)
 if block=="":button("war_yes","确认进攻   Enter",652,441,264,50,false,true,16)

func answer_war(ok):
 var c=s.cities[ultimatum]
 ultimatum=-1
 hot.clear()
 if not ok or war_barrier(c.f)!="":return
 var team=group_army().filter(func(u):return u.f==s.who)
 if team.is_empty():
  hint("请先选中本国士兵")
  return
 issue_target(team,{type=2,p=c.p,city=c.idx,uid=-1},false,c.f)

func issue_target(team,target,append,first=-1):
 if target.type==1:
  var c=s.cities[target.city]
  if slots_used(c)+team.filter(func(u):return u.f==c.f and u.base!=c.idx).size()>beds(c):
   hint("驻军名额不足，请减少选中部队或增建兵营")
   return
 var columns=ceili(sqrt(team.size()))
 var rows=ceili(float(team.size())/columns)
 for j in team.size():
  var u=team[j]
  var delta=Vector2(j%columns-(columns-1)*.5,floori(j/float(columns))-(rows-1)*.5)
  var dest=(target.p+delta*26).clamp(Vector2(6,6),SIZE-Vector2(6,6))
  if append and target.type==0 and u.order in [2,6]:
   if not u.has("route_points"):u.route_points=[]
   if u.route_points.size()<16:u.route_points.append(dest)
   continue
  u.manual=true
  u.returning=false
  u.assist=false
  u.aim=-1
  u.escort=-1
  u.first_target=first
  u.campaign=s.started.get(pair(u.f,first),-2)
  u.lock_uid=target.uid
  u.lock_city=target.city if target.type==2 else -1
  u.order=6 if target.type==2 else 2
  u.route_points=[]
  u.home=u.p
  u.dest=target.p if target.type==2 else dest
  if target.type==1 and u.f==s.who:
   u.base=target.city
   u.order=3
   u.returning=true
   u.home=target.p+Vector2.from_angle(j*2.4+.38)*(80+24*(j%4))
   u.dest=u.home
  # Keep the last garrison through temporary orders.
 hint(["已追加行军点" if append else "部队出发","前往驻守 · "+CAPS[maxi(0,target.city)],"集中攻击目标"][target.type])

func tactics_overlay():
 if selecting and box_start.distance_to(mouse)>6:
  var r=Rect2(box_start,mouse-box_start).abs()
  draw_rect(r,Color("73eac235"))
  draw_rect(r,JADE,false,1.5)
 if group_ids.is_empty():return
 var team=group_army()
 if team.is_empty():
  detach()
  return
 for j in mini(18,team.size()):
  var u=team[j]
  var p=point(u.p)
  if u.order in [2,6]:
   if u.get("nav_goal",Vector2.ZERO).distance_to(u.dest)<30:
    for via in u.get("nav",PackedVector2Array()):
     var next=point(via)
     trail_segment(p,next,GOLD)
     p=next
   for dest in [u.dest]+u.get("route_points",[]):
    var end=point(dest)
    if p.distance_to(end)>3:
     draw_line(p,end,Color("112a38dc"),4.2)
     if p.distance_squared_to(end)<4000000:draw_dashed_line(p,end,Color("ffe3a1"),2,7)
     else:draw_line(p,end,Color("ffe3a1"),1.5)
    mark(end.x,end.y,INK,8)
    mark(end.x,end.y,GOLD,5)
    p=end
 panel(319,459,637,78)
 draw_rect(Rect2(322,469,3,58),Color("77e5c7cc"))
 txt("选中 %d 队"%team.size(),339,482,16,GOLD)
 txt("右键进军",339,514,13,DIM)
 button("dismiss_team","解散",430,492,88,34)
 button("gear_group","装备",537,478,76,39,false,true)
 for j in 3:
  if j==1 and not team.any(func(z):return z.member):txt("未入队",745,497,14,DIM,1)
  else:button("squad"+str(j),["入队","跟随","回城"][j],622+j*85,478,77,39)
 button("unselect","×",881,478,55,39,false,false,21)

func click_map():
 if MINI.has_point(mouse):
  focus((mouse-MINI.position)/MINI.size*SIZE)
  return
 if mouse.y<62 or mouse.y>608:return
 var p=world(mouse)
 last_hero=Vector2.ZERO
 if order>=0:
  for u in troops(s.who):
   if selected==-1 or selected==u.uid:
    u.returning=false
    u.lock_uid=-1
    u.lock_city=-1
    u.home=u.p
    u.dest=p
    u.assist=false
    u.order=order
    u.route_points=[]
    u.manual=true
  order=-1
  hint("部队正在执行命令")
  return
 player.dest=entrance(p)

func _input(event):
 # 统一换算到画布本地坐标，避免缩放/高 DPI/全屏下点击与绘制错位。
 mouse=make_input_local(event).position if event is InputEventMouse else get_local_mouse_position()
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_F11 or (event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.alt_pressed):
   toggle_fullscreen()
   hot.clear()
   return
 if event is InputEventKey and event.keycode==KEY_SHIFT and not event.echo:
  if event.pressed:
   shift_down_at=time
  else:
   if shift_down_at>=0.0 and time-shift_down_at<=0.18 and screen=="map" and tab<0 and not paused and not observing and not aiming and s.dialogs.is_empty() and not s.offer and s.won=="" and s.decisions.is_empty() and s.get("event","")=="":
    var md=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
    if md==Vector2.ZERO:md=player.p.direction_to(world(mouse))
    battle.dash(md)
   shift_down_at=-1.0
  return
 if screen=="title":
  var hit=event is InputEventKey and event.pressed and not event.echo
  if title_slots or title_codex:
   if hit and event.keycode==KEY_ESCAPE:
    title_slots=false
    title_codex=false
    slot_action=0
    slot_pending=-1
    slot_pending_path=""
    tab=-1
    hot.clear()
   if event is InputEventKey:return
  else:
   if intro_age>=0:
    if (hit and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
     if intro_age<7.5:intro_age=7.5
     else:launch_campaign()
    return
   if hit and event.keycode==KEY_ESCAPE:command("back_title");hot.clear();return
   if hit and event.keycode==KEY_ENTER:command("go" if front_step else "new_campaign");hot.clear();return
 if screen=="map" and not s.dialogs.is_empty():
  if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[1]=="ack" and h[0].has_point(mouse):
     command("ack")
     break
  return
 if ultimatum>=0:
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_ENTER]:
   answer_war(event.keycode==KEY_ENTER)
  if event is InputEventMouseButton and event.pressed:
   if event.button_index==MOUSE_BUTTON_RIGHT:answer_war(false)
   elif event.button_index==MOUSE_BUTTON_LEFT:
    for h in hot:
     if h[0].has_point(mouse) and h[1] in ["war_yes","war_no"]:
      answer_war(h[1]=="war_yes")
      break
  return
 if screen=="map" and not s.decisions.is_empty():
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
   command("take"+str(event.keycode-KEY_1+1))
  elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse) and h[1].begins_with("take"):
     command(h[1])
     break
  return
 if screen=="map" and s.offer and event is InputEventKey and event.pressed and not event.echo:
  if event.keycode in [KEY_1,KEY_2,KEY_3]:command("choose"+str(event.keycode-KEY_1+1))
  return
 if screen=="map" and s.get("event","")!="":
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
   command("event"+str(event.keycode-KEY_1+1))
  elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse) and str(h[1]).begins_with("event"):
     command(h[1])
     break
  return
 if placing and not s.offer:
  if event is InputEventKey:
   if event.pressed and not event.echo and event.keycode==KEY_C:
    stop_site()
    command("locate")
   elif event.pressed and event.keycode==KEY_ESCAPE:stop_site()
   return
  if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
   if event.pressed:
    if event.button_index==MOUSE_BUTTON_RIGHT:stop_site()
    elif not Rect2(314,621,652,73).has_point(mouse):
     if site_error(s.cities[city],world(mouse))!="":show_for=0
     elif place_building(s.cities[city],plot_kind,world(mouse)):stop_site()
   return
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_MIDDLE:
   drag=event.pressed
   return
  if not event.pressed:
   if event.button_index==MOUSE_BUTTON_RIGHT and looking:
    looking=false
    if observing and tab<0 and not s.offer and s.won=="" and not dragged_right and mouse.distance_to(pan_at)<6:
     watching=-1
     if not group_ids.is_empty():arrange(world(mouse),event.shift_pressed)
    return
   if event.button_index==MOUSE_BUTTON_LEFT and selecting:
    selecting=false
    if screen!="map" or s.offer or s.won!="" or tab>=0:return
    if mouse.distance_to(box_start)>6:box_finish(box_start,mouse,event.shift_pressed)
    else:
     if not MINI.has_point(mouse):
      var picked=pick_soldier(mouse)
      if picked!=null:
       if not event.shift_pressed:detach()
       if picked.uid not in group_ids:group_ids.append(picked.uid)
       selected=picked.uid
       return
      detach()
     if observing:watch_at(mouse)
     else:click_map()
   return
  if event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse):
     if h[1] not in ["skill","use","sound"]:chime(0)
     press_at[h[1]]=time
     command(h[1])
     hot.clear()
     return
  if screen!="map" or s.offer or s.won!="":return
  if not placing and tab<0 and news_rect().has_point(mouse):
   if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:news_offset=mini(maxi(0,s.feed.size()-4),news_offset+1)
   elif event.button_index==MOUSE_BUTTON_WHEEL_UP:news_offset=maxi(0,news_offset-1)
   return
  if tab==7:
   if not COUNCIL_RECT.has_point(mouse) or event.button_index==MOUSE_BUTTON_RIGHT:tab=-1
   return
  if tab==6:
   if OVER.has_point(mouse):
    var p=(mouse-OVER.position)*SIZE/OVER.size
    var hit_city=-1
    var best_d=INF
    for c in s.cities:
     if known_city(c) and chart_hit(c,mouse):
      var dd=chart(c.p).distance_to(mouse)
      if dd<best_d:best_d=dd;hit_city=c.idx
    if hit_city>=0:p=s.cities[hit_city].p
    else:
     var best_spot=null
     var best_sd=16.0
     for z in s.spots:
      if not z.seen or z.done or z.kind in ["box","camp"]:continue
      var sd=chart(z.p).distance_to(mouse)
      if sd<best_sd:best_sd=sd;best_spot=z
     if best_spot!=null:p=best_spot.p
    if observing and (event.button_index!=MOUSE_BUTTON_RIGHT or group_ids.is_empty()):
     focus(p)
     watch_at(point(p))
     return
    if event.button_index==MOUSE_BUTTON_RIGHT:
     if not group_ids.is_empty():arrange(p,event.shift_pressed)
     elif hit_city>=0 and not observing and anchor_on(s.cities[hit_city]):
      if teleport_to_city(s.cities[hit_city]):tab=-1
      return
     else:player.dest=p
     tab=-1
    elif event.button_index==MOUSE_BUTTON_LEFT:focus(p)
   return
  if tab>=0:
   if not Rect2(302,82,676,486).has_point(mouse) or event.button_index==MOUSE_BUTTON_RIGHT:tab=-1
   return
  if observing and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
   if event.button_index==MOUSE_BUTTON_RIGHT:
    looking=true
    dragged_right=false
    pan_at=mouse
    pan_start=cam
   elif MINI.has_point(mouse):focus((mouse-MINI.position)/MINI.size*SIZE)
   elif mouse.y>62:
    box_start=mouse
    selecting=true
   return
  if aiming:
   if event.button_index==MOUSE_BUTTON_LEFT:
    if not paused and battle.cast_q(world(mouse)):aiming=false;chime(1)
    else:hint("请在射程内选择落点，暂停时不能施放")
    return
   if event.button_index==MOUSE_BUTTON_RIGHT:aiming=false;return
  match event.button_index:
   MOUSE_BUTTON_LEFT:
    if order>=0 or MINI.has_point(mouse):click_map()
    elif mouse.y>62 and mouse.y<608:
     box_start=mouse
     selecting=true
   MOUSE_BUTTON_RIGHT:
    if order>=0:order=-1
    elif not group_ids.is_empty():arrange(world(mouse),event.shift_pressed)
    else:player.dest=entrance(world(mouse));last_hero=Vector2.ZERO
   MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
    var old=world(mouse)
    zoom=clampf(zoom*(1.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16),.035,3.25)
    if not follow:cam+=old-world(mouse)
 if screen!="map" or s.offer or s.won!="":return
 if event is InputEventMouseMotion and looking and observing and tab<0:
  if mouse.distance_to(pan_at)>=6:dragged_right=true
  if dragged_right:cam=pan_start-(mouse-pan_at)/zoom
  return
 if event is InputEventMouseMotion and drag:
  follow=false
  cam-=event.relative/zoom
 if event is InputEventKey and event.pressed and not event.echo:
  var k=event.keycode
  if k==KEY_ESCAPE:
   if aiming:aiming=false
   elif order>=0:order=-1
   elif tab>=0:tab=-1
   elif selecting or not group_ids.is_empty():detach()
   else:tab=5
  elif k in [KEY_L,KEY_H]:open(3 if k==KEY_L else 4)
  elif k>=KEY_1 and k<=KEY_4:command("speed"+str(k-KEY_1))
  elif k==KEY_M:open(6)
  elif k==KEY_P:command("pause")
  elif tab<0 and k==KEY_T:soil_view=not soil_view
  elif k==KEY_F3:stats=not stats
  elif k==KEY_F5:save_game()
  elif k==KEY_F9:restore()
  elif k==KEY_C:command("locate" if observing or tab>=0 else "observe")
  elif observing:return
  elif tab<0 and k==KEY_Q:command("castQ")
  elif tab<0 and k==KEY_E:command("castE")
  elif tab<0 and k==KEY_I:command("bag")
  elif tab<0 and k==KEY_SPACE and not paused:battle.normal(player.p.direction_to(world(mouse)))
  elif tab<0 and k==KEY_F:command("use")

func _process(dt):
 time+=dt
 var ak="%d|%d|%d"%[tab,front_step if (screen=="title" and front_step==1) else -1,1 if screen=="map" else 0]
 if ak!=anim_key:
  anim_key=ak
  modal_anim=0.0
 else:modal_anim=minf(1.0,modal_anim+dt/0.12)
 if screen=="title" and intro_age>=0:
  intro_age+=dt
  if intro_age>=INTRO_END:launch_campaign()
 music.advance(dt,screen=="title",music_country() if screen=="map" else -1,sound)
 show_for-=dt
 mouse=get_local_mouse_position()
 if screen=="map":
  if looking and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):looking=false
  if not s.dialogs.is_empty() or ultimatum>=0 or not s.decisions.is_empty():
   queue_redraw()
   return
  if observing and tab<0 and not s.offer and s.won=="" and not looking and not drag and get_window().has_focus() and Rect2(0,0,1280,720).has_point(mouse):
   var edge=Vector2(int(mouse.x>=1266)-int(mouse.x<=14),int(mouse.y>=706)-int(mouse.y<=14))
   if edge!=Vector2.ZERO:
    follow=false
    cam+=edge.normalized()*dt*580/zoom
  if (observing or placing) and tab<0 and not s.offer and s.won=="" and not looking:
   var pan=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
   cam+=pan*dt*(1450 if Input.is_key_pressed(KEY_SHIFT) else 610)/zoom
  if not placing and not paused and not s.offer and s.won=="" and s.get("event","")=="" and tab in [-1,7]:
   var dir=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized() if tab<0 and not observing else Vector2.ZERO
   if dir==Vector2.ZERO and last_hero!=Vector2.ZERO:player.dest=player.p
   last_hero=dir
   rem+=minf(dt,.2)*PACE[pace]
   while rem>=.05 and s.won=="" and not s.offer and s.get("event","")=="" and s.decisions.is_empty() and s.dialogs.is_empty():
    rem-=.05
    if not observing and tab<0 and Input.is_key_pressed(KEY_SPACE) and not aiming:battle.normal(player.p.direction_to(world(mouse)))
    tick(.05,dir,not observing and Input.is_key_pressed(KEY_SHIFT))
  if follow:cam=smooth(player)
  cam=cam.clamp(Vector2(220,136)/zoom,SIZE-Vector2(220,140)/zoom)
  battle.visuals=battle.visuals.filter(func(e):return s.t<e[4]+e[5])
  battle.reactions=battle.reactions.filter(func(e):return s.t<e[3]+1.35)
  battle.labels=battle.labels.filter(func(e):return s.t<e[3]+.82)
  if tab==7 and (hall<0 or not hall_access(s.cities[hall]) or (chamber==2 and not capital_right())):tab=-1
  if tab in [10,15] and not by_id.has(equip_id):tab=-1
  if remote_active and tab<0 and ultimatum<0 and not s.offer and s.decisions.is_empty() and s.dialogs.is_empty():end_remote()
  if screen=="map" and s.won=="" and s.t>0 and s.decisions.is_empty():
   var dday=int(s.t/DAY)+1
   if dday!=last_seen_day:
    last_seen_day=dday
    if dday%5==0 and dday!=last_auto_day:
     last_auto_day=dday
     save_slot_file(AUTO_PATH,true)
 sfx_tick()
 queue_redraw()


# 核心战斗/交互短音效：挥砍、元素反应、火箭、城防警报、宝箱/仙灵。
func sfx_tick():
 if screen!="map":return
 var rc=battle.reactions.size()
 if rc>sfx_react_count and not paused:chime(4)
 sfx_react_count=rc
 var rocket=false
 for z in s.shots:
  if z.get("rocket",false):rocket=true;break
 if rocket and not sfx_rocket_on:chime(5)
 sfx_rocket_on=rocket
 var nid=int(s.get("news_id",0))
 if nid!=sfx_feed_id:
  sfx_feed_id=nid
  if not s.feed.is_empty():
   var msg=s.feed[0]
   if msg.contains("警报") or msg.contains("遭到魔物袭击"):chime(6)
   if msg.contains("宝箱") or msg.contains("仙灵归位"):chime(7)

const OVER = Rect2(40,74,945,567)
var borders=[]
const AUDIO=[preload("res://art/tap.wav"),preload("res://art/cast.wav"),preload("res://art/bell.wav"),preload("res://art/slash.wav"),preload("res://art/react.wav"),preload("res://art/boom.wav"),preload("res://art/alarm.wav"),preload("res://art/loot.wav")]
func chime(i):
 if not sound or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":return
 var lv=clampf(cfg_sfx,0.0,1.0)
 if lv<=0.002 or taps.is_empty():return
 var player=taps[sfx_next%taps.size()]
 sfx_next+=1
 player.stream=AUDIO[i]
 player.volume_db=linear_to_db(lv)+(-8.0 if i!=1 else -5.0)
 player.play()
func chart(p):
 return OVER.position+p*OVER.size/SIZE
# 列国全图：圆点 16px 内或城名牌矩形内均命中该城（名字绘制在圆点上方 21px）。
func chart_hit(c,at):
 var cp=chart(c.p)
 if cp.distance_to(at)<16.0:return true
 var label=(CAPS[c.idx]+" "+str(c.pop)+"人") if c.f<9 else "废墟"
 var tw=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+16
 var tag_rect=Rect2(cp.x-tw*.5,cp.y-33,tw,24)
 var show_tag=c.idx<7 or c.idx==FREE_CITY or cp.distance_to(at)<8
 return (show_tag and tag_rect.has_point(at)) or cp.distance_to(at)<16.0
var border_state={}
var chunks={}
var owners={}
const SIDES=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
func define_borders():
 # 地块中心距最近的覆盖城市拥有地块。只刷新扩张波及的分块。
 border_dirty=false
 if border_state.is_empty():
  owners.clear()
  chunks.clear()
 var dirty={}
 for c in s.cities:
  var prev=border_state.get(c.idx,[-1,-1])
  var r=radius(c)
  if prev==[r,c.f]:continue
  border_state[c.idx]=[r,c.f]
  var ext=ceili(maxf(prev[0],r)/40.0)+1
  var center=Vector2i(c.p/40)
  for dy in range(-ext,ext+1):
   for dx in range(-ext,ext+1):
    var key=center+Vector2i(dx,dy)
    var pos=Vector2(key)*40+Vector2(20,20)
    var dd=c.p.distance_squared_to(pos)
    var t=terrain(pos)
    var reach=reach_at(c,pos,t)
    if prev[1]==c.f and dd<=pow(prev[0]*(.64 if t in [1,4] else 1.0),2):continue
    if dd>r*r:continue
    var was=owners.get(key,-1)
    if prev[1]>=0 and prev[1]!=c.f:
     var now=territory(pos)
     if now<0:owners.erase(key)
     else:owners[key]=now
    else:
     if c.f>=9 or reach<0 or dd>reach*reach:continue
     if was>=0:
      var dist=s.cities[was].p.distance_squared_to(pos)
      if dist<dd or (dist==dd and was<c.idx):continue
     owners[key]=c.idx
    dirty[key/16]=true
    for dir in SIDES:dirty[(key+dir)/16]=true
 for block in dirty:
  var dots=[]
  var bottom=block*16
  for y in range(bottom.y,bottom.y+16):
   var last=-1
   for x in range(bottom.x,bottom.x+16):
    var key=Vector2i(x,y)
    var i=owners.get(key,-1)
    if i<0:
     last=-1
     continue
    var f=s.cities[i].f
    if f==s.who:sight.clear_tile(key)
    var pos=Vector2(key)*40
    if i!=last or f!=s.who:
     dots.append([Rect2(pos,Vector2(40,40)),i,[]])
     last=i
    else:dots.back()[0].size.x+=40
    for dir in SIDES:
     var j=owners.get(key+dir,-1)
     if j>=0 and s.cities[j].f==f:continue
     var d=Vector2(dir)
     var mid=pos+Vector2(20,20)+20*d
     dots.back()[2].append([mid-d.orthogonal()*20,mid+d.orthogonal()*20])
  chunks[block]=dots
 borders.clear()
 for chunk in chunks.values():borders.append_array(chunk)

func district_known(info):
 var c=s.cities[info[1]]
 return c.f==s.who or (c.get("visited",false) and sight.known(info[0].get_center()))
func draw_districts():
 var bounds=Rect2(cam-Vector2(680,375)/zoom,Vector2(1360,750)/zoom)
 for key in chunks:
  if not bounds.intersects(Rect2(Vector2(key)*640,Vector2(640,640))):continue
  for info in chunks[key]:
   if not bounds.intersects(info[0]) or not district_known(info):continue
   var col=colour(s.cities[info[1]].f)
   var r=Rect2(point(info[0].position),info[0].size*zoom)
   draw_rect(r,Color(col,.135))
   if zoom>.7:
    draw_line(r.position,Vector2(r.end.x,r.position.y),Color("243f3922"),1)
    for x in int(info[0].size.x/40):
     var start=r.position+Vector2(40*zoom*x,0)
     draw_line(start,start+Vector2(0,r.size.y),Color("243f3922"),1)
   for e in info[2]:
    draw_line(point(e[0]),point(e[1]),Color("17303dd9"),4.5)
    draw_line(point(e[0]),point(e[1]),col,2.2)
 for c in s.cities:
  if not c.get("visited",false) or c.f>=9 or zoom<.54 or not bounds.grow(220).has_point(c.p):continue
  for j in c.plots.size():
   if occupant(c,j)<0 or not sight.known(plot(c,j)):continue
   var a=c.p
   draw_line(point(a),point(plot(c,j)),Color("866b43ab"),8*zoom)
   draw_line(point(a),point(plot(c,j)),Color("e6bd7fef"),6*zoom)
func anchor_on(c):
 if c.f==s.who:return true
 if c.idx<7 and c.f<8 and c.get("visited",false) and not enemy(c.f,s.who):return true
 return false

func teleport_to_city(c):
 if not anchor_on(c):
  hint("该城尚未解锁传送锚点")
  return false
 var cd=float(s.get("tele_cd",0.0))
 if s.t<cd:
  hint("传送冷却中，还需 %d 秒"%ceili(cd-s.t))
  return false
 if c.f!=s.who and (c.f>=8 or enemy(c.f,s.who)):
  hint("交战中无法传送至该国")
  return false
 var base=roads.valid((c.p+Vector2(0,18)).clamp(Vector2(10,10),SIZE-Vector2(10,10)))
 var go=[]
 for u in roster_army():
  if u.p.distance_to(player.p)<=160.0:go.append(u)
 player.p=base
 player.dest=player.p
 player.walk=false
 for k in go.size():
  var u=go[k]
  var pp=(base+Vector2.from_angle(k*TAU/maxi(1,go.size()))*26.0).clamp(Vector2(8,8),SIZE-Vector2(8,8))
  u.p=roads.valid(pp)
  u.dest=u.p
  u.last_p=u.p
  u.walk=false
  u.order=1 if u.member else 0
 s.tele_cd=s.t+45.0
 rebuild_scan()
 follow=true
 cam=player.p
 detach()
 hint("传送至 "+CAPS[c.idx]+" · 下次传送冷却 45 秒")
 return true

func overview():
 draw_style_box(ui["glass"],Rect2(24,17,1232,682))
 paper_mode=false
 txt("列国疆域",93,46,21,PAPER,0,true)
 var tcd=maxf(0.0,float(s.get("tele_cd",0.0))-s.t)
 var tline="传送就绪" if tcd<=0.0 else ("传送冷却 %d 秒"%ceili(tcd))
 txt(("点击城市查看情报    /    M 返回" if observing else "点击已解锁锚点城市右键传送    /    M 返回")+"    ·    "+tline,965,47,13,DIM,2)
 button("close","×",1164,28,38,30,false,false,20)
 draw_rect(Rect2(OVER.position-Vector2(5,5),OVER.size+Vector2(10,10)),Color("0a1a22"),true)
 draw_texture_rect(land,OVER,false)
 for path in small_roads:draw_polyline(path,Color('efd196b5'),1.25)
 draw_texture_rect(sight.texture(),OVER,false)
 for info in borders:
  if not district_known(info):continue
  var col=colour(s.cities[info[1]].f)
  draw_rect(Rect2(chart(info[0].position),info[0].size*OVER.size/SIZE),Color(col,.32))
  for e in info[2]:draw_line(chart(e[0]),chart(e[1]),col,1.25)
 for z in s.spots:
  if not z.seen or z.kind=="camp" or z.sealed or (z.done and z.kind!="nail"):continue
  var p=chart(z.p)
  if z.kind=="nail":actor_icon(2,4,p,.85)
  elif z.kind=="ruin":tile(10,p,.48)
  elif z.kind=="box":continue
  else:abyss_art(p,.42)
 for c in s.cities:
  if not known_city(c):continue
  var p=chart(c.p)
  draw_circle(p,7,Color("05141a"))
  draw_circle(p,5,colour(c.f))
  if anchor_on(c):mark(p.x+9,p.y-6,Color("8fd8ff"),4)
  if c.idx<7 or c.idx==FREE_CITY or chart_hit(c,mouse):
   tag(CAPS[c.idx]+" "+str(c.pop)+"人" if c.f<9 else "废墟",p-Vector2(0,21),colour(c.f),13)
  else:draw_circle(p,2.6,Color("05141a"))
 for u in s.units:
  var p=chart(u.p)
  if u.hp<=0 or not visible_unit(u):continue
  if u.uid==player.uid:
   ring(p,10,PAPER)
   mark(p.x,p.y,GOLD,6)
  elif u.kind=="ruler":mark(p.x+5,p.y+6,colour(u.f),6)
  elif u.kind=="settler":ring(p,7,GOLD)
  elif u.kind=="boss":
   ring(p,11,RED)
   tag(GODS[u.job],p+Vector2(0,19),RED)
  elif u.kind=="officer" and u.f==s.who:mark(p.x,p.y,GOLD,5)
  elif u.kind in ["army","shade"] and visible_unit(u):
   box(p.x-3,p.y-3,6,6,colour(u.f),Color("05141a"))
 # 双层古铜海图框
 draw_rect(Rect2(OVER.position-Vector2(4,4),OVER.size+Vector2(8,8)),Color("b28a52"),false,2.0)
 draw_rect(Rect2(OVER.position-Vector2(8,8),OVER.size+Vector2(16,16)),Color("e0ba6c55"),false,1.0)
 paper_mode=false
 txt("国势",1012,103,19,GOLD)
 txt("城池",1110,103,12,DIM,1)
 txt("好感",1160,103,12,DIM,1)
 txt("联合",1211,103,12,DIM,1)
 for j in 8:
  var y=141+j*55
  draw_style_box(ui["cap"],Rect2(1007,y-23,224,46))
  draw_rect(Rect2(1007,y-23,3,46),colour(j))
  txt(NAMES[j],1020,y,15,colour(j))
  txt(homes(j).size(),1110,y,14,PAPER,1)
  if j==s.who or j==7:txt("—",1160,y,13,DIM,1)
  else:
   var af=affinity(j)
   pill(("%+d"%af) if af!=0 else "0",1160,y,GOLD if af>=0 else RED,12,1)
  if j!=s.who and j<7 and s.n[j].ally:pill("联合",1211,y,JADE,12,1)
  else:txt("—",1211,y,12,DIM,1)
 txt("已宣战 %d 次    正在交战 %d"%[s.fights,s.wars.size()],1008,585,13,DIM)
 txt("悬停城镇查看人口与城名。",1008,612,12,DIM)
 var leg=[["白圈 自己",Color("fff3d8")],["红圈 执政",Color("ff927d")],["紫晶 天钉",Color("ef5cf7")],["石门 遗迹",Color("77e5c7")],["方块 可见部队",Color("ffce78")]]
 var lx=93.0
 for item in leg:
  draw_circle(Vector2(lx+5,668),4.0,item[1])
  txt(item[0],lx+16,668,13,PAPER)
  lx+=font.get_string_size(item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+38.0

# 议政厅。所有任命都由 court 处理，界面只选择候选人和目标城市。
const PORTRAITS=preload("res://art/court.png")
const LEGION=preload("res://art/legion.png")
const COUNCIL_RECT=Rect2(112,53,1056,612)
var chamber=0
var person=-1
var enlisted=false
var district=0
var dossier=0
# 方案 A：全势力统一使用 40×40 像素头像，不再为蒙德单独挂 Sprite2D 立绘（避免画风不一致与遮挡 Tooltip）。
func portrait(i,x,y,w):
 draw_texture_rect_region(PORTRAITS,Rect2(x,y,w,w),Rect2(40*i,0,40,40))
func soldier(i,j,p,k,u=null):
 var fac=clampi(i,0,7)
 var officer=j==7
 var row=1 if j==1 else 0
 if officer:
  draw_set_transform(p,0,Vector2(1,.42))
  draw_arc(Vector2.ZERO,k*13.0,0,TAU,24,Color("ffce78aa"),1.6,true)
  draw_set_transform(Vector2.ZERO)
 var src=Rect2(fac*96,row*96,96,96)
 draw_unit_sheet(TROOPS_TEX,src,p,38.0*k,u)
 if officer:mark(p.x,p.y-42.0*k,GOLD,5)
func cabinet(page_id):
 chamber=page_id
 enlisted=false
 person=-1
 tab=7
 dossier=0
 order=-1
 if s.cities[city].f==s.who:district=city
 pick_city(0)
func pick_city(direction):
 var available=homes(s.who)
 if available.is_empty():
  district=-1
  return
 var index=available.find(s.cities[district]) if district>=0 else -1
 district=available[posmod(maxi(0,index)+direction,available.size())].idx
func post_text(h):
 if h.wounds>0:return "休养 %d 秒"%ceili(h.wounds)
 if h.post==-1:return "在野"
 if not h.ready:return "行军中"
 if h.post==0:return "随行"
 return CAPS[h.city]+" "+court.POSTS[h.post]
func council_page():
 panel(112,53,1056,612)
 paper_mode=false
 draw_style_box(ui["header"],Rect2(124,65,1032,62))
 sigil(11,163,97,40)
 txt("议政厅",194,96,25,Color("fff1cf"),0,true)
 for i in (3 if capital_right() else 2):button("cab"+str(i),["人才列传","城市委托","国策路线"][i],332+143*i,76,134,40,chamber==i,false,16)
 txt("国库  %d 金"%me.r[0],930,96,15,GOLD,2)
 resource_tip(0,Rect2(770,77,165,38))
 button("municipal","市政首页",959,77,104,38,false,false,14)
 button("close","×",1080,77,56,38,false,false,21)
 paper_mode=true
 if chamber==0:talent_page()
 elif homes(s.who).is_empty():
  actor_icon(7,0,Vector2(640,355),2.4)
  txt("尚无领地",640,413,28,GOLD,1,true)
  txt("可前往星渡城按 F 接管，建国后将有本国人才到访。",640,465,17,DIM,1)
  button("capital","前往星渡城",540,517,200,46,false,true)
 elif chamber==1:mandates()
 else:doctrines()
 if show_for>0:toast_bar(flash,690)

func talent_page():
 var available=court.available(false)
 var staff=court.available(true)
 var visible_slots=staff if enlisted else available
 button("pool_list","可招募    "+str(available.size()),140,145,146,40,not enlisted)
 button("staff_list","已招募    "+str(staff.size()),294,145,146,40,enlisted)
 var when="本国人才已全部到访"
 if s.route==2:when="当前路线暂停招募"
 elif s.who==7 and homes(7).is_empty():when="建国后开启招募"
 elif s.open_slots<court.pool.size():when="下一位到访    第 %d 日"%(floori(s.next_arrival/DAY)+1)
 txt(NAMES[s.who]+"    /    第 %d 日    ·    "%(floori(s.t/DAY)+1)+when,1134,165,16,DIM,2)
 draw_style_box(ui["paper_card"],Rect2(140,200,300,438))
 draw_style_box(ui["paper_card"],Rect2(456,200,680,438))
 draw_rect(Rect2(456,200,680,3),colour(s.who))
 if visible_slots.is_empty():
  person=-1
  txt("暂无人选",290,420,19,DIM,1)
  sigil(15,796,333,78)
  txt("尚未招募人才" if enlisted else "静候贤才",796,423,29,GOLD,1,true)
  txt("从可招募名单邀请人才后，在此派任总督。" if enlisted else "新人才到访时会发来消息。招募需支付 60 金。",796,473,17,PAPER,1)
  return
 if person not in visible_slots:
  person=visible_slots[0]
  dossier=0
 for j in visible_slots.size():
  var i=visible_slots[j]
  var y=204+54*j
  var p=court.pool[i]
  var r=Rect2(144,y,292,51)
  hot.append([r,"person"+str(i)])
  draw_style_box(ui["paper_card_hover"] if i==person else (ui["item_hover"] if r.has_point(mouse) else ui["paper_soft"]),Rect2(144,y,292,51))
  if i==person:draw_rect(Rect2(146,y+7,3,37),Color("0f5f5c"))
  portrait(i,154,y+6,39)
  txt(p.name,204,y+25,16,PAPER)
  txt(p.trait_name,421,y+25,15,GOLD,2)
 var d=court.pool[person]
 var h=court.officer(person)
 # 64px 像素头像嵌入深青鎏金八角徽章，保持像素锐利
 var oc=Vector2(542,279)
 var oc_pts=PackedVector2Array()
 for k in 8:oc_pts.append(oc+Vector2.from_angle(PI/8.0+k*PI/4.0)*48.0)
 draw_colored_polygon(oc_pts,Color("0b2832"))
 var oc_line=oc_pts.duplicate()
 oc_line.append(oc_pts[0])
 draw_polyline(oc_line,Color("cfa860"),2.0,true)
 draw_arc(oc,40,0,TAU,40,Color("77e5c74d"),1.2,true)
 portrait(person,510,247,64)
 txt(d.name,621,250,26,PAPER,0,true)
 txt(NAMES[s.who],621,298,14,DIM)
 var namew=font.get_string_size(NAMES[s.who],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
 pill(d.title,621+namew+10,295,GOLD,12,0)
 pill("可招募" if h==null else post_text(h),1108,248,JADE,13,2)
 var bl=wrap_px(d.bio,600,15)
 for li in mini(2,bl.size()):txt(bl[li],486,342+li*22,15,PAPER)
 draw_style_box(ui["paper_soft"],Rect2(484,381,623,80))
 var trw=pill(d.trait_name,498,399,GOLD,13,0)
 txt(d.effect,498+trw+10,399,13,JADE)
 txt("总督  "+court.office_desc(person),498,428,12,PAPER)
 txt("随行  "+court.aura_desc(person),498,447,12,DIM)
 if not enlisted:
  txt("受邀后可随行，也可以派往一座本国城市任总督。",487,490,16,PAPER)
  txt("随行光环作用于主角周围 180px 内友军；总督特质每级效果 +3%。",487,518,14,DIM)
  button("invite","招募    60 金",882,558,224,49,false,me.r[0]>=60,18)
  return
 pick_city(0)
 if district>=0:
  button("backcity","‹",485,470,40,32)
  txt(CAPS[district],631,486,16,PAPER,1)
  button("nextcity","›",735,470,40,32)
  button("post1","派任总督",790,470,160,32,false,true,13)
  button("post0","召回随行",965,470,142,32,false,false,13)
  var other=court.stationed(district)
  var msg="暂无总督" if other==null else other.tag+" · "+post_text(other)
  txt("驻地    "+msg,487,520,14,DIM)
 else:txt("取得本国城市后可派任",487,486,16,DIM)
 box(484,536,624,1,RIM)
 txt("履历   /   Lv.%d"%h.rank,487,556,15,GOLD)
 var need=maxi(1,int(h.rank)*12)
 var exp_ratio=1.0 if h.rank>=5 else clampf(float(h.renown)/60.0,0.0,1.0)
 bar(640,551,150,6,exp_ratio,JADE)
 txt("已满级" if h.rank>=5 else "总督历练 %d / 60"%int(h.renown),800,556,12,DIM)
 button("hprev","‹",1015,545,42,28)
 button("hnext","›",1065,545,42,28)
 for j in 2:
  var idx=dossier*2+j
  if idx<h.history.size():txt(h.history[idx],487,586+j*25,13,PAPER if j==0 else DIM)
func mandates():
 pick_city(0)
 var c=s.cities[district]
 var cities=homes(s.who)
 button("backcity","‹",141,151,43,38)
 txt(CAPS[district],259,169,22,PAPER,1,true)
 button("nextcity","›",332,151,43,38)
 txt("%d / %d 城"%( [cities.find(c)+1,cities.size()]),400,170,15,DIM)
 button("manage","进入城政",507,151,111,38)
 button("staff","任命人才",628,151,111,38)
 button("autoon","全国均衡托管",811,151,155,38)
 button("autooff","全部改为手动",976,151,160,38)
 card(141,207,995,105,"paper_card")
 var officer=court.advisors.get(district)
 if officer!=null:
  draw_style_box(ui["slot"],Rect2(154,219,80,80))
  portrait(officer.pid,162,227,64)
 else:actor_icon(mini(c.f,7),0,Vector2(195,288),1.12)
 txt("暂无主官" if officer==null else officer.tag+"  ·  "+court.POSTS[officer.post],254,238,18,JADE,0,true)
 txt("人口 %d / %d    满意度 %d    城防 %d"%[c.pop,c.cap,c.mood,c.hp],254,277,15,PAPER)
 txt("全国上一日净收支",648,234,14,DIM)
 for i in 4:
  var x=648+121*i
  card(x-4,256,114,38,"paper_soft")
  sigil(i,x+14,275,24)
  resource_tip(i,Rect2(x-4,256,114,38))
  txt("%+.1f"%me.net[i],x+34,275,14,RED if me.net[i]<0 else JADE)
 txt("本城方针",143,340,16,GOLD,0,true)
 txt(("总督按储备与本城需求决策，选手动管理暂停自动下单。" if officer!=null and c.plan!=0 else court.DESC[c.plan]),1135,340,14,DIM,2)
 for i in 7:button("plan"+str(i),court.PLAN[i],141+i*143,364,136,40,c.plan==i)
 card(141,414,995,38,"paper_soft")
 txt("当前执行",156,433,14,DIM)
 var q=c.task
 var msg=c.record
 if q>=0:msg="排程 %d 项   /   任务 %d · %d   /   首项 "%[c.works.size(),work_used(c),capacity(c)]+towns.name(q)
 txt(msg,246,433,15,PAPER)
 card(141,464,218,176,"paper_card")
 txt("全国授权",156,486,16,GOLD,0,true)
 for j in 3:
  var on=[me.levy,me.science,me.guard][j]
  button("auth"+str(j),["税率调整","科技研究","闲军守边"][j]+("  开" if on else "  关"),154,510+40*j,192,34,on,false,14)
 card(372,464,764,176,"paper_card")
 txt("最近政报",388,486,16,GOLD,0,true)
 if me.report.is_empty():txt("开启委托后，官员会在这里说明决策。",388,536,15,DIM)
 for j in mini(4,me.report.size()):
  txt(me.report[j],388,522+j*29,14,PAPER if j==0 else DIM)
func doctrines():
 txt(NAMES[s.who]+"   /   国家发展路线",147,169,21,PAPER,0,true)
 txt("首项立案后锁定路线，三项效果依次叠加。",1130,170,14,DIM,2)
 for i in 2:
  var y=209+i*184
  var adult=me.branch<0 or me.branch==i
  var accent=(GOLD if i==0 else JADE) if adult else DIM
  card(142,y,993,164,"paper_card" if adult else "paper_soft")
  draw_rect(Rect2(145,y+10,4,144),accent)
  txt(["商业繁荣","强军备战"][i],226,y+63,20,accent,1,true)
  pill("可立案" if me.branch<0 else ("执行中" if adult and me.progress<3 else ("已达成" if adult else "锁定")),226,y+104,accent,12,1)
  for j in 3:
   var x=316+274*j
   var done=adult and me.progress>j
   var pending=adult and j==me.progress and me.policy_time>0
   var slot=i*3+j
   if j>0:txt("›",x-15,y+79,24,accent,1)
   card(x,y+14,244,135,"paper_card_sel" if done else ("item" if adult else "paper_soft"))
   txt(court.PATH[slot],x+122,y+39,18,accent if done else PAPER,1,true)
   txt(court.EFFECT[slot],x+122,y+72,14,DIM,1)
   if pending:
    bar(x+22,y+108,200,6,1-me.policy_time/(25.0+15*j),JADE)
    txt("剩余 "+clockstr(me.policy_time),x+122,y+128,13,JADE,1)
   elif adult and me.progress==j:
    button("path"+str(i),"立案  %d 金 · %d 秒"%[70+j*40,25+j*15],x+13,y+93,218,38,false,true,14)
   else:pill("已生效" if done else "尚未解锁",x+122,y+116,JADE if done else DIM,12,1)
 card(142,584,993,42,"paper_soft")
 txt("每项另需 30 木材和 15 矿石。日常国策请在首都市政府调整。",158,605,14,DIM)
 txt("储备   %d 木   %d 矿"%[me.r[2],me.r[3]],1118,605,15,GOLD,2)

func deliberate(key,v):
 var h=court.officer(person)
 pick_city(0)
 match key:
  "pool_list","staff_list":
   enlisted=key=="staff_list"
   person=-1
   dossier=0
  "invite":
   if not enlisted and court.hire(person):
    enlisted=true
    dossier=0
  "capital":player.dest=s.cities[FREE_CITY].p;follow=true;tab=-1
  "look":
   if h!=null:focus(h.p)
  "backcity":pick_city(-1)
  "nextcity":pick_city(1)
  "hprev":dossier=maxi(0,dossier-1)
  "hnext":
   if h!=null:dossier=mini(dossier+1,int((h.history.size()-1)/2.0))
  "manage":
   if observing and district>=0 and s.cities[district].f==s.who:
    city=district;hall=city;watching=city;tab=0;sub=0
   elif district==hall:tab=0;sub=0
   else:hint("请亲自前往该城市的市政府")
  "staff":
   var cur=court.stationed(district)
   enlisted=not court.heroes.is_empty()
   person=cur.pid if cur!=null else -1
   chamber=0
   dossier=0
  "autoon":court.all_plans(1)
  "autooff":court.all_plans(0)
  _:
   if key.begins_with("cab"):chamber=v;enlisted=false;person=-1;dossier=0
   elif key.begins_with("person"):person=v;dossier=0
   elif key.begins_with("post") and enlisted:court.assign(h,v,district);dossier=0
   elif key.begins_with("path"):court.choose_path(s.who,v)
   elif key.begins_with("plan"):court.set_plan(s.cities[district],v)
   elif key.begins_with("auth"):
    var field=["levy","science","guard"][v]
    me[field]=not me[field]
    if field=="guard" and me.guard:
     for u in troops(s.who):
      if u.order==0:u.manual=false

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()

func shutdown():
 set_process_input(false)
 set_process(false)
 music.stop()
 for p in taps:p.stop()
 await get_tree().create_timer(.15).timeout
 get_tree().quit()



var tiles=preload("res://art/district.png")
var aiming=false
var hall=-1
var options=[]
var equip_id=-1
var ruin_id=0
func tile(i,p,k):
 draw_texture_rect_region(tiles,Rect2((p-Vector2(32,54)*k).round(),Vector2(64,64)*k),Rect2((i%8)*64,floori(i/8.0)*64,64,64))
func field_art():
 for z in s.fields:
  var c=colour(z.e)
  var p=point(z.p)
  var t=clampf((s.t-z.start)/(z.stop-z.start),0,1)
  var r=zoom*z.r
  if z.kind=="crown":
   p=point(player.p)-Vector2(0,47*zoom)
   for i in 5:mark(p.x+(i-2)*8,p.y+abs(i-2)*2,c,5)
   continue
  if z.kind=="storm":p=point(player.p)
  if z.kind.begins_with("b_"):
   var prog=clampf((s.t-z.start)/maxf(0.01,z.stop-z.start),0.0,1.0)
   var rc=Color("ff5a4a")
   draw_circle(p,r,Color(rc,.10+.14*prog))
   ring(p,r,Color(rc,.62+.38*prog))
   draw_arc(p,r*(0.30+0.70*prog),0,TAU,48,Color(1,.42,.34,.88),2.0,true)
   for i in 8:
    var q=p+Vector2.from_angle(i*TAU/8.0+s.t*1.7)*r
    mark(q.x,q.y,Color(1,.46,.36,.9),3)
   if z.kind=="b_death":
    var dv=z.get("dir",Vector2.RIGHT)
    var e=p+dv*r
    draw_line(p,e,Color(rc,.34+.34*prog),maxf(2.0,r*.12))
    mark(e.x,e.y,PAPER,5)
   elif z.kind=="b_cube":
    var hw=r*.44
    draw_rect(Rect2(p.x-hw,p.y-hw,hw*2,hw*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-hw,p.y-hw,hw*2,hw*2),Color(1,.64,.46,.92),false,2.0)
    draw_line(p-Vector2(hw,0),p+Vector2(hw,0),Color("ffd0a0aa"),1.5)
    draw_line(p-Vector2(0,hw),p+Vector2(0,hw),Color("ffd0a0aa"),1.5)
   elif z.kind=="b_ray":
    var bw=58.0*zoom
    draw_rect(Rect2(p.x-r,p.y-bw,r*2,bw*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-bw,p.y-r,bw*2,r*2),Color(rc,.16+.20*prog),true)
    draw_rect(Rect2(p.x-r,p.y-bw,r*2,bw*2),Color(1,.58,.42,.86),false,1.6)
    draw_rect(Rect2(p.x-bw,p.y-r,bw*2,r*2),Color(1,.58,.42,.86),false,1.6)
    draw_circle(p,bw,Color(1,.72,.5,.28))
   if z.stop-s.t>0.02 and zoom>.25:
    tag("%.1f"%maxf(0.0,z.stop-s.t),p-Vector2(0,r+14),Color("ffb4a4"),13)
   continue
  if z.kind=="seed":
   mark(p.x,p.y,INK,10)
   mark(p.x,p.y,c,8)
   ring(p,r*t,c)
   continue
  draw_circle(p,r,Color(c,.19))
  ring(p,r,c)
  for i in 9:
   var q=p+Vector2.from_angle(i*TAU/9+s.t*2)*r*(.83+.10*sin(time*4+i))
   mark(q.x,q.y,c,4)
  if z.kind in ["leap","meteor","arrow","nova"]:
   var a=p-Vector2(105,460) if z.kind in ["nova","meteor"] else point(z.from)
   var q=a.lerp(p,t)
   if z.kind=="arrow":
    flight(a,p,t,zoom*minf(180,z.from.distance_to(z.p)*.32),c,false,1.7)
    continue
   if z.kind=="leap":
    q.y-=150*sin(t*PI)
    draw_hero_sprite(5,q,zoom*1.28)
   draw_line(q,q+a.direction_to(p)*-48,Color(c,.7),8)
   draw_circle(q,16 if z.kind=="meteor" else 7,c)
   mark(q.x,q.y,PAPER,6)
func combat_art():
 for z in s.shots:
  if z.get("rocket",false):
   var q=point(z.aim)
   var t=clampf(z.age/z.travel,0,1)
   var pos_=point(z.p)-Vector2(0,(20*(1-t)+4*z.height*t*(1-t))*zoom)
   draw_circle(q,32*zoom,Color("ff542e50"))
   ring(q,32*zoom,RED)
   var velocity=z.aim-z.origin+Vector2(0,20-4*z.height*(1-2*t))
   sprite91(7,pos_,34*zoom,false,velocity.angle()+PI*.5)
   continue
  var offset=Vector2(0,12*zoom)
  flight(point(z.origin)-offset,point(z.aim)-offset,z.age/z.travel,z.height*zoom,colour(z.e) if z.e>=0 else PAPER,z.bomb,1.0)
 for z in battle.visuals:
  var p=point(z[0])
  if not Rect2(-300,-300,1880,1320).has_point(p):continue
  var t=clampf((s.t-z[4])/z[5],0,1)
  var c=Color(colour(z[2]),1-t)
  if z[3]=="超载":overload_art(p,t,z[1]*zoom)
  elif z[3]=="弧":
   var q=point(z[6])
   var mid=(p+q)*.5+Vector2(6,-12)
   draw_polyline(PackedVector2Array([p,mid,q]),c,3)
  elif z[3]=="斩":
   var angle=z[6].angle()+t*1.4-.7
   draw_arc(p,z[1]*zoom*(.62+.38*t),angle-1.12,angle+1.12,9,c,5)
   if s.units.size()>330 and z[1]<45:continue
   draw_arc(p,z[1]*zoom*(.55+.38*t),angle-.88,angle+.88,20,Color(PAPER,1-t),2)
  else:
   if s.units.size()>330 and z[1]<=20:
    draw_arc(p,z[1]*zoom*t,0,TAU,9,c,1.8)
    continue
   draw_circle(p,z[1]*zoom*t,Color(c,.24*(1-t)))
   ring(p,z[1]*zoom*t,c)
 for z in battle.labels:
  var p=point(z[0])-Vector2(0,52*(s.t-z[3]))
  txt(z[1],p.x+1,p.y+2,17,INK,1)
  txt(z[1],p.x,p.y,17,colour(z[2]),1)
 for z in battle.reactions:
  var age=s.t-z[3]
  var p=point(z[0])-Vector2(0,32*zoom+21+age*30+21*z[4])
  if not Rect2(-60,40,1400,690).has_point(p):continue
  var alpha=clampf((1.35-age)*3,0,1)
  box(p.x-23,p.y-11,46,22,Color(INK,.86*alpha))
  txt(z[1],p.x,p.y,15,Color(colour(z[2]),alpha),1,true)
 # Q 技能瞄准提示改由 aim_overlay() 在 HUD 之后绘制，避免被右侧按钮遮挡。

func garrison(c):
 var n=0
 for u in around(c.p):
  if u.kind=="army" and u.f==c.f and territory(u.p)==c.idx:n+=1
 return n
func interactions():
 var a=[]
 for c in s.cities:
  if c.f==9:continue
  if c.p.distance_to(player.p)<=TOUCH:a.append([CAPS[c.idx]+" · 市政府","hall",c.idx])
  if c.build[5] and player.p.distance_to(c.p)<=radius(c)+TOUCH and (c.f==8 or not enemy(c.f,s.who)):
   for j in c.plots.size():
    if c.plots[j]==5 and plot(c,j).distance_to(player.p)<=TOUCH:a.append([CAPS[c.idx]+" · 兵营","army",c.idx])
 for u in around(player.p):
  if u.hp<=0 or u.p.distance_to(player.p)>TOUCH:continue
  if u.kind=="army" and friend(u.f,s.who) and not enemy(u.f,s.who):a.append([NAMES[u.f]+" · "+soldier_name(u)+"  #"+str(u.uid)+("  已编队" if u.member else ""),"unit",u.uid])
  if u.kind=="scholar" and u.f==s.who:a.append(["学者  #"+str(u.uid),"scholar",u.target])
 for z in s.spots:
  if not z.seen or z.kind in ["camp","abyss"] or z.sealed or (z.done and (z.kind!="nail" or s.era<4)):continue
  if z.p.distance_to(player.p)<=TOUCH:a.append([site_name(z),"spot",z])
 return a
func use_near():
 if player.ice>s.t:hint("冻结中");return
 options=interactions()
 aiming=false
 player.dest=player.p
 page=0
 if options.is_empty():hint("请靠近市政府、兵营、友军或探索地点。魔物巢穴需战斗摧毁。")
 elif options.size()==1:pick(options[0])
 else:tab=9
func pick(a):
 var idx=a[2]
 hall=-1
 match a[1]:
  "hall":
   hall_section=0
   hall=idx
   city=idx
   ruin_id=city%7
   reconcile(s.cities[city].f)
   tab=8
  "army":city=idx;sub=1;tab=0
  "unit":outfit([by_id[idx]],true)
  "scholar":ruin_id=idx;tab=12
  "spot":
   if idx.kind=="ruin":ruin_id=idx.i;tab=12
   else:tab=-1;interact(idx)
 chime(2)
func choices():
 heading("选择交互对象    /    %d"%options.size())
 for j in 8:
  var i=page*8+j
  if i<options.size():button("pick"+str(j),options[i][0],333,161+j*42,613,36)
 if page>0:button("backopts","上一页",333,507,112)
 if page*8+8<options.size():button("moreopts","下一页",834,507,112)
func hall_access(c):
 return hall==c.idx and city==hall and (c.f==s.who if observing else c.p.distance_to(player.p)<=TOUCH)
func capital_right():
 if hall<0 or city!=hall:return false
 var cs=homes(s.who)
 var c=s.cities[city]
 if not hall_access(c):return false
 if cs.is_empty():return city<7 and c.f<7 and not enemy(c.f,s.who)
 return seat(s.who)==c.p
func production_tip(c,r):
 if not r.has_point(mouse):return
 var n=c.build[1]+c.build[2]
 inspect_number(r,"日生产力   %.2f"%industry.power(c),[
  "基础 15    人口 +%.2f"%(.25*mini(c.pop,40)),
  "工业在岗贡献 +%.2f"%industry.average(c),
  "满意度 ×%.2f    发展方向 ×%.2f"%[industry.mood(c),1.15 if c.focus==2 else 1.0],
  "产业规模 ×%.2f"%(1.15 if n>=6 else (1.1 if n==5 else 1.0)),
  "本城独立结算，影响施工和练兵。"])
func city_metrics(c,x,y,w):
 var own=c.f==s.who
 var values=["%d/%d"%[c.pop,c.cap],"%d"%c.mood,"%d"%c.stock[1],"%d"%c.hp,"%.1f"%industry.power(c)]
 var step=w/5.0
 for j in 5:
  var left=x+step*j
  var rect=Rect2(left+3,y,step-6,58)
  if paper_mode:draw_style_box(ui["paper_card_hover"] if rect.has_point(mouse) else ui["paper_card"],rect)
  else:draw_style_box(ui["cap_h"] if rect.has_point(mouse) else ui["cap"],rect)
  sigil([5,6,1,7,4][j],left+25,y+29,30)
  txt(["人口","满意度","存粮","城防","日生产力"][j],left+43,y+16,12,DIM)
  txt(values[j],left+43,y+40,17,JADE if rect.has_point(mouse) else PAPER)
  if not rect.has_point(mouse) or c.f>=8:continue
  match j:
   0:inspect_number(rect,"人口  %d / %d"%[c.pop,c.cap],["待业 %d   通勤 %d   休息 %d"%[idle(c),c.commute,c.rest],"人口增长  %.1f / %.1f"%[c.birth,threshold(c.pop)],"上日新增 %d 人    觉醒 %d 人"%[c.newborn,c.eyes]])
   1:inspect_number(rect,"满意度  %d / 100"%c.mood,["生产力修正 ×%.2f"%industry.mood(c),"人口增长系数 %.0f%%"%(growth_rate(c)*100),"税收政策与粮食供给会影响满意度。"])
   2:
    var out=army_rations(c)
    var eats=c.pop+trade.extras(c.f,c.idx)
    inspect_number(rect,"粮食储备  %.1f"%c.stock[1],["每日收成 %.1f"%harvest(c),"民用 −%d    军粮 −%d"%[eats,out],"预计净粮 %+.1f"%(harvest(c)-eats-out),"上日增长用粮 %.1f"%c.invested])
   3:inspect_number(rect,"城防  %d / %d"%[c.hp,c.maxhp],["城墙等级  %d"%c.build[4],"驻军 %d 队"%garrison(c),"军营名额 %d / %d（含在训）"%[slots_used(c),beds(c)] if own else ""])
   4:production_tip(c,rect)
func municipal():
 var c=s.cities[city]
 var own=c.f==s.who
 var visitor=s.who==7 and homes(7).is_empty() and c.f<7 and not enemy(c.f,7)
 var cap=capital_right()
 heading(CAPS[city]+"   ·   市政厅")
 paper_mode=false
 txt(("首都" if cap else "城镇")+"  /  "+(industry.title(c) if industry.title(c)!="" else industry.MODES[c.focus]) if own else NAMES[c.f],896,116,14,Color("9ff0df"),2)
 paper_mode=true
 city_metrics(c,327,154,626)
 box(327,221,625,1,RIM)
 if c.f==8:
  card(329,264,621,196,"paper_card")
  txt("无主之城    /    交付 80 金和 30 粮可接管城市。",640,320,17,DIM,1)
  button("found","和平接管",346,386,184,44,false,true)
  button("equipment_shop","装备交易",546,386,184,44)
  button("cabinet","人才列传",746,386,188,44)
  return
 if enemy(s.who,c.f):
  card(360,316,560,120,"paper_card")
  txt("交战中，暂停访问。",640,376,18,RED,1)
  return
 if not own:
  card(329,240,621,268,"paper_card")
  txt("来访事务",640,270,20,JADE,1,true)
  button("market","国家贸易",344,308,190,46)
  button("equipment_shop","装备交易",545,308,190,46)
  button("cabinet","议政厅与委托",746,308,190,46)
  if visitor:button("sponsor_visit","资助学者",431,376,199,42)
  if cap:button("envoys","信使与七国会议",647,376,199,42,false,true)
  if s.who==7 and homes(7).is_empty():
   if visitor and c.idx<7:button("lobby","游说联军",431,428,199,38,false,true,14)
   button("capital","前往星渡城接管（80 金 30 粮）",640 if visitor and c.idx<7 else 431,428,270 if visitor and c.idx<7 else 415,38,false,true,13)
  txt("无领地时可借访友邦首都派遣信使。",640,486,14,DIM,1)
  return
 for j in 4:
  var y=245+61*j
  button("hall_"+str(j),"      "+["城建民生","军务拓城","商贸财政","国政人才"][j],329,y,166,49,j==hall_section,false,16)
  sigil([8,13,12,9][j],359,y+24,29)
 var actions=[]
 match hall_section:
  0:
   actions=[["sub0","城市建设","安排新建筑与升级"],["v:focus","发展方向",industry.MODES[c.focus]],["sub3","人口与税收","分配劳力，调整税率"],["sub2","科研与学者","研究技术，派遣学者"]]
  1:
   if c.build[5]>0:actions.append(["local_training","训练士兵","已用名额 %d / %d"%[slots_used(c),beds(c)]])
   var label="名额已满" if slots_used(c)>=beds(c) else ("金币不足" if me.r[0]<MERC_PRICE else "立即驻防")
   actions.append(["hire_guard","雇佣步兵","%d 金   ·   "%MERC_PRICE+label])
   actions.append(["charter","组建拓城队","携带人口和物资建城"])
  2:actions=[["market","市政市场","安排商队和国家贸易"],["equipment_shop","装备交易","买卖武器、防具和箭矢"],["finance","国家财政","查看收支与商路"]]
  3:
   actions=[["cabinet","议政厅","招募人才，委托城市"]]
   if cap:actions.append_array([["policies","国策与路线","调整国家发展路线"],["envoys","信使与会议","派遣信使，召集七国"]])
   else:txt("国策与信使仅在首都市政厅办理。",541,343,15,DIM)
 for j in actions.size():
  var a=actions[j]
  var y=245+j*61
  var r=Rect2(514,y,436,49)
  hot.append([r,a[0]])
  card(514,y,436,49,"item_hover" if r.has_point(mouse) else "item")
  txt(a[1],534,y+24,17,JADE)
  txt(a[2],904,y+24,13,DIM,2)
  txt("›",928,y+22,22,GOLD,1)
  if a[0]=="hire_guard":inspect_number(r,"雇佣步兵",["立刻到岗，不占人口，需一个驻军名额。","每日维护 6 金、3 粮。"])
 card(329,504,621,46,"paper_soft")
 txt("全国储备",344,527,14,DIM)
 for j in 4:
  var x=448+j*126
  sigil(j,x,527,25)
  txt(str(int(me.r[j])),x+22,527,16,PAPER)
  resource_tip(j,Rect2(x-16,508,116,38))
func policies():
 heading("首都    /    国策")
 header_btn("municipal","市政首页",760,136)
 card(328,162,622,158,"paper_card")
 txt("选择全国日常施政重心",344,184,14,DIM)
 for j in 7:button("policy"+str(j),FOCUS[j],340+j%4*152,202+floori(j/4.0)*52,144,42,me.policy==j)
 card(328,334,622,64,"paper_soft")
 txt(["不额外调整生产。","农场增产 25%，更易达到增长门槛。","征兵加速，生产效率降低。","商队售价提高。","增产矿石，农业效率下降。","提高满意度。","征兵加速，满意度持续下降。"][me.policy],344,366,16,GOLD)
 button("doctrine","进入国策路线",328,418,224,46,false,true)
func scholar_controls(c):
 card(328,368,622,102,"paper_card")
 txt("遗迹成果  %d     世界论文  %d     学界里程碑 %d/3"%[s.results,s.papers,int(s.get("paper_tier",0))],342,390,14,GOLD)
 inspect_number(Rect2(328,368,622,36),"遗迹成果",["每名在岗学者每秒提交 1 篇。","每 20 篇本国成果可获得 1 份证据。","世界论文 100 / 250 / 500 篇触发全提瓦特回响。"])
 var known=known_ruins()
 if known.is_empty():txt("尚未发现古龙遗迹。亲自前往远离首都的荒野探索。",342,434,15,JADE)
 else:
  if ruin_id not in known:ruin_id=known[0]
  button("cycle_ruin",NAMES[ruin_id]+"遗迹  ›",342,414,138,40)
  button("scholar","平民转学者并派遣  200 金",488,414,236,40,false,true)
  button("inspect","进度与召回",732,414,204,40)
 card(328,480,622,42,"paper_soft")
 txt("工业满级可生产元素结晶（每座在岗冶矿厂每 5 天产出 1 枚）。",342,501,14,JADE)
 inspect_number(Rect2(328,480,622,42),"元素结晶",["每座在岗冶矿厂每 5 天产出 1 枚。"])
func ruin_view():
 heading(NAMES[ruin_id]+"    /    古龙遗迹")
 if hall>=0:header_btn("municipal","市政首页",760,136)
 card(328,158,622,174,"paper_card")
 tile(10,Vector2(414,302),2.4)
 var msg="尚未派出学者，请前往市政府。"
 for u in s.units:
  if u.kind=="scholar" and u.f==s.who and u.target==ruin_id:
   msg="返程中" if u.back else ("研究中  ·  每秒 1 篇" if u.p.distance_to(u.dest)<3 else "赶路中  ·  剩余 %d"%u.p.distance_to(u.dest))
   if not u.back:button("recall","召回学者",770,276,156,36)
 txt(msg,524,196,17,PAPER)
 txt("本方成果 %d    /    世界论文 %d"%[s.results,s.papers],524,238,16,JADE)
 bar(524,262,396,8,s.results/40.0,GOLD)
 for j in 2:
  var y=350+52*j
  card(328,y,622,44,"item" if s.results>=20*(j+1) else "paper_soft")
  pill("%d 篇"%((j+1)*20),342,y+22,JADE if s.results>=20*(j+1) else DIM,12,0)
  txt(["破界刃    精通 +55，强化对天理军的伤害","星幕甲    降低天理军造成的伤害"][j],412,y+22,15,JADE if s.results>=20*(j+1) else DIM)

func crystal_view():
 heading("结晶工坊")
 # 顶部结晶横幅
 draw_style_box(ui["paper_card"],Rect2(329,154,618,58))
 draw_rect(Rect2(332,166,3,34),Color("0f5f5caa"))
 txt("元素结晶",348,172,12,GOLD)
 txt(str(s.crystals),348,200,24,JADE)
 txt("来自宝箱、巢穴、耕地机与满级工业；在此消耗获得长期作战收益。",446,184,12,DIM)
 var cw=303.0
 var ch=150.0
 # 1 定向觉醒
 var x=329.0
 var y=222.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(11,x+26,y+27,28)
 txt("定向觉醒神之眼",x+46,y+27,15,GOLD)
 txt("为所选或首支未觉醒部队定向觉醒",x+14,y+56,12,DIM)
 txt("+45 生命上限，普攻附带元素",x+14,y+73,12,DIM)
 txt("消耗 30 结晶",x+14,y+112,13,JADE)
 var target=null
 for u in troops(s.who):
  if not u.vision and (u.uid==selected or target==null):target=u
 button("crystal_awaken",("觉醒  #"+str(target.uid)) if target!=null else "暂无可觉醒单位",x+164,y+104,126,32,target!=null,s.crystals>=30 and target!=null,13)
 # 2 元素箭
 x=644.0
 y=222.0
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(2,x+26,y+27,26)
 txt("合成元素箭",x+46,y+27,15,GOLD)
 txt("5 结晶 / 支 · 供弓兵或英雄使用",x+14,y+52,12,DIM)
 for i in 4:
  var it=6+i
  var bx=x+12+(i%2)*141
  var by=y+68+floori(i/2.0)*37
  button("crystal_arrow:"+str(it),ITEMS[it]+" ×%d"%s.bag[it],bx,by,132,31,s.bag[it]>0,false,13,s.crystals<5)
 # 3 西风淬炼
 x=329.0
 y=384.0
 var wf=int(s.get("wf_rank",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(0,x+26,y+27,26)
 txt("西风淬炼",x+46,y+27,15,GOLD)
 txt("每级：西风武器攻击 +6、西风甲防御 +6",x+14,y+56,12,DIM)
 txt("需至少持有一件西风装备",x+14,y+74,12,DIM)
 for k in 3:draw_circle(Vector2(x+22+k*18,y+112),5.0,GOLD if k<wf else Color("c9b48d"))
 txt("Lv.%d / 3"%wf,x+72,y+112,12,DIM)
 button("crystal_forge","淬炼 · 12",x+168,y+98,122,34,wf>=3,false,13,s.crystals<12 or wf>=3)
 # 4 天理抗性
 x=644.0
 y=384.0
 var ward=int(s.get("ward",0))
 draw_style_box(ui["paper_card"],Rect2(x,y,cw,ch))
 sigil(7,x+26,y+27,26)
 txt("天理抗性",x+46,y+27,15,GOLD)
 txt("每级：己方受到天理阵营伤害 −7%",x+14,y+56,12,DIM)
 txt("当前减免 %d%%"%((ward*7)),x+14,y+74,12,DIM)
 for k in 3:draw_circle(Vector2(x+22+k*18,y+112),5.0,GOLD if k<ward else Color("c9b48d"))
 txt("Lv.%d / 3"%ward,x+72,y+112,12,DIM)
 button("crystal_ward","强化 · 20",x+168,y+98,122,34,ward>=3,false,13,s.crystals<20 or ward>=3)

func has_wind_gear():
 for j in WINDS:
  if s.bag[j]>0:return true
 for u in s.units:
  if u.hp>0 and u.f==s.who and u.kind in ["hero","army"]:
   for it in u.gear:
    if it in WINDS:return true
 return false

const INFO=["攻击 +13","防御 +27","","移速 +20%","攻击 +23 · 精通 +55 · 破界","防御 +27 · 抵御天理军","弓兵 · 火元素攻击","弓兵 · 水元素攻击","弓兵 · 冰元素攻击","弓兵 · 雷元素攻击","部队移速 +35%","攻击 +28","攻击 +28","","防御 +42"]
func market():
 var c=s.cities[city]
 heading("市政市场    /    "+CAPS[city])
 header_btn("municipal","市政首页",760,136)
 if c.f==s.who:button("market","自动商路",330,156,107,36,sub==4)
 button("manual_trade","资源买卖",443,156,107,36,sub==0)
 button("equipment_shop","装备交易",556,156,107,36,sub==1)
 pill("%.1f 金"%me.r[0],948,174,GOLD,13,2)
 resource_tip(0,Rect2(827,156,122,36))
 if sub==4:
  routes_panel(c)
  return
 if sub==0:
  orders_panel(c)
  return
 button("shop_next","基础装备  ›" if shop_page else "箭矢与坐骑  ›",682,156,127,36,false,false,13)
 for row in 5:
  var j=row+6 if shop_page else BASICS[row]
  var y=206+row*58
  var r=Rect2(328,y,622,50)
  card(328,y,622,50,"item_hover" if r.has_point(mouse) else "item")
  if j<6:tile(16+j,Vector2(358,y+46),.80)
  elif j<10:
   var col=colour([5,4,6,2][j-6])
   draw_line(Vector2(348,y+34),Vector2(370,y+12),col,3)
   draw_line(Vector2(358,y+12),Vector2(371,y+12),col,3)
   draw_line(Vector2(371,y+11),Vector2(371,y+24),col,3)
  else:pill("骑",358,y+25,GOLD,13,1)
  txt(ITEMS[j],388,y+17,15,PAPER)
  txt(INFO[j],388,y+37,12,DIM)
  inspect_number(r,ITEMS[j],[INFO[j],"购入 %d 金    出售 %d 金"%[COSTS[j],int(COSTS[j]/2)]])
  if j in [4,5] and s.results<(j-3)*20:
   pill("需遗迹成果 %d"%((j-3)*20),936,y+25,GOLD,12,2)
   continue
  txt("×%d"%s.bag[j],665,y+25,15,JADE)
  button("buy"+str(j),"购入 "+str(COSTS[j]),705,y+6,114,38)
  button("sell"+str(j),"出售 "+str(COSTS[j]/2),829,y+6,114,38)
 txt("I 打开自己的装备栏，靠近友军按 F 分配装备。",331,528,14,GOLD)
func equipment():
 var u=by_id.get(equip_id)
 if u==null:return
 heading("个人物品栏    /    装备")
 card(328,154,622,38,"paper_soft")
 txt("生命 %d / %d      精通 %d      护盾 %d     附着 %s"%[u.hp,u.maxhp,battle.mastery(u),u.shield,ELE[u.mark] if u.mark>=0 else "无"],342,173,15,JADE)
 for j in 3:
  var y=204+j*66
  var it=u.gear[j]
  var label=["武器","铠甲","战靴"][j]
  card(328,y,622,56,"paper_card")
  pill(label,342,y+28,GOLD,13,0)
  if it>=0:
   if it>=11:sprite91(it+1,Vector2(420,y+28),37)
   else:tile(16+it,Vector2(420,y+50),.85)
   txt(ITEMS[it],456,y+20,15,PAPER)
   txt(INFO[it],456,y+40,12,DIM)
   inspect_number(Rect2(394,y,420,56),ITEMS[it],[INFO[it]])
   button("remove"+str(j),"卸下",844,y+9,96,38)
  else:txt("未装备",412,y+28,15,DIM)
 card(328,408,622,114,"paper_soft")
 for i in BASICS.size():
  var j=BASICS[i]
  inspect_number(Rect2(336+i*122,418,116,38),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,418,116,38,s.bag[j]>0,false,13)
 for i in WINDS.size():
  var j=WINDS[i]
  inspect_number(Rect2(336+i*122,468,116,38),ITEMS[j],[INFO[j]])
  button("wear"+str(j),ITEMS[j]+" ×"+str(s.bag[j]),336+i*122,468,116,38,s.bag[j]>0,false,13)
 pill("西风两件 · 移速 ×1.3" if wild.set_bonus(u) else "西风两件可加速 30%",828,487,JADE if wild.set_bonus(u) else DIM,12,1)
 txt("防御 %d  ·  元素箭与战马在编队中分配  ·  西风系列仅由宝箱产出"%wild.defense(u),331,539,13,DIM)
var shop_page=false
var gear_ids=[]
var gear_page=0
var gear_slot=-1
var nearby_unit=false
func outfit(team,nearby=false):
 if team.is_empty():
  hint("没有可装备的士兵，请先选择部队")
  return
 gear_ids=team.map(func(u):return u.uid)
 equip_id=gear_ids[0]
 gear_page=0
 nearby_unit=nearby
 gear_slot=-1
 tab=15
func options_for(u,k):
 if k==1:return [1,5,14]
 if k==2:return [10]
 if k==3:return [6,7,8,9] if u.job==1 else []
 return [0,4,12] if u.job==1 else [0,4,11]
func put_item(u,k,item):
 if u==null or k<0 or k>=u.gear.size():return
 if item!=-1 and (item not in options_for(u,k) or s.bag[item]<=0):
  hint("西风装备只能通过宝箱获得" if item>=11 else "请先在市政市场的装备交易页购买")
  return
 if u.gear[k]>=0:s.bag[u.gear[k]]+=1
 u.gear[k]=item
 if item>=0:s.bag[item]-=1
func loadout():
 heading("军备选配    /    %d 队"%gear_ids.size())
 var current=by_id.get(equip_id)
 if current==null:return
 if nearby_unit:header_btn("assist","离开编队" if current.member else "协战 · 加入编队",742,154,current.member,true)
 elif gear_ids.size()>5:
  header_btn("gear_prev","上一页",722,82)
  header_btn("gear_next","下一页",813,82)
 txt("部队   ·   驻地",333,166,14,DIM)
 for j in 4:txt(["武器","坐骑","防具","弓箭"][j],576+106*j,166,14,GOLD,1)
 for j in 5:
  var index=gear_page*5+j
  if index>=gear_ids.size():break
  var u=by_id.get(gear_ids[index])
  if u==null:continue
  var y=183+j*47
  var base=CAPS[u.base] if u.base>=0 and s.cities[u.base].f==u.f else "在野"
  card(329,y,188,42,"paper_card_sel" if equip_id==u.uid else "item")
  txt(soldier_name(u)+"  #"+str(u.uid),339,y+12,14,PAPER)
  txt(base+"   Lv."+str(u.get("level",1)),339,y+31,12,DIM)
  inspect_number(Rect2(329,y,188,42),soldier_name(u),["驻地   "+base,"生命  %d / %d"%[u.hp,u.maxhp],"攻击 %d    防御 %d"%[battle.army_damage(u),wild.defense(u)],"精通 %d    护盾 %d"%[battle.mastery(u),u.shield],"服役经验 %d"%u.xp])
  for i in 4:
   if i==3 and u.job!=1:
    txt("—",894,y+20,14,DIM,1)
    continue
   var k=[0,2,1,3][i]
   var it=u.gear[k]
   button("slot_%d_%d"%[u.uid,k],ITEMS[it] if it>=0 else "＋",525+i*106,y,101,41,u.uid==equip_id and gear_slot==k,false,15)
   if it>=0 and Rect2(525+i*106,y,101,41).has_point(mouse):mouse_tip=INFO[it]
 var lv=current.get("level",1)
 var exp_text="满级" if lv==8 else "%d/%d"%[current.xp,lv*15]
 card(329,420,620,34,"paper_soft")
 txt("生命 %d/%d    攻击 %d    防御 %d    精通 %d    经验 %s"%[current.hp,current.maxhp,battle.army_damage(current),wild.defense(current),battle.mastery(current),exp_text],340,437,14,JADE)
 inspect_number(Rect2(329,420,620,34),soldier_name(current),["护盾 %d    士气 %d    补给 %d"%[current.shield,current.morale,current.food],"等级 %d    经验 %s"%[lv,exp_text]])
 if gear_slot==-1:
  txt("点击槽位更换装备。正规军需回到本国城内解散。",332,501,14,DIM)
  if current.f==s.who:button("dismiss_one","解散该单位",795,481,151,40)
  return
 var items=options_for(current,gear_slot)
 txt("背包    /    "+["武器","防具","坐骑","弓箭"][gear_slot]+"     ·     替换时原装备自动归还",332,471,13,GOLD)
 for i in items.size():
  var it=items[i]
  button("put_"+str(it),ITEMS[it]+" ×"+str(s.bag[it]),329+i*131,494,125,40,s.bag[it]>0,false,14)
  inspect_number(Rect2(329+i*131,494,125,40),ITEMS[it],[INFO[it]])
 button("put_-1","卸下",870,494,78,40)
func extra(key,v,c):
 if key=="lobby":lobby(c);return true
 if key=="formation_cycle":
  s.formation=(int(s.get("formation",0))+1)%3
  hint("编队阵型切换："+["均衡阵","护卫方阵","散兵抗爆阵"][s.formation])
  return true
 if key=="crystal":open(29);return true
 if tab==29 and key.begins_with("crystal_"):
  match key:
   "crystal_awaken":
    if s.crystals<30:hint("元素结晶不足（需 30）");return true
    var target=null
    for u in troops(s.who):
     if not u.vision and (u.uid==selected or target==null):target=u
    if target==null:hint("暂无未觉醒的己方部队");return true
    s.crystals-=30
    awaken(target)
    hint("已为 "+target.tag+" 觉醒"+ELE[target.element]+"元素神之眼")
    chime(2)
   "crystal_arrow:6","crystal_arrow:7","crystal_arrow:8","crystal_arrow:9":
    var idx=int(key.get_slice(":",1))
    if s.crystals<5:hint("元素结晶不足（需 5）");return true
    s.crystals-=5
    s.bag[idx]+=1
    hint("合成 "+ITEMS[idx]+" ×1")
    chime(2)
   "crystal_forge":
    if int(s.get("wf_rank",0))>=3:hint("西风装备已淬炼至上限");return true
    if s.crystals<12:hint("元素结晶不足（需 12）");return true
    if not has_wind_gear():hint("需要至少持有一件西风装备");return true
    s.crystals-=12
    s.wf_rank=int(s.get("wf_rank",0))+1
    hint("西风淬炼 +%d：西风武器攻击 +6，西风甲防御 +6"%s.wf_rank)
    chime(2)
   "crystal_ward":
    if int(s.get("ward",0))>=3:hint("天理抗性已达上限");return true
    if s.crystals<20:hint("元素结晶不足（需 20）");return true
    s.crystals-=20
    s.ward=int(s.get("ward",0))+1
    hint("天理抗性 +%d%%（减免天理阵营伤害）"%(s.ward*7))
    chime(2)
   _:pass
  return true
 if key=="gear_group":outfit(group_army());return true
 if key=="gear_roster":
  var team=group_army().filter(func(x):return x.member)
  outfit(team if not team.is_empty() else roster_army())
  return true
 if tab==15:
  if key in ["gear_prev","gear_next"]:
   gear_page=clampi(gear_page+(1 if key=="gear_next" else -1),0,floori((gear_ids.size()-1)/5.0))
   gear_slot=-1
   equip_id=gear_ids[gear_page*5]
   return true
  if key.begins_with("slot_"):
   equip_id=int(key.split("_")[1])
   gear_slot=v
   return true
  if key.begins_with("put_"):
   put_item(by_id[equip_id],gear_slot,int(key.substr(4)))
   return true
 if expansion(key,v,c):return true
 if key in ["use","castE","castQ","bag"] and tab>=0:return true
 if key.begins_with("formation"):
  if v==0:
   group_ids=roster_army().map(func(u):return u.uid)
   selected=-1
   order=-1
   if group_ids.is_empty():hint("当前没有随从部队：靠近士兵按 F 或框选后入队")
  else:
   var team=group_army()
   if team.is_empty():hint("请先框选或点选己方部队" if v==1 else "请先选择要驻守的部队")
   for u in team:
    if v!=1 or u.member:assign(u,1 if v==1 else 0)
  return true
 if key.begins_with("pick") and tab==9:pick(options[page*8+v]);return true
 if tab==11 and sub==1 and (key.begins_with("buy") or key.begins_with("sell")):
  v=int(key.substr(3 if key.begins_with("buy") else 4))
  if v<0 or v>=COSTS.size() or COSTS[v]<=0:return true
  if v in [4,5] and s.results<(v-3)*20:return true
  if key.begins_with("buy"):
   if pay(s.who,[COSTS[v]]):s.bag[v]+=1;chime(2)
  elif s.bag[v]>0:
   s.bag[v]-=1
   me.r[0]+=COSTS[v]/2
  else:hint("没有可出售的库存")
  return true
 if tab in [10,15] and (key=="assist" or key.begins_with("wear") or key.begins_with("remove")):
  var u=by_id.get(equip_id)
  if u==null or u.hp<=0:return true
  if key=="assist":
   if not u.member and roster_army().size()>=FOLLOW_LIMIT:
    hint("随从部队已满")
    return true
   u.member=not u.member
   assign(u,1 if u.member else 0)
   hint("已加入协战，跟随并保护你" if u.assist else "已解除协战")
   tab=-1
   return true
  if tab==15:return true
  var put=key.begins_with("wear")
  if put:v=int(key.substr(4))
  if put and v not in BASICS and v not in WINDS:return true
  var slot=SLOT[v] if put else v
  if slot<0 or slot>=u.gear.size():return true
  if put and s.bag[v]<=0:hint("西风装备只能从宝箱获得" if v>=11 else "可在市政府的装备交易页购买");return true
  if u.gear[slot]>=0:s.bag[u.gear[slot]]+=1
  u.gear[slot]=v if put else -1
  if put:s.bag[v]-=1
  return true
 match key:
  "municipal":tab=8;reconcile(c.f)
  "orders":open(2)
  "market":
   tab=11
   sub=4 if c.f==s.who else 0
   route_page=0
  "manual_trade":
   tab=11
   sub=0
   if nation==s.who:nation=(s.who+1)%7
  "equipment_shop":tab=11;sub=1;shop_page=false
  "shop_next":shop_page=not shop_page
  "envoys":desk_action("v:foreign",c)
  "policies":tab=13
  "elements":tab=14
  "town_help":tab=17
  "scholar":sponsor(c,ruin_id,s.who)
  "cycle_ruin":
   var known=known_ruins()
   if known.size():ruin_id=known[(known.find(ruin_id)+1)%known.size()]
  "inspect":tab=12
  "recall":
   for u in s.units:
    if u.kind=="scholar" and u.f==s.who and u.target==ruin_id:u.back=true
  "sponsor_visit":tab=0;sub=2
  "bag":equip_id=player.uid;tab=10
  "use":use_near()
  "moreopts":page+=1
  "backopts":page-=1
  "castE","castQ":
   if paused:hint("按 P 继续后施放")
   elif player.ice>s.t:hint("冻结中")
   elif key=="castE":
    if battle.cast_e(player.p.direction_to(world(mouse))):chime(1)
    else:hint("E 冷却中")
   elif player.qc>s.t:hint("Q 冷却中")
   elif battle.RANGE[s.who]>0 and player.active<=s.t:aiming=not aiming;selecting=false
   elif battle.cast_q(world(mouse)):chime(1)
  _:return false
 return true

func reactions_page():
 heading("元素反应    /    战斗手册")
 header_btn("tab4","返回手册",760,136)
 txt("附着持续 20 秒。每段伤害为倍率 × 触发者精通 ×（1 + 个人反应加成）。",329,169,14,JADE)
 var rows=[
 ["草 + 火","燃烧","1.2 倍，连续灼烧 3 次"],
 ["草 + 水","绽放","3 倍，草种子 3 秒后爆炸"],
 ["草 + 雷","激化","1.1 倍，2 格内敌人受伤 2 次"],
 ["水 + 雷","感电","1.2 倍 × 3 次，传至 2 格内附水敌人"],
 ["火 + 雷","超载","2 倍范围爆炸"],
 ["冰 + 雷","超导","1.5 倍，传至 2 格内附冰敌人"],
 ["水 + 冰","冻结","持续附冰 5 秒，解冻碎冰 2 倍"],
 ["水 + 火","蒸发","2 倍单体伤害"],
 ["火 + 冰","熔化","2 倍单体伤害"],
 ["岩 + 雷水火冰","结晶","精通 × 2 护盾，持续 20 秒，间隔 10 秒"],
 ["风 + 雷水火冰","扩散","1.5 倍，向 2 格内扩散另一元素"]]
 for j in rows.size():
  var x=329+int(j/6)*315
  var y=195+(j%6)*57
  card(x,y,306,52,"paper_card")
  txt(rows[j][0],x+12,y+15,13,DIM)
  pill(rows[j][1],x+294,y+15,GOLD,12,2)
  txt(rows[j][2],x+12,y+37,13,PAPER)
 card(644,480,306,52,"paper_soft")
 txt("碎冰后 12 秒内再冻结减速 50%，伤害 1.1 倍。",656,506,13,JADE)

const SOIL_COLOR=[Color("efc766"),Color("338266"),Color("826654"),Color("9dcb65"),Color("c1563a")]
const SUIT=["农场产量 +30%","伐木场产量 +30%","冶矿厂效率 +30%","无修正","生产建筑产出 -50%"]
var small=preload("res://art/settlement.png")
var soil_view=false
var plot_kind=0
func piece(i,p,k):
 draw_texture_rect_region(small,Rect2((p-Vector2(24,42)*k).round(),Vector2(48,48)*k),Rect2((i%8)*48,floori(i/8.0)*48,48,48))
func entrance(p):
 for c in s.cities:
  if not known_city(c):continue
  if c.p.distance_to(p)>radius(c):continue
  if c.idx<7 and Rect2(c.p-Vector2(99,196),Vector2(198,206)).has_point(p):return c.p+Vector2(0,8)
  if (c.p-Vector2(0,22)).distance_to(p)<=32:return c.p+Vector2(0,8)
  for j in c.plots.size():
   if c.plots[j]==5 and (plot(c,j)-Vector2(0,17)).distance_to(p)<=29:return plot(c,j)+Vector2(0,6)
 for u in around(p):
  if u.kind in ["army","scholar"] and visible_unit(u) and (u.p-Vector2(0,9)).distance_to(p)<=12:return u.p
 return p
func occupant(c,j):
 return c.plots[j]
var cached_decor=[]
var decor_bounds=Rect2()
func ground_art():
 if zoom<.42:return
 var region=Rect2(world(Vector2(0,20)),world(Vector2(1280,682))-world(Vector2(0,20)))
 if not decor_bounds.encloses(region):
  decor_bounds=region.grow(155)
  generate_art()
 for item in cached_decor:
  if not sight.known(item[0]):continue
  var q=point(item[0])
  if not Rect2(-30,40,1340,640).has_point(q):continue
  if item[1]==-1:box(q.x,q.y,10*zoom,2*zoom,Color("85eee758"))
  elif item[1]==-2:box(q.x,q.y,3*zoom,2*zoom,Color("315a4033"))
  elif item[1]==-3:
   var h=item[2]
   var dark=Color("15253855")
   for j in 3:
    var x=q.x+((h>>(j*4))%19-9)*zoom
    var y=q.y+((h>>(j*3))%23-11)*zoom
    var size=(3+(h>>(j+4))%9)*zoom
    box(x,y,size,2*zoom,dark)
    box(x+size-2*zoom,y-zoom*3,2*zoom,3*zoom,dark)
    box(x,y-2*zoom,size-zoom,2*zoom,Color("fbeeba50"))
  else:local_sprite(item[1],q,zoom*item[2])
func generate_art():
 cached_decor.clear()
 var a=decor_bounds.position/48
 var b=decor_bounds.end/48
 for y in range(floori(a.y),ceili(b.y)):
  for x in range(floori(a.x),ceili(b.x)):
   var hash_=absi((x*234323)^(y*1184533))
   var p=Vector2(x*48+6+hash_%36,y*48+6+(hash_>>5)%36)
   var t=terrain(p)
   if t in [1,4]:
    if hash_%7==0:cached_decor.append([p,-1])
    continue
   if t==6:
    cached_decor.append([p,-3,hash_])
    continue
   if t in [5,8]:continue
   if hash_%4==0:cached_decor.append([p,-2])
   if hash_%5>1 and t not in [6,7]:continue
   var f=regions.location(p)
   var tree=7 if t==3 else (f if f>=0 else (6 if t==2 else 0))
   var choice=(hash_>>11)%10
   var art=tree
   if choice<3:
    var variants=[[12,13],[13,12],[12,13],[13,12],[12,13],[14,13],[15]][f] if f>=0 else [12,13]
    art=15 if t==2 else (13 if t==3 else variants[(hash_>>8)%variants.size()])
   elif t==3:art=11 if choice<9 else 7
   elif choice<5 and f!=6:art=8+([0,1,0,2,1,3,0][f] if f>=0 else 0)
   var scale_=(.80+hash_%5*.045) if art<8 else (.57+hash_%3*.08)
   cached_decor.append([p,art,scale_])

# Read the supplied four-column contact sheets at native logical pixel scale.
var local_sprites=[]
# 素材已离线去背并裁成 4×2 透明精灵表，启动时只做切图，不再逐像素 CPU 抠图。
const SHEET_ANCHORS={
 "trees":[[24,40],[24,40],[24,40],[23,40],[24,41],[24,41],[24,41],[22,41]],
 "decor":[[24,43],[23,43],[23,43],[22,44],[24,38],[24,39],[24,39],[23,38]],
 "refugees":[[14,29],[14,29],[14,29],[14,29],[15,29],[15,29],[15,29],[15,29]]
}
func prepare_sheets():
 local_sprites.clear()
 for name_ in ["trees","decor","refugees"]:
  var img=load("res://art/"+name_+".png").get_image()
  if img.is_compressed():img.decompress()
  img.convert(Image.FORMAT_RGBA8)
  var dim=32 if name_=="refugees" else 48
  var anchors=SHEET_ANCHORS[name_]
  for j in 8:
   var tile_=img.get_region(Rect2i((j%4)*dim,int(j/4.0)*dim,dim,dim))
   local_sprites.append([ImageTexture.create_from_image(tile_),Vector2(anchors[j][0],anchors[j][1])])
func local_sprite(index,p,k,flip=false):
 var art=local_sprites[index]
 var dim=art[0].get_width()
 var anchor=art[1]
 if flip:anchor.x=dim-anchor.x
 var rect=Rect2((p-anchor*k).round(),Vector2(-dim if flip else dim,dim)*k)
 draw_texture_rect(art[0],rect,false)

func citizens(c):
 for a in c.people:
  if a.mode not in [1,3,5,6,7]:continue
  var loc=towns.location(a)
  if c.f!=s.who and not sight.known(loc):continue
  if c.idx<7 and Rect2(c.p-Vector2(90,173),Vector2(180,168)).has_point(loc):continue
  var p=point(loc)
  if a.hp<50:bar(p.x-12,p.y-20*zoom,24,3,a.hp/50.0,RED)
  if not Rect2(-25,42,1330,600).has_point(p):continue
  p+=Vector2(a.id%9-4,(0 if a.mode==7 else absf(sin(s.t*8+a.id))*2)+(a.id%5-2))
  piece(3+a.id%6,p,zoom*.79)
  if a.vision:mark(p.x,p.y-16*zoom,GOLD,4)
  if mouse.distance_to(p-Vector2(0,6))<8:mouse_tip="居民 %d · "%a.id+towns.MODE[a.mode]+"  生命 %d / 50"%a.hp+("  神之眼" if a.vision else "")

func expansion(key,v,c):
 if key=="soil":
  soil_view=not soil_view
  return true
 if key=="muster":
  var team=group_army() if tab<0 else []
  towns.muster(team if not team.is_empty() else troops(s.who))
  detach()
  tab=-1
  return true
 if key in ["settle","follow_wagon","find_wagon","survey"]:
  var u=towns.convoy(s.who)
  if u==null:return true
  if key=="settle":
   if towns.colonize(u):
    s.units.erase(u)
    rebuild_scan()
    focus(u.p)
    if player.p.distance_to(u.p)<80:player.dest=u.p
  elif key=="find_wagon":focus(u.p)
  elif key=="survey":survey(u)
  else:u.order=1 if u.order==0 else 0
  return true
 if c.f!=s.who or not hall_access(c):return false
 match key:
  "charter":tab=16
  "transfer":towns.transfer(c)
  "embark":
   if towns.convoy(s.who)==null:
    towns.embark(c)
    if towns.convoy(s.who)!=null:tab=-1;detach()
  _:return false
 return true
func charter_page():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   组建拓城队")
 header_btn("municipal","市政首页",760,136)
 card(329,156,621,142,"paper_card")
 piece(1,Vector2(424,284),2.7)
 txt("迁出 32 人",540,188,22,GOLD,0,true)
 txt("原城留守 %d 人   ·   至少保留 8 人"%maxi(0,c.pop-32),540,226,15)
 txt("已有 %d 城  /  上限 8    ·    同时仅能派出一支拓城队"%homes(s.who).size(),540,262,14,DIM)
 for j in 4:
  var x=329+j*157
  card(x,312,149,78,"paper_card")
  sigil(j,x+24,334,24)
  txt(GOODS[j],x+44,334,13,DIM)
  inspect_number(Rect2(x,312,149,78),GOODS[j]+"  ·  拓城队",["国库 %d    携带 %d"%[me.r[j],towns.CARGO[j]],"派出后余量 %d"%int(me.r[j]-towns.CARGO[j])])
  txt("%d  /  %d"%[me.r[j],towns.CARGO[j]],x+14,368,19,JADE if me.r[j]>=towns.CARGO[j] else RED)
 card(329,404,621,50,"paper_soft")
 txt("新城仅有市政厅。悬停查看选址条件（距普通城≥600，距首都≥700，距己城≤2350）。",344,429,14,DIM)
 inspect_number(Rect2(329,404,621,50),"开拓条件",["距普通城至少 600，距首都至少 700。","距己方城市至多 2350。"])
 txt("携带 4 天口粮，先建农场与住宅",333,501,15,JADE)
 if homes(s.who).size()>=8:
  txt("已达建城上限",783,502,16,GOLD,1)
  return
 button("embark","派出拓城队" if towns.convoy(s.who)==null else "已有队伍在外",614,480,334,48,false,true,16)
func site_block(c,job):
 if job not in KINDS or job==4:return ""
 var cost=expense(job)
 for j in 4:
  if me.r[j]<cost[j]:return GOODS[j]+"不足（需 %d，现有 %d）"%[cost[j],int(me.r[j])]
 if c.build[job]+pending(c,job)>=5:return "建筑已达 5 级上限"
 if job in towns.RAW and c.build[job]+pending(c,job)>=3:return "每城同类生产建筑上限为 3 座"
 if job in industry.TYPES and industry.used(c)>=industry.limit(c):return "功能用地已满，增加人口或拆除建筑后再建"
 if weight(c,job)>capacity(c):return "施工名额已满（%d/%d），等竣工或增加人口"%[work_used(c),capacity(c)]
 return ""
var placing=false
var previous_soil=false
func begin_site(k):
 var c=s.cities[city]
 if c.f!=s.who or hall!=city:return
 plot_kind=k
 tab=-1
 placing=true
 show_for=0
 previous_soil=soil_view
 soil_view=true
 detach()
 follow=false
 cam=c.p
 zoom=clampf(zoom,1.0,1.65)
func stop_site():
 placing=false
 soil_view=previous_soil
func site_view():
 var c=s.cities[city]
 var p=world(mouse)
 var err=site_error(c,p)
 var scale_=clampf(zoom*1.09,.4,3.54)
 var tint=Color(.12,.55,2.7,.83)
 var tex=small if plot_kind==2 else tiles
 var size_=48 if plot_kind==2 else 64
 var z=scale_*(1.16 if plot_kind==2 else .87)
 var corner=Vector2(24,42) if plot_kind==2 else Vector2(32,54)
 draw_texture_rect_region(tex,Rect2(mouse-corner*z,Vector2.ONE*size_*z),Rect2(plot_kind*size_,0,size_,size_),tint)
 draw_circle(mouse,27*zoom,Color("2784ff42"))
 ring(mouse,27*zoom,Color("99e5ff") if err=="" else RED)
 var label=towns.land_name(towns.soil(p),p)+towns.bonus(plot_kind,towns.soil(p)) if err=="" else err
 tag(label,mouse+Vector2(0,25),JADE if err=="" else RED,15)
 panel(314,621,652,73)
 txt(CAPS[city]+"    /    "+BUILD[plot_kind]+"      ·      "+str(expense(plot_kind)[2])+" 木材",640,643,18,GOLD,1)
 txt(flash if show_for>0 else "WASD 移动视角    ·    左键确认    ·    右键或 Esc 取消    ·    滚轮缩放",640,674,15,RED if show_for>0 else PAPER,1)
func convoy_bar():
 var u=towns.convoy(s.who)
 if u==null or not group_ids.is_empty():return
 var problem=towns.check(s.who,u.p.round())
 var c=closest(u.p,homes(s.who))
 var dist=roundi(u.p.distance_to(c.p)) if c!=null else 0
 panel(259,466,767,66)
 draw_rect(Rect2(262,476,3,46),Color("ffce78cc"))
 piece(1,Vector2(296,520),1.13)
 txt("拓城队 32人   ·   距己城 %d"%dist,335,486,16,GOLD)
 txt(problem if problem!="" else "此地可建城，携带物资将全部入库",335,512,14,RED if problem!="" else JADE)
 button("survey","寻址",606,479,62,40)
 button("find_wagon","定位",673,479,58,40)
 button("follow_wagon","停止跟随" if u.order==1 else "跟随我",736,479,115,40,u.order==1)
 button("settle","在此建城",862,479,145,40,false,problem=="",16)
 if u.p.distance_to(cam)*zoom<800:
  ring(point(u.p),23*zoom,JADE if problem=="" else GOLD)
  if zoom<.72:ring(point(u.p),264*zoom,Color(JADE if problem=="" else RED,.7))

var routes=[]
var small_roads=[]
var road_revision=-1
func road_cache():
 road_revision=-1
func add_visible_road(points):
 if points.size()<2:return
 var area=Rect2(points[0],Vector2.ONE)
 var reduced=PackedVector2Array()
 for p in points:
  area=area.expand(p)
  reduced.append(chart(p))
 routes.append([points,area.grow(25)])
 small_roads.append(reduced)

func explored_roads():
 if road_revision==sight.revision:return
 road_revision=sight.revision
 routes.clear()
 small_roads.clear()
 for line in atlas.lines+s.get("links",[]):
  var points=PackedVector2Array()
  for i in range(1,line.size()):
   var a=pos(line[i-1])
   var b=pos(line[i])
   var n=maxi(1,ceili(a.distance_to(b)/16))
   for j in n:
    var p=a.lerp(b,float(j)/n)
    var q=a.lerp(b,float(j+1)/n)
    if sight.known(p) and sight.known(q) and sight.known((p+q)*.5):
     if points.is_empty():points.append(p)
     points.append(q)
    elif not points.is_empty():
     add_visible_road(points)
     points=PackedVector2Array()
  add_visible_road(points)
func highways():
 explored_roads()
 var bounds=Rect2(cam-Vector2(665,368)/zoom,Vector2(1330,736)/zoom)
 draw_set_transform(point(Vector2.ZERO),0,Vector2(zoom,zoom))
 for item in routes:
  if not bounds.intersects(item[1]):continue
  draw_polyline(item[0],Color("926940"),maxf(12,1.7/zoom))
  draw_polyline(item[0],Color("e8bd7b"),maxf(9,1.15/zoom))
  if zoom>.35:draw_polyline(item[0],Color("f4d695"),4)
 if bounds.grow(560).has_point(SOUTH_A):great_bridge()
 for span in atlas.bridges:
  if bounds.grow(60).has_point(pos(span[0])) and sight.known(pos(span[0])) and sight.known(pos(span[1])):bridge(pos(span[0]),pos(span[1]))
 if s.has("bridges"):
  for span in s.bridges:
   if bounds.grow(60).has_point(span[0]) and sight.known(span[0]) and sight.known(span[1]):bridge(span[0],span[1])
 draw_set_transform(Vector2.ZERO)
func survey(u):
 var c=closest(u.p,homes(s.who))
 if c==null:return
 for j in range(725,2350,150):
  for k in 40:
   var p=(c.p+Vector2.from_angle(k*TAU/40)*j).round()
   if towns.check(s.who,p)!="":continue
   u.order=1
   follow=true
   player.dest=p
   hint("已找到候选地，正带队前往。到达后点击「在此建城」。")
   return
 hint("附近没有合适的地块，请前往其他城市附近")

func town_help():
 heading("拓城手册")
 header_btn("tab4","返回手册",760,136)
 var lines=[
 ["交互","近身按 F。按 C 切换观察与操纵，观察时点击己城可远程进入市政厅。"],
 ["拓城","市政府组队迁出 32 人。在下方点击寻址，抵达后点击在此建城。"],
 ["驻防","回归编制将所选小队分配至各城。没有选择时召回全军。"],
 ["选址","本国单位可探路。T 查看已知地块，外地城镇需亲自到访。"],
 ["冶炼","元素结晶可在物品栏的结晶工坊消耗：觉醒、元素箭、西风淬炼或天理抗性。工业满级后冶矿厂也可产出。"],
 ["迁居","相连本国城市人口相差超过一倍时，商队可迁入 16 人。"],
 ["粮食","净粮累积为增长进度，超过十天的存粮可加速增长，每天最多增 3 人。"],
 ["觉醒","军队的服役、战功、临战、士气和元素科技影响觉醒率。"],
 ["神之眼","劳动也可觉醒。觉醒居民生产 +65%，军人获得元素攻击。"],
 ["长途","框选本国士兵，M 全图右键敌城。确认后首次造成伤害才开战。"]]
 for j in lines.size():
  var y=156+j*39
  card(328,y,622,35,"item" if j%2==0 else "paper_soft")
  pill(lines[j][0],338,y+17,GOLD,12,0)
  txt(lines[j][1],404,y+17,13,PAPER)

var trail_cache=PackedVector2Array()
var trail_target=Vector2.ZERO
var trail_origin=Vector2.ZERO
func trail_segment(a,b,col):
 if not Rect2(-8,0,1296,720).intersects(Rect2(a,b-a).abs().grow(4)):return
 if a.distance_to(b)<1:return
 draw_line(a,b,Color("112a38bc"),4)
 if a.distance_to(b)<3300:draw_dashed_line(a,b,col,2,7)
 else:draw_line(a,b,col,2)
var observing=false
var watching=-1
var looking=false
var dragged_right=false
var pan_at=Vector2.ZERO
var pan_start=Vector2.ZERO
var works_page=0
const PALACE=preload("res://art/capitals.png")

func palace(i,p,k):
 draw_texture_rect_region(PALACE,Rect2((p-Vector2(96,181)*k).round(),Vector2(192,192)*k),Rect2(i*192,0,192,192))

func chest_visible(z):return sight.known(z.p) and not z.done and zoom>=.65 and not z.sealed

func city_hit(c,at):
 if not known_city(c):return false
 var p=point(c.p)
 var k=clampf(zoom*1.09,.19 if c.idx<7 else .40,3.54)
 var ht=179 if c.idx<7 else 53
 var wid=93 if c.idx<7 else 29
 return Rect2(p-Vector2(wid*k,ht*k),Vector2(2*wid*k,ht*k+10)).has_point(at) or (at-p+Vector2(0,ht*k+12)).abs().x<61 and absf(at.y-p.y+ht*k+12)<13

func watch_at(at):
 watching=-1
 for c in s.cities:
  if city_hit(c,at):
   watching=c.idx
   return
 var i=territory(world(at))
 if i>=0 and known_city(s.cities[i]) and sight.known(world(at)):watching=i

func observe_hud():
 if tab>=0:return
 panel(16,76,256,108)
 draw_rect(Rect2(19,86,3,88),Color("ffce78cc"))
 txt("观察模式",32,99,17,GOLD,0,true)
 txt("右键拖动 · 左键框选 · WASD",32,127,13,PAPER)
 button("journal","旅途手册 · "+lesson_text(wild.TIPS[s.lessons.front()][0]),29,141,227,32,false,false,13)
 button("soil","地块属性  T",1152,470,112,34,soil_view,false,13)
 button("overview","列国全图  M",1152,510,112,34,false,false,13)
 button("locate","定位自己  C",1152,550,112,34,false,false,13)
 minimap()
 panel(14,615,274,88)
 draw_rect(Rect2(17,625,3,68),Color(colour(s.who).r,colour(s.who).g,colour(s.who).b,0.82))
 draw_hero_bust(s.who,Vector2(54,659),29)
 txt("降临者" if s.who==7 else NAMES[s.who]+" · "+ELE[s.who]+"神",96,639,15,colour(s.who))
 bar(96,655,172,6,player.hp/player.maxhp,JADE)
 txt("点击卡片恢复角色控制",96,681,13,GOLD)
 hot.append([Rect2(14,615,274,88),"resume_hero"])
 if watching<0:return
 var c=s.cities[watching]
 var own=c.f==s.who
 panel(306,551,672,153 if own else 113)
 draw_rect(Rect2(309,561,3,(133 if own else 93)),colour(c.f))
 txt(CAPS[c.idx]+"   /   "+NAMES[c.f],326,576,18,colour(c.f),0,true)
 pill("本国详报" if own else "公开情报",914,576,JADE if own else GOLD,12,2)
 button("unwatch","×",927,561,34,30)
 if own:
  city_metrics(c,321,594,638)
  txt("驻军 %d 队     施工 %d / %d"%[garrison(c),work_used(c),capacity(c)],329,674,14,DIM)
  inspect_number(Rect2(328,653,395,37),"城市辖区",["半径 %d"%radius(c),"队列任务 %d 项"%c.works.size()])
  button("remote","进入市政厅  ›",776,654,181,38,false,true,15)
 else:
  txt("人口 %d   ·   %s   ·   城防 %s"%[c.pop,"首都" if c.idx<7 else "城镇","完好" if c.hp>=c.maxhp*.95 else ("受损" if c.hp>0 else "废墟")],326,611,15)
  txt("外地城市的库存、驻军和建设进度保密。",326,641,13,DIM)

func tasks_view():
 var c=s.cities[city]
 heading(CAPS[city]+"  /  施工进度")
 header_btn("backworks","返回",790,106)
 card(328,152,622,34,"paper_soft")
 sigil(4,348,169,24)
 txt("日生产力 %.1f"%industry.power(c),370,169,15,JADE)
 production_tip(c,Rect2(328,152,185,34))
 txt("施工 %d / %d     训练独立进行"%[work_used(c),capacity(c)],938,169,14,DIM,2)
 if c.works.is_empty():
  card(360,262,560,100,"paper_card")
  txt("暂无施工和训练任务",640,312,17,DIM,1)
 for j in 7:
  var index=works_page*7+j
  if index>=c.works.size():break
  var w=c.works[index]
  var y=194+j*42
  var id=str(index)
  card(329,y,620,38,"item")
  txt(towns.name(w.kind),340,y+19,14,PAPER)
  var frac=clampf(1-w.time/w.total,0,1)
  txt("%d%%"%floori(frac*100),485,y+15,13,GOLD,1)
  bar(442,y+27,86,4,frac,JADE)
  inspect_number(Rect2(330,y,310,38),towns.name(w.kind),["剩余 %.1f / %.1f"%[w.time,w.total],"时间按当前速度估算，优先工程分得 75% 产能。"])
  var eta=industry.eta(c,w)
  txt("已暂停" if w.get("paused",false) else ("等待" if w.hold else (clockstr(eta) if eta>0 else "停工")),585,y+19,13,JADE,1)
  button("v:rush:"+id,"优先",649,y+3,91,32,w.get("urgent",false),false,13)
  button("v:pause:"+id,"继续" if w.get("paused",false) else "暂停",748,y+3,91,32,false,false,13)
  button("v:cancel:"+id,"取消",847,y+3,94,32,false,false,13)
 txt("优先工程分得 75% 产能，取消退还未完成部分。",331,519,13,DIM)
 if works_page>0:button("workprev","上一页",737,500,98,36)
 if (works_page+1)*7<c.works.size():button("worknext","下一页",846,500,98,36)

func ground_lens():
 if not soil_view:return
 var a=world(Vector2(0,50))/40
 var b=world(Vector2(1280,720))/40
 if zoom>=.62:
  for x in range(floori(a.x),ceili(b.x)):
   for y in range(floori(a.y),ceili(b.y)):
    var p=Vector2(x*40+20,y*40+20)
    if not Rect2(Vector2.ZERO,SIZE).has_point(p):continue
    var t=terrain(p)
    if t==1 or t==6 or not sight.known(p):continue
    var r=Rect2(point(p-Vector2(20,20)),Vector2.ONE*40*zoom)
    draw_rect(r,Color(SOIL_COLOR[towns.soil(p)],.43))
    draw_rect(r,Color("162d3440"),false,1.0)
func soil_tip():
 if not soil_view or tab>=0 or mouse.y<62 or mouse.y>(720 if observing else 610) or MINI.has_point(mouse):return
 var p=world(mouse)
 if not Rect2(Vector2.ZERO,SIZE).has_point(p):return
 if not sight.known(p):
  mouse_tip="未知区域 · 派遣本国单位探索"
  return
 var t=terrain(p)
 var k=towns.soil(p)
 var msg="山脉 · 禁止通行" if t==6 else ("水域 · 乘船通过" if t==1 else towns.land_name(k,p)+" · "+SUIT[k])
 if t==8:msg="桥梁 · 步行通行，享受道路加速"
 if zoom<.62:msg+="    放大查看格网"
 if mouse_tip=="":mouse_tip=msg

func modes(key,c):
 match key:
  "newsbackground":pass
  "jfold":journal_fold=not journal_fold;return true
  "mfold":minimap_fold=not minimap_fold;return true
  "track_fold":track_open=not track_open;return true
  "newsnow":news_offset=0
  "newsold":news_offset=mini(maxi(0,s.feed.size()-4),news_offset+4)
  "newsnew":news_offset=maxi(0,news_offset-4)
  "foldnews":news_fold=not news_fold
  "observe":
   drag=false
   observing=true
   watching=-1
   looking=false
   follow=false
   last_hero=Vector2.ZERO
   aiming=false
   order=-1
   detach()
  "unwatch":watching=-1
  "locate":
   drag=false
   remote_active=false
   observing=false
   watching=-1
   hall=-1
   looking=false
   follow=true
   cam=player.p
   tab=-1
   detach()
  "remote":
   if observing and tab<0 and watching>=0 and s.cities[watching].f==s.who:
    detach()
    pick(["","hall",watching])
  "local_training":
   if tab==8 and hall_access(c) and city==hall and c.f==s.who and c.build[5]>0:
    sub=1
    tab=0
  "resume_hero":
   observing=false
   watching=-1
   looking=false
  "worklist":works_page=0;tab=19
  "workprev":works_page-=1
  "worknext":works_page+=1
  "backworks":tab=0
  _:
   if observing and key in ["use","guide","hunt","castE","castQ","bag","track","muster","survey"]:return true
   else:return false
 return true

func known_ruins():
 var ids=[]
 for z in s.expedition:
  if z.seen:ids.append(z.i)
 return ids

func music_country():
 if tab==6:return -1
 var size_=Vector2(1280,548)/zoom
 return regions.country(Rect2(cam-size_*.5,size_))

func verdict_panel():
 var c=s.cities[s.decisions.front()]
 hot.clear()
 box(0,0,1280,720,Color("041221bb"))
 panel(264,135,752,448)
 sigil(7,948,205,58)
 txt("攻城告捷     /     "+NAMES[c.f],307,180,15,GOLD)
 txt(CAPS[c.idx]+"城防已破",307,224,28,PAPER,0,true)
 txt("居民 %d 人     ·     存粮 %d     ·     等待军令"%[c.pop,c.stock[1]],307,264,15,DIM)
 var names=["1    掠夺","2    占领","3    毁灭"]
 var details=["带走全部库存，城内己军各回复 %d 生命，城归荒野"%int(minf(160,c.stock[1]*.45)),"接管领土、建筑与库存，初始满意度 34","摧毁城市与剩余库存，国际威胁 +16"]
 for j in 3:
  var y=300+j*78
  card(304,y,672,66,"paper_card")
  button("take"+str(j+1),names[j],318,y+8,148,50,false,j==1,16)
  txt(details[j],486,y+33,15,RED if j==2 else PAPER)

func add_connection(c):
 var others=homes(c.f).filter(func(x):return x.idx!=c.idx)
 if others.is_empty():return
 var src=closest(c.p,others).p
 var path=Array(roads.route(src,c.p))
 path.push_front(src)
 path.append(c.p)
 var deck=[]
 for i in range(1,path.size()):
  var a=path[i-1]
  var b=path[i]
  if not roads.clear(a,b,true):return
  var n=maxi(1,ceili(a.distance_to(b)/18))
  for j in n:
   var p=a.lerp(b,float(j)/n)
   var q=a.lerp(b,float(j+1)/n)
   if terrain(p)==4 or terrain(q)==4:deck.append([p,q])
 if not s.has("links"):s.links=[];s.bridges=[]
 s.links.append(path.map(func(p):return [p.x,p.y]))
 s.bridges.append_array(deck)
 roads.build_trade(atlas.lines+s.links)
 index_decks()
 road_cache()

func bridge(a,b):
 var dir=a.direction_to(b)
 var normal=dir.orthogonal()
 draw_line(a,b,Color("473435"),22)
 draw_line(a,b,Color("9c623c"),17)
 var n=maxi(1,ceili(a.distance_to(b)/6.0))
 for j in n:
  var p=a.lerp(b,(j+.5)/n)
  draw_line(p-normal*8,p+normal*8,Color("e5b275") if j%2 else Color("ffd490"),4.5)
 for sign_ in [-1,1]:
  var offset=normal*sign_*10
  draw_line(a+offset,b+offset,Color("6b3829"),3)
  draw_rect(Rect2(a+offset-Vector2(3,3),Vector2(6,6)),Color("ffde8b"))

func monster_art(u,p,k):
 var role=u.job
 k*=1.25 if u.get("abyss",false) else 1.0
 draw_set_transform(p.round(),0,Vector2(k,k))
 var edge=Color("221930")
 var silk=[Color("ca633e"),colour(u.element) if u.element>=0 else JADE,Color("ff9547")][role]
 box(-10,-2,20,4,Color("16213555"))
 for side in [-1,1]:
  box(side*5-3,-7,6,7,edge)
  box(side*5-2,-6,4,3,Color("83524b"))
 box(-9,-16,18,12,edge)
 box(-7,-14,14,8,Color("744452"))
 box(-9,-13,18,3,silk)
 box(-4,-10,6,5,silk.darkened(.33))
 box(-10,-23,20,10,edge)
 box(-7,-26,14,4,edge)
 box(-8,-22,16,6,Color("36405a"))
 box(-6,-24,12,4,Color("566182"))
 for side in [-1,1]:
  box(side*8-2,-28,4,7,edge)
  box(side*9-1,-27,2,5,silk)
  box(side*4-2,-19,4,3,Color("fff6a9"))
 box(-1,-17,3,3,Color("e89048"))
 if role==0:
  draw_line(Vector2(9,-6),Vector2(15,-22),edge,6)
  draw_line(Vector2(9,-6),Vector2(15,-22),Color("d99452"),3)
  box(10,-28,10,12,edge)
  box(12,-26,6,8,Color("ad6e47"))
  box(11,-23,8,3,Color("dcb78e"))
 elif role==1:
  draw_polyline(PackedVector2Array([Vector2(9,-27),Vector2(16,-21),Vector2(18,-13),Vector2(15,-6),Vector2(9,-2)]),edge,5)
  draw_line(Vector2(9,-27),Vector2(9,-2),PAPER,1)
  box(6,-15,16,2,silk)
  mark(21,-14,silk,4)
 else:
  box(8,-24,15,12,edge)
  box(10,-26,11,12,Color("ff532a"))
  box(13,-30,5,7,Color("ffbd35"))
  box(15,-33,3,7,Color("fff893"))
  for x in [12,17]:box(x,-21,2,4,PAPER)
 draw_set_transform(Vector2.ZERO)

func abyss_art(p,scale_):
 var k=clampf(scale_,.42,2.4)
 draw_set_transform(p.round(),0,Vector2(k,k))
 var violet=Color("aa79fc")
 var center=Vector2(0,-34)
 for i in 3:
  draw_circle(center,38-i*3,Color("b837ff26"))
 draw_circle(center,30,Color("1c1237"))
 for i in 4:
  var angle=time*(1 if i%2 else -1)+i*1.6
  draw_arc(center,12+i*5,angle,angle+3.9,18,violet if i%2 else Color("f360ab"),3)
 for side in [-1,1]:
  var x=side*30
  box(x-6,-57,12,57,INK)
  box(x-3,-56,5,52,Color("594578"))
  mark(x,-58,violet,10)
  mark(x,-58,PAPER,4)
 box(-39,-7,78,9,INK)
 box(-32,-6,64,3,violet)
 mark(0,-34,Color("ff73ae"),10+sin(time*4)*2)
 mark(0,-34,PAPER,5)
 draw_set_transform(Vector2.ZERO)

func flight(a,b,t,height,c,bomb,size_):
 var p=a.lerp(b,t)-Vector2(0,4*height*t*(1-t))
 if not Rect2(-50,-50,1380,820).has_point(p):return
 var dir=(b-a-Vector2(0,4*height*(1-2*t))).normalized()
 var n=dir.orthogonal()
 var k=clampf(zoom,.7,2.4)*size_
 if bomb:
  draw_line(p-dir*21*k,p,Color("ff5f27aa"),7*k)
  draw_circle(p,9*k,Color("e64320"))
  draw_circle(p,6*k,Color("ffae34"))
  for x in [-3,3]:draw_circle(p+Vector2(x,0)*k,1.6*k,INK)
 else:
  draw_line(p-dir*28*k,p,c,2*k)
  draw_line(p-dir*20*k,p,INK,k)
  draw_colored_polygon(PackedVector2Array([p+dir*6*k,p+(-dir*4+n*4)*k,p+(-dir*4-n*4)*k]),c)

func overload_art(p,t,r):
 var alpha=1-t
 var out=r*(1-alpha*alpha*alpha)
 draw_circle(p,out,Color(Color("ff461a"),.45*alpha))
 draw_circle(p,r*alpha*.52,Color(Color("fff6b3"),alpha))
 draw_arc(p,out,0,TAU,36,Color(Color("ffbc39"),alpha),maxf(1,8*alpha))
 for j in 14:
  var dir=Vector2.from_angle(j*TAU/14)
  var q=p+dir*out*(.74+.15*(j%4))
  var tint=Color(Color("ffd96b") if j%2 else Color("f57dff"),alpha)
  draw_line(q-dir*r*.3*alpha,q,tint,3)
  draw_rect(Rect2(q-Vector2(3,3),Vector2(6,6)),tint)

# 财政及市政市场采用现有的暂停窗口。查看财政不会授予远程市政权限。
var route_page=0
var trade_quantity=20
var dismiss_ids=[]
var finance_from=-1

func treasury_view():
 var b=trade.ledger(s.who)
 heading("国家财政    /    "+NAMES[s.who])
 if finance_from==8:header_btn("municipal","返回市政厅",752,144)
 else:header_btn("trade_list","商路总览",752,144)
 var net=b.net+b.trade
 for i in 3:
  var x=328+i*210
  var rect=Rect2(x,158,200,74)
  card(x,158,200,74,"paper_card_hover" if rect.has_point(mouse) else "paper_card")
  txt(["国库余额","每日固定结余","预计七日后"][i],x+15,178,13,DIM)
  var num=[me.r[0],b.net,maxf(0,me.r[0]+7*net)][i]
  txt(("%+.1f" if i==1 else "%.1f")%num,x+15,210,22,RED if num<0 else (JADE if i==1 else GOLD))
  if i==0:resource_tip(0,rect)
  if i==1:inspect_number(rect,"每日固定结余",["固定收入 %.1f"%(b.tax+b.capital+b.market),"固定开支 %.1f"%(b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors),"不计商路回款和一次性消费。"])
  if i==2:inspect_number(rect,"七日后估算",["固定结余 %+.1f"%b.net,"近七日商路日均 %+.1f"%b.trade,"未扣除建设等一次性支出。"])
 var income=b.tax+b.capital+b.market
 var spent=b.army+b.merc+b.buildings+b.merchants+b.scholars+b.governors
 for j in 3:
  var y=248+j*48
  var r=Rect2(328,y,622,42)
  card(328,y,622,42,"item_hover" if r.has_point(mouse) else "item")
  sigil([14,12,13][j],356,y+21,28)
  var label=["每日固定收入","商路日均回款","每日固定支出"][j]
  txt(label,390,y+21,16)
  txt("%+.1f 金"%[income,b.trade,-spent][j],932,y+21,17,JADE if j<2 else RED,2)
  var rows=[["人口税收 +%.1f"%b.tax,"首都 +%.1f    市场 +%.1f"%[b.capital,b.market]],["近七日贸易回款的日均值。","结算时以商队实际返程为准。"],["正规军 −%.1f    雇佣兵 −%.1f"%[b.army,b.merc],"兵营、城墙和研究所 −%.1f"%b.buildings,"商人 −%.1f    学者 −%.1f"%[b.merchants,b.scholars],"总督 −%.1f"%b.governors]][j]
  inspect_number(r,label,rows)
 txt("连续欠薪 %d 天，请削减开支。"%me.arrears if me.arrears else "悬停查看收支明细",330,414,14,RED if me.arrears else DIM)
 tax_row(444)
 txt("全国税率    ·    "+TAX[me.tax],330,524,14,DIM)
 if finance_from==8:button("trade_list","商路总览",803,510,146,36)

func routes_summary():
 heading("商路总览")
 header_btn("finance_back","返回财政",754,142)
 var cs=homes(s.who)
 txt("出发城市",336,174,13,DIM)
 txt("商人去向",500,174,13,DIM)
 txt("往返次数",740,174,13,DIM,1)
 txt("累计收入",930,174,13,DIM,2)
 route_page=clampi(route_page,0,maxi(0,(cs.size()-1)/7))
 for i in 7:
  var n=route_page*7+i
  if n>=cs.size():break
  var c=cs[n]
  var u=trade.merchant(c)
  var y=194+i*42
  card(328,y,622,36,"item" if i%2==0 else "paper_soft")
  txt(CAPS[c.idx],338,y+18,15)
  txt(route_status(u),500,y+18,14,JADE if u!=null else DIM)
  if u!=null:
   txt(u.trips,740,y+18,14,PAPER,1)
   txt("%d 金"%u.earned,930,y+18,14,GOLD,2)
 txt("在本城市政市场招募商人、指派目的地或召回。",331,520,13,DIM)
 if route_page>0:button("route_prev","上一页",752,502,90)
 if 7*(route_page+1)<cs.size():button("route_next","下一页",852,502,90)

func route_status(u):
 if u==null:return "待招募"
 if u.returning_trade:return "召回途中"
 if u.target<0:return "城内待命"
 return ("返程 · " if u.back else "前往 · ")+CAPS[u.target]

func route_choices(c):
 var list=s.cities.filter(func(d):return d.idx!=c.idx and d.f<8 and d.hp>0 and known_city(d))
 list.sort_custom(func(a,b):return (a.f==c.f) if (a.f==c.f)!=(b.f==c.f) else c.p.distance_squared_to(a.p)<c.p.distance_squared_to(b.p))
 return list

func routes_panel(c):
 var u=trade.merchant(c)
 var income=trade.revenue(c)
 card(328,204,622,68,"paper_card")
 txt(CAPS[c.idx]+"   ·   一级集市",342,226,16,GOLD)
 txt("每日收入 %.1f 金     商人 %d / 1"%[income[2],int(u!=null)],342,254,14)
 pill(route_status(u),616,226,JADE if u!=null else DIM,12,0)
 inspect_number(Rect2(328,204,622,68),"市政市场",["商人每日维护 1 金、1 粮。","市场收入受人口及满意度影响。"])
 if u==null:button("merchant_new","招募 · 30 金 1 人",780,217,156,42,false,true,14)
 elif u.target>=0 and not u.returning_trade:button("merchant_home","召回商人",794,217,140,42)
 elif u.target<0:button("merchant_retire","转回平民",794,217,140,42)
 if u!=null and (u.target>=0 or u.back):
  var d=s.cities[u.target] if u.target>=0 else c
  card(328,284,622,204,"paper_soft")
  txt("已完成 %d 趟       累计回款 %d 金       生命 %d / %d"%[u.trips,u.earned,u.hp,u.maxhp],344,316,16,PAPER)
  if d!=c:
   var quote=trade.quote(c,d)
   txt("预计往返 %.1f 天     本趟 %d 金"%[quote.seconds/DAY,u.claim if u.returning_trade else u.price],344,358,16,GOLD)
   inspect_number(Rect2(340,338,596,40),"本趟商路",["距离系数 ×%.2f"%quote.rate,"扣薪日均 %+.1f 金"%(u.price*DAY/maxf(quote.seconds,.1)-1) if not u.returning_trade else "正在召回"])
  txt("随车粮食 %.1f     ·     安全返城后结算"%u.shipment,344,400,15,JADE)
  txt("国内往返自动调粮，按路程、两地口粮与在途存粮决定数量。",344,446,14,DIM)
  button("find_merchant","查看位置",330,500,160,39)
  return
 var options=route_choices(c)
 route_page=clampi(route_page,0,maxi(0,(options.size()-1)/4))
 for i in 4:
  var n=route_page*4+i
  if n>=options.size():break
  var d=options[n]
  var q=trade.quote(c,d)
  var y=286+49*i
  var r=Rect2(328,y,622,43)
  card(328,y,622,43,"item_hover" if r.has_point(mouse) else "item")
  txt(CAPS[d.idx],340,y+21,15,PAPER)
  txt(NAMES[d.f]+" · "+q.relation,459,y+21,13,DIM)
  txt("%.1f 天"%(q.seconds/DAY),587,y+21,14)
  txt("%+.1f 金 / 日"%(q.amount*DAY/maxf(q.seconds,.1)-1),782,y+21,14,JADE,2)
  inspect_number(Rect2(328,y,475,43),CAPS[d.idx]+"  ·  "+q.relation,["往返 %.1f 天    回款 %d 金"%[q.seconds/DAY,q.amount],"距离系数 ×%.2f"%q.rate,"日均收益已扣工资，不含招募费。"])
  if not trade.valid(c,d):pill("交战中",882,y+21,RED,12,1)
  elif u==null:txt("招募后指派",882,y+21,13,DIM,1)
  else:button("route_to_"+str(d.idx),"开通商路",809,y+4,132,35,false,false,14)
 if options.is_empty():txt("暂无已知城市可供通商",338,351,16,DIM)
 txt("国内自动调粮。悬停查看单趟收益。",330,516,13,DIM)
 if route_page>0:button("route_prev","上一页",752,502,90)
 if 4*(route_page+1)<options.size():button("route_next","下一页",852,502,90)

func orders_panel(c):
 for i in 7:button("nation"+str(i),NAMES[i],329+i*90,206,82,34,i==nation)
 if nation==s.who or homes(nation).is_empty() or enemy(nation,s.who):
  card(328,260,622,120,"paper_soft")
  txt("请选择仍然独立且未交战的其他国家。",640,320,16,DIM,1)
  return
 card(328,254,622,46,"paper_soft")
 txt("交易数量",342,277,14,DIM)
 for j in 3:
  var count=[10,20,50][j]
  button("qty_"+str(count),str(count),424+j*71,260,64,34,count==trade_quantity)
 txt("每种资源按所选数量报价",936,277,13,DIM,2)
 for j in range(1,4):
  var y=312+(j-1)*56
  card(328,y,622,48,"item")
  sigil(j,352,y+24,24)
  txt("%s   %.1f"%[GOODS[j],me.r[j]],374,y+24,15)
  button("export_"+str(j),"卖出   +%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,false),516,y+5,201,38)
  button("import_"+str(j),"买入   −%d 金"%trade.manual_price(s.who,nation,j,trade_quantity,true),735,y+5,206,38)
 txt("委托货车单次往返，不占商人名额。货物或货款先扣，返程后入库。",330,498,13,DIM)
 txt("成交时对方支付或交货。商队遭截击将丢失所载财物。",330,524,13,GOLD)

func dismissal_panel():
 heading("解散部队")
 var count=0
 var hires=0
 var blocked=0
 for id_ in dismiss_ids:
  var u=by_id.get(id_)
  if u==null or u.hp<=0 or u.f!=s.who:continue
  if u.get("mercenary",false):hires+=1
  elif trade.dismissal_city(u)!=null:count+=1
  else:blocked+=1
 card(328,172,622,248,"paper_card")
 txt("回城正规军  %d 人       雇佣兵  %d 人"%[count,hires],348,210,20,GOLD,0,true)
 txt("解散后，正规军转为所在城市的居民，雇佣兵离队且不退金币。",348,266,15)
 txt("装备退回背包，日军饷减少 %d 金，日口粮净减 %d 粮。"%[count*3+hires*6,2*count+3*hires],348,310,15,JADE)
 if blocked:txt("%d 名正规军还在城外，本次保留。"%blocked,348,360,15,RED)
 button("close","取消",330,480,288,44)
 if count+hires>0:button("dismiss_yes","确认解散 %d 人"%(count+hires),646,480,292,44,false,true)


func commerce_action(key,c):
 match key:
  "finance":
   finance_from=tab
   tab=20
  "finance_back":tab=20
  "trade_list":route_page=0;tab=21
  "route_prev":route_page=maxi(0,route_page-1)
  "route_next":route_page+=1
  "dismiss_one","dismiss_team":
   dismiss_ids=[equip_id] if key=="dismiss_one" else group_ids.duplicate()
   tab=22
  "dismiss_yes":
   if tab!=22:return true
   var count=0
   for id_ in dismiss_ids:
    var u=by_id.get(id_)
    if u!=null and u.f==s.who and trade.dismiss(u):count+=1
   if count:hint("已解散 %d 人，装备已归还"%count)
   detach()
   selected=-1
   tab=-1
  _:
   if tab!=11:return false
   if sub==0:
    if key.begins_with("qty_"):trade_quantity=int(key.get_slice("_",1))
    elif key.begins_with("export_") or key.begins_with("import_"):
     var port=c if c.f==s.who else (homes(s.who)[0] if not homes(s.who).is_empty() else null)
     if port==null:hint("建国后可派遣贸易商队")
     else:trade.order(port,nation,int(key.get_slice("_",1)),trade_quantity,key.begins_with("import_"))
    else:return false
   elif sub==4 and c.f==s.who and hall_access(c):
    var u=trade.merchant(c)
    if key=="merchant_new":
     if trade.recruit(c)!=null:hint("商人已到集市，请选择目的地")
    elif key=="merchant_home" and u!=null:trade.recall(u)
    elif key=="merchant_retire" and u!=null and u.target<0 and not u.back:
     c.pop+=1
     towns.sync_people(c)
     u.hp=0
     s.units.erase(u)
     rebuild_scan()
    elif key=="find_merchant" and u!=null:focus(u.p)
    elif key.begins_with("route_to_") and u!=null:
     var dest=s.cities[int(key.get_slice("_",2))]
     if trade.depart(u,dest):hint("已开通往返"+CAPS[dest.idx]+"的商路")
    else:return false
   else:return false
 return true


# V09 远程政务。所有操作走与市政府相同的队列与权限检查。
var drawer=true
var desk_page=0
var partner_id=0
var decision=""
var teardown=-1
func side_menu():
 var y=236 if stats else 200
 if not drawer:
  button("v:bar","政务  ›",10,y,78,35,false,false,14)
  return
 panel(14,y,117,208)
 draw_rect(Rect2(17,y+10,3,188),Color("ffce78aa"))
 button("v:bar","政务    ‹",23,y+7,101,31,true)
 for j in 4:
  button(["v:build","v:foreign","v:science","v:talents"][j],"      "+["建  造","外  交","科  研","人才"][j],23,y+44+j*40,101,35)
  sigil(8+j,44,y+61+j*40,24)

func city_desk():
 var cities=homes(s.who)
 heading(("城市建设" if tab==23 else "科研与学者")+"    /    选择城市")
 txt("城市与发展方向",343,171,14,GOLD)
 for j in 4:txt(["人口","日生产力","功能用地","等待与在建"][j],[620,705,800,902][j],171,14,GOLD,1)
 for j in 7:
  var index=j+desk_page*7
  if index>=cities.size():break
  var c=cities[index]
  var y=192+43*j
  var r=Rect2(329,y,620,38)
  hot.append([r,"v:visit:"+str(c.idx)])
  card(329,y,620,38,"item_hover" if r.has_point(mouse) else "item")
  draw_rect(Rect2(332,y+7,3,24),colour(c.f))
  txt(CAPS[c.idx],346,y+19,15,colour(c.f))
  var title=industry.title(c)
  txt(title if title!="" else industry.MODES[c.focus],483,y+19,14,JADE)
  txt(str(c.pop),620,y+19,14,PAPER,1)
  sigil(4,685,y+19,22)
  txt("%.1f"%industry.power(c),723,y+19,14,GOLD,1)
  production_tip(c,Rect2(660,y,92,38))
  inspect_number(Rect2(588,y,70,38),"人口 %d / %d"%[c.pop,c.cap],["上日增长 %d 人"%c.newborn,"待业 %d 人"%idle(c)])
  inspect_number(Rect2(755,y,92,38),"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
  txt("%d / %d"%[industry.used(c),industry.limit(c)],800,y+19,14,PAPER,1)
  txt("%d  ›"%c.works.size(),912,y+19,14,JADE,1)
 if cities.is_empty():
  card(360,248,560,176,"paper_card")
  txt("尚未建国。可以到友好城市市政府资助学者。",640,286,16,DIM,1)
  txt("降临者：前往星渡城，靠近市政厅按 F 和平接管（80 金 30 粮）。",640,318,14,JADE,1)
  button("capital","前往星渡城接管（80 金 30 粮）",500,352,280,44,false,true,15)
 txt("点击城市可远程办理。按 C 返回角色。",333,521,14,DIM)
 if desk_page>0:button("v:prev","上一页",743,503,93)
 if (desk_page+1)*7<cities.size():button("v:next","下一页",847,503,93)

func specialization():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   城市发展")
 header_btn("v:back","返回建设",780,116)
 var label=industry.title(c)
 var days=ceili((c.change_at-s.t)/DAY)
 txt(("发展方向可每 10 天调整一次" if days<=0 else "%d 天后可调整发展方向"%days),336,168,14,DIM)
 pill(label if label!="" else "发展中",944,168,GOLD,12,2)
 for j in 5:
  var y=190+j*41
  card(329,y,621,36,"paper_card_sel" if j==c.focus else "item")
  button("v:mode:"+str(j),industry.MODES[j],335,y+3,110,30,j==c.focus,false,14)
  txt(["平衡各项产出","增加粮食，促进人口增长","加快建设，增加木材与矿石","加快征兵与城防修复","提升市场收入与商路收益"][j],462,y+18,14,JADE if j==c.focus else PAPER)
  inspect_number(Rect2(329,y,621,36),industry.MODES[j]+"方向",[industry.DESC[j]])
 card(329,404,304,84,"paper_card")
 sigil(4,366,446,40)
 txt("日生产力",402,430,13,DIM)
 txt("%.1f"%industry.power(c),402,458,21,JADE)
 production_tip(c,Rect2(329,404,304,84))
 card(646,404,304,84,"paper_card")
 sigil(14,683,446,40)
 txt("功能用地",719,430,13,DIM)
 txt("%d / %d"%[industry.used(c),industry.limit(c)],719,458,21,GOLD)
 inspect_number(Rect2(646,404,304,84),"功能用地",["每 10 人增加一处。","住宅与城墙不占用功能用地。"])
 button("v:details","查看加成与拆除建筑  ›",329,502,621,38,false,true)

func buildings_desk():
 var c=s.cities[city]
 heading(CAPS[city]+"   /   产业与用地")
 header_btn("v:focus","返回发展",780,116)
 var captions=["2 / 3 座增产 10% / 25%，3 座人口增长 +15%","伐木与冶矿共 3 至 6 座，木矿增产 10% 至 40%","工业共 5 / 6 座，生产力再加 10% / 15%","2 座士气 +5，3 / 4 座攻击 +3 / +5，5 座生命 +20","3 座可获科研中心称号，研究规则沿用原版"]
 for j in 5:
  var k=industry.TYPES[j]
  var y=160+j*59
  var r=Rect2(329,y,621,51)
  card(329,y,621,51,"item_hover" if r.has_point(mouse) else "item")
  txt(BUILD[k]+" ×"+str(c.build[k]),344,y+25,15,GOLD)
  txt(["粮食与人口","工业产出","工业生产力","士兵训练","科研中心"][j],466,y+25,14,PAPER)
  if k==2:sigil(4,444,y+25,22)
  inspect_number(Rect2(329,y,526,51),BUILD[k]+"  ·  规模加成",[captions[j]])
  if c.build[k]>0:button("v:drop:"+str(k),"拆除",868,y+8,70,35)
 if teardown>=0:
  card(329,472,621,56,"paper_card")
  txt("确认拆除一座"+BUILD[teardown]+"？返还一半木材和矿石。",344,500,15,GOLD)
  button("v:undo","保留",745,483,88,34)
  button("v:remove","确定",843,483,96,34,false,true)
 else:
  txt("先完成或取消同类工程，再拆除一座。驻军需有足够名额。",333,488,14,DIM)
  txt("农业、工业、军事方向分别配合 3 座农场、4 座工厂或 3 座兵营获得称号。",333,520,13,JADE)

func foreign_desk():
 diplomacy()

func remote_hall(idx):
 if not remote_active:
  remote_prev_observing=observing
  remote_prev_watching=watching
  remote_active=true
 observing=true
 follow=false
 watching=idx
 detach()
 pick(["","hall",idx])
func end_remote():
 # 关闭远程市政面板时还原进入前的观察/操纵状态，避免被锁在观察模式。
 if not remote_active:return
 remote_active=false
 observing=remote_prev_observing
 if observing:
  watching=remote_prev_watching
  follow=false
 else:
  watching=-1
  looking=false
  follow=true
  cam=player.p
  hall=-1

func desk_action(key,c):
 var parts=key.split(":")
 var j=int(parts[2]) if parts.size()>2 else 0
 match parts[1]:
  "bar":drawer=not drawer
  "talents":
   var cs=homes(s.who)
   if cs.is_empty():hint("建立城市后可以招募人才");return
   remote_hall(cs[0].idx)
   cabinet(0)
  "build","science":
   desk_page=0
   open(23 if key=="v:build" else 24)
  "next":desk_page+=1
  "prev":desk_page=maxi(0,desk_page-1)
  "visit":
   if s.cities[j].f!=s.who:return
   sub=0 if tab==23 else 2
   remote_hall(j)
   cam=s.cities[j].p
   tab=0
  "foreign":
   decision=""
   sub=0
   partner_id=s.who
   if nation>=7 or nation==s.who or homes(nation).is_empty():
    for i in 7:
     if i!=s.who and not homes(i).is_empty():
      nation=i
      break
   open(25)
  "partner":nation=j;decision="";partner_id=s.who
  "diptab":sub=clampi(j,0,2)
  "other":partner_id=j
  "undo":decision="";teardown=-1
  "amity":
   var cool=int(s.n[nation].get("amity_cd",0)-s.t)
   if cool>0:hint("交好使团尚未归国，%d 天后可再派"%ceili(cool/DAY))
   else:send(nation,"交好")
  "gift":send(nation,"赠礼")
  "ally":
   if s.n[nation].ally:hint("已加入文明联合")
   else:send(nation,"联合")
  "warn":send(nation,"示警")
  "aid":request_aid(nation)
  "intel":share_intel(nation)
  "trade_pact":send(nation,"通商")
  "treaty":send(nation,"结盟")
  "cart":send(nation,"商队",j)
  "plot":send(nation,"离间",partner_id)
  "peace":send(nation,"议和")
  "yield":decision="投降"
  "war":
   var reason=war_barrier(nation)
   if reason!="":hint("无法宣战 · "+reason)
   else:decision="宣战"
  "confirm":
   if decision=="投降":settle_war(nation,true)
   elif decision=="宣战" and begin_war(s.who,nation):s.threat+=6
   else:hint("同盟或停战期间不能宣战")
   decision=""
  _:
   if c.f!=s.who or (hall!=city and not (tab==19 and sub==1)):return
   match parts[1]:
    "back":tab=0
    "focus":tab=26
    "details":teardown=-1;tab=27
    "mode":
     if j!=c.focus and not industry.choose(c,j):hint("发展方向仍在调整期")
    "drop":teardown=j
    "remove":
     if teardown>=0 and not industry.demolish(c,teardown):hint("有同类工程或驻军名额不足")
     teardown=-1
    "rush","pause","cancel":
     industry.adjust(c,j,parts[1])
     works_page=mini(works_page,maxi(0,floori((c.works.size()-1)/7.0)))


const WILD_ATLAS=preload("res://art/wild91.png")
const FAUNA=preload("res://art/fauna91.png")
# Match the feet and base across frames, including the flame above the pillar.
const POSES={
 0:Rect2(9,72,371,286),1:Rect2(425,72,385,286),2:Rect2(842,23,404,335),
 4:Rect2(30,398,337,420),5:Rect2(424,398,403,420),6:Rect2(850,398,397,420),
 8:Rect2(108,826,204,417),9:Rect2(522,826,204,417),10:Rect2(829,876,421,310)
}
const FRAMES=[
 Rect2(16,97,285,190),Rect2(332,104,280,188),Rect2(670,21,245,270),Rect2(949,59,292,236),
 Rect2(4,340,300,267),Rect2(324,339,300,266),Rect2(639,341,289,264),Rect2(1019,341,155,280),
 Rect2(20,644,270,270),Rect2(336,615,270,300),Rect2(618,615,320,330),Rect2(966,693,252,188),
 Rect2(22,953,260,280),Rect2(351,948,234,291),Rect2(647,948,265,288),Rect2(955,966,286,260),Rect2(20,644,270,270)]
var lesson_index=0
func sprite91(i,p,size_,flip=false,angle=0.0):
 var r=POSES.get(i,FRAMES[i])
 var dims=r.size*size_/maxf(r.size.x,r.size.y)
 draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
 draw_texture_rect_region(FAUNA if POSES.has(i) else WILD_ATLAS,Rect2(-dims*.5,dims),r)
 draw_set_transform(Vector2.ZERO)
func great_bridge():
 var a=SOUTH_A+Vector2(-13,0)
 var b=SOUTH_B+Vector2(-13,0)
 var h=(b.y-a.y)/40
 for i in 40:
  var p=a+Vector2(0,h*i)
  if not sight.known(p):continue
  box(p.x-59,p.y,118,h+1,Color("544739"))
  box(p.x-56,p.y,112,h-.8,Color("ceab7c") if i%2 else Color("dfc493"))
  box(p.x-39,p.y,78,h-.6,Color("f6cf8b"))
  if zoom>.4:
   var joint=p.x+[-20,6,24,-3][i%4]
   box(joint,p.y,1,h,Color("ba8d59"))
   box(joint+1,p.y,1,h,Color("fbe3a5"))
   box(p.x-37,p.y,74,1,Color("ffe0a3"))
  for sign_ in [-1,1]:
   var x=p.x+sign_*55
   box(p.x+sign_*43-3,p.y,6,h+1,Color("765542"))
   box(p.x+sign_*43-1,p.y,2,h+1,Color("318479"))
   box(x-5,p.y,10,h+1,Color("816457"))
   box(x-4,p.y,6,h+1,Color("f9e2b4"))
   if i%5==0:
    box(x-10,p.y-8,20,20,Color("514441"))
    box(x-8,p.y-10,16,16,Color("d9a662"))
    box(x-5,p.y-12,10,10,Color("fff1bb"))
    if i%10==0 or i==35:
     box(x-3,p.y-31,6,24,Color("413d38"))
     box(x-8,p.y-36,16,17,Color("643f36"))
     box(x-6,p.y-34,12,12,Color("ff9e38"))
     box(x-4,p.y-33,8,9,Color("fff9bd"))
     box(x-10,p.y-39,20,5,Color("234b4c"))
     box(x-6,p.y-43,12,5,Color("388377"))
     box(x-3,p.y-47,6,5,Color("ffde85"))
func pillar_art():
 if zoom<.33:return
 for w in s.wisps:
  var p=point(w.home)
  var k=clampf(zoom,.65,2.5)
  if Rect2(-80,-80,1440,880).has_point(p) and (w.seen or sight.known(w.home)):
   sprite91(9 if w.mode==2 else 8,p-Vector2(0,32*k),72*k)
   if w.mode==2:
    var core=p-Vector2(0,49*k)
    draw_circle(core,(15+2*sin(time*2.4))*k,Color("14eaff28"))
    draw_circle(core,7*k,Color("9effff52"))
   if w.mode!=2:
    var direction=w.home.direction_to(w.p)
    for i in 6:
     var x=p-Vector2(0,49*k)+direction*k*(12+i*8+fmod(time*18,8))
     draw_circle(x,5*k,Color("43ddff42"))
     draw_circle(x,2*k,Color("9dffff"))
   if zoom>.74:tag("仙灵柱",p+Vector2(0,14),JADE,13)
  var pt=point(w.p)
  if w.mode!=2 and sight.known(w.p) and Rect2(-80,-80,1440,880).has_point(pt):
   var center=pt-Vector2(0,(26+sin(time*3.4)*4)*k)
   var left=w.p.x>w.home.x
   draw_circle(center,18*k,Color("1be9ff29"))
   for j in 4:
    var d=fmod(time*12+j*5,20)
    var trail=center+Vector2((1 if left else -1)*(13+d),sin(d*.28+j)*6+4)*k
    draw_circle(trail,k*(2.0-d*.06),Color("afffffaa"))
   sprite91(10,center,47*k,left)
   if zoom>.85:tag("仙灵",pt+Vector2(0,10),JADE,13)
func frontier_unit(u,p,k):
 var machine=u.species=="machine"
 var i=4 if machine else 0
 if machine:
  if u.get("firing",0)>s.t:i=6
  elif u.get("punch",0)>s.t:i=5
 elif u.get("punch",0)>s.t:i=2
 elif u.walk:i=int(s.t*6)%2
 var size_=(83 if machine else (72 if i==2 else 64))*k
 var height=size_*POSES[i].size.y/maxf(POSES[i].size.x,POSES[i].size.y)
 var target=by_id.get(u.aim)
 var left=(target.p.x if target!=null else u.dest.x)<u.p.x
 sprite91(i,p-Vector2(0,height*.44),size_,left)
 var top=p-Vector2(0,height+10)
 if not machine and u.p.distance_to(u.home)<53:top=p+Vector2(0,19)
 tag(("耕地机" if machine else "棕熊")+"  %d"%ceili(u.hp),top,RED,14)
 bar(p.x-25,top.y+12,50,4,u.hp/u.maxhp,RED)
func lesson_box():
 var t=wild.TIPS[s.dialogs.front()]
 box(0,0,1280,720,Color("041323ad"))
 panel(349,181,582,352)
 pill("荒野见闻 · 时间暂停",640,218,JADE,13,1)
 txt(t[0],640,264,28,GOLD,1,true)
 card(382,298,516,122,"paper_soft")
 var l1=wrap_px(t[1],484,16)
 for i in mini(2,l1.size()):txt(l1[i],640,326+i*22,16,PAPER,1)
 var l2=wrap_px(t[2],484,14)
 for i in mini(2,l2.size()):txt(l2[i],640,378+i*20,14,DIM,1)
 button("ack","确  认",522,448,236,46,false,true,17)
func lessons():
 heading("旅途手册    /    "+str(s.lessons.size())+" 条见闻")
 lesson_index=clampi(lesson_index,0,maxi(0,s.lessons.size()-1))
 var max_vis=10
 var start_i=clampi(lesson_index-4,0,maxi(0,s.lessons.size()-max_vis))
 for row in mini(max_vis,s.lessons.size()-start_i):
  var j=start_i+row
  button("review_"+str(j),wild.TIPS[s.lessons[j]][0],328,154+row*37,172,33,j==lesson_index,false,14)
 if s.lessons.size()>max_vis:
  txt("%d / %d"%[lesson_index+1,s.lessons.size()],414,536,12,DIM,1)
 card(512,154,438,390,"paper_card")
 var key=s.lessons[lesson_index]
 var t=wild.TIPS[key]
 match key:
  "ruin":tile(10,Vector2(732,262),1.55)
  "camp","nest":tile(11,Vector2(732,262),1.55)
  "nail","evidence":actor_icon(2,4,Vector2(732,258),2.3)
  "abyss":abyss_art(Vector2(732,262),1.05)
  "founded":actor_icon(mini(s.who,7),0,Vector2(732,258),1.65)
  "built":tile(0,Vector2(732,258),1.55)
  "research","scholar":draw_enemy_sprite(10,Vector2(732,272),86.0)
  "talent":draw_hero_bust(s.who,Vector2(732,226),42)
  "diplomacy":sigil(9,732,226,64)
  _:
   var icon={"start":12,"box":11,"cave":3,"bear":0,"machine":4,"pillar":8,"spirit":10}.get(key,12)
   sprite91(icon,Vector2(732,226),100)
 txt(t[0],732,302,22,GOLD,1,true)
 card(526,326,410,144,"paper_soft")
 var r1=wrap_px(t[1],384,15)
 for k in mini(3,r1.size()):txt(r1[k],540,350+k*21,15,PAPER)
 var r2=wrap_px(t[2],384,14)
 for k in mini(3,r2.size()):txt(r2[k],540,418+k*20,14,DIM)
 if not observing:button("guide","追踪主线目标",564,486,336,40,false,true)
 else:button("close","返回观察",564,486,336,40)



func codex_load_cf():
 var cf=ConfigFile.new()
 cf.load(CODEX_PATH)
 return cf
func codex_unlocked(name):
 var cf=codex_load_cf()
 return bool(cf.get_value("endings",name,false))
func codex_count():
 var cf=codex_load_cf()
 var n=0
 for e in ENDINGS:
  if bool(cf.get_value("endings",e,false)):n+=1
 return n
func ending_grade():
 var score=0
 if int(s.get("reactions",0))>=12:score+=1
 if int(s.get("bosses_killed",0))>=4:score+=1
 if int(s.get("nests",0))>=1:score+=1
 if s.n.slice(0,7).filter(func(a):return a.ally).size()>=2:score+=1
 if s.evidence>=2:score+=1
 if score>=5:return "S"
 if score>=3:return "A"
 if score>=1:return "B"
 return "C"
func ending_comment():
 match s.won:
  "七国同心":return "七国旗帜并肩而立，提瓦特的黎明由所有人共同守候。"
  "文明联盟":return "松散的盟约凝成了真正的文明共同体，历史翻开了新页。"
  "无冕之王":return "没有一寸领土的旅者，却赢得了整个提瓦特的敬意。"
  "唯一帝国":return "七国尽归麾下，新的秩序将由你一人书写。"
  "孤星破晓":return "长夜将尽，孤星划破天际，残存的文明仍在呼吸。"
  "最后的文明":return "废墟之上只剩最后的灯火，但火种未曾熄灭。"
  "惨胜":return "胜利的代价沉重得令人窒息，可文明终究延续了下来。"
  "天理的代行者":return "你以代行者之名肃清了反抗者，天理的秩序得以延续。"
  "文明终焉":return "文明在重启的轮回里归于沉寂，只余史书上的残页。"
 return "纪元落幕。"
func ending_view():
 heading("终局结算   /   "+s.won)
 card(329,160,300,110,"paper_card")
 txt("结局称号",344,180,12,GOLD)
 txt(str(s.won),344,214,24,PAPER,0,true)
 var gr=ending_grade()
 pill("评级 "+gr,544,202,RED if gr=="S" else GOLD,14,1)
 txt("已解锁结局 %d / %d"%[codex_count(),ENDINGS.size()],344,248,12,DIM)
 card(642,160,305,110,"paper_soft")
 var cl=wrap_px(ending_comment(),278,14)
 for i in mini(4,cl.size()):txt(cl[i],658,186+i*23,14,PAPER)
 var pop_peak=maxi(int(s.get("pop_peak",0)),s.cities.reduce(func(v,c):return v+(c.pop if c.f<8 else 0),0))
 var maxlv=1
 for u in s.units:
  if u.kind=="army" and u.f==s.who:maxlv=maxi(maxlv,int(u.get("level",1)))
 var allies=s.n.slice(0,7).filter(func(a):return a.ally).size()
 var stats=[["耗时天数",str(int(s.t/DAY)+1)+" 天"],["总人口峰值",str(pop_peak)],["元素反应次数",str(int(s.reactions))],["清剿巢穴数",str(int(s.get("nests",0)))],["击破执政数",str(int(s.get("bosses_killed",0)))],["文明联合国家",str(allies)+" 国"],["最高功勋等级","Lv."+str(maxlv)],["重启证据",str(s.evidence)+" / 2"]]
 for i in stats.size():
  var sx=329+(i%4)*156
  var sy=282+floori(i/4.0)*72
  card(sx,sy,149,64,"paper_soft")
  txt(stats[i][0],sx+10,sy+18,12,DIM)
  txt(stats[i][1],sx+10,sy+44,17,JADE)
 button("ending_history","查看世界纪事",329,470,210,42,false,false,14)
 button("go_new_era","开启新纪元",554,470,210,42,false,true,14)
 button("menu","返回标题",779,470,168,42,false,false,14)
 txt("结局已记录至 user://codex.cfg · 可在标题页「结局图鉴」查看全部结局",640,529,12,DIM,1)

func codex_view():
 heading("结局图鉴   %d / %d"%[codex_count(),ENDINGS.size()])
 var descs={"七国同心":"七国联合并击败天理","文明联盟":"击败天理且至少有盟国","无冕之王":"降临者无领地击败天理","唯一帝国":"七国首都尽归己手","孤星破晓":"击败天理但盟友凋零","最后的文明":"击败天理仅余最后文明","惨胜":"击败天理但伤亡惨重","天理的代行者":"接受敕令，肃清诸国","文明终焉":"主角倒下或城市尽失"}
 for i in ENDINGS.size():
  var nm=ENDINGS[i]
  var un=codex_unlocked(nm)
  var bx=329+(i%2)*314
  var by=160+floori(i/2.0)*66
  draw_style_box(ui["paper_card"] if un else ui["paper_soft"],Rect2(bx,by,304,58))
  pill("已解锁" if un else "未解锁",bx+12,by+29,JADE if un else DIM,12,0)
  txt(nm,bx+88,by+24,15,GOLD if un else DIM)
  txt(str(descs.get(nm,"")),bx+88,by+43,12,PAPER if un else DIM)
 box(329,506,620,1,RIM)
 button("codex_close","返回标题",493,516,294,34,false,true,14)
