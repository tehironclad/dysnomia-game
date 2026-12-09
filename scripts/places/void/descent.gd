class_name Descent
extends RefCounted
## Her descent and the machine's own numbers (WP 20.6, LEARNINGS §124). Pure: the eight hops and what each landing's
## plaque says, her reactions library's six numbers as a plate, and striking your LAU's Rod or Cone (SHA.React as a CALL,
## checked against her formula). DescentRead reads, DescentShaft draws, the Void place runs it.
##
## Hers: the descent VOID.Nu() [SIU] → .Psi() [YANG] → .Mu() [YAU] → .Tau() [ZHOU] → .Upsilon() [ZHENG] → .Eta() [YI] →
## .Psi() [SHIO] → .Rod() [SHA] (TSVOS Vol. 5:67–68; the site's data/rings.js, which also holds each contract's line from
## her ring map); her reactions library's six numbers BLACK, WHITE, HYUN, SHUTTER, BRIGHTNESS, HUE (her email of 20 Feb
## 2025: "data that could be displayed in relation to any LAU token"; ReactionsLib, VOID's "corereactions"); SHA.React:
## Eta = Pi^Channel mod Theta, Kappa = Pi^Theta mod Channel (the site's core.js; matched live 2026-12-09 on two SHAs).
## Ours: the shaft and its landings; the hop's answer checked against the game's own constant where there is one; a
## number's colour (hue = n ÷ her MotzkinPrime); Theta = her MotzkinPrime and Pi = the head block unless typed; the
## answers rung as steps of her 22 (mod 22). A React is never SENT from here: sent, it mints 1 token to the SHA, not to
## you, and changes nothing you hold (the site's trace).

const HOPS := [
	{"from": "VOID", "call": "Nu()", "to": "SIU"},
	{"from": "SIU", "call": "Psi()", "to": "YANG"},
	{"from": "YANG", "call": "Mu()", "to": "YAU"},
	{"from": "YAU", "call": "Tau()", "to": "ZHOU"},
	{"from": "ZHOU", "call": "Upsilon()", "to": "ZHENG"},
	{"from": "ZHENG", "call": "Eta()", "to": "YI"},
	{"from": "YI", "call": "Psi()", "to": "SHIO"},
	{"from": "SHIO", "call": "Rod()", "to": "SHA"},
]
## Her ring map's line for each (the site's data/rings.js; SHIO and SHA as she lists their parts).
const LINES := {
	"VOID": "the Kronecker point (K⁰ = [1])",
	"SIU": "Aura(), Miu()",
	"YANG": "Tai Rho { Bang, Lai, Le }, Pole[0..2]",
	"YAU": "+Y Muon Rotor",
	"ZHOU": "−Y Baryon Stator",
	"ZHENG": "Sigma[idx], GetRodByIdx, InstallRod, InstallCone, Mau, Iodize",
	"YI": "SHIO Psi, mapping(address => Bao) Nu, … Bing, Bang, Ionize, React",
	"SHIO": "Shao { SHA Rod, SHA Cone, uint64 Barn }, Generate, Isomerize, Isolate, Magnetize, React",
	"SHA": "Conify → Foundation, Saturate → Chin, Bond → Dynamo",
}
## The game's own constants: a hop's answer is checked against them. YI's own SHIO and its Rod have none.
const KNOWN := {"SIU": Contracts.SIU, "YANG": Contracts.YANG, "YAU": Contracts.YAU, "ZHOU": Contracts.ZHOU,
	"ZHENG": Contracts.ZHENG, "YI": Contracts.YI}
const LIGHTS := ["BLACK", "WHITE", "HYUN", "SHUTTER", "BRIGHTNESS", "HUE"]
const LANDING_M := 6.0  ## ours: the landings' spacing down the shaft
const ZERO := "0x0000000000000000000000000000000000000000"


## Pure: hop k's answer from its call's result ({ok, data} as Multicall gives it): {ok, address, known: true/false/null}.
## A failed call, a short answer or the zero address is no answer.
static func parse_hop(k: int, r: Dictionary) -> Dictionary:
	var v = Multicall.value(r, ["address"])
	var a := String(v[0]).to_lower() if v != null else ""
	if a == "" or a == ZERO:
		return {"ok": false, "address": "", "known": null}
	var to := String(HOPS[k]["to"])
	return {"ok": true, "address": a, "known": (a == String(KNOWN[to]).to_lower()) if KNOWN.has(to) else null}


## Pure: how far the lift goes: the landings, in order, before the first that has no answer.
static func reach(hops: Array) -> int:
	var n := 0
	for h in hops:
		if not bool(h.get("ok", false)):
			break
		n += 1
	return n


## Pure: landing k's plaque (k 0..7: reached by hop k). `h` = parse_hop's answer, {} not read yet. Lines: the contract's
## name, the address read, her line, and where it came from; a failed hop: "—" and the lift stops here.
static func plaque(k: int, h: Dictionary, block: int) -> Array:
	var hop: Dictionary = HOPS[k]
	var to := String(hop["to"])
	var src := "%s.%s at block %s" % [hop["from"], String(hop["call"]).trim_suffix("()") + "()", str(block) if block >= 0 else "—"]
	if h.is_empty():
		return [to, "reading…", LINES[to], src]
	if not bool(h["ok"]):
		return [to, "—", "no answer: the lift stops here", src]
	var addr := String(h["address"])
	var mark := ""
	if h["known"] == true:
		mark = "  ✓ the game's"
	elif h["known"] == false:
		mark = "  ≠ the game's %s" % short(String(KNOWN[to]))
	return [to, short(addr) + mark, LINES[to], src]


static func short(a: String) -> String:
	return a.left(6) + "…" + a.right(4) if a.length() == 42 else a


## Pure: her six numbers from one Multicall's results (in LIGHTS order): an int each, or null unread.
static func parse_lights(rs: Array) -> Array:
	var out: Array = []
	for i in LIGHTS.size():
		var v = Multicall.value(rs[i], ["uint256"]) if i < rs.size() else null
		var n = QfnReactor.num(v[0]) if v != null else null
		out.append(n)
	return out


## Pure (ours): a number's colour: hue = n ÷ her MotzkinPrime (each is below it), full of light; null → a dim grey.
static func light_color(n) -> Color:
	if n == null:
		return Color(0.22, 0.24, 0.28)
	return Color.from_hsv(fposmod(float(n) / float(Contracts.MOTZKIN_PRIME), 1.0), 0.62, 0.95)


## Pure: the plate's lines: "BLACK 235,517,540,188,641", "—" unread.
static func light_lines(ns: Array) -> Array:
	var out: Array = []
	for i in LIGHTS.size():
		out.append("%s  %s" % [LIGHTS[i], _commas(ns[i]) if i < ns.size() and ns[i] != null else "—"])
	return out


static func _commas(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


# --- Striking your Rod or Cone (SHA.React as a call) ---------------------------------------------------------------

## Pure: what her formula says a strike answers: {eta, kappa}, or {} if it would revert (ReactionZeroError: either 0).
static func expect(pi: int, theta: int, channel: int) -> Dictionary:
	if pi <= 0 or theta <= 1 or channel <= 0:
		return {}
	var eta := QfnReactor.powmod(pi, channel, theta)
	var kappa := QfnReactor.powmod(pi, theta, channel)
	if eta == 0 or kappa == 0:
		return {}
	return {"eta": eta, "kappa": kappa}


## Pure: the chain's answer to React(Pi, Theta) (an eth_call's result {ok, result} or {ok: false, revert}) →
## {ok, eta, kappa} or {ok: false, why}.
static func parse_react(r: Dictionary) -> Dictionary:
	if not bool(r.get("ok", false)):
		var rv: Dictionary = r.get("revert", {}) if r.get("revert") is Dictionary else {}
		var nm := String(rv.get("name", ""))
		return {"ok": false, "why": String(Contracts.ERROR_HINTS.get(nm, nm if nm != "" else "no answer (the node said: %s)" % String(r.get("error", "—"))))}
	var d := Abi.strip0x(String(r.get("result", "")))
	if d.length() < 128:
		return {"ok": false, "why": "a short answer"}
	var w: Array = Abi.decode(["uint256", "uint256"], "0x" + d)
	var eta = QfnReactor.num(w[0])
	var kappa = QfnReactor.num(w[1])
	if eta == null or kappa == null:
		return {"ok": false, "why": "an answer too big to read"}
	return {"ok": true, "eta": eta, "kappa": kappa}


## Pure: the strike's two notes, steps of her 22.
static func notes(eta: int, kappa: int) -> Array:
	return [posmod(eta, 22), posmod(kappa, 22)]


## Pure: the strike's lines: what was struck, the chain's answer, and her formula's check with the Channel read.
static func strike_lines(which: String, sha: String, pi: int, theta: int, ans: Dictionary, channel, block: int) -> Array:
	var head := "%s  %s  ·  React(Pi %d, Theta %d) as a call at block %s" % [which.to_upper(), short(sha), pi, theta, str(block) if block >= 0 else "—"]
	if not bool(ans.get("ok", false)):
		return [head, "— %s" % String(ans.get("why", "not read"))]
	var out := [head, "Eta %d  ·  Kappa %d  ·  notes %s of her 22" % [ans["eta"], ans["kappa"], notes(ans["eta"], ans["kappa"])]]
	if channel == null:
		out.append("her formula: — (the Channel was not read)")
	else:
		var e := expect(pi, theta, int(channel))
		var same := not e.is_empty() and int(e["eta"]) == int(ans["eta"]) and int(e["kappa"]) == int(ans["kappa"])
		out.append(("✓ her formula: Pi^Channel mod Theta, Pi^Theta mod Channel (Channel %d)" if same
			else "≠ her formula with Channel %d: the chain's answer is shown") % int(channel))
	out.append("Never sent: a sent React mints 1 token to the SHA, not to you.")
	return out
