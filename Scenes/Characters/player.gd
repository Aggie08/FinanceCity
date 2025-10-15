extends CharacterBody2D

var direction: Vector2

@onready var animation: AnimatedSprite2D = $AnimatedSprite2D

@export var movement_speed: float = 600.0

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	direction.x = Input.get_axis("move_left", "move_right")
	direction.y = Input.get_axis("move_up", "move_down")
	
	if direction.x > 0:
		animation.flip_h = false
	else:
		animation.flip_h = true
	
	if direction:
		velocity = direction * movement_speed * delta
		if animation.animation != "Run":
			animation.animation = "Run"
	else:
		velocity = velocity.move_toward(Vector2.ZERO, movement_speed)
		if animation.animation!= "Idle":
			animation.animation = "Idle"
	
	move_and_slide()
