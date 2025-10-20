extends CharacterBody2D

# --- ตัวแปรที่ปรับค่าได้ใน Editor ---
@export var max_speed: float = 200.0
@export var acceleration_rate: float = 0.1
@export var friction_rate: float = 0.15
@export var air_acceleration_rate: float = 0.03

@export var jump_velocity: float = -450.0
@export var backdash_speed: float = 500.0

# --- ตัวแปรภายใน ---
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
@onready var animated_sprite = $AnimatedSprite2D
var current_animation = "" # ตัวแปรติดตาม animation ปัจจุบัน
var was_on_floor = true
var just_landed = false
var is_landing = false
var jump_buffer_time = 0.1
var jump_buffer_timer = 0.0


func _ready():
	animated_sprite.animation_finished.connect(_on_animation_finished)


func _on_animation_finished():
	if current_animation == "land":
		is_landing = false
		if abs(velocity.x) > 10.0:
			set_animation("walk")
		else:
			set_animation("idle")


func _physics_process(delta):
	# --- 1. เพิ่มแรงโน้มถ่วง ---
	if not is_on_floor():
		velocity.y += gravity * delta
	
	# จัดการ jump buffer timer
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta

	# --- 2. จัดการการพุ่งถอยหลัง (Backdash) ---
	if Input.is_action_just_pressed("dash"):
		if not animated_sprite.flip_h:
			velocity.x = - backdash_speed
		else:
			velocity.x = backdash_speed

	# --- 3. จัดการการเดินซ้าย-ขวา ---
	var input_dir = Input.get_axis("ui_left", "ui_right")
	
	var current_accel = acceleration_rate
	if not is_on_floor():
		current_accel = air_acceleration_rate

	if input_dir != 0:
		velocity.x = lerp(velocity.x, input_dir * max_speed, current_accel)
	else:
		velocity.x = lerp(velocity.x, 0.0, friction_rate)
		
	# --- 4. อัปเดตอนิเมชัน ---
	update_animation()

	# --- 5. สั่งให้ตัวละครเคลื่อนที่ ---
	move_and_slide()
	
	# --- 6. ตรวจสอบการลงพื้น ---
	if not was_on_floor and is_on_floor():
		just_landed = true
	was_on_floor = is_on_floor()
	
	# --- 7. จัดการ Jump Buffering ---
	if Input.is_action_just_pressed("ui_accept"):
		jump_buffer_timer = jump_buffer_time
	if jump_buffer_timer > 0 and is_on_floor():
		velocity.y = jump_velocity
		jump_buffer_timer = 0


# ===================================================================
# ===== ส่วนที่อัปเดตอยู่ตรงนี้! =====
# ===================================================================

# ฟังก์ชันใหม่: ใช้สำหรับเล่นอนิเมชันโดยเช็คก่อนว่าซ้ำหรือไม่
func set_animation(new_anim):
	if current_animation != new_anim:
		current_animation = new_anim
		animated_sprite.play(current_animation)


func update_animation():
	# กลับด้าน Sprite ตามทิศทางการเคลื่อนที่
	if velocity.x > 0:
		animated_sprite.flip_h = false
	elif velocity.x < 0:
		animated_sprite.flip_h = true

	# ตัวแปรชั่วคราวสำหรับเก็บชื่ออนิเมชันที่ควรจะเล่น
	var new_animation_to_play = "idle"

	# ตรวจสอบเงื่อนไขเพื่อหาอนิเมชันที่ถูกต้อง
	if just_landed:
		if abs(velocity.x) > 10.0:
			new_animation_to_play = "walk"
		else:
			new_animation_to_play = "land"
		just_landed = false
		is_landing = true
	elif is_landing:
		new_animation_to_play = "land"
	elif is_on_floor():
		# ถ้าอยู่บนพื้น: เล่นท่าเดิน หรือ ยืนนิ่ง
		if abs(velocity.x) > 10.0:
			new_animation_to_play = "walk"
		else:
			new_animation_to_play = "idle"
	else:
		# ถ้าอยู่กลางอากาศ: เล่นท่ากระโดด หรือ ร่วง
		if velocity.y < 0:
			new_animation_to_play = "jump_rise"
		elif velocity.y >= 0: # ใช้ >= 0 เพื่อความแน่นอน
			new_animation_to_play = "fall"
			
	# สั่งเล่นอนิเมชันผ่านฟังก์ชันใหม่ของเรา
	set_animation(new_animation_to_play)

# ===================================================================
