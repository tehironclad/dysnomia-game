class_name WarReplay
extends Node
## The war, replayed on a globe (WP 36.1, LEARNINGS §190): every proven take of the claims index (WorldClaims.rows(): a VITUS
## mint in a Code transaction) in order, RATE a second. Each take flashes a ring at its town and beats a drum (a retake: a
## bang); the town's spire grows in its holding side's colour; the globe turns the town toward the camera; a line names it.
## Holders wear the side they fight for TODAY (sides are not recorded at a take), and the closing line says so. Pure parts:
## `ordered`, `apply`, `towns_now`, `line`.

const RATE := 14.0
const HOLD_S := 5.0

signal said(text: String)
signal finished

var rows: Array = []
var sides: Dictionary = {}  ## wallet → {side} (SideRead's)
var globe: FieldGlobe
var camera: Camera3D
var name_of: Callable
var _i := 0
var _t := 0.0
var _cell := {}
var _town := {}
var _done_t := -1.0
var _face := Quaternion.IDENTITY
var _facing := false


## Pure: takes oldest first (block, then place in the block).
static func ordered(takes: Array) -> Array:
	var out := takes.duplicate()
	out.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) < int(b["index"])))
	return out


## Pure: one take applied: cell (qing|cell → wallet) and town (qing → {wallet: cells}) change; → the cell's holder before ("" none).
static func apply(cell: Dictionary, town: Dictionary, r: Dictionary) -> String:
	var q := String(r["qing"])
	var k := q + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
	var w := String(r["wallet"]).to_lower()
	var prev := String(cell.get(k, ""))
	if not town.has(q):
		town[q] = {}
	var tw: Dictionary = town[q]
	if prev != "":
		tw[prev] = int(tw.get(prev, 1)) - 1
		if int(tw[prev]) <= 0:
			tw.erase(prev)
	tw[w] = int(tw.get(w, 0)) + 1
	cell[k] = w
	return prev


## Pure: the towns as the globe draws them: [{qing, color, cells}], each in its leading side's colour (contested: white).
static func towns_now(town: Dictionary, side_by: Dictionary) -> Array:
	var out: Array = []
	for q in town:
		var c := {}
		var n := 0
		for w in town[q]:
			var s := SideWar.side_of(side_by, String(w))
			n += int(town[q][w])
			if SideWar.is_side(s):
				c[s] = int(c.get(s, 0)) + int(town[q][w])
		if n == 0:
			continue
		var ts := SideWar.town_side({"count": c, "unread": 0})
		out.append({"qing": q, "color": SideWar.color_of(ts) if ts != "" else Color(0.93, 0.94, 0.97), "cells": n})
	return out


## Pure: a take in words ("block 28,297,409 · ◆ 0xde4f…1f69 took a cell at Zürich QING").
static func line(r: Dictionary, prev: String, side: String, town_name: String) -> String:
	var w := String(r["wallet"])
	var who := ("%s %s" % [SideWar.glyph_of(side), NetProto.short_wallet(w)]).strip_edges()
	var what := "took a cell from %s" % NetProto.short_wallet(prev) if prev != "" and prev != w.to_lower() else "took a cell"
	return "block %s · %s %s at %s" % [NetEvents.grouped(int(r["block"])), who, what, town_name]


func start(p_rows: Array, p_sides: Dictionary, p_globe: FieldGlobe, p_camera: Camera3D, p_name_of: Callable) -> void:
	rows = ordered(p_rows)
	sides = p_sides
	globe = p_globe
	camera = p_camera
	name_of = p_name_of
	globe.set_war([])


func _process(delta: float) -> void:
	if globe == null or not is_instance_valid(globe):
		queue_free()
		return
	_t += delta
	var want := mini(rows.size(), int(_t * RATE))
	var changed := false
	while _i < want:
		var r: Dictionary = rows[_i]
		_i += 1
		var prev := apply(_cell, _town, r)
		var s := SideWar.side_of(sides, String(r["wallet"]))
		var col := SideWar.color_of(s) if SideWar.is_side(s) else Color(0.93, 0.94, 0.97)
		globe.flash(String(r["qing"]), col)
		if _i % 2 == 1 or _i == rows.size():  # a drum every other take: 14 a second would blur
			FairSfx.play(globe, "bang" if prev != "" and prev != String(r["wallet"]).to_lower() else "thud", 0.7 + 0.25 * float(_i % 3), -6.0)
		said.emit(line(r, prev, s, String(name_of.call(String(r["qing"])))))
		if camera:
			_face = globe.face_quat(String(r["qing"]), camera.global_position - globe.global_position)
			_facing = true
		changed = true
	if changed:
		globe.set_war(towns_now(_town, sides))
	if _facing:
		globe.quaternion = globe.quaternion.slerp(_face, minf(1.0, delta * 2.5))
	if _i >= rows.size() and _done_t < 0.0:
		_done_t = _t
		FairSfx.play(globe, "bell", 0.8, -4.0)
		var first := int(rows[0]["block"]) if not rows.is_empty() else 0
		var last := int(rows[rows.size() - 1]["block"]) if not rows.is_empty() else 0
		said.emit("The war so far: %s proven takes · blocks %s–%s · holders in the sides they fight for today" % [
			NetEvents.grouped(rows.size()), NetEvents.grouped(first), NetEvents.grouped(last)])
	if _done_t >= 0.0 and _t - _done_t > HOLD_S:
		finished.emit()
		queue_free()
