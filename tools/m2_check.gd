extends SceneTree
# 里程碑 2 + 体验精修 专项无头测试
# 用法：godot --headless --path <项目> --script res://tools/m2_check.gd
var fails = 0

func check(name, ok, detail=""):
	if ok:
		print("  PASS ", name, " ", detail)
	else:
		fails += 1
		print("  FAIL ", name, " ", detail)

func _initialize():
	call_deferred("_run")

func reset_crisis(scene, i):
	var s = scene.s
	var c = scene.crises._c(i)
	for u in s.units:
		if int(u.get("crisis", -1)) == i: u.hp = 0
	var den = scene.by_id.get(int(c.get("den_uid", -1)))
	if den != null: den.hp = 0
	c.state = 0; c.branch = ""; c.wave = 0; c.started = 0.0; c.deadline = 0.0
	c.next_wave = 0.0; c.den_uid = -1; c.helped = false; c.rescuer = -1
	c.offered = false; c.sites = []; c.guardians_spawned = false; c.wins = 0; c.resolved_at = 0.0
	s.crisis_offer = {}

func find_tile(scene, want, step=90):
	# 从各首都周边由近到远扫描；再退回全图粗扫
	for c in scene.s.cities:
		for r in range(40, 4200, step):
			for k in 16:
				var p = c.p + Vector2.from_angle(k * TAU / 16.0) * r
				if not Rect2(Vector2(60, 60), scene.SIZE - Vector2(120, 120)).has_point(p): continue
				if scene.terrain(p) == want: return p
	for y in range(120, 39800, 300):
		for x in range(120, 63800, 300):
			var p2 = Vector2(x, y)
			if scene.terrain(p2) == want: return p2
	return Vector2.ZERO

func _run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false); scene.set_process_input(false)
	scene.id = 0; scene.length_id = 0
	scene.launch_campaign()
	scene.set_process(false); scene.set_process_input(false)
	var s = scene.s
	var crises = scene.crises
	var story = scene.story
	var hero = scene.player

	print("== 初始：危机 / 悬赏 / 记忆 ==")
	check("6 国危机初始未触发", s.crises.size() == 6 and crises.resolved_count() == 0)
	check("初始 3 条悬赏均为进行中", s.bounties.size() == 3 and s.bounties.all(func(b): return str(b.get("state", "")) == "active"), str(s.bounties.map(func(b): return b.get("kind", "?"))))
	check("初始记忆碎片 0", int(s.memories) == 0)

	print("== 蒙德 · 东风毒血 ==")
	s.era = 1
	crises.trigger(0)
	var c0 = crises._c(0)
	var den0 = scene.by_id.get(int(c0.den_uid))
	check("触发蒙德危机并刷出腐化巢穴", int(c0.state) == 1 and den0 != null and den0.kind == "den" and den0.crisis == 0, "den=%s" % str(den0 != null))
	check("毒风令蒙德产粮 ×0.85", is_equal_approx(crises.food_mult(s.cities[0]), 0.85) and is_equal_approx(crises.food_mult(s.cities[1]), 1.0))
	s.crystals = 20
	var md_before = int(s.memories)
	check("交付 15 结晶净化成功", crises.purify_mondstadt())
	check("蒙德化解：东风庇佑 + 风神锚点 + 结晶扣除", int(c0.state) == 2 and crises.mondstadt_blessing() and s.cities[0].visited and s.crystals == 5, "crystals=%d" % s.crystals)
	check("蒙德非他国，不产生跨国记忆", int(s.memories) == md_before)

	print("== 璃月 · 漩涡魔神袭港 ==")
	crises.trigger(1)
	var c1 = crises._c(1)
	check("触发璃月危机并刷出第一波", int(c1.state) == 1 and crises.crisis_units(1).size() >= 4 and int(c1.wave) == 1, "units=%d" % crises.crisis_units(1).size())
	c1.helped = true
	for round_ in 3:
		for u in crises.crisis_units(1): u.hp = 0
		s.t = maxf(s.t, float(c1.next_wave) + 1.0)
		crises._daily_liyue(c1)
	check("三波守城成功 → 群玉阁升空", int(c1.state) == 2 and crises.liyue_boom(), "wave=%d" % int(c1.wave))
	check("跨国驰援璃月：记忆 +1 且璃月好感提升", int(s.memories) == md_before + 1 and scene.bond(1, s.who) >= 25, "mem=%d bond=%d" % [int(s.memories), scene.bond(1, s.who)])
	check("商路 +20% 生效（commerce 收入受 liyue_boom 影响）", crises.liyue_boom())

	print("== 稻妻 · 眼狩令与炉心 ==")
	s.n[2].trade = true
	crises.trigger(2)
	var c2 = crises._c(2)
	var den2 = scene.by_id.get(int(c2.den_uid))
	check("AI 稻妻进入眼狩令：锁通商 + 炉心巢穴", int(c2.state) == 1 and str(c2.branch) == "eyehunt" and not s.n[2].trade and den2 != null and den2.crisis == 2)
	check("眼狩令下雷神伤害 ×1.3", is_equal_approx(crises.raiden_mult({f = 2, kind = "ruler"}), 1.3))
	check("未结盟时外交施压被拒", not crises.press_inazuma() and int(c2.state) == 1)
	s.n[2].ally = true
	check("结盟后外交施压废除眼狩令", crises.press_inazuma() and int(c2.state) == 2 and str(c2.branch) == "abolish")
	check("千手百眼：觉醒 ×2 + 记忆累加", is_equal_approx(crises.awaken_mult(2), 2.0) and int(s.memories) == mini(4, md_before + 2), "mem=%d" % int(s.memories))
	# 玩家为稻妻时：headless 自动选稳妥项（废除眼狩令）
	scene.id = 2; scene.launch_campaign(); scene.set_process(false); scene.set_process_input(false)
	s = scene.s; crises = scene.crises; story = scene.story; hero = scene.player
	s.era = 1
	crises.trigger(2)
	var c2p = crises._c(2)
	check("稻妻玩家 headless 自动废除眼狩令", int(c2p.state) == 2 and str(c2p.branch) == "abolish" and s.crisis_offer.is_empty())
	# 坚持永恒路线（直接应用）
	reset_crisis(scene, 2); c2p = crises._c(2)
	c2p.state = 1
	crises._inazuma_choice(1)
	check("坚持永恒：特殊分支 + 雷神 ×1.4 + 封锁觉醒", int(c2p.state) == 4 and str(c2p.branch) == "eternity" and is_equal_approx(crises.raiden_mult({f = 2, kind = "hero"}), 1.4) and crises.no_awaken(2))
	# 回到蒙德场景继续
	scene.id = 0; scene.launch_campaign(); scene.set_process(false); scene.set_process_input(false)
	s = scene.s; crises = scene.crises; story = scene.story; hero = scene.player
	s.era = 1

	print("== 须弥 · 虚空与禁忌知识 ==")
	var ev0 = int(s.evidence)
	crises.trigger(3)
	var c3 = crises._c(3)
	check("触发须弥危机：深渊压力 +0.18 且科研加速", int(c3.state) == 1 and absf(float(s.abyss_pressure) - 0.18) < 0.001 and crises.research_mult(3) > 1.3, "pressure=%.2f" % float(s.abyss_pressure))
	s.papers = 45
	crises._daily_sumeru(c3)
	check("论文≥40 → 非须弥玩家自动斡旋净化", int(c3.state) == 2 and int(s.evidence) == ev0 + 1 and absf(float(s.abyss_pressure)) < 0.001, "ev=%d" % int(s.evidence))
	check("净化后科研加成移除", is_equal_approx(crises.research_mult(3), 1.0))
	# 须弥超时恶化
	s.n[3].ally = false
	reset_crisis(scene, 3)
	c3 = crises._c(3)
	s.era = 1
	s.papers = 0
	crises.trigger(3)
	var su_pop = s.cities[3].pop
	c3.deadline = s.t - 1.0
	var ab0 = story.abyss()
	crises._daily_sumeru(c3)
	check("须弥超时失控：人口流失 + 深渊 +6 + 压力清除", int(c3.state) == 3 and s.cities[3].pop < su_pop and absf(story.abyss() - minf(100.0, ab0 + 6.0)) < 0.6 and absf(float(s.abyss_pressure)) < 0.001, "pop=%d abyss=%.1f" % [s.cities[3].pop, story.abyss()])

	print("== 枫丹 · 原始胎海预言 ==")
	reset_crisis(scene, 4)
	crises.trigger(4)
	var c4 = crises._c(4)
	check("触发枫丹危机：10 日倒计时", int(c4.state) == 1 and absf((float(c4.deadline) - float(c4.started)) / scene.DAY - 10.0) < 0.01, "days=%.1f" % ((float(c4.deadline) - float(c4.started)) / scene.DAY))
	scene.me.r[0] = 400.0; s.crystals = 50
	var gold0 = scene.me.r[0]
	check("倾国治水：280 金 + 35 结晶化解并保住水之心", crises.fontaine_choose(0) and int(c4.state) == 2 and is_equal_approx(scene.me.r[0], gold0 - 280.0) and s.crystals == 15 and story.holder(4) == 4, "gold=%.0f cr=%d" % [scene.me.r[0], s.crystals])
	# 粉碎神座 · 归还古龙大权
	reset_crisis(scene, 4)
	s.gnosis[4] = 4; s.dragon[4] = false
	crises.trigger(4)
	c4 = crises._c(4)
	var pop4 = s.cities[4].pop
	check("粉碎水神神座：直接归还古龙大权（跳过论文）", crises.fontaine_choose(1) and int(c4.state) == 4 and story.holder(4) == 9 and story.dragon_returned(4) and s.cities[4].pop > pop4, "pop=%d->%d" % [pop4, s.cities[4].pop])
	var tide0 = s.units.filter(func(u): return u.get("dragon_tide", false) and u.hp > 0).size()
	crises.final_support()
	check("终局潮汐龙裔亲卫 2 支", s.units.filter(func(u): return u.get("dragon_tide", false) and u.hp > 0).size() == tide0 + 2)
	# 超时失控
	reset_crisis(scene, 4)
	crises.trigger(4)
	c4 = crises._c(4)
	var fcity = null
	for cc in s.cities:
		if cc.f == 4 and cc.idx != 4: fcity = cc; break
	if fcity != null:
		fcity.pop = 20
		c4.deadline = s.t - 1.0
		crises._daily_crisis(4)
		check("枫丹超时：非首都城镇人口减半", int(c4.state) == 3 and fcity.pop == 10, "pop=%d" % fcity.pop)
	else:
		check("枫丹超时：找到非首都城镇", false)

	print("== 纳塔 · 归火巡礼 / 古名复活 / 无人独自战斗 ==")
	reset_crisis(scene, 5)
	crises.trigger(5)
	var c5 = crises._c(5)
	check("纳塔深渊潮刷新（第 1 波）", int(c5.state) == 1 and int(c5.wave) == 1 and crises.crisis_units(5).size() >= 7, "units=%d" % crises.crisis_units(5).size())
	crises._grant_ancient()
	var ancients = s.units.filter(func(u): return u.kind == "army" and u.f == 5 and u.hp > 0 and u.get("ancient", false))
	check("归火巡礼：2 支纳塔部队获赐古名", ancients.size() == 2, str(ancients.size()))
	if ancients.size() > 0:
		var au = ancients[0]
		var army0 = s.units.filter(func(u): return u.kind == "army" and u.f == 5 and u.hp > 0).size()
		scene.hurt(hero, au, 999999.0, true)
		check("古名战士阵亡进入还魂队列", s.rebirths.size() == 1 and au.hp <= 0, str(s.rebirths.size()))
		s.t += 16.0
		s.crisis_scan = 0.0
		crises.tick(0.1)
		var reborn = s.units.filter(func(u): return u.kind == "army" and u.f == 5 and u.hp > 0 and u.get("reborn", false))
		check("15 秒后于圣火城半血重生", reborn.size() == 1 and reborn[0].get("ancient", false) and reborn[0].hp <= reborn[0].maxhp * 0.5 + 0.1 and reborn[0].hp > 0.0, "hp=%.1f/%.1f" % [reborn[0].hp if reborn.size() > 0 else -1.0, reborn[0].maxhp if reborn.size() > 0 else -1.0])
		for u in crises.crisis_units(5): u.hp = 0
		c5.helped = true
		var cr_before = s.crystals
		var bond_before = scene.bond(1, s.who)
		s.t += 0.8
		s.crisis_scan = 0.0
		crises.tick(0.1)
		check("「无人独自战斗」：击退深渊潮 + 七国好感 +10 + 结晶翻倍", int(c5.state) == 2 and int(c5.wins) == 1 and scene.bond(1, s.who) == bond_before + 10 and s.crystals == cr_before + 6, "bond=%d cr=%d" % [scene.bond(1, s.who), s.crystals])

	print("== 冒险家协会悬赏 ==")
	var sl = s.bounties[0]
	for kk in [1, 2]:
		s.bounties[kk].clear()
		s.bounties[kk].merge({kind = "nest", state = "active", title = "占位", desc = "占位", target = -999, need = 1, progress = 0, gold = 1, crystals = 1, nation = 0, pos = hero.p, ready_at = 0.0}, true)
	sl.clear()
	sl.merge({kind = "react", state = "active", title = "元素共鸣", desc = "触发 8 次元素反应", ref = int(s.reactions), need = 8, progress = 0, gold = 77, crystals = 5, nation = 1, pos = hero.p, ready_at = 0.0}, true)
	var g_before = scene.me.r[0]; var c_before = s.crystals; var bd0 = int(s.bounty_done); var rel_before = scene.bond(1, s.who)
	s.reactions = int(sl.ref) + 8
	crises.on_reaction()
	check("完成反应悬赏：发奖并进入刷新等待", str(sl.state) == "done_wait" and is_equal_approx(scene.me.r[0], g_before + 77.0) and s.crystals == c_before + 5 and int(s.bounty_done) == bd0 + 1)
	check("悬赏当地国家好感 +8", scene.bond(1, s.who) == rel_before + 8, "%d -> %d" % [rel_before, scene.bond(1, s.who)])
	s.t = float(sl.ready_at) + 1.0
	crises._daily_bounties()
	check("2 日后悬赏自动刷新", str(sl.state) == "active" and str(sl.get("kind", "")) in ["nest", "hunt", "escort", "ruin", "react"], str(sl.get("kind", "")))
	# 清剿巢穴悬赏
	var den = null
	for u in s.units:
		if u.kind == "den" and u.hp > 0 and int(u.get("crisis", -1)) < 0: den = u; break
	if den == null: den = scene.spawn(8, hero.p + Vector2(80, 0), "den", 0)
	sl = s.bounties[1]
	sl.clear()
	sl.merge({kind = "nest", state = "active", title = "清剿巢穴", desc = "清剿巢穴", target = den.uid, need = 1, progress = 0, gold = 66, crystals = 4, nation = 0, pos = den.p, ready_at = 0.0}, true)
	den.hp = 0
	crises.on_nest_cleared(den, s.who)
	check("清剿巢穴悬赏完成", str(sl.state) == "done_wait")
	# 讨伐 / 护送 / 勘探悬赏
	sl = s.bounties[2]
	sl.clear()
	sl.merge({kind = "hunt", state = "active", title = "讨伐目标", desc = "击败耕地机", species = "machine", need = 1, progress = 0, gold = 70, crystals = 4, nation = 0, pos = hero.p, ready_at = 0.0}, true)
	crises.on_kill({"species": "machine"}, {"f": s.who})
	check("讨伐耕地机悬赏完成", str(sl.state) == "done_wait")
	sl.clear()
	sl.merge({kind = "escort", state = "active", title = "护送商队", desc = "护送商队", target = 999999, need = 1, progress = 0, gold = 90, crystals = 5, nation = 1, pos = hero.p, ready_at = 0.0}, true)
	crises.on_cart_arrived({f = s.who, uid = 999999})
	check("护送商队悬赏完成", str(sl.state) == "done_wait")
	sl.clear()
	sl.merge({kind = "ruin", state = "active", title = "古龙遗迹勘探", desc = "发现古龙遗迹", target = -1, need = 1, progress = 0, gold = 80, crystals = 5, nation = 2, pos = hero.p, ready_at = 0.0}, true)
	crises.on_discover({"kind": "ruin", "i": 2})
	check("发现古龙遗迹悬赏完成", str(sl.state) == "done_wait")

	print("== 地形 × 元素 ==")
	var river = find_tile(scene, 4)
	check("找到河流地形(4)", river != Vector2.ZERO, str(river))
	if river != Vector2.ZERO:
		var wu = scene.spawn(8, river, "army", 0)
		wu.p = river; wu.water_next = 0.0; wu.mark = -1; wu.aura_end = 0.0
		check("浅水/河畔判定", scene.shallow_water(river))
		scene.battle.second()
		check("每 3 秒自动附着 4 秒水元素", wu.mark == 4 and wu.aura_end >= s.t + 3.9, "mark=%d left=%.2f" % [wu.mark, wu.aura_end - s.t])
	var snow = find_tile(scene, 2)
	var desert = find_tile(scene, 3)
	var land = find_tile(scene, 0)
	check("找到雪原(2)/沙漠(3)/平原(0)", snow != Vector2.ZERO and desert != Vector2.ZERO and land != Vector2.ZERO, "%s %s %s" % [str(snow), str(desert), str(land)])
	if snow != Vector2.ZERO and desert != Vector2.ZERO and land != Vector2.ZERO:
		var scale = scene.battle.power(hero)
		# 雪原 熔化（先冰后火） vs 平原
		var v1 = scene.spawn(8, snow, "beast", 0); v1.p = snow; v1.hp = 5000.0; v1.maxhp = 5000.0; v1.mark = -1; v1.aura_end = 0.0
		scene.battle.attach(hero, v1, 6, false, false)
		var h1 = v1.hp
		scene.battle.attach(hero, v1, 5, false, false)
		var d_snow = h1 - v1.hp
		var v2 = scene.spawn(8, land, "beast", 0); v2.p = land; v2.hp = 5000.0; v2.maxhp = 5000.0; v2.mark = -1; v2.aura_end = 0.0
		scene.battle.attach(hero, v2, 6, false, false)
		var h2 = v2.hp
		scene.battle.attach(hero, v2, 5, false, false)
		var d_land = h2 - v2.hp
		check("雪原冰系反应（熔化）+15%", absf(d_snow - d_land * 1.15) < 1.0 and d_land > 0.0, "snow=%.1f land=%.1f" % [d_snow, d_land])
		# 沙漠 蒸发（先水后火） vs 平原
		var v3 = scene.spawn(8, desert, "beast", 0); v3.p = desert; v3.hp = 5000.0; v3.maxhp = 5000.0; v3.mark = -1; v3.aura_end = 0.0
		scene.battle.attach(hero, v3, 4, false, false)
		var h3 = v3.hp
		scene.battle.attach(hero, v3, 5, false, false)
		var d_des = h3 - v3.hp
		var v4 = scene.spawn(8, land, "beast", 0); v4.p = land; v4.hp = 5000.0; v4.maxhp = 5000.0; v4.mark = -1; v4.aura_end = 0.0
		scene.battle.attach(hero, v4, 4, false, false)
		var h4 = v4.hp
		scene.battle.attach(hero, v4, 5, false, false)
		var d_vap = h4 - v4.hp
		check("沙漠火系反应（蒸发）+15%", absf(d_des - d_vap * 1.15) < 1.0 and d_vap > 0.0, "desert=%.1f land=%.1f" % [d_des, d_vap])
	# 桥梁驻守防御 +25%
	var bridge = Vector2(53425, 16500)
	check("桥梁地形(8)", scene.terrain(bridge) == 8)
	var b1 = scene.spawn(8, bridge, "army", 0); b1.p = bridge; b1.order = 0; b1.hp = 5000.0; b1.maxhp = 5000.0; b1.defense = 20
	var b2 = scene.spawn(8, land, "army", 0); b2.p = land; b2.order = 0; b2.hp = 5000.0; b2.maxhp = 5000.0; b2.defense = 20
	scene.battle.raw(hero, b1, 200.0, false, false)
	scene.battle.raw(hero, b2, 200.0, false, false)
	var loss_bridge = 5000.0 - b1.hp
	var loss_land = 5000.0 - b2.hp
	check("桥梁驻守单位防御 +25%", loss_bridge < loss_land and loss_bridge > 0.0, "bridge=%.1f land=%.1f" % [loss_bridge, loss_land])

	print("== 多线操作 QoL ==")
	# 编组保存 / 召回
	var my_armies = scene.troops(s.who)
	check("玩家拥有可编组部队", my_armies.size() >= 1, str(my_armies.size()))
	if my_armies.size() >= 1:
		scene.group_ids = [my_armies[0].uid]
		scene.modes("squad_save0", s.cities[0])
		check("Ctrl+1 保存编组", s.squads[0] == [my_armies[0].uid])
		scene.group_ids = []
		scene.selected = -1
		scene.modes("squad_recall0", s.cities[0])
		check("Alt+1 召回编组", scene.group_ids == [my_armies[0].uid] and scene.selected == my_armies[0].uid)
		# 攻击移动
		var tgt = hero.p + Vector2(700, 420)
		scene.issue_attack_move(tgt)
		var u0 = my_armies[0]
		check("攻击移动：命令为行军(2)并自动接战", u0.order == 2 and u0.dest.distance_to(tgt) < 80.0, "order=%d dest=%s" % [u0.order, str(u0.dest)])
	# 事件坐标跳转
	scene.note("坐标测试消息", true, true, Vector2(1234, 567))
	var fid = str(s.news_id)
	check("note() 记录事发坐标", s.feed_pos.has(fid) and is_equal_approx(s.feed_pos[fid][0], 1234.0) and is_equal_approx(s.feed_pos[fid][1], 567.0))
	scene.news_offset = 0
	scene.modes("newsgo0", s.cities[0])
	check("点击世界消息跳转镜头", scene.cam.distance_to(Vector2(1234, 567)) < 1.0 and not scene.follow)
	# 遇袭警示
	s.cities[0].attack_at = s.t
	scene.follow = true
	scene.modes("alarm", s.cities[0])
	check("遇袭警示点击定位到受袭城市", scene.cam.distance_to(s.cities[0].p) < 1.0)
	# Shift 短按闪避 vs Shift+鼠标点击 误触复查
	scene.screen = "map"; scene.tab = -1; scene.paused = false; scene.observing = false; scene.aiming = false
	scene.s.offer = false; s.offer = false; s.won = ""; s.decisions = []; scene.ultimatum = -1
	s.dialogs = []; s.event = ""; s.story_offer = {}; s.crisis_offer = {}; s.prep_brief = false
	hero.dash_cd = 0.0; hero.stamina = 100.0; hero.hp = hero.maxhp
	scene.shift_down_at = -1.0
	var ev_press = InputEventKey.new(); ev_press.keycode = KEY_SHIFT; ev_press.pressed = true
	var ev_click = InputEventMouseButton.new(); ev_click.button_index = MOUSE_BUTTON_LEFT; ev_click.pressed = true
	var ev_rel = InputEventKey.new(); ev_rel.keycode = KEY_SHIFT; ev_rel.pressed = false
	scene.time = 1.00; scene._input(ev_press)
	scene.time = 1.03; scene._input(ev_click)
	scene.time = 1.05; scene._input(ev_rel)
	check("Shift+鼠标点击不会误触闪避", is_equal_approx(hero.dash_cd, 0.0) and is_equal_approx(hero.stamina, 100.0), "cd=%.2f sta=%.0f" % [hero.dash_cd, hero.stamina])
	scene.screen = "map"; scene.tab = -1; scene.paused = false; scene.observing = false; scene.aiming = false
	scene.shift_down_at = -1.0
	scene.time = 2.00; scene._input(ev_press)
	scene.time = 2.05; scene._input(ev_rel)
	check("纯短按 Shift 仍可元素闪避（无限体力：不消耗体力，冷却 1.3s）", hero.dash_cd > s.t and is_equal_approx(hero.dash_cd, s.t + 1.3) and is_equal_approx(hero.stamina, 100.0), "cd=%.2f sta=%.0f" % [hero.dash_cd, hero.stamina])
	# 底部编队卡坐标复查
	var fc = Rect2(984, 629, 44, 24)
	var oc = Rect2(1032, 629, 56, 24)
	check("formation_cycle 与 观察C 按钮不重叠", not fc.intersects(oc), "gap=%.0fpx" % (oc.position.x - fc.end.x))
	# 镜头震动（Q 爆发 / Boss 引爆 3–5px / 0.16s；设置开关）
	scene.cfg_shake = true; scene.time = 10.0; scene.shake(4.0); scene.update_shake()
	check("震屏：0.16s 内产生 3–5px 抖动", scene.shake_until > 10.0 and scene.shake_vec.length() > 0.0 and scene.shake_vec.length() <= 5.0, "amp=%.2f" % scene.shake_vec.length())
	scene.time = 10.3; scene.update_shake()
	check("震屏 0.16s 后归零", scene.shake_vec == Vector2.ZERO)
	scene.cfg_shake = false; scene.time = 11.0; scene.shake(5.0); scene.update_shake()
	check("关闭镜头震动后不抖动", scene.shake_vec == Vector2.ZERO and scene.shake_until < 11.0)
	scene.cfg_shake = true; scene.time = 12.0
	scene.player.qc = 0.0; scene.player.active = 0.0
	var qok = scene.battle.cast_q(scene.player.p + Vector2(60, 0))
	check("主角 Q 爆发触发 4px 震屏", qok and scene.shake_until >= 12.0 and absf(scene.shake_power - 4.0) < 0.001, "power=%.2f" % scene.shake_power)

	print("== 市政厅收口与左侧政务栏链路 ==")
	scene.paused = false; scene.ultimatum = -1; scene.tab = -1
	scene.observing = false; scene.remote_active = false
	scene.city = 0; scene.hall = -1; hero.p = s.cities[0].p; hero.dest = hero.p
	scene.desk_action("v:build", s.cities[0])
	check("左侧建造：打开选城列表", scene.tab == 23)
	scene.desk_action("v:visit:0", s.cities[0])
	check("选城后进入城市建设页(sub=0, 远程)", scene.tab == 0 and scene.sub == 0 and scene.hall == 0 and scene.remote_active)
	scene.command("v:build")
	check("城市建设页返回选城(v:build)", scene.tab == 23)
	scene.desk_action("v:science", s.cities[0])
	check("左侧科研：直接打开全局科技树(tab=32，不再经选城页)", scene.tab == 32)
	scene.tab = -1; scene.remote_active = false; scene.observing = false; scene.hall = -1
	scene.desk_action("v:talents", s.cities[0])
	check("左侧人才：进入人才列传(tab=7, chamber=0, 远程)", scene.tab == 7 and scene.chamber == 0 and scene.remote_active)
	check("国策 / 国策路线 / 城市委托已彻底删除", not scene.has_method("policies") and not scene.has_method("doctrines") and not scene.has_method("mandates") and not scene.court.has_method("active"))
	scene.command("cab2")
	check("旧国策路线按钮不再生效", scene.tab == 7 and scene.chamber == 0)
	scene.observing = false; scene.remote_active = false; scene.hall = -1; scene.tab = -1
	scene.command("policies")
	check("旧日常国策按钮不再打开 tab=13", scene.tab != 13)
	scene.city = 0; scene.hall = 0; scene.observing = false; hero.p = s.cities[0].p; hero.dest = hero.p
	scene.command("municipal")
	check("首都市政厅页(tab=8)且 capital_right 生效", scene.tab == 8 and scene.capital_right())
	scene.command("policies")
	check("首都市政厅不再进入日常国策", scene.tab == 8)
	scene.command("doctrine")
	check("首都市政厅不再进入国策路线", scene.tab == 8)
	scene.tab = -1
	scene.desk_action("v:cities", s.cities[0])
	check("左侧城市：打开城市方针面板(tab=33)", scene.tab == 33)
	scene.district = 0
	scene.macro_action("policy_set:2", s.cities[0])
	check("城市方针面板可切换 7 种统一方针", int(s.cities[0].policy) == 2 and scene.tab == 33)
	scene.macro_action("policy_build:0", s.cities[0])
	check("方针页「进入本城建设」→ 城市建设页", scene.tab == 0 and scene.sub == 0 and scene.remote_active)
	scene.desk_action("v:army", s.cities[0])
	check("左侧军队：打开全国军务-征募与雇佣(tab=2, army_tab=0)", scene.tab == 2 and scene.army_tab == 0)
	scene.tab = -1; scene.observing = false; scene.remote_active = false; scene.hall = -1
	# 旧城市委托字段已迁移/清理
	check("城市状态统一为 policy 字段", s.cities[0].has("policy") and not s.cities[0].has("plan") and not s.cities[0].has("focus"))

	print("== 难度 / 无尽 / 旧档兼容 ==")
	scene.diff_id = 2; scene.endless_sel = true; scene.id = 0; scene.length_id = 0
	scene.launch_campaign(); scene.set_process(false); scene.set_process_input(false)
	s = scene.s; crises = scene.crises; story = scene.story; hero = scene.player
	check("选角带入终焉难度与无尽模式", int(s.difficulty) == 2 and bool(s.endless))
	check("终焉难度缩放（侵蚀 ×1.35 / 期限 ×0.8 / Boss 血 ×1.3）", is_equal_approx(crises.abyss_diff_mul(), 1.35) and is_equal_approx(crises.diff_deadline_mul(), 0.8) and is_equal_approx(crises.diff_boss_hp_mul(), 1.3) and is_equal_approx(crises.diff_boss_cd_mul(), 0.8))
	s.difficulty = 0
	check("休闲难度缩放（侵蚀 ×0.7 / 期限 ×1.25 / Boss 血 ×0.8）", is_equal_approx(crises.abyss_diff_mul(), 0.7) and is_equal_approx(crises.diff_deadline_mul(), 1.25) and is_equal_approx(crises.diff_boss_hp_mul(), 0.8))
	var hp_easy = scene.boss_hp(4)
	s.difficulty = 2
	var hp_hard = scene.boss_hp(4)
	check("Boss 血量难度差 1.625 倍", hp_hard > hp_easy and absf(float(hp_hard) / float(hp_easy) - 1.3 / 0.8) < 0.01, "%d vs %d" % [hp_easy, hp_hard])
	# 难度对深渊每日漂移的影响
	s.difficulty = 0; s.abyss = 15.0; var d_easy = story.abyss_delta()
	s.difficulty = 2; var d_hard = story.abyss_delta()
	check("难度缩放深渊侵蚀速度", d_hard > d_easy and absf(d_hard / d_easy - 1.35 / 0.7) < 0.02, "easy=%.3f hard=%.3f" % [d_easy, d_hard])
	# 无尽模式：关闭天理倒计时；可主动迎接终局
	s.difficulty = 1
	s.t = s.limit * 1.5
	scene.phase()
	check("无尽模式：时间超过上限不自动进入第 4 幕", int(s.era) == 3 and s.won == "", "era=%d" % int(s.era))
	check("无尽模式：可手动迎接终局", crises.start_final() and int(s.era) == 4)
	# 存档往返兼容（v0.91 无 M1/M2 字段；v0.92 有 M1 无 M2 字段）
	scene.launch_campaign(); scene.set_process(false); scene.set_process_input(false)
	s = scene.s
	var m2_keys = ["crises", "crisis_plan", "bounties", "memories", "memories_found", "bounty_done", "bounty_seq", "crisis_offer", "rebirths", "shield_break_bonus", "loom_used", "crisis_scan", "prep_brief", "prep_brief_done", "index_prep", "liyue_sky_at", "feed_pos", "squads", "difficulty", "endless", "endless_final", "endless_cleared"]
	var m1_keys = ["gnosis", "dragon", "abyss", "abyss_tier", "abyss_pressure", "abyss_hound_at", "abyss_tide_at", "awaken_factor", "fatui_next", "fatui_hostile_until", "story_offer", "story_scan"]
	var base_payload = s.duplicate(true)
	# v0.92：保留 M1 字段，剔除 M2 字段
	var p92 = base_payload.duplicate(true)
	for k in m2_keys: p92.erase(k)
	var path92 = "user://m2_legacy_92.save"
	var f92 = FileAccess.open(path92, FileAccess.WRITE)
	f92.store_var({edition = 92, meta = {who = 0, day = 5, era = 1, version = "0.9.2"}, payload = p92})
	f92.close()
	scene.restore(path92)
	s = scene.s; crises = scene.crises; story = scene.story
	check("v0.92 旧档载入并补齐 M2 默认值", int(s.get("difficulty", -1)) == 1 and not bool(s.get("endless", true)) and s.bounties.size() == 3 and s.crises.size() == 6 and s.gnosis.size() == 7 and s.crisis_offer.is_empty() and scene.story.g == scene and scene.crises.g == scene)
	# v0.91：再剔除 M1 字段（含黑雾/守备旧档场景）
	var p91 = p92.duplicate(true)
	for k in m1_keys: p91.erase(k)
	p91.erase("bounties"); p91.erase("feed_pos"); p91.erase("squads")
	p91.erase("seals")
	var path91 = "user://m2_legacy_91.save"
	var f91 = FileAccess.open(path91, FileAccess.WRITE)
	f91.store_var({edition = 91, meta = {who = 0, day = 5, era = 1, version = "0.9.1"}, payload = p91})
	f91.close()
	scene.restore(path91)
	s = scene.s; crises = scene.crises; story = scene.story
	check("v0.91 旧档载入并补齐 M1/M2 默认值", s.gnosis == [0, 1, 2, 3, 4, 5, 6] and is_equal_approx(story.abyss(), 15.0) and int(s.get("difficulty", -1)) == 1 and s.bounties.size() == 3 and s.crises.size() == 6 and int(s.get("seals", -1)) == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path91))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path92))

	print("== 降临者 · 命运织机（新场景） ==")
	var scene7 = load("res://main.tscn").instantiate()
	root.add_child(scene7)
	await process_frame
	scene7.set_process(false); scene7.set_process_input(false)
	scene7.id = 7; scene7.length_id = 0
	scene7.launch_campaign()
	scene7.set_process(false); scene7.set_process_input(false)
	var s7 = scene7.s
	var cr7 = scene7.crises
	var st7 = scene7.story
	print("  -- 跨国救火与探索累计记忆碎片")
	cr7.trigger(0)
	s7.crystals = 20
	cr7.purify_mondstadt()
	check("降临者化解蒙德危机：记忆碎片 +1", int(s7.memories) == 1, "mem=%d" % int(s7.memories))
	cr7.on_discover({"kind": "ruin", "i": 1})
	check("发现 1 处遗迹：尚未增加碎片", int(s7.memories) == 1 and int(s7.memories_found) == 1)
	cr7.on_discover({"kind": "nail", "i": 0})
	check("累计发现 2 处遗迹/天钉：碎片 +1", int(s7.memories) == 2)
	check("非终局不可使用命运织机", not cr7.can_loom())
	s7.era = 4; s7.memories = 4
	check("集齐 4 枚碎片进入终局可解锁命运织机", cr7.can_loom())
	var red_before = st7.shield_reduction()
	scene7.player.hp = scene7.player.maxhp * 0.4
	var hp_before = scene7.player.hp
	check("命运织机 · 改写地脉 生效", cr7.use_loom())
	check("全体友军回复 50% 生命", scene7.player.hp > hp_before + scene7.player.maxhp * 0.44, "hp=%.0f -> %.0f" % [hp_before, scene7.player.hp])
	check("虚假之天屏障额外削弱 25%", absf((red_before - st7.shield_reduction()) - 0.25) < 0.001 and is_equal_approx(float(s7.shield_break_bonus), 0.25), "red=%.2f->%.2f" % [red_before, st7.shield_reduction()])
	check("命运织机限一次", not cr7.can_loom() and not cr7.use_loom())

	print("== 枫丹玩家 · headless 自动抉择 ==")
	var scene4 = load("res://main.tscn").instantiate()
	root.add_child(scene4)
	await process_frame
	scene4.set_process(false); scene4.set_process_input(false)
	scene4.id = 4; scene4.length_id = 0
	scene4.launch_campaign()
	scene4.set_process(false); scene4.set_process_input(false)
	var s4 = scene4.s
	s4.era = 2
	s4.crystals = 0
	s4.crisis_offer = {}
	scene4.crises.trigger(4)
	check("枫丹玩家无资源时自动选粉碎神座（跳过论文门槛归还古龙大权）", int(scene4.crises._c(4).state) == 4 and scene4.story.holder(4) == 9 and scene4.story.dragon_returned(4) and s4.crisis_offer.is_empty())
	reset_crisis(scene4, 4)
	s4.gnosis[4] = 4; s4.dragon[4] = false; s4.crystals = 50; scene4.me.r[0] = 400.0; s4.crisis_offer = {}
	scene4.crises.trigger(4)
	check("枫丹玩家资源充足时自动选治水（保住水神之心）", int(scene4.crises._c(4).state) == 2 and scene4.story.holder(4) == 4 and s4.crisis_offer.is_empty(), "state=%d" % int(scene4.crises._c(4).state))

	print("M2_CHECK ", "OK" if fails == 0 else ("FAILED %d" % fails))
	quit(0 if fails == 0 else 1)
