extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var muzzle: Marker2D = $Muzzle
@onready var camera: Camera2D = $Camera2D

# Drag your Bullet.tscn here in the Inspector, or keep the preload below.
@export var bullet_scene: PackedScene = preload("res://scenes/player/bullet.tscn")

const SPEED = 150.0
const JUMP_VELOCITY = -500.0

var facing_right := true
var shooting := false

func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)

func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# Apply a small downward velocity to keep the player snapped to the floor
		velocity.y = 10.0

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		sprite.play("jump")

	# Horizontal movement
	var direction := Input.get_axis("backward", "forward")

	if direction != 0:
		velocity.x = direction * SPEED
		facing_right = direction > 0
		sprite.flip_h = !facing_right
		
		muzzle.position.x = abs(muzzle.position.x) if facing_right else -abs(muzzle.position.x)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# Fire
	if Input.is_action_just_pressed("fire") and is_on_floor():
		shoot(direction)

	move_and_slide()
	_camera_flip()
	# Safety check: if shooting is true but the active animation was interrupted by something else (like jumping), reset shooting state.
	if shooting and sprite.animation != "fire" and sprite.animation != "walk-fire":
		shooting = false

	# Animation state machine
	if not shooting:
		if not is_on_floor():
			if velocity.y < 0:
				sprite.play("jump")
			else:
				sprite.play("in_air")
		elif direction != 0:
			sprite.play("walk")
		else:
			sprite.play("idle")

func shoot(direction: float) -> void:
	var bullet = bullet_scene.instantiate()
	if "shooter" in bullet:
		bullet.shooter = self
	get_tree().current_scene.add_child(bullet)

	bullet.global_position = muzzle.global_position

	var dir := 1 if facing_right else -1
	bullet.direction = dir

	if bullet.has_node("AnimatedSprite2D"):
		bullet.get_node("AnimatedSprite2D").flip_h = dir < 0

	shooting = true
	if direction != 0:
		sprite.play("walk-fire")
	else:
		sprite.play("fire")

func _on_animation_finished() -> void:
	if sprite.animation == "fire" or sprite.animation == "walk-fire":
		shooting = false
func _camera_flip() -> void:
	var target_x = 140 if facing_right else -140

	var tween = create_tween()
	tween.tween_property(camera, "position:x", target_x, 2) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)
