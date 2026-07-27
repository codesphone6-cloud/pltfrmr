extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var speed := 700.0
var direction := 1
var hit := false
var shooter: Node2D = null

func _ready() -> void:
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

	sprite.play("impact")
	await sprite.animation_finished
	queue_free()
