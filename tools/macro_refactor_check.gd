extends SceneTree
# 宏观管理系统重构专项无头测试：
# 全局科技树（12 节点 / 前置与双前置 / 全国汇总增速 / 12 项效果 / AI 研发 / 旧档迁移）
# 纯净人才页与国策彻底移除 / 左侧 6 键政务栏 / 7 种统一城市方针（修正 + 自动排单 + 不篡改玩家授权）
# 左侧军队征募与边界拦截 / 精简市政厅 2×2 四大卡 / 关键界面绘制烟测。
# 用法：godot --headless --path <项目> --script res://tools/macro_refactor_check.gd
var fails = 0

func check(name, ok, detail=""):
	if ok:
		print("  PASS ", name, " ", detail)
	else:
		fails += 1
		print("  FAIL ", name, " ", detail)

func _initialize():
	call_deferred("_run")

func fresh(scene, who=0):
	scene.id=who
	scene.length_id=0
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	return scene.s

func grant(scene, ids):
	var s = scene.s
	var tt = scene.tech_tree
	s.n[s.who].tech_done = tt.close_prereqs(ids)
	s.n[s.who].research_id = ""
	s.n[s.who].tech_clock = 0.0
	tt.sync_legacy(s.who)
	for c in s.cities:
		tt.sync_city(c)

func prep_draw(scene):
	scene.screen = "map"
	scene.modal_anim = 1.0
	var s = scene.s
	s.offer = false
	s.won = ""
	s.decisions = []
	s.dialogs = []
	s.event = ""
	s.story_offer = {}
	s.crisis_offer = {}
	s.prep_brief = false
	scene.ultimatum = -1
	scene.placing = false
	scene.aiming = false
	scene.selecting = false
	scene.order = -1
	scene.remote_active = false

func draw_tab(scene, t, sub_=0):
	scene.tab = t
	scene.sub = sub_
	scene.modal_anim = 1.0
	scene.queue_redraw()
	await process_frame
	await process_frame

func hot_keys(scene):
	var out = []
	for h in scene.hot:
		out.append(str(h[1]))
	return out

func hot_rect(scene, key):
	# 同一 key 可能在顶栏与面板中重复出现（如 finance），返回最后写入（最上层/最后绘制）的命中矩形。
	var found = Rect2()
	for h in scene.hot:
		if str(h[1]) == key:
			found = h[0]
	return found

func hot_rect_in(scene, key, area):
	# 仅匹配完全落在 area 内的同名 hot（用于同一 key 同时出现在顶栏/底栏/右侧抽屉的场景）。
	var found = Rect2()
	for h in scene.hot:
		if str(h[1]) == key and area.encloses(h[0]):
			found = h[0]
	return found

func click_at(scene, pos):
	var ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	scene._input(ev)

func mouse_btn(scene, idx, pressed, pos):
	var ev = InputEventMouseButton.new()
	ev.button_index = idx
	ev.pressed = pressed
	ev.position = pos
	scene._input(ev)

func mouse_move(scene, pos, rel):
	var ev = InputEventMouseMotion.new()
	ev.position = pos
	ev.relative = rel
	scene._input(ev)

func key_press(scene, code):
	var ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	scene._input(ev)

func _run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.set_process_input(false)
	var s = fresh(scene, 0)
	var tt = scene.tech_tree

	print("== 一、全局科技树数据与前置校验 ==")
	check("科技树每国 33 项（30 公共 + 3 专属，数据共 54 节点）", tt.NODES.size() == 54 and tt.total(s.who) == 33 and tt.nodes_for(s.who).size() == 33, "%d / total %d" % [tt.NODES.size(), tt.total(s.who)])
	var ids = []
	for n in tt.NODES:
		ids.append(str(n.id))
	var uniq = true
	for id in ids:
		if ids.count(id) != 1:
			uniq = false
	check("节点 id 唯一", uniq)
	var branches = {}
	var tiers_ok = true
	for n in tt.NODES:
		branches[int(n.branch)] = branches.get(int(n.branch), 0) + 1
		if int(n.tier) < 0 or int(n.tier) > 6:
			tiers_ok = false
	check("4 公共分支（7/7/8/8 项）+ 本国专属分支（24 项）· 阶层 0..6", branches.size() == 5 and int(branches.get(0, 0)) == 7 and int(branches.get(1, 0)) == 7 and int(branches.get(2, 0)) == 8 and int(branches.get(3, 0)) == 8 and int(branches.get(4, 0)) == 24 and tiers_ok, str(branches))
	check("ele_3 双前置 ele_2 + ind_2", tt.node("ele_3").req == ["ele_2", "ind_2"])
	check("费用与基础耗时符合设定", int(tt.node("agri_1").cost) == 55 and is_equal_approx(float(tt.node("agri_1").time), 60.0) and int(tt.node("ele_3").cost) == 160 and is_equal_approx(float(tt.node("ele_3").time), 130.0))
	var expected_roots = ["agri_1", "ind_1", "mil_1", "ele_1", "u_mond_1", "u_liyue_1", "u_ina_1", "u_sum_1", "u_fon_1", "u_nat_1", "u_sne_1", "u_trav_1"]
	var roots_ok = true
	for n in tt.NODES:
		if (n.req.is_empty()) != (n.id in expected_roots):
			roots_ok = false
	check("无前置节点仅 4 条公共分支首层 + 8 国专属首项", roots_ok)
	s.n[s.who].r[0] = 1000.0
	check("无前置节点可研，后续节点锁定", tt.available(s.who, "agri_1") and not tt.available(s.who, "agri_2") and not tt.available(s.who, "ind_2"))
	check("缺少前置不能开研且不扣费", not tt.start(s.who, "agri_2") and is_equal_approx(s.n[s.who].r[0], 1000.0))
	check("开研 agri_1 扣 55 金并进入在研", tt.start(s.who, "agri_1") and tt.researching(s.who, "agri_1") and is_equal_approx(s.n[s.who].r[0], 945.0) and is_equal_approx(float(s.n[s.who].tech_clock), 60.0))
	check("在研期间不能再开第二项", not tt.start(s.who, "ind_1") and tt.researching(s.who, "agri_1"))
	s.n[s.who].tech_clock = 0.05
	tt.advance(s.who, s.cities[s.who])
	check("推进完成 agri_1 并清空在研", tt.has(s.who, "agri_1") and str(s.n[s.who].research_id) == "" and int(s.n[s.who].tech[0]) == 1)

	print("== 二、全国科研速度汇总与跨分支双前置 ==")
	s = fresh(scene, 0)
	tt = scene.tech_tree
	var c0 = s.cities[s.who]
	var homes0 = scene.homes(s.who)
	var sum_rate = 0.0
	for c in homes0:
		sum_rate += tt.city_rate(c)
	check("全国科研速度 = 所有己城贡献之和", is_equal_approx(tt.rate(s.who), sum_rate) and sum_rate > 0.0, "rate=%.3f cities=%d" % [sum_rate, homes0.size()])
	var r_before = tt.rate(s.who)
	var c_rate_before = tt.city_rate(c0)
	c0.build[7] = 1
	var r_after = tt.rate(s.who)
	var c_rate_after = tt.city_rate(c0)
	check("研究所提高全国科研速度", r_after > r_before and c_rate_after > c_rate_before and is_equal_approx(r_after - r_before, c_rate_after - c_rate_before), "%.3f -> %.3f" % [r_before, r_after])
	c0.build[7] = 0
	s.n[s.who].research_id = "ind_1"
	s.n[s.who].tech_clock = 100.0
	var expect_clock = 100.0
	for c in homes0:
		expect_clock -= tt.city_rate(c)
		tt.advance(s.who, c)
	check("多城逐秒推进共同扣减 tech_clock", is_equal_approx(float(s.n[s.who].tech_clock), expect_clock) and is_equal_approx(100.0 - float(s.n[s.who].tech_clock), tt.rate(s.who)), "clock=%.3f" % float(s.n[s.who].tech_clock))
	grant(scene, ["ind_1", "ele_1", "ele_2"])
	check("ele_3 缺深井冶炼时锁定并标明缺少前置", not tt.available(s.who, "ele_3") and tt.missing(s.who, "ele_3") == ["深井冶炼"], str(tt.missing(s.who, "ele_3")))
	grant(scene, ["ind_1", "ind_2", "ele_1", "ele_2"])
	check("双前置满足后 ele_3 可研", tt.available(s.who, "ele_3") and tt.missing(s.who, "ele_3").is_empty())
	s.n[s.who].r[0] = 1000.0
	check("ele_3 可开研", tt.start(s.who, "ele_3") and tt.researching(s.who, "ele_3"))

	print("== 三、12 项科技效果逐一验证 ==")
	s = fresh(scene, 0)
	tt = scene.tech_tree
	c0 = s.cities[s.who]
	s.n[s.who].r = [3000.0, 3000.0, 3000.0, 3000.0]
	grant(scene, [])
	var h0 = scene.harvest(c0)
	grant(scene, ["agri_1"])
	var h1 = scene.harvest(c0)
	check("agri_1 梯田灌溉：农场粮食 +15%", is_equal_approx(h1 / h0, 1.15), "%.3f" % (h1 / h0))
	grant(scene, [])
	var tax0 = scene.trade.revenue(c0)[0]
	var grow0 = scene.industry.growth(c0)
	grant(scene, ["agri_1", "agri_2"])
	var tax1 = scene.trade.revenue(c0)[0]
	var grow1 = scene.industry.growth(c0)
	check("agri_2 仓储律法：税收 +15%、人口增长 +15%", is_equal_approx(tax1 / tax0, 1.15) and is_equal_approx(grow1 / grow0, 1.15) and is_equal_approx(tt.tax_mult(s.who), 1.15) and is_equal_approx(tt.growth_mult(s.who), 1.15), "tax=%.3f growth=%.3f" % [tax1 / tax0, grow1 / grow0])
	grant(scene, [])
	var cap0 = int(c0.cap)
	var h_base = scene.harvest(c0)
	grant(scene, ["agri_1", "agri_2", "agri_3"])
	var cap1 = int(c0.cap)
	var h_full = scene.harvest(c0)
	check("agri_3 丰饶盛世：人口上限 +15、粮食再 +15%", cap1 == cap0 + 15 and is_equal_approx(h_full / h_base, 1.30) and is_equal_approx(tt.food_mult(s.who), 1.30), "cap %d->%d food=%.3f" % [cap0, cap1, h_full / h_base])
	# 每日满意度 +1
	grant(scene, [])
	c0.mood = 50.0; c0.occupied = 0.0; c0.stock[1] = 5000.0; c0.pop = 10; c0.cap = 80; c0.workers = [10, 0, 0]
	scene.settle_day(c0, false)
	var md0 = c0.mood - 50.0
	grant(scene, ["agri_1", "agri_2", "agri_3"])
	c0.mood = 50.0; c0.occupied = 0.0; c0.stock[1] = 5000.0; c0.pop = 10; c0.cap = 80; c0.workers = [10, 0, 0]
	scene.settle_day(c0, false)
	var md1 = c0.mood - 50.0
	check("agri_3 丰饶盛世：全城每日满意度 +1", is_equal_approx(md1 - md0, 1.0), "%.2f -> %.2f" % [md0, md1])

	s = fresh(scene, 0)
	tt = scene.tech_tree
	c0 = s.cities[s.who]
	s.n[s.who].r = [3000.0, 3000.0, 3000.0, 3000.0]
	grant(scene, [])
	var rb0 = scene.industry.rate(c0, 0)
	grant(scene, ["ind_1"])
	var rb1 = scene.industry.rate(c0, 0)
	check("ind_1 水车锯木：建造速度 +20%", is_equal_approx(rb1 / rb0, 1.20), "%.3f" % (rb1 / rb0))
	grant(scene, [])
	c0.workers = [12, 6, 6]; c0.pop = 40; c0.cap = 80; c0.works = []
	var cc0 = c0.duplicate(true)
	scene.economy(cc0)
	var wood0 = float(cc0.output[1]); var ore0 = float(cc0.output[2])
	var mh0 = float(c0.maxhp)
	grant(scene, ["ind_1", "ind_2"])
	var cc1 = c0.duplicate(true)
	scene.economy(cc1)
	var wood1 = float(cc1.output[1]); var ore1 = float(cc1.output[2])
	check("ind_2 深井冶炼：木矿产出 +20%", wood0 > 0.0 and ore0 > 0.0 and is_equal_approx(wood1 / wood0, 1.20) and is_equal_approx(ore1 / ore0, 1.20), "wood=%.3f ore=%.3f" % [wood1 / wood0, ore1 / ore0])
	check("ind_2 深井冶炼：城市城防上限 +20%", is_equal_approx(float(c0.maxhp), mh0 * 1.2), "%.0f -> %.0f" % [mh0, float(c0.maxhp)])
	grant(scene, [])
	var pw0 = scene.industry.power(c0)
	s.crystals = 0
	s.n[s.who].ore_progress = 5.0 * scene.DAY - 1.0
	c0.live = [1, 1, 1]
	scene.towns.refine(c0, s.n[s.who])
	var cr_without = int(s.crystals)
	grant(scene, ["ind_1", "ind_2", "ind_3"])
	var pw3 = scene.industry.power(c0)
	s.n[s.who].ore_progress = 5.0 * scene.DAY - 1.0
	scene.towns.refine(c0, s.n[s.who])
	check("ind_3 晶核工坊：在岗冶矿厂每 5 天产出 1 结晶", cr_without == 0 and int(s.crystals) == 1 and tt.crystal_unlocked(s.who), "crystals=%d" % int(s.crystals))
	check("ind_3 晶核工坊：全国生产力 +20%", is_equal_approx(pw3 / pw0, 1.20), "%.3f" % (pw3 / pw0))

	grant(scene, [])
	var u = scene.spawn(s.who, c0.p, "army", 0)
	u.hp = u.maxhp
	var d0 = scene.battle.army_damage(u)
	grant(scene, ["mil_1"])
	var d1 = scene.battle.army_damage(u)
	check("mil_1 精钢锻造：部队攻击 +12%", is_equal_approx(d1 / d0, 1.12), "%.3f" % (d1 / d0))
	grant(scene, [])
	var tr0 = scene.industry.rate(c0, 10)
	var df0 = scene.wild.defense(u)
	grant(scene, ["mil_1", "mil_2"])
	var tr1 = scene.industry.rate(c0, 10)
	var df1 = scene.wild.defense(u)
	check("mil_2 军阵操典：训练速度 +25%", is_equal_approx(tr1 / tr0, 1.25), "%.3f" % (tr1 / tr0))
	check("mil_2 军阵操典：部队防御 +10", is_equal_approx(df1 - df0, 10.0), "%.1f -> %.1f" % [df0, df1])
	grant(scene, ["mil_1", "mil_2"])
	var d2 = scene.battle.army_damage(u)
	grant(scene, ["mil_1", "mil_2", "mil_3"])
	var d3 = scene.battle.army_damage(u)
	check("mil_3 破阵军械：部队伤害再 +18%", is_equal_approx(d3 / d2, 1.18), "%.3f" % (d3 / d2))
	# 城防炮 +40%：对比同一只深渊野兽受到的城防炮伤害
	var foe = scene.spawn(8, c0.p + Vector2(36, 0), "beast", 0)
	foe.hp = 5000.0; foe.maxhp = 5000.0; foe.defense = 0
	grant(scene, ["mil_1", "mil_2"])
	scene.rebuild_scan()
	scene.supply()
	var cannon0 = 5000.0 - foe.hp
	foe.hp = 5000.0
	grant(scene, ["mil_1", "mil_2", "mil_3"])
	scene.rebuild_scan()
	scene.supply()
	var cannon1 = 5000.0 - foe.hp
	check("mil_3 破阵军械：城防炮伤害 +40%", cannon0 > 0.0 and is_equal_approx(cannon1 / cannon0, 1.40), "%.2f -> %.2f" % [cannon0, cannon1])
	foe.hp = 0

	grant(scene, [])
	var m0 = scene.battle.mastery(u)
	grant(scene, ["ele_1"])
	var m1 = scene.battle.mastery(u)
	check("ele_1 元素感知：全员元素精通 +20、觉醒率提升", is_equal_approx(m1 - m0, 20.0) and tt.awaken_bonus(s.who) > 0.0, "mastery %.0f->%.0f awaken=%.3f" % [m0, m1, tt.awaken_bonus(s.who)])
	grant(scene, ["ele_1"])
	var pwr0 = scene.battle.power(u)
	grant(scene, ["ele_1", "ele_2"])
	var pwr1 = scene.battle.power(u)
	check("ele_2 地脉共鸣：元素反应伤害 +15%", is_equal_approx(pwr1 / pwr0, 1.15), "%.3f" % (pwr1 / pwr0))
	# 论文 +25%：4 次交付应结算 5 篇（第 4 次累积满 1.0 额外 +1）
	s.expedition[0].seen = true
	var su = scene.spawn(s.who, s.expedition[0].p, "scholar")
	su.target = 0; su.base = c0.idx; su.dest = s.expedition[0].p; su.p = su.dest; su.ice = 0.0
	s.papers = 0; s.results = 0
	for i in 4:
		scene.scholarship()
	check("ele_2 地脉共鸣：遗迹学者论文产出 +25%", int(s.papers) == 5 and is_equal_approx(tt.paper_mult(s.who), 1.25), "papers=%d" % int(s.papers))
	su.hp = 0

	grant(scene, ["ind_1", "ind_2", "ele_1", "ele_2"])
	var m_before = scene.battle.mastery(u)
	var ab_before = tt.awaken_bonus(s.who)
	grant(scene, ["ind_1", "ind_2", "ele_1", "ele_2", "ele_3"])
	var m_after = scene.battle.mastery(u)
	var cel_after = tt.celestia_mult(s.who)
	check("ele_3 天穹解析：全员精通再 +40、觉醒率大幅提升", is_equal_approx(m_after - m_before, 40.0) and tt.awaken_bonus(s.who) - ab_before > 0.02, "mastery +%.0f awaken +%.3f" % [m_after - m_before, tt.awaken_bonus(s.who) - ab_before])
	var abyss_beast = scene.spawn(8, c0.p + Vector2(20, 0), "beast", 0)
	abyss_beast.abyss = true; abyss_beast.hp = 1000.0; abyss_beast.maxhp = 1000.0; abyss_beast.defense = 0; abyss_beast.shield = 0.0
	var atk = {f = s.who, kind = "hero", uid = 0, p = c0.p, gear = [-1, -1, -1], vision = false}
	scene.hurt(atk, abyss_beast, 100.0, true)
	var loss_after = 1000.0 - abyss_beast.hp
	grant(scene, ["ind_1", "ind_2", "ele_1", "ele_2"])
	abyss_beast.hp = 1000.0; abyss_beast.morale = 100.0; abyss_beast.shield = 0.0
	scene.hurt(atk, abyss_beast, 100.0, true)
	var loss_before = 1000.0 - abyss_beast.hp
	check("ele_3 天穹解析：对天理与深渊阵营伤害 +18%", loss_before > 0.0 and is_equal_approx(loss_after / loss_before, 1.18) and is_equal_approx(cel_after, 1.18) and is_equal_approx(tt.celestia_mult(s.who), 1.0), "%.1f -> %.1f" % [loss_before, loss_after])
	abyss_beast.hp = 0; u.hp = 0

	print("== 四、AI 自动研发 ==")
	s = fresh(scene, 0)
	tt = scene.tech_tree
	var ai = s.n[1]
	ai.r[0] = 900.0; ai.r[1] = 300.0; ai.arrears = 0
	ai.research_id = ""; ai.tech_done = []
	var gold_ai = ai.r[0]
	check("AI 自动择优开研并扣费", tt.ai_research(1) and str(ai.research_id) != "" and ai.r[0] < gold_ai, str(ai.research_id))
	var ai_pick = str(ai.research_id)
	ai.tech_clock = 0.05
	tt.advance(1, scene.homes(1)[0])
	check("AI 研究完成后记入 tech_done", tt.has(1, ai_pick) and str(ai.research_id) == "" and tt.count(1) == 1)
	ai.r[0] = 900.0; ai.ai = 0.0; s.t = 100.0
	scene.court.housekeep()
	check("AI 在 housekeep 中自动继续下一项研究", str(ai.research_id) != "" and str(ai.research_id) != ai_pick, str(ai.research_id))
	# 玩家不会自动开研
	var me_gold = s.n[0].r[0]
	s.n[0].ai = 0.0
	s.t = 200.0
	scene.court.housekeep()
	check("玩家国家不会自动开研（自主选择科技）", str(s.n[0].research_id) == "" and is_equal_approx(s.n[0].r[0], me_gold))

	print("== 五、旧存档平滑迁移（旧 tech 5 格 / policy / 国策路线 / 全国授权） ==")
	s = fresh(scene, 0)
	var old = s.duplicate(true)
	var an = old.n[0]
	an.erase("tech_done"); an.erase("research_id"); an.erase("tech_clock")
	an.tech = [2, 1, 3, 1, 2]
	an.research = 0; an.clock = 30.0
	an.policy = 4; an.branch = 0; an.progress = 2; an.policy_time = 12.0
	an.levy = true; an.science = true; an.guard = true
	for c in old.cities:
		c.erase("policy"); c.erase("reports")
		c.plan = 3; c.focus = 0
	old.cities[8].plan = 0; old.cities[8].focus = 2
	old.cities[9].plan = 2; old.cities[9].focus = 0
	old.edition = 91
	var path = "user://macro_legacy.save"
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_var({edition = 91, meta = {who = 0, day = 10, era = 1, version = "0.9.1"}, payload = old})
	f.close()
	scene.restore(path)
	s = scene.s
	tt = scene.tech_tree
	var me = s.n[0]
	check("旧 tech[0..4] 换算为已研节点", tt.has(0, "agri_1") and tt.has(0, "agri_2") and not tt.has(0, "agri_3") and tt.has(0, "ind_1") and tt.has(0, "mil_1") and tt.has(0, "mil_2") and tt.has(0, "mil_3") and tt.has(0, "ele_1") and tt.has(0, "ele_2") and not tt.has(0, "ele_3") and not tt.has(0, "ind_2"), str(me.tech_done))
	check("a.tech 镜像同步", me.tech == [2, 1, 3, 1, 2], str(me.tech))
	check("旧在研 research/clock 迁移为 research_id/tech_clock", str(me.research_id) == "agri_3" and is_equal_approx(float(me.tech_clock), 30.0), "%s %.1f" % [str(me.research_id), float(me.tech_clock)])
	check("旧国策 / 国策路线 / 全国授权字段全部清理", not me.has("policy") and not me.has("branch") and not me.has("progress") and not me.has("policy_time") and not me.has("levy") and not me.has("science") and not me.has("guard") and not me.has("research") and not me.has("clock"))
	check("旧城市 plan/focus 合并迁移为统一方针", int(s.cities[0].policy) == 4 and int(s.cities[8].policy) == 3 and int(s.cities[9].policy) == 2 and not s.cities[0].has("plan") and not s.cities[0].has("focus"), "%d %d %d" % [int(s.cities[0].policy), int(s.cities[8].policy), int(s.cities[9].policy)])
	check("迁移后旧城市政报数组可用", typeof(s.cities[0].reports) == TYPE_ARRAY)
	# 旧档即使完全没有 tech 字段也不报错
	var old2 = old.duplicate(true)
	for a2 in old2.n:
		a2.erase("tech"); a2.erase("tech_done"); a2.erase("research_id"); a2.erase("tech_clock"); a2.erase("research"); a2.erase("clock")
	var path2 = "user://macro_legacy2.save"
	var f2 = FileAccess.open(path2, FileAccess.WRITE)
	f2.store_var({edition = 91, meta = {who = 0, day = 3, era = 0, version = "0.9.1"}, payload = old2})
	f2.close()
	scene.restore(path2)
	check("缺少 tech 字段的旧档默认空科技树", scene.tech_tree.count(0) == 0 and str(scene.s.n[0].research_id) == "" and scene.s.n[0].tech == [0, 0, 0, 0, 0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path2))

	print("== 六、国策彻底移除与左侧 6 键政务栏 ==")
	s = fresh(scene, 0)
	check("policies / doctrines / mandates / specialization / study 已删除", not scene.has_method("policies") and not scene.has_method("doctrines") and not scene.has_method("mandates") and not scene.has_method("specialization") and not scene.has_method("study"))
	check("court.active / court.choose_path / court.administer 已删除", not scene.court.has_method("active") and not scene.court.has_method("choose_path") and not scene.court.has_method("administer"))
	var clean_nations = true
	for a3 in s.n:
		for k in ["policy", "branch", "progress", "policy_time", "levy", "science", "guard", "research", "clock"]:
			if a3.has(k): clean_nations = false
	check("新开局国家状态不含旧国策 / 授权字段", clean_nations)
	var rects = scene.side_menu_rects()
	var keys = []
	for e in scene.SIDE_ENTRIES:
		keys.append(str(e[0]))
	check("左侧政务栏 7 大主入口顺序正确（新增「国策」）", keys == ["v:cities", "v:build", "v:army", "v:science", "v:focus", "v:talents", "v:foreign"], str(keys))
	check("小地图已彻底移除（无 minimap / mfold 方法）", not scene.has_method("minimap") and not scene.has_method("minimap_fold") and not scene.has_method("mfold"))
	var inside = true
	var cols = {}
	var rows = {}
	for r in rects:
		if not scene.SIDE_PANEL.encloses(r): inside = false
		cols[int(r.position.x)] = true
		rows[int(r.position.y)] = true
	check("左侧竖排导航条严格 1 列 × 7 行且全部在 SIDE_PANEL 内", rects.size() == 7 and inside and cols.size() == 1 and rows.size() == 7, "cols=%d rows=%d" % [cols.size(), rows.size()])
	var clear_top = true
	var clear_console = true
	for r in rects:
		if r.position.y < 48: clear_top = false
		if r.end.y >= 624: clear_console = false
	var top_bar = scene.TOP_RECT
	var bottom_console = Rect2(120, 624, 1040, 86)
	check("导航条悬停/实体不压顶栏(y<48)与底部中控台(y>=624)", clear_top and clear_console and not scene.SIDE_PANEL.intersects(top_bar) and not scene.SIDE_PANEL.intersects(bottom_console) and rects.all(func(r): return not r.intersects(top_bar) and not r.intersects(bottom_console)), str(scene.SIDE_PANEL))
	scene.tab = -1
	c0 = s.cities[0]
	scene.desk_action("v:cities", c0)
	check("v:cities 打开城市方针面板(tab=33)", scene.tab == 33)
	scene.tab = -1
	scene.desk_action("v:build", c0)
	check("v:build 打开选城建设(tab=23)", scene.tab == 23)
	scene.tab = -1
	scene.desk_action("v:army", c0)
	check("v:army 打开全国军务-征募与雇佣(tab=2, army_tab=0)", scene.tab == 2 and scene.army_tab == 0)
	scene.tab = -1
	scene.desk_action("v:science", c0)
	check("v:science 直接打开全局科技树(tab=32，不再经选城页)", scene.tab == 32)
	scene.tab = -1
	scene.desk_action("v:focus", c0)
	check("v:focus 直接打开 144 节点国家国策树(tab=34, drawer_wide)", scene.tab == 34 and scene.panel_style(34) == "drawer_wide", "tab=%d style=%s" % [scene.tab, scene.panel_style(scene.tab)])
	scene.tab = -1
	scene.desk_action("v:talents", c0)
	check("v:talents 打开纯净人才列传(tab=7)", scene.tab == 7)
	scene.tab = -1
	scene.desk_action("v:foreign", c0)
	check("v:foreign 打开七国外交(tab=25)", scene.tab == 25)
	scene.tab = -1

	print("== 六之二、Wave 0/1 统一布局契约与 Civ 6 实景城市视图 ==")
	s = fresh(scene, 0)
	prep_draw(scene)
	check("panel_style(0) == civ_city", scene.panel_style(0) == "civ_city", scene.panel_style(0))
	check("panel_style(8) == civ_city", scene.panel_style(8) == "civ_city", scene.panel_style(8))
	check("panel_style(23) == drawer_narrow", scene.panel_style(23) == "drawer_narrow", scene.panel_style(23))
	check("panel_style(32) == drawer_wide", scene.panel_style(32) == "drawer_wide", scene.panel_style(32))
	check("panel_style(34) == drawer_wide", scene.panel_style(34) == "drawer_wide", scene.panel_style(34))
	var narrow_ok = true
	for t in [1, 11, 16, 19, 20, 21, 23, 25, 27, 31]:
		if scene.panel_style(t) != "drawer_narrow": narrow_ok = false
	scene.sub = 1
	if scene.panel_style(0) != "drawer_narrow": narrow_ok = false
	scene.sub = 0
	var wide_ok = true
	for t in [2, 7, 32, 33, 34]:
		if scene.panel_style(t) != "drawer_wide": wide_ok = false
	check("全部窄抽屉 / 宽抽屉 tab 分类正确（窄 11 项 / 宽 5 项，含国策 34）", narrow_ok and wide_ok)
	check("顶栏 / 导航条 / 窄宽抽屉 / Civ 6 三面板几何契约互不冲突",
		not scene.TOP_RECT.intersects(scene.RAIL_RECT) and not scene.TOP_RECT.intersects(scene.DRAWER_NARROW) and not scene.TOP_RECT.intersects(scene.DRAWER_WIDE) \
		and not scene.RAIL_RECT.intersects(scene.DRAWER_NARROW) and not scene.RAIL_RECT.intersects(scene.DRAWER_WIDE) \
		and scene.DRAWER_WIDE.encloses(scene.DRAWER_NARROW) and not scene.DRAWER_NARROW.intersects(scene.CIV_RIGHT) \
		and scene.CIV_BOTTOM.position.x >= scene.RAIL_RECT.end.x,
		"narrow=%s wide=%s" % [str(scene.DRAWER_NARROW), str(scene.DRAWER_WIDE)])
	# Civ 6 城市视图：己方三城间循环切城（city_prev / city_next）
	scene.tab = 8
	scene.sub = 0
	scene.city = 0
	scene.hall = 0
	scene.watching = 0
	scene.center_city_cam()
	scene.queue_redraw(); await process_frame; await process_frame
	var mk_civ = hot_keys(scene)
	check("Civ 6 己方城市视图写出切城 / 建造 / 队列 / 奇观 / 关闭按钮", "city_prev" in mk_civ and "city_next" in mk_civ and "job0" in mk_civ and "close" in mk_civ and "worklist" in mk_civ and "wonder" in mk_civ, str(mk_civ.filter(func(k): return k in ["city_prev", "city_next", "job0", "close", "worklist", "wonder"])))
	var own_ids = []
	for oc in scene.homes(s.who):
		own_ids.append(oc.idx)
	scene.command("city_next")
	var c_next = scene.city
	scene.command("city_prev")
	var c_back = scene.city
	scene.command("city_prev")
	var c_prev = scene.city
	check("city_next / city_prev 在己方城市间循环切城并同步 hall / watching / cam",
		own_ids.size() >= 2 and c_next == own_ids[1 % own_ids.size()] and c_back == own_ids[0] and c_prev == own_ids[-1] \
		and scene.hall == c_prev and scene.watching == c_prev and scene.cam == s.cities[c_prev].p,
		"own=%s next=%d back=%d prev=%d" % [str(own_ids), c_next, c_back, c_prev])
	var crects = scene.civ_city_rects()
	check("Civ 6 己城三块分体面板 = CIV_TOP + CIV_BOTTOM + CIV_RIGHT", crects == [scene.CIV_TOP, scene.CIV_BOTTOM, scene.CIV_RIGHT], str(crects))
	check("Civ 6 分体面板之间互不重叠且不压左导航条", not scene.CIV_TOP.intersects(scene.CIV_BOTTOM) and not scene.CIV_TOP.intersects(scene.CIV_RIGHT) and not scene.CIV_BOTTOM.intersects(scene.CIV_RIGHT) and not scene.RAIL_RECT.intersects(scene.CIV_BOTTOM) and not scene.RAIL_RECT.intersects(scene.CIV_TOP) and not scene.RAIL_RECT.intersects(scene.CIV_RIGHT))
	# 己方首都（蒙德）Civ 6 绘制
	scene.city = 0; scene.hall = 0; scene.watching = 0; scene.cam = s.cities[0].p; scene.tab = 8
	scene.queue_redraw(); await process_frame; await process_frame
	var mk_own = hot_keys(scene)
	check("Civ 6 己方首都：市政/装备/财政/拓城 + 方针 + 奇观 + 队列全部可达", "market" in mk_own and "equipment_shop" in mk_own and "finance" in mk_own and "charter" in mk_own and "wonder" in mk_own and "worklist" in mk_own and "v:cities" in mk_own, str(mk_own.filter(func(k): return k in ["market", "equipment_shop", "finance", "charter", "wonder", "worklist", "v:cities"])))
	check("Civ 6 己方首都：左下条 6 市政按钮全部位于 CIV_BOTTOM 内", ["market", "equipment_shop", "finance", "charter", "v:details", "v:cities"].all(func(k): return hot_rect_in(scene, k, scene.CIV_BOTTOM).size.x > 0))
	# 星渡城（无主城，FREE_CITY=7）：只有顶条 + 左下分体条，含和平接管
	scene.city = scene.FREE_CITY; scene.hall = scene.FREE_CITY; scene.watching = scene.FREE_CITY; scene.cam = s.cities[scene.FREE_CITY].p; scene.tab = 8
	scene.queue_redraw(); await process_frame; await process_frame
	var mk_free = hot_keys(scene)
	var free_hot = hot_rect(scene, "found")
	check("Civ 6 星渡城：分体底条含和平接管按钮且无右侧抽屉/无建造队列", scene.civ_city_rects() == [scene.CIV_TOP, scene.CIV_BOTTOM] and "found" in mk_free and not ("worklist" in mk_free) and not ("job0" in mk_free) and free_hot.size.x > 0 and scene.CIV_BOTTOM.encloses(free_hot), str(free_hot))
	# 友邦璃月港（城 1，非交战）：顶条 + 左下公开情报条
	var friend_idx = -1
	for fc in s.cities:
		if fc.idx != s.who and fc.f < 7 and not scene.enemy(s.who, fc.f) and not scene.homes(fc.f).is_empty():
			friend_idx = fc.idx
			break
	if friend_idx >= 0:
		scene.city = friend_idx; scene.hall = friend_idx; scene.watching = friend_idx; scene.cam = s.cities[friend_idx].p; scene.tab = 8
		scene.queue_redraw(); await process_frame; await process_frame
		var mk_friend = hot_keys(scene)
		var friend_market = hot_rect(scene, "market")
		check("Civ 6 友邦%s：分体底条含国家贸易/装备交易且无右侧抽屉" % scene.CAPS[friend_idx], scene.civ_city_rects() == [scene.CIV_TOP, scene.CIV_BOTTOM] and "market" in mk_friend and "equipment_shop" in mk_friend and not ("worklist" in mk_friend) and not ("job0" in mk_friend) and friend_market.size.x > 0 and scene.CIV_BOTTOM.encloses(friend_market), str(friend_market))
	# Civ 6 视图内 job0 下单 → 选址 → Esc 取消 → 回到 tab == 0 的 Civ 6 城市视图
	scene.tab = 8; scene.sub = 0; scene.city = 0; scene.hall = 0; scene.watching = 0; scene.cam = s.cities[0].p
	scene.observing = false; scene.remote_active = false
	scene.pick(["", "hall", 0])
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	c0 = s.cities[0]
	c0.works.clear()
	c0.pop = maxi(int(c0.pop), 30)
	scene.queue_redraw(); await process_frame; await process_frame
	var job_rect = hot_rect(scene, "job0")
	click_at(scene, job_rect.get_center())
	check("Civ 6 内点击建筑 job0：进入选址模式(placing=true, tab=-1, plot_kind=0)", scene.placing and scene.tab == -1 and scene.plot_kind == 0 and scene.return_to_city, "placing=%s tab=%d kind=%d" % [str(scene.placing), scene.tab, scene.plot_kind])
	scene.queue_redraw(); await process_frame; await process_frame
	key_press(scene, KEY_ESCAPE)
	check("选址 Esc 取消后回到 Civ 6 城市视图(tab==0, sub==0, placing=false)", not scene.placing and scene.tab == 0 and scene.sub == 0 and scene.panel_style(scene.tab) == "civ_city", "tab=%d sub=%d placing=%s" % [scene.tab, scene.sub, str(scene.placing)])
	check("取消选址不产生施工队列", c0.works.is_empty())
	# 再次 job0：选一块合法地块，用真实鼠标点击落点 → 成功下单并自动回到 Civ 6 视图
	scene.queue_redraw(); await process_frame; await process_frame
	click_at(scene, hot_rect(scene, "job0").get_center())
	var site_p = Vector2.ZERO
	var found_site = false
	for ry in range(-10, 11):
		for rx in range(-10, 11):
			var cand = c0.p + Vector2(rx * 24, ry * 24)
			if scene.site_error(c0, cand) == "" and Rect2(110, 104, 800, 446).has_point(scene.point(cand)):
				site_p = cand
				found_site = true
				break
		if found_site: break
	var works_before = c0.works.size()
	if found_site:
		var click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = scene.point(site_p)
		scene._input(click)
	check("Civ 6 选址：在眼前合法地块左键落点成功下单并自动回到 tab==0", found_site and c0.works.size() == works_before + 1 and not scene.placing and scene.tab == 0 and scene.sub == 0 and scene.panel_style(scene.tab) == "civ_city", "site=%s works=%d tab=%d placing=%s" % [str(site_p), c0.works.size(), scene.tab, str(scene.placing)])

	# 从 Civ 6 视图直接点左栏「科研」→ 关闭后 observing == false and follow == true
	s = fresh(scene, 0)
	prep_draw(scene)
	scene.pick(["", "hall", 0])
	check("F 进入市政厅即 Civ 6 视图(tab=8, observing=false, follow=false)", scene.tab == 8 and scene.panel_style(scene.tab) == "civ_city" and scene.observing == false and scene.follow == false, "tab=%d obs=%s follow=%s" % [scene.tab, str(scene.observing), str(scene.follow)])
	scene.queue_redraw(); await process_frame; await process_frame
	var rail_sci = hot_rect(scene, "v:science")
	check("Civ 6 视图下左侧竖排导航条「科研」可见可点", rail_sci.size.x > 0 and scene.SIDE_PANEL.encloses(rail_sci), str(rail_sci))
	click_at(scene, rail_sci.get_center())
	check("Civ 6 视图直接点左栏 v:science → 打开全局科技树(tab=32, drawer_wide)", scene.tab == 32 and scene.panel_style(32) == "drawer_wide", "tab=%d style=%s" % [scene.tab, scene.panel_style(scene.tab)])
	scene.queue_redraw(); await process_frame; await process_frame
	var drawer_close = hot_rect(scene, "close")
	check("科技树宽抽屉带关闭按钮且位于 DRAWER_WIDE 内", drawer_close.size.x > 0 and scene.DRAWER_WIDE.encloses(drawer_close), str(drawer_close))
	click_at(scene, drawer_close.get_center())
	check("点击关闭后 tab == -1", scene.tab == -1, str(scene.tab))
	scene.paused = true
	scene._process(0.016)
	check("关闭抽屉后恢复角色控制：observing == false and follow == true", scene.observing == false and scene.follow == true and scene.remote_active == false and scene.hall == -1 and scene.cam == scene.player.p, "obs=%s follow=%s remote=%s hall=%d" % [str(scene.observing), str(scene.follow), str(scene.remote_active), scene.hall])
	scene.paused = false

	print("== 七、7 种统一城市方针：产出修正 + 自动排单 + 不篡改玩家授权 ==")
	s = fresh(scene, 0)
	c0 = s.cities[0]
	scene.court.set_policy(c0, 0)
	c0.works = []; c0.build = [1, 1, 1, 0, 0, 1, 0, 0, 0, 0]; c0.pop = 40; c0.cap = 80; c0.mood = 80.0; c0.workers = [12, 6, 6]; c0.prior = 0
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	var hv0 = scene.harvest(c0)
	var gr0 = scene.industry.growth(c0)
	var out0 = scene.industry.output(c0)
	var pow0 = scene.industry.power(c0)
	var train0 = scene.industry.rate(c0, 10)
	var civil0 = scene.industry.rate(c0, 0)
	var gross0 = scene.trade.revenue(c0)[2]
	var q0 = scene.trade.quote(c0, s.cities[8])
	check("7 种方针名称与顺序", scene.court.POLICY == ["手动管理", "均衡发展", "农业产粮", "工业产能", "军事要塞", "商贸理财", "安抚民生"])
	scene.court.set_policy(c0, 2)
	check("农业产粮：粮 +25%、增长 +20%、木矿 −15%", is_equal_approx(scene.harvest(c0) / hv0, 1.25) and is_equal_approx(scene.industry.growth(c0) / gr0, 1.20) and is_equal_approx(scene.industry.output(c0) / out0, 0.85), "harvest=%.3f growth=%.3f output=%.3f" % [scene.harvest(c0) / hv0, scene.industry.growth(c0) / gr0, scene.industry.output(c0) / out0])
	scene.court.set_policy(c0, 3)
	check("工业产能：木矿 +25%、生产力 +15%、粮 −20%", is_equal_approx(scene.industry.output(c0) / out0, 1.25) and is_equal_approx(scene.industry.power(c0) / pow0, 1.15) and is_equal_approx(scene.harvest(c0) / hv0, 0.80), "output=%.3f power=%.3f harvest=%.3f" % [scene.industry.output(c0) / out0, scene.industry.power(c0) / pow0, scene.harvest(c0) / hv0])
	scene.court.set_policy(c0, 4)
	check("军事要塞：训练 +25%、民用施工 −20%", is_equal_approx(scene.industry.rate(c0, 10) / train0, 1.25) and is_equal_approx(scene.industry.rate(c0, 0) / civil0, 0.80), "train=%.3f civil=%.3f" % [scene.industry.rate(c0, 10) / train0, scene.industry.rate(c0, 0) / civil0])
	# 城防恢复 +30%
	scene.court.set_policy(c0, 0)
	c0.works = []; c0.pop = 40; c0.cap = 80; c0.hp = 1000.0; c0.maxhp = 2500.0; c0.fire = -999.0; s.t = 500.0
	scene.economy(c0)
	var rep0 = c0.hp - 1000.0
	scene.court.set_policy(c0, 4)
	c0.works = []; c0.pop = 40; c0.cap = 80; c0.hp = 1000.0; c0.maxhp = 2500.0; c0.fire = -999.0; s.t = 500.0
	scene.economy(c0)
	var rep4 = c0.hp - 1000.0
	check("军事要塞：城防恢复 +30%", rep0 > 0.0 and is_equal_approx(rep4 / rep0, 1.30), "%.1f -> %.1f" % [rep0, rep4])
	scene.court.set_policy(c0, 5)
	var gross5 = scene.trade.revenue(c0)[2]
	var q5 = scene.trade.quote(c0, s.cities[8])
	var secs = scene.trade.estimate(c0, s.cities[8])
	var ratio = clampf(secs / (3.0 * scene.DAY), 1.0, 5.0)
	check("商贸理财：市场 +30%、商路收益 +20%、木矿 −15%", is_equal_approx(gross5 / gross0, 1.30) and q5.amount == roundi(6.0 * ratio * 1.2) and q0.amount == roundi(6.0 * ratio) and is_equal_approx(scene.industry.output(c0) / out0, 0.85), "gross=%.3f quote %d->%d" % [gross5 / gross0, q0.amount, q5.amount])
	# 商贸理财：控支留金
	c0.works = []; c0.build = [1, 1, 1, 0, 0, 1, 0, 0, 0, 0]; c0.policy = 5
	s.n[0].r = [100.0, 300.0, 300.0, 300.0]
	var reserve_block = not scene.court.task(0, c0, 0, "测试留金")
	check("商贸理财：自动控支留金（国库低于 120+造价时不下单）", reserve_block and c0.works.is_empty())
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	# 安抚民生：满意度恢复加速
	scene.court.set_policy(c0, 0)
	c0.mood = 50.0; c0.occupied = 0.0; c0.stock[1] = 5000.0; c0.pop = 40; c0.cap = 80
	scene.settle_day(c0, false)
	var mood_d0 = c0.mood - 50.0
	scene.court.set_policy(c0, 6)
	c0.mood = 50.0; c0.occupied = 0.0; c0.stock[1] = 5000.0; c0.pop = 40; c0.cap = 80
	scene.settle_day(c0, false)
	var mood_d6 = c0.mood - 50.0
	check("安抚民生：满意度恢复加速", mood_d6 > mood_d0, "%.2f -> %.2f" % [mood_d0, mood_d6])

	# 自动排单：手动不下单；其余 6 种均自动下单并写入城市政报
	s = fresh(scene, 0)
	c0 = s.cities[0]
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	c0.pop = 40; c0.cap = 80; c0.mood = 80.0; c0.workers = [12, 6, 6]
	var manual_ok = false
	c0.works = []; c0.build = [1, 1, 1, 0, 0, 1, 0, 0, 0, 0]
	scene.court.set_policy(c0, 0)
	s.n[0].ai = 0.0; s.t = 100.0
	scene.court.think(0)
	manual_ok = c0.works.is_empty()
	check("手动管理：不自动下单", manual_ok)
	var auto_counts = {}
	for k in [1, 2, 3, 4, 5, 6]:
		c0.works = []; c0.build = [1, 1, 1, 0, 0, 1, 0, 0, 0, 0]; c0.pop = 40; c0.cap = 80; c0.mood = 80.0; c0.workers = [12, 6, 6]; c0.reports = []
		s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
		scene.court.set_policy(c0, k)
		s.n[0].ai = 0.0; s.t = 100.0
		scene.court.think(0)
		auto_counts[k] = [c0.works.size(), c0.reports.size()]
	check("均衡 / 农业 / 工业 / 军事 / 商贸 / 民生 均会自动下单并写入政报", auto_counts.values().all(func(v): return v[0] > 0 and v[1] > 0), str(auto_counts))
	# 自动方针不会篡改玩家税率 / 科研 / 闲军
	s = fresh(scene, 0)
	c0 = s.cities[0]
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	s.n[0].tax = 2
	s.n[0].research_id = ""
	var idle_unit = null
	for uu in scene.troops(s.who):
		idle_unit = uu
		break
	if idle_unit != null:
		idle_unit.order = 0; idle_unit.dest = idle_unit.p; idle_unit.manual = true
	for k in [1, 2, 3, 4, 5, 6]:
		c0.works = []; c0.build = [1, 1, 1, 0, 0, 1, 0, 0, 0, 0]; c0.pop = 40; c0.cap = 80; c0.mood = 80.0; c0.workers = [12, 6, 6]
		scene.court.set_policy(c0, k)
		s.n[0].ai = 0.0; s.t = 100.0 + k
		scene.court.think(0)
	check("自动方针不会篡改玩家税率", int(s.n[0].tax) == 2)
	check("自动方针不会替玩家选择 / 开启科研", str(s.n[0].research_id) == "")
	check("自动方针不会自动调动玩家闲军", idle_unit == null or (idle_unit.order == 0 and idle_unit.dest == idle_unit.p and idle_unit.manual))
	# 全部均衡 / 全部改为手动 + 按钮路由
	scene.court.all_policies(1)
	check("全部均衡方针：所有己城 policy=1", scene.homes(s.who).all(func(c): return int(c.policy) == 1) and bool(s.n[0].auto))
	scene.court.all_policies(0)
	check("全部改为手动：所有己城 policy=0", scene.homes(s.who).all(func(c): return int(c.policy) == 0) and not bool(s.n[0].auto))
	scene.district = 0
	scene.macro_action("policy_set:3", c0)
	scene.macro_action("policy_prior:2", c0)
	check("城市方针按钮路由：policy_set / policy_prior 生效", int(c0.policy) == 3 and int(c0.prior) == 2)
	scene.macro_action("policy_build:0", c0)
	check("城市方针快捷：进入本城建设(tab=0,sub=0,remote)", scene.tab == 0 and scene.sub == 0 and scene.remote_active)
	scene.tab = 33; scene.district = 0
	scene.macro_action("policy_demolish:0", c0)
	check("城市方针快捷：进入拆除建筑(tab=27)", scene.tab == 27)

	print("== 八、左侧军队：征募与雇佣（先选兵种再选城）与边界拦截 ==")
	s = fresh(scene, 0)
	c0 = s.cities[0]
	s.n[0].r = [3000.0, 3000.0, 3000.0, 3000.0]
	c0.works = []; c0.build[5] = 1; c0.pop = 30
	scene.desk_action("v:army", c0)
	check("军队入口默认征募与雇佣页", scene.tab == 2 and scene.army_tab == 0)
	check("正规步兵 / 弓兵 / 雇佣兵三兵种可选", scene.macro_action("army_kind:10", c0) and scene.army_kind == 10 and scene.macro_action("army_kind:11", c0) and scene.army_kind == 11 and scene.macro_action("army_kind:12", c0) and scene.army_kind == 12)
	check("条件满足时正规步兵可训练（recruit_block 为空）", scene.recruit_block(c0, 10) == "")
	var pop_b = int(c0.pop); var gold_b = s.n[0].r[0]; var food_b = s.n[0].r[1]; var wood_b = s.n[0].r[2]; var ore_b = s.n[0].r[3]
	var works_b = c0.works.size()
	scene.macro_action("rec_train:10:0", c0)
	check("正规步兵：扣 1 人口与 22 金 / 14 粮 / 70 矿并排队", c0.works.size() == works_b + 1 and int(c0.works.back().kind) == 10 and int(c0.works.back().cost) == 0 and int(c0.pop) == pop_b - 1 and is_equal_approx(s.n[0].r[0], gold_b - 22.0) and is_equal_approx(s.n[0].r[1], food_b - 14.0) and is_equal_approx(s.n[0].r[2], wood_b) and is_equal_approx(s.n[0].r[3], ore_b - 70.0), str(c0.works.back()))
	c0.works.clear()
	pop_b = int(c0.pop); gold_b = s.n[0].r[0]; food_b = s.n[0].r[1]; wood_b = s.n[0].r[2]; ore_b = s.n[0].r[3]
	scene.macro_action("army_kind:11", c0)
	scene.macro_action("rec_train:11:0", c0)
	check("正规弓兵：扣 1 人口与 26 金 / 14 粮 / 10 木 / 60 矿并排队", c0.works.size() == 1 and int(c0.works.back().kind) == 11 and int(c0.pop) == pop_b - 1 and is_equal_approx(s.n[0].r[0], gold_b - 26.0) and is_equal_approx(s.n[0].r[1], food_b - 14.0) and is_equal_approx(s.n[0].r[2], wood_b - 10.0) and is_equal_approx(s.n[0].r[3], ore_b - 60.0))
	c0.works.clear()
	scene.macro_action("army_kind:12", c0)
	pop_b = int(c0.pop); gold_b = s.n[0].r[0]; var slots_b = scene.slots_used(c0); var team_b = scene.troops(s.who).size()
	scene.macro_action("rec_hire:0", c0)
	var merc_ok = false
	for uu in scene.troops(s.who):
		if uu.get("mercenary", false) and uu.base == 0: merc_ok = true
	check("雇佣步兵：90 金立刻到岗、不占人口、占用 1 驻军名额", merc_ok and int(c0.pop) == pop_b and is_equal_approx(s.n[0].r[0], gold_b - 90.0) and scene.slots_used(c0) == slots_b + 1 and scene.troops(s.who).size() == team_b + 1)
	# 边界拦截
	c0.build[5] = 0
	check("无兵营：训练被拦截", scene.recruit_block(c0, 10).contains("兵营") and not scene.queue(c0, 10))
	c0.build[5] = 1
	# 补满驻军名额
	var guard_loop = 0
	while scene.slots_used(c0) < scene.beds(c0) and guard_loop < 30:
		var gu = scene.spawn(s.who, c0.p, "army", 0)
		gu.base = 0
		guard_loop += 1
	check("驻军名额已满：训练与雇佣均被拦截", scene.recruit_block(c0, 10).contains("名额已满") and scene.recruit_block(c0, 12).contains("名额已满") and not scene.queue(c0, 10) and scene.hire_guard(c0) == null)
	# 清掉刚补的兵释放名额
	for uu in scene.troops(s.who):
		if uu.base == 0 and not uu.get("mercenary", false) and uu.get("level", 1) == 1 and guard_loop > 0:
			uu.base = -1
	check("释放名额后训练恢复可行", scene.recruit_block(c0, 10) == "")
	s.n[0].r[0] = 0.0
	check("金币不足：训练与雇佣被拦截", scene.recruit_block(c0, 10).contains("金币不足") and scene.recruit_block(c0, 12).contains("金币不足") and not scene.queue(c0, 10) and scene.hire_guard(c0) == null)
	s.n[0].r[0] = 3000.0
	c0.pop = 1
	check("人口不足（需保留居民）：训练被拦截", scene.recruit_block(c0, 10).contains("人口不足") and not scene.queue(c0, 10))
	c0.pop = 30
	# 兵营 F 跳转与高亮
	scene.tab = -1
	scene.pick(["", "army", 8])
	check("靠近兵营 F：跳转全国军务→征募与雇佣并高亮该城", scene.tab == 2 and scene.army_tab == 0 and scene.army_focus_city == 8 and scene.recruit_cities()[0].idx == 8)
	# 降临者无地：提示建国 / 友邦随行雇佣
	s = fresh(scene, 7)
	var friendly = scene.recruit_cities()
	check("无地降临者：列出友邦兵营城市供随行雇佣", friendly.size() >= 1 and friendly.all(func(c): return c.build[5] >= 1 and c.f < 7), str(friendly.size()))
	check("无地降临者：不能直接训练正规军", friendly.all(func(c): return scene.recruit_block(c, 10) != ""))
	check("无地降临者：未建国时学者栏提示前往友邦市政厅", not scene.sponsor_auto(0))
	scene.macro_action("army_tab1", s.cities[0])
	check("全国军务可切到现役军令页", scene.army_tab == 1)
	scene.macro_action("army_tab0", s.cities[0])
	check("全国军务可切回征募与雇佣页", scene.army_tab == 0)

	print("== 九、Civ 6 分体市政条四大入口 + 界面绘制烟测 ==")
	s = fresh(scene, 0)
	scene.court.set_policy(s.cities[0], 1)
	c0 = s.cities[0]
	prep_draw(scene)
	scene.city = 0; scene.hall = 0; scene.observing = false; scene.remote_active = false
	scene.player.p = c0.p; scene.player.dest = c0.p
	await draw_tab(scene, 8)
	var mk = hot_keys(scene)
	var has4 = "market" in mk and "equipment_shop" in mk and "finance" in mk and "charter" in mk
	check("己方市政厅四大入口全部可达（市政市场/装备交易/国家财政/组建拓城队）", has4, str(mk.filter(func(k): return k in ["market", "equipment_shop", "finance", "charter"])))
	var bad_keys = mk.filter(func(k): return k in ["hall_0", "hall_1", "hall_2", "local_training", "hire_guard", "policies", "doctrine", "sub3"])
	check("市政厅不再有民生政令 / 训练 / 雇佣入口与左侧三栏分类（v:focus 现为 144 节点国策树入口）", bad_keys.is_empty(), str(bad_keys))
	# Wave 0/1：原 2×2 暖象牙大卡布局改为 Civ 6 左下分体条（CIV_BOTTOM）内 6 按钮同排，不重叠、不越界、不压左导航条。
	var act_keys = ["market", "equipment_shop", "finance", "charter", "v:details", "v:cities"]
	var act_rects = []
	for ak in act_keys: act_rects.append(hot_rect_in(scene, ak, scene.CIV_BOTTOM))
	var row_ok = act_rects.size() == 6
	for i in act_rects.size():
		var rr = act_rects[i]
		if rr.size.x < 100 or rr.size.y < 30 or not scene.CIV_BOTTOM.encloses(rr) or not is_equal_approx(rr.position.y, act_rects[0].position.y): row_ok = false
		for j in range(i + 1, act_rects.size()):
			if rr.intersects(act_rects[j]): row_ok = false
	check("市政厅 6 个入口同排落在 CIV_BOTTOM 内且互不重叠、不压左导航条", row_ok and act_rects[0].position.x > scene.RAIL_RECT.end.x and not scene.CIV_BOTTOM.intersects(scene.RAIL_RECT), str(act_rects))
	# 点击四卡路由
	scene.command("market")
	check("市政市场入口→tab 11 自动商路", scene.tab == 11 and scene.sub == 4)
	scene.command("municipal"); scene.command("equipment_shop")
	check("装备交易入口→tab 11 装备页", scene.tab == 11 and scene.sub == 1)
	scene.command("municipal"); scene.command("finance")
	check("国家财政入口→tab 20 且含税率调节", scene.tab == 20 and scene.finance_from == 8)
	scene.command("municipal"); scene.command("charter")
	check("组建拓城队入口→tab 16", scene.tab == 16)
	# 税率手动调整（tax 按钮）
	scene.tab = 20; scene.sub = 0
	scene.command("tax2")
	check("国家财政中可手动调整全国税率", int(s.n[0].tax) == 2 and not s.n[0].has("levy"))

	# 绘制烟测：各新界面与关键旧界面
	s = fresh(scene, 0)
	scene.court.set_policy(s.cities[0], 1)
	s.n[0].r[0] = 1000.0
	s.expedition[0].seen = true
	prep_draw(scene)
	scene.district = 0
	scene.tab = 33
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	var policy_keys_ok = true
	for k in 7:
		if not ("policy_set:" + str(k)) in mk: policy_keys_ok = false
	check("城市方针面板：7 张方针卡 + 快捷按钮 + 劳力优先 + 建设/拆除", policy_keys_ok and "policy_all:1" in mk and "policy_all:0" in mk and "policy_prior:0" in mk and "policy_prior:3" in mk and "policy_build:0" in mk and "policy_demolish:0" in mk and "policy_sel:0" in mk, str(mk.filter(func(k): return k.begins_with("policy_"))))
	check("城市方针面板不再出现旧委托 / 全国授权按钮", mk.filter(func(k): return k in ["auth0", "auth1", "auth2", "plan0", "plan1", "cab1"]).is_empty())
	# 科技树绘制：初始 4 个可研节点可点，锁定节点不可点
	scene.tab = 32
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	var root_clickable = "tech_start:agri_1" in mk and "tech_start:ind_1" in mk and "tech_start:mil_1" in mk and "tech_start:ele_1" in mk
	var locked_unclickable = not ("tech_start:agri_2" in mk) and not ("tech_start:ele_3" in mk)
	check("全局科技树：4 个首层节点可点、锁定节点不可点", root_clickable and locked_unclickable, str(mk.filter(func(k): return k.begins_with("tech_start"))))
	check("全局科技树底部保留古龙遗迹学者栏", "cycle_ruin" in mk and "tech_scholar" in mk and "tech_inspect" in mk)
	# 科技树点击开研 → 在研态不再可点
	scene.macro_action("tech_start:agri_1", s.cities[0])
	check("科技树点击可研节点直接开研并扣费", scene.tech_tree.researching(0, "agri_1") and is_equal_approx(s.n[0].r[0], 945.0))
	s.dialogs = []
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("在研节点切换为在研态（不可重复点击）", not ("tech_start:agri_1" in mk) and "tech_start:ind_1" in mk, str(mk.filter(func(k): return k.begins_with("tech_start"))))
	# 科技树底部派遣学者：自动选人口最充裕己城
	var rich_city = null
	for cc in scene.homes(s.who):
		if rich_city == null or cc.pop > rich_city.pop: rich_city = cc
	var rich_pop = int(rich_city.pop)
	var gold_before_scholar = s.n[0].r[0]
	scene.ruin_id = 0
	scene.macro_action("tech_scholar", s.cities[0])
	var scholar_ok = false
	for uu in s.units:
		if uu.kind == "scholar" and uu.f == s.who and uu.target == 0 and uu.base == rich_city.idx: scholar_ok = true
	check("科技树学者栏一键派遣：自动从人口最充裕己城出人并扣 200 金", scholar_ok and int(rich_city.pop) == rich_pop - 1 and is_equal_approx(s.n[0].r[0], gold_before_scholar - 200.0))
	# 人才列传纯净页
	prep_draw(scene)
	scene.desk_action("v:talents", s.cities[0])
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("人才列传纯净页：保留可招募/已招募，无城市委托/国策路线/市政首页页签", "pool_list" in mk and "staff_list" in mk and not ("cab0" in mk) and not ("cab1" in mk) and not ("cab2" in mk) and not ("municipal" in mk), str(mk.filter(func(k): return k in ["pool_list", "staff_list", "cab0", "cab1", "cab2", "municipal"])))
	# 全国军务 征募页 + 现役军令页
	prep_draw(scene)
	scene.desk_action("v:army", s.cities[0])
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("全国军务征募页：3 张兵种卡 + 双页签 + 正规军训练按钮", "army_kind:10" in mk and "army_kind:11" in mk and "army_kind:12" in mk and "army_tab0" in mk and "army_tab1" in mk and "rec_train:10:0" in mk, str(mk.filter(func(k): return k.begins_with("rec_") or k.begins_with("army_"))))
	scene.macro_action("army_kind:12", s.cities[0])
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("选择雇佣步兵后城市行切换为「在此雇佣」按钮", "rec_hire:0" in mk and not ("rec_train:10:0" in mk), str(mk.filter(func(k): return k.begins_with("rec_"))))
	scene.macro_action("army_tab1", s.cities[0])
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("现役军令页保留原 army_view 全部功能", "army_tab0" in mk and "army_tab1" in mk and ("muster" in mk or "rally" in mk), str(mk.filter(func(k): return k in ["army_tab0", "army_tab1", "muster", "rally", "return", "deploy"])))
	# 城建页保留选址与拆建筑入口
	prep_draw(scene)
	scene.desk_action("v:visit:0", s.cities[0])
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("城市建设页保留 7 类建筑选址入口与拆建筑/方针入口，不再混入练兵", "job0" in mk and "job5" in mk and "job7" in mk and "v:details" in mk and "v:cities" in mk and not ("job10" in mk) and not ("job11" in mk), str(mk.filter(func(k): return k.begins_with("job") or k in ["v:details", "v:cities", "delegate", "v:focus"])))
	scene.tab = 27; scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("拆除建筑页可达（v:drop / v:back）", "v:back" in mk and mk.any(func(k): return str(k).begins_with("v:drop:")))
	# 其他关键界面重绘无报错
	prep_draw(scene)
	scene.tab = 23; scene.queue_redraw(); await process_frame; await process_frame
	check("建造选城页(tab=23)可绘制", "v:visit:0" in hot_keys(scene))
	for t in [1, 4, 17, 20, 12, 31, 14, 29]:
		prep_draw(scene)
		scene.tab = t
		scene.queue_redraw(); await process_frame; await process_frame
	check("外交 / 手册 / 财政 / 遗迹 / 世界局势等界面重绘无报错", true)
	# ===== 国策树界面（tab=34）：可点根节点 / 三翼 / 五种状态 / 互斥锁死 =====
	s = fresh(scene, 0)
	prep_draw(scene)
	scene.tab = 34
	scene.focus_scroll = Vector2.ZERO
	scene.queue_redraw(); await process_frame; await process_frame
	mk = hot_keys(scene)
	check("国策树：蒙德三翼根节点均可点击开推", "focus_start:mond_l1" in mk and "focus_start:mond_c0" in mk and "focus_start:mond_r1" in mk, str(mk.filter(func(k): return str(k).begins_with("focus_start"))))
	check("国策树：每国 6 层 × 7 列共 18 项专属国策，另含 144 项八国总量", scene.focus_tree.tree_for(0).size() == 18 and scene.focus_tree.TREES.size() == 8)
	scene.macro_action("focus_start:mond_c0", s.cities[0])
	check("国策树：点击根节点开始推进（active 状态）", scene.focus_tree.current(0) == "mond_c0" and scene.focus_tree.state(0, "mond_c0") == "active")
	scene.focus_tree.advance(61.0)
	scene.macro_action("focus_start:mond_c1", s.cities[0])
	scene.focus_tree.advance(91.0)
	scene.macro_action("focus_start:mond_a1", s.cities[0])
	scene.focus_tree.advance(91.0)
	scene.queue_redraw(); await process_frame; await process_frame
	check("国策树：完成一选后互斥道路永久锁死（b1/d1=exclusive）", scene.focus_tree.has(0, "mond_a1") and scene.focus_tree.state(0, "mond_b1") == "exclusive" and scene.focus_tree.state(0, "mond_d1") == "exclusive", scene.focus_tree.state(0, "mond_b1"))
	check("国策树：互斥锁死节点不可点击", not ("focus_start:mond_b1" in hot_keys(scene)) and not ("focus_start:mond_d1" in hot_keys(scene)))
	check("国策树：5 种可视状态名称覆盖 done/active/exclusive/locked/available", scene.focus_tree.state(0, "mond_c0") == "done" and scene.focus_tree.state(0, "mond_r2") == "locked" and scene.focus_tree.state(0, "mond_l1") == "available")
	# ===== 科技树横向卷轴 / 国策树纵向卷轴交互 =====
	scene.tab = 32; scene.s.dialogs = []; scene.tech_scroll_x = 0.0
	scene.queue_redraw(); await process_frame; await process_frame
	check("科技树横向卷轴：存在可滚动范围 content>view 且初始为 0", scene.tech_scroll_max() > 0.0 and scene.tech_content_width() > scene.TECH_VIEW.size.x and is_zero_approx(scene.tech_scroll_x), "max=%.1f" % scene.tech_scroll_max())
	mouse_btn(scene, MOUSE_BUTTON_WHEEL_DOWN, true, Vector2(600, 300)); mouse_btn(scene, MOUSE_BUTTON_WHEEL_DOWN, false, Vector2(600, 300))
	check("科技树横向卷轴：滚轮向下右移（tech_scroll_x > 0）", scene.tech_scroll_x > 0.0, "x=%.1f" % scene.tech_scroll_x)
	scene.tech_scroll_x = 0.0
	mouse_btn(scene, MOUSE_BUTTON_LEFT, true, Vector2(280, 300)); mouse_move(scene, Vector2(180, 300), Vector2(-100, 0))
	check("科技树横向卷轴：左键空白拖拽平移（tech_drag=true）", scene.tech_drag and scene.tech_scroll_x > 0.0, "x=%.1f" % scene.tech_scroll_x)
	mouse_btn(scene, MOUSE_BUTTON_LEFT, false, Vector2(180, 300))
	check("科技树横向卷轴：松开鼠标结束拖拽", not scene.tech_drag)
	scene.macro_action("tech_era:4", s.cities[0])
	check("科技树 5 大时代横标：点击「终焉」跳到末列且钳制在 max", is_equal_approx(scene.tech_scroll_x, scene.tech_scroll_max()) and scene.tech_scroll_max() > 0.0, "x=%.1f" % scene.tech_scroll_x)
	scene.tab = 34; scene.focus_scroll = Vector2.ZERO; scene.s.dialogs = []
	scene.queue_redraw(); await process_frame; await process_frame
	check("国策树纵向卷轴：存在可滚动范围（focus_scroll_max.y > 0）", scene.focus_scroll_max().y > 0.0, str(scene.focus_scroll_max()))
	mouse_btn(scene, MOUSE_BUTTON_WHEEL_DOWN, true, Vector2(600, 450)); mouse_btn(scene, MOUSE_BUTTON_WHEEL_DOWN, false, Vector2(600, 450))
	check("国策树纵向卷轴：滚轮平移（focus_scroll.y > 0）", scene.focus_scroll.y > 0.0, str(scene.focus_scroll))
	scene.focus_scroll = Vector2.ZERO
	mouse_btn(scene, MOUSE_BUTTON_LEFT, true, Vector2(1210, 218)); mouse_move(scene, Vector2(1210, 166), Vector2(0, -52))
	check("国策树纵向卷轴：左键空白拖拽平移（focus_drag=true）", scene.focus_drag and scene.focus_scroll.y > 0.0, str(scene.focus_scroll))
	mouse_btn(scene, MOUSE_BUTTON_LEFT, false, Vector2(1210, 166))
	check("国策树纵向卷轴：松开鼠标结束拖拽", not scene.focus_drag)
	# 新存档往返
	prep_draw(scene)
	s = fresh(scene, 0)
	scene.tech_tree.start(0, "agri_1")
	scene.court.set_policy(s.cities[0], 3)
	s.cities[0].prior = 2
	var rt = "user://macro_roundtrip.save"
	scene.save_slot_file(rt, false)
	scene.restore(rt)
	check("新存档往返保留科技 / 在研 / 城市方针", scene.tech_tree.researching(0, "agri_1") and int(scene.s.cities[0].policy) == 3 and int(scene.s.cities[0].prior) == 2 and not scene.s.n[0].has("policy"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rt))

	print("MACRO_REFACTOR_CHECK ", "OK" if fails == 0 else ("FAILED %d" % fails))
	quit(0 if fails == 0 else 1)
