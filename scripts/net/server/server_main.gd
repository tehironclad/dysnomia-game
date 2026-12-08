extends Node
## Entry point of the headless game server (docs/SERVER.md):
##   godot --headless --path . res://scenes/net/game_server.tscn -- [--port=8787] [--name=…]
## or   godot --headless --path . -- --server [--port=8787]   (the Net autoload switches here)
## Options: --port=N  --bind=127.0.0.1  --name=<shown in the sign-in text>
##          --max-players=200  --room-cap=64  --voice-radius=40  --data=user://server  --quiet
##          --public-host=game.example.com[,other.example] (only if the tunnel rewrites Host)
##          --proxy-ip-param=xip (only behind a proxy that SETS that query parameter to the
##            player's address, e.g. the pBank box's Caddy from CF-Connecting-IP)
##          --no-weather (don't read the week's weather from the chain: WeatherLog, WP 16.3)

var server: GameServer


func _ready() -> void:
	Engine.max_fps = 60  # headless would otherwise spin a whole core
	server = GameServer.new()
	server.name = "GameServer"
	server.weather_on = true
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		var v := kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"port": server.port = clampi(int(v), 1, 65535)
			"bind": server.bind_address = v
			"name": server.server_name = NetProto.clean_text(v, 40)
			"max-players": server.max_connections = clampi(int(v), 1, 2000)
			"room-cap": server.room_cap = clampi(int(v), 2, 255)
			"voice-radius": server.voice_radius = clampf(float(v), 5.0, 500.0)
			"data": server.data_dir = v
			"quiet": server.quiet = true
			"no-weather": server.weather_on = false
			"proxy-ip-param":
				# Only a plain name: it is matched against the URL's query keys.
				server.proxy_ip_param = v if v.is_valid_identifier() else ""
			"public-host":
				for h in v.split(",", false):
					var host := NetProto.login_host("wss://" + h.strip_edges())
					if host != "":
						server.public_hosts.append(host)
	add_child(server)
	if not server.start():
		get_tree().quit(1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if server and is_instance_valid(server):
			server.stop()
