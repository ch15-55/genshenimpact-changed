extends SceneTree
# 快速冒烟：加载主场景 -> 开幕 -> 跑 20 天 -> 依次打开主要界面（含科技树 32 / 国策树 34）并等待重绘，
# 覆盖 7 项左导航、科技树横向卷轴、国策树拖拽/滚轮平移，捕获脚本/界面报错。
# 用法：godot --headless --path <项目> --script res://tools/quick_check.gd
func _initialize():
	call_deferred("_run")

func _run():
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.set_process_input(false)
	scene.id=0
	scene.length_id=0
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	var ticks=0
	while scene.s.t<20.0*scene.DAY and scene.s.won=="":
		scene.tick(0.2)
		ticks+=1
		if scene.s.offer:scene.choose(0)
		while not scene.s.decisions.is_empty():scene.verdict(2)
	print("QUICK_TICK day=%d era=%d ticks=%d" % [int(scene.s.t/scene.DAY)+1,scene.s.era,ticks])
	# 逐个界面触发绘制（无头渲染器仍会执行 _draw，可捕获越界/空引用等脚本错误）
	scene.screen="map"
	scene.district=0
	for t in [-1,0,1,2,3,4,5,6,7,8,9,10,11,12,14,15,16,17,19,20,21,22,23,25,27,29,31,32,33,34]:
		scene.tab=t
		scene.army_tab=0
		scene.queue_redraw()
		await process_frame
		await process_frame
		if t==2:
			scene.army_tab=1
			scene.queue_redraw()
			await process_frame
			await process_frame
	scene.army_tab=0
	scene.tab=-1
	# ===== 7 项左侧导航条 + 文明 6 横向科技卷轴 + HOI4 国策树拖拽/滚轮卷轴 =====
	scene.s.dialogs=[]
	var nrects=scene.side_menu_rects()
	var nkeys=[]
	for e in scene.SIDE_ENTRIES:nkeys.append(str(e[0]))
	assert(nkeys==["v:cities","v:build","v:army","v:science","v:focus","v:talents","v:foreign"])
	assert(nrects.size()==7 and nrects.all(func(r): return scene.SIDE_PANEL.encloses(r)))
	assert(scene.side_extra_rects().all(func(r): return scene.SIDE_PANEL.encloses(r)))
	assert(scene.panel_style(32)=="drawer_wide" and scene.panel_style(34)=="drawer_wide")
	scene.desk_action("v:focus",scene.s.cities[0])
	assert(scene.tab==34)
	# --- 科技树横向滚动：滚轮 / 空白拖拽 / 时代跳转 ---
	scene.tab=32
	scene.s.dialogs=[]
	scene.tech_scroll_x=0.0
	scene.mouse=Vector2(600,300)
	scene.queue_redraw(); await process_frame; await process_frame
	assert(scene.tech_scroll_max()>0.0)
	var wh=InputEventMouseButton.new()
	wh.button_index=MOUSE_BUTTON_WHEEL_DOWN; wh.pressed=true; wh.position=Vector2(600,300)
	scene._input(wh)
	wh.pressed=false; scene._input(wh)
	assert(scene.tech_scroll_x>0.0)
	scene.tech_scroll_x=0.0
	var lp=InputEventMouseButton.new()
	lp.button_index=MOUSE_BUTTON_LEFT; lp.pressed=true; lp.position=Vector2(280,300)
	scene._input(lp)
	var mm=InputEventMouseMotion.new()
	mm.position=Vector2(180,300); mm.relative=Vector2(-100,0)
	scene._input(mm)
	assert(scene.tech_scroll_x>0.0 and scene.tech_drag)
	lp.pressed=false; lp.position=Vector2(180,300); scene._input(lp)
	assert(not scene.tech_drag)
	scene.macro_action("tech_era:4",scene.s.cities[0])
	assert(is_equal_approx(scene.tech_scroll_x,scene.tech_scroll_max()))
	scene.tech_scroll_x=0.0
	# --- 国策树：初始可点、滚轮平移、空白拖拽、点击开推并计时完成 ---
	scene.tab=34
	scene.focus_scroll=Vector2.ZERO
	scene.s.dialogs=[]
	scene.mouse=Vector2(600,450)
	scene.queue_redraw(); await process_frame; await process_frame
	assert(scene.focus_scroll_max().y>0.0)
	var fk0=[]
	for h in scene.hot:
		if str(h[1]).begins_with("focus_start:"):fk0.append(str(h[1]))
	assert("focus_start:mond_l1" in fk0 and "focus_start:mond_c0" in fk0 and "focus_start:mond_r1" in fk0)
	var fw=InputEventMouseButton.new()
	fw.button_index=MOUSE_BUTTON_WHEEL_DOWN; fw.pressed=true; fw.position=Vector2(600,450)
	scene._input(fw)
	fw.pressed=false; scene._input(fw)
	assert(scene.focus_scroll.y>0.0)
	scene.focus_scroll=Vector2.ZERO
	var fp=InputEventMouseButton.new()
	fp.button_index=MOUSE_BUTTON_LEFT; fp.pressed=true; fp.position=Vector2(1210,218)
	scene._input(fp)
	var fm=InputEventMouseMotion.new()
	fm.position=Vector2(1210,166); fm.relative=Vector2(0,-52)
	scene._input(fm)
	assert(scene.focus_scroll.y>0.0 and scene.focus_drag)
	fp.pressed=false; fp.position=Vector2(1210,166); scene._input(fp)
	assert(not scene.focus_drag)
	scene.focus_scroll=Vector2.ZERO
	scene.macro_action("focus_start:mond_l1",scene.s.cities[0])
	assert(scene.focus_tree.current(0)=="mond_l1" and scene.focus_tree.progress(0)<0.01)
	scene.focus_tree.advance(61.0)
	assert(scene.focus_tree.has(0,"mond_l1") and scene.focus_tree.current(0)=="")
	scene.tab=-1
	scene.s.dialogs=[]
	scene.mouse=Vector2.ZERO
	print("QUICK_NAV7_FOCUS_SCROLL_OK")
	# 世界局势弹窗：至冬购心抉择（绘制 + 关闭）
	scene.s.story_offer={kind="gnosis_buy",gnosis=scene.s.who,price=400,envoy=-1}
	scene.queue_redraw()
	await process_frame
	scene.story.resolve_story_offer(1)
	scene.s.story_offer={}
	scene.queue_redraw()
	await process_frame
	# 里程碑 2：世界局势危机页 / 危机详情 / 危机抉择 / 备战总览 / 悬赏展开 / 遇袭胶囊
	scene.tab=31
	scene.world_page=1
	scene.queue_redraw()
	await process_frame
	scene.world_page=2
	for ci in 6:
		scene.crisis_focus=ci
		scene.queue_redraw()
		await process_frame
	scene.world_page=0
	scene.tab=-1
	for ci_ in [2,3,4]:
		scene.s.crisis_offer={crisis=ci_}
		scene.queue_redraw()
		await process_frame
	scene.s.crisis_offer={}
	scene.s.prep_brief=true
	scene.queue_redraw()
	await process_frame
	scene.s.prep_brief=false
	scene.bounty_fold=true
	scene.s.cities[0].attack_at=scene.s.t
	scene.queue_redraw()
	await process_frame
	scene.bounty_fold=false
	scene.s.cities[0].attack_at=-999.0
	scene.queue_redraw()
	await process_frame
	# v1.0-rc2：个人装备页（圣遗物 + 命座）/ 结晶工坊（圣遗物兑换）/ 首都建设页（奇观卡）/ 军令页 / HUD 战意与天命共鸣
	scene.tab=10
	scene.equip_id=scene.player.uid
	scene.s.starlight=1100.0
	scene.s.constellation=5
	scene.s.relic_sets=[0,2,4]
	scene.s.active_relic=2
	scene.queue_redraw()
	await process_frame
	scene.tab=29
	scene.queue_redraw()
	await process_frame
	scene.tab=0
	scene.sub=0
	scene.city=scene.s.who
	scene.hall=-1
	scene.remote_active=false
	scene.queue_redraw()
	await process_frame
	scene.tab=2
	scene.queue_redraw()
	await process_frame
	scene.tab=-1
	scene.sub=0
	scene.s.burst_until=scene.s.t+5.0
	scene.s.burst_ele=scene.s.who if scene.s.who<7 else 0
	scene.queue_redraw()
	await process_frame
	scene.s.burst_until=0.0
	scene.queue_redraw()
	await process_frame
	scene.observing=true
	scene.queue_redraw()
	await process_frame
	scene.observing=false
	# Wave 1：右侧 Outliner 全部展开 / 全部折叠 + 逐块折叠组合重绘无报错
	scene.screen="map"
	scene.tab=-1
	scene.bounty_pin=scene.player.p
	scene.s.cities[0].attack_at=scene.s.t
	for nf in [false,true]:
		for to in [false,true]:
			for bf in [false,true]:
				scene.news_fold=nf
				scene.track_open=to
				scene.bounty_fold=bf
				scene.queue_redraw()
				await process_frame
				await process_frame
	scene.news_fold=false
	scene.track_open=true
	scene.bounty_fold=false
	scene.s.cities[0].attack_at=-999.0
	print("QUICK_OUTLINER_OK")
	# Wave 1：Civ 6 己方首都（蒙德）/ 无主星渡城 / 友邦璃月港等分体视图重绘无报错
	for ci in [0,scene.FREE_CITY,1]:
		scene.city=ci
		scene.hall=ci
		scene.watching=ci
		scene.cam=scene.s.cities[ci].p
		scene.follow=false
		scene.observing=false
		scene.tab=8
		scene.sub=0
		scene.queue_redraw()
		await process_frame
		await process_frame
	for ci in [1,2,3,4,5,6]:
		if not scene.enemy(scene.s.who,scene.s.cities[ci].f):
			scene.city=ci
			scene.hall=ci
			scene.watching=ci
			scene.cam=scene.s.cities[ci].p
			scene.tab=8
			scene.queue_redraw()
			await process_frame
			await process_frame
	print("QUICK_CIV6_OK")
	# Wave 1：左侧导航条展开/折叠 × 全部窄抽屉 + 宽抽屉重绘无报错
	for dr in [true,false]:
		scene.drawer=dr
		scene.observing=false
		for t in [0,1,11,16,19,20,21,23,25,27,31,2,7,32,33,34]:
			scene.city=0
			scene.tab=t
			scene.sub=1 if t==0 else 0
			scene.army_tab=0
			scene.queue_redraw()
			await process_frame
			await process_frame
		for t in [1,11,16,19,20,21,23,25,27,31]:
			scene.city=0
			scene.sub=0
			scene.tab=t
			scene.queue_redraw()
			await process_frame
			await process_frame
	scene.drawer=true
	scene.tab=-1
	scene.sub=0
	scene.district=0
	print("QUICK_DRAWERS_OK")
	scene.screen="title"
	scene.front_step=1
	scene.modal_anim=1.0
	scene.queue_redraw()
	await process_frame
	scene.front_step=0
	scene.title_codex=true
	scene.tab=30
	scene.queue_redraw()
	await process_frame
	scene.title_codex=false
	scene.screen="title"
	scene.front_step=0
	scene.queue_redraw()
	await process_frame
	print("QUICK_OK")
	quit(0)
