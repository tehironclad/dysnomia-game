class_name Instars
extends RefCounted
## Her instar ladder on your wagon (WP 20.8, LEARNINGS §128). Pure.
## Hers (TSVOS Vol. 3 §12, "Post-Embryonic Metamorphosis (6 Instars 0x3F & 8 Imaginal Discs 0xFF)"):
##   L1..L4   the insect accretes the four stellar holdings (she names Eris, Fomalhaute, Fornax, Tethys);
##   L5       the chrysalis, RING.Eta();
##   L6       the imago's eclosion, META.Beat() → GWAT.Gwat().
## Her moult (TSVOS Vol. 13 §102.1, the Brooks-Dyar rule): each ecdysis grows the body 1.260× (1.26³ ≈ 2: the volume doubles).
## Ours: the wagon's four wheels are the game's four Beat holdings (Fomalhaute, Fornax, Tethys, qZů: she names Eris where the
## game has qZů, said on the card). Each SOUND wheel is a moult (the stage counts them); a cracked wheel is a split shell, an
## off wheel a shell not grown, an unread (grey) one an outline, and then the stage is a floor ("at least"). The chrysalis
## needs all four sound AND RING.Eta() (an eth_call from your wallet; nothing sent) answering with Iota and Chao both non-zero
## (LEARNINGS §4: Chao 0 = no Fomalhaute on the LAU, Iota 0 = a missing, small or round Fornax/Tethys/qZů). The imago needs the
## chrysalis AND a Beat of yours proven by its receipt (MoveLog.beat). GWAT.Gwat() is not deployed: said, never drawn as done.

const RATIO := 1.26  ## hers: the Brooks-Dyar ratio
const HERS := ["Eris", "Fomalhaute", "Fornax", "Tethys"]  ## her four holdings, in her order
const NAMES := ["egg", "L1", "L2", "L3", "L4", "L5 · chrysalis", "L6 · imago"]
const SHELL := {"sound": "moulted", "cracked": "split", "off": "bare", "grey": "outline"}


## RING.Eta()'s answer (a Chain.rpc result; {} = not asked) → {state: answers | zero | reverts | unread, phoebe, iota, chao,
## charge (decimal strings), why}. "zero": it answered but Iota or Chao is 0 (no chrysalis). Never read as "reverts" unless
## the node said revert.
static func eta_of(r: Dictionary) -> Dictionary:
	if r.is_empty():
		return {"state": "unread", "why": "not read"}
	if bool(r.get("ok", false)):
		var hex := Abi.strip0x(String(r.get("result", "")))
		if hex.length() < 256:
			return {"state": "unread", "why": "a short answer"}
		var v := Abi.decode(["uint256", "uint256", "uint256", "uint256"], "0x" + hex)
		var out := {"phoebe": BigInt.to_decimal(BigInt.from_hex(v[0])), "iota": BigInt.to_decimal(BigInt.from_hex(v[1])),
			"chao": BigInt.to_decimal(BigInt.from_hex(v[2])), "charge": BigInt.to_decimal(BigInt.from_hex(v[3])), "why": ""}
		out["state"] = "zero" if out["iota"] == "0" or out["chao"] == "0" else "answers"
		if out["state"] == "zero":
			out["why"] = "Chao is 0 (no Fomalhaute on the LAU)" if out["chao"] == "0" else "Iota is 0 (a missing, small or round holding)"
		return out
	if String(r.get("kind", "")) == "revert":
		var rev := Abi.revert_of(r)
		return {"state": "reverts", "why": String(rev.get("name", "")) if String(rev.get("name", "")) != "" else String(rev.get("message", "reverted"))}
	return {"state": "unread", "why": String(Abi.revert_of(r).get("message", "no answer"))}


## The insect from the wagon (Wagon.of), Eta (eta_of) and the Beat proof (MoveLog.beat: {tx, block} or null).
## → {stage: -1 (unread) … 6, floor, name, scale (RATIO^stage), shells: [{key, name, hers, state, shell}], eta, imago_tx,
##    line, block}.
static func of(wagon: Dictionary, eta: Dictionary, beat) -> Dictionary:
	var wheels: Array = wagon.get("wheels", [])
	var st := String(wagon.get("state", ""))
	var out := {"stage": -1, "floor": false, "name": "—", "scale": 1.0, "shells": [], "eta": eta, "imago_tx": "",
		"block": int(wagon.get("block", -1))}
	if wheels.size() != 4 or st in ["no-wallet", "reading", "unknown", ""]:
		out["line"] = "Your insect: — (%s)" % ("connect a wallet" if st == "no-wallet" else "its four holdings are not read yet")
		return out
	if st == "no-lau":
		out["line"] = "Your insect: no egg yet: it is laid on your LAU (the Void makes one)."
		return out
	var sound := 0
	var grey := 0
	for i in 4:
		var w: Dictionary = wheels[i]
		var s := String(w.get("state", "grey"))
		if s == "sound":
			sound += 1
		elif s == "grey":
			grey += 1
		out["shells"].append({"key": String(w.get("key", "")), "name": String(w.get("name", "")), "hers": HERS[[1, 2, 3, 0][i]],
			"state": s, "shell": SHELL.get(s, "outline")})
	var stage := sound
	if sound == 4 and String(eta.get("state", "")) == "answers":
		stage = 5
		if beat is Dictionary and String(beat.get("tx", "")) != "":
			stage = 6
			out["imago_tx"] = String(beat["tx"])
	out["stage"] = stage
	out["floor"] = grey > 0
	out["name"] = NAMES[stage]
	out["scale"] = pow(RATIO, stage)
	out["line"] = line_of(out)
	return out


## The line under the insect.
static func line_of(ins: Dictionary) -> String:
	var stage := int(ins["stage"])
	if stage < 0:
		return String(ins.get("line", "Your insect: —"))
	var at := " · block %s" % TokenFormat.group(str(int(ins["block"]))) if int(ins["block"]) >= 0 else ""
	var head := "Your insect: %s%s" % ["at least " if bool(ins["floor"]) else "", NAMES[stage]]
	var grown := " · ×%.2f (%d moult%s at the 1.26)" % [pow(RATIO, mini(stage, 4)), mini(stage, 4), "" if mini(stage, 4) == 1 else "s"] if stage > 0 else ""
	var why := ""
	var eta: Dictionary = ins.get("eta", {})
	if stage == 4:
		match String(eta.get("state", "unread")):
			"answers":
				why = " · RING.Eta() answers: no Beat of yours proven yet, so no imago"
			"zero":
				why = " · no chrysalis: RING.Eta() answers, but %s" % String(eta["why"])
			"reverts":
				why = " · no chrysalis: RING.Eta() reverts (%s)" % String(eta["why"])
			_:
				why = " · chrysalis: — (RING.Eta() not read: %s)" % String(eta.get("why", "not read"))
	elif stage == 5:
		why = " · RING.Eta() answers (Iota and Chao non-zero); the imago waits for a Beat proven by its receipt"
	elif stage == 6:
		why = " · eclosed: your Beat %s… proven by its receipt; the GWAT.Gwat() is not deployed" % String(ins["imago_tx"]).left(10)
	else:
		var split: Array = (ins["shells"] as Array).filter(func(s): return String(s["state"]) == "cracked").map(func(s): return String(s["name"]))
		if not split.is_empty():
			why = " · split shell: %s" % ", ".join(split)
	return head + grown + why + at

