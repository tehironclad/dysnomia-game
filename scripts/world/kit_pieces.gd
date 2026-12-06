class_name KitPieces
extends RefCounted
## One piece of the CC0 Sci-Fi MegaKit (Quaternius, assets/buildings/scifi) by name. Autoload-free on purpose: the
## territory's buildings use it, and `-s` tools (boot_territory, screenshots) parse those before any autoload exists
## (PlaceBase, which used to hold this, reads GameManager; 2026-12-06 the shopfronts' kit pieces broke boot_territory).


static func load_piece(name: String) -> Node3D:
	return (load("res://assets/buildings/scifi/%s.gltf" % name) as PackedScene).instantiate()
