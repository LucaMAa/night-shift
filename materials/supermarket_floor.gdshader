shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec2 tile_size = vec2(0.65, 0.65);
uniform vec3 tile_color = vec3(0.38, 0.41, 0.43);
uniform vec3 grout_color = vec3(0.16, 0.18, 0.19);
uniform float grout_width = 0.025;

varying vec3 world_position;

float tile_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 grid = world_position.xz / tile_size;
	vec2 tile_cell = floor(grid);
	vec2 tile_uv = fract(grid);
	float edge = min(min(tile_uv.x, 1.0 - tile_uv.x), min(tile_uv.y, 1.0 - tile_uv.y));
	float grout = 1.0 - smoothstep(grout_width, grout_width + 0.012, edge);
	float variation = (tile_hash(tile_cell) - 0.5) * 0.08;
	float fine_grain = (tile_hash(floor(world_position.xz * 75.0)) - 0.5) * 0.012;
	vec3 ceramic = tile_color + vec3(variation + fine_grain);

	ALBEDO = mix(ceramic, grout_color, grout);
	ROUGHNESS = 0.42;
	METALLIC = 0.0;
}
