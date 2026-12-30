extends RefCounted
# V7.1 边疆规则库：战争回应与难民接纳/选址的纯函数。只读输入，不访问引擎状态。

# ==============================================================================
# 任务 A：response(own, rival, context) —— 被攻击国是否反攻
# 修改阈值只需改下面常量；以下数值均为可调建议值。
# ==============================================================================

# 紧急回防阈值（优先于防抖和反攻判断，此时禁止抽兵）
const RESP_FOOD_URGENT_DAYS: float = 3.0          # 粮食可支撑天数 < 3 天：粮草不足
const RESP_FRONT_SEVERE_RATIO: float = 0.80       # 敌军前线战力 >= 己方现役总战力 80%：严重压境

# 抽兵与留守
const RESP_MAX_SEND_RATIO: float = 0.55           # 协议允许的抽调上限
const RESP_MIN_SEND_RATIO: float = 0.10           # 可抽调比例低于 10%：留守，不反攻
const RESP_FRONT_RESERVE_FACTOR: float = 1.15     # 为前线敌军预留其 1.15 倍的守备战力
const RESP_OTHER_WAR_RESERVE_RATIO: float = 0.12  # 每多一条其他战线，额外预留总战力的 12%
const RESP_OTHER_WAR_RESERVE_CAP: float = 3.0     # 额外预留最多计 3 条其他战线
const RESP_OTHER_WARS_CAP: float = 4.0            # 其他战线数的计算上限

# 反攻进入/退出分数门槛：进入高于退出，形成迟滞区间。
# 分数 = 可合法抽调的有效战力 / 敌方现役总战力 × 补给系数（结果封顶 RESP_FORCE_RATIO_CAP）。
const RESP_COUNTER_ENTER_SCORE: float = 1.10      # 进入反攻：可抽调有效战力 >= 敌方总战力 × 1.10
const RESP_COUNTER_HOLD_SCORE: float = 0.90       # 维持反攻：可抽调有效战力 >= 敌方总战力 × 0.90（低于进入门槛）
const RESP_COUNTER_ENTER_MIN_DAYS: float = 0.5    # defend -> counter 的最小间隔（天）；wait 首次应战不受限

# 补给与战力修正：以 ready_power 为主，其余因素只做有限修正
const RESP_SUPPLY_FULL_DAYS: float = 7.0          # 粮食 >= 7 天时补给系数为 1.0
const RESP_SUPPLY_MIN_SCORE_FACTOR: float = 0.70  # 粮食刚到 3 天时，反攻评分最低乘 0.70
const RESP_SUPPLY_MIN_DISPATCH_FACTOR: float = 0.70 # 粮食刚到 3 天时，抽调比例最低乘 0.70
const RESP_TECH_EDGE_PER_LEVEL: float = 0.05      # 科技每领先 1 级，己方有效战力 +5%
const RESP_TECH_EDGE_MAX: float = 0.10            # 科技修正上限 ±10%
const RESP_GOLD_EDGE_MAX: float = 0.04            # 金钱优势修正上限 ±4%
const RESP_DEPTH_EDGE_MAX: float = 0.05           # 人口与城市纵深修正上限 ±5%
const RESP_DEPTH_CITY_WEIGHT: float = 20.0        # 每座城市折算 20 点人口纵深
const RESP_EFFECTIVE_MIN_FACTOR: float = 0.80     # 有效战力综合修正下限
const RESP_EFFECTIVE_MAX_FACTOR: float = 1.20     # 有效战力综合修正上限
const RESP_FORCE_RATIO_CAP: float = 8.0           # 战力比封顶，防止极端比例
const RESP_EPS: float = 0.000001

const RESP_SIDE_NUM_KEYS: Array = [
	"cities", "population", "gold", "food_days", "tech",
	"ready_power", "home_power", "other_wars",
]
const RESP_CONTEXT_BOOL_KEYS: Array = ["first_hit", "at_war", "capital_danger", "has_target"]
const RESP_CONTEXT_NUM_KEYS: Array = ["front_power", "elapsed_days"]


# ==============================================================================
# 任务 B：难民的接纳判定及下一个目的地
# ==============================================================================

const FOOD_PER_PERSON_SECOND: float = 1.0 / 30.0      # 每人每秒消耗粮食
const SECONDS_PER_DAY: float = 30.0              # 每天 30 个模拟秒
const ACCEPT_FOOD_RESERVE_DAYS: float = 5.0      # 建议按 5 天口粮判断（可调）
const ACCEPT_EPS: float = 0.000001


static func response(own: Dictionary, rival: Dictionary, context: Dictionary) -> Dictionary:
	# 1. 保守校验：缺字段、类型不符、NaN/Inf 都不放开反击。
	var own_data: Dictionary = _read_side(own)
	var rival_data: Dictionary = _read_side(rival)
	var ctx: Dictionary = _read_context(context)
	if not bool(own_data.get("ok", false)) or not bool(rival_data.get("ok", false)) or not bool(ctx.get("ok", false)):
		return _reply_wait("数据不全暂不回应")

	var first_hit: bool = bool(ctx["first_hit"])
	var at_war: bool = bool(ctx["at_war"])
	var capital_danger: bool = bool(ctx["capital_danger"])
	var has_target: bool = bool(ctx["has_target"])
	var previous: String = str(ctx["previous"])
	var front_power: float = max(0.0, float(ctx["front_power"]))
	var elapsed_days: float = max(0.0, float(ctx["elapsed_days"]))

	var own_cities: float = float(own_data["cities"])
	var own_population: float = float(own_data["population"])
	var rival_cities: float = float(rival_data["cities"])
	var rival_population: float = float(rival_data["population"])

	# 2. 没有实际伤害、已经停战、任一方灭亡：一律 wait，且不抽兵。
	if not at_war:
		return _reply_wait("当前未处于战争")
	if not first_hit:
		return _reply_wait("尚未受到实际伤害")
	if own_cities <= 0.0 or own_population <= 0.0 or rival_cities <= 0.0 or rival_population <= 0.0:
		return _reply_wait("一方已灭亡")

	var own_power: float = max(0.0, float(own_data["ready_power"]))
	var rival_power: float = max(0.0, float(rival_data["ready_power"]))
	# home_power 是 ready_power 的子集：只用于计算必须留守的兵力，绝不与总战力相加。
	var home_guard: float = clamp(float(own_data["home_power"]), 0.0, own_power)
	var food_days: float = float(own_data["food_days"])
	var other_wars: float = clamp(float(own_data["other_wars"]), 0.0, RESP_OTHER_WARS_CAP)

	# 3. 紧急回防：不受防抖和迟滞限制，不抽兵。
	if capital_danger:
		return _reply_defend("保卫首都")
	if food_days < RESP_FOOD_URGENT_DAYS - RESP_EPS:
		return _reply_defend("粮草不足回防")
	if own_power <= 0.0:
		return _reply_defend("兵力空虚坚守")
	if not has_target:
		return _reply_defend("无反攻目标固守")
	if front_power >= own_power * RESP_FRONT_SEVERE_RATIO - RESP_EPS:
		return _reply_defend("敌军压境回防")

	# 4. 评分准备：以 ready_power 为主，叠加补给、科技、金钱与人口/城市纵深的有限修正；
	# 多线与前线压力通过下一步的留守需求直接压低可抽调战力。
	var supply_span: float = RESP_SUPPLY_FULL_DAYS - RESP_FOOD_URGENT_DAYS
	var supply_progress: float = 1.0
	if supply_span > 0.0:
		supply_progress = clamp((food_days - RESP_FOOD_URGENT_DAYS) / supply_span, 0.0, 1.0)
	var supply_score_factor: float = RESP_SUPPLY_MIN_SCORE_FACTOR + (1.0 - RESP_SUPPLY_MIN_SCORE_FACTOR) * supply_progress
	var supply_dispatch_factor: float = RESP_SUPPLY_MIN_DISPATCH_FACTOR + (1.0 - RESP_SUPPLY_MIN_DISPATCH_FACTOR) * supply_progress

	var tech_own: float = clamp(float(own_data["tech"]), 0.0, 3.0)
	var tech_rival: float = clamp(float(rival_data["tech"]), 0.0, 3.0)
	var tech_edge: float = clamp((tech_own - tech_rival) * RESP_TECH_EDGE_PER_LEVEL, -RESP_TECH_EDGE_MAX, RESP_TECH_EDGE_MAX)

	var own_gold: float = max(0.0, float(own_data["gold"]))
	var rival_gold: float = max(0.0, float(rival_data["gold"]))
	var gold_sum: float = own_gold + rival_gold
	var gold_balance: float = 0.0
	if gold_sum > RESP_EPS:
		gold_balance = clamp((own_gold - rival_gold) / gold_sum, -1.0, 1.0)
	var gold_edge: float = gold_balance * RESP_GOLD_EDGE_MAX

	var own_depth: float = max(0.0, own_population) + max(0.0, own_cities) * RESP_DEPTH_CITY_WEIGHT
	var rival_depth: float = max(0.0, rival_population) + max(0.0, rival_cities) * RESP_DEPTH_CITY_WEIGHT
	var depth_sum: float = own_depth + rival_depth
	var depth_balance: float = 0.0
	if depth_sum > RESP_EPS:
		depth_balance = clamp((own_depth - rival_depth) / depth_sum, -1.0, 1.0)
	var depth_edge: float = depth_balance * RESP_DEPTH_EDGE_MAX

	var effective_factor: float = clamp(1.0 + tech_edge + gold_edge + depth_edge, RESP_EFFECTIVE_MIN_FACTOR, RESP_EFFECTIVE_MAX_FACTOR)
	var own_effective: float = own_power * effective_factor

	# 5. 留守需求 → 可抽调上限：先保证首都、受威胁城市与其他战线，再谈反攻。
	var front_reserve: float = front_power * RESP_FRONT_RESERVE_FACTOR
	var other_reserve: float = own_power * RESP_OTHER_WAR_RESERVE_RATIO * min(other_wars, RESP_OTHER_WAR_RESERVE_CAP)
	var home_need: float = max(home_guard, front_reserve) + other_reserve
	if home_need > own_power:
		home_need = own_power
	var base_send_ratio: float = 1.0 - home_need / own_power
	if base_send_ratio < 0.0:
		base_send_ratio = 0.0
	if base_send_ratio > RESP_MAX_SEND_RATIO:
		base_send_ratio = RESP_MAX_SEND_RATIO
	var send_ratio: float = base_send_ratio * supply_dispatch_factor
	if send_ratio < 0.0:
		send_ratio = 0.0
	if send_ratio > RESP_MAX_SEND_RATIO:
		send_ratio = RESP_MAX_SEND_RATIO

	# 反攻评分 = 留守后仍可合法抽调的最大有效战力 / 敌方现役总战力 × 补给系数。
	# 敌方现役战力为 0 时直接取封顶值，避免除零；其他比例同样封顶。
	var counter_score: float = RESP_FORCE_RATIO_CAP
	if rival_power > RESP_EPS:
		counter_score = min((own_effective * base_send_ratio) / rival_power, RESP_FORCE_RATIO_CAP)
	counter_score = counter_score * supply_score_factor

	var counter_safe: bool = send_ratio + RESP_EPS >= RESP_MIN_SEND_RATIO
	var can_enter: bool = counter_safe and counter_score + RESP_EPS >= RESP_COUNTER_ENTER_SCORE
	var can_hold: bool = counter_safe and counter_score + RESP_EPS >= RESP_COUNTER_HOLD_SCORE

	# 6. 姿态迟滞与防抖：撤回/回防立即生效；从守势重新转反攻需满足最小间隔。
	if previous == "counter":
		if can_hold:
			return _reply_counter(send_ratio, "保持反攻态势")
		if not counter_safe:
			return _reply_defend("留守兵力不足")
		return _reply_defend("反攻不利回防")

	if previous == "defend":
		if not counter_safe:
			return _reply_defend("留守兵力不足")
		if elapsed_days + RESP_EPS < RESP_COUNTER_ENTER_MIN_DAYS:
			return _reply_defend("保持守势待机")

	if can_enter:
		return _reply_counter(send_ratio, "战力占优反攻")
	if not counter_safe:
		return _reply_defend("留守兵力不足")
	return _reply_defend("胜算不足固守")


# ------------------------------ 任务 A 私有辅助 ------------------------------

static func _reply_wait(reason: String) -> Dictionary:
	return {"mode": "wait", "send_ratio": 0.0, "reason": reason}


static func _reply_defend(reason: String) -> Dictionary:
	return {"mode": "defend", "send_ratio": 0.0, "reason": reason}


static func _reply_counter(ratio: float, reason: String) -> Dictionary:
	if ratio < 0.0:
		ratio = 0.0
	if ratio > RESP_MAX_SEND_RATIO:
		ratio = RESP_MAX_SEND_RATIO
	return {"mode": "counter", "send_ratio": ratio, "reason": reason}


static func _finite_float(value: Variant) -> Variant:
	# 只接受有限的 int / float（排除 bool、字符串、null、NaN、Inf），合法时统一返回 float。
	var value_type: int = typeof(value)
	if value_type == TYPE_INT:
		return float(value)
	if value_type == TYPE_FLOAT:
		var number: float = float(value)
		if is_nan(number) or is_inf(number):
			return null
		return number
	return null


static func _read_side(side: Dictionary) -> Dictionary:
	# 只读读取 own / rival 的全部数值字段；任一缺失或非法即保守判定为数据不全。
	var output: Dictionary = {}
	for key_value in RESP_SIDE_NUM_KEYS:
		var key: String = str(key_value)
		var parsed: Variant = _finite_float(side.get(key, null))
		if parsed == null:
			return {"ok": false}
		output[key] = float(parsed)
	output["ok"] = true
	return output


static func _read_context(context: Dictionary) -> Dictionary:
	# 只读读取 context：布尔、数值与 previous 缺一不可；previous 只接受三种合法姿态。
	var output: Dictionary = {}
	for key_value in RESP_CONTEXT_BOOL_KEYS:
		var bool_key: String = str(key_value)
		var flag: Variant = context.get(bool_key, null)
		if typeof(flag) != TYPE_BOOL:
			return {"ok": false}
		output[bool_key] = bool(flag)
	for key_value in RESP_CONTEXT_NUM_KEYS:
		var num_key: String = str(key_value)
		var parsed: Variant = _finite_float(context.get(num_key, null))
		if parsed == null:
			return {"ok": false}
		output[num_key] = float(parsed)
	var previous_value: Variant = context.get("previous", null)
	if not (previous_value is String):
		return {"ok": false}
	var previous: String = str(previous_value)
	if previous != "wait" and previous != "defend" and previous != "counter":
		return {"ok": false}
	output["previous"] = previous
	output["ok"] = true
	return output


# ------------------------------ 任务 B 私有辅助 ------------------------------

static func _parse_nonneg_int(value: Variant) -> int:
	# 读取非负整数（id、f）；兼容 JSON 读入后的整值浮点数，非法返回 -1。
	var value_type: int = typeof(value)
	if value_type == TYPE_INT:
		var int_value: int = int(value)
		if int_value < 0:
			return -1
		return int_value
	if value_type == TYPE_FLOAT:
		var number: float = float(value)
		if is_nan(number) or is_inf(number):
			return -1
		if number != floor(number):
			return -1
		if number < 0.0 or number > 9007199254740992.0:
			return -1
		return int(number)
	return -1


static func can_accept(city: Dictionary, count: int = 1) -> bool:
	# 纯接纳判定：只看城市是否正常（alive 且 f 0..7）、住宅与 5 天口粮；不改动任何收容预留。
	if count <= 0:
		return false

	var alive_value: Variant = city.get("alive", null)
	if typeof(alive_value) != TYPE_BOOL or not bool(alive_value):
		return false
	var faction_id: int = _parse_nonneg_int(city.get("f", null))
	if faction_id < 0 or faction_id > 7:
		return false

	var pop_value: Variant = _finite_float(city.get("pop", null))
	var cap_value: Variant = _finite_float(city.get("cap", null))
	var food_value: Variant = _finite_float(city.get("food", null))
	var reserved_value: Variant = _finite_float(city.get("reserved", null))
	if pop_value == null or cap_value == null or food_value == null or reserved_value == null:
		return false
	var pop_count: float = float(pop_value)
	var cap_count: float = float(cap_value)
	var food_amount: float = float(food_value)
	var reserved_count: float = float(reserved_value)
	if pop_count < 0.0 or cap_count < 0.0 or reserved_count < 0.0:
		return false

	# 住宅：按 pop + reserved + count 核算，等于上限视为足够。
	var heads: float = pop_count + reserved_count + float(count)
	if heads > cap_count + ACCEPT_EPS:
		return false

	# 食物：每人每秒 1/30 粮 × 每天 30 秒 × 5 天，等于门槛视为足够。
	var required_food: float = heads * FOOD_PER_PERSON_SECOND * SECONDS_PER_DAY * ACCEPT_FOOD_RESERVE_DAYS
	if food_amount + ACCEPT_EPS < required_food:
		return false
	return true


static func next_city(origin_id: int, candidates: Array, rejected: Array, count: int = 1) -> int:
	# 不改动 candidates / rejected；返回最佳可达且可接纳的城市 id，找不到返回 -1。
	if count <= 0:
		return -1

	var rejected_ids: Dictionary = {}
	for i in range(rejected.size()):
		var rejected_id: int = _parse_nonneg_int(rejected[i])
		if rejected_id >= 0:
			rejected_ids[rejected_id] = true

	var found: bool = false
	var best_id: int = -1
	var best_safe: bool = false
	var best_distance: float = 0.0

	for i in range(candidates.size()):
		var candidate_value: Variant = candidates[i]
		if not (candidate_value is Dictionary):
			continue
		var city: Dictionary = candidate_value

		var city_id: int = _parse_nonneg_int(city.get("id", null))
		if city_id < 0:
			continue
		if city_id == origin_id:
			continue
		if rejected_ids.has(city_id):
			continue

		var reachable_value: Variant = city.get("reachable", null)
		if typeof(reachable_value) != TYPE_BOOL or not bool(reachable_value):
			continue
		var distance_value: Variant = _finite_float(city.get("distance", null))
		if distance_value == null:
			continue
		var city_distance: float = float(distance_value)
		if city_distance < 0.0:
			continue

		if not can_accept(city, count):
			continue

		# 安全优先：只有明确 danger == false 才算安全；缺失或异常按不安全处理，仅作兜底。
		var danger_value: Variant = city.get("danger", null)
		var is_safe: bool = typeof(danger_value) == TYPE_BOOL and not bool(danger_value)

		var better: bool = false
		if not found:
			better = true
		elif is_safe != best_safe:
			better = is_safe
		elif city_distance < best_distance:
			better = true
		elif city_distance == best_distance and city_id < best_id:
			better = true

		if better:
			found = true
			best_id = city_id
			best_safe = is_safe
			best_distance = city_distance

	if not found:
		return -1
	return best_id