extends Node2D

@export var damage: float = 20.0
@export var knockback_force: float = 300.0
@export var idle_duration: float = 5.0
@export var fire_duration: float = 10.0

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var hitzone: Area2D = get_node_or_null("hitzone")

var is_active := false

func _ready() -> void:
	if not sprite or not hitzone:
		push_warning("flames.gd: Required child nodes ('AnimatedSprite2D' or 'hitzone') not found. Disabling flames logic.")
		return
		
	hitzone.body_entered.connect(_on_body_entered)
	_run_flame_cycle()

func _run_flame_cycle() -> void:
	while is_inside_tree():
		# --- IDLE STATE ---
		is_active = false
		if sprite:
			sprite.play("idle")
		
		$hitzone/CollisionShape2D.disabled = true
		
		await get_tree().create_timer(idle_duration).timeout
		$hitzone/CollisionShape2D.disabled = false
		if not is_inside_tree():
			return
		
		# --- FIRE STATE ---
		is_active = true
		if sprite:
			sprite.play("fire")
		
		# Damage any bodies currently inside the hitzone when fire activates
		if hitzone:
			for body in hitzone.get_overlapping_bodies():
				_damage_body(body)
				
		await get_tree().create_timer(fire_duration).timeout

func _on_body_entered(body: Node) -> void:
	if is_active:
		_damage_body(body)

func _damage_body(body: Node) -> void:
	if body.has_method("take_damage"):
		var knockback_dir = (body.global_position - global_position).normalized()
		if knockback_dir == Vector2.ZERO:
			knockback_dir = Vector2.UP
		
		# Combine direction and standard upward boost to lift player off floor
		var knockback_vel = (knockback_dir + Vector2.UP * 0.5).normalized() * knockback_force
		body.take_damage(damage, knockback_vel)
