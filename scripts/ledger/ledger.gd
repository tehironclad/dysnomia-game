extends Node
## Ledger (autoload, the Ledger Quarter, 2026-12-06): the book of every write this machine makes for the connected wallet,
## kept by Cardinal Scheuchzer (Scheuchzer). It listens to Wallet.tx_stage (chain → simulate → sign → pending → confirmed
## or failed) and lights his four lamps: simulated, signed, receipt (Wallet checks the mined tx is the one asked for), and
## re-read: after the receipt it reads the chain again (the tx's nonce and the wallet's count at the head, which must have
## moved past it). Shows ScheuchzerLamps over every scene while a write is in hand. Keeps the last KEEP records per wallet
## in user://ledger.cfg (hashes and blocks from the chain; nothing invented). The Post Office (LedgerPlace) shows the book.

signal changed(rec: Dictionary)
## Tickets found on the chain that this computer had not credited (ArcadePay.recover): [{tx, qing, item, plays, block}].
signal tickets_found(found: Array)

const FILE := "user://ledger.cfg"
const KEEP := 40

var records: Array = []  ## newest last: {id, label, at, stages, hash, block, ok, reread, reread_block, threat, fail_stage, message, done, closed,
## signed_ms (this computer's clock when the wallet handed back the hash), seen_ms (this computer's, the receipt in hand),
## block_time (the chain's: the receipt block's timestamp, −1 unread); room + lines when ChatFeed tags a room-line write}
var current := {}  ## the write in hand (Wallet sends one at a time)
var lamps: ScheuchzerLamps
var _wallet := ""
var _next := 1


func _ready() -> void:
	var w := get_node_or_null("/root/Wallet")
	if w:
		w.tx_stage.connect(_on_stage)
	var s := get_node_or_null("/root/Session")
	if s:
		s.changed.connect(_on_session)
	var layer := CanvasLayer.new()
	layer.layer = 95
	add_child(layer)
	lamps = ScheuchzerLamps.new()
	lamps.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lamps.position = Vector2(-280, 46)
	layer.add_child(lamps)
	_on_session()


func _on_session() -> void:
	var s := get_node_or_null("/root/Session")
	var w := String(s.wallet).to_lower() if s else ""
	if w == _wallet:
		return
	_wallet = w
	records = _load(w)
	current = {}
	if w != "":
		recover_tickets.call_deferred()


## Pure-ish: one stage of a write lands on the book (tests call it directly).
func on_stage(label: String, stage: String, info: Dictionary) -> Dictionary:
	if current.is_empty() or bool(current.get("closed", false)) or String(current.get("label", "")) != label:
		current = {"id": _next, "label": label, "at": int(Time.get_unix_time_from_system()), "stages": [], "hash": "", "block": -1,
			"ok": false, "reread": false, "reread_block": -1, "threat": "", "fail_stage": "", "message": "", "done": false,
			"closed": false}
		_next += 1
		records.append(current)
		while records.size() > KEEP:
			records.pop_front()
	var st: Array = current["stages"]
	if not st.has(stage):
		st.append(stage)
	match stage:
		"pending":
			current["hash"] = String(info.get("hash", ""))
			current["signed_ms"] = int(info.get("at_ms", _now_ms()))  # this computer's clock, and labelled so wherever shown
		"confirmed":
			current["ok"] = true
			current["hash"] = String(info.get("hash", current["hash"]))
			current["block"] = int(info.get("block", -1))
			current["seen_ms"] = int(info.get("at_ms", _now_ms()))
			current["closed"] = true  # the next stage is a new write, even under the same label (the re-read runs on)
		"failed":
			current["fail_stage"] = String(info.get("stage", ""))
			current["message"] = String(info.get("message", ""))
			current["threat"] = Scheuchzer.threat_of(current["fail_stage"], info.has("revert"))
			current["done"] = true
			current["closed"] = true
	return current


func _on_stage(label: String, stage: String, info: Dictionary) -> void:
	var rec := on_stage(label, stage, info)
	_publish(rec)
	if stage == "confirmed":
		_reread(rec)
	elif stage == "failed" and String(rec.get("hash", "")) != "":
		_recover_later()  # signed and sent, then something failed: the ticket may stand on the chain all the same


var _recovering := false
var _again := false


## Every hash in the book that may be a ticket this computer never credited: claimed from the chain (ArcadePay.recover).
## A ticket whose check failed when it was minted (the node slow, the read-back failing, the game closed) is played
## after all. Hashes ruled out are never read again. Not in a --session view or a tool run.
func recover_tickets(hint: String = "") -> Array:
	if _wallet == "" or _viewing():
		return []
	if _recovering:
		_again = true
		return []
	_recovering = true
	var hashes: Array = []
	for r in records:
		if String(r.get("hash", "")) != "":
			hashes.append(String(r["hash"]))
	var found: Array = await ArcadePay.recover(_wallet, hashes, hint)
	_recovering = false
	if not found.is_empty():
		tickets_found.emit(found)
	if _again:
		_again = false
		return await recover_tickets(hint)
	return found


## After a failed write that had a hash: try the chain twice more (the node may only be slow).
func _recover_later() -> void:
	for wait_s in [20.0, 90.0]:
		await get_tree().create_timer(wait_s).timeout
		await recover_tickets()


func _viewing() -> bool:
	# A tool (-s) runs its own SceneTree script; a --session view looks at another wallet's book.
	return get_tree().get_script() != null or Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--session="))


## The fourth guardian: read the chain again after the receipt. The tx's nonce and the wallet's transaction count at the
## head: the count must be past the nonce (the chain's state moved on with this write). A failed read leaves it unlit
## ("—" in the book), never guessed.
func _reread(rec: Dictionary) -> void:
	var chain := get_node_or_null("/root/Chain")
	var wallet := get_node_or_null("/root/Wallet")
	if chain == null or wallet == null or String(rec.get("hash", "")) == "":
		rec["done"] = true
		_publish(rec)
		return
	var rpc_client: Object = chain.get("rpc")
	var tx: Dictionary = await wallet.read_transaction(String(rec["hash"]))
	var head: int = await chain.refresh_head()
	var cr: Dictionary = await rpc_client.get_transaction_count(String(wallet.address), "latest")
	var b: Dictionary = await BlockClock.read(int(rec.get("block", -1))) if int(rec.get("block", -1)) > 0 else {}
	rec["block_time"] = int(b.get("timestamp", -1)) if not b.is_empty() else -1  # the chain's; unread = −1, never a guess
	if not tx.is_empty() and bool(cr.get("ok", false)) and head >= 0:
		var nonce := String(tx.get("nonce", "0x0")).hex_to_int()
		var count := String(cr.get("result", "0x0")).hex_to_int()
		if count > nonce and head >= int(rec.get("block", -1)):
			rec["reread"] = true
			rec["reread_block"] = head
	rec["done"] = true
	_publish(rec)
	recover_tickets()


## Adds facts the writer knows to the record of tx `hash` (ChatFeed: {room, lines} for a room-line write). False = no
## such record on this machine.
func tag(hash: String, meta: Dictionary) -> bool:
	var h := hash.to_lower()
	for i in range(records.size() - 1, -1, -1):
		var r: Dictionary = records[i]
		if String(r.get("hash", "")).to_lower() == h and h != "":
			for k in meta:
				r[k] = meta[k]
			if bool(r.get("done", false)):
				_save()
			changed.emit(r)
			return true
	return false


static func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func _publish(rec: Dictionary) -> void:
	if lamps:
		lamps.show_record(rec)
	if bool(rec.get("done", false)):
		_save()
	changed.emit(rec)


## The last record (the write in hand, or the last one ended; {} = none yet).
func last() -> Dictionary:
	return records[records.size() - 1] if not records.is_empty() else {}


## The verified writes, newest first.
func verified() -> Array:
	var out := records.filter(func(r): return bool(r.get("ok", false)))
	out.reverse()
	return out


func _load(w: String) -> Array:
	if w == "":
		return []
	var cf := ConfigFile.new()
	if cf.load(FILE) != OK:
		return []
	var a = cf.get_value(w, "records", [])
	return a if a is Array else []


func _save() -> void:
	if _wallet == "" or Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--session=")):
		return  # a --session view never writes another wallet's book
	var cf := ConfigFile.new()
	cf.load(FILE)
	var keep: Array = []
	for r in records:
		if bool(r.get("done", false)):
			keep.append(r)
	cf.set_value(_wallet, "records", keep.slice(maxi(0, keep.size() - KEEP)))
	cf.save(FILE)
