extends Node3D

signal player_entered_store

@onready var player: CharacterBody3D = $Player
@onready var generator: Node3D = $Generator/Generator

const STORE_MIN_Z := -15.3
const STORE_MAX_Z := -0.6
const STORE_HALF_WIDTH := 6.4

var _player_has_entered := false
var _generator_restored := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if generator != null and generator.has_signal("generator_turned_on"):
		generator.connect("generator_turned_on", _on_generator_turned_on)

func _physics_process(_delta: float) -> void:
	if _is_player_inside_store():
		if not _player_has_entered:
			_player_has_entered = true
			player_entered_store.emit()
			if _generator_restored:
				player.call("set_mission_text", "Controlla il negozio")
			else:
				player.call("set_mission_text", "Riattiva il generatore")

func _is_player_inside_store() -> bool:
	if player == null:
		return false
	var player_position := player.global_position
	return absf(player_position.x) < STORE_HALF_WIDTH and player_position.z > STORE_MIN_Z and player_position.z < STORE_MAX_Z

func _on_generator_turned_on() -> void:
	_generator_restored = true
	if not _player_has_entered:
		return
	if _is_player_inside_store():
		player.call("set_mission_text", "Controlla il negozio")
	elif player != null and player.has_method("set_mission_text"):
		player.call("set_mission_text", "Rientra nel supermercato")
