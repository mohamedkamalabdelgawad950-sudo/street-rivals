extends Node
class_name NetSession

## LAN session: an ENet host or client, the lobby, the 20 Hz snapshot stream and
## the control relay. Nothing else in the game talks to peers directly.
##
## Host:   create_server() -> peers join -> everyone ready -> start_race()
## Client: join() -> lobby -> host starts -> snapshot_received() every 50 ms
##
## The join code is only a friendlier spelling of "ip:port" (NetProtocol). There
## is no relay and no online room: both players have to be on the same network.

signal lobby_changed(players: Array, started: bool)
signal joined(index: int)
signal join_failed(reason: String)
signal race_started
signal snapshot_received(server_time: float, packet: PackedFloat32Array)
signal peer_control(peer_id: int, control: Dictionary)
signal peer_left(peer_id: int)
signal closed(reason: String)

enum Mode { OFFLINE, HOST, CLIENT }

const DEFAULT_PORT := 47810
const DISCOVERY_PORT := 47811
const MAX_PLAYERS := 4
const BEACON_MAGIC := "SRRIVALS1"

var mode := Mode.OFFLINE
var players: Array = []          # [{id, name, color, ready, car}]
var started := false
var my_name := "PLAYER"
var my_color := 0
var my_index := -1
var host_ip := ""
var host_port := DEFAULT_PORT
var code := ""
var discovered: Array = []       # [{name, ip, port, code}]
var last_error := ""
var _announced := -1

var _peer: ENetMultiplayerPeer
var _controls := {}              # peer id -> control dictionary (host side)
var _seq := 0
var _udp: PacketPeerUDP
var _beacon_t := 0.0
var _listening := false


func _ready() -> void:
	name = "NetSession"
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _process(delta: float) -> void:
	if mode == Mode.HOST and _udp != null:
		_beacon_t += delta
		if _beacon_t >= 1.0:
			_beacon_t = 0.0
			_send_beacon()
	elif _listening and _udp != null:
		_poll_beacons()


func is_host() -> bool:
	return mode == Mode.HOST


func is_client() -> bool:
	return mode == Mode.CLIENT


func is_online() -> bool:
	return mode != Mode.OFFLINE


# --- hosting and joining -----------------------------------------------------

func create_server(port: int, player_name: String, color: int) -> void:
	my_name = player_name
	my_color = color
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		last_error = "could not open port %d (error %d)" % [port, err]
		join_failed.emit(last_error)
		return
	multiplayer.multiplayer_peer = _peer
	mode = Mode.HOST
	host_port = port
	host_ip = _lan_ip()
	code = NetProtocol.encode_address(host_ip, port)
	my_index = 0
	started = false
	players = [{"id": 1, "name": my_name, "color": my_color, "ready": true, "car": 0}]
	lobby_changed.emit(players, started)
	_start_beacon()


func join(target: String, player_name: String, color: int) -> void:
	my_name = player_name
	my_color = color
	var t := NetProtocol.parse_target(target, DEFAULT_PORT)
	if not t.get("ok", false):
		last_error = "that is not a join code or an ip:port"
		join_failed.emit(last_error)
		return
	host_ip = t["ip"]
	host_port = t["port"]
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(host_ip, host_port)
	if err != OK:
		last_error = "could not reach %s:%d (error %d)" % [host_ip, host_port, err]
		join_failed.emit(last_error)
		return
	multiplayer.multiplayer_peer = _peer
	mode = Mode.CLIENT
	started = false
	_start_listening()


func close(reason := "") -> void:
	_do_close(reason)


## Swapping the peer inside a multiplayer callback (server_disconnected,
## connection_failed, peer_disconnected) crashes the engine, so those paths
## defer the swap by one frame.
func _close_deferred(reason: String) -> void:
	call_deferred("_do_close", reason)


func _do_close(reason := "") -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_stop_beacon()
	mode = Mode.OFFLINE
	started = false
	players = []
	my_index = -1
	_announced = -1
	_controls.clear()
	if reason != "":
		closed.emit(reason)


func set_ready(ready_state: bool) -> void:
	if mode == Mode.OFFLINE:
		return
	if mode == Mode.HOST:
		for p in players:
			if p["id"] == 1:
				p["ready"] = ready_state
		_broadcast_lobby()
	else:
		_rpc_set_ready.rpc_id(1, ready_state)


func can_start() -> bool:
	if mode != Mode.HOST or started:
		return false
	if players.size() < 1:
		return false
	for p in players:
		if not p["ready"]:
			return false
	return true


func start_race() -> void:
	if not can_start():
		return
	started = true
	_broadcast_lobby()
	_rpc_race_start.rpc()
	race_started.emit()


# --- per-frame traffic ------------------------------------------------------

func broadcast_snapshot(packet: PackedFloat32Array) -> void:
	if mode != Mode.HOST or not started:
		return
	_rpc_snapshot.rpc(packet)


func send_control(control: Dictionary) -> void:
	if mode != Mode.CLIENT:
		return
	_seq += 1
	var packet := NetProtocol.pack_control(
		control.get("throttle", 0.0),
		control.get("brake", 0.0),
		control.get("steer", 0.0),
		control.get("handbrake", false),
		_seq)
	_rpc_control.rpc(packet)


func control_for(peer_id: int) -> Dictionary:
	return _controls.get(peer_id, {})


# --- rpcs -------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_join(player_name: String, color: int) -> void:
	if mode != Mode.HOST:
		return
	var id := multiplayer.get_remote_sender_id()
	if players.size() >= MAX_PLAYERS:
		_rpc_join_denied.rpc_id(id, "room is full")
		return
	var used := []
	for p in players:
		used.append(p["car"])
	var car := -1
	for i in MAX_PLAYERS:
		if not used.has(i):
			car = i
			break
	if car < 0:
		_rpc_join_denied.rpc_id(id, "no free car")
		return
	players.append({"id": id, "name": player_name, "color": color, "ready": false, "car": car})
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable")
func _rpc_join_denied(reason: String) -> void:
	last_error = reason
	join_failed.emit(reason)
	_close_deferred("")


@rpc("authority", "call_remote", "reliable")
func _rpc_lobby(roster: Array, is_started: bool) -> void:
	if mode != Mode.CLIENT:
		return
	players = roster
	started = is_started
	my_index = _find_my_index()
	lobby_changed.emit(players, started)
	if my_index >= 0 and my_index != _announced:
		_announced = my_index
		joined.emit(my_index)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_ready(ready_state: bool) -> void:
	if mode != Mode.HOST:
		return
	var id := multiplayer.get_remote_sender_id()
	for p in players:
		if p["id"] == id:
			p["ready"] = ready_state
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable")
func _rpc_race_start() -> void:
	if mode != Mode.CLIENT:
		return
	started = true
	race_started.emit()


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_snapshot(packet: PackedFloat32Array) -> void:
	if mode != Mode.CLIENT:
		return
	if packet.size() < NetProtocol.HEADER_FIELDS:
		return
	snapshot_received.emit(packet[1], packet)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_control(packet: PackedFloat32Array) -> void:
	if mode != Mode.HOST:
		return
	var c := NetProtocol.unpack_control(packet)
	if c.is_empty():
		return
	# never let a peer push raw numbers into the host's physics: a client that
	# sends throttle 1000 would otherwise launch its car into orbit
	c["throttle"] = clampf(c["throttle"], 0.0, 1.0)
	c["brake"] = clampf(c["brake"], 0.0, 1.0)
	c["steer"] = clampf(c["steer"], -1.0, 1.0)
	var id := multiplayer.get_remote_sender_id()
	_controls[id] = c
	peer_control.emit(id, c)


# --- connection events ------------------------------------------------------

func _on_peer_connected(id: int) -> void:
	if mode == Mode.HOST:
		print("NET: peer %d connected" % id)


func _on_peer_disconnected(id: int) -> void:
	_controls.erase(id)
	peer_left.emit(id)
	if mode == Mode.HOST:
		for i in range(players.size() - 1, -1, -1):
			if players[i]["id"] == id:
				players.remove_at(i)
		_broadcast_lobby()
	elif mode == Mode.CLIENT:
		_close_deferred("host left the room")


func _on_connected_to_server() -> void:
	if mode != Mode.CLIENT:
		return
	_rpc_request_join.rpc_id(1, my_name, my_color)


func _on_connection_failed() -> void:
	if mode != Mode.CLIENT:
		return
	last_error = "could not reach %s:%d" % [host_ip, host_port]
	join_failed.emit(last_error)
	_close_deferred("")


func _on_server_disconnected() -> void:
	if mode == Mode.CLIENT:
		_close_deferred("host left the room")


func _broadcast_lobby() -> void:
	lobby_changed.emit(players, started)
	if mode == Mode.HOST:
		_rpc_lobby.rpc(players, started)


func _find_my_index() -> int:
	var me := multiplayer.get_unique_id()
	for p in players:
		if p["id"] == me:
			return int(p["car"])
	return -1


# --- discovery (best effort) ------------------------------------------------

## Hosts broadcast their address once a second on the discovery port, and a
## joining client listens for a couple of seconds. This is a convenience on top
## of the code path, never a replacement for it: broadcast is often blocked on
## locked down networks, and some Wi-Fi access points drop it.

func _start_beacon() -> void:
	if _udp == null:
		_udp = PacketPeerUDP.new()
		_udp.set_broadcast_enabled(true)


func _stop_beacon() -> void:
	if _udp != null:
		_udp.close()
		_udp = null
	_listening = false


func _send_beacon() -> void:
	if _udp == null:
		return
	var msg := "%s|%s|%d|%s" % [BEACON_MAGIC, my_name, host_port, code]
	var bytes := msg.to_utf8_buffer()
	for dest in ["255.255.255.255", "127.0.0.1"]:
		_udp.set_dest_address(dest, DISCOVERY_PORT)
		_udp.put_packet(bytes)


func _start_listening() -> void:
	if _udp != null:
		_udp.close()
	_udp = PacketPeerUDP.new()
	var err := _udp.bind(DISCOVERY_PORT)
	_listening = err == OK
	discovered.clear()


func _poll_beacons() -> void:
	while _udp != null and _udp.get_available_packet_count() > 0:
		var msg := _udp.get_packet().get_string_from_utf8()
		var bits := msg.split("|")
		if bits.size() != 4 or bits[0] != BEACON_MAGIC:
			continue
		var entry := {
			"name": bits[1],
			"port": int(bits[2]),
			"code": bits[3],
			"ip": _udp.get_packet_ip(),
		}
		var known := false
		for d in discovered:
			if d["code"] == entry["code"]:
				known = true
		if not known:
			discovered.append(entry)


func _lan_ip() -> String:
	var fallback := "127.0.0.1"
	for a in IP.get_local_addresses():
		if not a.contains(".") or a.begins_with("127."):
			continue
		if a.begins_with("192.168.") or a.begins_with("10."):
			return a
		if a.begins_with("172."):
			var second := int(a.split(".")[1])
			if second >= 16 and second <= 31:
				return a
		fallback = a
	return fallback
