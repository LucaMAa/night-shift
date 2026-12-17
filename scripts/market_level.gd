extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var generator: Node3D = $Generator/Generator
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if generator != null and generator.has_signal("generator_turned_on"):
		generator.generator_turned_on.connect(_on_generator_turned_on)


func _on_generator_turned_on() -> void:
	if player != null and player.has_method("set_mission_text"):
		player.set_mission_text("Trova la chiave per uscire")
