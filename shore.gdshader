shader_type canvas_item;
render_mode unshaded;

// 提瓦特 · 终焉纪元 —— 平滑精致像素 × 原神渐变画卷 地形 / 水体着色器（GL Compatibility）
// 双轨坐标：
//   - 连续世界坐标 ps / wp：海岸线、海洋离岸色带、山脉高度与坡面光照、沙丘波脊、林地冠层、草甸光影、
//     生物群系交界与史诗云影全部使用连续坐标 + 平滑 smoothstep / 混合，彻底消除方块锯齿与硬色阶。
//   - 精致微像素坐标 mp（micro_grid = mix(24, 56, fine)）：仅近景最表层点缀（草尖、野花、浪花微沫、
//     波光星点、雪晶、沙粒）使用柔圆微像素，叠加权重克制柔和。
// 统一以左上为光源：山脉 / 林地 / 雪丘 / 沙丘 / 海面波光共享同一光照方向。
uniform sampler2D nav : filter_nearest, repeat_disable;
uniform sampler2D seabed : filter_linear, repeat_disable;
uniform float magnification;
uniform float elapsed_time = 0.0;
uniform float detail_level = 1.0;

// ---------------------------------------------------------------------------
// 基础噪声
// ---------------------------------------------------------------------------
float noise_at(vec2 id) {
	vec3 v = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

// 平滑值噪声（给海岸 / 起伏 / 沙丘 / 树冠等有机曲线用）
float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = noise_at(i);
	float b = noise_at(i + vec2(1.0, 0.0));
	float c = noise_at(i + vec2(0.0, 1.0));
	float d = noise_at(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// ---------------------------------------------------------------------------
// 导航掩码查询（连续双线性）
// ---------------------------------------------------------------------------
float cell_code(vec2 c, vec2 size) {
	return floor(texture(nav, (c + 0.5) / size).r * 255.0 + 0.5);
}

float water(vec2 p, vec2 size) {
	float code = cell_code(p, size);
	return float(code == 1.0 || code == 4.0 || code == 8.0);
}

// 水域掩码的双线性插值：陆地格内 0..0.5，水域格内 0.5..1，0.5 等值线即海岸线
float shore_field(vec2 p, vec2 size) {
	vec2 base = floor(p - 0.5);
	vec2 f = fract(p - 0.5);
	float a = water(base, size);
	float b = water(base + vec2(1.0, 0.0), size);
	float c = water(base + vec2(0.0, 1.0), size);
	float d = water(base + vec2(1.0, 1.0), size);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 有机坐标扭曲：打破导航格棋盘对齐感，让海岸线与生物群系交界呈现自然弯曲的曲线（幅度 ±0.36 格）
vec2 organic_warp(vec2 ps) {
	vec2 n = vec2(vnoise(ps * 1.15 + vec2(3.7, 9.1)), vnoise(ps * 1.15 + vec2(17.3, 4.2)));
	return ps + (n - 0.5) * 0.72;
}

// ---------------------------------------------------------------------------
// 生物群系权重：3×3 余弦核自然渐变融合（跳过水域格，陆地 5 类归一化）
// 只对权重 > 0.005 的群系调用 land_* 并线性混合 → 水彩般自然晕染，无方形格边
// ---------------------------------------------------------------------------
void add_biome(float code, float w, inout float wg, inout float wf, inout float ws, inout float wd, inout float wm) {
	if (code == 7.0) wf += w;
	else if (code == 2.0) ws += w;
	else if (code == 3.0) wd += w;
	else if (code == 6.0) wm += w;
	else if (code == 0.0 || code == 5.0) wg += w;
	// 1 / 4 / 8 为水域格：跳过，避免近海 / 河岸稀释陆地权重
}

// 余弦钟形核：3×3 邻域采样，过渡带约 1.5 格宽、一阶连续，让群系交界像水彩般自然晕染
float biome_kernel(float d) {
	return 0.5 + 0.5 * cos(3.14159265 * clamp(d / 1.5, 0.0, 1.0));
}

void biome_weights(vec2 ps, vec2 size, out float wg, out float wf, out float ws, out float wd, out float wm) {
	wg = 0.0; wf = 0.0; ws = 0.0; wd = 0.0; wm = 0.0;
	vec2 wp = organic_warp(ps);
	vec2 b = floor(wp);
	vec2 f = wp - b - 0.5;   // 相对本格中心：-0.5..0.5
	float kx0 = biome_kernel(abs(f.x));
	float kx1 = biome_kernel(abs(1.0 - f.x));
	float kx2 = biome_kernel(abs(1.0 + f.x));
	float ky0 = biome_kernel(abs(f.y));
	float ky1 = biome_kernel(abs(1.0 - f.y));
	float ky2 = biome_kernel(abs(1.0 + f.y));
	add_biome(cell_code(b + vec2(0.0, 0.0), size), kx0 * ky0, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(1.0, 0.0), size), kx1 * ky0, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(-1.0, 0.0), size), kx2 * ky0, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(0.0, 1.0), size), kx0 * ky1, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(1.0, 1.0), size), kx1 * ky1, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(-1.0, 1.0), size), kx2 * ky1, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(0.0, -1.0), size), kx0 * ky2, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(1.0, -1.0), size), kx1 * ky2, wg, wf, ws, wd, wm);
	add_biome(cell_code(b + vec2(-1.0, -1.0), size), kx2 * ky2, wg, wf, ws, wd, wm);
	float sum = wg + wf + ws + wd + wm;
	if (sum > 0.0001) {
		wg /= sum; wf /= sum; ws /= sum; wd /= sum; wm /= sum;
	} else {
		wg = 1.0;
	}
}

// ---------------------------------------------------------------------------
// 微像素点缀工具（柔圆小点：边缘平滑衰减，避免 1×1 硬方块）
// ---------------------------------------------------------------------------
float micro_dot(vec2 mp, vec2 offset) {
	vec2 f = fract(mp) - 0.5 - offset;
	return smoothstep(0.44, 0.10, length(f));
}

// 连续离岸“开阔度”：取邻域内最近陆地格心的连续距离（min 运算保持连续，无跳变）
// 色带全部使用平滑 smoothstep 渐变，因此不再出现旧版点阵色阶 / 块状海斑
float sea_depth(vec2 wp, vec2 size, float field, float det) {
	vec2 cell = floor(wp);
	float dmin = 4.0;
	if (det > 0.5) {
		// 精致画质：5×5 邻域，离岸 2 格内均有平滑梯度
		for (int j = -2; j <= 2; j++) {
			for (int i = -2; i <= 2; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				if (water(c, size) < 0.5) {
					vec2 dv = wp - (c + 0.5);
					dmin = min(dmin, sqrt(dv.x * dv.x + dv.y * dv.y));
				}
			}
		}
	} else {
		// 标准画质：3×3 邻域（约三分之一采样开销），配合连续色带仍保持顺滑
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				if (water(c, size) < 0.5) {
					vec2 dv = wp - (c + 0.5);
					dmin = min(dmin, sqrt(dv.x * dv.x + dv.y * dv.y));
				}
			}
		}
	}
	// 离岸距离（格）：岸线为 0，一格外的格心约 0.5；超过 2.0 后并入深海
	return clamp(max(field, dmin) - 0.5, 0.0, 2.0);
}

// ---------------------------------------------------------------------------
// 海面：平滑连续渐变（玻璃薄荷浅滩 → 翡翠碧水 → 澄澈蔚蓝 → 天青湛蓝 → 深邃宝蓝 → 深海群青）
// + 柔边抗锯齿蕾丝白沫 + 零星细碎亮沫 + 柔和波光微点
// ---------------------------------------------------------------------------
vec3 sea_color(vec2 wp, vec2 ps, vec2 mp, vec2 size, float field, float t, float fine, float det) {
	// 连续离岸距离（0 = 海岸线；≥2 = 深海）+ 低频有机扰动（打破等深线的生硬圈层）
	float dist = sea_depth(wp, size, field, det);
	float wob = (vnoise(ps * 0.42 + vec2(17.0, 5.0)) - 0.5) * 0.16 + (vnoise(ps * 1.05 + vec2(3.0, 11.0)) - 0.5) * 0.045;
	float dd = clamp(dist + wob, 0.0, 2.0);

	// 六阶通透色带全部用平滑 smoothstep 渐变，呈丝绸般的层次过渡（无点阵 / 硬阶）
	vec3 c0 = vec3(0.660, 0.940, 0.900);   // 玻璃薄荷浅滩
	vec3 c1 = vec3(0.220, 0.835, 0.775);   // 翡翠碧水
	vec3 c2 = vec3(0.110, 0.680, 0.845);   // 澄澈蔚蓝
	vec3 c3 = vec3(0.075, 0.535, 0.810);   // 天青湛蓝
	vec3 c4 = vec3(0.055, 0.375, 0.690);   // 深邃宝蓝
	vec3 c5 = vec3(0.040, 0.230, 0.520);   // 深海群青
	vec3 col = c0;
	col = mix(col, c1, smoothstep(0.04, 0.30, dd));
	col = mix(col, c2, smoothstep(0.34, 0.68, dd));
	col = mix(col, c3, smoothstep(0.74, 1.08, dd));
	col = mix(col, c4, smoothstep(1.14, 1.54, dd));
	col = mix(col, c5, smoothstep(1.58, 1.95, dd));

	// 大面积柔和明暗与暖金天光反射（低对比、通透不脏）
	float tone = vnoise(ps * 0.42 + vec2(9.0, 2.0)) - 0.5;
	col *= 1.0 + 0.085 * tone * smoothstep(0.35, 1.15, dd);
	col += vec3(0.024, 0.028, 0.015) * smoothstep(0.50, 0.86, vnoise(ps * 0.28 + vec2(5.0, 14.0))) * smoothstep(0.30, 0.95, dd);

	// 贴岸浅水反光（连续平滑，无硬边；幅度克制，避免霓虹光圈）
	float sdp = max(field - 0.5, 0.0) * 32.0;
	float sw = 1.0 - smoothstep(0.3, 2.3, sdp + (vnoise(ps * 4.2 + vec2(3.0, 9.0)) - 0.5) * 1.4);
	col = mix(col, vec3(0.74, 0.970, 0.940), sw * 0.34);

	// —— 柔和拍岸蕾丝白沫：连续 vnoise 波形呼吸 + smoothstep 柔化内外缘 ——
	float phase = vnoise(ps * 0.50 + vec2(4.0, 9.0));
	float lap = 0.5 + 0.5 * sin(t * 1.35 + phase * 6.2832);
	float reach = 0.85 + 2.9 * lap;
	// 多频连续噪声形成蕾丝状不规则前缘
	float fn = vnoise(ps * 3.1 + vec2(13.0, 7.0) + vec2(t * 0.06, -t * 0.02)) * 0.62 + vnoise(ps * 7.3 + vec2(2.0, 5.0)) * 0.38;
	float fe = reach + (fn - 0.5) * 2.9;
	float foam = 1.0 - smoothstep(fe - 0.85, fe + 0.85, sdp);
	// 泡沫内部的细纱孔洞：让白沫像蕾丝一样通透呼吸
	float lace = smoothstep(0.32, 0.62, vnoise(ps * 5.2 + vec2(7.0, 19.0)));
	foam *= mix(0.72, 1.0, lace);
	// 浪尖内圈更白更亮（连续渐变）
	float core = 1.0 - smoothstep(0.35, 1.25 + 0.5 * lap, sdp);
	vec3 foam_col = mix(vec3(0.88, 0.975, 0.985), vec3(0.995, 1.0, 1.0), clamp(core + 0.25 * lap, 0.0, 1.0));
	col = mix(col, foam_col, clamp(foam, 0.0, 1.0) * 0.92);

	// —— 近景表层微像素点缀（权重克制柔和，远景 / 标准画质自动淡出） ——
	if (fine > 0.01) {
		// 浪前零星细碎亮沫：柔圆微点，随波峰推进出现
		vec2 mid = floor(mp / vec2(2.0, 2.0));
		vec2 ml = mod(mp, vec2(2.0, 2.0));
		float sh = noise_at(mid + vec2(31.0, 17.0));
		vec2 spos = vec2(1.0) + (vec2(noise_at(mid + vec2(5.0, 9.0)), noise_at(mid + vec2(27.0, 3.0))) - 0.5) * 1.2;
		float d = smoothstep(0.95, 0.15, length(ml - spos));
		float zone = smoothstep(fe - 1.6, fe + 0.2, sdp) * (1.0 - smoothstep(fe + 1.0, fe + 3.2, sdp));
		col = mix(col, vec3(0.94, 0.99, 0.99), d * smoothstep(0.52, 0.82, sh) * zone * smoothstep(0.25, 0.75, lap) * 0.80 * fine);
		// 细碎波光星点：柔圆星芒稀疏错峰闪烁（约 0.2 格一颗候选，克制不噪）
		vec2 sc = floor(mp / vec2(12.0, 12.0));
		vec2 sl = mod(mp, vec2(12.0, 12.0));
		float sk = noise_at(sc + vec2(5.0, 19.0));
		vec2 kpos = vec2(6.0) + (vec2(noise_at(sc + vec2(23.0, 3.0)), noise_at(sc + vec2(43.0, 31.0))) - 0.5) * 5.6;
		vec2 kd = sl - kpos;
		float star = smoothstep(2.10, 0.20, abs(kd.x) + abs(kd.y) * 1.7) * 0.55 + smoothstep(2.20, 0.10, length(kd));
		float stw = 0.5 + 0.5 * sin(t * (1.05 + sk * 1.3) + sk * 47.0);
		float spark = star * smoothstep(0.82, 0.94, sk) * smoothstep(0.62, 1.0, stw) * smoothstep(0.8, 3.2, sdp);
		col += vec3(0.56, 0.86, 0.88) * spark * 0.46 * fine;
		// 缓慢流动的柔和水波光带：大尺度横向舒展的柔光波纹（连续软边，绝不形成小圈斑纹）
		float band_n = vnoise(vec2(ps.x * 0.26 + t * 0.045, ps.y * 0.72 - t * 0.032) + vec2(4.0, 9.0)) * 0.62 + vnoise(ps * 0.22 + vec2(t * 0.020, 1.0)) * 0.38;
		float crest_line = smoothstep(0.56, 0.70, band_n) * (1.0 - smoothstep(0.76, 0.92, band_n));
		col += vec3(0.070, 0.125, 0.130) * crest_line * smoothstep(1.0, 3.6, sdp) * 0.22 * (0.5 + 0.5 * fine);
	}
	return col;
}

// 判断颜色是否像海面（世界画里的青色浅滩 / 靛色深海）：雪的白蓝与草地的黄绿不会被误判
float sea_score(vec3 c) {
	float bg_ratio = c.b / max(c.g, 0.05);
	float rg_ratio = c.r / max(c.g, 0.05);
	float cool = max(1.0 - smoothstep(1.03, 1.10, bg_ratio), 1.0 - smoothstep(0.62, 0.74, rg_ratio));
	float teal = smoothstep(0.42, 0.52, c.b) * smoothstep(0.05, 0.11, c.b - c.r) * cool;
	float navy = (1.0 - smoothstep(0.10, 0.20, c.r)) * (1.0 - smoothstep(0.28, 0.40, c.g)) * smoothstep(0.17, 0.25, c.b) * smoothstep(0.02, 0.10, c.b - c.g);
	return clamp(max(teal, navy), 0.0, 1.0);
}

// 世界画海岸边的泛白浅滩 / 浪花像素（淡青白、淡黄白）：在陆地格内视作海面残边一并替换
float rim_pale(vec3 c) {
	float bg = c.b / max(c.g, 0.05);
	float mn = min(c.g, c.b);
	return smoothstep(0.44, 0.56, mn) * smoothstep(0.70, 0.82, c.g) * smoothstep(0.012, 0.05, c.g - c.r) * (1.0 - smoothstep(0.985, 1.03, bg));
}

// ---------------------------------------------------------------------------
// 提瓦特「原神色盘」：把世界画里偏黄 / 偏灰的底色重映射为通透柔和的幻想色温
// ---------------------------------------------------------------------------
// 蒙德 / 常规草地：柔和清透的薄荷翡翠绿（微青冷影 → 薄荷中调 → 暖阳奶油黄高光）
vec3 tw_grass(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cool = vec3(0.330, 0.640, 0.480);
	vec3 mid  = vec3(0.460, 0.770, 0.505);
	vec3 sun  = vec3(0.665, 0.850, 0.545);
	vec3 warm = vec3(0.855, 0.910, 0.665);
	vec3 r = mix(cool, mid, smoothstep(0.40, 0.62, l));
	r = mix(r, sun, smoothstep(0.64, 0.80, l));
	r = mix(r, warm, smoothstep(0.82, 0.95, l));
	return mix(c, r * (0.89 + 0.23 * l), 0.68);
}

// 璃月 / 须弥林地与丘陵：温润青绿山水调 + 淡金秋意微晕
vec3 tw_forest(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cool = vec3(0.140, 0.395, 0.355);
	vec3 mid  = vec3(0.235, 0.545, 0.425);
	vec3 lit  = vec3(0.520, 0.745, 0.460);
	vec3 gold = vec3(0.865, 0.825, 0.490);
	vec3 r = mix(cool, mid, smoothstep(0.24, 0.42, l));
	r = mix(r, lit, smoothstep(0.44, 0.60, l));
	r = mix(r, gold, smoothstep(0.62, 0.82, l));
	return mix(c, r * (0.86 + 0.30 * l), 0.74);
}

// 至冬雪原：纯净暖白雪面 + 通透冰晶天青阴影
vec3 tw_snow(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 shade = vec3(0.620, 0.795, 0.950);
	vec3 mid   = vec3(0.840, 0.915, 0.985);
	vec3 lit   = vec3(0.990, 0.985, 0.965);
	vec3 r = mix(shade, mid, smoothstep(0.54, 0.74, l));
	r = mix(r, lit, smoothstep(0.78, 0.90, l));
	return mix(c, r * (0.95 + 0.09 * l), 0.72);
}

// 须弥 / 纳塔沙漠：干净暖杏金与香槟沙色
vec3 tw_desert(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cool = vec3(0.860, 0.665, 0.485);
	vec3 mid  = vec3(0.955, 0.805, 0.600);
	vec3 lit  = vec3(1.000, 0.930, 0.780);
	vec3 r = mix(cool, mid, smoothstep(0.50, 0.70, l));
	r = mix(r, lit, smoothstep(0.76, 0.90, l));
	return mix(c, r * (0.94 + 0.10 * l), 0.70);
}

// ---------------------------------------------------------------------------
// 陆地：全部为平滑渐变 + 柔光浮雕；微像素点缀只作表层轻叠
// ---------------------------------------------------------------------------
vec3 land_grass(vec3 base, vec2 ps, vec2 mp, float fine, float det) {
	vec3 g = tw_grass(base);
	// 草甸大块柔和光影：暖阳金绿高地 ↔ 微青背光洼地（连续平滑渐变，干净宽广有呼吸感）
	float n1 = vnoise(ps * 0.42 + vec2(3.0, 8.0));
	float n2 = vnoise(ps * 0.31 + vec2(11.0, 4.0));
	float sunp = smoothstep(0.46, 0.82, n1 * 0.62 + n2 * 0.38);
	float coolp = smoothstep(0.54, 0.18, n1 * 0.58 + (1.0 - n2) * 0.42);
	g = mix(g, g * vec3(0.865, 0.955, 1.035), coolp * 0.62);
	g = mix(g, g + vec3(0.060, 0.052, 0.010), sunp * 0.52);
	g *= 0.965 + 0.07 * smoothstep(0.30, 0.72, vnoise(ps * 0.55 + vec2(7.0, 2.0)));
	if (fine > 0.01) {
		// 极细草粒：每微像素格最多一颗柔圆小点（暖亮 / 微青暗），克制叠加
		vec2 mid = floor(mp);
		vec2 mh = vec2(noise_at(mid + vec2(2.0, 6.0)), noise_at(mid + vec2(37.0, 14.0)));
		float d = micro_dot(mp, (mh - 0.5) * 0.36);
		float tone = noise_at(mid + vec2(61.0, 23.0));
		g += vec3(0.052, 0.064, 0.018) * d * smoothstep(0.70, 0.92, tone) * fine * 0.55;
		g -= vec3(0.036, 0.032, 0.020) * d * smoothstep(0.26, 0.06, tone) * fine * 0.50;
		// 纤细草簇：4×3 微像素小块里的一两根柔边草叶（顶端渐隐，根部微青）
		vec2 tcell = floor(mp / vec2(4.0, 3.0));
		vec2 tl = mod(mp, vec2(4.0, 3.0));
		float th = noise_at(tcell + vec2(11.0, 5.0));
		if (th > 0.60) {
			vec2 q = (tl - vec2(1.5, 2.6)) / vec2(4.0, 3.0);   // 草根在格底中央，叶尖向上
			float sway = (fract(th * 17.3) - 0.5) * 0.07;
			float blade = smoothstep(0.15, 0.025, abs(q.x) + max(q.y + 0.16, 0.0) * 0.20) * smoothstep(0.50, -0.42, q.y);
			float blade2 = smoothstep(0.12, 0.02, abs(q.x - 0.14 - sway) + max(q.y + 0.10, 0.0) * 0.26) * smoothstep(0.30, -0.22, q.y) * smoothstep(0.80, 0.92, th);
			blade = max(blade, blade2);
			g += vec3(0.075, 0.085, 0.022) * blade * (0.42 + 0.58 * fine) * 0.85;
			g -= vec3(0.040, 0.034, 0.026) * smoothstep(0.20, 0.0, abs(q.x)) * smoothstep(-0.02, 0.44, q.y) * 0.70;
		}
		// 极小野花：暖白 / 淡天蓝 / 鹅黄（柔边圆点 + 偶带花茎暗点，纤细克制）
		vec2 fcell = floor(mp / vec2(7.0, 6.0));
		vec2 fl = mod(mp, vec2(7.0, 6.0));
		float fh = noise_at(fcell + vec2(51.0, 23.0));
		if (fh > 0.918) {
			float kind = fract(fh * 37.13);
			vec3 fc = kind < 0.40 ? vec3(1.0, 0.975, 0.885) : (kind < 0.72 ? vec3(0.72, 0.890, 1.0) : vec3(1.0, 0.920, 0.600));
			vec2 fpos = vec2(3.5 + (fract(fh * 13.7) - 0.5) * 1.5, 2.7 + (fract(fh * 29.3) - 0.5) * 1.3);
			float bloom = smoothstep(1.25, 0.35, length(fl - fpos));
			float stem = smoothstep(0.70, 0.15, abs(fl.x - fpos.x)) * smoothstep(4.9, 3.4, fl.y) * step(fpos.y + 0.5, fl.y);
			g = mix(g, g * vec3(0.80, 0.84, 0.86), stem * 0.34 * fine);
			g = mix(g, fc, bloom * (0.55 + 0.40 * fine));
		}
	}
	return g;
}

vec3 land_forest(vec3 base, vec2 ps, vec2 mp, float fine, float det) {
	vec3 b = tw_forest(base);
	// 连绵树冠起伏：连续双频高度场 → 柔滑的受光淡金绿 ↔ 背光青翠渐变
	vec2 q = ps * 0.95 + vec2(5.3, 2.1);
	float h0 = vnoise(q) * 0.62 + vnoise(q * 2.35 + vec2(7.0, 3.0)) * 0.38;
	vec2 qs = q + vec2(0.115, 0.115);
	float hs = vnoise(qs) * 0.62 + vnoise(qs * 2.35 + vec2(7.0, 3.0)) * 0.38;
	float tone = clamp((hs - h0) * 4.2 + 0.5, 0.0, 1.0);
	float lit = smoothstep(0.46, 0.88, tone);
	float dark = smoothstep(0.46, 0.10, tone);
	// 树冠团块体积感：舒展的大尺度云团状起伏，高处受光更暖，低处更青
	float crown = vnoise(q * 1.25 + vec2(2.0, 11.0)) * 0.60 + vnoise(q * 2.60 + vec2(13.0, 4.0)) * 0.40;
	float vol = smoothstep(0.26, 0.78, crown);
	vec3 darkc = b * vec3(0.72, 0.86, 0.94);
	vec3 midc = b * vec3(0.95, 1.00, 0.98);
	vec3 litc = b * vec3(1.15, 1.11, 0.92) + vec3(0.026, 0.030, 0.0);
	vec3 g = mix(darkc, midc, smoothstep(0.10, 0.52, vol * 0.55 + tone * 0.45));
	g = mix(g, litc, lit * (0.45 + 0.40 * vol));
	g = mix(g, darkc, dark * 0.62);
	if (fine > 0.01) {
		// 细碎叶簇微光点（柔圆小点，替代硬块叶片）
		vec2 mid = floor(mp);
		float dh = noise_at(mid + vec2(29.0, 41.0));
		float dot_ = micro_dot(mp, (vec2(noise_at(mid + vec2(5.0, 3.0)), noise_at(mid + vec2(9.0, 17.0))) - 0.5) * 0.34);
		g += vec3(0.064, 0.078, 0.022) * dot_ * smoothstep(0.56, 0.80, dh) * fine * 0.60;
		g -= vec3(0.048, 0.058, 0.030) * dot_ * smoothstep(0.44, 0.18, dh) * fine * 0.55;
		// 极少数淡金 / 暖白小花与秋叶微晕
		vec2 fcell = floor(mp / vec2(7.0, 6.0));
		vec2 fl = mod(mp, vec2(7.0, 6.0));
		float fh = noise_at(fcell + vec2(83.0, 17.0));
		if (fh > 0.935) {
			vec3 fc = mix(vec3(1.0, 0.875, 0.52), vec3(1.0, 0.955, 0.82), step(0.52, fract(fh * 19.0)));
			vec2 fpos = vec2(3.5 + (fract(fh * 11.3) - 0.5) * 1.6, 3.0 + (fract(fh * 23.7) - 0.5) * 1.4);
			g = mix(g, fc, smoothstep(1.20, 0.30, length(fl - fpos)) * 0.85);
		}
	}
	// 树下苔地微光（青绿山水间的一点淡金秋意与苔绿）
	float moss = smoothstep(0.60, 0.90, vnoise(ps * 0.62 + vec2(12.0, 3.0)));
	g = mix(g, g * vec3(0.94, 1.035, 0.975) + vec3(0.016, 0.024, 0.006), moss * 0.38);
	return g;
}

vec3 land_snow(vec3 base, vec2 ps, vec2 mp, float t, float fine, float det) {
	vec3 b = tw_snow(base);
	vec3 ice = vec3(0.560, 0.770, 0.955);
	// 雪丘起伏：平滑渐变（冰晶天青雪影 ↔ 暖白雪脊）
	vec2 q = ps * 0.92 + vec2(2.7, 8.4);
	float h0 = vnoise(q) * 0.68 + vnoise(q * 2.1 + vec2(3.0, 5.0)) * 0.32;
	vec2 qs = q + vec2(0.145, 0.145);
	float hs = vnoise(qs) * 0.68 + vnoise(qs * 2.1 + vec2(3.0, 5.0)) * 0.32;
	float tone = clamp((hs - h0) * 3.8 + 0.5, 0.0, 1.0);
	float lit = smoothstep(0.50, 0.88, tone);
	float shade = smoothstep(0.46, 0.12, tone);
	vec3 g = mix(b, mix(b, ice, 0.52), shade * 0.85);
	g = mix(g, mix(b, vec3(1.0, 0.985, 0.955), 0.70), lit * 0.90);
	// 极淡极光冷辉：缓慢流转的青绿 / 淡紫薄纱（压在雪面高光上，极克制）
	float au = vnoise(vec2(ps.x * 0.42 + t * 0.035, ps.y * 0.90 - ps.x * 0.22 + t * 0.012) + vec2(9.0, 3.0));
	float au2 = vnoise(vec2(ps.x * 0.30 - t * 0.025, ps.y * 0.65 + ps.x * 0.15) + vec2(2.0, 14.0));
	float aurora = smoothstep(0.48, 0.86, au) * (0.45 + 0.55 * smoothstep(0.40, 0.80, au2));
	vec3 aurocol = mix(vec3(0.48, 0.93, 0.86), vec3(0.72, 0.78, 1.0), smoothstep(0.30, 0.80, au2));
	g = mix(g, clamp(g + aurocol * 0.085, 0.0, 1.0), aurora * 0.55 * (0.45 + 0.55 * det));
	// 细长柔边风纹（平滑渐变，无硬边）
	vec2 wq = vec2(ps.x * 0.85 + ps.y * 0.50, ps.y * 5.2 - ps.x * 0.65 + 0.30 * sin(ps.x * 5.5 + ps.y * 1.8));
	float gust = smoothstep(0.46, 0.72, vnoise(ps * 0.55 + vec2(7.0, 2.0)));
	float wa = smoothstep(0.66, 0.86, vnoise(wq + vec2(4.0, 1.0))) * gust;
	float wb = smoothstep(0.66, 0.86, vnoise(wq + vec2(4.0, 0.46))) * gust;
	float ww = 0.45 + 0.55 * det;
	g += vec3(0.036, 0.040, 0.034) * wa * ww;
	g = mix(g, g * vec3(0.88, 0.94, 1.0), clamp(wb - wa, 0.0, 1.0) * ww);
	if (fine > 0.01) {
		// 微弱柔和雪晶闪光（柔圆微光点，缓慢明灭，干冷静谧）
		vec2 sc = floor(mp / vec2(3.0, 3.0));
		vec2 sl = mod(mp, vec2(3.0, 3.0));
		float sh = noise_at(sc + vec2(77.0, 13.0));
		vec2 spos = vec2(1.5) + (vec2(noise_at(sc + vec2(19.0, 4.0)), noise_at(sc + vec2(43.0, 29.0))) - 0.5) * 2.0;
		float d = smoothstep(1.30, 0.25, length(sl - spos));
		float twk = 0.5 + 0.5 * sin(t * (1.2 + sh * 1.3) + sh * 60.0);
		float spark = d * smoothstep(0.64, 0.90, sh) * smoothstep(0.55, 1.0, twk);
		// 柔光十字星芒（极细横竖闪线）
		vec2 sd = sl - spos;
		float cross_ = smoothstep(1.25, 0.05, abs(sd.x) + abs(sd.y) * 4.0) + smoothstep(1.25, 0.05, abs(sd.y) + abs(sd.x) * 4.0);
		g += vec3(0.30, 0.34, 0.34) * spark * (0.75 + 0.45 * cross_) * fine;
	}
	return g;
}

vec3 land_desert(vec3 base, vec2 ps, vec2 mp, float fine, float det) {
	vec3 b = tw_desert(base);
	// 流沙波脊：大波长弯曲相位场，连续余弦光照 → 丝绸般顺滑的暖杏背坡 / 香槟金受光坡 / 奶白沙脊
	vec2 q = ps;
	q.x += 0.42 * sin(ps.y * 1.45 + 0.6) + 0.46 * (vnoise(ps * 0.55 + vec2(1.0, 2.0)) - 0.5);
	q.y += 0.30 * sin(ps.x * 1.25 + 1.9) + 0.46 * (vnoise(ps * 0.55 + vec2(7.0, 3.0)) - 0.5);
	float ph = q.x * 1.05 + q.y * 1.50 + (vnoise(ps * 0.42 + vec2(4.0, 6.0)) - 0.5) * 1.4;
	float lit = cos(ph);
	float sheen = 0.80 + 0.20 * vnoise(ps * 0.50 + vec2(9.0, 2.0));
	float crest = smoothstep(-0.10, 0.82, lit);
	float lee = smoothstep(0.12, -0.82, lit);
	float hi = smoothstep(0.60, 0.98, lit);
	float deep = smoothstep(-0.62, -0.98, lit);
	vec3 g = b;
	g = mix(g, b * vec3(0.905, 0.800, 0.705), lee * 0.82);                // 背坡暖杏（干净暖调）
	g = mix(g, b * vec3(0.865, 0.755, 0.660), deep * 0.30);                // 波谷香槟棕（极克制，不发灰）
	g = mix(g, mix(b, vec3(1.0, 0.930, 0.760), 0.68), crest * sheen * 0.92);   // 香槟金受光坡
	g = mix(g, vec3(1.0, 0.975, 0.885), hi * 0.50 * sheen);                  // 奶白沙脊
	if (fine > 0.01) {
		// 极轻的细沙微粒（柔圆微点，几乎不可见，仅近景质感）
		vec2 mid = floor(mp);
		float sh = noise_at(mid + vec2(9.0, 2.0));
		float d = micro_dot(mp, (vec2(noise_at(mid + vec2(3.0, 8.0)), noise_at(mid + vec2(21.0, 5.0))) - 0.5) * 0.40);
		g += vec3(0.050, 0.040, 0.018) * d * (smoothstep(0.76, 0.94, sh) - smoothstep(0.24, 0.06, sh)) * 0.26 * fine * det;
	}
	return g;
}

// 山脉掩码的双线性插值（0..1，连续且一阶平滑：smoothstep 插值因子消除格边折痕）
float mtn_field(vec2 q, vec2 size) {
	vec2 base = floor(q - 0.5);
	vec2 f = fract(q - 0.5);
	f = f * f * (3.0 - 2.0 * f);
	float a = step(5.5, cell_code(base, size));
	float b = step(5.5, cell_code(base + vec2(1.0, 0.0), size));
	float c = step(5.5, cell_code(base + vec2(0.0, 1.0), size));
	float d = step(5.5, cell_code(base + vec2(1.0, 1.0), size));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 山体高度：山块包络 × 舒展的丘陵 / 山脊（连续高度场，供平滑坡度光照使用）
float mtn_height(vec2 q, vec2 size) {
	float env = smoothstep(0.16, 0.90, mtn_field(q, size));
	// 沿东北—西南向大幅拉伸的脊线坐标系（长脊线、少碎圈）
	vec2 r = vec2(q.x * 0.80 - q.y * 0.60, q.x * 0.60 + q.y * 0.80);
	float h1 = vnoise(vec2(r.x * 0.36, r.y * 0.80) + vec2(4.0, 9.0));
	float h2 = vnoise(vec2(r.x * 0.82, r.y * 1.85) + vec2(17.0, 3.0));
	float ridge = 1.0 - abs(2.0 * vnoise(vec2(r.x * 0.42, r.y * 1.12) + vec2(8.0, 2.0)) - 1.0);
	float hill = 0.50 * h1 + 0.08 * h2 + 0.42 * ridge;
	return env * (0.24 + 0.76 * hill);
}

vec3 land_mountain(vec3 base, vec3 art, vec2 ps, vec2 size, vec2 mp, float fine, float det, bool frost) {
	// 连续高度场 + 有限差分求平滑坡度 → 左上暖金受光面 ↔ 右下清透靛青背光面渐变（无 floor 硬阶梯）
	float eps = 0.11;
	float H = mtn_height(ps, size);
	float Hx = mtn_height(ps + vec2(eps, 0.0), size);
	float Hy = mtn_height(ps + vec2(0.0, eps), size);
	float facing = clamp((Hx + Hy - 2.0 * H) * 3.6 / eps * 0.5, -1.0, 1.0);
	float lit = smoothstep(0.02, 0.66, facing);
	float shade = smoothstep(-0.02, -0.66, facing);
	// 岩石底色：取原画明暗但略去饱和，高处更暖更亮，低处偏冷
	vec3 rock = mix(base, vec3(dot(art, vec3(0.299, 0.587, 0.114))), 0.42);
	rock *= mix(vec3(0.92, 0.96, 1.02), vec3(1.10, 1.05, 0.96), smoothstep(0.18, 0.92, H));
	// 山脚处向原画底色柔和过渡（与相邻草地 / 林地水彩般衔接，不出现硬切山影）
	rock = mix(base, rock, smoothstep(0.0, 0.30, H) * 0.86 + 0.14);
	vec3 warm = frost ? vec3(0.990, 0.985, 0.975) : vec3(0.995, 0.935, 0.800);
	vec3 cool = frost ? vec3(0.360, 0.550, 0.800) : vec3(0.260, 0.420, 0.580);
	float relief = smoothstep(0.04, 0.30, H);
	vec3 g = mix(rock, mix(rock, warm, 0.46), lit * 0.88 * relief);
	g = mix(g, mix(rock, cool, 0.56), shade * 0.90 * relief);
	// 极轻微的柔边脊线高光与山谷冷影（连续脊线场，无硬边）
	vec2 r = vec2(ps.x * 0.80 - ps.y * 0.60, ps.x * 0.60 + ps.y * 0.80);
	float ridge = 1.0 - abs(2.0 * vnoise(vec2(r.x * 0.42, r.y * 1.12) + vec2(8.0, 2.0)) - 1.0);
	float ridge_hi = smoothstep(0.60, 0.95, ridge) * lit;
	float valley = smoothstep(0.42, 0.06, ridge) * shade;
	vec3 rim_lit = frost ? vec3(1.0, 0.995, 0.970) : vec3(1.0, 0.955, 0.840);
	vec3 rim_dark = frost ? vec3(0.240, 0.420, 0.680) : vec3(0.180, 0.300, 0.440);
	g = mix(g, rim_lit, ridge_hi * 0.42);
	g = mix(g, rim_dark, valley * 0.34);
	// 高处空气透视：远山高处融入一点天青薄光，更通透
	g = mix(g, g + vec3(0.020, 0.034, 0.040), smoothstep(0.55, 1.0, H) * 0.55);
	return g;
}

// ---------------------------------------------------------------------------
// 陆地合成：2×2 群系权重线性混合 + 海岸海面残边修正 + 湿润水线
// ---------------------------------------------------------------------------
vec3 land_tint(vec2 ps, vec2 wp, vec2 mp, float field, float fine, float det, float t, vec2 size, vec3 src_col, bool frost) {
	float wg, wf, ws, wd, wm;
	biome_weights(ps, size, wg, wf, ws, wd, wm);
	// 原画采样（沿有机海岸坐标，13 点宽半径柔化：把手绘海岸的方块笔触晕染成自然水彩渐变；不做硬量化截断）
	vec2 puv = (wp + vec2(vnoise(ps * 2.1 + vec2(2.0, 7.0)) - 0.5, vnoise(ps * 2.1 + vec2(9.0, 3.0)) - 0.5) * 0.10) / size;
	vec2 b1 = vec2(0.55) / size;
	vec2 b2 = vec2(1.10) / size;
	vec2 bd = vec2(0.78) / size;
	vec3 art = texture(seabed, puv).rgb * 2.0
		+ texture(seabed, puv + vec2(b1.x, 0.0)).rgb + texture(seabed, puv - vec2(b1.x, 0.0)).rgb
		+ texture(seabed, puv + vec2(0.0, b1.y)).rgb + texture(seabed, puv - vec2(0.0, b1.y)).rgb
		+ (texture(seabed, puv + vec2(b2.x, 0.0)).rgb + texture(seabed, puv - vec2(b2.x, 0.0)).rgb
		+ texture(seabed, puv + vec2(0.0, b2.y)).rgb + texture(seabed, puv - vec2(0.0, b2.y)).rgb) * 0.72
		+ (texture(seabed, puv + vec2(bd.x, bd.y)).rgb + texture(seabed, puv + vec2(bd.x, -bd.y)).rgb
		+ texture(seabed, puv + vec2(-bd.x, bd.y)).rgb + texture(seabed, puv + vec2(-bd.x, -bd.y)).rgb) * 0.85;
	art /= 12.28;
	// 世界画与导航掩码错位时，落在陆地格里的青色海面 / 泛白浪花残边，替换为加权陆侧底色（按 2×2 群系权重平滑过渡）
	float seaish = clamp(max(sea_score(art), rim_pale(art)), 0.0, 1.0);
	vec3 fb_snow = frost ? vec3(0.88, 0.92, 0.97) : vec3(0.70, 0.83, 0.93);
	vec3 fb_mtn = frost ? vec3(0.80, 0.85, 0.90) : vec3(0.66, 0.67, 0.64);
	vec3 fb = vec3(0.50, 0.76, 0.52) * wg + vec3(0.30, 0.58, 0.43) * wf + fb_snow * ws + vec3(0.95, 0.82, 0.62) * wd + fb_mtn * wm;
	art = mix(art, fb, seaish);
	vec3 src = mix(src_col, fb, seaish);
	vec3 base = mix(src, art, 0.82);   // 完整平滑色彩精度，无 floor 量化

	// 只对权重 > 0.005 的群系求值并线性混合（绝大多数像素仅 1–2 个群系）
	vec3 ground = vec3(0.0);
	float wsum = 0.0;
	if (wg > 0.005) { ground += land_grass(base, ps, mp, fine, det) * wg; wsum += wg; }
	if (wf > 0.005) { ground += land_forest(base, ps, mp, fine, det) * wf; wsum += wf; }
	if (ws > 0.005) { ground += land_snow(base, ps, mp, t, fine, det) * ws; wsum += ws; }
	if (wd > 0.005) { ground += land_desert(base, ps, mp, fine, det) * wd; wsum += wd; }
	if (wm > 0.005) { ground += land_mountain(base, art, ps, size, mp, fine, det, frost) * wm; wsum += wm; }
	ground /= max(wsum, 0.0001);

	// 紧贴海岸的湿润水线（清透微青，与浅滩柔滑衔接）
	float dl = max(0.5 - field, 0.0) * 16.0;
	float wn = vnoise(ps * 6.0 + vec2(9.0, 4.0));
	float wet = 1.0 - smoothstep(0.5, 3.2, dl + (wn - 0.5) * 1.8);
	ground = mix(ground, ground * vec3(0.80, 0.87, 0.91), wet * 0.60);

	// 陆地过渡：由原画平滑淡入程序化地貌
	return mix(base, ground, smoothstep(0.50, 1.30, magnification));
}

// ---------------------------------------------------------------------------
// 史诗云影：两层极低频斜向行波叠出柔和通透的大尺度云团（边缘完全柔滑渐变）
// 东西方向采用整数倍频 → 世界首尾循环无缝；相位随时间缓慢斜向漂移
// ---------------------------------------------------------------------------
float cloud_layer(vec2 uv, float t, float seed) {
	float ph = t * 0.010;
	float n = 0.0;
	n += 0.44 * sin(6.2831853 * (uv.x * 2.0 + uv.y * 1.15) - ph * 2.4 + seed);
	n += 0.30 * sin(6.2831853 * (uv.x * 3.0 - uv.y * 2.10) + ph * 3.1 + seed * 1.9 + 1.7);
	n += 0.20 * sin(6.2831853 * (uv.x * 5.0 + uv.y * 3.40) - ph * 4.6 + seed * 2.7 + 0.4);
	n += 0.14 * sin(6.2831853 * (uv.x * 7.0 - uv.y * 4.60) + ph * 6.0 + seed * 3.3 + 3.9);
	n += 0.09 * sin(6.2831853 * (uv.x * 11.0 + uv.y * 7.30) - ph * 8.3 + seed * 4.1 + 2.6);
	return n;
}

// ---------------------------------------------------------------------------
void fragment() {
	vec4 albedo = texture(TEXTURE, UV);
	vec2 size = vec2(textureSize(nav, 0));
	if (magnification > 0.09) {
		float mag = magnification;
		float det = clamp(detail_level, 0.0, 1.0);
		float fine = smoothstep(0.45, 0.72, mag) * det;
		vec2 ps = UV * size;                       // 连续平滑世界坐标（格）
		vec2 wp = organic_warp(ps);                // 有机扭曲坐标（海岸 / 群系 / 海深共用）
		float field = shore_field(wp, size);       // 连续海岸场：0.5 等值线即海岸线
		// 表层微像素坐标（仅草尖 / 野花 / 浪花微沫 / 波光 / 雪晶使用）
		vec2 mp = ps * mix(24.0, 56.0, fine);
		float t = elapsed_time;
		bool frost = UV.y < 0.233 || (UV.y < 0.37 && UV.x < 0.45);

		// 水陆无缝柔和过渡：海岸线窄过渡带（中近景窄、远景略柔）平滑混合，不再一刀切
		float cb = mix(0.034, 0.022, smoothstep(0.09, 0.58, mag));
		float water_mix = smoothstep(0.5 - cb, 0.5 + cb, field);
		vec3 tint = vec3(0.0);
		if (water_mix < 0.999) {
			tint += land_tint(ps, wp, mp, field, fine, det, t, size, albedo.rgb, frost) * (1.0 - water_mix);
		}
		if (water_mix > 0.001) {
			tint += sea_color(wp, ps, mp, size, field, t, fine, det) * water_mix;
		}

		// ============================ 史诗云影（精致画质） ============================
		if (det > 0.5) {
			float c1 = cloud_layer(UV, t, 0.6);
			float c2 = cloud_layer(UV + vec2(0.31, 0.17), t, 2.9);
			float cm = c1 * 0.62 + c2 * 0.38;
			float shade = smoothstep(0.10, 0.56, cm);
			float sunny = smoothstep(0.02, -0.46, cm);
			float ca = smoothstep(0.20, 0.52, mag);
			// 云影：压暗 7%–10% 并微偏清冷天青；阳光处微提约 3% 暖金
			tint *= 1.0 - 0.095 * shade * ca;
			tint += vec3(0.006, 0.022, 0.042) * shade * ca;
			tint *= 1.0 + vec3(0.038, 0.028, 0.006) * sunny * ca;
		}

		albedo.rgb = mix(albedo.rgb, tint, smoothstep(0.09, 0.41, mag));
	}
	COLOR = albedo;
}
