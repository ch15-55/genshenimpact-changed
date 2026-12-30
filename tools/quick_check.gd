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
	for t in [-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19,20,21,22,23,25,26,27,29,31]:
		scene.tab=t
		scene.queue_redraw()
		await process_frame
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
	scene.observing=true
	scene.queue_redraw()
	await process_frame
	scene.observing=false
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
