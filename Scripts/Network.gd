extends Node

const SERVER_PORT = 9090
const BROADCAST_PORT = 9091
const BROADCAST_ADDRESS = "255.255.255.255"
const BROADCAST_MESSAGE = "GAME_HOST_DISCOVERY"
const BROADCAST_INTERVAL = 5.0  # Broadcast interval

var online_player_scene = preload("res://Scenes/Characters/player.tscn")
var online_player_node: Node2D
var host_mode: bool = false
var respawn_point: Vector2 = Vector2(0,-32)

# Host discovery variables
var broadcast_socket: PacketPeerUDP
var listen_socket: PacketPeerUDP
var broadcast_timer: Timer
var discovered_hosts: Dictionary = {}  # IP -> last seen timestamp

func _ready():
	# Set up the listener socket for discovering hosts
	_setup_discovery_listener()

func _process(_delta):
	if listen_socket and listen_socket.get_available_packet_count() > 0:
		_check_for_broadcasts()

func _setup_discovery_listener():
	"""Setting up to listen for hosting broadcasts"""
	listen_socket = PacketPeerUDP.new()
	if listen_socket.bind(BROADCAST_PORT) == OK:
		print("Listener started on port %s" % BROADCAST_PORT)
	else:
		print("Failed to bind discovery listener")

func _start_broadcasting():
	broadcast_socket = PacketPeerUDP.new()
	broadcast_socket.set_broadcast_enabled(true)
	broadcast_socket.set_dest_address(BROADCAST_ADDRESS, BROADCAST_PORT)
	
	# Create a timer to broadcast periodically
	broadcast_timer = Timer.new()
	broadcast_timer.wait_time = BROADCAST_INTERVAL
	broadcast_timer.timeout.connect(_broadcast_presence)
	add_child(broadcast_timer)
	broadcast_timer.start()
	
	print("Broadcast started!!!")

func _broadcast_presence():
	"""Send a broadcast message announcing this host"""
	if broadcast_socket:
		var message = BROADCAST_MESSAGE.to_utf8_buffer()
		broadcast_socket.put_packet(message)

func _check_for_broadcasts():
	"""Check for hosts..."""
	while listen_socket.get_available_packet_count() > 0:
		var packet = listen_socket.get_packet()
		var message = packet.get_string_from_utf8()
		
		if message == BROADCAST_MESSAGE:
			var host_ip = listen_socket.get_packet_ip()
			
			# Don't add our own broadcast
			if host_ip == "127.0.0.1" or host_ip == get_local_ip():
				continue
			
			# Track discovered host
			discovered_hosts[host_ip] = Time.get_ticks_msec()
			print("Discovered host at: %s" % host_ip)
			
			# Emit signal so UI can be updated
			#emit_signal("host_discovered", host_ip)

func get_local_ip() -> String:
	var addresses = IP.get_local_addresses()
	for address in addresses:
		# Filter for IPv4 addresses that are not localhost
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			return address
	return "127.0.0.1"

func get_discovered_hosts() -> Array:
	var current_time = Time.get_ticks_msec()
	var active_hosts = []
	
	# Remove hosts that haven't been seen in 5 seconds
	for host_ip in discovered_hosts.keys():
		if current_time - discovered_hosts[host_ip] < 5000:
			active_hosts.append(host_ip)
		else:
			discovered_hosts.erase(host_ip)
	
	return active_hosts

func auto_join_first_host():
	var hosts = get_discovered_hosts()
	if hosts.size() > 0:
		join_game(hosts[0])
		return true
	return false

func host_game():
	print("Starting host setup...")
	
	var server_peer = ENetMultiplayerPeer.new()
	server_peer.create_server(SERVER_PORT)
	
	multiplayer.multiplayer_peer = server_peer
	
	host_mode = true
	
	multiplayer.peer_connected.connect(_user_connected)
	multiplayer.peer_disconnected.connect(_user_disconnected)
	
	# Start broadcasting our presence
	_start_broadcasting()
	
	#Create Stock Market
	StockMarket._start()
	
	#GameManager.change_scene("res://Scenes/Multiplayer/online_world.tscn")
	#TODO: Setup a camera to view the Overworld

func join_game(address: String):
	print("Joining host at %s..." % address)
	var client_peer = ENetMultiplayerPeer.new()
	client_peer.create_client(address, SERVER_PORT)
	
	multiplayer.multiplayer_peer = client_peer
	
	GameManager.change_scene("res://Scenes/Multiplayer/online_world.tscn")

func _user_connected(id: int):
	print("Player %s has joined!" % id)
	var new_player = online_player_scene.instantiate()
	new_player.player_id = id
	new_player.name = str(id)
	

func _user_disconnected(id: int):
	print("Player %s has left!" % id)
	if not online_player_node.has_node(str(id)):
		return
	online_player_node.get_node(str(id)).queue_free()
