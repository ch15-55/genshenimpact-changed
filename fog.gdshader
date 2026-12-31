shader_type canvas_item;
render_mode unshaded;

// 提瓦特 · 终焉纪元 —— 清透星夜海天云海迷雾（GL Compatibility）
// veil_tex：sight.gd 的 LA8 未探索度贴图（alpha 越大越未探索，满值 0x72 / 255）
// 1) 以贴图纹素为单位的 8 邻域自适应半径平滑，彻底抹平 40px 网格的锯齿方块边界
// 2) 迷雾前沿：用内部缓缓流动的多层云纹对边界 u 做柔和扰动，连续 smoothstep 输出平滑 alpha
//    （彻底移除 Bayer 点阵 / 棋盘格小方块），并带一层极轻盈的月白 / 淡金柔光薄雾边
// 3) 迷雾内部：清透星夜海天云海 —— 柔和深海蓝青 ↔ 淡天青云絮的连续渐变 + 极淡流云波纹
//    + 柔圆微辉星尘与暖金微星轨（仅精致画质与远景星尘可见时启用）
uniform sampler2D veil_tex : filter_linear, repeat_disable;
uniform float elapsed_time = 0.0;
uniform float detail_level = 1.0;

// sight.gd 未探索区域的初始 alpha：Color("cbcbcb72").a = 0x72 / 255
const float VEIL_FULL = 0.4470588;
const vec3 FOG_DEEP = vec3(0.082, 0.188, 0.272);   // 深海蓝青（清透星夜底色）
const vec3 FOG_MID  = vec3(0.118, 0.262, 0.360);   // 柔和蓝青云海
const vec3 FOG_LIFT = vec3(0.232, 0.425, 0.520);   // 淡天青云絮
const vec3 FOG_MIST = vec3(0.640, 0.805, 0.870);   // 月白雾边
const vec3 FOG_GOLD = vec3(0.975, 0.860, 0.640);   // 淡金 / 暖金微星

float noise_at(vec2 id) {
	vec3 v = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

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

// 手动双线性取样（始终按纹素中心取值）：无论采样器实际处于 nearest 还是 linear 状态，
// 都能得到一致的平滑结果，彻底消除 40px 方块锯齿。
float veil_sample(vec2 tc, vec2 tex_size) {
	vec2 fl = floor(tc - 0.5);
	vec2 f = clamp(tc - 0.5 - fl, 0.0, 1.0);
	vec2 t0 = (fl + 0.5) / tex_size;
	vec2 t1 = (fl + 1.5) / tex_size;
	float a = texture(veil_tex, t0).a;
	float b = texture(veil_tex, vec2(t1.x, t0.y)).a;
	float c = texture(veil_tex, vec2(t0.x, t1.y)).a;
	float d = texture(veil_tex, t1).a;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 柔圆星点微辉：基于格内距离平滑衰减的圆点 + 光晕，取代 1×1 硬方块
float star_glow(vec2 local, vec2 center) {
	float d = length(local - center);
	float core = 1.0 - smoothstep(0.02, 0.20, d);
	float halo = 1.0 - smoothstep(0.08, 0.50, d);
	return core * 0.85 + halo * halo * 0.35;
}

void fragment() {
	vec2 tex_size = vec2(textureSize(veil_tex, 0));
	vec2 wp = UV * tex_size;  // 迷雾贴图纹素坐标（纹素 i 的中心在 i + 0.5）

	// —— 8 邻域平滑 + 柔和外扩：让已探索 / 未探索之间形成更宽、更柔顺的云边过渡带 ——
	// 标准画质（detail_level=0）跳过 8 邻域，仅保留中心双线性采样，显著降低片元纹理采样开销。
	float a = veil_sample(wp, tex_size);
	if (detail_level > 0.5) {
		float ra = 1.9;
		float rd = 1.35;
		float a1 = veil_sample(wp - vec2(ra, 0.0), tex_size);
		float a2 = veil_sample(wp + vec2(ra, 0.0), tex_size);
		float a3 = veil_sample(wp - vec2(0.0, ra), tex_size);
		float a4 = veil_sample(wp + vec2(0.0, ra), tex_size);
		float a5 = veil_sample(wp - vec2(rd, rd), tex_size);
		float a6 = veil_sample(wp + vec2(rd, rd), tex_size);
		float a7 = veil_sample(wp + vec2(rd, -rd), tex_size);
		float a8 = veil_sample(wp + vec2(-rd, rd), tex_size);
		a = a * 0.24 + (a1 + a2 + a3 + a4) * 0.115 + (a5 + a6 + a7 + a8) * 0.075;
	}
	// 未探索程度 0..1（兼容满值 alpha=0.447 与未来可能的不透明满值）
	float u = clamp(a / VEIL_FULL, 0.0, 1.0);

	// —— 云海层次：清透星夜海天云海（深海蓝青 ↔ 淡天青云絮，全部连续渐变） ——
	// 云海三层云纹：尺度兼顾近景（约 0.4 屏一团的松软云海）与远景（连绵云海）
	float t = elapsed_time;
	float det = clamp(detail_level, 0.0, 1.0);
	vec2 drift = vec2(t * 0.026, t * 0.017);      // 缓缓斜向流动
	float c1 = vnoise(wp * 0.026 + drift + vec2(3.1, 7.7));
	float c2 = vnoise(wp * 0.072 - drift * 1.55 + vec2(11.3, 2.9));
	float c3 = vnoise(wp * 0.165 + drift * 2.05 + vec2(5.9, 13.1));
	float cloud = c1 * 0.46 + c2 * 0.32 + c3 * 0.22;
	float billow = smoothstep(0.28, 0.72, cloud);
	vec3 col = mix(FOG_DEEP, FOG_MID, billow);
	// 云絮隆起：更高的云顶受星月照成淡天青（连续渐变，有松软体积感）
	float crest = smoothstep(0.46, 0.80, c1 * 0.58 + c2 * 0.42) * smoothstep(0.26, 0.70, cloud + 0.05);
	col = mix(col, FOG_LIFT, crest * (0.52 + 0.20 * det));
	// 柔和云丝高光（仍贴近主调，不抢画面）
	float wisp = smoothstep(0.48, 0.82, c2) * (0.40 + 0.60 * smoothstep(0.32, 0.68, c1));
	col = mix(col, FOG_LIFT * 1.14, wisp * 0.32 * (0.65 + 0.35 * det));
	// 极淡流云波纹：顺风斜向拉长的浅纹，随时间缓缓流动（连续柔线，无棋盘 / 硬边）
	float rip = vnoise(vec2(wp.x * 0.030 + wp.y * 0.075 + t * 0.050, wp.y * 0.140 - wp.x * 0.036 - t * 0.022) + vec2(7.0, 4.0));
	float ripple = smoothstep(0.58, 0.86, rip) * smoothstep(0.34, 0.68, c1);
	col += vec3(0.040, 0.064, 0.074) * ripple * (0.50 + 0.35 * det);
	// 缓慢流过的微弱明暗呼吸
	col *= 0.955 + 0.085 * vnoise(wp * 0.018 - drift * 0.6 + vec2(21.0, 4.0));

	// —— 有机柔边云雾前沿：用流动云纹扰动边界，输出连续平滑 alpha（无任何棋盘点阵） ——
	float edge_band = 4.0 * u * (1.0 - u);  // 只在过渡带有扰动权重，内部 / 已探索区保持完整
	float bend = (cloud - 0.5) * 0.30 + (c2 - 0.5) * 0.10 + (c3 - 0.5) * 0.04;
	float uu = clamp(u + bend * edge_band, 0.0, 1.0);
	float cover = smoothstep(0.06, 0.94, uu);
	// 极轻盈的月白 / 淡金柔光薄雾边：只浮现在迷雾前沿，向外自然消散
	float rim = smoothstep(0.015, 0.42, uu) * (1.0 - smoothstep(0.50, 0.96, uu));
	vec3 rim_col = mix(FOG_MIST, FOG_GOLD, 0.22 + 0.10 * smoothstep(0.30, 0.80, c2));
	col = mix(col, rim_col, rim * 0.38);

	// —— 星尘与暖金微星轨（柔圆微辉，detail_level > 0.5 启用） ——
	// 用屏幕导数估算纹素 / 像素比，极限远景（星点小于 1 像素）自动淡出，避免闪烁噪点
	float tw_texel = fwidth(wp.x);
	float dust_fade = (1.0 - smoothstep(0.040, 0.072, tw_texel)) * smoothstep(0.5, 0.78, det);
	if (dust_fade > 0.001) {
		float cell_n = 13.0;
		vec2 dg = wp * cell_n;
		vec2 did = floor(dg);
		vec2 dl = fract(dg) - 0.5;
		float dh = noise_at(did + vec2(19.0, 7.0));
		float dp = noise_at(did + vec2(53.0, 29.0));
		float speck = smoothstep(0.9900, 0.9955, dh);
		vec2 spos = (vec2(noise_at(did + vec2(3.0, 11.0)), noise_at(did + vec2(41.0, 5.0))) - 0.5) * 0.44;
		float tw = 0.5 + 0.5 * sin(t * (0.5 + dp * 0.8) + dp * 43.0);
		float twk = 0.30 + 0.70 * smoothstep(0.12, 0.95, tw);
		float gold = smoothstep(0.38, 0.62, fract(dp * 7.31));
		vec3 dust = mix(vec3(0.64, 0.88, 0.95), FOG_GOLD, gold);
		col += dust * speck * star_glow(dl, spos) * twk * 0.95 * dust_fade;
		// 暖金微星轨：顺流云方向拖出 1–3 格渐淡的柔圆尾迹（仅暖金星）
		for (int k = 1; k <= 3; k++) {
			vec2 offk = vec2(0.94, 0.34) * float(k);
			vec2 tq = dg - offk;
			vec2 tid = floor(tq);
			vec2 tl2 = fract(tq) - 0.5;
			float th_ = noise_at(tid + vec2(19.0, 7.0));
			float tp = noise_at(tid + vec2(53.0, 29.0));
			float tgold = smoothstep(0.38, 0.62, fract(tp * 7.31));
			float tspeck = smoothstep(0.9900, 0.9955, th_);
			float tlen = 1.0 + step(0.34, tp) + step(0.64, tp);
			float on = tspeck * tgold * step(float(k), tlen) * (1.0 - float(k) * 0.24);
			vec2 tpos = (vec2(noise_at(tid + vec2(3.0, 11.0)), noise_at(tid + vec2(41.0, 5.0))) - 0.5) * 0.44;
			float td = length(tl2 - tpos);
			float tglow = 1.0 - smoothstep(0.03, 0.26 + 0.07 * float(k), td);
			float ttw = 0.30 + 0.70 * smoothstep(0.12, 0.95, 0.5 + 0.5 * sin(t * (0.5 + tp * 0.8) + tp * 43.0));
			col += FOG_GOLD * on * tglow * tglow * ttw * 0.55 * dust_fade;
		}
	}

	COLOR = vec4(col, cover);
}
