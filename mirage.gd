# ==============================================================================
# COUNTER MINE — ОНЛАЙН-КАРТА MIRAGE (ЗАКЛАДКА БОМБЫ НА ТОЧКЕ A) — ЧАСТЬ 1 ИЗ 2
# ==============================================================================
extends Node3D

const PROFILE_PATH: String = "user://profile.cfg"
const LOBBY_SCENE_PATH: String = "res://lobby.tscn"

var cfg: ConfigFile = ConfigFile.new()

# --- ПРОФИЛЬ И НАСТРОЙКИ ИЗ ЛОББИ ---
var player_id: int = 1
var player_name: String = "Player"
var player_side: String = "T"
var current_weapon: String = "AK-47"
var current_skin: String = "Default"

var fps_limit: int = 60
var quality_level: int = 1
var shadows_enabled: bool = true
var brightness_val: float = 1.0
var show_fps_ping: bool = true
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

# --- БАЗА ОРУЖИЯ И МАГАЗИНА ---
var weapons_db: Dictionary = {
	"Glock-18": {"price": 200, "dmg_body": 28, "dmg_head": 112, "mag": 20, "reserve": 120, "rpm": 400.0, "auto": false, "recoil": 0.9},
	"USP-S": {"price": 200, "dmg_body": 35, "dmg_head": 140, "mag": 12, "reserve": 24, "rpm": 352.0, "auto": false, "recoil": 0.85},
	"Desert Eagle": {"price": 700, "dmg_body": 53, "dmg_head": 230, "mag": 7, "reserve": 35, "rpm": 267.0, "auto": false, "recoil": 2.4},
	"MP9": {"price": 1250, "dmg_body": 26, "dmg_head": 104, "mag": 30, "reserve": 120, "rpm": 857.0, "auto": true, "recoil": 1.1},
	"AK-47": {"price": 2700, "dmg_body": 36, "dmg_head": 143, "mag": 30, "reserve": 90, "rpm": 600.0, "auto": true, "recoil": 1.4},
	"M4A1-S": {"price": 2900, "dmg_body": 38, "dmg_head": 135, "mag": 20, "reserve": 80, "rpm": 600.0, "auto": true, "recoil": 1.0},
	"AWP": {"price": 4750, "dmg_body": 115, "dmg_head": 450, "mag": 5, "reserve": 30, "rpm": 45.0, "auto": false, "recoil": 3.8}
}

# --- СОСТОЯНИЕ МАТЧА ---
var score_t: int = 0
var score_ct: int = 0
var round_num: int = 1
var round_time_left: float = 105.0
var buy_time_left: float = 20.0
var round_ended: bool = false

var player_money: int = 800
var player_hp: int = 100
var player_armor: int = 0
var is_local_dead: bool = false
var has_helmet: bool = false
var has_defuse_kit: bool = false
var has_c4: bool = true

var ammo_in_mag: int = 20
var ammo_reserve: int = 120
var fire_cooldown: float = 0.0
var is_reloading: bool = false
var is_scoped: bool = false
var is_crouching: bool = false
var kills_count: int = 0
var deaths_count: int = 0
var headshots_count: int = 0

# --- БОМБА C4 ---
var c4_planted: bool = false
var c4_timer: float = 40.0
var c4_beep_accum: float = 0.0
var c4_world_node: Node3D
var c4_led_mat: StandardMaterial3D

var plant_progress: float = 0.0
var is_planting: bool = false
var defuse_progress: float = 0.0
var is_defusing: bool = false

# --- УЗЛЫ СЦЕНЫ И СЕТЕВЫЕ ИГРОКИ ---
var player_body: CharacterBody3D
var player_col: CollisionShape3D
var head_pivot: Node3D
var camera: Camera3D
var gun_pivot: Node3D
var muzzle_flash: OmniLight3D

var target_yaw: float = 0.0
var target_pitch: float = 0.0
var vel_y: float = 0.0
var gun_base_pos: Vector3 = Vector3(0.24, -0.22, -0.44)

var site_a_pos: Vector3 = Vector3(0.0, 0.0, -18.0)
var spawn_t_pos: Vector3 = Vector3(0.0, 1.0, 24.0)
var spawn_ct_pos: Vector3 = Vector3(0.0, 1.0, -31.0)

var remote_actors_root: Node3D
var remote_players_map: Dictionary = {} # peer_id -> {node, hp, side, name, target_pos, target_yaw, alive}
var test_defenders: Array[Dictionary] = []

# --- UI УЗЛЫ ---
var ui_layer: CanvasLayer
var hud_root: Control
var score_t_lbl: Label
var score_ct_lbl: Label
var timer_lbl: Label
var money_lbl: Label
var hp_lbl: Label
var armor_lbl: Label
var ammo_main_lbl: Label
var ammo_res_lbl: Label
var fps_lbl: Label
var online_count_lbl: Label
var banner_lbl: Label
var crosshair_ctrl: Control
var hitmarker_lbl: Label
var hitmarker_timer: float = 0.0
var scope_overlay: Control
var scope_btn_ref: Button

var action_c4_btn: Button
var c4_progress_bar: ProgressBar
var buy_menu_overlay: Panel
var pause_overlay: ColorRect

var move_touch_idx: int = -1
var move_origin: Vector2 = Vector2.ZERO
var move_vec: Vector2 = Vector2.ZERO
var look_touch_idx: int = -1
var is_firing_held: bool = false
var joy_bg: Control
var joy_knob: Control

func _ready() -> void:
	_setup_responsive_viewport()
	_load_profile()
	_apply_graphics()
	_build_environment()
	_build_mirage_architecture()
	_build_player()
	_build_bomb_mode_hud()
	_build_buy_menu()
	_build_pause_ui()

	remote_actors_root = Node3D.new()
	remote_actors_root.name = "OnlinePlayersRoot"
	add_child(remote_actors_root)

	var net: Node = get_node_or_null("/root/Network")
	if net != null and not net.players_updated.is_connected(_sync_online_roster_actors):
		net.players_updated.connect(_sync_online_roster_actors)

	_start_new_round(true)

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
	current_skin = str(cfg.get_value("profile", "equipped_skin", "Default"))

	fps_limit = int(cfg.get_value("settings", "fps_limit", 60))
	quality_level = int(cfg.get_value("settings", "quality", 1))
	shadows_enabled = bool(cfg.get_value("settings", "shadows", true))
	brightness_val = float(cfg.get_value("settings", "brightness", 1.0))
	show_fps_ping = bool(cfg.get_value("settings", "show_fps_ping", true))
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

# ==============================================================================
# 1. ЗАСТРОЙКА КАРТЫ MIRAGE (ЗДАНИЯ, АРКИ, БАЛКОН, ПАЛЬМЫ, PLANT A)
# ==============================================================================
func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.48, 0.84)
	sky_mat.sky_horizon_color = Color(0.78, 0.76, 0.68)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.64, 0.61, 0.56)
	env.ambient_light_energy = 0.75 * brightness_val

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_energy = 0.65 * brightness_val
	sun.shadow_enabled = shadows_enabled
	add_child(sun)

func _make_box(parent: Node, size: Vector3, pos: Vector3, color: Color, with_collision: bool = true) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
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

func _build_arch_gate(parent: Node, pos: Vector3, width: float, height: float, depth: float, rot_y: float, col: Color, trim_col: Color) -> void:
	var arch: Node3D = Node3D.new()
	arch.position = pos
	arch.rotation_degrees.y = rot_y
	parent.add_child(arch)

	var pillar_w: float = 0.9
	var side_offset: float = (width - pillar_w) * 0.5
	_make_box(arch, Vector3(pillar_w, height, depth), Vector3(-side_offset, height * 0.5, 0), col)
	_make_box(arch, Vector3(pillar_w, height, depth), Vector3(side_offset, height * 0.5, 0), col)
	_make_box(arch, Vector3(width, 1.1, depth), Vector3(0, height + 0.55, 0), col)
	_make_box(arch, Vector3(width + 0.3, 0.25, depth + 0.3), Vector3(0, height + 1.15, 0), trim_col)

func _build_palm_tree(parent: Node, pos: Vector3) -> void:
	var tree: Node3D = Node3D.new()
	tree.position = pos
	parent.add_child(tree)

	var m_bark: Color = Color(0.42, 0.28, 0.16)
	var m_leaf: Color = Color(0.16, 0.44, 0.18)
	_make_box(tree, Vector3(0.45, 5.2, 0.45), Vector3(0, 2.6, 0), m_bark)
	for ang in [0, 60, 120, 180, 240, 300]:
		var leaf: Node3D = Node3D.new()
		leaf.position = Vector3(0, 5.1, 0)
		leaf.rotation_degrees = Vector3(28, ang, 0)
		tree.add_child(leaf)
		_make_box(leaf, Vector3(0.45, 0.10, 2.4), Vector3(0, 0, 1.1), m_leaf, false)

func _build_mirage_architecture() -> void:
	var map: Node3D = Node3D.new()
	map.name = "MirageArchitecture"
	add_child(map)

	var sand_floor: Color = Color(0.60, 0.52, 0.39)
	var wall_sand: Color = Color(0.74, 0.64, 0.49)
	var wall_ochre: Color = Color(0.66, 0.53, 0.36)
	var trim_terracotta: Color = Color(0.56, 0.33, 0.22)
	var wood_crate: Color = Color(0.46, 0.29, 0.14)
	var wood_dark: Color = Color(0.32, 0.20, 0.10)
	var stone_block: Color = Color(0.44, 0.42, 0.39)

	_make_box(map, Vector3(54.0, 1.0, 74.0), Vector3(0.0, -0.5, -2.0), sand_floor)

	_make_box(map, Vector3(54.0, 8.5, 1.2), Vector3(0.0, 4.25, 34.6), wall_sand)
	_make_box(map, Vector3(54.0, 0.4, 1.6), Vector3(0.0, 8.6, 34.6), trim_terracotta)

	_make_box(map, Vector3(54.0, 8.5, 1.2), Vector3(0.0, 4.25, -38.6), wall_sand)
	_make_box(map, Vector3(54.0, 0.4, 1.6), Vector3(0.0, 8.6, -38.6), trim_terracotta)

	_make_box(map, Vector3(1.2, 8.5, 72.0), Vector3(-26.6, 4.25, -2.0), wall_sand)
	_make_box(map, Vector3(1.2, 8.5, 72.0), Vector3(26.6, 4.25, -2.0), wall_sand)

	# Апартаменты и балкон слева
	_make_box(map, Vector3(7.0, 3.2, 24.0), Vector3(-21.5, 1.6, 2.0), wall_ochre)
	_make_box(map, Vector3(8.5, 0.35, 26.0), Vector3(-20.8, 3.35, 1.0), trim_terracotta)
	_make_box(map, Vector3(0.35, 1.0, 26.0), Vector3(-16.7, 4.0, 1.0), wood_dark)
	var ramp: StaticBody3D = _make_box(map, Vector3(3.4, 0.35, 8.2), Vector3(-21.5, 1.65, 17.5), wood_crate)
	ramp.rotation_degrees.x = 24.0
	for pz in [-10.0, -2.0, 6.0]:
		_make_box(map, Vector3(0.45, 3.2, 0.45), Vector3(-16.8, 5.0, pz), wall_sand)
	_make_box(map, Vector3(8.5, 0.4, 24.0), Vector3(-20.8, 6.7, -1.0), wood_dark)

	# Центральный дворик и здание Mid
	_make_box(map, Vector3(11.0, 6.8, 12.0), Vector3(-5.5, 3.4, 5.0), wall_sand)
	_make_box(map, Vector3(11.4, 0.4, 12.4), Vector3(-5.5, 7.0, 5.0), trim_terracotta)
	_build_arch_gate(map, Vector3(-13.8, 0.0, 5.0), 5.6, 4.4, 1.4, 0.0, wall_ochre, trim_terracotta)

	# Правое здание Palace / Яма
	_make_box(map, Vector3(7.5, 6.4, 22.0), Vector3(21.5, 3.2, 3.0), wall_ochre)
	_make_box(map, Vector3(7.9, 0.4, 22.4), Vector3(21.5, 6.6, 3.0), trim_terracotta)
	_build_arch_gate(map, Vector3(13.8, 0.0, 3.0), 5.6, 4.4, 1.4, 0.0, wall_sand, trim_terracotta)

	# Точка закладки бомбы PLANT A
	var lbl_a: Label3D = Label3D.new()
	lbl_a.text = "PLANT A"
	lbl_a.font_size = 84
	lbl_a.outline_size = 14
	lbl_a.modulate = Color(1.0, 0.25, 0.20)
	lbl_a.position = site_a_pos + Vector3(0.0, 3.1, 0.0)
	lbl_a.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	map.add_child(lbl_a)

	# Укрытия на точке A
	_make_box(map, Vector3(2.4, 1.5, 2.4), site_a_pos + Vector3(-3.8, 0.75, -2.5), wood_crate)
	_make_box(map, Vector3(2.2, 1.5, 2.2), site_a_pos + Vector3(-3.8, 2.25, -2.5), wood_dark)
	_make_box(map, Vector3(1.9, 1.4, 1.9), site_a_pos + Vector3(3.2, 0.7, -1.8), wood_crate)
	_make_box(map, Vector3(4.2, 1.35, 1.1), site_a_pos + Vector3(0.0, 0.675, -6.5), stone_block)
	_make_box(map, Vector3(2.6, 2.4, 2.6), site_a_pos + Vector3(8.5, 1.2, -5.5), wall_sand)

	# Укрытия в центре и на спавнах
	_make_box(map, Vector3(3.2, 1.35, 1.8), Vector3(4.5, 0.675, 13.0), wood_crate)
	_make_box(map, Vector3(2.8, 1.25, 1.6), Vector3(-4.0, 0.625, 16.5), stone_block)
	_make_box(map, Vector3(4.5, 1.5, 1.2), Vector3(0.0, 0.75, -26.5), stone_block)

	_build_arch_gate(map, Vector3(0.0, 0.0, -32.5), 7.5, 4.8, 1.4, 0.0, wall_ochre, trim_terracotta)

	_build_palm_tree(map, Vector3(9.5, 0.0, 21.0))
	_build_palm_tree(map, Vector3(-11.0, 0.0, -14.0))
	_build_palm_tree(map, Vector3(12.5, 0.0, -28.0))

	# Модель бомбы C4
	c4_world_node = Node3D.new()
	c4_world_node.visible = false
	add_child(c4_world_node)

	var c4_box: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.32, 0.10, 0.22)
	var mat_c4: StandardMaterial3D = StandardMaterial3D.new()
	mat_c4.albedo_color = Color(0.18, 0.20, 0.16)
	mat_c4.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	bm.material = mat_c4
	c4_box.mesh = bm
	c4_world_node.add_child(c4_box)

	var led_mi: MeshInstance3D = MeshInstance3D.new()
	var led_sph: SphereMesh = SphereMesh.new()
	led_sph.radius = 0.035
	led_sph.height = 0.07
	c4_led_mat = StandardMaterial3D.new()
	c4_led_mat.albedo_color = Color(1.0, 0.15, 0.15)
	c4_led_mat.emission_enabled = true
	c4_led_mat.emission = Color(1.0, 0.1, 0.1)
	c4_led_mat.emission_energy_multiplier = 0.0
	led_sph.material = c4_led_mat
	led_mi.mesh = led_sph
	led_mi.position = Vector3(0.0, 0.07, 0.0)
	c4_world_node.add_child(led_mi)

# ==============================================================================
# 2. ЛОКАЛЬНЫЙ ИГРОК И ОНЛАЙН-АКТОРЫ ДРУГИХ ИГРОКОВ
# ==============================================================================
func _make_mat(col: Color, rough: float = 0.75, metal: float = 0.10) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m

func _add_part(parent: Node3D, mesh_res: Mesh, pos: Vector3, rot_deg: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)

func _build_player() -> void:
	player_body = CharacterBody3D.new()
	player_body.name = "LocalPlayer"
	add_child(player_body)

	player_col = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.65
	player_col.shape = cap
	player_body.add_child(player_col)

	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.58, 0.0)
	player_body.add_child(head_pivot)

	camera = Camera3D.new()
	camera.fov = base_fov
	camera.near = 0.12
	camera.current = true
	head_pivot.add_child(camera)

	gun_pivot = Node3D.new()
	camera.add_child(gun_pivot)

	muzzle_flash = OmniLight3D.new()
	muzzle_flash.position = Vector3(0.0, 0.04, -0.55)
	muzzle_flash.light_color = Color(1.0, 0.78, 0.35)
	muzzle_flash.light_energy = 0.0
	muzzle_flash.omni_range = 3.0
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
	ammo_reserve = int(weapons_db[w_name]["reserve"])
	is_reloading = false
	_set_scope(false)
	_apply_viewmodel_transform()
	_rebuild_first_person_gun()
	if scope_btn_ref != null:
		scope_btn_ref.visible = (w_name == "AWP")
	_update_hud_labels()

func _rebuild_first_person_gun() -> void:
	if gun_pivot == null:
		return
	for c in gun_pivot.get_children():
		if c != muzzle_flash:
			c.queue_free()

	var skin_col: Color = SKIN_COLORS.get(current_skin, Color(0.24, 0.25, 0.27))
	var m_body: StandardMaterial3D = _make_mat(skin_col, 0.45, 0.35)
	var m_dark: StandardMaterial3D = _make_mat(Color(0.11, 0.11, 0.12), 0.45, 0.50)
	var m_sleeve: StandardMaterial3D = _make_mat(Color(0.55, 0.41, 0.25) if player_side == "T" else Color(0.14, 0.21, 0.34), 0.85, 0.02)
	var m_glove: StandardMaterial3D = _make_mat(Color(0.12, 0.12, 0.13), 0.55, 0.10)

	var r_arm: CapsuleMesh = CapsuleMesh.new()
	r_arm.radius = 0.038
	r_arm.height = 0.32
	_add_part(gun_pivot, r_arm, Vector3(0.05, -0.13, 0.16), Vector3(72, -16, 0), m_sleeve)

	var l_arm: CapsuleMesh = CapsuleMesh.new()
	l_arm.radius = 0.038
	l_arm.height = 0.38
	_add_part(gun_pivot, l_arm, Vector3(-0.12, -0.11, -0.02), Vector3(78, 28, 0), m_sleeve)

	var glove_box: BoxMesh = BoxMesh.new()
	glove_box.size = Vector3(0.055, 0.055, 0.075)
	_add_part(gun_pivot, glove_box, Vector3(0.0, -0.06, 0.05), Vector3.ZERO, m_glove)
	_add_part(gun_pivot, glove_box, Vector3(-0.02, -0.04, -0.16), Vector3.ZERO, m_glove)

	var body_box: BoxMesh = BoxMesh.new()
	var barrel_cyl: CylinderMesh = CylinderMesh.new()
	var mag_box: BoxMesh = BoxMesh.new()

	if current_weapon == "AWP":
		body_box.size = Vector3(0.054, 0.088, 0.58)
		_add_part(gun_pivot, body_box, Vector3(0, 0, -0.10), Vector3.ZERO, m_body)
		barrel_cyl.top_radius = 0.013
		barrel_cyl.bottom_radius = 0.014
		barrel_cyl.height = 0.42
		_add_part(gun_pivot, barrel_cyl, Vector3(0, 0.018, -0.56), Vector3(90, 0, 0), m_dark)
	elif current_weapon in ["Glock-18", "USP-S", "Desert Eagle"]:
		body_box.size = Vector3(0.038, 0.064, 0.22)
		_add_part(gun_pivot, body_box, Vector3(0, 0.015, -0.06), Vector3.ZERO, m_body)
	else:
		body_box.size = Vector3(0.048, 0.082, 0.44)
		_add_part(gun_pivot, body_box, Vector3(0, 0, -0.08), Vector3.ZERO, m_body)
		barrel_cyl.top_radius = 0.011
		barrel_cyl.bottom_radius = 0.011
		barrel_cyl.height = 0.28
		_add_part(gun_pivot, barrel_cyl, Vector3(0, 0.014, -0.44), Vector3(90, 0, 0), m_dark)
		mag_box.size = Vector3(0.038, 0.16, 0.072)
		_add_part(gun_pivot, mag_box, Vector3(0, -0.09, -0.14), Vector3(-16, 0, 0), m_dark)

func _create_operative_avatar(actor_name: String, label_text: String, side_str: String, start_pos: Vector3) -> CharacterBody3D:
	var body: CharacterBody3D = CharacterBody3D.new()
	body.name = actor_name
	body.position = start_pos
	remote_actors_root.add_child(body)

	var b_col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.12
	b_col.shape = cap
	b_col.position = Vector3(0.0, 0.62, 0.0)
	b_col.set_meta("is_head", false)
	body.add_child(b_col)

	var h_col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.17
	h_col.shape = sph
	h_col.position = Vector3(0.0, 1.46, 0.0)
	h_col.set_meta("is_head", true)
	body.add_child(h_col)

	var is_ct: bool = (side_str == "CT")
	var m_s: StandardMaterial3D = _make_mat(Color(0.14, 0.21, 0.34) if is_ct else Color(0.56, 0.42, 0.26), 0.85, 0.02)
	var m_h: StandardMaterial3D = _make_mat(Color(0.13, 0.15, 0.18) if is_ct else Color(0.76, 0.58, 0.44), 0.60, 0.02)

	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.22
	torso.height = 1.15
	_add_part(body, torso, Vector3(0.0, 0.65, 0.0), Vector3.ZERO, m_s)

	var head_m: SphereMesh = SphereMesh.new()
	head_m.radius = 0.15
	head_m.height = 0.30
	_add_part(body, head_m, Vector3(0.0, 1.46, 0.0), Vector3.ZERO, m_h)

	var nick_lbl: Label3D = Label3D.new()
	nick_lbl.text = "%s [%s]" % [label_text, side_str]
	nick_lbl.font_size = 42
	nick_lbl.outline_size = 8
	nick_lbl.modulate = Color(0.35, 0.85, 1.0) if is_ct else Color(1.0, 0.75, 0.25)
	nick_lbl.position = Vector3(0.0, 1.85, 0.0)
	nick_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	body.add_child(nick_lbl)

	return body

func _sync_online_roster_actors() -> void:
	var net: Node = get_node_or_null("/root/Network")
	if net == null:
		return

	var my_peer_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var roster: Dictionary = net.connected_players

	# Удаляем вышедших игроков
	var to_remove: Array[int] = []
	for pid_key in remote_players_map.keys():
		var pid: int = int(pid_key)
		if not roster.has(pid):
			var entry: Dictionary = remote_players_map[pid]
			if is_instance_valid(entry["node"]):
				entry["node"].queue_free()
			to_remove.append(pid)
	for rid in to_remove:
		remote_players_map.erase(rid)

	# Создаём 3D-оперативников для новых подключившихся игроков
	for pid_key in roster.keys():
		var pid: int = int(pid_key)
		if pid == my_peer_id:
			continue
		if not remote_players_map.has(pid):
			var p_info: Dictionary = roster[pid]
			var p_side: String = str(p_info.get("side", "CT"))
			var p_name: String = str(p_info.get("name", "Player"))
			var sp_pos: Vector3 = spawn_ct_pos if p_side == "CT" else spawn_t_pos
			var node: CharacterBody3D = _create_operative_avatar("OnlinePeer_%d" % pid, p_name, p_side, sp_pos)
			node.set_meta("peer_id", pid)
			remote_players_map[pid] = {
				"node": node,
				"hp": 100,
				"side": p_side,
				"name": p_name,
				"target_pos": sp_pos,
				"target_yaw": 0.0,
				"alive": true
			}

	# Если онлайн-игроков > 1 — убираем одиночного тестового манекена
	if remote_players_map.size() > 0:
		for td in test_defenders:
			if is_instance_valid(td["node"]):
				td["node"].queue_free()
		test_defenders.clear()

	if online_count_lbl != null:
		var total_online: int = maxi(1, roster.size())
		online_count_lbl.text = "ОНЛАЙН: %d" % total_online

func _spawn_round_actors() -> void:
	_sync_online_roster_actors()

	# Сбрасываем HP и позиции всех реальных онлайн-игроков в новом раунде
	for pid_key in remote_players_map.keys():
		var entry: Dictionary = remote_players_map[pid_key]
		entry["hp"] = 100
		entry["alive"] = true
		var n: CharacterBody3D = entry["node"]
		if is_instance_valid(n):
			n.visible = true
			var sp: Vector3 = spawn_ct_pos if str(entry["side"]) == "CT" else spawn_t_pos
			n.global_position = sp
			entry["target_pos"] = sp

	# Одиночный тестовый защитник только пока ты один в лобби/комнате
	for td in test_defenders:
		if is_instance_valid(td["node"]):
			td["node"].queue_free()
	test_defenders.clear()

	if remote_players_map.is_empty():
		var enemy_side: String = "CT" if player_side == "T" else "T"
		var pos: Vector3 = site_a_pos + Vector3(0.0, 0.02, -4.5)
		var def_node: CharacterBody3D = _create_operative_avatar("TestDefender_0", "БОТ-ТЕСТ", enemy_side, pos)
		test_defenders.append({"node": def_node, "hp": 100})
# ==============================================================================
# COUNTER MINE — ОНЛАЙН-КАРТА MIRAGE (ЗАКЛАДКА БОМБЫ НА ТОЧКЕ A) — ЧАСТЬ 2 ИЗ 2
# ==============================================================================

# ==============================================================================
# 3. ЛОГИКА РАУНДОВ, ЭКОНОМИКИ И БОМБЫ C4 (ТОЛЬКО ТОЧКА A)
# ==============================================================================
func _start_new_round(is_first_round: bool = false) -> void:
	round_ended = false
	round_time_left = 105.0
	buy_time_left = 20.0
	c4_planted = false
	c4_timer = 40.0
	plant_progress = 0.0
	defuse_progress = 0.0
	is_planting = false
	is_defusing = false
	player_hp = 100
	is_local_dead = false
	has_c4 = (player_side == "T")

	if c4_world_node != null:
		c4_world_node.visible = false
	if c4_led_mat != null:
		c4_led_mat.emission_energy_multiplier = 0.0

	if is_first_round:
		player_money = 800
		player_armor = 0
		has_helmet = false
		has_defuse_kit = false
		var start_pistol: String = "Glock-18" if player_side == "T" else "USP-S"
		_equip_weapon(start_pistol)
	else:
		ammo_in_mag = int(weapons_db[current_weapon]["mag"])
		ammo_reserve = int(weapons_db[current_weapon]["reserve"])

	if player_side == "T":
		player_body.global_position = spawn_t_pos
		target_yaw = 0.0
	else:
		player_body.global_position = spawn_ct_pos
		target_yaw = 180.0
	target_pitch = 0.0
	player_body.rotation_degrees.y = target_yaw
	gun_pivot.visible = true

	_spawn_round_actors()
	_show_banner("РАУНД %d  —  %s" % [round_num, "ЗАЛОЖИТЕ БОМБУ НА ТОЧКЕ A" if player_side == "T" else "ЗАЩИЩАЙТЕ ТОЧКУ A"], 2.8)
	_update_hud_labels()

func _finish_round(winner_side: String, reason: String) -> void:
	if round_ended:
		return
	round_ended = true

	if winner_side == "T":
		score_t += 1
	else:
		score_ct += 1

	if winner_side == player_side:
		player_money = mini(16000, player_money + 3250)
		_show_banner("ПОБЕДА В РАУНДЕ! (%s)  +$3250" % reason, 3.2)
	else:
		player_money = mini(16000, player_money + 1900)
		_show_banner("РАУНД ПРОИГРАН (%s)  +$1900" % reason, 3.2)

	_update_hud_labels()
	await get_tree().create_timer(3.5).timeout
	if not is_instance_valid(self):
		return

	if score_t >= 7 or score_ct >= 7:
		_finish_match()
		return

	round_num += 1
	if round_num == 7:
		player_side = "CT" if player_side == "T" else "T"
		var tmp_score: int = score_t
		score_t = score_ct
		score_ct = tmp_score
		_start_new_round(true)
	else:
		_start_new_round(false)

func _finish_match() -> void:
	var won: bool = (score_t > score_ct and player_side == "T") or (score_ct > score_t and player_side == "CT")
	var rating_delta: int = 265 if won else -145
	_show_banner("МАТЧ ЗАВЕРШЁН!  %s (%+d PREMIER)" % ["ПОБЕДА" if won else "ПОРАЖЕНИЕ", rating_delta], 3.5)

	if cfg.load(PROFILE_PATH) == OK:
		var old_rating: int = int(cfg.get_value("profile", "premier_rating", 1000))
		var old_kills: int = int(cfg.get_value("profile", "kills", 148))
		var old_deaths: int = int(cfg.get_value("profile", "deaths", 92))
		var old_hs: int = int(cfg.get_value("profile", "headshots", 64))
		cfg.set_value("profile", "premier_rating", maxi(1000, old_rating + rating_delta))
		cfg.set_value("profile", "kills", old_kills + kills_count)
		cfg.set_value("profile", "deaths", old_deaths + deaths_count)
		cfg.set_value("profile", "headshots", old_hs + headshots_count)
		cfg.save(PROFILE_PATH)

	await get_tree().create_timer(3.8).timeout
	if is_instance_valid(self):
		_exit_to_lobby()

# ==============================================================================
# 4. ИГРОВОЙ ЦИКЛ, БОМБА C4 И СЕТЕВЫЕ RPC В РЕАЛЬНОМ ВРЕМЕНИ
# ==============================================================================
func _physics_process(delta: float) -> void:
	_interpolate_remote_players(delta)

	if pause_overlay != null and pause_overlay.visible:
		return

	_process_round_and_c4_timers(delta)
	if not is_local_dead:
		_process_player_movement(delta)
		_process_camera_look(delta)
		_process_weapon_timers(delta)
		_sync_network_transform()

func _interpolate_remote_players(delta: float) -> void:
	for pid_key in remote_players_map.keys():
		var entry: Dictionary = remote_players_map[pid_key]
		var n: CharacterBody3D = entry["node"]
		if is_instance_valid(n) and bool(entry["alive"]):
			n.global_position = n.global_position.lerp(entry["target_pos"], clampf(delta * 14.0, 0.0, 1.0))
			n.rotation.y = lerp_angle(n.rotation.y, float(entry["target_yaw"]), clampf(delta * 14.0, 0.0, 1.0))

func _process_round_and_c4_timers(delta: float) -> void:
	if buy_time_left > 0.0:
		buy_time_left = maxf(0.0, buy_time_left - delta)

	if round_ended:
		return

	if not c4_planted:
		round_time_left -= delta
		if round_time_left <= 0.0:
			round_time_left = 0.0
			_finish_round("CT", "ВРЕМЯ РАУНДА ВЫШЛО")
			return
	else:
		c4_timer -= delta
		c4_beep_accum += delta
		var beep_interval: float = clampf(c4_timer / 40.0, 0.14, 1.0)
		if c4_beep_accum >= beep_interval:
			c4_beep_accum = 0.0
			if c4_led_mat != null:
				c4_led_mat.emission_energy_multiplier = 3.5
		elif c4_led_mat != null:
			c4_led_mat.emission_energy_multiplier = lerpf(c4_led_mat.emission_energy_multiplier, 0.0, delta * 14.0)

		if c4_timer <= 0.0:
			c4_timer = 0.0
			_finish_round("T", "БОМБА C4 ВЗОРВАЛАСЬ")
			return

	if is_local_dead:
		action_c4_btn.visible = false
		c4_progress_bar.visible = false
		_update_top_timer_ui()
		return

	var at_site_a: bool = _is_player_at_site_a()
	if player_side == "T" and has_c4 and not c4_planted and at_site_a:
		action_c4_btn.visible = true
		action_c4_btn.text = "ЗАЛОЖИТЬ C4 [A]"
	elif player_side == "CT" and c4_planted and player_body.global_position.distance_to(c4_world_node.global_position) <= 3.5:
		action_c4_btn.visible = true
		action_c4_btn.text = "РАЗМИНИРОВАТЬ C4"
	else:
		action_c4_btn.visible = false
		is_planting = false
		is_defusing = false
		plant_progress = 0.0
		defuse_progress = 0.0

	if is_planting and at_site_a:
		plant_progress += delta
		c4_progress_bar.visible = true
		c4_progress_bar.value = (plant_progress / 3.0) * 100.0
		if plant_progress >= 3.0:
			is_planting = false
			c4_progress_bar.visible = false
			_plant_c4_at(player_body.global_position)
	elif is_defusing and c4_planted:
		var need_sec: float = 5.0 if has_defuse_kit else 10.0
		defuse_progress += delta
		c4_progress_bar.visible = true
		c4_progress_bar.value = (defuse_progress / need_sec) * 100.0
		if defuse_progress >= need_sec:
			is_defusing = false
			c4_progress_bar.visible = false
			_defuse_c4()
	else:
		c4_progress_bar.visible = false

	_update_top_timer_ui()

func _is_player_at_site_a() -> bool:
	var p: Vector3 = player_body.global_position
	return Vector2(p.x - site_a_pos.x, p.z - site_a_pos.z).length() <= 4.6

func _plant_c4_at(world_pos: Vector3) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		rpc("_rpc_on_c4_planted", world_pos)
	_rpc_on_c4_planted(world_pos)

@rpc("any_peer", "reliable")
func _rpc_on_c4_planted(world_pos: Vector3) -> void:
	c4_planted = true
	c4_timer = 40.0
	has_c4 = false
	if c4_world_node != null:
		c4_world_node.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
		c4_world_node.visible = true
	_show_banner("БОМБА ЗАЛОЖЕНА НА ТОЧКЕ A!", 2.5)

func _defuse_c4() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		rpc("_rpc_on_c4_defused")
	_rpc_on_c4_defused()

@rpc("any_peer", "reliable")
func _rpc_on_c4_defused() -> void:
	c4_planted = false
	if c4_world_node != null:
		c4_world_node.visible = false
	_finish_round("CT", "БОМБА ОБЕЗВРЕЖЕНА")

func _sync_network_transform() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		rpc("_rpc_sync_player_state", player_body.global_position, player_body.rotation.y)

@rpc("any_peer", "unreliable_ordered")
func _rpc_sync_player_state(pos: Vector3, yaw: float) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if remote_players_map.has(sender_id):
		remote_players_map[sender_id]["target_pos"] = pos
		remote_players_map[sender_id]["target_yaw"] = yaw

@rpc("any_peer", "reliable")
func _rpc_apply_network_damage(target_peer_id: int, dmg: int, is_head: bool) -> void:
	var my_peer_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	if target_peer_id == my_peer_id:
		if is_local_dead or round_ended:
			return
		var actual_dmg: int = dmg
		if player_armor > 0 and not is_head:
			actual_dmg = int(float(dmg) * 0.72)
			player_armor = maxi(0, player_armor - 12)
		player_hp = maxi(0, player_hp - actual_dmg)
		_update_hud_labels()
		if player_hp <= 0:
			is_local_dead = true
			deaths_count += 1
			gun_pivot.visible = false
			_set_scope(false)
			_show_banner("ВЫ ПОГИБЛИ! ОЖИДАЙТЕ СЛЕДУЮЩИЙ РАУНД", 3.0)
			if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
				rpc("_rpc_notify_player_died", my_peer_id)
	elif remote_players_map.has(target_peer_id):
		remote_players_map[target_peer_id]["hp"] = maxi(0, int(remote_players_map[target_peer_id]["hp"]) - dmg)

@rpc("any_peer", "reliable")
func _rpc_notify_player_died(dead_peer_id: int) -> void:
	if remote_players_map.has(dead_peer_id):
		remote_players_map[dead_peer_id]["alive"] = false
		remote_players_map[dead_peer_id]["hp"] = 0
		var n: CharacterBody3D = remote_players_map[dead_peer_id]["node"]
		if is_instance_valid(n):
			n.visible = false

	# Проверка окончания раунда, если все противники повержены
	var alive_t: int = (1 if (player_side == "T" and not is_local_dead) else 0)
	var alive_ct: int = (1 if (player_side == "CT" and not is_local_dead) else 0)
	for pid_key in remote_players_map.keys():
		var e: Dictionary = remote_players_map[pid_key]
		if bool(e["alive"]):
			if str(e["side"]) == "T":
				alive_t += 1
			else:
				alive_ct += 1

	if alive_ct == 0 and alive_t > 0:
		_finish_round("T", "ВСЕ СПЕЦНАЗОВЦЫ УНИЧТОЖЕНЫ")
	elif alive_t == 0 and alive_ct > 0 and not c4_planted:
		_finish_round("CT", "ВСЕ ТЕРРОРИСТЫ УНИЧТОЖЕНЫ")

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

	var target_gun_pos: Vector3 = gun_base_pos
	if is_reloading:
		target_gun_pos.y -= 0.24
	gun_pivot.position = gun_pivot.position.lerp(target_gun_pos, delta * 12.0)
	muzzle_flash.light_energy = lerpf(muzzle_flash.light_energy, 0.0, delta * 28.0)

func _process_camera_look(delta: float) -> void:
	if gyro_enabled:
		var gyro: Vector3 = Input.get_gyroscope()
		var g_mult: float = (0.35 if is_scoped else 1.0) * gyro_sens * 22.0 * delta
		target_yaw += gyro.y * g_mult
		target_pitch = clampf(target_pitch + gyro.x * g_mult, -85.0, 85.0)

	if camera_smoothing > 0.005:
		var weight: float = clampf(delta / maxf(camera_smoothing * 0.25, 0.016), 0.05, 1.0)
		player_body.rotation_degrees.y = lerpf(player_body.rotation_degrees.y, target_yaw, weight)
		head_pivot.rotation_degrees.x = lerpf(head_pivot.rotation_degrees.x, target_pitch, weight)
	else:
		player_body.rotation_degrees.y = target_yaw
		head_pivot.rotation_degrees.x = target_pitch

func _process_weapon_timers(delta: float) -> void:
	if fps_lbl != null:
		fps_lbl.visible = show_fps_ping
		if show_fps_ping:
			var fps: int = Engine.get_frames_per_second()
			fps_lbl.text = "FPS: %d  |  PING: 22 мс" % fps

	if fire_cooldown > 0.0:
		fire_cooldown -= delta

	if hitmarker_timer > 0.0:
		hitmarker_timer -= delta
		if hitmarker_timer <= 0.0:
			hitmarker_lbl.visible = false

	if is_firing_held and bool(weapons_db[current_weapon]["auto"]) and fire_cooldown <= 0.0:
		_fire_shot()

func _fire_shot() -> void:
	if is_local_dead or is_reloading or fire_cooldown > 0.0:
		return
	if ammo_in_mag <= 0:
		if auto_reload and ammo_reserve > 0:
			_reload_weapon()
		return

	var w: Dictionary = weapons_db[current_weapon]
	fire_cooldown = 60.0 / float(w["rpm"])
	ammo_in_mag -= 1
	_update_hud_labels()

	if ammo_in_mag <= 0 and auto_reload and ammo_reserve > 0:
		_reload_weapon()

	gun_pivot.position.z = gun_base_pos.z + 0.09
	muzzle_flash.light_energy = 3.2
	var kick: float = float(w["recoil"])
	target_pitch = clampf(target_pitch + kick * 0.85, -85.0, 85.0)
	target_yaw += randf_range(-kick * 0.35, kick * 0.35)

	var from: Vector3 = camera.global_position
	var to: Vector3 = from - camera.global_transform.basis.z * 140.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player_body.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)

	if hit.is_empty():
		return

	var collider: Object = hit["collider"]
	if collider is CharacterBody3D:
		var target_body: CharacterBody3D = collider as CharacterBody3D
		var shape_idx: int = int(hit["shape"])
		var owner_id: int = target_body.shape_find_owner(shape_idx)
		var shape_owner: Object = target_body.shape_owner_get_owner(owner_id)
		var is_head: bool = false
		if shape_owner != null and shape_owner.has_meta("is_head"):
			is_head = bool(shape_owner.get_meta("is_head"))
		var dmg: int = int(w["dmg_head"]) if is_head else int(w["dmg_body"])

		# 1. Попадание в реального онлайн-игрока
		if target_body.name.begins_with("OnlinePeer_") and target_body.has_meta("peer_id"):
			var target_pid: int = int(target_body.get_meta("peer_id"))
			if remote_players_map.has(target_pid) and bool(remote_players_map[target_pid]["alive"]):
				# Не наносим урон союзникам своей команды
				if str(remote_players_map[target_pid]["side"]) == player_side:
					return
				hitmarker_lbl.visible = true
				hitmarker_lbl.modulate = Color(1.0, 0.2, 0.2) if is_head else Color(1.0, 1.0, 1.0)
				hitmarker_timer = 0.14
				remote_players_map[target_pid]["hp"] = int(remote_players_map[target_pid]["hp"]) - dmg
				rpc("_rpc_apply_network_damage", target_pid, dmg, is_head)
				if int(remote_players_map[target_pid]["hp"]) <= 0:
					kills_count += 1
					if is_head:
						headshots_count += 1
					player_money = mini(16000, player_money + 300)
					_update_hud_labels()
			return

		# 2. Попадание в одиночного тестового защитника (когда игрок один без сети)
		if target_body.name.begins_with("TestDefender_"):
			for actor in test_defenders:
				if actor["node"] == target_body:
					actor["hp"] = int(actor["hp"]) - dmg
					hitmarker_lbl.visible = true
					hitmarker_lbl.modulate = Color(1.0, 0.2, 0.2) if is_head else Color(1.0, 1.0, 1.0)
					hitmarker_timer = 0.14
					if int(actor["hp"]) <= 0:
						kills_count += 1
						if is_head:
							headshots_count += 1
						player_money = mini(16000, player_money + 300)
						target_body.queue_free()
						test_defenders.erase(actor)
						_update_hud_labels()
						if test_defenders.is_empty() and not c4_planted:
							_finish_round(player_side, "ВСЕ ПРОТИВНИКИ УНИЧТОЖЕНЫ")
					break

func _reload_weapon() -> void:
	if is_local_dead or is_reloading or ammo_reserve <= 0:
		return
	var max_mag: int = int(weapons_db[current_weapon]["mag"])
	if ammo_in_mag >= max_mag:
		return
	is_reloading = true
	_set_scope(false)
	ammo_main_lbl.text = "..."
	await get_tree().create_timer(1.1).timeout
	if is_instance_valid(self):
		var need: int = max_mag - ammo_in_mag
		var take: int = mini(need, ammo_reserve)
		ammo_in_mag += take
		ammo_reserve -= take
		is_reloading = false
		_update_hud_labels()

func _set_scope(enable: bool) -> void:
	if current_weapon != "AWP":
		enable = false
	is_scoped = enable
	camera.fov = 24.0 if is_scoped else base_fov
	gun_pivot.visible = not is_scoped and not is_local_dead
	if scope_overlay != null:
		scope_overlay.visible = is_scoped

# ==============================================================================
# 5. ИНТЕРФЕЙС РЕЖИМА «ЗАКЛАДКА БОМБЫ» И МАГАЗИН ЗАКУПКИ ($)
# ==============================================================================
func _style_box(bg: Color, border: Color = Color(1, 1, 1, 0.2), radius: int = 10, bw: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func _build_bomb_mode_hud() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "BombModeHUD"
	add_child(ui_layer)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	crosshair_ctrl = Control.new()
	crosshair_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	crosshair_ctrl.offset_left = -60
	crosshair_ctrl.offset_top = -60
	crosshair_ctrl.offset_right = 60
	crosshair_ctrl.offset_bottom = 60
	crosshair_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_ctrl.draw.connect(_draw_custom_crosshair)
	hud_root.add_child(crosshair_ctrl)

	hitmarker_lbl = Label.new()
	hitmarker_lbl.text = "X"
	hitmarker_lbl.visible = false
	hitmarker_lbl.add_theme_font_size_override("font_size", 28)
	hitmarker_lbl.set_anchors_preset(Control.PRESET_CENTER)
	hitmarker_lbl.offset_left = -10
	hitmarker_lbl.offset_top = -18
	hud_root.add_child(hitmarker_lbl)

	scope_overlay = ColorRect.new()
	scope_overlay.visible = false
	scope_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_overlay.color = Color(0.0, 0.0, 0.0, 0.35)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(scope_overlay)

	var top_score_panel: PanelContainer = PanelContainer.new()
	top_score_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_score_panel.offset_left = -150
	top_score_panel.offset_right = 150
	top_score_panel.offset_top = 12
	top_score_panel.offset_bottom = 62
	top_score_panel.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.08, 0.12, 0.80), Color(1, 1, 1, 0.25), 10))
	hud_root.add_child(top_score_panel)

	var score_hbox: HBoxContainer = HBoxContainer.new()
	score_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	score_hbox.add_theme_constant_override("separation", 18)
	top_score_panel.add_child(score_hbox)

	score_t_lbl = Label.new()
	score_t_lbl.text = "T: 0"
	score_t_lbl.add_theme_font_size_override("font_size", 21)
	score_t_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.20))
	score_hbox.add_child(score_t_lbl)

	timer_lbl = Label.new()
	timer_lbl.text = "01:45"
	timer_lbl.add_theme_font_size_override("font_size", 22)
	timer_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	score_hbox.add_child(timer_lbl)

	score_ct_lbl = Label.new()
	score_ct_lbl.text = "CT: 0"
	score_ct_lbl.add_theme_font_size_override("font_size", 21)
	score_ct_lbl.add_theme_color_override("font_color", Color(0.35, 0.80, 1.0))
	score_hbox.add_child(score_ct_lbl)

	var pause_btn: Button = Button.new()
	pause_btn.text = "||"
	pause_btn.position = Vector2(20, 16)
	pause_btn.size = Vector2(54, 54)
	pause_btn.add_theme_stylebox_override("normal", _style_box(Color(0.1, 0.13, 0.17, 0.75), Color(1, 1, 1, 0.25), 10))
	pause_btn.pressed.connect(func(): pause_overlay.visible = true)
	ui_layer.add_child(pause_btn)

	var buy_btn: Button = Button.new()
	buy_btn.text = "МАГАЗИН ($)"
	buy_btn.position = Vector2(86, 16)
	buy_btn.size = Vector2(150, 54)
	buy_btn.add_theme_font_size_override("font_size", 17)
	buy_btn.add_theme_stylebox_override("normal", _style_box(Color(0.14, 0.58, 0.26, 0.90), Color(0.45, 1.0, 0.55, 0.7), 10))
	buy_btn.pressed.connect(func(): buy_menu_overlay.visible = not buy_menu_overlay.visible)
	ui_layer.add_child(buy_btn)

	money_lbl = Label.new()
	money_lbl.position = Vector2(22, 80)
	money_lbl.add_theme_font_size_override("font_size", 24)
	money_lbl.add_theme_color_override("font_color", Color(0.35, 0.95, 0.45))
	hud_root.add_child(money_lbl)

	online_count_lbl = Label.new()
	online_count_lbl.position = Vector2(22, 114)
	online_count_lbl.text = "ОНЛАЙН: 1"
	online_count_lbl.add_theme_font_size_override("font_size", 16)
	online_count_lbl.add_theme_color_override("font_color", Color(0.4, 0.88, 1.0))
	hud_root.add_child(online_count_lbl)

	fps_lbl = Label.new()
	fps_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_lbl.offset_left = -520
	fps_lbl.offset_top = 18
	fps_lbl.offset_right = -240
	fps_lbl.offset_bottom = 44
	fps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_lbl.add_theme_font_size_override("font_size", 15)
	fps_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	hud_root.add_child(fps_lbl)

	banner_lbl = Label.new()
	banner_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_lbl.offset_left = -320
	banner_lbl.offset_right = 320
	banner_lbl.offset_top = 80
	banner_lbl.offset_bottom = 122
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_lbl.add_theme_font_size_override("font_size", 22)
	banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	hud_root.add_child(banner_lbl)

	action_c4_btn = Button.new()
	action_c4_btn.visible = false
	action_c4_btn.set_anchors_preset(Control.PRESET_CENTER)
	action_c4_btn.offset_left = -130
	action_c4_btn.offset_right = 130
	action_c4_btn.offset_top = 75
	action_c4_btn.offset_bottom = 138
	action_c4_btn.add_theme_font_size_override("font_size", 19)
	action_c4_btn.add_theme_stylebox_override("normal", _style_box(Color(0.88, 0.22, 0.16, 0.95), Color(1, 0.8, 0.3, 0.9), 12, 2))
	action_c4_btn.button_down.connect(func():
		if player_side == "T":
			is_planting = true
		else:
			is_defusing = true
	)
	action_c4_btn.button_up.connect(func():
		is_planting = false
		is_defusing = false
		plant_progress = 0.0
		defuse_progress = 0.0
	)
	ui_layer.add_child(action_c4_btn)

	c4_progress_bar = ProgressBar.new()
	c4_progress_bar.visible = false
	c4_progress_bar.set_anchors_preset(Control.PRESET_CENTER)
	c4_progress_bar.offset_left = -130
	c4_progress_bar.offset_right = 130
	c4_progress_bar.offset_top = 146
	c4_progress_bar.offset_bottom = 168
	hud_root.add_child(c4_progress_bar)

	var bottom_bar: HBoxContainer = HBoxContainer.new()
	bottom_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_bar.offset_left = -280
	bottom_bar.offset_right = 280
	bottom_bar.offset_top = -64
	bottom_bar.offset_bottom = -10
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 30)
	hud_root.add_child(bottom_bar)

	hp_lbl = Label.new()
	hp_lbl.add_theme_font_size_override("font_size", 30)
	bottom_bar.add_child(hp_lbl)

	armor_lbl = Label.new()
	armor_lbl.add_theme_font_size_override("font_size", 20)
	bottom_bar.add_child(armor_lbl)

	ammo_main_lbl = Label.new()
	ammo_main_lbl.add_theme_font_size_override("font_size", 30)
	bottom_bar.add_child(ammo_main_lbl)

	ammo_res_lbl = Label.new()
	ammo_res_lbl.add_theme_font_size_override("font_size", 20)
	bottom_bar.add_child(ammo_res_lbl)

	joy_bg = Control.new()
	joy_bg.visible = false
	var joy_sc: float = float(hud_layout["joystick"]["scale"])
	joy_bg.scale = Vector2(joy_sc, joy_sc)
	joy_bg.modulate.a = float(hud_layout["joystick"]["alpha"])
	hud_root.add_child(joy_bg)

	var bg_rect: Panel = Panel.new()
	bg_rect.size = Vector2(120, 120)
	bg_rect.position = Vector2(-60, -60)
	bg_rect.add_theme_stylebox_override("panel", _style_box(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.30), 60, 2))
	joy_bg.add_child(bg_rect)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(48, 48)
	joy_knob.position = Vector2(-24, -24)
	joy_knob.add_theme_stylebox_override("panel", _style_box(Color(1, 1, 1, 0.48), Color(1, 1, 1, 0.4), 24, 0))
	joy_bg.add_child(joy_knob)

	var fire_r: Button = _create_hud_btn("fire_right", "🔥", 104, 34)
	fire_r.button_down.connect(func():
		is_firing_held = true
		_fire_shot()
	)
	fire_r.button_up.connect(func(): is_firing_held = false)

	var fire_l: Button = _create_hud_btn("fire_left", "🔥", 86, 28)
	fire_l.button_down.connect(func():
		is_firing_held = true
		_fire_shot()
	)
	fire_l.button_up.connect(func(): is_firing_held = false)

	var jump_b: Button = _create_hud_btn("jump", "↑", 76, 30)
	jump_b.pressed.connect(func():
		if player_body.is_on_floor():
			vel_y = 7.8
	)

	var crouch_b: Button = _create_hud_btn("crouch", "↓", 72, 28)
	crouch_b.pressed.connect(func(): is_crouching = not is_crouching)

	var reload_b: Button = _create_hud_btn("reload", "↻", 72, 28)
	reload_b.pressed.connect(_reload_weapon)

	scope_btn_ref = _create_hud_btn("scope", "⊕", 72, 28)
	scope_btn_ref.visible = (current_weapon == "AWP")
	scope_btn_ref.pressed.connect(func(): _set_scope(not is_scoped))

func _create_hud_btn(hud_key: String, txt: String, diameter: float, font_sz: int) -> Button:
	var info: Dictionary = hud_layout[hud_key]
	var b: Button = Button.new()
	b.text = txt
	b.position = info["pos"]
	b.size = Vector2(diameter, diameter)
	var sc: float = float(info["scale"])
	b.scale = Vector2(sc, sc)
	b.modulate.a = float(info["alpha"])
	b.add_theme_stylebox_override("normal", _style_box(Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.28), int(diameter * 0.5), 2))
	b.add_theme_font_size_override("font_size", font_sz)
	ui_layer.add_child(b)
	return b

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

func _build_buy_menu() -> void:
	buy_menu_overlay = Panel.new()
	buy_menu_overlay.visible = false
	buy_menu_overlay.set_anchors_preset(Control.PRESET_CENTER)
	buy_menu_overlay.offset_left = -340
	buy_menu_overlay.offset_right = 340
	buy_menu_overlay.offset_top = -210
	buy_menu_overlay.offset_bottom = 210
	buy_menu_overlay.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.08, 0.13, 0.94), Color(1, 0.75, 0.15, 0.7), 16, 2))
	ui_layer.add_child(buy_menu_overlay)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 18
	vb.offset_right = -18
	vb.offset_top = 14
	vb.offset_bottom = -14
	vb.add_theme_constant_override("separation", 10)
	buy_menu_overlay.add_child(vb)

	var top_r: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_r)

	var title: Label = Label.new()
	title.text = "МАГАЗИН ЗАКУПКИ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.80, 0.25))
	top_r.add_child(title)

	var close_b: Button = Button.new()
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(52, 48)
	close_b.add_theme_stylebox_override("normal", _style_box(Color(0.85, 0.15, 0.15, 0.95), Color(1, 0.5, 0.5, 0.8), 10))
	close_b.pressed.connect(func(): buy_menu_overlay.visible = false)
	top_r.add_child(close_b)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	for w_key in weapons_db.keys():
		var w_name: String = str(w_key)
		var price: int = int(weapons_db[w_name]["price"])
		var b: Button = Button.new()
		b.text = "%s  —  $%d" % [w_name, price]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_stylebox_override("normal", _style_box(Color(0.13, 0.17, 0.25, 0.92), Color(1, 1, 1, 0.2), 10))
		b.pressed.connect(func():
			if player_money >= price:
				player_money -= price
				_equip_weapon(w_name)
				buy_menu_overlay.visible = false
			else:
				_show_banner("НЕДОСТАТОЧНО ДЕНЕГ ($%d)" % price, 1.5)
		)
		grid.add_child(b)

	var kevlar_btn: Button = Button.new()
	kevlar_btn.text = "БРОНЯ + ШЛЕМ  —  $1000"
	kevlar_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kevlar_btn.custom_minimum_size = Vector2(0, 52)
	kevlar_btn.add_theme_font_size_override("font_size", 17)
	kevlar_btn.add_theme_stylebox_override("normal", _style_box(Color(0.15, 0.42, 0.72, 0.92), Color(0.4, 0.8, 1.0, 0.4), 10))
	kevlar_btn.pressed.connect(func():
		if player_money >= 1000:
			player_money -= 1000
			player_armor = 100
			has_helmet = true
			_update_hud_labels()
			buy_menu_overlay.visible = false
	)
	grid.add_child(kevlar_btn)

	var kit_btn: Button = Button.new()
	kit_btn.text = "ЩИПЦЫ САПЁРА (CT)  —  $400"
	kit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_btn.custom_minimum_size = Vector2(0, 52)
	kit_btn.add_theme_font_size_override("font_size", 17)
	kit_btn.add_theme_stylebox_override("normal", _style_box(Color(0.15, 0.42, 0.72, 0.92), Color(0.4, 0.8, 1.0, 0.4), 10))
	kit_btn.pressed.connect(func():
		if player_side == "CT" and player_money >= 400 and not has_defuse_kit:
			player_money -= 400
			has_defuse_kit = true
			_update_hud_labels()
			buy_menu_overlay.visible = false
	)
	grid.add_child(kit_btn)

func _update_top_timer_ui() -> void:
	if timer_lbl == null:
		return
	if c4_planted:
		timer_lbl.text = "C4: %.1f" % c4_timer
		timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.20))
	else:
		var total_sec: int = maxi(0, int(ceil(round_time_left)))
		var mins: int = total_sec / 60
		var secs: int = total_sec % 60
		timer_lbl.text = "%02d:%02d" % [mins, secs]
		timer_lbl.add_theme_color_override("font_color", Color(1, 1, 1))

func _update_hud_labels() -> void:
	if score_t_lbl != null:
		score_t_lbl.text = "T: %d" % score_t
	if score_ct_lbl != null:
		score_ct_lbl.text = "CT: %d" % score_ct
	if money_lbl != null:
		money_lbl.text = "$%d" % player_money
	if hp_lbl != null:
		hp_lbl.text = "HP: %d" % player_hp
	if armor_lbl != null:
		armor_lbl.text = "🛡 %d" % player_armor
	if ammo_main_lbl != null:
		ammo_main_lbl.text = str(ammo_in_mag)
	if ammo_res_lbl != null:
		ammo_res_lbl.text = "/ %d" % ammo_reserve

func _show_banner(txt: String, sec: float) -> void:
	if banner_lbl == null:
		return
	banner_lbl.text = txt
	banner_lbl.visible = true
	await get_tree().create_timer(sec).timeout
	if is_instance_valid(banner_lbl) and banner_lbl.text == txt:
		banner_lbl.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if pause_overlay != null and pause_overlay.visible:
		return
	if buy_menu_overlay != null and buy_menu_overlay.visible:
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

func _build_pause_ui() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.visible = false
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.03, 0.04, 0.06, 0.86)
	ui_layer.add_child(pause_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	center.add_child(vbox)

	var resume_btn: Button = Button.new()
	resume_btn.text = "ПРОДОЛЖИТЬ МАТЧ"
	resume_btn.custom_minimum_size = Vector2(320, 64)
	resume_btn.pressed.connect(func(): pause_overlay.visible = false)
	vbox.add_child(resume_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "ВЫЙТИ В ЛОББИ"
	exit_btn.custom_minimum_size = Vector2(320, 64)
	exit_btn.pressed.connect(_exit_to_lobby)
	vbox.add_child(exit_btn)

func _exit_to_lobby() -> void:
	var net: Node = get_node_or_null("/root/Network")
	if net != null:
		net.disconnect_network()

	if ResourceLoader.exists(LOBBY_SCENE_PATH):
		get_tree().change_scene_to_file(LOBBY_SCENE_PATH)
	elif ResourceLoader.exists("res://lobby.gd"):
		var lobby_node: Node3D = Node3D.new()
		lobby_node.set_script(load("res://lobby.gd"))
		get_tree().root.add_child(lobby_node)
		queue_free()
