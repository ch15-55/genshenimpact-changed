# ui_kit.gd —— UI 设计系统与基础控件（里程碑 0 从 main.gd 拆出）
# 继承链：simulation.gd -> ui_kit.gd -> render_layer.gd -> hud_layer.gd -> screens_layer.gd -> main.gd
# 约定：只放配色、字体、样式缓存、通用绘制控件、以及各层共享的 UI 状态变量。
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

# ---- Wave 0 统一空间布局契约 ----
const TOP_RECT=Rect2(0,0,1280,48)
const RAIL_RECT=Rect2(6,54,94,558)
const RAIL_MIN_RECT=Rect2(6,54,42,42)
const OUTLINER_X=992
const OUTLINER_W=282
const DRAWER_NARROW=Rect2(108,54,668,654)
const DRAWER_WIDE=Rect2(108,54,1164,654)
const CIV_TOP=Rect2(380,56,500,44)
const CIV_BOTTOM=Rect2(108,556,796,152)
const CIV_RIGHT=Rect2(922,54,350,654)

# ---- Wave 0 渲染精度升级契约：共享画质状态、像素升精常量与节点引用 ----
const PX_SCALE=3

var cfg_quality=1          # 0 标准像素 / 1 精致 HD-2D（持久化 settings.cfg）
var cfg_daynight=true      # 昼夜光影与夜景灯火开关（持久化 settings.cfg 的 [video] daynight）
var hover_build_kind=-1    # Civ 6 建造抽屉悬停建筑（地图预览消费后每帧重置，随后抽屉重新写入）
var hitstop_left=0.0       # 视觉微顿帧剩余秒数（仅视觉时钟减速，headless 自动跳过）
var dash_ghosts=[]         # 主角 Shift 元素闪避残影 [from,to,at,who]
var perf_ms=16.7           # F3 平滑帧耗时（毫秒）
var fog_sprite=Sprite2D.new()
var hd_tex={}              # 缓存升级后的贴图：heroes/troops/enemies/palace/sigils/fauna/wild/tiles/small/sprites/portraits
var fx_particles=[]        # 战斗像素粒子池（由 render_layer.gd 驱动）
var ysort_buf=[]           # Y-Sort 复用缓冲，避免每帧分配

var font=SystemFont.new()

var titlefont=SystemFont.new()

var sprites=preload("res://art/actors.png")

const HEROES_TEX=preload("res://art/heroes_sheet.png")

const TROOPS_TEX=preload("res://art/troops_sheet.png")

const ENEMIES_TEX=preload("res://art/enemies_sheet.png")

const BUILDINGS_TEX=preload("res://art/buildings_sheet.png")

const TOWNS_TEX=preload("res://art/towns_sheet.png")

const CAPITALS_HD_TEX=preload("res://art/capitals_hd.png")

const CITIZENS_TEX=preload("res://art/citizens_sheet.png")

const PROPS_HD_TEX=preload("res://art/props_hd.png")

const COURT_HD_TEX=preload("res://art/court_hd.png")

const TECH_EMBLEMS_TEX=preload("res://art/tech_emblems.png")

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

var shore=Sprite2D.new()

var ultimatum=-1

const SLOT_COUNT=5

const AUTO_PATH="user://epoch_v091_auto.save"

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

var front_step=0

var intro_age=-1.0

const PROLOGUE=["在双星未曾掠过的另一种可能性中，","沉睡的天理即将苏醒。","文明一步一步走向重启的世界下，","顺从或反抗，做出你的选择吧。"]

const INTRO_END=10.2

var selected_ids={}

var stats=false

var track_open=true

var journal_fold=false

var return_to_city=false

var outliner_y=54.0

const TRACK_POS=Vector2(975,240)

var news_offset=0

var news_count=0

var news_fold=false

var pointer_mode=0

var pointers=[]

var group_ids=[]

var box_start=Vector2.ZERO

var selecting=false

const OVER = Rect2(40,74,945,567)

var borders=[]

const AUDIO=[preload("res://art/tap.wav"),preload("res://art/cast.wav"),preload("res://art/bell.wav"),preload("res://art/slash.wav"),preload("res://art/react.wav"),preload("res://art/boom.wav"),preload("res://art/alarm.wav"),preload("res://art/loot.wav")]

var border_state={}

var chunks={}

var owners={}

const SIDES=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

const PORTRAITS=preload("res://art/court.png")

const LEGION=preload("res://art/legion.png")

const COUNCIL_RECT=Rect2(112,53,1056,612)

var chamber=0

var person=-1

var enlisted=false

var district=0

var dossier=0
# ---- 宏观管理重构：全国军务 / 全局科技树 / 城市方针 界面状态 ----
var army_tab=0            # 0 征募与雇佣 / 1 现役军令
var army_kind=10          # 10 正规步兵 / 11 正规弓兵 / 12 雇佣步兵
var recruit_page=0        # 征募页城市列表翻页
var army_focus_city=-1    # 从地图兵营 F 跳转时高亮的城市
var ruin_back=-1          # 遗迹详情返回目标：32 = 全局科技树
# ---- 科技树（tab 32）与国策树（tab 34）的平移状态 ----
var tech_scroll_x=0.0     # 科技树横向滚动偏移（px）
var tech_drag=false       # 鼠标拖拽平移科技树中
var tech_drag_at=0.0
var tech_drag_scroll=0.0
var tech_era=0            # 当前高亮的时代横标（按滚动位置自动推导）
var focus_scroll=Vector2.ZERO  # 国策树二维平移偏移（px）
var focus_drag=false      # 鼠标拖拽平移国策树中
var focus_drag_at=Vector2.ZERO
var focus_drag_scroll=Vector2.ZERO
const TECH_EMBLEMS=preload("res://art/tech_emblems.png")
# 方案 A：全势力统一使用 40×40 像素头像，不再为蒙德单独挂 Sprite2D 立绘（避免画风不一致与遮挡 Tooltip）。

var tiles=preload("res://art/district.png")

var aiming=false

var hall=-1

var options=[]

var equip_id=-1

var ruin_id=0

const INFO=["攻击 +13","防御 +27","","移速 +20%","攻击 +23 · 精通 +55 · 破界","防御 +27 · 抵御天理军","弓兵 · 火元素攻击","弓兵 · 水元素攻击","弓兵 · 冰元素攻击","弓兵 · 雷元素攻击","部队移速 +35%","攻击 +28","攻击 +28","","防御 +42"]

var shop_page=false

var gear_ids=[]

var gear_page=0

var gear_slot=-1

var nearby_unit=false

const SOIL_COLOR=[Color("efc766"),Color("338266"),Color("826654"),Color("9dcb65"),Color("c1563a")]

const SUIT=["农场产量 +30%","伐木场产量 +30%","冶矿厂效率 +30%","无修正","生产建筑产出 -50%"]

var small=preload("res://art/settlement.png")

var soil_view=false

var plot_kind=0

var cached_decor=[]

var decor_bounds=Rect2()

var local_sprites=[]
# 素材已离线去背并裁成 4×2 透明精灵表，启动时只做切图，不再逐像素 CPU 抠图。

const SHEET_ANCHORS={
 "trees":[[24,40],[24,40],[24,40],[23,40],[24,41],[24,41],[24,41],[22,41]],
 "decor":[[24,43],[23,43],[23,43],[22,44],[24,38],[24,39],[24,39],[23,38]],
 "refugees":[[14,29],[14,29],[14,29],[14,29],[15,29],[15,29],[15,29],[15,29]]
}

var placing=false

var previous_soil=false

var routes=[]

var small_roads=[]

var road_revision=-1

var trail_cache=PackedVector2Array()

var trail_target=Vector2.ZERO

var trail_origin=Vector2.ZERO

var observing=false

var watching=-1

var looking=false

var dragged_right=false

var pan_at=Vector2.ZERO

var pan_start=Vector2.ZERO

var works_page=0

const PALACE=preload("res://art/capitals.png")

var route_page=0

var trade_quantity=20

var dismiss_ids=[]

var finance_from=-1

var drawer=true

var desk_page=0

var partner_id=0

var decision=""

var teardown=-1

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
 # Wave 0：世界浮标与精致血条复用的深海磨砂玻璃胶囊（圆角 6px + 1px 淡金边 + 柔和阴影；tag_pill_hi 为强调态）
 ui["tag_pill"]=_sb_flat(Color("081c26e8"),Color("b99c6278"),1,6,4,Color(0,0,0,0.35),Vector2(0,2))
 ui["tag_pill_hi"]=_sb_flat(Color("0a232ef0"),Color("e0ba6cb0"),1,6,4,Color(0,0,0,0.35),Vector2(0,2))
 # 统一抽屉：深海青墨磨砂玻璃 + 淡鎏金描边 + 柔和右侧阴影
 ui["drawer"]=_sb_flat(Color("0a222df2"),Color("d8b46a8c"),1,10,14,Color(0,0,0,0.42),Vector2(6,2))
 # 抽屉顶栏：深青标题栏，上圆角 9px 下直角 + 2px 鎏金底线
 var dhb=StyleBoxFlat.new()
 dhb.bg_color=Color("0b2832")
 dhb.set_corner_radius_all(9)
 dhb.corner_radius_bottom_left=0
 dhb.corner_radius_bottom_right=0
 dhb.border_width_bottom=2
 dhb.border_color=Color("d4ad63")
 dhb.anti_aliasing=true
 ui["drawer_hd"]=dhb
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

var cfg_edge_pan=true       # HOI4 式边缘滚屏开关（持久化 settings.cfg 的 [video] edge_pan）
var shore_l=Sprite2D.new()  # 地形东西循环左克隆精灵（由 main.gd build_shore 挂载）
var shore_r=Sprite2D.new()  # 地形东西循环右克隆精灵
var fog_l=Sprite2D.new()    # 战争迷雾东西循环左克隆精灵（由 main.gd build_fog 挂载）
var fog_r=Sprite2D.new()    # 战争迷雾东西循环右克隆精灵

func wrap_dx(wx:float, ref_x:float=cam.x) -> float: return fposmod(wx-ref_x+SIZE.x*0.5, SIZE.x)-SIZE.x*0.5
func wrap_in_x(rect:Rect2, half_w:float) -> bool: return absf(wrap_dx(rect.get_center().x, cam.x)) <= half_w + rect.size.x*0.5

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

func chip(text,x,y,accent,sz=10,align=0,txt_color=Color("fff8e8")):
 var s_=str(text)
 var tw=font.get_string_size(s_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var w=tw+14.0
 var h=float(maxi(17,sz+8))
 var px=x if align==0 else (x-w*.5 if align==1 else x-w)
 var key="chip_%s_%d" % [accent.to_html(false),sz]
 if not ui.has(key):
  ui[key]=_sb_flat(Color(accent.r,accent.g,accent.b,.93),Color(1,1,1,.24),1,6,0)
 draw_style_box(ui[key],Rect2(px,y-h*.5,w,h))
 draw_string(font,Vector2(px+7,y+sz*.36),s_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,txt_color)
 return w

func emblem(idx,x,y,diam):
 var cell=float(TECH_EMBLEMS.get_width())/4.0
 var ci=posmod(int(idx),16)
 var cx=float(ci%4)*cell
 var cy=float(floori(ci/4.0))*cell
 draw_texture_rect_region(TECH_EMBLEMS,Rect2(x-diam*.5,y-diam*.5,diam,diam),Rect2(cx,cy,cell,cell))

func _emblem_tinted(idx,x,y,diam,tint=Color.WHITE):
 var cell=float(TECH_EMBLEMS.get_width())/4.0
 var ci=posmod(int(idx),16)
 var cx=float(ci%4)*cell
 var cy=float(floori(ci/4.0))*cell
 draw_texture_rect_region(TECH_EMBLEMS,Rect2(x-diam*.5,y-diam*.5,diam,diam),Rect2(cx,cy,cell,cell),tint)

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

func wrap_text(text,n):
 var out=[]
 var i=0
 while i<text.length():
  out.append(text.substr(i,n))
  i+=n
 return out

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

# ============================ Wave 0：统一抽屉契约（供 Wave 1 各层复用） ============================
func current_rail_rect():return RAIL_RECT if drawer else RAIL_MIN_RECT

func panel_style(t):
 if t==8 or (t==0 and sub==0):return "civ_city"
 if t==0 or t in [1,11,16,19,20,21,23,25,27,31]:return "drawer_narrow"
 if t in [2,7,32,33,34]:return "drawer_wide"
 return "modal"

func drawer_frame(rect,title,sigil_idx=11):
 paper_mode=false
 draw_style_box(ui["drawer"],rect)
 draw_style_box(ui["drawer_hd"],Rect2(rect.position.x,rect.position.y,rect.size.x,48))
 sigil(sigil_idx,rect.position.x+28,rect.position.y+24,28)
 txt(title,rect.position.x+50,rect.position.y+24,22,Color("fff1cf"),0,true)
 button("close","×",rect.end.x-52,rect.position.y+8,38,32,false,false,21)
 paper_mode=true

func drawer_header_btn(rect,key,label,right_offset,w,on=false,prime=false,sz=13):
 var was=paper_mode
 paper_mode=false
 button(key,label,rect.end.x-right_offset-w,rect.position.y+8,w,32,on,prime,sz)
 paper_mode=was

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

# ============================ 里程碑 2 / 精修：共享 UI 状态与镜头震动 ============================
var diff_id=1              # 选角页难度：0 休闲 / 1 标准 / 2 终焉
var endless_sel=false      # 选角页无尽模式开关
var world_page=0           # 世界局势面板：0 神心/深渊，1 七国危机列表，2 危机详情
var crisis_focus=0
var bounty_fold=false      # 冒险悬赏折叠状态（false=仅标题栏）
var bounty_pin=Vector2.ZERO
var bounty_pin_until=0.0
var a_down_at=-1.0         # 短按 A 触发攻击移动
var attack_move=false
var squad_digit_at=-1.0
var squad_digit_key=-1
var cfg_shake=true         # 镜头震动开关（持久化 settings.cfg）
var shake_until=0.0
var shake_power=0.0
var shake_vec=Vector2.ZERO

func shake(power=4.0):
 if not cfg_shake:return
 if time>=shake_until:shake_power=power
 else:shake_power=maxf(shake_power,power)
 shake_until=time+0.16

# 视觉微顿帧：只让渲染时钟短暂减速，不冻结模拟计时；headless 下直接忽略，保证回归零影响。
func request_hitstop(sec=0.03):
 if DisplayServer.get_name()=="headless":return
 hitstop_left=maxf(hitstop_left,clampf(sec,0.025,0.045))

func update_shake():
 if not cfg_shake or time>=shake_until:
  shake_vec=Vector2.ZERO
  return
 var amp=shake_power*clampf((shake_until-time)/0.16,0.0,1.0)
 shake_vec=Vector2(randf_range(-amp,amp),randf_range(-amp,amp))

# ============================ Wave 0：渲染精度升级契约（共享纹理转换工具与 Wave 1 占位） ============================
# 纯图像转换：只走 Image 的 CPU 侧处理并在 headless 下安全运行（返回带 Mipmap 的 ImageTexture）。
# 先 duplicate() 再处理：get_image() 可能返回源贴图共享的 Image，直接改写会污染原图缓存。
func make_mip_tex(src:Texture2D) -> Texture2D:
 if src==null:return null
 var raw=src.get_image()
 if raw==null:return src
 var img:Image=raw.duplicate() as Image
 if img.is_compressed():img.decompress()
 img.convert(Image.FORMAT_RGBA8)
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

# 像素升精：先用 NEAREST 放大 scale_i 倍保留清晰像素方块，再生成 Mipmap；缩小时仅 1/PX_SCALE 像素边缘
# 享受硬件 Mipmap/双线性抗锯齿，等价于零开销 Sharp-Bilinear 像素过滤。
func make_sharp_pixel_tex(src:Texture2D,scale_i:int=PX_SCALE) -> Texture2D:
 if src==null:return null
 var raw=src.get_image()
 if raw==null:return src
 var img:Image=raw.duplicate() as Image
 if img.is_compressed():img.decompress()
 img.convert(Image.FORMAT_RGBA8)
 scale_i=maxi(scale_i,1)
 img.resize(img.get_width()*scale_i,img.get_height()*scale_i,Image.INTERPOLATE_NEAREST)
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

# 以下三个空壳占位供 Wave 1 Worker B 在 render_layer.gd 中覆盖实现，确保其他 Worker 独立检查不报未定义。
func prepare_hd_textures():pass

func world_atmosphere():pass

func spawn_pixel_burst(_p,_col,_count=10,_speed=55.0):pass

# ============================ 华丽视觉原语（维多利亚 3 × 文明 6 × HOI4 插画风） ============================
# 六个核心管理界面（科技树 / 国策树 / 外交 / 人才 / 城市方针 / 军务与世界局势）共用的深色插画风底板。
# 约定：下列 d* 原语一律不经过 paper_mode 调色，深底浅字高对比；纯程序绘制，headless 安全。

# 直出文本宽度（不经过 paper_mode）。
func dtw(text,sz=12,fancy=false):
 return (titlefont if fancy else font).get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x

# 按最大宽度自动收缩字号（最小 min_sz）。
func fit_txt(text,maxw,base,min_sz=9):
 var sz=base
 var t=str(text)
 while sz>min_sz and dtw(t,sz)>maxw:sz-=1
 return sz

# 统一深色面板：即时改写的共享 StyleBoxFlat（radius / 描边 / 阴影），每次绘制后立即消费。
func dpanel(rect,bg,border=Color(0,0,0,0),radius=8,bw=1,sh=0,shc=Color(0,0,0,0),sho=Vector2.ZERO):
 if not ui.has("dsb"):ui["dsb"]=_sb_flat(bg,border,bw,radius,sh,shc,sho)
 var sb:StyleBoxFlat=ui["dsb"]
 sb.bg_color=bg
 sb.border_color=border
 sb.border_width_left=bw
 sb.border_width_right=bw
 sb.border_width_top=bw
 sb.border_width_bottom=bw
 sb.set_corner_radius_all(radius)
 sb.shadow_size=sh
 sb.shadow_color=shc
 sb.shadow_offset=sho
 sb.anti_aliasing=true
 draw_style_box(sb,rect)

# 水平 / 垂直四角渐变（深空底板、丝绸、横幅光泽底层）。
func dgrad_h(rect,c_left,c_right):
 draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([c_left,c_right,c_right,c_left]))

func dgrad_v(rect,c_top,c_bot):
 draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([c_top,c_top,c_bot,c_bot]))

# 直出文字：x 为锚点（align 0 左 / 1 中 / 2 右），y 为字顶参考；shadow.a<=0 关闭描影。
func dtxt(msg,x,y,sz,c,align=0,fancy=false,shadow=Color(0.01,0.03,0.05,0.78)):
 var ft=titlefont if fancy else font
 var text=str(msg)
 var w=ft.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var px=x if align==0 else (x-w*.5 if align==1 else x-w)
 var py=y+sz*.36
 if shadow.a>0.0:draw_string(ft,Vector2(px+1.0,py+1.6),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,shadow)
 draw_string(ft,Vector2(px,py),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
 return w

# 通用 HD 精灵表单元格绘制（cols×rows 等分，mipmap 贴图由 hd_tex 提供）。
func dsheet(key,fallback,cols,rows,idx,rect,mod=Color.WHITE):
 var tex=hd_tex.get(key,fallback)
 if tex==null:return
 var total=int(cols)*int(rows)
 var i=clampi(int(idx),0,total-1)
 var cw=float(tex.get_width())/float(cols)
 var ch=float(tex.get_height())/float(rows)
 var src=Rect2(float(i%int(cols))*cw,floori(float(i)/float(cols))*ch,cw,ch)
 draw_texture_rect_region(tex,rect,src,mod)

# 深色底上的精致胶囊标签（filled=true 为彩色实心，false 为半透明描边）。
func dchip(text,x,y,accent,sz=10,align=0,filled=false,txt_col=null):
 var s=str(text)
 var tw=dtw(s,sz)
 var w=tw+14.0
 var h=float(maxi(17,sz+8))
 var px=x if align==0 else (x-w*.5 if align==1 else x-w)
 dpanel(Rect2(px,y-h*.5,w,h),Color(accent.r,accent.g,accent.b,0.92 if filled else 0.17),Color(accent.r,accent.g,accent.b,0.95 if filled else 0.62),6,1.0)
 var tc=txt_col if txt_col!=null else (Color("1a1208") if filled else accent.lightened(0.45))
 dtxt(s,px+w*.5,y,sz,tc,1,false,Color(0,0,0,0.0))
 return w

# 金线分隔：两端渐隐 + 中央菱形铆钉。
func ddivider(x0,x1,y,col=Color("d7ae6288"),rivet=true):
 var mx=(x0+x1)*.5
 var c0=Color(col.r,col.g,col.b,0.0)
 var cm=Color(col.r,col.g,col.b,col.a)
 draw_polygon(PackedVector2Array([Vector2(x0,y-0.6),Vector2(mx,y-0.6),Vector2(mx,y+0.6),Vector2(x0,y+0.6)]),PackedColorArray([c0,cm,cm,c0]))
 draw_polygon(PackedVector2Array([Vector2(mx,y-0.6),Vector2(x1,y-0.6),Vector2(x1,y+0.6),Vector2(mx,y+0.6)]),PackedColorArray([cm,c0,c0,cm]))
 if rivet:mark(mx,y,col.lightened(0.25),3.0)

# ---- 原语 1：鎏金彩绘科技圆徽章（tech_emblems.png 4×4×128） ----
# slot 可为 0..15 槽位，或任意字符串（按稳定散列落到 0..15，供国策节点复用）。
func emblem_slot_index(slot):
 if typeof(slot)==TYPE_STRING or typeof(slot)==TYPE_STRING_NAME:
  var h=0
  var s=str(slot)
  for i in s.length():h=(h*131+s.unicode_at(i))%9973
  return h%16
 return posmod(int(slot),16)

func draw_tech_emblem(slot,center,diam,tint=Color.WHITE):
 var idx=emblem_slot_index(slot)
 var tex=hd_tex.get("tech_emblems",TECH_EMBLEMS_TEX)
 if tex==null:return
 var cell=float(tex.get_width())/4.0
 var src=Rect2(float(idx%4)*cell,float(idx/4)*cell,cell,cell)
 var c=Vector2(round(center.x),round(center.y))
 draw_texture_rect_region(tex,Rect2(c-Vector2(diam*.5,diam*.5),Vector2(diam,diam)),src,tint)

# 常数：科技节点 icon → 徽章槽位（直接取 nd.icon，0..15）；缺省按分支取色。

# ---- 原语 2：黄铜雕花四角（L 形折角 + 内嵌菱形铆钉） ----
func draw_ornate_corners(rect,col=Color("d7ae62cc"),sz=11.0):
 var x0=rect.position.x
 var y0=rect.position.y
 var x1=rect.end.x
 var y1=rect.end.y
 var sh=Color(0.01,0.03,0.05,col.a*0.5)
 var corners=[[x0,y0,1.0,1.0],[x1,y0,-1.0,1.0],[x0,y1,1.0,-1.0],[x1,y1,-1.0,-1.0]]
 for cn in corners:
  var cx=float(cn[0])
  var cy=float(cn[1])
  var dx=float(cn[2])
  var dy=float(cn[3])
  var px=cx+dx*2.0
  var py=cy+dy*2.0
  var ax=px+dx*sz
  var ay=py+dy*sz
  # 暗影底 + 主 L 折角
  draw_line(Vector2(px+1.2,py+1.5),Vector2(ax+1.2,py+1.5),Color(sh.r,sh.g,sh.b,sh.a*0.8),2.6,true)
  draw_line(Vector2(px+1.2,py+1.5),Vector2(px+1.2,ay+1.5),Color(sh.r,sh.g,sh.b,sh.a*0.8),2.6,true)
  draw_line(Vector2(px,py),Vector2(ax,py),col,2.2,true)
  draw_line(Vector2(px,py),Vector2(px,ay),col,2.2,true)
  # 内嵌复线
  var c2=Color(col.r,col.g,col.b,col.a*0.52)
  var px2=cx+dx*5.6
  var py2=cy+dy*5.6
  draw_line(Vector2(px2,py2),Vector2(px2+dx*(sz-3.6),py2),c2,1.0,true)
  draw_line(Vector2(px2,py2),Vector2(px2,py2+dy*(sz-3.6)),c2,1.0,true)
  # 折角端小菱形 + 内嵌菱形铆钉
  mark(ax,py,Color(col.r,col.g,col.b,col.a*0.92),2.0)
  mark(px,ay,Color(col.r,col.g,col.b,col.a*0.92),2.0)
  var rx=px2+dx*2.4
  var ry=py2+dy*2.4
  mark(rx,ry,col.lightened(0.28),3.0)
  mark(rx,ry,Color(col.r*0.42,col.g*0.34,col.b*0.22,minf(1.0,col.a+0.15)),1.2)

# ---- 原语 3：垂挂燕尾丝绸国旗（金色横杆 + 流苏球 / 国色渐变主绸 / 金色双细边刺绣 / 元素菱形光徽） ----
# f_idx 0..7（七国 + 星旅盟）；sigil_idx>=0 时中央改嵌指定 sigil 图标。
func draw_silk_banner(x,y,w,h,f_idx,sigil_idx=-1):
 var f=clampi(int(f_idx),0,7)
 var ec=Color(FLAG[f])
 var base=Color(ec.r,ec.g,ec.b)
 base.s=clampf(base.s*1.18,0.0,1.0)
 base.v=clampf(base.v*0.86,0.0,1.0)
 var sx=maxf(2.5,w*0.085)
 var cx0=x+sx
 var cx1=x+w-sx
 var ct=y+h*0.105
 var cb=y+h-1.5
 var mx=(cx0+cx1)*.5
 var nh=clampf(h*0.17,4.0,h*0.24)
 var top=base.lightened(0.24)
 var mid=base
 var bot=base.darkened(0.44)
 var tip=base.darkened(0.20)
 # 投影
 draw_colored_polygon(PackedVector2Array([Vector2(cx0+1.6,ct+2.2),Vector2(cx1+1.6,ct+2.2),Vector2(cx1+1.6,cb+2.2),Vector2(mx+1.6,cb-nh+2.2),Vector2(cx0+1.6,cb+2.2)]),Color(0,0,0,0.34))
 # 主绸：燕尾形五边形，按顶点插值做上亮下深的丝绸渐变
 draw_polygon(PackedVector2Array([Vector2(cx0,ct),Vector2(cx1,ct),Vector2(cx1,cb),Vector2(mx,cb-nh),Vector2(cx0,cb)]),PackedColorArray([top,top,bot,tip,mid]))
 # 绸面垂坠明暗褶
 var cw=cx1-cx0
 var light=Color(1,1,1,0.11)
 var dark=Color(0,0,0,0.18)
 draw_colored_polygon(PackedVector2Array([Vector2(cx0+cw*0.16,ct),Vector2(cx0+cw*0.36,ct),Vector2(cx0+cw*0.34,cb-2.0),Vector2(cx0+cw*0.14,cb-2.0)]),light)
 draw_colored_polygon(PackedVector2Array([Vector2(cx0+cw*0.56,ct),Vector2(cx0+cw*0.70,ct),Vector2(cx0+cw*0.70,cb-1.0),Vector2(cx0+cw*0.56,cb-1.0)]),dark)
 draw_colored_polygon(PackedVector2Array([Vector2(cx0+cw*0.80,ct),Vector2(cx0+cw*0.88,ct),Vector2(cx0+cw*0.88,cb-1.0),Vector2(cx0+cw*0.80,cb-1.0)]),Color(1,1,1,0.07))
 # 斜向丝绸高光
 draw_colored_polygon(PackedVector2Array([Vector2(cx0,ct+h*0.20),Vector2(cx1,ct+h*0.06),Vector2(cx1,ct+h*0.15),Vector2(cx0,ct+h*0.30)]),Color(1,1,1,0.07))
 # 金色双细边刺绣
 var gold=Color("f5d78c")
 var b1=clampf(w*0.055,1.8,3.2)
 var e1=Color(gold.r,gold.g,gold.b,0.92)
 draw_polyline(PackedVector2Array([Vector2(cx0+b1,ct+b1*0.7),Vector2(cx1-b1,ct+b1*0.7),Vector2(cx1-b1,cb-b1*1.25),Vector2(mx,cb-nh+b1*0.95),Vector2(cx0+b1,cb-b1*1.25),Vector2(cx0+b1,ct+b1*0.7)]),e1,maxf(1.0,w*0.024),true)
 var b2=b1+clampf(w*0.045,1.5,2.4)
 var e2=Color(gold.r,gold.g,gold.b,0.46)
 draw_polyline(PackedVector2Array([Vector2(cx0+b2,ct+b2*0.7),Vector2(cx1-b2,ct+b2*0.7),Vector2(cx1-b2,cb-b2*1.2),Vector2(mx,cb-nh+b2*0.92),Vector2(cx0+b2,cb-b2*1.2),Vector2(cx0+b2,ct+b2*0.7)]),e2,maxf(0.8,w*0.016),true)
 # 中央徽记：元素菱形光徽，或指定 sigil
 var ey=ct+(cb-nh*0.45-ct)*0.46
 var rd=clampf(minf(w*0.30,h*0.30),5.5,18.0)
 var glow=0.5+0.5*sin(time*2.2+float(f)*1.3)
 draw_circle(Vector2(mx,ey),rd*1.42,Color(ec.r,ec.g,ec.b,0.16+0.07*glow))
 draw_arc(Vector2(mx,ey),rd*1.16,0,TAU,28,Color(gold.r,gold.g,gold.b,0.88),maxf(1.0,w*0.028),true)
 draw_arc(Vector2(mx,ey),rd*0.96,0,TAU,24,Color(0.03,0.09,0.13,0.55),maxf(2.0,rd*0.24),true)
 draw_circle(Vector2(mx,ey),rd*0.82,Color(0.035,0.09,0.125,0.92))
 if sigil_idx>=0:
  sigil(sigil_idx,mx,ey,rd*1.46)
 else:
  var d1=rd*0.74
  mark(mx,ey,Color("fff1cf"),d1)
  mark(mx,ey,Color(ec.r*0.55,ec.g*0.55,ec.b*0.55).lerp(Color("fff6dc"),0.35),d1*0.68)
  mark(mx,ey,Color(1,1,1,0.85),d1*0.26)
  draw_circle(Vector2(mx-rd*0.34,ey-rd*0.34),maxf(0.9,rd*0.10),Color(1,1,1,0.85))
 # 金色横杆 + 两端流苏球
 var ry=y+h*0.045
 var rh=maxf(3.0,h*0.052)
 var rx0=x+w*0.035
 var rx1=x+w-w*0.035
 dpanel(Rect2(rx0-1.0,ry-1.0,rx1-rx0+2.0,rh+2.0),Color(0.12,0.08,0.03,0.9),Color(0,0,0,0),3,1)
 dgrad_v(Rect2(rx0,ry,rx1-rx0,rh),Color("ffe6a8"),Color("a5762c"))
 draw_line(Vector2(rx0+2.0,ry+rh*0.32),Vector2(rx1-2.0,ry+rh*0.32),Color(1,0.98,0.86,0.7),maxf(0.8,rh*0.18),true)
 # 杆下鎏金小流苏
 var tick=maxf(2.5,w*0.09)
 var tx=cx0+2.0
 while tx<cx1-2.0:
  draw_line(Vector2(tx,ry+rh),Vector2(tx,ct+maxf(2.0,h*0.028)),Color(gold.r,gold.g,gold.b,0.55),maxf(0.8,w*0.012),true)
  tx+=tick
 for bx in [rx0,rx1]:
  var br=maxf(2.6,h*0.048)
  var drop=maxf(5.5,h*0.11)
  # 垂绳与流苏球
  draw_line(Vector2(bx,ry+rh*0.5),Vector2(bx,ry+rh*0.5+drop),Color(gold.r,gold.g,gold.b,0.85),maxf(1.0,w*0.022),true)
  draw_circle(Vector2(bx,ry+rh*0.5+drop+br*0.4),br*0.78,Color("d7ae62"))
  draw_circle(Vector2(bx,ry+rh*0.5+drop+br*0.4),br*0.40,Color("fff1cf"))
  # 杆端鎏金球
  draw_circle(Vector2(bx,ry+rh*0.5),br,Color("8a6224"))
  draw_circle(Vector2(bx,ry+rh*0.5),br*0.86,Color("e3bc6c"))
  draw_circle(Vector2(bx-br*0.28,ry+rh*0.5-br*0.28),br*0.36,Color("fff4d4"))

# ---- 原语 4：维多利亚 3 式插画横幅（国家渐变 + 主城剪影 + 丝绸国旗 + 执政神立绘 + 黄铜四角 + 奶金标题） ----
func draw_hero_banner_header(rect,f_idx,title,subtitle):
 var f=clampi(int(f_idx),0,7)
 var ec=Color(FLAG[f])
 var r=rect
 # 外框：深海青墨底 + 鎏金边 + 柔和投影
 dpanel(r,Color("081a24f7"),Color("d7ae62c8"),8,1.2,10,Color(0,0,0,0.42),Vector2(0,4))
 var inner=r.grow(-5.0)
 # 渐变底：左深青墨 → 右国家元素色（暗调）
 var cl=Color("0a2030")
 var cr=Color(ec.r*0.44,ec.g*0.44,ec.b*0.44)
 var cm=cl.lerp(cr,0.42)
 var iy=inner.position.y
 var ih=inner.size.y
 draw_polygon(PackedVector2Array([Vector2(inner.position.x,iy),Vector2(inner.position.x+inner.size.x*0.5,iy),Vector2(inner.position.x+inner.size.x*0.5,iy+ih),Vector2(inner.position.x,iy+ih)]),PackedColorArray([cl,cm,cm,cl]))
 draw_polygon(PackedVector2Array([Vector2(inner.position.x+inner.size.x*0.5,iy),Vector2(inner.end.x,iy),Vector2(inner.end.x,iy+ih),Vector2(inner.position.x+inner.size.x*0.5,iy+ih)]),PackedColorArray([cm,cr,cr,cm]))
 # 顶部柔光 + 底部压暗，增强插画层次
 dgrad_v(Rect2(inner.position.x,inner.position.y,inner.size.x,ih*0.42),Color(1,1,1,0.07),Color(1,1,1,0.0))
 dgrad_v(Rect2(inner.position.x,inner.end.y-ih*0.36,inner.size.x,ih*0.36),Color(0,0,0,0.0),Color(0.01,0.03,0.05,0.42))
 # 右侧 12–18% 透明度本国高清主城剪影
 var cap_sz=ih*1.16
 var cap_x=inner.end.x-cap_sz*0.88
 var cap_y=inner.position.y+(ih-cap_sz)*0.5-ih*0.04
 dsheet("capitals_hd",CAPITALS_HD_TEX,4,2,f,Rect2(cap_x,cap_y,cap_sz,cap_sz),Color(1,1,1,0.17))
 # 主城前再叠一层国家色薄雾，保证剪影融入底色
 dgrad_h(Rect2(inner.end.x-ih*0.70,inner.position.y,ih*0.70,ih),Color(cr.r,cr.g,cr.b,0.0),Color(cr.r,cr.g,cr.b,0.34))
 # 左侧垂挂丝绸国旗 + 执政神全身高清立绘
 var flag_w=clampf(ih*0.50,34.0,52.0)
 var flag_x=r.position.x+11.0
 draw_silk_banner(flag_x,r.position.y+6.0,flag_w,ih-8.0,f)
 # 执政神立绘：元素色光晕 + 金环 + 全身像
 var hero_sz=ih*1.02
 var hero_x=flag_x+flag_w+2.0
 var hero_y=r.position.y+(ih-hero_sz)*0.5+0.5
 var hc=Vector2(hero_x+hero_sz*0.5,hero_y+hero_sz*0.52)
 var pulse=0.5+0.5*sin(time*1.8+float(f))
 draw_circle(hc,hero_sz*0.40,Color(ec.r,ec.g,ec.b,0.16+0.05*pulse))
 draw_arc(hc,hero_sz*0.40,0,TAU,36,Color(ec.r,ec.g,ec.b,0.50),1.6,true)
 draw_arc(hc,hero_sz*0.43,0,TAU,36,Color("d7ae6288"),1.0,true)
 dsheet("heroes",HEROES_TEX,4,2,f,Rect2(hero_x,hero_y,hero_sz,hero_sz))
 # 标题 + 副标题（奶金，自动限宽在左侧 58%）
 var tx=hero_x+hero_sz+4.0
 var maxw=maxf(160.0,r.end.x-tx-r.size.x*0.30)
 var tsz=fit_txt(str(title),maxw,23,15)
 dtxt(str(title),tx,r.position.y+ih*0.20,tsz,Color("fff0cc"),0,true)
 var fsz=fit_txt(str(subtitle),maxw,11,9)
 dtxt(str(subtitle),tx,r.position.y+ih*0.20+tsz+8.0,fsz,Color("ecd6a6"),0,false,Color(0.01,0.03,0.05,0.62))
 # 金线 + 菱形装饰
 var ly=r.position.y+ih*0.20+tsz+8.0+fsz+9.0
 if ly<r.end.y-9.0:
  draw_line(Vector2(tx,ly),Vector2(tx+minf(maxw*0.62,180.0),ly),Color(0.85,0.68,0.38,0.62),1.0,true)
  mark(tx,ly,Color("ffe0a0"),2.6)
  draw_line(Vector2(tx+10.0,ly),Vector2(tx+minf(maxw*0.42,120.0),ly),Color(0.85,0.68,0.38,0.34),1.0,true)
 # 黄铜四角 + 内框细线
 draw_rect(inner,Color(0.85,0.68,0.40,0.30),false,1.0)
 draw_ornate_corners(r,Color("e2bb70d8"),12.0)

# ---- 原语 5：科技树 / 国策树发光能量流动连线 ----
func _poly_len(pts):
 var total=0.0
 for i in range(1,pts.size()):total+=pts[i-1].distance_to(pts[i])
 return total

func _poly_at(pts,d):
 var left=d
 for i in range(1,pts.size()):
  var a=pts[i-1]
  var b=pts[i]
  var seg=a.distance_to(b)
  if left<=seg or i==pts.size()-1:
   var t=0.0 if seg<=0.0001 else clampf(left/seg,0.0,1.0)
   return a.lerp(b,t)
  left-=seg
 return pts[pts.size()-1]

func _dashed_poly(pts,col,width=1.4,dash=4.0,gap=4.0):
 var period=dash+gap
 var cursor=0.0
 for i in range(1,pts.size()):
  var a=pts[i-1]
  var b=pts[i]
  var seg=a.distance_to(b)
  if seg<=0.001:continue
  var dir=(b-a)/seg
  var pos=0.0
  while pos<seg-0.001:
   var phase=fposmod(cursor+pos,period)
   if phase<dash:
    var run=maxf(0.4,minf(dash-phase,seg-pos))
    draw_line(a+dir*pos,a+dir*(pos+run),col,width,true)
    pos+=run+0.05
   else:
    pos+=maxf(0.4,minf(period-phase,seg-pos))+0.05
  cursor=fposmod(cursor+seg,period)

func draw_flow_line(pts,col,active=false,done=false):
 if pts.size()<2:return
 if done:
  # 已完成：发光翡翠 / 鎏金实线（外晕 + 主芯 + 高光 + 端点光珠）
  draw_polyline(pts,Color(col.r,col.g,col.b,0.18),7.0,true)
  draw_polyline(pts,Color(col.r,col.g,col.b,0.88),2.4,true)
  draw_polyline(pts,Color(minf(1.0,col.r+0.35),minf(1.0,col.g+0.32),minf(1.0,col.b+0.25),0.62),0.9,true)
  for p in [pts[0],pts[pts.size()-1]]:
   draw_circle(p,4.6,Color(col.r,col.g,col.b,0.24))
   draw_circle(p,2.5,Color(minf(1.0,col.r+0.25),minf(1.0,col.g+0.22),minf(1.0,col.b+0.18),0.95))
 elif active:
  # 正在研发 / 推进：金色底线上每隔 40px 一组亮金能量光点（带拖尾）沿折线匀速流向目标节点
  draw_polyline(pts,Color(col.r,col.g,col.b,0.26),3.2,true)
  draw_polyline(pts,Color(col.r,col.g,col.b,0.62),1.3,true)
  var total=_poly_len(pts)
  if total<=0.5:return
  var spacing=40.0
  var speed=54.0
  var shift=fposmod(time*speed,spacing)
  var n=int(total/spacing)+2
  for k in n:
   var d=shift+float(k)*spacing
   if d>total:continue
   var fade=clampf(minf(d,total-d)/10.0,0.0,1.0)
   if fade<=0.03:continue
   # 拖尾残光
   for tr in [8.0,4.0]:
    if d-tr>=0.0:
     var q=_poly_at(pts,d-tr)
     draw_circle(q,2.1,Color(1.0,0.80,0.34,0.20*fade))
     draw_circle(q,1.1,Color(1.0,0.92,0.62,0.42*fade))
   var p=_poly_at(pts,d)
   var puls=0.85+0.15*sin(time*6.0+float(k))
   draw_circle(p,6.6*puls,Color(1.0,0.76,0.26,0.22*fade))
   draw_circle(p,3.4,Color(1.0,0.84,0.36,0.94*fade))
   draw_circle(p,1.7,Color(1.0,0.98,0.88,fade))
 else:
  # 未解锁 / 未完成：细腻虚暗线
  _dashed_poly(pts,Color(col.r,col.g,col.b,col.a),1.5,4.0,4.0)

