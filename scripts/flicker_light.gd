extends Light3D

signal flickered

@export var base_energy: float = 2.0
@export var initial_energy: float = -1.0
@export var min_flicker_energy: float = 0.05   # Quasi spento durante il guasto
@export var max_flicker_energy: float = 2.8    # Leggero picco del ballast/reattore
@export var initial_max_flicker_energy: float = -1.0
@export var min_wait_time: float = 0.03        # Pausa minima (molto rapida per scariche)
@export var max_wait_time: float = 1.4         # Pausa massima tra un disturbo e l'altro
@export var burst_chance: float = 0.35         # Probabilità di fare una "raffica" di sfarfallii
@export var is_broken_off: bool = false
@export var fixed_when_restored: bool = true


# Opzionale: se attivato, sposta la luce in un punto casuale dentro il negozio all'avvio
@export var randomize_position_on_start: bool = false # se lo spunti nell'Inspector su una o più luci, ad ogni partita la luce compare in un punto casuale all'interno del rettangolo del supermercato (X da -5 a 5, Z da -14 a -2, altezza 3.0).
@export var room_min_xz: Vector2 = Vector2(-5.0, -14.0)
@export var room_max_xz: Vector2 = Vector2(5.0, -2.0)
@export var ceiling_y: float = 3.0


var _wait_timer: float = 0.0
var _burst_remaining: int = 0 #Invece di fare un singolo "tic" ogni 0.06s, a volte parte una piccola raffica di 2–5 scatti rapidi (0.02–0.08s), 
# seguita da pause lunghe e variabili (fino a 1.4s o più). Questo rompe completamente la regolarità.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _active_base_energy: float = 0.0
var _active_max_flicker_energy: float = 0.0
var _fixed_after_restore := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_rng.randomize() # Inizializza il generatore casuale con un seme diverso ad ogni avvio, così le luci non fanno sempre lo stesso identico pattern.
	
	if randomize_position_on_start:
		position = Vector3(
			_rng.randf_range(room_min_xz.x, room_max_xz.x),
			ceiling_y,
			_rng.randf_range(room_min_xz.y, room_max_xz.y)
		)
	_active_base_energy = base_energy if initial_energy < 0.0 else initial_energy
	_active_max_flicker_energy = max_flicker_energy if initial_max_flicker_energy < 0.0 else initial_max_flicker_energy
	light_energy = 0.0 if is_broken_off else _active_base_energy
	_schedule_next_event(true)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if is_broken_off:
		light_energy = 0.0
		return
	if _fixed_after_restore:
		light_energy = _active_base_energy
		return
	_wait_timer -= delta
	if _wait_timer > 0 :
		return

	# Quando scade il timer decidiamo cosa fare in modo irregolare
	if _burst_remaining > 0:
		# Siamo dentro una raffica irregolare ( es. 2-5 scatti veloci)
		_burst_remaining -= 1
		if _rng.randf() < 0.65:
			# Calo improvviso o spegmimento momentaneo
			light_energy = _rng.randf_range(min_flicker_energy, _active_base_energy * 0.4)
		else:
			# Breve guizzo di energia
			light_energy = _rng.randf_range(_active_base_energy * 0.8, _active_max_flicker_energy)
		flickered.emit()
		_wait_timer = _rng.randf_range(0.02, 0.08)
	else:
		# Torniamo alla luce normale e decidiamo quando avverà il prossimo disturbo
		light_energy = lerp(light_energy, _active_base_energy, 0.75)
		if _rng.randf() < burst_chance:
			_burst_remaining = _rng.randi_range(2, 5)
			_wait_timer = _rng.randf_range(0.03, 0.12)
		else:
			_wait_timer = _rng.randf_range(min_wait_time, max_wait_time)
			
func _schedule_next_event(is_initial: bool = false) -> void:
	if is_initial:
		_wait_timer = _rng.randf_range(0.1, 1.0)
	else:
		_wait_timer = _rng.randf_range(min_wait_time, max_wait_time)

# Metodo comodo da chiamare in futuro (es . quando parte un evento o si accende il generatore)
func set_broken(broken: bool) -> void:
	is_broken_off = broken
	_burst_remaining = 0
	_fixed_after_restore = false
	if is_broken_off:
		light_energy = 0.0
	elif fixed_when_restored:
		_fixed_after_restore = true
		_active_base_energy = base_energy
		_active_max_flicker_energy = max_flicker_energy
		light_energy = base_energy
	else:
		_active_base_energy = base_energy
		_active_max_flicker_energy = max_flicker_energy
		light_energy = base_energy
