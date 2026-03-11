extends CharacterBody2D

# ───────────────────────
# Constants
# ───────────────────────
const SPEED := 300.0
const JUMP_VELOCITY := -500.0

# ───────────────────────
# Enums
# ───────────────────────
enum PlayerState {
	IDLE,
	RUN,
	JUMP,
	ATTACK,
	HURT
}

# ───────────────────────
# Exports
# ───────────────────────
@export var damage: int = 2

# ───────────────────────
# State
# ───────────────────────
var state: PlayerState = PlayerState.IDLE
var health: int = 10

# ───────────────────────
# Node references
# ───────────────────────
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_shape: CollisionShape2D = $NormalAttackArea/NormalAttackShape

# ───────────────────────
# Physics loop
# ───────────────────────
func _physics_process(delta: float) -> void:
	apply_gravity(delta)
	process_input()
	update_state()
	update_animation()
	move_and_slide()

# ───────────────────────
# Input
# ───────────────────────
func process_input() -> void:
	if state == PlayerState.HURT:
		return

	handle_jump_input()
	handle_attack_input()
	handle_movement_input()

func handle_jump_input() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		state = PlayerState.JUMP

func handle_attack_input() -> void:
	if Input.is_action_just_pressed("normal_attack"):
		enter_attack_state()

func handle_movement_input() -> void:
	var direction := Input.get_axis("move_left", "move_right")

	if direction == 0:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		if is_on_floor():
			state = PlayerState.IDLE
		return

	velocity.x = direction * SPEED
	update_facing(direction)

	if is_on_floor():
		state = PlayerState.RUN

# ───────────────────────
# State transitions
# ───────────────────────
func update_state() -> void:
	if state == PlayerState.JUMP and is_on_floor():
		state = PlayerState.IDLE

# ───────────────────────
# Physics helpers
# ───────────────────────
func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

# ───────────────────────
# Combat
# ───────────────────────
func enter_attack_state() -> void:
	if state == PlayerState.ATTACK:
		return

	state = PlayerState.ATTACK
	attack_shape.disabled = false
	sprite.play("normal_attack")

func exit_attack_state() -> void:
	attack_shape.disabled = true
	state = PlayerState.IDLE

# ───────────────────────
# Visuals
# ───────────────────────
func update_facing(direction: float) -> void:
	sprite.flip_h = direction < 0

	if sign(attack_shape.position.x) != sign(direction):
		attack_shape.position.x *= -1

func update_animation() -> void:
	match state:
		PlayerState.ATTACK:
			sprite.play("normal_attack")
		PlayerState.HURT:
			sprite.play("hurt")
		PlayerState.JUMP:
			sprite.play("jump")
		PlayerState.RUN:
			sprite.play("run")
		PlayerState.IDLE:
			sprite.play("idle")

# ───────────────────────
# Signals
# ───────────────────────
func _on_animated_sprite_2d_animation_finished() -> void:
	match sprite.animation:
		"normal_attack":
			exit_attack_state()
		"hurt":
			state = PlayerState.IDLE

func _on_attack_area_body_entered(body: Node) -> void:
	if body.is_in_group("enemy"):
		body.take_damage(damage)

# ───────────────────────
# Damage handling
# ───────────────────────
func take_damage(amount: int) -> void:
	health -= amount
	state = PlayerState.HURT
	sprite.play("hurt")
