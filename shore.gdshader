shader_type canvas_item;
render_mode unshaded;

// 精细像素地形 / 水体着色器（GL Compatibility）
// - 远景（magnification <= 0.09）保持 world.png 原画；中景平滑过渡到程序化色带
// - 中近景（magnification > 0.45）按 detail_level 将子像素网格由 16 档平滑升到 32 档
// - 统一以左上为光源：山脉 / 林地 / 雪丘 / 沙丘 / 海面波光共享同一光照方向
uniform sampler2D nav : filter_nearest, repeat_disable;
uniform sampler2D seabed : filter_linear, repeat_disable;
uniform float magnification;
uniform float elapsed_time = 0.0;
uniform float detail_level = 1.0;

// ---------------------------------------------------------------------------
// 基础噪声与有序抖动
// ---------------------------------------------------------------------------
float noise_at(vec2 id) {
	vec3 v = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

// 平滑值噪声（给起伏 / 沙丘 / 树冠等有机曲线用）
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

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

// Bayer 4×4 有序抖动阈值，取值 {0, 1/16, ..., 15/16}
float bayer4(vec2 a) {
	return bayer2(a * 0.5) * 0.25 + bayer2(a);
}

// 色带过渡：dither=1 时为像素点阵抖动，dither=0 时为平滑过渡
float band_step(float x, float threshold, float width, float bayer, float dither) {
	float v = clamp((x - threshold) / width + 0.5, 0.0, 1.0);
	return mix(smoothstep(0.0, 1.0, v), step(bayer, v), dither);
}

// ---------------------------------------------------------------------------
// 导航掩码查询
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

// ---------------------------------------------------------------------------
// 海面：多阶色带 + 拍岸白沫 + 波光微点
// ---------------------------------------------------------------------------
vec3 sea_color(vec2 p, vec2 cell, vec2 size, float field, vec2 gp, vec2 hp, float t, float near, float bayer, float dither) {
	// 5×5 邻域求到最近陆地格心的距离，得到环绕海岸 / 岛屿 / 河湖的多阶浅滩色带
	float dmin = 4.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			if (water(c, size) < 0.5) {
				vec2 dv = p - (c + 0.5);
				dmin = min(dmin, sqrt(dv.x * dv.x + dv.y * dv.y));
			}
		}
	}
	// 离岸距离（格）：岸线为 0，一格外的格心约 0.5；超过 2.0 后并入深海
	float dist = clamp(max(field, dmin) - 0.5, 0.0, 2.0);
	float wob = (vnoise(p * 0.43 + vec2(17.0, 5.0)) - 0.5) * 0.18;
	float dd = clamp(dist + wob, 0.0, 2.0);

	// 浅滩 → 翡翠青 → 碧蓝 → 湛蓝 → 深海蓝 → 深海靛
	vec3 col = vec3(0.58, 0.94, 0.89);
	col = mix(col, vec3(0.155, 0.82, 0.755), band_step(dd, 0.13, 0.10, bayer, dither));
	col = mix(col, vec3(0.075, 0.645, 0.80), band_step(dd, 0.45, 0.16, bayer, dither));
	col = mix(col, vec3(0.055, 0.495, 0.70), band_step(dd, 0.88, 0.18, bayer, dither));
	col = mix(col, vec3(0.040, 0.335, 0.56), band_step(dd, 1.32, 0.18, bayer, dither));
	col = mix(col, vec3(0.027, 0.205, 0.395), band_step(dd, 1.78, 0.18, bayer, dither));

	// 深海大尺度微调，避免大片死板纯色
	float tone = vnoise(p * 0.55 + vec2(9.0, 2.0)) - 0.5;
	col *= 1.0 + 0.09 * tone * smoothstep(0.35, 1.2, dd);

	// 贴岸浅水反光（标准像素距岸 2–3 像素内的透亮水色）
	float sdp = dist * 16.0;
	float sw = 1.0 - smoothstep(0.8, 2.8, sdp + (noise_at(gp + vec2(3.0, 9.0)) - 0.5) * 1.8);
	col = mix(col, vec3(0.68, 0.96, 0.91), sw * 0.55);

	// —— 周期性拍岸白沫带：沿不同海岸段错峰涨落，前缘按像素噪声咬碎 ——
	float phase = vnoise(p * 0.55 + vec2(4.0, 9.0));
	float lap = 0.5 + 0.5 * sin(t * 1.35 + phase * 6.2832);
	float reach = 1.0 + 3.7 * lap;
	float fn = noise_at(gp + vec2(13.0, 7.0));
	float fe = max(reach + (fn - 0.5) * 2.5, 0.45 + 0.6 * lap);
	float foam = step(sdp, fe);
	vec3 foam_col = mix(vec3(0.85, 0.97, 0.97), vec3(0.975, 0.995, 1.0), step(sdp, 0.85 + 0.7 * lap));
	col = mix(col, foam_col, foam);

	// 浪前飞溅的零星白点（浪头推进时出现）
	float fsp = noise_at(hp + vec2(31.0, 17.0));
	float spray = step(0.80, fsp) * step(fe, sdp) * step(sdp, fe + 2.6) * step(0.30, lap) * near;
	col = mix(col, vec3(0.90, 0.985, 0.985), spray * 0.85);

	// —— 缓慢漂移 / 吞吐的像素波纹短线 ——
	vec2 wb = vec2(9.0, 5.0);
	vec2 bid = floor(gp / wb);
	vec2 bl = mod(gp, wb);
	float wh = noise_at(bid + vec2(7.0, 3.0));
	float wph = t * (0.55 + wh * 0.45) + wh * 6.2832;
	float wshift = floor(1.5 + 1.5 * sin(wph));
	float wspan = 2.0 + floor(wh * 3.0);
	float wvis = step(0.45, wh) * step(0.0, sin(wph * 0.5 + 1.0));
	float wdash = step(abs(bl.y - 2.0), 0.5) * step(1.0 + wshift, bl.x) * step(bl.x, 1.0 + wshift + wspan) * wvis;
	col += vec3(0.055, 0.115, 0.125) * wdash * near * smoothstep(1.0, 4.0, sdp);

	// —— 像素级波光微点：每 4×4 标准像素块至多一颗，错峰闪烁 ——
	vec2 sc = floor(gp / vec2(4.0, 4.0));
	vec2 sl = mod(gp, vec2(4.0, 4.0));
	float sh = noise_at(sc + vec2(5.0, 19.0));
	float sdx = floor(noise_at(sc + vec2(23.0, 3.0)) * 4.0);
	float sdy = floor(noise_at(sc + vec2(43.0, 31.0)) * 4.0);
	float cpx = step(abs(sl.x - sdx), 0.5) * step(abs(sl.y - sdy), 0.5);
	float stw = 0.5 + 0.5 * sin(t * (1.1 + sh * 1.4) + sh * 47.0);
	float spark = cpx * step(0.62, sh) * smoothstep(0.88, 1.0, stw);
	col += vec3(0.50, 0.80, 0.83) * spark * 0.52 * near * smoothstep(1.0, 3.5, sdp);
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

// 偏白 / 薄荷白的浪花残边（用于判断“陆侧取样色”是否仍被浪花覆盖，比 rim_pale 更严格）
float rim_white(vec3 c) {
	float bg = c.b / max(c.g, 0.05);
	return smoothstep(0.60, 0.68, min(c.g, c.b)) * smoothstep(0.02, 0.06, c.g - c.r) * (1.0 - smoothstep(0.985, 1.03, bg));
}

// ---------------------------------------------------------------------------
// 陆地：生物群系微细节（全部沿用左上光源）
// ---------------------------------------------------------------------------
vec3 land_grass(vec3 base, vec2 p, vec2 gp, float det, float bayer) {
	// 草色大块起伏（每 2 格左右一档，保持干净）
	float patch = vnoise(p * 0.46 + vec2(3.0, 8.0));
	float pv = clamp((patch - 0.32) / 0.36, 0.0, 1.0);
	vec3 g = base * (0.955 + 0.075 * mix(smoothstep(0.0, 1.0, pv), step(bayer, pv), 0.75));
	// 标准像素级浅深草粒
	float grain = noise_at(gp + vec2(2.0, 6.0));
	g += vec3(0.026, 0.030, 0.012) * (step(0.84, grain) - step(grain, 0.14));
	// 3×3 像素小草丛（亮叶尖 + 暗根）
	vec2 tl = mod(gp, vec2(4.0, 3.0));
	float th = noise_at(floor(gp / vec2(4.0, 3.0)) + vec2(11.0, 5.0));
	if (th > 0.57) {
		float tip = float(tl.y == 0.0 && (tl.x == 0.0 || tl.x == 2.0 || (th > 0.82 && tl.x == 1.0)));
		float root = float(tl.y == 1.0 && (tl.x == 1.0 || (th > 0.74 && (tl.x == 0.0 || tl.x == 2.0))));
		g += vec3(0.050, 0.068, 0.020) * tip;
		g -= vec3(0.050, 0.058, 0.026) * root;
	}
	// 稀疏野花：暖白 / 淡金，带一小截暗色花茎
	vec2 fl = mod(gp, vec2(6.0, 5.0));
	float fh = noise_at(floor(gp / vec2(6.0, 5.0)) + vec2(51.0, 23.0));
	float fth = 0.925 - 0.03 * det;
	if (fh > fth) {
		bool gold = fh > fth + 0.04;
		if (fl.y == 2.0 && fl.x == 2.0) g = gold ? vec3(1.0, 0.87, 0.48) : vec3(1.0, 0.97, 0.86);
		if (fl.y == 2.0 && fl.x == 3.0 && gold) g = vec3(0.98, 0.82, 0.42);
		if (fl.y == 3.0 && (fl.x == 2.0 || (gold && fl.x == 3.0))) g -= vec3(0.065, 0.075, 0.030);
	}
	return g;
}

vec3 land_forest(vec3 base, vec2 p, vec2 gp, float det, float bayer) {
	// 连绵树冠的起伏高度：左上受光偏暖亮，背光偏冷暗，边界用 Bayer 抖动柔和过渡
	vec2 q = p * 1.5 + vec2(5.3, 2.1);
	float h0 = vnoise(q) * 0.62 + vnoise(q * 2.35 + 7.0) * 0.38;
	vec2 qs = q + vec2(0.135, 0.135);
	float hs = vnoise(qs) * 0.62 + vnoise(qs * 2.35 + 7.0) * 0.38;
	float tone = clamp((hs - h0) * 3.6 + 0.5, 0.0, 1.0);
	float tw = 0.30 + (bayer - 0.5) * 0.22;
	vec3 dark = base * vec3(0.76, 0.86, 0.90);
	vec3 lit = base * vec3(1.13, 1.10, 0.92) + vec3(0.012, 0.020, 0.0);
	vec3 g = mix(dark, base, step(tw, tone));
	g = mix(g, lit, step(1.0 - tw, tone));
	// 叶片簇纹理（3×2 标准像素小块）
	vec3 ll = vec3(mod(gp, vec2(3.0, 2.0)), 0.0);
	float lh = noise_at(floor(gp / vec2(3.0, 2.0)) + vec2(29.0, 41.0));
	if (lh > 0.64) {
		float amt = 0.6 + 0.4 * det;
		if (ll.x == 1.0 && ll.y == 0.0) g += vec3(0.036, 0.048, 0.015) * amt;
		if (ll.x == 0.0 && ll.y == 1.0) g -= vec3(0.032, 0.040, 0.017) * amt;
		if (ll.x == 2.0 && ll.y == 1.0) g += vec3(0.022, 0.033, 0.010) * det;
	}
	// 极少数淡金野花点缀
	vec2 fl = mod(gp, vec2(7.0, 6.0));
	float fh = noise_at(floor(gp / vec2(7.0, 6.0)) + vec2(83.0, 17.0));
	if (fh > 0.95 && fl.x == 3.0 && fl.y == 2.0) g = vec3(0.98, 0.88, 0.55);
	return g;
}

vec3 land_snow(vec3 base, vec2 p, vec2 gp, float t, float det, float bayer) {
	vec3 ice = vec3(0.60, 0.77, 0.93);
	// 雪丘起伏：清透冰蓝阴影 + 亮白雪脊（大而缓的雪包）
	vec2 q = p * 0.92 + vec2(2.7, 8.4);
	float h0 = vnoise(q) * 0.68 + vnoise(q * 2.1 + 3.0) * 0.32;
	vec2 qs = q + vec2(0.17, 0.17);
	float hs = vnoise(qs) * 0.68 + vnoise(qs * 2.1 + 3.0) * 0.32;
	float tone = clamp((hs - h0) * 3.4 + 0.5, 0.0, 1.0);
	float tw = 0.30 + (bayer - 0.5) * 0.18;
	vec3 g = mix(mix(base, ice, 0.42), base, step(tw, tone));
	g = mix(g, mix(base, vec3(0.975, 0.99, 1.0), 0.58), step(1.0 - tw, tone));
	// 细长风纹：只在阵风带里出现，细长贴横向，上面一道亮痕、下面一道淡蓝影
	vec2 wq = vec2(p.x * 0.85 + p.y * 0.50, p.y * 5.8 - p.x * 0.65 + 0.30 * sin(p.x * 5.5 + p.y * 1.8));
	float gust = smoothstep(0.50, 0.70, vnoise(p * 0.55 + vec2(7.0, 2.0)));
	float w1 = smoothstep(0.79, 0.87, vnoise(wq + vec2(4.0, 1.0))) * gust;
	float w2 = smoothstep(0.79, 0.87, vnoise(wq + vec2(4.0, 0.46))) * gust;
	float ww = 0.45 + 0.55 * det;
	g += vec3(0.046, 0.050, 0.046) * w1 * ww;
	g = mix(g, g * vec3(0.86, 0.92, 0.99), w2 * (1.0 - w1) * ww);
	// 极微弱闪烁雪晶：每 5×5 标准像素至多一颗
	vec2 sl = mod(gp, vec2(5.0, 5.0));
	vec2 sc = floor(gp / vec2(5.0, 5.0));
	float sh = noise_at(sc + vec2(77.0, 13.0));
	float sdx = floor(noise_at(sc + vec2(19.0, 4.0)) * 5.0);
	float sdy = floor(noise_at(sc + vec2(43.0, 29.0)) * 5.0);
	float cpx = step(abs(sl.x - sdx), 0.5) * step(abs(sl.y - sdy), 0.5);
	float twk = smoothstep(0.86, 1.0, 0.5 + 0.5 * sin(t * (1.4 + sh * 1.4) + sh * 60.0));
	float spark = cpx * step(0.60, sh) * twk;
	g = mix(g, vec3(0.94, 0.985, 1.0), spark * 0.60 * (0.45 + 0.55 * det));
	return g;
}

vec3 land_desert(vec3 base, vec2 p, vec2 gp, float det, float bayer, float dither) {
	// 流沙波脊：大波长弯曲相位场，cos 值代表迎光 / 背光
	vec2 q = p;
	q.x += 0.42 * sin(p.y * 2.05 + 0.6) + 0.42 * (vnoise(p * 0.8 + 1.0) - 0.5);
	q.y += 0.30 * sin(p.x * 1.75 + 1.9) + 0.42 * (vnoise(p * 0.8 + 7.0) - 0.5);
	float ph = q.x * 1.52 + q.y * 2.12 + (vnoise(p * 0.5 + 4.0) - 0.5) * 1.3;
	float lit = cos(ph);
	float sheen = 0.78 + 0.22 * vnoise(p * 0.62 + 9.0);
	float deep = 1.0 - band_step(lit, -0.86, 0.16, bayer, dither);
	float lee = 1.0 - band_step(lit, -0.42, 0.28, bayer, dither);
	float crest = band_step(lit, 0.20, 0.30, bayer, dither);
	float hi = band_step(lit, 0.80, 0.20, bayer, dither);
	vec3 g = base;
	// 背坡暖棕 → 波谷深棕
	g = mix(g, base * vec3(0.80, 0.67, 0.56), lee * 0.90);
	g = mix(g, base * vec3(0.70, 0.57, 0.47), deep * 0.66);
	// 受光坡奶金 → 脊线亮奶白
	g = mix(g, mix(base, vec3(1.0, 0.91, 0.65), 0.62), crest * sheen);
	g = mix(g, vec3(1.0, 0.965, 0.82), hi * 0.55 * sheen);
	// 极轻的沙粒感，干净不脏
	g += vec3(0.018, 0.014, 0.007) * (noise_at(gp + vec2(9.0, 2.0)) - 0.5) * (0.4 + 0.6 * det);
	return g;
}

// 山脉掩码的双线性插值（0..1）
float mtn_field(vec2 q, vec2 size) {
	vec2 base = floor(q - 0.5);
	vec2 f = fract(q - 0.5);
	float a = step(5.5, cell_code(base, size));
	float b = step(5.5, cell_code(base + vec2(1.0, 0.0), size));
	float c = step(5.5, cell_code(base + vec2(0.0, 1.0), size));
	float d = step(5.5, cell_code(base + vec2(1.0, 1.0), size));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 山体高度：山块包络 × 舒展的丘陵 / 山脊（供等高台阶浮雕使用）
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

vec3 land_mountain(vec3 base, vec3 art, vec2 p, vec2 size, vec2 gp, float det, float bayer, bool frost) {
	// 等高台阶 + 左上光源浮雕：朝左上的台阶崖 = 暖亮岩脊，朝右下的台阶崖 = 冷青阴影
	float levels = 5.0;
	float H = mtn_height(p, size);
	float lv = floor(H * levels);
	float off = 0.095;
	float lvSE = floor(mtn_height(p + vec2(off, off), size) * levels);
	float lvNW = floor(mtn_height(p - vec2(off, off), size) * levels);
	float cliff_dark = clamp(lv - lvSE, 0.0, 1.0);
	float cliff_lit = clamp(lv - lvNW, 0.0, 1.0);
	// 大坡面：朝左上倾斜的坡面偏暖亮，朝右下倾斜的偏冷暗（Bayer 抖动分档）
	float slope = clamp((H - mtn_height(p + vec2(0.11, 0.11), size)) * 5.5, -1.0, 1.0);
	float tw = 0.14 + (bayer - 0.5) * 0.12;
	// 岩石底色：取原画明暗但略去饱和，高处更暖更亮，低处偏冷
	vec3 rock = mix(base, vec3(dot(art, vec3(0.299, 0.587, 0.114))), 0.45);
	rock *= mix(vec3(0.90, 0.94, 0.98), vec3(1.05, 1.02, 0.95), smoothstep(0.28, 0.92, H));
	vec3 g = rock;
	// 坡面明暗
	vec3 warm = frost ? vec3(0.96, 0.97, 0.98) : vec3(0.97, 0.90, 0.77);
	vec3 cool = frost ? vec3(0.34, 0.50, 0.70) : vec3(0.24, 0.36, 0.46);
	g = mix(g, mix(g, warm, 0.34), step(tw, slope));
	g = mix(g, mix(g, cool, 0.40), step(tw, -slope));
	// 台阶崖：暖亮岩脊 / 冷青阴影
	vec3 rim_lit = frost ? vec3(1.0, 0.99, 0.96) : vec3(1.0, 0.945, 0.82);
	vec3 rim_dark = frost ? vec3(0.26, 0.43, 0.65) : vec3(0.15, 0.25, 0.34);
	g = mix(g, rim_lit, cliff_lit * 0.78);
	g = mix(g, rim_dark, cliff_dark * 0.82);
	// 岩面细颗粒
	g *= 0.97 + 0.06 * noise_at(gp + vec2(6.0, 12.0)) * (0.5 + 0.5 * det);
	return g;
}

// ---------------------------------------------------------------------------
void fragment() {
	vec4 albedo = texture(TEXTURE, UV);
	vec2 size = vec2(textureSize(nav, 0));
	if (magnification > 0.09) {
		float mag = magnification;
		float det = clamp(detail_level, 0.0, 1.0);
		// 2× 精细子像素网格：>0.45 起随 detail_level 由 16 平滑升到 32
		float grid = mix(16.0, 32.0, smoothstep(0.45, 0.72, mag) * det);
		vec2 pixel = floor(UV * size * grid);
		vec2 p = (pixel + 0.5) / grid;
		vec2 sp = p * 16.0;          // 世界锚定的标准像素坐标（1 单位 = 16 档 1 像素）
		vec2 gp = floor(sp);         // 标准像素格
		vec2 hp = floor(sp * 2.0);   // 32 档细像素格（16 档时退化为标准像素）
		vec2 cell = floor(p);
		float field = shore_field(p, size);
		float bayer = bayer4(pixel) + 0.03125;
		float dither = smoothstep(0.40, 0.72, mag);
		float near = smoothstep(0.45, 0.90, mag);
		float land_blend = smoothstep(0.50, 1.30, mag);
		float t = elapsed_time;
		bool frost = UV.y < 0.233 || (UV.y < 0.37 && UV.x < 0.45);
		vec3 tint = albedo.rgb;

		if (field >= 0.5) {
			// ============================ 水域 ============================
			tint = sea_color(p, cell, size, field, gp, hp, t, near, bayer, dither);
		} else {
			// ============================ 陆地 ============================
			float code = cell_code(cell, size);
			// 用原画（双线性 + 5 点柔化 + 微扰）提取当地色相，打破格子边界且不显碎块
			vec2 warp = vec2(sin(p.y * 5.7 + p.x * 2.0), sin(p.x * 6.2 - p.y * 3.9)) * 0.085;
			warp += vec2(vnoise(p * 1.3 + 2.0) - 0.5, vnoise(p * 1.3 + 9.0) - 0.5) * 0.13;
			vec2 puv = (p + warp) / size;
			vec2 bl = vec2(0.28) / size;
			vec3 art = texture(seabed, puv).rgb * 2.0
				+ texture(seabed, puv + vec2(bl.x, 0.0)).rgb + texture(seabed, puv - vec2(bl.x, 0.0)).rgb
				+ texture(seabed, puv + vec2(0.0, bl.y)).rgb + texture(seabed, puv - vec2(0.0, bl.y)).rgb;
			art /= 6.0;
			// 世界画与导航掩码错位时，落在陆地格里的青色海面，以及泛白的浅滩 / 浪花残边，替换为陆侧底色
			float seaish = max(sea_score(art), rim_pale(art));
			seaish = clamp(seaish, 0.0, 1.0);
			vec3 fallback;
			if (code == 2.0) fallback = frost ? vec3(0.86, 0.91, 0.96) : vec3(0.62, 0.74, 0.84);
			else if (code == 3.0) fallback = vec3(0.93, 0.80, 0.52);
			else if (code == 6.0) fallback = frost ? vec3(0.80, 0.85, 0.90) : vec3(0.58, 0.57, 0.52);
			else if (code == 7.0) fallback = vec3(0.36, 0.55, 0.25);
			else fallback = vec3(0.52, 0.69, 0.30);
			if (seaish > 0.001) {
				// 沿远离海面的方向（陆地一侧）取当地原画色，避免孤立雪格 / 沙格突兀
				vec2 gx = vec2(
					shore_field(p + vec2(0.7, 0.0), size) - shore_field(p - vec2(0.7, 0.0), size),
					shore_field(p + vec2(0.0, 0.7), size) - shore_field(p - vec2(0.0, 0.7), size));
				float gl = length(gx);
				float inw = smoothstep(0.08, 0.40, gl);
				if (inw > 0.001) {
					vec2 inland = p - gx / max(gl, 0.001) * 1.15;
					vec3 icol = texture(seabed, clamp(inland / size, vec2(0.001), vec2(0.999))).rgb;
					float clean = 1.0 - clamp(max(sea_score(icol), rim_white(icol)), 0.0, 1.0);
					fallback = mix(fallback, icol, clamp(inw * clean * 1.25, 0.0, 1.0));
				}
			}
			art = mix(art, fallback, seaish);
			vec3 src = mix(albedo.rgb, fallback, seaish);
			vec3 base = floor(mix(src, art, 0.82) * 40.0 + 0.5) / 40.0;

			if (land_blend > 0.001) {
				vec3 ground;
				if (code == 6.0) ground = land_mountain(base, art, p, size, gp, det, bayer, frost);
				else if (code == 2.0) ground = land_snow(base, p, gp, t, det, bayer);
				else if (code == 3.0) ground = land_desert(base, p, gp, det, bayer, dither);
				else if (code == 7.0) ground = land_forest(base, p, gp, det, bayer);
				else ground = land_grass(base, p, gp, det, bayer);
				// 紧贴海岸 / 河岸 2–3 像素的湿润暗边，让水陆衔接自然扎实
				float dl = (0.5 - field) * 16.0;
				float wn = noise_at(gp + vec2(9.0, 4.0));
				float wet = 1.0 - smoothstep(1.5, 3.1, dl + (wn - 0.5) * 1.8);
				ground = mix(ground, ground * vec3(0.76, 0.79, 0.82), wet * 0.9);
				tint = mix(base, ground, land_blend);
			} else {
				tint = base;
			}
		}
		albedo.rgb = mix(albedo.rgb, tint, smoothstep(0.09, 0.41, mag));
	}
	COLOR = albedo;
}
