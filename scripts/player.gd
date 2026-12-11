extends CharacterBody2D

signal player_died

@export var virtual_guy_frames: SpriteFrames
@export var pink_man_frames: SpriteFrames
@export var mask_dude_frames: SpriteFrames
@export var ninja_frog_frames: SpriteFrames

const SPEED = 300.0
const ACCELERATION = 3750.0
const JUMP_VELOCITY = -850.0

var jumps_left = 0
var launch_timer: float = 0.0
var manipulated_velocity: Vector2
var is_killed = false
var was_on_floor = true
var reached_checkpoint = false
var is_launched = false

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_apply_equipped_skin()
	
	if SignalBus.has_signal("skin_changed") and not SignalBus.skin_changed.is_connected(_apply_equipped_skin):
		SignalBus.skin_changed.connect(_apply_equipped_skin)

func _apply_equipped_skin() -> void:
	var skin_map: Dictionary = {
		"virtual_guy": virtual_guy_frames,
		"pink_man": pink_man_frames,
		"mask_dude": mask_dude_frames,
		"ninja_frog": ninja_frog_frames
	}
	
	var target_frames: SpriteFrames = skin_map.get(SignalBus.equipped_skin, virtual_guy_frames)
	if not target_frames:
		push_warning("Missing SpriteFrames for skin: " + str(SignalBus.equipped_skin))
		return
	
	var current_anim: StringName = animated_sprite.animation
	animated_sprite.sprite_frames = target_frames
	
	if target_frames.has_animation(current_anim):
		animated_sprite.play(current_anim)
	elif target_frames.has_animation("idle"):
		animated_sprite.play("idle")

func _physics_process(delta: float) -> void:
	# Handle dead state
	if is_killed:
		velocity.x = 0
		velocity.y = 0
		$RunDustParticles.emitting = false
		move_and_slide()
		return
	
	# Handle checkpoint state
	if reached_checkpoint:
		velocity.x = 0
		$RunDustParticles.emitting = false
		move_and_slide()
		return
	
	# Handle launch by boost arrows
	if is_launched:
		launch_timer -= delta
		if launch_timer <= 0:
			is_launched = false
		move_and_slide()
		return
	
	# On floor animation
	if velocity.x != 0 and is_on_floor(): 
		animated_sprite.play("run")
	else: 
		animated_sprite.play("idle")
	
	# Apply gravity and airborne animations
	if not is_on_floor():
		velocity += get_gravity() * delta
		# Disable gravity inside fan airflow
		if manipulated_velocity.y:
			velocity.y = 0
		
		if velocity.y > 0:
			animated_sprite.play("fall")
		elif jumps_left == 1:
			animated_sprite.play("jump")
		elif jumps_left == 0:
			animated_sprite.play("double_jump")
	else:
		jumps_left = 2
	
	# Handle landing dust particles
	if is_on_floor() and not was_on_floor:
		$LandingDustParticlesL.restart()
		$LandingDustParticlesR.restart()
	was_on_floor = is_on_floor()
	
	# Handle jump and double jump
	if Input.is_action_just_pressed("jump"):
		if jumps_left == 2:
			jumps_left -= 1
			velocity.y = JUMP_VELOCITY
			$JumpDustParticles.restart()
			$JumpSound.play()
		elif jumps_left == 1:
			jumps_left -= 1
			velocity.y = JUMP_VELOCITY * 0.75
			$JumpDustParticles.restart()
			$JumpSound.play()
	
	# Handle horizontal movement and deceleration
	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = move_toward(velocity.x, direction * SPEED, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
	
	# Handle running dust particles
	$RunDustParticles.emitting = is_on_floor() and velocity.x != 0
	
	# Flip sprite and particles based on facing direction
	if direction == 1:
		animated_sprite.flip_h = false
		$RunDustParticles.position.x = -8
		$RunDustParticles.scale.x = 1
		$JumpDustParticles.scale.x = 1
	elif direction == -1: 
		animated_sprite.flip_h = true
		$RunDustParticles.position.x = 8
		$RunDustParticles.scale.x = -1
		$JumpDustParticles.scale.x = -1
	
	# Apply external fan velocity
	velocity += manipulated_velocity
	
	move_and_slide()

func die() -> void:
	if is_killed: return
	is_killed = true
	
	SignalBus.camera_shake_requested.emit(0.5)
	
	animated_sprite.play("hit")
	$DeathSound.play()
	
	$CollisionShape2D.set_deferred("disabled", true)
	
	await animated_sprite.animation_finished
	if $DeathSound.playing:
		await $DeathSound.finished
	
	player_died.emit()
	
	queue_free()

func _on_animated_sprite_2d_animation_finished() -> void:
	pass

func player_launch():
	velocity.y = -850.0
	$JumpDustParticles.restart()

func checkpoint_reached():
	reached_checkpoint = true
	animated_sprite.play("disappearing")
	await animated_sprite.animation_finished
	
	queue_free()

func trampoline_launch():
	velocity.y = -850.0 * 1.75
	$JumpDustParticles.restart()
	$JumpSound.play()

func launch(impulse: Vector2, duration: float) -> void:
	velocity = impulse
	is_launched = true
	launch_timer = duration
	$JumpSound.play()
