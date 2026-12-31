extends SceneTree
# 国策树引擎专项无头自检：national_focus.gd
# 覆盖：8 国 × 18 节点 = 144 国策静态结构 / 不重名 / 无悬空前置 / 无死循环 / 互斥双向对称 /
#       每国 2–3 条互斥分叉与 6 层深度 / 路线闭包可完成性 / 旧档补全 / 启动与推进 /
#       条件门控 / 奖励与持续修正 / 永久互斥锁死 / req_any 汇合 / 存档往返 /
#       枫丹古龙复权 / AI 性格挑选与 50 日持续推进。
# 用法：godot --headless --path <项目> --script res://tools/focus_tree_check.gd
var fails = 0
var passes = 0

func check(name, ok, detail=""):
	if ok:
		passes += 1
		print("  PASS ", name, ("  " + detail) if detail != "" else "")
	else:
		fails += 1
		print("  FAIL ", name, "  ", detail)

func _initialize():
	call_deferred("_run")

func approx(a, b, eps=0.0001):
	return absf(float(a) - float(b)) <= eps

func _log_has(s, sub):
	for line in s.get("logbook", []):
		if str(line).contains(sub):
			return true
	return false

func _focus_units(scene, f):
	var out = []
	for u in scene.s.units:
		if u.f == f and u.hp > 0 and bool(u.get("focus_unit", false)):
			out.append(u)
	return out

func _find_tag(scene, f, tag):
	for u in scene.s.units:
		if u.f == f and u.hp > 0 and bool(u.get("focus_unit", false)) and str(u.get("tag", "")) == tag:
			return u
	return null

func _has_tag(scene, f, tag):
	return _find_tag(scene, f, tag) != null

# 启动国策并推进到完成（多给 1 秒避免浮点边界）；失败时打印原因并记一次 FAIL。
func finish_focus(eng, f, id, extra=1.0):
	var nd = eng.node(f, id)
	if nd.is_empty():
		check("启动 " + str(id), false, "未知节点")
		return false
	if not eng.start(f, id):
		check("启动 " + str(id), false, "start=false cond=%s lock=%s missing=%s" % [eng.cond_block(f, id), str(eng.locked_by_mutex(f, id)), str(eng.missing(f, id))])
		return false
	eng.advance(float(nd.days) * float(eng.DAY) + float(extra))
	return eng.has(f, id)

func _all_used(info, used):
	for k in info:
		if not used.has(str(k)):
			return false
	return true

func _all_in(keys, used):
	for k in keys:
		if not used.has(str(k)):
			return false
	return true

func _reachable(start, target, outs):
	var seen = {start: true}
	var q = [start]
	while not q.is_empty():
		var cur = q.pop_front()
		if cur == target:
			return true
		for nxt in outs.get(cur, []):
			if not seen.has(nxt):
				seen[nxt] = true
				q.append(nxt)
	return false

func _run():
	var t0 = Time.get_ticks_msec()
	var Focus = load("res://national_focus.gd")
	check("national_focus.gd 可加载", Focus != null)
	if Focus == null:
		print("FOCUS_TREE_CHECK FAILED")
		quit(1)
		return
	var eng = Focus.new()
	_static_checks(eng)

	# ==================== 运行时：绑定与基础 API ====================
	print("== 二、运行时：绑定、旧档字段补全与基础 API ==")
	var packed = load("res://main.tscn")
	if packed == null:
		check("main.tscn 可加载", false, "主场景加载失败（请确认主工程脚本均可解析后重试）")
		print("FOCUS_TREE_CHECK FAILED %d" % fails)
		quit(1)
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.set_process_input(false)
	scene.id = 0
	scene.length_id = 1
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	var s = scene.s
	eng.bind(scene)
	var fields_ok = true
	for f in 8:
		var a = s.n[f]
		if not a.has("focus_done") or typeof(a.focus_done) != TYPE_ARRAY or a.focus_done.size() != 0:
			fields_ok = false
		if not a.has("focus_id") or str(a.focus_id) != "":
			fields_ok = false
		if not a.has("focus_clock") or not is_zero_approx(float(a.focus_clock)):
			fields_ok = false
	check("bind 后 8 国均具备 focus_done / focus_id / focus_clock 初始字段", fields_ok)
	check("全局国策标记表 focus_flags 已建立", s.has("focus_flags") and typeof(s.focus_flags) == TYPE_DICTIONARY)
	check("tree_for(0) 返回 18 节点、非法势力返回空数组", eng.tree_for(0).size() == 18 and eng.tree_for(99).is_empty() and eng.tree_for(-1).is_empty())
	check("node(f,id) 跨势力隔离", str(eng.node(0, "mond_l1").get("name", "")) == "清泉与风车田" and eng.node(0, "liy_l1").is_empty() and eng.node(1, "mond_l1").is_empty())
	check("has / count / current / route_of 初始为空", not eng.has(0, "mond_l1") and eng.count(0) == 0 and eng.current(0).is_empty() and eng.route_of(0) == 0)
	check("can_start 根节点三翼并行可用、缺前置不可用", eng.can_start(0, "mond_l1") and eng.can_start(0, "mond_c0") and eng.can_start(0, "mond_r1") and not eng.can_start(0, "mond_l2") and not eng.can_start(0, "mond_b1"))
	check("missing 返回缺失前置中文名", eng.missing(0, "mond_l2") == ["清泉与风车田"], str(eng.missing(0, "mond_l2")))
	check("can_start 对非法 id / 势力返回 false", not eng.can_start(0, "no_such_focus") and not eng.can_start(-1, "mond_l1") and not eng.can_start(8, "mond_l1"))
	check("mod 未完成时返回 0 / 自定义默认值，快捷乘区为 1.0", is_zero_approx(eng.mod(0, "food_mult")) and approx(eng.mod(0, "不存在的键", 7.5), 7.5) and approx(eng.food_mult(0), 1.0) and approx(eng.atk_mult(0), 1.0))
	check("available(0) 初始恰含 3 个并行根节点", eng.available(0).size() == 3 and "mond_l1" in eng.available(0) and "mond_c0" in eng.available(0) and "mond_r1" in eng.available(0), str(eng.available(0)))

	# ==================== 玩家单国策推进 ====================
	print("== 三、玩家推进：耗时、进度、奖励与持续修正（蒙德） ==")
	var r0 = s.n[0].r.duplicate()
	var ok_start = eng.start(0, "mond_l1")
	check("start 启动根国策「清泉与风车田」（2 日 = 60 秒）", ok_start and str(s.n[0].focus_id) == "mond_l1" and approx(float(s.n[0].focus_clock), 2.0 * eng.DAY), "clock=%.1f" % float(s.n[0].focus_clock))
	check("推进中 busy：progress=0 且不能并行再开国策", is_zero_approx(eng.progress(0)) and not eng.can_start(0, "mond_c0") and not eng.start(0, "mond_c0") and str(s.n[0].focus_id) == "mond_l1")
	check("start 不消耗金币（只推进时间）", approx(float(s.n[0].r[0]), float(r0[0])))
	eng.advance(eng.DAY)
	check("推进 1 日后进度 50% 且尚未完成", approx(eng.progress(0), 0.5, 0.001) and not eng.has(0, "mond_l1") and eng.days_left(0) == 1, "progress=%.3f" % eng.progress(0))
	check("未完成前持续修正不生效", is_zero_approx(eng.mod(0, "food_mult")))
	eng.advance(eng.DAY)
	check("耗尽 2 日后自动完成并入 focus_done", eng.has(0, "mond_l1") and str(s.n[0].focus_id) == "" and eng.count(0) == 1 and is_zero_approx(float(s.n[0].focus_clock)) and eng.current(0).is_empty(), str(s.n[0].focus_done))
	check("完成奖励结算：金币 +30、粮食 +60", approx(float(s.n[0].r[0]), float(r0[0]) + 30.0) and approx(float(s.n[0].r[1]), float(r0[1]) + 60.0), "gold=%.0f food=%.0f" % [float(s.n[0].r[0]), float(s.n[0].r[1])])
	check("持续修正在完成后生效：food_mult=0.12 / growth_mult=0.08 / mood_day=0.5", approx(eng.mod(0, "food_mult"), 0.12) and approx(eng.food_mult(0), 1.12) and approx(eng.growth_mult(0), 1.08) and approx(eng.mood_day(0), 0.5))
	check("完成写入世界纪事（含国策名与翼别）", _log_has(s, "国策完成 · 清泉与风车田（内政经济）"))
	check("完成后可继续启动同翼下一节点", eng.can_start(0, "mond_l2"))

	# ==================== 中轴三选一互斥 ====================
	print("== 四、中轴「⚔ 三选一」互斥分叉与永久锁死 ==")
	check("完成共同前置 mond_c0", finish_focus(eng, 0, "mond_c0"))
	check("完成共同前置 mond_c1", finish_focus(eng, 0, "mond_c1"))
	check("分叉前三条路线入口均可启动", eng.can_start(0, "mond_a1") and eng.can_start(0, "mond_b1") and eng.can_start(0, "mond_d1"))
	var miss_r5 = eng.missing(0, "mond_r5")
	check("req_any 未满足时 missing 同时提示必需前置与任一汇合", miss_r5.size() == 2 and miss_r5[0] == "风神巴巴托斯 · 千风颂歌" and str(miss_r5[1]).begins_with("任一完成："), str(miss_r5))
	check("终极国策在缺前置时不可启动", not eng.can_start(0, "mond_r5") and not eng.start(0, "mond_r5"))
	check("完成 ⚔ 千风自由联邦（路线 A 入口）", finish_focus(eng, 0, "mond_a1"))
	check("互斥锁死：B / D 两路入口与后续节点全部 locked", eng.locked_by_mutex(0, "mond_b1") and eng.locked_by_mutex(0, "mond_b2") and eng.locked_by_mutex(0, "mond_d1") and eng.locked_by_mutex(0, "mond_d2"))
	check("被互斥锁死的国策不可启动且不产生副作用", not eng.can_start(0, "mond_b1") and not eng.start(0, "mond_b1") and not eng.can_start(0, "mond_d1") and str(s.n[0].focus_id) == "" and not eng.has(0, "mond_b1"))
	check("已选路线后续节点不被锁、入口节点本身不算被锁", not eng.locked_by_mutex(0, "mond_a2") and not eng.locked_by_mutex(0, "mond_a1") and eng.can_start(0, "mond_a2") == false)
	check("路线 A 入口解锁标记 mond_route_fed（归属蒙德）", eng.has_flag("mond_route_fed") and eng.flag(0, "mond_route_fed") and not eng.flag(1, "mond_route_fed") and int(s.focus_flags.get("mond_route_fed", -1)) == 0)
	check("all_affinity=8 提升与各国关系", int(s.relations.get(scene.pair(0, 1), 0)) >= 8, "rel=%s" % str(s.relations.get(scene.pair(0, 1), 0)))
	check("mod 累计：diplo_mult = 0.10+0.08+0.25 = 0.43", approx(eng.mod(0, "diplo_mult"), 0.43) and approx(eng.diplo_mult(0), 1.43), "diplo=%.2f" % eng.mod(0, "diplo_mult"))
	check("min_allies=2 门控：无盟友时「七国风语议会」被拦截", eng.cond_block(0, "mond_a2") == "需要至少 2 个盟友（当前 0 个）" and not eng.can_start(0, "mond_a2") and not eng.start(0, "mond_a2"), eng.cond_block(0, "mond_a2"))
	s.n[1].ally = true
	s.n[2].ally = true
	check("与 2 国结盟（文明联合）后 ally_count=2、条件解除", eng.ally_count(0) == 2 and eng.cond_block(0, "mond_a2") == "" and eng.can_start(0, "mond_a2"), "ally=%d" % eng.ally_count(0))
	var cs_before = int(s.crystals)
	var star_before = float(s.starlight)
	check("完成路线 A 终点「七国风语议会」", finish_focus(eng, 0, "mond_a2"))
	check("路线 A 终点奖励：结晶 +3、星辉 +70、解锁 mond_federation", int(s.crystals) == cs_before + 3 and approx(float(s.starlight), star_before + 70.0, 0.01) and eng.has_flag("mond_federation"), "crystals=%d star=%.0f" % [int(s.crystals), float(s.starlight)])
	check("星辉跨过 100 触发命之座 C1", int(s.constellation) >= 1 and float(s.starlight) >= 100.0, "star=%.0f C%d" % [float(s.starlight), int(s.constellation)])
	check("all_affinity=10 继续叠加与各国关系", int(s.relations.get(scene.pair(0, 1), 0)) >= 18, "rel=%s" % str(s.relations.get(scene.pair(0, 1), 0)))
	check("route_of(0)=1 且互斥锁死保持永久", eng.route_of(0) == 1 and eng.locked_by_mutex(0, "mond_b1") and eng.locked_by_mutex(0, "mond_d2"))
	check("flags_of(0) 含已解锁标记且尚未含终极标记", "mond_route_fed" in eng.flags_of(0) and "mond_federation" in eng.flags_of(0) and not ("mond_ultimate" in eng.flags_of(0)), str(eng.flags_of(0)))

	# ==================== 右翼长链、req_any、终极 ====================
	print("== 五、右翼长链、req_any 汇合、条件门控与终极国策 ==")
	check("完成右侧 R1 制式整编", finish_focus(eng, 0, "mond_r1"))
	var elites_before = _focus_units(scene, 0).size()
	check("完成 R2 剑术操典：生成 1 名精锐「西风剑士」", finish_focus(eng, 0, "mond_r2") and _focus_units(scene, 0).size() == elites_before + 1 and _has_tag(scene, 0, "西风剑士"))
	check("完成 R3 西风精锐：再生成 2 名「西风疾行精锐」并解锁 mond_elite", finish_focus(eng, 0, "mond_r3") and _focus_units(scene, 0).size() == elites_before + 3 and _has_tag(scene, 0, "西风疾行精锐") and eng.has_flag("mond_elite"))
	var e1 = _find_tag(scene, 0, "西风疾行精锐")
	check("国策精锐属性：elite / veteran / 元素 0 / 视野 / Lv.5 / 满血", e1 != null and bool(e1.get("elite", false)) and bool(e1.get("veteran", false)) and int(e1.get("element", -1)) == 0 and bool(e1.vision) and approx(float(e1.hp), float(e1.maxhp)) and int(e1.get("level", 1)) >= 5, "")
	cs_before = int(s.crystals)
	star_before = float(s.starlight)
	check("完成 R4 风神巴巴托斯：结晶 +5、星辉 +80、解锁 mond_archon", finish_focus(eng, 0, "mond_r4") and int(s.crystals) == cs_before + 5 and approx(float(s.starlight), star_before + 80.0, 0.01) and eng.has_flag("mond_archon"))
	check("A2 完成后 req_any 汇合满足：missing(mond_r5) 为空", eng.missing(0, "mond_r5").is_empty(), str(eng.missing(0, "mond_r5")))
	check("min_era=3 未满足：cond_block 给出中文提示并拦截", eng.cond_block(0, "mond_r5") == "需要进入「最后准备」（当前「和平年代」）" and not eng.can_start(0, "mond_r5") and not eng.start(0, "mond_r5"), eng.cond_block(0, "mond_r5"))
	s.era = 3
	check("进入第 3 幕「最后准备」后条件解除", eng.cond_block(0, "mond_r5") == "" and eng.can_start(0, "mond_r5"))
	s.abyss = 40.0
	scene.story.update_abyss_tier(false)
	elites_before = _focus_units(scene, 0).size()
	cs_before = int(s.crystals)
	star_before = float(s.starlight)
	var ab_before = float(s.abyss)
	check("完成终极国策「自由之风的终局远征」", finish_focus(eng, 0, "mond_r5"))
	check("终极奖励：生成 3 名「四风终焉骑士」", _focus_units(scene, 0).size() == elites_before + 3 and _has_tag(scene, 0, "四风终焉骑士"))
	check("终极奖励：结晶 +6、星辉 +150、解锁 mond_ultimate", int(s.crystals) == cs_before + 6 and approx(float(s.starlight), star_before + 150.0, 0.01) and eng.has_flag("mond_ultimate"), "crystals=%d star=%.0f" % [int(s.crystals), float(s.starlight)])
	check("终极奖励：abyss_delta=-4 生效（无下限截断）", float(s.abyss) <= ab_before - 4.0 + 0.01 and float(s.abyss) >= 0.0, "%.1f -> %.1f" % [ab_before, float(s.abyss)])
	check("玩家共完成 10 个国策（左1 中4 右5），其余 8 个被互斥永久锁死", eng.count(0) == 10 and eng.locked_by_mutex(0, "mond_b1") and eng.locked_by_mutex(0, "mond_b2") and eng.locked_by_mutex(0, "mond_d1") and eng.locked_by_mutex(0, "mond_d2"), "done=%d %s" % [eng.count(0), str(s.n[0].focus_done)])

	# ==================== 持续修正 mod 与快捷汇总 ====================
	print("== 六、持续修正 mod 与全套快捷汇总 ==")
	var sum_map = {}
	for nd in eng.tree_for(0):
		if eng.has(0, nd.id):
			for k in nd.effects:
				sum_map[k] = float(sum_map.get(k, 0.0)) + float(nd.effects[k])
	var mod_ok = true
	for k in eng.MOD_INFO:
		var want = float(sum_map.get(k, 0.0))
		if not approx(eng.mod(0, k), want):
			mod_ok = false
	check("mod(0,key) 对全部 %d 个修正键等于已完成国策 effects 之和" % eng.MOD_INFO.size(), mod_ok)
	check("快捷乘区方法 = 1 + mod（经济 / 军事 / 外交 / 神明）", approx(eng.gold_mult(0), 1.0 + eng.mod(0, "gold_mult")) and approx(eng.food_mult(0), 1.0 + eng.mod(0, "food_mult")) and approx(eng.build_speed(0), 1.0 + eng.mod(0, "build_speed")) and approx(eng.research_mult(0), 1.0 + eng.mod(0, "research_mult")) and approx(eng.trade_mult(0), 1.0 + eng.mod(0, "trade_mult")) and approx(eng.atk_mult(0), 1.0 + eng.mod(0, "atk_mult")) and approx(eng.def_mult(0), 1.0 + eng.mod(0, "def_mult")) and approx(eng.hp_mult(0), 1.0 + eng.mod(0, "hp_mult")) and approx(eng.siege_mult(0), 1.0 + eng.mod(0, "siege_mult")) and approx(eng.speed_mult(0), 1.0 + eng.mod(0, "speed_mult")) and approx(eng.god_power(0), 1.0 + eng.mod(0, "god_power")) and approx(eng.hero_atk(0), 1.0 + eng.mod(0, "hero_atk")) and approx(eng.boss_dmg(0), 1.0 + eng.mod(0, "boss_dmg")))
	check("快捷平铺值 / 别名方法一致", approx(eng.tax_mult(0), eng.gold_mult(0)) and approx(eng.celestia_mult(0), eng.boss_dmg(0)) and approx(eng.reaction_mult(0), eng.elem_mult(0)) and approx(eng.defense_bonus(0), eng.mod(0, "defense_flat")) and approx(eng.mastery_bonus(0), eng.mod(0, "mastery_flat")) and eng.elite_cap(0) == 2 and eng.crystal_gain(0) == 0 and approx(eng.awaken_relief(0), 0.0) and approx(eng.threat_relief(0), 0.10), "")
	check("蒙德 10 国策关键汇总数值精确", approx(eng.atk_mult(0), 1.30) and approx(eng.def_mult(0), 1.18) and approx(eng.hp_mult(0), 1.10) and approx(eng.god_power(0), 1.40) and approx(eng.boss_dmg(0), 1.25) and approx(eng.diplo_mult(0), 1.63) and approx(eng.food_mult(0), 1.12) and eng.elite_cap(0) == 2 and approx(eng.defense_bonus(0), 6.0), "atk=%.2f def=%.2f hp=%.2f god=%.2f boss=%.2f diplo=%.2f" % [eng.atk_mult(0), eng.def_mult(0), eng.hp_mult(0), eng.god_power(0), eng.boss_dmg(0), eng.diplo_mult(0)])
	var es = eng.eco_summary(0)
	var ws = eng.war_summary(0)
	var ds = eng.diplo_summary(0)
	var gs = eng.god_summary(0)
	check("四类摘要字典字段齐全且与快捷方法一致", es.size() == 11 and ws.size() == 15 and ds.size() == 7 and gs.size() == 7 and approx(es.gold_mult, eng.gold_mult(0)) and approx(ws.atk_mult, eng.atk_mult(0)) and approx(ws.elite_cap, eng.elite_cap(0)) and approx(ds.diplo_mult, eng.diplo_mult(0)) and approx(gs.boss_dmg, eng.boss_dmg(0)) and approx(ws.ally_atk, eng.ally_atk(0)), "%d/%d/%d/%d" % [es.size(), ws.size(), ds.size(), gs.size()])

	# ==================== 存档往返 ====================
	print("== 七、存档往返与旧档无损补全 ==")
	check("启动 mond_l2", eng.start(0, "mond_l2"))
	eng.advance(eng.DAY)
	check("存档前 mond_l2 进行中（进度 50%）", approx(eng.progress(0), 0.5, 0.001))
	var save_done_size = int(s.n[0].focus_done.size())
	var save_done = s.n[0].focus_done.duplicate()
	var save_crystals = int(s.crystals)
	var save_star = float(s.starlight)
	var save_flags_size = int(s.focus_flags.size())
	var pth = "user://focus_tree_roundtrip.save"
	scene.save_slot_file(pth, false)
	scene.restore(pth)
	scene.set_process(false)
	s = scene.s
	eng.bind(scene)
	check("读档后国策进度 / 进行中国策 / 剩余时间完整恢复", eng.done(0).size() == save_done_size and eng.done(0) == save_done and str(s.n[0].focus_id) == "mond_l2" and approx(float(s.n[0].focus_clock), eng.DAY, 0.01) and approx(eng.progress(0), 0.5, 0.001), "id=%s clock=%.1f" % [str(s.n[0].focus_id), float(s.n[0].focus_clock)])
	check("读档后资源与国策标记完整恢复", int(s.crystals) == save_crystals and approx(float(s.starlight), save_star, 0.01) and eng.has_flag("mond_ultimate") and eng.has_flag("mond_federation") and s.focus_flags.size() == save_flags_size)
	eng.advance(eng.DAY + 1.0)
	check("读档后可继续推进并完成 mond_l2（共 11 个国策）", eng.has(0, "mond_l2") and eng.count(0) == 11 and str(s.n[0].focus_id) == "", "done=%d" % eng.count(0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pth))
	# 旧档兼容：缺字段 / 脏数据 / 合法进度保留
	for f in range(1, 8):
		s.n[f].focus_done = []
		s.n[f].focus_id = ""
		s.n[f].focus_clock = 0.0
	s.n[4].erase("focus_done")
	s.n[4].erase("focus_id")
	s.n[4].erase("focus_clock")
	eng.ensure_nation(4)
	check("旧档缺字段：ensure_nation 自动补全默认值", s.n[4].has("focus_done") and typeof(s.n[4].focus_done) == TYPE_ARRAY and s.n[4].focus_done.is_empty() and str(s.n[4].focus_id) == "" and is_zero_approx(float(s.n[4].focus_clock)))
	s.n[5].focus_done = ["bad_id", "nat_l1", "nat_l1", 123]
	s.n[5].focus_id = "nope"
	s.n[5].focus_clock = -9.0
	eng.ensure_nation(5)
	check("旧档脏数据：清理非法 / 重复 / 跨势力 id 并保留合法项", s.n[5].focus_done == ["nat_l1"] and str(s.n[5].focus_id) == "" and is_zero_approx(float(s.n[5].focus_clock)), str(s.n[5].focus_done))
	s.n[6].focus_done = ["snez_l1"]
	s.n[6].focus_id = "snez_l2"
	s.n[6].focus_clock = 15.0
	eng.ensure_nation(6)
	var keep_ok = s.n[6].focus_done == ["snez_l1"] and str(s.n[6].focus_id) == "snez_l2" and approx(float(s.n[6].focus_clock), 15.0)
	s.n[6].focus_clock = 99999.0
	eng.ensure_nation(6)
	var clamp_ok = approx(float(s.n[6].focus_clock), 2.0 * eng.DAY)
	s.n[6].focus_clock = 0.0
	eng.ensure_nation(6)
	var fresh_ok = approx(float(s.n[6].focus_clock), 2.0 * eng.DAY)
	check("旧档无损：合法进度原样保留、超限收敛、零时钟按新启动补满", keep_ok and clamp_ok and fresh_ok, "keep=%s clamp=%s fresh=%s" % [str(keep_ok), str(clamp_ok), str(fresh_ok)])
	for f in range(1, 8):
		s.n[f].focus_done = []
		s.n[f].focus_id = ""
		s.n[f].focus_clock = 0.0
	s.focus_flags = null
	eng.bind(scene)
	check("focus_flags 非法类型在 bind 时自动修复为字典", s.has("focus_flags") and typeof(s.focus_flags) == TYPE_DICTIONARY)
	check("未成局 / 非法势力 ensure_nation 安全返回", _safe_ensure(eng))

	# ==================== 额外条件校验 ====================
	print("== 八、额外条件 cond_block 全类型校验 ==")
	s.era = 0
	for f in range(1, 8):
		s.n[f].ally = false
	s.friends = []
	s.memories = 0
	check("无条件节点 cond_block 为空", eng.cond_block(0, "mond_l1") == "" and eng.cond_block(0, "mond_b1") == "" and eng.cond_block(0, "mond_c0") == "" and eng.cond_block(0, "mond_d2") == "" and eng.cond_block(0, "mond_r4") == "")
	check("min_allies：璃月 liy_a2 无盟友", eng.cond_block(1, "liy_a2") == "需要至少 2 个盟友（当前 0 个）", eng.cond_block(1, "liy_a2"))
	s.n[1].ally = true
	check("min_allies：1 个盟友仍不足", eng.cond_block(1, "liy_a2") == "需要至少 2 个盟友（当前 1 个）", eng.cond_block(1, "liy_a2"))
	s.friends.append(scene.pair(1, 2))
	check("min_allies：2 个盟友满足条件", eng.cond_block(1, "liy_a2") == "" and eng.ally_count(1) == 2, "ally=%d" % eng.ally_count(1))
	s.n[1].ally = false
	s.friends = []
	check("min_cities：纳塔 nat_b3 仅 3 城被拦截", eng.cond_block(5, "nat_b3") == "需要至少 4 座城市（当前 3 座）", eng.cond_block(5, "nat_b3"))
	var free_owner = int(s.cities[7].f)
	s.cities[7].f = 5
	check("min_cities：纳塔增至 4 城满足条件", eng.cond_block(5, "nat_b3") == "")
	s.cities[7].f = free_owner
	check("min_cities：星旅盟 sta_l5 无城时被拦截", eng.cond_block(7, "sta_l5") == "需要至少 2 座城市（当前 0 座）", eng.cond_block(7, "sta_l5"))
	check("min_tech：须弥 sum_a3 科技不足被拦截", eng.cond_block(3, "sum_a3") == "需要完成至少 6 项科技（当前 0 项）", eng.cond_block(3, "sum_a3"))
	var old_tech = s.n[3].tech_done.duplicate()
	s.n[3].tech_done = ["agri_1", "agri_2", "agri_3", "ind_1", "ind_2", "ind_3"]
	check("min_tech：完成 6 项科技满足条件", eng.cond_block(3, "sum_a3") == "")
	s.n[3].tech_done = old_tech
	check("min_era：稻妻 ina_b3 需进入第 2 幕", eng.cond_block(2, "ina_b3") == "需要进入「灾厄前兆」（当前「和平年代」）", eng.cond_block(2, "ina_b3"))
	s.era = 2
	check("min_era：进入第 2 幕后满足", eng.cond_block(2, "ina_b3") == "")
	s.era = 0
	check("min_memories：星旅盟 sta_b3 记忆碎片不足", eng.cond_block(7, "sta_b3") == "需要坎瑞亚记忆碎片 ≥ 2（当前 0）", eng.cond_block(7, "sta_b3"))
	s.memories = 2
	check("min_memories：记忆碎片 2 枚满足", eng.cond_block(7, "sta_b3") == "")
	s.memories = 0

	# ==================== AI 自动挑选与 50 日推进 ====================
	print("== 九、AI 性格挑选与 50 日持续推进 ==")
	for f in range(1, 8):
		s.n[f].focus_done = []
		s.n[f].focus_id = ""
		s.n[f].focus_clock = 0.0
		s.n[f].ally = false
	s.friends = []
	s.era = 0
	s.memories = 0
	var pick6 = eng.ai_pick(6)
	check("ai_pick(6)：至冬 AI 按性格挑选并启动合法国策", pick6 != "" and not eng.node(6, pick6).is_empty() and str(s.n[6].focus_id) == pick6, str(pick6))
	check("ai_pick 对国家正忙时返回空串", eng.ai_pick(6) == "")
	for f in range(1, 8):
		s.n[f].focus_done = []
		s.n[f].focus_id = ""
		s.n[f].focus_clock = 0.0
	var ai_gold_before = []
	for f in range(1, 8):
		ai_gold_before.append(float(s.n[f].r[0]))
	for d in 50:
		eng.advance(eng.DAY)
	var ai_counts = []
	var ai_ok = true
	var ai_route_ok = true
	var ai_mutex_ok = true
	var ai_res_ok = true
	var ai_wing_ok = true
	var ai_no_ult = true
	var ai_detail = ""
	for f in range(1, 8):
		var dn = eng.done(f)
		ai_counts.append(dn.size())
		ai_detail += "%s:%d%s " % [eng.NAMES[f], dn.size(), str(dn)]
		if dn.size() < 8:
			ai_ok = false
		var routes_seen = {}
		var wings_seen = {}
		for id in dn:
			var nd = eng.node(f, id)
			if nd.is_empty():
				ai_ok = false
				continue
			wings_seen[int(nd.get("wing", 0))] = true
			if int(nd.get("route", 0)) > 0:
				routes_seen[int(nd.route)] = true
			if int(nd.get("row", 0)) >= 5:
				ai_no_ult = false
		if routes_seen.size() > 1:
			ai_route_ok = false
		if wings_seen.size() < 3:
			ai_wing_ok = false
		for i in dn.size():
			for j in range(i + 1, dn.size()):
				if str(dn[j]) in eng.node(f, dn[i]).get("mutex", []):
					ai_mutex_ok = false
		if float(s.n[f].r[0]) <= float(ai_gold_before[f - 1]):
			ai_res_ok = false
	check("50 日后 7 个 AI 国家均完成 ≥ 8 个国策并持续推进", ai_ok, ai_detail)
	check("AI 每国只走一条互斥路线（route 分组唯一）", ai_route_ok)
	check("AI 已完成国策集合中不存在互斥对", ai_mutex_ok)
	check("AI 在 era=0 下受 min_era=3 限制未完成终极国策", ai_no_ult)
	check("AI 三翼均有推进（并行展开）", ai_wing_ok)
	check("AI 完成后奖励入账（国库黄金增长）", ai_res_ok)
	check("advance 不会替玩家自动挑选国策", eng.count(0) == 11 and str(s.n[0].focus_id) == "", "player done=%d" % eng.count(0))
	check("AI 完成写入世界纪事", _log_has(s, "完成国策「"))

	# ==================== 第二局：玩家枫丹 · 二选一与古龙复权 ====================
	print("== 十、第二局（玩家枫丹）：二选一互斥、古龙复权与 AI 调遣 ==")
	scene.id = 4
	scene.length_id = 1
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	s = scene.s
	var eng2 = Focus.new()
	eng2.bind(scene)
	check("新开局：玩家为枫丹且国策状态清空", int(s.who) == 4 and eng2.count(4) == 0 and str(s.n[4].focus_id) == "" and s.focus_flags.is_empty())
	check("枫丹树 18 节点且跨国隔离", eng2.tree_for(4).size() == 18 and not eng2.node(4, "fon_b1").is_empty() and eng2.node(4, "mond_l1").is_empty())
	check("完成 fon_c0 / fon_c1 共同前置", finish_focus(eng2, 4, "fon_c0") and finish_focus(eng2, 4, "fon_c1"))
	check("分叉前 A / B 两路入口均可启动", eng2.can_start(4, "fon_a1") and eng2.can_start(4, "fon_b1"))
	s.abyss = 50.0
	scene.story.update_abyss_tier(false)
	var dragon_before = scene.story.dragon_count()
	var ab_before2 = float(s.abyss)
	check("完成 ⚔ 律庭公义与古龙复权（路线 B 入口）", finish_focus(eng2, 4, "fon_b1"))
	check("二选一锁死：发条自动化霸权整条路线被锁", eng2.locked_by_mutex(4, "fon_a1") and eng2.locked_by_mutex(4, "fon_a2") and eng2.locked_by_mutex(4, "fon_a3") and not eng2.can_start(4, "fon_a1") and eng2.route_of(4) == 2)
	check("古龙路线 B 入口：与各国关系 +8 且解锁 fon_route_dragon", int(s.relations.get(scene.pair(4, 1), 0)) >= 8 and eng2.has_flag("fon_route_dragon") and eng2.flag(4, "fon_route_dragon"))
	check("完成 fon_b2 审判原始胎海（结晶 +4、解锁 fon_brine_sea）", finish_focus(eng2, 4, "fon_b2") and eng2.has_flag("fon_brine_sea"))
	check("min_era=1 门控：fon_b3 在 era=0 被拦截", eng2.cond_block(4, "fon_b3") == "需要进入「列国纷争」（当前「和平年代」）" and not eng2.can_start(4, "fon_b3"), eng2.cond_block(4, "fon_b3"))
	check("fon_b3 前置链完整（missing 为空）", eng2.missing(4, "fon_b3").is_empty(), str(eng2.missing(4, "fon_b3")))
	s.era = 1
	var cs_before2 = int(s.crystals)
	check("进入第 1 幕后 fon_b3 可启动并完成「归还古龙大权 · 无神之世」", eng2.cond_block(4, "fon_b3") == "" and finish_focus(eng2, 4, "fon_b3"))
	check("古龙复权：水神之心归还古龙（gnosis[4]=9，古龙印记 +1）", bool(s.dragon[4]) and int(s.gnosis[4]) == 9 and scene.story.dragon_count() == dragon_before + 1, "gnosis=%s dragon=%s" % [str(s.gnosis[4]), str(s.dragon[4])])
	check("古龙复权：深渊 -22（b1 -4 / b2 -6 / 归还 -12）且无下限截断", float(s.abyss) <= ab_before2 - 22.0 + 0.01 and float(s.abyss) >= 0.0, "%.1f -> %.1f" % [ab_before2, float(s.abyss)])
	check("古龙复权：记忆碎片 +1、结晶 +5、解锁 fon_no_god_age", int(s.memories) >= 1 and int(s.crystals) >= cs_before2 + 5 and eng2.has_flag("fon_no_god_age") and eng2.flag(4, "fon_no_god_age"), "mem=%d crystals=%d" % [int(s.memories), int(s.crystals)])
	check("枫丹 5 个已完成国策与修正累计（abyss_resist 0.14 / awaken_slow 0.10 / god_power 1.43 / elem_mult 1.25）", eng2.count(4) == 5 and approx(eng2.mod(4, "abyss_resist"), 0.14) and approx(eng2.awaken_relief(4), 0.10) and approx(eng2.god_power(4), 1.43) and approx(eng2.elem_mult(4), 1.25), "abyss_resist=%.2f god=%.2f elem=%.2f" % [eng2.mod(4, "abyss_resist"), eng2.god_power(4), eng2.elem_mult(4)])
	check("锁死的发条路线在完成 B 路线后依然永久锁死", eng2.locked_by_mutex(4, "fon_a1") and eng2.locked_by_mutex(4, "fon_a3") and eng2.route_of(4) == 2)
	# 清空蒙德 AI 当前状态后单独验证 ai_pick（此前枫丹推进期间 AI 蒙德已自动运转）
	s.n[0].focus_done = []
	s.n[0].focus_id = ""
	s.n[0].focus_clock = 0.0
	var gold_ai_before = float(s.n[0].r[0])
	var pick0 = eng2.ai_pick(0)
	check("第二局 ai_pick(0)：蒙德 AI 挑选并启动本国国策", pick0 != "" and str(pick0).begins_with("mond_") and str(s.n[0].focus_id) == pick0, str(pick0))
	if pick0 != "":
		eng2.advance(float(eng2.node(0, pick0).get("days", 2)) * float(eng2.DAY) + 1.0)
	check("AI 选中的国策随时间推进完成并结算奖励", pick0 != "" and eng2.has(0, pick0) and float(s.n[0].r[0]) > gold_ai_before, "done=%d gold=%.0f" % [eng2.count(0), float(s.n[0].r[0])])

	var ms = Time.get_ticks_msec() - t0
	print("")
	print("汇总：通过 %d 项，失败 %d 项，耗时 %d ms" % [passes, fails, ms])
	if fails == 0:
		print("FOCUS_TREE_CHECK OK")
		quit(0)
	else:
		print("FOCUS_TREE_CHECK FAILED %d" % fails)
		quit(1)

func _safe_ensure(eng):
	var ok = true
	eng.ensure_nation(-1)
	eng.ensure_nation(8)
	eng.ensure_nation(99)
	return ok and str(eng.g.s.n[0].focus_id) == ""

func _static_checks(eng):
	print("== 一、静态结构：8 国 × 18 节点 = 144 国策 ==")
	var trees = eng.TREES
	check("国策树共 8 个势力", trees.size() == 8 and eng.NATION_COUNT == 8 and eng.NAMES.size() == 8)
	var total = 0
	var ids = {}
	var names = {}
	var dup_ids = []
	var dup_names = []
	var used_mod = {}
	var used_reward = {}
	var used_cond = {}
	var wc_total_ok = true
	var detail_lines = []
	for f in 8:
		var nodes = trees[f]
		total += nodes.size()
		check("%s 专属国策 18 个" % eng.NAMES[f], nodes.size() == 18, str(nodes.size()))
		var by_id = {}
		for nd in nodes:
			var nid = str(nd.get("id", ""))
			if ids.has(nid):
				dup_ids.append(nid)
			ids[nid] = f
			var nm = str(nd.get("name", ""))
			if names.has(nm):
				dup_names.append(nm)
			names[nm] = f
			by_id[nid] = nd
		var wing_cnt = [0, 0, 0]
		var rows = {}
		var cols = {}
		var routes = {}
		var route_nodes = []
		var cond_nodes = 0
		var entry_ok = true
		var field_ok = true
		var effect_ok = true
		var reward_ok = true
		var ref_ok = true
		var row_ok = true
		var sym_ok = true
		for nd in nodes:
			var nid = str(nd.get("id", ""))
			for key in ["id", "name", "wing", "col", "row", "days", "req", "req_any", "mutex", "cond", "tag", "icon", "desc", "flavor", "effects", "on_complete", "route"]:
				if not nd.has(key):
					field_ok = false
			if str(nd.get("tag", "")) == "" or str(nd.get("icon", "")) == "" or str(nd.get("desc", "")) == "" or str(nd.get("flavor", "")) == "":
				field_ok = false
			var wing = int(nd.get("wing", -1))
			var col = int(nd.get("col", -1))
			var row = int(nd.get("row", -1))
			var days = float(nd.get("days", 0))
			if wing < 0 or wing > 2:
				field_ok = false
			if col < 0 or col > 6:
				field_ok = false
			if row < 0 or row > 5:
				field_ok = false
			if days < 2.0 or days > 5.0:
				field_ok = false
			if typeof(nd.get("req")) != TYPE_ARRAY or typeof(nd.get("req_any")) != TYPE_ARRAY or typeof(nd.get("mutex")) != TYPE_ARRAY:
				field_ok = false
			if typeof(nd.get("cond")) != TYPE_DICTIONARY or typeof(nd.get("effects")) != TYPE_DICTIONARY or typeof(nd.get("on_complete")) != TYPE_DICTIONARY:
				field_ok = false
			wing_cnt[clampi(wing, 0, 2)] += 1
			rows[row] = true
			cols[col] = true
			var eff = nd.get("effects", {})
			if typeof(eff) != TYPE_DICTIONARY or eff.is_empty():
				effect_ok = false
			else:
				for k in eff:
					used_mod[str(k)] = int(used_mod.get(str(k), 0)) + 1
					if not eng.MOD_INFO.has(str(k)):
						effect_ok = false
					if not (typeof(eff[k]) in [TYPE_INT, TYPE_FLOAT]):
						effect_ok = false
			var oc = nd.get("on_complete", {})
			if typeof(oc) != TYPE_DICTIONARY or oc.is_empty():
				reward_ok = false
			else:
				for k in oc:
					used_reward[str(k)] = int(used_reward.get(str(k), 0)) + 1
					if not (str(k) in eng.REWARD_KEYS):
						reward_ok = false
			var cond = nd.get("cond", {})
			if typeof(cond) == TYPE_DICTIONARY and not cond.is_empty():
				cond_nodes += 1
				for k in cond:
					used_cond[str(k)] = int(used_cond.get(str(k), 0)) + 1
					if not (str(k) in eng.COND_KEYS):
						field_ok = false
			for r in nd.get("req", []):
				var rid = str(r)
				if not by_id.has(rid) or rid == nid:
					ref_ok = false
				elif int(by_id[rid].row) >= row:
					row_ok = false
			for r in nd.get("req_any", []):
				var rid = str(r)
				if not by_id.has(rid) or rid == nid:
					ref_ok = false
				elif int(by_id[rid].row) >= row:
					row_ok = false
			for m in nd.get("mutex", []):
				var mid = str(m)
				if not by_id.has(mid) or mid == nid:
					sym_ok = false
				else:
					var other = by_id[mid]
					if not (nid in other.get("mutex", [])):
						sym_ok = false
					if int(other.get("route", 0)) == int(nd.get("route", 0)):
						sym_ok = false
					if int(other.get("route", 0)) <= 0 or int(nd.get("route", 0)) <= 0:
						sym_ok = false
			var rt = int(nd.get("route", 0))
			if rt > 0:
				route_nodes.append(nd)
				if not routes.has(rt):
					routes[rt] = []
				routes[rt].append(nd)
		if not (wing_cnt[0] >= 4 and wing_cnt[0] <= 5 and wing_cnt[1] >= 7 and wing_cnt[1] <= 8 and wing_cnt[2] >= 5 and wing_cnt[2] <= 6):
			wc_total_ok = false
		check("  %s 字段 / 类型 / 取值范围合法" % eng.NAMES[f], field_ok)
		check("  %s 三翼节点数符合 左4-5 / 中7-8 / 右5-6" % eng.NAMES[f], wing_cnt[0] >= 4 and wing_cnt[0] <= 5 and wing_cnt[1] >= 7 and wing_cnt[1] <= 8 and wing_cnt[2] >= 5 and wing_cnt[2] <= 6, "左%d 中%d 右%d" % [wing_cnt[0], wing_cnt[1], wing_cnt[2]])
		check("  %s 覆盖 6 层深度 row0..5 与 7 横列 col0..6" % eng.NAMES[f], rows.size() == 6 and cols.size() == 7, "rows=%d cols=%d" % [rows.size(), cols.size()])
		check("  %s 前置无悬空、无自引用" % eng.NAMES[f], ref_ok)
		check("  %s 前置严格位于更上层（天然无环）" % eng.NAMES[f], row_ok)
		check("  %s mutex 双向对称且只跨互斥路线" % eng.NAMES[f], sym_ok)
		check("  %s effects 键全部在 MOD_INFO 中" % eng.NAMES[f], effect_ok)
		check("  %s on_complete 键全部受支持" % eng.NAMES[f], reward_ok)
		var route_ids = routes.keys()
		route_ids.sort()
		check("  %s 至少存在 2 条互斥历史走向" % eng.NAMES[f], route_ids.size() >= 2, str(route_ids))
		var entries = {}
		for rt in route_ids:
			var entry = routes[rt][0]
			for nd in routes[rt]:
				if int(nd.row) < int(entry.row) or (int(nd.row) == int(entry.row) and int(nd.col) < int(entry.col)):
					entry = nd
			entries[rt] = entry
			if not str(entry.name).begins_with("⚔ "):
				entry_ok = false
		var entries_mutex = true
		for i in route_ids.size():
			for j in range(i + 1, route_ids.size()):
				var a = entries[route_ids[i]]
				var b = entries[route_ids[j]]
				if not (str(b.id) in a.mutex) or not (str(a.id) in b.mutex):
					entries_mutex = false
		check("  %s 各路线分流入口带「⚔」且两两互斥" % eng.NAMES[f], entry_ok and entries_mutex)
		var pairs = 0
		for nd in route_nodes:
			for m in nd.get("mutex", []):
				if str(nd.id) < str(m):
					pairs += 1
		check("  %s 至少存在 2 对互斥国策（实际 %d 对）" % [eng.NAMES[f], pairs], pairs >= 2)
		check("  %s 含额外条件节点（实际 %d 个）" % [eng.NAMES[f], cond_nodes], cond_nodes >= 3)
		# Kahn 拓扑排序：req 与 req_any 合并为前置边
		var indeg = {}
		var outs = {}
		for nd in nodes:
			indeg[str(nd.id)] = 0
			outs[str(nd.id)] = []
		for nd in nodes:
			var pres = {}
			for r in nd.get("req", []):
				pres[str(r)] = true
			for r in nd.get("req_any", []):
				pres[str(r)] = true
			for p in pres:
				if by_id.has(p):
					outs[p].append(str(nd.id))
					indeg[str(nd.id)] = int(indeg[str(nd.id)]) + 1
		var q = []
		for nd in nodes:
			if int(indeg[str(nd.id)]) == 0:
				q.append(str(nd.id))
		var visited = 0
		while not q.is_empty():
			var cur = q.pop_front()
			visited += 1
			for nxt in outs[cur]:
				indeg[nxt] = int(indeg[nxt]) - 1
				if int(indeg[nxt]) == 0:
					q.append(nxt)
		check("  %s 前置图无死循环（Kahn 拓扑排序 %d/%d）" % [eng.NAMES[f], visited, nodes.size()], visited == nodes.size())
		var reach = {}
		var rq = []
		for nd in nodes:
			if nd.get("req", []).is_empty() and nd.get("req_any", []).is_empty():
				reach[str(nd.id)] = true
				rq.append(str(nd.id))
		while not rq.is_empty():
			var cur = rq.pop_front()
			for nxt in outs[cur]:
				if not reach.has(nxt):
					reach[nxt] = true
					rq.append(nxt)
		check("  %s 全部节点可从根节点到达（%d/%d）" % [eng.NAMES[f], reach.size(), nodes.size()], reach.size() == nodes.size())
		# 互斥节点不得互为祖先 / 后代，否则选一即永久卡死路线
		var ancestor_ok = true
		for nd in nodes:
			for m in nd.get("mutex", []):
				if _reachable(str(m), str(nd.id), outs) or _reachable(str(nd.id), str(m), outs):
					ancestor_ok = false
		check("  %s 互斥节点不互为前置（无路线死锁）" % eng.NAMES[f], ancestor_ok)
		# 每条路线单独选择时的最大可完成闭包
		var closure_ok = true
		var expect = 0
		for rt in route_ids:
			var done_set = {}
			var changed = true
			while changed:
				changed = false
				for nd in nodes:
					var nid = str(nd.id)
					if done_set.has(nid):
						continue
					var nrt = int(nd.get("route", 0))
					if nrt > 0 and nrt != int(rt):
						continue
					var blocked = false
					for m in nd.get("mutex", []):
						if done_set.has(str(m)):
							blocked = true
							break
					if blocked:
						continue
					var ok_req = true
					for r in nd.get("req", []):
						if not done_set.has(str(r)):
							ok_req = false
							break
					if not ok_req:
						continue
					var any = nd.get("req_any", [])
					if not any.is_empty():
						var any_ok = false
						for r in any:
							if done_set.has(str(r)):
								any_ok = true
								break
						if not any_ok:
							continue
					done_set[nid] = true
					changed = true
			var other = 0
			for nd in route_nodes:
				if int(nd.route) != int(rt):
					other += 1
			expect = nodes.size() - other
			if done_set.size() != expect:
				closure_ok = false
		check("  %s 任选一条路线均可走完全部非互斥节点（%d 个）" % [eng.NAMES[f], expect], closure_ok, "expect=%d" % expect)
		detail_lines.append("%s：左%d/中%d/右%d，互斥路线%d条，互斥对%d，条件节点%d，单局最多完成%d" % [eng.NAMES[f], wing_cnt[0], wing_cnt[1], wing_cnt[2], route_ids.size(), pairs, cond_nodes, expect])
	check("总计 144 个国策节点", total == 144, str(total))
	check("144 个国策 ID 全局唯一", dup_ids.is_empty() and ids.size() == 144, str(dup_ids))
	check("144 个国策名称全局不重名", dup_names.is_empty() and names.size() == 144, str(dup_names))
	check("三翼节点数范围覆盖全部 8 国", wc_total_ok)
	check("全部 %d 个 MOD_INFO 修正键均有国策使用" % eng.MOD_INFO.size(), _all_used(eng.MOD_INFO, used_mod), str(used_mod.size()) + " used")
	check("全部 %d 个 on_complete 奖励键均有使用" % eng.REWARD_KEYS.size(), _all_in(eng.REWARD_KEYS, used_reward), str(used_reward.keys()))
	check("四类示例条件 min_cities / min_era / min_allies / min_tech 均被使用（另含 min_memories）", used_cond.has("min_cities") and used_cond.has("min_era") and used_cond.has("min_allies") and used_cond.has("min_tech") and used_cond.has("min_memories"), str(used_cond))
	for ln in detail_lines:
		print("    · " + ln)
