shader_type canvas_item;

// ART_BIBLE 6.1: a ring of dither pixels. 2x2 pixel cells alternate in a checker, the ring is 3 px thick.
uniform vec2 centre = vec2(0.0);
uniform float radius = 0.0;
uniform vec2 area_size = vec2(100.0);
uniform vec4 ring_colour : source_color = vec4(0.91, 0.72, 0.29, 1.0);

void fragment() {
	vec2 pixel = floor(UV * area_size);
	float distance_to_centre = length(pixel + vec2(0.5) - centre);
	float on_ring = step(abs(distance_to_centre - radius), 1.5) * step(2.0, radius);
	vec2 cell = floor(pixel / 2.0);
	float checker = 1.0 - step(0.5, mod(cell.x + cell.y, 2.0));
	COLOR = vec4(ring_colour.rgb, on_ring * checker * ring_colour.a);
}
