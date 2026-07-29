extends Node3D

func _process(delta: float) -> void:
	var bullets_in_scene = get_tree().get_nodes_in_group("bullets")
	var count :int = 0
	for bullet in bullets_in_scene:
		print("bullet in test: ", bullet.name)
		count += 1
	print(count)
