extends SceneTree
func _init():
	print("ENGINE %s" % str(Engine.get_version_info()))
	for n in ["ENetMultiplayerPeer","WebSocketMultiplayerPeer","PacketPeerUDP","MultiplayerAPI","MultiplayerSpawner","MultiplayerSynchronizer","SceneMultiplayer","UPNP","UPNPDevice","TCPServer","StreamPeerTCP","UDPServer"]:
		print("CLASS %s exists=%s" % [n, ClassDB.class_exists(n)])
	for m in ["create_server","create_client","set_bind_ip","get_peers","get_peer"]:
		print("ENET.%s=%s" % [m, ClassDB.class_has_method("ENetMultiplayerPeer", m)])
	for m in ["set_broadcast_enabled","set_dest_address","get_packet","put_packet","bind","set_broadcast"]:
		print("UDP.%s=%s" % [m, ClassDB.class_has_method("PacketPeerUDP", m)])
	print("MPAPI.peer_connected=%s" % ClassDB.class_has_signal("MultiplayerAPI","peer_connected"))
	quit()
