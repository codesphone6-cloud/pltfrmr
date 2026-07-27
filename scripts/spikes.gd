extends Node2D

@export var damage: float = 20.0
@export var knockback_force: float = 300.0

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitzone: Area2D = $hitzone

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if animated_sprite_2d:
		animated_sprite_2d.play("idle")
	if hitzone:
		hitzone.body_entered.connect(_on_hitzone_body_entered)

func _on_hitzone_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		var knockback_dir = (body.global_position - global_position).normalized()
		if knockback_dir == Vector2.ZERO:
			knockback_dir = Vector2.UP
		
		# Combine direction and standard upward boost to lift player off floor
		var knockback_vel = (knockback_dir + Vector2.UP * 0.5).normalized() * knockback_force
		body.take_damage(damage, knockback_vel)
