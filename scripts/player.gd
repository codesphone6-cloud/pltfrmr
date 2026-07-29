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

@export var max_health: float = 100.0
var current_health: float = 100.0
var is_knocked_back := false

@export var fire_rate: float = 0.3
var fire_cooldown_timer: float = 0.0
var bullets_in_magazine: int = 6

@export var dash_distance: float = 100.0
@export var dash_speed: float = 400.0
@export var dash_energy_cost: float = 20.0
var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	Global.player = self
	Global.is_game_over = false
	Global.player_health_changed.emit(current_health, max_health)

func _exit_tree() -> void:
	if Global.player == self:
		Global.player = null

func take_damage(amount: float, knockback_velocity: Vector2 = Vector2.ZERO) -> void:
	if current_health <= 0.0 or is_dashing:
		return
		
	current_health = clamp(current_health - amount, 0.0, max_health)
	Global.player_health_changed.emit(current_health, max_health)
	
	if knockback_velocity != Vector2.ZERO:
		velocity = knockback_velocity
		is_knocked_back = true
		var timer = get_tree().create_timer(0.25)
		timer.timeout.connect(func(): is_knocked_back = false)
		
	if current_health <= 0.0:
		die()

func heal(amount: float) -> void:
	current_health = clamp(current_health + amount, 0.0, max_health)
	Global.player_health_changed.emit(current_health, max_health)

func die() -> void:
	print("Player died!")
	if Global.lives > 0:
		Global.lives -= 1
		Global.player_died.emit()
		get_tree().call_deferred("reload_current_scene")
	else:
		Global.is_game_over = true
		Global.player_died.emit()
		set_physics_process(false)
		is_knocked_back = false
		velocity = Vector2.ZERO
		if sprite:
			sprite.play("idle")


func _physics_process(delta: float) -> void:
	if fire_cooldown_timer > 0.0:
		fire_cooldown_timer -= delta
		
	if is_dashing:
		dash_timer -= delta
		velocity = dash_direction * dash_speed
		if dash_timer <= 0.0:
			is_dashing = false
		move_and_slide()
		_camera_flip()
		return

	if Input.is_action_just_pressed("dash") and Global.current_energy >= dash_energy_cost:
		start_dash()
		velocity = dash_direction * dash_speed
		move_and_slide()
		_camera_flip()
		return
		
	var direction := Input.get_axis("backward", "forward")

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# Apply a small downward velocity to keep the player snapped to the floor
		velocity.y = 10.0

	if not is_knocked_back:
		# Jump
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY
			sprite.play("jump")

		# Horizontal movement
		if direction != 0:
			velocity.x = direction * SPEED
			facing_right = direction > 0
			sprite.flip_h = !facing_right
			
			muzzle.position.x = abs(muzzle.position.x) if facing_right else -abs(muzzle.position.x)
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
	else:
		# Apply friction/damping to control horizontal speed decay while knocked back
		velocity.x = move_toward(velocity.x, 0, 8.0)

	# Fire
	if Input.is_action_just_pressed("fire") and is_on_floor() and fire_cooldown_timer <= 0.0:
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
	if bullets_in_magazine <= 0:
		if Global.ammo > 0:
			Global.ammo -= 1
			bullets_in_magazine = 6
		else:
			print("Out of ammo!")
			return

	bullets_in_magazine -= 1
	fire_cooldown_timer = fire_rate

	var bullet = bullet_scene.instantiate()
	print(bullet.name)
	if "shooter" in bullet:
		bullet.shooter = self
	#get_tree().current_scene.add_child(bullet)
	self.add_child(bullet)
	bullet.top_level = true
	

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

func start_dash() -> void:
	is_dashing = true
	dash_timer = dash_distance / dash_speed
	
	var direction := Input.get_axis("backward", "forward")
	if direction != 0:
		dash_direction = Vector2.RIGHT if direction > 0 else Vector2.LEFT
	else:
		dash_direction = Vector2.RIGHT if facing_right else Vector2.LEFT
		
	Global.current_energy -= dash_energy_cost
	if sprite:
		sprite.play("walk")
