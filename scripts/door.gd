extends Node3D

@export var open_angle_deg: float = -90.0 # Gradi di apertura
@export var anim_speed: float = 6.0 # Velocità con cui ruota la porta
@export var is_locked: bool = false # Ci tornerà utile per la porta chiusa a chiave
@export var prompt_open: String = "Apri porta [E]"
@export var prompt_close: String = "Chiudi porta [E]"
@export var prompt_locked: String = "Chiusa a chiave"

@onready var hinge: Node3D = $Hinge
var is_open := false

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	# Calcola l'angolo obiettivo in gradi sull'asse Y
	var target_deg := open_angle_deg if is_open else 0.0
	var target_rad := deg_to_rad(target_deg)
	
	# Interpola dolcemente l'angolo attuale verso quello obiettivo
	# lerp (linear interpolation) sposta un valore un po' alla volta verso un obiettivo. 
	# Usare lerp_angle (invece di lerp normale) è una finezza da pro perché gestisce correttamente i giri angolari senza "scatti" strani attorno a ±180°. 
	# Moltiplicando per anim_speed * delta la velocità resta uniforme anche se i FPS cambiano.
	hinge.rotation.y = lerp_angle(hinge.rotation.y, target_rad, anim_speed * delta)

func get_interact_prompt() -> String:
	if is_locked:
		return prompt_locked
	return prompt_close if is_open else prompt_open

func interact() -> void:
	if is_locked:
		return
	set_open(not is_open)

func set_open(open: bool, instant: bool = false) -> void:
	if is_locked and open:
		return
	is_open = open
	if instant and hinge != null:
		hinge.rotation.y = deg_to_rad(open_angle_deg if is_open else 0.0)
