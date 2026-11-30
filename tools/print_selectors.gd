extends SceneTree
## Prints the 4-byte selector of each signature (the game's own keccak, golden-tested):
##   godot --headless --path . -s res://tools/print_selectors.gd -- --sig=setCoverCharge(uint256),bouncer(address)
## For LEARNINGS §3 [calc] entries.


func _initialize() -> void:
	var sigs: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sig="):
			sigs = a.substr(6).split(",")
	if sigs.is_empty():
		sigs = PackedStringArray(["transfer(address,uint256)", "bouncer(address)", "setCoverCharge(uint256)", "setGuestlist(address)",
			"removeGuest(address)", "setStaff(address,bool)", "setBouncerDivisor(uint16)", "NoCROWS()", "Admitted(address)"])
	for s in sigs:
		print("%s  %s" % [String(Abi.encode_call(s, [])).left(10), s])
	quit()
