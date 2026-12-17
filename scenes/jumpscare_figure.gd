extends Node3D

@export var player_path: NodePath
@export var min_interval: float = 18.0 # Tempo minimo tra un jumpscare e l'altro (secondi)
@export var max_interval: float = 35.0 # Tempo massimo tra un jumpscare e l'altro
@export var spawn_distance: float = 1.4 # Quanto davanti spawna (metri)
@export var visibile_duration: float = 3.0 # Quanto resta visibile prima di despawnare
@export var floor_y: float = 0.12 # Altezza del pavimento del supermercato

@onready var scare_sound: AudioStreamPlayer3D = get_node_or_null("ScareSound") # Evita errori nel caso tu non abbia ancora aggiunto il nodo AudioStreamPlayer3D o il file audio.

var _player: CharacterBody3D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _cooldown_timer: float = 0.0
var _visible_timer: float = 0.0
var _is_scaring: bool = false

func _ready() -> void:
	_rng.randomize()
	visible = false
	
	if player_path != NodePath():
		_player = get_node_or_null(player_path) as CharacterBody3D
	
	# Parte con un'attesa casuale prima del primo jumpscare
	_cooldown_timer = _rng.randf_range(min_interval, max_interval)
	
func _process(delta: float) -> void:
	if _player == null:
		return
	if _is_scaring:
		# Conta quanto deve restare visibile la figura
		_visible_timer -= delta
		if _visible_timer <= 0.0:
			_end_scare()
		return
	# Aspetta il prossimo jumpscare
	_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		trigger_scare()
		

func trigger_scare() -> void: #Oltre al timer casuale, potrai chiamare trigger_scare() a comando da qualsiasi altro evento (per esempio: appena il giocatore accende il generatore)
	if _player == null:
		return
	
	# Calcola un punto esattamente davanti a dove guarda il player (-Z locale del player)
	var forward: Vector3 = -_player.global_transform.basis.z # In Godot, -Z è la direzione "avanti" di un nodo. Prendendo il forward del Player, 
	# azzerando y (così la figura resta dritta in piedi e non inclinata se il giocatore guarda in alto o in basso) e moltiplicando per spawn_distance, 
	# la figura compare esattamente nel cono della torcia!
	forward.y = 0.0
	forward = forward.normalized()
	
	var spawn_pos: Vector3 = _player.global_position + (forward * spawn_distance)
	spawn_pos.y = floor_y
	global_position = spawn_pos
	
	# Ruota la figura affinchè guardi dritta verso il player
	var look_target: Vector3 = Vector3(_player.global_position.x, global_position.y, _player.global_position.z)
	if not global_position.is_equal_approx(look_target):
		look_at(look_target, Vector3.UP, true)
	
	# Mostra la figura e avvia il suono se presente
	visible = true
	_is_scaring = true
	_visible_timer = visibile_duration
	
	if scare_sound != null and scare_sound.stream != null:
		scare_sound.play()

func _end_scare() -> void:
	visible = false
	_is_scaring = false
	_cooldown_timer = _rng.randf_range(min_interval, max_interval)
