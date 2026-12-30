extends RefCounted
# V06 人才名册与城市总督决策：只读静态规则，不扣费、不改城市、不改输入、不依赖随机数。

# ==============================================================================
# 接口一：roster(f) —— 本国 8 位人才的静态资料
# ==============================================================================

# 共用特性表：顺序固定对应 slot 0..7，trait_id / trait_name / effect 与任务单逐字一致。
const TRAIT_TABLE: Array = [
	["martial", "尚武", "本城训练完成的新兵永久攻击力 +10"],
	["harvest", "务农", "本城农业产粮 +20%"],
	["craft", "营造", "本城建筑施工速度 +15%"],
	["trade", "善贾", "本城税收收入 +15%"],
	["scholar", "博学", "本城科研贡献 +20%"],
	["defense", "固守", "本城城防攻击伤害 +20%"],
	["care", "仁政", "本城每日满意度 +2"],
	["industry", "工匠", "本城木材和矿石产量 +15%"],
]

# 每国 8 行：[姓名, 称号, 小传]，行号即 slot（同时决定头像、性别与特性）。
# 顺序：0 蒙德、1 璃月、2 稻妻、3 须弥、4 枫丹、5 纳塔、6 至冬、7 星旅盟。
const ROSTER_ROWS: Array = [
	# 0 蒙德：风与葡萄园的西欧自由城邦
	[
		["薇蕾娜·哈特", "枪术教官", "十九岁夺下城际比武桂冠，如今在兵营教新兵持枪，口令凌厉却藏着耐心。"],
		["奥托·施陶布", "麦田农师", "年近五十仍天不亮就下地，靠看云识霜保住全村三年的麦收。"],
		["汉娜·齐格勒", "风车建筑师", "出身木匠世家，城里半数风车的叶片都经她手校过平衡，最恨返工。"],
		["卡尔·布伦纳", "商队行首", "留着精修短须的老商人，年轻时押两车果酒跑遍商路，记账从不用算盘。"],
		["阿黛拉·温特", "典籍修复师", "在教堂地下书库修了二十年古籍，能背出大半部蒙德编年史，却常认错路。"],
		["布克哈德·瓦赫", "城门守卫长", "守了二十二年城门，只在女儿出生那晚离岗半个时辰，至今被同僚打趣。"],
		["玛尔塔·贝恩", "修女医官", "在教会医馆照看穷苦病人，把自家面包房改成济贫厨房，每天留出第一炉热汤。"],
		["库尔特·施密特", "冶炼工匠", "改良了矿石焙烧炉，让每车矿多炼出不少铁料，却总嫌自己手慢。"],
	],
	# 1 璃月：临海山城与商港
	[
		["沈青霜", "镖局总镖头", "十七岁替父押镖，单凭一杆白蜡枪赶走盘踞官道的山匪，从此名震行会。"],
		["田守禾", "梯田老农", "在岭南梯田耕作四十载，捏一把土就知道稻苗缺什么肥，是村里公认的把式。"],
		["苏映棠", "木作大匠", "出身鲁班行，能不用一根铁钉搭起三层飞檐茶楼，算木料极准，从不浪费。"],
		["陆万川", "港埠行商", "从码头脚夫做到商行东家，认定薄利快销比囤货居奇更长久，账目从不含糊。"],
		["顾清和", "历算博士", "主持修订历法，夜里常独自登上观星台记录星位，直到晨钟响过才肯下楼。"],
		["秦镇岳", "关隘校尉", "戍守北关十余年，创出滚木配火油的守城法，身有旧伤仍每日亲自巡墙。"],
		["柳慈安", "药堂女医", "城东药堂的坐堂女医，给穷苦人家诊病只收药本，遇到弃婴便抱回亲手抚养。"],
		["鲁铁山", "冶矿厂技师", "在翠屏山冶矿厂钻研选矿二十年，能凭矿石落地的声响分辨品位，带出徒弟三十人。"],
	],
	# 2 稻妻：雷雨频繁的东方列岛
	[
		["桐生紫苑", "剑道师范", "二十岁接手町道场，收徒不问门第，要弟子每日先扫清落叶再握刀，自己从不间断。"],
		["石田守", "水稻把式", "半生守着山间梯田，培育出耐寒早熟的稻种，凶年也没让村里断过粮。"],
		["白石千鹤", "神社大工", "女承父业修缮鸟居与木拱桥，榫卯严丝合缝，从不用一枚铁钉，工期还算得极准。"],
		["鸣海屋清兵卫", "港町商主", "从鱼市学徒做到商行东家，手下三条海运商线，谈价时总带着笑，却从不吃亏。"],
		["绫濑静流", "天文译师", "通晓舶来算学与天文，闭门译书十二年，书稿堆满书库，常忘了自己吃过饭没有。"],
		["黑川宗严", "城防武士", "中年转任城番，把箭垛射界重新丈量一遍，任何偏门都逃不过他的夜巡。"],
		["小野寺铃", "施药女医", "背着药箱走遍渔村，接生过上百个孩子，渔民都叫她阿铃先生，她总笑着摆手。"],
		["锻冶屋重藏", "矿山铁匠", "在火山脚下的矿镇打了三十年铁，改良的踏鞴风箱让出铁量大增，收徒只考耐力。"],
	],
	# 3 须弥：雨林与沙漠交界的学城
	[
		["沙赫拉·巴尔", "佣兵教头", "曾带十二人的护卫队穿越流沙七次，没丢过一箱货，也从未丢下受伤的同伴。"],
		["拉希德·纳赛尔", "绿洲农师", "在河谷试种耐旱椰枣与小麦，教会十二个村子用坎儿井分水，旱年也不慌。"],
		["娜迪亚·萨利姆", "穹顶匠师", "善用红土与棕榈木搭建穹顶凉屋，她设计的住宅冬暖夏凉，还能扛住沙暴。"],
		["法里德·哈桑", "香料行商", "赶着驼队往返雨林与沙海，靠鼻子就能辨出豆蔻的产地和年份，从没被人骗过秤。"],
		["阿米拉·扎伊德", "星象学者", "通晓古文字与星象，在抄本楼整理出失传三百年的灌溉图谱，却常把墨水蹭上袖口。"],
		["贾马尔·阿卜杜", "边塞戍官", "驻守沙漠边堡十五年，擅长以少守多，用沙袋与火墙拖垮过三倍来犯之敌。"],
		["扎赫拉·曼苏尔", "巡乡医者", "每到雨季就背着药囊走访雨林村落，为孩童接种疫苗，分文不取，还倒贴草鞋。"],
		["卡里姆·哈达德", "熔炉匠师", "在沙漠矿镇改良矿石焙烧炉与风箱，让铜锭成色更足，还带出四十多个学徒。"],
	],
	# 4 枫丹：河湖间的机械与艺术之都
	[
		["玛戈·多兰", "决斗教官", "曾是歌剧院护卫队的击剑冠军，如今训练城卫新兵，要求严苛，课后却爱请客喝汽水。"],
		["吕西安·莫罗", "庄园农艺师", "把葡萄园改成轮作菜圃，又用沼气池的肥料养地，让贫瘠坡地年年丰收。"],
		["奥黛特·勒鲁", "机械结构师", "出身钟表匠家庭，参与修建三座水闸，总能把工期压到最短，图纸画得像首饰。"],
		["安托万·贝尔", "出口经纪人", "周旋于各国商会之间，能把滞销的机械零件卖出双倍价钱，却总记不住人名。"],
		["让娜·拉封", "能源学者", "痴迷地热发电研究，笔记本里记满三百次失败实验的数据，坚信下一次会成功。"],
		["加斯帕尔·维尼", "炮台指挥官", "守了半辈子海岸炮台，闭着眼也能听出哪门炮装药不足，退敌从不靠运气。"],
		["克莱尔·方丹", "诊所护士长", "在医院急诊室值了十五年夜班，记得每个贫困病人的复诊日子，常悄悄垫付药费。"],
		["艾蒂安·马雷", "矿井工程师", "改进了矿井排水蒸汽机，使深井矿石日产量提高不少，自己却落下一身风湿。"],
	],
	# 5 纳塔：火山脚下的部族联盟
	[
		["阿玛雅·科亚", "长矛武士", "在火山集会上连赢九场摔跤，把奖金全换成部族的盾牌和长矛，自己只留一枚石珠。"],
		["图帕克·因卡", "梯田农人", "在火山灰坡地上种玉米和木薯，懂得用草木灰保墒，旱季也能让全家有收成。"],
		["妮娅·帕查", "吊桥匠人", "带着妇女们用藤蔓与硬木架起三座峡谷吊桥，赶在雨季前让山两边通了路。"],
		["塔里克·奥罗", "集市掮客", "十五岁就帮商队讨价还价，能把黑曜石和可可豆卖出最公道的价钱，买卖双方都服他。"],
		["萨米拉·伊察", "壁画考据师", "常年带着拓片工具出入洞穴，破译了古部族壁画里的历法与祭歌，手上全是石粉。"],
		["马卡拉·图马", "寨墙守卫长", "守在雨林与火山之间的木寨，熟悉每条兽径，夜里听虫鸣便知有无敌人靠近。"],
		["阿米娜·萨瓦", "济世女医", "行医三十载，常熬草药汤分送邻里，谁家孩子发热，她总第一个提灯赶到，从不收费。"],
		["伊纳鲁·卡约", "黑曜石匠", "善用火山玻璃打造工具，又改良了伐木斧的刃口，让冶矿厂和工坊都省力许多。"],
	],
	# 6 至冬：冰雪北境的工业城邦
	[
		["斯维塔·莫罗兹", "雪地步兵教官", "在冰原上带出过六支新兵连，要求士兵先学会在暴雪里辨认方向，再学开枪。"],
		["米哈伊尔·罗曼", "黑土农庄主", "守着冻土上少有的黑土田，试种耐寒黑麦，让村里连续五年没挨饿，还常接济邻庄。"],
		["柳达·斯米尔", "暖炉建筑师", "设计的砖砌暖炉既省柴又耐烧，北境一半驿站都照她的图样施工，她只收料钱。"],
		["伊万·索科洛夫", "皮货商行东家", "靠一张狐狸皮起家，如今商队来往三国，从不拖欠伙计工钱，也不卖掺假的货。"],
		["塔尼娅·别洛娃", "极地研究员", "在永冻港观测冰层二十年，写下的气象日志被各国船长当作航路参考，字迹极工整。"],
		["德米特里·沃林", "要塞守备官", "把一座破旧边堡修成铁桶，敌军三次围城都因断粮退去，他的粮仓却始终堆得满满。"],
		["娜斯佳·古谢娃", "养老院主管", "把退役老兵和孤寡老人接进同一座院落，冬天亲手缝补棉衣，屋里总烧得暖烘烘。"],
		["叶戈尔·扎林", "林矿机械师", "造出靠水力驱动的锯木机，又改进了矿井通风设备，常年吃住在工棚，手艺极好。"],
	],
	# 7 星旅盟：来自七方的远行者共同建立的新城
	[
		["艾瑟尔", "开拓卫队长", "随第一批移民登陆时赤手空拳，如今带出一支护卫队，专护送开拓村落，从不失约。"],
		["林远舟", "垦荒农师", "把盐碱滩改成水田，教移民用海藻堆肥，第一年就收了满仓稻谷，人人来讨种子。"],
		["米拉", "营地建筑师", "擅长用预制木构件在半日内搭起防风屋，图纸简单到人人学得会，移民都喊她米师傅。"],
		["塔斯克", "补给商人", "跟着移民车队跑了八年，哪条路有水源、哪座镇缺什么货，他全记在心里，从没走错。"],
		["千夏", "观测台学者", "负责测绘新大陆的海岸线与季风，手绘的星图被各开拓队争相抄录，她却分文不收。"],
		["阿斯特", "哨塔守长", "在边境石塔上守了六年，发明用镜片反光传讯，替后方争到无数准备时间，人称鹰眼。"],
		["诺薇", "移民医师", "在营地帐篷里接生过三十多个婴儿，谁家缺药她都会悄悄记在本子上，翻山送来。"],
		["赵百修", "工坊总管", "木匠出身，却修得好矿炉与水车，七个开拓营地的工坊都请他带过徒，人称百修。"],
	],
]

# 方案 A（免费同人版）：全部势力统一使用 ROSTER_ROWS 的原创人物名、头衔与传记，避免角色名与文案错配。

static func roster(f: int) -> Array:
	if f < 0 or f >= ROSTER_ROWS.size():
		return []
	var rows_value: Variant = ROSTER_ROWS[f]
	if not (rows_value is Array):
		return []
	var rows: Array = rows_value
	var result: Array = []
	var slot_count: int = 8
	if rows.size() < slot_count:
		slot_count = rows.size()
	for slot in range(slot_count):
		var row_value: Variant = rows[slot]
		if not (row_value is Array):
			continue
		var row: Array = row_value
		if row.size() < 3:
			continue
		var mark_value: Variant = TRAIT_TABLE[slot]
		var mark: Array = mark_value
		# 每人都组装全新的字典与数组，调用方随意修改都不会污染常量表。
		var person: Dictionary = {
			"id": f * 8 + slot,
			"f": f,
			"portrait": slot,
			"name": str(row[0]),
			"title": str(row[1]),
			"bio": str(row[2]),
			"trait_id": str(mark[0]),
			"trait_name": str(mark[1]),
			"effect": str(mark[2]),
		}
		result.append(person)
	return result


# ==============================================================================
# 接口二：decide(city, options, trait_id) —— 单城总督的一次经营建议
# ==============================================================================

# 全国库存必须保留的底线，顺序 [金钱, 粮食, 木材, 矿石]。
const RESERVE_FLOOR: Array = [30.0, 40.0, 12.0, 8.0]
const EPS: float = 0.000001

# 训练与驻军阈值（可调）。
const TRAIN_MIN_POP: float = 24.0          # 训练前可用人口
const TRAIN_MIN_MOOD: float = 45.0         # 最低满意度
const TRAIN_KEEP_FOOD: float = 60.0        # 下单后国库粮食底线
const GARRISON_LIMIT_PEACE: float = 3.0    # 和平常备驻军上限
const GARRISON_LIMIT_DANGER: float = 5.0   # 遇敌驻军上限

# 住宅与城防的适度上限（可调，避免盲目反复升级）。
const HOUSE_PRIORITY_MARGIN: float = 4.0   # 和平且人口只差 4 人或更少满员：优先住宅
const DANGER_WALL_CAP: float = 3.0         # 遇敌时城墙最多考虑到的数量/等级
const BUILD_KINDS: Array = [0, 1, 2, 3, 4, 5, 7]
const TRAIN_KINDS: Array = [10, 11]

# 完成粮食、城防、住宅、基本生产、常备驻军之后才考虑的特性偏好。
# 每项为 [kind, 允许达到的数量/等级上限]，按顺序尝试；有上限所以不会无限连升。
const TRAIT_PREFERENCES: Dictionary = {
	"martial": [[5, 2.0], [4, 2.0]],
	"harvest": [[0, 3.0]],
	"craft": [[4, 2.0], [5, 1.0]],
	"trade": [[1, 3.0]],
	"scholar": [[7, 3.0]],
	"defense": [[4, 3.0], [5, 1.0]],
	"care": [[3, 2.0]],
	"industry": [[1, 3.0], [2, 3.0]],
}

# 营造、仁政在住宅偏紧（差 8 人或更少满员）时愿意提前补住宅。
const TRAIT_HOUSE_MARGIN: Dictionary = {
	"craft": 8.0,
	"care": 8.0,
}


static func decide(city: Dictionary, options: Array, trait_id: String) -> Dictionary:
	# 1. 只读校验城市数据；缺字段、非数值、NaN/Inf、负数都安全返回等待，不抛错。
	var info: Dictionary = _parse_city(city)
	if not bool(info.get("ok", false)):
		return _make_result(-1, str(info.get("reason", "数据不全，暂缓决策")))

	var build_counts: Array = info["build"]
	var pop: float = float(info["pop"])
	var cap: float = float(info["cap"])
	var mood: float = float(info["mood"])
	var food_delta: float = float(info["food_delta"])
	var garrison: float = float(info["garrison"])
	var stock: Array = info["stock"]
	var treasury: Array = info["treasury"]
	var danger: bool = bool(info["danger"])
	var build_busy: bool = bool(info["build_busy"])
	var train_busy: bool = bool(info["train_busy"])

	# 2. 收集合法工单候选；异常选项、非法编号、负数/非数值价格直接跳过。
	var candidates: Dictionary = _collect_candidates(options)
	if candidates.is_empty():
		return _make_result(-1, "保留储备")

	# 建造与训练是两个独立通道：build_busy 只封建造，train_busy 只封训练。
	# 预计算“合规候选”：本城库存与全国库存分别验算，绝不相加。
	var build_ok: Dictionary = {}
	if not build_busy:
		for kind_value in BUILD_KINDS:
			var build_kind: int = int(kind_value)
			if not candidates.has(build_kind):
				continue
			var build_price: Array = candidates[build_kind]
			if _affordable(stock, treasury, build_price):
				build_ok[build_kind] = true

	var train_ok: Dictionary = {}
	if not train_busy:
		var barracks_ready: bool = float(build_counts[5]) > 0.0
		for kind_value in TRAIN_KINDS:
			var train_kind: int = int(kind_value)
			if not candidates.has(train_kind):
				continue
			var train_price: Array = candidates[train_kind]
			if _training_ok(barracks_ready, pop, mood, food_delta, garrison, danger, stock, treasury, train_price):
				train_ok[train_kind] = true

	# 3. 粮食优先：缺农场或粮食净产为负，只补农场；没有合规农场则等待。
	if float(build_counts[0]) <= 0.0 or food_delta < 0.0:
		if build_ok.has(0):
			return _make_result(0, "粮食不足先补农场")
		return _make_result(-1, "缺粮且无合规农场")

	# 4. 遇敌：先补驻军（上限 5 队）；缺兵营先建兵营；再看城墙、哨塔（有上限）。
	if danger:
		if garrison < GARRISON_LIMIT_DANGER:
			if float(build_counts[5]) > 0.0:
				var danger_train: int = _first_ready(train_ok, TRAIN_KINDS)
				if danger_train >= 0:
					return _make_result(danger_train, "遇敌优先补充驻军")
			elif build_ok.has(5):
				return _make_result(5, "缺兵营先建兵营")
		if float(build_counts[4]) < DANGER_WALL_CAP and build_ok.has(4):
			return _make_result(4, "加固城墙以御敌")

	# 5. 和平且人口只差 4 人或更少满员：优先住宅。
	if not danger and (cap - pop) <= HOUSE_PRIORITY_MARGIN:
		if build_ok.has(3):
			return _make_result(3, "住宅将满先建住宅")

	# 6. 基本生产：最低各补一处伐木场、冶矿厂（农场由第 3 步单独保障）。
	if float(build_counts[1]) <= 0.0 and build_ok.has(1):
		return _make_result(1, "补建伐木场")
	if float(build_counts[2]) <= 0.0 and build_ok.has(2):
		return _make_result(2, "补建冶矿厂")

	# 7. 和平常备驻军补到 3 队：有兵营就训练，没兵营先补兵营。
	if not danger and garrison < GARRISON_LIMIT_PEACE:
		if float(build_counts[5]) > 0.0:
			var peace_train: int = _first_ready(train_ok, TRAIN_KINDS)
			if peace_train >= 0:
				return _make_result(peace_train, "补充常备驻军")
		elif build_ok.has(5):
			return _make_result(5, "补建兵营以驻防")

	# 8. 特性偏好：仅在以上要务都满足（或确实不可行）后考虑，全部带数量上限。
	if TRAIT_HOUSE_MARGIN.has(trait_id):
		var trait_margin: float = float(TRAIT_HOUSE_MARGIN[trait_id])
		if (cap - pop) <= trait_margin and build_ok.has(3):
			return _make_result(3, "住宅偏紧按特性补住宅")

	var pref_value: Variant = TRAIT_PREFERENCES.get(trait_id, [])
	if pref_value is Array:
		var pref_list: Array = pref_value
		for entry_value in pref_list:
			if not (entry_value is Array):
				continue
			var entry: Array = entry_value
			if entry.size() < 2:
				continue
			var pref_kind: int = int(entry[0])
			var pref_cap: float = float(entry[1])
			if not build_ok.has(pref_kind):
				continue
			var existing: float = 0.0
			if pref_kind >= 0 and pref_kind < build_counts.size():
				existing = float(build_counts[pref_kind])
			if existing < pref_cap:
				return _make_result(pref_kind, _preference_reason(pref_kind))

	# 9. 没有合适且合规的项目：主动储蓄，保留储备。
	return _make_result(-1, "保留储备")


# ------------------------------ 内部工具 ------------------------------

static func _make_result(kind_id: int, reason: String) -> Dictionary:
	return {"kind": kind_id, "reason": reason}


static func _finite_float(value: Variant) -> Variant:
	# 只接受 int / float（排除 bool、字符串、null、NaN、Inf）；合法时统一转为 float。
	var value_type: int = typeof(value)
	if value_type == TYPE_INT:
		return float(value)
	if value_type == TYPE_FLOAT:
		var number: float = float(value)
		if is_nan(number) or is_inf(number):
			return null
		return number
	return null


static func _read_resource_vector(raw: Variant) -> Array:
	# 读取 [金钱, 粮食, 木材, 矿石]：必须恰为 4 项有限非负数，否则视为异常数据。
	if not (raw is Array):
		return []
	var source: Array = raw
	if source.size() != 4:
		return []
	var output: Array = []
	for i in range(4):
		var parsed: Variant = _finite_float(source[i])
		if parsed == null:
			return []
		var number: float = float(parsed)
		if number < 0.0:
			return []
		output.append(number)
	return output


static func _parse_build(raw: Variant) -> Array:
	# 只解析 build[0..9]；长度不足、非数值、负数都按异常数据处理。
	if not (raw is Array):
		return []
	var source: Array = raw
	if source.size() < 10:
		return []
	var output: Array = []
	for i in range(10):
		var parsed: Variant = _finite_float(source[i])
		if parsed == null:
			return []
		var number: float = float(parsed)
		if number < 0.0:
			return []
		output.append(number)
	return output


static func _parse_kind(value: Variant) -> int:
	# 工单编号必须是整数；兼容 JSON 读入后形如 10.0 的整值浮点数。非法返回 -1。
	var value_type: int = typeof(value)
	if value_type == TYPE_INT:
		return int(value)
	if value_type == TYPE_FLOAT:
		var number: float = float(value)
		if is_nan(number) or is_inf(number):
			return -1
		if number != floor(number):
			return -1
		if number < 0.0 or number > 17.0:
			return -1
		return int(number)
	return -1


static func _collect_candidates(options: Array) -> Dictionary:
	# 返回 {kind: price_array}。跳过非字典、非法编号、旧兵种、异常价格；同 kind 取首个合法项。
	var candidates: Dictionary = {}
	for i in range(options.size()):
		var option_value: Variant = options[i]
		if not (option_value is Dictionary):
			continue
		var option: Dictionary = option_value
		var kind_id: int = _parse_kind(option.get("kind", null))
		if kind_id < 0 or kind_id > 17:
			continue
		if kind_id not in BUILD_KINDS and kind_id not in TRAIN_KINDS:
			# 只保留普通士兵和弓兵。
			continue
		if candidates.has(kind_id):
			continue
		var price: Array = _read_resource_vector(option.get("price", null))
		if price.is_empty():
			continue
		candidates[kind_id] = price
	return candidates


static func _parse_city(city: Dictionary) -> Dictionary:
	var faction := _parse_kind(city.get("f"))
	if faction < 0 or faction >= ROSTER_ROWS.size():
		return {"ok": false, "reason": "没有有效所属国"}
	# 只读解析城市字典，返回全新的内部数据包；绝不写入 city。
	var build_counts: Array = _parse_build(city.get("build", null))
	if build_counts.is_empty():
		return {"ok": false, "reason": "建筑数据异常"}

	var pop_value: Variant = _finite_float(city.get("pop", null))
	if pop_value == null:
		return {"ok": false, "reason": "城市数据不全"}
	var pop: float = float(pop_value)
	if pop < 0.0:
		return {"ok": false, "reason": "人口数据异常"}

	var cap_value: Variant = _finite_float(city.get("cap", null))
	if cap_value == null:
		return {"ok": false, "reason": "城市数据不全"}
	var cap: float = float(cap_value)
	if cap < 0.0:
		return {"ok": false, "reason": "住宅数据异常"}

	var mood_value: Variant = _finite_float(city.get("mood", null))
	if mood_value == null:
		return {"ok": false, "reason": "城市数据不全"}
	var mood: float = float(mood_value)
	if mood < 0.0 or mood > 100.0:
		return {"ok": false, "reason": "满意度数据异常"}

	var delta_value: Variant = _finite_float(city.get("food_delta", null))
	if delta_value == null:
		return {"ok": false, "reason": "城市数据不全"}
	var food_delta: float = float(delta_value)

	var garrison_value: Variant = _finite_float(city.get("garrison", null))
	if garrison_value == null:
		return {"ok": false, "reason": "城市数据不全"}
	var garrison: float = float(garrison_value)
	if garrison < 0.0:
		return {"ok": false, "reason": "驻军数据异常"}

	var stock: Array = _read_resource_vector(city.get("stock", null))
	if stock.is_empty():
		return {"ok": false, "reason": "本城库存异常"}
	var treasury: Array = _read_resource_vector(city.get("treasury", null))
	if treasury.is_empty():
		return {"ok": false, "reason": "全国库存异常"}

	var danger_value: Variant = city.get("danger", null)
	if typeof(danger_value) != TYPE_BOOL:
		return {"ok": false, "reason": "城市数据不全"}
	var build_busy_value: Variant = city.get("build_busy", null)
	if typeof(build_busy_value) != TYPE_BOOL:
		return {"ok": false, "reason": "城市数据不全"}
	var train_busy_value: Variant = city.get("train_busy", null)
	if typeof(train_busy_value) != TYPE_BOOL:
		return {"ok": false, "reason": "城市数据不全"}

	return {
		"ok": true,
		"reason": "",
		"build": build_counts,
		"pop": pop,
		"cap": cap,
		"mood": mood,
		"food_delta": food_delta,
		"garrison": garrison,
		"stock": stock,
		"treasury": treasury,
		"danger": bool(danger_value),
		"build_busy": bool(build_busy_value),
		"train_busy": bool(train_busy_value),
	}


static func _affordable(stock: Array, treasury: Array, price: Array) -> bool:
	# 下单后全国库存必须 >= 底线；等于底线允许；两者绝不相加。
	if stock.size() < 4 or treasury.size() < 4 or price.size() < 4:
		return false
	for i in range(4):
		var floor_value: float = float(RESERVE_FLOOR[i])
		var cost: float = float(price[i])
		if float(treasury[i]) - cost + EPS < floor_value:
			return false
	return true


static func _training_ok(barracks_ready: bool, pop: float, mood: float, food_delta: float, garrison: float, danger: bool, stock: Array, treasury: Array, price: Array) -> bool:
	# 驻防训练的硬约束：兵营>0、训练前人口>=24、满意度>=45、粮食净产>=0、
	# 平时驻军<3 或遇敌驻军<5、下单后国库粮食>=60，并且国库可负担。
	if not barracks_ready:
		return false
	if pop < TRAIN_MIN_POP:
		return false
	if mood < TRAIN_MIN_MOOD:
		return false
	if food_delta < 0.0:
		return false
	var limit: float = GARRISON_LIMIT_PEACE
	if danger:
		limit = GARRISON_LIMIT_DANGER
	if garrison >= limit:
		return false
	if float(treasury[1]) - float(price[1]) + EPS < TRAIN_KEEP_FOOD:
		return false
	return _affordable(stock, treasury, price)


static func _first_ready(ready_map: Dictionary, kind_order: Array) -> int:
	# 在合规训练候选中按较小 kind 优先（10,11），平分时取较小号。
	for kind_value in kind_order:
		var kind_id: int = int(kind_value)
		if ready_map.has(kind_id):
			return kind_id
	return -1


static func _preference_reason(kind_id: int) -> String:
	match kind_id:
		0:
			return "按务农偏好扩建农田"
		1:
			return "按工匠偏好增建伐木场"
		2:
			return "按工匠偏好增建冶矿厂"
		3:
			return "按特性偏好补建住宅"
		4:
			return "按偏好加固城防"
		5:
			return "按偏好扩建兵营"
		7:
			return "按博学偏好扩建研究所"
	return "按特性偏好建设"
