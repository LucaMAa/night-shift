extends Node3D

# Segnale emesso quando il giocatore accende il generatore:
# potremo collegarlo al livello/gestore incarichi in futuro

signal generator_turned_on #i segnali sono il modo migliore per far comunicare due oggetti senza legarli strettamente tra loro. 
# Quando il generatore si accende, "grida" generator_turned_on.emit(), e chi è in ascolto (es. il gestore dei compiti o una porta) reagisce di conseguenza.

@export var prompt_off: String = "Accendi generatore [E]"
@export var prompt_on: String = "Generatore già acceso"
@export var flicker_lights_parent_path: NodePath # Ti permette di trascinare direttamente il nodo Lighting dall'Inspector senza scrivere percorsi a mano nel codice.

var is_on := false

func get_interact_prompt() -> String:
	return prompt_on if is_on else prompt_off
	
func interact() -> void:
	if is_on:
		return
	is_on = true
	
	if flicker_lights_parent_path != NodePath():
		var lights_node: Node = get_node_or_null(flicker_lights_parent_path)
		if lights_node != null:
			_on_power_restored(lights_node)
	
	generator_turned_on.emit()

func _on_power_restored(lights_root: Node) -> void:
	# Cerca tutte le luci sotto Lighting che hanno il metodo set_broken
	for child in lights_root.get_children():
		if child.has_method("set_broken"):
			child.call("set_broken", false)
