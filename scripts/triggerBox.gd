extends Area3D

@export var enemy_scene: PackedScene
@export var spawn_point: Marker3D
@export var enemies_per_wave: int = 3
@export var total_waves: int = 2
@export var spawn_radius: float = 3.0

var _is_active: bool = false
var _waves_spawned: int = 0
var _alive_enemies: int = 0

func _ready() -> void:
	if not body_entered.is_connected(_on_body_enter):
		body_entered.connect(_on_body_enter)
	print("[Spawner] Ready on ", name, " | Signal connected: ", body_entered.is_connected(_on_body_enter))

func _on_body_enter(body: Node3D) -> void:
	print("[Spawner] Body entered trigger: ", body.name, " | Groups: ", body.get_groups())
	
	if _is_active:
		return
	
	if body.is_in_group("player"):
		print("[Spawner] Player confirmed! Starting wave 1...")
		_is_active = true
		_spawn_wave()

func _spawn_wave() -> void:
	if enemy_scene == null:
		push_warning("[Spawner] ERROR: enemy_scene is empty in the Inspector!")
		return
	
	_waves_spawned += 1
	var center: Vector3 = spawn_point.global_position if spawn_point != null else global_position
	print("[Spawner] Spawning wave ", _waves_spawned, " of ", total_waves, " at ", center)
	
	for i in range(enemies_per_wave):
		var enemy = enemy_scene.instantiate()
		get_tree().current_scene.add_child(enemy)
		
		var offset := Vector3(
			randf_range(-spawn_radius, spawn_radius),
			0.0,
			randf_range(-spawn_radius, spawn_radius)
		)
		enemy.global_position = center + offset
		
		_alive_enemies += 1
		enemy.tree_exited.connect(_on_enemy_died)
		print("[Spawner] Spawned enemy ", i + 1, " at ", enemy.global_position)

func _on_enemy_died() -> void:
	_alive_enemies -= 1
	print("[Spawner] Enemy died. Remaining alive: ", _alive_enemies)
	
	if _alive_enemies <= 0 and _waves_spawned < total_waves:
		print("[Spawner] Wave cleared! Spawning next wave...")
		_spawn_wave()
