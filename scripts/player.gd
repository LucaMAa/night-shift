extends CharacterBody3D


@export var speed: float = 3.5
@export var mouse_sensitivity: float = 0.002
@export var first_mission_text: String = "Trova il generatore e accendilo"

@onready var head: Node3D = $Head
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var interact_label: Label = $CanvasLayer/InteractLabel
@onready var mission_label: Label = $CanvasLayer/MissionLabel

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func set_mission_text(new_text: String) -> void:
	if mission_label != null:
		mission_label.text = new_text

func _ready() -> void:
	interact_label.visible = false
	set_mission_text(first_mission_text)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void: # _unhandled_input scatta solo quando il giocatore preme un tasto o muove il mouse. È perfetto per azioni istantanee (torcia, visuale)
	# 1. Movimento del mouse (Guardarsi attorno)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		# Ruota tutto il Player sull'asse Y (DX/SX)
		rotate_y(-event.relative.x * mouse_sensitivity)
		# Ruota solo la testa sull'asse X (Su/Giù)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		# Limita la rotazione su/giù tra -85 e + 85 (così non fa il giro intero del collo)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	
	# 2. Accendi/Spegni Torcia
	if event.is_action_pressed("toggle_flashlight"):
		flashlight.visible = not flashlight.visible
	
	# 3. Tasto ESC per liberare il mouse (o ricatturarlo con il click)
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else: 
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# 4. Interazione con oggetti tramite Raycast (tasto E)
	if event.is_action_pressed("interact") and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_try_interact()

func _try_interact() -> void:
	# Forza un aggiornamento immediato del raycast prima di leggere cosa colpisce
	interact_ray.force_raycast_update()
	
	if not interact_ray.is_colliding():
		return
	
	var collider := interact_ray.get_collider()
	if collider == null:
		return
	
	# Dato che la CollisionShape può stare su un nodo figlio (es. DoorBody)
	# risaliamo i genitori finchè non troviamo un nodo con il metodo interact()
	var target: Node = collider as Node
	
	# Quando interact_ray.get_collider() colpisce la CollisionShape3D dentro DoorBody, ti restituisce DoorBody (lo StaticBody3D), non il nodo radice Door dove sta lo script door.gd
	# Risalendo con get_parent() finché trova has_method("interact"), il codice funziona sia che lo script stia sul nodo colpito, sia che stia su un genitore (come Door).
	while target != null:
		if target.has_method("interact"):
			target.call("interact")
			return
		target = target.get_parent()

func _update_interact_prompt() -> void:
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		interact_label.visible = false
		return
		
	interact_ray.force_raycast_update()
	if not interact_ray.is_colliding():
		interact_label.visible = false
		return
	
	var target: Node = interact_ray.get_collider() as Node
	while target != null:
		if target.has_method("get_interact_prompt"):
			var prompt_text : String = target.call("get_interact_prompt")
			interact_label.text = prompt_text
			interact_label.visible = prompt_text != ""
			return
		target = target.get_parent()
	interact_label.visible = false
	
func _physics_process(delta: float) -> void: # Gira a intervalli fissi (60 volte al secondo) ed è il posto obbligatorio per la fisica e move_and_slide()
	# 1. Applica la gravità se il player non tocca terra
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# 2. Leggi l'input WASD come un vettore 2D (x = sinistra/destra, y= avanti/indietro)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	
	# 3. Trasforma l'input 2D in una direzione 3D basasta su dove sta guardando il Player
	# transform.basis appresenta la rotazione attuale del Player
	# Se non moltiplicassimo per transform.basis premere W ti farebbe camminare sempre verso il Nord del mondo, anche se ti sei girato a guardare a Sud
	# Multiplicando per la basis, W ti fa andare sempre avanti rispetto a dove stai guardando.
	# .normalized(): Se premi W e D insieme (diagonale), il vettore ha lunghezza $\sqrt{1^2 + 1^2} \approx 1.41$. Senza .normalized(), 
	# cammineresti il 41% più veloce in diagonale! Normalizzandolo, la lunghezza torna sempre a 1.0.
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	
	# 4. Calcola la velocit orizzontale
	if direction: 
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		# Frena dolcemente fino a 0 invece di fermarsi di colpo
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	
	_update_interact_prompt()
	# È la funzione magica di CharacterBody3D. 
	# Legge automaticamente la variabile velocity, sposta il giocatore e, se sbatte contro un muro, lo fa scivolare lungo la parete invece di incastrarlo o farlo rimbalzare.
	move_and_slide()
