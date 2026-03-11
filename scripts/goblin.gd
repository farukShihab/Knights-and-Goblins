extends CharacterBody2D

const SPEED := 50.0

@export var health := 10

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_attack_shape: CollisionShape2D = $GoblinBodyAttackArea/GoblinBodyAttackShape
@onready var vision_shape: CollisionShape2D = $GoblinVisionArea/GoblinVisionShape
@onready var attack_shape: CollisionShape2D = $AttackArea/AttackShape
@onready var attack_timer: Timer = $AttackTimer


@onready var vision_rect := vision_shape.shape as RectangleShape2D

enum State { IDLE, CHASE, HURT, DEAD, ATTACK }
var state: State = State.IDLE

var player: CharacterBody2D = null
var base_height := 0.0
var base_y := 0.0
var direction := 0
var damage := 2

func _ready():
	base_height = vision_rect.size.y
	base_y = vision_shape.position.y

func _physics_process(delta):
	if state == State.DEAD:
		return
	
	apply_gravity(delta)
	update_movement()
	move_and_slide()
	update_animation()

func apply_gravity(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta

func update_movement():
	match state:
		State.CHASE:
			if player:
				direction = sign(player.global_position.x - global_position.x)
				velocity.x = direction * SPEED
			else:
				set_state(State.IDLE)
		_:
			velocity.x = 0
	
	sprite.flip_h = direction < 0
	if direction<0 and attack_shape.position.x>0:
		attack_shape.position.x *= -1
	if direction>0 and attack_shape.position.x<0:
		attack_shape.position.x *= -1

func set_state(new_state: State):
	if state == new_state:
		return
	
	state = new_state
	
	match state:
		State.IDLE:
			set_vision_active(false)
		State.CHASE:
			set_vision_active(true)
		State.HURT:
			velocity.x = 0
		State.DEAD:
			die()
		

func set_vision_active(active: bool):
	if active:
		vision_rect.size.y = base_height * 4
	else:
		vision_rect.size.y = base_height
	
	#vision_shape.position.y = base_y - (vision_rect.size.y - base_height) / 2

func take_damage(amount: int):
	if state == State.DEAD:
		return
	
	health -= amount
	if health <= 0:
		health = 0
		set_state(State.DEAD)
	else:
		set_state(State.HURT)

func update_animation():
	match state:
		State.IDLE:
			sprite.play("idle")
		State.CHASE:
			sprite.play("run")
		State.HURT:
			sprite.play("hurt")
		State.DEAD:
			sprite.play("die")
		State.ATTACK:
			sprite.play("attack")

func _on_animated_sprite_2d_animation_finished():
	if state == State.HURT:
		set_state(State.CHASE if player else State.IDLE)


func _on_goblin_vision_area_body_entered(body):
	if body.name == "Player" and state != State.DEAD:
		player = body
		set_state(State.CHASE)

func _on_goblin_vision_area_body_exited(body):
	if body == player and not state==State.DEAD:
		player = null
		if state != State.HURT:
			set_state(State.IDLE)

func die():
	attack_shape.disabled = true
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 2.0)
	tween.tween_callback(queue_free)
	attack_shape.disabled=true
	vision_shape.disabled=true
	set_state(State.DEAD)
	update_animation()

func _on_attack_area_area_entered(area: Area2D) -> void:
	print(area.name)
	if area.name == "PlayerBodyArea":
		set_state(State.ATTACK)
		attack_timer.start()

func _on_attack_timer_timeout() -> void:
	player.take_damage(damage)


func _on_attack_area_area_exited(area: Area2D) -> void:
	if area.name == "PlayerBodyArea":
		set_state(State.CHASE)
		attack_timer.stop()
