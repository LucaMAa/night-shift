extends StaticBody3D

@export var drawer_open_offset: Vector3 = Vector3(0.0, 0.0, 0.38)
@export var animation_duration: float = 0.3

var _drawer: Node3D
var _closed_position: Vector3
var _is_open := false
var _drawer_tween: Tween

func _ready() -> void:
	_drawer = find_child("CashDrawerSlide", true, false) as Node3D
	if _drawer == null:
		push_error("CheckoutCounter: the imported model is missing the CashDrawerSlide node.")
		return
	_closed_position = _drawer.position

func get_interact_prompt() -> String:
	return "E - Chiudi cassa" if _is_open else "E - Apri cassa"

func interact() -> void:
	if _drawer == null:
		return

	_is_open = not _is_open
	if _drawer_tween != null and _drawer_tween.is_running():
		_drawer_tween.kill()

	var target_position := _closed_position + (drawer_open_offset if _is_open else Vector3.ZERO)
	_drawer_tween = create_tween()
	_drawer_tween.tween_property(_drawer, "position", target_position, animation_duration)
