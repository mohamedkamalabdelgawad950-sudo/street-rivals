extends MainLoop
var role := "host"
var peer: ENetMultiplayerPeer
var t := 0.0
var sent := 0
var got := 0
var tick := 0.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--client" in args:
		role = "client"
	peer = ENetMultiplayerPeer.new()
	if role == "host":
		print("HOST create_server=%s" % str(peer.create_server(7777, 8)))
	else:
		print("CLIENT create_client=%s" % str(peer.create_client("127.0.0.1", 7777)))
	peer.peer_connected.connect(func(id: int) -> void: print("%s: PEER_CONNECTED %d" % [role, id]))
	peer.peer_disconnected.connect(func(id: int) -> void: print("%s: PEER_DISCONNECTED %d" % [role, id]))

func _process(delta: float) -> bool:
	peer.poll()
	t += delta
	tick += delta
	if tick > 0.1:
		tick = 0.0
		var msg := "%s pos=%.2f,%.2f,%.2f spd=%.1f t=%.2f" % [role, 1.0 + t, 2.0, 3.0, 55.0 + t, t]
		if role == "host":
			peer.set_target_peer(MultiplayerPeer.TARGET_PEER_BROADCAST)
		else:
			peer.set_target_peer(1)
		peer.put_packet(msg.to_utf8_buffer())
		sent += 1
	while peer.get_available_packet_count() > 0:
		var pkt := peer.get_packet().get_string_from_utf8()
		got += 1
		if got <= 3:
			print("%s: GOT %s" % [role, pkt])
	if t > 6.0:
		print("%s: DONE sent=%d got=%d status=%d" % [role, sent, got, peer.get_connection_status()])
		return true
	OS.delay_msec(8)
	return false
