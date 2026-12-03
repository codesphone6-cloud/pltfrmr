extends CharacterBody2D

enum State { IDLE, PATROL, CHASE, ATTACK, HIT, DEATH }
var current_state: State = State.IDLE

@export var patrol_distance: float = 120.0
@export var maximum_chase_distance: float = 350.0
@export var health: float = 50.0
@export var attack_dmg: float = 15.0
@export var walk_speed: float = 60.0
@export var jump_velocity: float = -350.0
@export var attack_cooldown_duration: float = 1.0
@export var attack_trigger_range: float = 200.0
@export var contact_damage: float = 10.0
@export var contact_cooldown: float = 0.5
@export var bullet_scene: PackedScene = preload("res://scenes/player/bullet.tscn")
@export_range(0.0, 100.0) var dodge_chance: float = 30.0

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var los1: RayCast2D = $los1
@onready var los2: RayCast2D = $los2

var origin_x: float = 0.0
var patrol_target_x: float = 0.0
var patrol_step: int = 0 # 0: right, 1: left, 2: origin
var idle_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var attack_timer: float = 0.0
var contact_cooldown_timer: float = 0.0
var is_facing_right: bool = true
var is_dead: bool = false
var is_knocked_back: bool = false
var attack_performed: bool = false
var evaluated_bullets: Array[Bullet] = []

func _ready() -> void:
	# Set origin
	origin_x = global_position.x
	# Set first patrol target (right)
	patrol_target_x = origin_x + patrol_distance
	
	# Connect animation finished signal
	if animated_sprite_2d:
		animated_sprite_2d.animation_finished.connect(_on_animation_finished)
		animated_sprite_2d.play("idle")
	
	# Reset raycast rotations to 0 to control them purely by target_position
	los1.rotation = 0.0
	los2.rotation = 0.0
	
	# Set initial target positions (los1 length matches maximum chase distance)
	los1.target_position = Vector2(maximum_chase_distance, 0.0)
	los2.target_position = Vector2(80.0, 60.0)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
		
	if contact_cooldown_timer > 0.0:
		contact_cooldown_timer -= delta
		
	# Apply Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	# Skip AI control if knocked back
	if is_knocked_back:
		velocity.x = move_toward(velocity.x, 0, 8.0)
		move_and_slide()
		_check_contact_collisions()
		return
		
	# Dodge incoming player bullets
	if dodge_chance > 0.0 and is_on_ground() and current_state != State.DEATH and current_state != State.HIT:
		evaluated_bullets = evaluated_bullets.filter(func(b): return is_instance_valid(b) and b.global_position.distance_to(global_position) < 200.0)
		var bullets_in_scene = get_tree().get_nodes_in_group("bullets")
		for bullet in bullets_in_scene:
			
			if not is_instance_valid(bullet) or bullet.shooter == self or bullet in evaluated_bullets:
				continue
			
			var dist_x = abs(bullet.global_position.x - global_position.x)
			var dist_y = abs(bullet.global_position.y - global_position.y)
			
			if dist_x < 150.0 and dist_y < 30.0:
				var is_moving_towards = false
				if bullet.global_position.x < global_position.x and bullet.direction > 0:
					is_moving_towards = true
				elif bullet.global_position.x > global_position.x and bullet.direction < 0:
					is_moving_towards = true
					
				if is_moving_towards:
					evaluated_bullets.append(bullet)
					if randf() * 100.0 < dodge_chance:
						jump()
						break

	# Check if player or wall is detected by los1
	if current_state != State.DEATH and current_state != State.HIT and current_state != State.ATTACK:
		if detect_player(los1):
			current_state = State.CHASE
		elif is_obstacle(los1):
			turn_around()
			
	# Gap detection using los2
	if (current_state == State.PATROL or current_state == State.CHASE or current_state == State.ATTACK) and is_on_ground():
		if not los2.is_colliding():
			jump()

	match current_state:
		State.IDLE:
			# Stop horizontal movement
			velocity.x = 0.0
			if animated_sprite_2d.animation != "idle" and animated_sprite_2d.animation != "jump":
				animated_sprite_2d.play("idle")
			
			idle_timer -= delta
			if idle_timer <= 0.0:
				# If player is close, chase them
				if Global.player and global_position.distance_to(Global.player.global_position) <= attack_trigger_range:
					current_state = State.CHASE
				else:
					# Set target based on step
					if patrol_step == 0:
						patrol_target_x = origin_x + patrol_distance
					elif patrol_step == 1:
						patrol_target_x = origin_x - patrol_distance
					else:
						patrol_target_x = origin_x
					current_state = State.PATROL

		State.PATROL:
			var to_target = patrol_target_x - global_position.x
			var dir = sign(to_target)
			
			if abs(to_target) < 10.0:
				# Target reached! Go to idle and advance step
				velocity.x = 0.0
				current_state = State.IDLE
				idle_timer = randf_range(1.0, 2.0)
				patrol_step = (patrol_step + 1) % 3
			else:
				if dir != 0:
					set_facing(dir > 0)
					velocity.x = dir * walk_speed
					if is_on_ground():
						animated_sprite_2d.play("walk")

		State.CHASE:
			if not Global.player:
				current_state = State.IDLE
				idle_timer = 1.0
				return
				
			# If we lose line of sight (los1 doesn't detect player), stop chasing!
			if not detect_player(los1):
				current_state = State.PATROL
				patrol_step = 2 # Go back to origin
				patrol_target_x = origin_x
				return
				
			var to_player = Global.player.global_position.x - global_position.x
			var dir = sign(to_player)
			
			if dir != 0:
				set_facing(dir > 0)
				velocity.x = dir * walk_speed * 1.3 # Chase slightly faster
				if is_on_ground():
					animated_sprite_2d.play("walk")
				
			# Check if player is in range, line of sight (los1) detects player, and cooldown is finished
			if attack_cooldown_timer <= 0.0 and detect_player(los1):
				var dist_x = abs(Global.player.global_position.x - global_position.x)
				if dist_x <= attack_trigger_range:
					current_state = State.ATTACK
					attack_timer = 0.8 # Safety fallback timeout (8 frames @ 10fps)
					attack_performed = false
					animated_sprite_2d.play("attack")

		State.ATTACK:
			# Keep chasing/running towards the player even while attacking
			if Global.player:
				var to_player = Global.player.global_position.x - global_position.x
				var dir = sign(to_player)
				if dir != 0:
					set_facing(dir > 0)
					velocity.x = dir * walk_speed * 1.3
					
			if animated_sprite_2d.animation != "attack":
				animated_sprite_2d.play("attack")
				
			# Decrement safety timer to prevent getting stuck
			attack_timer -= delta
			if attack_timer <= 0.0:
				end_attack()

		State.HIT:
			# Pause control movement during hit recovery
			pass

	move_and_slide()
	_check_contact_collisions()

func _check_contact_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider == Global.player:
			_deal_contact_damage(collider)

func _deal_contact_damage(player_body: Node) -> void:
	if contact_cooldown_timer <= 0.0:
		if player_body.has_method("take_damage"):
			var knockback_dir = (player_body.global_position - global_position).normalized()
			if knockback_dir == Vector2.ZERO:
				knockback_dir = Vector2.RIGHT if is_facing_right else Vector2.LEFT
			var knockback_vel = (knockback_dir + Vector2.UP * 0.5).normalized() * 300.0
			player_body.take_damage(contact_damage, knockback_vel)
			contact_cooldown_timer = contact_cooldown

func detect_player(raycast: RayCast2D) -> bool:
	if not Global.player:
		return false
	# Ensure the player is at a similar height (vertical difference < 35 pixels)
	var dist_y = abs(Global.player.global_position.y - global_position.y)
	if dist_y > 35.0:
		return false
	if raycast.is_colliding() and raycast.get_collider() == Global.player:
		return true
	return false

func is_obstacle(raycast: RayCast2D) -> bool:
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider != Global.player and collider != self and not (collider is Area2D):
			# Only treat as wall obstacle if it's close to us (within 35 pixels)
			var dist = raycast.global_position.distance_to(raycast.get_collision_point())
			if dist < 35.0:
				return true
	return false

func is_on_ground() -> bool:
	return is_on_floor()

func jump() -> void:
	velocity.y = jump_velocity
	animated_sprite_2d.play("jump")

func set_facing(right: bool) -> void:
	if is_facing_right == right:
		return
	is_facing_right = right
	var dir = 1.0 if right else -1.0
	
	animated_sprite_2d.flip_h = not right
	animated_sprite_2d.position.x = abs(animated_sprite_2d.position.x) * dir
	
	los1.position.x = abs(los1.position.x) * dir
	los1.target_position = Vector2(maximum_chase_distance * dir, 0.0)
	
	los2.position.x = abs(los2.position.x) * dir
	los2.target_position = Vector2(80.0 * dir, 60.0)

func turn_around() -> void:
	if current_state == State.PATROL:
		if patrol_step == 0:
			patrol_step = 1
			patrol_target_x = origin_x - patrol_distance
		elif patrol_step == 1:
			patrol_step = 0
			patrol_target_x = origin_x + patrol_distance
		else:
			if global_position.x > origin_x:
				patrol_step = 1
				patrol_target_x = origin_x - patrol_distance
			else:
				patrol_step = 0
				patrol_target_x = origin_x + patrol_distance
		set_facing(patrol_target_x > global_position.x)
	elif current_state == State.CHASE:
		current_state = State.PATROL
		patrol_step = 2
		patrol_target_x = origin_x
		set_facing(patrol_target_x > global_position.x)

func take_damage(amount: float, knockback_velocity: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
		
	health -= amount
	current_state = State.HIT
	animated_sprite_2d.play("hit")
	
	if knockback_velocity != Vector2.ZERO:
		velocity = knockback_velocity
		is_knocked_back = true
		var timer = get_tree().create_timer(0.25)
		timer.timeout.connect(func(): is_knocked_back = false)
		
	if health <= 0.0:
		die()

func die() -> void:
	is_dead = true
	current_state = State.DEATH
	animated_sprite_2d.play("death")
	
	# Disable collision
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

func _perform_attack() -> void:
	if attack_performed:
		return
	attack_performed = true
			
	# Spawn bullet projectile (ranged attack)
	if bullet_scene:
		var bullet = bullet_scene.instantiate()
		bullet.shooter = self
		
		# Spawn bullet slightly in front of the enemy
		var dir = 1.0 if is_facing_right else -1.0
		bullet.global_position = global_position + Vector2(15.0 * dir, -14.0)
		bullet.direction = dir
		
		if bullet.has_node("AnimatedSprite2D"):
			bullet.get_node("AnimatedSprite2D").flip_h = dir < 0
			
		get_tree().current_scene.add_child(bullet)

func end_attack() -> void:
	if current_state == State.ATTACK:
		_perform_attack()
		attack_cooldown_timer = attack_cooldown_duration
		
		if Global.player:
			var dist_x = abs(Global.player.global_position.x - global_position.x)
			if dist_x <= attack_trigger_range:
				current_state = State.IDLE
				idle_timer = attack_cooldown_duration
				if animated_sprite_2d:
					animated_sprite_2d.play("idle")
			else:
				current_state = State.CHASE
		else:
			current_state = State.IDLE
			idle_timer = 1.0

func _on_animation_finished() -> void:
	if animated_sprite_2d.animation == "hit":
		if Global.player:
			current_state = State.CHASE
		else:
			current_state = State.IDLE
			idle_timer = 1.0
	elif animated_sprite_2d.animation == "attack":
		end_attack()
	elif animated_sprite_2d.animation == "death":
		queue_free()


func _on_area_2d_area_entered(area: Area2D) -> void:
	pass # Replace with function body.
