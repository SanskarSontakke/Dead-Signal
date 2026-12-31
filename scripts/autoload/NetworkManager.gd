extends Node

const GAME_PORT := 7777
const DISCOVERY_PORT := 7778
const MAX_PLAYERS := 6

signal squad_changed
signal rooms_updated

var is_hosting := false
var is_connected_lan := false
var squad: Array[Dictionary] = []
var discovered_rooms: Dictionary = {} # ip -> {name, count, time}

var _peer: ENetMultiplayerPeer = null
var _udp_broadcast: PacketPeerUDP = null
var _udp_listen: PacketPeerUDP = null
var _broadcast_timer := 0.0

func _ready() -> void:
	_reset_solo_squad()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)

func _reset_solo_squad() -> void:
	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	var w_id: String = str(SaveManager.data.get("selected_primary", "carbine_tac"))
	squad = [
		{ "id": 1, "name": "Operator-01", "char_id": ch_id, "weapon_id": w_id, "is_host": true, "is_self": true, "ready": true }
	]
	squad_changed.emit()

func refresh_self_member() -> void:
	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	var w_id: String = str(SaveManager.data.get("selected_primary", "carbine_tac"))
	for i in range(squad.size()):
		if bool(squad[i].get("is_self", false)):
			squad[i]["char_id"] = ch_id
			squad[i]["weapon_id"] = w_id
	squad_changed.emit()

func add_sim_teammate() -> void:
	if squad.size() >= MAX_PLAYERS:
		return
	var pool := [
		{ "name": "Kestrel-2", "char_id": "medic", "weapon_id": "smg_compact" },
		{ "name": "Vex-3", "char_id": "technician", "weapon_id": "carbine_tac" },
		{ "name": "Rook-4", "char_id": "vanguard", "weapon_id": "shotgun_pump" },
		{ "name": "Magpie-5", "char_id": "scavenger", "weapon_id": "smg_compact" },
		{ "name": "Ghost-6", "char_id": "marksman", "weapon_id": "marksman_bolt" }
	]
	var pick: Dictionary = pool[(squad.size() - 1) % pool.size()]
	squad.append({
		"id": 100 + squad.size(),
		"name": pick["name"],
		"char_id": pick["char_id"],
		"weapon_id": pick["weapon_id"],
		"is_host": false,
		"is_self": false,
		"ready": true
	})
	squad_changed.emit()

func host_room() -> bool:
	leave_room()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(GAME_PORT, MAX_PLAYERS - 1)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = _peer
	is_hosting = true
	is_connected_lan = true
	_udp_broadcast = PacketPeerUDP.new()
	_udp_broadcast.set_broadcast_enabled(true)
	_udp_broadcast.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	return true

func start_discovery() -> void:
	if _udp_listen == null:
		_udp_listen = PacketPeerUDP.new()
		_udp_listen.bind(DISCOVERY_PORT)

func stop_discovery() -> void:
	if _udp_listen != null:
		_udp_listen.close()
		_udp_listen = null

func join_room(ip: String) -> bool:
	leave_room()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(ip.strip_edges(), GAME_PORT)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = _peer
	is_hosting = false
	is_connected_lan = true
	return true

func leave_room() -> void:
	if _udp_broadcast != null:
		_udp_broadcast.close()
		_udp_broadcast = null
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	is_hosting = false
	is_connected_lan = false
	_reset_solo_squad()

func _process(delta: float) -> void:
	if is_hosting and _udp_broadcast != null:
		_broadcast_timer += delta
		if _broadcast_timer >= 1.5:
			_broadcast_timer = 0.0
			var payload := JSON.stringify({
				"game": "dead_signal",
				"name": "Operator-01's Squad",
				"count": squad.size(),
				"port": GAME_PORT
			})
			_udp_broadcast.put_packet(payload.to_utf8_buffer())

	if _udp_listen != null and _udp_listen.get_available_packet_count() > 0:
		while _udp_listen.get_available_packet_count() > 0:
			var pkt := _udp_listen.get_packet()
			var ip := _udp_listen.get_packet_ip()
			var parsed = JSON.parse_string(pkt.get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY and parsed.get("game") == "dead_signal":
				discovered_rooms[ip] = {
					"ip": ip,
					"name": str(parsed.get("name", "LAN Squad")),
					"count": int(parsed.get("count", 1)),
					"time": Time.get_ticks_msec()
				}
				rooms_updated.emit()

func _on_peer_connected(id: int) -> void:
	if is_hosting:
		squad.append({
			"id": id,
			"name": "Peer-%d" % id,
			"char_id": "scout",
			"weapon_id": "carbine_tac",
			"is_host": false,
			"is_self": false,
			"ready": true
		})
		squad_changed.emit()

func _on_peer_disconnected(id: int) -> void:
	squad = squad.filter(func(m: Dictionary) -> bool: return int(m.get("id", 0)) != id)
	squad_changed.emit()

func _on_connected_to_server() -> void:
	is_connected_lan = true
	squad_changed.emit()

func _on_connection_failed() -> void:
	leave_room()
