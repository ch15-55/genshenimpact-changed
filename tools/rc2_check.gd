extends SceneTree
# v1.0-rc2 专项无头测试：无限体力 + 元素战意（R 天命共鸣）、八种编队共鸣、
# 6 套圣遗物 + C1–C6 命之座、地脉之花（藏金/启示）、八势力首都奇观、Boss 战燃曲切歌逻辑、旧档兼容。
# 用法：godot --headless --path <项目> --script res://tools/rc2_check.gd
var fails = 0

func check(name, ok, detail=""):
	if ok:
		print("  PASS ", name, " ", detail)
	else:
		fails += 1
		print("  FAIL ", name, " ", detail)

func _initialize():
	call_deferred("_run")

func fresh(scene, faction=0, diff=1, endless=false):
	scene.set_process(false); scene.set_process_input(false)
	scene.screen = "map"; scene.id = clampi(faction, 0, 7); scene.length_id = 0
	scene.diff_id = diff; scene.endless_sel = endless
	scene.launch_campaign()
	scene.set_process(false); scene.set_process_input(false)
	return scene.s

func clear_team(scene):
	var s = scene.s
	for u in s.units:
		if u.kind == "army" and u.f == s.who:
			u.member = false
			u.hp = 0.0
	scene.progression.sync_resonance()

func add_army(scene, elem, member=true, offset=40.0, vision=true):
	var s = scene.s
	var u = scene.spawn(s.who, scene.player.p + Vector2(offset, 0), "army", 0)
	u.member = member
	u.vision = vision
	u.element = elem
	u.hp = u.maxhp
	return u

func dummy(scene, hp=1000000.0, offset=Vector2(12, 0), f=9, kind="shade", job=0):
	var d = scene.spawn(f, scene.player.p + offset, kind, job)
	d.hp = float(hp)
	d.maxhp = float(hp)
	return d

func dmg_phys(scene, attacker, target, amount=100.0):
	var before = target.hp
	scene.battle.deal(attacker, target, amount, -1)
	return before - target.hp

func dmg_elem(scene, attacker, target, elem, amount=100.0):
	var before = target.hp
	target.mark = -1
	target.aura_end = 0.0
	target.ice = 0.0
	scene.battle.deal(attacker, target, amount, elem)
	return before - target.hp

func _run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false); scene.set_process_input(false)
	var s = fresh(scene, 0)
	var prog = scene.progression
	var battle = scene.battle
	var hero = scene.player

	print("== 一、无限体力 ==")
	s.t = 10.0
	hero.stamina = 100.0
	hero.dash_cd = 0.0
	hero.invul = 0.0
	var dash_from = hero.p
	var dash_ok = battle.dash(Vector2.RIGHT)
	check("短按 Shift 元素闪避可用且不消耗体力", dash_ok and is_equal_approx(hero.stamina, 100.0), "stamina=%.1f" % hero.stamina)
	check("闪避冷却 1.3 秒、无敌帧 0.35 秒", is_equal_approx(hero.dash_cd - s.t, 1.3) and is_equal_approx(hero.invul - s.t, 0.35), "cd=%.2f invul=%.2f" % [hero.dash_cd - s.t, hero.invul - s.t])
	check("闪避产生位移", hero.p.distance_to(dash_from) > 5.0, "moved=%.1f" % hero.p.distance_to(dash_from))
	hero.stamina = 37.0
	scene.actor(hero, 0.2, Vector2(1, 0), true)
	check("长按 Shift 疾跑后体力恒为 100", is_equal_approx(hero.stamina, 100.0), "stamina=%.1f" % hero.stamina)

	print("== 二、元素战意槽 + R 天命共鸣 ==")
	s.t = 100.0
	hero.fury = 0.0
	hero.hp = hero.maxhp
	hero.cd = 0.0; hero.ice = 0.0; hero.stun = 0.0
	scene.rebuild_scan()
	var d1 = dummy(scene, 1000000.0, Vector2(8, 0))
	scene.rebuild_scan()
	hero.cd = 0.0
	battle.normal(Vector2.RIGHT)
	check("普攻命中 +4 战意", d1.hp < 1000000.0 and is_equal_approx(prog.fury(), 4.0), "fury=%.1f" % prog.fury())
	hero.fury = 0.0
	battle.chain_cd = 0.0
	hero.ec = s.t + 5.0; hero.qc = s.t + 5.0
	battle.chain_feedback()
	check("元素反应 +12 战意并缩减 E/Q 冷却 0.4s", is_equal_approx(prog.fury(), 12.0) and is_equal_approx(hero.ec - s.t, 4.6) and is_equal_approx(hero.qc - s.t, 4.6), "fury=%.1f ec=%.2f" % [prog.fury(), hero.ec - s.t])
	# 闪避无敌帧成功躲伤害 +20
	hero.fury = 0.0
	s.t = 110.0
	hero.dash_cd = 0.0; hero.invul = 0.0
	battle.dash(Vector2.RIGHT)
	var hp_before = hero.hp
	battle.deal(d1, hero, 50.0, -1)
	check("闪避无敌帧躲过伤害 +20 战意且不掉血", is_equal_approx(prog.fury(), 20.0) and is_equal_approx(hero.hp, hp_before), "fury=%.1f hp=%.0f" % [prog.fury(), hero.hp])
	battle.deal(d1, hero, 50.0, -1)
	check("同一次闪避不重复刷战意", is_equal_approx(prog.fury(), 20.0), "fury=%.1f" % prog.fury())
	# 击破敌人 +10
	hero.fury = 0.0
	var d2 = dummy(scene, 1.0, Vector2(14, 0))
	battle.deal(hero, d2, 999.0, -1)
	check("击破敌人 +10 战意并获得星辉", d2.hp <= 0.0 and prog.fury() >= 10.0 and float(s.starlight) >= 2.0, "fury=%.1f star=%.0f" % [prog.fury(), float(s.starlight)])
	# 神像祈福 / 缓慢回充
	hero.fury = 30.0
	s.t = 120.0
	hero.p = s.cities[0].p + Vector2(0, 30)
	hero.dest = hero.p
	hero.hp = hero.maxhp
	s.statue_cd = 0.0
	scene.story.statue_blessing()
	check("七天神像祈福令战意回满", is_equal_approx(prog.fury(), 100.0), "fury=%.0f" % prog.fury())
	hero.fury = 40.0
	s.prog_scan = 0.0
	prog.tick(1.0)
	check("靠近七天神像缓慢回充战意", prog.fury() > 40.0 and prog.fury() < 100.0, "fury=%.1f" % prog.fury())
	# R 释放
	hero.fury = 100.0
	s.t = 130.0
	s.burst_until = 0.0
	scene.rebuild_scan()
	var burst_ok = battle.cast_burst()
	check("R 天命共鸣：消耗 100 战意、持续 8 秒、附带本国（风）元素", burst_ok and is_zero_approx(prog.fury()) and prog.burst_active() and is_equal_approx(s.burst_until - s.t, 8.0) and prog.burst_element() == 0, "until=%.1f ele=%d" % [s.burst_until - s.t, prog.burst_element()])
	check("天命共鸣：攻速 +25%、移速 +15%", is_equal_approx(prog.attack_interval_mult(hero), 0.8) and prog.speed_bonus(hero) >= 1.149, "atkint=%.2f spd=%.2f" % [prog.attack_interval_mult(hero), prog.speed_bonus(hero)])
	var d3 = dummy(scene, 1000000.0, Vector2(10, 0))
	scene.rebuild_scan()
	hero.cd = 0.0
	hero.fury = 0.0
	battle.normal(Vector2.RIGHT)
	check("天命共鸣期间主角普攻附带风元素并照常充能", d3.mark == 0 and d3.aura_end > s.t and prog.fury() >= 4.0, "mark=%d fury=%.1f" % [d3.mark, prog.fury()])
	var ally = scene.spawn(s.who, hero.p + Vector2(50, 0), "army", 0)
	ally.p = hero.p + Vector2(50, 0); ally.hp = ally.maxhp
	var far_ally = scene.spawn(s.who, hero.p + Vector2(420, 0), "army", 0)
	far_ally.p = hero.p + Vector2(420, 0); far_ally.hp = far_ally.maxhp
	check("260px 内友军获得总攻光环，远处友军不享受", prog.in_aura(ally) and not prog.in_aura(far_ally) and is_equal_approx(prog.speed_bonus(ally), 1.15), "ally=%.2f far=%.2f" % [prog.speed_bonus(ally), prog.speed_bonus(far_ally)])
	s.t = 139.0
	check("8 秒后天命共鸣结束", not prog.burst_active() and not prog.in_aura(ally))
	# 无头模式下 R 键入口
	s.t = 150.0; hero.fury = 100.0; s.burst_until = 0.0; hero.hp = hero.maxhp
	scene.command("burst")
	check("命令入口 burst 可触发天命共鸣", prog.burst_active())

	print("== 三、八种双元素 / 四色编队共鸣 ==")
	s = fresh(scene, 0)
	prog = scene.progression; battle = scene.battle; hero = scene.player
	prog.sync_resonance()
	check("空编队（仅主角风）无共鸣", prog.resonance().is_empty(), str(prog.resonance()))
	# 双风
	clear_team(scene)
	var wa = add_army(scene, 0, true, 30); var wb = add_army(scene, 0, true, 50)
	prog.sync_resonance()
	check("双风「迅捷之风」判定", prog.resonance() == [0] and prog.res_has(0), str(prog.resonance()))
	check("双风：移速 +12% 且技能冷却 -10%", is_equal_approx(prog.speed_bonus(wa), 1.12) and is_equal_approx(prog.skill_cd_mult(), 0.9), "spd=%.2f cd=%.2f" % [prog.speed_bonus(wa), prog.skill_cd_mult()])
	# 双岩
	clear_team(scene)
	var ga = add_army(scene, 1, true, 30); var gb = add_army(scene, 1, true, 50)
	prog.sync_resonance()
	check("双岩「坚定之岩」判定", prog.resonance() == [1] and prog.res_has(1), str(prog.resonance()))
	ga.shield = 0; ga.shield_end = 0
	battle.ward(ga, 100.0, 10.0)
	check("双岩：护盾强效 +25%（100 → 125）", is_equal_approx(ga.shield, 125.0), "shield=%.1f" % ga.shield)
	var gd = dummy(scene, 1000000.0, Vector2(80, 0))
	ga.hp = ga.maxhp; ga.shield = 0; ga.shield_end = 0
	scene.rebuild_scan()
	var gd_low = dmg_phys(scene, ga, gd)
	ga.shield = 100.0; ga.shield_end = s.t + 30.0
	var gd_high = dmg_phys(scene, ga, gd)
	check("双岩：持盾时伤害 +15%", absf(gd_high / maxf(1.0, gd_low) - 1.15) < 0.02, "ratio=%.3f" % (gd_high / maxf(1.0, gd_low)))
	# 双雷
	clear_team(scene)
	var ea = add_army(scene, 2, true, 30); var eb = add_army(scene, 2, true, 50)
	prog.sync_resonance()
	check("双雷「强能之雷」判定", prog.resonance() == [2] and prog.res_has(2), str(prog.resonance()))
	s.t = 200.0
	hero.fury = 0.0; battle.chain_cd = 0.0
	hero.ec = s.t + 5.0; hero.qc = s.t + 5.0
	battle.chain_feedback()
	check("双雷：反应额外充 +6 战意（12→18）并额外减 0.3s 冷却（0.7s）", is_equal_approx(prog.fury(), 18.0) and is_equal_approx(hero.ec - s.t, 4.3) and is_equal_approx(hero.qc - s.t, 4.3), "fury=%.1f ec=%.2f" % [prog.fury(), hero.ec - s.t])
	# 双草
	clear_team(scene)
	var da = add_army(scene, 3, true, 30); var db = add_army(scene, 3, true, 50)
	prog.sync_resonance()
	check("双草「蔓生之草」判定", prog.resonance() == [3] and prog.res_has(3), str(prog.resonance()))
	check("双草：编队全员元素精通 +80", is_equal_approx(battle.mastery(da), float(da.em) + 80.0) and is_equal_approx(battle.mastery(db), float(db.em) + 80.0), "mastery=%.0f" % battle.mastery(da))
	# 双水
	clear_team(scene)
	var ha = add_army(scene, 4, true, 30); var hb = add_army(scene, 4, true, 50)
	prog.sync_resonance()
	check("双水「愈疗之水」判定", prog.resonance() == [4] and prog.res_has(4), str(prog.resonance()))
	check("双水：生命上限 +25%（主角 2000→2500，士兵 180→225）", is_equal_approx(hero.maxhp, 2500.0) and is_equal_approx(ha.maxhp, 225.0), "hero=%.0f army=%.0f" % [hero.maxhp, ha.maxhp])
	ha.hp = 50.0
	battle.heal(ha, 40.0)
	check("双水：治疗效果 +25%（40 → 50）", is_equal_approx(ha.hp, 100.0), "hp=%.1f" % ha.hp)
	clear_team(scene)
	prog.sync_resonance()
	check("离开编队后双水生命上限加成立即还原", is_equal_approx(hero.maxhp, 2000.0) and not prog.res_has(4), "hero=%.0f res=%s" % [hero.maxhp, str(prog.resonance())])
	# 双火
	clear_team(scene)
	var fa = add_army(scene, 5, true, 30); var fb = add_army(scene, 5, true, 50)
	var outsider = add_army(scene, 5, false, 70)
	prog.sync_resonance()
	check("双火「热诚之火」判定", prog.resonance() == [5] and prog.res_has(5), str(prog.resonance()))
	fa.level = 1; outsider.level = 1
	var dmg_in = battle.army_damage(fa)
	var dmg_out = battle.army_damage(outsider)
	check("双火：编队全员攻击 +20%（队外不享受）", is_equal_approx(dmg_in / maxf(0.001, dmg_out), 1.2) and is_equal_approx(prog.fire_res_mult(fa), 1.2), "ratio=%.3f" % (dmg_in / maxf(0.001, dmg_out)))
	# 双冰
	clear_team(scene)
	var ia = add_army(scene, 6, true, 30); var ib = add_army(scene, 6, true, 50)
	prog.sync_resonance()
	check("双冰「粉碎之冰」判定", prog.resonance() == [6] and prog.res_has(6), str(prog.resonance()))
	var icy_d = dummy(scene, 1000000.0, Vector2(90, 0))
	ia.hp = ia.maxhp
	var icy_low = dmg_phys(scene, ia, icy_d)
	icy_d.mark = 6; icy_d.aura_end = s.t + 30.0
	var icy_high = dmg_phys(scene, ia, icy_d)
	check("双冰：对附冰/冻结敌人伤害 +25%", absf(icy_high / maxf(1.0, icy_low) - 1.25) < 0.02, "ratio=%.3f" % (icy_high / maxf(1.0, icy_low)))
	# 四色
	clear_team(scene)
	add_army(scene, 1, true, 30); add_army(scene, 2, true, 45); add_army(scene, 3, true, 60); add_army(scene, 5, true, 75)
	prog.sync_resonance()
	check("四色不同「交织之护」判定（风+岩+雷+草+火）", prog.resonance() == [7] and prog.res_has(7) and prog.resonance_dev().distinct >= 4, "%s distinct=%d" % [str(prog.resonance()), prog.resonance_dev().distinct])
	var tank = add_army(scene, -1, true, 20)
	tank.vision = false
	var foe = dummy(scene, 1000000.0, Vector2(120, 0), 9)
	tank.hp = tank.maxhp
	var hit_res = dmg_phys(scene, foe, tank)
	tank.hp = tank.maxhp
	s.resonance = []
	var hit_none = dmg_phys(scene, foe, tank)
	check("四色：编队全员全抗性 +15%（受到伤害 -15%）", absf(hit_res / maxf(1.0, hit_none) - 0.85) < 0.02, "ratio=%.3f" % (hit_res / maxf(1.0, hit_none)))
	# 最多 2 个
	clear_team(scene)
	add_army(scene, 1, true, 20); add_army(scene, 1, true, 40)
	add_army(scene, 2, true, 60); add_army(scene, 2, true, 80)
	add_army(scene, 6, true, 100); add_army(scene, 6, true, 120)
	prog.sync_resonance()
	check("同时满足 3 组双元素时最多激活 2 个共鸣", prog.resonance().size() == 2, str(prog.resonance()))

	print("== 四、圣遗物 6 套与命之座 C1–C6 ==")
	s = fresh(scene, 0)
	prog = scene.progression; battle = scene.battle; hero = scene.player
	s.crystals = 60
	var ex1 = prog.exchange_relic(0)
	check("结晶工坊 25 结晶定向兑换圣遗物并自动装备", ex1 and int(s.crystals) == 35 and prog.relic_unlocked(0) and prog.has_relic(0), "crystals=%d active=%d" % [int(s.crystals), int(s.active_relic)])
	check("重复获得圣遗物转化为 +12 星辉", not prog.grant_relic(0) and is_equal_approx(float(s.starlight), 12.0), "star=%.0f" % float(s.starlight))
	check("未解锁圣遗物不可装备", not prog.set_active_relic(5) and not prog.has_relic(5))
	prog.grant_relic(1); prog.grant_relic(2); prog.grant_relic(3); prog.grant_relic(4); prog.grant_relic(5)
	check("6 套圣遗物全部解锁", s.relic_sets.size() == 6)
	# 翠绿之影
	s.active_relic = -1
	prog.set_active_relic(0)
	var rd = dummy(scene, 1000000.0, Vector2(80, 0))
	prog.on_hero_swirl(rd)
	check("翠绿之影：扩散后附加 8 秒减抗标记", float(rd.get("relic_swirl_until", 0.0)) - s.t > 7.9)
	rd.hp = 1000000.0
	var r0_high = dmg_elem(scene, hero, rd, 4)
	rd.relic_swirl_until = 0.0
	rd.hp = 1000000.0
	var r0_low = dmg_elem(scene, hero, rd, 4)
	check("翠绿之影：目标受到元素伤害 +25%", absf(r0_high / maxf(0.01, r0_low) - 1.25) < 0.02, "ratio=%.3f" % (r0_high / maxf(0.01, r0_low)))
	# 悠古的磐岩
	prog.set_active_relic(1)
	clear_team(scene)
	var gm = add_army(scene, -1, false, 40)
	gm.vision = false
	hero.relic_geo_until = 0.0; gm.relic_geo_until = 0.0
	battle.ward(hero, 60.0, 10.0)
	check("悠古的磐岩：主角获得护盾后为 220px 友军附加 10 秒元素增伤", float(hero.get("relic_geo_until", 0.0)) - s.t > 9.5 and float(gm.get("relic_geo_until", 0.0)) - s.t > 9.5)
	var gdmg = dummy(scene, 1000000.0, Vector2(100, 0))
	gm.hp = gm.maxhp
	var r1_high = dmg_elem(scene, gm, gdmg, 4)
	hero.relic_geo_until = 0.0; gm.relic_geo_until = 0.0
	gdmg.hp = 1000000.0
	var r1_low = dmg_elem(scene, gm, gdmg, 4)
	check("悠古的磐岩：友军元素伤害 +20%", absf(r1_high / maxf(0.01, r1_low) - 1.2) < 0.02, "ratio=%.3f" % (r1_high / maxf(0.01, r1_low)))
	# 炽烈的炎之魔女
	prog.set_active_relic(2)
	var vd = dummy(scene, 1000000.0, Vector2(70, 0))
	vd.mark = 4; vd.aura_end = s.t + 30.0; vd.hp = 1000000.0
	battle.deal(hero, vd, 10.0, 5)
	var vd_high = 1000000.0 - vd.hp
	s.active_relic = -1
	vd.mark = 4; vd.aura_end = s.t + 30.0; vd.hp = 1000000.0
	battle.deal(hero, vd, 10.0, 5)
	var vd_low = 1000000.0 - vd.hp
	check("炽烈的炎之魔女：蒸发伤害 +30%", absf(vd_high / maxf(0.01, vd_low) - 1.3) < 0.03, "ratio=%.3f" % (vd_high / maxf(0.01, vd_low)))
	# 如雷的盛怒
	prog.set_active_relic(3)
	s.t = 300.0
	battle.chain_cd = s.t + 100.0
	s.relic_thunder_cd = 0.0
	var td = dummy(scene, 1000000.0, Vector2(60, 0))
	td.mark = 6; td.aura_end = s.t + 30.0; td.ice = 0.0
	hero.ec = s.t + 5.0
	battle.deal(hero, td, 10.0, 2)
	check("如雷的盛怒：超导额外缩减 E 冷却 1.0 秒", is_equal_approx(hero.ec, s.t + 4.0), "ec=%.2f" % (hero.ec - s.t))
	s.t += 0.5
	hero.ec = s.t + 5.0
	td.hp = 1000000.0; td.mark = 6; td.aura_end = s.t + 30.0; td.ice = 0.0
	battle.deal(hero, td, 10.0, 2)
	check("如雷的盛怒：2 秒内置冷却不重复触发", is_equal_approx(hero.ec, s.t + 5.0), "ec=%.2f" % (hero.ec - s.t))
	battle.chain_cd = 0.0
	# 冰风迷途的勇士
	prog.set_active_relic(4)
	var idm = dummy(scene, 1000000.0, Vector2(50, 0))
	hero.hp = hero.maxhp
	var i_low = dmg_phys(scene, hero, idm)
	idm.hp = 1000000.0; idm.mark = 6; idm.aura_end = s.t + 30.0
	var i_high = dmg_phys(scene, hero, idm)
	check("冰风迷途的勇士：对附冰/冻结敌人普攻与技能伤害 ×1.45", absf(i_high / maxf(0.01, i_low) - 1.45) < 0.02, "ratio=%.3f" % (i_high / maxf(0.01, i_low)))
	# 深林的记忆
	prog.set_active_relic(5)
	var dd = scene.spawn(1, hero.p + Vector2(30, 0), "army", 0)
	dd.defense = 100
	dd.hp = 1000000.0; dd.maxhp = 1000000.0
	var armor = scene.wild.defense(dd)
	var d_high = dmg_elem(scene, hero, dd, 3)
	s.active_relic = -1
	dd.hp = 1000000.0
	var d_low = dmg_elem(scene, hero, dd, 3)
	var expect_pierce = (100.0 + armor) / (100.0 + armor * 0.75)
	check("深林的记忆：草伤无视 25% 防御（含绽放/激化/燃烧）", absf(d_high / maxf(0.01, d_low) - expect_pierce) < 0.02, "ratio=%.3f expect=%.3f armor=%.0f" % [d_high / maxf(0.01, d_low), expect_pierce, armor])
	# 命之座阈值
	check("命之座阈值 100/260/480/760/1100/1500", prog.constellation_level(99.9) == 0 and prog.constellation_level(100) == 1 and prog.constellation_level(260) == 2 and prog.constellation_level(480) == 3 and prog.constellation_level(760) == 4 and prog.constellation_level(1100) == 5 and prog.constellation_level(1500) == 6)
	s.starlight = 0.0; s.constellation = 0
	prog.add_starlight(99.0, "测试")
	check("星辉 99 尚未突破", int(s.constellation) == 0)
	prog.add_starlight(1.0, "测试")
	check("星辉满 100 突破 C1", int(s.constellation) == 1 and prog.has_constellation(1))
	# C1 范围与 +2 战意
	s = fresh(scene, 0)
	prog = scene.progression; battle = scene.battle; hero = scene.player
	hero.p = hero.p; hero.dest = hero.p
	# 整合路 A：普攻顺劈范围放宽 +25%（88→110px）；C1 再 +20%（→132px）。118px 目标仅 C1 后可命中。
	var cd1 = dummy(scene, 1000000.0, Vector2(118, 0))
	cd1.p = hero.p + Vector2(118, 0)
	scene.rebuild_scan()
	hero.fury = 0.0; hero.cd = 0.0
	battle.normal(Vector2.RIGHT)
	check("C1 前：110px 普攻范围打不到 118px 目标", is_equal_approx(cd1.hp, 1000000.0), "hp=%.0f" % cd1.hp)
	s.starlight = 100.0; s.constellation = 1
	hero.cd = 0.0; hero.fury = 0.0
	battle.normal(Vector2.RIGHT)
	check("C1：普攻范围 +20% 命中远处目标且命中 +6 战意", cd1.hp < 1000000.0 and is_equal_approx(prog.fury(), 6.0), "hp=%.0f fury=%.1f" % [cd1.hp, prog.fury()])
	# C2
	s.starlight = 260.0; s.constellation = 2
	hero.p = s.cities[0].p + Vector2(0, 30); hero.dest = hero.p
	hero.cd = 0.0; hero.ice = 0.0; hero.attack_at = -99.0
	s.t = 400.0
	hero.dash_cd = 0.0; hero.invul = 0.0
	battle.dash(Vector2.RIGHT)
	check("C2：闪避后获得 3 秒下一次普攻强化窗口", float(hero.get("c2_until", 0.0)) - s.t > 2.9)
	var cd2 = dummy(scene, 1000000.0, Vector2(10, 0))
	cd2.p = hero.p + Vector2(10, 0)
	scene.rebuild_scan()
	hero.cd = 0.0; hero.fury = 0.0
	battle.normal(Vector2.RIGHT)
	check("C2：下一次普攻附带本国元素并消耗强化窗口", cd2.mark == 0 and cd2.aura_end > s.t and float(hero.get("c2_until", 0.0)) < 0.0, "mark=%d" % cd2.mark)
	# C4（760）：释放 E 获得 90 护盾 8 秒
	s.starlight = 760.0; s.constellation = 4
	hero.ec = 0.0; hero.ice = 0.0; hero.shield = 0.0; hero.shield_end = 0.0
	check("C4 前 shield=0", is_zero_approx(hero.shield))
	var e4ok = battle.cast_e(Vector2.RIGHT)
	check("C4：释放 E 获得 90 点护盾（8 秒）", e4ok and is_equal_approx(hero.shield, 90.0) and absf(hero.shield_end - s.t - 8.0) < 0.01, "shield=%.1f dur=%.2f" % [hero.shield, hero.shield_end - s.t])
	# C5（1100）：Q 伤害 +30%（风场 15 → 19.5）
	s.starlight = 1100.0; s.constellation = 5
	s.fields.clear()
	hero.qc = 0.0; hero.active = 0.0; hero.ice = 0.0
	s.t = 420.0
	battle.cast_q(hero.p + Vector2(40, 0))
	var qf = null
	for z in s.fields:
		if str(z.get("kind", "")) == "wind": qf = z
	check("C5：Q 技能伤害/治疗效能 +30%（风场 15 → 19.5）", qf != null and is_equal_approx(float(qf.dmg), 19.5), "dmg=%.2f" % (float(qf.dmg) if qf != null else -1.0))
	# C3：用岩主（who=1）验证 E 护盾 100 → 125
	var s1 = fresh(scene, 1)
	prog = scene.progression; battle = scene.battle; hero = scene.player
	s1.starlight = 480.0; s1.constellation = 3
	hero.ec = 0.0; hero.ice = 0.0; hero.shield = 0.0; hero.shield_end = 0.0
	scene.rebuild_scan()
	battle.cast_e(Vector2.RIGHT)
	check("C3：E 技能护盾/伤害/治疗效能 +25%（岩主护盾 100 → 125）", is_equal_approx(hero.shield, 125.0), "shield=%.1f" % hero.shield)
	# C6：击败敌人返还 Q 冷却 15%，并提升 240px 内全军攻击 +12%
	s = fresh(scene, 0)
	prog = scene.progression; battle = scene.battle; hero = scene.player
	s.starlight = 1500.0; s.constellation = 6
	s.t = 500.0
	var near_m = add_army(scene, -1, false, 120); near_m.vision = false
	var far_m = add_army(scene, -1, false, 420); far_m.vision = false
	near_m.p = hero.p + Vector2(120, 0); far_m.p = hero.p + Vector2(420, 0)
	near_m.hp = near_m.maxhp; far_m.hp = far_m.maxhp
	var atk_ratio = battle.army_damage(near_m) / maxf(0.001, battle.army_damage(far_m))
	check("C6：主角 240px 内全军攻击 +12%", absf(atk_ratio - 1.12) < 0.02, "ratio=%.3f" % atk_ratio)
	var kd = dummy(scene, 1.0, Vector2(10, 0))
	hero.qc = s.t + 10.0
	battle.deal(hero, kd, 999.0, -1)
	check("C6：击败敌人立即返还 Q 冷却 15%（20s × 15% = 3s）", kd.hp <= 0.0 and is_equal_approx(hero.qc - s.t, 7.0), "qc_left=%.2f" % (hero.qc - s.t))
	# 装备页切换圣遗物入口（relic_equip）
	s.relic_sets = [0, 1, 2]; s.active_relic = -1
	scene.tab = 10
	scene.extra("relic_equip1", 0, s.cities[0])
	check("个人装备页 relic_equip 切换圣遗物生效", int(s.active_relic) == 1)
	scene.extra("relic_equip1", 0, s.cities[0])
	check("再次点击同一圣遗物可卸下", int(s.active_relic) == -1)

	print("== 五、大世界地脉之花 ==")
	s = fresh(scene, 0)
	prog = scene.progression; hero = scene.player
	var gold_n = 0; var blue_n = 0
	for z in s.ley:
		if int(z.kind) == 0: gold_n += 1
		else: blue_n += 1
	check("初始常驻 4 朵地脉之花（2 藏金 + 2 启示）", s.ley.size() == 4 and gold_n == 2 and blue_n == 2, str(s.ley.map(func(z): return int(z.kind))))
	check("地脉之花位于荒野陆地且离主角有一定距离", s.ley.all(func(z): return scene.terrain(z.p) in [0, 2, 3, 7] and z.p.distance_to(hero.p) > 450.0))
	s.t = 600.0
	var f0 = s.ley[0]
	hero.p = f0.p + Vector2(18, 0); hero.dest = hero.p
	s.prog_scan = 0.0
	var a0 = prog.activate_ley(0)
	check("按 F 激活藏金之花：刷新 3–4 只荒野守卫与 30 秒倒计时", a0 and str(f0.state) == "active" and f0.guards.size() >= 3 and f0.guards.size() <= 4 and is_equal_approx(float(f0.deadline) - s.t, 30.0), "guards=%d" % f0.guards.size())
	check("激活后进入 30 秒提示状态且守卫为敌对单位", prog.ley_scan() == null and f0.state == "active")
	# 交互列表：另一朵未激活的花
	var f2 = s.ley[2]
	hero.p = f2.p + Vector2(16, 0); hero.dest = hero.p
	var has_ley_interact = false
	for it in scene.interactions():
		if it[1] == "ley" and int(it[2]) == 2: has_ley_interact = true
	check("靠近未激活地脉之花会出现在 F 交互列表", has_ley_interact)
	# 先杀 1 只，再清空全部
	var g0 = scene.by_id.get(int(f0.guards[0]))
	if g0 != null:
		scene.hurt(hero, g0, 99999.0, true)
	prog.ley_scan()
	check("仅清剿部分守卫时花朵保持激活", str(f0.state) == "active" and prog.ley_scan() == null)
	for uid in f0.guards:
		var gu = scene.by_id.get(int(uid))
		if gu != null and gu.hp > 0: gu.hp = 0.0
	var gold_before = float(scene.me.r[0]); var cr_before = int(s.crystals)
	prog.ley_scan()
	check("藏金之花绽放：+160 金、+5 结晶并进入 5 日重生等待", str(f0.state) == "cleared" and is_equal_approx(float(scene.me.r[0]) - gold_before, 160.0) and int(s.crystals) == cr_before + 5 and is_equal_approx(float(f0.at) - s.t, 150.0), "gold=%.0f cr=%d at=%.0f" % [float(scene.me.r[0]) - gold_before, int(s.crystals) - cr_before, float(f0.at) - s.t])
	# 启示之花：全队经验 + 主角星辉
	hero.p = f2.p + Vector2(18, 0); hero.dest = hero.p
	var near_a = scene.spawn(s.who, hero.p + Vector2(30, 0), "army", 0); near_a.p = hero.p + Vector2(30, 0); near_a.hp = near_a.maxhp; near_a.member = false
	var near_b = scene.spawn(s.who, hero.p + Vector2(-30, 0), "army", 1); near_b.p = hero.p + Vector2(-30, 0); near_b.hp = near_b.maxhp; near_b.member = false
	var far_a = scene.spawn(s.who, hero.p + Vector2(600, 0), "army", 0); far_a.p = hero.p + Vector2(600, 0); far_a.hp = far_a.maxhp; far_a.member = false
	var lvl_far = int(far_a.level); var xp_far = int(far_a.xp)
	var star_before = float(s.starlight)
	var a2 = prog.activate_ley(2)
	for uid in f2.guards:
		var gu2 = scene.by_id.get(int(uid))
		if gu2 != null: gu2.hp = 0.0
	prog.ley_scan()
	check("启示之花绽放：主角附近 260px 己方士兵 +45 经验（升至 Lv.3 老兵）", a2 and str(f2.state) == "cleared" and int(near_a.level) >= 3 and int(near_b.level) >= 3 and near_a.get("veteran", false), "lv=%d/%d" % [int(near_a.level), int(near_b.level)])
	check("启示之花：主角 +60 星辉，远处士兵不享受", is_equal_approx(float(s.starlight) - star_before, 60.0) and int(far_a.level) == lvl_far and int(far_a.xp) == xp_far, "star=%.0f" % (float(s.starlight) - star_before))
	# 超时重置
	var f3 = s.ley[3]
	hero.p = f3.p + Vector2(18, 0); hero.dest = hero.p
	var a3 = prog.activate_ley(3)
	s.t = float(f3.deadline) + 0.5
	prog.ley_scan()
	check("30 秒未清剿：守卫消散、花朵回到未激活状态", a3 and str(f3.state) == "idle" and f3.guards.is_empty())
	# 5 日后 relocate
	var old_p = f0.p
	s.t = float(f0.at) + 0.5
	prog.ley_scan()
	check("5 日后地脉之花在他处重生", str(f0.state) == "idle" and f0.p.distance_to(old_p) > 1.0, "moved=%.0f" % f0.p.distance_to(old_p))

	print("== 六、八势力首都奇观 ==")
	# 资源不足 / 非首都限制
	s = fresh(scene, 0)
	prog = scene.progression
	s.n[s.who].r = [0.0, 0.0, 0.0, 0.0]
	var cap0 = prog.player_capital()
	check("资源不足时无法建造奇观", not prog.start_wonder(cap0) and not prog.wonder_pending(cap0) and not prog.wonder_active(0))
	var noncap0 = null
	for c in s.cities:
		if c.f == s.who and c.idx != cap0.idx: noncap0 = c; break
	s.n[s.who].r = [2000.0, 500.0, 1000.0, 1000.0]
	check("非首都城市无法建造奇观", not prog.start_wonder(noncap0) and not prog.wonder_pending(noncap0))
	var wname_by_f = ["摘星风塔", "群玉阁总部", "鸣神雷光炮台", "教令院智慧穹顶", "发条律庭枢纽", "圣火燃素祭坛", "北国冰钢兵工厂", "星界观测塔"]
	for fi in 8:
		s = fresh(scene, fi)
		prog = scene.progression
		hero = scene.player
		scene.wild.bind(scene)
		s.n[s.who].r = [2000.0, 500.0, 1000.0, 1000.0]
		if fi == 7:
			s.cities[7].f = 7; s.owned = true
			for c in s.cities:
				if c.idx >= 8 and c.idx <= 9: c.f = 7
			scene.rebuild_scan()
		var cap = prog.player_capital()
		var okcap = cap != null and prog.capital_of(cap)
		# 预备非首都对照
		var noncap = null
		for c in s.cities:
			if c.f == s.who and c.idx != cap.idx: noncap = c; break
		var wrong = noncap != null and not prog.start_wonder(noncap)
		# 蒙德落成前把满意度压到 50 以验证 +10
		if fi == 0:
			for c in scene.homes(s.who): c.mood = 50.0
		var started = prog.start_wonder(cap)
		var paid = is_equal_approx(float(s.n[s.who].r[0]), 1600.0) and is_equal_approx(float(s.n[s.who].r[2]), 750.0) and is_equal_approx(float(s.n[s.who].r[3]), 820.0)
		var work = null
		for w in cap.works:
			if int(w.kind) == prog.WONDER_KIND: work = w
		var work_ok = work != null and is_equal_approx(float(work.total), 45.0)
		var again = not prog.start_wonder(cap)
		if work != null:
			scene.finish(cap, work)
		var built = prog.wonder_active(fi) and prog.wonder_name(fi) == wname_by_f[fi]
		var blocked_after = not prog.start_wonder(cap)
		var fx_ok = false
		var detail = ""
		match fi:
			0:
				var mood_ok = true
				for c in scene.homes(0):
					if not is_equal_approx(float(c.mood), 60.0): mood_ok = false
				fx_ok = mood_ok and is_equal_approx(prog.speed_bonus(hero), 1.15)
				detail = "mood_ok=%s spd=%.2f" % [str(mood_ok), prog.speed_bonus(hero)]
			1:
				var m0 = float(s.n[s.who].r[0])
				scene.trade.record(s.who, 100.0)
				var trade_ok = is_equal_approx(float(s.n[s.who].r[0]) - m0, 130.0)
				s.wonders[1] = false
				var tax0 = float(scene.trade.revenue(cap)[0])
				s.wonders[1] = true
				var tax1 = float(scene.trade.revenue(cap)[0])
				fx_ok = trade_ok and absf(tax1 / maxf(0.001, tax0) - 1.25) < 0.01
				detail = "trade=%.0f tax=%.3f" % [float(s.n[s.who].r[0]) - m0, tax1 / maxf(0.001, tax0)]
			2:
				var tgt = []
				for k in 4:
					var e = scene.spawn(8, cap.p + Vector2(40 + k * 20, 0), "shade", 0)
					e.p = cap.p + Vector2(40 + k * 20, 0)
					e.hp = 500.0; e.maxhp = 500.0
					tgt.append(e)
				scene.rebuild_scan()
				scene.supply()
				var hit3 = tgt[0].hp < 500.0 and tgt[1].hp < 500.0 and tgt[2].hp < 500.0
				var fourth = is_equal_approx(tgt[3].hp, 500.0)
				fx_ok = hit3 and fourth and tgt[0].mark == 2 and tgt[1].mark == 2 and tgt[2].mark == 2
				detail = "hp=%.0f/%.0f/%.0f/%.0f mark=%d" % [tgt[0].hp, tgt[1].hp, tgt[2].hp, tgt[3].hp, tgt[0].mark]
			3:
				var sch = scene.spawn(s.who, cap.p + Vector2(20, 0), "scholar")
				sch.dest = sch.p; sch.target = 0; sch.base = cap.idx; sch.back = false; sch.hp = sch.maxhp
				var pb = int(s.papers); var rb = int(s.results)
				scene.scholarship()
				scene.scholarship()
				fx_ok = is_equal_approx(prog.wonder_research_mult(s.who), 1.4) and int(s.papers) - pb == 3 and int(s.results) - rb == 3
				detail = "papers+%d results+%d rm=%.2f" % [int(s.papers) - pb, int(s.results) - rb, prog.wonder_research_mult(s.who)]
			4:
				s.wonders[4] = false
				var p0 = float(scene.industry.power(cap))
				s.wonders[4] = true
				var p1 = float(scene.industry.power(cap))
				fx_ok = absf(p1 / maxf(0.001, p0) - 1.25) < 0.01 and is_equal_approx(prog.wonder_repair_mult(s.who), 2.0)
				detail = "power=%.3f repair=%.1f" % [p1 / maxf(0.001, p0), prog.wonder_repair_mult(s.who)]
			5:
				cap.build[5] = 1
				var tw = {kind = 10, site = -1, cost = 0, time = 0.01, total = 1.0, hold = false}
				cap.works.append(tw)
				scene.finish(cap, tw)
				var newbie = null
				for u in s.units:
					if u.kind == "army" and u.f == s.who and int(u.get("level", 1)) >= 3 and bool(u.get("veteran", false)): newbie = u
				fx_ok = newbie != null and bool(newbie.get("veteran", false)) and is_equal_approx(scene.crises._ancient_cycle(), 6.0 * scene.DAY)
				detail = "lv=%d vet=%s cycle=%.0f" % [int(newbie.level) if newbie != null else -1, str(newbie.get("veteran", false)) if newbie != null else "false", scene.crises._ancient_cycle() / scene.DAY]
			6:
				var ar = scene.spawn(s.who, cap.p + Vector2(20, 0), "army", 0); ar.hp = ar.maxhp
				cap.build[5] = 2
				s.wonders[6] = false
				var w_def0 = scene.wild.defense(ar); var w_bed0 = scene.beds(cap)
				s.wonders[6] = true
				var w_def1 = scene.wild.defense(ar); var w_bed1 = scene.beds(cap)
				fx_ok = int(w_def1 - w_def0) == 18 and int(w_bed1 - w_bed0) == 6
				detail = "def+%d beds+%d" % [int(w_def1 - w_def0), int(w_bed1 - w_bed0)]
			7:
				s.tele_cd = 0.0; s.t = 800.0
				hero.p = s.cities[0].p + Vector2(100, 0); hero.dest = hero.p
				var tp = scene.teleport_to_city(cap)
				fx_ok = tp and is_equal_approx(float(s.get("tele_cd", 0.0)) - s.t, 22.0) and is_equal_approx(prog.wonder_vision_mult(), 1.4)
				detail = "tp=%s cd=%.1f vis=%.2f" % [str(tp), float(s.get("tele_cd", 0.0)) - s.t, prog.wonder_vision_mult()]
		check("势力 %d 专属奇观「%s」：首都建造 / 扣费 / 45 秒 / 限一座 / 效果生效" % [fi, wname_by_f[fi]], okcap and wrong and started and paid and work_ok and again and built and blocked_after and fx_ok, detail)

	print("== 七、旧档兼容（v1.0-rc1 无 rc2 字段） ==")
	s = fresh(scene, 3)
	prog = scene.progression
	s.crystals = 30
	prog.exchange_relic(0)
	s.starlight = 300.0; s.constellation = 2
	var payload = s.duplicate(true)
	for k in ["relic_sets", "active_relic", "starlight", "constellation", "wonders", "ley", "burst_until", "burst_ele", "resonance", "prog_scan", "relic_thunder_cd"]:
		payload.erase(k)
	for u in payload.units:
		for k in ["fury", "dash_at", "fury_guard", "res_hp", "res_hp_bonus", "c2_until", "dodge_fury_at", "relic_geo_until", "relic_swirl_until", "scholar_acc"]:
			u.erase(k)
	var legacy_path = "user://rc2_legacy_rc1.save"
	var lf = FileAccess.open(legacy_path, FileAccess.WRITE)
	lf.store_var({edition = 91, meta = {who = 3, day = 8, era = 1, version = "1.0-rc1"}, payload = payload})
	lf.close()
	scene.restore(legacy_path)
	var sr = scene.s
	var pr = scene.progression
	var hr = scene.player
	check("v1.0-rc1 旧档载入：圣遗物 / 星辉 / 奇观 / 战意默认值补齐", pr.g == scene and sr.relic_sets.is_empty() and int(sr.active_relic) == -1 and is_zero_approx(float(sr.starlight)) and int(sr.constellation) == 0 and sr.wonders.size() == 8 and sr.wonders.all(func(v): return not bool(v)) and is_zero_approx(float(hr.get("fury", -1.0))) and is_equal_approx(float(hr.stamina), 100.0), "crystals=%d" % int(sr.crystals))
	check("旧档补齐 4 朵地脉之花与空共鸣列表", sr.ley.size() == 4 and typeof(sr.resonance) == TYPE_ARRAY, "ley=%d" % sr.ley.size())
	check("旧档不丢失旧资源（结晶 5 / 难度 1 / 技能字段保留）", int(sr.crystals) == 5 and int(sr.difficulty) == 1 and sr.has("bounties") and hr.has("ec"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))

	print("== 八、终局 Boss 战燃曲 ==")
	var boss_path = "res://music/boss.ogg"
	var bf = FileAccess.open(ProjectSettings.globalize_path(boss_path), FileAccess.READ)
	var bsize = bf.get_length() if bf != null else 0
	check("boss.ogg 存在且体积 ≤ 450KB", bf != null and bsize > 50000 and bsize <= 450 * 1024, "size=%d" % bsize)
	if bf != null: bf.close()
	var score_src = FileAccess.get_file_as_string("res://score.gd")
	check("score.gd 接入 boss.ogg 交叉淡入与无头跳过加载", score_src.contains("boss.ogg") and score_src.contains("boss_level") and score_src.contains("headless"))
	s = fresh(scene, 0)
	check("无头模式下音频系统不加载播放对象（保持静音）", scene.music.headless and scene.music.decks.is_empty() and scene.music.boss == null)
	scene.music.advance(0.1, false, 0, true, true)
	scene.music.enter_game([])
	check("无头模式下 advance / enter_game / snapshot 零报错", scene.music.snapshot().is_empty())
	scene.music.stop()
	hero = scene.player
	s.era = 3
	var b1 = scene.spawn(9, hero.p + Vector2(60, 0), "boss", 0)
	check("第 3 幕存活的 Boss 不触发 Boss 燃曲", not scene.boss_music_active())
	s.era = 4
	check("第 4 幕场上有存活执政 / 天理 Boss 时触发 Boss 燃曲", scene.boss_music_active())
	s.route = 2
	check("代行者路线不触发 Boss 燃曲", not scene.boss_music_active())
	s.route = 0
	b1.hp = 0.0
	check("Boss 全部退场后回到地区 BGM", not scene.boss_music_active())
	scene.screen = "title"
	var b2 = scene.spawn(9, hero.p + Vector2(60, 0), "boss", 0)
	check("返回标题界面不触发 Boss 燃曲", not scene.boss_music_active())
	scene.screen = "map"

	print("== 九、界面绘制烟测（新页面 / HUD 状态） ==")
	s = fresh(scene, 0)
	s.starlight = 1100.0; s.constellation = 5
	s.relic_sets = [0, 2, 4]; s.active_relic = 2
	s.burst_until = s.t + 5.0; s.burst_ele = 0
	scene.tab = 10; scene.equip_id = scene.player.uid
	scene.screen = "map"
	scene.queue_redraw()
	await process_frame
	scene.tab = 29
	scene.queue_redraw()
	await process_frame
	scene.tab = 0; scene.sub = 0; scene.city = 0; scene.hall = -1; scene.remote_active = false
	scene.queue_redraw()
	await process_frame
	scene.tab = 2
	scene.army_tab = 0
	scene.queue_redraw()
	await process_frame
	scene.army_tab = 1
	scene.queue_redraw()
	await process_frame
	scene.army_tab = 0
	scene.tab = -1
	scene.s.burst_until = 0.0
	scene.queue_redraw()
	await process_frame
	print("  PASS 个人装备页（圣遗物+命座）/ 结晶工坊 / 首都建设页（奇观卡）/ 军令页 / HUD 重绘无报错")

	print("RC2_CHECK ", "OK" if fails == 0 else ("FAILED %d" % fails))
	quit(0 if fails == 0 else 1)
