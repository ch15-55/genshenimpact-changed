extends SceneTree
# 专项验证：全局时间最优自动寻路引擎（Global Time-Optimal Pathfinding）
# 用法：godot --headless --path <项目目录> --script res://tools/pathfinding_check.gd
# 覆盖：DDA 原语与跨缝 / 公路优于直穿慢地形 / 跨海湾陆海最优抉择 / 跨东西海缝全球最优 /
#       同区域凹形山脉不卡死 / 山脉目标自动重定位 / 保优拉直不退化 / 40 组随机压测（合法 + 平均 ≤5ms）。
const SEED=20261231

var scene
var roads
var passed=0
var failed=0

func _initialize():
	call_deferred("_run")

func ok(name:String,cond:bool,detail:String=""):
	if cond:
		passed+=1
		print("  [PASS] %s%s" % [name,("" if detail=="" else "  "+detail)])
	else:
		failed+=1
		print("  [FAIL] %s  %s" % [name,detail])

func seg_clear_all(a:Vector2,path:PackedVector2Array,b:Vector2)->bool:
	var prev=a
	for p in path:
		if not roads.clear_wrapped(prev,p):return false
		prev=p
	return roads.clear_wrapped(prev,b)

func path_len(a:Vector2,path:PackedVector2Array,b:Vector2)->float:
	var total=0.0
	var prev=a
	for p in path:
		total+=roads.wrap_dist(prev,p)
		prev=p
	return total+roads.wrap_dist(prev,b)

# 采样估算路径沿途地形构成 [海占比, 道路/桥占比]
func terrain_mix(a:Vector2,path:PackedVector2Array,b:Vector2)->Array:
	var pts=PackedVector2Array()
	pts.append(a)
	for p in path:pts.append(p)
	pts.append(b)
	var sea=0
	var road=0
	var total=0
	for i in range(1,pts.size()):
		var d=roads.wrap_delta(pts[i]-pts[i-1])
		var L=d.length()
		if L<1.0e-6:continue
		var n=maxi(1,ceili(L/22.0))
		for j in n:
			var p=pts[i-1]+d*((float(j)+0.5)/float(n))
			var t=roads.at(roads.cell(Vector2(fposmod(p.x,roads.WORLD_W),clampf(p.y,0.0,roads.WORLD_H))))
			total+=1
			if t==1:sea+=1
			elif t==5 or t==8:road+=1
	return [float(sea)/float(maxi(1,total)),float(road)/float(maxi(1,total)),total]

# 高密度采样暴力积分（用于校验 DDA 的精确穿格耗时）
func brute_time(a:Vector2,b:Vector2)->float:
	var d=roads.wrap_delta(b-a)
	var L=d.length()
	if L<1.0e-6:return 0.0
	var n=maxi(1,ceili(L/0.4))
	var tot=0.0
	for i in n:
		var p=Vector2(fposmod(a.x+d.x*((float(i)+0.5)/float(n)),roads.WORLD_W),a.y+d.y*((float(i)+0.5)/float(n)))
		var t=roads.at(roads.cell(p))
		if t==6:return INF
		tot+=roads.COST[t]*L/float(n)
	return tot

# 世界折线按最短环绕位移展开后的累计水平位移（判断是否真的跨过东西接缝）
func seam_crossed(a:Vector2,path:PackedVector2Array,b:Vector2)->bool:
	var pts=PackedVector2Array()
	pts.append(a)
	for p in path:pts.append(p)
	pts.append(b)
	for i in range(1,pts.size()):
		if absf(pts[i].x-pts[i-1].x)>roads.WORLD_W*0.5:return true
	return false

func walk_until_arrive(a:Vector2,b:Vector2,max_ticks:int)->Dictionary:
	var u=scene.spawn(0,a,"army",0)
	if u==null:return {"ok":false,"ticks":0,"why":"spawn failed"}
	u.dest=b
	u.manual=false
	var ticks=0
	while ticks<max_ticks:
		scene.walk(u,b,0.05,80.0)
		ticks+=1
		if roads.wrap_dist(u.p,b)<14.0:break
	scene.s.units.erase(u)
	return {"ok":roads.wrap_dist(u.p,b)<14.0,"ticks":ticks,"why":""}

func _run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.set_process_input(false)
	scene.id=0
	scene.length_id=0
	scene.launch_campaign()
	scene.set_process(false)
	scene.set_process_input(false)
	roads=scene.roads
	print("PATHFINDING_CHECK start clusters=%d" % roads.cluster_count)

	# ---------------- 1. 精确 DDA 原语与跨缝计时 ----------------
	print("[1] 精确 DDA / clear_wrapped / segment_time / path_time")
	randomize()
	seed(4242)
	var mism=0
	var time_bad=0
	for i in 120:
		var a=Vector2(randf()*64000.0,randf()*40000.0)
		var b=Vector2(randf()*64000.0,randf()*40000.0)
		if i<40:
			b=Vector2(fposmod(a.x+randf_range(-2600.0,2600.0),64000.0),clampf(a.y+randf_range(-2600.0,2600.0),200.0,39800.0))
		elif i<50:
			a=Vector2(randf_range(63500.0,63990.0),randf_range(200.0,39800.0))
			b=Vector2(randf_range(10.0,500.0),randf_range(200.0,39800.0))
		var st=roads.segment_time(a,b)
		if roads.clear_wrapped(a,b)!=(st<INF):mism+=1
		if i>=50 and i<70:
			# 跨缝对的 brute 对照
			var bt=brute_time(a,b)
			if (st>=INF)!=(bt>=INF):time_bad+=1
			elif st<INF and absf(st-bt)>maxf(2.0,bt*0.02):time_bad+=1
	ok("clear_wrapped 与 segment_time 一致（120 组随机/近距/跨缝）",mism==0,"mismatch=%d"%mism)
	ok("DDA 耗时与 0.4px 采样积分一致（20 组跨缝对照）",time_bad==0,"bad=%d"%time_bad)
	var sa=Vector2(63900,3000)
	var sb=Vector2(150,3000)
	var t_split=roads.segment_time(sa,Vector2(64000,3000))+roads.segment_time(Vector2(0,3000),sb)
	var t_seam=roads.segment_time(sa,sb)
	ok("跨缝 segment_time 分段累计一致",t_seam<INF and absf(t_seam-t_split)<1.0e-6,"seam=%.4f split=%.4f dist=%.1f" % [t_seam,t_split,roads.wrap_dist(sa,sb)])
	ok("跨缝可通且距离为最短环绕位移",roads.clear_wrapped(sa,sb) and absf(roads.wrap_dist(sa,sb)-250.0)<1.0e-6,"dist=%.2f"%roads.wrap_dist(sa,sb))

	# ---------------- 2. 公路优于直穿慢地形 ----------------
	print("[2] 公路优于直穿慢地形")
	var a=Vector2(44896.0,20215.0)
	var b=Vector2(46604.0,21387.0)
	var straight_t=roads.segment_time(a,b)
	var path=roads.route(a,b,true)
	var t=roads.path_time(a,path,b)
	var mix=terrain_mix(a,path,b)
	ok("直穿可通但耗时更高",straight_t<INF and t<INF and t<straight_t*0.93,"straight=%.1f route=%.1f 节省=%.1f%%" % [straight_t,t,100.0*(1.0-t/straight_t)])
	ok("选出路径贴合公路（道路/桥占比≥0.85）",float(mix[1])>=0.85,"road_frac=%.2f waypoints=%d" % [float(mix[1]),path.size()])
	ok("公路路径全部合法可通",seg_clear_all(a,path,b))
	var a2=Vector2(46313.0,23691.0)
	var b2=Vector2(46563.0,26191.0)
	var st2=roads.segment_time(a2,b2)
	var p2=roads.route(a2,b2,true)
	var t2=roads.path_time(a2,p2,b2)
	var mix2=terrain_mix(a2,p2,b2)
	ok("第二组：公路绕行严格快于直穿",t2<INF and st2<INF and t2<st2*0.9 and float(mix2[1])>=0.85,"straight=%.1f route=%.1f road=%.2f" % [st2,t2,float(mix2[1])])

	# ---------------- 3. 跨海湾 vs 绕陆最优抉择 ----------------
	print("[3] 跨海湾 vs 绕陆最优抉择")
	# 3a. 跨海更短：两座海港隔海湾相望，直切海面最快
	var sa2=Vector2(49626.73,15009.36)
	var sb2=Vector2(48597.87,14183.09)
	var st_sea=roads.segment_time(sa2,sb2)
	var p_sea=roads.route(sa2,sb2,true)
	var t_sea=roads.path_time(sa2,p_sea,sb2)
	var mix_sea=terrain_mix(sa2,p_sea,sb2)
	var sea_ok=st_sea<INF and t_sea<INF and t_sea<=st_sea*1.03 and float(mix_sea[0])>=0.35
	ok("跨海耗时更短时自动选跨海（路径经海面）",sea_ok,"straight=%.1f route=%.1f sea_frac=%.2f wp=%d" % [st_sea,t_sea,float(mix_sea[0]),p_sea.size()])
	# 3b. 绕陆更快：直穿海湾虽可通但缓慢，沿岸公路更快
	var la=Vector2(31190.38,14692.41)
	var lb=Vector2(29054.02,14176.43)
	var st_land=roads.segment_time(la,lb)
	var p_land=roads.route(la,lb,true)
	var t_land=roads.path_time(la,p_land,lb)
	var mix_land=terrain_mix(la,p_land,lb)
	ok("绕陆公路更快时自动选陆路（直穿海面被舍弃）",st_land<INF and t_land<INF and t_land<st_land*0.87 and float(mix_land[0])<=0.06 and float(mix_land[1])>=0.5,"straight=%.1f route=%.1f sea=%.2f road=%.2f" % [st_land,t_land,float(mix_land[0]),float(mix_land[1])])
	ok("陆路择优路径全部合法可通",seg_clear_all(la,p_land,lb))

	# ---------------- 4. 跨东西海缝全球最优 ----------------
	print("[4] 跨东西海缝全球最优（纳塔 → 稻妻/蒙德）")
	var natlan=Vector2(13104.0,32285.0)
	var inazuma=Vector2(60604.0,29004.0)
	var p_cross=roads.route(natlan,inazuma,true)
	var t_cross=roads.path_time(natlan,p_cross,inazuma)
	var wd_cross=roads.wrap_dist(natlan,inazuma)
	var unwrapped_x=absf(inazuma.x-natlan.x)
	var len_cross=path_len(natlan,p_cross,inazuma)
	ok("纳塔→稻妻 跨缝可达且路径合法",t_cross<INF and seg_clear_all(natlan,p_cross,inazuma),"time=%.0f wp=%d" % [t_cross,p_cross.size()])
	ok("确实经由 x=0↔64000 接缝（航点跨缝）",seam_crossed(natlan,p_cross,inazuma),"unwrapped_dx=%.0f wrapped_dist=%.0f" % [unwrapped_x,wd_cross])
	ok("总路程显著小于横穿大陆",len_cross<unwrapped_x*0.62 and wd_cross<unwrapped_x*0.42,"path_len=%.0f unwrapped=%.0f wrapped_dist=%.0f" % [len_cross,unwrapped_x,wd_cross])
	ok("总耗时显著小于横穿大陆且贴近海运理想耗时",t_cross<wd_cross*1.55,"time=%.0f 理想下界=%.0f 比值=%.2f" % [t_cross,wd_cross/1.34,t_cross/(wd_cross/1.34)])
	var mond=Vector2(53438.0,15957.0)
	var p_cross2=roads.route(natlan,mond,true)
	var t_cross2=roads.path_time(natlan,p_cross2,mond)
	var wd2=roads.wrap_dist(natlan,mond)
	ok("纳塔→蒙德 跨缝全局路径合法且走最短环绕方向",t_cross2<INF and seg_clear_all(natlan,p_cross2,mond) and seam_crossed(natlan,p_cross2,mond) and t_cross2<wd2*1.7,"time=%.0f wrapped_dist=%.0f wp=%d" % [t_cross2,wd2,p_cross2.size()])

	# ---------------- 5. 同区域凹形山脉不卡死 ----------------
	print("[5] 同区域凹形山脉不卡死（局部精确格网绕行 + 单位模拟推进）")
	var ra=Vector2(41645.84,17402.34)
	var rb=Vector2(42854.17,16074.22)
	var rca=roads.region_cluster[roads.region(roads.cell(ra))]
	var rcb=roads.region_cluster[roads.region(roads.cell(rb))]
	var r_direct=roads.clear_wrapped(ra,rb)
	var rp=roads.route(ra,rb,true)
	var rt=roads.path_time(ra,rp,rb)
	ok("两点同属一个导航区域且隔着山脊（直线被山阻断）",rca==rcb and not r_direct,"cluster=%d dist=%.0f" % [rca,roads.wrap_dist(ra,rb)])
	ok("凹形绕山路径可达且全程合法",rt<INF and seg_clear_all(ra,rp,rb),"time=%.0f wp=%d" % [rt,rp.size()])
	var rescue=roads.route_rescue(ra,rb)
	ok("route_rescue 局部脱困路径合法可通",rescue.size()>0 and seg_clear_all(ra,rescue,rb) and roads.path_time(ra,rescue,rb)<INF,"wp=%d"%rescue.size())
	var sim=walk_until_arrive(ra,rb,4000)
	ok("单位沿最优路径绕山推进并抵达终点（不卡停）",bool(sim.ok),str(sim))
	var ra2=Vector2(25770.83,8300.781)
	var rb2=Vector2(27937.5,8496.094)
	var rp2=roads.route(ra2,rb2,true)
	ok("第二组山脊绕行：直线不通但路径合法可达",not roads.clear_wrapped(ra2,rb2) and roads.path_time(ra2,rp2,rb2)<INF and seg_clear_all(ra2,rp2,rb2),"time=%.0f wp=%d" % [roads.path_time(ra2,rp2,rb2),rp2.size()])
	# 被山直接挡住的强制脱困：清空航点让 walk 先撞山，再自动触发 route_rescue 并沿新路径抵达
	var ur=scene.spawn(0,ra2,"army",0)
	ur.dest=rb2
	ur.manual=false
	ur.nav_goal=rb2
	ur.nav=PackedVector2Array()
	var rescued=false
	var ticks_r=0
	while ticks_r<5000:
		scene.walk(ur,rb2,0.05,80.0)
		ticks_r+=1
		if int(ur.get("rescue_n",0))>0 and ur.nav.size()>0:rescued=true
		if roads.wrap_dist(ur.p,rb2)<14.0:break
	var arrived_r=roads.wrap_dist(ur.p,rb2)<14.0 and int(ur.get("rescue_n",0))<=8
	scene.s.units.erase(ur)
	ok("撞山阻挡触发局部脱困重算并继续推进抵达（不直接放弃移动）",rescued and arrived_r,"rescued=%s ticks=%d" % [str(rescued),ticks_r])
	# 跨东西海缝行走：walk 以最短环绕位移步进，越过 x=0/64000 时无缝环绕并同步 last_p
	var us=scene.spawn(0,Vector2(63920.0,3000.0),"army",0)
	us.dest=Vector2(320.0,3000.0)
	us.last_p=us.p
	var saw_east=us.p.x>63000.0
	var saw_west=false
	var wrap_ok=true
	var ticks_s=0
	while ticks_s<5000:
		scene.walk(us,us.dest,0.05,80.0)
		ticks_s+=1
		if us.p.x<3000.0:saw_west=true
		if us.p.x<0.0 or us.p.x>=64000.0:wrap_ok=false
		if roads.wrap_dist(us.p,us.dest)<14.0:break
	var arrived_s=roads.wrap_dist(us.p,us.dest)<14.0
	scene.s.units.erase(us)
	ok("单位模拟跨接缝行走：无缝环绕且抵达对面目标",arrived_s and saw_east and saw_west and wrap_ok,"ticks=%d p.x=%.1f" % [ticks_s,us.p.x])

	# ---------------- 6. 山脉目标自动重定位 ----------------
	print("[6] 山脉目标自动重定位（valid 朝向起点一侧且可达）")
	var mt=Vector2(49645.84,12832.03)
	var from=Vector2(49562.5,12832.03)
	var mc=roads.cell(mt)
	ok("测试目标确实位于山脉格",roads.at(mc)==6,"cell=%s terrain=%d" % [str(mc),roads.at(mc)])
	var vsafe=roads.valid(mt,from)
	var vdir=roads.wrap_delta(vsafe-mt)
	var fdir=roads.wrap_delta(from-mt)
	ok("valid(p, from) 返回非山脉落脚点",roads.at(roads.cell(vsafe))!=6,"safe=%s terrain=%d" % [str(vsafe),roads.at(roads.cell(vsafe))])
	ok("落脚点位于朝向起点一侧（不落山脊背面）",vdir.dot(fdir)>=0.0,"dot=%.1f"%vdir.dot(fdir))
	ok("落脚点自起点直线可达",roads.clear_wrapped(from,vsafe),"dist=%.1f"%roads.wrap_dist(from,vsafe))
	var vplain=roads.valid(mt)
	ok("单参 valid(p) 向后兼容并返回非山脉点",roads.at(roads.cell(vplain))!=6)
	var msim=walk_until_arrive(from,vsafe,2000)
	ok("单位可正常抵达重定位后的落脚点",bool(msim.ok),str(msim))

	# ---------------- 7. 保优拉直不退化 ----------------
	print("[7] 保优拉直不退化（refine=true 的 path_time <= refine=false）")
	var pairs_ref=[[mond,Vector2(46604.0,27676.0)],[mond,inazuma],[Vector2(46604.0,27676.0),Vector2(32521.0,27363.0)],[mond,Vector2(23521.0,5879.0)],[ra,rb],[la,lb],[sa2,sb2],[natlan,inazuma]]
	var deg_bad=0
	var deg_detail=""
	for pr in pairs_ref:
		var pa:Vector2=pr[0]
		var pb:Vector2=pr[1]
		var pf=roads.route(pa,pb,false)
		var tf=roads.path_time(pa,pf,pb)
		var pt=roads.route(pa,pb,true)
		var tt=roads.path_time(pa,pt,pb)
		if tf>=INF or tt>=INF or tt>tf+1.0e-3 or not seg_clear_all(pa,pt,pb) or not seg_clear_all(pa,pf,pb):
			deg_bad+=1
			deg_detail+=" [%.0f->%.0f]" % [tf,tt]
	ok("8 组路径 refine=true 均不慢于 refine=false 且合法",deg_bad==0,("bad=%d"%deg_bad)+deg_detail)

	# ---------------- 8. 批量随机压测（40 组跨全图合法起终点） ----------------
	print("[8] 批量随机压测：40 组跨全图合法起终点（合法可通 + 平均 ≤5ms/次）")
	# 只取可互达主连通分量内的点，保证“合法可通”
	var start_cl=roads.region_cluster[roads.region(roads.cell(mond))]
	var comp={start_cl:true}
	var q=[start_cl]
	var qi=0
	while qi<q.size():
		var u=int(q[qi])
		qi+=1
		for v in roads.fleet.get_point_connections(u):
			if not comp.has(v):
				comp[v]=true
				q.append(v)
	seed(SEED)
	var pairs=[]
	var tries=0
	var cap_tries=30000
	var n_cross=0
	var n_island=0
	var n_mtn=0
	while pairs.size()<40 and tries<cap_tries:
		tries+=1
		var ga=Vector2.ZERO
		var gb=Vector2.ZERO
		var want=pairs.size()
		if want<4:
			# 跨东西端
			ga=Vector2(randf_range(300.0,5500.0),randf_range(1500.0,38500.0))
			gb=Vector2(randf_range(58500.0,63700.0),randf_range(1500.0,38500.0))
		elif want<10:
			# 稻妻群岛一带
			ga=inazuma+Vector2(randf_range(-5200.0,5200.0),randf_range(-5200.0,5200.0))
			if want%2==0:gb=inazuma+Vector2(randf_range(-5200.0,5200.0),randf_range(-5200.0,5200.0))
			else:gb=Vector2(randf()*64000.0,randf()*40000.0)
		elif want<16:
			# 山地旁：起点附近 4 格内存在山脉
			ga=Vector2(randf_range(2500.0,61500.0),randf_range(1200.0,38800.0))
			gb=Vector2(randf()*64000.0,randf()*40000.0)
		else:
			ga=Vector2(randf()*64000.0,randf()*40000.0)
			gb=Vector2(randf()*64000.0,randf()*40000.0)
		if ga.x<0.0 or ga.x>=64000.0 or gb.x<0.0 or gb.x>=64000.0:continue
		if ga.y<50.0 or ga.y>39950.0 or gb.y<50.0 or gb.y>39950.0:continue
		if roads.at(roads.cell(ga))==6 or roads.at(roads.cell(gb))==6:continue
		if want>=10 and want<16:
			# 要求起点山地旁
			var ca0=roads.cell(ga)
			var near_m=false
			for oy in range(-4,5):
				for ox in range(-4,5):
					var cc=Vector2i(ca0.x+ox,ca0.y+oy)
					if Rect2i(Vector2i.ZERO,roads.DIM).has_point(cc) and roads.at(cc)==6:
						near_m=true
						break
				if near_m:break
			if not near_m:continue
		var cla=roads.region_cluster[roads.region(roads.cell(ga))]
		var clb=roads.region_cluster[roads.region(roads.cell(gb))]
		if not comp.has(cla) or not comp.has(clb):continue
		# 避免与已有组过于接近（保证分布分散）
		var dup=false
		for pp in pairs:
			if roads.wrap_dist(pp[0],ga)<900.0 and roads.wrap_dist(pp[1],gb)<900.0:
				dup=true
				break
		if dup:continue
		pairs.append([ga,gb])
		if want<4:n_cross+=1
		elif want<10:n_island+=1
		elif want<16:n_mtn+=1
	var bad=0
	var total_ms=0.0
	var max_ms=0.0
	var max_i=-1
	var total_time=0.0
	roads.cache.clear()
	roads.cache_order.clear()
	roads.paths.clear()
	for pi in pairs.size():
		var pa2:Vector2=pairs[pi][0]
		var pb2:Vector2=pairs[pi][1]
		roads.cache.clear()
		roads.cache_order.clear()
		var t0=Time.get_ticks_usec()
		var pth=roads.route(pa2,pb2,true)
		var ms=float(Time.get_ticks_usec()-t0)/1000.0
		total_ms+=ms
		if ms>max_ms:
			max_ms=ms
			max_i=pi
		var pt2=roads.path_time(pa2,pth,pb2)
		if not (pt2<INF) or not seg_clear_all(pa2,pth,pb2):
			bad+=1
			print("    BAD pair %d a=%s b=%s time=%.1f wp=%d" % [pi,str(pa2),str(pb2),pt2,pth.size()])
		else:total_time+=pt2
	var avg_ms=total_ms/float(maxi(1,pairs.size()))
	ok("随机 40 组合法可通（无穿山段、耗时有限）",pairs.size()==40 and bad==0,"pairs=%d bad=%d cross=%d island=%d nearmtn=%d" % [pairs.size(),bad,n_cross,n_island,n_mtn])
	ok("平均单次寻路耗时 ≤ 5ms",pairs.size()==40 and avg_ms<=5.0,"avg=%.2fms max=%.2fms(pair %d) total_path_time=%.0f" % [avg_ms,max_ms,max_i,total_time])
	ok("随机样本覆盖跨缝/群岛/山地旁等全图分布",n_cross==4 and n_island==6 and n_mtn==6,"cross=%d island=%d nearmtn=%d" % [n_cross,n_island,n_mtn])

	print("PATHFINDING_CHECK passed=%d failed=%d" % [passed,failed])
	print("PATHFINDING_OK" if failed==0 else "PATHFINDING_FAIL")
	quit(0 if failed==0 else 1)
