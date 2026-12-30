extends SceneTree
# 临时 Wave 2 实机窗口截图脚本（验收完成后删除）
const OUT_DIR="C:/Users/33719/AppData/Local/Temp/opencode/wave2_shots"
var scene=null

func _initialize():
	call_deferred("_run")

func prep(at=null):
	scene.s.dialogs.clear()
	scene.s.event=""
	scene.s.offer=false
	scene.s.won=""
	scene.s.story_offer={}
	scene.s.crisis_offer={}
	scene.s.prep_brief=false
	scene.show_for=0.0
	scene.mouse=at if at!=null else Vector2(-200,-200)

func shot(name,at=null):
	scene.set_process(false)
	prep(at)
	scene.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	print("SHOT ",name," ",img.get_size())
	if img.get_size()!=Vector2i(1280,720):
		img.resize(1280,720,Image.INTERPOLATE_LANCZOS)
	img.save_png(OUT_DIR+"/"+name+".png")
	scene.set_process(true)

func fresh(t_wait=1.1):
	if scene!=null:
		scene.queue_free()
		await process_frame
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	DisplayServer.window_set_size(Vector2i(1280,720))
	scene.id=0
	scene.length_id=0
	scene.launch_campaign()
	scene.screen="map"
	await create_timer(float(t_wait)).timeout
	prep()
	return scene

func find_site(spread=12, step=24.0, area=Rect2(110,104,800,446)):
	var c=scene.s.cities[scene.city]
	for ry in range(-spread, spread+1):
		for rx in range(-spread, spread+1):
			var cand=c.p+Vector2(rx*step, ry*step)
			if scene.site_error(c,cand)=="" and area.has_point(scene.point(cand)):
				return cand
	return Vector2.INF

func visit(c):
	c.visited=true
	scene.sight.reveal(-7001-c.idx, c.p, 18)
	scene.sight.tracks.clear()

func _run():
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	# ---------- 01 主地图 HUD：右 Outliner 全展开 + 左导航条 + 顶栏 + 底部 3 卡 + F3 ----------
	await fresh()
	scene.tab=-1
	scene.observing=false
	scene.drawer=true
	scene.news_fold=false
	scene.track_open=true
	scene.bounty_fold=true
	scene.stats=true
	await shot("01_map_hud_expanded")
	# 01b：补满 4 条世界消息，验证 Outliner 满行不溢出
	scene.s.feed.append("蒙德城 农场 建成，粮食产出提升")
	scene.s.feed.append("璃月 派来使团，好感 +10")
	scene.s.feed.append("清泉镇 发现古龙遗迹线索")
	scene.s.news_id=int(scene.s.get("news_id",0))+3
	await create_timer(1.6).timeout
	scene.stats=true
	await shot("01b_map_hud_fullfeed")
	# ---------- 02 主地图 HUD：左导航条折叠 + 右 Outliner 折叠 ----------
	await fresh()
	scene.tab=-1
	scene.observing=false
	scene.drawer=false
	scene.news_fold=true
	scene.track_open=false
	scene.bounty_fold=false
	scene.stats=false
	await shot("02_map_hud_collapsed")
	# ---------- 03 Civ 6 己方蒙德首都 ----------
	await fresh()
	scene.s.n[0].r=[1200.0,900.0,800.0,700.0]
	scene.s.cities[0].works.clear()
	scene.zoom=1.32
	scene.pick(["","hall",0])
	await shot("03_civ6_mondstadt")
	# ---------- 03b Civ 6 有施工队列的蒙德（验证队列行） ----------
	scene.s.cities[0].works.clear()
	scene.s.n[0].r=[1200.0,900.0,800.0,700.0]
	scene.city=0
	scene.center_city_cam()
	scene.zoom=1.32
	var sp0=find_site()
	if sp0!=Vector2.INF:scene.place_building(scene.s.cities[0],0,sp0)
	var sp1=find_site()
	if sp1!=Vector2.INF:scene.place_building(scene.s.cities[0],7,sp1)
	await shot("03b_civ6_mondstadt_queue")
	# ---------- 04 Civ 6 选址模式 ----------
	scene.tab=8
	scene.sub=0
	scene.city=0
	scene.center_city_cam()
	scene.zoom=1.32
	scene.queue_redraw()
	await process_frame
	await process_frame
	scene.command("job0")
	scene.paused=false
	await create_timer(0.25).timeout
	var sp=find_site()
	await shot("04_civ6_site_mode",scene.point(sp) if sp!=Vector2.INF else null)
	# ---------- 05a 无主星渡城 ----------
	await fresh()
	visit(scene.s.cities[scene.FREE_CITY])
	scene.zoom=1.28
	scene.pick(["","hall",scene.FREE_CITY])
	await shot("05a_civ6_free_xingdu")
	# ---------- 05b 友邦璃月港 ----------
	await fresh()
	visit(scene.s.cities[1])
	scene.s.n[1].amity=maxf(float(scene.s.n[1].get("amity",0)),24.0)
	scene.zoom=1.28
	scene.pick(["","hall",1])
	await shot("05b_civ6_liyue")
	# ---------- 06 窄抽屉（左导航条常驻） ----------
	await fresh()
	scene.s.n[0].r=[1200.0,900.0,800.0,700.0]
	scene.desk_action("v:build",scene.s.cities[0])
	await shot("06a_narrow_23_city_desk")
	scene.desk_action("v:foreign",scene.s.cities[0])
	await shot("06b_narrow_25_foreign")
	scene.open(31)
	await shot("06c_narrow_31_world")
	scene.tab=11
	scene.sub=4
	scene.city=0
	await shot("06d_narrow_11_market_routes")
	scene.tab=11
	scene.sub=0
	await shot("06e_narrow_11_market_trade")
	# ---------- 07 宽抽屉（左导航条常驻） ----------
	await fresh()
	scene.court.set_policy(scene.s.cities[0],1)
	scene.district=0
	scene.tab=33
	await shot("07a_wide_33_policy")
	scene.s.n[0].r[0]=1000.0
	scene.desk_action("v:science",scene.s.cities[0])
	await shot("07b_wide_32_tech")
	scene.macro_action("tech_start:agri_1",scene.s.cities[0])
	await shot("07b2_wide_32_tech_researching")
	scene.desk_action("v:army",scene.s.cities[0])
	await shot("07c_wide_2_army")
	scene.macro_action("army_tab1",scene.s.cities[0])
	await shot("07c2_wide_2_army_orders")
	scene.desk_action("v:talents",scene.s.cities[0])
	await shot("07d_wide_7_talents")
	# ---------- 08 观察模式 HUD（选中己城详报条） ----------
	await fresh()
	scene.tab=-1
	scene.observing=true
	scene.follow=false
	scene.watching=0
	scene.cam=scene.s.cities[0].p
	scene.zoom=1.1
	scene.drawer=true
	await shot("08_observe_hud_city")
	scene.watching=-1
	await shot("08b_observe_hud_plain")
	print("SHOTS_DONE")
	quit(0)
