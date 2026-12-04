shader_type canvas_item;

// Dims everything outside the holes and rings each hole and pulse target.
// Rects are x, y, width, height in pixels of the overlay.
uniform vec4 holes[6];
uniform vec4 pulses[6];
uniform int hole_count = 0;
uniform int pulse_count = 0;
uniform bool dim_on = true;
uniform vec2 area_size = vec2(1280.0, 720.0);
uniform vec4 dim_colour : source_color = vec4(0.0, 0.0, 0.04, 0.36);
uniform vec4 hole_ring : source_color = vec4(0.96, 0.85, 0.58, 1.0);
uniform vec4 pulse_ring : source_color = vec4(0.41, 0.62, 0.68, 1.0);

float rect_dist(vec2 p, vec4 r, float grow) {
	vec2 half_size = r.zw * 0.5 + vec2(grow);
	vec2 d = abs(p - (r.xy + r.zw * 0.5)) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = UV * area_size;
	float pulse = 0.55 + 0.45 * sin(TIME * 6.0);
	vec4 out_colour = vec4(0.0);
	if (dim_on && hole_count > 0) {
		bool inside = false;
		for (int i = 0; i < 6; i++) {
			if (i < hole_count && rect_dist(p, holes[i], 5.0) <= 0.0) {
				inside = true;
			}
		}
		if (!inside) {
			out_colour = dim_colour;
		}
	}
	for (int i = 0; i < 6; i++) {
		if (i < hole_count && abs(rect_dist(p, holes[i], 4.0)) <= 1.5) {
			out_colour = vec4(hole_ring.rgb, pulse);
		}
		if (i < pulse_count && abs(rect_dist(p, pulses[i], 4.0)) <= 1.5) {
			out_colour = vec4(pulse_ring.rgb, pulse);
		}
	}
	COLOR = out_colour;
}
