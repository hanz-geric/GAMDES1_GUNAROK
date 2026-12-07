shader_type canvas_item;

// Pixel-snapped 16-bit stage background animation shader (purely visual, rollback-safe).
// Animates water waves, sky/aurora/lightning pulse, and gentle wind sway while keeping
// the fighting floor 100% locked at 0-pixel jitter.

uniform vec2 tex_size = vec2(1600.0, 720.0);
uniform float pixel_snap : hint_range(1.0, 4.0) = 2.0;
uniform float floor_lock_y : hint_range(0.5, 1.0) = 0.76;

// Water / Wave band
uniform float water_y_min : hint_range(0.0, 1.0) = 0.0;
uniform float water_y_max : hint_range(0.0, 1.0) = 0.0;
uniform float water_amp : hint_range(0.0, 12.0) = 0.0;
uniform float water_speed : hint_range(0.0, 6.0) = 2.0;
uniform float water_freq : hint_range(4.0, 60.0) = 22.0;
uniform float water_shimmer : hint_range(0.0, 0.25) = 0.0;

// Wind sway band (banners, foliage, smoke, aurora)
uniform float wind_y_min : hint_range(0.0, 1.0) = 0.0;
uniform float wind_y_max : hint_range(0.0, 1.0) = 0.0;
uniform float wind_amp : hint_range(0.0, 8.0) = 0.0;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.4;

// Sky / Divine glow pulse (lightning clouds, aurora, firelight)
uniform float sky_y_max : hint_range(0.0, 1.0) = 0.55;
uniform float pulse_strength : hint_range(0.0, 0.35) = 0.0;
uniform float pulse_speed : hint_range(0.0, 6.0) = 1.6;
uniform vec3 pulse_color = vec3(0.55, 0.85, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	// Never move anything on or below the fighting floor
	if (uv.y < floor_lock_y) {
		float dx_px = 0.0;
		float dy_px = 0.0;

		// 1. Water / wave horizontal ripple
		if (water_amp > 0.001 && uv.y >= water_y_min && uv.y <= water_y_max) {
			float band_t = (uv.y - water_y_min) / max(0.001, water_y_max - water_y_min);
			float edge_fade = sin(band_t * 3.14159265);
			float wave = sin(uv.y * water_freq + t * water_speed + sin(uv.x * 10.0 + t * 0.9) * 1.2);
			dx_px += wave * water_amp * edge_fade;
		}

		// 2. Gentle wind sway for upper banners / trees / aurora
		if (wind_amp > 0.001 && uv.y >= wind_y_min && uv.y <= wind_y_max) {
			float band_t = (uv.y - wind_y_min) / max(0.001, wind_y_max - wind_y_min);
			float edge_fade = sin(band_t * 3.14159265);
			float gust = sin(t * wind_speed + uv.x * 5.0 + uv.y * 8.0);
			dx_px += gust * wind_amp * edge_fade;
		}

		// Snap offset to retro pixel grid so pixel art stays crisp
		dx_px = round(dx_px / pixel_snap) * pixel_snap;
		dy_px = round(dy_px / pixel_snap) * pixel_snap;
		uv.x = clamp(uv.x + dx_px / tex_size.x, 0.0, 1.0);
		uv.y = clamp(uv.y + dy_px / tex_size.y, 0.0, floor_lock_y);
	}

	vec4 col = texture(TEXTURE, uv);

	// Subtle water foam / specular crest shimmer
	if (water_shimmer > 0.001 && UV.y >= water_y_min && UV.y <= water_y_max && UV.y < floor_lock_y) {
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		if (luma > 0.52) {
			float sparkle = 0.5 + 0.5 * sin(UV.x * 48.0 + UV.y * 28.0 - t * (water_speed * 1.6));
			col.rgb += vec3(0.85, 0.96, 1.0) * (sparkle * water_shimmer * (luma - 0.52) * 1.8);
		}
	}

	// Subtle sky / lightning / aurora / firelight breathing pulse
	if (pulse_strength > 0.001 && UV.y <= sky_y_max) {
		float sky_fade = 1.0 - smoothstep(sky_y_max * 0.65, sky_y_max, UV.y);
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		float pulse = pow(0.5 + 0.5 * sin(t * pulse_speed + UV.x * 2.5), 3.0);
		col.rgb += pulse_color * (pulse * pulse_strength * sky_fade * smoothstep(0.32, 0.85, luma));
	}

	COLOR = col;
}
