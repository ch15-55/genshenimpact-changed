extends RefCounted
# 全局科技树：4 条公共分支 × 5 大纪元共 30 项公共科技 + 8 大势力各 3 项本国专属特色科技（24 项），每国可见 33 项。
# 融合《文明 6》时代推进（ERAS）与尤里卡灵感（+40% 科研进度）、《维多利亚 3》三大分类与 pm_tag（解锁生产方式 / 制度 / 兵种）。
# 数据、前置校验、研究推进、灵感触发与数值加成统一在此管理；界面绘制在 screens_layer.gd，输入路由在 main.gd。
# 国家状态字段：a.tech_done（已研节点 id 数组）、a.research_id（在研节点 id，空为无）、a.tech_clock（在研剩余秒）、a.eurekas（已触发灵感的节点 id 数组）。
# 旧存档兼容：保留 a.tech 作为 [农,工,军,行,元] 等级镜像；旧档 tech[0..4]/research/clock 自动换算迁移，缺失 eurekas 自动补 []。

# 5 大《文明 6》时代：与 s.era（0..4）同序，用于展示、分组与文案；不硬锁研究，保证各阶段都可凭前置推进。
const ERAS=["拓荒纪元","城邦纪元","列国纪元","秘境纪元","终焉纪元"]
const ERA=ERAS
# 八大可选势力（与 simulation.NAMES[0..7] 同序：0..6 七国 + 7 星旅盟）。
const NATIONS=["蒙德","璃月","稻妻","须弥","枫丹","纳塔","至冬","星旅盟"]
# 4 条公共主分支（index 0..3）+ 第 5 行「本国专属特色」（branch=4）。
const BRANCH=["民生与社会","工业与生产","军事与战法","元素与秘境","本国专属特色"]
const BRANCH_MAIN=4
const NATION_BRANCH=4
const BRANCH_SIGIL=[8,12,13,11,15]
# 界面配色 / 时代副标题（与 screens_layer.gd 科技树视图保持一致；ERA_COL 按 5 大时代、BRANCH_COL 按 4 主分支 + 专属行、ELE_COL 按 8 势力）。
const ERA_COL=["3f7d5a","9a6b2f","2f6f9e","6b4fa0","a83a32"]
const ERA_SUB=["万物初开","城邦林立","列国争衡","秘境回响","终焉将临"]
const BRANCH_COL=["0f7a72","a06a14","b83226","6b4fb8","b8872e"]
const ELE_COL=["69ebc6","ffc764","d4a0fb","b8ed69","72ccff","ff8963","b5e4ff","ffdc86"]
# 文明 6 尤里卡：灵感触发后直接完成 40% 科研进度（在研扣减 40% 基础总耗时；开研时只需 60% 耗时与 60% 费用）。
const EUREKA_BONUS=0.4
const EUREKA_TIME_MULT=0.6
const NODES=[
 # ======================== 公共分支 0：民生与社会（7 项，T0~T6） ========================
 {id="agri_1",branch=0,nation=-1,era=0,tier=0,name="梯田灌溉",cost=55,time=60.0,req=[],pm_tag="生产方式：梯田轮作",eureka_id="farm_2",eureka_desc="建造 2 座农场 → 灵感 +40%",desc="农场粮食产量 +15%",flavor="依山就势的梯田把每一滴雨水都留在山坡上，荒年从此有了底气。",icon=1},
 {id="agri_2",branch=0,nation=-1,era=0,tier=1,name="仓储律法",cost=85,time=90.0,req=["agri_1"],pm_tag="制度：常平仓制",eureka_id="grain_stock_300",eureka_desc="全国粮食储备达到 300 → 灵感 +40%",desc="全国税收 +15%、人口增长速度 +15%",flavor="仓廪实而知礼节：丰年储粮、荒年开仓的律法自此写进各国法典。",icon=9},
 {id="agri_3",branch=0,nation=-1,era=1,tier=2,name="丰饶盛世",cost=130,time=120.0,req=["agri_2"],pm_tag="制度：丰饶配给制",eureka_id="city_pop_40",eureka_desc="单座城市人口达到 40 → 灵感 +40%",desc="全城人口上限 +15、粮食产量再 +15%、全城每日满意度 +1",flavor="炊烟连成云霞，市集从清晨喧闹到星夜，这是属于凡人的丰饶年代。",icon=5},
 {id="agri_4",branch=0,nation=-1,era=1,tier=3,name="国内粮仓调拨",cost=185,time=150.0,req=["agri_3"],pm_tag="生产方式：常平仓调拨",eureka_id="harvest_500",eureka_desc="累计收获 500 粮食 → 灵感 +40%",desc="粮食产量 +15%、人口增长速度 +10%；全国余粮可跨城调拨（饥荒抗性大幅提升）",flavor="驿道上粮车昼夜不绝，一城的丰收从此可以喂饱另一城的冬天。",icon=1},
 {id="agri_5",branch=0,nation=-1,era=2,tier=4,name="七国通商法典",cost=250,time=195.0,req=["agri_4"],pm_tag="制度：七国通商法",eureka_id="trade_route_3",eureka_desc="建立 3 条跨国商路 → 灵感 +40%",desc="全国税收 +20%、市场收入 +25%、跨国商路收益 +15%",flavor="七国商会在璃月港签下同一份法典，摩拉与货物从此有了共同的语言。",icon=12},
 {id="agri_6",branch=0,nation=-1,era=3,tier=5,name="金融票号制度",cost=340,time=250.0,req=["agri_5"],pm_tag="制度：金融票号",eureka_id="gold_800",eureka_desc="国库黄金储备达到 800 → 灵感 +40%",desc="全国税收 +20%、市场收入 +20%、建造与奇观费用 -10%",flavor="一纸票号可兑七国摩拉，北国银行与璃月钱庄的算盘声彻夜不息。",icon=0},
 {id="agri_7",branch=0,nation=-1,era=4,tier=6,name="尘世黄金纪元",cost=480,time=340.0,req=["agri_6"],pm_tag="制度：尘世黄金本位",eureka_id="city_5_mood_80",eureka_desc="拥有 5 座己方城市且全城平均满意度 ≥ 80 → 灵感 +40%",desc="全国税收 +25%、全城每日满意度 +2、人口增长速度 +15%、市场收入 +25%",flavor="当尘世的财富足以与神明的权柄分庭抗礼，黄金便成了凡人自己的纪元。",icon=14},
 # ======================== 公共分支 1：工业与生产（7 项，T0~T6） ========================
 {id="ind_1",branch=1,nation=-1,era=0,tier=0,name="水车锯木",cost=55,time=60.0,req=[],pm_tag="生产方式：水力锯木坊",eureka_id="lumber_2",eureka_desc="建造 2 座伐木场 → 灵感 +40%",desc="全国施工与建造速度 +20%",flavor="河水推动水轮，水轮带动锯齿，木材的清香弥漫在河谷两岸。",icon=2},
 {id="ind_2",branch=1,nation=-1,era=0,tier=1,name="深井冶炼",cost=90,time=90.0,req=["ind_1"],pm_tag="生产方式：深井高炉",eureka_id="ore_150",eureka_desc="累计开采 150 矿石 → 灵感 +40%",desc="木材与矿石产出 +20%、城市城防上限 +20%",flavor="竖井直通地脉深处，炉火映红了矿工们被煤灰覆盖的脸庞。",icon=3},
 {id="ind_3",branch=1,nation=-1,era=1,tier=2,name="晶核工坊",cost=140,time=120.0,req=["ind_2"],pm_tag="生产方式：晶核精炼工坊",eureka_id="refinery_2",eureka_desc="在岗冶矿厂达到 2 座 → 灵感 +40%",desc="解锁在岗冶矿厂每 5 天产出 1 枚元素结晶；全国生产力 +20%",flavor="把元素结晶嵌入齿轮的那一刻，工坊的机械第一次自己醒了过来。",icon=4},
 {id="ind_4",branch=1,nation=-1,era=1,tier=3,name="地脉速凝城墙",cost=185,time=150.0,req=["ind_3"],pm_tag="生产方式：地脉速凝砂浆",eureka_id="wall_3",eureka_desc="建成 3 段城墙或城防设施 → 灵感 +40%",desc="全国建造速度再 +25%、城市城防上限 +15%、城防每日自修 +25%",flavor="以地脉结晶调和的砂浆遇风即凝，城墙在一夜之间拔地而起。",icon=8},
 {id="ind_5",branch=1,nation=-1,era=2,tier=4,name="机关枢纽工坊",cost=250,time=195.0,req=["ind_4"],pm_tag="生产方式：机关流水线",eureka_id="city_power_60",eureka_desc="单座城市生产力达到 60 → 灵感 +40%",desc="全国生产力 +25%、元素结晶工坊产出效率 +50%",flavor="发条、齿轮与归终机关在同一座工坊里咬合，流水线从此不再停歇。",icon=4},
 {id="ind_6",branch=1,nation=-1,era=3,tier=5,name="结晶精炼流水线",cost=340,time=250.0,req=["ind_5"],pm_tag="生产方式：结晶精炼线",eureka_id="crystal_5",eureka_desc="累计产出 5 枚元素结晶 → 灵感 +40%",desc="全国生产力 +20%、冶矿结晶周期 -25%、木材与矿石产出 +20%",flavor="粗矿在流水线上被层层剥离，最终只剩下最纯粹的结晶之光。",icon=3},
 {id="ind_7",branch=1,nation=-1,era=4,tier=6,name="天工奇观总纲",cost=480,time=340.0,req=["ind_6"],pm_tag="制度：天工营造总纲",eureka_id="wonder_1",eureka_desc="建成任意 1 座首都奇观 → 灵感 +40%",desc="全国生产力 +25%、建造速度 +25%、奇观建造费用 -15%、城防每日自修 +25%",flavor="摘星风塔、群玉阁、智慧穹顶……总纲把七国奇观纳入同一张图纸。",icon=15},
 # ======================== 公共分支 2：军事与战法（8 项，T0~T6；T4 双线并行） ========================
 {id="mil_1",branch=2,nation=-1,era=0,tier=0,name="精钢锻造",cost=60,time=60.0,req=[],pm_tag="生产方式：精钢锻造",eureka_id="train_2",eureka_desc="训练 2 名正规士兵 → 灵感 +40%",desc="全体部队攻击 +12%",flavor="百炼成钢，刃口在寒泉中淬出一线冷光。",icon=13},
 {id="mil_2",branch=2,nation=-1,era=0,tier=1,name="军阵操典",cost=95,time=90.0,req=["mil_1"],pm_tag="制度：军阵操典",eureka_id="barracks_1",eureka_desc="建成 1 座兵营 → 灵感 +40%",desc="全国训练速度 +25%、部队防御 +10",flavor="旗鼓相应、进退有据，乌合之众第一次列成了军阵。",icon=11},
 {id="mil_3",branch=2,nation=-1,era=1,tier=2,name="破阵军械",cost=145,time=120.0,req=["mil_2"],pm_tag="兵种：破阵重弩",eureka_id="kill_10",eureka_desc="击败 10 名敌人 → 灵感 +40%",desc="全体部队伤害再 +18%、城防炮伤害 +40%",flavor="重型床弩架上山墙，破阵之矢足以洞穿深渊的甲胄。",icon=7},
 {id="mil_4",branch=2,nation=-1,era=1,tier=3,name="职业常备军制",cost=190,time=150.0,req=["mil_3"],pm_tag="制度：职业常备军制",eureka_id="train_3_barracks_2",eureka_desc="训练 3 名正规士兵并建成 2 座兵营 → 灵感 +40%",desc="全国训练速度再 +25%、部队防御 +15；新训士兵起训等级 +1（职业常备军编制）",flavor="脱产的职业军人取代了临时征召的农夫，军饷与荣耀成了他们的全部。",icon=14},
 {id="mil_5",branch=2,nation=-1,era=2,tier=4,name="老兵教导团",cost=255,time=195.0,req=["mil_4"],pm_tag="制度：老兵教导团",eureka_id="veteran_2",eureka_desc="拥有 2 名 Lv.3 以上老兵 → 灵感 +40%",desc="全体部队攻击 +10%、训练速度 +15%、老兵经验获取 +20%；新训士兵起训等级再 +1（Lv.3 老兵）",flavor="伤疤是最好的教科书，老兵把九死一生的经验一字一句刻进新兵的骨子里。",icon=11},
 {id="mil_6",branch=2,nation=-1,era=2,tier=4,name="跨海铁甲舰队",cost=260,time=200.0,req=["mil_4"],pm_tag="兵种：跨海铁甲旗舰",eureka_id="explore_sea_3",eureka_desc="探索 3 处海域或河流地形 → 灵感 +40%",desc="部队生命上限 +15%、行军移速 +15%；解锁跨海铁甲舰队，跨海作战不受减益",flavor="铁甲包覆的楼船劈开稻妻的雷暴与枫丹的潮汐，把战火送往任何一座港口。",icon=7},
 {id="mil_7",branch=2,nation=-1,era=3,tier=5,name="全军协同冲锋",cost=345,time=255.0,req=["mil_5","mil_6"],pm_tag="战法：全军协同冲锋",eureka_id="army_6",eureka_desc="同时拥有 6 支以上己方部队 → 灵感 +40%",desc="全体部队伤害再 +15%、部队防御 +15、城防炮伤害 +20%；终局神威减伤 +8%",flavor="号角长鸣，步骑弓炮在同一瞬间压上——没有任何阵线能承受这样的齐鸣。",icon=13},
 {id="mil_8",branch=2,nation=-1,era=4,tier=6,name="破界弑神兵法",cost=490,time=345.0,req=["mil_7"],pm_tag="战法：破界弑神兵法",eureka_id="boss_1",eureka_desc="击败任意 1 名执政或天理眷属 → 灵感 +40%",desc="全体部队攻击 +20%、伤害 +20%、对天理与深渊阵营伤害 +20%",flavor="兵法最后一页只有八个字：神明亦死，何况其仆。",icon=13},
 # ======================== 公共分支 3：元素与秘境（8 项，T0~T6；T4 双线并行） ========================
 {id="ele_1",branch=3,nation=-1,era=0,tier=0,name="元素感知",cost=60,time=60.0,req=[],pm_tag="制度：元素感知启蒙",eureka_id="reaction_5",eureka_desc="触发 5 次元素反应 → 灵感 +40%",desc="神之眼觉醒率提升、全员元素精通 +20",flavor="当第一缕元素力在指尖亮起，凡人第一次听见了地脉的心跳。",icon=10},
 {id="ele_2",branch=3,nation=-1,era=0,tier=1,name="地脉共鸣",cost=100,time=95.0,req=["ele_1"],pm_tag="制度：地脉共鸣学",eureka_id="ruin_1",eureka_desc="发现 1 处古龙遗迹 → 灵感 +40%",desc="元素反应伤害 +15%、遗迹学者论文产出 +25%、古龙论文门槛 -10%",flavor="学者们把耳朵贴近残碑，地脉深处的低语便化作了可读的文字。",icon=6},
 {id="ele_3",branch=3,nation=-1,era=1,tier=2,name="天穹解析",cost=160,time=130.0,req=["ele_2","ind_2"],pm_tag="战法：天穹解析",eureka_id="nail_1",eureka_desc="封印 1 枚寒天之钉或清剿 1 处深渊传送门 → 灵感 +40%",desc="对天理与深渊阵营伤害 +18%、全员精通再 +40、觉醒率大幅提升",flavor="星穹如幕，而幕布之后并非空无一物——那是一双正在苏醒的眼睛。",icon=10},
 {id="ele_4",branch=3,nation=-1,era=1,tier=3,name="元素战意超频",cost=190,time=150.0,req=["ele_3"],pm_tag="战法：元素战意超频",eureka_id="reaction_30",eureka_desc="触发 30 次元素反应 → 灵感 +40%",desc="元素反应伤害 +15%、全员元素精通 +30、战意充能效率 +20%",flavor="当战意与元素力同频共振，普通的一击也能掀起毁天灭地的涟漪。",icon=15},
 {id="ele_5",branch=3,nation=-1,era=2,tier=4,name="世界树解构学",cost=255,time=200.0,req=["ele_4"],pm_tag="制度：世界树解构学",eureka_id="paper_100",eureka_desc="累计提交 100 篇世界论文 → 灵感 +40%",desc="遗迹学者论文产出 +30%、全国科研速度 +15%、元素反应伤害 +10%、古龙论文门槛 -15%",flavor="世界树记录着提瓦特的一切，而须弥的学者试图逐页拆解它的年轮。",icon=10},
 {id="ele_6",branch=3,nation=-1,era=2,tier=4,name="神之眼共鸣阵列",cost=255,time=200.0,req=["ele_4"],pm_tag="生产方式：神之眼共鸣阵列",eureka_id="awaken_5",eureka_desc="全国觉醒者达到 5 人 → 灵感 +40%",desc="神之眼觉醒率 +0.02、居民觉醒率 +0.002、全员元素精通 +30",flavor="七枚神之眼围成星环，沉睡的愿望在共鸣中被一一唤醒。",icon=7},
 {id="ele_7",branch=3,nation=-1,era=3,tier=5,name="天钉共振仪",cost=350,time=255.0,req=["ele_5","ele_6"],pm_tag="兵种：天钉共振仪",eureka_id="seal_nail_1",eureka_desc="封印 1 枚寒天之钉 → 灵感 +40%",desc="对天理与深渊阵营伤害 +15%、元素反应伤害 +15%、神之眼觉醒率 +0.02；终局神威减伤 +6%",flavor="寒天之钉并非不可撼动——当共振频率与天空岛同步，钉子也会颤抖。",icon=15},
 {id="ele_8",branch=3,nation=-1,era=4,tier=6,name="超越虚假之天",cost=500,time=350.0,req=["ele_7"],pm_tag="战法：超越虚假之天",eureka_id="gnosis_3",eureka_desc="收集 3 枚神之心或归还 1 枚古龙大权 → 灵感 +40%",desc="对天理与深渊阵营伤害 +25%、无视虚假之天屏障 +10%、全员元素精通 +50",flavor="天空是假的，星辰是画的，但凡人仰望时眼里的光是真的。",icon=15},
 # ======================== 本国专属特色（branch=4，nation=0..7；仅对应国家可见可研，共 24 项） ========================
 # 0 蒙德
 {id="u_mond_1",branch=4,nation=0,era=1,tier=1,name="蒲公英风帆商道",cost=120,time=110.0,req=[],pm_tag="生产方式：蒲公英风帆商船",eureka_id="mond_trade_2",eureka_desc="建成 2 条跨国商路 → 灵感 +40%",desc="商路收益 +30%、全军与使团移速 +10%",flavor="蒲公英的种子乘着西风远航，把蒙德的酒与歌带到七国每一个港口。",icon=12},
 {id="u_mond_2",branch=4,nation=0,era=2,tier=3,name="西风骑士团圣典",cost=240,time=180.0,req=["u_mond_1"],pm_tag="制度：西风骑士团圣典",eureka_id="mond_westwind_2",eureka_desc="拥有 2 件西风装备或训练 3 名骑兵 → 灵感 +40%",desc="西风装备效果 +40%、骑兵部队免除粮草消耗",flavor="「永护蒙德」——自由之都的骑士以风为誓，以剑为歌。",icon=13},
 {id="u_mond_3",branch=4,nation=0,era=3,tier=5,name="千风自由宪章",cost=400,time=280.0,req=["u_mond_2"],pm_tag="制度：千风自由宪章",eureka_id="mond_anchor_3",eureka_desc="触发 15 次风系元素反应 → 灵感 +40%",desc="全图锚点传送冷却 -50%、风系元素反应伤害 +35%",flavor="千风流过的土地，没有人是奴隶，也没有人被遗忘。",icon=15},
 # 1 璃月
 {id="u_liyue_1",branch=4,nation=1,era=1,tier=1,name="契约摩拉票号",cost=120,time=110.0,req=[],pm_tag="制度：契约摩拉票号",eureka_id="liyue_gold_500",eureka_desc="国库黄金储备达到 500 → 灵感 +40%",desc="全国税收 +25%、市场收入 +30%",flavor="「契约既成，食言者当受食岩之罚。」摩拉铸币与票号通行七国。",icon=0},
 {id="u_liyue_2",branch=4,nation=1,era=2,tier=3,name="归终机城防炮台",cost=240,time=180.0,req=["u_liyue_1"],pm_tag="兵种：归终机城防炮",eureka_id="liyue_wall_2",eureka_desc="建成 2 段城墙并击退 1 次攻城 → 灵感 +40%",desc="城防炮伤害 +80%、城防炮射程扩展 +25%、城防每日自修 +25%",flavor="归终留下的机关术，让岩港的每一座炮台都能望向远海。",icon=4},
 {id="u_liyue_3",branch=4,nation=1,era=3,tier=5,name="群玉阁浮空工法",cost=400,time=280.0,req=["u_liyue_2"],pm_tag="生产方式：群玉阁浮空工法",eureka_id="liyue_wonder_1",eureka_desc="建成任意 1 座首都奇观 → 灵感 +40%",desc="全国建造与奇观费用 -25%、岩元素护盾厚度 +40%",flavor="群玉阁悬于云海之上，是璃月匠人写给天空的一封契约。",icon=14},
 # 2 稻妻
 {id="u_ina_1",branch=4,nation=2,era=1,tier=1,name="踏鞴砂玉钢锻炉",cost=120,time=110.0,req=[],pm_tag="生产方式：踏鞴砂玉钢锻造",eureka_id="ina_ore_200",eureka_desc="累计开采 200 矿石 → 灵感 +40%",desc="矿产产出 +35%、全军攻击 +15%",flavor="踏鞴砂的炉火昼夜不熄，玉钢在雷暴中淬出冷冽的锋芒。",icon=3},
 {id="u_ina_2",branch=4,nation=2,era=2,tier=3,name="影向鸣神雷阵",cost=240,time=180.0,req=["u_ina_1"],pm_tag="战法：影向鸣神雷阵",eureka_id="ina_electro_20",eureka_desc="触发 20 次雷系元素反应 → 灵感 +40%",desc="神之眼觉醒率 ×1.6、雷系反应链弹射次数 +1",flavor="鸣神留下的雷光在影向山间回响，千道紫电彼此呼应。",icon=15},
 {id="u_ina_3",branch=4,nation=2,era=3,tier=5,name="天守御前刀术",cost=400,time=280.0,req=["u_ina_2"],pm_tag="战法：天守御前刀术",eureka_id="ina_hero_lv5",eureka_desc="主角达到 Lv.5 并拥有 2 名精锐部队 → 灵感 +40%",desc="主角与精锐部队攻击速度 +25%、元素战技与爆发冷却 -15%",flavor="一刀出鞘，落雷为引；天守之前，唯有无想的一刀。",icon=13},
 # 3 须弥
 {id="u_sum_1",branch=4,nation=3,era=1,tier=1,name="虚空学者网络",cost=120,time=110.0,req=[],pm_tag="制度：虚空学者网络",eureka_id="sum_lab_2",eureka_desc="建成 2 座研究所 → 灵感 +40%",desc="全国科研速度 +35%、每级研究所科研效率翻倍、古龙论文门槛 -15%",flavor="虚空终端连接着教令院的每一座书库，智慧如根须般蔓延。",icon=10},
 {id="u_sum_2",branch=4,nation=3,era=2,tier=3,name="化城郭生态雨林",cost=240,time=180.0,req=["u_sum_1"],pm_tag="生产方式：化城郭生态雨林",eureka_id="sum_farm_3",eureka_desc="建成 3 座农场且全城平均满意度 ≥ 70 → 灵感 +40%",desc="粮食产量 +30%、草元素绽放反应伤害 +35%",flavor="化城郭的雨林从不说谎，每一片叶子都记得雨水的契约。",icon=1},
 {id="u_sum_3",branch=4,nation=3,era=3,tier=5,name="赤王古机关矩阵",cost=400,time=280.0,req=["u_sum_2"],pm_tag="生产方式：赤王古机关矩阵",eureka_id="sum_abyss_3",eureka_desc="清剿 3 处深渊巢穴或传送门 → 灵感 +40%",desc="每座城市额外 +2 功能用地、对深渊阵营伤害 +25%",flavor="赤王遗留的机关在沙海下重新启动，排列成无人能解的星图。",icon=4},
 # 4 枫丹
 {id="u_fon_1",branch=4,nation=4,era=1,tier=1,name="发条动力流水线",cost=120,time=110.0,req=[],pm_tag="生产方式：发条动力流水线",eureka_id="fon_build_4",eureka_desc="累计建成 4 座功能建筑 → 灵感 +40%",desc="全国生产力 +35%、建造速度 +35%",flavor="发条转动，齿轮咬合，枫丹的工厂像一首精确到毫秒的交响乐。",icon=4},
 {id="u_fon_2",branch=4,nation=4,era=2,tier=3,name="欧庇克莱律法典",cost=240,time=180.0,req=["u_fon_1"],pm_tag="制度：欧庇克莱律法典",eureka_id="fon_mood_80",eureka_desc="全城平均满意度达到 80 → 灵感 +40%",desc="全城每日满意度 +12、全国税收 +20%",flavor="在欧庇克莱歌剧院，正义既是审判，也是每晚准时上演的剧目。",icon=9},
 {id="u_fon_3",branch=4,nation=4,era=3,tier=5,name="荒芒能量核",cost=400,time=280.0,req=["u_fon_2"],pm_tag="生产方式：荒芒能量核",eureka_id="fon_crystal_6",eureka_desc="累计产出 6 枚元素结晶 → 灵感 +40%",desc="冶矿结晶周期减半、水系治疗与元素反应效果 +35%",flavor="荒性与芒性在能量核中彼此湮灭，又彼此重生。",icon=3},
 # 5 纳塔
 {id="u_nat_1",branch=4,nation=5,era=1,tier=1,name="燃素锻体仪式",cost=120,time=110.0,req=[],pm_tag="制度：燃素锻体仪式",eureka_id="nat_train_3",eureka_desc="训练 3 名士兵并释放 3 次天命共鸣 → 灵感 +40%",desc="全军生命上限 +25%、战意充能效率 +35%",flavor="燃素在血脉中奔流，纳塔的战士在圣火前一次次重铸自己。",icon=11},
 {id="u_nat_2",branch=4,nation=5,era=2,tier=3,name="圣火古名刻录",cost=240,time=180.0,req=["u_nat_1"],pm_tag="制度：圣火古名刻录",eureka_id="nat_veteran_2",eureka_desc="拥有 2 名 Lv.3 以上士兵 → 灵感 +40%",desc="部队 Lv.3 即晋升精锐、击杀敌人回复 10% 生命",flavor="名字被刻入圣火，便不会被夜神之国遗忘。",icon=9},
 {id="u_nat_3",branch=4,nation=5,era=3,tier=5,name="龙曜黑曜武装",cost=400,time=280.0,req=["u_nat_2"],pm_tag="兵种：龙曜黑曜武装",eureka_id="nat_pyro_20",eureka_desc="触发 20 次火系元素反应 → 灵感 +40%",desc="火系爆发伤害 +40%、攻城破甲 +40%；终局神威减伤 +6%",flavor="黑曜石在龙曜的吐息中熔化、重铸，成为连神座都能劈开的兵刃。",icon=13},
 # 6 至冬
 {id="u_sne_1",branch=4,nation=6,era=1,tier=1,name="极寒蒸汽兵工",cost=120,time=110.0,req=[],pm_tag="生产方式：极寒蒸汽兵工",eureka_id="sne_barracks_2",eureka_desc="建成 2 座兵营 → 灵感 +40%",desc="练兵速度 +40%、全军军饷开支 -25%",flavor="极寒之地的蒸汽机轰鸣不息，兵工厂的烟囱比风雪更高。",icon=8},
 {id="u_sne_2",branch=4,nation=6,era=2,tier=3,name="邪眼量产工艺",cost=240,time=180.0,req=["u_sne_1"],pm_tag="生产方式：邪眼量产工艺",eureka_id="sne_awaken_3",eureka_desc="全国觉醒者达到 3 人或累计击败 20 名敌人 → 灵感 +40%",desc="新训士兵自带 25% 冰元素觉醒、冰系与碎冰反应伤害 +35%",flavor="以地脉与深渊碎片驱动的仿制神之眼，让凡人也能握紧冰雪。",icon=7},
 {id="u_sne_3",branch=4,nation=6,era=3,tier=5,name="愚人众情报霸权",cost=400,time=280.0,req=["u_sne_2"],pm_tag="制度：愚人众情报霸权",eureka_id="sne_envoy_3",eureka_desc="累计派遣 3 次使团或持有 1 枚神之心 → 灵感 +40%",desc="购心费用 -40%、愚人众使团移速 ×1.6、对天理真伤 +20%",flavor="十一席执行官的情报网笼罩提瓦特，连风里都藏着至冬的耳语。",icon=15},
 # 7 星旅盟
 {id="u_trav_1",branch=4,nation=7,era=1,tier=1,name="冒险家拓荒法典",cost=120,time=110.0,req=[],pm_tag="制度：冒险家拓荒法典",eureka_id="trav_city_1",eureka_desc="建立 1 座新城或完成 3 次扩张 → 灵感 +40%",desc="建城与扩城费用 -35%、全图视野范围 +25%",flavor="冒险家协会的旗帜插到哪里，星旅盟的篝火就在哪里亮起。",icon=9},
 {id="u_trav_2",branch=4,nation=7,era=2,tier=3,name="七国协战盟约",cost=240,time=180.0,req=["u_trav_1"],pm_tag="制度：七国协战盟约",eureka_id="trav_ally_2",eureka_desc="与 2 个国家结盟并召唤 1 次盟军驰援 → 灵感 +40%",desc="随从编队上限 +3、盟军驰援冷却时间减半",flavor="七国的印章落在同一卷盟约上，星光便不再孤单。",icon=7},
 {id="u_trav_3",branch=4,nation=7,era=3,tier=5,name="坎瑞亚星界解析",cost=400,time=280.0,req=["u_trav_2"],pm_tag="战法：坎瑞亚星界解析",eureka_id="trav_memory_2",eureka_desc="收集 2 枚坎瑞亚记忆碎片 → 灵感 +40%",desc="深渊侵蚀抑制效果翻倍、对天理无视屏障 +15%",flavor="覆灭王国的星象仪仍在运转，记录着穿越虚假之天的坐标。",icon=15}
]
# AI 各国分支偏好：[民生,工业,军事,元素,本国专属]
const AI_WEIGHT=[[3,2,2,3,3],[2,3,3,2,3],[2,2,4,2,4],[3,2,1,4,4],[2,4,2,2,3],[3,2,4,1,3],[2,3,4,1,3],[3,3,3,3,4]]

var by_id={}
var eureka_by_key={}
var public_list=[]
var unique_list=[]
var CORE_NODES=[]
var UNIQUE_NODES=[]
var by_nation={}
var g
var s:
 get:return g.s

func _init():
 for i in 8:by_nation[i]=[]
 for n in NODES:
  by_id[n.id]=n
  var ek=str(n.get("eureka_id",""))
  if ek!="":eureka_by_key[ek]=n.id
  if int(n.nation)==-1:
   public_list.append(n)
   CORE_NODES.append(n)
  else:
   unique_list.append(n)
   UNIQUE_NODES.append(n)
   var nf=int(n.nation)
   if nf>=0 and nf<8:by_nation[nf].append(n)

func bind(game):
 g=game
 for f in s.n.size():ensure_nation(f)
 for c in s.cities:sync_city(c)

func node(id):
 return by_id.get(id,{})

# ---------------- 可见范围与节点元数据查询 ----------------

# 节点归属校验：公共节点（nation=-1）对所有国家开放；专属节点（nation=0..7）仅对应国家可研。
func _belongs(nd,f):
 var nat=int(nd.get("nation",-1))
 return nat==-1 or nat==f

# 本国专属节点判定：必须国家匹配且已研（防止跨存档 / 篡改状态串用他国特色加成）。
func _uniq(f,id):
 var nd=by_id.get(id,{})
 return f>=0 and not nd.is_empty() and int(nd.get("nation",-1))==f and has(f,id)

# 返回某国可见的全部节点：30 项公共节点 + 本国 3 项专属特色节点 = 33 项。
func nodes_for(f):
 if f>=0 and f<8:return public_list+by_nation[f]
 return public_list.duplicate()

func public_nodes():return public_list
func unique_nodes():return unique_list
func nation_nodes(f):return by_nation.get(f,[])
func node_branch(id):return int(node(id).get("branch",-1))
func node_era(id):return int(node(id).get("era",-1))
func node_nation(id):return int(node(id).get("nation",-2))
func is_unique(id):return not node(id).is_empty() and int(node(id).get("nation",-1))>=0

# 信息性查询：当前世界幕次（s.era）是否已进入该科技所属纪元；不参与 available 硬锁，研究只受前置与归属约束。
func era_ready(f,id):
 if g==null or not by_id.has(id):return false
 return int(s.get("era",0))>=int(by_id[id].get("era",0))

func lock_reason(f,id):
 if not by_id.has(id):return "未知科技"
 if has(f,id):return "已完成"
 if not _belongs(by_id[id],f):return "仅%s可见" % NATIONS[clampi(int(by_id[id].nation),0,7)]
 var miss=missing(f,id)
 if not miss.is_empty():return "缺少前置："+"、".join(miss)
 return ""

# ---------------- 旧档迁移与字段保障 ----------------

func ensure_nation(f):
 var a=s.n[f]
 if not a.has("tech_done") or typeof(a.tech_done)!=TYPE_ARRAY:
  var old=a.get("tech",[0,0,0,0,0])
  var lv=[0,0,0,0,0]
  if typeof(old)==TYPE_ARRAY:
   for j in mini(5,old.size()):lv[j]=int(old[j])
  var done=[]
  var ids=[["agri_1","agri_2","agri_3"],["ind_1","ind_2","ind_3"],["mil_1","mil_2","mil_3"],[],["ele_1","ele_2","ele_3"]]
  # 农业 / 工业 / 军事 / 元素：旧 0~3 级直接换算为对应分支 1~3 层。
  for j in [0,1,2,4]:
   for k in mini(3,lv[j]):_add_with_reqs(done,ids[j][k])
  # 旧「行政」科技并入民生分支：1 级→仓储律法，2 级→丰饶盛世，3 级→深井冶炼。
  if lv[3]>=1:_add_with_reqs(done,"agri_2")
  if lv[3]>=2:_add_with_reqs(done,"agri_3")
  if lv[3]>=3:_add_with_reqs(done,"ind_2")
  a.tech_done=done
  # 旧在研项目：沿旧分支顺序落到下一项未研节点。
  var rid=""
  var old_research=int(a.get("research",-1))
  if old_research>=0 and old_research<5:
   for id in ids[old_research]:
    if not a.tech_done.has(id) and missing(f,id).is_empty():
     rid=id
     break
  a.research_id=rid
  a.tech_clock=clampf(float(a.get("clock",0.0)),1.0,float(by_id[rid].time)) if rid!="" else 0.0
  a.eurekas=[]
 else:
  # 清洗 tech_done：剔除未知 id、他国专属 id 与重复项。
  var clean_done=[]
  for id in a.tech_done:
   var sid=str(id)
   if by_id.has(sid) and _belongs(by_id[sid],f) and not clean_done.has(sid):clean_done.append(sid)
  a.tech_done=clean_done
  if not a.has("research_id") or typeof(a.research_id)!=TYPE_STRING:a.research_id=""
  if not a.has("tech_clock"):a.tech_clock=0.0
  var rid2=str(a.research_id)
  if rid2!="" and (not by_id.has(rid2) or a.tech_done.has(rid2) or not _belongs(by_id[rid2],f)):
   a.research_id=""
   a.tech_clock=0.0
  if str(a.research_id)=="":a.tech_clock=0.0
  else:a.tech_clock=clampf(float(a.tech_clock),0.0,effective_time(f,str(a.research_id)))
  # 旧档没有 eurekas 字段时自动补 []；并剔除未知 id、他国专属 id 与重复项。
  if not a.has("eurekas") or typeof(a.eurekas)!=TYPE_ARRAY:a.eurekas=[]
  var clean_eur=[]
  for id in a.eurekas:
   var eid=str(id)
   if by_id.has(eid) and _belongs(by_id[eid],f) and not clean_eur.has(eid):clean_eur.append(eid)
  a.eurekas=clean_eur
 # 旧国策 / 旧自动授权字段一律清理，不再生效。
 for key in ["policy","branch","progress","policy_time","levy","science","guard","research","clock"]:
  a.erase(key)
 sync_legacy(f)

func _add_with_reqs(out,id):
 if not by_id.has(id) or id in out:return
 for r in by_id[id].req:_add_with_reqs(out,r)
 out.append(id)

func close_prereqs(list):
 var out=[]
 for id in list:_add_with_reqs(out,str(id))
 return out

# 同步 a.tech 旧数组镜像：[农业, 工业, 军事, 行政, 元素]，等级 0~3（仅统计公共节点）。
func sync_legacy(f):
 var a=s.n[f]
 var c=[0,0,0,0,0]
 for n in NODES:
  if int(n.nation)!=-1:continue
  if a.tech_done.has(n.id):
   match int(n.branch):
    0:c[0]+=1
    1:c[1]+=1
    2:c[2]+=1
    3:c[4]+=1
 c[3]=(1 if a.tech_done.has("agri_2") else 0)+(1 if a.tech_done.has("agri_3") else 0)
 a.tech=c

# 城防上限（ind_2 +20%、ind_4 +15%）、人口上限（agri_3 +15）与功能用地（须弥 u_sum_3 +2）在城市层面按差额同步，兼容旧档 / 新城 / 易主。
func sync_city(c):
 if c==null:return
 var f=int(c.get("f",8))
 var want_def=0.0
 var want_cap=0.0
 var want_land=0.0
 if f>=0 and f<8:
  var def_rate=0.0
  if has(f,"ind_2"):def_rate+=0.20
  if has(f,"ind_4"):def_rate+=0.15
  if def_rate>0.0:want_def=def_rate*(float(c.maxhp)-float(c.get("tech_def_bonus",0.0)))
  if has(f,"agri_3"):want_cap=15.0
  if _uniq(f,"u_sum_3"):want_land=2.0
 var old_def=float(c.get("tech_def_bonus",0.0))
 if not is_equal_approx(want_def,old_def):
  c.maxhp=maxf(1.0,float(c.maxhp)-old_def+want_def)
  c.hp=clampf(float(c.hp)+(want_def-old_def),0.0,float(c.maxhp))
  c.tech_def_bonus=want_def
 var old_cap=float(c.get("tech_cap_bonus",0.0))
 if not is_equal_approx(want_cap,old_cap):
  c.cap=maxi(1,int(c.cap)-int(old_cap)+int(want_cap))
  c.tech_cap_bonus=want_cap
 var old_land=float(c.get("tech_land_bonus",0.0))
 if not is_equal_approx(want_land,old_land):
  c.tech_land_bonus=want_land

# ---------------- 查询与前置校验 ----------------

func has(f,id):
 return g!=null and f>=0 and s.has("n") and f<s.n.size() and id in s.n[f].get("tech_done",[])

func done(f):
 if g==null or f<0:return []
 var st=s
 if typeof(st)!=TYPE_DICTIONARY or not st.has("n") or f>=st.n.size():return []
 return st.n[f].get("tech_done",[])

func count(f):return done(f).size()

func missing(f,id):
 var out=[]
 if not by_id.has(id):return out
 for r in by_id[id].req:
  if not has(f,r):out.append(str(node(r).get("name",r)))
 return out

func available(f,id):
 if f<0 or f>=8 or not by_id.has(id) or has(f,id):return false
 if not _belongs(by_id[id],f):return false
 return missing(f,id).is_empty()

func researching(f,id):
 return f>=0 and f<s.n.size() and str(s.n[f].get("research_id",""))==id

func progress(f):
 if g==null or f<0:return 0.0
 var st=s
 if typeof(st)!=TYPE_DICTIONARY or not st.has("n") or f>=st.n.size():return 0.0
 var a=st.n[f]
 var rid=str(a.get("research_id",""))
 if rid=="" or not by_id.has(rid):return 0.0
 return clampf(1.0-float(a.get("tech_clock",0.0))/maxf(0.001,effective_time(f,rid)),0.0,1.0)

func start(f,id):
 if f<0 or f>=8 or not by_id.has(id):return false
 var a=s.n[f]
 var me=f==s.who
 if has(f,id):
  if me:g.hint("该项科技已完成")
  return false
 if not _belongs(by_id[id],f):
  if me:g.hint("该科技为「%s」专属特色科技，只有对应势力可以研究" % NATIONS[clampi(int(by_id[id].nation),0,7)])
  return false
 if str(a.get("research_id",""))!="":
  if me:g.hint("已有在研科技，请先完成当前节点")
  return false
 var miss=missing(f,id)
 if not miss.is_empty():
  if me:g.hint("缺少前置科技："+"、".join(miss))
  return false
 var n=by_id[id]
 # 文明 6 尤里卡：灵感已触发时开研费用与耗时均为 60%（−40%），未触发按标价与基础耗时。
 if not g.pay(f,[cost(f,id)]):return false
 a.research_id=id
 a.tech_clock=effective_time(f,id)
 if me:
  g.hint("开始研究 · "+str(n.name)+("（灵感已触发，费用与耗时 -40%）" if eureka_done(f,id) else ""))
  g.wild.teach("research")
 return true

# ---------------- 全国科研汇总推进 ----------------

# 单座城市每秒贡献：基础 0.55，研究所每级 +0.25（须弥 u_sum_1 使研究所效率翻倍）；
# 总督（博学）、须弥、学界里程碑、危机、奇观、世界树解构学（ele_5）与时间执政共同修正。
func city_rate(c):
 var f=int(c.get("f",8))
 if f>=8 or f<0:return 0.0
 var a=s.n[f]
 if int(a.get("arrears",0))>=5:return 0.0
 var trait_mult=1.0
 if g.court.trait_at(c)=="scholar":trait_mult*=1.0+0.2*g.court.trait_power(c)
 var r=(0.55+0.25*float(int(c.build[7]))*lab_efficiency_mult(f))*trait_mult
 if f==3:r*=1.55
 if f==s.who and f==3 and g.domestic():r*=1.4
 if not g.alive(0):r*=0.65
 r*=(1.0+0.08*float(int(s.get("paper_tier",0))))
 r*=g.crises.research_mult(f)
 r*=g.progression.wonder_research_mult(f)
 r*=research_mult(f)
 # 国策科研加成（national_focus 的 research_mult 持续修正）。
 if g.get("focus")!=null:
  var fres=float(g.focus.mod("research_mult",f))
  if fres>0.0:r*=1.0+fres
 return r

# 全国总科研速度 = 所有己方城市与研究所贡献之和。
func rate(f):
 if f<0 or f>=8:return 0.0
 var total=0.0
 for c in g.homes(f):total+=city_rate(c)
 return total

func advance(f,c):
 var a=s.n[f]
 var rid=str(a.get("research_id",""))
 if rid=="" or not by_id.has(rid):return
 var amount=city_rate(c)
 if amount<=0.0:return
 a.tech_clock=float(a.get("tech_clock",0.0))-amount
 if a.tech_clock<=0.0:finish(f)

func finish(f):
 var a=s.n[f]
 var id=str(a.get("research_id",""))
 if not by_id.has(id):
  a.research_id=""
  a.tech_clock=0.0
  return
 if not a.tech_done.has(id):a.tech_done.append(id)
 a.research_id=""
 a.tech_clock=0.0
 sync_legacy(f)
 if id in ["ind_2","ind_4","agri_3","u_sum_3"]:
  for c in g.homes(f):sync_city(c)
 if f==s.who:g.note("科技研究完成 · "+str(by_id[id].name))

# ---------------- 文明 6 式尤里卡（灵感） ----------------

func eurekas(f):
 if g==null or f<0:return []
 var st=s
 if typeof(st)!=TYPE_DICTIONARY or not st.has("n") or f>=st.n.size():return []
 var arr=st.n[f].get("eurekas",[])
 return arr if typeof(arr)==TYPE_ARRAY else []

func eureka_count(f):return eurekas(f).size()

func _resolve_eureka_key(key):
 var k=str(key)
 if by_id.has(k):return k
 return str(eureka_by_key.get(k,""))

# 灵感是否已对该国触发；参数可为科技节点 id，也可为节点数据里的 eureka_id 条件码。
func eureka_done(f,id):
 if g==null:return false
 var key=_resolve_eureka_key(id)
 if key=="":return false
 return key in eurekas(f)

# 实际开研耗时：已触发灵感为 60%，否则为 100% 基础耗时。
func effective_time(f,id):
 if not by_id.has(id):return 0.0
 var base=float(by_id[id].get("time",0.0))
 if eureka_done(f,id):return base*EUREKA_TIME_MULT
 return base

func effective_cost(f,id):
 if not by_id.has(id):return 0
 var base=int(by_id[id].get("cost",0))
 # 文明 6 尤里卡：灵感已触发时研究费用 −40%（与 UI 提示及 start() 扣费一致）。
 if eureka_done(f,id):return maxi(1,int(round(float(base)*(1.0-EUREKA_BONUS))))
 return base

# 触发灵感：若未触发且未研完，记入 a.eurekas；
# 正在研究该节点 → 立刻扣减 40% 基础总耗时（扣至 0 直接完成）；尚未研究 → 开研时 effective_time 仅为 60%。
func trigger_eureka(f,tech_id):
 if g==null:return false
 var st=s
 if typeof(st)!=TYPE_DICTIONARY or not st.has("n") or f<0 or f>=st.n.size():return false
 var id=_resolve_eureka_key(tech_id)
 if id=="" or not by_id.has(id):return false
 var nd=by_id[id]
 if not _belongs(nd,f):return false
 var a=st.n[f]
 if not a.has("eurekas") or typeof(a.eurekas)!=TYPE_ARRAY:a.eurekas=[]
 if has(f,id) or a.eurekas.has(id):return false
 a.eurekas.append(id)
 var nname=str(nd.get("name",id))
 if str(a.get("research_id",""))==id:
  a.tech_clock=float(a.get("tech_clock",0.0))-float(nd.time)*EUREKA_BONUS
  if a.tech_clock<=0.0:
   a.tech_clock=0.0
   finish(f)
 if f==s.who and g!=null:
  g.hint("⚡ 灵感触发（尤里卡）：%s 科研进度 +40%%！" % nname)
 return true

# ---------------- 旧 12 项 + 公共 T3~T6 效果查询（兼容原函数名） ----------------

func food_mult(f):
 return 1.0+(0.15 if has(f,"agri_1") else 0.0)+(0.15 if has(f,"agri_3") else 0.0)+(0.15 if has(f,"agri_4") else 0.0)+(0.30 if _uniq(f,"u_sum_2") else 0.0)

func growth_mult(f):
 return (1.15 if has(f,"agri_2") else 1.0)*(1.10 if has(f,"agri_4") else 1.0)*(1.15 if has(f,"agri_7") else 1.0)

func tax_mult(f):
 return 1.0+(0.15 if has(f,"agri_2") else 0.0)+(0.20 if has(f,"agri_5") else 0.0)+(0.20 if has(f,"agri_6") else 0.0)+(0.25 if has(f,"agri_7") else 0.0)+(0.25 if _uniq(f,"u_liyue_1") else 0.0)+(0.20 if _uniq(f,"u_fon_2") else 0.0)

func mood_day(f):
 return (1.0 if has(f,"agri_3") else 0.0)+(2.0 if has(f,"agri_7") else 0.0)+(12.0 if _uniq(f,"u_fon_2") else 0.0)

func build_speed(f):
 return (1.2 if has(f,"ind_1") else 1.0)*(1.25 if has(f,"ind_4") else 1.0)*(1.25 if has(f,"ind_7") else 1.0)*(1.35 if _uniq(f,"u_fon_1") else 1.0)

func resource_mult(f):
 return (1.2 if has(f,"ind_2") else 1.0)*(1.2 if has(f,"ind_6") else 1.0)

func crystal_unlocked(f):return has(f,"ind_3")

func productivity_mult(f):
 return (1.2 if has(f,"ind_3") else 1.0)*(1.25 if has(f,"ind_5") else 1.0)*(1.20 if has(f,"ind_6") else 1.0)*(1.25 if has(f,"ind_7") else 1.0)*(1.35 if _uniq(f,"u_fon_1") else 1.0)

func atk_mult(f):
 return (1.12 if has(f,"mil_1") else 1.0)*(1.10 if has(f,"mil_5") else 1.0)*(1.20 if has(f,"mil_8") else 1.0)*(1.15 if _uniq(f,"u_ina_1") else 1.0)

func train_speed_mult(f):
 return (1.25 if has(f,"mil_2") else 1.0)*(1.25 if has(f,"mil_4") else 1.0)*(1.15 if has(f,"mil_5") else 1.0)*(1.40 if _uniq(f,"u_sne_1") else 1.0)

func defense_bonus(f):
 return (10.0 if has(f,"mil_2") else 0.0)+(15.0 if has(f,"mil_4") else 0.0)+(15.0 if has(f,"mil_7") else 0.0)

func damage_mult(f):
 return (1.18 if has(f,"mil_3") else 1.0)*(1.15 if has(f,"mil_7") else 1.0)*(1.20 if has(f,"mil_8") else 1.0)

func tower_mult(f):
 return (1.4 if has(f,"mil_3") else 1.0)*(1.2 if has(f,"mil_7") else 1.0)*(1.8 if _uniq(f,"u_liyue_2") else 1.0)

func awaken_bonus(f):
 return ((0.014 if has(f,"ele_1") else 0.0)+(0.028 if has(f,"ele_3") else 0.0)+(0.02 if has(f,"ele_6") else 0.0)+(0.02 if has(f,"ele_7") else 0.0))*awaken_rate_mult(f)

func resident_awaken_bonus(f):
 return ((0.001 if has(f,"ele_1") else 0.0)+(0.002 if has(f,"ele_3") else 0.0)+(0.002 if has(f,"ele_6") else 0.0))*awaken_rate_mult(f)

func mastery_bonus(f):
 return (20.0 if has(f,"ele_1") else 0.0)+(40.0 if has(f,"ele_3") else 0.0)+(30.0 if has(f,"ele_4") else 0.0)+(30.0 if has(f,"ele_6") else 0.0)+(50.0 if has(f,"ele_8") else 0.0)

func reaction_mult(f):
 return (1.15 if has(f,"ele_2") else 1.0)*(1.15 if has(f,"ele_4") else 1.0)*(1.10 if has(f,"ele_5") else 1.0)*(1.15 if has(f,"ele_7") else 1.0)

func paper_mult(f):
 return (1.25 if has(f,"ele_2") else 1.0)*(1.30 if has(f,"ele_5") else 1.0)

func celestia_mult(f):
 return (1.18 if has(f,"ele_3") else 1.0)*(1.15 if has(f,"ele_7") else 1.0)*(1.25 if has(f,"ele_8") else 1.0)*(1.20 if has(f,"mil_8") else 1.0)*(1.20 if _uniq(f,"u_sne_3") else 1.0)

func market_mult(f):
 return 1.0+(0.25 if has(f,"agri_5") else 0.0)+(0.20 if has(f,"agri_6") else 0.0)+(0.25 if has(f,"agri_7") else 0.0)+(0.30 if _uniq(f,"u_liyue_1") else 0.0)

func trade_mult(f):
 return 1.0+(0.15 if has(f,"agri_5") else 0.0)+(0.30 if _uniq(f,"u_mond_1") else 0.0)

func build_cost_mult(f):
 return (0.90 if has(f,"agri_6") else 1.0)*(0.75 if _uniq(f,"u_liyue_3") else 1.0)

func wonder_cost_mult(f):
 return build_cost_mult(f)*(0.85 if has(f,"ind_7") else 1.0)

func crystal_cycle_mult(f):
 return (0.75 if has(f,"ind_6") else 1.0)*(0.5 if _uniq(f,"u_fon_3") else 1.0)

func crystal_rate_mult(f):
 return (1.5 if has(f,"ind_5") else 1.0)/crystal_cycle_mult(f)

func unit_hp_mult(f):
 return (1.15 if has(f,"mil_6") else 1.0)*(1.25 if _uniq(f,"u_nat_1") else 1.0)

func move_speed_mult(f):
 return (1.15 if has(f,"mil_6") else 1.0)*(1.10 if _uniq(f,"u_mond_1") else 1.0)

func xp_mult(f):return 1.20 if has(f,"mil_5") else 1.0

func burst_charge_mult(f):
 return (1.20 if has(f,"ele_4") else 1.0)*(1.35 if _uniq(f,"u_nat_1") else 1.0)

func naval_unlocked(f):return has(f,"mil_6")

func barrier_ignore(f):
 return (0.10 if has(f,"ele_8") else 0.0)+(0.15 if _uniq(f,"u_trav_3") else 0.0)

func research_mult(f):
 return (1.15 if has(f,"ele_5") else 1.0)*(1.35 if _uniq(f,"u_sum_1") else 1.0)

func lab_efficiency_mult(f):
 return 2.0 if _uniq(f,"u_sum_1") else 1.0

func awaken_rate_mult(f):
 return 1.6 if _uniq(f,"u_ina_2") else 1.0

func abyss_mult(f):
 return 1.25 if _uniq(f,"u_sum_3") else 1.0

func tower_range_mult(f):
 return 1.25 if _uniq(f,"u_liyue_2") else 1.0

# ---------------- 八大势力专属特色科技效果查询 ----------------

# 0 蒙德
func ore_mult(f):return 1.35 if _uniq(f,"u_ina_1") else 1.0
func westwind_mult(f):return 1.40 if _uniq(f,"u_mond_2") else 1.0
func cavalry_free_food(f):return _uniq(f,"u_mond_2")
func anchor_cd_mult(f):return 0.50 if _uniq(f,"u_mond_3") else 1.0
func wind_react_mult(f):return 1.35 if _uniq(f,"u_mond_3") else 1.0
# 1 璃月
func geo_shield_mult(f):return 1.40 if _uniq(f,"u_liyue_3") else 1.0
# 2 稻妻
func electro_chain_bonus(f):return 1 if _uniq(f,"u_ina_2") else 0
func attack_speed_mult(f):return 1.25 if _uniq(f,"u_ina_3") else 1.0
func cd_mult(f):return 0.85 if _uniq(f,"u_ina_3") else 1.0
# 3 须弥
func dendro_bloom_mult(f):return 1.35 if _uniq(f,"u_sum_2") else 1.0
func land_bonus(f):return 2 if _uniq(f,"u_sum_3") else 0
# 4 枫丹
func hydro_react_mult(f):return 1.35 if _uniq(f,"u_fon_3") else 1.0
# 5 纳塔
func kill_heal_pct(f):return 0.10 if _uniq(f,"u_nat_2") else 0.0
func elite_at_lv3(f):return _uniq(f,"u_nat_2")
func pyro_burst_mult(f):return 1.40 if _uniq(f,"u_nat_3") else 1.0
func siege_armor_break(f):return 0.40 if _uniq(f,"u_nat_3") else 0.0
# 6 至冬
func upkeep_mult(f):return 0.75 if _uniq(f,"u_sne_1") else 1.0
func recruit_ice_awaken(f):return 0.25 if _uniq(f,"u_sne_2") else 0.0
func ice_react_mult(f):return 1.35 if _uniq(f,"u_sne_2") else 1.0
func heart_cost_mult(f):return 0.60 if _uniq(f,"u_sne_3") else 1.0
func envoy_speed_mult(f):return 1.60 if _uniq(f,"u_sne_3") else 1.0
func true_damage_mult(f):return 1.20 if _uniq(f,"u_sne_3") else 1.0
# 7 星旅盟
func found_cost_mult(f):return 0.65 if _uniq(f,"u_trav_1") else 1.0
func vision_mult(f):return 1.25 if _uniq(f,"u_trav_1") else 1.0
func follow_bonus(f):return 3 if _uniq(f,"u_trav_2") else 0
func ally_aid_cd_mult(f):return 0.50 if _uniq(f,"u_trav_2") else 1.0
func abyss_suppress_mult(f):return 2.0 if _uniq(f,"u_trav_3") else 1.0

# ---------------- 语义别名（方便界面 / 各系统按用途取用） ----------------

func trade_income_mult(f):return trade_mult(f)
func market_income_mult(f):return market_mult(f)
func cost_mult(f):return build_cost_mult(f)
func mineral_mult(f):return ore_mult(f)
func ore_produce_mult(f):return ore_mult(f)
func hp_mult(f):return unit_hp_mult(f)
func veteran_xp_mult(f):return xp_mult(f)
func charge_mult(f):return burst_charge_mult(f)
func morale_charge_mult(f):return burst_charge_mult(f)
func war_charge_mult(f):return burst_charge_mult(f)
func iron_fleet_unlocked(f):return naval_unlocked(f)
func barrier_pierce(f):return barrier_ignore(f)
func barrier_penetration(f):return barrier_ignore(f)
func institute_mult(f):return lab_efficiency_mult(f)
func lab_mult(f):return lab_efficiency_mult(f)
func institute_efficiency_mult(f):return lab_efficiency_mult(f)
func awaken_mult(f):return awaken_rate_mult(f)
func awaken_chance_mult(f):return awaken_rate_mult(f)
func tower_range_bonus(f):return tower_range_mult(f)
func westwind_gear_mult(f):return westwind_mult(f)
func westwind_effect_mult(f):return westwind_mult(f)
func cavalry_no_food(f):return cavalry_free_food(f)
func anchor_cooldown_mult(f):return anchor_cd_mult(f)
func teleport_cd_mult(f):return anchor_cd_mult(f)
func anemo_reaction_mult(f):return wind_react_mult(f)
func wind_reaction_mult(f):return wind_react_mult(f)
func shield_mult(f):return geo_shield_mult(f)
func geo_shield_hp_mult(f):return geo_shield_mult(f)
func electro_chain_extra(f):return electro_chain_bonus(f)
func lightning_chain_bonus(f):return electro_chain_bonus(f)
func hero_attack_speed_mult(f):return attack_speed_mult(f)
func atk_speed_mult(f):return attack_speed_mult(f)
func eq_cd_mult(f):return cd_mult(f)
func skill_cd_mult(f):return cd_mult(f)
func cooldown_mult(f):return cd_mult(f)
func bloom_mult(f):return dendro_bloom_mult(f)
func dendro_reaction_mult(f):return dendro_bloom_mult(f)
func city_land_bonus(f):return land_bonus(f)
func functional_land_bonus(f):return land_bonus(f)
func hydro_mult(f):return hydro_react_mult(f)
func water_react_mult(f):return hydro_react_mult(f)
func kill_heal(f):return kill_heal_pct(f)
func veteran_at_lv3(f):return elite_at_lv3(f)
func elite_at_level3(f):return elite_at_lv3(f)
func fire_burst_mult(f):return pyro_burst_mult(f)
func pyro_mult(f):return pyro_burst_mult(f)
func armor_break(f):return siege_armor_break(f)
func siege_break(f):return siege_armor_break(f)
func wage_mult(f):return upkeep_mult(f)
func army_upkeep_mult(f):return upkeep_mult(f)
func ice_awaken(f):return recruit_ice_awaken(f)
func ice_awaken_bonus(f):return recruit_ice_awaken(f)
func ice_mult(f):return ice_react_mult(f)
func cryo_react_mult(f):return ice_react_mult(f)
func gnosis_cost_mult(f):return heart_cost_mult(f)
func buy_heart_mult(f):return heart_cost_mult(f)
func heart_buy_cost_mult(f):return heart_cost_mult(f)
func fatui_envoy_speed_mult(f):return envoy_speed_mult(f)
func celestia_true_mult(f):return true_damage_mult(f)
func settle_cost_mult(f):return found_cost_mult(f)
func expand_cost_mult(f):return found_cost_mult(f)
func found_city_cost_mult(f):return found_cost_mult(f)
func sight_mult(f):return vision_mult(f)
func vision_range_mult(f):return vision_mult(f)
func follow_limit_bonus(f):return follow_bonus(f)
func follower_limit_bonus(f):return follow_bonus(f)
func ally_cd_mult(f):return ally_aid_cd_mult(f)
func reinforce_cd_mult(f):return ally_aid_cd_mult(f)
func abyss_control_mult(f):return abyss_suppress_mult(f)
func abyss_resist_mult(f):return abyss_suppress_mult(f)

# ---------------- 汇总效果字典（界面 / 外部系统按 key 一次取全） ----------------

func effects(f):
 return {
  "food_mult":food_mult(f),"growth_mult":growth_mult(f),"tax_mult":tax_mult(f),"mood_day":mood_day(f),
  "build_speed":build_speed(f),"resource_mult":resource_mult(f),"crystal_unlocked":crystal_unlocked(f),
  "productivity_mult":productivity_mult(f),"atk_mult":atk_mult(f),"train_speed_mult":train_speed_mult(f),
  "defense_bonus":defense_bonus(f),"damage_mult":damage_mult(f),"tower_mult":tower_mult(f),
  "tower_range_mult":tower_range_mult(f),"awaken_bonus":awaken_bonus(f),"resident_awaken_bonus":resident_awaken_bonus(f),
  "awaken_rate_mult":awaken_rate_mult(f),"mastery_bonus":mastery_bonus(f),"reaction_mult":reaction_mult(f),
  "paper_mult":paper_mult(f),"celestia_mult":celestia_mult(f),"market_mult":market_mult(f),
  "trade_mult":trade_mult(f),"build_cost_mult":build_cost_mult(f),"wonder_cost_mult":wonder_cost_mult(f),
  "crystal_cycle_mult":crystal_cycle_mult(f),"crystal_rate_mult":crystal_rate_mult(f),
  "unit_hp_mult":unit_hp_mult(f),"move_speed_mult":move_speed_mult(f),"xp_mult":xp_mult(f),
  "burst_charge_mult":burst_charge_mult(f),"naval_unlocked":naval_unlocked(f),"barrier_ignore":barrier_ignore(f),
  "research_mult":research_mult(f),"lab_efficiency_mult":lab_efficiency_mult(f),"abyss_mult":abyss_mult(f),
  "ore_mult":ore_mult(f),"westwind_mult":westwind_mult(f),"cavalry_free_food":cavalry_free_food(f),
  "anchor_cd_mult":anchor_cd_mult(f),"wind_react_mult":wind_react_mult(f),"geo_shield_mult":geo_shield_mult(f),
  "electro_chain_bonus":electro_chain_bonus(f),"attack_speed_mult":attack_speed_mult(f),"cd_mult":cd_mult(f),
  "dendro_bloom_mult":dendro_bloom_mult(f),"land_bonus":land_bonus(f),"hydro_react_mult":hydro_react_mult(f),
  "kill_heal_pct":kill_heal_pct(f),"elite_at_lv3":elite_at_lv3(f),"pyro_burst_mult":pyro_burst_mult(f),
  "siege_armor_break":siege_armor_break(f),"upkeep_mult":upkeep_mult(f),"recruit_ice_awaken":recruit_ice_awaken(f),
  "ice_react_mult":ice_react_mult(f),"heart_cost_mult":heart_cost_mult(f),"envoy_speed_mult":envoy_speed_mult(f),
  "true_damage_mult":true_damage_mult(f),"found_cost_mult":found_cost_mult(f),"vision_mult":vision_mult(f),
  "follow_bonus":follow_bonus(f),"ally_aid_cd_mult":ally_aid_cd_mult(f),"abyss_suppress_mult":abyss_suppress_mult(f),
  "fury_mult":fury_mult(f),"train_level_bonus":train_level_bonus(f),"repair_mult":repair_mult(f),
  "paper_threshold_mult":paper_threshold_mult(f),"awe_bonus":awe_bonus(f)
 }

func effect(f,key):
 return effects(f).get(str(key),0.0)

func stat(f,key):return effect(f,key)

func branch_level(f,b):
 var n=0
 for nd in nodes_for(f):
  if int(nd.branch)==b and has(f,nd.id):n+=1
 return n

func military_level(f):return branch_level(f,2)

# ---------------- AI 自动研发 ----------------

func ai_score(f,nd):
 var bi=clampi(int(nd.branch),0,4)
 var w=float(AI_WEIGHT[clampi(f,0,7)][bi])
 var era=int(s.get("era",0))
 if bi==2 and era>=3:w+=2.0
 if bi==0 and era>=2:w+=1.0
 if bi==4:w+=1.5
 var sc=w*10.0-float(nd.tier)*3.0-float(nd.cost)*0.02
 if eureka_done(f,str(nd.id)):sc+=1.5
 return sc

func ai_research(f):
 if f<0 or f>=7:return false
 var a=s.n[f]
 if str(a.get("research_id",""))!="":return false
 if int(a.get("arrears",0))>0:return false
 if float(a.r[1])<60.0:return false
 var reserve=30.0
 for c in g.homes(f):
  if int(c.get("policy",0))==5:
   reserve=120.0
   break
 var best=null
 var best_score=-INF
 for nd in nodes_for(f):
  if not available(f,nd.id):continue
  if float(a.r[0])<reserve+float(nd.cost):continue
  var sc=ai_score(f,nd)
  if sc>best_score:
   best_score=sc
   best=nd
 if best==null:return false
 return start(f,best.id)

# ---------------- 整合层新增修饰（训练初阶 / 城防自修 / 论文门槛 / 战意 / 神威）与界面辅助 ----------------

# 训练初阶等级：职业常备军制（mil_4）新兵自 Lv.2 起训，老兵教导团（mil_5）起训 Lv.3。
func train_level_bonus(f):return (1 if has(f,"mil_4") else 0)+(1 if has(f,"mil_5") else 0)

# 城防每日自修倍率：地脉速凝城墙（ind_4）+25%、天工奇观总纲（ind_7）+25%、归终机城防炮台（u_liyue_2）+25%。
func repair_mult(f):return (1.25 if has(f,"ind_4") else 1.0)*(1.25 if has(f,"ind_7") else 1.0)*(1.25 if _uniq(f,"u_liyue_2") else 1.0)

# 古龙论文门槛倍率：地脉共鸣（ele_2）−10%、世界树解构学（ele_5）−15%、虚空学者网络（u_sum_1）−15%（最低 50%）。
func paper_threshold_mult(f):return clampf((0.90 if has(f,"ele_2") else 1.0)*(0.85 if has(f,"ele_5") else 1.0)*(0.85 if _uniq(f,"u_sum_1") else 1.0),0.5,1.0)

# 战意获取倍率（与 burst_charge_mult 同义：元素战意超频 ele_4、燃素锻体仪式 u_nat_1）。
func fury_mult(f):return burst_charge_mult(f)

# 神明威压减伤加成（progression.awe_damage_mult 读取）：全军协同冲锋 / 天钉共振仪 / 龙曜黑曜武装。
func awe_bonus(f):return (0.08 if has(f,"mil_7") else 0.0)+(0.06 if has(f,"ele_7") else 0.0)+(0.06 if _uniq(f,"u_nat_3") else 0.0)

# 科技树界面辅助：每国可见 33 项（30 公共 + 3 本国专属）、已研计数、尤里卡状态 / 折后费用 / 提示文案。
func total(f):return nodes_for(f).size()
func count_all(f):return count(f)
func eureka_ready(f,id):return eureka_done(f,id)
func cost(f,id):return effective_cost(f,id)
func eureka_text(f,id):
 var nd=by_id.get(id,{})
 return str(nd.get("eureka_desc",""))
func national_node(f):
 var arr=by_nation.get(clampi(int(f),0,7),[])
 return arr[2] if arr.size()>=3 else (arr[0] if arr.size()>0 else {})
func pm_color(nd):
 var tag=str(nd.get("pm_tag",""))
 if tag.begins_with("生产方式"):return Color("b5752a")
 if tag.begins_with("制度"):return Color("2f6f8f")
 if tag.begins_with("兵种"):return Color("a34a3a")
 if tag.begins_with("战法"):return Color("6a4a9a")
 return Color("6e563d")
