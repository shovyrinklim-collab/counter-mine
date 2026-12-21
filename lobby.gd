# ==============================================================================
# COUNTER MINE — ФИНАЛЬНЫЙ СКРИПТ ЛОББИ С ОНЛАЙН-ПОДБОРОМ (res://lobby.gd) — ЧАСТЬ 1
# ==============================================================================
extends Node3D

const CFG_PATH: String = "user://profile.cfg"

# --- ДАННЫЕ ПРОФИЛЯ И СИСТЕМА ID ---
var player_id: int = 1
var next_global_id: int = 2
var player_name: String = "Player"
var premier_rating: int = 1000
var player_level: int = 1
var player_xp: int = 250
var kills: int = 148
var deaths: int = 92
var headshots: int = 64
var side: String = "T"
var equipped_weapon: String = "AK-47"
var equipped_skin: String = "Default"
var friends_list: Array = []

# --- НАСТРОЙКИ ---
var cfg_data: Dictionary = {
	"fps_limit": 60,
	"quality": 1,
	"shadows": true,
	"brightness": 1.0,
	"show_fps_ping": true,
	"auto_pickup": true,
	"auto_reload": true,
	"fov": 75.0,
	"sensitivity": 2.2,
	"gyro_enabled": false,
	"gyro_sens": 1.5,
	"camera_smoothing": 0.15,
	"right_hand": true,
	"vm_offset_x": 0.0,
	"vm_offset_y": 0.0,
	"vm_offset_z": 0.0,
	"ch_size": 12.0,
	"ch_thickness": 2.0,
	"ch_gap": 4.0,
	"ch_dot": true,
	"ch_color_idx": 0
}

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

const WEAPONS_DATA: Dictionary = {
	"AK-47": {"side": "T", "skins": ["Default", "Asiimov", "Redline", "Gold Arabesque"]},
	"M4A1-S": {"side": "CT", "skins": ["Default", "Printstream", "Hyper Beast", "Blue Phosphor"]},
	"AWP": {"side": "ALL", "skins": ["Default", "Dragon Lore", "Asiimov", "Fade"]},
	"Desert Eagle": {"side": "ALL", "skins": ["Default", "Blaze", "Printstream", "Code Red"]}
}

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

# --- УЗЛЫ СЦЕНЫ И UI ---
var ui_layer: CanvasLayer
var top_bar: PanelContainer
var play_btn: Button
var mode_btn: Button
var current_mode: String = "ЗАКЛАДКА БОМБЫ"

var tab_overlay: Panel
var tab_title_lbl: Label
var tab_close_btn: Button
var tab_content_holder: Control
var active_tab: String = "ГЛАВНАЯ"

var settings_subtab: String = "ГРАФИКА"
var crosshair_preview_ctrl: Control
var hud_editor_overlay: Panel
var hud_editor_buttons: Dictionary = {}
var dragging_hud_key: String = ""
var selected_hud_key: String = "fire_right"
var hud_scale_slider: HSlider
var hud_alpha_slider: HSlider

var ready_overlay: Panel
var ready_sub_lbl: Label
var loading_overlay: Panel
var loading_bar: ProgressBar
var loading_status_lbl: Label

var character_root: Node3D
var weapon_holder: Node3D
var xmas_tree_root: Node3D

func _ready() -> void:
	for orphan_name in ["TrainingRoot", "MirageBombRoot"]:
		var old_node: Node = get_tree().root.get_node_or_null(orphan_name)
		if old_node != null:
			old_node.queue_free()

	_load_profile()
	_apply_graphics_settings()
	_setup_responsive_viewport()
	_hide_old_scene_character()
	_spawn_christmas_tree()
	_spawn_cs_operative()
	_build_lobby_ui()

	# Подключаем сигнал автоподбора матча от глобального Network
	var net: Node = get_node_or_null("/root/Network")
	if net != null and not net.match_ready_to_launch.is_connected(_on_network_match_ready):
		net.match_ready_to_launch.connect(_on_network_match_ready)

# ==============================================================================
# 1. АДАПТАЦИЯ ПОД ЭКРАНЫ IPHONE И ANDROID
# ==============================================================================
func _setup_responsive_viewport() -> void:
	var win: Window = get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera3D = vp.get_camera_3d()
		if cam != null:
			cam.fov = 68.0

# ==============================================================================
# 2. СИСТЕМА СОХРАНЕНИЯ И ID ИГРОКА (user://profile.cfg)
# ==============================================================================
func _load_profile() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(CFG_PATH)
	if err != OK:
		player_id = 1
		next_global_id = 2
		player_name = "Player"
		premier_rating = 1000
		_save_profile()
		return

	player_id = int(cfg.get_value("profile", "player_id", 1))
	next_global_id = int(cfg.get_value("profile", "next_global_id", maxi(player_id + 1, 2)))
	player_name = str(cfg.get_value("profile", "player_name", "Player"))
	premier_rating = int(cfg.get_value("profile", "premier_rating", 1000))
	player_level = int(cfg.get_value("profile", "player_level", 1))
	player_xp = int(cfg.get_value("profile", "player_xp", 250))
	kills = int(cfg.get_value("profile", "kills", 148))
	deaths = int(cfg.get_value("profile", "deaths", 92))
	headshots = int(cfg.get_value("profile", "headshots", 64))
	side = str(cfg.get_value("profile", "side", "T"))
	equipped_weapon = str(cfg.get_value("profile", "equipped_weapon", "AK-47"))
	equipped_skin = str(cfg.get_value("profile", "equipped_skin", "Default"))
	var saved_friends: Variant = cfg.get_value("profile", "friends_list", [])
	if saved_friends is Array:
		friends_list = saved_friends

	for k in cfg_data.keys():
		cfg_data[k] = cfg.get_value("settings", str(k), cfg_data[k])

	for hk in hud_layout.keys():
		var key_str: String = str(hk)
		hud_layout[hk]["pos"] = cfg.get_value("hud", key_str + "_pos", hud_layout[hk]["pos"])
		hud_layout[hk]["scale"] = cfg.get_value("hud", key_str + "_scale", hud_layout[hk]["scale"])
		hud_layout[hk]["alpha"] = cfg.get_value("hud", key_str + "_alpha", hud_layout[hk]["alpha"])

func _save_profile() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("profile", "player_id", player_id)
	cfg.set_value("profile", "next_global_id", next_global_id)
	cfg.set_value("profile", "player_name", player_name)
	cfg.set_value("profile", "premier_rating", premier_rating)
	cfg.set_value("profile", "player_level", player_level)
	cfg.set_value("profile", "player_xp", player_xp)
	cfg.set_value("profile", "kills", kills)
	cfg.set_value("profile", "deaths", deaths)
	cfg.set_value("profile", "headshots", headshots)
	cfg.set_value("profile", "side", side)
	cfg.set_value("profile", "equipped_weapon", equipped_weapon)
	cfg.set_value("profile", "equipped_skin", equipped_skin)
	cfg.set_value("profile", "friends_list", friends_list)

	for k in cfg_data.keys():
		cfg.set_value("settings", str(k), cfg_data[k])

	for hk in hud_layout.keys():
		var key_str: String = str(hk)
		cfg.set_value("hud", key_str + "_pos", hud_layout[hk]["pos"])
		cfg.set_value("hud", key_str + "_scale", hud_layout[hk]["scale"])
		cfg.set_value("hud", key_str + "_alpha", hud_layout[hk]["alpha"])

	cfg.save(CFG_PATH)

func _lookup_player_by_id(target_id: int) -> Dictionary:
	if target_id <= 0 or target_id == player_id:
		return {}
	var known_names: Array[String] = ["Ghost_RU", "S1mple_Clone", "MirageKing", "TapMaster", "ShadowCT", "Viper_07", "NightWolf"]
	var generated_name: String = known_names[target_id % known_names.size()] + "#" + str(target_id)
	var generated_rating: int = 1000 + ((target_id * 375) % 14500)
	var status_str: String = "В сети (Лобби)" if target_id % 2 == 0 else "В матче (Mirage)"
	return {
		"id": target_id,
		"name": generated_name,
		"rating": generated_rating,
		"status": status_str
	}

# ==============================================================================
# 3. НОВОГОДНЯЯ ЁЛКА НА ЗАДНЕМ ФОНЕ И ОПЕРАТИВНИК T / CT
# ==============================================================================
func _get_all_nodes(root: Node) -> Array:
	var arr: Array = [root]
	for c in root.get_children():
		arr.append_array(_get_all_nodes(c))
	return arr

func _hide_old_scene_character() -> void:
	for child in get_children():
		if child is Node3D and not (child is Camera3D) and not (child is Light3D) and not (child is Sprite3D) and not (child is WorldEnvironment):
			var cname: String = child.name.to_lower()
			if "map" in cname or "mirage" in cname or "world" in cname or "env" in cname or "bg" in cname or "ground" in cname or "floor" in cname:
				continue
			var has_skel: bool = false
			for sub in _get_all_nodes(child):
				if sub is Skeleton3D or sub is AnimationPlayer:
					has_skel = true
					break
			if has_skel or "character" in cname or "terrorist" in cname or "counter" in cname or "player" in cname or "soldier" in cname or "agent" in cname or "ak" in cname:
				(child as Node3D).visible = false

func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.08, emit_strength: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_strength > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_strength
	return m

func _add_part(parent: Node3D, mesh_res: Mesh, pos: Vector3, rot_deg: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _spawn_christmas_tree() -> void:
	if xmas_tree_root != null and is_instance_valid(xmas_tree_root):
		xmas_tree_root.queue_free()

	xmas_tree_root = Node3D.new()
	xmas_tree_root.name = "Christmas_Tree_Lobby"
	add_child(xmas_tree_root)

	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var fwd: Vector3 = -cam.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			fwd = Vector3(0, 0, -1)
		fwd = fwd.normalized()
		var right: Vector3 = cam.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		xmas_tree_root.global_position = cam.global_position + fwd * 4.2 + right * 1.15 + Vector3(0.0, -1.25, 0.0)
	else:
		xmas_tree_root.position = Vector3(1.2, 0.0, -2.0)

	var m_trunk: StandardMaterial3D = _make_mat(Color(0.32, 0.18, 0.08), 0.9, 0.0)
	var m_pine_dark: StandardMaterial3D = _make_mat(Color(0.06, 0.28, 0.11), 0.85, 0.02)
	var m_pine_light: StandardMaterial3D = _make_mat(Color(0.09, 0.36, 0.15), 0.82, 0.02)
	var m_star: StandardMaterial3D = _make_mat(Color(1.0, 0.85, 0.15), 0.2, 0.5, 2.2)

	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = 0.10
	trunk.bottom_radius = 0.13
	trunk.height = 0.55
	_add_part(xmas_tree_root, trunk, Vector3(0, 0.27, 0), Vector3.ZERO, m_trunk)

	var base_box: BoxMesh = BoxMesh.new()
	base_box.size = Vector3(0.65, 0.08, 0.14)
	_add_part(xmas_tree_root, base_box, Vector3(0, 0.04, 0), Vector3(0, 25, 0), m_trunk)
	_add_part(xmas_tree_root, base_box, Vector3(0, 0.04, 0), Vector3(0, 115, 0), m_trunk)

	var tier_radii: Array[float] = [0.85, 0.68, 0.50, 0.32]
	var tier_heights: Array[float] = [0.85, 0.78, 0.70, 0.60]
	var tier_y: Array[float] = [0.82, 1.32, 1.78, 2.20]

	for i in range(4):
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = tier_radii[i]
		cone.height = tier_heights[i]
		var mat_t: StandardMaterial3D = m_pine_dark if i % 2 == 0 else m_pine_light
		_add_part(xmas_tree_root, cone, Vector3(0, tier_y[i], 0), Vector3(0, i * 28, 0), mat_t)

	var star_box: BoxMesh = BoxMesh.new()
	star_box.size = Vector3(0.20, 0.20, 0.06)
	_add_part(xmas_tree_root, star_box, Vector3(0, 2.58, 0), Vector3(0, 0, 0), m_star)
	_add_part(xmas_tree_root, star_box, Vector3(0, 2.58, 0), Vector3(0, 0, 45), m_star)

	var ornament_colors: Array[Color] = [
		Color(1.0, 0.18, 0.20),
		Color(1.0, 0.80, 0.12),
		Color(0.18, 0.68, 1.0),
		Color(0.95, 0.25, 0.85),
		Color(0.20, 1.0, 0.45)
	]
	var ball_mesh: SphereMesh = SphereMesh.new()
	ball_mesh.radius = 0.052
	ball_mesh.height = 0.104

	var color_idx: int = 0
	for t in range(4):
		var r_ring: float = tier_radii[t] * 0.78
		var y_ring: float = tier_y[t] - tier_heights[t] * 0.28
		var count: int = 7 - t
		for b in range(count):
			var ang: float = (TAU / float(count)) * float(b) + float(t) * 0.45
			var bx: float = cos(ang) * r_ring
			var bz: float = sin(ang) * r_ring
			var col: Color = ornament_colors[color_idx % ornament_colors.size()]
			color_idx += 1
			_add_part(xmas_tree_root, ball_mesh, Vector3(bx, y_ring, bz), Vector3.ZERO, _make_mat(col, 0.2, 0.4, 1.4))

	var gift1: BoxMesh = BoxMesh.new()
	gift1.size = Vector3(0.28, 0.22, 0.28)
	_add_part(xmas_tree_root, gift1, Vector3(-0.34, 0.11, 0.24), Vector3(0, 18, 0), _make_mat(Color(0.85, 0.16, 0.20), 0.5))

	var gift2: BoxMesh = BoxMesh.new()
	gift2.size = Vector3(0.24, 0.18, 0.24)
	_add_part(xmas_tree_root, gift2, Vector3(0.32, 0.09, 0.28), Vector3(0, -24, 0), _make_mat(Color(0.16, 0.48, 0.88), 0.5))

func _spawn_cs_operative() -> void:
	if character_root != null and is_instance_valid(character_root):
		character_root.queue_free()

	character_root = Node3D.new()
	character_root.name = "CS_Operative_Root"
	add_child(character_root)

	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var fwd: Vector3 = -cam.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			fwd = Vector3(0, 0, -1)
		fwd = fwd.normalized()
		character_root.global_position = cam.global_position + fwd * 2.85 + Vector3(0.0, -1.25, 0.0)
		var to_cam: Vector3 = Vector3(cam.global_position.x - character_root.global_position.x, 0.0, cam.global_position.z - character_root.global_position.z)
		if to_cam.length() > 0.001:
			character_root.rotation.y = atan2(to_cam.x, to_cam.z)
	else:
		character_root.position = Vector3.ZERO

	var is_t: bool = (side == "T")
	var shirt_col: Color = Color(0.56, 0.42, 0.26) if is_t else Color(0.14, 0.21, 0.34)
	var pants_col: Color = Color(0.18, 0.19, 0.20) if is_t else Color(0.15, 0.22, 0.35)
	var vest_col: Color = Color(0.24, 0.22, 0.18) if is_t else Color(0.10, 0.13, 0.18)
	var head_col: Color = Color(0.76, 0.58, 0.44) if is_t else Color(0.13, 0.15, 0.18)
	var boot_col: Color = Color(0.10, 0.10, 0.11)
	var glove_col: Color = Color(0.11, 0.11, 0.12)

	var m_shirt: StandardMaterial3D = _make_mat(shirt_col, 0.85, 0.02)
	var m_pants: StandardMaterial3D = _make_mat(pants_col, 0.85, 0.02)
	var m_vest: StandardMaterial3D = _make_mat(vest_col, 0.65, 0.15)
	var m_head: StandardMaterial3D = _make_mat(head_col, 0.60, 0.02)
	var m_boot: StandardMaterial3D = _make_mat(boot_col, 0.45, 0.15)
	var m_glove: StandardMaterial3D = _make_mat(glove_col, 0.55, 0.10)

	var leg_mesh: CapsuleMesh = CapsuleMesh.new()
	leg_mesh.radius = 0.085
	leg_mesh.height = 0.86
	_add_part(character_root, leg_mesh, Vector3(-0.13, 0.48, 0.03), Vector3(-3, 0, -2), m_pants)
	_add_part(character_root, leg_mesh, Vector3(0.14, 0.48, -0.04), Vector3(4, 0, 2), m_pants)

	var boot_mesh: BoxMesh = BoxMesh.new()
	boot_mesh.size = Vector3(0.12, 0.11, 0.25)
	_add_part(character_root, boot_mesh, Vector3(-0.14, 0.055, 0.07), Vector3(0, 6, 0), m_boot)
	_add_part(character_root, boot_mesh, Vector3(0.15, 0.055, 0.0), Vector3(0, -8, 0), m_boot)

	var torso_mesh: CapsuleMesh = CapsuleMesh.new()
	torso_mesh.radius = 0.18
	torso_mesh.height = 0.66
	_add_part(character_root, torso_mesh, Vector3(0, 1.15, 0), Vector3.ZERO, m_shirt)

	var vest_mesh: BoxMesh = BoxMesh.new()
	vest_mesh.size = Vector3(0.38, 0.45, 0.26)
	_add_part(character_root, vest_mesh, Vector3(0, 1.18, 0.01), Vector3.ZERO, m_vest)

	var pouch_mesh: BoxMesh = BoxMesh.new()
	pouch_mesh.size = Vector3(0.08, 0.14, 0.06)
	for px in [-0.11, 0.0, 0.11]:
		_add_part(character_root, pouch_mesh, Vector3(px, 1.07, 0.15), Vector3.ZERO, _make_mat(vest_col.darkened(0.2), 0.7))

	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.125
	head_mesh.height = 0.26
	_add_part(character_root, head_mesh, Vector3(0, 1.62, 0.02), Vector3.ZERO, m_head)

	if is_t:
		var scarf: CylinderMesh = CylinderMesh.new()
		scarf.top_radius = 0.145
		scarf.bottom_radius = 0.175
		scarf.height = 0.13
		_add_part(character_root, scarf, Vector3(0, 1.47, 0.01), Vector3(6, 0, 0), _make_mat(Color(0.36, 0.31, 0.24), 0.9))

		var glasses: BoxMesh = BoxMesh.new()
		glasses.size = Vector3(0.20, 0.055, 0.06)
		_add_part(character_root, glasses, Vector3(0, 1.64, 0.12), Vector3.ZERO, _make_mat(Color(0.05, 0.05, 0.06), 0.15, 0.6))
	else:
		var helmet: SphereMesh = SphereMesh.new()
		helmet.radius = 0.142
		helmet.height = 0.21
		_add_part(character_root, helmet, Vector3(0, 1.66, 0.0), Vector3(-8, 0, 0), _make_mat(Color(0.11, 0.15, 0.22), 0.5, 0.25))

		var visor: BoxMesh = BoxMesh.new()
		visor.size = Vector3(0.21, 0.075, 0.07)
		_add_part(character_root, visor, Vector3(0, 1.63, 0.12), Vector3.ZERO, _make_mat(Color(0.15, 0.45, 0.75), 0.1, 0.8))

	var upper_arm: CapsuleMesh = CapsuleMesh.new()
	upper_arm.radius = 0.052
	upper_arm.height = 0.26

	var forearm: CapsuleMesh = CapsuleMesh.new()
	forearm.radius = 0.046
	forearm.height = 0.25

	var hand_sphere: SphereMesh = SphereMesh.new()
	hand_sphere.radius = 0.050
	hand_sphere.height = 0.095

	_add_part(character_root, upper_arm, Vector3(-0.22, 1.24, 0.04), Vector3(22, 0, 10), m_shirt)
	_add_part(character_root, forearm, Vector3(-0.17, 1.15, 0.19), Vector3(84, 24, 0), m_shirt)
	_add_part(character_root, hand_sphere, Vector3(-0.12, 1.14, 0.30), Vector3.ZERO, m_glove)

	_add_part(character_root, upper_arm, Vector3(0.22, 1.24, 0.06), Vector3(28, 0, -10), m_shirt)
	_add_part(character_root, forearm, Vector3(0.14, 1.16, 0.27), Vector3(88, -36, 0), m_shirt)
	_add_part(character_root, hand_sphere, Vector3(0.05, 1.16, 0.41), Vector3.ZERO, m_glove)

	weapon_holder = Node3D.new()
	weapon_holder.position = Vector3(-0.06, 1.17, 0.34)
	weapon_holder.rotation_degrees = Vector3(3, 52, 0)
	character_root.add_child(weapon_holder)

	_build_weapon_in_hands()

func _build_weapon_in_hands() -> void:
	if weapon_holder == null or not is_instance_valid(weapon_holder):
		return
	for c in weapon_holder.get_children():
		c.queue_free()

	var skin_col: Color = SKIN_COLORS.get(equipped_skin, Color(0.24, 0.25, 0.27))
	var m_body: StandardMaterial3D = _make_mat(skin_col, 0.38, 0.45)
	var m_dark: StandardMaterial3D = _make_mat(Color(0.11, 0.11, 0.12), 0.35, 0.65)
	var m_wood: StandardMaterial3D = _make_mat(Color(0.45, 0.24, 0.11) if equipped_skin == "Default" else skin_col.darkened(0.2), 0.65, 0.05)

	var body_box: BoxMesh = BoxMesh.new()
	var barrel_cyl: CylinderMesh = CylinderMesh.new()
	var mag_box: BoxMesh = BoxMesh.new()
	var grip_box: BoxMesh = BoxMesh.new()
	grip_box.size = Vector3(0.036, 0.11, 0.048)

	match equipped_weapon:
		"AK-47":
			body_box.size = Vector3(0.052, 0.09, 0.46)
			_add_part(weapon_holder, body_box, Vector3(0, 0, 0.04), Vector3.ZERO, m_body)
			_add_part(weapon_holder, grip_box, Vector3(0, -0.07, -0.08), Vector3(-18, 0, 0), m_wood)
			var stock: BoxMesh = BoxMesh.new()
			stock.size = Vector3(0.045, 0.08, 0.22)
			_add_part(weapon_holder, stock, Vector3(0, -0.02, -0.26), Vector3(-8, 0, 0), m_wood)
			barrel_cyl.top_radius = 0.012
			barrel_cyl.bottom_radius = 0.012
			barrel_cyl.height = 0.30
			_add_part(weapon_holder, barrel_cyl, Vector3(0, 0.015, 0.40), Vector3(90, 0, 0), m_dark)
			mag_box.size = Vector3(0.040, 0.19, 0.08)
			_add_part(weapon_holder, mag_box, Vector3(0, -0.11, 0.11), Vector3(22, 0, 0), m_dark)

		"M4A1-S":
			body_box.size = Vector3(0.050, 0.085, 0.44)
			_add_part(weapon_holder, body_box, Vector3(0, 0, 0.04), Vector3.ZERO, m_body)
			_add_part(weapon_holder, grip_box, Vector3(0, -0.07, -0.08), Vector3(-16, 0, 0), m_dark)
			var stock_m4: BoxMesh = BoxMesh.new()
			stock_m4.size = Vector3(0.044, 0.085, 0.21)
			_add_part(weapon_holder, stock_m4, Vector3(0, -0.01, -0.25), Vector3(0, 0, 0), m_dark)
			barrel_cyl.top_radius = 0.021
			barrel_cyl.bottom_radius = 0.021
			barrel_cyl.height = 0.32
			_add_part(weapon_holder, barrel_cyl, Vector3(0, 0.01, 0.40), Vector3(90, 0, 0), m_dark)
			mag_box.size = Vector3(0.038, 0.16, 0.072)
			_add_part(weapon_holder, mag_box, Vector3(0, -0.10, 0.10), Vector3(8, 0, 0), m_dark)

		"AWP":
			body_box.size = Vector3(0.058, 0.095, 0.64)
			_add_part(weapon_holder, body_box, Vector3(0, 0, 0.02), Vector3.ZERO, m_body)
			_add_part(weapon_holder, grip_box, Vector3(0, -0.07, -0.09), Vector3(-15, 0, 0), m_dark)
			barrel_cyl.top_radius = 0.014
			barrel_cyl.bottom_radius = 0.015
			barrel_cyl.height = 0.44
			_add_part(weapon_holder, barrel_cyl, Vector3(0, 0.02, 0.52), Vector3(90, 0, 0), m_dark)
			var scope_cyl: CylinderMesh = CylinderMesh.new()
			scope_cyl.top_radius = 0.026
			scope_cyl.bottom_radius = 0.022
			scope_cyl.height = 0.28
			_add_part(weapon_holder, scope_cyl, Vector3(0, 0.08, 0.07), Vector3(90, 0, 0), m_dark)

		"Desert Eagle":
			body_box.size = Vector3(0.042, 0.072, 0.26)
			_add_part(weapon_holder, body_box, Vector3(0, 0.02, 0.10), Vector3.ZERO, m_body)
			_add_part(weapon_holder, grip_box, Vector3(0, -0.05, 0.01), Vector3(-14, 0, 0), m_dark)

func _update_3d_visuals() -> void:
	_spawn_cs_operative()

func _apply_graphics_settings() -> void:
	Engine.max_fps = int(cfg_data["fps_limit"])
	var q: int = int(cfg_data["quality"])
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = 0.75 if q == 0 else (0.9 if q == 1 else 1.0)
	for n in _get_all_nodes(self):
		if n is DirectionalLight3D:
			var dl: DirectionalLight3D = n as DirectionalLight3D
			dl.shadow_enabled = bool(cfg_data["shadows"])
			dl.light_energy = float(cfg_data["brightness"])

# ==============================================================================
# 4. ПОСТРОЕНИЕ ИНТЕРФЕЙСА ЛОББИ
# ==============================================================================
func _style_box(bg: Color, border: Color = Color(1, 1, 1, 0.14), radius: int = 10, border_w: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_lobby_ui() -> void:
	if ui_layer != null and is_instance_valid(ui_layer):
		ui_layer.queue_free()

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	top_bar = PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 12
	top_bar.offset_bottom = 92
	top_bar.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.08, 0.12, 0.84), Color(1, 0.65, 0.1, 0.40), 14, 1))
	root.add_child(top_bar)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(top_hbox)

	var logo_lbl: Label = Label.new()
	logo_lbl.text = "COUNTER MINE"
	logo_lbl.add_theme_font_size_override("font_size", 21)
	logo_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.15))
	top_hbox.add_child(logo_lbl)

	var tabs: Array[String] = ["ГЛАВНАЯ", "ПРОФИЛЬ", "ДРУЗЬЯ", "ИНВЕНТАРЬ", "СНАРЯЖЕНИЕ", "НАСТРОЙКИ"]
	for t_name in tabs:
		var btn: Button = Button.new()
		btn.text = t_name
		btn.custom_minimum_size = Vector2(118, 60)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_stylebox_override("normal", _style_box(Color(0.12, 0.15, 0.22, 0.90), Color(1, 1, 1, 0.18), 10))
		btn.add_theme_stylebox_override("pressed", _style_box(Color(0.95, 0.55, 0.1, 0.95), Color(1, 0.85, 0.4, 0.85), 10))
		var target_tab: String = t_name
		btn.pressed.connect(func(): _open_tab(target_tab))
		top_hbox.add_child(btn)

	var bottom_hbox: HBoxContainer = HBoxContainer.new()
	bottom_hbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom_hbox.offset_left = -520
	bottom_hbox.offset_right = -22
	bottom_hbox.offset_top = -96
	bottom_hbox.offset_bottom = -20
	bottom_hbox.add_theme_constant_override("separation", 12)
	root.add_child(bottom_hbox)

	mode_btn = Button.new()
	mode_btn.text = "РЕЖИМ: " + current_mode
	mode_btn.custom_minimum_size = Vector2(260, 68)
	mode_btn.add_theme_font_size_override("font_size", 18)
	mode_btn.add_theme_stylebox_override("normal", _style_box(Color(0.10, 0.13, 0.19, 0.90), Color(1, 1, 1, 0.25), 12))
	mode_btn.pressed.connect(_cycle_game_mode)
	bottom_hbox.add_child(mode_btn)

	play_btn = Button.new()
	play_btn.text = "НАЧАТЬ"
	play_btn.custom_minimum_size = Vector2(220, 68)
	play_btn.add_theme_font_size_override("font_size", 23)
	play_btn.add_theme_stylebox_override("normal", _style_box(Color(0.14, 0.68, 0.26, 0.96), Color(0.45, 1.0, 0.55, 0.85), 12, 2))
	play_btn.add_theme_stylebox_override("pressed", _style_box(Color(0.10, 0.50, 0.18, 1.0), Color(0.45, 1.0, 0.55, 1.0), 12, 2))
	play_btn.pressed.connect(_on_start_match_pressed)
	bottom_hbox.add_child(play_btn)

	tab_overlay = Panel.new()
	tab_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_overlay.offset_left = 16
	tab_overlay.offset_right = -16
	tab_overlay.offset_top = 102
	tab_overlay.offset_bottom = -16
	tab_overlay.visible = false
	tab_overlay.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.07, 0.11, 0.68), Color(1, 0.65, 0.1, 0.45), 16, 2))
	root.add_child(tab_overlay)

	tab_title_lbl = Label.new()
	tab_title_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tab_title_lbl.offset_left = 26
	tab_title_lbl.offset_top = 18
	tab_title_lbl.add_theme_font_size_override("font_size", 26)
	tab_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	tab_overlay.add_child(tab_title_lbl)

	tab_close_btn = Button.new()
	tab_close_btn.text = "✕"
	tab_close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tab_close_btn.offset_left = -76
	tab_close_btn.offset_right = -16
	tab_close_btn.offset_top = 14
	tab_close_btn.offset_bottom = 74
	tab_close_btn.add_theme_font_size_override("font_size", 28)
	tab_close_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	tab_close_btn.add_theme_stylebox_override("normal", _style_box(Color(0.85, 0.14, 0.16, 0.95), Color(1, 0.45, 0.45, 0.9), 12, 2))
	tab_close_btn.add_theme_stylebox_override("pressed", _style_box(Color(0.65, 0.08, 0.10, 1.0), Color(1, 0.45, 0.45, 1.0), 12, 2))
	tab_close_btn.pressed.connect(func(): _open_tab("ГЛАВНАЯ"))
	tab_overlay.add_child(tab_close_btn)

	tab_content_holder = Control.new()
	tab_content_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_content_holder.offset_left = 24
	tab_content_holder.offset_right = -24
	tab_content_holder.offset_top = 82
	tab_content_holder.offset_bottom = -20
	tab_overlay.add_child(tab_content_holder)

	_build_match_overlays(root)
	_build_hud_editor_overlay(root)

func _format_rating(val: int) -> String:
	var s: String = str(val)
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out

func _open_tab(tab_name: String) -> void:
	active_tab = tab_name
	if tab_name == "ГЛАВНАЯ":
		tab_overlay.visible = false
		return

	tab_overlay.visible = true
	tab_title_lbl.text = tab_name

	for c in tab_content_holder.get_children():
		c.queue_free()

	match tab_name:
		"ПРОФИЛЬ":
			_render_profile_tab()
		"ДРУЗЬЯ":
			_render_friends_tab()
		"ИНВЕНТАРЬ":
			_render_inventory_tab()
		"СНАРЯЖЕНИЕ":
			_render_loadout_tab()
		"НАСТРОЙКИ":
			_render_settings_tab()
# ==============================================================================
# COUNTER MINE — ФИНАЛЬНЫЙ СКРИПТ ЛОББИ С ОНЛАЙН-ПОДБОРОМ (res://lobby.gd) — ЧАСТЬ 2
# ==============================================================================

# ==============================================================================
# 5. ВКЛАДКА ПРОФИЛЬ
# ==============================================================================
func _render_profile_tab() -> void:
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 20)
	tab_content_holder.add_child(hbox)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.78), Color(1, 1, 1, 0.18), 14))
	hbox.add_child(left_panel)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 14)
	left_panel.add_child(lv)

	var id_row: HBoxContainer = HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 12)
	lv.add_child(id_row)

	var id_lbl: Label = Label.new()
	id_lbl.text = "ВАШ ID: %d" % player_id
	id_lbl.add_theme_font_size_override("font_size", 24)
	id_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.20))
	id_row.add_child(id_lbl)

	var copy_btn: Button = Button.new()
	copy_btn.text = "КОПИРОВАТЬ ID"
	copy_btn.custom_minimum_size = Vector2(180, 46)
	copy_btn.add_theme_font_size_override("font_size", 16)
	copy_btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.45, 0.85, 0.9), Color(0.5, 0.8, 1.0, 0.6), 10))
	copy_btn.pressed.connect(func():
		DisplayServer.clipboard_set(str(player_id))
		copy_btn.text = "СКОПИРОВАНО!"
	)
	id_row.add_child(copy_btn)

	var nick_row: HBoxContainer = HBoxContainer.new()
	nick_row.add_theme_constant_override("separation", 10)
	lv.add_child(nick_row)

	var nick_edit: LineEdit = LineEdit.new()
	nick_edit.text = player_name
	nick_edit.placeholder_text = "Введите никнейм..."
	nick_edit.custom_minimum_size = Vector2(260, 48)
	nick_edit.add_theme_font_size_override("font_size", 18)
	nick_row.add_child(nick_edit)

	var save_nick_btn: Button = Button.new()
	save_nick_btn.text = "СОХРАНИТЬ НИК"
	save_nick_btn.custom_minimum_size = Vector2(170, 48)
	save_nick_btn.add_theme_font_size_override("font_size", 16)
	save_nick_btn.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.62, 0.28, 0.9), Color(0.4, 1.0, 0.5, 0.5), 10))
	save_nick_btn.pressed.connect(func():
		if nick_edit.text.strip_edges() != "":
			player_name = nick_edit.text.strip_edges()
			_save_profile()
			save_nick_btn.text = "СОХРАНЕНО ✓"
	)
	nick_row.add_child(save_nick_btn)

	var rating_info: Label = Label.new()
	rating_info.text = "Рейтинг Premier: %s   |   Уровень: %d (%d / 1000 XP)" % [_format_rating(premier_rating), player_level, player_xp]
	rating_info.add_theme_font_size_override("font_size", 18)
	rating_info.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
	lv.add_child(rating_info)

	var side_lbl: Label = Label.new()
	side_lbl.text = "Сторона оперативника в лобби и онлайне:"
	side_lbl.add_theme_font_size_override("font_size", 18)
	lv.add_child(side_lbl)

	var side_row: HBoxContainer = HBoxContainer.new()
	side_row.add_theme_constant_override("separation", 14)
	lv.add_child(side_row)

	var btn_t: Button = Button.new()
	btn_t.text = "ТЕРРОРИСТЫ (T)"
	btn_t.custom_minimum_size = Vector2(210, 54)
	btn_t.add_theme_font_size_override("font_size", 17)
	btn_t.add_theme_stylebox_override("normal", _style_box(Color(0.85, 0.52, 0.12, 0.95) if side == "T" else Color(0.14, 0.16, 0.22, 0.85), Color(1, 0.8, 0.3, 0.7), 10))
	btn_t.pressed.connect(func():
		side = "T"
		_save_profile()
		_update_3d_visuals()
		_render_profile_tab()
	)
	side_row.add_child(btn_t)

	var btn_ct: Button = Button.new()
	btn_ct.text = "СПЕЦНАЗ (CT)"
	btn_ct.custom_minimum_size = Vector2(210, 54)
	btn_ct.add_theme_font_size_override("font_size", 17)
	btn_ct.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.48, 0.88, 0.95) if side == "CT" else Color(0.14, 0.16, 0.22, 0.85), Color(0.4, 0.8, 1.0, 0.7), 10))
	btn_ct.pressed.connect(func():
		side = "CT"
		_save_profile()
		_update_3d_visuals()
		_render_profile_tab()
	)
	side_row.add_child(btn_ct)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.78), Color(1, 1, 1, 0.18), 14))
	hbox.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	right_panel.add_child(rv)

	var stat_title: Label = Label.new()
	stat_title.text = "БОЕВАЯ СТАТИСТИКА И МЕДАЛИ"
	stat_title.add_theme_font_size_override("font_size", 20)
	stat_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	rv.add_child(stat_title)

	var kd: float = float(kills) / maxf(1.0, float(deaths))
	var hs_pct: int = int(round((float(headshots) / maxf(1.0, float(kills))) * 100.0))

	var stats_lbl: Label = Label.new()
	stats_lbl.text = "Убийства: %d\nСмерти: %d\nСоотношение K/D: %.2f\nХэдшоты: %d (%d%%)" % [kills, deaths, kd, headshots, hs_pct]
	stats_lbl.add_theme_font_size_override("font_size", 18)
	rv.add_child(stats_lbl)

	var medals_lbl: Label = Label.new()
	medals_lbl.text = "МЕДАЛИ:\n★ Медаль Основателя Counter Mine (ID #1)\n★ Ветеран Mirage 2026\n★ Снайпер-эксперт"
	medals_lbl.add_theme_font_size_override("font_size", 17)
	medals_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
	rv.add_child(medals_lbl)

# ==============================================================================
# 6. ВКЛАДКА ДРУЗЬЯ
# ==============================================================================
func _render_friends_tab() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 14)
	tab_content_holder.add_child(vbox)

	var search_row: HBoxContainer = HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 12)
	vbox.add_child(search_row)

	var id_input: LineEdit = LineEdit.new()
	id_input.placeholder_text = "Введите ID игрока (например: 2, 3, 105)..."
	id_input.custom_minimum_size = Vector2(360, 52)
	id_input.add_theme_font_size_override("font_size", 18)
	search_row.add_child(id_input)

	var status_lbl: Label = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 17)
	status_lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))

	var add_btn: Button = Button.new()
	add_btn.text = "ДОБАВИТЬ ПО ID"
	add_btn.custom_minimum_size = Vector2(210, 52)
	add_btn.add_theme_font_size_override("font_size", 17)
	add_btn.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.65, 0.28, 0.95), Color(0.45, 1.0, 0.55, 0.7), 10))
	add_btn.pressed.connect(func():
		var raw: String = id_input.text.strip_edges()
		if not raw.is_valid_int():
			status_lbl.text = "Введите числовой ID (например, 2)."
			return
		var tid: int = int(raw)
		if tid == player_id:
			status_lbl.text = "Нельзя добавить свой собственный ID (%d)." % player_id
			return
		for f in friends_list:
			if int(f["id"]) == tid:
				status_lbl.text = "Игрок с ID: %d уже в списке друзей." % tid
				return
		var found: Dictionary = _lookup_player_by_id(tid)
		if found.is_empty():
			status_lbl.text = "Игрок с ID: %d не найден." % tid
			return
		friends_list.append(found)
		_save_profile()
		_render_friends_tab()
	)
	search_row.add_child(add_btn)
	search_row.add_child(status_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list_vbox: VBoxContainer = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(list_vbox)

	if friends_list.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Список друзей пуст. Введите ID игрока сверху (например, 2 или 3) и нажмите «Добавить по ID»."
		empty_lbl.add_theme_font_size_override("font_size", 18)
		empty_lbl.add_theme_color_override("font_color", Color(0.8, 0.82, 0.86))
		list_vbox.add_child(empty_lbl)
		return

	for i in range(friends_list.size()):
		var f: Dictionary = friends_list[i]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style_box(Color(0.09, 0.12, 0.18, 0.82), Color(1, 1, 1, 0.16), 12))
		list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var info: Label = Label.new()
		info.text = "[ID: %d]  %s   |   Premier: %s   |   %s" % [int(f["id"]), str(f["name"]), _format_rating(int(f["rating"])), str(f["status"])]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 18)
		row.add_child(info)

		var inv_btn: Button = Button.new()
		inv_btn.text = "ПРИГЛАСИТЬ"
		inv_btn.custom_minimum_size = Vector2(150, 46)
		inv_btn.add_theme_font_size_override("font_size", 15)
		inv_btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.48, 0.86, 0.9), Color(0.4, 0.8, 1.0, 0.6), 8))
		inv_btn.pressed.connect(func(): inv_btn.text = "ПРИГЛАШЁН ✓")
		row.add_child(inv_btn)

		var del_btn: Button = Button.new()
		del_btn.text = "УДАЛИТЬ"
		del_btn.custom_minimum_size = Vector2(130, 46)
		del_btn.add_theme_font_size_override("font_size", 15)
		del_btn.add_theme_stylebox_override("normal", _style_box(Color(0.78, 0.18, 0.20, 0.9), Color(1, 0.4, 0.4, 0.6), 8))
		var idx: int = i
		del_btn.pressed.connect(func():
			friends_list.remove_at(idx)
			_save_profile()
			_render_friends_tab()
		)
		row.add_child(del_btn)

# ==============================================================================
# 7. ВКЛАДКИ ИНВЕНТАРЬ И СНАРЯЖЕНИЕ
# ==============================================================================
func _render_inventory_tab() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_content_holder.add_child(scroll)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for w_key in WEAPONS_DATA.keys():
		var w_name: String = str(w_key)
		var skins: Array = WEAPONS_DATA[w_name]["skins"]
		for s_item in skins:
			var s_name: String = str(s_item)
			var is_eq: bool = (equipped_weapon == w_name and equipped_skin == s_name)
			var card: PanelContainer = PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var border_c: Color = Color(1.0, 0.75, 0.15, 0.95) if is_eq else Color(1, 1, 1, 0.18)
			card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.82), border_c, 12, 2 if is_eq else 1))
			grid.add_child(card)

			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 8)
			card.add_child(vb)

			var swatch: ColorRect = ColorRect.new()
			swatch.color = SKIN_COLORS.get(s_name, Color.GRAY)
			swatch.custom_minimum_size = Vector2(0, 26)
			vb.add_child(swatch)

			var title: Label = Label.new()
			title.text = "%s | %s" % [w_name, s_name]
			title.add_theme_font_size_override("font_size", 17)
			vb.add_child(title)

			var eq_btn: Button = Button.new()
			eq_btn.text = "ЭКИПИРОВАНО ✓" if is_eq else "ПРИМЕНИТЬ В РУКИ"
			eq_btn.custom_minimum_size = Vector2(0, 44)
			eq_btn.add_theme_font_size_override("font_size", 15)
			eq_btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.62, 0.28, 0.9) if is_eq else Color(0.16, 0.20, 0.28, 0.9), Color(1, 1, 1, 0.2), 8))
			eq_btn.pressed.connect(func():
				equipped_weapon = w_name
				equipped_skin = s_name
				_save_profile()
				_update_3d_visuals()
				_render_inventory_tab()
			)
			vb.add_child(eq_btn)

func _render_loadout_tab() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 14)
	tab_content_holder.add_child(vbox)

	var info: Label = Label.new()
	info.text = "Выберите основное или дополнительное оружие для оперативника в лобби и на полигоне:"
	info.add_theme_font_size_override("font_size", 18)
	vbox.add_child(info)

	for w_key in WEAPONS_DATA.keys():
		var w_name: String = str(w_key)
		var is_sel: bool = (equipped_weapon == w_name)
		var btn: Button = Button.new()
		btn.text = "%s   (Сторона: %s)   —   %s" % [w_name, str(WEAPONS_DATA[w_name]["side"]), "АКТИВНО В РУКАХ" if is_sel else "ВЫБРАТЬ"]
		btn.custom_minimum_size = Vector2(0, 58)
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_stylebox_override("normal", _style_box(Color(0.90, 0.52, 0.12, 0.92) if is_sel else Color(0.10, 0.13, 0.19, 0.85), Color(1, 0.8, 0.3, 0.6), 12))
		btn.pressed.connect(func():
			equipped_weapon = w_name
			equipped_skin = "Default"
			_save_profile()
			_update_3d_visuals()
			_render_loadout_tab()
		)
		vbox.add_child(btn)

# ==============================================================================
# 8. ВКЛАДКА НАСТРОЙКИ
# ==============================================================================
func _render_settings_tab() -> void:
	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.add_theme_constant_override("separation", 12)
	tab_content_holder.add_child(main_vbox)

	var sub_bar: HBoxContainer = HBoxContainer.new()
	sub_bar.add_theme_constant_override("separation", 10)
	main_vbox.add_child(sub_bar)

	var subtabs: Array[String] = ["ГРАФИКА", "ИГРА", "УПРАВЛЕНИЕ", "ПРИЦЕЛ И РУКИ"]
	for st in subtabs:
		var is_active: bool = (settings_subtab == st)
		var btn: Button = Button.new()
		btn.text = st
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 54)
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_stylebox_override("normal", _style_box(
			Color(0.95, 0.55, 0.12, 0.95) if is_active else Color(0.11, 0.14, 0.21, 0.85),
			Color(1, 0.82, 0.35, 0.85) if is_active else Color(1, 1, 1, 0.18),
			10, 2 if is_active else 1
		))
		var target_st: String = st
		btn.pressed.connect(func():
			settings_subtab = target_st
			_render_settings_tab()
		)
		sub_bar.add_child(btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)

	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)

	match settings_subtab:
		"ГРАФИКА":
			_build_settings_graphics(body)
		"ИГРА":
			_build_settings_game(body)
		"УПРАВЛЕНИЕ":
			_build_settings_controls(body)
		"ПРИЦЕЛ И РУКИ":
			_build_settings_crosshair_hands(body)

func _add_option_row(parent: VBoxContainer, title_text: String, options: Array, current_val: Variant, on_select: Callable) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.82), Color(1, 1, 1, 0.14), 12))
	parent.add_child(card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var lbl: Label = Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 18)
	hbox.add_child(lbl)

	for opt_item in options:
		var opt: Dictionary = opt_item as Dictionary
		var opt_label: String = str(opt["label"])
		var opt_val: Variant = opt["val"]
		var selected: bool = (opt_val == current_val)
		var b: Button = Button.new()
		b.text = opt_label
		b.custom_minimum_size = Vector2(125, 48)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", _style_box(
			Color(0.18, 0.62, 0.28, 0.95) if selected else Color(0.15, 0.18, 0.26, 0.9),
			Color(0.5, 1.0, 0.6, 0.7) if selected else Color(1, 1, 1, 0.16),
			9
		))
		b.pressed.connect(func():
			on_select.call(opt_val)
		)
		hbox.add_child(b)

func _add_slider_row(parent: VBoxContainer, title_text: String, min_v: float, max_v: float, step_v: float, current_v: float, format_str: String, on_change: Callable) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.82), Color(1, 1, 1, 0.14), 12))
	parent.add_child(card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	card.add_child(hbox)

	var lbl: Label = Label.new()
	lbl.text = title_text
	lbl.custom_minimum_size = Vector2(280, 0)
	lbl.add_theme_font_size_override("font_size", 18)
	hbox.add_child(lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = current_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(220, 44)
	hbox.add_child(slider)

	var val_lbl: Label = Label.new()
	val_lbl.text = format_str % current_v
	val_lbl.custom_minimum_size = Vector2(95, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 18)
	val_lbl.add_theme_color_override("font_color", Color(0.35, 0.88, 1.0))
	hbox.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = format_str % v
		on_change.call(v)
	)

func _build_settings_graphics(body: VBoxContainer) -> void:
	_add_option_row(body, "Лимит кадров (FPS):", [
		{"label": "30 FPS", "val": 30},
		{"label": "60 FPS", "val": 60},
		{"label": "120 FPS", "val": 120}
	], int(cfg_data["fps_limit"]), func(v: Variant):
		cfg_data["fps_limit"] = int(v)
		_save_profile()
		_apply_graphics_settings()
		_render_settings_tab()
	)

	_add_option_row(body, "Качество графики (iOS / Android):", [
		{"label": "НИЗКОЕ", "val": 0},
		{"label": "СРЕДНЕЕ", "val": 1},
		{"label": "ВЫСОКОЕ", "val": 2}
	], int(cfg_data["quality"]), func(v: Variant):
		cfg_data["quality"] = int(v)
		_save_profile()
		_apply_graphics_settings()
		_render_settings_tab()
	)

	_add_option_row(body, "Динамические тени:", [
		{"label": "ВЫКЛ", "val": false},
		{"label": "ВКЛ", "val": true}
	], bool(cfg_data["shadows"]), func(v: Variant):
		cfg_data["shadows"] = bool(v)
		_save_profile()
		_apply_graphics_settings()
		_render_settings_tab()
	)

	_add_slider_row(body, "Яркость сцены:", 0.5, 1.6, 0.05, float(cfg_data["brightness"]), "%.2f", func(v: float):
		cfg_data["brightness"] = v
		_save_profile()
		_apply_graphics_settings()
	)

func _build_settings_game(body: VBoxContainer) -> void:
	_add_option_row(body, "Счётчик FPS и пинга в бою:", [
		{"label": "ВЫКЛ", "val": false},
		{"label": "ВКЛ", "val": true}
	], bool(cfg_data["show_fps_ping"]), func(v: Variant):
		cfg_data["show_fps_ping"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_option_row(body, "Автоподбор оружия:", [
		{"label": "ВЫКЛ", "val": false},
		{"label": "ВКЛ", "val": true}
	], bool(cfg_data["auto_pickup"]), func(v: Variant):
		cfg_data["auto_pickup"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_option_row(body, "Автоперезарядка при пустом магазине:", [
		{"label": "ВЫКЛ", "val": false},
		{"label": "ВКЛ", "val": true}
	], bool(cfg_data["auto_reload"]), func(v: Variant):
		cfg_data["auto_reload"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_slider_row(body, "Угол обзора камеры (FOV):", 60.0, 100.0, 1.0, float(cfg_data["fov"]), "%.0f°", func(v: float):
		cfg_data["fov"] = v
		_save_profile()
	)

func _build_settings_controls(body: VBoxContainer) -> void:
	_add_slider_row(body, "Чувствительность пальца:", 0.4, 6.0, 0.1, float(cfg_data["sensitivity"]), "%.1f", func(v: float):
		cfg_data["sensitivity"] = v
		_save_profile()
	)

	_add_option_row(body, "Гироскоп телефона:", [
		{"label": "ВЫКЛ", "val": false},
		{"label": "ВКЛ", "val": true}
	], bool(cfg_data["gyro_enabled"]), func(v: Variant):
		cfg_data["gyro_enabled"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_slider_row(body, "Чувствительность гироскопа:", 0.2, 5.0, 0.1, float(cfg_data["gyro_sens"]), "%.1f", func(v: float):
		cfg_data["gyro_sens"] = v
		_save_profile()
	)

	_add_slider_row(body, "Сглаживание камеры:", 0.0, 0.5, 0.02, float(cfg_data["camera_smoothing"]), "%.2f", func(v: float):
		cfg_data["camera_smoothing"] = v
		_save_profile()
	)

	var hud_btn: Button = Button.new()
	hud_btn.text = "ОТКРЫТЬ РЕДАКТОР РАСКЛАДКИ КНОПОК (HUD)"
	hud_btn.custom_minimum_size = Vector2(0, 62)
	hud_btn.add_theme_font_size_override("font_size", 19)
	hud_btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.48, 0.88, 0.95), Color(0.5, 0.85, 1.0, 0.8), 12, 2))
	hud_btn.pressed.connect(_open_hud_editor)
	body.add_child(hud_btn)

func _build_settings_crosshair_hands(body: VBoxContainer) -> void:
	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	body.add_child(split)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 10)
	split.add_child(left_col)

	_add_option_row(left_col, "Положение оружия в руках:", [
		{"label": "ПРАВАЯ РУКА", "val": true},
		{"label": "ЛЕВАЯ РУКА", "val": false}
	], bool(cfg_data["right_hand"]), func(v: Variant):
		cfg_data["right_hand"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_slider_row(left_col, "Сдвиг рук по горизонтали (X):", -0.25, 0.25, 0.01, float(cfg_data["vm_offset_x"]), "%.2f", func(v: float):
		cfg_data["vm_offset_x"] = v
		_save_profile()
	)

	_add_slider_row(left_col, "Сдвиг рук по вертикали (Y):", -0.25, 0.25, 0.01, float(cfg_data["vm_offset_y"]), "%.2f", func(v: float):
		cfg_data["vm_offset_y"] = v
		_save_profile()
	)

	_add_slider_row(left_col, "Отдаление рук от экрана (Z):", -0.30, 0.30, 0.01, float(cfg_data["vm_offset_z"]), "%.2f", func(v: float):
		cfg_data["vm_offset_z"] = v
		_save_profile()
	)

	_add_slider_row(left_col, "Размер прицела:", 4.0, 28.0, 1.0, float(cfg_data["ch_size"]), "%.0f", func(v: float):
		cfg_data["ch_size"] = v
		_save_profile()
		if is_instance_valid(crosshair_preview_ctrl):
			crosshair_preview_ctrl.queue_redraw()
	)

	_add_slider_row(left_col, "Толщина линий прицела:", 1.0, 6.0, 0.5, float(cfg_data["ch_thickness"]), "%.1f", func(v: float):
		cfg_data["ch_thickness"] = v
		_save_profile()
		if is_instance_valid(crosshair_preview_ctrl):
			crosshair_preview_ctrl.queue_redraw()
	)

	_add_slider_row(left_col, "Зазор в центре прицела:", 0.0, 16.0, 1.0, float(cfg_data["ch_gap"]), "%.0f", func(v: float):
		cfg_data["ch_gap"] = v
		_save_profile()
		if is_instance_valid(crosshair_preview_ctrl):
			crosshair_preview_ctrl.queue_redraw()
	)

	_add_option_row(left_col, "Точка в центре прицела:", [
		{"label": "НЕТ", "val": false},
		{"label": "ЕСТЬ", "val": true}
	], bool(cfg_data["ch_dot"]), func(v: Variant):
		cfg_data["ch_dot"] = bool(v)
		_save_profile()
		_render_settings_tab()
	)

	_add_option_row(left_col, "Цвет прицела:", [
		{"label": "ЗЕЛ", "val": 0},
		{"label": "ГОЛ", "val": 1},
		{"label": "ЖЁЛ", "val": 2},
		{"label": "КРА", "val": 3},
		{"label": "БЕЛ", "val": 4}
	], int(cfg_data["ch_color_idx"]), func(v: Variant):
		cfg_data["ch_color_idx"] = int(v)
		_save_profile()
		_render_settings_tab()
	)

	var preview_panel: PanelContainer = PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(270, 320)
	preview_panel.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.08, 0.12, 0.88), Color(1, 0.72, 0.15, 0.5), 14, 2))
	split.add_child(preview_panel)

	var pv_vbox: VBoxContainer = VBoxContainer.new()
	preview_panel.add_child(pv_vbox)

	var pv_lbl: Label = Label.new()
	pv_lbl.text = "ЖИВОЙ ПРЕДПРОСМОТР"
	pv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv_lbl.add_theme_font_size_override("font_size", 16)
	pv_lbl.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	pv_vbox.add_child(pv_lbl)

	crosshair_preview_ctrl = Control.new()
	crosshair_preview_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crosshair_preview_ctrl.draw.connect(_draw_crosshair_preview)
	pv_vbox.add_child(crosshair_preview_ctrl)

func _draw_crosshair_preview() -> void:
	if not is_instance_valid(crosshair_preview_ctrl):
		return
	var c: Vector2 = crosshair_preview_ctrl.size * 0.5
	var col: Color = CH_COLORS[int(cfg_data["ch_color_idx"]) % CH_COLORS.size()]
	var sz: float = float(cfg_data["ch_size"])
	var th: float = float(cfg_data["ch_thickness"])
	var gap: float = float(cfg_data["ch_gap"])

	crosshair_preview_ctrl.draw_circle(c, 75.0, Color(0.18, 0.22, 0.28, 0.45))

	crosshair_preview_ctrl.draw_line(Vector2(c.x - gap - sz, c.y), Vector2(c.x - gap, c.y), col, th)
	crosshair_preview_ctrl.draw_line(Vector2(c.x + gap, c.y), Vector2(c.x + gap + sz, c.y), col, th)
	crosshair_preview_ctrl.draw_line(Vector2(c.x, c.y - gap - sz), Vector2(c.x, c.y - gap), col, th)
	crosshair_preview_ctrl.draw_line(Vector2(c.x, c.y + gap), Vector2(c.x, c.y + gap + sz), col, th)

	if bool(cfg_data["ch_dot"]):
		crosshair_preview_ctrl.draw_rect(Rect2(c.x - th * 0.5, c.y - th * 0.5, th, th), col, true)

# ==============================================================================
# 9. ПОЛНОЭКРАННЫЙ РЕДАКТОР РАСКЛАДКИ КНОПОК (HUD)
# ==============================================================================
const HUD_LABELS: Dictionary = {
	"joystick": "СТИК ДВИЖЕНИЯ",
	"fire_right": "ОГОНЬ (ПРАВ)",
	"fire_left": "ОГОНЬ (ЛЕВ)",
	"jump": "ПРЫЖОК",
	"crouch": "ПРИСЕД",
	"reload": "ПЕРЕЗАРЯДКА",
	"scope": "ПРИЦЕЛ"
}

func _build_hud_editor_overlay(root: Control) -> void:
	hud_editor_overlay = Panel.new()
	hud_editor_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_editor_overlay.visible = false
	hud_editor_overlay.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.06, 0.09, 0.84), Color(0.25, 0.75, 1.0, 0.6), 0, 2))
	root.add_child(hud_editor_overlay)

	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_panel.offset_left = -390
	top_panel.offset_right = 390
	top_panel.offset_top = 14
	top_panel.offset_bottom = 128
	top_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.17, 0.95), Color(1, 0.75, 0.15, 0.6), 14, 2))
	hud_editor_overlay.add_child(top_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	top_panel.add_child(vbox)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	vbox.add_child(row1)

	var hint: Label = Label.new()
	hint.text = "Перетаскивайте кнопки пальцем"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 17)
	row1.add_child(hint)

	var reset_btn: Button = Button.new()
	reset_btn.text = "СБРОС HUD"
	reset_btn.custom_minimum_size = Vector2(140, 44)
	reset_btn.add_theme_font_size_override("font_size", 15)
	reset_btn.add_theme_stylebox_override("normal", _style_box(Color(0.75, 0.25, 0.18, 0.95), Color(1, 0.5, 0.4, 0.6), 8))
	reset_btn.pressed.connect(_reset_hud_defaults)
	row1.add_child(reset_btn)

	var done_btn: Button = Button.new()
	done_btn.text = "СОХРАНИТЬ И ВЫЙТИ"
	done_btn.custom_minimum_size = Vector2(210, 44)
	done_btn.add_theme_font_size_override("font_size", 15)
	done_btn.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.65, 0.28, 0.95), Color(0.45, 1.0, 0.55, 0.7), 8))
	done_btn.pressed.connect(func():
		_save_profile()
		hud_editor_overlay.visible = false
	)
	row1.add_child(done_btn)

	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	vbox.add_child(row2)

	var sz_lbl: Label = Label.new()
	sz_lbl.text = "Размер:"
	sz_lbl.add_theme_font_size_override("font_size", 16)
	row2.add_child(sz_lbl)

	hud_scale_slider = HSlider.new()
	hud_scale_slider.min_value = 0.6
	hud_scale_slider.max_value = 1.6
	hud_scale_slider.step = 0.05
	hud_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_scale_slider.value_changed.connect(func(v: float):
		hud_layout[selected_hud_key]["scale"] = v
		_sync_hud_editor_widgets()
	)
	row2.add_child(hud_scale_slider)

	var al_lbl: Label = Label.new()
	al_lbl.text = "Прозрачность:"
	al_lbl.add_theme_font_size_override("font_size", 16)
	row2.add_child(al_lbl)

	hud_alpha_slider = HSlider.new()
	hud_alpha_slider.min_value = 0.25
	hud_alpha_slider.max_value = 1.0
	hud_alpha_slider.step = 0.05
	hud_alpha_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_alpha_slider.value_changed.connect(func(v: float):
		hud_layout[selected_hud_key]["alpha"] = v
		_sync_hud_editor_widgets()
	)
	row2.add_child(hud_alpha_slider)

	for hk in hud_layout.keys():
		var key_copy: String = str(hk)
		var item: Button = Button.new()
		item.text = str(HUD_LABELS.get(key_copy, key_copy))
		item.custom_minimum_size = Vector2(120, 74)
		item.add_theme_font_size_override("font_size", 14)
		item.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventScreenTouch:
				var tev: InputEventScreenTouch = ev as InputEventScreenTouch
				if tev.pressed:
					selected_hud_key = key_copy
					dragging_hud_key = key_copy
					hud_scale_slider.value = float(hud_layout[key_copy]["scale"])
					hud_alpha_slider.value = float(hud_layout[key_copy]["alpha"])
					_sync_hud_editor_widgets()
				else:
					dragging_hud_key = ""
			elif ev is InputEventScreenDrag and dragging_hud_key == key_copy:
				var dev: InputEventScreenDrag = ev as InputEventScreenDrag
				var cur_pos: Vector2 = hud_layout[key_copy]["pos"]
				hud_layout[key_copy]["pos"] = cur_pos + dev.relative
				_sync_hud_editor_widgets()
		)
		hud_editor_overlay.add_child(item)
		hud_editor_buttons[key_copy] = item

func _open_hud_editor() -> void:
	hud_editor_overlay.visible = true
	hud_scale_slider.value = float(hud_layout[selected_hud_key]["scale"])
	hud_alpha_slider.value = float(hud_layout[selected_hud_key]["alpha"])
	_sync_hud_editor_widgets()

func _sync_hud_editor_widgets() -> void:
	for hk in hud_editor_buttons.keys():
		var key_str: String = str(hk)
		var b: Button = hud_editor_buttons[key_str]
		var info: Dictionary = hud_layout[key_str]
		var sc: float = float(info["scale"])
		var al: float = float(info["alpha"])
		b.position = info["pos"]
		b.scale = Vector2(sc, sc)
		b.modulate.a = al
		var is_sel: bool = (key_str == selected_hud_key)
		b.add_theme_stylebox_override("normal", _style_box(
			Color(0.95, 0.55, 0.12, 0.9) if is_sel else Color(0.14, 0.18, 0.26, 0.88),
			Color(1, 0.9, 0.3, 1.0) if is_sel else Color(1, 1, 1, 0.35),
			14, 2
		))

func _reset_hud_defaults() -> void:
	hud_layout = {
		"joystick": {"pos": Vector2(180, 520), "scale": 1.0, "alpha": 0.8},
		"fire_right": {"pos": Vector2(1020, 480), "scale": 1.1, "alpha": 0.85},
		"fire_left": {"pos": Vector2(180, 260), "scale": 0.9, "alpha": 0.75},
		"jump": {"pos": Vector2(1140, 340), "scale": 1.0, "alpha": 0.8},
		"crouch": {"pos": Vector2(1140, 560), "scale": 0.95, "alpha": 0.8},
		"reload": {"pos": Vector2(960, 580), "scale": 0.95, "alpha": 0.8},
		"scope": {"pos": Vector2(1130, 200), "scale": 0.95, "alpha": 0.8}
	}
	_sync_hud_editor_widgets()

# ==============================================================================
# 10. АВТОМАТИЧЕСКИЙ ОНЛАЙН-ПОИСК И ЗАПУСК КАТКИ
# ==============================================================================
func _cycle_game_mode() -> void:
	var modes: Array[String] = ["ЗАКЛАДКА БОМБЫ", "ТРЕНИРОВКА"]
	var idx: int = modes.find(current_mode)
	current_mode = modes[(idx + 1) % modes.size()]
	mode_btn.text = "РЕЖИМ: " + current_mode

func _build_match_overlays(root: Control) -> void:
	ready_overlay = Panel.new()
	ready_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ready_overlay.visible = false
	ready_overlay.add_theme_stylebox_override("panel", _style_box(Color(0.03, 0.05, 0.08, 0.82), Color(0.2, 0.9, 0.4, 0.6), 0, 0))
	root.add_child(ready_overlay)

	var box: PanelContainer = PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -135
	box.offset_bottom = 135
	box.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.12, 0.17, 0.96), Color(0.25, 0.95, 0.45, 0.9), 16, 2))
	ready_overlay.add_child(box)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	box.add_child(vb)

	var title: Label = Label.new()
	title.text = "ВАША ИГРА ГОТОВА!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.35, 1.0, 0.5))
	vb.add_child(title)

	ready_sub_lbl = Label.new()
	ready_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ready_sub_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(ready_sub_lbl)

	var accept_btn: Button = Button.new()
	accept_btn.text = "ПРИНЯТЬ"
	accept_btn.custom_minimum_size = Vector2(260, 64)
	accept_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	accept_btn.add_theme_font_size_override("font_size", 22)
	accept_btn.add_theme_stylebox_override("normal", _style_box(Color(0.14, 0.72, 0.28, 1.0), Color(0.6, 1.0, 0.7, 0.9), 12, 2))
	accept_btn.pressed.connect(_on_accept_match_pressed)
	vb.add_child(accept_btn)

	loading_overlay = Panel.new()
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.visible = false
	loading_overlay.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.06, 0.09, 0.96), Color(1, 0.7, 0.15, 0.5), 0, 0))
	root.add_child(loading_overlay)

	var l_vb: VBoxContainer = VBoxContainer.new()
	l_vb.set_anchors_preset(Control.PRESET_CENTER)
	l_vb.offset_left = -280
	l_vb.offset_right = 280
	l_vb.offset_top = -70
	l_vb.offset_bottom = 70
	l_vb.add_theme_constant_override("separation", 14)
	loading_overlay.add_child(l_vb)

	loading_status_lbl = Label.new()
	loading_status_lbl.text = "ПОДКЛЮЧЕНИЕ К ОНЛАЙН-КАТКЕ..."
	loading_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status_lbl.add_theme_font_size_override("font_size", 22)
	loading_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.22))
	l_vb.add_child(loading_status_lbl)

	loading_bar = ProgressBar.new()
	loading_bar.min_value = 0
	loading_bar.max_value = 100
	loading_bar.value = 0
	loading_bar.custom_minimum_size = Vector2(540, 28)
	l_vb.add_child(loading_bar)

func _on_start_match_pressed() -> void:
	_save_profile()
	ready_sub_lbl.text = "Режим: %s   |   Сторона: %s   |   Оружие: %s" % [current_mode, side, equipped_weapon]
	play_btn.text = "ПОИСК ИГРЫ..."
	await get_tree().create_timer(0.45).timeout
	play_btn.text = "НАЧАТЬ"
	ready_overlay.visible = true

func _on_accept_match_pressed() -> void:
	ready_overlay.visible = false
	loading_overlay.visible = true
	loading_status_lbl.text = "ПОДКЛЮЧЕНИЕ К ОНЛАЙН-СЕРВЕРУ..."
	_save_profile()

	var net: Node = get_node_or_null("/root/Network")
	if net != null:
		net.start_auto_matchmaking(current_mode)
	else:
		_on_network_match_ready(current_mode)

func _on_network_match_ready(mode_name: String) -> void:
	loading_overlay.visible = true
	loading_status_lbl.text = "ЗАГРУЗКА КАРТЫ: " + mode_name + "..."

	var tw: Tween = create_tween()
	tw.tween_property(loading_bar, "value", 100.0, 0.65)
	await tw.finished

	var is_bomb: bool = (mode_name == "ЗАКЛАДКА БОМБЫ")
	var target_tscn: String = "res://mirage.tscn" if is_bomb else "res://training.tscn"
	var target_gd: String = "res://mirage.gd" if is_bomb else "res://training.gd"

	if ResourceLoader.exists(target_tscn):
		get_tree().change_scene_to_file(target_tscn)
		return

	if ResourceLoader.exists(target_gd):
		var next_node: Node3D = Node3D.new()
		next_node.name = "MirageBombRoot" if is_bomb else "TrainingRoot"
		next_node.set_script(load(target_gd))
		var tree: SceneTree = get_tree()
		var old_scene: Node = tree.current_scene
		tree.root.add_child(next_node)
		tree.current_scene = next_node
		if old_scene != null and is_instance_valid(old_scene):
			old_scene.queue_free()
		else:
			queue_free()
	else:
		loading_status_lbl.text = "Ошибка: не найден файл " + target_gd
