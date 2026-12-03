extends SceneTree
## Bakes her organisms' die motifs (SpecimenMotif: lib/qfn.js die(), one tile per package k) into the atlas avatars
## wear: assets/textures/qfn/motif_atlas.png. Headless, no network:
##   godot --headless --path . -s res://tools/bake_motifs.gd [-- --out=<abs png>]
## Then import it (`godot --headless --import --path .`, or tools/check.sh) so the game loads it with mipmaps.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ProjectSettings.globalize_path("res://assets/textures/qfn/motif_atlas.png")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var t0 := Time.get_ticks_msec()
	var img: Image = load("res://scripts/player/specimen_motif.gd").paint_atlas()
	var err := img.save_png(out)
	print("motif atlas %dx%d → %s (%s, %d ms)" % [img.get_width(), img.get_height(), out, error_string(err), Time.get_ticks_msec() - t0])
	quit(0 if err == OK else 1)
