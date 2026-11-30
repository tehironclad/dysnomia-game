class_name KeyMap
extends RefCounted
## Remappable keys (IDEAS 2026-11-29 §5 #22). The project's InputMap is the
## default; a player's own keys live in user://keys.cfg (action → physical
## keycode) and are applied over it at start (Config) and whenever changed
## (ControlsPanel). Only keyboard events are replaced: mouse buttons and the
## gamepad stay. Every hint in the game reads the InputMap (ControlsHelp), so
## a remapped key shows everywhere.

const PATH := "user://keys.cfg"
const SECTION := "keys"


## Pure: the actions a player may remap (the ones F1 lists).
static func remappable() -> Array:
	var out: Array = []
	for a in ControlsHelp.ACTIONS:
		out.append(String(a[0]))
	return out


## Pure: overrides from a ConfigFile's section ({action: keycode}); unknown actions and bad codes dropped.
static func parse(c: ConfigFile) -> Dictionary:
	var out := {}
	if not c.has_section(SECTION):
		return out
	var known := remappable()
	for a in c.get_section_keys(SECTION):
		var v = c.get_value(SECTION, a, 0)
		if (v is int or v is float) and int(v) > 0 and known.has(String(a)):
			out[String(a)] = int(v)
	return out


## Pure: actions that share a key among the overrides and the defaults ({action: [other actions]}).
static func conflicts(overrides: Dictionary, defaults: Dictionary) -> Dictionary:
	var by_key := {}
	var merged := defaults.duplicate()
	for a in overrides:
		merged[a] = overrides[a]
	for a in merged:
		var k := int(merged[a])
		if k <= 0:
			continue
		if not by_key.has(k):
			by_key[k] = []
		by_key[k].append(a)
	var out := {}
	for k in by_key:
		if by_key[k].size() > 1:
			for a in by_key[k]:
				out[a] = by_key[k].filter(func(x): return x != a)
	return out


static func load_overrides() -> Dictionary:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return {}
	return parse(c)


static func save_overrides(o: Dictionary) -> void:
	var c := ConfigFile.new()
	for a in o:
		c.set_value(SECTION, String(a), int(o[a]))
	c.save(PATH)


## The project's own key for an action (physical keycode), 0 if none.
static func default_key(action: String) -> int:
	var setting := "input/" + action
	if not ProjectSettings.has_setting(setting):
		return 0
	var d = ProjectSettings.get_setting(setting)
	if not (d is Dictionary):
		return 0
	for e in d.get("events", []):
		if e is InputEventKey:
			return e.physical_keycode if e.physical_keycode != 0 else e.keycode
	return 0


static func defaults() -> Dictionary:
	var out := {}
	for a in remappable():
		out[a] = default_key(a)
	return out


## Applies the overrides over the project's map: an action's keyboard events become one key.
static func apply(overrides: Dictionary) -> void:
	for a in overrides:
		set_key(String(a), int(overrides[a]), false)


## Rebinds one action's keyboard event(s) to `code` (a physical keycode); `save` writes the file.
static func set_key(action: String, code: int, save: bool = true) -> void:
	if not InputMap.has_action(action) or code <= 0:
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	InputMap.action_add_event(action, ev)
	if save:
		var o := load_overrides()
		o[action] = code
		save_overrides(o)


## Back to the project's keys, the file removed.
static func reset() -> void:
	InputMap.load_from_project_settings()
	DirAccess.remove_absolute(PATH)


## The key's label for an action (ControlsHelp's), for lists.
static func label(action: String) -> String:
	return ControlsHelp.key_of(action)
