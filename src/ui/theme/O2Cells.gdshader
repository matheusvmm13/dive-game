shader_type canvas_item;

// ART_BIBLE 10: the O2 pipe fill. One cell per breath, filled from the bottom. A previewed turn flashes
// the cells it would burn (or the ones it would add); with no preview the cells the next drain takes pulse.
uniform float cells = 24.0;
uniform float level = 24.0;
uniform float preview = -1.0;
uniform float drain_cells = 1.0;
uniform float pulse = 1.0;
uniform vec2 area_size = vec2(24.0, 160.0);
uniform vec4 tone : source_color = vec4(0.41, 0.62, 0.68, 1.0);
uniform vec4 empty_colour : source_color = vec4(0.09, 0.21, 0.26, 1.0);
uniform vec4 flash_colour : source_color = vec4(0.91, 0.70, 0.43, 1.0);
uniform vec4 gain_colour : source_color = vec4(0.93, 0.90, 0.80, 1.0);

void fragment() {
	vec2 pixel = floor(UV * area_size);
	float step_px = area_size.y / cells;
	float from_bottom = area_size.y - pixel.y - 0.5;
	float index = floor(from_bottom / step_px);
	float within = from_bottom - index * step_px;
	if (index < 0.0 || index >= cells || within > step_px - 1.0) {
		COLOR = vec4(0.0);
	} else {
		float beat = mix(1.0, 0.5 + 0.5 * sin(TIME * 8.0), pulse);
		float mid = index + 0.5;
		vec4 colour = empty_colour;
		if (mid < level) {
			colour = tone;
			if (within > step_px - 2.0) {
				colour.rgb = mix(colour.rgb, vec3(1.0), 0.35);
			}
		}
		if (preview >= 0.0) {
			if (preview < level && mid > preview && mid < level) {
				colour = mix(colour, flash_colour, 0.4 + 0.6 * beat);
			} else if (preview > level && mid > level && mid < preview) {
				colour = mix(colour, gain_colour, 0.4 + 0.6 * beat);
			}
		} else if (mid < level && mid > level - drain_cells) {
			colour.rgb = mix(colour.rgb, vec3(1.0), 0.3 * beat);
		}
		COLOR = colour;
	}
}
