extends SceneTree
# 无头快速验证脚本（不依赖第三方插件）：
#   godot --headless --path <项目目录> --script res://tools/headless_50day.gd
# 自动以 50 天档位跑满到终局，自动选角/选项/击破 Boss，验证 AI、终局与结局链路无报错。
# 可选环境变量：EPOCH_WHO=0..7（默认 0 蒙德），EPOCH_DAYS=50/100/200/500（默认 50）。

func _initialize():
	call_deferred("_run")

func _run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.set_process_input(false)
	var who = int(OS.get_environment("EPOCH_WHO")) if OS.has_environment("EPOCH_WHO") else 0
	var days = int(OS.get_environment("EPOCH_DAYS")) if OS.has_environment("EPOCH_DAYS") else 50
	var length_id = 0
	for i in scene.LEN.size():
		if int(scene.LEN[i] / scene.DAY) == days:
			length_id = i
	scene.id = who
	scene.length_id = length_id
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	var t0 = Time.get_ticks_msec()
	var ticks = 0
	var killed = 0
	var offers = 0
	var verdicts = 0
	var start_day = 1
	var limit = float(scene.s.limit)
	# 最多跑到终局时限后 40 天，保证 4 执政 + 天理 + 结局全部走完。
	while scene.s.t < limit + 40.0 * scene.DAY and scene.s.won == "":
		scene.tick(0.1)
		ticks += 1
		if scene.s.offer:
			scene.choose(0)
			offers += 1
		while not scene.s.decisions.is_empty():
			scene.verdict(2)
			verdicts += 1
		scene.player.hp = scene.player.maxhp
		scene.player.ice = 0.0
		for u in scene.s.units:
			if u.kind == "boss" and u.hp > 0:
				scene.hurt(scene.player, u, 999999.0)
				killed += 1
	var ok = scene.s.won != ""
	var secs = (Time.get_ticks_msec() - t0) / 1000.0
	print("EPOCH_SMOKE who=%d days=%d start_day=%d end_day=%d era=%d ticks=%d offers=%d verdicts=%d bosses_killed=%d won=%s elapsed=%.1fs" % [who, days, start_day, int(scene.s.t / scene.DAY) + 1, scene.s.era, ticks, offers, verdicts, killed, scene.s.won, secs])
	quit(0 if ok else 1)
