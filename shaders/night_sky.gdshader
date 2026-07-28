shader_type canvas_item;

uniform sampler2D star_texture : source_color, filter_nearest;
uniform float density : hint_range(1.0, 50.0) = 15.0;
uniform float star_scale : hint_range(0.05, 1.0) = 0.3;
uniform vec2 scroll_speed = vec2(0.05, 0.0);
uniform float twinkle_speed : hint_range(0.1, 10.0) = 3.0;

// Simple pseudo-random function
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	// Apply scrolling
	vec2 uv = UV + scroll_speed * TIME;
	
	// Scale UV by density to create grid cells
	vec2 grid_uv = uv * density;
	vec2 cell_id = floor(grid_uv);
	vec2 local_uv = fract(grid_uv) - 0.5; // range [-0.5, 0.5]
	
	// Pseudo-random offset for each star inside its cell to distribute them evenly but not strictly on a grid
	float cell_hash = hash(cell_id);
	vec2 offset = vec2(
		(hash(cell_id + vec2(1.0, 0.0)) - 0.5) * 0.4,
		(hash(cell_id + vec2(0.0, 1.0)) - 0.5) * 0.4
	);
	
	// Local coordinates from the star center
	vec2 p = local_uv - offset;
	
	float star_intensity = 0.0;
	
	// Twinkle factor (sparkle)
	float twinkle = 0.4 + 0.6 * sin(TIME * twinkle_speed + cell_hash * 6.28318);
	
	// Filter density: only draw if cell_hash is below threshold
	if (cell_hash < 0.7) {
		// Map local offset coordinates to texture UV [0, 1] based on scale
		vec2 tex_uv = p / star_scale + 0.5;
		
		if (tex_uv.x >= 0.0 && tex_uv.x <= 1.0 && tex_uv.y >= 0.0 && tex_uv.y <= 1.0) {
			vec4 tex_color = texture(star_texture, tex_uv);
			// Since user requested only black for the sky and white stars, we treat the texture as a grayscale mask
			// using either its color intensity or its alpha channel
			star_intensity = max(tex_color.r, tex_color.a);
		}
	}
	
	// Output color (strictly black for sky, white twinkling stars)
	COLOR = vec4(vec3(star_intensity * twinkle), 1.0);
}
