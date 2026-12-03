class_name Bullet
extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var speed := 700.0
@export var damage := 20.0
var direction := 1
var hit := false
var shooter: Node2D = null

func take_damage() -> void:
	pass

func _ready() -> void:
	print("I was shot")
	add_to_group("bullets")
	sprite.play("flying")
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)

func _physics_process(delta: float) -> void:
	if hit:
		return
	
	position.x += speed * direction * delta

func _on_hit(body) -> void:
	if body == shooter:
		return
	if hit:
		return
	
	hit = true
	speed = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	if body.has_method("take_damage"):
		var knockback_dir = Vector2.RIGHT if direction > 0 else Vector2.LEFT
		body.take_damage(damage, knockback_dir * 150.0)
	
	sprite.play("impact")
	await sprite.animation_finished
	queue_free()
