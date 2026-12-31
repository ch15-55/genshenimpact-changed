shader_type canvas_item;
render_mode unshaded;

// 艺术化像素抖动战争迷雾（GL Compatibility）
// veil_tex：sight.gd 的 LA8 未探索度贴图（alpha 越大越未探索，满值 0x72 / 255）
// 1) 以贴图纹素为单位的 8 邻域自适应半径平滑，彻底抹平 40px 网格的锯齿方块边界
// 2) 过渡带按屏幕像素格叠加 Bayer 4×4 有序抖动，呈现复古高精像素点阵渐隐
// 3) 迷雾内部：深海墨青灰（#0f2430 ~ #183442）缓慢流动的柔和云纹 + 稀疏暗金 / 微青星尘像素
uniform sampler2D veil_tex : filter_linear, repeat_disable;
uniform float elapsed_time = 0.0;
uniform float detail_level = 1.0;

// sight.gd 未探索区域的初始 alpha：Color("cbcbcb72").a = 0x72 / 255
const float VEIL_FULL = 0.4470588;
const vec3 FOG_DEEP = vec3(0.059, 0.141, 0.188);  // #0f2430
const vec3 FOG_LIFT = vec3(0.094, 0.204, 0.259);  // #183442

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

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

// Bayer 4×4 有序抖动阈值（{0, 1/16, ..., 15/16}）
float bayer4(vec2 a) {
	return bayer2(a * 0.5) * 0.25 + bayer2(a);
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

void fragment() {
	vec2 tex_size = vec2(textureSize(veil_tex, 0));
	vec2 wp = UV * tex_size;  // 迷雾贴图纹素坐标（纹素 i 的中心在 i + 0.5）

	// —— 8 邻域平滑：采样半径随贴图纹素尺寸自适应（轴线 1.7 纹素、对角 1.2 纹素） ——
	float ra = 1.7;
	float rd = 1.2;
	float a0 = veil_sample(wp, tex_size);
	float a1 = veil_sample(wp - vec2(ra, 0.0), tex_size);
	float a2 = veil_sample(wp + vec2(ra, 0.0), tex_size);
	float a3 = veil_sample(wp - vec2(0.0, ra), tex_size);
	float a4 = veil_sample(wp + vec2(0.0, ra), tex_size);
	float a5 = veil_sample(wp - vec2(rd, rd), tex_size);
	float a6 = veil_sample(wp + vec2(rd, rd), tex_size);
	float a7 = veil_sample(wp + vec2(rd, -rd), tex_size);
	float a8 = veil_sample(wp + vec2(-rd, rd), tex_size);
	float a = a0 * 0.26 + (a1 + a2 + a3 + a4) * 0.11 + (a5 + a6 + a7 + a8) * 0.075;
	// 未探索程度 0..1（兼容满值 alpha=0.447 与未来可能的不透明满值）
	float u = clamp(a / VEIL_FULL, 0.0, 1.0);

	// —— 迷雾内部配色：墨青灰底 + 极缓慢流动的柔和云纹 ——
	float t = elapsed_time;
	float det = clamp(detail_level, 0.0, 1.0);
	// 云纹尺度按整张迷雾贴图（1600×1000 纹素）取大波长：远景是舒缓的云气，近景是柔和的大色块
	vec2 drift = vec2(t * 0.016, t * 0.010);
	float c1 = vnoise(wp * 0.0095 + drift + vec2(3.1, 7.7));
	float c2 = vnoise(wp * 0.0260 - drift * 1.6 + vec2(11.3, 2.9));
	float c3 = vnoise(wp * 0.0620 + drift * 2.2 + vec2(5.9, 13.1));
	float cloud = c1 * 0.40 + c2 * 0.33 + c3 * 0.27;
	vec3 col = mix(FOG_DEEP, FOG_LIFT * 1.06, smoothstep(0.36, 0.67, cloud));
	// 云纹的淡丝缕高光（仍贴近主调，不抢画面）
	float wisp = smoothstep(0.56, 0.80, c2) * (0.45 + 0.55 * smoothstep(0.36, 0.66, c1));
	col += vec3(0.026, 0.046, 0.052) * wisp * (0.65 + 0.35 * det);
	// 缓慢流过的微弱明暗呼吸
	col *= 0.955 + 0.09 * vnoise(wp * 0.0058 - drift * 0.6 + vec2(21.0, 4.0));

	// —— 过渡带：靠近前沿的雾体略提亮为雾青，像一层薄雾堆在边界 ——
	float edge = smoothstep(0.45, 0.86, u) * (1.0 - smoothstep(0.88, 1.0, u));
	col = mix(col, vec3(0.135, 0.285, 0.345), edge * 0.46);

	// —— 星尘像素：detail_level > 0.5 启用，稀疏暗金 / 微青小方点缓慢明灭 ——
	// 用屏幕导数估算纹素/像素比，远景（点小于 1 像素）自动淡出，避免闪烁噪点
	float tw_texel = fwidth(wp.x);
	float dust_fade = (1.0 - smoothstep(0.040, 0.072, tw_texel)) * smoothstep(0.5, 0.78, det);
	if (dust_fade > 0.001) {
		vec2 dg = wp * 14.0;
		vec2 did = floor(dg);
		float dh = noise_at(did + vec2(19.0, 7.0));
		float speck = step(0.9945, dh);
		float dp = noise_at(did + vec2(53.0, 29.0));
		float tw = 0.5 + 0.5 * sin(t * (0.55 + dp * 0.8) + dp * 43.0);
		float glow = smoothstep(0.30, 0.95, tw);
		float gold = step(fract(dp * 7.31), 0.55);
		vec3 dust = mix(vec3(0.28, 0.55, 0.60), vec3(0.76, 0.62, 0.34), gold);
		col = mix(col, dust, speck * glow * 0.60 * dust_fade);
	}

	// —— Bayer 4×4 有序抖动（按屏幕像素格取模）：点阵渐隐的迷雾前沿 ——
	float th = bayer4(floor(FRAGCOORD.xy)) + 0.03125;
	float cover = step(th, u);
	COLOR = vec4(col, cover);
}
