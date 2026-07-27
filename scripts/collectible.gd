extends Node2D

@export var type: String = ""
@export var value: float = 1.0

func _ready() -> void:
	var area = get_node_or_null("Area2D")
	if area:
		area.body_entered.connect(_on_body_entered)
	else:
		push_warning("Collectible: No Area2D child found on " + name)

	var anim_sprite = get_node_or_null("AnimatedSprite2D")
	if anim_sprite:
		if anim_sprite.sprite_frames.has_animation("idle"):
			anim_sprite.play("idle")
		elif anim_sprite.sprite_frames.has_animation("default"):
			anim_sprite.play("default")


func _process(delta: float) -> void:
	if type.to_lower().strip_edges() == "health":
		var area = get_node_or_null("Area2D")
		if area:
			for body in area.get_overlapping_bodies():
				if body == Global.player or body.name == "Player" or body.has_method("heal"):
					var player_node = body
					if not player_node.has_method("heal") and Global.player:
						player_node = Global.player
					
					if player_node.has_method("heal"):
						if player_node.current_health + value <= player_node.max_health:
							_collect(player_node)
							break

func _on_body_entered(body: Node) -> void:
	if body == Global.player or body.name == "Player" or body.has_method("heal"):
		if type.to_lower().strip_edges() == "health":
			var player_node = body
			if not player_node.has_method("heal") and Global.player:
				player_node = Global.player
			
			if player_node.has_method("heal"):
				if player_node.current_health + value > player_node.max_health:
					return # Do not pick up
		
		_collect(body)

func _collect(body: Node) -> void:
	var t = type.to_lower().strip_edges()
	match t:
		"ammo":
			Global.ammo += int(value)
		"coin":
			Global.coins += int(value)
		"gems", "gem":
			Global.gems += int(value)
		"health":
			if body.has_method("heal"):
				body.heal(value)
			elif Global.player and Global.player.has_method("heal"):
				Global.player.heal(value)
		"key":
			Global.keys += int(value)
		"life", "lives":
			Global.lives += int(value)
		"rings", "ring":
			Global.rings += int(value)
		"energy":
			Global.current_energy += value
		"star", "stars":
			Global.stars += int(value)
		_:
			push_warning("Collectible: Unknown type: " + type)
			return
	
	queue_free()
