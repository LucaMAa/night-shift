shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform bool store_wall_style = true;
uniform float block_width = 0.4;
uniform float block_height = 0.2;
uniform float mortar_width = 0.008;
uniform vec3 block_color = vec3(0.72, 0.70, 0.64);
uniform vec3 mortar_color = vec3(0.37, 0.37, 0.34);
uniform vec3 fascia_color = vec3(0.30, 0.12, 0.105);
uniform vec3 baseboard_color = vec3(0.075, 0.082, 0.083);
uniform vec2 ceiling_tile_size = vec2(0.6, 0.6);

varying vec3 world_position;
varying vec3 world_normal;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = abs(normalize(world_normal));
	bool horizontal_surface = n.y > 0.7;
	vec2 surface_position = horizontal_surface
		? world_position.xz
		: (n.x > n.z ? world_position.zy : world_position.xy);

	if (!store_wall_style || horizontal_surface) {
		vec2 ceiling_grid = surface_position / ceiling_tile_size;
		vec2 ceiling_uv = fract(ceiling_grid);
		float ceiling_edge = min(
			min(ceiling_uv.x, 1.0 - ceiling_uv.x),
			min(ceiling_uv.y, 1.0 - ceiling_uv.y)
		);
		float seam = 1.0 - smoothstep(0.006, 0.018, ceiling_edge);
		float panel_variation = (hash2(floor(ceiling_grid)) - 0.5) * 0.025;
		ALBEDO = mix(vec3(0.78, 0.79, 0.77) + panel_variation, vec3(0.43, 0.45, 0.45), seam);
		ROUGHNESS = 0.82;
	} else {
		float row = floor(world_position.y / block_height);
		vec2 block_grid = vec2(
			(surface_position.x + mod(row, 2.0) * block_width * 0.5) / block_width,
			world_position.y / block_height
		);
		vec2 block_uv = fract(block_grid);
		float block_edge = min(
			min(block_uv.x, 1.0 - block_uv.x),
			min(block_uv.y, 1.0 - block_uv.y)
		);
		float mortar = 1.0 - smoothstep(mortar_width, mortar_width + 0.012, block_edge);
		float block_variation = (hash2(floor(block_grid)) - 0.5) * 0.055;
		float fine_grain = (hash2(floor(surface_position * 70.0)) - 0.5) * 0.012;
		vec3 painted_block = block_color + vec3(block_variation + fine_grain);
		vec3 wall_color = mix(painted_block, mortar_color, mortar);

		float baseboard = 1.0 - smoothstep(0.135, 0.155, world_position.y);
		float fascia = smoothstep(1.20, 1.22, world_position.y)
			* (1.0 - smoothstep(1.48, 1.50, world_position.y));
		float trim_top = 1.0 - smoothstep(0.014, 0.026, abs(world_position.y - 1.50));
		float trim_bottom = 1.0 - smoothstep(0.014, 0.026, abs(world_position.y - 1.20));
		wall_color = mix(wall_color, fascia_color, fascia);
		wall_color = mix(wall_color, vec3(0.22, 0.095, 0.085), max(trim_top, trim_bottom));
		wall_color = mix(wall_color, baseboard_color, baseboard);

		ALBEDO = wall_color;
		ROUGHNESS = mix(0.88, 0.68, fascia);
		ROUGHNESS = mix(ROUGHNESS, 0.91, baseboard);
	}
	METALLIC = 0.0;
}
