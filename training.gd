# ==============================================================================
# COUNTER MINE — ПОЛНЫЙ СКРИПТ ПОЛИГОНА (res://training.gd) — ЧАСТЬ 1 ИЗ 2
# ==============================================================================
extends Node3D

const PROFILE_PATH: String = "user://profile.cfg"
const LOBBY_SCENE_PATH: String = "res://lobby.tscn"

var cfg: ConfigFile = ConfigFile.new()

# --- ДАННЫЕ ИЗ ЛОББИ (user://profile.cfg) ---
var player_id: int = 1
var player_name: String = "Player"
var player_side: String = "T"
var side_chosen: bool = false
var current_weapon: String = "AK-47"
var current_skin: String = "Default"

# Настройки из вкладки НАСТРОЙКИ лобби
var fps_limit: int = 60
var quality_level: int = 1
var shadows_enabled: bool = true
var brightness_val: float = 1.0
var show_fps_ping: bool = true
var auto_pickup: bool = true
var auto_reload: bool = true
var base_fov: float = 75.0
var sensitivity: float = 2.2
var gyro_enabled: bool = false
var gyro_sens: float = 1.5
var camera_smoothing: float = 0.15
var right_hand: bool = true
var vm_offset_x: float = 0.0
var vm_offset_y: float = 0.0
var vm_offset_z: float = 0.0
var ch_size: float = 12.0
var ch_thickness: float = 2.0
var ch_gap: float = 4.0
var ch_dot: bool = true
var ch_color_idx: int = 0

var hud_layout: Dictionary = {
	"joystick": {"pos": Vector2(180, 520), "scale": 1.0, "alpha": 0.8},
	"fire_right": {"pos": Vector2(1020, 480), "scale": 1.1, "alpha": 0.85},
	"fire_left": {"pos": Vector2(180, 260), "scale": 0.9, "alpha": 0.75},
	"jump": {"pos": Vector2(1140, 340), "scale": 1.0, "alpha": 0.8},
	"crouch": {"pos": Vector2(1140, 560), "scale": 0.95, "alpha": 0.8},
	"reload": {"pos": Vector2(960, 580), "scale": 0.95, "alpha": 0.8},
	"scope": {"pos": Vector2(1130, 200), "scale": 0.95, "alpha": 0.8}
}

const CH_COLORS: Array[Color] = [
	Color(0.1, 1.0, 0.2),
	Color(0.0, 0.95, 1.0),
	Color(1.0, 0.9, 0.1),
	Color(1.0, 0.2, 0.2),
	Color(1.0, 1.0, 1.0)
]

const SKIN_COLORS: Dictionary = {
	"Default": Color(0.24, 0.25, 0.27),
	"Asiimov": Color(0.96, 0.45, 0.08),
	"Redline": Color(0.14, 0.14, 0.16),
	"Gold Arabesque": Color(0.88, 0.72, 0.22),
	"Printstream": Color(0.93, 0.94, 0.96),
	"Hyper Beast": Color(0.55, 0.18, 0.85),
	"Blue Phosphor": Color(0.12, 0.42, 0.95),
	"Dragon Lore": Color(0.82, 0.65, 0.18),
	"Fade": Color(0.92, 0.32, 0.62),
	"Blaze": Color(0.95, 0.35, 0.10),
	"Code Red": Color(0.85, 0.12, 0.15)
}

# --- ПАРАМЕТРЫ ПОЛИГОНА И ОРУЖИЯ ---
var infinite_ammo: bool = true
var headshot_only: bool = false
var bots_moving: bool = false
var bots_strafing: bool = false
var bots_armor: bool = true
var bot_count: int = 6
var bot_speed: float = 3.2
var is_crouching: bool = false

var weapons_db: Dictionary = {
	"AK-47": {"dmg_body": 36, "dmg_head": 143, "mag": 30, "reserve": 90, "rpm": 600.0, "auto": true, "recoil": 1.4},
	"M4A1-S": {"dmg_body": 38, "dmg_head": 135, "mag": 20, "reserve": 80, "rpm": 600.0, "auto": true, "recoil": 1.0},
	"AWP": {"dmg_body": 115, "dmg_head": 450, "mag": 5, "reserve": 30, "rpm": 45.0, "auto": false, "recoil": 3.8},
	"Desert Eagle": {"dmg_body": 53, "dmg_head": 230, "mag": 7, "reserve": 35, "rpm": 267.0, "auto": false, "recoil": 2.4}
}

var ammo_in_mag: int = 30
var fire_cooldown: float = 0.0
var is_reloading: bool = false
var is_scoped: bool = false
var kills_count: int = 0
var headshots_count: int = 0

# --- УЗЛЫ ИГРОКА И МИРА ---
var sun_light: DirectionalLight3D
var player_body: CharacterBody3D
var player_col: CollisionShape3D
var head_pivot: Node3D
var camera: Camera3D
var gun_pivot: Node3D
var muzzle_flash: OmniLight3D

var target_yaw: float = 0.0
var target_pitch: float = 0.0

var bots_container: Node3D
var active_bots: Array[Dictionary] = []
var wall_buttons: Dictionary = {}

# --- HUD ЭЛЕМЕНТЫ ---
var ui_layer: CanvasLayer
var side_select_overlay: ColorRect
var pause_overlay: ColorRect
var hud_root: Control
var fps_label: Label
var stats_top_label: Label
var weapon_silhouette: Control
var hp_label: Label
var armor_label: Label
var team_badge_label: Label
var ammo_main_label: Label
var ammo_res_label: Label
var hitmarker: Label
var hitmarker_timer: float = 0.0
var scope_overlay: Control
var radar_control: Control
var radar_bot_dots: Array[ColorRect] = []
var scope_btn_ref: Button
var crosshair_ctrl: Control

# --- СЕНСОРНОЕ УПРАВЛЕНИЕ ---
var move_touch_idx: int = -1
var move_origin: Vector2 = Vector2.ZERO
var move_vec: Vector2 = Vector2.ZERO
var look_touch_idx: int = -1
var is_firing_held: bool = false
var joy_bg: Control
var joy_knob: Control

var vel_y: float = 0.0
var gun_base_pos: Vector3 = Vector3(0.24, -0.22, -0.45)

func _ready() -> void:
	_setup_responsive_viewport()
	_load_profile()
	_apply_graphics()
	_build_environment()
	_build_arena_geometry()
	_build_wall_stands()
	_build_player()
	_build_counterflame_hud()
	_build_side_select_ui()
	_build_pause_ui()
	_equip_weapon(current_weapon)
	_spawn_all_bots()

func _setup_responsive_viewport() -> void:
	var win: Window = get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func _load_profile() -> void:
	if cfg.load(PROFILE_PATH) != OK:
		return

	player_id = int(cfg.get_value("profile", "player_id", 1))
	player_name = str(cfg.get_value("profile", "player_name", "Player"))
	player_side = str(cfg.get_value("profile", "side", "T"))
	current_weapon = str(cfg.get_value("profile", "equipped_weapon", "AK-47"))
	current_skin = str(cfg.get_value("profile", "equipped_skin", "Default"))
	if not weapons_db.has(current_weapon):
		current_weapon = "AK-47"

	fps_limit = int(cfg.get_value("settings", "fps_limit", 60))
	quality_level = int(cfg.get_value("settings", "quality", 1))
	shadows_enabled = bool(cfg.get_value("settings", "shadows", true))
	brightness_val = float(cfg.get_value("settings", "brightness", 1.0))
	show_fps_ping = bool(cfg.get_value("settings", "show_fps_ping", true))
	auto_pickup = bool(cfg.get_value("settings", "auto_pickup", true))
	auto_reload = bool(cfg.get_value("settings", "auto_reload", true))
	base_fov = float(cfg.get_value("settings", "fov", 75.0))
	sensitivity = float(cfg.get_value("settings", "sensitivity", 2.2))
	gyro_enabled = bool(cfg.get_value("settings", "gyro_enabled", false))
	gyro_sens = float(cfg.get_value("settings", "gyro_sens", 1.5))
	camera_smoothing = float(cfg.get_value("settings", "camera_smoothing", 0.15))
	right_hand = bool(cfg.get_value("settings", "right_hand", true))
	vm_offset_x = float(cfg.get_value("settings", "vm_offset_x", 0.0))
	vm_offset_y = float(cfg.get_value("settings", "vm_offset_y", 0.0))
	vm_offset_z = float(cfg.get_value("settings", "vm_offset_z", 0.0))
	ch_size = float(cfg.get_value("settings", "ch_size", 12.0))
	ch_thickness = float(cfg.get_value("settings", "ch_thickness", 2.0))
	ch_gap = float(cfg.get_value("settings", "ch_gap", 4.0))
	ch_dot = bool(cfg.get_value("settings", "ch_dot", true))
	ch_color_idx = int(cfg.get_value("settings", "ch_color_idx", 0))

	for hk in hud_layout.keys():
		var k: String = str(hk)
		hud_layout[hk]["pos"] = cfg.get_value("hud", k + "_pos", hud_layout[hk]["pos"])
		hud_layout[hk]["scale"] = cfg.get_value("hud", k + "_scale", hud_layout[hk]["scale"])
		hud_layout[hk]["alpha"] = cfg.get_value("hud", k + "_alpha", hud_layout[hk]["alpha"])

func _apply_graphics() -> void:
	Engine.max_fps = fps_limit
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = 0.75 if quality_level == 0 else (0.9 if quality_level == 1 else 1.0)

func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.45, 0.76)
	sky_mat.sky_horizon_color = Color(0.76, 0.83, 0.91)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72 * brightness_val

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun_light.light_energy = 1.2 * brightness_val
	sun_light.shadow_enabled = shadows_enabled
	add_child(sun_light)

func _make_box(parent: Node, size: Vector3, pos: Vector3, color: Color, with_collision: bool = true) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mesh.material = mat
	mi.mesh = mesh
	body.add_child(mi)

	if with_collision:
		var col: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)

	return body

func _build_arena_geometry() -> void:
	var map_node: Node3D = Node3D.new()
	map_node.name = "MapGeometry"
	add_child(map_node)

	_make_box(map_node, Vector3(44.0, 1.0, 56.0), Vector3(0.0, -0.5, -10.0), Color(0.55, 0.55, 0.56))
	_make_box(map_node, Vector3(36.0, 0.03, 24.0), Vector3(0.0, 0.015, -17.0), Color(0.46, 0.46, 0.48), false)

	var wall_col: Color = Color(0.68, 0.69, 0.71)
	_make_box(map_node, Vector3(44.0, 7.5, 1.0), Vector3(0.0, 3.75, -38.0), wall_col)
	_make_box(map_node, Vector3(44.0, 7.5, 1.0), Vector3(0.0, 3.75, 18.0), wall_col)
	_make_box(map_node, Vector3(1.0, 7.5, 56.0), Vector3(-22.0, 3.75, -10.0), wall_col)
	_make_box(map_node, Vector3(1.0, 7.5, 56.0), Vector3(22.0, 3.75, -10.0), wall_col)

	_make_box(map_node, Vector3(28.0, 0.75, 0.7), Vector3(0.0, 0.375, -1.5), Color(0.32, 0.34, 0.37))
	_make_box(map_node, Vector3(2.2, 1.3, 1.6), Vector3(-8.5, 0.65, -14.0), Color(0.75, 0.62, 0.22))
	_make_box(map_node, Vector3(2.2, 1.8, 1.6), Vector3(8.5, 0.9, -18.0), Color(0.42, 0.45, 0.48))

func _build_wall_stands() -> void:
	var stands: Node3D = Node3D.new()
	stands.name = "WallStands"
	add_child(stands)

	_make_box(stands, Vector3(0.15, 3.6, 15.5), Vector3(-21.42, 2.3, 4.5), Color(0.24, 0.27, 0.32), false)

	_add_wall_header(stands, "BOT SETTINGS", Vector3(-21.3, 3.75, 1.2), Vector3(0, 90, 0))
	_add_shootable_button(stands, "bot_strafe", "ADAD SPAM: OFF", Vector3(-21.3, 3.0, 1.2), Vector3(0, 90, 0), Color(0.72, 0.2, 0.2), Vector3(3.4, 0.52, 0.18))
	_add_shootable_button(stands, "bot_move", "MOVING: OFF", Vector3(-21.3, 2.35, 1.2), Vector3(0, 90, 0), Color(0.72, 0.2, 0.2), Vector3(3.4, 0.52, 0.18))
	_add_shootable_button(stands, "bot_armor", "KEVLAR+HELMET: ON", Vector3(-21.3, 1.7, 1.2), Vector3(0, 90, 0), Color(0.2, 0.65, 0.3), Vector3(3.4, 0.52, 0.18))
	_add_shootable_button(stands, "bot_count", "BOT COUNT: 6", Vector3(-21.3, 1.05, 1.2), Vector3(0, 90, 0), Color(0.2, 0.45, 0.75), Vector3(3.4, 0.52, 0.18))

	_add_wall_header(stands, "USER SETTINGS", Vector3(-21.3, 3.75, 5.2), Vector3(0, 90, 0))
	_add_shootable_button(stands, "usr_ammo", "INFINITE AMMO: ON", Vector3(-21.3, 3.0, 5.2), Vector3(0, 90, 0), Color(0.2, 0.65, 0.3), Vector3(3.4, 0.52, 0.18))
	_add_shootable_button(stands, "usr_hs", "HEADSHOT ONLY: OFF", Vector3(-21.3, 2.35, 5.2), Vector3(0, 90, 0), Color(0.72, 0.2, 0.2), Vector3(3.4, 0.52, 0.18))
	_add_shootable_button(stands, "usr_respawn", "INSTANT RESPAWN", Vector3(-21.3, 1.7, 5.2), Vector3(0, 90, 0), Color(0.82, 0.52, 0.14), Vector3(3.4, 0.52, 0.18))

	_add_wall_header(stands, "WEAPONS", Vector3(-21.3, 3.75, 9.2), Vector3(0, 90, 0))
	var w_list: Array[String] = ["AK-47", "M4A1-S", "AWP", "Desert Eagle"]
	var y_offsets: Array[float] = [3.0, 2.35, 1.7, 1.05]
	for i in range(w_list.size()):
		var w_name: String = w_list[i]
		var col: Color = Color(0.2, 0.65, 0.3) if w_name == current_weapon else Color(0.22, 0.28, 0.38)
		_add_shootable_button(stands, "wpn_" + w_name, w_name, Vector3(-21.3, y_offsets[i], 9.2), Vector3(0, 90, 0), col, Vector3(3.2, 0.52, 0.18))

func _add_wall_header(parent: Node, txt: String, pos: Vector3, rot_deg: Vector3) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = txt
	lbl.font_size = 54
	lbl.outline_size = 10
	lbl.modulate = Color(0.95, 0.96, 0.98)
	lbl.position = pos
	lbl.rotation_degrees = rot_deg
	parent.add_child(lbl)

func _add_shootable_button(parent: Node, id: String, txt: String, pos: Vector3, rot_deg: Vector3, color: Color, box_size: Vector3 = Vector3(3.4, 0.52, 0.18)) -> void:
	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "WallBtn_" + id
	sb.position = pos
	sb.rotation_degrees = rot_deg
	sb.set_meta("wall_btn_id", id)
	parent.add_child(sb)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = box_size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	bm.material = mat
	mi.mesh = bm
	sb.add_child(mi)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = box_size
	col.shape = sh
	sb.add_child(col)

	var lbl: Label3D = Label3D.new()
	lbl.text = txt
	lbl.font_size = 38
	lbl.outline_size = 7
	lbl.position = Vector3(0.0, 0.0, box_size.z * 0.5 + 0.02)
	sb.add_child(lbl)

	wall_buttons[id] = {"body": sb, "mat": mat, "label": lbl}

func _on_wall_button_shot(id: String) -> void:
	if id == "bot_move":
		bots_moving = not bots_moving
		_update_wall_btn("bot_move", "MOVING: " + ("ON" if bots_moving else "OFF"), bots_moving)
	elif id == "bot_strafe":
		bots_strafing = not bots_strafing
		_update_wall_btn("bot_strafe", "ADAD SPAM: " + ("ON" if bots_strafing else "OFF"), bots_strafing)
	elif id == "bot_armor":
		bots_armor = not bots_armor
		_update_wall_btn("bot_armor", "KEVLAR+HELMET: " + ("ON" if bots_armor else "OFF"), bots_armor)
	elif id == "bot_count":
		bot_count = 3 if bot_count >= 12 else bot_count + 3
		var cnt_lbl: Label3D = wall_buttons["bot_count"]["label"]
		cnt_lbl.text = "BOT COUNT: %d" % bot_count
		_spawn_all_bots()
	elif id == "usr_ammo":
		infinite_ammo = not infinite_ammo
		_update_wall_btn("usr_ammo", "INFINITE AMMO: " + ("ON" if infinite_ammo else "OFF"), infinite_ammo)
		_update_hud_labels()
	elif id == "usr_hs":
		headshot_only = not headshot_only
		_update_wall_btn("usr_hs", "HEADSHOT ONLY: " + ("ON" if headshot_only else "OFF"), headshot_only)
	elif id == "usr_respawn":
		_spawn_all_bots()
	elif id.begins_with("wpn_"):
		var w_name: String = id.substr(4)
		current_skin = "Default"
		_equip_weapon(w_name)

func _update_wall_btn(id: String, txt: String, active: bool) -> void:
	if not wall_buttons.has(id):
		return
	var btn_lbl: Label3D = wall_buttons[id]["label"]
	var btn_mat: StandardMaterial3D = wall_buttons[id]["mat"]
	btn_lbl.text = txt
	btn_mat.albedo_color = Color(0.2, 0.65, 0.3) if active else Color(0.72, 0.2, 0.2)

# ==============================================================================
# 2. ИГРОК ОТ 1-ГО ЛИЦА (РУКИ X/Y/Z, ПРАВАЯ/ЛЕВАЯ РУКА, СКИН ОРУЖИЯ)
# ==============================================================================
func _make_mat(col: Color, rough: float = 0.65, metal: float = 0.15) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _add_vm_part(parent: Node3D, mesh_res: Mesh, pos: Vector3, rot_deg: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)

func _build_player() -> void:
	player_body = CharacterBody3D.new()
	player_body.name = "Player"
	player_body.position = Vector3(0.0, 1.0, 6.0)
	add_child(player_body)

	player_col = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.65
	player_col.shape = cap
	player_body.add_child(player_col)

	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.58, 0.0)
	player_body.add_child(head_pivot)

	camera = Camera3D.new()
	camera.fov = base_fov
	camera.current = true
	head_pivot.add_child(camera)

	gun_pivot = Node3D.new()
	camera.add_child(gun_pivot)

	muzzle_flash = OmniLight3D.new()
	muzzle_flash.position = Vector3(0.0, 0.04, -0.55)
	muzzle_flash.light_color = Color(1.0, 0.78, 0.35)
	muzzle_flash.light_energy = 0.0
	muzzle_flash.omni_range = 4.5
	gun_pivot.add_child(muzzle_flash)

	_apply_viewmodel_transform()

func _apply_viewmodel_transform() -> void:
	var hand_sign: float = 1.0 if right_hand else -1.0
	gun_base_pos = Vector3(
		(0.24 + vm_offset_x) * hand_sign,
		-0.22 + vm_offset_y,
		-0.44 - vm_offset_z
	)
	if gun_pivot != null:
		gun_pivot.position = gun_base_pos
		gun_pivot.scale.x = hand_sign

func _equip_weapon(w_name: String) -> void:
	if not weapons_db.has(w_name):
		return
	current_weapon = w_name
	ammo_in_mag = int(weapons_db[w_name]["mag"])
	is_reloading = false
	_set_scope(false)
	_apply_viewmodel_transform()
	_rebuild_first_person_gun()

	for k in wall_buttons.keys():
		var key_str: String = str(k)
		if key_str.begins_with("wpn_"):
			var btn_w: String = key_str.substr(4)
			var btn_mat: StandardMaterial3D = wall_buttons[k]["mat"] as StandardMaterial3D
			btn_mat.albedo_color = Color(0.2, 0.65, 0.3) if btn_w == w_name else Color(0.22, 0.28, 0.38)

	if scope_btn_ref != null:
		scope_btn_ref.visible = (w_name == "AWP")

	_rebuild_weapon_silhouette()
	_update_hud_labels()

func _rebuild_first_person_gun() -> void:
	if gun_pivot == null:
		return
	for c in gun_pivot.get_children():
		if c != muzzle_flash:
			c.queue_free()

	var skin_col: Color = SKIN_COLORS.get(current_skin, Color(0.24, 0.25, 0.27))
	var m_body: StandardMaterial3D = _make_mat(skin_col, 0.36, 0.45)
	var m_dark: StandardMaterial3D = _make_mat(Color(0.11, 0.11, 0.12), 0.35, 0.65)
	var m_wood: StandardMaterial3D = _make_mat(Color(0.46, 0.25, 0.11) if current_skin == "Default" else skin_col.darkened(0.2), 0.65, 0.05)
	var m_sleeve: StandardMaterial3D = _make_mat(Color(0.55, 0.41, 0.25) if player_side == "T" else Color(0.14, 0.21, 0.34), 0.85, 0.02)
	var m_glove: StandardMaterial3D = _make_mat(Color(0.12, 0.12, 0.13), 0.55, 0.10)

	# Руки от 1-го лица (правая кисть у рукоятки, левая поддерживает цевьё)
	var r_arm: CapsuleMesh = CapsuleMesh.new()
	r_arm.radius = 0.038
	r_arm.height = 0.32
	_add_vm_part(gun_pivot, r_arm, Vector3(0.05, -0.13, 0.16), Vector3(72, -16, 0), m_sleeve)

	var l_arm: CapsuleMesh = CapsuleMesh.new()
	l_arm.radius = 0.038
	l_arm.height = 0.38
	_add_vm_part(gun_pivot, l_arm, Vector3(-0.12, -0.11, -0.02), Vector3(78, 28, 0), m_sleeve)

	var glove_box: BoxMesh = BoxMesh.new()
	glove_box.size = Vector3(0.055, 0.055, 0.075)
	_add_vm_part(gun_pivot, glove_box, Vector3(0.0, -0.06, 0.05), Vector3.ZERO, m_glove)
	_add_vm_part(gun_pivot, glove_box, Vector3(-0.02, -0.04, -0.16), Vector3.ZERO, m_glove)

	# Детализированная модель оружия в руках
	var body_box: BoxMesh = BoxMesh.new()
	var barrel_cyl: CylinderMesh = CylinderMesh.new()
	var mag_box: BoxMesh = BoxMesh.new()

	match current_weapon:
		"AK-47":
			body_box.size = Vector3(0.048, 0.082, 0.44)
			_add_vm_part(gun_pivot, body_box, Vector3(0, 0, -0.08), Vector3.ZERO, m_body)
			var handguard: BoxMesh = BoxMesh.new()
			handguard.size = Vector3(0.046, 0.072, 0.18)
			_add_vm_part(gun_pivot, handguard, Vector3(0, -0.005, -0.26), Vector3.ZERO, m_wood)
			barrel_cyl.top_radius = 0.011
			barrel_cyl.bottom_radius = 0.011
			barrel_cyl.height = 0.28
			_add_vm_part(gun_pivot, barrel_cyl, Vector3(0, 0.014, -0.44), Vector3(90, 0, 0), m_dark)
			mag_box.size = Vector3(0.038, 0.17, 0.075)
			_add_vm_part(gun_pivot, mag_box, Vector3(0, -0.10, -0.14), Vector3(-22, 0, 0), m_dark)

		"M4A1-S":
			body_box.size = Vector3(0.046, 0.080, 0.42)
			_add_vm_part(gun_pivot, body_box, Vector3(0, 0, -0.08), Vector3.ZERO, m_body)
			barrel_cyl.top_radius = 0.020
			barrel_cyl.bottom_radius = 0.020
			barrel_cyl.height = 0.30
			_add_vm_part(gun_pivot, barrel_cyl, Vector3(0, 0.01, -0.44), Vector3(90, 0, 0), m_dark)
			mag_box.size = Vector3(0.036, 0.15, 0.068)
			_add_vm_part(gun_pivot, mag_box, Vector3(0, -0.09, -0.14), Vector3(-8, 0, 0), m_dark)

		"AWP":
			body_box.size = Vector3(0.054, 0.088, 0.58)
			_add_vm_part(gun_pivot, body_box, Vector3(0, 0, -0.10), Vector3.ZERO, m_body)
			barrel_cyl.top_radius = 0.013
			barrel_cyl.bottom_radius = 0.014
			barrel_cyl.height = 0.42
			_add_vm_part(gun_pivot, barrel_cyl, Vector3(0, 0.018, -0.56), Vector3(90, 0, 0), m_dark)
			var scope_cyl: CylinderMesh = CylinderMesh.new()
			scope_cyl.top_radius = 0.024
			scope_cyl.bottom_radius = 0.020
			scope_cyl.height = 0.26
			_add_vm_part(gun_pivot, scope_cyl, Vector3(0, 0.075, -0.12), Vector3(90, 0, 0), m_dark)

		"Desert Eagle":
			body_box.size = Vector3(0.040, 0.068, 0.24)
			_add_vm_part(gun_pivot, body_box, Vector3(0, 0.015, -0.06), Vector3.ZERO, m_body)

# ==============================================================================
# 3. БОТЫ НА ПОЛИГОНЕ (ЛИЦОМ К ИГРОКУ, В БОЕВОЙ СТОЙКЕ T / CT)
# ==============================================================================
func _spawn_all_bots() -> void:
	if bots_container != null:
		bots_container.queue_free()
	active_bots.clear()

	bots_container = Node3D.new()
	bots_container.name = "Bots"
	add_child(bots_container)

	for i in range(bot_count):
		_spawn_single_bot(i)

func _spawn_single_bot(idx: int) -> void:
	var bot_root: CharacterBody3D = CharacterBody3D.new()
	bot_root.name = "Bot_%d" % idx
	var rx: float = randf_range(-16.0, 16.0)
	var rz: float = randf_range(-28.0, -6.0)
	bot_root.position = Vector3(rx, 0.02, rz)
	bots_container.add_child(bot_root)

	# Хитбокс тела
	var body_col: CollisionShape3D = CollisionShape3D.new()
	var body_cap: CapsuleShape3D = CapsuleShape3D.new()
	body_cap.radius = 0.28
	body_cap.height = 1.12
	body_col.shape = body_cap
	body_col.position = Vector3(0.0, 0.62, 0.0)
	body_col.set_meta("is_head", false)
	bot_root.add_child(body_col)

	# Хитбокс головы
	var head_col: CollisionShape3D = CollisionShape3D.new()
	var head_sph: SphereShape3D = SphereShape3D.new()
	head_sph.radius = 0.17
	head_col.shape = head_sph
	head_col.position = Vector3(0.0, 1.46, 0.0)
	head_col.set_meta("is_head", true)
	bot_root.add_child(head_col)

	# Вражеский оперативник (если игрок T — спавним CT, если игрок CT — спавним T)
	var bot_is_ct: bool = (player_side == "T")
	var shirt_col: Color = Color(0.14, 0.21, 0.34) if bot_is_ct else Color(0.56, 0.42, 0.26)
	var pants_col: Color = Color(0.15, 0.22, 0.35) if bot_is_ct else Color(0.18, 0.19, 0.20)
	var vest_col: Color = Color(0.10, 0.13, 0.18) if bot_is_ct else Color(0.24, 0.22, 0.18)
	var head_col_mat: Color = Color(0.13, 0.15, 0.18) if bot_is_ct else Color(0.76, 0.58, 0.44)

	var m_shirt: StandardMaterial3D = _make_mat(shirt_col, 0.85, 0.02)
	var m_pants: StandardMaterial3D = _make_mat(pants_col, 0.85, 0.02)
	var m_vest: StandardMaterial3D = _make_mat(vest_col, 0.65, 0.15)
	var m_head: StandardMaterial3D = _make_mat(head_col_mat, 0.60, 0.02)
	var m_dark: StandardMaterial3D = _make_mat(Color(0.10, 0.10, 0.11), 0.40, 0.55)

	var vis: Node3D = Node3D.new()
	vis.scale = Vector3.ONE * 0.90
	bot_root.add_child(vis)

	var leg: CapsuleMesh = CapsuleMesh.new()
	leg.radius = 0.085
	leg.height = 0.86
	_add_vm_part(vis, leg, Vector3(-0.13, 0.48, 0.03), Vector3(-3, 0, -2), m_pants)
	_add_vm_part(vis, leg, Vector3(0.14, 0.48, -0.04), Vector3(4, 0, 2), m_pants)

	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.18
	torso.height = 0.66
	_add_vm_part(vis, torso, Vector3(0, 1.15, 0), Vector3.ZERO, m_shirt)

	var vest: BoxMesh = BoxMesh.new()
	vest.size = Vector3(0.38, 0.45, 0.26)
	_add_vm_part(vis, vest, Vector3(0, 1.18, 0.01), Vector3.ZERO, m_vest)

	var head_m: SphereMesh = SphereMesh.new()
	head_m.radius = 0.125
	head_m.height = 0.26
	_add_vm_part(vis, head_m, Vector3(0, 1.62, 0.02), Vector3.ZERO, m_head)

	if bot_is_ct:
		var helmet: SphereMesh = SphereMesh.new()
		helmet.radius = 0.142
		helmet.height = 0.21
		_add_vm_part(vis, helmet, Vector3(0, 1.66, 0.0), Vector3(-8, 0, 0), _make_mat(Color(0.11, 0.15, 0.22), 0.5, 0.25))
	else:
		var glasses: BoxMesh = BoxMesh.new()
		glasses.size = Vector3(0.20, 0.055, 0.06)
		_add_vm_part(vis, glasses, Vector3(0, 1.64, 0.12), Vector3.ZERO, m_dark)

	# Руки и ствол в боевой стойке (+Z направлен на игрока)
	var arm: CapsuleMesh = CapsuleMesh.new()
	arm.radius = 0.05
	arm.height = 0.26
	_add_vm_part(vis, arm, Vector3(-0.20, 1.18, 0.16), Vector3(70, 15, 0), m_shirt)
	_add_vm_part(vis, arm, Vector3(0.16, 1.18, 0.22), Vector3(80, -25, 0), m_shirt)

	var gun_b: BoxMesh = BoxMesh.new()
	gun_b.size = Vector3(0.05, 0.08, 0.56)
	_add_vm_part(vis, gun_b, Vector3(-0.04, 1.17, 0.34), Vector3(0, 35, 0), m_dark)

	active_bots.append({
		"node": bot_root,
		"hp": 100,
		"dir": 1.0 if (idx % 2 == 0) else -1.0,
		"strafe_timer": randf_range(0.4, 1.2)
	})
# ==============================================================================
# COUNTER MINE — ПОЛНЫЙ СКРИПТ ПОЛИГОНА (res://training.gd) — ЧАСТЬ 2 ИЗ 2
# ==============================================================================

# ==============================================================================
# 4. ИГРОВОЙ ЦИКЛ, ДВИЖЕНИЕ, ГИРОСКОП И СГЛАЖИВАНИЕ КАМЕРЫ
# ==============================================================================
func _physics_process(delta: float) -> void:
	if not side_chosen or pause_overlay.visible:
		return

	_process_player_movement(delta)
	_process_camera_look(delta)
	_process_bots_ai(delta)
	_process_weapon_timers(delta)
	_update_radar()

func _process_player_movement(delta: float) -> void:
	if not player_body.is_on_floor():
		vel_y -= 20.0 * delta
	elif vel_y < 0.0:
		vel_y = -0.1

	var target_head_y: float = 0.18 if is_crouching else 0.58
	head_pivot.position.y = lerpf(head_pivot.position.y, target_head_y, delta * 12.0)

	var forward: Vector3 = -player_body.global_transform.basis.z
	var right: Vector3 = player_body.global_transform.basis.x
	var wish_dir: Vector3 = (right * move_vec.x + forward * (-move_vec.y)).normalized()

	var speed: float = 3.2 if is_crouching else (4.2 if is_scoped else 6.8)
	player_body.velocity.x = wish_dir.x * speed
	player_body.velocity.z = wish_dir.z * speed
	player_body.velocity.y = vel_y
	player_body.move_and_slide()

	# Плавное возвращение рук и оружия после отдачи и перезарядки
	var target_gun_pos: Vector3 = gun_base_pos
	if is_reloading:
		target_gun_pos.y -= 0.24
	gun_pivot.position = gun_pivot.position.lerp(target_gun_pos, delta * 12.0)
	muzzle_flash.light_energy = lerpf(muzzle_flash.light_energy, 0.0, delta * 28.0)

func _process_camera_look(delta: float) -> void:
	# Гироскоп iPhone / Android при включении в настройках лобби
	if gyro_enabled:
		var gyro: Vector3 = Input.get_gyroscope()
		var g_mult: float = (0.35 if is_scoped else 1.0) * gyro_sens * 22.0 * delta
		target_yaw += gyro.y * g_mult
		target_pitch = clampf(target_pitch + gyro.x * g_mult, -85.0, 85.0)

	# Сглаживание поворота камеры
	if camera_smoothing > 0.005:
		var weight: float = clampf(delta / maxf(camera_smoothing * 0.25, 0.016), 0.05, 1.0)
		player_body.rotation_degrees.y = lerpf(player_body.rotation_degrees.y, target_yaw, weight)
		head_pivot.rotation_degrees.x = lerpf(head_pivot.rotation_degrees.x, target_pitch, weight)
	else:
		player_body.rotation_degrees.y = target_yaw
		head_pivot.rotation_degrees.x = target_pitch

func _process_bots_ai(delta: float) -> void:
	for b in active_bots:
		var node: CharacterBody3D = b["node"] as CharacterBody3D
		if node == null or not is_instance_valid(node):
			continue
		if not bots_moving and not bots_strafing:
			continue

		if bots_strafing:
			b["strafe_timer"] = float(b["strafe_timer"]) - delta
			if float(b["strafe_timer"]) <= 0.0:
				b["dir"] = float(b["dir"]) * -1.0
				b["strafe_timer"] = randf_range(0.35, 0.95)
		else:
			if node.position.x > 16.5:
				b["dir"] = -1.0
			elif node.position.x < -16.5:
				b["dir"] = 1.0

		node.velocity.x = float(b["dir"]) * bot_speed
		node.velocity.y = -2.0
		node.move_and_slide()

func _process_weapon_timers(delta: float) -> void:
	if fps_label != null:
		fps_label.visible = show_fps_ping
		if show_fps_ping:
			var fps: int = Engine.get_frames_per_second()
			var ms: float = 1000.0 / maxf(float(fps), 1.0)
			fps_label.text = "FPS: %d (%.1f мс)  |  PING: 18 мс" % [fps, ms]

	if fire_cooldown > 0.0:
		fire_cooldown -= delta

	if hitmarker_timer > 0.0:
		hitmarker_timer -= delta
		if hitmarker_timer <= 0.0:
			hitmarker.visible = false

	if is_firing_held and bool(weapons_db[current_weapon]["auto"]) and fire_cooldown <= 0.0:
		_fire_shot()

# ==============================================================================
# 5. СТРЕЛЬБА, ПОПАДАНИЯ И ПЕРЕЗАРЯДКА
# ==============================================================================
func _fire_shot() -> void:
	if is_reloading or fire_cooldown > 0.0:
		return
	if ammo_in_mag <= 0:
		if auto_reload:
			_reload_weapon()
		return

	var w: Dictionary = weapons_db[current_weapon]
	fire_cooldown = 60.0 / float(w["rpm"])
	if not infinite_ammo:
		ammo_in_mag -= 1
	_update_hud_labels()

	if ammo_in_mag <= 0 and not infinite_ammo and auto_reload:
		_reload_weapon()

	# Отдача оружия
	gun_pivot.position.z = gun_base_pos.z + 0.09
	muzzle_flash.light_energy = 3.2
	var kick: float = float(w["recoil"])
	target_pitch = clampf(target_pitch + kick * 0.85, -85.0, 85.0)
	target_yaw += randf_range(-kick * 0.35, kick * 0.35)

	var from: Vector3 = camera.global_position
	var to: Vector3 = from - camera.global_transform.basis.z * 120.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player_body.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)

	if hit.is_empty():
		return

	var collider: Object = hit["collider"]
	if collider is StaticBody3D:
		var wall_sb: StaticBody3D = collider as StaticBody3D
		if wall_sb.has_meta("wall_btn_id"):
			_on_wall_button_shot(str(wall_sb.get_meta("wall_btn_id")))
			_show_hitmarker(false)
		return

	if collider is CharacterBody3D:
		var bot_body: CharacterBody3D = collider as CharacterBody3D
		if bot_body.name.begins_with("Bot_"):
			var shape_idx: int = int(hit["shape"])
			var owner_id: int = bot_body.shape_find_owner(shape_idx)
			var shape_owner: Object = bot_body.shape_owner_get_owner(owner_id)
			var is_head: bool = false
			if shape_owner != null and shape_owner.has_meta("is_head"):
				is_head = bool(shape_owner.get_meta("is_head"))

			if headshot_only and not is_head:
				return

			var dmg: int = int(w["dmg_head"]) if is_head else int(w["dmg_body"])
			if bots_armor and not is_head:
				dmg = int(float(dmg) * 0.78)

			_damage_bot(bot_body, dmg, is_head)

func _damage_bot(bot_node: CharacterBody3D, dmg: int, is_head: bool) -> void:
	for b in active_bots:
		if b["node"] == bot_node:
			b["hp"] = int(b["hp"]) - dmg
			_show_hitmarker(is_head)
			if int(b["hp"]) <= 0:
				kills_count += 1
				if is_head:
					headshots_count += 1
				b["hp"] = 100
				bot_node.position = Vector3(randf_range(-16.0, 16.0), 0.02, randf_range(-28.0, -6.0))
				_update_hud_labels()
			break

func _show_hitmarker(is_head: bool) -> void:
	hitmarker.visible = true
	hitmarker.modulate = Color(1.0, 0.2, 0.2) if is_head else Color(1.0, 1.0, 1.0)
	hitmarker_timer = 0.14

func _reload_weapon() -> void:
	if is_reloading:
		return
	var max_mag: int = int(weapons_db[current_weapon]["mag"])
	if ammo_in_mag == max_mag and not infinite_ammo:
		return
	is_reloading = true
	_set_scope(false)
	ammo_main_label.text = "..."
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(self):
		ammo_in_mag = max_mag
		is_reloading = false
		_update_hud_labels()

func _set_scope(enable: bool) -> void:
	if current_weapon != "AWP":
		enable = false
	is_scoped = enable
	camera.fov = 24.0 if is_scoped else base_fov
	gun_pivot.visible = not is_scoped
	if scope_overlay != null:
		scope_overlay.visible = is_scoped

# ==============================================================================
# 6. ИНТЕРФЕЙС HUD (ЖИВОЙ ПРИЦЕЛ + РАСКЛАДКА КНОПОК ИЗ ЛОББИ)
# ==============================================================================
func _build_counterflame_hud() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "TrainingHUD"
	add_child(ui_layer)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	# Прицел, настроенный в лобби (размер, толщина, зазор, точка, цвет)
	crosshair_ctrl = Control.new()
	crosshair_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	crosshair_ctrl.offset_left = -60
	crosshair_ctrl.offset_top = -60
	crosshair_ctrl.offset_right = 60
	crosshair_ctrl.offset_bottom = 60
	crosshair_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_ctrl.draw.connect(_draw_custom_crosshair)
	hud_root.add_child(crosshair_ctrl)

	hitmarker = Label.new()
	hitmarker.text = "X"
	hitmarker.visible = false
	hitmarker.add_theme_font_size_override("font_size", 28)
	hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	hitmarker.offset_left = -10
	hitmarker.offset_top = -18
	hud_root.add_child(hitmarker)

	scope_overlay = ColorRect.new()
	scope_overlay.visible = false
	scope_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_overlay.color = Color(0.0, 0.0, 0.0, 0.35)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(scope_overlay)

	# Кнопка паузы ||
	var pause_btn: Button = Button.new()
	pause_btn.text = "||"
	pause_btn.position = Vector2(22, 18)
	pause_btn.size = Vector2(52, 52)
	var p_style: StyleBoxFlat = StyleBoxFlat.new()
	p_style.bg_color = Color(0.1, 0.13, 0.17, 0.65)
	p_style.set_corner_radius_all(8)
	pause_btn.add_theme_stylebox_override("normal", p_style)
	pause_btn.pressed.connect(func(): pause_overlay.visible = true)
	ui_layer.add_child(pause_btn)

	# Круглый радар
	var radar_panel: Panel = Panel.new()
	radar_panel.position = Vector2(88, 18)
	radar_panel.size = Vector2(142, 142)
	var r_style: StyleBoxFlat = StyleBoxFlat.new()
	r_style.bg_color = Color(0.07, 0.1, 0.14, 0.56)
	r_style.border_color = Color(0.9, 0.92, 0.95, 0.55)
	r_style.set_border_width_all(2)
	r_style.set_corner_radius_all(71)
	radar_panel.add_theme_stylebox_override("panel", r_style)
	hud_root.add_child(radar_panel)

	radar_control = Control.new()
	radar_control.position = Vector2(71, 71)
	radar_panel.add_child(radar_control)

	var fov_cone: Polygon2D = Polygon2D.new()
	fov_cone.polygon = PackedVector2Array([Vector2(0, 0), Vector2(-34, -60), Vector2(34, -60)])
	fov_cone.color = Color(1.0, 1.0, 1.0, 0.14)
	radar_control.add_child(fov_cone)

	var me_dot: ColorRect = ColorRect.new()
	me_dot.size = Vector2(8, 8)
	me_dot.position = Vector2(-4, -4)
	me_dot.color = Color(1.0, 0.88, 0.2)
	radar_control.add_child(me_dot)

	for i in range(12):
		var dot: ColorRect = ColorRect.new()
		dot.size = Vector2(6, 6)
		dot.color = Color(1.0, 0.25, 0.25)
		dot.visible = false
		radar_control.add_child(dot)
		radar_bot_dots.append(dot)

	# Строка ID и убийств сдвинута правее радара, чтобы не перекрываться
	stats_top_label = Label.new()
	stats_top_label.position = Vector2(246, 20)
	stats_top_label.add_theme_font_size_override("font_size", 16)
	stats_top_label.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98, 0.92))
	hud_root.add_child(stats_top_label)

	# Счётчик FPS и пинга сверху справа (сдвинут левее плашки паузы Xogot)
	fps_label = Label.new()
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -560
	fps_label.offset_top = 18
	fps_label.offset_right = -240
	fps_label.offset_bottom = 44
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 15)
	fps_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	hud_root.add_child(fps_label)

	weapon_silhouette = Control.new()
	weapon_silhouette.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	weapon_silhouette.offset_left = -165
	weapon_silhouette.offset_top = 96
	weapon_silhouette.offset_right = -25
	weapon_silhouette.offset_bottom = 166
	hud_root.add_child(weapon_silhouette)
	_rebuild_weapon_silhouette()

	# Нижняя плашка здоровья, команды и патронов
	var bottom_bg: ColorRect = ColorRect.new()
	bottom_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_bg.offset_left = -280
	bottom_bg.offset_top = -64
	bottom_bg.offset_right = 280
	bottom_bg.offset_bottom = -8
	bottom_bg.color = Color(0.05, 0.07, 0.1, 0.34)
	hud_root.add_child(bottom_bg)

	var bottom_bar: HBoxContainer = HBoxContainer.new()
	bottom_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_bar.offset_left = -280
	bottom_bar.offset_top = -64
	bottom_bar.offset_right = 280
	bottom_bar.offset_bottom = -8
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 34)
	hud_root.add_child(bottom_bar)

	var hp_box: HBoxContainer = HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 10)
	bottom_bar.add_child(hp_box)

	hp_label = Label.new()
	hp_label.text = "100"
	hp_label.add_theme_font_size_override("font_size", 32)
	hp_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.96))
	hp_box.add_child(hp_label)

	armor_label = Label.new()
	armor_label.text = "🛡100"
	armor_label.add_theme_font_size_override("font_size", 18)
	armor_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 0.85))
	hp_box.add_child(armor_label)

	var badge_panel: PanelContainer = PanelContainer.new()
	badge_panel.custom_minimum_size = Vector2(52, 52)
	var b_style: StyleBoxFlat = StyleBoxFlat.new()
	b_style.bg_color = Color(0.1, 0.12, 0.15, 0.78)
	b_style.border_color = Color(0.95, 0.76, 0.24)
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(26)
	badge_panel.add_theme_stylebox_override("panel", b_style)
	bottom_bar.add_child(badge_panel)

	team_badge_label = Label.new()
	team_badge_label.text = player_side
	team_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	team_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	team_badge_label.add_theme_font_size_override("font_size", 22)
	team_badge_label.add_theme_color_override("font_color", Color(0.95, 0.76, 0.24))
	badge_panel.add_child(team_badge_label)

	var ammo_box: HBoxContainer = HBoxContainer.new()
	ammo_box.add_theme_constant_override("separation", 8)
	bottom_bar.add_child(ammo_box)

	ammo_main_label = Label.new()
	ammo_main_label.text = "30"
	ammo_main_label.add_theme_font_size_override("font_size", 32)
	ammo_box.add_child(ammo_main_label)

	ammo_res_label = Label.new()
	ammo_res_label.text = "∞"
	ammo_res_label.add_theme_font_size_override("font_size", 20)
	ammo_res_label.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 0.85))
	ammo_box.add_child(ammo_res_label)

	# Виртуальный джойстик с учётом масштаба и прозрачности из Редактора HUD
	joy_bg = Control.new()
	joy_bg.visible = false
	var joy_sc: float = float(hud_layout["joystick"]["scale"])
	joy_bg.scale = Vector2(joy_sc, joy_sc)
	joy_bg.modulate.a = float(hud_layout["joystick"]["alpha"])
	hud_root.add_child(joy_bg)

	var bg_rect: Panel = Panel.new()
	bg_rect.size = Vector2(120, 120)
	bg_rect.position = Vector2(-60, -60)
	var j_style: StyleBoxFlat = StyleBoxFlat.new()
	j_style.bg_color = Color(1, 1, 1, 0.14)
	j_style.border_color = Color(1, 1, 1, 0.30)
	j_style.set_border_width_all(2)
	j_style.set_corner_radius_all(60)
	bg_rect.add_theme_stylebox_override("panel", j_style)
	joy_bg.add_child(bg_rect)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(48, 48)
	joy_knob.position = Vector2(-24, -24)
	var k_style: StyleBoxFlat = StyleBoxFlat.new()
	k_style.bg_color = Color(1, 1, 1, 0.48)
	k_style.set_corner_radius_all(24)
	joy_knob.add_theme_stylebox_override("panel", k_style)
	joy_bg.add_child(joy_knob)

	# Сенсорные кнопки по координатам, размеру и прозрачности из Редактора HUD
	var fire_r_btn: Button = _create_custom_hud_btn("fire_right", "🔥", 104, 34)
	fire_r_btn.button_down.connect(func():
		is_firing_held = true
		_fire_shot()
	)
	fire_r_btn.button_up.connect(func(): is_firing_held = false)

	var fire_l_btn: Button = _create_custom_hud_btn("fire_left", "🔥", 86, 28)
	fire_l_btn.button_down.connect(func():
		is_firing_held = true
		_fire_shot()
	)
	fire_l_btn.button_up.connect(func(): is_firing_held = false)

	var jump_btn: Button = _create_custom_hud_btn("jump", "↑", 76, 30)
	jump_btn.pressed.connect(func():
		if player_body.is_on_floor():
			vel_y = 7.8
	)

	var crouch_btn: Button = _create_custom_hud_btn("crouch", "↓", 72, 28)
	crouch_btn.pressed.connect(func(): is_crouching = not is_crouching)

	var reload_btn: Button = _create_custom_hud_btn("reload", "↻", 72, 28)
	reload_btn.pressed.connect(_reload_weapon)

	scope_btn_ref = _create_custom_hud_btn("scope", "⊕", 72, 28)
	scope_btn_ref.visible = (current_weapon == "AWP")
	scope_btn_ref.pressed.connect(func(): _set_scope(not is_scoped))

	_update_hud_labels()

func _draw_custom_crosshair() -> void:
	if crosshair_ctrl == null:
		return
	var c: Vector2 = crosshair_ctrl.size * 0.5
	var col: Color = CH_COLORS[ch_color_idx % CH_COLORS.size()]
	crosshair_ctrl.draw_line(Vector2(c.x - ch_gap - ch_size, c.y), Vector2(c.x - ch_gap, c.y), col, ch_thickness)
	crosshair_ctrl.draw_line(Vector2(c.x + ch_gap, c.y), Vector2(c.x + ch_gap + ch_size, c.y), col, ch_thickness)
	crosshair_ctrl.draw_line(Vector2(c.x, c.y - ch_gap - ch_size), Vector2(c.x, c.y - ch_gap), col, ch_thickness)
	crosshair_ctrl.draw_line(Vector2(c.x, c.y + ch_gap), Vector2(c.x, c.y + ch_gap + ch_size), col, ch_thickness)
	if ch_dot:
		crosshair_ctrl.draw_rect(Rect2(c.x - ch_thickness * 0.5, c.y - ch_thickness * 0.5, ch_thickness, ch_thickness), col, true)

func _create_custom_hud_btn(hud_key: String, txt: String, diameter: float, font_sz: int) -> Button:
	var info: Dictionary = hud_layout[hud_key]
	var b: Button = Button.new()
	b.text = txt
	b.position = info["pos"]
	b.size = Vector2(diameter, diameter)
	var sc: float = float(info["scale"])
	b.scale = Vector2(sc, sc)
	b.modulate.a = float(info["alpha"])

	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(1.0, 1.0, 1.0, 0.18)
	st.border_color = Color(1, 1, 1, 0.28)
	st.set_border_width_all(2)
	st.set_corner_radius_all(int(diameter * 0.5))
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_font_size_override("font_size", font_sz)
	ui_layer.add_child(b)
	return b

func _rebuild_weapon_silhouette() -> void:
	if weapon_silhouette == null:
		return
	for c in weapon_silhouette.get_children():
		c.queue_free()

	var col: Color = Color(1, 1, 1, 0.92)
	if current_weapon == "Desert Eagle":
		_add_sil_part(Vector2(30, 14), Vector2(78, 18), col)
		_add_sil_part(Vector2(76, 28), Vector2(24, 30), col)
	elif current_weapon == "AWP":
		_add_sil_part(Vector2(4, 24), Vector2(126, 12), col)
		_add_sil_part(Vector2(44, 12), Vector2(44, 8), col)
		_add_sil_part(Vector2(98, 32), Vector2(32, 18), col)
	else:
		_add_sil_part(Vector2(8, 22), Vector2(96, 14), col)
		_add_sil_part(Vector2(54, 34), Vector2(14, 24), col)
		_add_sil_part(Vector2(98, 26), Vector2(34, 18), col)

func _add_sil_part(pos: Vector2, sz: Vector2, col: Color) -> void:
	var r: ColorRect = ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = col
	weapon_silhouette.add_child(r)

func _update_radar() -> void:
	if radar_control == null:
		return
	var yaw_rad: float = player_body.rotation.y
	for i in range(radar_bot_dots.size()):
		var dot: ColorRect = radar_bot_dots[i]
		if i >= active_bots.size():
			dot.visible = false
			continue
		var bot_node: CharacterBody3D = active_bots[i]["node"] as CharacterBody3D
		if bot_node == null or not is_instance_valid(bot_node):
			dot.visible = false
			continue
		var rel: Vector3 = bot_node.global_position - player_body.global_position
		var rx: float = (rel.x * cos(yaw_rad) - rel.z * sin(yaw_rad)) * 2.2
		var ry: float = (rel.x * sin(yaw_rad) + rel.z * cos(yaw_rad)) * 2.2
		var pos_2d: Vector2 = Vector2(rx, ry).limit_length(62.0)
		dot.position = pos_2d - Vector2(3, 3)
		dot.visible = true

func _update_hud_labels() -> void:
	if stats_top_label != null:
		stats_top_label.text = "%s [ID: %d]  |  KILLS: %d (HS: %d)" % [player_name, player_id, kills_count, headshots_count]
	if team_badge_label != null:
		team_badge_label.text = player_side
	if ammo_main_label != null:
		ammo_main_label.text = str(ammo_in_mag)
	if ammo_res_label != null:
		ammo_res_label.text = "∞" if infinite_ammo else str(weapons_db[current_weapon]["reserve"])

func _unhandled_input(event: InputEvent) -> void:
	if not side_chosen or pause_overlay.visible:
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var half_w: float = get_viewport().get_visible_rect().size.x * 0.45
		if touch.pressed:
			if touch.position.x < half_w and move_touch_idx == -1:
				move_touch_idx = touch.index
				move_origin = touch.position
				joy_bg.position = move_origin
				joy_bg.visible = true
			elif touch.position.x >= half_w and look_touch_idx == -1:
				look_touch_idx = touch.index
		else:
			if touch.index == move_touch_idx:
				move_touch_idx = -1
				move_vec = Vector2.ZERO
				joy_bg.visible = false
			elif touch.index == look_touch_idx:
				look_touch_idx = -1

	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == move_touch_idx:
			var delta_v: Vector2 = drag.position - move_origin
			var clamped: Vector2 = delta_v.limit_length(52.0)
			joy_knob.position = clamped - Vector2(24.0, 24.0)
			move_vec = clamped / 52.0
		elif drag.index == look_touch_idx:
			var mult: float = (0.35 if is_scoped else 1.0) * (sensitivity * 0.14)
			target_yaw -= drag.relative.x * mult
			target_pitch = clampf(target_pitch - drag.relative.y * mult, -85.0, 85.0)

# ==============================================================================
# 7. ВЫБОР КОМАНДЫ И МЕНЮ ПАУЗЫ С ВОЗВРАТОМ В ЛОББИ
# ==============================================================================
func _build_side_select_ui() -> void:
	side_select_overlay = ColorRect.new()
	side_select_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_select_overlay.color = Color(0.04, 0.06, 0.09, 0.88)
	ui_layer.add_child(side_select_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_select_overlay.add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	center.add_child(vbox)

	var title: Label = Label.new()
	title.text = "ВЫБЕРИТЕ КОМАНДУ (ПОЛИГОН)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	vbox.add_child(hbox)

	var t_btn: Button = Button.new()
	t_btn.text = "ТЕРРОРИСТЫ (T)"
	t_btn.custom_minimum_size = Vector2(260, 100)
	t_btn.add_theme_font_size_override("font_size", 22)
	t_btn.pressed.connect(func(): _choose_side("T"))
	hbox.add_child(t_btn)

	var ct_btn: Button = Button.new()
	ct_btn.text = "СПЕЦНАЗ (CT)"
	ct_btn.custom_minimum_size = Vector2(260, 100)
	ct_btn.add_theme_font_size_override("font_size", 22)
	ct_btn.pressed.connect(func(): _choose_side("CT"))
	hbox.add_child(ct_btn)

func _choose_side(side_val: String) -> void:
	player_side = side_val
	side_chosen = true
	side_select_overlay.visible = false
	cfg.set_value("profile", "side", side_val)
	cfg.save(PROFILE_PATH)
	_rebuild_first_person_gun()
	_spawn_all_bots()
	_update_hud_labels()

func _build_pause_ui() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.visible = false
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.03, 0.04, 0.06, 0.85)
	ui_layer.add_child(pause_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	center.add_child(vbox)

	var resume_btn: Button = Button.new()
	resume_btn.text = "ПРОДОЛЖИТЬ ТРЕНИРОВКУ"
	resume_btn.custom_minimum_size = Vector2(320, 64)
	resume_btn.pressed.connect(func(): pause_overlay.visible = false)
	vbox.add_child(resume_btn)

	var team_btn: Button = Button.new()
	team_btn.text = "СМЕНИТЬ КОМАНДУ (T / CT)"
	team_btn.custom_minimum_size = Vector2(320, 64)
	team_btn.pressed.connect(func():
		pause_overlay.visible = false
		side_chosen = false
		side_select_overlay.visible = true
	)
	vbox.add_child(team_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "ВЫЙТИ В ЛОББИ"
	exit_btn.custom_minimum_size = Vector2(320, 64)
	exit_btn.pressed.connect(_exit_to_lobby)
	vbox.add_child(exit_btn)

func _exit_to_lobby() -> void:
	# Сохраняем прогресс убийств и хэдшотов в профиль перед выходом в лобби
	if cfg.load(PROFILE_PATH) == OK:
		var old_kills: int = int(cfg.get_value("profile", "kills", 148))
		var old_hs: int = int(cfg.get_value("profile", "headshots", 64))
		cfg.set_value("profile", "kills", old_kills + kills_count)
		cfg.set_value("profile", "headshots", old_hs + headshots_count)
		cfg.save(PROFILE_PATH)

	if ResourceLoader.exists(LOBBY_SCENE_PATH):
		get_tree().change_scene_to_file(LOBBY_SCENE_PATH)
	elif ResourceLoader.exists("res://lobby.gd"):
		var lobby_node: Node3D = Node3D.new()
		lobby_node.set_script(load("res://lobby.gd"))
		get_tree().root.add_child(lobby_node)
		queue_free()
