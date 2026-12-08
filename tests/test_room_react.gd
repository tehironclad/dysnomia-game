extends TestCase
## WP 15.4: the hall answers a new line (RoomReact).


func test_only_arrivals_from_the_chain_move_the_room() -> void:
	var chain := {"text": "hi", "block": 10, "source": "chain"}
	var site := {"text": "hi", "block": 11}
	var say := {"text": "hi", "block": -1, "source": "say"}
	eq(RoomReact.triggers([chain, say, site]), [chain, site], "a game-server say is not a room line")
	eq(RoomReact.triggers([]), [], "the history on entry comes with no fresh lines")


func test_where_the_ripple_starts() -> void:
	eq(RoomReact.board_uv(null), Vector2(0.5, RoomReact.RIPPLE_V), "no echo: the middle")
	eq(RoomReact.board_uv(0.0).x, 0.5)
	eq(RoomReact.board_uv(-RoomReact.BOARD_W * 0.5).x, 0.0)
	eq(RoomReact.board_uv(99.0).x, 1.0, "clamped to the board")


func test_one_pulse() -> void:
	eq(RoomReact.pulse_energy(-1.0), 0.7, "not pulsing")
	eq(RoomReact.pulse_energy(RoomReact.PULSE_S), 0.7, "over")
	check(RoomReact.pulse_energy(RoomReact.PULSE_S * 0.5) > 1.5, "up in the middle")
	check(absf(RoomReact.pulse_energy(0.0) - 0.7) < 1e-6, "starts at the base")
