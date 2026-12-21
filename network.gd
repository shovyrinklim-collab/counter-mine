# ==============================================================================
# COUNTER MINE — АВТОМАТИЧЕСКИЙ ОНЛАЙН-ПОДБОР (res://network.gd)
# ==============================================================================
extends Node

const PUBLIC_SERVER_IP: String = "127.0.0.1"
const SERVER_PORT: int = 7777
const MAX_PLAYERS: int = 10

signal match_ready_to_launch(mode_name: String)
signal players_updated

var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
var connected_players: Dictionary = {}
var is_online_active: bool = false
var pending_mode: String = "ЗАКЛАДКА БОМБЫ"

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _get_local_profile_dict() -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	var data: Dictionary = {
		"peer_id": multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1,
		"player_id": 1,
		"name": "Player",
		"side": "T",
		"weapon": "AK-47",
		"skin": "Default"
	}
	if cfg.load("user://profile.cfg") == OK:
		data["player_id"] = int(cfg.get_value("profile", "player_id", 1))
		data["name"] = str(cfg.get_value("profile", "player_name", "Player"))
		data["side"] = str(cfg.get_value("profile", "side", "T"))
		data["weapon"] = str(cfg.get_value("profile", "equipped_weapon", "AK-47"))
		data["skin"] = str(cfg.get_value("profile", "equipped_skin", "Default"))
	return data

# ==============================================================================
# 1. АВТОМАТИЧЕСКИЙ ПОИСК И ПОДКЛЮЧЕНИЕ ПРИ НАЖАТИИ «НАЧАТЬ»
# ==============================================================================
func start_auto_matchmaking(mode_name: String) -> void:
	pending_mode = mode_name
	if mode_name == "ТРЕНИРОВКА":
		disconnect_network()
		match_ready_to_launch.emit(mode_name)
		return

	if is_online_active and multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			rpc("_rpc_launch_match_for_all", mode_name)
		else:
			match_ready_to_launch.emit(mode_name)
		return

	disconnect_network()
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(PUBLIC_SERVER_IP, SERVER_PORT)
	if err != OK:
		_become_match_host()
		return

	multiplayer.multiplayer_peer = peer
	get_tree().create_timer(1.0).timeout.connect(func():
		if not is_online_active and multiplayer.has_multiplayer_peer():
			_become_match_host()
	)

func _become_match_host() -> void:
	disconnect_network()
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(SERVER_PORT, MAX_PLAYERS)
	if err == OK:
		multiplayer.multiplayer_peer = peer
		is_online_active = true
		var my_info: Dictionary = _get_local_profile_dict()
		my_info["peer_id"] = 1
		connected_players[1] = my_info
		players_updated.emit()

	match_ready_to_launch.emit(pending_mode)

func disconnect_network() -> void:
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	if peer != null:
		peer.close()
	connected_players.clear()
	is_online_active = false

# ==============================================================================
# 2. СИНХРОНИЗАЦИЯ ИГРОКОВ В КАТКЕ
# ==============================================================================
func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		rpc_id(id, "_rpc_receive_roster", connected_players)

func _on_peer_disconnected(id: int) -> void:
	if connected_players.has(id):
		connected_players.erase(id)
	players_updated.emit()

func _on_connected_to_server() -> void:
	is_online_active = true
	var my_id: int = multiplayer.get_unique_id()
	var my_info: Dictionary = _get_local_profile_dict()
	my_info["peer_id"] = my_id
	connected_players[my_id] = my_info
	rpc("_rpc_register_player", my_info)
	players_updated.emit()
	match_ready_to_launch.emit(pending_mode)

func _on_connection_failed() -> void:
	_become_match_host()

func _on_server_disconnected() -> void:
	disconnect_network()

@rpc("any_peer", "reliable")
func _rpc_register_player(p_info: Dictionary) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		sender_id = int(p_info.get("peer_id", 1))
	p_info["peer_id"] = sender_id
	connected_players[sender_id] = p_info
	if multiplayer.is_server():
		rpc("_rpc_receive_roster", connected_players)
	players_updated.emit()

@rpc("authority", "reliable")
func _rpc_receive_roster(roster: Dictionary) -> void:
	connected_players = roster.duplicate(true)
	players_updated.emit()

@rpc("authority", "call_local", "reliable")
func _rpc_launch_match_for_all(mode_name: String) -> void:
	match_ready_to_launch.emit(mode_name)
