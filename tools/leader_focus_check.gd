extends SceneTree
# 整合路 A 专项无头回归测试：
#   一、领导者（七神 / 降临者）无双强化：2000/2200 生命、基础防御 +18、脱战 +48/s 回血、击杀续命、
#       凡俗减伤（×0.30 且单次 ≤ 2.5% 最大生命）、绝境神佑（45 秒冷却 / 35% 护盾 / 1.2 秒无敌 / 140px 击退眩晕）、普攻顺劈 +25% 范围扇角与杂兵 ×1.6、旧档 ensure_leaders。
#   二、33 节点科技树（每国 30 公共 + 3 专属）与文明 6 尤里卡（-40% 费用/耗时，在研中触发立即推进）。
#   三、144 节点国策树（national_focus / focus_tree 适配器）：bind / tick / housekeep、focus.mod 接入、on_complete 一次性奖励（资源 / 精锐 / 记忆碎片 / 好感）。
# 用法：godot --headless --path <项目> --script res://tools/leader_focus_check.gd
var fails=0

func check(name,ok,detail=""):
	if ok:print("  PASS ",name," ",detail)
	else:
		fails+=1
		print("  FAIL ",name," ",detail)

func _initialize():
	call_deferred("_run")

func fresh(scene,faction=0,length_id=0):
	scene.set_process(false)
	scene.set_process_input(false)
	scene.screen="map"
	scene.id=clampi(faction,0,7)
	scene.length_id=length_id
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	if scene.s.is_empty() or not scene.s.has("units"):
		print("FRESH_FAILED 战役启动失败（工程脚本可能正在被其他进程改动）")
		quit(2)
	return scene.s

func grant_tech(scene,ids):
	var tt=scene.tech_tree
	var s=scene.s
	s.n[s.who].tech_done=tt.close_prereqs(ids)
	s.n[s.who].research_id=""
	s.n[s.who].tech_clock=0.0
	tt.sync_legacy(s.who)
	for c in scene.homes(s.who):tt.sync_city(c)

func _run():
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.set_process_input(false)
	if not scene.has_method("launch_campaign"):
		print("SCENE_LOAD_FAILED 主场景脚本解析失败")
		quit(2)
		return

	# ============================================================
	print("== 一、领导者无双强化 ==")
	var s=fresh(scene,0)
	var hero=scene.player
	check("主角初始生命上限 2000",is_equal_approx(hero.maxhp,2000.0) and is_equal_approx(hero.hp,2000.0),"%.0f"%hero.maxhp)
	var ruler=null
	for u in s.units:
		if u.kind=="ruler":ruler=u;break
	check("七国执政神初始生命上限 2200",ruler!=null and is_equal_approx(ruler.maxhp,2200.0),"%.0f"%[ruler.maxhp if ruler!=null else -1.0])
	check("主角基础防御 +18（原 +10 共 28）",is_equal_approx(scene.wild.defense(hero),28.0),"%.1f"%scene.wild.defense(hero))
	check("执政神基础防御 +18（原 +10 共 28）",ruler!=null and is_equal_approx(scene.wild.defense(ruler),28.0),"%.1f"%[scene.wild.defense(ruler) if ruler!=null else -1.0])
	# ---- 凡俗减伤 ----
	s.t=100.0
	hero.hit_at=-99.0;hero.hp=hero.maxhp;hero.shield=0.0;hero.shield_end=0.0;hero.invul=0.0;hero.aegis_cd=0.0
	var mob=scene.spawn(8,hero.p+Vector2(40,0),"beast",0)
	mob.hp=100000.0;mob.maxhp=100000.0
	scene.hurt(mob,hero,100.0,true)
	check("凡俗减伤：普通丘丘人 100 伤害 → ×0.30 = 30",is_equal_approx(hero.maxhp-hero.hp,30.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp
	scene.hurt(mob,hero,400.0,true)
	check("凡俗减伤：单次硬上限 2.5% 最大生命（2000 → 50）",is_equal_approx(hero.maxhp-hero.hp,50.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp
	ruler.hp=ruler.maxhp;ruler.hit_at=-99.0
	scene.hurt(mob,ruler,100.0,true)
	check("执政神同样享受凡俗减伤（×0.30）",is_equal_approx(ruler.maxhp-ruler.hp,30.0),"loss=%.2f"%[ruler.maxhp-ruler.hp])
	ruler.hp=ruler.maxhp
	scene.hurt(mob,ruler,500.0,true)
	check("执政神凡俗减伤上限 2.5%×2200 = 55",is_equal_approx(ruler.maxhp-ruler.hp,55.0),"loss=%.2f"%[ruler.maxhp-ruler.hp])
	var tower={f=8,p=hero.p,kind="tower",uid=99991,gear=[-1,-1,-1],em=10,insight=0}
	hero.hp=hero.maxhp
	scene.hurt(tower,hero,100.0,true)
	check("普通城防箭同样被凡俗减伤（100 → 30）",is_equal_approx(hero.maxhp-hero.hp,30.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp;hero.invul=0.0
	var boss=scene.spawn(9,hero.p+Vector2(60,0),"boss",0)
	boss.hp=99999.0;boss.maxhp=99999.0
	scene.hurt(boss,hero,300.0,true)
	check("Boss（执政 / 天理）保持正常高威胁（300 全额）",is_equal_approx(hero.maxhp-hero.hp,300.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp;hero.invul=0.0
	var shade=scene.spawn(9,hero.p+Vector2(70,10),"shade",0)
	shade.hp=9999.0;shade.maxhp=9999.0
	scene.hurt(shade,hero,200.0,true)
	check("深渊侵蚀者（shade）保持正常高威胁（200 全额）",is_equal_approx(hero.maxhp-hero.hp,200.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp;hero.invul=0.0
	var elite=scene.spawn(8,hero.p+Vector2(-50,10),"army",0)
	elite.elite=true;elite.hp=9999.0;elite.maxhp=9999.0
	scene.hurt(elite,hero,200.0,true)
	check("精锐士兵（elite）保持正常高威胁（200 全额）",is_equal_approx(hero.maxhp-hero.hp,200.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	hero.hp=hero.maxhp;hero.invul=0.0
	var abyss_mob=scene.spawn(8,hero.p+Vector2(-70,10),"beast",0)
	abyss_mob.abyss=true;abyss_mob.hp=9999.0;abyss_mob.maxhp=9999.0
	scene.hurt(abyss_mob,hero,200.0,true)
	check("深渊精英（abyss）保持正常高威胁（200 全额）",is_equal_approx(hero.maxhp-hero.hp,200.0),"loss=%.2f"%[hero.maxhp-hero.hp])
	for u in [boss,shade,elite,abyss_mob]:
		u.hp=0.0
	# ---- 绝境神佑 ----
	hero.hp=hero.maxhp*0.26;hero.invul=0.0;hero.shield=0.0;hero.shield_end=0.0;hero.aegis_cd=0.0
	hero.hit_at=s.t
	var near_mobs=[]
	for k in 3:
		var m=scene.spawn(8,hero.p+Vector2(58+k*12,18),"beast",0)
		m.hp=5000.0;m.maxhp=5000.0;m.stun=0.0;m.kick=Vector2.ZERO
		near_mobs.append(m)
	var boss2=scene.spawn(9,hero.p+Vector2(-58,18),"boss",1)
	boss2.hp=99999.0;boss2.maxhp=99999.0;boss2.stun=0.0;boss2.kick=Vector2.ZERO
	s.t=200.0
	scene.hurt(boss2,hero,120.0,true)
	check("绝境神佑：血量跌破 25% 立即生成 35% 最大生命护盾（700）",hero.hp<hero.maxhp*0.25 and hero.shield>=699.0 and hero.shield_end>s.t,"hp=%.0f shield=%.0f"%[hero.hp,hero.shield])
	check("绝境神佑：1.2 秒无敌帧 + 45 秒冷却",is_equal_approx(hero.invul,201.2) and is_equal_approx(hero.aegis_cd,245.0),"invul=+%.2f cd=+%.1f"%[hero.invul-s.t,hero.aegis_cd-s.t])
	var mobs_ok=true
	for m in near_mobs:
		if not (is_equal_approx(m.stun,1.5) and m.kick.length()>5.0):mobs_ok=false
	check("绝境神佑：140px 内非 Boss 敌人眩晕 1.5s 并被击退",mobs_ok,"stun=%.2f kick=%.1f"%[near_mobs[0].stun,near_mobs[0].kick.length()])
	check("绝境神佑：Boss 不受眩晕与击退",is_zero_approx(boss2.stun) and boss2.kick.length()<0.01,"stun=%.2f"%boss2.stun)
	check("绝境神佑：播报「⚡ 神明威压爆发 · 击退群敌！」",scene.flash=="⚡ 神明威压爆发 · 击退群敌！" and s.logbook[0].contains("神明威压爆发"),scene.flash)
	# 冷却期间不重复触发
	hero.invul=0.0;hero.shield=0.0;hero.shield_end=0.0;s.t=210.0;hero.hp=hero.maxhp*0.2
	scene.hurt(boss2,hero,50.0,true)
	check("绝境神佑：冷却期间（210 < 245）不重复触发",is_equal_approx(hero.aegis_cd,245.0) and is_zero_approx(hero.shield) and is_equal_approx(hero.hp,hero.maxhp*0.2-50.0) and is_zero_approx(hero.invul),"hp=%.0f shield=%.0f invul=%.0f"%[hero.hp,hero.shield,hero.invul])
	# 冷却结束后可再次触发
	hero.hit_at=300.0;s.t=300.0;hero.shield=0.0;hero.shield_end=0.0
	scene.hurt(boss2,hero,100.0,true)
	check("绝境神佑：冷却结束后可再次触发（300 ≥ 245）",is_equal_approx(hero.aegis_cd,345.0) and hero.shield>=699.0,"cd=%.0f shield=%.0f"%[hero.aegis_cd,hero.shield])
	# ---- 击杀续命 ----
	hero.hp=1000.0;hero.shield=0.0;hero.shield_end=0.0;hero.invul=0.0;s.t=400.0;hero.hit_at=400.0
	var prey=scene.spawn(8,hero.p+Vector2(32,0),"beast",0)
	prey.hp=5.0;prey.maxhp=100.0
	scene.hurt(hero,prey,50.0,true)
	check("击杀续命：主角击杀敌人回复 6% 最大生命（+120）+ 40 元素护盾",prey.hp<=0.0 and is_equal_approx(hero.hp,1120.0) and is_equal_approx(hero.shield,40.0) and hero.shield_end>s.t,"hp=%.1f shield=%.1f"%[hero.hp,hero.shield])
	# ---- 脱战自然回血 ----
	hero.hp=1000.0;hero.hit_at=s.t-5.0;scene.supply()
	var regen_out=hero.hp-1000.0
	hero.hp=1000.0;hero.hit_at=s.t;scene.supply()
	var regen_in=hero.hp-1000.0
	check("脱战超过 3 秒后高速自然回血 +48 HP/s（在战时不触发）",regen_out-regen_in>47.5 and regen_in<=10.5,"脱战 +%.1f / 在战 +%.1f"%[regen_out,regen_in])
	ruler.hp=1000.0;ruler.hit_at=s.t-5.0;scene.supply()
	check("执政神脱战同样 +48 HP/s 自然回血",is_equal_approx(ruler.hp,1048.0),"hp=%.1f"%ruler.hp)
	# ---- 割草顺劈 ----
	s.t=500.0
	for u in s.units:
		if u.f>=8 and u.p.distance_to(hero.p)<260.0:u.hp=0.0
	s.fields.clear();s.dots.clear()
	hero.cd=0.0;hero.stun=0.0;hero.ice=0.0;hero.haste=0.0;hero.active=0.0;hero.skill=0.0;hero.hp=hero.maxhp;hero.fury=0.0
	hero.gear=[-1,-1,-1]
	var dir=Vector2.RIGHT
	var ctrl=scene.spawn(8,hero.p+Vector2(78,-26),"beast",0)
	ctrl.p=hero.p+Vector2(78,-26);ctrl.elite=true;ctrl.hp=5000.0;ctrl.maxhp=5000.0;ctrl.defense=0;ctrl.shield=0.0;ctrl.shield_end=0.0;ctrl.invul=0.0;ctrl.mark=-1;ctrl.aura_end=0.0
	var norm=scene.spawn(8,hero.p+Vector2(78,24),"beast",0)
	norm.p=hero.p+Vector2(78,24);norm.hp=5000.0;norm.maxhp=5000.0;norm.defense=0;norm.shield=0.0;norm.shield_end=0.0;norm.invul=0.0;norm.mark=-1;norm.aura_end=0.0
	var wide=scene.spawn(8,hero.p+dir*74.0+dir.orthogonal()*74.0,"beast",0)
	wide.p=hero.p+Vector2(74,74);wide.hp=5000.0;wide.maxhp=5000.0;wide.defense=0;wide.shield=0.0;wide.shield_end=0.0;wide.invul=0.0;wide.mark=-1;wide.aura_end=0.0
	var out_r=scene.spawn(8,hero.p+dir*122.0,"beast",0)
	out_r.p=hero.p+dir*122.0;out_r.hp=5000.0;out_r.maxhp=5000.0;out_r.defense=0;out_r.shield=0.0;out_r.shield_end=0.0;out_r.invul=0.0;out_r.mark=-1;out_r.aura_end=0.0
	var out_a=scene.spawn(8,hero.p+Vector2(-14,96),"beast",0)
	out_a.p=hero.p+Vector2(-14,96);out_a.hp=5000.0;out_a.maxhp=5000.0;out_a.defense=0;out_a.shield=0.0;out_a.shield_end=0.0;out_a.invul=0.0;out_a.mark=-1;out_a.aura_end=0.0
	scene.rebuild_scan()
	scene.battle.normal(dir)
	var loss_ctrl=5000.0-ctrl.hp
	var loss_norm=5000.0-norm.hp
	check("割草顺劈：普通小怪（非精锐）伤害 ×1.6",loss_ctrl>0.0 and is_equal_approx(loss_norm/loss_ctrl,1.6),"普通 %.2f / 精锐对照 %.2f = %.3f"%[loss_norm,loss_ctrl,loss_norm/loss_ctrl])
	check("割草顺劈：扇角与范围放宽 +25%（88×1.25=110 半径、±97° 可命中）",wide.hp<5000.0 and is_equal_approx(out_r.hp,5000.0) and is_equal_approx(out_a.hp,5000.0),"侧翼 %.0f / 超距 %.0f / 超角 %.0f"%[5000.0-wide.hp,5000.0-out_r.hp,5000.0-out_a.hp])
	for u in [ctrl,norm,wide,out_r,out_a]:
		u.hp=0.0
	# ---- 旧档 ensure_leaders ----
	var old_hero={kind="hero",f=0,hp=400.0,maxhp=1000.0,uid=99001,leader_tier=1}
	var old_ruler={kind="ruler",f=1,hp=1000.0,maxhp=1000.0,uid=99002}
	var old_envoy={kind="hero",f=7,hp=630.0,maxhp=630.0,uid=99003}
	s.units.append(old_hero);s.units.append(old_ruler);s.units.append(old_envoy)
	scene.battle.ensure_leaders()
	check("旧档：1000 血主角按比例抬升至 2000（40% 血量 → 800）",is_equal_approx(old_hero.maxhp,2000.0) and is_equal_approx(old_hero.hp,800.0),"%.0f / %.0f"%[old_hero.hp,old_hero.maxhp])
	check("旧档：1000 血执政神抬升至 2200 且满血保留",is_equal_approx(old_ruler.maxhp,2200.0) and is_equal_approx(old_ruler.hp,2200.0),"%.0f / %.0f"%[old_ruler.hp,old_ruler.maxhp])
	check("旧档：630 血降临者主角抬升至 2000",is_equal_approx(old_envoy.maxhp,2000.0) and is_equal_approx(old_envoy.hp,2000.0),"%.0f / %.0f"%[old_envoy.hp,old_envoy.maxhp])
	scene.battle.ensure_leaders()
	check("旧档：ensure_leaders 幂等（重复调用不再抬升）",is_equal_approx(old_hero.maxhp,2000.0) and is_equal_approx(old_hero.hp,800.0))
	for u in [old_hero,old_ruler,old_envoy]:
		u.hp=0.0
	s.units=s.units.filter(func(u):return u.hp>0 or u.kind=="hero")

	# ============================================================
	print("== 二、33 节点科技树与文明 6 尤里卡 ==")
	s=fresh(scene,0)
	var tt=scene.tech_tree
	check("每国可见 33 项科技（30 公共 + 3 本国专属）",tt.total(s.who)==33 and tt.nodes_for(s.who).size()==33 and tt.public_nodes().size()==30 and tt.nation_nodes(0).size()==3,"total=%d"%tt.total(s.who))
	check("八国专属特色科技共 24 项（8×3）",tt.unique_nodes().size()==24)
	check("专属科技仅对应国家可研（蒙德不可研璃月专属）",tt.available(0,"u_liyue_1")==false and tt.available(0,"u_mond_1")==true)
	check("科技界面辅助：eureka_ready / cost / eureka_text / national_node",tt.national_node(0).get("id","")=="u_mond_3" and tt.eureka_text(0,"agri_1").contains("农场") and tt.cost(0,"agri_1")==55)
	# 尤里卡：费用 -40% / 耗时 -40%
	s.n[0].r[0]=1000.0
	var e1=tt.trigger_eureka(0,"farm_2")
	check("尤里卡 farm_2（建 2 座农场）触发并映射到「梯田灌溉」",e1 and tt.eureka_done(0,"agri_1") and tt.eureka_ready(0,"farm_2") and tt.cost(0,"agri_1")==33,"cost=%d"%tt.cost(0,"agri_1"))
	tt.start(0,"agri_1")
	check("尤里卡触发后开研：扣 33 金（55×0.6）· 耗时 36 秒（60×0.6）",is_equal_approx(s.n[0].r[0],967.0) and is_equal_approx(float(s.n[0].tech_clock),36.0) and tt.researching(0,"agri_1"),"gold=%.0f clock=%.1f"%[s.n[0].r[0],s.n[0].tech_clock])
	s.n[0].research_id="";s.n[0].tech_clock=0.0
	tt.start(0,"ind_1")
	check("未触发尤里卡按原价开研 ind_1（55 金 / 60 秒）",is_equal_approx(s.n[0].r[0],912.0) and is_equal_approx(float(s.n[0].tech_clock),60.0),"gold=%.0f clock=%.1f"%[s.n[0].r[0],s.n[0].tech_clock])
	tt.trigger_eureka(0,"lumber_2")
	check("在研中触发尤里卡 lumber_2：立即推进 40% 基础耗时（60 → 36）",is_equal_approx(float(s.n[0].tech_clock),36.0) and tt.eureka_done(0,"ind_1"),"clock=%.1f"%float(s.n[0].tech_clock))
	check("尤里卡不重复触发（已触发返回 false）",not tt.trigger_eureka(0,"farm_2"))
	# 自动扫描触发点
	s=fresh(scene,0)
	tt=scene.tech_tree
	s.n[0].r[0]=900.0;s.n[0].r[1]=360.0
	for c in scene.homes(0):
		c.pop=45
		c.mood=85.0
	scene.eureka_scan()
	check("eureka_scan：国库 900 → gold_800；粮储 360+ → grain_stock_300；人口 45 → city_pop_40",tt.eureka_done(0,"agri_6") and tt.eureka_done(0,"agri_2") and tt.eureka_done(0,"agri_3"),"g=%.0f"%s.n[0].r[0])
	s.n[0].stat_trade=3;s.n[0].stat_kills=10;s.n[0].stat_react=5;s.n[0].stat_trained=2
	scene.eureka_scan()
	check("eureka_scan：3 条跨国商路 / 击败 10 敌 / 5 次反应 / 训练 2 兵",tt.eureka_done(0,"trade_route_3") and tt.eureka_done(0,"kill_10") and tt.eureka_done(0,"reaction_5") and tt.eureka_done(0,"train_2"))
	# 新修饰接入
	s=fresh(scene,0)
	tt=scene.tech_tree
	grant_tech(scene,["agri_6","ind_4","ind_7","mil_4","mil_5","ele_2","ele_5"])
	check("建造费：金融票号（agri_6）-10% → 兵营费用 100→90 金",scene.expense(5,0)[2]==90 and scene.expense(10,0)[0]==20,"兵营金=%d 矿=%d"%[scene.expense(5,0)[2],scene.expense(5,0)[3]])
	check("城防自修：地脉速凝城墙（ind_4）×1.25 · 天工奇观总纲（ind_7）×1.25",is_equal_approx(tt.repair_mult(0),1.5625),"repair=%.4f"%tt.repair_mult(0))
	var c_rep=s.cities[0]
	c_rep.works=[];c_rep.policy=1;c_rep.fire=-999.0
	var rep_hp0=minf(float(c_rep.maxhp)-600.0,float(c_rep.maxhp)*0.5)
	c_rep.hp=rep_hp0
	scene.economy(c_rep)
	var rep_gain=c_rep.hp-rep_hp0
	check("城防自修接入 economy：每日 +5.0 ×1.5625 = 7.8125",is_equal_approx(rep_gain,7.8125),"gain=%.4f"%rep_gain)
	check("训练初阶等级：职业常备军制（mil_4）+1、老兵教导团（mil_5）+1 → Lv.3 起训",tt.train_level_bonus(0)==2)
	var c_tr=s.cities[0]
	c_tr.pop=30;c_tr.build[5]=1;c_tr.works=[]
	s.n[0].r=[900.0,200.0,200.0,200.0]
	var tt2=s.n[0].tech_done.duplicate()
	var okq=scene.queue(c_tr,10)
	var w=c_tr.works.back()
	scene.finish(c_tr,w)
	var trained=null
	for u in s.units:
		if u.kind=="army" and u.f==0 and u.base==c_tr.idx and int(u.get("level",1))>=3 and u.get("veteran",false):trained=u;break
	check("训练完成即按初阶等级 Lv.3 出场并晋升老兵",okq and trained!=null and int(trained.level)==3,"level=%d"%[int(trained.level) if trained!=null else -1])
	check("古龙论文门槛：地脉共鸣 -10% × 世界树解构学 -15% → 归还古龙大权 60 篇 → 46 篇",scene.paper_need(60)==46 and is_equal_approx(tt.paper_threshold_mult(0),0.765),"need=%d"%scene.paper_need(60))
	s.papers=46
	check("古龙论文门槛接入 story.can_return_dragon（46 篇即可归还本国神之心）",scene.story.can_return_dragon(0)==true)
	# 对天理伤害
	s=fresh(scene,0)
	tt=scene.tech_tree
	grant_tech(scene,["ele_3","ele_7","ele_8","mil_8"])
	var cel=tt.celestia_mult(0)
	var ab=scene.spawn(8,scene.player.p+Vector2(40,0),"beast",0)
	ab.abyss=true;ab.hp=10000.0;ab.maxhp=10000.0;ab.defense=0;ab.shield=0.0;ab.shield_end=0.0
	var atk={f=0,kind="hero",uid=0,p=scene.player.p,gear=[-1,-1,-1],vision=false,em=100}
	scene.hurt(atk,ab,100.0,true)
	var cel_loss=10000.0-ab.hp
	check("对天理/深渊伤害：天穹解析 × 天钉共振仪 × 超越虚假之天 × 破界弑神（接入 hurt）",cel>1.9 and is_equal_approx(cel_loss,100.0*cel),"mult=%.4f loss=%.2f"%[cel,cel_loss])
	ab.hp=0.0
	# 编队上限（星旅盟专属 u_trav_2 +3）
	s=fresh(scene,7)
	tt=scene.tech_tree
	check("编队上限基准 8",scene.follow_limit(7)==8,"limit=%d"%scene.follow_limit(7))
	s.n[7].tech_done=tt.close_prereqs(["u_trav_2"]);tt.sync_legacy(7)
	check("编队上限：七国协战盟约（u_trav_2）+3 → 11",tt.follow_bonus(7)==3 and scene.follow_limit(7)==11,"limit=%d bonus=%d"%[scene.follow_limit(7),tt.follow_bonus(7)])
	# 购心折扣（至冬专属 u_sne_3 -40%）
	s=fresh(scene,6)
	tt=scene.tech_tree
	var p0=scene.story.player_buy_price()
	s.n[6].tech_done=tt.close_prereqs(["u_sne_3"]);tt.sync_legacy(6)
	var p1=scene.story.player_buy_price()
	check("购心折扣：愚人众情报霸权（u_sne_3）−40% → 360→216 金",p0==360 and p1==216 and tt.heart_cost_mult(6)<0.61,"%d → %d"%[p0,p1])
	# 商路 / 市场（蒙德 u_mond_1 +30%，璃月 u_liyue_1 市场 +30%）
	s=fresh(scene,0)
	tt=scene.tech_tree
	var g0=s.n[0].r[0];scene.trade.record(0,100.0);var rec0=s.n[0].r[0]-g0
	s.n[0].tech_done=tt.close_prereqs(["u_mond_1"]);tt.sync_legacy(0)
	g0=s.n[0].r[0];scene.trade.record(0,100.0);var rec1=s.n[0].r[0]-g0
	check("商路收益：蒲公英风帆商道（u_mond_1）+30% → 100→130 金",is_equal_approx(rec0,100.0) and is_equal_approx(rec1,130.0),"%.1f → %.1f"%[rec0,rec1])
	s=fresh(scene,1)
	tt=scene.tech_tree
	var cc=s.cities[1]
	var gross0=scene.trade.revenue(cc)[2]
	cc.pop=60
	gross0=scene.trade.revenue(cc)[2]
	s.n[1].tech_done=tt.close_prereqs(["u_liyue_1"]);tt.sync_legacy(1)
	var gross1=scene.trade.revenue(cc)[2]
	check("市场收入：契约摩拉票号（u_liyue_1）市场 +30%（税收 +25% 同步进 tax_mult）",gross0>0.0 and is_equal_approx(gross1/gross0,1.3) and is_equal_approx(tt.tax_mult(1),1.25),"gross ×%.3f tax_mult=%.2f"%[gross1/maxf(0.001,gross0),tt.tax_mult(1)])
	# 深渊抑制（星旅盟 u_trav_3 抑制翻倍）
	s=fresh(scene,7)
	tt=scene.tech_tree
	scene.story.ensure()
	s.seals=3
	var delta0=scene.story.abyss_delta()
	var base0=0.06*scene.story.open_abyss_dens()+float(s.get("abyss_pressure",0.0))
	var relief0=base0-delta0
	s.n[7].tech_done=tt.close_prereqs(["u_trav_3"]);tt.sync_legacy(7)
	var delta1=scene.story.abyss_delta()
	check("深渊抑制：坎瑞亚星界解析（u_trav_3）使封印/清剿的抑制效果翻倍",relief0>0.01 and is_equal_approx(delta1,clampf(base0-relief0*2.0,-0.6,1.2)) and delta1<delta0,"delta %.3f → %.3f"%[delta0,delta1])
	# 战意 / 冷却（元素战意超频 ele_4；稻妻 u_ina_3）
	s=fresh(scene,0)
	tt=scene.tech_tree
	var prog=scene.progression
	hero=scene.player
	hero.fury=0.0;prog.add_fury(10.0,"测试")
	var fury_base=prog.fury()
	hero.fury=0.0
	s.n[0].tech_done=tt.close_prereqs(["ele_4"]);tt.sync_legacy(0)
	prog.add_fury(10.0,"测试")
	check("战意获取：元素战意超频（ele_4）+20% → 10→12",is_equal_approx(fury_base,10.0) and is_equal_approx(prog.fury(),12.0),"%.1f → %.1f"%[fury_base,prog.fury()])
	s=fresh(scene,2)
	tt=scene.tech_tree
	prog=scene.progression
	var cd0=prog.skill_cd_mult()
	s.n[2].tech_done=tt.close_prereqs(["u_ina_3"]);tt.sync_legacy(2)
	var cd1=prog.skill_cd_mult()
	check("技能冷却：天守御前刀术（u_ina_3）−15% → 0.85",is_equal_approx(cd0,1.0) and is_equal_approx(cd1,0.85),"%.3f → %.3f"%[cd0,cd1])
	# 生产力（枫丹 u_fon_1 +35%）
	s=fresh(scene,4)
	tt=scene.tech_tree
	var c4=scene.homes(4)[0]
	c4.works=[];c4.pop=40
	var pw0=scene.industry.power(c4)
	s.n[4].tech_done=tt.close_prereqs(["u_fon_1"]);tt.sync_legacy(4)
	var pw1=scene.industry.power(c4)
	check("生产力：发条动力流水线（u_fon_1）+35%",pw0>0.0 and is_equal_approx(pw1/pw0,1.35),"×%.3f"%[pw1/maxf(0.001,pw0)])

	# ============================================================
	print("== 三、144 节点国策树与 focus.mod 接入 ==")
	s=fresh(scene,0)
	var ft=scene.focus_tree
	check("simulation.focus 持有 national_focus 实例（与 focus_tree 同一对象）",scene.focus==ft and scene.focus==scene.focus_tree and ft.has_method("advance"))
	var total_nodes=0
	var ids={}
	for f in 8:
		total_nodes+=ft.tree_for(f).size()
		for nd in ft.tree_for(f):ids[nd.id]=true
	check("八国 × 18 国策 = 144 个不重复节点",total_nodes==144 and ids.size()==144 and ft.TREES.size()==8,"total=%d unique=%d"%[total_nodes,ids.size()])
	check("适配器界面接口：tree/node/state/effect_text/bonus_summary",ft.tree(0).size()==18 and ft.node(0,"mond_l1").get("time",0.0)>0.0 and ft.state(0,"mond_l1")=="available" and ft.bonus_summary(0).is_empty() and ft.effect_text({"food_mult":0.1,"mood_day":1.0}).contains("粮食产出"))
	# 玩家完成一项国策：奖励 + 永久加成 + 产粮接入
	var c0=scene.homes(0)[0]
	var h_before=scene.harvest(c0)
	var gold0=float(s.n[0].r[0])
	var food0=float(s.n[0].r[1])
	var st0=ft.start(0,"mond_l1")
	check("玩家选择推进「清泉与风车田」（2 日 = 60 秒）",st0 and ft.current(0)=="mond_l1" and ft.state(0,"mond_l1")=="active" and is_equal_approx(ft.focus_clock(0),60.0),"clock=%.1f"%ft.focus_clock(0))
	ft.advance(30.0)
	check("国策推进中：advance 30 秒后进度 50% 且未完成",is_equal_approx(ft.progress(0),0.5) and ft.current(0)=="mond_l1" and not ft.has(0,"mond_l1"),"progress=%.2f"%ft.progress(0))
	# AI 国家此时也已被自动挑选并推进
	var ai_busy=0
	for f in range(1,8):
		if ft.current(f)!="" or ft.done_count(f)>0:ai_busy+=1
	check("AI 国家自动挑选并推进国策（housekeep / ai_pick）",ai_busy>=6,"AI 推进中 %d / 7"%ai_busy)
	ft.housekeep()
	ft.advance(31.0)
	check("国策完成：进入 focus_done 并清空当前槽",ft.has(0,"mond_l1") and ft.current(0)=="" and ft.done_count(0)>=1,"done=%d"%ft.done_count(0))
	check("on_complete 一次性奖励：金币 +30、粮食 +60",is_equal_approx(float(s.n[0].r[0]),gold0+30.0) and is_equal_approx(float(s.n[0].r[1]),food0+60.0),"gold +%.0f food +%.0f"%[float(s.n[0].r[0])-gold0,float(s.n[0].r[1])-food0])
	check("focus.mod 永久修正：粮食产出 +12%（×1.12）、人口增长 +8%、每日满意度 +0.5",is_equal_approx(ft.food_mult(0),1.12) and is_equal_approx(ft.mod("food_mult",0),0.12) and is_equal_approx(ft.growth_mult(0),1.08) and is_equal_approx(ft.mood_day(0),0.5),"food ×%.2f growth ×%.2f mood +%.1f"%[ft.food_mult(0),ft.growth_mult(0),ft.mood_day(0)])
	var h_after=scene.harvest(c0)
	check("产粮接入：harvest 应用 focus_tree.food_mult（+12%）",h_before>0.0 and is_equal_approx(h_after/h_before,1.12),"%.0f → %.0f (×%.3f)"%[h_before,h_after,h_after/maxf(0.001,h_before)])
	check("国策摘要 bonus_summary 非空",not ft.bonus_summary(0).is_empty())
	# 赠精锐 + 解锁标记
	ft.ensure_nation(0)
	s.n[0].focus_done=["mond_r1","mond_r2"]
	ft.ensure_nation(0)
	var before_units=s.units.filter(func(u):return u.get("tag","")=="西风疾行精锐").size()
	ft.start(0,"mond_r3")
	var r3_ok=ft.state(0,"mond_r3")=="active"
	ft.advance(200.0)
	var elite_units=s.units.filter(func(u):return u.get("tag","")=="西风疾行精锐" and u.hp>0)
	var elites_ok=elite_units.size()==before_units+2
	for u in elite_units:
		if not (bool(u.get("elite",false)) and int(u.level)==5 and int(u.element)==0):elites_ok=false
	check("on_complete 奖励「赠精锐」：西风精锐 · 疾行骑士（2 支 Lv.5 蒙德精锐）",r3_ok and ft.has(0,"mond_r3") and elites_ok,"新增 %d 支"%[elite_units.size()-before_units])
	check("精锐永久加成：精锐攻击 +20% 进入 focus_tree 修正",is_equal_approx(float(ft.mod("elite_atk",0)),0.20) and ft.has_flag("mond_elite"),"elite_atk=%.2f"%float(ft.mod("elite_atk",0)))
	# 记忆碎片 + 好感奖励
	ft.ensure_nation(0)
	s.n[0].focus_done=["mond_c0","mond_c1"]
	ft.ensure_nation(0)
	var mem_before=int(s.get("memories",0))
	var favour0=scene.bond(1,0)
	ft.start(0,"mond_a1")
	var a1_active=ft.state(0,"mond_a1")=="active"
	ft.advance(200.0)
	check("on_complete 奖励「好感」：千风自由联邦 → 与列国关系 +8",a1_active and ft.has(0,"mond_a1") and scene.bond(1,0)>=favour0+8,"%d → %d"%[favour0,scene.bond(1,0)])
	check("互斥分叉：选择 mond_a1 后 mond_b1 被永久锁死",ft.state(0,"mond_b1")=="exclusive" and ft.conflict(0,"mond_b1")=="mond_a1","state=%s"%ft.state(0,"mond_b1"))
	# 记忆碎片奖励：重置本局该国已完成列表（仅测试用，绕开与 a1 的互斥）后推进四风守护 · 风神觉醒
	ft.ensure_nation(0)
	s.n[0].focus_done=["mond_c0","mond_c1","mond_d1"]
	ft.ensure_nation(0)
	var mem2_before=int(s.get("memories",0))
	var d2_start=ft.start(0,"mond_d2")
	ft.advance(200.0)
	check("on_complete 奖励「记忆碎片」：四风守护 · 风神觉醒 → 坎瑞亚记忆碎片 +1",d2_start and ft.has(0,"mond_d2") and int(s.get("memories",0))==mem2_before+1,"memories %d → %d"%[mem2_before,int(s.get("memories",0))])
	# focus.mod 各派生键接口可用（不报错且默认中性）
	var mk_ok=true
	for key in ["build_cost","abyss","celestia","repair","paper_threshold","cooldown","gnosis_price","fury","train_level","follow","awe"]:
		var mv=ft.mod(key,0)
		if typeof(mv)!=TYPE_FLOAT and typeof(mv)!=TYPE_INT:mk_ok=false
	check("focus.mod 派生键接口完整（build_cost / abyss / celestia / repair / paper_threshold / cooldown / gnosis_price / fury / train_level / follow / awe）",mk_ok and is_equal_approx(ft.mod("build_cost",0),1.0) and is_equal_approx(ft.mod("celestia",0),1.0) and is_equal_approx(float(ft.mod("follow",0)),0.0),"ok=%s"%str(mk_ok))
	# 国策 / 科技 / 存档往返
	s.n[0].research_id="";s.n[0].tech_clock=0.0
	tt=scene.tech_tree
	s.n[0].r[0]=1000.0
	var tech_ok=tt.start(0,"agri_1")
	ft.ensure_nation(0)
	var avail=ft.available(0)
	var pick_focus=str(avail[0]) if not avail.is_empty() else ""
	var pf_ok=pick_focus!="" and ft.start(0,pick_focus)
	var saved=scene.s.duplicate(true)
	s=saved
	scene.s=saved
	scene.init_session()
	check("存档往返：科技在研 / 国策进度 / 已完成列表完整保留",tech_ok and pf_ok and tt.researching(0,"agri_1") and ft.current(0)==pick_focus and ft.done_count(0)>=4 and scene.focus==ft,"research=%s focus=%s done=%d"%[str(saved.n[0].research_id),ft.current(0),ft.done_count(0)])

	print("LEADER_FOCUS_CHECK fails=%d"%fails)
	quit(1 if fails>0 else 0)
