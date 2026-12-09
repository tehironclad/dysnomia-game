class_name PlatePrint
extends RefCounted
## Your printed plate, drawn and kept (WP 17.6, LEARNINGS §107): renders PlatePage once in an off-screen SubViewport at
## the page's full size (A4 at 300 dpi) and saves it to user://plates/ with the read beside it as text (the .txt is
## exactly what the seal is the SHA-256 of). A renderer that draws nothing (headless) gives no image: no page.

const DIR := "user://plates"


## The page for `got` (PlateRead.read's answer) as an Image, or null when nothing was drawn.
static func render(host: Node, got: Dictionary) -> Image:
	if not bool(got.get("facts", {}).get("ok", false)) or DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = PrintedPlate.PAGE
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := PlatePage.new()
	vp.add_child(page)
	host.add_child(vp)
	page.setup(got)
	for i in 3:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(vp):
			return null
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	return img


## Saves the page and its read: {ok, png, txt, why}. Names come from the LAU and the block only.
static func save(img: Image, f: Dictionary, dir: String = DIR) -> Dictionary:
	if img == null or not bool(f.get("ok", false)):
		return {"ok": false, "why": "no page to save"}
	DirAccess.make_dir_recursive_absolute(dir)
	var stem := dir.path_join(PrintedPlate.file_stem(f))
	var png := stem + ".png"
	var txt := stem + ".txt"
	if img.save_png(png) != OK:
		return {"ok": false, "why": "could not write %s" % png}
	var fa := FileAccess.open(txt, FileAccess.WRITE)
	if fa == null:
		return {"ok": false, "why": "could not write %s" % txt}
	fa.store_string(String(f["text"]))
	fa.close()
	return {"ok": true, "png": png, "txt": txt, "why": ""}


## A smaller copy for a preview on screen (filtered down, not a blurred scale of the full texture).
static func preview(img: Image, height: int) -> ImageTexture:
	if img == null:
		return null
	var small := img.duplicate() as Image
	var w := int(round(float(img.get_width()) * height / img.get_height()))
	small.resize(w, height, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(small)
