extends Node2D

@export var damage: float = 40.0
@export var knockback_force: float = 400.0

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var detection_area: Area2D = get_node_or_null("detection_area")
@onready var hitzone: Area2D = get_node_or_null("hitzone")

var is_blasting := false
var damage_applied := false

func _ready() -> void:
	if not sprite or not detection_area or not hitzone:
		push_warning("mine.gd: Required child nodes not found.")
		return
		
	sprite.play("idle")
	detection_area.body_entered.connect(_on_detection_area_body_entered)

func _on_detection_area_body_entered(body: Node) -> void:
	if is_blasting:
		return
		
	if body == Global.player or body.has_method("take_damage"):
		trigger_blast()

func trigger_blast() -> void:
	is_blasting = true
	damage_applied = false
	if sprite:
		sprite.frame_changed.connect(_on_blast_frame_changed)
		sprite.play("blast")
		await sprite.animation_finished
		# Fallback in case animation finishes without triggering frame 2
		if not damage_applied:
			_apply_blast_damage()
	else:
		_apply_blast_damage()
		
	queue_free()

func _on_blast_frame_changed() -> void:
	if sprite.animation == "blast" and sprite.frame >= 1:
		_apply_blast_damage()

func _apply_blast_damage() -> void:
	if damage_applied:
		return
	damage_applied = true
	
	if sprite and sprite.frame_changed.is_connected(_on_blast_frame_changed):
		sprite.frame_changed.disconnect(_on_blast_frame_changed)
		
	if hitzone:
		for body in hitzone.get_overlapping_bodies():
			if body.has_method("take_damage"):
				var knockback_dir := (body.global_position - global_position).normalized()
				if knockback_dir == Vector2.ZERO:
					knockback_dir = Vector2.UP
				
				# Combine direction and standard upward boost to lift player off floor
				var knockback_vel = (knockback_dir + Vector2.UP * 0.5).normalized() * knockback_force
				body.take_damage(damage, knockback_vel)


func _on_detection_area_area_entered(area: Area2D) -> void:
	trigger_blast()
