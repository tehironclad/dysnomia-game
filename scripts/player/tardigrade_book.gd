class_name TardigradeBook
extends RefCounted
## Who is which tardigrade (Tardigrade): per wallet, its LAU (this machine's player: Session; anyone else: Net.names, the
## chain's CHO.GetUserTokenAddress) and that LAU's reactor read (QfnReader: On → Rho → both View()/Dynamo(), one block),
## then the design. Cached a while; a failed read is tried again later. Until a design is in, an avatar stays as it was
## (no LAU, nothing read: no tardigrade, never a guessed one). Autoloads are looked up at run time (tools parse this).

const TTL_OK_S := 900.0
const TTL_FAIL_S := 60.0

static var _cache := {}    ## wallet → {state: reading|ok|none|failed, design, at}
static var _waiting := {}  ## wallet → [WeakRef to an avatar]
static var _hooked := false


static func _root() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root if tree else null


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## The design for `wallet` if one is in ({} otherwise); `avatar` (a HumanAvatar) gets set_tardigrade when it lands.
static func request(wallet: String, avatar: Object = null) -> Dictionary:
	var w := wallet.strip_edges().to_lower()
	if w.length() != 42 or not w.begins_with("0x"):
		return {}
	var rec: Dictionary = _cache.get(w, {})
	if avatar != null:
		if not _waiting.has(w):
			_waiting[w] = []
		_waiting[w].append(weakref(avatar))
	var state := String(rec.get("state", ""))
	var ttl := TTL_OK_S if state in ["ok", "none"] else TTL_FAIL_S
	if state == "" or (state != "reading" and _now() - float(rec.get("at", 0.0)) > ttl):
		_read(w)
	return rec.get("design", {}) if state == "ok" else {}


## The cached state for a wallet ("" unknown, "reading", "ok", "none", "failed"): tests and the identity card.
static func state_of(wallet: String) -> String:
	return String(_cache.get(wallet.to_lower(), {}).get("state", ""))


static func design_of(wallet: String) -> Dictionary:
	var rec: Dictionary = _cache.get(wallet.to_lower(), {})
	return rec.get("design", {}) if String(rec.get("state", "")) == "ok" else {}


## The LAU this machine knows for a wallet: "" none known yet, "-" known to have none.
static func _lau_of(w: String) -> String:
	var root := _root()
	if root == null:
		return ""
	var session := root.get_node_or_null("Session")
	if session and String(session.wallet).to_lower() == w and session.player != null and bool(session.player.ok):
		return String(session.player.lau).to_lower() if session.player.has_lau() else "-"
	var net := root.get_node_or_null("Net")
	if net and net.names != null:
		var r: Dictionary = net.names.record(w)
		match String(r.get("state", "")):
			"ok":
				var lau := String(r.get("lau", "")).to_lower()
				return lau if lau != "" and lau != LauNames.ZERO else "-"
			"none":
				return "-"
	return ""


static func _read(w: String) -> void:
	_cache[w] = {"state": "reading", "design": {}, "at": _now()}
	_hook()
	var lau := _lau_of(w)
	if lau == "":
		_cache[w] = {"state": "failed", "design": {}, "at": _now() - TTL_FAIL_S + 5.0}  # ask again soon: the name read may land
		return
	if lau == "-":
		_cache[w] = {"state": "none", "design": {}, "at": _now()}
		return
	var r: Dictionary = await QfnReader.read(lau, w)
	var des := Tardigrade.design(r)
	_cache[w] = {"state": "ok" if not des.is_empty() else "failed", "design": des, "at": _now()}
	if not des.is_empty():
		_deliver(w, des)


static func _deliver(w: String, des: Dictionary) -> void:
	for ref in _waiting.get(w, []):
		var av = ref.get_ref()
		if av != null and is_instance_valid(av) and av.has_method("set_tardigrade") and String(av.get("lau_wallet")) == w:
			av.set_tardigrade(des)
	_waiting.erase(w)


## When a name read lands (Net.names) or this player's identity changes (Session), anyone still waiting is asked again.
static func _hook() -> void:
	if _hooked:
		return
	var root := _root()
	if root == null:
		return
	_hooked = true
	var net := root.get_node_or_null("Net")
	if net and net.names != null:
		net.names.resolved.connect(func(w: String):
			var lw := w.to_lower()
			if _waiting.has(lw) and state_of(lw) != "ok":
				_read(lw))
	var session := root.get_node_or_null("Session")
	if session:
		session.changed.connect(func():
			var lw := String(session.wallet).to_lower()
			if lw != "" and _waiting.has(lw) and state_of(lw) != "ok" and state_of(lw) != "reading":
				_read(lw))


## Tests: forget everything.
static func clear() -> void:
	_cache.clear()
	_waiting.clear()
