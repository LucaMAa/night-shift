@tool
extends Node3D

const TREE_SCENES: Array[PackedScene] = [
	preload("res://assets/models/forest_tree_a.glb"),
	preload("res://assets/models/forest_tree_b.glb"),
	preload("res://assets/models/forest_tree_c.glb"),
]
const BUSH_SCENES: Array[PackedScene] = [
	preload("res://assets/models/bush_variant_a.glb"),
	preload("res://assets/models/bush_variant_b.glb"),
]
const HALF_SIZE := 20.0
const SIDES := 4

func _ready() -> void:
	_rebuild_forest()

func _rebuild_forest() -> void:
	for child in get_children():
		if child.name != "Collisions":
			child.free()

	var foliage := Node3D.new()
	foliage.name = "Foliage"
	add_child(foliage)
	var rng := RandomNumberGenerator.new()
	rng.seed = 713942

	for side in SIDES:
		_scatter_row(foliage, rng, TREE_SCENES, side, 0, 0.7, 4.5, 6.0, 0.68, 1.28, "Tree")
		_scatter_row(foliage, rng, BUSH_SCENES, side, 0, 2.2, 4.0, 5.0, 0.82, 1.28, "Bush")

func _scatter_row(
	parent: Node3D,
	rng: RandomNumberGenerator,
	scenes: Array[PackedScene],
	side: int,
	row: int,
	row_depth: float,
	min_spacing: float,
	max_spacing: float,
	min_scale: float,
	max_scale: float,
	object_prefix: String
) -> void:
	var distance := rng.randf_range(0.0, 1.8)
	var index := 0
	while distance < HALF_SIZE * 2.0:
		var along := clampf(distance + rng.randf_range(-0.65, 0.65), 0.0, HALF_SIZE * 2.0)
		var depth := row_depth + rng.randf_range(-0.9, 0.9)
		var instance := scenes[rng.randi_range(0, scenes.size() - 1)].instantiate()
		instance.name = "%s_%d_%d_%02d" % [object_prefix, side, row, index]
		parent.add_child(instance)
		instance.position = _edge_position(side, along, depth)
		instance.rotation.y = rng.randf_range(0.0, TAU)
		var uniform_scale := rng.randf_range(min_scale, max_scale)
		instance.scale = Vector3.ONE * uniform_scale
		distance += rng.randf_range(min_spacing, max_spacing)
		index += 1

func _edge_position(side: int, along: float, depth: float) -> Vector3:
	match side:
		0:
			return Vector3(-HALF_SIZE - depth, 0.0, along - HALF_SIZE)
		1:
			return Vector3(along - HALF_SIZE, 0.0, HALF_SIZE + depth)
		2:
			return Vector3(HALF_SIZE + depth, 0.0, HALF_SIZE - along)
		_:
			return Vector3(HALF_SIZE - along, 0.0, -HALF_SIZE - depth)
