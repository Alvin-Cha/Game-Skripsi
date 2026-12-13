extends CharacterBody3D


const SPEED = 5.0
const DASH_SPEED = 15.0
const DASH_DURATION = 0.2
const DASH_COOLDOWN = 3.0
const BULLET_SCENE = preload("res://scenes/player/bulletPlayer.tscn")

var hp: int = 3
var is_invulnerable: bool = false
var invulnerability_timer: float = 0.0
@export var heart_textures: Array[TextureRect] = []

var is_parrying: bool = false
var parry_timer: float = 0.0
var parry_cooldown_timer: float = 0.0
var has_parried_successfully: bool = false

var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var last_move_direction: Vector3 = Vector3.FORWARD

@onready var character_model = $CharacterModel
@onready var anim_player: AnimationPlayer = $"CharacterModel/AnimationPlayer"

func update_hearts() -> void:
	for i in range(heart_textures.size()):
		heart_textures[i].visible = i < hp

func _physics_process(delta: float) -> void:
	# Handle invulnerability timer
	if is_invulnerable:
		invulnerability_timer -= delta
		if invulnerability_timer <= 0.0:
			is_invulnerable = false

	# Handle parry cooldown timer
	if parry_cooldown_timer > 0.0:
		parry_cooldown_timer -= delta

	# Handle parry timer
	if is_parrying:
		parry_timer -= delta
		if parry_timer <= 0.0:
			is_parrying = false
			if not has_parried_successfully:
				parry_cooldown_timer = 5.0

	# Handle dash cooldown timer
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta

	# Handle dash timer
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if hp <= 0:
		is_dashing = false
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		move_and_slide()
		return

	# Handle jump.
	#if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		#velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1
	input_dir = input_dir.normalized()

	if input_dir != Vector2.ZERO:
		anim_player.play("mixamo_com")
	else:
		anim_player.play("Take 001")
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
	var direction := get_move_direction()
	if direction != Vector3.ZERO:
		last_move_direction = direction

	if is_dashing:
		velocity.x = dash_direction.x * DASH_SPEED
		velocity.z = dash_direction.z * DASH_SPEED
	elif direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func take_damage(amount: int) -> void:
	if is_invulnerable or hp <= 0:
		return
		
	hp -= amount
	if hp < 0:
		hp = 0

	update_hearts()
		
	print("Player took damage! HP left: ", hp)
	
	if hp <= 0:
		print("Player died!")
		# Game over logic or scene reload can be added here
		
	is_invulnerable = true
	invulnerability_timer = 3.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if hp > 0:
			shoot()
	elif event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo:
		if hp > 0 and not is_parrying and parry_cooldown_timer <= 0.0:
			start_parry()
	elif event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
		if hp > 0 and not is_dashing and dash_cooldown_timer <= 0.0:
			start_dash()

func get_move_direction() -> Vector3:
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1
	input_dir = input_dir.normalized()
	return (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

func start_dash() -> void:
	var move_dir := get_move_direction()
	dash_direction = move_dir if move_dir != Vector3.ZERO else last_move_direction
	is_dashing = true
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN

func start_parry() -> void:
	is_parrying = true
	parry_timer = 1.0
	has_parried_successfully = false
	
	if character_model:
		var tween = create_tween()
		tween.tween_property(character_model, "rotation:y", character_model.rotation.y + TAU, 1.0)

func successful_parry() -> void:
	if not has_parried_successfully:
		has_parried_successfully = true
		parry_cooldown_timer = 0.0
		print("Parry successful! Cooldown reset.")

func shoot() -> void:
	var camera = $Camera3D
	if not camera:
		return
	
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_direction = camera.project_ray_normal(mouse_pos)
	
	var plane = Plane(Vector3.UP, Vector3(0, 1.0, 0))
	var target_pos = plane.intersects_ray(ray_origin, ray_direction)
	
	if target_pos != null:
		var bullet = BULLET_SCENE.instantiate()
		bullet.is_player_bullet = true
		get_parent().add_child(bullet)
		
		bullet.position = global_position + Vector3(0, 1.0, 0)
		
		var dir = (target_pos - bullet.position)
		dir.y = 0
		if dir.length_squared() > 0.001:
			bullet.direction = dir.normalized()
