extends "res://national_focus.gd"
# focus_tree.gd —— 整合层适配器（继承 national_focus.gd 的 144 节点国策引擎）：
#   1) 主循环：simulation 调用 focus_tree.tick(dt) / focus_tree.housekeep()；
#   2) 统一修正读取：focus.mod("key", f)（key 在前）与引擎 mod(f, key, default) 双向兼容；
#   3) 旧整合接口别名：build_mult / production_mult / army_atk_mult / army_def_bonus / awe_bonus 等；
#   4) 界面辅助：tree(f) / node(f,id) / node_by_id(id) / state(f,id) / effect_text(effect) /
#      bonus_summary(f) / reward_text 等（供 screens_layer.gd 的 focus_tree_view 使用）。
# 所有状态都落在 s.n[f] 的 focus_done / focus_id / focus_clock 与 s.focus_flags 中，随存档保存。

const COLS=7
const ROWS=6
const PER_NATION=18
const ELE_COL=["69ebc6","ffc764","d4a0fb","b8ed69","72ccff","ff8963","b5e4ff","ffdc86"]
const WING_COL_RANGES=[[0,1],[2,4],[5,6]]
const WING_TINTS=["dff0e4","f6ecd6","f8e3dc"]
const NATION_PREFIX={"mond":0,"liy":1,"ina":2,"sum":3,"fon":4,"nat":5,"snez":6,"sta":7}
const REWARD_LABEL={gold="金币",food="粮食",wood="木材",ore="矿石",crystals="元素结晶",starlight="星辉",memories="坎瑞亚记忆碎片",mood="全国满意度",spawn_elite="精锐部队",abyss_delta="深渊侵蚀",all_affinity="列国好感",unlock_flag="解锁标记",dragon_return="归还古龙大权"}
# 持续修正键的中文名（按引擎 MOD_INFO 顺序展示；缺省回退到 MOD_INFO 自带说明）。
const EFFECT_LABEL={gold_mult="全国金币收入",food_mult="粮食产出",wood_mult="木材产出",ore_mult="矿石产出",prod_mult="生产力",build_speed="建造速度",research_mult="科研速度",trade_mult="商路收益",growth_mult="人口增长",mood_day="每日满意度",crystal_gain="元素结晶产出",diplo_mult="外交好感",affinity_day="每日列国关系",ally_atk="盟军攻击",ally_def="盟军防御",awaken_slow="天理苏醒减缓",abyss_resist="深渊侵蚀抑制",gnosis_power="神之心伤害",shield_break="破盾",threat_down="威胁削减",atk_mult="全军攻击",def_mult="全军防御",hp_mult="全军生命",train_speed="训练速度",siege_mult="攻城伤害",speed_mult="行军速度",elite_atk="精锐攻击",elite_def="精锐防御",elite_hp="精锐生命",elite_cap="精锐编制",elem_mult="元素伤害与反应",mastery_flat="元素精通",defense_flat="全军防御",god_power="神明强度",god_regen="主角与神明回复",hero_atk="主角攻击",boss_dmg="对天理与执政伤害"}
const FIXED_KEYS=["mood_day","affinity_day","mastery_flat","defense_flat","awaken_slow","abyss_resist","shield_break","threat_down","gnosis_power","crystal_gain","elite_cap"]

# ---------------- 统一修正入口：focus.mod("key", f) ----------------

func _raw_mod(f,key):
 if f<0 or f>=NATION_COUNT or g==null:return 0.0
 var total=0.0
 for id in done(f):
  var nd=by_nation[f].get(id)
  if nd==null:continue
  var eff=nd.get("effects",{})
  if eff.has(key):total+=float(eff[key])
 return total

# 跨模块统一入口：外部整合层使用 focus.mod("key", f)，引擎内部使用 mod(f, key)。
# 乘区键缺省 1.0，加区键缺省 0.0；build_cost / abyss / celestia / fury / cooldown / gnosis_price /
# paper_threshold / repair / train_level / follow 为整合层常用派生键。
func mod(a,b,default_val=null):
 var key=""
 var f=0
 if typeof(a)==TYPE_STRING or typeof(a)==TYPE_STRING_NAME:
  key=str(a)
  f=int(b)
 else:
  f=int(a)
  key=str(b)
 if default_val==null:
  if key in ["build_cost","abyss","celestia","repair","paper_threshold","cooldown","gnosis_price","fury"]:default_val=1.0
  else:default_val=0.0
 var dv=float(default_val)
 match key:
  "build_cost":
   return clampf(1.0-_raw_mod(f,"build_cost"),0.4,1.0)
  "abyss":
   # 深渊抑制：国策 abyss_resist 越高，侵蚀增速乘区越低。
   return clampf(1.0-_raw_mod(f,"abyss_resist"),0.35,1.0)
  "celestia":
   return 1.0+_raw_mod(f,"boss_dmg")
  "fury":
   return 1.0+clampf(_raw_mod(f,"fury"),0.0,0.5)
  "cooldown":
   return 1.0-clampf(_raw_mod(f,"cd"),0.0,0.35)
  "gnosis_price":
   return 1.0-clampf(_raw_mod(f,"gnosis_price"),0.0,0.5)
  "paper_threshold":
   return clampf(1.0-_raw_mod(f,"paper_threshold"),0.5,1.0)
  "repair":
   return 1.0+_raw_mod(f,"repair")
  "train_level":
   return _raw_mod(f,"train_level")
  "follow":
   return _raw_mod(f,"follow")
  "awe":
   return 1.5
 if f<0 or f>=NATION_COUNT or g==null:return dv
 var found=false
 var total=0.0
 for id in done(f):
  var nd=by_nation[f].get(id)
  if nd==null:continue
  var eff=nd.get("effects",{})
  if eff.has(key):
   total+=float(eff[key])
   found=true
 return total if found else dv

# ---------------- 主循环接口（simulation.tick / housekeep 调用） ----------------

func tick(dt):
 advance(dt)

func housekeep():
 if g==null:return
 var ss=g.s
 if typeof(ss)!=TYPE_DICTIONARY or not ss.has("n") or str(ss.get("won",""))!="":return
 _ensure_global()
 var who=int(ss.get("who",-1))
 for f in NATION_COUNT:
  ensure_nation(f)
  if f!=who and str(ss.n[f].get("focus_id",""))=="" and not g.homes(f).is_empty():ai_pick(f)

# ---------------- 查询（界面与整合层友好的 id / 视图节点版本） ----------------

func done_count(f):return count(f)

# 当前推进中国策的 id（空串表示空闲）；与引擎 mod() 使用的 s.n[f].focus_id 一致。
func current(f):
 if f<0 or f>=NATION_COUNT or g==null:return ""
 return str(g.s.n[f].get("focus_id",""))

# 当前国策剩余秒数（与 national_focus 的 focus_clock 字段一致）。
func focus_clock(f):
 if f<0 or f>=NATION_COUNT or g==null:return 0.0
 return float(g.s.n[f].get("focus_clock",0.0))

func focus_total(f):
 var id=current(f)
 if id=="":return 0.0
 var raw=by_nation[f].get(id)
 if raw==null:return 0.0
 return float(raw.get("days",0.0))*DAY

func elapsed(f):
 var total=focus_total(f)
 if total<=0.0:return 0.0
 return clampf(total-focus_clock(f),0.0,total)

func cancel(f):
 if f<0 or f>=NATION_COUNT or g==null:return false
 var a=g.s.n[f]
 if str(a.get("focus_id",""))=="":return false
 a.focus_id=""
 a.focus_clock=0.0
 if f==int(g.s.get("who",-1)):g.hint("已中止当前国策，已投入的进度作废")
 return true

func _slot_of(id):
 var parts=str(id).split("_")
 return parts[1] if parts.size()>1 else str(id)

func _reward_text(rw):
 var parts=[]
 if typeof(rw)!=TYPE_DICTIONARY:return ""
 for k in rw:
  var key=str(k)
  var v=rw[k]
  match key:
   "spawn_elite":
    var n=1
    if typeof(v)==TYPE_DICTIONARY:n=int(v.get("n",1))
    else:n=int(v)
    if n>0:parts.append("精锐部队 +%d"%n)
   "unlock_flag":
    if typeof(v)==TYPE_ARRAY:
     for fl in v:parts.append("解锁「%s」"%str(fl))
    else:parts.append("解锁「%s」"%str(v))
   "all_affinity":
    if int(v)!=0:parts.append("列国好感 %+d"%int(v))
   "abyss_delta":
    if int(v)!=0:parts.append("深渊侵蚀 %+d%%"%int(v))
   "dragon_return":
    if int(v)>0:parts.append("归还古龙大权")
   _:
    if float(v)>0.0:parts.append("%s +%d"%[str(REWARD_LABEL.get(key,key)),int(v)])
 return " · ".join(parts)

# 视图节点：在引擎原始节点上补充界面所需字段（slot / time / excl / lore / effect / reward / reward_text），
# 保留全部原始字段（req / req_any / mutex / cond / days / effects / on_complete ...），因此引擎内部调用 node() 同样安全。
func _node_view(nd):
 if typeof(nd)!=TYPE_DICTIONARY or nd.is_empty():return {}
 var v=nd.duplicate()
 var id=str(nd.get("id",""))
 v["slot"]=_slot_of(id)
 v["time"]=float(nd.get("days",1))*DAY
 v["excl"]=nd.get("mutex",[])
 v["lore"]=str(nd.get("flavor",""))
 v["effect"]=nd.get("effects",{})
 v["reward"]=nd.get("on_complete",{})
 v["reward_text"]=_reward_text(nd.get("on_complete",{}))
 return v

func node(f,id):
 if f<0 or f>=NATION_COUNT:return {}
 return _node_view(by_nation[f].get(str(id),{}))

func tree(f):
 var out=[]
 if f<0 or f>=TREES.size():return out
 for nd in TREES[f]:out.append(_node_view(nd))
 return out

func node_by_id(id):
 var sid=str(id)
 var parts=sid.split("_")
 if parts.size()<2:return {}
 if not NATION_PREFIX.has(parts[0]):return {}
 return node(int(NATION_PREFIX[parts[0]]),sid)

# 五种可视状态：done / active / exclusive（互斥锁死）/ locked（前置或条件未满）/ available。
func state(f,id):
 if f<0 or f>=NATION_COUNT or g==null:return "locked"
 var sid=str(id)
 if not by_nation[f].has(sid):return "locked"
 if sid in done(f):return "done"
 if current(f)==sid:return "active"
 if locked_by_mutex(f,sid):return "exclusive"
 if not missing(f,sid).is_empty():return "locked"
 if cond_block(f,sid)!="":return "locked"
 return "available"

func conflict(f,id):
 # 返回导致互斥锁死的已完成国策 id（无则返回空串）。
 if f<0 or f>=NATION_COUNT or g==null:return ""
 var raw=by_nation[f].get(str(id))
 if raw==null:return ""
 for m in raw.get("mutex",[]):
  if str(m) in done(f):return str(m)
 return ""

func lock_text(f,id):
 var miss=missing(f,id)
 if not miss.is_empty():return "前置："+"、".join(miss)
 var cb=cond_block(f,id)
 if cb!="":return "条件："+cb
 return ""

# ---------------- 文本渲染（界面提示与摘要共用） ----------------

func effect_text(e):
 var parts=[]
 if typeof(e)!=TYPE_DICTIONARY:return ""
 for k in MOD_INFO:
  if not e.has(k):continue
  var v=float(e[k])
  if v==0.0:continue
  var key=str(k)
  var nm=str(EFFECT_LABEL.get(key,str(MOD_INFO[k])))
  if key in FIXED_KEYS:
   parts.append("%s %s%d"%[nm,"+" if v>0.0 else "",int(round(v))])
  else:
   var pct=roundi(v*100.0)
   parts.append("%s %s%d%%"%[nm,"+" if pct>=0 else "",pct])
 return " · ".join(parts)

func bonus_summary(f):
 if f<0 or f>=NATION_COUNT or g==null:return []
 var total={}
 for id in done(f):
  var raw=by_nation[f].get(id)
  if raw==null:continue
  var eff=raw.get("effects",{})
  for k in eff:total[k]=float(total.get(k,0.0))+float(eff[k])
 if total.is_empty():return []
 var txt=effect_text(total)
 return txt.split(" · ") if txt!="" else []

# ---------------- 与旧整合层字段命名兼容的乘区/加区快捷读取 ----------------

func build_mult(f):return build_speed(f)
func production_mult(f):return productivity_mult(f)
func army_atk_mult(f):return atk_mult(f)
func army_def_bonus(f):return defense_bonus(f)
func awe_bonus(f):
 # 军事与神明翼的「神明 / 执政」国策为「神明威压」提供额外减伤加成。
 return clampf(_raw_mod(f,"god_power")*0.25,0.0,0.12)

func summary_by_key(f,keys):
 var out={}
 for k in keys:
  out[k]=_raw_mod(f,k)
 return out
