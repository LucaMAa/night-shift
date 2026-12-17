extends CharacterBody3D


@export var speed: float = 3.5
@export var mouse_sensitivity: float = 0.002
@export var first_mission_text: String = "Entra nel negozio"

@onready var head: Node3D = $Head
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var interact_label: Label = $CanvasLayer/InteractLabel
@onready var mission_label: Label = $CanvasLayer/MissionLabel
@onready var intro_overlay: Control = $CanvasLayer/IntroOverlay
@onready var intro_heading: Label = $CanvasLayer/IntroOverlay/Heading
@onready var intro_story: Label = $CanvasLayer/IntroOverlay/StoryText

const INTRO_DATA_PATH := "res://data/intro.json"

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _intro_active := true
var _intro_cards: Array[Dictionary] = []

func set_mission_text(new_text: String) -> void:
	if mission_label != null:
		mission_label.text = new_text

func _ready() -> void:
	interact_label.visible = false
	set_mission_text(first_mission_text)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	intro_overlay.visible = true
	intro_overlay.modulate.a = 1.0
	_intro_cards = _load_intro_cards()
	if _intro_cards.is_empty():
		_finish_intro()
		return
	_play_intro()

func _load_intro_cards() -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not FileAccess.file_exists(INTRO_DATA_PATH):
		push_error("Intro data file is missing: " + INTRO_DATA_PATH)
		return cards

	var file := FileAccess.open(INTRO_DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open intro data file: " + INTRO_DATA_PATH)
		return cards

	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK:
		push_error("Could not parse intro data: " + parser.get_error_message())
		return cards

	var parsed: Variant = parser.data
	if not parsed is Dictionary or not parsed.get("cards") is Array:
		push_error("Intro data JSON must contain a cards array.")
		return cards

	var entries: Array = parsed["cards"]
	if entries.is_empty():
		push_error("Intro data JSON must contain at least one card.")
		return cards

	for index in entries.size():
		var entry: Variant = entries[index]
		if not entry is Dictionary or not entry.get("heading") is String or not entry.get("story") is String:
			push_error("Intro card %d must contain string heading and story fields." % index)
			return []
		cards.append(entry)

	return cards

func _unhandled_input(event: InputEvent) -> void: # _unhandled_input scatta solo quando il giocatore preme un tasto o muove il mouse. È perfetto per azioni istantanee (torcia, visuale)
	if _intro_active:
		if event is InputEventKey and event.pressed and not event.echo \
				or event is InputEventMouseButton and event.pressed \
				or event is InputEventJoypadButton and event.pressed:
			_finish_intro()
			get_viewport().set_input_as_handled()
		return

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

func _play_intro() -> void:
		for card in _intro_cards:
			if not _intro_active:
				return

			intro_heading.text = card["heading"]
			intro_story.text = ""
			intro_heading.modulate.a = 0.0
			intro_story.modulate.a = 1.0

			var fade_in := create_tween()
			fade_in.set_parallel(true)
			fade_in.tween_property(intro_heading, "modulate:a", 1.0, 0.35)
			await fade_in.finished
			if not _intro_active:
				return

			var story: String = card["story"]
			for character_index in story.length():
				if not _intro_active:
					return
				intro_story.text = story.substr(0, character_index + 1)
				await get_tree().create_timer(0.008).timeout

			await get_tree().create_timer(1.0).timeout
			if not _intro_active:
				return

			var fade_out := create_tween()
			fade_out.set_parallel(true)
			fade_out.tween_property(intro_heading, "modulate:a", 0.0, 0.3)
			fade_out.tween_property(intro_story, "modulate:a", 0.0, 0.3)
			await fade_out.finished

		_finish_intro()

func _finish_intro() -> void:
		if not _intro_active:
			return
		_intro_active = false
		intro_overlay.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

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
	if _intro_active:
		velocity = Vector3.ZERO
		return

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
