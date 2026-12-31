# main.gd —— 主控制器（输入、主循环、指令分发、存档与流程状态）
# 里程碑 0 之后只保留输入 / 主循环 / 指令分发等控制器逻辑；
# 渲染、HUD、弹窗分别位于 render_layer.gd / hud_layer.gd / screens_layer.gd。
extends "res://screens_layer.gd"

# Wave 1：记录 Civ 6 城市视图当前已居中的城市；仅在进入/切换城市时居中一次，不打断玩家自由平移。
var civ_view_city=-1
# HOI4 式边缘滚屏：屏幕四边感应带宽度（px）与普通地图 WASD 自动回锁计时。
const EDGE_MARGIN=22.0
var wasd_relock=0.0

func load_settings():
 var cf=ConfigFile.new()
 if cf.load(SETTINGS_PATH)==OK:
  cfg_music=clampf(float(cf.get_value("audio","music",cfg_music)),0.0,1.0)
  cfg_sfx=clampf(float(cf.get_value("audio","sfx",cfg_sfx)),0.0,1.0)
  cfg_fullscreen=bool(cf.get_value("video","fullscreen",cfg_fullscreen))
  cfg_res=int(cf.get_value("video","resolution",cfg_res))
  cfg_quality=clampi(int(cf.get_value("video","quality",cfg_quality)),0,1)
  cfg_shake=bool(cf.get_value("video","shake",cfg_shake))
  cfg_daynight=bool(cf.get_value("video","daynight",cfg_daynight))
  cfg_edge_pan=bool(cf.get_value("video","edge_pan",cfg_edge_pan))
 cfg_res=clampi(cfg_res,0,RESOLUTIONS.size()-1)
 apply_settings()

func save_settings():
 var cf=ConfigFile.new()
 cf.set_value("audio","music",cfg_music)
 cf.set_value("audio","sfx",cfg_sfx)
 cf.set_value("video","fullscreen",cfg_fullscreen)
 cf.set_value("video","resolution",cfg_res)
 cf.set_value("video","quality",cfg_quality)
 cf.set_value("video","shake",cfg_shake)
 cf.set_value("video","daynight",cfg_daynight)
 cf.set_value("video","edge_pan",cfg_edge_pan)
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
 # 东西向圆柱循环：左右各挂一份克隆精灵，共享地形贴图与着色器材质，跨接缝时与本体无缝衔接海面。
 for clone in [shore_l,shore_r]:
  clone.texture=land
  clone.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  clone.centered=false
  clone.z_index=-2
  clone.material=shore.material
  clone.visible=false
  add_child(clone)

func build_fog():
 # 战争迷雾精灵：z=-1 位于海岸地形（shore，z=-2）之上、主节点绘制的角色 / 城镇 / HUD 之下；全屏列国全图时隐藏。
 fog_sprite.centered=false
 fog_sprite.z_index=-1
 fog_sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 # 标题阶段尚未开局，sight 视野纹理为空；进入战局后在 _draw() 首帧绑定 sight.texture()。
 if sight.tex!=null:fog_sprite.texture=sight.texture()
 fog_sprite.visible=false
 # headless 无渲染设备，跳过着色器挂载避免 shader 报错；有设备时启用像素抖动云雾着色器。
 if DisplayServer.get_name()!="headless" and ResourceLoader.exists("res://fog.gdshader"):
  var shader=load("res://fog.gdshader")
  if shader!=null:
   var mat=ShaderMaterial.new()
   mat.shader=shader
   mat.set_shader_parameter("detail_level",float(cfg_quality))
   mat.set_shader_parameter("elapsed_time",time)
   if fog_sprite.texture!=null:mat.set_shader_parameter("veil_tex",fog_sprite.texture)
   fog_sprite.material=mat
 add_child(fog_sprite)
 # 东西向圆柱循环：迷雾左右克隆共享贴图与材质，跨接缝时视野云雾同步无缝铺开。
 for clone in [fog_l,fog_r]:
  clone.texture=fog_sprite.texture
  clone.material=fog_sprite.material
  clone.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  clone.centered=false
  clone.z_index=-1
  clone.visible=false
  add_child(clone)

func sync_fog():
 # 迷雾精灵与 shore 共用世界投影：每帧同步贴图、位置与着色器参数（_draw 内调用，不单独排队重绘）。
 # 列国全图（tab==6）或非地图界面时，本体与左右克隆一并隐藏。
 if screen!="map" or tab==6:
  fog_sprite.visible=false
  fog_l.visible=false
  fog_r.visible=false
  return
 var vt=sight.texture() if sight.tex!=null else null
 if vt!=null and fog_sprite.texture!=vt:fog_sprite.texture=vt
 for clone in [fog_l,fog_r]:
  if clone.texture!=fog_sprite.texture:clone.texture=fog_sprite.texture
  if clone.material!=fog_sprite.material:clone.material=fog_sprite.material
 fog_sprite.visible=true
 if fog_sprite.texture!=null:
  fog_sprite.scale=SIZE*zoom/fog_sprite.texture.get_size()
  for clone in [fog_l,fog_r]:clone.scale=fog_sprite.scale
 if fog_sprite.material is ShaderMaterial:
  var mat=fog_sprite.material as ShaderMaterial
  if vt!=null:mat.set_shader_parameter("veil_tex",vt)
  mat.set_shader_parameter("elapsed_time",time)
  mat.set_shader_parameter("detail_level",float(cfg_quality))
 # 具体坐标与逐份可见性由 render_layer.gd map_draw() 按 base_x ± span_x 逐帧同步。

func _ready():
 setup()
 load_settings()
 ui_ready()
 prepare_sheets()
 prepare_hd_textures()
 build_shore()
 # 标题封面启用 Mipmap：1080p/2K 缩小时保持细腻，避免像素闪烁。
 dawn=make_mip_tex(dawn)
 build_fog()
 road_cache()
 for slot in 4:
  var player=AudioStreamPlayer.new()
  add_child(player)
  taps.append(player)
 font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
 titlefont.font_names=PackedStringArray(["Noto Serif SC","STZhongsong","SimSun","Microsoft YaHei"])
 titlefont.font_weight=750
 # 字体清晰度：灰度抗锯齿 + 自动亚像素定位 + 轻微 Hinting，各分辨率缩放下中文保持锐利。
 for ft in [font,titlefont]:
  ft.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
  ft.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_AUTO
  ft.hinting=TextServer.HINTING_LIGHT
 add_child(music)
 get_tree().auto_accept_quit=false

func _exit_tree():
 music.stop()
 for p in taps:p.stop()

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
 return_to_city=false
 civ_view_city=-1
 hitstop_left=0.0
 dash_ghosts.clear()
 hover_build_kind=-1
 update_civ_shift()
 title_slots=false
 title_codex=false
 ending_show_history=false
 world_page=0
 crisis_focus=0
 attack_move=false
 a_down_at=-1.0
 squad_digit_key=-1
 squad_digit_at=-1.0
 bounty_fold=false
 army_tab=0
 army_kind=10
 recruit_page=0
 army_focus_city=-1
 ruin_back=-1
 tech_scroll_x=0.0
 tech_drag=false
 tech_era=0
 focus_scroll=Vector2.ZERO
 focus_drag=false
 shake_vec=Vector2.ZERO
 shake_until=0.0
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
 var meta={who=s.who,day=int(s.t/DAY)+1,era=s.era,time=Time.get_datetime_string_from_system().replace("T"," "),version="1.0-rc2"}
 file.store_var({edition=94,meta=meta,payload=s})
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
 if typeof(data)==TYPE_DICTIONARY and data.get("edition",0) in [82,83,84,90,91,92,93,94] and data.has("cities"):
  if not data.has("units") or data.units.is_empty():hint("存档数据不完整");return
  s=data
  s.edition=94
  init_session()
  enter()
  paused=true
  hint("已载入存档 · P 继续")
 else:hint("存档损坏或版本不兼容")

func launch_campaign():
 intro_age=-1.0
 hot.clear()
 start(id,LEN[length_id])
 s.difficulty=clampi(diff_id,0,2)
 s.endless=bool(endless_sel)
 enter()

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

# 当前可见 UI 占据的矩形列表：统一用于判断点击是否落在界面内（不穿透到地图）。
func active_ui_rects():
 if tab<0:return []
 var style=panel_style(tab)
 if style=="civ_city":return [TOP_RECT,current_rail_rect()]+civ_city_rects()
 if style=="drawer_narrow":return [TOP_RECT,current_rail_rect(),DRAWER_NARROW]
 if style=="drawer_wide":return [TOP_RECT,current_rail_rect(),DRAWER_WIDE]
 if tab==6:return [Rect2(24,17,1232,682)]
 return [Rect2(302,82,676,486)]

func point_in_ui(p):
 for r in active_ui_rects():
  if r.has_point(p):return true
 return false

# 按 panel_style 分发当前 tab 对应的视图：Civ 6 分体面板 / 抽屉 / 居中弹窗共用。
func draw_tab_panel():
 if panel_style(tab)=="civ_city":
  civ_city_view()
  return
 match tab:
  0:city_view()
  1:diplomacy()
  2:army_desk()
  3:history()
  4:help()
  5:system_menu()
  6:overview()
  7:council_page()
  8:civ_city_view()
  9:choices()
  10:equipment()
  11:market()
  12:ruin_view()
  14:reactions_page()
  15:loadout()
  16:charter_page()
  17:town_help()
  19:tasks_view()
  20:treasury_view()
  21:routes_summary()
  22:dismissal_panel()
  23:city_desk()
  25:foreign_desk()
  27:buildings_desk()
  28:lessons()
  29:crystal_view()
  30:slots_view()
  31:world_panel()
  32:tech_tree_view()
  33:city_policy_page()
  34:focus_tree_view()

func _draw():
 paper_mode=false
 update_civ_shift()
 tip_title=""
 tip_rows=[]
 # 海岸地形与左右循环克隆：非地图界面或列国全图（tab==6）时全部隐藏；逐份可见性随后由 map_draw() 按接缝相交精确设定。
 var base_vis=screen=="map" and tab!=6
 shore.visible=base_vis
 shore_l.visible=base_vis
 shore_r.visible=base_vis
 sync_fog()
 # 精细地形着色器的动态参数：与画质档位（0 标准 / 1 精致）及全局时间同步；magnification 由 map_draw 每帧刷新。
 if screen=="map" and shore.material is ShaderMaterial:
  var shore_mat=shore.material as ShaderMaterial
  shore_mat.set_shader_parameter("elapsed_time",time)
  shore_mat.set_shader_parameter("detail_level",float(cfg_quality))
 var mode=0
 if ultimatum<0 and screen=="map" and tab==-1 and not s.offer and s.won=="" and not group_ids.is_empty() and not aiming and mouse.y>62 and mouse.y<608 and not news_rect().has_point(mouse):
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
 # Civ 6 悬停契约：本帧地图预览已消费上一帧的 hover_build_kind，随即重置；稍后右侧建造抽屉按当前鼠标重新写入。
 hover_build_kind=-1
 # 世界大气层（暗角 / 七国生态微粒 / 时代色调）仅覆盖游戏世界，位于 HUD、抽屉与城市面板之下。
 world_atmosphere()
 if s.get("event","")!="":
  hot.clear()
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62))
  event_panel()
  paper_mode=false
  if show_for>0:toast_bar(flash,593)
  draw_details()
  return
 if not s.get("story_offer",{}).is_empty():
  hot.clear()
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62))
  story_offer_panel()
  paper_mode=false
  if show_for>0:toast_bar(flash,593)
  draw_details()
  return
 if not s.get("crisis_offer",{}).is_empty():
  hot.clear()
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62))
  crisis_offer_panel()
  paper_mode=false
  if show_for>0:toast_bar(flash,593)
  draw_details()
  return
 if bool(s.get("prep_brief",false)):
  hot.clear()
  box(0,0,1280,720,Color(0.02,0.06,0.09,0.62))
  prep_brief_panel()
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
 if s.won!="" or s.offer or (tab>=0 and panel_style(tab)=="modal"):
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
  else:draw_tab_panel()
  if ms<0.9995:draw_set_transform(Vector2.ZERO)
 elif tab>=0:
  # 群星式 1-click 切页：不遮罩全屏、不清空 hot；顶栏与左侧导航条常驻且可点击。
  paper_mode=false
  if panel_style(tab) in ["drawer_narrow","drawer_wide"]:
   # 贴边抽屉仅在地图区域铺一层极轻暗角；Civ 6 城市视图完全不铺暗罩，保持城市与领土明亮。
   box(108,48,1172,672,Color(0.02,0.06,0.09,0.16))
  # 先画顶栏与左导航条（写入 hot），再画当前抽屉 / Civ 6 分体面板（写入其按钮 hot）。
  hud_topbar()
  side_menu()
  draw_tab_panel()
 elif paused:tag("已暂停    P",Vector2(640,89),GOLD,16)
 paper_mode=false
 if tab<0 and not tip_title:soil_tip()
 if show_for>0 and tab not in [6,7,30,31] and s.won=="" and not s.offer:
  # 提示条避让常驻信息区：Civ 6 城市视图放到顶栏下方(y=120)；观察模式选中城市详报条时放到详报条上方(y=536)。
  var toast_y=593
  if tab>=0 and panel_style(tab)=="civ_city":toast_y=120
  elif tab<0 and observing and watching>=0:toast_y=536
  toast_bar(flash,toast_y)
 if not s.offer and s.won=="":draw_details()
 if aiming:aim_overlay()
 if tab<0:track_pointer()

# Civ 6 城市视图镜头：居中到当前城市并同步 hall / watching；不结束远程会话（关闭视图后由 end_remote 还原）。
func center_city_cam():
 if city<0 or city>=s.cities.size():return
 hall=city
 watching=city
 cam=s.cities[city].p
 follow=false
 # 进入 Civ 6 视图时收束到可纵览领土的倍率（仍可滚轮缩放 / WASD 平移），避免最佳地块躲在顶栏与底条后。
 zoom=clampf(zoom,0.80,0.92)
 update_civ_shift()

func focus_cam(p):
 cam=p
 follow=false
 tab=-1

func open(j):
 aiming=false
 selecting=false
 if j==31:
  world_page=0
  crisis_focus=0
 if j==2:detach()
 tech_drag=false
 focus_drag=false
 tab=-1 if tab==j else j
 if tab==32:clamp_tech_scroll()
 if tab==34:clamp_focus_scroll()
 order=-1
 page=0
 if j==0 and homes(s.who).size()>0 and s.cities[city].f!=s.who:city=homes(s.who)[0].idx

func _hot_at_prefix(pos,prefixes):
 for h in hot:
  if not h[0].has_point(pos):continue
  var k=str(h[1])
  for pref in prefixes:
   if k.begins_with(str(pref)):return true
 return false

func _tech_scroll_from_x(x):
 var track=TECH_BAR_RECT
 var thumb_w=maxf(40.0,track.size.x*TECH_VIEW.size.x/tech_content_width())
 var usable=maxf(1.0,track.size.x-thumb_w)
 var ratio=clampf((x-track.position.x-thumb_w*0.5)/usable,0.0,1.0)
 tech_scroll_x=ratio*tech_scroll_max()

# 科技树（tab 32）/ 国策树（tab 34）的滚轮平移、滚动条与空白拖拽；由 _input 在通用点击前调用。
func _tree_mouse_button(event):
 var pressed=bool(event.pressed)
 if tab==32:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if not point_in_ui(mouse):return false
   tech_scroll_x+=(96.0 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -96.0)
   clamp_tech_scroll()
   return true
  if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
   if pressed:
    if event.button_index==MOUSE_BUTTON_LEFT and _hot_at_prefix(mouse,["tech_start:","tech_era:","close"]):return false
    var in_track=(mouse.x>=TECH_BAR_RECT.position.x and mouse.x<=TECH_BAR_RECT.end.x and mouse.y>=TECH_BAR_RECT.position.y-4.0 and mouse.y<=TECH_BAR_RECT.end.y+4.0)
    if in_track:
     _tech_scroll_from_x(mouse.x)
     tech_drag=true
     tech_drag_at=mouse.x
     tech_drag_scroll=tech_scroll_x
     return true
    if TECH_VIEW.has_point(mouse):
     if event.button_index==MOUSE_BUTTON_LEFT and _hot_at_prefix(mouse,["tech_start:"]):return false
     tech_drag=true
     tech_drag_at=mouse.x
     tech_drag_scroll=tech_scroll_x
     return true
    return false
   if tech_drag:
    tech_drag=false
    return true
   return false
  return false
 if tab==34:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if not point_in_ui(mouse):return false
   var sign_=1.0 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.0
   var mv=Vector2(sign_*96.0,0.0) if event.shift_pressed else Vector2(0.0,sign_*72.0)
   focus_scroll=clamp_focus_scroll()+mv
   clamp_focus_scroll()
   return true
  if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
   if pressed:
    if event.button_index==MOUSE_BUTTON_LEFT and _hot_at_prefix(mouse,["focus_start:","focus_cancel","close"]):return false
    if FOCUS_VIEW.has_point(mouse):
     if event.button_index==MOUSE_BUTTON_LEFT and _hot_at_prefix(mouse,["focus_start:"]):return false
     focus_drag=true
     focus_drag_at=mouse
     focus_drag_scroll=focus_scroll
     return true
    return false
   if focus_drag:
    focus_drag=false
    return true
   return false
  return false
 return false

func _tree_mouse_motion():
 if tab==32 and tech_drag:
  tech_scroll_x=clampf(tech_drag_scroll-(mouse.x-tech_drag_at),0.0,tech_scroll_max())
  return true
 if tab==34 and focus_drag:
  var mx=focus_scroll_max()
  var want=focus_drag_scroll-(mouse-focus_drag_at)
  focus_scroll=Vector2(clampf(want.x,0.0,mx.x),clampf(want.y,0.0,mx.y))
  return true
 return false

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
 if screen=="map" and not s.get("story_offer",{}).is_empty():
  if key in ["so0","so1"]:
   story.resolve_story_offer(int(key.right(1)))
   hot.clear()
  return
 if screen=="map" and not s.get("crisis_offer",{}).is_empty():
  if key in ["co0","co1","co2"]:
   var coi=int(s.crisis_offer.get("crisis",-1))
   crises.resolve_choice(coi,int(key.right(1)))
   hot.clear()
  return
 if screen=="map" and bool(s.get("prep_brief",false)):
  if key in ["prep_go","close"]:
   s.prep_brief=false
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
  "burst":
   if paused:hint("按 P 继续后释放天命共鸣")
   elif battle.cast_burst():chime(1)
   return
  "shake":
   cfg_shake=not cfg_shake
   save_settings()
   hint("镜头震动：" + ("开" if cfg_shake else "关"))
   return
  "quality":
   cfg_quality=1-cfg_quality
   save_settings()
   hint("画质模式：" + ("精致 HD-2D" if cfg_quality == 1 else "标准像素"))
   return
  "daynight":
   cfg_daynight=not cfg_daynight
   save_settings()
   hint("昼夜光影：" + ("开" if cfg_daynight else "关"))
   return
  "edge_pan":
   cfg_edge_pan=not cfg_edge_pan
   save_settings()
   hint("边缘滚屏：" + ("开" if cfg_edge_pan else "关"))
   return
  "endless_continue":
   if bool(s.get("endless",false)) and s.won!="":
    s.endless_cleared=true
    s.won=""
    s._end_noted=false
    s.codex_recorded=true
    if player.hp<=0:player.hp=player.maxhp*0.5
    ending_show_history=false
    screen="map"
    front_step=0
    tab=-1
    paused=false
    hot.clear()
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
   auto_route_to(free_city.p+Vector2(0,14))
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
  if key.begins_with("diff"):diff_id=clampi(v,0,2)
  if key=="endless":endless_sel=not endless_sel
  return
 var c=s.cities[city]
 if key.begins_with("v:"):
  desk_action(key,c)
  return
 if macro_action(key,c):return
 if commerce_action(key,c):return
 if modes(key,c):return
 if extra(key,v,c):return
 var u=unit_by_id()
 var team=troops(s.who)
 if u==null and team.size():u=team[0]
 match key:
  "sys":open(5)
  "overview":open(6)
  "world":open(31)
  "unselect":detach()
  "city_prev","city_next":
   # 在己方城市间循环切换：城市、市政厅、镜头与库存视图保持同步。
   var own=homes(s.who)
   if not own.is_empty():
    var at=own.find(s.cities[city])
    var ni=0 if at<0 else posmod(at+(1 if key=="city_next" else -1),own.size())
    var nc=own[ni]
    city=nc.idx
    hall=nc.idx
    watching=nc.idx
    cam=nc.p
    follow=false
    zoom=clampf(zoom,1.05,1.6)
    reconcile(s.who)
  "squad0":enlist_selected()
  "squad1":
   for member in group_army():
    if member.member:assign(member,1)
  "squad2":send_home(group_army())
  "cabinet":cabinet(0)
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
     auto_route_to(den.p+den.p.direction_to(player.p)*68)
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
    c.policy=1 if me.auto else 0
    s.owned=true
    note("和平接管 · "+CAPS[c.idx])
    if not s.get("taught_founded",false):
     s.taught_founded=true
     wild.teach("founded")
  "auto":court.all_policies(0 if me.auto else 1)
  "prior":c.prior=(c.prior+1)%4
  "vote":council()
  "hire":
   if tab==2 and army_tab==0:escort_hire(c)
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
   elif key.begins_with("job") and tab in [0,8] and c.f==s.who:
    var job=int(key.substr(3))
    if job in KINDS and job!=4:
     var block=site_block(c,job)
     if block!="":hint(block)
     else:begin_site(job)
   elif key.begins_with("tax") and v<3:me.tax=v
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
    if v==2:focus_cam(u.p)
    else:selected=team[posmod(team.find(u)+(-1 if v==0 else 1),team.size())].uid
   elif key.begins_with("order") and u!=null:
    selected=u.uid
    if v in [2,4,6]:
     order=v
     tab=-1
    else:assign(u,v)

# 屏幕空间框选，命令和路径点按世界坐标保存。

func box_finish(a,b,add):
 var area=Rect2(a,b-a).abs()
 if not add:group_ids.clear()
 for u in troops(s.who):
  var p=point(u.p-Vector2(0,8))
  if area.has_point(p) and u.uid not in group_ids:group_ids.append(u.uid)
 selected=-1
 order=-1
 if group_ids.is_empty():hint("框内没有己方部队")

func enlist_selected():
 # 编队上限 = 基础 8 + 科技（七国协战盟约 u_trav_2 等）+ 国策 follow 加成。
 var slots=follow_limit(s.who)-roster_army().size()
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
 else:hint("已加入 %d 队 · 随从 %d / %d"%[joined,roster_army().size(),follow_limit(s.who)])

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

# 自动寻路接管：写入新目标并清空手动接管标记与旧导航缓存，下一次 walk/roads.next 按时间最优引擎重新规划。
# （右键/左键点图、追踪跳转、首都/悬赏/巢穴引导都走这里，保证 Shift 疾跑沿路加速不打断自动寻路、WASD 手动可立即接管）
func auto_route_to(p):
 last_hero=Vector2.ZERO
 player.dest=p
 player.erase("nav_goal")
 player.stuck=0
 player.rescue_n=0
 player.rescue_at=-99.0

func click_map():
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
 auto_route_to(entrance(p))

func _input(event):
 # 统一换算到画布本地坐标，避免缩放/高 DPI/全屏下点击与绘制错位。
 mouse=make_input_local(event).position if event is InputEventMouse else get_local_mouse_position()
 # Shift+鼠标点击（选择/呼出命令）不应误触短按 Shift 闪避：只要期间按下任何鼠标键就取消本次闪避计时。
 if event is InputEventMouseButton and event.pressed and shift_down_at>=0.0:
  shift_down_at=-1.0
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_F11 or (event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.alt_pressed):
   toggle_fullscreen()
   hot.clear()
   return
 if event is InputEventKey and event.keycode==KEY_SHIFT and not event.echo:
  if event.pressed:
   shift_down_at=time
  else:
   if shift_down_at>=0.0 and time-shift_down_at<=0.18 and screen=="map" and tab<0 and not paused and not observing and not aiming and s.dialogs.is_empty() and not s.offer and s.won=="" and s.decisions.is_empty() and s.get("event","")=="" and s.get("story_offer",{}).is_empty() and s.get("crisis_offer",{}).is_empty() and not bool(s.get("prep_brief",false)):
    var md=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
    if md==Vector2.ZERO:md=player.p.direction_to(world(mouse))
    battle.dash(md)
   shift_down_at=-1.0
  return
 if event is InputEventKey and event.keycode==KEY_A and not event.echo:
  if event.pressed:
   a_down_at=time
  else:
   if a_down_at>=0.0 and time-a_down_at<=0.16 and screen=="map" and tab<0 and not paused and not observing and not aiming and s.dialogs.is_empty() and not s.offer and s.won=="" and s.decisions.is_empty() and s.get("event","")=="" and s.get("story_offer",{}).is_empty() and s.get("crisis_offer",{}).is_empty() and not bool(s.get("prep_brief",false)) and not group_ids.is_empty():
    attack_move=true
    hint("攻击移动：左键选择目标地点，Esc 取消")
   a_down_at=-1.0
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
 if screen=="map" and not s.get("story_offer",{}).is_empty():
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2]:
   command("so"+str(event.keycode-KEY_1))
  elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse) and str(h[1]).begins_with("so"):
     command(h[1])
     break
  return
 if screen=="map" and not s.get("crisis_offer",{}).is_empty():
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
   command("co"+str(event.keycode-KEY_1))
  elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse) and str(h[1]).begins_with("co"):
     command(h[1])
     break
  return
 if screen=="map" and bool(s.get("prep_brief",false)):
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
   command("prep_go")
  elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   for h in hot:
    if h[0].has_point(mouse) and str(h[1]) in ["prep_go","close"]:
     command(h[1])
     break
  return
 if placing and not s.offer:
  if event is InputEventKey:
   if event.pressed and not event.echo and event.keycode==KEY_C:
    # C 键退出选址直接回到角色，不回到城市视图。
    return_to_city=false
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
  if screen=="map" and tab in [32,34] and _tree_mouse_button(event):
   return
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
  if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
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
  if tab>=0:
   var style=panel_style(tab)
   if style=="civ_city":
    # Civ 6 城市视图：命中顶栏/导航条/分体面板时消费事件，不穿透到地图。
    if point_in_ui(mouse):return
    # 空白地图：滚轮以鼠标世界坐标为锚缩放；接缝处增量走 wrap_dx，避免镜头跳变。
    if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
     var wz=world(mouse)
     follow=false
     zoom=clampf(zoom*(1.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16),.035,3.25)
     var nw=world(mouse)
     cam+=Vector2(wrap_dx(wz.x,nw.x),wz.y-nw.y)
     return
    # 空白地图：右键按下/拖动平移镜头（复用 looking / pan_at / pan_start / dragged_right）。
    if event.button_index==MOUSE_BUTTON_RIGHT:
     if event.pressed:
      looking=true
      dragged_right=false
      pan_at=mouse
      pan_start=cam
      follow=false
     return
    # 空白地图：左键点中另一座己城则切换城市；点空白地块不关闭城市视图。
    if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
     for cc in s.cities:
      if cc.f==s.who and cc.idx!=city and city_hit(cc,mouse):
       city=cc.idx
       hall=cc.idx
       watching=cc.idx
       cam=cc.p
       follow=false
       reconcile(s.who)
       break
     return
    return
   if style in ["drawer_narrow","drawer_wide"]:
    if point_in_ui(mouse):return
    # 空白地图：滚轮缩放；左键/右键按下即关闭抽屉并消费事件（松开事件在 _input 顶部直接返回，不误触地图）。
    if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
     var wz2=world(mouse)
     zoom=clampf(zoom*(1.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16),.035,3.25)
     if not follow:
      var nw2=world(mouse)
      cam+=Vector2(wrap_dx(wz2.x,nw2.x),wz2.y-nw2.y)
     return
    if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and event.pressed:tab=-1
    return
   # 以下为 modal：保持原有行为（居中框外点击/右键关闭；tab==6 列国全图另见下）。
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
     focus_cam(p)
     watch_at(point(p))
     return
    if event.button_index==MOUSE_BUTTON_RIGHT:
     if not group_ids.is_empty():arrange(p,event.shift_pressed)
     elif hit_city>=0 and not observing and anchor_on(s.cities[hit_city]):
      if teleport_to_city(s.cities[hit_city]):tab=-1
      return
     else:auto_route_to(p)
     tab=-1
    elif event.button_index==MOUSE_BUTTON_LEFT:focus_cam(p)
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
    if attack_move and not observing and mouse.y>62 and mouse.y<608:
     attack_move=false
     issue_attack_move(world(mouse))
    elif order>=0:click_map()
    elif mouse.y>62 and mouse.y<608:
     box_start=mouse
     selecting=true
   MOUSE_BUTTON_RIGHT:
    if attack_move:attack_move=false
    elif order>=0:order=-1
    elif not group_ids.is_empty():arrange(world(mouse),event.shift_pressed)
    else:auto_route_to(entrance(world(mouse)))
   MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
    var old=world(mouse)
    zoom=clampf(zoom*(1.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16),.035,3.25)
    if not follow:
     var nw3=world(mouse)
     cam+=Vector2(wrap_dx(old.x,nw3.x),old.y-nw3.y)
 if screen!="map" or s.offer or s.won!="":return
 if event is InputEventMouseMotion and screen=="map" and tab in [32,34] and _tree_mouse_motion():
  return
 if event is InputEventMouseMotion and looking and ((observing and tab<0) or (tab>=0 and panel_style(tab)=="civ_city")):
  if mouse.distance_to(pan_at)>=6:dragged_right=true
  if dragged_right:
   follow=false
   cam=pan_start-(mouse-pan_at)/zoom
  return
 if event is InputEventMouseMotion and drag:
  follow=false
  cam-=event.relative/zoom
 if event is InputEventKey and event.pressed and not event.echo:
  var k=event.keycode
  if k==KEY_ESCAPE:
   if attack_move:attack_move=false
   elif aiming:aiming=false
   elif order>=0:order=-1
   elif tab>=0:tab=-1
   elif selecting or not group_ids.is_empty():detach()
   else:tab=5
  elif k in [KEY_L,KEY_H]:open(3 if k==KEY_L else 4)
  elif k>=KEY_1 and k<=KEY_4:
   if k<=KEY_3 and event.ctrl_pressed:command("squad_save"+str(k-KEY_1))
   elif k<=KEY_3 and event.alt_pressed:command("squad_recall"+str(k-KEY_1))
   else:
    var dkey=int(k-KEY_1)
    if dkey<3 and squad_digit_key==dkey and time-squad_digit_at<=0.35:
     command("squad_recall"+str(dkey))
     squad_digit_key=-1
    else:
     squad_digit_key=dkey
     squad_digit_at=time
    command("speed"+str(dkey))
  elif k==KEY_M:open(6)
  elif k==KEY_V and (tab<0 or tab==31):open(31)
  elif k==KEY_P:command("pause")
  elif tab<0 and k==KEY_T:soil_view=not soil_view
  elif k==KEY_F3:stats=not stats
  elif k==KEY_F5:save_game()
  elif k==KEY_F9:restore()
  elif k==KEY_C:command("locate" if observing or tab>=0 or (not follow and not placing) else "observe")
  elif observing:return
  elif tab<0 and k==KEY_Q:command("castQ")
  elif tab<0 and k==KEY_E:command("castE")
  elif tab<0 and k==KEY_R:command("burst")
  elif tab<0 and k==KEY_I:command("bag")
  elif tab<0 and k==KEY_SPACE and not paused:battle.normal(player.p.direction_to(world(mouse)))
  elif tab<0 and k==KEY_F:command("use")

func _process(dt):
 # F3 性能条：平滑真实帧耗时。Civ 6 悬停态在地图预览消费后由 _draw 重置，再由本帧右侧抽屉写入下一帧悬停。
 perf_ms=lerpf(perf_ms,clampf(dt*1000.0,1.0,200.0),0.08)
 # 微顿帧：仅短暂放慢视觉时钟（anim/粒子/弹字），模拟仍按真实 dt 推进，且 headless 自动跳过。
 var vdt=dt
 if hitstop_left>0.0:
  if DisplayServer.get_name()=="headless":hitstop_left=0.0
  else:
   hitstop_left=maxf(0.0,hitstop_left-dt)
   vdt=dt*0.06
 time+=vdt
 if not dash_ghosts.is_empty():
  for gi in range(dash_ghosts.size()-1,-1,-1):
   if time>=float(dash_ghosts[gi][2])+0.25:dash_ghosts.remove_at(gi)
 update_shake()
 var ak="%d|%d|%d"%[tab,front_step if (screen=="title" and front_step==1) else -1,1 if screen=="map" else 0]
 if ak!=anim_key:
  anim_key=ak
  modal_anim=0.0
 else:modal_anim=minf(1.0,modal_anim+dt/0.12)
 if screen=="title" and intro_age>=0:
  intro_age+=dt
  if intro_age>=INTRO_END:launch_campaign()
 music.advance(dt,screen=="title",music_country() if screen=="map" else -1,sound,boss_music_active())
 show_for-=dt
 mouse=get_local_mouse_position()
 if screen=="map":
  if looking and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):looking=false
  var civ_mode=tab>=0 and panel_style(tab)=="civ_city"
  if civ_mode:
   if civ_view_city!=city:
    civ_view_city=city
    center_city_cam()
  else:civ_view_city=-1
  update_civ_shift()
  if not s.dialogs.is_empty() or ultimatum>=0 or not s.decisions.is_empty() or not s.get("crisis_offer",{}).is_empty() or bool(s.get("prep_brief",false)):
   queue_redraw()
   return
  # 键盘方向键：HOI4 式自由平移镜头（地图界面随时可用，自动脱离跟随）。
  var arrow=Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP)))
  if arrow!=Vector2.ZERO and not looking:
   follow=false
   cam+=arrow.normalized()*dt*(1240.0 if Input.is_key_pressed(KEY_SHIFT) else 720.0)/zoom
  # HOI4 风格屏幕四周边缘滚屏：普通地图 / 选址 / Civ 6 城市视图下，鼠标贴近四边按深浅渐进加速（0.35×→1.0×，基础 720px/s，对角归一化）。
  var edge_pan_active=false
  var edge_ok=cfg_edge_pan and (tab<0 or civ_mode or placing) and not looking and not drag and not selecting and not s.offer and s.won=="" and get_window().has_focus() and Rect2(0,0,1280,720).has_point(mouse)
  if edge_ok:
   var edge=Vector2.ZERO
   if mouse.x<=EDGE_MARGIN:
    var fx=clampf(1.0-mouse.x/EDGE_MARGIN,0.0,1.0)
    edge.x=-(0.35+0.65*fx*fx*(3.0-2.0*fx))
   elif mouse.x>=1280.0-EDGE_MARGIN:
    var fx2=clampf(1.0-(1280.0-mouse.x)/EDGE_MARGIN,0.0,1.0)
    edge.x=0.35+0.65*fx2*fx2*(3.0-2.0*fx2)
   if mouse.y<=EDGE_MARGIN:
    var fy=clampf(1.0-mouse.y/EDGE_MARGIN,0.0,1.0)
    edge.y=-(0.35+0.65*fy*fy*(3.0-2.0*fy))
   elif mouse.y>=720.0-EDGE_MARGIN:
    var fy2=clampf(1.0-(720.0-mouse.y)/EDGE_MARGIN,0.0,1.0)
    edge.y=0.35+0.65*fy2*fy2*(3.0-2.0*fy2)
   if edge!=Vector2.ZERO:
    edge_pan_active=true
    follow=false
    if edge.length()>1.0:edge=edge.normalized()
    cam+=edge*dt*720.0/zoom
  # observing / placing / Civ 6 城市视图：WASD 平滑平移镜头（Civ 6 下不移动主角）。
  if ((observing or placing) and tab<0 or civ_mode) and not s.offer and s.won=="" and not looking:
   var pan=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
   if pan!=Vector2.ZERO:
    follow=false
    cam+=pan*dt*(1450 if Input.is_key_pressed(KEY_SHIFT) else 610)/zoom
  if not placing and not paused and not s.offer and s.won=="" and s.get("event","")=="" and s.get("story_offer",{}).is_empty() and s.get("crisis_offer",{}).is_empty() and not bool(s.get("prep_brief",false)) and tab in [-1,7]:
   var dir=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized() if tab<0 and not observing else Vector2.ZERO
   if dir==Vector2.ZERO and last_hero!=Vector2.ZERO:player.dest=player.p
   last_hero=dir
   # 普通地图：边缘滚屏 / 方向键解锁镜头后，持续按 WASD 操控主角超过 0.15s 自动回锁 follow=true 追随主角。
   if tab<0 and not observing and dir!=Vector2.ZERO and not follow and not edge_pan_active:
    wasd_relock+=dt
    if wasd_relock>0.15:
     follow=true
     wasd_relock=0.0
   else:wasd_relock=0.0
   rem+=minf(dt,.2)*PACE[pace]
   while rem>=.05 and s.won=="" and not s.offer and s.get("event","")=="" and s.get("story_offer",{}).is_empty() and s.get("crisis_offer",{}).is_empty() and not bool(s.get("prep_brief",false)) and s.decisions.is_empty() and s.dialogs.is_empty():
    rem-=.05
    if not observing and tab<0 and Input.is_key_pressed(KEY_SPACE) and not aiming:battle.normal(player.p.direction_to(world(mouse)))
    tick(.05,dir,not observing and Input.is_key_pressed(KEY_SHIFT))
  if follow:cam=smooth(player)
  # 镜头东西向循环：X 轴按世界宽度首尾相连；Y 轴保持南北边界限制。
  cam.x=fposmod(cam.x,SIZE.x)
  var min_y=minf(136.0/zoom,SIZE.y*0.45)
  var max_y=maxf(SIZE.y-140.0/zoom,SIZE.y*0.55)
  cam.y=clampf(cam.y,min_y,max_y)
  battle.visuals=battle.visuals.filter(func(e):return s.t<e[4]+e[5])
  battle.reactions=battle.reactions.filter(func(e):return s.t<e[3]+1.35)
  battle.labels=battle.labels.filter(func(e):return s.t<e[3]+.82)
  if tab==7 and (hall<0 or not hall_access(s.cities[hall])):tab=-1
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


# 终局 Boss 战燃曲触发条件：第 4 幕（非代行者路线）且场上有存活的执政或天理 Boss。
func boss_music_active():
 if screen!="map" or s.is_empty():return false
 if int(s.get("route",0))==2:return false
 if int(s.get("era",0))<4:return false
 for u in s.units:
  if u.kind=="boss" and u.hp>0:return true
 return false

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

func chime(i):
 if not sound or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":return
 var lv=clampf(cfg_sfx,0.0,1.0)
 if lv<=0.002 or taps.is_empty():return
 var player=taps[sfx_next%taps.size()]
 sfx_next+=1
 player.stream=AUDIO[i]
 player.volume_db=linear_to_db(lv)+(-8.0 if i!=1 else -5.0)
 player.play()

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
  "capital":auto_route_to(s.cities[FREE_CITY].p);follow=true;tab=-1
  "look":
   if h!=null:focus_cam(h.p)
  "backcity":pick_city(-1)
  "nextcity":pick_city(1)
  "hprev":dossier=maxi(0,dossier-1)
  "hnext":
   if h!=null:dossier=mini(dossier+1,int((h.history.size()-1)/2.0))
  _:
   if key.begins_with("person"):person=v;dossier=0
   elif key.begins_with("post") and enlisted:court.assign(h,v,district);dossier=0

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()

func shutdown():
 set_process_input(false)
 set_process(false)
 music.stop()
 for p in taps:p.stop()
 await get_tree().create_timer(.15).timeout
 get_tree().quit()

func use_near():
 if player.ice>s.t:hint("冻结中");return
 options=interactions()
 aiming=false
 player.dest=player.p
 page=0
 if options.is_empty():hint("请靠近市政府、兵营、友军、地脉之花或探索地点。魔物巢穴需战斗摧毁。")
 elif options.size()==1:pick(options[0])
 else:tab=9

func pick(a):
 var idx=a[2]
 hall=-1
 match a[1]:
  "hall":
   # 实体市政厅 / 远程市政厅都记录进入前状态，关闭视图后由 end_remote 还原跟随与镜头。
   var direct_hall=not remote_active
   if direct_hall:
    remote_prev_observing=observing
    remote_prev_watching=watching
    remote_active=true
   hall_section=0
   hall=idx
   city=idx
   ruin_id=city%7
   reconcile(s.cities[city].f)
   tab=8
   # 直接进入市政厅（F / 观察远程）立即居中；经 remote_hall 进入的调用由最终 tab 决定是否居中（talents / demolish 不抢镜头）。
   if direct_hall:center_city_cam()
  "army":
   # 靠近兵营按 F：直接进入「全国军务 → 征募与雇佣」并高亮该城。
   city=idx
   army_tab=0
   army_focus_city=idx
   recruit_page=0
   tab=2
  "unit":outfit([by_id[idx]],true)
  "scholar":ruin_back=-1;ruin_id=idx;tab=12
  "spot":
   if idx.kind=="ruin":ruin_back=-1;ruin_id=idx.i;tab=12
   else:tab=-1;interact(idx)
  "dragon":
   if story.return_to_dragon(idx.i):chime(1)
   else:hint("需要持有该国神之心、世界论文≥60，且古龙大权尚未归还")
  "purify":
   if crises.purify_mondstadt():chime(1)
  "ley":
   if progression.activate_ley(idx):chime(1)
 chime(2)

func choices():
 heading("选择交互对象    /    %d"%options.size())
 for j in 8:
  var i=page*8+j
  if i<options.size():button("pick"+str(j),options[i][0],333,161+j*42,613,36)
 if page>0:button("backopts","上一页",333,507,112)
 if page*8+8<options.size():button("moreopts","下一页",834,507,112)

func extra(key,v,c):
 if key=="lobby":lobby(c);return true
 if key=="wonder":
  progression.start_wonder(s.cities[city])
  return true
 if tab==10 and key.begins_with("relic_equip"):
  progression.set_active_relic(int(key.substr(11)))
  return true
 if tab==29 and key.begins_with("crystal_relic:"):
  progression.exchange_relic(int(key.get_slice(":",1)))
  return true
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
   if not u.member and roster_army().size()>=follow_limit(s.who):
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
  "municipal":
   if not remote_active:
    remote_prev_observing=observing
    remote_prev_watching=watching
    remote_active=true
   tab=8
   reconcile(c.f)
   center_city_cam()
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
  "elements":tab=14
  "town_help":tab=17
  "scholar":sponsor(c,ruin_id,s.who)
  "cycle_ruin":
   var known=known_ruins()
   if known.size():ruin_id=known[(known.find(ruin_id)+1)%known.size()]
  "inspect":ruin_back=-1;tab=12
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
    focus_cam(u.p)
    if player.p.distance_to(u.p)<80:player.dest=u.p
  elif key=="find_wagon":focus_cam(u.p)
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

func begin_site(k):
 var c=s.cities[city]
 if c.f!=s.who or hall!=city:return
 # 从 Civ 6 城市视图（tab 0 / 8）进入选址：完成后无缝回到城市视图继续规划下一座建筑。
 return_to_city=tab in [0,8]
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
 if return_to_city:
  return_to_city=false
  tab=0
  sub=0

func watch_at(at):
 watching=-1
 for c in s.cities:
  if city_hit(c,at):
   watching=c.idx
   return
 var i=territory(world(at))
 if i>=0 and known_city(s.cities[i]) and sight.known(world(at)):watching=i

func modes(key,c):
 if key.begins_with("newsgo"):
  var j=int(key.substr(6))
  var rid=int(s.get("news_id",0))-(news_offset+j)
  var pd=s.get("feed_pos",{}).get(str(rid),null)
  if typeof(pd)==TYPE_ARRAY and pd.size()>=2:focus_cam(Vector2(pd[0],pd[1]));hint("已定位世界消息事发地点")
  return true
 if key.begins_with("cr_"):return _crisis_command(key)
 if key.begins_with("squad_save"):
  var si=int(key.right(1))
  if not s.has("squads") or typeof(s.squads)!=TYPE_ARRAY or s.squads.size()!=3:s.squads=[[],[],[]]
  s.squads[si]=group_ids.duplicate()
  hint("编组 %d 已保存（%d 支）"%[si+1,s.squads[si].size()])
  return true
 if key.begins_with("squad_recall"):
  var si=int(key.right(1))
  var ids=[]
  for uid in s.get("squads",[[],[],[]])[si]:
   var u=by_id.get(uid)
   if u!=null and u.hp>0 and u.f==s.who and u.kind=="army":ids.append(uid)
  if ids.is_empty():hint("编组 %d 为空或部队已不在"%(si+1));return true
  group_ids=ids
  selected=ids[0]
  hint("召回编组 %d（%d 支）"%[si+1,ids.size()])
  return true
 match key:
  "alarm":
   var target=-1
   var best=99.0
   for ci in s.cities:
    if ci.f==s.who and ci.hp>0 and s.t-float(ci.get("attack_at",-999.0))<=15.0:
     var lf=15.0-(s.t-float(ci.attack_at))
     if lf<best:best=lf;target=ci.idx
   if target>=0:focus_cam(s.cities[target].p);hint("已定位 "+CAPS[target]+" · 正在遇袭")
   return true
  "loom":
   if crises.use_loom():chime(1)
   else:hint("命运织机尚未就绪（需降临者、第 4 幕、4 枚记忆碎片且未使用）")
   return true
  "world_tab0":world_page=0;return true
  "world_tab1":world_page=1;crisis_focus=0;return true
  "bounty_fold":bounty_fold=not bounty_fold;return true
  "bounty0","bounty1","bounty2":
   var bi=int(key.right(1))
   if typeof(s.get("bounties"))==TYPE_ARRAY and bi<s.bounties.size():
    var slot=s.bounties[bi]
    var pos=crises.bounty_pos(slot)
    bounty_pin=pos
    bounty_pin_until=s.t+20.0
    focus_cam(pos)
    hint("已定位悬赏目标："+str(slot.get("desc","")))
   return true
  "endless_final":
   if crises.start_final():hint("无尽模式 · 已迎接终局");tab=-1;hot.clear()
   else:hint("当前无法迎接终局")
   return true
  "prep_go":
   s.prep_brief=false
   hot.clear()
   return true
  "newsbackground":pass
  "jfold":journal_fold=not journal_fold;return true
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
    elif key=="find_merchant" and u!=null:focus_cam(u.p)
    elif key.begins_with("route_to_") and u!=null:
     var dest=s.cities[int(key.get_slice("_",2))]
     if trade.depart(u,dest):hint("已开通往返"+CAPS[dest.idx]+"的商路")
    else:return false
   else:return false
 return true


# 宏观管理重构：城市方针 / 全局科技树 / 全国军务 的按钮路由。
func escort_hire(c):
 if c==null or c.build[5]<1:
  hint("需要兵营才能随行雇佣")
  return
 if roster_army().size()>=follow_limit(s.who):
  hint("随从部队已满")
  return
 var recruit=hire_guard(c,true)
 if recruit!=null:
  recruit.member=true
  assign(recruit,1)
  selected=recruit.uid

func macro_action(key,c):
 if key.begins_with("policy_"):
  var parts=key.split(":")
  var idx=int(parts[1]) if parts.size()>1 else 0
  match parts[0]:
   "policy_sel":
    if idx>=0 and idx<s.cities.size() and s.cities[idx].f==s.who:district=idx
   "policy_set":
    if district>=0 and district<s.cities.size() and s.cities[district].f==s.who:
     court.set_policy(s.cities[district],idx)
     hint(CAPS[district]+" 方针改为 "+court.POLICY[clampi(idx,0,court.POLICY.size()-1)])
   "policy_all":
    court.all_policies(0 if idx==0 else 1)
   "policy_prior":
    if district>=0 and district<s.cities.size() and s.cities[district].f==s.who:
     s.cities[district].prior=clampi(idx,0,3)
     hint(CAPS[district]+" 劳力分配优先："+["自动","粮食","木材","矿石"][s.cities[district].prior])
   "policy_build":
    if idx>=0 and idx<s.cities.size() and s.cities[idx].f==s.who:
     remote_hall(idx)
     sub=0
     tab=0
     center_city_cam()
   "policy_demolish":
    if idx>=0 and idx<s.cities.size() and s.cities[idx].f==s.who:
     remote_hall(idx)
     teardown=-1
     tab=27
  return true
 if key.begins_with("tech_era:"):
  tech_scroll_x=tech_era_scroll(int(key.get_slice(":",1)))
  tech_era=clampi(int(key.get_slice(":",1)),0,4)
  return true
 if key.begins_with("tech_start:"):
  tech_tree.start(s.who,key.get_slice(":",1))
  return true
 if key=="tech_scholar":sponsor_auto(ruin_id);return true
 if key=="tech_inspect":ruin_back=32;tab=12;return true
 if key=="back_tech":ruin_back=-1;open(32);return true
 if key=="focus_cancel":focus_tree.cancel(s.who);return true
 if key.begins_with("focus_start:"):
  focus_tree.start(s.who,key.get_slice(":",1))
  return true
 if key=="army_tab0" or key=="army_tab1":
  army_tab=0 if key=="army_tab0" else 1
  return true
 if key.begins_with("army_kind:"):
  army_kind=clampi(int(key.get_slice(":",1)),10,12)
  return true
 if key.begins_with("army_cpage:"):
  recruit_page=maxi(0,int(key.get_slice(":",1)))
  return true
 if key.begins_with("rec_train:"):
  var job=int(key.get_slice(":",1))
  var ci=int(key.get_slice(":",2))
  if ci>=0 and ci<s.cities.size() and s.cities[ci].f==s.who and job in [10,11]:
   queue(s.cities[ci],job)
  return true
 if key.begins_with("rec_hire:"):
  var hi=int(key.get_slice(":",1))
  if hi>=0 and hi<s.cities.size() and s.cities[hi].f==s.who:hire_guard(s.cities[hi])
  return true
 if key.begins_with("rec_escort:"):
  var ei=int(key.get_slice(":",1))
  if ei>=0 and ei<s.cities.size():escort_hire(s.cities[ei])
  return true
 return false

# V09 远程政务。所有操作走与市政府相同的队列与权限检查。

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
  "cities":
   var own_cities=homes(s.who)
   if not own_cities.is_empty() and (district<0 or district>=s.cities.size() or s.cities[district].f!=s.who):district=own_cities[0].idx
   open(33)
  "build":
   desk_page=0
   open(23)
  "science":
   # 科研不再经过选城页：直接打开全局科技树。
   open(32)
  "focus":
   # 左侧「国策」→ HOI4 长程国策树宽抽屉。
   focus_scroll=Vector2.ZERO
   open(34)
  "next":desk_page+=1
  "prev":desk_page=maxi(0,desk_page-1)
  "visit":
   if s.cities[j].f!=s.who:return
   sub=0
   remote_hall(j)
   tab=0
   center_city_cam()
  "army":
   army_tab=0
   army_focus_city=-1
   recruit_page=0
   open(2)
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
  "buygnosis":send(nation,"购心")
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
   if c.f!=s.who or hall!=city:return
   match parts[1]:
    "back":tab=0
    "details":teardown=-1;tab=27
    "drop":teardown=j
    "remove":
     if teardown>=0 and not industry.demolish(c,teardown):hint("有同类工程或驻军名额不足")
     teardown=-1
    "rush","pause","cancel":
     industry.adjust(c,j,parts[1])
     works_page=mini(works_page,maxi(0,floori((c.works.size()-1)/7.0)))

func _crisis_command(key):
 var tail=key.substr(3)
 if tail=="back":world_page=1;crisis_focus=0;return true
 if tail.begins_with("go"):
  var gi=int(tail.substr(2))
  focus_cam(crises.crisis_pos(gi))
  return true
 if tail.begins_with("view"):
  var vi=int(tail.substr(4))
  crisis_focus=clampi(vi,0,5)
  world_page=2
  return true
 if tail.begins_with("tp"):
  var ti=int(tail.substr(2))
  if anchor_on(s.cities[ti]):
   if teleport_to_city(s.cities[ti]):tab=-1
  else:hint("尚未解锁该国首都传送锚点（先到访或与其交好）")
  return true
 match tail:
  "mond_purify":crises.purify_mondstadt()
  "font_water":crises.fontaine_choose(0)
  "font_dragon":crises.fontaine_choose(1)
  "font_wait":
   hint("已选择放任——胎海将在期限内淹没沿海城镇")
   world_page=1
  "sumeru_clean":crises.mediate_sumeru()
  "inazuma_press":crises.press_inazuma()
  "natlan_aid":crises.aid_natlan()
  _:return false
 return true

func issue_attack_move(p):
 var team=group_army()
 if team.is_empty():
  hint("先框选或点选己方部队（Ctrl+1/2/3 可保存编组）")
  return
 var target=command_target(p)
 if target.city>=0 and target.type==2 and not enemy(s.who,s.cities[target.city].f):
  ultimatum=target.city
  tab=-1
  hot.clear()
  return
 issue_target(team,{type=0,p=p,city=-1,uid=-1},false)
