extends Node

const SERVER_PORT = 9090
const BROADCAST_PORT = 9091
const BROADCAST_ADDRESS = "255.255.255.255"
const BROADCAST_MESSAGE = "GAME_HOST_DISCOVERY"
const BROADCAST_INTERVAL = 2.0
const HOST_TIMEOUT = 6000  # milliseconds
const ONLINE_SPACE = "res://Scenes/Level/market_city.tscn"

var player_scene = preload("res://Scenes/Characters/player.tscn")
var player_list_node: Node2D 
var host_mode: bool = false
var respawn_point: Vector2 = Vector2(0,-32)
var player_name: String = ""
var setup_complete: bool = false

# Host discovery variables
var broadcast_socket: PacketPeerUDP
var listen_socket: PacketPeerUDP
var broadcast_timer: Timer
var discovered_hosts: Dictionary = {}  # IP -> last seen timestamp

signal host_discovered(ip: String)
signal host_lost(ip: String)

func _process(_delta):
	# Only check for broadcasts if we're not hosting
	if not host_mode and setup_complete:
		_check_for_broadcasts()
		_cleanup_stale_hosts()

func _setup_world():
	player_list_node = get_tree().get_current_scene().get_node("Players")

func _setup_discovery_listener():
	"""Setting up to listen for hosting broadcasts"""
	listen_socket = PacketPeerUDP.new()
	listen_socket.set_broadcast_enabled(true)
	
	var result = listen_socket.bind(BROADCAST_PORT)
	if result == OK:
		print("✓ Discovery listener started on port %s" % BROADCAST_PORT)
		setup_complete = true
	else:
		print("✗ Failed to bind discovery listener on port %s (Error: %s)" % [BROADCAST_PORT, result])
	

func _start_broadcasting():
	"""Start broadcasting server presence"""
	broadcast_socket = PacketPeerUDP.new()
	broadcast_socket.set_broadcast_enabled(true)
	broadcast_socket.set_dest_address(BROADCAST_ADDRESS, BROADCAST_PORT)
	
	# Create a timer to broadcast periodically
	broadcast_timer = Timer.new()
	broadcast_timer.wait_time = BROADCAST_INTERVAL
	broadcast_timer.timeout.connect(_broadcast_presence)
	add_child(broadcast_timer)
	broadcast_timer.start()
	
	# Send first broadcast immediately
	_broadcast_presence()
	
	print("✓ Broadcasting server presence every %s seconds" % BROADCAST_INTERVAL)

func _stop_broadcasting():
	"""Stop broadcasting when no longer hosting"""
	if broadcast_timer:
		broadcast_timer.stop()
		broadcast_timer.queue_free()
		broadcast_timer = null
	
	if broadcast_socket:
		broadcast_socket.close()
		broadcast_socket = null
	
	print("✓ Stopped broadcasting")

func _broadcast_presence():
	"""Send a broadcast message announcing this host"""
	if broadcast_socket:
		var local_ip = get_local_ip()
		var message = "%s:%s" % [BROADCAST_MESSAGE, local_ip]
		var packet = message.to_utf8_buffer()
		
		var result = broadcast_socket.put_packet(packet)
		if result != OK:
			print("✗ Failed to send broadcast (Error: %s)" % result)

func _check_for_broadcasts():
	"""Check for host broadcasts"""
	if discovered_hosts.is_empty():
		GameManager.server_status.emit("Looking...")
	if not listen_socket:
		return
	
	while listen_socket.get_available_packet_count() > 0:
		var packet = listen_socket.get_packet()
		var message = packet.get_string_from_utf8()
		
		# Parse the message
		if message.begins_with(BROADCAST_MESSAGE):
			var host_ip = listen_socket.get_packet_ip()
			var local_ip = get_local_ip()
			
			# Don't add our own broadcast
			#if host_ip == "127.0.0.1" or host_ip == local_ip:
				#continue
			
			# Track discovered host
			var was_new = not discovered_hosts.has(host_ip)
			discovered_hosts[host_ip] = Time.get_ticks_msec()
			
			if was_new:
				print("✓ Discovered host at: %s" % host_ip)
				GameManager.server_status.emit("Server found!")

func _cleanup_stale_hosts():
	"""Remove hosts that haven't broadcast recently"""
	var current_time = Time.get_ticks_msec()
	var hosts_to_remove = []
	
	for host_ip in discovered_hosts.keys():
		if current_time - discovered_hosts[host_ip] > HOST_TIMEOUT:
			hosts_to_remove.append(host_ip)
	
	for host_ip in hosts_to_remove:
		discovered_hosts.erase(host_ip)
		print("✗ Host timed out: %s" % host_ip)
		emit_signal("host_lost", host_ip)

func get_local_ip() -> String:
	"""Get the local IP address"""
	var addresses = IP.get_local_addresses()
	for address in addresses:
		# Filter for IPv4 addresses that are not localhost
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			return address
	return "127.0.0.1"

func get_discovered_hosts() -> Array:
	"""Get list of currently active hosts"""
	var current_time = Time.get_ticks_msec()
	var active_hosts = []
	
	for host_ip in discovered_hosts.keys():
		if current_time - discovered_hosts[host_ip] < HOST_TIMEOUT:
			active_hosts.append(host_ip)
	
	return active_hosts

func auto_join_first_host() -> bool:
	"""Automatically join the first discovered host"""
	var hosts = get_discovered_hosts()
	if hosts.size() > 0:
		join_game(hosts[0])
		return true
	return false

func host_game():
	"""Start hosting a game server"""
	print("Starting host setup...")
	
	var server_peer = ENetMultiplayerPeer.new()
	var result = server_peer.create_server(SERVER_PORT)
	
	if result != OK:
		print("✗ Failed to create server (Error: %s)" % result)
		return
	
	multiplayer.multiplayer_peer = server_peer
	host_mode = true
	
	multiplayer.peer_connected.connect(_user_connected)
	multiplayer.peer_disconnected.connect(_user_disconnected)
	
	# Start broadcasting our presence
	_start_broadcasting()
	
	# Create Stock Market
	StockMarket._start()
	
	#Setup
	join_game_as_host()
	
	print("✓ Server started on port %s" % SERVER_PORT)
	print("✓ Local IP: %s" % get_local_ip())

func join_game(address: String):
	"""Join a game server"""
	print("Joining host at %s..." % address)
	
	# Stop listening for broadcasts when joining
	_stop_broadcasting()
	
	var client_peer = ENetMultiplayerPeer.new()
	var result = client_peer.create_client(address, SERVER_PORT)
	
	if result != OK:
		print("✗ Failed to connect to server (Error: %s)" % result)
		return
	
	multiplayer.multiplayer_peer = client_peer
	
	# NEW: Connect to multiplayer signals for client
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	
	GameManager.change_scene(ONLINE_SPACE)
	GameManager.start_game_setup()

func join_game_as_host():
	#TODO: Setup host so it will navigate to world and view other players with a camera
	GameManager.change_scene(ONLINE_SPACE)
	call_deferred("_setup_world")

func stop_network():
	"""Clean shutdown of networking"""
	_stop_broadcasting()
	
	if listen_socket:
		listen_socket.close()
		listen_socket = null
	
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	
	discovered_hosts.clear()
	host_mode = false
	
	print("✓ Network stopped")

func _user_connected(id: int):
	print("ID:", id)
	# Check if player already exists
	if player_list_node.has_node(str(id)):
		print("Player %s already exists" % id)
		return
	
	print("✓ Player %s has joined!" % id)
	var new_player = player_scene.instantiate()
	new_player.name = str(id)
	player_list_node.add_child(new_player, true)

func _user_disconnected(id: int):
	print("✗ Player %s has left!" % id)
	if not player_list_node.has_node(str(id)):
		return
	player_list_node.get_node(str(id)).queue_free()

# NEW: Client connection callbacks
func _on_connected_to_server():
	"""Called when client successfully connects to server"""
	print("✓ Connected to server!")
	
	# Request stock market data from server
	call_deferred("_request_stock_market_data")

func _on_connection_failed():
	"""Called when client fails to connect"""
	print("✗ Failed to connect to server")

func _request_stock_market_data():
	"""Request initial stock market data from server"""
	if StockMarket:
		StockMarket.request_initial_data()

func _exit_tree():
	"""Cleanup when node is removed"""
	stop_network()
