shader_type canvas_item;

// AAA Fighting-Game Slanted Liquid-Metal Health & Super Gauge Shader
// (Street Fighter 6 / Tekken 8 / KOF XV craft — zero flat stretched rectangles!)

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float trail_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float flip_dir : hint_range(0.0, 1.0) = 0.0; // 0 = P1 (L->R), 1 = P2 (R->L)
uniform float skew_px = 12.0;
uniform vec2 bar_size = vec2(464.0, 28.0);
uniform float is_meter : hint_range(0.0, 1.0) = 0.0;
uniform float is_low : hint_range(0.0, 1.0) = 0.0;
uniform float is_ready : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(0.95, 0.76, 0.24, 1.0);

void fragment() {
	float px = (flip_dir < 0.5) ? (UV.x * bar_size.x) : ((1.0 - UV.x) * bar_size.x);
	float py = UV.y * bar_size.y;

	// Outer angled blade clip (matches HudChrome housing pixel-for-pixel)
	float right_bound = bar_size.x - UV.y * skew_px;
	if (px > right_bound || px < 0.0) {
		discard;
	}

	// Slanted progress coordinate along the blade angle
	float t = clamp((px + UV.y * skew_px) / max(bar_size.x, 1.0), 0.0, 1.0);

	// 1. Recessed carbon-obsidian trough with subtle 45-degree forged hazard hatch
	float hatch = step(0.5, fract((px + py) / 10.0));
	vec3 trough = mix(vec3(0.055, 0.058, 0.075), vec3(0.085, 0.088, 0.112), hatch * 0.55);
	// Inner top recess shadow
	trough *= mix(0.55, 1.0, smoothstep(0.0, 0.28, UV.y));
	vec3 col = trough;

	if (is_meter < 0.5) {
		// ======================== HEALTH GAUGE ========================
		// Delayed crimson-orange damage trail
		if (t <= trail_ratio && trail_ratio > fill_ratio) {
			vec3 trail_top = vec3(1.0, 0.56, 0.22);
			vec3 trail_mid = vec3(0.88, 0.18, 0.14);
			vec3 trail_bot = vec3(0.46, 0.06, 0.08);
			vec3 tcol = (UV.y < 0.45)
				? mix(trail_top, trail_mid, UV.y / 0.45)
				: mix(trail_mid, trail_bot, (UV.y - 0.45) / 0.55);
			col = tcol;
		}

		// Live Health liquid-gold (or molten crimson-orange in RAGE!)
		if (t <= fill_ratio) {
			float pulse = 0.5 + 0.5 * sin(TIME * 9.0);
			// Healthy: rich forged solar-gold / amber metallic gradient
			vec3 hp_hi = vec3(1.0, 0.96, 0.72);
			vec3 hp_mid = vec3(0.92, 0.68, 0.16);
			vec3 hp_lo = vec3(0.52, 0.28, 0.06);

			// Rage (<= 25%): molten crimson-scarlet danger sheen
			vec3 low_hi = vec3(1.0, 0.76, 0.48);
			vec3 low_mid = mix(vec3(0.92, 0.16, 0.14), vec3(1.0, 0.34, 0.16), pulse * 0.55);
			vec3 low_lo = vec3(0.45, 0.04, 0.06);

			vec3 c_hi = mix(hp_hi, low_hi, is_low);
			vec3 c_mid = mix(hp_mid, low_mid, is_low);
			vec3 c_lo = mix(hp_lo, low_lo, is_low);

			// Crisp 3-band arcade metallic bevel (specular top glass -> core -> grounded underside)
			vec3 fill_col;
			if (UV.y < 0.24) {
				fill_col = mix(c_hi, c_mid.rgb * 1.15, UV.y / 0.24);
			} else if (UV.y < 0.54) {
				fill_col = mix(c_mid * 1.10, c_mid, (UV.y - 0.24) / 0.30);
			} else {
				fill_col = mix(c_mid, c_lo, (UV.y - 0.54) / 0.46);
			}

			// Subtle horizontal brightness ramp toward the live tip
			fill_col *= (0.86 + 0.20 * t);

			// Subtle moving diagonal metallic luster sweep
			float sheen_pos = fract(TIME * 0.22);
			float sheen = exp(-pow((t - sheen_pos) * 14.0, 2.0)) * 0.16;
			fill_col += vec3(1.0, 0.96, 0.82) * sheen;

			// Crisp white-hot leading edge right at fill_ratio!
			float tip_dist = abs(t - fill_ratio) * bar_size.x;
			float tip_glow = smoothstep(5.0, 0.0, tip_dist);
			fill_col = mix(fill_col, vec3(1.0, 0.98, 0.88), tip_glow * 0.85);

			// Hit impact flash
			fill_col = mix(fill_col, vec3(1.0, 0.95, 0.85), hit_flash * 0.72);
			col = fill_col;
		}

		// Engraved 25% / 50% / 75% hairline ticks inside the glass
		float tick25 = smoothstep(1.3, 0.0, abs(t - 0.25) * bar_size.x);
		float tick50 = smoothstep(1.5, 0.0, abs(t - 0.50) * bar_size.x);
		float tick75 = smoothstep(1.3, 0.0, abs(t - 0.75) * bar_size.x);
		float tick_mask = max(tick25, max(tick50, tick75)) * step(0.12, UV.y) * step(UV.y, 0.88);
		col = mix(col, vec3(0.05, 0.04, 0.05), tick_mask * 0.55);
	} else {
		// ======================== 4-SEGMENT SUPER METER ========================
		if (t <= fill_ratio) {
			float pulse = 0.5 + 0.5 * sin(TIME * 8.0);
			// Charging: forged sapphire-steel cyan -> MAX READY: molten blazing gold!
			vec3 chg_hi = vec3(0.76, 0.94, 1.0);
			vec3 chg_mid = vec3(0.18, 0.56, 0.86);
			vec3 chg_lo = vec3(0.07, 0.22, 0.44);

			vec3 max_hi = vec3(1.0, 0.98, 0.82);
			vec3 max_mid = mix(vec3(0.96, 0.72, 0.18), vec3(1.0, 0.86, 0.36), pulse * 0.65);
			vec3 max_lo = vec3(0.56, 0.30, 0.06);

			vec3 c_hi = mix(chg_hi, max_hi, is_ready);
			vec3 c_mid = mix(chg_mid, max_mid, is_ready);
			vec3 c_lo = mix(chg_lo, max_lo, is_ready);

			vec3 mcol = (UV.y < 0.32)
				? mix(c_hi, c_mid, UV.y / 0.32)
				: mix(c_mid, c_lo, (UV.y - 0.32) / 0.68);

			// Continuous metallic light sweep when SUPER READY!
			float sweep_pos = fract(TIME * 0.75);
			float sweep = exp(-pow((t - sweep_pos) * 10.0, 2.0)) * (0.14 + 0.36 * is_ready);
			mcol += vec3(1.0, 0.98, 0.86) * sweep;

			float tip_dist = abs(t - fill_ratio) * bar_size.x;
			mcol = mix(mcol, vec3(1.0), smoothstep(4.0, 0.0, tip_dist) * 0.8);
			col = mcol;
		}

		// Crisp slanted obsidian cell dividers at 25% / 50% / 75% (4 distinct Super Bars!)
		float d1 = smoothstep(2.6, 0.8, abs(t - 0.25) * bar_size.x);
		float d2 = smoothstep(2.6, 0.8, abs(t - 0.50) * bar_size.x);
		float d3 = smoothstep(2.6, 0.8, abs(t - 0.75) * bar_size.x);
		float div_mask = max(d1, max(d2, d3));
		col = mix(col, vec3(0.03, 0.03, 0.045), div_mask);
	}

	// Crisp 1.5px top specular glass rim + bottom dark edge across the whole bar
	col += vec3(0.18, 0.16, 0.12) * smoothstep(2.5, 0.0, py) * step(t, max(fill_ratio, trail_ratio));
	col *= mix(0.70, 1.0, smoothstep(0.0, 3.0, bar_size.y - py));

	COLOR = vec4(col, 1.0);
}
