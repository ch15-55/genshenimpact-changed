extends RefCounted
# national_focus.gd —— 八国专属国策树引擎（钢铁雄心 4 风格长程多方位战略抉择）
# ============================================================================
# 设计总览
# · 8 个势力（0 蒙德 / 1 璃月 / 2 稻妻 / 3 须弥 / 4 枫丹 / 5 纳塔 / 6 至冬 / 7 星旅盟）
#   各 18 个专属国策，共 144 个不重名剧情国策；6 层深度（row 0..5）× 7 横列（col 0..6）。
# · 三大战略方位并行展开（各自独立根节点，可自由选择推进顺序）：
#   - 左翼 wing=0 内政经济长链（4–5 节点）：民生改革 → 特色产业 → 财政 / 奇观 / 自动化；
#   - 中轴 wing=1 政治外交立国路线（8 节点）：共同前置于 row 2 进入「⚔ 互斥分叉」，
#     每国 2–3 条截然不同的历史走向（2 选 1 或 3 选 1），走一条即永久锁死其余道路；
#   - 右翼 wing=2 军事与神明长链（5–6 节点）：整编兵制 → 本国精锐 → 神明 / 领导者强化
#     → 终局决战终极国策（row 5，需右翼前序 + 中轴任一历史走向汇合，且进入第 3 幕）。
# · 国策推进不消耗金币，与科研并行；同一时间每个国家只能推进 1 个国策。
# ============================================================================
# 状态字段（全部存放在 s.n[f] 国家字典内，旧档缺失时由 ensure_nation 无损补全）：
#   a.focus_done  : Array[String] 已完成国策 id（按完成顺序）
#   a.focus_id    : String        当前推进中的国策 id，空串表示空闲
#   a.focus_clock : float         当前国策剩余秒数（与 s.t 同单位，DAY=30 秒为 1 游戏日）
# 世界级字段：
#   s.focus_flags : Dictionary    已解锁的国策标记 {flag_name: 解锁国策的势力编号}
# ============================================================================
# 节点字段：
#   id / name / wing / col / row / days（2–5 游戏日）/ req（与前置）/ req_any（任一前置汇合）
#   mutex（互斥列表，双向对称；点选其一即永久锁死另一道路）/ cond（可选额外条件）
#   tag / icon / desc / flavor / effects（持续修正，同类相加）/ on_complete（一次性奖励）
#   route（0 非路线节点 / 1、2、3 互斥路线编号，供界面着色与 AI 性格权重使用）
# 支持的 cond 键（全部为「至少」语义，除 max_abyss）：
#   min_cities / min_era / min_allies / min_tech / min_days / min_gnosis / min_papers /
#   max_abyss / min_memories / min_pop / flag
# on_complete 键：
#   gold / food / wood / ore（入国库 s.n[f].r[0..3]）；crystals（元素结晶）；starlight（星辉）；
#   memories（坎瑞亚记忆碎片，上限 4）；mood（本国全部城市满意度）；spawn_elite（整型数量或
#   {n,level,element,tag,hp_mul,em,defense} 字典）；abyss_delta（深渊侵蚀度增减，正增负减）；
#   all_affinity（与其余各国关系）；unlock_flag（字符串或数组，写入 s.focus_flags）；
#   dragon_return=1（古龙复权扩展：把本国神之心 / 已持神之心归还古龙，仅玩家或持有本国神之心
#   的 AI 可触发）。crystals / starlight / memories 为玩家全局资源，仅玩家完成时结算。
# ============================================================================
# 供外部（模拟主循环、界面）调用的主要 API：
#   bind(game) / ensure_nation(f)
#   tree_for(f) / node(f,id) / has(f,id) / locked_by_mutex(f,id) / cond_block(f,id) /
#   missing(f,id) / can_start(f,id) / available(f) / progress(f) / start(f,id) /
#   advance(dt) / ai_pick(f) / mod(f,key,default_val) / 全套快捷汇总 / 摘要字典。
# 接入提示：simulation.tick(dt) 末尾调用 national_focus.advance(dt) 即可让玩家与 AI 国策随
# 游戏时间自动推进；本模块不直接修改任何现有文件，全部状态均可随 s 字典正常存档读档。

const DAY=30.0
const NATION_COUNT=8
const NAMES=["蒙德","璃月","稻妻","须弥","枫丹","纳塔","至冬","星旅盟"]
const WING_NAMES=["内政经济","政治外交","军事与神明"]
const WING_ICONS=["🏛","⚖","⚔"]
# 与 simulation.gd 的 ERA 常量保持一致，用于 min_era 条件的中文提示。
const ERA_NAMES=["和平年代","列国纷争","灾厄前兆","最后准备","文明终焉"]
const COND_KEYS=["min_cities","min_era","min_allies","min_tech","min_days","min_gnosis","min_papers","max_abyss","min_memories","min_pop","flag"]
# 精锐元素：0 风 / 1 岩 / 2 雷 / 3 草 / 4 水 / 5 火 / 6 冰；星旅盟（7）由群星随机赋予七元素之一。
const ELITE_ELEM=[0,1,2,3,4,5,6,-1]
# on_complete 合法键（前 12 项为策划规范字段，dragon_return 为古龙复权路线扩展字段）。
const REWARD_KEYS=["gold","food","wood","ore","crystals","starlight","memories","mood","spawn_elite","abyss_delta","all_affinity","unlock_flag","dragon_return"]
# 全部持续修正键（effects 只允许使用以下键；带 _mult 或速度/收益语义的按「1 + mod」读取）。
const MOD_INFO={
 gold_mult="全国金币收入倍率加成",food_mult="全国粮食产出倍率加成",wood_mult="全国木材产出倍率加成",ore_mult="全国矿石产出倍率加成",
 prod_mult="全国城市生产力倍率加成",build_speed="建造速度倍率加成",research_mult="科研速度倍率加成",trade_mult="商路与贸易收益倍率加成",
 growth_mult="人口增长速度倍率加成",mood_day="全国城市每日满意度（固定值）",crystal_gain="元素结晶额外产出（整数）",
 diplo_mult="外交好感获取倍率加成",affinity_day="每日与所有国家关系（固定值）",ally_atk="盟友与联合军攻击倍率加成",ally_def="盟友与联合军防御倍率加成",
 awaken_slow="天理苏醒节奏减缓值",abyss_resist="深渊侵蚀每日净增速削减值",gnosis_power="每枚神之心提供的伤害加成",shield_break="虚假之天屏障额外削弱值",
 threat_down="国际威胁每日削减值",atk_mult="全军攻击倍率加成",def_mult="全军防御倍率加成",hp_mult="全军生命上限倍率加成",
 train_speed="训练与征募速度倍率加成",siege_mult="攻城伤害倍率加成",speed_mult="行军速度倍率加成",
 elite_atk="本国精锐攻击倍率加成",elite_def="本国精锐防御倍率加成",elite_hp="本国精锐生命倍率加成",elite_cap="精锐编制上限（整数）",
 elem_mult="元素伤害与元素反应倍率加成",mastery_flat="全军元素精通（固定值）",defense_flat="全军防御（固定值）",
 god_power="神明 / 执政与主角技能强度倍率加成",god_regen="主角与神明生命回复倍率加成",hero_atk="主角攻击倍率加成",boss_dmg="对天理与执政伤害倍率加成"
}
# AI 国家性格：[三翼权重(内政, 政治, 军事), 互斥路线权重(route 1, 2, 3)]。
const AI_STYLE=[
 {name="自由散漫",w=[1.00,1.20,1.00],r=[3.0,1.4,1.6]},
 {name="重商务实",w=[1.35,1.15,1.00],r=[3.0,2.0,1.3]},
 {name="尊崇永恒",w=[0.95,1.20,1.25],r=[2.0,2.2]},
 {name="求知若渴",w=[1.00,1.30,0.90],r=[2.6,1.2]},
 {name="精密理性",w=[1.25,1.10,1.00],r=[2.3,1.7]},
 {name="热情好战",w=[0.85,1.10,1.45],r=[2.0,1.9]},
 {name="冷峻铁血",w=[1.00,1.20,1.35],r=[2.0,2.3]},
 {name="调停群星",w=[1.00,1.45,1.00],r=[2.6,1.8]}
]

const TREES=[
 # ======================================================================
 # 0 蒙德 · 自由之风（左 5 / 中 8：三选一 / 右 5）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="mond_l1",name="清泉与风车田",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="重订城郊田契、修复风车水渠：粮食产出 +12%，人口增长 +8%，全国城市每日满意度 +0.5。",
   flavor="「风带来种子，也带来自由。」老农夫把新麦种撒进城郊的黑土。",
   effects={food_mult=0.12,growth_mult=0.08,mood_day=0.5},on_complete={food=60,gold=30}},
  {id="mond_l2",name="晨曦酒庄酿造联合",wing=0,col=0,row=1,days=2,req=["mond_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🍷",
   desc="扶持晨曦酒庄与蒲公英酒坊联营：金币收入 +12%，商路收益 +10%，建造速度 +8%。",
   flavor="橡木桶滚过石板路，酒香顺着湖风飘向蒙德城。",
   effects={gold_mult=0.12,trade_mult=0.10,build_speed=0.08},on_complete={gold=80,wood=40}},
  {id="mond_l3",name="风车与风之翼工坊",wing=0,col=1,row=2,days=3,req=["mond_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚙",
   desc="风车锯木与风之翼织造全面铺开：生产力 +15%，建造速度 +12%，木材产出 +12%。",
   flavor="巨大的风车叶片缓缓转动，把自由的风织成帆布与羽翼。",
   effects={prod_mult=0.15,build_speed=0.12,wood_mult=0.12},on_complete={wood=80,crystals=2}},
  {id="mond_l4",name="蒙德自由港商路",wing=0,col=1,row=3,days=3,req=["mond_l3"],req_any=[],mutex=[],cond={min_tech=3},route=0,tag="财政",icon="💰",
   desc="开放荆夫港与清泉商道，贯通湖上贸易：商路收益 +18%，金币收入 +12%，人口增长 +10%。",
   flavor="货船自晨曦码头启航，自由港的钟声越过果酒湖。",
   effects={trade_mult=0.18,gold_mult=0.12,growth_mult=0.10},on_complete={gold=130,crystals=3}},
  {id="mond_l5",name="摘星风塔 · 丰饶自由港",wing=0,col=1,row=4,days=4,req=["mond_l4"],req_any=[],mutex=[],cond={},route=0,tag="奇观",icon="🏛",
   desc="落成摘星风塔并兴建自动风车总坊：金币收入 +20%，生产力 +15%，科研速度 +10%，建造速度 +10%。",
   flavor="摘星崖顶的风塔转动不息，蒙德的粮仓与钱袋一同充盈。",
   effects={gold_mult=0.20,prod_mult=0.15,research_mult=0.10,build_speed=0.10},on_complete={gold=220,crystals=4,mood=8,unlock_flag="mond_wonder_economy"}},
  # ---- 中轴：立国路线（三选一：千风自由联邦 / 西风骑士远征军 / 四风神权复兴） ----
  {id="mond_c0",name="自由之城的立国誓言",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重申蒙德不设君王的自由传统：全国每日满意度 +0.5，外交好感获取 +10%。",
   flavor="「愿风神护佑自由之民。」大教堂广场上的宣誓回荡在风里。",
   effects={mood_day=0.5,diplo_mult=0.10},on_complete={gold=40,food=30}},
  {id="mond_c1",name="西风骑士团大团长会议",wing=1,col=3,row=1,days=3,req=["mond_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="召集骑士团团长与教会代表共商国是：训练速度 +10%，外交好感获取 +8%，满意度 +0.3/日。",
   flavor="长桌两侧，剑与圣经并肩而坐；窗外风起，旗帜猎猎作响。",
   effects={train_speed=0.10,diplo_mult=0.08,mood_day=0.3},on_complete={starlight=30,food=40}},
  {id="mond_a1",name="⚔ 千风自由联邦",wing=1,col=2,row=2,days=3,req=["mond_c1"],req_any=[],mutex=["mond_b1","mond_b2","mond_d1","mond_d2"],cond={},route=1,tag="⚔ 自由联邦",icon="🕊",
   desc="以自由之名广邀列国缔结联邦：外交好感获取 +25%，商路收益 +10%，每日与各国关系 +0.15。",
   flavor="千风不止属于蒙德——它们吹过每一片渴望自由的国土。",
   effects={diplo_mult=0.25,trade_mult=0.10,affinity_day=0.15},on_complete={all_affinity=8,unlock_flag="mond_route_fed"}},
  {id="mond_a2",name="七国风语议会",wing=1,col=2,row=3,days=4,req=["mond_a1"],req_any=[],mutex=["mond_b1","mond_b2","mond_d1","mond_d2"],cond={min_allies=2},route=1,tag="⚔ 自由联邦",icon="🤝",
   desc="设七国风语议会于蒙德城：外交好感 +20%，盟友攻击与防御 +15%，国际威胁每日 -0.1。",
   flavor="七国的旗帜在同一阵风里舒展，议会厅中再无兵戈之声。",
   effects={diplo_mult=0.20,ally_atk=0.15,ally_def=0.15,threat_down=0.10},on_complete={all_affinity=10,starlight=70,crystals=3,unlock_flag="mond_federation"}},
  {id="mond_b1",name="⚔ 西风骑士远征军",wing=1,col=3,row=2,days=3,req=["mond_c1"],req_any=[],mutex=["mond_a1","mond_a2","mond_d1","mond_d2"],cond={},route=2,tag="⚔ 骑士远征",icon="⚔",
   desc="大团长亲率西风骑士出征，解放暴政之下的邻邦：攻击 +12%，行军速度 +15%，攻城伤害 +15%。",
   flavor="「风之所向，剑之所指。」远征军越过果酒湖的石桥。",
   effects={atk_mult=0.12,speed_mult=0.15,siege_mult=0.15},on_complete={spawn_elite={n=1,level=4,element=0,tag="西风远征先锋"},unlock_flag="mond_route_crusade"}},
  {id="mond_b2",name="四风守护远征军团",wing=1,col=3,row=3,days=4,req=["mond_b1"],req_any=[],mutex=["mond_a1","mond_a2","mond_d1","mond_d2"],cond={},route=2,tag="⚔ 骑士远征",icon="🛡",
   desc="以四风守护之名锻造铁骑远征军团：攻击 +18%，精锐攻击 +20%，行军速度 +10%，对天理伤害 +8%。",
   flavor="狼的末路、狮的獠牙、鹰的锐目、龙的威严——骑士们高呼四风之名。",
   effects={atk_mult=0.18,elite_atk=0.20,speed_mult=0.10,boss_dmg=0.08},on_complete={spawn_elite={n=2,level=5,element=0,tag="西风远征骑士"},gold=100,starlight=70,unlock_flag="mond_crusade"}},
  {id="mond_d1",name="⚔ 四风神权复兴",wing=1,col=4,row=2,days=3,req=["mond_c1"],req_any=[],mutex=["mond_a1","mond_a2","mond_b1","mond_b2"],cond={},route=3,tag="⚔ 四风神权",icon="🌪",
   desc="重开风神祭祀、复兴四风守护信仰：元素伤害 +18%，神明强度 +20%，全军元素精通 +30。",
   flavor="风龙废墟的残垣间，风元素再度汇聚成四道古老的身影。",
   effects={elem_mult=0.18,god_power=0.20,mastery_flat=30},on_complete={crystals=4,unlock_flag="mond_route_theo"}},
  {id="mond_d2",name="四风守护 · 风神觉醒",wing=1,col=4,row=3,days=4,req=["mond_d1"],req_any=[],mutex=["mond_a1","mond_a2","mond_b1","mond_b2"],cond={},route=3,tag="⚔ 四风神权",icon="🍃",
   desc="以四风守护之仪唤醒风神权柄：元素伤害 +20%，神明强度 +25%，主角攻击 +15%，深渊侵蚀增速 -0.04/日。",
   flavor="高天之上，风神睁开双眼；整个提瓦特的风都为之停驻一瞬。",
   effects={elem_mult=0.20,god_power=0.25,hero_atk=0.15,abyss_resist=0.04},on_complete={crystals=5,starlight=70,memories=1,unlock_flag="mond_four_winds"}},
  # ---- 右翼：军事与神明 ----
  {id="mond_r1",name="西风骑士团制式整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="统一骑士团编制与轮训制度：训练速度 +15%，全军防御 +8%。",
   flavor="新兵名册厚了一寸，西风剑穗在操场上排成整齐的银线。",
   effects={train_speed=0.15,def_mult=0.08},on_complete={gold=40,food=40}},
  {id="mond_r2",name="西风剑术与战阵操典",wing=2,col=5,row=1,days=3,req=["mond_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="整理西风剑术与小队战阵：攻击 +10%，防御 +10%，全军防御 +6。",
   flavor="剑光如风，阵型如林——这是骑士团代代相传的呼吸。",
   effects={atk_mult=0.10,def_mult=0.10,defense_flat=6},on_complete={spawn_elite={n=1,level=3,element=0,tag="西风剑士"}}},
  {id="mond_r3",name="西风精锐 · 疾行骑士",wing=2,col=6,row=2,days=3,req=["mond_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="授予战功卓著者「西风疾行」精锐称号：精锐攻击 +20%，精锐防御 +10%，行军速度 +10%，精锐编制 +2。",
   flavor="疾风掠过草原，只留下蒲公英的绒毛与敌人惊愕的双眼。",
   effects={elite_atk=0.20,elite_def=0.10,speed_mult=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=0,tag="西风疾行精锐"},unlock_flag="mond_elite"}},
  {id="mond_r4",name="风神巴巴托斯 · 千风颂歌",wing=2,col=6,row=3,days=4,req=["mond_r3"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="风神巴巴托斯亲授千风颂歌：神明强度 +25%，元素伤害 +15%，元素精通 +30，主角与神明回复 +15%。",
   flavor="吟游诗人的琴弦轻轻一拨，千风便应声而歌。",
   effects={god_power=0.25,elem_mult=0.15,mastery_flat=30,god_regen=0.15},on_complete={crystals=5,starlight=80,unlock_flag="mond_archon"}},
  {id="mond_r5",name="自由之风的终局远征",wing=2,col=5,row=5,days=5,req=["mond_r4"],req_any=["mond_a2","mond_b2","mond_d2"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="以自由之名发起终局远征：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +15%，全军生命 +10%。",
   flavor="「若天理要折断自由的翅膀，风便吹散整片天空。」",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.15,hp_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=0,tag="四风终焉骑士"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="mond_ultimate"}}
 ],
 # ======================================================================
 # 1 璃月 · 契约之岩（左 5 / 中 8：三选一 / 右 5）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="liy_l1",name="万民契约 · 民生新政",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="重订商港税契、平抑粮价，惠及码头工人与矿工：满意度 +0.5/日，金币收入 +10%，粮食产出 +8%。",
   flavor="「契约既成，食货流通，万民各安其业。」",
   effects={mood_day=0.5,gold_mult=0.10,food_mult=0.08},on_complete={gold=60,food=40}},
  {id="liy_l2",name="吃虎岩工坊复兴",wing=0,col=0,row=1,days=2,req=["liy_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚒",
   desc="重修吃虎岩工坊与码头栈桥：生产力 +12%，建造速度 +12%，木材产出 +10%。",
   flavor="炉火映红了岩壁，铁锤声从清晨响到日暮。",
   effects={prod_mult=0.12,build_speed=0.12,wood_mult=0.10},on_complete={wood=70,ore=40}},
  {id="liy_l3",name="黄金屋 · 摩拉铸币体系",wing=0,col=1,row=2,days=3,req=["liy_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🪙",
   desc="扩建黄金屋，统一摩拉成色与票据清算：金币收入 +18%，商路收益 +15%，生产力 +10%。",
   flavor="摩拉如流水般进出黄金屋，七国的商人都要学会听璃月港的潮声。",
   effects={gold_mult=0.18,trade_mult=0.15,prod_mult=0.10},on_complete={gold=150,crystals=2}},
  {id="liy_l4",name="层岩巨渊晶矿联合",wing=0,col=1,row=3,days=3,req=["liy_l3"],req_any=[],mutex=[],cond={min_cities=3},route=0,tag="财政",icon="⛏",
   desc="整编层岩巨渊矿队、重开晶矿竖井：矿石产出 +20%，木材产出 +10%，科研速度 +8%。",
   flavor="幽深矿道里，晶石折射出岩王帝君留下的微光。",
   effects={ore_mult=0.20,wood_mult=0.10,research_mult=0.08},on_complete={ore=100,crystals=3}},
  {id="liy_l5",name="群玉阁 · 万商云集",wing=0,col=1,row=4,days=4,req=["liy_l4"],req_any=[],mutex=[],cond={},route=0,tag="奇观",icon="🏛",
   desc="群玉阁落成，万商来朝：金币收入 +25%，商路收益 +25%，外交好感 +10%，生产力 +10%。",
   flavor="群玉阁悬于云端，一纸契约便可令七国商路改道。",
   effects={gold_mult=0.25,trade_mult=0.25,diplo_mult=0.10,prod_mult=0.10},on_complete={gold=250,crystals=4,mood=8,unlock_flag="liy_group_jade"}},
  # ---- 中轴：立国路线（三选一：七星商业帝国 / 仙众护国大阵 / 契约霸权统一） ----
  {id="liy_c0",name="岩王帝君的千年契约",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重温岩王帝君与璃月万民的千年契约：金币收入 +8%，外交好感 +10%，满意度 +0.5/日。",
   flavor="「契约是璃月的基石。」说书人拍下醒木，满堂肃然。",
   effects={gold_mult=0.08,diplo_mult=0.10,mood_day=0.5},on_complete={gold=50,mood=4}},
  {id="liy_c1",name="七星请仙典仪",wing=1,col=3,row=1,days=3,req=["liy_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="七星齐聚请仙典仪，重定港务与商律：科研速度 +8%，外交好感 +8%，金币收入 +6%。",
   flavor="香烟缭绕玉京台，七星的影子落在璃月港的万盏灯火上。",
   effects={research_mult=0.08,diplo_mult=0.08,gold_mult=0.06},on_complete={starlight=30,crystals=2}},
  {id="liy_a1",name="⚔ 七星商业帝国",wing=1,col=2,row=2,days=3,req=["liy_c1"],req_any=[],mutex=["liy_b1","liy_b2","liy_d1","liy_d2"],cond={},route=1,tag="⚔ 商业帝国",icon="🪙",
   desc="以七星光大璃月商道，用摩拉编织跨国商网：商路收益 +30%，金币收入 +20%，外交好感 +15%。",
   flavor="「有钱能使鬼推磨——何况只是七国的条约？」",
   effects={trade_mult=0.30,gold_mult=0.20,diplo_mult=0.15},on_complete={gold=160,all_affinity=8,unlock_flag="liy_route_merchant"}},
  {id="liy_a2",name="摩拉买通列国 · 商路垄断",wing=1,col=2,row=3,days=4,req=["liy_a1"],req_any=[],mutex=["liy_b1","liy_b2","liy_d1","liy_d2"],cond={min_allies=2},route=1,tag="⚔ 商业帝国",icon="💎",
   desc="以金元与商约买通列国，垄断大陆商路：金币收入 +20%，商路收益 +25%，外交好感 +20%，每日与各国关系 +0.08。",
   flavor="璃月港的账房先生们拨动算盘，七国的国库便跟着起伏。",
   effects={gold_mult=0.20,trade_mult=0.25,diplo_mult=0.20,affinity_day=0.08},on_complete={gold=300,all_affinity=10,crystals=4,unlock_flag="liy_merchant_empire"}},
  {id="liy_b1",name="⚔ 仙众护国大阵",wing=1,col=3,row=2,days=3,req=["liy_c1"],req_any=[],mutex=["liy_a1","liy_a2","liy_d1","liy_d2"],cond={},route=2,tag="⚔ 仙众护国",icon="🛡",
   desc="重祭三眼五显仙人，布下护国大阵：防御 +20%，全军防御 +12，精锐防御 +15%，全军生命 +8%。",
   flavor="绝云间云海翻涌，仙家身影在阵眼间若隐若现。",
   effects={def_mult=0.20,defense_flat=12,elite_def=0.15,hp_mult=0.08},on_complete={ore=80,spawn_elite={n=1,level=4,element=1,tag="归终机守卫"},unlock_flag="liy_route_fortress"}},
  {id="liy_b2",name="归终机堡垒群 · 铁壁璃月",wing=1,col=3,row=3,days=4,req=["liy_b1"],req_any=[],mutex=["liy_a1","liy_a2","liy_d1","liy_d2"],cond={min_tech=4},route=2,tag="⚔ 仙众护国",icon="🏯",
   desc="依古仙机关术修复归终机，构筑铁壁堡垒群：防御 +25%，生命 +12%，全军防御 +15，对天理伤害 +10%，建造速度 +10%。",
   flavor="归终机重新嗡鸣，岩元素护盾如群山般层层叠起。",
   effects={def_mult=0.25,hp_mult=0.12,defense_flat=15,boss_dmg=0.10,build_speed=0.10},on_complete={spawn_elite={n=2,level=5,element=1,tag="归终机重甲"},crystals=4,memories=1,unlock_flag="liy_fortress"}},
  {id="liy_d1",name="⚔ 契约霸权统一",wing=1,col=4,row=2,days=3,req=["liy_c1"],req_any=[],mutex=["liy_a1","liy_a2","liy_b1","liy_b2"],cond={},route=3,tag="⚔ 契约霸权",icon="⚔",
   desc="以千岩军为后盾，用剑与契约重定大陆秩序：攻击 +15%，攻城伤害 +20%，行军速度 +10%。",
   flavor="「普天之下，莫非王土；率土之滨，莫非契约。」",
   effects={atk_mult=0.15,siege_mult=0.20,speed_mult=0.10},on_complete={spawn_elite={n=1,level=4,element=1,tag="千岩霸军先锋"},unlock_flag="liy_route_hegemon"}},
  {id="liy_d2",name="千岩铁军 · 普天之下莫非契约",wing=1,col=4,row=3,days=4,req=["liy_d1"],req_any=[],mutex=["liy_a1","liy_a2","liy_b1","liy_b2"],cond={min_cities=4},route=3,tag="⚔ 契约霸权",icon="🏹",
   desc="千岩铁军踏遍群山，以契约一统大陆：攻击 +22%，攻城伤害 +25%，精锐攻击 +20%，对天理伤害 +10%。",
   flavor="千岩军的军旗插上最后一座城头，璃月的契约传遍山海。",
   effects={atk_mult=0.22,siege_mult=0.25,elite_atk=0.20,boss_dmg=0.10},on_complete={spawn_elite={n=2,level=5,element=1,tag="千岩霸军"},gold=120,starlight=70,unlock_flag="liy_contract_hegemony"}},
  # ---- 右翼：军事与神明 ----
  {id="liy_r1",name="千岩军制式整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="整编千岩军与各地守备：训练速度 +15%，全军防御 +10%。",
   flavor="千岩牢固，重嶂不移。新制的岩纹臂甲发到每一名士兵手中。",
   effects={train_speed=0.15,def_mult=0.10},on_complete={gold=50,food=40}},
  {id="liy_r2",name="千岩长枪与弩阵操典",wing=2,col=5,row=1,days=3,req=["liy_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="推广千岩长枪与归终弩阵：攻击 +10%，防御 +12%，全军防御 +8。",
   flavor="长枪如林，弩矢如雨——这是璃月港最沉默的城墙。",
   effects={atk_mult=0.10,def_mult=0.12,defense_flat=8},on_complete={spawn_elite={n=1,level=3,element=1,tag="千岩老兵"}}},
  {id="liy_r3",name="千岩精锐 · 不动如山",wing=2,col=6,row=2,days=3,req=["liy_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="册封「千岩不动」精锐：精锐防御 +25%，精锐攻击 +15%，全军生命 +10%，精锐编制 +2。",
   flavor="山崩于前而色不变，这便是千岩军的精锐。",
   effects={elite_def=0.25,elite_atk=0.15,hp_mult=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=1,tag="千岩不动精锐"},unlock_flag="liy_elite"}},
  {id="liy_r4",name="岩王帝君 · 天星镇世",wing=2,col=6,row=3,days=4,req=["liy_r3"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="岩王帝君亲临战场，天星再镇世间：神明强度 +25%，元素伤害 +15%，元素精通 +35，全军防御 +10。",
   flavor="「天动万象。」巨石坠落之处，一切邪祟尽归尘土。",
   effects={god_power=0.25,elem_mult=0.15,mastery_flat=35,defense_flat=10},on_complete={crystals=5,starlight=80,unlock_flag="liy_archon"}},
  {id="liy_r5",name="契约之岩的终局决战",wing=2,col=5,row=5,days=5,req=["liy_r4"],req_any=["liy_a2","liy_b2","liy_d2"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="以契约之名集结璃月全部力量迎战天理：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +15%，全军生命 +10%，全军防御 +10。",
   flavor="「契约已成，食言者当受食岩之罚。」岩王帝君举起长枪，指向虚伪的天空。",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.15,hp_mult=0.10,defense_flat=10},on_complete={spawn_elite={n=3,level=5,element=1,tag="天星近卫"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="liy_ultimate"}}
 ],
 # ======================================================================
 # 2 稻妻 · 永恒之雷（左 5 / 中 8：二选一 / 右 5）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="ina_l1",name="町民米市新政",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="整顿离岛与稻妻城米市，平抑粮价、鼓励町民垦殖：粮食产出 +12%，每日满意度 +0.5。",
   flavor="「米价稳了，町人的心也就稳了。」离岛的老米商收起账本。",
   effects={food_mult=0.12,mood_day=0.5},on_complete={food=60,gold=30}},
  {id="ina_l2",name="鸣神锻冶与玉钢工坊",wing=0,col=0,row=1,days=2,req=["ina_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚒",
   desc="复兴鸣神锻冶所与玉钢工坊：矿石产出 +15%，生产力 +12%，建造速度 +10%。",
   flavor="炉膛里的雷光映亮锻台，玉钢在锤下发出清越的鸣响。",
   effects={ore_mult=0.15,prod_mult=0.12,build_speed=0.10},on_complete={ore=70,wood=40}},
  {id="ina_l3",name="鸣神町人商业联合",wing=0,col=1,row=2,days=3,req=["ina_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🏮",
   desc="联合稻妻城町人与离岛商会：金币收入 +18%，商路收益 +15%，生产力 +10%。",
   flavor="花见坂的店铺挂出新灯，町人们把算盘拨得噼啪作响。",
   effects={gold_mult=0.18,trade_mult=0.15,prod_mult=0.10},on_complete={gold=120,crystals=2}},
  {id="ina_l4",name="清籁岛雷晶矿业",wing=0,col=1,row=3,days=3,req=["ina_l3"],req_any=[],mutex=[],cond={min_cities=3},route=0,tag="财政",icon="⛏",
   desc="开采清籁岛雷晶矿脉并重建雷暴观测所：矿石产出 +20%，科研速度 +10%，生产力 +10%。",
   flavor="清籁岛的雷暴终年不息，如今那轰鸣成了矿工们的号子。",
   effects={ore_mult=0.20,research_mult=0.10,prod_mult=0.10},on_complete={ore=100,crystals=3}},
  {id="ina_l5",name="天守阁 · 鸣神雷光奇观",wing=0,col=1,row=4,days=4,req=["ina_l4"],req_any=[],mutex=[],cond={},route=0,tag="奇观",icon="🏯",
   desc="于天守阁之巅筑鸣神雷光炮台与雷晶工坊：金币收入 +22%，生产力 +15%，建造速度 +15%，科研速度 +10%。",
   flavor="雷光自天守阁之巅直贯云霄，鸣神大社的樱花在电光中盛开。",
   effects={gold_mult=0.22,prod_mult=0.15,build_speed=0.15,research_mult=0.10},on_complete={gold=220,crystals=4,mood=8,unlock_flag="ina_thunder_wonder"}},
  # ---- 中轴：立国路线（二选一：开国维新 / 永恒铁幕） ----
  {id="ina_c0",name="稻妻幕府的永恒之誓",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重申幕府「永恒」之誓，整肃三奉行与武士秩序：每日满意度 +0.5，防御 +6%，训练速度 +8%。",
   flavor="「永恒并非停滞，而是雷光不灭。」天守阁的檐角划过一道紫电。",
   effects={mood_day=0.5,def_mult=0.06,train_speed=0.08},on_complete={food=40,gold=30}},
  {id="ina_c1",name="三奉行联席评议",wing=1,col=3,row=1,days=3,req=["ina_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="天领、勘定、社奉行三奉行联席议政：金币收入 +8%，科研速度 +8%，外交好感 +8%。",
   flavor="三柄家纹在烛火下并排铺开，争论声传出评议所很远。",
   effects={gold_mult=0.08,research_mult=0.08,diplo_mult=0.08},on_complete={starlight=30,gold=50}},
  {id="ina_a1",name="⚔ 开国维新 · 千手百眼",wing=1,col=2,row=2,days=3,req=["ina_c1"],req_any=[],mutex=["ina_b1","ina_b2","ina_b3"],cond={},route=1,tag="⚔ 开国维新",icon="🌅",
   desc="废除锁国令，敞开稻妻港口迎接万国商船：外交好感 +25%，科研速度 +15%，商路收益 +15%。",
   flavor="离岛的栈桥重新挤满异国商船，海风里带着久违的自由气息。",
   effects={diplo_mult=0.25,research_mult=0.15,trade_mult=0.15},on_complete={all_affinity=8,crystals=3,unlock_flag="ina_route_open"}},
  {id="ina_a2",name="解除锁国 · 万国通商",wing=1,col=2,row=3,days=3,req=["ina_a1"],req_any=[],mutex=["ina_b1","ina_b2","ina_b3"],cond={},route=1,tag="⚔ 开国维新",icon="🤝",
   desc="全面解除锁国，与列国互通有无：商路收益 +25%，金币收入 +15%，外交好感 +15%，科研速度 +10%。",
   flavor="「锁国锁不住人心，更锁不住雷光。」九条阵屋的旧令被付之一炬。",
   effects={trade_mult=0.25,gold_mult=0.15,diplo_mult=0.15,research_mult=0.10},on_complete={gold=160,all_affinity=8,unlock_flag="ina_open_country"}},
  {id="ina_a3",name="千手百眼 · 觉醒狂潮与跨海舰队",wing=1,col=2,row=4,days=4,req=["ina_a2"],req_any=[],mutex=["ina_b1","ina_b2","ina_b3"],cond={min_allies=1},route=1,tag="⚔ 开国维新",icon="🌊",
   desc="千手百眼之力普照列岛，觉醒狂潮席卷全国，并组建跨海舰队：元素伤害 +20%，元素精通 +40，行军速度 +15%，精锐生命 +10%。",
   flavor="千手百眼的神像在鸣神岛上睁开双眸，无数神之眼的光辉汇成星海。",
   effects={elem_mult=0.20,mastery_flat=40,speed_mult=0.15,elite_hp=0.10},on_complete={spawn_elite={n=2,level=5,element=2,tag="千手百眼舰队"},crystals=5,starlight=80,unlock_flag="ina_thousand_eyes"}},
  {id="ina_b1",name="⚔ 永恒铁幕 · 无想一刀",wing=1,col=4,row=2,days=3,req=["ina_c1"],req_any=[],mutex=["ina_a1","ina_a2","ina_a3"],cond={},route=2,tag="⚔ 永恒铁幕",icon="⚡",
   desc="收紧眼狩令，以永恒铁幕隔绝外世：防御 +20%，生命 +10%，精锐防御 +15%。",
   flavor="紫电在鸣神岛四周织成铁幕，海浪拍上结界时化作细碎的电光。",
   effects={def_mult=0.20,hp_mult=0.10,elite_def=0.15},on_complete={spawn_elite={n=1,level=4,element=2,tag="天领奉行铁卫"},unlock_flag="ina_route_eternity"}},
  {id="ina_b2",name="眼狩令 · 高压铁军",wing=1,col=4,row=3,days=3,req=["ina_b1"],req_any=[],mutex=["ina_a1","ina_a2","ina_a3"],cond={},route=2,tag="⚔ 永恒铁幕",icon="🛡",
   desc="以眼狩令强行收缴神之眼，高压整训幕府铁军：攻击 +15%，训练速度 +20%，攻城伤害 +15%，精锐攻击 +15%。",
   flavor="「愿望若会动摇永恒，便由幕府来保管。」天领奉行的黑甲踏过町街。",
   effects={atk_mult=0.15,train_speed=0.20,siege_mult=0.15,elite_atk=0.15},on_complete={spawn_elite={n=2,level=4,element=2,tag="眼狩奉行队"},gold=80}},
  {id="ina_b3",name="无想一刀 · 雷神无双",wing=1,col=4,row=4,days=4,req=["ina_b2"],req_any=[],mutex=["ina_a1","ina_a2","ina_a3"],cond={min_era=2},route=2,tag="⚔ 永恒铁幕",icon="🗡",
   desc="雷电影亲执无想一刀，以雷霆无念之力镇压一切敌手：神明强度 +35%，对天理伤害 +25%，主角攻击 +15%，元素伤害 +15%，攻击 +10%。",
   flavor="「此刻，寂灭之时。」刀光落下，连天空的帷幕也被一分为二。",
   effects={god_power=0.35,boss_dmg=0.25,hero_atk=0.15,elem_mult=0.15,atk_mult=0.10},on_complete={spawn_elite={n=2,level=5,element=2,tag="无想一刀亲卫"},crystals=5,starlight=80,unlock_flag="ina_musou"}},
  # ---- 右翼：军事与神明 ----
  {id="ina_r1",name="天领奉行军制整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="重整天领奉行与各藩军制：训练速度 +15%，全军防御 +8%。",
   flavor="阵屋的号令传遍诸岛，新编的幕府军列阵于白狐之野。",
   effects={train_speed=0.15,def_mult=0.08},on_complete={gold=40,food=40}},
  {id="ina_r2",name="鸣神剑道与薙刀操典",wing=2,col=5,row=1,days=3,req=["ina_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="颁行鸣神剑道与薙刀合击操典：攻击 +12%，全军防御 +6，行军速度 +6%。",
   flavor="刀光如电，薙刀如月——稻妻武士的呼吸与雷声同频。",
   effects={atk_mult=0.12,defense_flat=6,speed_mult=0.06},on_complete={spawn_elite={n=1,level=3,element=2,tag="幕府剑士"}}},
  {id="ina_r3",name="雷霆精锐 · 拔刀极意",wing=2,col=6,row=2,days=3,req=["ina_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="授予「雷霆拔刀」精锐称号：精锐攻击 +25%，精锐防御 +10%，行军速度 +10%，精锐编制 +2。",
   flavor="一步拔刀，雷光已至。敌军只听见刀刃归鞘的轻响。",
   effects={elite_atk=0.25,elite_def=0.10,speed_mult=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=2,tag="雷霆拔刀精锐"},unlock_flag="ina_elite"}},
  {id="ina_r4",name="雷电影 · 梦想一心",wing=2,col=6,row=3,days=4,req=["ina_r3"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="雷电影亲授「梦想一心」剑技：神明强度 +30%，元素伤害 +15%，元素精通 +35，主角攻击 +10%。",
   flavor="一心净土之中，雷光收敛成一柄无鞘之刀。",
   effects={god_power=0.30,elem_mult=0.15,mastery_flat=35,hero_atk=0.10},on_complete={crystals=5,starlight=80,unlock_flag="ina_archon"}},
  {id="ina_r5",name="永恒之雷的终局一闪",wing=2,col=5,row=5,days=5,req=["ina_r4"],req_any=["ina_a3","ina_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="将永恒之雷凝于一瞬，向虚伪之天挥出终局一闪：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +15%，全军生命 +10%。",
   flavor="「此刀，名为永恒。」紫电劈开虚假之天，露出其后真实的星空。",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.15,hp_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=2,tag="梦想一心亲卫"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="ina_ultimate"}}
 ],
 # ======================================================================
 # 3 须弥 · 智慧与沙海（左 4 / 中 8：二选一 / 右 6）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="sum_l1",name="雨林民生与巡林新政",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="整顿雨林巡林官制度，兴修化城郭水渠与粮仓：粮食产出 +12%，人口增长 +8%，每日满意度 +0.5。",
   flavor="巡林官拨开晨雾，雨林的果实重新装满村民的藤篮。",
   effects={food_mult=0.12,growth_mult=0.08,mood_day=0.5},on_complete={food=70}},
  {id="sum_l2",name="蔷薇与香料商路",wing=0,col=0,row=1,days=2,req=["sum_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🌹",
   desc="重开阿如村至奥摩斯港的香料商道：金币收入 +12%，商路收益 +15%，木材产出 +8%。",
   flavor="驼铃摇过沙丘，须弥蔷薇与香料的芬芳一路飘向港口。",
   effects={gold_mult=0.12,trade_mult=0.15,wood_mult=0.08},on_complete={gold=70,wood=50}},
  {id="sum_l3",name="净善宫智慧产业联合",wing=0,col=1,row=2,days=3,req=["sum_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="📚",
   desc="将教令院成果转化为智慧产业：科研速度 +20%，生产力 +12%，建造速度 +12%。",
   flavor="智慧不该只锁在智慧宫里——它沿着运河流进每一座工坊。",
   effects={research_mult=0.20,prod_mult=0.12,build_speed=0.12},on_complete={crystals=3,wood=80,gold=80}},
  {id="sum_l4",name="虚空终端 · 全自动智慧都市",wing=0,col=1,row=3,days=4,req=["sum_l3"],req_any=[],mutex=[],cond={min_tech=4},route=0,tag="奇观",icon="🧠",
   desc="以虚空终端联通全城，建成全自动智慧都市：科研速度 +25%，生产力 +20%，金币收入 +15%，元素结晶额外产出 +1。",
   flavor="千万条知识的溪流在虚空终端中交汇，汇成一座不需要睡眠的城市。",
   effects={research_mult=0.25,prod_mult=0.20,gold_mult=0.15,crystal_gain=1},on_complete={gold=200,crystals=6,unlock_flag="sum_akasha_city"}},
  # ---- 中轴：立国路线（二选一：世界树大启蒙 / 赤王沙漠帝国） ----
  {id="sum_c0",name="智慧之国的立国哲思",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="确立须弥「智慧普惠万民」的立国哲思：科研速度 +10%，每日满意度 +0.5。",
   flavor="「知识不是少数人的王座，而是所有人的灯火。」",
   effects={research_mult=0.10,mood_day=0.5},on_complete={starlight=30,crystals=2}},
  {id="sum_c1",name="教令院六大学派合议",wing=1,col=3,row=1,days=3,req=["sum_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="召六大贤者与学派代表合议国策：科研速度 +10%，外交好感 +8%，建造速度 +8%。",
   flavor="六大学派的徽记在教令院穹顶下并列，争论声惊起一群暝彩鸟。",
   effects={research_mult=0.10,diplo_mult=0.08,build_speed=0.08},on_complete={gold=50,food=40}},
  {id="sum_a1",name="⚔ 世界树大启蒙",wing=1,col=2,row=2,days=3,req=["sum_c1"],req_any=[],mutex=["sum_b1","sum_b2","sum_b3"],cond={},route=1,tag="⚔ 世界树启蒙",icon="🌳",
   desc="以世界树之名开启全民大启蒙：科研速度 +25%，元素伤害 +12%，深渊侵蚀增速 -0.05/日。",
   flavor="世界树的根须深入每一寸土地，智慧如晨露般洒向雨林与沙漠。",
   effects={research_mult=0.25,elem_mult=0.12,abyss_resist=0.05},on_complete={crystals=4,starlight=50,unlock_flag="sum_route_enlighten"}},
  {id="sum_a2",name="禁忌知识大净化",wing=1,col=2,row=3,days=3,req=["sum_a1"],req_any=[],mutex=["sum_b1","sum_b2","sum_b3"],cond={},route=1,tag="⚔ 世界树启蒙",icon="🧹",
   desc="以净善宫之力系统净化禁忌知识：深渊侵蚀增速 -0.08/日，神明强度 +15%，科研速度 +15%。",
   flavor="被污染的知识在草元素的光辉中褪去漆黑，化作滋养世界树的腐殖。",
   effects={abyss_resist=0.08,god_power=0.15,research_mult=0.15},on_complete={abyss_delta=-6,crystals=4,unlock_flag="sum_purify"}},
  {id="sum_a3",name="世界树贯通 · 地脉共鸣",wing=1,col=2,row=4,days=4,req=["sum_a2"],req_any=[],mutex=["sum_b1","sum_b2","sum_b3"],cond={min_tech=6},route=1,tag="⚔ 世界树启蒙",icon="🌿",
   desc="令世界树贯通地脉，彻底净化深渊：科研速度 +30%，元素伤害 +20%，元素精通 +45，深渊侵蚀增速 -0.10/日，天理苏醒减缓 0.05。",
   flavor="世界树的新叶在须弥城上空舒展，深渊的阴影在叶脉间寸寸消融。",
   effects={research_mult=0.30,elem_mult=0.20,mastery_flat=45,abyss_resist=0.10,awaken_slow=0.05},on_complete={abyss_delta=-8,memories=1,starlight=100,all_affinity=8,unlock_flag="sum_world_tree"}},
  {id="sum_b1",name="⚔ 赤王沙漠帝国",wing=1,col=4,row=2,days=3,req=["sum_c1"],req_any=[],mutex=["sum_a1","sum_a2","sum_a3"],cond={},route=2,tag="⚔ 赤王帝国",icon="🏜",
   desc="重拾赤王遗志，以沙漠为根基建立强权帝国：攻击 +15%，攻城伤害 +15%，金币收入 +10%，矿石产出 +10%。",
   flavor="沙海之下，赤王陵寝的机关重新转动；镀金旅团高举王旗。",
   effects={atk_mult=0.15,siege_mult=0.15,gold_mult=0.10,ore_mult=0.10},on_complete={spawn_elite={n=1,level=4,element=3,tag="赤王机关先锋"},gold=80,unlock_flag="sum_route_redking"}},
  {id="sum_b2",name="沙漠机关军团",wing=1,col=4,row=3,days=3,req=["sum_b1"],req_any=[],mutex=["sum_a1","sum_a2","sum_a3"],cond={},route=2,tag="⚔ 赤王帝国",icon="⚙",
   desc="量产赤王遗留的机关战偶，编成沙漠机关军团：攻击 +15%，生命 +12%，训练速度 +15%，生产力 +10%。",
   flavor="巨大的圣显机关在沙丘间列阵，每一步都令大地震颤。",
   effects={atk_mult=0.15,hp_mult=0.12,train_speed=0.15,prod_mult=0.10},on_complete={spawn_elite={n=2,level=5,element=3,tag="赤王机关卫士"},crystals=3}},
  {id="sum_b3",name="赤王陵寝 · 强权扩张",wing=1,col=4,row=4,days=4,req=["sum_b2"],req_any=[],mutex=["sum_a1","sum_a2","sum_a3"],cond={min_cities=4},route=2,tag="⚔ 赤王帝国",icon="👁",
   desc="开启赤王陵寝的武库，向四方强行扩张：攻击 +22%，攻城伤害 +25%，精锐攻击 +20%，对天理伤害 +10%。",
   flavor="「沙海终将吞没一切绿洲——包括天上那座虚假的岛。」",
   effects={atk_mult=0.22,siege_mult=0.25,elite_atk=0.20,boss_dmg=0.10},on_complete={spawn_elite={n=2,level=5,element=3,tag="赤王陵守卫"},gold=120,starlight=70,unlock_flag="sum_red_king"}},
  # ---- 右翼：军事与神明 ----
  {id="sum_r1",name="风纪官与佣兵整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="整编风纪官与各地佣兵团：训练速度 +15%，全军防御 +8%。",
   flavor="风纪官的红发在雨林边缘一闪而过，佣兵们收起散漫的笑。",
   effects={train_speed=0.15,def_mult=0.08},on_complete={gold=40,food=40}},
  {id="sum_r2",name="镀金旅团后勤与军械",wing=2,col=5,row=1,days=3,req=["sum_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="统一镀金旅团的后勤线与军械制式：攻击 +8%，金币收入 +6%，攻城伤害 +10%。",
   flavor="驼队载着新式弯刀与干粮，沿着商道走向每一处前线。",
   effects={atk_mult=0.08,gold_mult=0.06,siege_mult=0.10},on_complete={ore=60,wood=40}},
  {id="sum_r3",name="学府精锐 · 秘识武装",wing=2,col=6,row=2,days=3,req=["sum_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="为精锐部队配发教令院秘识武装：精锐攻击 +20%，精锐防御 +10%，元素伤害 +10%，精锐编制 +2。",
   flavor="精密的草元素符文在甲胄上流转，学府的精锐并非只会读书。",
   effects={elite_atk=0.20,elite_def=0.10,elem_mult=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=3,tag="学府秘识精锐"},unlock_flag="sum_elite"}},
  {id="sum_r4",name="灵蕈与机关协同战术",wing=2,col=6,row=3,days=3,req=["sum_r3"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🍄",
   desc="以灵蕈战兽与机关单位协同作战：攻击 +12%，全军防御 +8，生命 +8%，元素伤害 +8%。",
   flavor="灵蕈喷出孢子云雾，机关战偶踏雾而出——这是智慧与生命的合奏。",
   effects={atk_mult=0.12,defense_flat=8,hp_mult=0.08,elem_mult=0.08},on_complete={crystals=3,spawn_elite={n=1,level=5,element=3,tag="灵蕈战兽"}}},
  {id="sum_r5",name="小吉祥草王 · 净善宫梦醒",wing=2,col=5,row=4,days=4,req=["sum_r4"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="小吉祥草王自净善宫醒来，以梦与智慧庇佑须弥：神明强度 +28%，元素伤害 +18%，元素精通 +35，主角与神明回复 +12%。",
   flavor="「我听见了……每一片叶子的愿望。」净善宫的窗棂间透出温柔的绿光。",
   effects={god_power=0.28,elem_mult=0.18,mastery_flat=35,god_regen=0.12},on_complete={crystals=5,starlight=80,unlock_flag="sum_archon"}},
  {id="sum_r6",name="智慧之国的终局论辩",wing=2,col=6,row=5,days=5,req=["sum_r5"],req_any=["sum_a3","sum_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="以世界树全部智慧迎战天理，为文明给出最终答案：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +12%，元素伤害 +10%，生命 +10%。",
   flavor="「若答案是毁灭，那我们便写下另一个答案。」",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.12,hp_mult=0.10,elem_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=3,tag="世界树守护者"},starlight=150,crystals=6,abyss_delta=-6,unlock_flag="sum_ultimate"}}
 ],
 # ======================================================================
 # 4 枫丹 · 正义与发条（左 4 / 中 8：二选一 / 右 6）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="fon_l1",name="沫芒宫民生与供水新政",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="整顿枫丹廷供水与粮食配给，扩建沫芒宫粮仓：粮食产出 +10%，每日满意度 +0.5，木材产出 +8%。",
   flavor="清冽的泉水流入每家每户，沫芒宫的钟声也轻快了几分。",
   effects={food_mult=0.10,mood_day=0.5,wood_mult=0.08},on_complete={food=60,gold=40}},
  {id="fon_l2",name="白露港蒸汽航运",wing=0,col=0,row=1,days=2,req=["fon_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🚢",
   desc="以蒸汽轮船贯通白露港与枫丹廷运河：金币收入 +12%，商路收益 +15%，建造速度 +10%。",
   flavor="汽笛声划破海雾，白露港的吊臂昼夜不停。",
   effects={gold_mult=0.12,trade_mult=0.15,build_speed=0.10},on_complete={gold=70,wood=50}},
  {id="fon_l3",name="发条工坊量产革命",wing=0,col=1,row=2,days=3,req=["fon_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚙",
   desc="将发条机关从奢侈品变为大众工业品：生产力 +20%，建造速度 +15%，矿石产出 +12%。",
   flavor="流水线上，无数黄铜齿轮以同一节拍咬合转动。",
   effects={prod_mult=0.20,build_speed=0.15,ore_mult=0.12},on_complete={ore=70,crystals=3,wood=60}},
  {id="fon_l4",name="律庭自动化总厂 · 永动发条城",wing=0,col=1,row=3,days=4,req=["fon_l3"],req_any=[],mutex=[],cond={min_cities=3},route=0,tag="奇观",icon="🏭",
   desc="建成律庭自动化总厂，让整座枫丹廷成为永动发条城：生产力 +25%，金币收入 +20%，建造速度 +20%，科研速度 +12%，元素结晶额外产出 +1。",
   flavor="齿轮的海洋在枫丹廷地下轰鸣，整座城市像一枚精密的怀表。",
   effects={prod_mult=0.25,gold_mult=0.20,build_speed=0.20,research_mult=0.12,crystal_gain=1},on_complete={gold=220,crystals=6,unlock_flag="fon_clockwork_city"}},
  # ---- 中轴：立国路线（二选一：发条自动化霸权 / 律庭公义与古龙复权） ----
  {id="fon_c0",name="正义之国的律法基石",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重审枫丹律典，确立「正义面前人人平等」的基石：每日满意度 +0.5，金币收入 +8%，科研速度 +6%。",
   flavor="「律法不是枷锁，而是让所有人免于恐惧的堤坝。」",
   effects={mood_day=0.5,gold_mult=0.08,research_mult=0.06},on_complete={gold=50,mood=4}},
  {id="fon_c1",name="谕示裁定枢机听证",wing=1,col=3,row=1,days=3,req=["fon_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="重启谕示裁定枢机的公开听证：科研速度 +8%，外交好感 +10%。",
   flavor="巨大的枢机缓缓转动，将每一桩悬案化作可被审视的条文。",
   effects={research_mult=0.08,diplo_mult=0.10},on_complete={starlight=30,crystals=2}},
  {id="fon_a1",name="⚔ 发条自动化霸权",wing=1,col=2,row=2,days=3,req=["fon_c1"],req_any=[],mutex=["fon_b1","fon_b2","fon_b3"],cond={},route=1,tag="⚔ 发条霸权",icon="⚙",
   desc="以发条机关全面替代人力，确立工业霸权：生产力 +20%，金币收入 +15%，建造速度 +15%。",
   flavor="当第一万台发条机关走上街头，枫丹的对手们才意识到时代变了。",
   effects={prod_mult=0.20,gold_mult=0.15,build_speed=0.15},on_complete={gold=120,crystals=3,unlock_flag="fon_route_clockwork"}},
  {id="fon_a2",name="工业碾压 · 蒸汽武装化",wing=1,col=2,row=3,days=3,req=["fon_a1"],req_any=[],mutex=["fon_b1","fon_b2","fon_b3"],cond={},route=1,tag="⚔ 发条霸权",icon="🔧",
   desc="将蒸汽与发条工业全面转入军工：攻击 +12%，攻城伤害 +20%，生产力 +15%，训练速度 +15%。",
   flavor="铆钉与齿轮取代了刀剑，发条机关的洪流碾过战场。",
   effects={atk_mult=0.12,siege_mult=0.20,prod_mult=0.15,train_speed=0.15},on_complete={spawn_elite={n=2,level=4,element=4,tag="发条重装机关"},unlock_flag="fon_steam_arms"}},
  {id="fon_a3",name="发条精锐团 · 永动军团",wing=1,col=2,row=4,days=4,req=["fon_a2"],req_any=[],mutex=["fon_b1","fon_b2","fon_b3"],cond={min_tech=4},route=1,tag="⚔ 发条霸权",icon="🤖",
   desc="组建全发条驱动的永动军团：精锐攻击 +25%，精锐生命 +15%，生产力 +20%，攻击 +10%，精锐编制 +3。",
   flavor="永不停歇的齿轮心脏，在每一名发条精锐胸中跳动。",
   effects={elite_atk=0.25,elite_hp=0.15,prod_mult=0.20,atk_mult=0.10,elite_cap=3},on_complete={spawn_elite={n=3,level=5,element=4,tag="发条精锐团"},crystals=5,starlight=70,unlock_flag="fon_clockwork_legion"}},
  {id="fon_b1",name="⚔ 律庭公义与古龙复权",wing=1,col=4,row=2,days=3,req=["fon_c1"],req_any=[],mutex=["fon_a1","fon_a2","fon_a3"],cond={},route=2,tag="⚔ 古龙复权",icon="🐉",
   desc="以律庭公义重审神座，开启古龙复权之路：每日满意度 +1.0，外交好感 +20%，元素伤害 +10%。",
   flavor="「正义不该建立在窃取的力量之上。」那维莱特合上判决书。",
   effects={mood_day=1.0,diplo_mult=0.20,elem_mult=0.10},on_complete={all_affinity=8,abyss_delta=-4,unlock_flag="fon_route_dragon"}},
  {id="fon_b2",name="审判原始胎海 · 水龙人之约",wing=1,col=4,row=3,days=3,req=["fon_b1"],req_any=[],mutex=["fon_a1","fon_a2","fon_a3"],cond={},route=2,tag="⚔ 古龙复权",icon="🌊",
   desc="审判原始胎海，与水龙人缔结守护之约：深渊侵蚀增速 -0.08/日，神明强度 +18%，元素伤害 +15%，元素精通 +30。",
   flavor="胎海的水位在审判中缓缓退去，水龙人的低吟回荡在海底。",
   effects={abyss_resist=0.08,god_power=0.18,elem_mult=0.15,mastery_flat=30},on_complete={abyss_delta=-6,crystals=4,unlock_flag="fon_brine_sea"}},
  {id="fon_b3",name="归还古龙大权 · 无神之世",wing=1,col=4,row=4,days=4,req=["fon_b2"],req_any=[],mutex=["fon_a1","fon_a2","fon_a3"],cond={min_era=1},route=2,tag="⚔ 古龙复权",icon="👑",
   desc="将水神神座与神之心提前归还古龙，开启无神之世：神明强度 +25%，对天理伤害 +20%，天理苏醒减缓 0.10，深渊侵蚀增速 -0.06/日，主角攻击 +10%；完成时归还水神之心予古龙（古龙印记 +1）。",
   flavor="神座崩解，古龙重掌大权；枫丹的人们第一次以凡人的身份仰望天空。",
   effects={god_power=0.25,boss_dmg=0.20,awaken_slow=0.10,abyss_resist=0.06,hero_atk=0.10},on_complete={dragon_return=1,memories=1,starlight=90,crystals=5,mood=10,unlock_flag="fon_no_god_age"}},
  # ---- 右翼：军事与神明 ----
  {id="fon_r1",name="执律庭与警备队整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="整编执律庭警备队与特巡队：训练速度 +15%，全军防御 +8%。",
   flavor="警备队的靴声整齐划一地踏过枫丹廷的石板路。",
   effects={train_speed=0.15,def_mult=0.08},on_complete={gold=50,food=40}},
  {id="fon_r2",name="发条火器与铳械工坊",wing=2,col=5,row=1,days=3,req=["fon_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🔫",
   desc="统一发条火器与铳械制式：攻击 +10%，攻城伤害 +12%，建造速度 +8%。",
   flavor="铳管在车床上旋转，黄铜弹壳堆成小山。",
   effects={atk_mult=0.10,siege_mult=0.12,build_speed=0.08},on_complete={ore=60,gold=40}},
  {id="fon_r3",name="律庭精锐 · 火器狙击",wing=2,col=6,row=2,days=3,req=["fon_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="组建装备发条狙击铳的律庭精锐：精锐攻击 +22%，精锐防御 +10%，元素伤害 +8%，精锐编制 +2。",
   flavor="一声铳响，三百步外的靶心应声而碎。",
   effects={elite_atk=0.22,elite_def=0.10,elem_mult=0.08,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=4,tag="律庭火器精锐"},unlock_flag="fon_elite"}},
  {id="fon_r4",name="美露莘谍报与海渊战术",wing=2,col=6,row=3,days=3,req=["fon_r3"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🔍",
   desc="以美露莘的敏锐感官建立谍报网，演练海渊战术：攻击 +12%，行军速度 +10%，全军防御 +8，元素伤害 +8%。",
   flavor="美露莘湿漉漉的眼睛眨了眨，敌人的部署已尽在掌握。",
   effects={atk_mult=0.12,speed_mult=0.10,defense_flat=8,elem_mult=0.08},on_complete={crystals=3,gold=80}},
  {id="fon_r5",name="水神芙宁娜 · 万众瞩目",wing=2,col=5,row=4,days=4,req=["fon_r4"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="水神芙宁娜亲临舞台，以万众瞩目凝聚水之权柄：神明强度 +28%，元素伤害 +18%，元素精通 +35，主角与神明回复 +12%。",
   flavor="聚光灯下，芙宁娜展开双臂：「好戏——开场！」",
   effects={god_power=0.28,elem_mult=0.18,mastery_flat=35,god_regen=0.12},on_complete={crystals=5,starlight=80,unlock_flag="fon_archon"}},
  {id="fon_r6",name="正义之国的终局审判",wing=2,col=6,row=5,days=5,req=["fon_r5"],req_any=["fon_a3","fon_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="以正义之国全部力量开启终局审判：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +12%，生命 +10%，元素伤害 +10%。",
   flavor="「天理，你亦在被告席上。」审判庭的钟声为最后一案而鸣。",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.12,hp_mult=0.10,elem_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=4,tag="终审律庭近卫"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="fon_ultimate"}}
 ],
 # ======================================================================
 # 5 纳塔 · 燃素与圣火（左 5 / 中 8：二选一 / 右 5）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="nat_l1",name="六大部族民生共济",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="联合六大部族共济民生，兴修部族集市与粮仓：粮食产出 +10%，人口增长 +8%，每日满意度 +0.5。",
   flavor="「无人独自战斗，也无人独自挨饿。」部族长老们击掌为誓。",
   effects={food_mult=0.10,growth_mult=0.08,mood_day=0.5},on_complete={food=70,wood=40}},
  {id="nat_l2",name="悬木人龙车商路",wing=0,col=0,row=1,days=2,req=["nat_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🦎",
   desc="以悬木人的龙车打通部族商路：金币收入 +10%，商路收益 +15%，建造速度 +10%。",
   flavor="巨大的龙车碾过火山灰大道，车厢里堆满黑曜石与香料。",
   effects={gold_mult=0.10,trade_mult=0.15,build_speed=0.10},on_complete={gold=70,wood=50}},
  {id="nat_l3",name="回声之子黑曜锻造",wing=0,col=1,row=2,days=3,req=["nat_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚒",
   desc="复兴回声之子的黑曜石锻造工艺：矿石产出 +20%，生产力 +15%，建造速度 +10%。",
   flavor="黑曜石在岩浆余温中淬火，发出清脆如钟鸣的响声。",
   effects={ore_mult=0.20,prod_mult=0.15,build_speed=0.10},on_complete={ore=90,crystals=2}},
  {id="nat_l4",name="流泉之众燃素温泉商港",wing=0,col=1,row=3,days=3,req=["nat_l3"],req_any=[],mutex=[],cond={min_cities=3},route=0,tag="财政",icon="♨",
   desc="开发流泉之众的燃素温泉与商港：金币收入 +18%，商路收益 +15%，粮食产出 +10%。",
   flavor="温泉蒸汽与海风在商港上空交织，旅人们卸下一身疲惫。",
   effects={gold_mult=0.18,trade_mult=0.15,food_mult=0.10},on_complete={gold=140,crystals=3}},
  {id="nat_l5",name="圣火燃素祭坛 · 部族共荣",wing=0,col=1,row=4,days=4,req=["nat_l4"],req_any=[],mutex=[],cond={},route=0,tag="奇观",icon="🏛",
   desc="落成圣火燃素祭坛并让六部共享燃素红利：金币收入 +20%，生产力 +15%，训练速度 +15%，每日满意度 +0.8。",
   flavor="圣火在祭坛中央升腾，六部族的图腾在火光中交相辉映。",
   effects={gold_mult=0.20,prod_mult=0.15,train_speed=0.15,mood_day=0.8},on_complete={gold=220,crystals=5,mood=10,unlock_flag="nat_sacred_flame"}},
  # ---- 中轴：立国路线（二选一：归火圣夜·万众一心 / 黑曜燃素征服） ----
  {id="nat_c0",name="火之国的部族盟约",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重订六大部族盟约：每日满意度 +0.5，攻击 +6%，外交好感 +8%。",
   flavor="六枚部族徽记烙在同一块黑曜石板上，永不褪色。",
   effects={mood_day=0.5,atk_mult=0.06,diplo_mult=0.08},on_complete={food=40,gold=40}},
  {id="nat_c1",name="归火圣夜巡礼重启",wing=1,col=3,row=1,days=3,req=["nat_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="重启归火圣夜巡礼，唤醒古名与燃素之力：元素伤害 +8%，神明强度 +8%，每日满意度 +0.4。",
   flavor="圣火燃起，巡礼者的歌声在夜空中与远古的回响交汇。",
   effects={elem_mult=0.08,god_power=0.08,mood_day=0.4},on_complete={crystals=3,starlight=30}},
  {id="nat_a1",name="⚔ 归火圣夜 · 万众一心",wing=1,col=2,row=2,days=3,req=["nat_c1"],req_any=[],mutex=["nat_b1","nat_b2","nat_b3"],cond={},route=1,tag="⚔ 归火圣夜",icon="🔥",
   desc="以归火圣夜凝聚六部族与万民之心：神明强度 +18%，元素伤害 +12%，外交好感 +20%。",
   flavor="「无人独自战斗！」归火圣夜的呼声传遍纳塔的每一座火山。",
   effects={god_power=0.18,elem_mult=0.12,diplo_mult=0.20},on_complete={all_affinity=8,crystals=3,unlock_flag="nat_route_unity"}},
  {id="nat_a2",name="古名传承 · 还魂军团",wing=1,col=2,row=3,days=3,req=["nat_a1"],req_any=[],mutex=["nat_b1","nat_b2","nat_b3"],cond={},route=1,tag="⚔ 归火圣夜",icon="🪶",
   desc="复兴古名传承，让阵亡勇士借圣火还魂再战：生命 +12%，精锐生命 +15%，元素伤害 +12%，训练速度 +15%。",
   flavor="古名在石碑上亮起，倒下的战士睁开双眼，重新握紧武器。",
   effects={hp_mult=0.12,elite_hp=0.15,elem_mult=0.12,train_speed=0.15},on_complete={spawn_elite={n=2,level=5,element=5,tag="古名还魂战士"},crystals=3,memories=1,unlock_flag="nat_ancient_names"}},
  {id="nat_a3",name="七国协防 · 无人独自战斗",wing=1,col=2,row=4,days=4,req=["nat_a2"],req_any=[],mutex=["nat_b1","nat_b2","nat_b3"],cond={min_allies=2},route=1,tag="⚔ 归火圣夜",icon="🤝",
   desc="将「无人独自战斗」的信念推广为七国协防体系：盟友攻击与防御 +20%，外交好感 +20%，神明强度 +15%。",
   flavor="来自七国的援军与部族战士并肩站在圣火城头，深渊潮水在呐喊中退去。",
   effects={ally_atk=0.20,ally_def=0.20,diplo_mult=0.20,god_power=0.15},on_complete={all_affinity=12,spawn_elite={n=2,level=5,element=5,tag="七国协防勇士"},starlight=90,unlock_flag="nat_seven_aid"}},
  {id="nat_b1",name="⚔ 黑曜燃素征服",wing=1,col=4,row=2,days=3,req=["nat_c1"],req_any=[],mutex=["nat_a1","nat_a2","nat_a3"],cond={},route=2,tag="⚔ 燃素征服",icon="🌋",
   desc="以黑曜石与燃素铸就征服之师：攻击 +15%，行军速度 +15%，元素伤害 +12%。",
   flavor="黑曜战旗插上火山口，燃素的烈焰照亮了远方七国的轮廓。",
   effects={atk_mult=0.15,speed_mult=0.15,elem_mult=0.12},on_complete={spawn_elite={n=1,level=4,element=5,tag="黑曜燃素先锋"},unlock_flag="nat_route_conquest"}},
  {id="nat_b2",name="极速焦土 · 燃素攻城军",wing=1,col=4,row=3,days=3,req=["nat_b1"],req_any=[],mutex=["nat_a1","nat_a2","nat_a3"],cond={},route=2,tag="⚔ 燃素征服",icon="🛞",
   desc="组建极速机动的燃素攻城军，所过之处焦土千里：行军速度 +20%，攻城伤害 +25%，攻击 +12%。",
   flavor="龙车拖着燃素火箱疾驰，城墙在他们的怒吼中崩塌。",
   effects={speed_mult=0.20,siege_mult=0.25,atk_mult=0.12},on_complete={spawn_elite={n=2,level=4,element=5,tag="燃素攻城队"},gold=80}},
  {id="nat_b3",name="狂暴火伤 · 黑曜战神",wing=1,col=4,row=4,days=4,req=["nat_b2"],req_any=[],mutex=["nat_a1","nat_a2","nat_a3"],cond={min_cities=4},route=2,tag="⚔ 燃素征服",icon="☄",
   desc="唤醒黑曜战神的狂暴之力：攻击 +20%，元素伤害 +25%，对天理伤害 +20%，主角攻击 +12%，精锐攻击 +15%。",
   flavor="熔岩自裂谷中喷涌，黑曜战神的咆哮令天空燃烧。",
   effects={atk_mult=0.20,elem_mult=0.25,boss_dmg=0.20,hero_atk=0.12,elite_atk=0.15},on_complete={spawn_elite={n=2,level=5,element=5,tag="黑曜战神亲卫"},crystals=5,starlight=70,unlock_flag="nat_obsidian_war"}},
  # ---- 右翼：军事与神明 ----
  {id="nat_r1",name="部族战士统一征训",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="统一六大部族战士征训与轮战制度：训练速度 +15%，攻击 +6%。",
   flavor="各部族的年轻战士在圣火城下同吃同住同训练。",
   effects={train_speed=0.15,atk_mult=0.06},on_complete={food=50,gold=40}},
  {id="nat_r2",name="燃素武器与战舞操典",wing=2,col=5,row=1,days=3,req=["nat_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="为战士配发燃素武器并整理部族战舞：攻击 +12%，全军防御 +6，行军速度 +8%。",
   flavor="战舞的鼓点愈敲愈急，燃素长刃在夜色中划出赤红弧光。",
   effects={atk_mult=0.12,defense_flat=6,speed_mult=0.08},on_complete={spawn_elite={n=1,level=3,element=5,tag="部族战舞勇士"}}},
  {id="nat_r3",name="燃素精锐 · 战魂不灭",wing=2,col=6,row=2,days=3,req=["nat_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="册封「战魂不灭」燃素精锐：精锐攻击 +22%，精锐生命 +15%，元素伤害 +10%，精锐编制 +2。",
   flavor="他们的战魂如燃素般不灭——倒下，只为了再次站起。",
   effects={elite_atk=0.22,elite_hp=0.15,elem_mult=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=5,tag="燃素战魂精锐"},unlock_flag="nat_elite"}},
  {id="nat_r4",name="火神玛薇卡 · 焚天圣火",wing=2,col=6,row=3,days=4,req=["nat_r3"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="火神玛薇卡驭圣火降临：神明强度 +28%，元素伤害 +20%，元素精通 +35，主角攻击 +10%。",
   flavor="「燃素不灭，圣火永燃！」玛薇卡的战意化作焚天的赤焰。",
   effects={god_power=0.28,elem_mult=0.20,mastery_flat=35,hero_atk=0.10},on_complete={crystals=5,starlight=80,unlock_flag="nat_archon"}},
  {id="nat_r5",name="燃素之火的终局决战",wing=2,col=5,row=5,days=5,req=["nat_r4"],req_any=["nat_a3","nat_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="将燃素之火燃至巅峰，迎战虚伪之天：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +12%，生命 +10%，元素伤害 +10%。",
   flavor="圣火自纳塔燃起，越过山海，直扑那虚假的苍穹。",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.12,hp_mult=0.10,elem_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=5,tag="圣火终焉战魂"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="nat_ultimate"}}
 ],
 # ======================================================================
 # 6 至冬 · 冰之女皇（左 4 / 中 8：二选一 / 右 6）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="snez_l1",name="冰原暖炉与粮食配给",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="为极寒的冰原城镇配给暖炉与口粮：粮食产出 +12%，每日满意度 +0.5。",
   flavor="风雪拍打窗棂，屋内的暖炉与黑麦面包让人忘却严寒。",
   effects={food_mult=0.12,mood_day=0.5},on_complete={food=80}},
  {id="snez_l2",name="北国银行信用体系",wing=0,col=0,row=1,days=2,req=["snez_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🏦",
   desc="以北国银行统一票据与信用体系：金币收入 +15%，商路收益 +10%，建造速度 +8%。",
   flavor="北国银行的票据在七国流通，连风雪也挡不住资本的车轮。",
   effects={gold_mult=0.15,trade_mult=0.10,build_speed=0.08},on_complete={gold=90}},
  {id="snez_l3",name="冰钢重工联合体",wing=0,col=1,row=2,days=3,req=["snez_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⚒",
   desc="整合冰钢冶炼与重型工坊：矿石产出 +20%，生产力 +15%，木材产出 +10%。",
   flavor="冰钢在极低温下锻成，泛着令人生畏的冷蓝色泽。",
   effects={ore_mult=0.20,prod_mult=0.15,wood_mult=0.10},on_complete={ore=90,wood=60,crystals=2}},
  {id="snez_l4",name="至冬宫 · 北国冰钢兵工厂",wing=0,col=1,row=3,days=4,req=["snez_l3"],req_any=[],mutex=[],cond={min_cities=3},route=0,tag="奇观",icon="🏭",
   desc="于至冬宫旁落成北国冰钢兵工厂：生产力 +25%，金币收入 +20%，训练速度 +20%，建造速度 +15%。",
   flavor="兵工厂的烟囱在极夜里吐出白雾，流水线尽头是一排排冰钢战甲。",
   effects={prod_mult=0.25,gold_mult=0.20,train_speed=0.20,build_speed=0.15},on_complete={gold=220,crystals=5,unlock_flag="snez_ice_steel"}},
  # ---- 中轴：立国路线（二选一：愚人众暗影筹谋 / 女皇铁血弑神） ----
  {id="snez_c0",name="冰之女皇的绝对敕令",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="重申冰之女皇的绝对权威与敕令：每日满意度 +0.5，攻击 +6%，金币收入 +6%。",
   flavor="「愚人众听令：为了至冬，为了不再流泪的明日。」",
   effects={mood_day=0.5,atk_mult=0.06,gold_mult=0.06},on_complete={gold=50,food=40}},
  {id="snez_c1",name="愚人众执行官圆桌",wing=1,col=3,row=1,days=3,req=["snez_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="召开愚人众执行官圆桌会议：外交好感 +10%，科研速度 +8%，训练速度 +8%。",
   flavor="圆桌旁，执行官们各怀心思，却都在女皇的目光下低下了头。",
   effects={diplo_mult=0.10,research_mult=0.08,train_speed=0.08},on_complete={starlight=30,gold=60}},
  {id="snez_a1",name="⚔ 愚人众暗影筹谋",wing=1,col=2,row=2,days=3,req=["snez_c1"],req_any=[],mutex=["snez_b1","snez_b2","snez_b3"],cond={},route=1,tag="⚔ 暗影筹谋",icon="🕯",
   desc="以愚人众编织遍布七国的暗影网络：金币收入 +15%，外交好感 +20%，商路收益 +15%。",
   flavor="使团、密探、银行家——至冬的影子先于军队抵达每一座都城。",
   effects={gold_mult=0.15,diplo_mult=0.20,trade_mult=0.15},on_complete={gold=150,crystals=3,unlock_flag="snez_route_shadow"}},
  {id="snez_a2",name="廉价购心 · 北国银行金弹",wing=1,col=2,row=3,days=3,req=["snez_a1"],req_any=[],mutex=["snez_b1","snez_b2","snez_b3"],cond={},route=1,tag="⚔ 暗影筹谋",icon="💰",
   desc="以北国银行的金弹低价收购列国神之心：金币收入 +25%，外交好感 +15%，每枚神之心伤害加成 +8%。",
   flavor="「四百摩拉，买一枚神之心——很公道，不是吗？」",
   effects={gold_mult=0.25,diplo_mult=0.15,gnosis_power=0.08},on_complete={gold=200,crystals=4,unlock_flag="snez_buy_hearts"}},
  {id="snez_a3",name="离间瓦解七国 · 暗影帝国",wing=1,col=2,row=4,days=4,req=["snez_a2"],req_any=[],mutex=["snez_b1","snez_b2","snez_b3"],cond={min_tech=4},route=1,tag="⚔ 暗影筹谋",icon="🎭",
   desc="离间瓦解七国同盟，建立暗影帝国：外交好感 +25%，每枚神之心伤害加成 +15%，虚假之天屏障额外削弱 0.06，金币收入 +15%。",
   flavor="七国的使节在至冬的宴会上互相猜忌，而女皇只是安静地举杯。",
   effects={diplo_mult=0.25,gnosis_power=0.15,shield_break=0.06,gold_mult=0.15},on_complete={gold=250,starlight=90,memories=1,unlock_flag="snez_shadow_empire"}},
  {id="snez_b1",name="⚔ 女皇铁血弑神",wing=1,col=4,row=2,days=3,req=["snez_c1"],req_any=[],mutex=["snez_a1","snez_a2","snez_a3"],cond={},route=2,tag="⚔ 铁血弑神",icon="👑",
   desc="以铁血手段直面天理，组建弑神之师：攻击 +15%，对天理伤害 +15%，防御 +10%。",
   flavor="「若神明不垂怜世人，那便由至冬来终结神明。」",
   effects={atk_mult=0.15,boss_dmg=0.15,def_mult=0.10},on_complete={spawn_elite={n=1,level=4,element=6,tag="愚人众死士"},unlock_flag="snez_route_tsaritsa"}},
  {id="snez_b2",name="邪眼军团 · 强夺七心",wing=1,col=4,row=3,days=3,req=["snez_b1"],req_any=[],mutex=["snez_a1","snez_a2","snez_a3"],cond={},route=2,tag="⚔ 铁血弑神",icon="🔮",
   desc="量产邪眼武装，组建强夺神之心的邪眼军团：攻击 +18%，精锐攻击 +20%，每枚神之心伤害加成 +20%，攻城伤害 +15%。",
   flavor="邪眼的紫光在风雪中连成一片，七枚神之心将成为弑神的钥匙。",
   effects={atk_mult=0.18,elite_atk=0.20,gnosis_power=0.20,siege_mult=0.15},on_complete={spawn_elite={n=2,level=5,element=6,tag="邪眼执行官卫队"},crystals=4,unlock_flag="snez_delusion_legion"}},
  {id="snez_b3",name="冰封天理 · 硬刚苍穹",wing=1,col=4,row=4,days=4,req=["snez_b2"],req_any=[],mutex=["snez_a1","snez_a2","snez_a3"],cond={min_era=2},route=2,tag="⚔ 铁血弑神",icon="❄",
   desc="以至冬极寒冰封天理，正面硬撼苍穹：攻击 +22%，对天理伤害 +30%，主角攻击 +12%，每枚神之心伤害加成 +20%，生命 +10%。",
   flavor="冰晶沿着虚假之天的裂缝蔓延，至冬的军旗在苍穹之下猎猎作响。",
   effects={atk_mult=0.22,boss_dmg=0.30,hero_atk=0.12,gnosis_power=0.20,hp_mult=0.10},on_complete={spawn_elite={n=2,level=5,element=6,tag="弑神冰钢亲卫"},crystals=5,starlight=80,unlock_flag="snez_defy_celestia"}},
  # ---- 右翼：军事与神明 ----
  {id="snez_r1",name="北国冰钢军制整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="整编北国冰钢军团：训练速度 +15%，全军防御 +10%。",
   flavor="冰钢军团的方阵踏过雪原，脚步声如冰川崩裂。",
   effects={train_speed=0.15,def_mult=0.10},on_complete={gold=50,food=50}},
  {id="snez_r2",name="严寒补给与装甲后勤",wing=2,col=5,row=1,days=3,req=["snez_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🎒",
   desc="建立严寒补给线与重装甲后勤：攻击 +8%，生命 +8%，攻城伤害 +12%。",
   flavor="补给雪橇在暴风雪中排成长龙，将热汤与炮弹送往前线。",
   effects={atk_mult=0.08,hp_mult=0.08,siege_mult=0.12},on_complete={ore=70,wood=40}},
  {id="snez_r3",name="愚人精锐 · 严阵以待",wing=2,col=6,row=2,days=3,req=["snez_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="册封「愚人严阵」精锐：精锐攻击 +20%，精锐防御 +15%，精锐生命 +10%，精锐编制 +2。",
   flavor="严阵以待，纹丝不动——他们是至冬最冷的那把刀。",
   effects={elite_atk=0.20,elite_def=0.15,elite_hp=0.10,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=6,tag="愚人严阵精锐"},unlock_flag="snez_elite"}},
  {id="snez_r4",name="邪眼武装与执行官战术",wing=2,col=6,row=3,days=3,req=["snez_r3"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="普及邪眼武装并演练执行官战术：攻击 +14%，全军防御 +8，元素伤害 +10%，对天理伤害 +8%。",
   flavor="执行官亲临战阵，邪眼的光芒令元素都为之颤栗。",
   effects={atk_mult=0.14,defense_flat=8,elem_mult=0.10,boss_dmg=0.08},on_complete={crystals=3,spawn_elite={n=1,level=5,element=6,tag="执行官侍从"}}},
  {id="snez_r5",name="冰之女皇 · 苍翠冰誓",wing=2,col=5,row=4,days=4,req=["snez_r4"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="冰之女皇亲颂苍翠冰誓，凝聚至冬全境冰元素权柄：神明强度 +28%，元素伤害 +18%，元素精通 +35，对天理伤害 +10%。",
   flavor="「我向你们承诺——终有一日，冰雪会覆盖那虚假的天穹。」",
   effects={god_power=0.28,elem_mult=0.18,mastery_flat=35,boss_dmg=0.10},on_complete={crystals=5,starlight=80,unlock_flag="snez_archon"}},
  {id="snez_r6",name="至冬的终局弑神之战",wing=2,col=6,row=5,days=5,req=["snez_r5"],req_any=["snez_a3","snez_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="至冬倾尽全力迎战天理：攻击 +20%，对天理伤害 +30%，主角攻击 +15%，神明强度 +12%，生命 +10%。",
   flavor="「以冰为誓，以血为契——向天理宣战！」",
   effects={atk_mult=0.20,boss_dmg=0.30,hero_atk=0.15,god_power=0.12,hp_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=6,tag="至冬弑神近卫"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="snez_ultimate"}}
 ],
 # ======================================================================
 # 7 星旅盟 · 群星与命运（左 5 / 中 8：二选一 / 右 5）
 # ======================================================================
 [
  # ---- 左翼：经济与内政 ----
  {id="sta_l1",name="星渡城拓荒共济",wing=0,col=0,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="民生",icon="🌾",
   desc="以星渡城为根基兴修水利与共济粮仓：粮食产出 +15%，人口增长 +10%，每日满意度 +0.5。",
   flavor="星渡城的篝火旁，来自各地的旅人分享着同一锅热汤。",
   effects={food_mult=0.15,growth_mult=0.10,mood_day=0.5},on_complete={food=80,wood=50}},
  {id="sta_l2",name="群星商路与行商驿站",wing=0,col=0,row=1,days=2,req=["sta_l1"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="🧭",
   desc="沿星渡城铺设行商驿站与群星商路：金币收入 +12%，商路收益 +15%，建造速度 +10%。",
   flavor="驿站的灯火彻夜不熄，行商们在星空下交换远方的消息。",
   effects={gold_mult=0.12,trade_mult=0.15,build_speed=0.10},on_complete={gold=80,wood=50}},
  {id="sta_l3",name="星辉工坊与星界采掘",wing=0,col=1,row=2,days=3,req=["sta_l2"],req_any=[],mutex=[],cond={},route=0,tag="产业",icon="⛏",
   desc="建立星辉工坊与星界采掘队：矿石产出 +20%，生产力 +15%，元素结晶额外产出 +1。",
   flavor="星辉矿石在熔炉中发出柔和的银光，仿佛把夜空锻进了兵刃。",
   effects={ore_mult=0.20,prod_mult=0.15,crystal_gain=1},on_complete={ore=80,crystals=3}},
  {id="sta_l4",name="星渡自由港与万国商栈",wing=0,col=1,row=3,days=3,req=["sta_l3"],req_any=[],mutex=[],cond={min_tech=3},route=0,tag="财政",icon="🚩",
   desc="开放星渡自由港，招徕万国商栈：金币收入 +20%，商路收益 +20%，外交好感 +10%。",
   flavor="不出三日，星渡码头的旗帜便多了七种颜色。",
   effects={gold_mult=0.20,trade_mult=0.20,diplo_mult=0.10},on_complete={gold=160,crystals=3}},
  {id="sta_l5",name="星界观测塔 · 群星自动化",wing=0,col=1,row=4,days=4,req=["sta_l4"],req_any=[],mutex=[],cond={min_cities=2},route=0,tag="奇观",icon="🔭",
   desc="落成星界观测塔并推行群星自动化：科研速度 +20%，生产力 +20%，金币收入 +15%，元素结晶额外产出 +1。",
   flavor="观测塔的穹顶缓缓打开，群星的轨迹被一一刻进城市的齿轮。",
   effects={research_mult=0.20,prod_mult=0.20,gold_mult=0.15,crystal_gain=1},on_complete={gold=220,crystals=6,mood=8,unlock_flag="sta_observatory"}},
  # ---- 中轴：立国路线（二选一：七国调停同盟 / 坎瑞亚命运织机） ----
  {id="sta_c0",name="星旅盟的建国宣言",wing=1,col=3,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="立国",icon="📜",
   desc="发布星旅盟建国宣言，以「同行」为盟约核心：外交好感 +12%，每日满意度 +0.5，科研速度 +6%。",
   flavor="「我们不占领谁的故乡，我们只是——同行。」",
   effects={diplo_mult=0.12,mood_day=0.5,research_mult=0.06},on_complete={gold=50,food=40}},
  {id="sta_c1",name="七国使节圆桌会",wing=1,col=3,row=1,days=3,req=["sta_c0"],req_any=[],mutex=[],cond={},route=0,tag="政治",icon="⚖",
   desc="邀请七国使节列席圆桌会：外交好感 +15%，商路收益 +8%。",
   flavor="圆桌上没有主位，只有七杯冒着热气的茶。",
   effects={diplo_mult=0.15,trade_mult=0.08},on_complete={all_affinity=4,starlight=30}},
  {id="sta_a1",name="⚔ 七国调停同盟",wing=1,col=2,row=2,days=3,req=["sta_c1"],req_any=[],mutex=["sta_b1","sta_b2","sta_b3"],cond={},route=1,tag="⚔ 调停同盟",icon="🕊",
   desc="以星旅盟为调停者，促成七国同盟：外交好感 +30%，商路收益 +15%，每日满意度 +0.5。",
   flavor="当星旅盟的使节走进谈判厅，双方的刀剑都已归鞘。",
   effects={diplo_mult=0.30,trade_mult=0.15,mood_day=0.5},on_complete={all_affinity=10,unlock_flag="sta_route_mediation"}},
  {id="sta_a2",name="外交奇迹 · 万邦来朝",wing=1,col=2,row=3,days=3,req=["sta_a1"],req_any=[],mutex=["sta_b1","sta_b2","sta_b3"],cond={},route=1,tag="⚔ 调停同盟",icon="🌟",
   desc="缔造外交奇迹，令万邦来朝：外交好感 +25%，盟友攻击与防御 +15%，金币收入 +10%，每日与各国关系 +0.20。",
   flavor="七国的旗帜在星渡城上空并肩飘扬，这是提瓦特从未有过的景象。",
   effects={diplo_mult=0.25,ally_atk=0.15,ally_def=0.15,gold_mult=0.10,affinity_day=0.20},on_complete={all_affinity=12,gold=120,starlight=70,unlock_flag="sta_diplo_miracle"}},
  {id="sta_a3",name="全图联军 · 七国同心",wing=1,col=2,row=4,days=4,req=["sta_a2"],req_any=[],mutex=["sta_b1","sta_b2","sta_b3"],cond={min_allies=2},route=1,tag="⚔ 调停同盟",icon="🤝",
   desc="组建全图联军，七国同心共抗终焉：盟友攻击与防御 +25%，攻击 +10%，虚假之天屏障额外削弱 0.08，外交好感 +15%。",
   flavor="「这一次，没有人是孤身一人。」七国的军队在同一面星旗下集结。",
   effects={ally_atk=0.25,ally_def=0.25,atk_mult=0.10,shield_break=0.08,diplo_mult=0.15},on_complete={all_affinity=10,spawn_elite={n=2,level=5,element=-1,tag="七国联军志愿队"},starlight=100,crystals=4,unlock_flag="sta_grand_coalition"}},
  {id="sta_b1",name="⚔ 坎瑞亚命运织机",wing=1,col=4,row=2,days=3,req=["sta_c1"],req_any=[],mutex=["sta_a1","sta_a2","sta_a3"],cond={},route=2,tag="⚔ 命运织机",icon="🧵",
   desc="重启坎瑞亚命运织机，窥探地脉编织的真相：主角攻击 +15%，元素伤害 +15%，深渊侵蚀增速 -0.08/日。",
   flavor="织机的丝线在虚空中浮现，每一根都连着一个被遗忘的名字。",
   effects={hero_atk=0.15,elem_mult=0.15,abyss_resist=0.08},on_complete={crystals=4,unlock_flag="sta_route_loom"}},
  {id="sta_b2",name="深渊免疫 · 主角神级蜕变",wing=1,col=4,row=3,days=3,req=["sta_b1"],req_any=[],mutex=["sta_a1","sta_a2","sta_a3"],cond={},route=2,tag="⚔ 命运织机",icon="🌌",
   desc="以命运织机改写自身命途，令主角蜕变为深渊免疫之躯：主角攻击 +25%，神明强度 +20%，生命 +12%，深渊侵蚀增速 -0.10/日，元素精通 +40。",
   flavor="深渊的污泥无法沾染星辉——跨越无数世界的旅人终于迎来蜕变。",
   effects={hero_atk=0.25,god_power=0.20,hp_mult=0.12,abyss_resist=0.10,mastery_flat=40},on_complete={abyss_delta=-5,crystals=4,starlight=80,unlock_flag="sta_abyss_immunity"}},
  {id="sta_b3",name="古龙共鸣 · 改写地脉",wing=1,col=4,row=4,days=4,req=["sta_b2"],req_any=[],mutex=["sta_a1","sta_a2","sta_a3"],cond={min_memories=2},route=2,tag="⚔ 命运织机",icon="🐉",
   desc="以命运织机与古龙共鸣，改写地脉流向：主角攻击 +25%，对天理伤害 +25%，神明强度 +20%，深渊侵蚀增速 -0.08/日，元素伤害 +15%；完成时归还一枚所持神之心予古龙（古龙印记 +1）。",
   flavor="古龙的咆哮自地脉深处传来，世界树的根系随之轻轻震颤。",
   effects={hero_atk=0.25,boss_dmg=0.25,god_power=0.20,abyss_resist=0.08,elem_mult=0.15},on_complete={dragon_return=1,memories=1,abyss_delta=-8,starlight=100,crystals=4,unlock_flag="sta_dragon_resonance"}},
  # ---- 右翼：军事与神明 ----
  {id="sta_r1",name="星旅民兵统一整编",wing=2,col=5,row=0,days=2,req=[],req_any=[],mutex=[],cond={},route=0,tag="军制",icon="🛡",
   desc="将星渡城的拓荒者与游侠整编为星旅民兵：训练速度 +15%，全军防御 +8%。",
   flavor="放下锄头便拿起弓，星渡城的居民早已习惯这样的生活。",
   effects={train_speed=0.15,def_mult=0.08},on_complete={gold=40,food=40}},
  {id="sta_r2",name="群星战技与元素协同",wing=2,col=5,row=1,days=3,req=["sta_r1"],req_any=[],mutex=[],cond={},route=0,tag="军备",icon="🗡",
   desc="整理群星战技与七元素协同作战：攻击 +10%，元素伤害 +8%，全军防御 +6。",
   flavor="风、岩、雷、草、水、火、冰——七种光芒在同一支队伍里流转。",
   effects={atk_mult=0.10,elem_mult=0.08,defense_flat=6},on_complete={spawn_elite={n=1,level=3,element=-1,tag="星旅游侠"}}},
  {id="sta_r3",name="群星精锐 · 游侠本色",wing=2,col=6,row=2,days=3,req=["sta_r2"],req_any=[],mutex=[],cond={},route=0,tag="精锐",icon="🎖",
   desc="授予「群星游侠」精锐称号：精锐攻击 +22%，精锐防御 +10%，行军速度 +12%，精锐编制 +2。",
   flavor="他们不属于任何一国，却为所有国家的明天而战。",
   effects={elite_atk=0.22,elite_def=0.10,speed_mult=0.12,elite_cap=2},on_complete={spawn_elite={n=2,level=5,element=-1,tag="群星游侠精锐"},unlock_flag="sta_elite"}},
  {id="sta_r4",name="旅行者 · 众星之主",wing=2,col=6,row=3,days=4,req=["sta_r3"],req_any=[],mutex=[],cond={},route=0,tag="神明",icon="👑",
   desc="旅行者汇聚七国星辉，成就众星之主：主角攻击 +25%，神明强度 +22%，元素伤害 +15%，元素精通 +35，主角与神明回复 +10%。",
   flavor="「我将踏上旅途——直到星辰的尽头。」",
   effects={hero_atk=0.25,god_power=0.22,elem_mult=0.15,mastery_flat=35,god_regen=0.10},on_complete={crystals=5,starlight=80,unlock_flag="sta_star_lord"}},
  {id="sta_r5",name="群星旅途的终局决战",wing=2,col=5,row=5,days=5,req=["sta_r4"],req_any=["sta_a3","sta_b3"],mutex=[],cond={min_era=3},route=0,tag="终局",icon="🌟",
   desc="群星旅途行至终点，向天理发起终局决战：攻击 +20%，对天理伤害 +25%，主角攻击 +15%，神明强度 +12%，生命 +10%，元素伤害 +10%。",
   flavor="越过七国，越过星海，越过虚假之天——旅途的终点是自由。",
   effects={atk_mult=0.20,boss_dmg=0.25,hero_atk=0.15,god_power=0.12,hp_mult=0.10,elem_mult=0.10},on_complete={spawn_elite={n=3,level=5,element=-1,tag="群星终焉旅团"},starlight=150,crystals=6,abyss_delta=-4,unlock_flag="sta_ultimate"}}
 ]
]

var g
var s:
 get: return g.s
var by_nation=[]
var index={}
# AI 空闲补选节流累计（秒）：主循环每帧调用 advance(dt) 时，空闲 AI 最多每秒扫描一次可选项。
var _ai_accum=0.0

func _init():
 by_nation.clear()
 index.clear()
 for f in TREES.size():
  var m={}
  for nd in TREES[f]:
   var id=str(nd.get("id",""))
   m[id]=nd
   index[id]=nd
  by_nation.append(m)

# ============================ 绑定与旧档补全 ============================

func bind(game):
 g=game
 _ensure_global()
 if g==null: return
 var ss=g.s
 if typeof(ss)!=TYPE_DICTIONARY or ss.is_empty(): return
 for f in NATION_COUNT: ensure_nation(f)

func _ensure_global():
 if g==null: return
 var ss=g.s
 if typeof(ss)!=TYPE_DICTIONARY: return
 if not ss.has("focus_flags") or typeof(ss.focus_flags)!=TYPE_DICTIONARY: ss.focus_flags={}

# 旧档无损补全：缺失字段给默认值；已有合法数据原样保留并去重 / 清理非法项。
func ensure_nation(f):
 if g==null or f<0 or f>=NATION_COUNT: return
 var ss=g.s
 if typeof(ss)!=TYPE_DICTIONARY or not ss.has("n") or f>=ss.n.size(): return
 _ensure_global()
 var a=ss.n[f]
 if typeof(a)!=TYPE_DICTIONARY: return
 var tree=by_nation[f]
 var done=[]
 if a.has("focus_done") and typeof(a.focus_done)==TYPE_ARRAY:
  for raw in a.focus_done:
   if typeof(raw)!=TYPE_STRING and typeof(raw)!=TYPE_STRING_NAME: continue
   var id=str(raw)
   if tree.has(id) and not (id in done): done.append(id)
 a.focus_done=done
 if not a.has("focus_id") or (typeof(a.focus_id)!=TYPE_STRING and typeof(a.focus_id)!=TYPE_STRING_NAME): a.focus_id=""
 else: a.focus_id=str(a.focus_id)
 var fid=str(a.focus_id)
 if fid!="" and (not tree.has(fid) or fid in a.focus_done):
  a.focus_id=""
  fid=""
 var total=float(tree[fid].days)*DAY if fid!="" else 0.0
 var clock=0.0
 if a.has("focus_clock") and (typeof(a.focus_clock)==TYPE_FLOAT or typeof(a.focus_clock)==TYPE_INT):
  clock=float(a.focus_clock)
 if fid=="":
  a.focus_clock=0.0
 elif clock<=0.0:
  a.focus_clock=total
 else:
  a.focus_clock=clampf(clock,0.001,total)

# ============================ 查询 ============================

func tree_for(f):
 if f<0 or f>=TREES.size(): return []
 return TREES[f]

func node(f,id):
 if f<0 or f>=NATION_COUNT: return {}
 return by_nation[f].get(str(id),{})

func done(f):
 if f<0 or f>=NATION_COUNT or g==null: return []
 return s.n[f].get("focus_done",[])

func has(f,id):
 if f<0 or f>=NATION_COUNT or g==null: return false
 return str(id) in done(f)

func count(f):
 return done(f).size()

func current(f):
 if f<0 or f>=NATION_COUNT or g==null: return {}
 var id=str(s.n[f].get("focus_id",""))
 if id=="": return {}
 return node(f,id)

# 已选定的互斥路线编号（0 未选，1/2/3 对应 route 字段）。
func route_of(f):
 if f<0 or f>=NATION_COUNT or g==null: return 0
 for id in done(f):
  var nd=node(f,id)
  if int(nd.get("route",0))>0: return int(nd.route)
 return 0

# 互斥锁死：互斥列表中任意国策已完成即永久锁死（自身已完成时不算被锁）。
func locked_by_mutex(f,id):
 if f<0 or f>=NATION_COUNT or g==null: return false
 var sid=str(id)
 var nd=node(f,sid)
 if nd.is_empty(): return false
 var dn=done(f)
 if sid in dn: return false
 for m in nd.get("mutex",[]):
  if str(m) in dn: return true
 return false

# 缺失的前置国策名称列表（与 tech_tree.missing 一致返回中文名；req_any 未满足时给出合并提示）。
func missing(f,id):
 var out=[]
 if f<0 or f>=NATION_COUNT or g==null: return out
 var nd=node(f,id)
 if nd.is_empty(): return out
 for r in nd.get("req",[]):
  if not has(f,str(r)): out.append(str(node(f,str(r)).get("name",str(r))))
 var any=nd.get("req_any",[])
 if not any.is_empty():
  var ok=false
  for r in any:
   if has(f,str(r)): ok=true; break
  if not ok:
   var names=[]
   for r in any: names.append(str(node(f,str(r)).get("name",str(r))))
   out.append("任一完成：" + " / ".join(names))
 return out

# 盟友数：与 f 存在同盟 / 文明联合关系且仍保有城市的国家数（兼容玩家与 AI 视角）。
func ally_count(f):
 if f<0 or f>=NATION_COUNT or g==null: return 0
 var n=0
 for i in NATION_COUNT:
  if i==f: continue
  if g.homes(i).is_empty(): continue
  if g.friend(f,i): n+=1
 return n

# 额外条件校验：返回未满足条件的中文提示数组，全部满足时为空数组。
func _cond_missing(f,cond):
 var out=[]
 if typeof(cond)!=TYPE_DICTIONARY or cond.is_empty(): return out
 var ss=g.s
 for k in cond:
  var v=cond[k]
  match str(k):
   "min_cities":
    var n=g.homes(f).size()
    if n<int(v): out.append("需要至少 %d 座城市（当前 %d 座）"%[int(v),n])
   "min_era":
    var era=int(ss.get("era",0))
    if era<int(v):
     var need_name=str(ERA_NAMES[clampi(int(v),0,ERA_NAMES.size()-1)])
     var cur_name=str(ERA_NAMES[clampi(era,0,ERA_NAMES.size()-1)])
     out.append("需要进入「%s」（当前「%s」）"%[need_name,cur_name])
   "min_allies":
    var n=ally_count(f)
    if n<int(v): out.append("需要至少 %d 个盟友（当前 %d 个）"%[int(v),n])
   "min_tech":
    var n=0
    var tt=g.get("tech_tree")
    if tt!=null and tt.has_method("count"): n=int(tt.count(f))
    if n<int(v): out.append("需要完成至少 %d 项科技（当前 %d 项）"%[int(v),n])
   "min_days":
    var d=int(float(ss.get("t",0.0))/DAY)+1
    if d<int(v): out.append("需要坚持到第 %d 日（当前第 %d 日）"%[int(v),d])
   "min_gnosis":
    var n=0
    var st=g.get("story")
    if st!=null and st.has_method("count_for"): n=int(st.count_for(f))
    if n<int(v): out.append("需要持有至少 %d 枚神之心（当前 %d 枚）"%[int(v),n])
   "min_papers":
    var n=int(ss.get("papers",0))
    if n<int(v): out.append("需要世界论文 ≥ %d（当前 %d）"%[int(v),n])
   "max_abyss":
    var ab=0.0
    var st2=g.get("story")
    if st2!=null and st2.has_method("abyss"): ab=float(st2.abyss())
    else: ab=float(ss.get("abyss",0.0))
    if ab>float(v): out.append("深渊侵蚀度需不高于 %d%%（当前 %d%%）"%[int(v),roundi(ab)])
   "min_memories":
    var n=int(ss.get("memories",0))
    if n<int(v): out.append("需要坎瑞亚记忆碎片 ≥ %d（当前 %d）"%[int(v),n])
   "min_pop":
    var n=0
    for c in g.homes(f): n+=int(c.pop)
    if n<int(v): out.append("需要全国人口 ≥ %d（当前 %d）"%[int(v),n])
   "flag":
    var list=v if typeof(v)==TYPE_ARRAY else [v]
    for fl in list:
     if not has_flag(str(fl)): out.append("需要先解锁国策标记「%s」"%str(fl))
   _:
    pass
 return out

# 额外条件未满足的中文提示；返回空串表示条件已满足。
func cond_block(f,id):
 if f<0 or f>=NATION_COUNT or g==null: return ""
 var nd=node(f,id)
 if nd.is_empty(): return ""
 return "；".join(_cond_missing(f,nd.get("cond",{})))

func can_start(f,id):
 if f<0 or f>=NATION_COUNT or g==null: return false
 var sid=str(id)
 if not by_nation[f].has(sid): return false
 ensure_nation(f)
 var a=s.n[f]
 if sid in a.focus_done: return false
 if str(a.focus_id)!="": return false
 if locked_by_mutex(f,sid): return false
 if not missing(f,sid).is_empty(): return false
 if cond_block(f,sid)!="": return false
 return true

# 当前所有可立即启动的国策 id（国家空闲且前置 / 互斥 / 条件均满足）。
func available(f):
 var out=[]
 if f<0 or f>=NATION_COUNT or g==null: return out
 for nd in TREES[f]:
  var id=str(nd.id)
  if can_start(f,id): out.append(id)
 return out

func progress(f):
 if f<0 or f>=NATION_COUNT or g==null: return 0.0
 var a=s.n[f]
 var id=str(a.get("focus_id",""))
 if id=="": return 0.0
 var nd=node(f,id)
 if nd.is_empty(): return 0.0
 var total=float(nd.days)*DAY
 if total<=0.0: return 1.0
 return clampf(1.0-float(a.get("focus_clock",0.0))/total,0.0,1.0)

func days_left(f):
 if f<0 or f>=NATION_COUNT or g==null: return 0
 if str(s.n[f].get("focus_id",""))=="": return 0
 return maxi(0,ceili(float(s.n[f].get("focus_clock",0.0))/DAY))

# ============================ 启动与推进 ============================

func start(f,id):
 if f<0 or f>=NATION_COUNT or g==null: return false
 var sid=str(id)
 var me=f==int(s.get("who",-1))
 if not by_nation[f].has(sid):
  if me: g.hint("未知的国策")
  return false
 ensure_nation(f)
 var a=s.n[f]
 if sid in a.focus_done:
  if me: g.hint("该项国策已完成")
  return false
 if str(a.focus_id)!="":
  if me: g.hint("已有进行中的国策，请先完成当前国策")
  return false
 if locked_by_mutex(f,sid):
  if me: g.hint("该道路已被互斥国策永久锁死")
  return false
 var miss=missing(f,sid)
 if not miss.is_empty():
  if me: g.hint("缺少前置国策："+"、".join(miss))
  return false
 var block=cond_block(f,sid)
 if block!="":
  if me: g.hint("国策条件未满足："+block)
  return false
 var nd=by_nation[f][sid]
 a.focus_id=sid
 a.focus_clock=float(nd.days)*DAY
 if me: g.hint("开始推进国策 · "+str(nd.name))
 return true

# 自动推进（dt 为游戏秒，与 s.t 同单位；1 游戏日 = DAY = 30 秒）。
# 玩家与 AI 的进行中国策同时扣减剩余时间；AI 完成当前国策后立即按性格续选下一项，
# 空闲 AI（如全部可选项被条件门控）最多每秒重新扫描一次，避免每帧重复遍历 18 节点。
func advance(dt):
 if g==null: return
 var ss=g.s
 if typeof(ss)!=TYPE_DICTIONARY or ss.is_empty() or not ss.has("n"): return
 if str(ss.get("won",""))!="": return
 _ensure_global()
 var step=maxf(0.0,float(dt))
 if step<=0.0: return
 var who=int(ss.get("who",-1))
 _ai_accum+=step
 var scan_ai=_ai_accum>=1.0
 if scan_ai: _ai_accum=0.0
 for f in NATION_COUNT:
  var a=ss.n[f]
  if typeof(a)!=TYPE_DICTIONARY: continue
  if not a.has("focus_done") or not a.has("focus_id") or not a.has("focus_clock"): ensure_nation(f)
  if str(a.focus_id)!="":
   a.focus_clock=float(a.focus_clock)-step
   if a.focus_clock<=0.0:
    _finish(f)
    if f!=who and str(ss.n[f].focus_id)=="": ai_pick(f)
  elif f!=who and scan_ai:
   ai_pick(f)

func _finish(f):
 ensure_nation(f)
 var a=s.n[f]
 var id=str(a.get("focus_id",""))
 if id=="": return
 var nd=node(f,id)
 a.focus_id=""
 a.focus_clock=0.0
 if nd.is_empty(): return
 if not a.focus_done.has(id): a.focus_done.append(id)
 _apply_rewards(f,nd)
 _chronicle(f,nd)

func _chronicle(f,nd):
 if g==null: return
 var me=f==int(s.get("who",-1))
 var oc=nd.get("on_complete",{})
 var major=oc.has("unlock_flag") or int(nd.get("row",0))>=5 or float(nd.get("days",0))>=5.0
 if me:
  var pos=g.seat(f) if g.has_method("seat") else Vector2.ZERO
  g.note("国策完成 · %s（%s）"%[str(nd.name),WING_NAMES[clampi(int(nd.wing),0,2)]],true,true,pos)
  if g.has_method("chime"): g.chime(1)
 else:
  g.note("%s完成国策「%s」"%[NAMES[f],str(nd.name)],false,major,Vector2.ZERO)

# ============================ 一次性奖励结算 ============================

func _apply_rewards(f,nd):
 var oc=nd.get("on_complete",{})
 if typeof(oc)!=TYPE_DICTIONARY or oc.is_empty(): return {}
 var ss=g.s
 var a=ss.n[f]
 var me=f==int(ss.get("who",-1))
 var res_keys=["gold","food","wood","ore"]
 for i in 4:
  var k=res_keys[i]
  if oc.has(k): a.r[i]=maxf(0.0,float(a.r[i])+float(oc[k]))
 if oc.has("crystals") and me:
  ss.crystals=maxi(0,int(ss.get("crystals",0))+int(oc.crystals))
 if oc.has("starlight") and me:
  var gain=float(oc.starlight)
  if gain>0.0:
   var prog=g.get("progression")
   if prog!=null and prog.has_method("add_starlight"): prog.add_starlight(gain,"国策·"+str(nd.get("name","")))
   else: ss.starlight=maxf(0.0,float(ss.get("starlight",0.0))+gain)
 if oc.has("memories") and me:
  var mv=int(oc.memories)
  if mv>0:
   var cris=g.get("crises")
   if cris!=null and cris.has_method("add_memory"):
    for k in mv: cris.add_memory("国策·"+str(nd.get("name","")))
   else: ss.memories=clampi(int(ss.get("memories",0))+mv,0,4)
 if oc.has("mood"):
  var dm=float(oc.mood)
  for c in g.homes(f): c.mood=clampf(float(c.mood)+dm,0.0,100.0)
 if oc.has("spawn_elite"):
  _spawn_elite(f,oc.spawn_elite,nd)
 if oc.has("abyss_delta"):
  # AI 国策对世界深渊的影响按 25% 计，避免七国 AI 同时净化令侵蚀度崩塌；玩家按全额结算。
  var delta=float(oc.abyss_delta)*(1.0 if me else 0.25)
  if absf(delta)>0.0001:
   var st=g.get("story")
   if st!=null and st.has_method("add_abyss"): st.add_abyss(delta,"国策·"+str(nd.get("name","")),not me)
   else: ss.abyss=clampf(float(ss.get("abyss",0.0))+delta,0.0,100.0)
 if oc.has("all_affinity"):
  var av=float(oc.all_affinity)
  if absf(av)>0.0001 and g.has_method("change_bond"):
   for i in NATION_COUNT:
    if i==f: continue
    if g.homes(i).is_empty(): continue
    g.change_bond(f,i,av)
 if oc.has("dragon_return") and int(oc.dragon_return)>0:
  _dragon_return(f)
 if oc.has("unlock_flag"):
  var fl=oc.unlock_flag
  var list=fl if typeof(fl)==TYPE_ARRAY else [fl]
  for x in list:
   var nm=str(x)
   if nm!="": ss.focus_flags[nm]=f
 return oc

# 古龙复权：玩家完成时走 story.return_to_dragon（提前归还、无需世界论文 60）；
# AI 国家仅在仍持有所属神之心时直接结算世界状态，不占用玩家视角的剧情提示与满意度。
func _dragon_return(f):
 var st=g.get("story")
 if st==null or not st.has_method("return_to_dragon"): return false
 var idx=-1
 if f<7:
  if int(st.holder(f))==f: idx=f
 else:
  for i in 7:
   if int(st.holder(i))==f: idx=i; break
 if idx<0 or bool(st.dragon_returned(idx)): return false
 if f==int(s.get("who",-1)): return bool(st.return_to_dragon(idx,true))
 s.gnosis[idx]=9
 s.dragon[idx]=true
 st.add_abyss(-12.0,NAMES[f]+"归还古龙大权")
 st.nudge_awaken(-0.03,NAMES[f]+"归还古龙大权")
 g.note(NAMES[f]+"提前归还古龙大权 · 古龙印记 %d/7"%int(st.dragon_count()),true,true)
 return true

# 生成国策精锐：围绕首都展开，Lv.4–5 老兵 / 精锐，带元素附魔与额外攻防。
func _spawn_elite(f,spec,nd):
 var n=1
 var level=5
 var elem=int(ELITE_ELEM[clampi(f,0,7)])
 var hp_mul=1.35
 var tag=str(nd.get("name","国策精锐"))
 var em_bonus=30
 var df_bonus=6
 if typeof(spec)==TYPE_DICTIONARY:
  n=int(spec.get("n",1))
  level=int(spec.get("level",5))
  elem=int(spec.get("element",elem))
  hp_mul=float(spec.get("hp_mul",1.35))
  tag=str(spec.get("tag",tag))
  em_bonus=int(spec.get("em",30))
  df_bonus=int(spec.get("defense",6))
 elif typeof(spec)==TYPE_INT or typeof(spec)==TYPE_FLOAT:
  n=int(spec)
 if n<=0: return 0
 # 无领土且非玩家（如未被选择的星旅盟）没有首都可供整编，精锐奖励不落地，避免在无主之城生成幽灵部队。
 if f!=int(s.get("who",-1)) and g.homes(f).is_empty(): return 0
 if elem<0: elem=randi()%7
 var base=g.seat(f) if g.has_method("seat") else Vector2.ZERO
 var made=0
 for k in n:
  var ang=TAU*float(k)/float(maxi(1,n))+0.6
  var p=(base+Vector2(cos(ang),sin(ang))*float(44+k*10)).clamp(Vector2(24,24),g.SIZE-Vector2(24,24))
  var u=g.spawn(f,g.roads.valid(p),"army",k%2)
  if u==null: continue
  u.level=clampi(level,1,5)
  u.xp=0
  if g.battle!=null and g.battle.has_method("check_rank"): g.battle.check_rank(u)
  u.elite=true
  u.veteran=true
  u.maxhp=maxf(1.0,float(u.maxhp)*hp_mul)
  u.hp=float(u.maxhp)
  u.defense=int(u.get("defense",0))+df_bonus
  u.em=int(u.get("em",10))+em_bonus
  u.element=elem
  u.order=0
  u.dest=u.p
  u.vision=true
  u.tag=tag
  u.focus_unit=true
  made+=1
 return made

# ============================ 国策标记 ============================

func has_flag(flag_name):
 if g==null: return false
 var fl=s.get("focus_flags",{})
 return typeof(fl)==TYPE_DICTIONARY and fl.has(str(flag_name))

func flag(f,flag_name):
 if g==null: return false
 var fl=s.get("focus_flags",{})
 return typeof(fl)==TYPE_DICTIONARY and int(fl.get(str(flag_name),-1))==f

# 某国已完成国策所解锁的全部标记。
func flags_of(f):
 var out=[]
 if f<0 or f>=NATION_COUNT or g==null: return out
 for id in done(f):
  var oc=node(f,id).get("on_complete",{})
  if oc.has("unlock_flag"):
   var fl=oc.unlock_flag
   var list=fl if typeof(fl)==TYPE_ARRAY else [fl]
   for x in list:
    var nm=str(x)
    if nm!="" and not (nm in out): out.append(nm)
 return out

# ============================ AI 自动挑选 ============================

func _ai_weight(f,nd):
 var style=AI_STYLE[clampi(f,0,AI_STYLE.size()-1)]
 var w=float(style.w[clampi(int(nd.get("wing",0)),0,2)])
 var r=int(nd.get("route",0))
 if r>0:
  var rr=style.r
  w*=float(rr[r-1]) if r-1<rr.size() else 1.0
 return w*randf_range(0.8,1.25)

# AI 按国家性格（三翼倾向 × 路线倾向 × 随机扰动）加权挑选一个可启动国策并立即开始。
# 返回选中的国策 id；国家正忙或无可用国策时返回空串。
func ai_pick(f):
 if f<0 or f>=NATION_COUNT or g==null: return ""
 ensure_nation(f)
 var a=s.n[f]
 if str(a.focus_id)!="": return ""
 var cands=[]
 var weights=[]
 var total=0.0
 for nd in TREES[f]:
  var id=str(nd.id)
  if not can_start(f,id): continue
  var w=_ai_weight(f,nd)
  if w<=0.0: continue
  cands.append(id)
  weights.append(w)
  total+=w
 if cands.is_empty() or total<=0.0: return ""
 var roll=randf()*total
 var pick=cands[cands.size()-1]
 for i in cands.size():
  roll-=weights[i]
  if roll<=0.0:
   pick=cands[i]
   break
 if start(f,pick): return pick
 return ""

# ============================ 持续修正查询 ============================

# 汇总某国已完成国策的持续修正：任一已完成国策定义了该键则返回合计值，否则返回 default_val。
func mod(f,key,default_val=0.0):
 if f<0 or f>=NATION_COUNT or g==null: return default_val
 var total=0.0
 var found=false
 var dn=done(f)
 for id in dn:
  var nd=by_nation[f].get(id)
  if nd==null: continue
  var eff=nd.get("effects",{})
  if eff.has(key):
   total+=float(eff[key])
   found=true
 return total if found else float(default_val)

func _mul(f,key):
 return 1.0+mod(f,key)

# ---- 经济与内政 ----
func gold_mult(f): return _mul(f,"gold_mult")
func tax_mult(f): return _mul(f,"gold_mult")
func food_mult(f): return _mul(f,"food_mult")
func wood_mult(f): return _mul(f,"wood_mult")
func ore_mult(f): return _mul(f,"ore_mult")
func resource_mult(f): return _mul(f,"ore_mult")
func prod_mult(f): return _mul(f,"prod_mult")
func productivity_mult(f): return _mul(f,"prod_mult")
func build_speed(f): return _mul(f,"build_speed")
func research_mult(f): return _mul(f,"research_mult")
func trade_mult(f): return _mul(f,"trade_mult")
func growth_mult(f): return _mul(f,"growth_mult")
func mood_day(f): return mod(f,"mood_day")
func crystal_gain(f): return maxi(0,roundi(mod(f,"crystal_gain")))
func crystal_bonus(f): return crystal_gain(f)

# ---- 政治与外交 ----
func diplo_mult(f): return _mul(f,"diplo_mult")
func affinity_day(f): return mod(f,"affinity_day")
func ally_atk(f): return _mul(f,"ally_atk")
func ally_def(f): return _mul(f,"ally_def")
func threat_relief(f): return clampf(mod(f,"threat_down"),0.0,1.5)
func awaken_relief(f): return clampf(mod(f,"awaken_slow"),0.0,0.35)
func abyss_relief(f): return clampf(mod(f,"abyss_resist"),0.0,0.6)
func gnosis_bonus(f): return mod(f,"gnosis_power")
func shield_break_bonus(f): return clampf(mod(f,"shield_break"),0.0,0.35)

# ---- 军事与神明 ----
func atk_mult(f): return _mul(f,"atk_mult")
func def_mult(f): return _mul(f,"def_mult")
func hp_mult(f): return _mul(f,"hp_mult")
func train_speed(f): return _mul(f,"train_speed")
func train_speed_mult(f): return _mul(f,"train_speed")
func siege_mult(f): return _mul(f,"siege_mult")
func speed_mult(f): return _mul(f,"speed_mult")
func elite_atk(f): return _mul(f,"elite_atk")
func elite_def(f): return _mul(f,"elite_def")
func elite_hp(f): return _mul(f,"elite_hp")
func elite_cap(f): return maxi(0,roundi(mod(f,"elite_cap")))
func elem_mult(f): return _mul(f,"elem_mult")
func reaction_mult(f): return _mul(f,"elem_mult")
func mastery_bonus(f): return mod(f,"mastery_flat")
func defense_bonus(f): return mod(f,"defense_flat")
func god_power(f): return _mul(f,"god_power")
func god_regen(f): return mod(f,"god_regen")
func hero_atk(f): return _mul(f,"hero_atk")
func boss_dmg(f): return _mul(f,"boss_dmg")
func boss_mult(f): return _mul(f,"boss_dmg")
func celestia_mult(f): return _mul(f,"boss_dmg")

# ---- 分类摘要（供 UI 面板与联调模块一次读取） ----
func eco_summary(f):
 return {gold_mult=gold_mult(f),food_mult=food_mult(f),wood_mult=wood_mult(f),ore_mult=ore_mult(f),prod_mult=prod_mult(f),build_speed=build_speed(f),research_mult=research_mult(f),trade_mult=trade_mult(f),growth_mult=growth_mult(f),mood_day=mood_day(f),crystal_gain=crystal_gain(f)}

func war_summary(f):
 return {atk_mult=atk_mult(f),def_mult=def_mult(f),hp_mult=hp_mult(f),train_speed=train_speed(f),siege_mult=siege_mult(f),speed_mult=speed_mult(f),elite_atk=elite_atk(f),elite_def=elite_def(f),elite_hp=elite_hp(f),elem_mult=elem_mult(f),mastery_flat=mastery_bonus(f),defense_flat=defense_bonus(f),elite_cap=elite_cap(f),ally_atk=ally_atk(f),ally_def=ally_def(f)}

func diplo_summary(f):
 return {diplo_mult=diplo_mult(f),affinity_day=affinity_day(f),threat_down=threat_relief(f),shield_break=shield_break_bonus(f),awaken_slow=awaken_relief(f),abyss_resist=abyss_relief(f),gnosis_power=gnosis_bonus(f)}

func god_summary(f):
 return {god_power=god_power(f),god_regen=god_regen(f),elem_mult=elem_mult(f),mastery_flat=mastery_bonus(f),hero_atk=hero_atk(f),boss_dmg=boss_dmg(f),gnosis_power=gnosis_bonus(f)}
