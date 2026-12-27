extends MainLoop
var role := "host"
var peer: WebSocketMultiplayerPeer
var t := 0.0
var got := 0
var tick := 0.0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	peer = WebSocketMultiplayerPeer.new()
	if "--client" in args:
		role = "client"
		print("CLIENT create_client=%s" % str(peer.create_client("ws://127.0.0.1:9080")))
	else:
		print("HOST create_server=%s" % str(peer.create_server(9080)))
	peer.peer_connected.connect(func(id: int) -> void: print("%s: PEER_CONNECTED %d" % [role, id]))
func _process(delta: float) -> bool:
	peer.poll()
	t += delta
	tick += delta
	if tick > 0.15:
		tick = 0.0
		if role == "host":
			peer.set_target_peer(MultiplayerPeer.TARGET_PEER_BROADCAST)
		else:
			peer.set_target_peer(1)
		peer.put_packet(("%s tick=%.2f" % [role, t]).to_utf8_buffer())
	while peer.get_available_packet_count() > 0:
		got += 1
		if got <= 2:
			print("%s: GOT %s" % [role, peer.get_packet().get_string_from_utf8()])
	if t > 5.0:
		print("%s: WS_DONE got=%d status=%d" % [role, got, peer.get_connection_status()])
		return true
	OS.delay_msec(8)
	return false
