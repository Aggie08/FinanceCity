extends Control

enum JoystickMode {
	STATIC,    # Always visible at a fixed position
	DYNAMIC    # Appears where the user touches
}

@export_category("Mobile Joystick")
@export var joystick_mode: JoystickMode = JoystickMode.STATIC
@export var max_distance: float = 100.0
@export var deadzone: float = 0.1
@export var mobile_only: bool = true
@export var use_input_actions: bool = false
@export var action_left: String = "ui_left"
@export var action_right: String = "ui_right"
@export var action_up: String = "ui_up"
@export var action_down: String = "ui_down"

@onready var base: Control = $Base
@onready var knob: Control = $Base/Knob

var is_pressed: bool = false
var touch_index: int = -1
var base_default_position: Vector2
var output: Vector2 = Vector2.ZERO
var previous_actions: Dictionary = {}


func _ready() -> void:
	base_default_position = base.position
	
	# Hide joystick on non-mobile devices if mobile_only is enabled
	if mobile_only and not _is_mobile_device():
		visible = false
		set_process_input(false)
		return
	
	if joystick_mode == JoystickMode.DYNAMIC:
		base.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag and is_pressed and event.index == touch_index:
		_handle_drag(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		# Only start if not already pressed
		if not is_pressed and _is_touch_in_area(event.position):
			is_pressed = true
			touch_index = event.index
			
			if joystick_mode == JoystickMode.DYNAMIC:
				base.position = event.position - base.size / 2
				base.visible = true
			
			_update_knob(event.position)
	else:
		# Release only if this is our touch
		if event.index == touch_index:
			_reset_joystick()


func _handle_drag(event: InputEventScreenDrag) -> void:
	_update_knob(event.position)


func _update_knob(touch_position: Vector2) -> void:
	var base_center: Vector2 = base.global_position + base.size / 2
	var direction: Vector2 = touch_position - base_center
	var distance: float = direction.length()
	
	if distance > max_distance:
		direction = direction.normalized() * max_distance
	
	knob.position = (base.size / 2) + direction - (knob.size / 2)
	
	# Calculate output vector (-1 to 1 range)
	output = direction / max_distance
	
	# Apply deadzone
	if output.length() < deadzone:
		output = Vector2.ZERO
	
	# Update input actions if enabled
	if use_input_actions:
		_update_input_actions()


func _reset_joystick() -> void:
	is_pressed = false
	touch_index = -1
	knob.position = (base.size / 2) - (knob.size / 2)
	output = Vector2.ZERO
	
	# Release all input actions
	if use_input_actions:
		_release_all_actions()
	
	if joystick_mode == JoystickMode.DYNAMIC:
		base.visible = false
	elif joystick_mode == JoystickMode.STATIC:
		base.position = base_default_position


func _is_touch_in_area(touch_position: Vector2) -> bool:
	if joystick_mode == JoystickMode.STATIC:
		var base_rect: Rect2 = Rect2(base.global_position, base.size)
		return base_rect.has_point(touch_position)
	else:
		# In dynamic mode, only accept touches in the left half of the screen
		# This leaves the right side free for action buttons
		return touch_position.x < get_viewport_rect().size.x / 2


func get_output() -> Vector2:
	return output


func _is_mobile_device() -> bool:
	var os_name: String = OS.get_name()
	return os_name == "Android" or os_name == "iOS"


func _update_input_actions() -> void:
	var current_actions: Dictionary = {
		action_left: output.x < -deadzone,
		action_right: output.x > deadzone,
		action_up: output.y < -deadzone,
		action_down: output.y > deadzone
	}
	
	for action in current_actions:
		var is_active: bool = current_actions[action]
		var was_active: bool = previous_actions.get(action, false)
		
		if is_active and not was_active:
			Input.action_press(action)
		elif not is_active and was_active:
			Input.action_release(action)
	
	previous_actions = current_actions


func _release_all_actions() -> void:
	for action in [action_left, action_right, action_up, action_down]:
		if previous_actions.get(action, false):
			Input.action_release(action)
	previous_actions.clear()
