extends SceneTree
# 快速冒烟：加载主场景 -> 开幕 -> 跑 20 天 -> 依次打开主要界面并等待重绘，捕获脚本/界面报错。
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
	for t in [-1,0,1,2,3,4,5,6,7,8,9,10,11,12,14,15,16,17,19,20,21,22,23,25,27,29,31,32,33]:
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
		for t in [0,1,11,16,19,20,21,23,25,27,31,2,7,32,33]:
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
