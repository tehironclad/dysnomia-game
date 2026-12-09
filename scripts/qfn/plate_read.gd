class_name PlateRead
extends RefCounted
## The printed plate's read (WP 17.6, LEARNINGS §107): QfnReader's reactor pair at the head block, then the LAU's
## Username() at that SAME block, so the whole page is one block's state. Read-only. Given a plate's block it re-reads
## the plate there (a check: the same values give the same seal).
##
##   var got := await PlateRead.read(lau, wallet)          # {read, username, facts, build}
##   var again := await PlateRead.read(lau, wallet, block)  # a re-read at a plate's block


static func read(lau: String, wallet: String = "", block: int = -1) -> Dictionary:
	var r: Dictionary = await QfnReader.read(lau, wallet, block)
	var username = null
	if r.get("block") != null and String(r.get("error", "")) == "":
		var got: Array = await Chain.multicall.run([Multicall.make_call(lau, "Username()")], wallet, int(r["block"]))
		if not got.is_empty():
			var u = Multicall.value(got[0], ["string"])
			if u != null:
				username = String(u[0])
	var f := PrintedPlate.facts(r, username)
	return {"read": r, "username": username, "facts": f, "build": QfnReactor.build(r)}

