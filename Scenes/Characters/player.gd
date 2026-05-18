extends CharacterBody2D

# Movement settings
@export var move_speed: float = 200.0
@export var acceleration: float = 1500.0
@export var friction: float = 1200.0

# Animation settings
@export var idle_animation_prefix: String = "idle"
@export var walk_animation_prefix: String = "run"

# Interaction settings
@export var interaction_distance: float = 32.0

# Current state
var input_direction: Vector2 = Vector2.ZERO
var facing_direction: String = "down"  # down, up, left, right
var current_animation: String = ""
var nearby_interactable: Node = null

# Visual components
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var player_name: Label = $PlayerName
@onready var raycast: RayCast2D = $RayCast2D

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready():
	# Only enable camera for local player
	if is_multiplayer_authority():
		camera.enabled = true
		camera.make_current()
	else:
		camera.enabled = false
	
	# Set username display
	if Network.player_name:
		player_name.text = Network.player_name
	
	# Start with idle animation facing down
	_update_animation()

func _physics_process(delta: float):
	if is_multiplayer_authority():
		_handle_input()
		_apply_movement(delta)
		_update_facing_direction()
		_update_animation()
		_update_raycast()
		move_and_slide()
	else:
		# For remote players, just apply movement
		move_and_slide()

func _handle_input():
	# Get 4-directional input (no diagonals)
	var raw_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	# Lock to 4 directions only
	if abs(raw_input.x) > abs(raw_input.y):
		input_direction = Vector2(sign(raw_input.x), 0)
	elif raw_input.y != 0:
		input_direction = Vector2(0, sign(raw_input.y))
	else:
		input_direction = Vector2.ZERO
	
	# Handle interaction input
	#if Input.is_action_just_pressed("interact"):
		#_try_interact()

func _apply_movement(delta: float):
	if input_direction.length() > 0:
		# Accelerate towards target velocity
		var target_velocity = input_direction * move_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		# Apply friction when not moving
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

func _update_facing_direction():
	# Only update facing direction when actively moving
	if input_direction.length() > 0:
		if input_direction.x > 0:
			facing_direction = "right"
		elif input_direction.x < 0:
			facing_direction = "left"
		elif input_direction.y > 0:
			facing_direction = "down"
		elif input_direction.y < 0:
			facing_direction = "up"
		
		# Sync facing direction to other clients
		#rpc("_sync_facing_direction", facing_direction)

func _update_animation():
	if not animated_sprite:
		return
	
	var new_animation = ""
	
	# Determine animation based on movement
	if velocity.length() > 10:
		new_animation = walk_animation_prefix + "_" + facing_direction
	else:
		new_animation = idle_animation_prefix + "_" + facing_direction
	
	# Update animation if changed
	if current_animation != new_animation:
		if animated_sprite.sprite_frames.has_animation(new_animation):
			current_animation = new_animation
			animated_sprite.play(new_animation)
			#rpc("_sync_animation", new_animation)

func _update_raycast():
	if not raycast:
		return
	
	# Point raycast in facing direction
	var raycast_direction = Vector2.ZERO
	match facing_direction:
		"right":
			raycast_direction = Vector2.RIGHT
		"left":
			raycast_direction = Vector2.LEFT
		"down":
			raycast_direction = Vector2.DOWN
		"up":
			raycast_direction = Vector2.UP
	
	raycast.target_position = raycast_direction * interaction_distance

func _try_interact():
	var interactable = _get_nearest_interactable()
	
	if interactable:
		# Check if object has an interact method
		if interactable.has_method("interact"):
			interactable.interact(self)
			#rpc("_sync_interaction", interactable.get_path())
		print("Interacting with: %s" % interactable.name)

func _get_nearest_interactable() -> Node:
	# First check raycast
	if raycast and raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider and (collider.is_in_group("interactable") or collider.has_method("interact")):
			return collider
	
	# Fall back to nearby interactable from area
	return nearby_interactable

# Interaction area callbacks
func _on_interactable_entered(body: Node2D):
	if body.is_in_group("interactable") or body.has_method("interact"):
		nearby_interactable = body

func _on_interactable_exited(body: Node2D):
	if body == nearby_interactable:
		nearby_interactable = null

func _on_interactable_area_entered(area: Area2D):
	if area.is_in_group("interactable") or area.has_method("interact"):
		nearby_interactable = area

func _on_interactable_area_exited(area: Area2D):
	if area == nearby_interactable:
		nearby_interactable = null

# Network sync functions
@rpc("any_peer", "call_local", "reliable")
func _sync_animation(animation_name: String):
	if not is_multiplayer_authority() and animated_sprite:
		if animated_sprite.sprite_frames.has_animation(animation_name):
			current_animation = animation_name
			animated_sprite.play(animation_name)

@rpc("any_peer", "call_local", "reliable")
func _sync_facing_direction(direction: String):
	if not is_multiplayer_authority():
		facing_direction = direction

@rpc("any_peer", "call_local", "reliable")
func _sync_interaction(interactable_path: NodePath):
	if not is_multiplayer_authority():
		var interactable = get_node_or_null(interactable_path)
		if interactable and interactable.has_method("interact"):
			interactable.interact(self)

# Utility functions
func get_facing_direction() -> String:
	return facing_direction

func get_facing_vector() -> Vector2:
	match facing_direction:
		"right":
			return Vector2.RIGHT
		"left":
			return Vector2.LEFT
		"down":
			return Vector2.DOWN
		"up":
			return Vector2.UP
	return Vector2.DOWN

func stop_movement():
	velocity = Vector2.ZERO
	input_direction = Vector2.ZERO

@rpc("any_peer", "call_local", "reliable")
func _sync_player_name(new_username: String):
	if player_name:
		player_name.text = new_username
