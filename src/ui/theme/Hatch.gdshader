shader_type canvas_item;

// The uncertain stretch of the ledger tube: diagonal pixel stripes, 4 px apart.
uniform vec2 area_size = vec2(40.0, 12.0);
uniform vec4 stripe : source_color = vec4(0.96, 0.85, 0.58, 1.0);

void fragment() {
	vec2 pixel = floor(UV * area_size);
	float on = step(mod(pixel.x + pixel.y, 4.0), 1.5);
	COLOR = vec4(stripe.rgb, on * stripe.a);
}
