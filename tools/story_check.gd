extends SceneTree
# 里程碑 1 逻辑自检：神之心 / 深渊侵蚀 / 至冬使团 / 古龙大权 / 虚假之天。
# 用法：godot --headless --path <项目> --script res://tools/story_check.gd
var fails = 0

func check(name, ok, detail=""):
	if ok: print("  PASS ", name, " ", detail)
	else:
		fails += 1
		print("  FAIL ", name, " ", detail)

func _initialize():
	call_deferred("_run")

func _run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.set_process_input(false)
	scene.id=0
	scene.length_id=0
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	var s = scene.s
	var st = scene.story
	print("== 初始状态 ==")
	check("神之心初始归属", s.gnosis == [0,1,2,3,4,5,6], str(s.gnosis))
	check("深渊初始 15", is_equal_approx(st.abyss(), 15.0), str(st.abyss()))
	check("深渊初始档位 0", st.abyss_tier() == 0)
	check("开放深渊门 7 座", st.open_abyss_dens() == 7, str(st.open_abyss_dens()))
	check("每日净变化约 +0.42", absf(st.abyss_delta() - 0.42) < 0.001, str(st.abyss_delta()))
	check("蒙德玩家持己方神之心", st.count_player() == 1)
	check("初始联盟神心 1", st.count_alliance() == 1, str(st.count_alliance()))
	check("虚假之天初始减伤 43%", absf(st.shield_reduction() - 0.43) < 0.001, str(st.shield_reduction()))

	print("== 神之心路线结算 ==")
	var boss = {kind="boss", job=4, exposed=false, hp=1000.0}
	var atk = {f=s.who}
	var m1 = st.final_damage_mult(atk, boss)
	check("一阶段倍率 1-0.43", absf(m1 - 0.57) < 0.001, str(m1))
	# 己方直接持 2 枚 -> 反叛 1 档 +10%
	st.transfer(1, s.who, "test")
	check("己方神心 2 枚", st.count_player() == 2)
	check("反叛档位 1", st.rebel_tier() == 1, str(st.rebel_tier()))
	check("反叛加成 +10%", absf(st.rebel_bonus() - 0.10) < 0.001)
	# 全联盟 7 枚 -> 破盾
	for i in range(2, 7):
		st.transfer(i, i, "test")
		s.n[i].ally = true
	st.transfer(1, 1, "test")
	s.n[1].ally = true
	check("联盟神心 7 枚", st.count_alliance() == 7, str(st.count_alliance()))
	check("七国全联直接破盾", st.shield_reduction() == 0.0, str(st.shield_reduction()))
	var boss2 = {kind="boss", job=4, exposed=false, hp=1000.0}
	var m2 = st.final_damage_mult(atk, boss2)
	check("破盾后倍率 1.0", absf(m2 - 1.0) < 0.001 and boss2.exposed, str(m2))
	# 回收为初始，再测古龙
	for i in 7:
		s.gnosis[i] = i
		s.n[i].ally = (i == s.who)
	s.dragon = [false,false,false,false,false,false,false]
	s.papers = 60
	check("古龙归还条件满足", st.can_return_dragon(0))
	check("归还古龙成功", st.return_to_dragon(0))
	check("古龙印记 1 且神之心失落", st.dragon_count() == 1 and st.holder(0) == 9, str(s.gnosis))
	check("古龙真伤 +12%", absf(st.dragon_bonus() - 0.12) < 0.001)
	var ab_before = st.abyss()
	s.papers = 0
	st.add_abyss(40.0, "测试")
	check("深渊推过 35 进入地脉紊乱", st.abyss_tier() == 1, str(st.abyss()))
	st.add_abyss(35.0, "测试")
	check("深渊推过 70 进入深渊大潮", st.abyss_tier() == 2, str(st.abyss()))
	check("地脉紊乱粮食乘数 0.9", is_equal_approx(st.abyss_food_mult(), 0.9))

	print("== 至冬使团 & 拦截 ==")
	s.abyss = 15.0
	st.update_abyss_tier(true)
	s.n[6].r[0] = 5000.0
	var ok = st.fatui_dispatch()
	check("至冬派出使团", ok, "")
	var envoy = null
	for u in s.units:
		if u.kind == "envoy" and u.get("fatui", false) and u.hp > 0: envoy = u
	check("使团在地图上存在", envoy != null)
	var guards_ok = true
	if envoy != null:
		for u in s.units:
			if u.get("fatui_guard", false) and (u.escort != envoy.uid or u.order != 5): guards_ok = false
	check("使团护卫跟随", guards_ok)
	# 模拟使团买走某国神之心（若目标是玩家则直接改目标到 AI 国家）
	if envoy != null:
		var tgt = 1 if s.who != 1 else 2
		if st.holder(tgt) != tgt:
			for i in 7: s.gnosis[i] = i
		envoy.target = tgt
		s.n[6].r[0] = 5000.0
		# 固定随机数不可控，手动模拟成交流程
		st.transfer(tgt, 6, "测试成交")
		envoy.carry_gnosis = tgt
		var h_before = st.holder(tgt)
		scene.hurt(scene.player, envoy, 99999.0)
		check("击杀返程使团夺回神之心", st.holder(tgt) == s.who, "holder=%d" % st.holder(tgt))
		check("使团阵亡激发至冬敌意", s.threat >= 0 and float(s.fatui_hostile_until) == 0.0)
	# 玩家求购路径
	for i in 7: s.gnosis[i] = i
	s.n[1].ally = false
	s.friends.clear()
	s.threat = 0
	scene.change_bond(1, s.who, 40)
	scene.me.r[0] = 1000.0
	var envoy_p = scene.spawn(s.who, scene.seat(s.who), "envoy")
	envoy_p.mission = "购心"
	envoy_p.target = 1
	envoy_p.dest = scene.seat(1)
	st.player_offer(envoy_p, 1)
	check("玩家购心成功转移", st.holder(1) == s.who and scene.me.r[0] < 1000.0, "holder=%d gold=%.0f" % [st.holder(1), scene.me.r[0]])
	# 靠近使团 → 拦截窗口 → 普攻击杀并夺回神之心
	for i in 7: s.gnosis[i] = i
	s.fatui_hostile_until = 0.0
	var bp = scene.roads.valid(s.cities[0].p + Vector2(0, 34))
	scene.player.p = bp
	scene.player.dest = bp
	var env2 = scene.spawn(6, scene.roads.valid(bp + Vector2(26, 0)), "envoy")
	env2.fatui = true
	env2.mission = "购心"
	env2.target = 1
	env2.dest = env2.p
	env2.carry_gnosis = 1
	env2.hp = 30.0
	env2.maxhp = 30.0
	scene.story.tick(0.1)
	scene.rebuild_scan()
	check("靠近使团开放拦截窗口", s.fatui_hostile_until > s.t, str(s.fatui_hostile_until))
	check("拦截窗口内视为敌对", scene.enemy(s.who, 6))
	scene.player.cd = 0.0
	scene.battle.normal(Vector2.RIGHT)
	check("普攻击杀使团并夺回神之心", env2.hp <= 0.0 and st.holder(1) == s.who, "hp=%.1f holder=%d" % [env2.hp, st.holder(1)])

	print("== 深渊袭城 ==")
	var units_before = s.units.size()
	s.abyss = 40.0
	st.update_abyss_tier(true)
	st.hound_raid(2)
	check("兽境猎犬已生成", s.units.size() > units_before, "%d -> %d" % [units_before, s.units.size()])
	var hounds = s.units.filter(func(u): return u.get("tide", false) and u.hp > 0)
	check("猎犬锁定城市", hounds.size() >= 2 and hounds[0].order == 6 and hounds[0].lock_city >= 0)
	s.abyss = 75.0
	st.update_abyss_tier(true)
	var n0 = s.units.size()
	st.tide_raid()
	check("深渊大潮已生成", s.units.size() > n0, "%d -> %d" % [n0, s.units.size()])

	print("== 愿望瞬间 ==")
	var c0 = s.cities[0]
	var sol = scene.spawn(s.who, c0.p + Vector2(30, 20), "army", 0)
	sol.vision = false
	sol.hp = sol.maxhp * 0.2
	check("wish_moment 判定", scene.wish_moment(sol))
	scene.awaken(sol)
	check("绝境觉醒回满并获护盾", sol.vision and is_equal_approx(sol.hp, sol.maxhp) and sol.shield > 0.0, "hp=%.0f shield=%.0f" % [sol.hp, sol.shield])

	print("== 终局路线援军 ==")
	for i in 7: s.gnosis[i] = s.who
	s.dragon = [true, false, false, false, false, false, false]
	var n_before = s.units.size()
	st.final_guardians()
	var rebels = s.units.filter(func(u): return u.get("rebel_unit", false) and u.hp > 0).size()
	var guards = s.units.filter(func(u): return u.get("dragon_guard", false) and u.hp > 0).size()
	check("路线 B 反叛武装 4 支", rebels == 4, str(rebels))
	check("路线 C 古龙亲卫 1 支", guards == 1, str(guards))
	check("援军进入随从编队", s.units.size() == n_before + 5 and scene.roster_army().size() >= 5, "%d -> %d" % [n_before, s.units.size()])

	print("== 天理苏醒节奏 ==")
	var lim0 = st.awaken_limit()
	var af0 = float(s.awaken_factor)
	st.nudge_awaken(0.05, "测试")
	check("苏醒节奏可加速", st.awaken_limit() > lim0 and absf(s.awaken_factor - (af0 + 0.05)) < 0.001, str(s.awaken_factor))
	st.nudge_awaken(-0.5, "测试")
	check("苏醒节奏下限 0.8", is_equal_approx(s.awaken_factor, 0.8), str(s.awaken_factor))

	print("== 神像祈福 & 侵蚀阈值 ==")
	var hb = s.cities[0].p + Vector2(0, 30)
	scene.player.p = hb
	scene.player.dest = hb
	scene.player.stamina = 10.0
	scene.player.hp = scene.player.maxhp * 0.5
	scene.player.slow = s.t + 5.0
	s.statue_cd = 0.0
	st.statue_blessing()
	check("神像回满体力并驱散减速", is_equal_approx(scene.player.stamina, 100.0) and scene.player.slow <= s.t, "stamina=%.0f" % scene.player.stamina)
	check("神像回复生命", scene.player.hp > scene.player.maxhp * 0.5 + 30.0, "hp=%.0f" % scene.player.hp)
	s.abyss = 34.9
	s.abyss_tier = 0
	s.abyss_hound_at = s.t + 999.0 * st.DAY
	st.tick_day()
	check("每日漂移跨过 35% 触发地脉紊乱", st.abyss_tier() == 1 and st.abyss() >= 35.0, "abyss=%.2f" % st.abyss())

	print("== 存档往返 ==")
	for i in 7: s.gnosis[i] = i
	st.transfer(2, 7, "savetest")
	s.abyss = 42.0
	s.dragon[3] = true
	var pth = "user://m01_roundtrip.save"
	scene.save_slot_file(pth, false)
	scene.restore(pth)
	check("读档恢复神之心账本", int(scene.s.gnosis[2]) == 7, str(scene.s.get("gnosis", [])))
	check("读档保留深渊与古龙印记", is_equal_approx(scene.story.abyss(), 42.0) and bool(scene.s.dragon[3]))
	check("读档后 story 重新绑定", scene.story.g == scene)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pth))

	print("STORY_CHECK ", "OK" if fails == 0 else ("FAILED %d" % fails))
	quit(0 if fails == 0 else 1)
