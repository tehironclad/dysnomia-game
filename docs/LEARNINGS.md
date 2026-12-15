# Dysnomia — what we've learned (reference for the v2 rework)

This is the fact sheet the game must encode. It distills ~190 rounds of research in
**tehironclad/entropy-ai-pulse** (HEAD `18c9df8`) plus live checks made on **2026-11-22**
(PulseChain head ≈ block 28,124,000). The plan that uses it is [`REWORK_PLAN.md`](./REWORK_PLAN.md).

**Tags:** **[live]** checked against the chain on 2026-11-22 (by us or by the research repo's own
live tooling) · **[calc]** recomputed with keccak-256 · **[src]** from the research repo's verified code
or notes · **[kb]** second-hand reconstruction (the deployed contracts are **not** source-verified on
the explorer) · **[inf]** inference.

Research-repo paths below are relative to `entropy-ai-pulse/`. To read them in a coding session,
attach that repo read-only.

---

## 0. Status snapshot (2026-11-22)

| Fact | Value | Tag |
|---|---|---|
| WORLD, WAR, VITUS, H2O, GWAT | **Not deployed.** The Dysnomia deployer `0x0474606332105A1dA6FC8EF7De2470551D389Cb9` is still at nonce **712**, same as 2026-10-15. | [live] |
| Territories (QINGs) | **942** `NewQing` events on MAP (first block 22,813,947, newest 28,100,833). The site's snapshot (2026-11-17) has 940. The game ships **263**. | [live] |
| The game's backend `https://entropy-dysnomia.vercel.app` | **Gone**: `DEPLOYMENT_NOT_FOUND` on every route. | [live] |
| The site, now | **`https://enterdysnomia.com`** (since 2026-11-25; `systm0.vercel.app` answers 307 to it). Its API relays to the pulse node on the box, and falls back to reading the chain itself. The game's default (`Contracts.DEFAULT_SITE_API`); a saved retired default is moved to it on load, a typed address is kept. | [live] |
| The game's Supabase project | Host does not resolve (NXDOMAIN). Realtime multiplayer and voice are dead. | [live] |
| Players | ~**57** YUE players (`data/players.json`, block 28,240,217; 55 at 28,122,418); 28 "onboarded roster" players in Oct. | [src] |
| Identities | **21,255** LAUs, only ~1,650 distinct usernames (KEK ×9,424, "." ×4,720 …). | [src] |
| Chat volume | **8,201** Void messages; **22,764** room messages across 934 rooms (Shell City alone: 16,905). | [src] |
| Block time | ≈ 10.3 s | [src] |

**What this means for the game:** the territory-conquest layer is still latent. The off-chain
features the game was built around are all dead. The live game today is identity → reacting at
territories (bars) → rooms and chat, plus readiness for WORLD.

---

## 1. The real loop

```
Wallet ─▶ LAUFactory.New(name,symbol) ─▶ LAU.Username(≤12 chars) ─▶ CHO.Enter(LAU)        identity
       ─▶ SEI.Start(LAU,name,symbol) ─▶ CHOA.Play(LAU)                                    your YUE scoreboard
       ─▶ CHEON.Su(qing)  or  CHOA.Chat(qing,msg)                                         FUEL: bars grow
       ─▶ (four holdings in place) META.Beat(waat)                                       heartbeat, readiness
       ─▶ WORLD.Code(lat,lon,qing)   [NOT DEPLOYED]                                       code a map cell
       ─▶ WAR.Faa(qing,pos) → H2O + CO2; WORLD.Distribute → payouts; GWAT spawns          [NOT DEPLOYED]
```

- **Su = the primary live move** [live]. `CHEON.Su(qing)` adds `Omega_Q` to your `Hypobar[qing]` and
  `Omicron_p` to your `Epibar[qing]`. It returns `(Charge, Hypobar, Epibar)` and mints **+1 YUE** to
  your wallet. It does **not** need Join. CHEON hit its cap (91,700), so Su pays **0 CHEON**.
- **CHOA.Chat(qing, msg)** is the same reaction plus a room message. It **needs admission**, and it
  mints 1 of the room's own token *into the room*, not to you.
- **Players cannot call `YUE.React`**: it is owner-only (SEI and CHAN). Old docs that say "call
  YUE.React" are wrong.
- **AFFECTION "terraform" ops** (`Alpha/Beta/Pi/Rho/Generate/Upsilon`) are real and permissionless.
  They mint AFFECTION **into the AFFECTION contract's own reserve** and touch only AFFECTION and MATH.
  They **do not** change bars, Charge, range, or any territory [live]. This is the single biggest
  correction to the Feb 2026 spec, which assumed "AFFECTION = terraforming the territory".
- **Bars only grow.** No burn exists anywhere in Dysnomia [src]. No leaderboard or win condition
  consumes the bars yet, beyond (future) WORLD staking.

---

## 2. Addresses (chain 369). Each one was checked for contract code on 2026-11-22 [live]

| Contract | Address | Notes |
|---|---|---|
| VOID | `0x965B0d74591bF30327075A247C47dBf487dCff08` | |
| SIU | `0x43136735603D4060f226C279613A4dD97146937c` | |
| **LAUFactory** | `0xbA6CcD38992839aEE20D5bF9125b1d94190b091C` | The 21,255-LAU registry was crawled from it. ⚠ `0x8013Dd64…576B`, cited in old docs, has **no code**. |
| CHO (also the **Tethys** token) | `0xB6be11F0A788014C1F68C92F8D6CcC1AbF78F2aB` | `ZI.Tethys()` returns CHO |
| MAP | `0xD3a7A95012Edd46Ea115c693B74c5e524b3DdA75` | emits `NewQing` |
| HECKE | `0x29A924D9B0233026B9844f2aFeB202F1791D7593` | coordinates |
| CHAN | `0xe250bf9729076B14A8399794B61C72d0F4AeFcd8` | wallet → YUE |
| CHOA | `0x0f5a352fd4cA4850c2099C15B3600ff085B66197` | Play, Chat, Yuan |
| SEI | `0x3dC54d46e030C42979f33C9992348a990acb6067` | Start |
| CHEON | `0x3d23084cA3F40465553797b5138CFC456E61FB5D` | Su |
| META | `0xE77Bdae31b2219e032178d88504Cc0170a5b9B97` | Beat |
| RING | `0x1574c84Ec7fA78fC6C749e1d242dbde163675e72` | Eta, Phobos() |
| PANG | `0xEe25Ccd41671F3B67d660cf6532085586aec8457` | |
| ZI | `0xCbAdd3C3957Bd9D6C036863CB053FEccf3D53338` | |
| XIE | `0x4Df51741F2926525A21bF63E4769bA70633D2792` | Fornax() |
| XIA | `0x7f4a4DD4a6f233d2D82BE38b2F9fc0Fef46f25FA` | Charge, Fomalhaute() |
| MAI | `0xc48B0a4E79eF302c8Eb5be71F562d08fB8E6A3d8` | |
| QI | `0x4d9Ce396BE95dbc5F71808c38107eB7422FD9a03` | Eris() |
| AFFECTION | `0x24F0154C1dCe548AdF15da2098Fdd8B8A3B8151D` | supply ≈ 438M of a 1,111,111,111 cap (Oct 2026 reading) |
| **Fornax** (SHIO) | `0xF6C50fFE7efbDeE63A92E52A4D5E9afF7fb4A4D7` | one of the four holdings |
| **Fomalhaute** (SHIO) | `0x7aE73C498A308247BE73688c09c96B3fd06dDB84` | one of the four holdings; **also the Void chat log** (the game calls it `LOG_STORAGE`) |
| Eris | `0xE843765114992e18061498aeD708537cE9d924FA` | matters when held **by a territory** (sets Charge base) |
| **Phobos QING = "Zürich QING" (qZů)** | `0xb0Ba7D36B7F0505879179ecE7401F24eB653c6E1` | the Phobos holding is **this QING's own token**. Waat `0x0116ffdf05f579f35879129076ff12f3c18bc4a0b85bda626f6bf7f2fcb7fafc` |
| Zürich *asset* token | `0x583d1C1427308f7f96BFd3E0d7A3F9674D8BF8ec` | ⚠ The game's `ZUO_ADDRESS` points here, but this is **not** the Phobos holding and **not** a ZUO contract. |
| CROWS | `0x203e366A1821570b2f84Ff5ae8B3BdeB48Dc4fa1` | ≥ 25e18 → universal bouncer |
| WITHOUT | `0x173216Ed67eBF3E6767D86e8b3Ff32e0d64437bF` | any balance → banned (59 wallets) |
| NoNukes token / NoNukes QING | `0x174A0ad99c60c20D9B3D94c3095BC1fb9ddEFd62` / `0x4dd0371c02631bfd17ad10ab7c0e35a047ff2d20` | |
| MATH ("Xiao", atropaMath) | `0xB680F0cc810317933F234f67EB6A9E923407f05D` | shared RNG/math library |
| **Multicall3** | `0xca11bde05977b3631167028862be2a173976ca11` | use `aggregate3` for batched reads |
| WPLS | `0xa1077a294dde1b09bb078844df40758a5d0f9a27` | |
| Dysnomia deployer (EOA) | `0x0474606332105A1dA6FC8EF7De2470551D389Cb9` | its nonce moving past 712 is the WORLD launch signal. Its CREATE addresses are precomputed in `assets/data/deployer_creates.json` (nonce 132 → MAP checks out); the game's World watch reads code there |
| PKMinter | `0x9f4E1471e614747A9a56A33eb0338671ebA1dE2B` | code read 2026-12-01. Mints PK tokens and owns them, so creators **can't Rename** them (the author, 2026-06-05) |
| ㊵ "PKI Tester" | `0x3827e9035D94Ad636d006288683ADE2294f210a5` | code, `name()`, `symbol()` read 2026-12-01. **Its 40 signer keys were published by its author**: a public demo token, never value. `Contracts.NEVER_TRADE`: never in a trade, a wager or a card |
| Time Stamp (TS) | `0x380c3a6e2fD91CffB5a88BDeF9da85654A94F93D` | `eth_getCode`, `owner()`, `totalSupply()` read at block 28,200,708 (2026-12-01). `owner()` = `0x7a20…3414` (the author's `atropa`, MATH's owner too); supply 15,511 TS (a Motzkin prime). Deployed 2026-01-22 per the author. An AI-reported owner `0x217d…` is **wrong** |
| WORLD / WAR / GWAT / VITUS / H2O | **none** | Never ship a guessed address. Clients have already sent `Code()` to WITHOUT by mistake, and a "GWAT address" with no code was once published. |

Per-territory addresses (942 QINGs), LAUs and YUEs are discovered at runtime (§8).

---

## 3. Selectors, events, errors. Every selector below was recomputed [calc]

### Writes
| Call | Selector | Notes |
|---|---|---|
| `LAUFactory.New(string name, string symbol)` | `0x8c6dc5ec` | deploys your LAU |
| `LAU.Username(string)` | `0xc6bf2b65` | owner only, ≤ 12 chars |
| `CHO.Enter(address LAU)` | `0x37a2e752` | registers your Soul. Blocked for WITHOUT holders. |
| `SEI.Start(address LAU, string, string)` | `0x78519019` | deploys your YUE. Argument order is (address, name, symbol). |
| `CHOA.Play(address LAU)` | `0x74ff4718` | activates you; mints 1 YUE, which fixes `ZeroHoldings` |
| **`CHEON.Su(address qing)`** | `0x753a0c09` | → (Charge, Hypobar, Epibar) |
| `CHOA.Chat(address qing, string)` | `0xb340a780` | react + room message; needs admission. `QING.Chat(address LAU, string)` has the **same selector** (only the first argument differs). |
| `QING.Join(address LAU)` | `0x0764c80c` | needs an asset allowance **strictly greater** than the cover. Gives a 1-day admission keyed to the LAU. |
| `LAU.Chat(string)` | `0x21516fc4` | posts to the **Void** (global) log |
| `META.Beat(uint256 waat)` | `0xd5215e06` | takes a **Waat**, not an address → (Dione, Charge, Deimos, Yeo) |
| ERC-20 `approve(address,uint256)` / `transfer(address,uint256)` | `0x095ea7b3` / `0xa9059cbb` | moving holdings onto your LAU; Join allowance |
| AFFECTION `Alpha(uint64)` `Beta(uint64)` `Pi()` `Rho()` `Generate()` `Upsilon(uint64,bool)` | `0xe95b237f` `0x7ab0960d` `0x5c13dbf0` `0xa4566950` `0xd805b650` `0xdf4c7406` | reserve mints only (§1) |
| `QING.setCoverCharge(uint256)` / `setGuestlist(address)` / `removeGuest(address)` / `setStaff(address,bool)` / `setBouncerDivisor(uint16)` | `0x7dfe96f3` / `0x0d4ec845` / `0x5256bfe7` / `0x328d13e3` / `0x3c7e0c00` | bouncers only (`BouncerUnauthorized(address,address,address)` `0xb6c14f53`); guest list and admission are keyed to the **LAU**. Read `QING.bouncer(address)` `0x37d74ffe` with `from` = wallet, `NoCROWS()` `0xd5ca77c4`. Selectors by the site's own keccak (tools/golden). |
| `LAU.Leave()` / `LAU.Void(bool,bool)` | `0xac8f5ead` / `0x414c3935` | Leave only writes a log line. **Void(true,true) is not a reset**: a live simulation kept the same Soul. |
| *(latent)* `WORLD.Code(int256,int256,address)` | `0x99790fb6` | not deployed |
| *(latent)* `WAR.Faa(address,uint256)` | `0xe24893a2` | not deployed |

### Reads (use `eth_call`)
| Call | Selector | Notes |
|---|---|---|
| `CHO.GetUserTokenAddress(address wallet)` → LAU | `0xe80c28bf` | |
| `CHAN.Yan(address wallet)` → YUE | `0x18025d89` | |
| `LAU.Username()` | `0xc584460d` | |
| `LAU.Saat(uint256 i)` | `0x088aee78` | **0 = Pole** (66,987,264,069,958 for *every* LAU), **1 = Soul**, **2 = Aura** = `uint160(wallet) % 953467954114363` |
| `YUE.Bar(address qing)` → (Hypobar, Epibar) | `0xc253aded` | raw integers |
| `QING.Waat()` / `Entropy()` / `Asset()` / `GWAT()` | `0xa138da0b` / `0x40c48dfa` / `0xdf42e80e` / `0x8dd6363c` | Entropy is fixed at creation |
| `QING.CoverCharge()` / `BouncerDivisor()` / `Admitted(address LAU)` | `0xfbe5a232` / `0x0aae7978` / `0xdfffcc74` | `Admitted` is always true when the cover is 0 |
| `HECKE.Compliment(uint256 waat)` → (int256 **lon**, int256 **lat**) | `0x3353268d` | ~240-bit integers (§6) |
| `MAP.GetMapQing(int256 lat, int256 lon)` | `0xb93ae85f` | ⚠ pass Compliment's words **swapped**: (word1, word0) |
| `MAP.GetQing(uint256)` / `MAP.Offset()` | `0x20bc1aa2` / `0x5261d74a` | Offset = 476,733,977,057,179 |
| `CHOA.Yuan(address token)` | `0xd6047e37` | needs `from` = wallet |
| `RING.Eta()` | `0x4209b07c` | needs `from` = wallet; used to diagnose readiness |
| ERC-20 `balanceOf` / `totalSupply` / `decimals` / `name` / `symbol` / `allowance` | `0x70a08231` / `0x18160ddd` / `0x313ce567` / `0x06fdde03` / `0x95d89b41` / `0xdd62ed3e` | `maxSupply()` `0xd5abeb01` is in **whole tokens** |
| Multicall3 `aggregate3((address,bool,bytes)[])` | `0x82ad56cb` | |

**`tx.origin` reads.** These must be `eth_call` with **`from` = the player's wallet**, or they revert
(e.g. `UserNotEntered`): CHOA.Yuan, CHO.GetUser/GetUserSoul, SEI.Chi, XIE.Power, XIA.Charge, ZI.Spin,
PANG.Push, RING.Eta, META.Beat, CHEON.Su. The game's `XIE.Power` read omits `from`; that is why it
reverted 12 out of 12 times.

### Events
| Event | topic0 | Emitter | Decode |
|---|---|---|---|
| **Room chat** `LogEvent(string Username, uint64 Soul, uint64 Aura, string LogLine)` | `0xb916a3aaef1d0f80cd78f5fca0067f557f3db4a63748929d2e5e8d0014549374` | each QING | Nothing is indexed; data words are [offset of Username, Soul, Aura, offset of LogLine]. **Accept only known QING emitters**, because anyone can emit a copy of this event. |
| **Void chat** `LogEvent(uint64 Soul, uint64 Aura, string)` | `0x6b81130c485ac9b98332fa40c2e57900867815b0fe1497e1a168caf930fc9c9d` | Fomalhaute `0x7aE7…DB84`, from block 21,000,000 | text is `"<Username> line"`, parse with `^<([^>]+)>\s*([\s\S]*)$` |
| **`NewQing(address QING, address Integrative, uint256 Waat)`** | `0x692bc76be0a4b0d71d90e36ee97b1f3c4141095ea3c22b01b9f620da2e4b5e2e` | MAP | all fields are in data. **One `eth_getLogs` from block 0 returns every territory (~4 s).** |
| ERC-20 `Transfer` | `0xddf252ad…` | | each Su emits a CHEON→YUE transfer of 0, then mints 1 YUE from 0x0 **to the YUE contract**, which transfers it **YUE → wallet** (verified 2026-11-23 on a live YUE: 317 mint/transfer pairs). Count reactions with Transfer(from = YUE, to = wallet) on the YUE. This is how players are discovered. |
| *(WORLD)* | — | | **WORLD will emit no claim events**, so claims must be indexed from `Code` calldata. |

### Errors (decode reverts with these) [calc]
`Panic(uint256)` `0x4e487b71` (0x12 = division by zero → **missing one of the four holdings**; 0x01 =
assert → e.g. a WITHOUT holder on Join/Enter) · `NotStarted(address)` `0x12efd467` (no YUE) ·
`ZeroHoldings(address)` `0x98aaa293` (the wallet holds 0 of its own YUE; `CHOA.Play` fixes it) ·
`OutOfRange(int256,int256,uint256)` `0x0efe67cb` · `UserNotEntered(address)` `0x647f6a38` ·
`SoulNotEntered(uint64)` `0xbba4853d` · `NotAdmitted(uint64)` `0xd466620a` · `Forbidden(address)`
`0xa59d7f4d` · `CoverChargeUnauthorized(address,uint256)` `0x694ecc8a` · `PayCover(address,uint256)`
`0xac73eb51` · `OwnableUnauthorizedAccount(address,address,address)` `0x0be6bab5` ·
`DysnomiaInsufficientBalance(address,address,address,address,address,uint256,uint256)` `0x3df42ef4` ·
`DysnomiaInsufficientAllowance(…same shape…)` `0x02e0f464`.

---

## 4. Formulas (what a Su, a Beat and a Code actually do)

Notation: `Bal_X(h)` is holder h's balance of token X in wei. `LAU` = CHO.GetUserTokenAddress(wallet),
`YUE` = CHAN.Yan(wallet). `E_Q` = QING.Entropy() (fixed). `E_p` = the player's entropy in CHO,
which is **rewritten on every CHO lookup**, so it moves within a single transaction.
**Yuan(X) = Bal_X(wallet) + 10·Bal_X(LAU) + 40·Bal_X(YUE)** [live].

- **Bar gain per Su or CHOA.Chat at Q** [live]:
  - `Omega_Q = ⌊Bal_Fornax(Q) / E_Q⌋` is added to **Hypobar[Q]**. It is the **same for every player**:
    anyone who sends Fornax *to the QING* raises it for everyone. That donation is owner-withdrawable;
    see GWAT below.
  - `Omicron_p = ⌊Bal_Fornax(LAU) / E_p⌋` is added to **Epibar[Q]**. It is personal and varies with
    the player's entropy.
- **Charge(Q)** = `modExp(QI(Q), MAI(Q), Bal_Fomalhaute(LAU))`, where `QI(Q) = ⌊Bal_Eris(Q)/E_Q⌋` and
  `MAI(Q) = ⌊Bal_Q(LAU)/E_p⌋` (Q's own token held on your LAU).
  - No Fomalhaute on the LAU → Charge 0.
  - None of Q's token on the LAU → Charge 1.
  - Q's token on the LAU but no Eris at Q → Charge 0.
  - Otherwise Charge is a pseudo-random value **below Bal_Fomalhaute(LAU)**.
- **META.Beat(W_T)** → (Dione, Charge, Deimos, Yeo):
  - **Dione** = Tethys held by T ÷ E_T. This is the VITUS paid per future capture, the same for everyone; ≈14 at Phobos.
  - **Deimos** = creator credit.
  - **Yeo** = range. `Yeo < Yuan(T)/Chao`, so **range comes from holding T's own token, best on the
    YUE (×40)**. Holding the Phobos token *on the LAU* shrinks range everywhere. Yeo = 0 means you can
    code the centre cell only. Observed: 0, 74, 423, 4.6e14, 4.7e17, 4.1e22. More Fornax does **not**
    mean more range.
- **The four holdings** [live]. Missing any one makes Beat, and therefore a future `WORLD.Code`, panic
  with `0x12`:
  1. **Fomalhaute on the LAU**: otherwise Chao = 0. On the wallet or YUE doesn't count.
  2. **Fornax on the LAU**, more than dust: otherwise Iota = 0.
  3. **Some Tethys**, anywhere.
  4. **Some qZů (Phobos QING token)**, anywhere.

  Safe thresholds used by the site: ≥ 0.001 of each, plus 1 wei. Fornax below 0.000375 fails in many
  blocks; Yuan(qZů) below 1001 wei never passes; a perfectly *round* qZů amount can fail.
- **Before the holdings, two gates**: `NotStarted` (no YUE) and `ZeroHoldings` (you hold 0 of your own YUE).
- **WORLD.Code(lat, lon, Cause)** *(latent)* [kb + review], step by step:
  1. Cause must be a real QING.
  2. Su(Cause) runs (+1 YUE, your bars grow).
  3. Beat runs (bars at Phobos grow).
  4. Range check: `|lat−qlat| ≤ Yeo` **and** `|lon−qlon| ≤ Yeo` (a square), otherwise `OutOfRange`.
  5. If Su's Charge == 0, the call **returns silently**: gas spent, nothing coded.
  6. **King of the hill:** if `Charge ≥ _world[lat][lon][Cause]`, the cell's value grows by **your
     total Hypobar at Cause**, **Dione** VITUS is minted to your YUE, and your creator credit grows by
     Deimos. Cell values only grow, so an empty cell falls to Charge 1 (first coder locks it cheaply).
- **WAR.Faa / GWAT** *(latent)*:
  - Faa needs an existing creator at the position, mints H2O to the YUE and accrues CO2; its output seeds GWAT spawns.
  - A spawned GWAT QING is named `"<user>'s <asset> GWAT"`, symbol 骨 (bone), and is **drain-locked forever**.
  - GWAT flag = `Waat % Offset ≠ 0`, so **every MAP-created QING today reads GWAT = false**: its
    owners can withdraw anything sent to it, including Fornax "pumps".

---

## 5. Rooms, identity and access rules [src/live]

- **Every QING is a venue / chat room** with its own ERC-20 token and asset. Anyone may *visit* (read)
  any territory; there is no gate on looking.
- **Cover charge** is priced in the room's asset token. Join needs `allowance > cover` and gives a
  **1-day** admission keyed to the **LAU**. Only **14 rooms** charge a cover (the AFFECTION room: 414 Ⓐ).
  For every other room `Admitted()` is already true.
- **Bouncers**: holding ≥ 25 CROWS (unless the room set NoCROWS), staff, the creator, ≥ supply/BouncerDivisor
  of the asset (default 32), or owning a Dysnomia asset. Bouncers can **only change settings** (cover,
  guest list, staff, divisor). **Join does not check bouncers.**
- **WITHOUT** is soulbound; any balance is a ban. It blocks `QING.Chat`, `CHO.Enter`, Join, the first
  `SEI.Start` and `Play` (Panic 0x01). It does **not** block `MAP.New` or `CHEON.Su`.
- **Names are not unique.** Authenticate by the sending LAU, never by display name. OG/imposter rules
  (`lib/name-registry.js`):
  - the sole holder of a name is its OG;
  - otherwise the first-created LAU is OG, and later LAUs from the same creator (same Aura) count as OG too;
  - names held by LAUs from ≥ 4 creators are generic (no badge);
  - compare names after NFKC normalization plus lookalike folding.
- **Identity** is the triple (Pole, Soul, Aura), read via `Saat(0/1/2)`. Pole is the same for every
  LAU, so **never derive visuals from Saat(0)** (the game's avatar height did).
- **The connected wallet is the identity root**: wallet → LAU → YUE. The game's second "lau_wallet",
  derived via `CHO.GetAddressBySoul(Saat1)`, must go.

---

## 6. Coordinates (never use floats for raw values)

- `Waat = CHO.Luo() × Offset`, ≈ 2.4–5.5e74.
- `Meridians(88) ≈ 3.94e74`; `Meridians(89) = 2·M88 + 1 ≈ 7.88e74`. `Compliment` panics above M89.
- **`HECKE.Compliment(W)` → (int256 lon, int256 lat)** [kb steps, live outputs]:
  ```
  assert W <= M[89]; m = first i with M[i] >= W; south = true
  if m == 89: south = false; W = M[89]-W; m = GetMeridian(W)
  lat = (W == M[88]) ? 0 : M[88]-W
  start = m>0 ? M[m-1] : 0; w = W-start; end = M[m]-start
  lon = (w < end/2) ? w : -(w - end/2)
  lat = lat/333; if south: lat = -lat
  ```
  |lat| ≤ ~1.18e72; |lon| up to ~3e72. These are ~240-bit integers: keep them as hex strings or
  big-int byte arrays. Encode int256 arguments as two's complement; decode a word as signed when ≥ 2^255.
- **Display projection** used by the whole site (`scripts/build-qing-registry.js:64-78`,
  `lib/chain-live.js:61`). Read both words **unsigned**, then:
  `lon° = (w0 mod 360,000,000)/1e6 − 180`, `lat° = (w1 mod 180,000,000)/1e6 − 90`.
  Compute the mod digit by digit over the hex string: `r = (r·16 + d) % m`, which fits in int64.
  All 940 registry entries use this.
- **Map adjacency is meaningless on-chain.** The projection is a modular hash. "Neighbouring
  territories" on the degree map share nothing. A WORLD range of ±Yeo **raw units** is microscopic at
  degree scale, so draw WORLD as a **local lattice around each territory's centre**, scaled to
  max(Yeo, largest claimed offset), as `world.html:421-437` does.
- **Borders use the raw plane, not the degree map** (2026-11-24). The raw words are a geometric
  function of the Waat (Compliment above has no hash), they key MAP's cells, and WORLD measures range
  in them. 942 territories fill ≈ ±1.18e72 (lat) × ±3.6e72 (lon); the median nearest-neighbour gap is
  ≈ 6.6e70 raw units, so ±1 cells are always empty and "adjacent cell" means nothing. The game's
  neighbour on each side (`scripts/world/border/neighbours.gd`) is the **nearest QING in that side's
  quarter** (N: Δlat > 0, |Δlat| ≥ |Δlon|; E: Δlon > 0, |Δlon| > |Δlat|; …) by WORLD's square
  distance, BigInt only. A quarter with no QING is the edge of the map. **[live]** RatKing's and
  Illinois's four neighbours each read back from `GetMapQing(lat_word, lon_word)` at block 28,135,981.
- **Argument order:**
  - `GetMapQing(lat, lon)` takes (word1, word0). **[live]** confirmed 2026-11-24 (above).
  - The site passes `Code(word0, word1, Q)` for the centre cell, flagged "confirm on first real Code".
    When WORLD deploys, simulate both orders once and keep the one that passes the range check.
- The game currently has **three disagreeing coordinate transforms**: HUD (low 64 bits, sign lost),
  world map, and neighbour scan. Replace all three with the one above.

---

## 7. WORLD-readiness model (port from `owner/power/world-ready.js` + `world-ready-ui.js`; public: `world.html`)

**Read sequence.** All reads are pinned to one block hash (EIP-1898 `blockHash` param); the RPC's
nodes can run a block or two apart.
1. CHO.GetUserTokenAddress(wallet), CHAN.Yan(wallet), eth_getCode.
2. Holdings: Fomalhaute, Fornax, Tethys and qZů `balanceOf` on wallet, LAU and YUE; CHOA.Yuan(qZů)
   and Yuan(Tethys) with from = wallet; LAU.Username; PLS balance; gas price.
3. **Code-order probe:** `Multicall3.aggregate3([CHEON.Su(Phobos), META.Beat(PHOBOS_WAAT)])` with
   from = wallet. This puts the player in `tx.origin` and a contract in `msg.sender`, as under WORLD.
4. A standalone Beat (to detect "fragile"), then `RING.Eta` to diagnose a failure: Chao = 0 means no
   Fomalhaute on the LAU; Iota = 0 means a missing, too-small or round Fornax/Tethys/qZů.
5. *(Optional)* Stability replay: re-run the probe at 20 earlier blocks with today's balances
   overridden. Balances sit at mapping slot 1: `key = keccak(abi.encode(holder, 1))`.
6. Range scan per territory: probe Beat for the 40 largest Yuan holdings of territory tokens.

**States, in order:**

| State | Condition | Show |
|---|---|---|
| `no-account` | no LAU in CHO | "Enter the Void" onboarding |
| `not-started` | LAU but no YUE (`NotStarted`) | call SEI.Start |
| `blocked` | `ZeroHoldings` 0x98aaa293 | call CHOA.Play (mints 1 YUE) |
| `not-ready` | Panic 0x12 | per-holding verdicts: ok / thin / low / **wrong place** (Fomalhaute or Fornax not on the LAU) / **round** / missing; qZů on the LAU above 3e13 wei → "shrinks range" |
| `fragile` | passes in Code order but standalone Beat fails, or some replayed blocks fail | "ready, fragile" |
| `ready` | probe passes | Dione (VITUS per Code), Yeo (0 = "centre cell only"), Su Charge (0 = "Code would do nothing"), Deimos |

Fix moves, each simulated first: ERC-20 transfers onto the LAU, `LAU.Withdraw` to pull qZů off it,
and 1-wei nudges to break a round number. Gas for Su + Beat ≈ 2.8M.

---

## 8. Data you can use

| Source | What | Notes |
|---|---|---|
| **Chain, `NewQing` logs** | every territory: address, Integrative (**= the asset token**, equals `QING.Asset()`; verified on the two newest), Waat, block | one call from block 0. Then per QING (Multicall3): Entropy, Asset, name, symbol, CoverCharge, BouncerDivisor, GWAT, Compliment |
| `https://systm0.vercel.app/data/qing-registry.json` | 940 territories (2026-11-17), fields: address, lau (**actually the asset token**), waat (decimal string), block, txHash, name, symbol, entropy, gwat, coverCharge, bouncerDivisor, totalSupply, creator, lat, lon, coordSource | good **seed snapshot**; catch up from its last block with NewQing logs |
| `…/data/players.json` | 57 `{yue, wallet, last}` (block 28,240,217) | seed list of real players |
| `…/data/room-snapshot.json` | per-room counts, people, top speakers, latest 300 lines | seed for rooms |
| `…/data/lau-names.json`, `name-claims.json` | named identities; OG claims | |
| `GET /api/qing-chat?qing=&limit≤200&after=&before=` | room messages (`ts` in unix **seconds**) | live chain behind a 10 s CDN cache |
| `GET /api/void-messages?limit≤500&before=&after=` (blocks) | Void messages | |
| `GET /api/d-entity?address=` | qing → bar totals + top 50 holders; wallet → LAU, YUE, Saat, bars per territory | 60 s |
| `GET /api/d-leaders?type=hypobar\|epibar&limit≤100` | global ladder | computed from every YUE × every QING, 5-min memo |
| `GET /api/d-stats[?qings]` | totals / per-territory bar totals | |
| `GET /api/world-watch` | `{status, deployed{WORLD,…}, deployer{nonce, nextCreateAddress}}` | **the launch signal** |
| `GET /api/world-claims[?qing=\|?wallet=]` | `world-not-deployed` until launch, then cells + leaderboard | |
| ⛔ `/api/player`, `/api/achievements`, `/api/leaderboard`, `/api/activity`, `/api/online-players`, `/api/presence`, `/api/flags`, `/api/alliance`, `/api/daily`, `/api/challenges` | Redis-backed, and **prod has no Redis** | they return empty data or drop writes. Five of them never matched the game's payloads anyway. **Do not use.** |
| ⛔ `/api/qing/{addr}` | memberCount is just token supply; powerScore is invented | not game truth |

Rules for the site API:
- CORS allows only the site's own origins, so a native build is fine and a web export is blocked.
- Treat the API as an **optional accelerator**: the game must work chain-direct, and the base URL must be configurable.

---

## 9. RPC rules (learned the hard way)

- **Node:** `https://rpc.pulsechain.com` (chain 369). It supports archive state, `eth_simulateV1` and
  `trace_*`. Third-party nodes were dropped.
- **Never send JSON-RPC batches**: the node runs them one call at a time (40 calls ≈ 43 s, versus
  ≈ 1.3 s as 8 parallel single requests). Use **Multicall3 `aggregate3`** (≈300 calls per chunk, ≤ 6
  chunks in flight) or ≤ 8 parallel single calls.
- **`eth_getLogs`:** 500k-block windows, ≤ 6 in flight, halve on range/size errors down to a 2k
  floor, and remember the smallest refused size.
- **Retries:** 4 tries, backoff `300·2^i` ms, 25 s timeout. A non-JSON (HTML) response is a failure.
- **Never cache an outage.** Do cache immutable data: bytecode, a QING's Waat/Entropy, past logs.
- **Pin multi-read snapshots to one block hash.**
- **Catch-up pattern that worked:**
  - ship a snapshot, then read only the newer tail live;
  - merge live data over the snapshot so the result is never worse than the snapshot;
  - make backfills idempotent by keying on (tx hash, log index).
- **Before signing:**
  - ensure chain 369: switch, or add the chain on error 4902;
  - handle 4001 (user rejected);
  - never report 369 when the switch failed (the game's wallet page does).
- **The wallet window** (2026-11-24, `tools/e2e_wallet.sh`): raise it *before* the page calls the wallet
  (the page waits ≤ 4 s for focus), never while the wallet's popup is open (a raise covers the popup).
  One linked window at a time; an old window (earlier token) reloads itself. A dropped link keeps the
  address; the page queues answers until it relinks. `chain_changed` must reach `Wallet.chain_id`, and a
  payment asks the wallet to switch. Brave Wallet can own `window.ethereum` while the player's wallet is an
  EIP-6963 extension. Send `eth_sendTransaction` as `{from, to, data, chainId:"0x171"[, value]}` with
  canonical hex quantities; let the wallet estimate gas. (Testing note: a Playwright `route.fulfill` page
  counts as public, so Chrome's Local Network Access blocks its socket to 127.0.0.1; real pages are fine.)

---

## 10. The truth contract (rules every game screen follows)

Distilled from the site's audit rounds. Each was a real bug there, so each is a rule here.

1. **Never fabricate on failure.** No demo, seed or "preview" values for anything chain-shaped:
   addresses, names, entropy, coordinates, balances, prices, counts, events. A "Preview" label is not
   disclosure. (The game's F9 debug presets must never ship in a release build.)
2. **Loading ≠ empty ≠ unavailable ≠ zero.** A failed read shows "—", never 0. A contract that didn't
   answer is named and left out of totals.
3. **Fallback values never overwrite real ones** (e.g. `.catch(()=>0)` printed "Cover Charge 0" over
   real values). Track whether the chain actually answered.
4. **A capped read is a floor**: show "N+" and say so. Totals come from the same filter as the rows.
5. **Rankings only from complete passes**; while a pass is running, show progress.
6. **Every number says where it came from**: source call, block, and freshness ("QING.Entropy() · block 28,124,253").
7. **Don't assert what you never read.** Check a contract with `eth_getCode`. Unknown ≠ not deployed.
   Never ship guessed addresses.
8. **Controls report only outcomes they actually achieved.** Simulate before signing. After sending,
   **verify the receipt from the chain yourself**; don't trust a message from the wallet page.
   A control that can't work is disabled with its requirement stated.
9. **Key everything by lower-cased address**, never by name or symbol.
10. **Reads need no wallet.** Anyone can look at anything.
11. **Every image is a real number** (§11): the same value always draws the same picture, and the game
    can say which number it drew and how.
12. **Unbuilt is shown as absent.** WORLD/WAR are shown honestly as "not deployed (deployer nonce 712,
    checked block N)", never faked.

---

## 11. Visual direction: **Deep Field** (owner sign-off 2026-11-19; now site-wide)

- **Brief:** "epic, hypnotic, mathematical, mysterious, and true to the code, while staying plain for newcomers."
- **Rule:** every image is a real number. "A world that computes itself. The numbers are the chain's;
  the drawing is ours."
- **Rejected** (don't drift back):
  - cosmic/nebula (approved in July, dropped in November);
  - amber observatory;
  - "too calm" field-guide/instrument/atlas looks;
  - D neon-psychedelic: "right path, too cheesy";
  - literal gold-leaf/scripture: "epic" meant *scale*;
  - invented decoration: "None of it corresponded to anything."
- **Palette** (`lib/styles/deep-field.css:17-21`):

  | Role | Value |
  |---|---|
  | black | `#030407` |
  | ink | `#e9edf4` |
  | muted | `#8e97a9` |
  | dim | `#5d6578` |
  | hairlines | `rgba(190,210,255,.13 / .22)` |
  | glass panel | `rgba(6,8,14,.74–.78)` |
  | single ice accent | `#a8e6ff` |
  | per-subject hue | default `#7fd3ff` |

- **Type:** Archivo (wide, 800, uppercase) for display, Inter for body, **JetBrains Mono for every chain value**.
- **Motifs:**
  - luminous Julia-set filaments on black, and an endless self-similar dive;
  - the Motzkin prime set monumental;
  - Rod and Cone drawn as **c and its mirror c̄**;
  - the real Solidity line as an epigraph, then plain words;
  - dark glass panels;
  - a HUD that names the number on screen;
  - "How is this drawn?"
- **Rarity tiers** (from entropy, `lib/deep-field.js`), roughly 2 / 6 / 17 / 30 / 45 %:
  - **Mythic** ≥ 416,911,265,256,012
  - **Legendary** ≥ 394,373,502,855,546
  - **Epic** ≥ 321,073,793,475,702
  - **Rare** ≥ 206,402,677,688,564
  - **Common**, else

  Colours conflict across files. Pick `lib/rarity.js`: Common `#9aa6c8`, Rare `#8fd0ff`, Epic
  `#b07bff`, Legendary `#ff8fd0`, Mythic `#ffd59a`. Deep Field also renders Legendary as *gilded* and
  Mythic as *prism*.
- **Territory → fractal** (`lib/deep-field.js:86-132`). This is a summary: **port from the source and
  verify against golden vectors**.
  - `n` = entropy (or the Aura for an identity), `a` = address, `P` = 953,467,954,114,363.
  - `mix(b,s)` = FNV-1a-32 over hex(b), seeded `2166136261^s`, prime 16777619, then murmur fmix.
    `unit = mix/2^32`.
  - `u = ((n·369) mod P)/P`, `pick = mix(a,1) % 10`, `depth = unit(n^a, 2)`.
  - c by pick:
    - pick < 6, **spiral near a p/q bulb**: `q = 2 + mix(n,5)%8`, p coprime to q, `θ = 2π(p/q + (u−.5)·.8/q²)`,
      `c = (1 − (.008+.11·depth²)/q)·(½cosθ − ¼cos2θ, ½sinθ − ¼sin2θ)`;
    - pick 6–7: c inside the period-2 bulb;
    - pick 8–9: c inside a period-3 bulb.
  - rotation = 2π·unit(a,3); hue = unit(n^(a>>7),4); style = [glow, duo, bands, ember][mix(a,12)%4].
  - Rarity raises the power D (z² → z³…z⁶ "star" sets for Epic/Legendary/Mythic).
  - colour = `.55 + .45·cos(2π(hue + {0,.33,.67}))`.
  - Uniqueness was tested over all territory pairs, but at 374 territories. **Re-run it at 942.**
- **Rendering** (`deep-field.js:184-231`):
  - iterate `z ← z^D + c`, `dz ← D·z^{D−1}·dz`, orbit trap `min|z|²`; bail out at `|z|² > 1e4`, ≤ 160 iterations.
  - inside the set: dark, tinted by the trap;
  - outside: distance estimate `de = .5|z|ln|z|/|dz|` gives a bright filament core `e^{−de/1.6px}` and a
    halo `e^{−de/22px}`, plus style bands from the smooth iteration `ν`.
  - The GLSL ports almost one-to-one to Godot shaders.
- **Relief** (RETIRED 2026-12-03: the ground is now her specimen in relief, §38d; kept here as history). (The ground, `JuliaHeightfield` v2, 2026-11-24.) Every landform is a function of the
  territory's Deep Field numbers (`relief_params`), never of the viewer:
  - inside the set: the plateau (22 m) rises into **terraced mesas** with distance from the coast
    (`1 − e^{−coast/mesa_w}`), plus a **dome over the orbit trap** s; a **summit crater** where s → 0
    (the orbit passes through the critical point). Mix by family: spiral = mesas, period bulbs =
    domes + deep craters, star (D > 2) = sharp peaks. Relief 10–22 m (+5 Legendary/Mythic), terrace
    step 2–3.5 m from (arms + turn) mod 4;
  - outside: the flank falls with the distance estimate in terraces, a crest on the boundary, and
    **canyons along the external rays** at angles j/rays turns. The angle is Böttcher's, branch-tracked
    (`Θ ← D·Θ + arg(1 + c/z^D)`, angle = Θ/D^n); the arg of the last iterate alone draws D^n combs;
  - the Core keeps a flat plain to 120 m (relief full from 190 m), so landmarks, towers and the fair
    have flat land; the outer 40 m of every border eases to 0 m, so neighbours meet level at the wall.
  - Heights 0–55 m, slope p95 30–35° (at 1 m), > 40° on 0.3–1.7 % of the ground. Previews: `preview_terrain.gd`
    writes `relief.png` (height-tinted hillshade, contour every 2 m).
- **Size** (2026-11-24, heightfield v4): the territory is **724 m square** (`JuliaHeightfield.SIZE_M`; was
  512 m: √2 × the edge, twice the area, per the owner). The Julia frame scales with the edge (the same set,
  drawn larger: `world_to_z` divides by the half-edge); every landform width (coast, falloff, crest, terrace,
  canyon, edge blend) stays in metres, so the larger set carries more highland at the same human scale. The
  chain → shape mapping (`DeepField` params, `relief_params`) did not change. Ground 725² (1 m, the
  collider's own spacing), mesh 363² (2 m); neighbours 181² (4 m). The escape pass runs on a few Threads,
  each with its own copy of the params (shared Dictionaries made the threads run in lockstep); ~8 s for a
  first visit on a loaded 4-core box, then the disk cache.
- **Layout** (`TerritoryLayout`): spots tuned on the 512 m map scale by `SCALE` = √2. The Core's cluster
  keeps its size; the fair prefers ≈158 m south and stays ≥ 110 m out, the skyline landmark ≈212 m north
  and ≥ 119 m out, footprints inside `BORDER_KEEP_M` (338 m). **Roads** (`TerritoryRoads`): a ring road
  round the Core (r 60 m), an avenue from the Room's door, and a road to each place's rim and to the middle
  of every border with a QING beyond it, routed by AStarGrid2D over the heights (cost grows with slope;
  later roads reuse earlier ones). The terrain shader draws them from a 512² distance texture (no draw
  calls); lamps are one MultiMesh pair (markers when Wild/Outpost, lit from Settlement). A new building
  adds itself to `territory_v2._road_places()`.
- **Identity art:** Aura = `uint160(addr) % P` drawn the same way. YI icon = a Rod/Cone Lissajous from SHA
  registers (`yi.html:193-374`).
- **Player creature gear from chain facts** (`lib/avatar.js`):
  - grey if no bars;
  - a spark at 3+ territories with bars, an orbit ring at 10+;
  - a halo when you lead a territory, a crown for ladder #1.
- **Sound** (`lib/cinema.js:403-503`):
  - root note from {98, 110, 116.54, 130.81, 146.83} Hz by `hash(number) % 5`;
  - pad on intervals 0/7/12/15, ±7 cents, through a 620 Hz low-pass and a 0.41 s delay;
  - bell chimes (sine f + 2.76f) in minor pentatonic.

---

## 12. Lore → world (curated; sources in `SOUL.md`, `SOUL-ATROPA.md`, `lore.html`, `lib/glossary-data.js`)

**In the project's own words:**
- "exploration is not about combat, it is about *presence*";
- "The game is a *viewport*… Let the math generate the terrain. Let the entropy shape the atmosphere.
  Let the transactions change the landscape";
- "Enter the Void. Get a Soul. Find a territory.";
- "Nothing is wiped clean… Entropy only increases. Your history is your substance";
- show WORLD and WAR as "*honestly absent*".

| Lore | What it is | In the world |
|---|---|---|
| **Eris & Dysnomia** | Eris's moon at the edge of the solar system; "lawlessness" | You stand on the moon; Eris fills the sky; the sun is just another star |
| **The Void** | where identity begins; the global, immutable chat board | The hub: a black chamber where you're born (onboarding) and where the Void's messages scroll on a monolith |
| **Rod & Cone** | paired SHAs that must mirror, or the transaction reverts | Twin pylons at every territory's core, drawn as **c** and **c̄** |
| **Motzkin prime** 953,467,954,114,363 | counts non-crossing chord diagrams; the modulus of identity | A monumental numeral in the Void; chord-circle geometry |
| **Fomalhaute, Fornax, Tethys, Phobos** | named bodies; exactly the **four holdings** | Four bodies in your sky that **light up when you truly hold them** (Fomalhaute and Fornax only when they're on your LAU) |
| **The cascade** QI→MAI→XIA→XIE→ZI→PANG→RING→META | "breath, pulse, gorge, discharge, seed, flank…"; the body map Sky/Tang/Soeng/Dan | The pulse path each Su travels through the core |
| **META.Beat** | "it either beats or it doesn't" | The heart; a heartbeat shockwave on success, a flatline when not ready |
| **GWAT 骨** | bone: drain-locked child territories | Bone pillars around a GWAT core (latent) |
| **CROWS / WITHOUT** | bouncer token / ban token | A crow companion only if you truly hold ≥ 25 CROWS; WITHOUT holders shown as shunned at doors |
| **DysnomiaTime** | 34 h day, 100 min hour, 34 s minute | The day/night clock, derived from **block time** so every player shares it |
| **Clockwork LAU bears** | Court of Nine Emotions; Hogan Bank teddy-bear citizens; `atropa/assets/teddy_bear.obj` | The avatar stays a bear: a clockwork LAU bear (not a film character) |

**Later and optional:**
- Nym: no address known, so it can't be wired yet.
- Folklore `.fkc` cartridges as arcade screens.
- The DEFCON alarm (emerald → ruby).
- The Federal Worker newcomer quest.
- The Vaesen biorhythm (23/28/33-day cycles).

**Caveats:**
- "The Dysnomia Machine" (the Greek video, 2026-11-21) is about the **off-chain TSFi2 Dysnomia VM**,
  not the on-chain game. Treat it as flavour at most.
- The "m‖x = m·x+b" triad identity in the glossary is **arithmetically false**; don't present it.
- The lore's "Limits of the Territory" asks an AI guide to drop possessive/"claim" language. In-game copy
  uses the contract's own verb: **Code** a cell.

---

## 13. Do not repeat (wrong claims that circulated)

1. **"AFFECTION ops terraform the territory."** They mint into AFFECTION's reserve only. "Terraform XP"
   was a site feature.
2. **"Players call YUE.React."** It is owner-only; players use Su or CHOA.Chat.
3. **Other wrong transaction claims:**
   - "Su pays CHEON": it is capped and pays 0.
   - "CHOA.Chat pays a token reward": the only reward is +1 YUE from Su or Play.
   - "Su needs Join": it doesn't.
4. **"More Fornax = more range"**, "Put Eris on your YUE": both false. Range comes from holding the
   territory's token.
5. **The game's `ZUO_ADDRESS` 0x583d…** is the Zürich *asset*. The Phobos holding is **qZů 0xb0Ba…**.
6. **`0x7ae7…` + topic `0x6b81…` is Void chat**, not room chat. Room chat is topic `0xb916…` from each QING.
7. **Wrong game selectors:** Cho `0x9d45c73f` → `0x6872fc3c`; GetQing `0xb6e9bf85` → `0x20bc1aa2`;
   GetMapQing `0x7326117b` → `0xb93ae85f`; CoverCharge `0xe64a6c99` → `0xfbe5a232`.
8. **`META.Beat` and the cascade take a Waat, not an address.**
9. **`LAU.Void(true,true)` is not a reset** (the Soul survived in simulation). `QING.owner()` returns the
   QING itself. `LAU.CurrentArea()` is always 0.
10. **"WITHOUT blocks MAP.New"** and **"Join checks the bouncer"**: both wrong.
11. **Compliment returns (lon, lat)**: don't pass it straight into GetMapQing. Don't use floats for raw
    coordinates. Don't treat the degree map as adjacency.
12. **LAUFactory `0x8013…`** has no code. **Never publish WORLD/WAR/GWAT addresses** before they exist.
13. **`0x98aaa293` is `ZeroHoldings`**, not an "unknown block".
14. **The registry's `lau` field is the asset token**, not a LAU.
15. **`AFFECTION.View()` returns 48 words**: the game's 50-word FAUNG parser always fails.
16. **"374 territories"** is stale: there are 942 and counting. Read the count from the chain.

## 14. Games in the rooms: the arcade, pool, Twenty-One, the fair (2026-11-23)

- **AFFECTION** reads `symbol() = "Ⓐ"`, `name() = "AFFECTION™"`, `decimals() = 18` [live]. A plain
  `transfer(QING, 1e18)` to a QING simulates fine [live, eth_call from the AFFECTION reserve].
- **Arcade fee:** 1 Ⓐ a play, `AFFECTION.transfer(QING, 1e18)` to the QING of the territory the
  cabinet stands in (the owner's choice: the territory's own balance). A credit counts only after
  `ArcadePay.verify_receipt` finds AFFECTION's `Transfer(wallet → QING, ≥ fee)` in the receipt read from
  the chain; the QING's balance is re-read at that block. Credits are a local ledger keyed by tx hash.
  Maria's `.fkc` game carts read no input, so they run free as attract screens and take no credits.
- **Pool and Twenty-One are room lines** (`CHOA.Chat(QING, text)`), replayed by every client:
  `🎱|🃏 challenge anyone|0x<wallet> [stake N Ⓐ]`, then `🎱|🃏 #<id> accept|decline|concede|forfeit|hit|stand`
  and `🎱 #<id> shot <dx> <dy> <power>`. The id is the challenge tx hash's first 8 hex digits.
  - **Who said it is `tx.from`** (eth_getTransactionByHash), never the display name.
  - **Pool is integer physics** (`PoolSim`: µm, 1/480 s ticks, `isqrt`), so every platform replays it identically.
  - **Cards:** each one is `SHA-256("<block hash>:<draw n>") mod cards left`; the block is the one holding the
    accept line (the deal) or the hit line.
  - **Idle games:** after `TableBook.TIMEOUT_BLOCKS` (8,640) without a move, the waiting player may claim the game.
- **Wagers are honour-bound** (no escrow contract exists). The loser owes the stake; `TableBook.settle`
  reads AFFECTION `Transfer(loser → winner)` logs after the game's last block and allocates them
  oldest debt first. ✓ paid / ⚠ unpaid is what everyone sees.
- **Sunny's Pub** replaces the arcade in TehSunFlowrScioety QING `0x2b78b345880807ac9be28c1309ab55d6fa8796de`.
- **Diving into a cabinet** (`scripts/arcade/dive/`, 2026-11-24). Using a cabinet runs `ArcadeDive`: the
  camera pushes into the screen (CRT bulge, scanlines), a light tunnel and a flash, and you land in the
  game's world; Esc reverses it and the arcade shows your score.
  - **The 2D game stays the source of truth.** An `ArcadeWorld` (Void Lanes, Entropy Drift, Bar Raiser,
    Motzkin Sieve, Qing Orbit, YUE Courier)
    only reads its cabinet's `ArcadeGame` state every frame and stages it in 3D (own World3D in a
    SubViewport). Scores, lives, game_over and the unit tests are the 2D game's. A world may remap the
    keys to its camera (`ArcadeGame.input_remap`; scripted test input is never remapped).
  - **Entropy Drift's road is chain data:** `DriftTrack` = SHA-256(`QING.Entropy()` decimal `:` block
    hash). A paid run uses the block holding the credit's transfer (and seeds the field from the same
    bytes); the demo uses the latest block. No hash read → a flat road labelled "—", never a made-up one.
  - Cartridges, and V ("classic") in any game, show the cabinet's own 320×240 screen full-size in a CRT bezel.
  - The flow inside is unchanged: ArcadePay (simulate, sign, verify the receipt, re-read the QING), then
    a credit starts the run. **Scores are local** (`ArcadeScores`, `user://arcade_scores.cfg`, top 10
    per QING and cabinet): a game's score is self-reported, so a room line would prove nothing. Every
    entry carries its credit's tx hash and block, and the board says "on this computer (not on chain)".
- **Sitting at the tables** (`scripts/games/seat/`, 2026-11-24). Using the pool or card table sits you down
  in first person (`TableSeat`: a camera glide in, Esc glides out, the arcade dive's overlay style); `L`
  (`table_lobby`) opens the old TablePanel over the seat for challenge / accept / concede / pay.
  - **Pool** (`PoolSeat`): the eye behind the cue ball, the mouse turns the aim, holding `table_shoot`
    charges a ping-pong meter. `PoolAim` maps the aim angle to `dx, dy` = unit × 10000 and the charge to
    power 50–1000 in steps of 10: exactly the shot line's integers. The ghost line is `PoolSim.shoot` on
    a copy with the preview-only arguments `max_ticks` / `stop_after_contact` (defaults unchanged: a real
    shot always runs to rest), computed on a WorkerThreadPool task (10–50 ms of GDScript).
  - Your live game and your shot → the line is posted (TableBook.post) and the cue only strikes when the
    chain's line is read back and replayed; anyone's shot replays from behind the cue ball they struck.
    No live game of yours → **PRACTICE**, a local PoolSim, labelled "nothing is posted".
  - **Twenty-One** (`CardSeat`): two stools on the near arc, the shoe and a "DEALT BY THE CHAIN · block N"
    sign across (`m["deal_block"]`, the accept line's block), HIT / STAND plates on the felt (click or
    `table_hit` / `table_stand`), chips = whole Ⓐ of the stake (1–12). Practice is you vs the house
    (draws below 17), dealt by Duel21 from the **latest block's hash** read from the chain; no hash → no
    cards, "—".
- **Cabinet titles:** a backlit marquee topper (1.16 × 0.66 m, wider than the body) whose text
  `ArcadeCabinet.marquee_fit` sets on one or two lines (never wrapping off the panel), the name on the
  screen's bottom bezel, and a floating title + the price over the cabinet whose Use prompt is showing.
- **One prompt, never a dead one** (2026-11-25). The owner: "it says press E but then another prompt pops up
  closer". Cause: the floating title said "press E" from 3.4 m (`TITLE_NEAR`) while Use worked only within
  1.1 m of the play spot. Now `GamesPlace.pick_spot` (nearest spot whose reach covers you) is the one choice
  the HUD prompt, the floating title and Use all read; a cabinet's reach is `ArcadeCabinet.REACH` (3.4 m) and
  Use from further than 0.3 m walks the player up (`player.auto_walk_to`, ≤ 2.6 s, Esc stops) and then dives.
  The title names no key. The pub's bar-menu key works from anywhere inside (walk-up). `tools/probe_prompts.gd`
  sweeps the arcade and the pub on a 0.5 m grid and presses Use at every spot's far edge.
- **Three more original games** (2026-11-25; 2D rules + 3D world each, any arcade credit or strip play starts
  them, seeded like the others: the credit's tx or SHA-256("<tx>#<i>")):
  - **Motzkin Sieve**: numbers rain down; a bolt shatters a composite into its prime-factor shards (catch
    them: value × combo); shooting a prime or letting a composite reach the floor costs a life; primes that
    reach the floor bank (×2 caught on the sieve); the Motzkin primes 2, 127, 15511 fall gold (+500).
  - **Qing Orbit**: ride four rings round the QING (left in, right out, up/down throttle); Ⓐ score 10 × a
    multiplier that builds per Ⓐ in a row (×9 max); Void rifts cost a life; fire = Hong dash (untouchable).
  - **YUE Courier**: carry YUE between five QING pads against a clock; a delivery = (100 + seconds left × 20)
    × chain (×8 max); wisps from the central rift hunt you; fire = Hong pulse (stuns, +15 each).
- **Rave** (2026-11-25, `scripts/places/arcade/`): the arcade in every territory is a blacklight party.
  - **Territory only.** `RaveStyle.for_territory` takes the Deep Field emblem's two colours (made fluorescent)
    plus a third, and the address hash picks the tempo (120–128 BPM), key, groove, floor and wall patterns,
    laser count (from the emblem's arms), the DJ's head and the crowd. Never the viewer.
  - **The music is synthesised:** `RaveTrack` (pure) renders the 12 distinct bars of a 16-bar cycle (intro,
    drop, break, build; kick, clap, hats, off-beat bass, arp, pad, riser) at 22,050 Hz from one-shots it
    computes itself, on a worker thread in ~0.5 s; `RaveMusic` (AudioStreamPlayer3D at the booth, bus
    "Music") streams them through an AudioStreamGenerator. Its beat clock = frames pushed − frames queued
    − output latency (wall time with a dummy driver), so lights and dancers follow what you hear.
    Ducked by 13 dB inside a cabinet dive.
  - **Cheap:** one floor mesh (tiles and carpet in `rave_floor.gdshader`), wall paint and the LED wall in
    `rave_uv.gdshader` (incl. the mirror ball's spots), lasers/cones/knobs/glows as MultiMeshes, five
    shadowless omni lights, and nothing but the player casts a sun shadow (the old hall spent ~1,400 shadow
    draws on the cabinets). Crowd: 10 avatars at High, 6 below; the `Dance` clip's speed is set so a loop
    spans a whole number of beats (`RaveHall.dance_clip_speed`), plus a knee dip on each kick.
- **The Affection Fair's mini games** (`scripts/world/funfair/`, 2026-11-24). The seven midway games
  (Test Your Affection, Entropy Toss, Regolith Ring Toss, Crystal Shy, Motzkin Prime Shooter, Waat Wheel,
  Saat Fortune Teller) play in first person at their stall: Use there → ticket → `MidwayPlay` (the
  `TableSeat` glide and overlay) → the stall's `MidwayStage` (`minigame/*_stage.gd`) stages the round in 3D.
  - **The rules are `MidwaySim`: pure, integers only** (mm, ticks at 60 Hz, 1/12000 turn, Bhaskara
    `isin`, xorshift32 seeded by `MidwayGame.seed_from_tx(ticket)`). The only input is a log of presses
    `[tick, ax, ay]`, aims quantised to [-640, 640]. `MidwaySim.replay(game, seed, log)` = the score, or -1
    for a log the game couldn't have taken. The 3D only reads the sim. Changing a rule changes old scores:
    bump `MidwaySim.VERSION` (lines carry `v2:` now; v1 lines show as unverified) and the recorded rounds in
    `tests/test_fair_minigames.gd`.
  - **v2 rules (2026-11-24, "make it fun")**, all in the sim: a streak of good results multiplies (×1, ×2, ×3…,
    capped per game; any other result ends it and scores ×1); every throw is harder than the last (faster
    meters, stronger drift and sliding rings, more sway, rails that speed up per crystal, shorter pop-ups,
    faster wheels); bonus targets (PERFECT swing 150, bullseye 150, the gold peg ×2, gold crystals 250,
    Mersenne primes 3/7/31 250, the 500 jackpot); the last throw(s) (Motzkin: the last 8 s) are a FRENZY ×2;
    `last_near` flags a near miss. Results stay up 32 ticks (was 50). Rounds: striker 5, entropy 5, regolith 6,
    crystal 8, motzkin 20 shots, waat 5, saat 7. **Saat is now Higher or Lower** (axes 1: aim < 0 = lower)
    with a deck from the ticket; it scores and posts like the others, and the fortune is still read.
    `MidwaySim.max_score` is the rules' bound (every throw perfect at full streak and frenzy); prizes are tiers
    of `MidwaySim.par` (the grand prize's score), not of the bound.
  - **Tickets say which stall** they bought: `AFFECTION.transfer(QING, 1 Ⓐ + k wei)`, k = `MidwaySim.code`
    (striker 1, entropy 2, regolith 3, crystal 4, motzkin 5, waat 6, saat 7); the screen still says 1 Ⓐ
    (`ArcadePay.transfer_to_qing(…, fee_wei)`, `verify_receipt` takes ≥ fee). Practice (no wallet) is labelled.
  - **Shared boards are room lines**: `🎪 <game> <score> <ticket tx> v1:<log>`; the log is per press the
    tick delta in base 36 then each aim + 640 as two base-36 digits, joined by "." (the longest possible, Motzkin's 15
    shots, is ~230 characters at v2's 20 shots; the room line limit is 280, checked by the tests). After a paid round `fair_post` (P) posts it with
    `TableBook.post` (one approval: CHOA.Chat, so it also adds Ω Hypobar to the QING). `FairBoard.read` scans
    the QING's room lines from `FairProgress.FROM_BLOCK` (28,136,000: the format can't be older) and keeps a
    line only if (a) the ticket's receipt has AFFECTION `Transfer(line's tx.from → this QING, 1 Ⓐ + this
    game's k)` and (b) the replay gives the claimed score; one ticket counts once (its first valid line).
    Others count as "unverified". Each stall shows its top 10 on a board on its side wall, and the result
    screen shows it next to this computer's board (`ArcadeScores`, `fair:<game>`).
  - **The Upsilon Rocket unlocks** for a wallet at a QING when the chain shows all seven k's:
    `eth_getLogs` on AFFECTION with topics `[Transfer, pad(wallet), pad(QING)]` from `FROM_BLOCK`
    (`FairProgress.refresh`, cached in `user://fair_progress.cfg` with the block read to; only the tail is read
    again, after every paid play). `RocketLights` by the booth lights a lamp per game; no wallet = the free
    preview, as before. Measured 2026-11-24: that two-topic filter over **the whole chain** (block 0 → head)
    answers in < 1 s when the pair has few transfers, but for a busy pair (hundreds of transfers a day) the
    node cuts the body off after ~10 s (HTTP 200, 23 bytes of JSON); scan from `FROM_BLOCK`, never block 0.
  - **Since 2026-12-09 tickets are MINTED, not spent (§115):** a play, ride, rental, jump, round or flight is the
    player's own `AFFECTION.Upsilon(code, false)` (`MintTicket`), gas only, 1 Ⓐ minted into AFFECTION's reserve; the
    code carries the item, the plays and the QING's tag. What follows describes the OLDER transfer tickets, which
    every board still verifies (`MintTicket.of` reads both kinds).
  - **Ticket strips (2026-11-25).** Measured: 1 Ⓐ ≈ 26.5 PLS on PulseX and one approval's gas ≈ 21 PLS, so a
    single play paid nearly half its cost in gas. A strip buys several plays with ONE transfer (gas once).
    - **Prices are one table:** `scripts/games/prices.gd` (`Prices`): a play 1 Ⓐ (stall, cabinet, rental, jump), a
      strip of 10 for 10 Ⓐ, a ride 1 Ⓐ, the Upsilon Rocket flight 5 Ⓐ (its practice flight stays free), Sunny's
      round 1 Ⓐ and drinks 1–2 Ⓐ by drink (paid to the QING before the drink's own call; a paid drink that fails to
      pour pours again free while the menu is open), wagers player-set (`Prices.wager_wei/wager_text`, ≤ 1,000 Ⓐ).
      Every label, button and transfer reads it (`ArcadePay.FEE_WEI` = `Prices.wei(Prices.PLAY)`).
    - **The amount says what it bought** (`TicketCode`): value = A Ⓐ (the price) + c wei, c < 10,000.
      c < 100 is ONE play of item c — every ticket sold before strips decodes unchanged (1 Ⓐ + k = one play of
      fair game k; a plain N Ⓐ = one general play). c = plays × 100 + item (plays 2..99) is a strip; 100..199 is
      not a code. Items: 0 general, 1–7 the fair games, 8 any fair game, 9 the rocket, 10 arcade cabinets, 20 the
      round, 21–27 the drinks. E.g. 10 Ⓐ + 1003 wei = 10 plays of Regolith Ring Toss, 10 Ⓐ + 1008 = 10 plays of any
      fair game, 10 Ⓐ + 1010 = 10 arcade plays, 5 Ⓐ + 9 = a rocket flight. Decoding is price-independent;
      `Prices.covers(decoded)` asks that A ≥ today's price for that item and size (lowering a price is safe; raising
      one would drop older tickets from the boards: then keep the old price as the floor for older blocks).
    - **Buying:** `ArcadePay.buy(qing, label, item, plays)` = the same pipeline (`ensure_funds` → `Wallet.send`:
      simulate → sign → receipt → AFFECTION Transfer log → QING re-read), then the receipt's own Transfer amount must
      decode to exactly that item and size, then ONE ledger entry with `plays` plays (`user://arcade_credits.cfg`,
      `{tx, block, item, plays, spent: [indices]}`; entries from before read as one general play).
    - **Seeds:** play i (0-based) of a strip = `TicketCode.seed_tx(tx, i)` = `"0x" + SHA-256("<tx lower case>#<i>")`,
      fed to `MidwayGame.seed_from_tx` / `ArcadeWorld.seed_from_tx`; a single ticket is still seeded by its own hash.
      Entropy Drift's road mixes the play number into the block hash the same way.
    - **Room lines name the play:** `🎪 <game> <score> <tx>#<i> v2:<log>` (old lines have no `#`). FairBoard accepts a
      strip line only if its ticket is a strip for this game or for any fair game, paid in full, with 0 ≤ i < plays;
      a strip line without `#i`, or a single ticket with one, is refused. **One play counts once across all stalls**
      (`FairBoard.dedupe`: the first valid line naming tx#i; an any-game play can't be posted at two stalls).
    - **Plays left** are counted locally (the ledger) AND derivable: `FairProgress.refresh` also collects the fair
      strips in the wallet → QING Transfer logs (`strips_from_logs`, any computer) and `ArcadePay.sync_strip` adds them
      with every play the room shows posted (`FairProgress.posted_indices`) marked spent. A play played but never
      posted on another computer can't be known; the board still counts each play once.
    - **The rocket's rule:** a game counts as played when the chain shows (a) a ticket for that game — a single ticket
      or a per-game strip — in the Transfer logs, or (b) a verified 🎪 line of that game signed by the wallet. (b) is
      how an any-game strip's plays count (one game per posted play); it is also true of any posted round. Old tickets
      keep counting. `FairProgress.played(log_codes, rows, wallet)`.
    - **UX:** a stall's prompt and its counter plaque say "1 Ⓐ a play · strip of 10: 10 Ⓐ" and, with plays left,
      "strip: N plays left · no new payment" (Use then plays at once, this game's strip before an any-game one). With
      none, Use opens `TicketChoice` (Play 1 · 1 Ⓐ / Strip of 10 · 10 Ⓐ (gas once) · this game / · any fair game);
      after a strip's last play it offers the next one. A cabinet's menu has "Buy 1 play · 1 Ⓐ", "Strip of 10 · 10 Ⓐ
      (gas once)" and "Play · N left". Blocked payments still open AccessSteps.
    - **Checks:** `tests/test_strips.gd` (encoding, seeds, lines, dedupe, rocket rule, ledger), `tools/probe_fair.gd`
      (the stall's prices, the buy choice, a local fixture strip played twice), `tools/e2e_wallet.sh` (a real strip
      purchase through the mock wallet: `transfer(QING, 10e18 + 1008)`; no strip exists on chain yet, so the harness's
      localhost RPC pass-through serves `--hash`'s real receipt with its Transfer amount set to the signed amount, and
      says so; then two plays replayed and verified, play #10 and a second posting refused, 8 left locally and derived).
      Shots: `--fair=<game> --fair-phase=buy|strip`.
  - **Game feel** (`minigame/fair_fx.gd`, `fair_sfx.gd`, `fair_crowd.gd`): MidwayPlay watches the sim (presses,
    `last_tick`, the frenzy) and dresses each event: bursts, sparks, rising score pop-ups, a flash light, chase
    bulbs round the back wall (still / idle / win / grand), squash-and-stretch, camera shake (`Camera3D.h/v_offset`)
    and a hit-stop (the sim's ticks pause a beat: replay is unaffected). Sounds are synthesised into
    AudioStreamWAV on first use (no sample files). Onlookers (AmbientNPC, walked by FairCrowd) gather as the
    streak grows and dance on a good round; a prize of a moon or better (or a pennant with a streak of 3) gets a
    3.4 s celebration (wide shot, confetti, the prize spinning over the counter). Every round opens on
    GameHowto's card (the rules, the tips, every control as a key chip) and waits for a key; the controls strip
    stays for the whole round and the help key (`game_help`) brings the card back, the sim's ticks waiting. `MidwayAuto` is a skilled player for previews only.
  - **Prizes** (`fair_prizes.gd`): crystal trophy / toy Upsilon rocket / plush moon / pennant, one merged mesh
    each. Local keepsakes like ArcadeScores (`user://fair_prizes.cfg`, with the ticket tx); each stall's shelf
    shows today's stock (1/2/4/3, a sold-out tier gives the next one down) and "yours". Practice wins show the
    prize but keep nothing.
  - **Rides board and alight with a short walk/step** (RideBase: `step_seconds` at DoorWalk's pace, a small hop
    onto/off the seat, the Walk clip via `hold_clip`); `ride_finished` fires once the rider is down. A rider over
    30 m from the exit (back from the voyage) is set down directly; `paused` still skips seating.
  - Shots: `screenshot.gd -- --qing=<Grand Fair QING> --fair=<game>|rocket [--fair-phase=aim|play|hit|cheer|howto|result|board]
    [--fair-codes=1,2,3]` (practice, nothing paid or posted). `tools/probe_fair.gd [-- --wallet=0x…]` plays
    all seven through, replays each score and checks the rocket's lock from the chain.

---

## 15. Vehicles at the pad (2026-11-24)

- **Every territory has a vehicle pad** (`GarageSite`) near arrival: a terrace in the terrain's own material,
  placed like the fair (`find_site`: on land, flattest, clear of the Core's landmarks, the skyline ring and the fair).
- **Unlocks come only from state the game already read** (`VehicleUnlocks.gather`: Session's identity and bars
  pass, this territory's board). Not read yet → "…", read failed → "—"; neither counts as locked or open.

  | Vehicle | Opens when |
  |---|---|
  | Regolith Rover (6 wheels) | always, no wallet needed |
  | Hoverbike | a Hypobar anywhere (`YUE.Bar(QING)` > 0 at any territory) |
  | Crest Skimmer | a Hypobar here (`YUE.Bar(this QING)`, or a row on this board) |
  | Lander Hopper (VTOL) | bars at 3+ territories (the gear's spark rule, §11) |
  | Bar Crawler (tracks) | your tower is in this board's top 3 (known players; the skyline everyone sees) |

- **Rental:** E at a locked bay pays 1 Ⓐ to this QING through `ArcadePay` (simulate → sign → receipt Transfer
  check); that vehicle opens here for this session only (in memory, keyed wallet@QING:kind). The credit
  ArcadePay records is spent at once, so a rental is never also an arcade play.
- **Physics:** a yaw-only `CharacterBody3D` (capsule keel + box) on the terrain collider and every `Solid`;
  the feel (drift, hover cushion and glide, hops, fuel, springs) is pure functions in `VehicleSpecs`.
- **Sunny's bar menu** (`BarTab`, `BarMenu`; 2026-11-24): the drinks are the visitor's own calls. All six
  AFFECTION ops (`Pi() Rho() Generate() Alpha(uint64) Beta(uint64) Upsilon(uint64,bool)`) simulate fine from a
  player wallet [live, block ≈28,135,800; gas ≈ 50k–160k]; `Generate()` returns a uint256. Their reserve
  mints show in a receipt as AFFECTION `Transfer(0x0 → AFFECTION)` logs (other contracts mint 1 Ⓐ ones by the
  thousand: count only the logs in *your* receipt). After a pour the bar re-reads `YUE.Bar(QING)` at the
  receipt block − 1 and the receipt block and shows the measured change; for an AFFECTION op it is +0 (§1),
  and the menu says so. "The House Su" is `CHEON.Su(QING)`, the drink that does move bars. "Round for the
  house" is `ArcadePay.transfer_to_qing` (1 Ⓐ, receipt-verified, no arcade credit); the room cheers only after it.
- **Ordering, seen** (2026-11-25, the owner: "the menu stays up the whole time so you can't see him pour"): Pour
  hides the menu at once (`BarMenu.order_started`); a small line mirrors the menu's own stage words while the
  wallet works (`status_changed`; Esc walks off, the pour still comes). Once the receipt is read, `PourScene`
  (pure timeline `shot_at`/`drink_weight`) films Sunny pouring and sliding the glass, the handover, and the player
  drinking it (`HumanAvatar.drink` raises the right hand, `right_hand()` holds the glass); any key skips; then the
  menu comes back (`reveal`) with the measured result. A failed order (`order_failed`) brings it straight back.
- **Voices** (`VoiceLines`): a line is an id and its words. `assets/audio/voices/<speaker>/<id>.ogg|.wav|.mp3`
  plays from the speaker (3D, SFX bus) if it exists; the subtitle (`SubtitleBar` + the bubble) always shows; no
  file = subtitle only, never a synthesised voice. A measured detail ("· block N") follows the words in the
  subtitle and is never recorded. Sunny's list and recording tips: `assets/audio/voices/sunny/README.md` (a test
  keeps it in step with `VoiceLines.SUNNY`).

## 16. The skyline landmark and base jumping (2026-11-24)

- **One landmark per developed QING** (`scripts/world/skyline/`, numbers in `LandmarkPlan`, pure). Class
  from the Development tier: Wild/Outpost **nothing** (moonscape); Settlement a sky inn (64–112 m);
  Town a grand hotel (128–232 m); City a twisted supertall (260–400 m + open crown); Capital a
  Burj-class Y-plan tower (440–600 m roof + a spire of 0.32 × roof). The height is the Hypobar
  total's log10 placed in the tier's band, in whole 4 m floors; bars only grow, so it only grows.
  RatKing (log10 ≈ 9.1 at block 28,135,887): Burj, 111 floors, roof 444 m, spire tip 586 m.
- **Site:** `LandmarkPlan.find_site` is the fair's search (round footprint fully on the plateau,
  flattest, clear of the Core, arcade, monolith, plinth, arrival, the skyline ring, the fair and the vehicle pad, 24 m inside the border fields),
  ≥ 119 m from the Core, preferring ≈212 m north. The plaza (r 30 m) and the landing ring (r 14 m, 90–220 m away) are terraces
  in the terrain's own material. The site does not depend on the tier, so it never moves.
- **Lit windows** follow Development energy (Epibar total); **signs** are the QING's name (registry
  snapshot of `name()`), the Hypobar total with its block, and the top Hypobar holder's
  `LAU.Username()` (via `CHO.GetUserTokenAddress`), omitted when it does not read.
- **Chain sense:** the glass lift is **free** (looking costs nothing). The jump from the sky deck is
  the act: a **1 Ⓐ jump ticket**, `AFFECTION.transfer(QING, 1e18)` through `ArcadePay.pay`
  (simulate → sign → receipt Transfer log verified → QING balance re-read), the credit spent at once.
  No wallet or no ticket: a **practice** jump, labelled, never recorded. A jump from **your own
  skyline tower** (its height is your Hypobar here) is free and scored. Any drop of ≥ 24 m becomes a
  (practice) jump.
- **Flight** (`JumpPhysics`, pure): the player's own gravity 3.2 m/s²; freefall terminal 30 m/s
  (44 head-down); wingsuit settles to 22 fwd / 6.8 sink (glide ≈ 3.2), dive and flare change it;
  canopy 8 / 3.0, flare (hold jump) 3 / 0.6 for 2.2 s. Wind is per territory (`String.hash` of the
  lower-cased address; 1.5–4.5 m/s with gusts). An edge wind turns you back at |x|,|z| > half the edge − 28 m (334 m).
  An automatic canopy fires below 30 m AGL in a fast freefall.
- **Score:** horizontal metres flown + ring points (≤ 3 m 1000, ≤ 8 m 600, ≤ 14 m 300, else
  200 − d), times the landing (stand-up 1.0, skid 0.6, impact 0.25). Bests are local
  (`user://basejump.cfg`).
- **Check it:** `tools/live_basejump.gd [-- --qing=0x…]` (headless, read-only, a practice jump) rides the
  lift, launches, opens the wingsuit and canopy and prints the score card; RatKing: lift 444 m in
  ~17 s, ~80 s of flight. Previews: `screenshot.gd -- --view=tower|deck|jump`.
- **Keys:** `wingsuit` (Q) and `parachute` (C) are input actions in `project.godot`, listed in
  `ControlsHelp.ACTIONS`.

## 17. QING chat from anywhere (2026-11-24)

- **What a room line does** [live]: `CHOA.Chat(qing, text)` is a reaction plus the line: Ω (`⌊Fornax(QING)/E_Q⌋`)
  goes to the speaker's Hypobar here, Omicron to their Epibar (§4), and the QING logs `LogEvent`. It needs
  admission (§5). After a post the game reads `YUE.Bar(QING)` at the receipt block − 1 and the block and shows
  the measured change.
- **Cost of one line** [live, Zürich, PulsePunk's wallet, block ≈ 28,136,975]: `eth_estimateGas` **≈ 848,000 gas**;
  at the node's gas price then (≈ 6.5·10¹⁴ wei) ≈ **550 PLS**. One wallet approval per transaction; a cover room
  also needs Join once a day (approve cover + 1 wei, then Join: 2 approvals, or 1 when the allowance suffices).
- **Batching works** [live]: CHOA keys the speaker on **tx.origin**, so `Multicall3.aggregate3` of several
  `CHOA.Chat` calls posts them all from one signature (a 3-line batch: ≈ 1,787,000 gas, ≈ 596k a line, vs 848k
  alone). A wallet with no YUE reverts the same through Multicall3 (`NotStarted`, masked as "Multicall3: call
  failed" when allowFailure is false, so simulate the batch with allowFailure true to decode each line).
  Players already do it: PulsePunk's tx `0x67c3…f258` sent 40 × (`QING.Join(LAU)` + `QING.Chat(LAU, "Anyone
  home?")`) to 40 rooms in one transaction (4.4 M gas). The chat bar sends one line at once; lines typed while it
  is being signed go together as one aggregate3 (allowFailure false: all post or none), max 5.
- **`eth_simulateV1` and `debug_traceCall` are not available** on `rpc.pulsechain.com` now (−32601, checked
  2026-11-24), despite §9. Simulate with `eth_call`/`eth_estimateGas`; the logs come from the receipt.
- **Site API** `/api/qing-chat` returns `{from, fromName, soul, text, txHash, block, logIndex, qingAddr}` (no Aura,
  so no ✓/⚠); `from` is the tx sender. The game paints with it first and replaces each line with the chain's copy;
  speakers' wallets come from `eth_getTransactionByHash` (tx.from), never from the API.
- **Rooms are quiet**: on 2026-11-24 the newest line in the busiest rooms (Zürich, Illinois, RatKing, Shell City,
  enter teh QING) was ~349,000 blocks (≈ 40 days) old. "Lines today" (8,400 blocks ≈ 24 h) is 0 everywhere, so the
  crown glow is at rest and no tower carries a top-speaker marker; both follow the lines when they come.
- **Free chat**: say lines go through the presence server (`Net.send_chat`) when it exists; they are tagged "say",
  carry no block and add nothing to the territory. Only room lines are chain truth.
- **The dock and the HUD grid (2026-11-25, owner: "QING chats need more priority… cluttered… more organization and
  character")**: the room's chat is docked bottom-left (`ChatFeedPanel`): the newest 5 lines stay (older ones fade
  to 0.55, never vanish), each with the speaker's face (`HeadIcons`: each AvatarHeads kind rendered once; others'
  kind from their logged Username, as their echo), their colour (`ChatLines.speaker_color`) and age from the block
  (`age_text`, ≈ 8,400 blocks a day). A line naming your Username (`ChatLines.mentions`) is gold with the "mention"
  cue. U folds the dock (unread count). Arriving greets you with the room's last words; loading / unavailable /
  empty / quiet are four different lines. `HudLayout` gives each corner one job: top-left where you are, top-right
  who you are (face, name, `NotifySlot` for a notification bell, clock) and what to do here (ActTracker), bottom-left
  the room, bottom-right the keys; ticker top-centre. Type: `DeepFieldTheme.FS_*`, floor `FS_MIN` 19 design px
  (≈ 13 px at 720p, the canvas scales from 1920x1080). The Room's door says THE ROOM · N LINES TODAY / QUIET 42 D
  (its own lines), the Steward speaks of the Room first, and skyline tags carry numbers only on #1–#3 and yours.

## 18. Online play: the free game server (2026-11-24)

- **Where:** a headless Godot server on the owner's laptop, behind Tailscale Funnel or Cloudflare Tunnel
  (`docs/SERVER.md`), listening on 127.0.0.1. Launch: `server.bat`, `tools/server.sh`, or
  `godot --headless --path . res://scenes/net/game_server.tscn -- --port=8787` (`-- --server` also works).
- **Finding it:** Settings (F2 → Online & voice) or `GET <site>/api/game-server` → `{url}`
  (`https://` becomes `wss://`). No answer → single-player, one log line, quiet retries (5 s, then 20 s up
  to 5 min). Autoloads do no network on their own: `NetPresence` (added by the territory) starts `Net`
  20 frames after arrival, because the loading frames are long enough to time out a handshake.
- **Identity:** `personal_sign` (EIP-191) of `NetProto.login_message(server, nonce)` through the
  wallet relay (`wallet_bridge.personal_sign`, `Wallet.sign_message`). The server runs `ecrecover` in
  pure GDScript (`scripts/net/crypto/`: Keccak-256, secp256k1 10×26-bit limbs, about 105 ms) on a
  WorkerThreadPool task. It checks against ethers v6 goldens (`tests/golden/ecrecover.json`, made by
  `tools/golden/ecrecover.js`). After that, a 24 h session token. Guests see and hear but can't talk.
  Names (2026-11-25): each client reads the verified wallet's LAU Username from the chain (`LauNames`) and
  shows that with the short wallet; the name a client sends is never shown. Sign-in is automatic once a wallet is
  connected (it used to wait for the first chat, so wallet players showed as "guest" to everyone). The activity
  feed's events (`NetEvents`, SERVER.md §8c) carry only what the server knows itself.
- **Wire:** NetProto (binary, little-endian). Presence is 19 B at 10 Hz, positions in int32 cm, yaw u16;
  the server relays changed states every 100 ms to the same room only. `NetInterp` draws 150 ms in the
  past on the sender's u16 clock. Voice is IMA-ADPCM, 16 kHz, 20 ms frames of 163 B, relayed within 40 m;
  the μ-law codec is the fallback.
- **API other features use:** `Net.send_chat(text)`, `Net.chat_received(wallet, name, text, world_pos)`,
  `Net.top(board, n)`, `Net.submit(board, entry)`. Offline, these return `{ok:false, error:"—"}`.
  Leaderboard verifiers plug in by board-id pattern (`Leaderboards.add_verifier`). `FairVerifier`
  checks the ticket receipt and replays if `MidwayGame.replay(game, seed, inputs)` exists. Without a
  verifier, a row is "unverified". No row is ever invented.
- **Chat UI:** the QING chat bar (§17, T; Tab switches to "say") calls `Net.send_chat`, and its feed shows
  `Net.chat_received` lines. Remote avatars register with `ChatFeed.register_speaker`, so `ChatLife` floats
  bubbles over them, for free lines and on-chain lines alike. `NetChatFeed` (on the HUD) shows only the
  server status, notices and the talking mark.
- **Keys:** `push_to_talk` (X) is an input action. The mic stays off until the player opts in.
  `audio/driver/enable_input=true`.
- **Check it:** `tools/net_selftest.gd` (39 checks, scripted clients with test keys) and `tools/net_bot.gd`
  (a remote player for screenshots: `screenshot.gd -- --net-url=ws://127.0.0.1:N`, no `--view`).
- **Shared with the site (2026-11-24):** the site's **pulse node** (entropy-ai-pulse `pulse-node/`,
  `docs/PULSE_NODE.md`) runs the site API warm on a spare laptop, with a store on disk, and Vercel relays to it.
  It connects to this server as a guest and sends `C_INFO` (12) → `S_INFO` (75)
  `{players, signed_in, guests, connections, rooms: [{room, players}], boards: [{board, rows}]}`: counts only,
  never wallets or positions. It asks only if the welcome's `features` lists `"info"`. It also reads boards with
  `C_LB_TOP`. The site serves them as `/api/game-live`. The game's Site API setting can point at either address.

- **Audit 2026-11-26** (`docs/AUDIT_NET_2026-11-26.md`): places have presence (`<qing>/arcade|pub|hall`,
  `<VOID>/void`, PlaceBase). Read every JSON field with `NetProto.str_of/int_of/num_of/flag_of` (String({}) is a
  script error). The welcome's `boot` tells a restarted server from a reconnect (Invites marks lost games
  abandoned). A token goes before the join. Voice: the capture ring is 0.5 s, `RemotePlayer` keeps an 80 ms jitter
  buffer, the resampler interpolates its box filter (exact timing). Measure voice with `net_bot --talk/--record`;
  a game client's real mic path runs under PulseAudio null sinks (the audit doc says how).

- **The Telegram bridge (2026-11-27; SERVER.md §5c owner steps, §8d protocol):** only the game SERVER talks to
  Telegram (`TelegramBridge`: HTTPRequest long poll `getUpdates` + a paced `sendMessage` queue); the token comes from
  its environment only (`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`, on the box `/etc/dysnomia-server/env`, root-only) and
  goes through `NetTg.mask` before any log line. Unset = no bridge, no "telegram" feature, silent. Codes: C 50–54 and
  S 110–114 are the bridge's (`C_TG` 50, `C_TG_PREFS` 51, `S_TG` 110, `S_TG_HISTORY` 111, `S_TG_STATUS` 112).
  Truth contract: a Telegram name is free text, never a chain identity: always "<name> · Telegram", no ✓ (check
  marks are stripped from it), never matched against LAU names or put in a `RoomFeed`; game lines show the chain's
  name for the server-verified wallet + "(in game)". Everything says "free · not on chain". Game → Telegram:
  signed-in only, plain text (no `parse_mode`), links/mentions/commands defanged (`NetTg.neutralise`: a bot's message
  looks authoritative), 1 / 10 s and 30 / h per wallet, 18 / min for the group. Moments are real server events only
  (`_event` → `TgDigest`), never guests, never an opted-out wallet; "✓ paid" only with a verified payment's block.
  Two engine traps: `HTTPRequest` prints the URL (token included) when it cannot parse it, so the base URL and the
  token are shape-checked first and `max_redirects = 0`; JSON numbers arrive as floats, so chat ids go through
  `NetProto.int_of` before `str()`. Check: `tools/tg_selftest.gd` (mock Bot API `tools/tg_mock_api.gd`),
  `tests/test_telegram.gd`.

## 19. Exchanges: the Swap Hall (PulseX) and the YUE Exchange (2026-11-24)

- **PulseX addresses [live, block 28,136,888]** (each has code; each router's `factory()` returns its
  factory and `WPLS()` returns WPLS; `WETH()` reverts): V1 router `0x98bf93ebf5c380c0e6ae8e192a7e2ae08edacc02`
  → factory `0x1715a3e4a142d8b698131108995174f37aeba10d` (65,546 pairs); V2 router
  `0x165c3410fc91ef562c50559f7d2289febed552d9` → factory `0x29ea7545def87022badc76323f373ea1e707c523`
  (192,747 pairs). ⚠ The site's `api/prices.js` calls `0x1715…` "PulseX V2": it is **V1**.
  `read_board` re-checks `factory()`/`WPLS()` on every read and turns swaps off if they ever differ.
- **Router:** Uniswap-V2 function names (`swapExactETHForTokens`, `…ForETH`, `…SupportingFeeOnTransferTokens`,
  `getAmountsOut`). The fee is **0.29%**: `out = in·9971·rOut / (rIn·10000 + in·9971)`
  (`getAmountOut(1e6, 1e30, 1e30) = 997,099` on both). Reverts are `Error(string)`: `PulseXRouter: EXPIRED`,
  `PulseXRouter: INSUFFICIENT_OUTPUT_AMOUNT`, `PulseXLibrary: INSUFFICIENT_INPUT_AMOUNT`,
  `TransferHelper::transferFrom: transferFrom failed` (not approved / too little); no pair → a bare revert.
- **Pools [live, block 28,136,967]:** every Swap Hall token has a WPLS pool: AFFECTION (V2 ≈ 138.9M WPLS,
  V1 0.8M), Fornax (V2 only, 24.5M), Fomalhaute (V2 11.0M, V1 0.6M), Eris (V1 12.2M, V2 9.7M), Tethys/CHO
  (V1 5.2M, V2 3.7M), qZů (V2 6.2M), the Zürich asset (V2 11.0M), MATH, NoNukes, CROWS, VOID, CHEON (92k),
  SIU (4k: thin, 1,000 PLS moves it 20%). Of the 942 QING tokens only **5** have a pair (qILLINOIS, qZů, q⩜,
  q🈹, qSOLO); **714** of their assets do (mostly bridged tokens). None of the tested tokens takes a
  transfer fee: plain swaps simulate fine (the game still retries the FoT variant on `PulseX: K`).
- **Simulated from real wallets [live]:** 1,000 PLS → 38.25 Ⓐ from the owner `0x18f6…3111` (eth_call
  with `value`; Transfer pair → wallet); approve + 100 Ⓐ → 2,599 PLS from `0xb644…d465`, and approve + 10
  Zürich → 67.1 PLS from the owner, both with `trace_callMany` (state carried between the two calls;
  `eth_simulateV1` is **not** available on rpc.pulsechain.com today). Without the approval the sell
  reverts `TransferHelper::transferFrom`.
- **YUE exchange [live]:** `Hong(SpendAsset, QingAsset, Amount)` `0xb3bde122` buys, `Hung(QingAsset,
  ReceiveAsset, Amount)` `0x518945cd` sells. Cost = `Amount × Rate / 10^18` (every rated pair is 18/18
  decimals). The YUE calls `transferFrom(you → YUE)` for what you pay (so **approve the YUE you trade
  with**) and pays out of **its own stock**; what you pay stays in that YUE.
  - **Any YUE, anyone:** `GetAssetRate`/`IsValidAsset` read the same on every YUE (it is
    `QING.GetMarketRate(Asset())`, set by the QING's owners with `AddMarketRate`, only rising). The desk is
    whichever YUE holds what you want; the game picks the one with the most stock (yours on a tie).
  - **Rates:** only **14 of 942** QINGs have one for their asset (Illinois 0.1, MrStu 10, **Zürich 1e6 Zů per
    qZů**, enter teh 1, PP4000 35.2, HoneyPot 1e-11, …; `tools/live_yue_exchange.gd` prints all). **No QING's
    asset is itself a QING**, so the "walk up the hierarchy" in the knowledge base has nothing to walk today
    (the game reads one level up if that ever changes). RatKing (the only Burj) has **no rate**: its desk
    honestly says so and lists the territories that do.
  - **Stock:** of the 55 known YUEs, 4 hold Illinois stock, 8 hold qZů (12 qZů in `0x1058…3c5c`, 1,000 Zů in
    `0x4f94…f2d4`), 2 hold q🍯.
  - **Simulated [live]:** from the owner, approve + Hong 0.0001 qZů at YUE `0x1058…` (pays 100 Zů) and approve
    + Hung 0.0001 qZů into `0x4f94…` (gets 100 Zů) both **succeed** (trace_callMany); Illinois both ways too.
  - **Errors [calc + seen live]:** `InvalidPair(address,address)` `0xd9a764d9` (token not on the asset chain),
    `ExchangeRateNotFound(address,address)` `0x464460b9` (no rate), `ERC20InsufficientAllowance` `0xfb8f41b2`
    or `DysnomiaInsufficientAllowance` (approve first; plain OZ assets revert `ERC20: insufficient allowance`),
    `MarketRateNotFound(address)` `0x90b23441`, `OnlyGameTokens(address)` `0xd65928ec`; a non-QING as QingAsset
    reverts with no data.
- **In the game** (`scripts/world/exchange/`, panels in `scripts/ui/`):
  - **Swap Hall** (`SwapHall`): Wild = a surveyed lot whose two field terminals already trade; Outpost+ =
    the hall (curved glass front, wing roof, price pylon, ticker, quote wall, hanging board, swap counter).
    Site: `LandmarkPlan.find_site` from `0.3·SIZE_M` east, clear of the Core, skyline, fair, pad, tower
    plaza and landing ring. Boards are the reserves at one block, no wallet: the same for every viewer.
  - **YUE Exchange** (`YueFloor`): a glass sky lobby hung off the glass lift at ≈ roof/5 (16–96 m, whole
    floors; RatKing's Burj: 88 m), a stop of the existing lift (`Landmark.exchange_y`: E goes on up to the
    deck, Ctrl back down). Every tower class has one (Sky Inn … Burj); Wild/Outpost have no tower, so the
    Swap Hall's YUE counter (or the lot's terminal) is the desk.
  - Writes: approve (simulate → sign → receipt → allowance re-read ≥ amount) → swap / Hong / Hung
    (simulate from the wallet, with `value` for a buy → sign → receipt → Transfer / WPLS logs checked →
    balances, pool or desk re-read at the receipt block). Sells also measure the PLS received:
    balance(block) − balance(block−1) + gasUsed·effectiveGasPrice.
- **Check it:** `tools/live_swaps.gd [-- --wallet=0x… --qing=0x… --all]`, `tools/live_yue_exchange.gd
  [-- --wallet=0x… --qing=0x…,0x…]` (read-only). Previews: `--view=swap|swap_in|swap_panel|yue|yue_panel`.

---

## 20. The diegetic loop, the Heart, Core detail (2026-11-24)

- **Acts are derived, never invented.** `PlayLoop.acts(snapshot)` turns reads the game already makes into at most
  six things to do *here*, each naming its call: Su at the pylons (Ω; "your tower grows" when `floors_for(mine + Ω)`
  rises), Beat at the Heart (only when readiness is ready/fragile, else the diagnosis), the room (quiet = no line within
  one DysnomiaTime day ≈ 11,223 blocks; a covered room you are not admitted to = Join), crowns (pass #k in ≤ 25 Su; hold
  the lead), a neighbour beyond a field where `Session.bars` has nothing (Ω there from Fornax ÷ Entropy), dry wells
  (balanceOf(QING) = 0: a fact, no call offered: a donation is owner-withdrawable, GWAT = false). Unread → null → "—".
- **Goals:** next tier (`Development.next_threshold` − total, ⌈÷ Ω⌉ Su), your tower (floors and Su to the next floor,
  found by an exact BigInt search over `floors_for`), streak (PlayerRecord's YUE mint logs), territories with bars
  (avatar gear thresholds 3 and 10). Totals are floors (known players).
- **Measured on 2026-11-24 for `0x18f6…3111`** (`tools/live_acts.gd`): RatKing Ω 875,634, tower 12 floors, next
  floor in 340 Su, Beat ready, room quiet since block 27,787,864 (a "PulsePunk: Anyone home?" broadcast to many
  rooms); Illinois Ω 26, #5 → pass #4 in 2 Su, Settlement in 281 Su; MrStu Ω 66, no bars yet (first Su builds a
  1-floor tower), the west neighbour Noumenon has Ω 39,193. Most neighbours read Ω = 0.
- **Celebrations show only re-read numbers:** Su = YUE.Bar at the receipt's block minus the preview's; a room line =
  YUE.Bar at block − 1 → block; Beat = receipt status 1. Markers/tracker/steward text are personal UI; the territory's
  own look still depends only on territory state.
- **The Heart (owner: "the sphere and beam were cheesy")** is an armillary orrery: a faceted crystal with a light
  inside, one gimbal ring per tier (Wild 1 … Capital 6) tilted by arg(c) + k·golden angle, turning with the energy
  (Epibar total); it ticks on each new block read and beats (shock ring) on a confirmed Beat. The tier shaft is an
  additive shader (`light_shaft.gdshader`: brightest mid-silhouette, fades with height and at its edges), 14 + 10·tier m,
  280 m at Capital with a 48-light halo (one MultiMesh) instead of the gold torus.
- **Core detail** (`CoreDressing`): metal-plate paving r 22 m with kerb, inlaid light lines and 36 bollards (MultiMesh;
  gaps at the four roads), the Room's plinth band, cornice and door portal (Column_Astra, canopy, threshold, spot),
  stepped bases on the pylons/monolith/World plinth, metal well rims, tower podiums. Label3Ds on the Core have outlines.

## 21. Bumping into things: knockable props and characters who fall over (2026-11-25)

- **What:** small loose props topple when run into (on foot, flying low, in a vehicle, or hit by another knocked
  prop), and people stumble or fall over. No attacks: only bumps. Transient and local to each screen; never state.
- **Knockable** (`scripts/world/physics/knockable.gd`): a child Node of the prop (or one per MultiMesh instance,
  `add_slots`, with the instance transforms passed in: reading a MultiMesh back is a RenderingServer round trip and
  returns identity headless). No collider while resting. Its node joins `FarProxy.LIVE_GROUP` (never merged into a
  stand-in). Pub: the bar stools (one MultiMesh), the drying glasses, the lounge tables and high-tops (their
  colliders went) with their drinks and candles, a pool-cue stand. Fair: bins (their colliders went), crates,
  barrels (`FairKit.Batch.knock`), generators, the arch's megaphone. Never: buildings, rides, the rocket, stalls,
  towers, the Core, the Heart, anything `Solid`; the booth tables' drinks (inside the booth collider), the stools
  under seated regulars (`PubRoom.hold_stool`), the fair's table sets (people sit at them).
- **KnockWorld** (`knock_world.gd`, one per scene, `KnockWorld.of(node)`): resting props in a 4 m grid; each
  physics frame it reads the bumpers' motion from position deltas (group `player` + `knock_bumper`; a seated player
  is skipped: the vehicle bumps). A touch gives the prop a RigidBody3D (layer 10 = `DEBRIS_LAYER`; mask world +
  debris; collision exceptions with the bumpers, else the solver shoves bodies out of the player's capsule at
  20 m/s) and `BumpMath.kick`: the contact impulse, along half the heading and half the normal, never past 6.5 m/s,
  with an 18 % hop, applied above the middle so it tips. Gravity scale 0.5 (the player's low g). Speeds are clamped
  every frame (≤ 8.5 m/s flat, ≤ 3 m/s up) because a body that starts touching the ground is launched by the
  solver. What stood on it falls with it; what it stood on holds it up meanwhile (a stand-in box). Bodies go when
  still for 0.6 s or after 6 s (cylinders get angular damping 2.6, else they roll for ever); the prop stays where
  it fell, bodiless, and can be kicked again. At most 32 bodies. Home after 25 s once neither where it lies nor its
  spot is in view (or after 90 s once its spot is out of view): never a pop in front of you.
- **Stumble** (`stumble.gd`) on a HumanAvatar (AmbientNPC — the fair's visitors and crowd, the Steward —, PubLife,
  SpeakerEchoes, RemotePlayer): closing speed × √(mass / 80 kg) ≥ 1 nudge (a lean and sidestep), ≥ 7 stumble
  (`Hit_Chest`), ≥ 9.5 fall (`Death01`, which falls backwards: the body is turned so it falls along the push, then
  played backwards to get up). Walk 6 m/s nudges, a sprint 14 m/s knocks over, a rover at 5 m/s too. Seated,
  dancing or another player: a stumble at most. Cooldowns 0.6 / 1.5 / 4 s. A line ("oof!") rises over them; after
  a fall, a brush-off line. Hooks on HumanAvatar: `react(clip, speed, backwards)` plays over everything, `overlay`
  (a Transform3D on the body). Owners that walk them (AmbientNPC, FairCrowd, PubLife's walker) wait while `busy()`.
  Riders on rides are not bumpable (`AmbientNPC.bumpable = false`).
- **The player** staggers (`bump_stagger`: ≤ 0.6 s of weak steering and a camera jolt, the model stumbles) after
  knocking someone down or hitting a heavy prop; momentum is shared with props (a barrel slows you).
- **Online:** `NetBump` (SERVER.md "Bumps"): running into a remote avatar makes it stumble here and sends `C_BUMP`;
  the server checks distance from the positions it already has and relays `S_BUMP`; the bumped player staggers.
- **Sounds:** `BumpSfx` (wood, metal, glass, soft, oof, thud), synthesised on FairSfx's helpers, positional.
- **Check:** `tools/probe_bump.gd [-- --only=pub,fair --shots=<abs dir> --debug]`; `tests/test_bump.gd`;
  `tools/net_selftest.gd` (the bump block).

## 22. Security rules for players' wallets (2026-11-25; the audit: `docs/SECURITY_AUDIT.md`)

- **Bridge:** `wallet.html` (and its session token) is served only to `Host: localhost:PORT` / `127.0.0.1:PORT`
  (DNS rebinding gets 403), with a CSP, `frame-ancestors 'none'` and COOP. Never add a route that serves the token
  to another host, never load an external script into the page, and write untrusted text only with `textContent`.
- **Writes:** `Wallet.send` refuses approve/increaseAllowance above 2^128 and any setApprovalForAll before the
  wallet sees them. Approve the exact amount you are about to spend. After the receipt it reads the transaction back:
  from/to/calldata/value must equal the request, or it stops at `verify`. The `to` of a write is a `Contracts`
  constant or an address read from the chain (territory, LAU, CHAN.Yan YUE, QING.Asset), never chat, server or
  typed text. A YUE is a desk only if `CHAN.Yan(wallet)` confirms it.
- **Signatures:** `Wallet.sign_message` signs only `Wallet.SIGN_PREFIXES` texts. The server sign-in text is built
  by the client (`NetClient.login_for`: its own host, the server's nonce and time) and checked by the server for its
  own host and a 10-minute expiry; never sign a text a server sends. Session tokens go back only to the URL that
  issued them; the server stores their SHA-256.
- **Server data is untrusted:** clean names/chat/notices on the client; a wager is paid only if this computer
  recorded the wallet agreeing to that exact stake (`Invites.pay_refusal`).
- **Transport:** `Rpc.url_ok` (https, or http to this computer only) for the RPC and the site; the site may only
  suggest `wss://` game servers; HTTP bodies are capped.
- **Releases:** actions pinned by SHA; Godot downloads checked against pinned SHA-512; no `${{ }}` inside scripts.
  `--net-key` exists in debug builds only.
- **Check:** `tools/e2e_wallet.sh` (rebinding, cross-origin page, unlimited approve, foreign text, tampered tx),
  `tools/net_selftest.gd` (relayed and expired sign-ins, hashed tokens), `tests/test_wallet_path.gd`,
  `tests/test_net_proto.gd`, `tests/test_invites.gd`, `tests/test_exchanges.gd`.

## 23. The daily challenge (2026-11-27)

- **One game a UTC day, the same run for everyone.** The day is the UTC date; the game is
  `DailyChallenge.GAMES[days since 1970-01-01 % 6]` (the six original arcade games, never a cartridge; 2026-11-27 =
  Entropy Drift). The seed is the chain's: the **first PulseChain block whose timestamp is ≥ 00:00 UTC**, and
  seed = the first 12 hex digits of SHA-256(`"daily:<day>:<block hash>"`). Anyone can recompute both.
  Phase 9's Pact Forge and Folklore Duel (2026-12-01) are **not** in the rotation: adding a game would change
  which game every past day was, and the server replays past days' boards.
- **Finding the block:** `DailyChallenge.Search` (pure) alternates an interpolation step (blocks are ~10 s) and halving
  between a block known to be before midnight and one at or after it; `DailySeed` drives it with `BlockClock.read`
  (`eth_getBlockByNumber`, one request at a time, never a batch) and caches the found block (session +
  `user://daily.cfg`). [live 2026-11-27] block 28,159,591 at 00:00:15Z (the one before: 23:59:55Z), found in ~4 s;
  2026-11-26 = block 28,151,393. Until it is read: "checking…"; if it can't be: "—" and **practice only**
  (practice never uses the day's seed, so it can't rehearse the scored run).
- **Free.** No Ⓐ ticket. 3 scored tries a day, best counts; practice unlimited. A try is spent when it **starts**. For a
  wallet signed in to the game server the server counts (and keeps a streak of days played); for guests and offline
  this computer counts (`DailyLocal`), and those runs say "this computer only".
- **Scores are replayed, every game is verified.** All six games are deterministic from (seed, input bits per 60 Hz
  step): they read no clock, no global random, no scene, only `rng`/`ai_rng` seeded by `start(seed)`, and step at a
  fixed `ArcadeGame.DT`. `ArcadeGame.recording` keeps the bits each step read (after a 3D world's `input_remap`) and
  those held at the start; `DailyReplay` feeds them back and the score is the game's at its game over or where the log
  ends (Esc = quit, the score so far stands). A log that runs past the game's end is refused. `tests/test_daily.gd`
  replays a recorded run of each of the six games to the same score. So no daily game is "unverified".
  **Caveats:** float maths in GDScript is double precision; the server runs the same game scripts, but a Windows client
  and a Linux server use different C maths libraries, so a `sin`/`cos` that differs in the last bit could, rarely,
  make a replay diverge: the run is then refused, never re-scored. And the replay proves the rules were followed on the
  day's seed, not that a person played: the seed is public, so a modified client could rehearse it or search inputs.
- **Where:** the front door's "Today's challenge" card under the doors (game, top score, time left, tries, streak;
  Play → `DailyPlay`, `scenes/ui/daily_play.tscn`; Board → the board in the right column), the cabinet of today's game
  in every arcade (a gold "★ TODAY ★" over the marquee; inside, "Today's challenge" and Practice buttons), and a line
  under the HUD act tracker. Keys: `arcade_start` (Enter) plays a scored try in DailyPlay, `daily_practice` (J)
  practices there and in today's cabinet.
- **The board** is the game server's (SERVER.md §8d): `daily:<day>`, top 10, your rank, yesterday's winner, time left;
  a #1 is a `daily_record` event in the activity feed. Names are the chain's (`Net.names`). Guests and wallets that are
  not signed in see "Not on the board yet" and a button to the AccessSteps goal `daily_board` (a wallet, the server,
  its free sign-in). No server: "—", and everything else still works single-player.
- **Check:** `tests/test_daily.gd`, `tools/net_selftest.gd` (the daily block), `tools/live_daily.gd` (read-only, today's
  and yesterday's blocks, and the block before each), screenshots `screenshot.gd -- --daily=card|board|play`.

## 24. While you were away, and alerts (2026-11-27)

- **What is remembered** (this computer only, `user://away.cfg`, one baseline per wallet, `AwayStore`): the head block of
  the visit; per room you belong to the block its lines were read up to (`seen`) and its newest line (`last`); your
  QINGs' Σ YUE.Bar(QING).Hypobar over known players, tier and whether you lead; your YUE.Bar at every QING with bars;
  the registry's count and NewQing cursor. It moves during the visit (Session's 60 s bar reads, the room tail, the
  registry, boards every 10 min) and is written at least once a minute and on quit. A failed read never overwrites a
  section (never store an outage). "Your rooms" = QINGs where your YUE has bars (biggest first; every Su or room line
  leaves one), then any your wallet founded, then last visit's; ≤ 24 rooms, boards for the first 12.
- **The card** (`AwayDiff.compute`, pure): mentions (a line naming your Username, `ChatLines.mentions`, never your own:
  same Aura = same creator wallet; site lines have no Aura → Soul), new lines by others per room (count + latest),
  leads taken/lost, tier/Hypobar growth, your bar changes ("first bars" where there were none), new QINGs (NewQing logs
  after the last cursor; a stopped read makes the count a floor "N+"). Each entry has its block or tx and a target
  (warp; the room history scrolled to the line). Per failed section one "—" line; nothing changed = "Quiet since block N";
  first visit = no card. Measured 2026-11-27 for `0x18f6…3111` (`tools/live_away.gd -- --since=25840000`, archive reads at
  that block): 2 real mentions (Noumenon in enter teh QING, blocks 25,840,884 and 25,843,757), 175 new lines in Zürich,
  RatKing Town → Capital (59.9 M → 1.14 G Hypobar), 3 leads taken, first bars at RatKing, 681 new QINGs. Since block
  28,136,322 (≈ 3 days): only Zürich +38,690 Hypobar and 1 new QING (Everest92): the rooms were quiet.
- **Budget:** room lines for every room come from ONE `eth_getLogs` with an address list (`Rpc.get_logs`/`LogScanner.scan`
  take an Array), windowed; the live tail repeats it every 30 s. Not one RoomFeed per room (`ChatFeed.follow` keeps
  only the current room's feed alive, and N feeds would be N calls every 8 s).
- **Alerts** (`Alerts`, `AlertGate`, `AlertOverlay`): a toast (merged per kind and place within 20 s: "3 new mentions in
  Qingston"; ≤ 3 new toasts at once, then one per 4 s, held ones follow), a note under the bell (`Invites.add_note`), a
  sound (gap 3 s; the dock already chimes for a mention in the room on screen), and `DisplayServer.window_request_attention()`
  when the window is unfocused (gap 30 s). Godot has no native OS notification: none is faked. Kinds: mention, invite (and
  Join me), arrival in your QINGs (the server's "arrive" event), lost crown (`Session.lead_changed`; the first read of a
  launch is the card's). Toggles + sound + flash: F2 · Online & voice → Notifications (`user://alerts.cfg`).
- **Not available, so not shown:** invites you missed while offline (the game server keeps invites in memory for 90 s
  and only for connected players) and who visited your QING while you were away (server events are live only; no
  history). The card says nothing about them rather than guess.

---

## 25. Notes from the contracts' author (Maria), sorted (2026-11-28)

Maria wrote Dysnomia's contracts and sends long notes mixing contract facts, plans, and her own off-chain
toolchain. Keep only what's below; treat everything else as hers. **[live]** = matches what we read on chain;
**[her source]** = her reading of the Solidity, not yet checked by us; **[not live]** = described but not deployed.

**Contract mechanics she stated that match our verified notes** (§4):
- Su / a room line: `Omega = ⌊Fornax(QING) / QING.Entropy⌋` → Hypobar[QING] (the venue's baseline, same for everyone);
  `Omicron = ⌊Fornax(LAU) / E_p⌋` → Epibar[QING] (the player's own share; she calls it the player's "alpha"). [live]
- `Charge = modExp(QI, MAI, Fomalhaute(LAU))`, `MAI = ⌊QING token on the LAU / E_p⌋`. [live]
- `Yuan(X) = wallet + 10·LAU + 40·YUE` ("1× origin + 10× LAU + 40× YUE"). [live]
- `CHO.Enter(LAU)` checks the wallet owns the LAU (and its Rod) and sets the Soul from `LAU.Saat(1)`. [live]
- The planar-triangulation identity she uses, `e = 3(n−1)−k`, `t = 2(n−1)−k`, `n − e + t + 1 = 2`, is true geometry but
  holds for any n, k: nothing on chain enforces it.

**Her source wiring, unverified by us** (check before relying on it): Fornax = `YI.Psi` (`domain/soeng/04_xie.sol`),
Fomalhaute = `Zhou.Xi.Shio` (`domain/soeng/03_xia.sol`), Eris = `Yang.Rho.Lai.Shio` (`domain/soeng/01_qi.sol`); before
`CHO.Enter`, `LAU.On.Phi` points at `On.Shio` and Enter retargets it to the LAU; `WAR.Faa` keeps a high-water mark
(`if (Waat > _taan[Caude][Position])`) and mints H2O to the YUE. [her source; WAR is not live]

**Corrections to her framing** (don't put these in the game as facts):
- Su mints a flat **+1 YUE**; `CHOA.Chat` mints 1 of the room's own token **into the room**, not to the player. Neither
  "pays realized MAI into YUE". MAI only feeds Charge.
- Nothing yields or pays out today: bars only grow, nothing burns, `WORLD.Distribute` is not deployed. No "yield
  realization" or "crystallization" exists on chain yet.
- E_p is rewritten on every CHO lookup, so Omicron is not a stable "signal per unit entropy" ratio.
- MAP-made QINGs read **GWAT = false** (Waat is a multiple of Offset), so their owners can withdraw; her "anchor QING"
  descriptor's `gwat_flag` would always be 0 (§4, "WAR.Faa / GWAT").

**Product asks and plans worth acting on:**
- **Gift a friend AFFECTION** (her ask, 2026-11-27): built on the site (`/gift`, `/gift/open`, `/gift/receive`) with a
  PLS gas starter, the styled email, and the Ⓐ → PLS swap button; the money map is `/money`.
- **New-user registrations based on LAU ownership on PulseChain** (planned, after her "CakeTeX" work): the game already
  takes identity from the LAU (`LauFinder`, `LauNames`). When hers launch, consider requiring a LAU for online sign-in
  (it also closes the throwaway-wallet spam gap in `docs/AUDIT_NET_2026-11-26.md`).
- **One QING per "anchor"** (MMIXAL, PG20, ARTMAP88, ANOVA88; proposed, none exist at block ~28.16M): if created via
  `MAP.New`, the game picks them up from `NewQing` logs with no code change; their room lines would be her indexer's
  log traffic.
- **WORLD / WAR / GWAT** are the next big change; she keeps describing them. The deployer nonce (712) is the launch
  signal (`tools/live_smoke.gd`); when it moves, the latent territory layer (§1, §16) needs real work.

**Revised 2026-12-03:** her QFN-16 package and the four Akiko/4 slopes are no longer "hers, not ours": her QFN.md §5.1
pin map turned out to be the anatomy of the SHA reactor pair, checked on chain, and the game is now laid out on it (§37).
The rest of the list below still stands.

**Hers, not ours (ignore for the game):** PITCHFORK, CTC spools, the TaiChi matrices (her Akiko/4 slopes excepted, §37), the Vera Rubin
layout, CakeTeX/GASP IV/METAFONT specimen sheets and their "seals" and "IV&V" boxes, timing claims about her own code,
size rules for her files (68 KB sources, 256 KB "operator" PDFs), and the domains `dysnomia.navy` / `dysnomia.airforce`
(unknown; don't send players there). Her PDFs/EPS have so far contained no scripts or actions (checked each time).

**Added 2026-12-01 from her 2026 emails (Phase 9; the site intake is
`entropy-ai-pulse/docs/intake/maria-harvest-2026-12/`):**
- **The cascade read order** [live, read 2026-12-01 from a public player wallet, all nine answer]:
  `QI.ReactSoul(soul) → QI.ReactWaat(waat) → MAI.React(soul, waat) → XIA.Charge(waat) → XIE.Power(waat) →
  ZI.Spin(waat) → PANG.Push(waat) → META.Beat(waat) → RING.Moments(soul)`. Every hop reads `tx.origin`: without
  `from = wallet` they revert `SoulNotEntered` / `UserNotEntered` / `NotStarted`. XIA's Charge and XIE.Power's Charge
  differ in one block (E_p is rewritten per lookup). The Guide's cascade page (`Cascade`) shows it.
- **LAU.On()** = `(Phi, Mu, Xi, Pi, Shio, Ring, Omicron, Omega)`; read live: `Mu = SHIO.Rho().Rod`, and on that
  LAU `Phi = Shio`. `SHIO.Rho()` = `(Rod, Cone, Barn)`. The YI sigil (`LauSigil`) draws Shio, Rod and Cone from these.
- **Her LAU sigil rule** (2026-06-26): however a LAU is drawn, its owner must be able to make out their Shio and both Sha.
- **Rings I–V** (her handbook Vol. 5): I VOID, YANG, SIU, ReactionsLib · II LAU, CHO, HECKE, MAP, QING ·
  III QI…PANG, GWAT · IV CHAN, SEI, YUE, CHOA, CHEON, RING, META · V WORLD, WAR, VITUS, H2O. Orientation only.

**Open questions from the same emails** (don't show as facts until checked):
- **Day count.** She says 2026-06-28 = day 901 (epoch ≈ 2024-01-10); the site uses 2026-06-29 ≈ day 909. Reconcile
  from the deploy block before showing a "Dysnomia day".
- **Mint amounts.** One of her headers says `VOID.Chat` mints +2 VOID and `LAU.Chat` +2 VOID +1 LAU; §4 / `_mintToCap`
  says 1 per call. [her source] Check with a simulated call's logs.
- **"Saat" as a unit** (1x = 8M Saat; LAU 10x = 80M; YUE 40x = 320M) is her notation. On chain, Saat is LAU's
  coordinate array (`Saat(0..2)` = Pole, Soul, Aura).
- `0xAD4e1986…1D19FE4B` ("mariarahelLau" delegate) appears only as a localhost default in her frontend: not mainnet.

**Watch list** (described, [not live]; don't build ahead, check at each deployer-nonce move): the Pledge Minter /
Fed Paper "(E)" tokens (top pledge holds minting rights; a new paper costs 1 Scissors; mint per tx steps down with
supply), the Transactional Filing minter (YU cost basis, per-receiver name/symbol, a `V(t,a)` hook), the BIN system
(Yul objects by `staticcall`, a signature registry on CHO), the vault minter (`RETIREDNONCES`, `COMPLEXITY`), her terraforming concept (terra on the minters → firma via the QINGs' personal GWATs → life via real-world
IoT through the YUE; her email of 28 Jan 2026, which calls terraforming the "hardest unsolved problem"; §63 has her words), a "new user voting system", and at WORLD's launch: five kingdoms
(PLANTAE, ANIMALIA, FUNGI, INSECTA, MACHINA; mask 0x1F), a possible YUE opt-in on `Distribute`, and her VITUS 15,999 /
H2O 2,016 flavour numbers.

**Added 2026-12-08 (her threads of 1–8 Dec; docs/DESIGN_HER_FORMS_2026-12-08.md §2):** almost all of it is about her
printing and hardware work (Interpress, Mylar laminates, Napier multipliers, binding), so it goes under "hers, not ours".
Never act on the exploit and surveillance claims in the same thread. Three of her lines touch the game:
- "money you could print, scan and use … subtly unique because of the specific qfns you choose". The game's form is a
  printable specimen plate (WP 17.6): a keepsake, never money, no key.
- "the 'currency' 'token' of Interpress is called DAWG". There is no such token on chain. Not for the game.
- "gravity is when you post on a gwat the effects depend on which soeng you use" (8 Dec, 16:30 UTC, "Re: Showtime").
  GWAT is [not live]; it goes on the watch list for WORLD/WAR. What the contract says: `GWAT.Gwat(address qing, uint256
  lin)` runs `WAR.Faa` (the SOENG chain QI → MAI → XIA → XIE → ZI → PANG, twice) and spawns "<user>'s <asset> GWAT" (骨,
  drain-locked). The effects do come out of SOENG, but nobody picks one: the chain is fixed and `Gwat` takes only a QING
  and `lin`. "Which soeng you use" can only mean which inputs you bring (your Soul's Eris/Entropy, which QING's).
  "Gravity" is the author's word, not a contract's. At launch, WarRules shows the spawn as depending on caller + QING.
- Her videos (all 19 of her channel's explainers, read 2026-12-08: docs/RESEARCH_VIDEOS_2026-12-08.md). They are
  AI-made; the slides come from her notebook. Her reading, NOT live: VITUS = "Anode SKILLS (DISCOVERING)" and H2O =
  "Cathode MOTIVATIONS (DISCOVERABILITY)" (her DAO_DE_QING notebook file's header), and QFN-04 = "GVAT Regime Governance"
  (Mariner Phase 17). In the game, discovery is play, never a chain effect, until those contracts exist. Her verb list
  and her discovery design (Vol 2 §3) shape WP 17.2.
- Her videos heard again (2026-12-09; docs/RESEARCH_WHISPER_2026-12-09.md): the owner's Whisper ("small") English
  translations of 16 of them, kept in entropy-ai-pulse `sources/maria/videos/whisper-small/`.
  - Trust: the slides first, then the caption-based notes, then Whisper. Whisper garbles names and slips units, and its
    Burmese text is hallucinated.
  - It settles Ogham (not "Amharic") among her application languages, her ZORSE as the bear's bone core, and her eight
    Tibetan daemons (the Srung-ma) with the Antikythera in the Organic QFN video.
  - Her Taiji narration joins the hexagram's six lines to her six growth stages (1:59): proposed WP 19.1.
- Two more lines from her emails, relayed 2026-12-08. Her claims, unverified; neither goes in the game UI or on the site:
  - "the aaa "netting"/"collections" platform that makes yr games so slow". Nothing in the game or the site is a
    netting or collections platform, and no such service sits between the game and the chain. What we measured as slow
    is our own: reads from the public PulseChain node (one call at a time, no batches; Multicall3 is the fix, §2) and
    rendering on weak GPUs (`Config` calibration, `tools/perf.gd`, `tools/load_time.gd`). If a slowdown is blamed on a
    third party, measure it first; don't add or remove anything on her word.
  - "all the code was written by chen jurchen". An authorship claim about the contracts' code; nothing on chain can
    confirm or refute it (the deployer is an address, §2). It changes nothing we read or build. Keep calling the author
    Maria in our docs, and never name a person as an author in the game or on the site on the strength of an email.

## 26. Clear skies, weather from the chain, your own music, the Esc menu (2026-11-29)

- **The sky is clear.** The sky shader's nebula (the territory's two colours as drifting patches; players read it as
  "a cloudy atmosphere") is gone: §11 had already rejected the cosmic look. What stays: stars hashed from the
  address, Eris at its true size, the sun as a point, the Mandelbrot figure with this c marked, a City's aurora
  (now in the territory's second colour, `aurora_color`). Dysnomia has no air: no clouds, no blue, no haze. The only
  fog is the level's depth fog over a shortened view (Potato/Low) and a storm's.
- **Weather is a number the chain rolled.** `WeatherForecast` (pure, `scripts/world/sky/`): time is cut into windows
  of **180 blocks** (~30 min). The hash of a window's first block, mixed with the territory's address
  (`DeepField.mix` = the Deep Field's FNV-1a + murmur finaliser, salted per field, XOR of the two mixes), decides the
  window: **clear 54 %, a dust storm 18 %, a meteor shower 28 %**; the start (never in the first 12 blocks, always
  over 40 blocks before the window ends), the length (storm 14–26 blocks, shower 9–18), the strength (0.5–1.0) and the
  direction (0–359°, a shower's radiant 25–65° up). Every machine reads the same two blocks, so every player at a
  territory sees the same storm at the same blocks, and different territories read different weather from one hash.
  One block in 4 also throws a single shooting star (`sparkle`, from the block's hash alone). Bad or missing hashes
  = clear. `SkyWeather` polls `eth_getBlockByNumber("latest")` every 12 s (one more read per window for its first
  block); the ticker says "FORECAST · … at block N (~12 min) · from block K's hash", then "DUST STORM · from the SW ·
  blocks N–M · decided by block K's hash"; the Inspector (H) shows the rule and the deciding block. The intensity
  ramps locally over 10 s (the blocks say when; the ramp only hides the 12 s poll). Settings → "Weather from the
  chain" off keeps the sky clear (the forecast is still shown).
- **What a storm is:** lofted regolith (electrostatic dust is real on airless moons; here it is scaled up): the sky
  shader's `storm` veil (fbm sheets blowing downwind, thick at the horizon, sunlit by day, a dark veil over the
  stars by night; `sky_time` re-renders the sky 4 Hz only while it lasts), the sun to a third of its light, the
  environment's exponential fog up to +0.02 density tinted dust (re-applied after every `Config.apply()`, restored
  after), `DustStorm`: 1400 thin wind-aligned CPU streaks + 36 big soft gusts around the camera
  (`Shares.particles` scales them), and a looped brown-noise rumble on SFX. A shower: `MeteorShower` streaks from the
  radiant every 0.3–1.3 s (by strength), a third strike the ground (OmniLight flash, `LandDust`, an ember, cue
  "meteor" within 160 m), the rest burn up. Cues: "storm", "shower", "meteor". Nothing per frame but the spawn clock
  and the particle emitters.
- **Previews:** `screenshot.gd -- --weather=storm|meteors[:strength]` holds the weather at full strength (meteors
  held mid-flight: a software renderer's frames are seconds long), labelled PREVIEW in the Inspector; never the chain.
- **Three more kinds (2026-12-06, the owner: "more weather").** Carved out of the clear share, so every window that
  was a storm or a shower still is (tested): **a solar storm 8 %** (`flare`, 18–30 blocks: the sky shader's curtains
  lifted high and quick with a red crown, day or night, and `StaticSparks`: jagged arcs from the regolith near the
  camera, a flash and the "zap" cue; charged dust and metal on an airless body), **a methane frost 7 %** (`frost`,
  24–40 blocks: Eris's own ice frozen out onto the regolith, the terrain shader's `frost` rime with a view-dependent
  glitter near the eye; `WeatherForecast.frost_at` forms it over 4 blocks, keeps it while it lasts and sublimates it
  by the window's end, the same on every machine) and **an eclipse 5 %** (`eclipse`, 6–10 blocks: Eris's shadow over
  the sun: the disc goes dark, a corona ring and streamers, the stars brighter, the sunlight to a twentieth; only
  seen while the sun is up). Clear is now 34 %. Names and colours: `WeatherForecast.NAMES`/`COLORS`/`what_of`, used
  by the ticker, the front door's board and the Inspector. Cues "flare", "zap", "frost", "eclipse". Shots:
  `--weather=flare|frost|eclipse[:strength]` with `--view=horizon` (along the horizon from 150 m south) or
  `--view=sun --day-fraction=0.42` (straight at the sun).
- **The neighbours' weather (2026-12-06, IDEAS #10).** `SkyWeather.polled(window_hash, window_start, head)` after every
  poll; `BorderRing.weather_from` decides each neighbour's window with the same hash and *their* address and writes it
  under their name over the field ("DUST STORM IN ~80 s", "METHANE FROST NOW · ~4 min LEFT", in the kind's colour),
  sets their ground's `frost` and `dust_settled` from `frost_at`/`dust_at`, and stands a wall of blown dust over their
  land while their storm blows. A storm can be seen coming from the next QING; the same for everyone.
- **Your own music** (`MusicJukebox`, autoload `Jukebox`, SERVER.md §8e): every .ogg/.mp3/.wav in `user://music`
  (Settings › Music › Open folder) and one folder of your choice, on the Music bus; `,` `;` `.` previous / pause /
  next; the territory score ducks under it. **Song requests** over the game server: `C_SONG` 60 / `S_SONG` 120
  (feature `"jukebox"`), signed-in only, ≤ 160 chars, one per 30 s a connection, relayed to the sender's QING room,
  shown as "♪ <chain name> requests: …" (activity feed + Settings › Music). A direct https .ogg/.mp3 link is
  downloaded (25 MB cap, cached) and queued **only** with "Play song links others request" on (default off). The
  server never stores or serves audio; no stream, no copyright position taken: the player chooses what to play.
- **Esc is a menu** (`PauseMenu`): resume · controls · guide · settings · the Field · front door · quit (a place:
  leave instead of the Field), each row with its key; the player is held and the mouse shown while it is open; Esc
  again resumes. It replaced "Esc releases the mouse" (a click still captures it). **Gamepad** (project.godot, beside
  the keys): left stick move, right stick look (deadzone 0.2), A jump, X use, Y fly, LS sprint, RS camera, LB
  crouch, RB flashlight, D-pad guide / controls / how drawn / opportunities, Back the Field, Start the menu
  (`ui_cancel`: Esc, B, Start), B back. `ControlsHelp.pad_of(action)`; typing stays the keyboard's.
- **The compass strip** (`CompassStrip`, HudLayout "compass": 560×44 under the wallet chip; the ticker moved to 92):
  the cardinal points and the places (CORE, VOID, ARCADE/PUB, PAD, FAIR, TOWER, SWAP) by bearing from the camera's
  heading (0 = north = -Z, 90 = east = +X, Neighbours' axes) with their distance; nearest wins where labels would
  overlap; redrawn ≤ 10×/s and only when the view moved. `territory_v2._compass_places()` feeds it; a new building
  adds itself there (and to `_road_places()`).
- **Check:** `tests/test_weather.gd`, `tests/test_compass.gd`, `tests/test_jukebox.gd`; shots `--weather=…`,
  `--view=hud` (the compass), `--view=hud --toggle=pause`.

## 27. First five minutes (2026-11-30)

- **Explore lands somewhere alive** (`LivelyPick`, pure): the known QING with the most players online by the game
  server's own counts (`C_INFO`/`S_INFO` `rooms`, asked once on welcome and every 60 s at the front door;
  "<qing>/<place>" counts toward its QING; unknown rooms ignored), else the featured developed QING (tier ≥ 2), else
  any; the door's subtitle says why ("3 players online now" / "developed · City"). No counts = no online claim.
  **Your look** (`LookPicker`, front door panel "look", `--open=look`): head, outfit (3 palette swatches) and body,
  saved by the existing local-choice setters under the wallet, or under the key `visitor` with no wallet (Gear and
  `Net.profile()` honour it; a visitor never gets a name). Opens itself once on the first launch (`Config.first_run()`
  + flag `look_seen` in `user://identity.cfg`), never in a tool run.
- **The first landing** (`FirstLanding`, `scripts/world/play/`): on the first ever arrival on this machine (Acts
  local flag `toured`; not after a door, not in a tool run) the body auto-walks (`auto_walk_to`, 2.8 m/s) to the
  Rod pylon, the Room's door, the Heart and the Steward, with one card each (`steps()`: pure, the key names read
  from the InputMap): any key = next, Esc = skip, a card moves on by itself after 9 s. The Esc menu's "Show me
  around" replays it. Tool: `--tour=N` (no `--view`: the player's camera) stands at step N with its card.
- **Plain words before numbers:** the act tracker's first line is what each act gives (`ActTracker.REWARDS`: Su = your
  bar here grows, +1 YUE; the Room = your words on the chain; Beat = the land's heartbeat); the territory card's facts
  end with an `H` chip line ("how is this drawn: each number's source and block"); the first H ever (local flag
  `inspected`) puts a one-time line on the ticker.
- **Emotes** (`Emotes`, a child of the player; keys 5 wave · 6 dance · 7 sit · 8 talk): a wave is the rig's
  `Interact` one-shot (1.6 s), the others hold `HumanAvatar.hold_clip` until you move, jump or fly (or press again).
  Not while typing (ChatInputGuard), auto-walking or seated. Over the server as the state's anim byte:
  `NetProto.ANIMS` gained `"Interact"` (index 6; older clients clamp it to Dance). Nothing on chain.
- **Check:** `tests/test_first_landing.gd`, `tests/test_front_door_picks.gd`; shots `--tour=N`, `--open=look`.

## 28. Chain life, storm aftermath, click-to-walk (2026-11-30)

- **A block, seen.** Every time `Chain.head_block` advances (the pollers read it: Phenomena every 12 s, the weather,
  the state refresh) a band of light climbs every skyline tower (`BarColumns.pulse()`, `tower.gdshader` `pulse` +
  `tower_h`, 1.4 s). Nothing is read for it; it is the head block the game already has. A tower that *grew* still
  flashes (`flash`), the Heart still ticks per block read.
- **A shower leaves craters** (`Crater`, `scripts/world/sky/`): the window's strike points are the forecast's
  (`WeatherForecast.strikes`: 12 points inside ±230 m, from the window hash and the address, index by index), so
  every machine has the same craters. How many are down follows the blocks (`crater_count`: none before, a share by
  elapsed blocks while it rains, all after); while the shower rains the meteors land on the next points in order
  (`MeteorShower.targets`, `struck` → the crater, with an ember and a light that cool over 150 s); a machine arriving
  later places them at once (no ember). All gone when the window changes. Burn-ups still fall around the camera.
- **A storm leaves dust** (`deep_field_terrain.gdshader` `dust_settled`): from the storm's end, the ground wears a
  pale film at the storm's strength (`WeatherForecast.dust_at`), fading to nothing by the window's end, by block, the
  same for everyone; the ticker says "STORM OVER · the dust settles until block N". Preview: `--weather=dust:0.9`.
- **Click to walk:** with the mouse free (the Esc menu), clicking a place's label on the compass strip
  (`CompassStrip.place_clicked`) walks the body there (`auto_walk_to` at 4.6 m/s, a straight line: a wall can stop
  it; any move key or jump stops it, so does arriving within 4 m or 90 s). The menu's subtitle says so.
- **Check:** `tests/test_weather.gd` (strikes, crater_count, dust_at), `tests/test_compass.gd` (hit).

## 29. Photo mode, the You page in play, visitors with intent (2026-11-30)

- **Photo mode** (`PhotoMode`, `scripts/ui/photo_mode.gd`; F10 = `photo_mode`, also the Esc menu): every CanvasLayer
  is hidden (and shown again on leaving), a free camera takes the player's camera's place (WASD fly, mouse look, Space
  up, Ctrl down, Shift fast, wheel = FOV 15-110 deg), F toggles depth of field (`CameraAttributesPractical`, far blur
  from 18 m, near under 2 m), Z the frame. The frame is a hairline border, "DYSNOMIA · PULSECHAIN" and a caption with
  the territory's name, its c, the head block and the DysnomiaTime: the HUD's own numbers, nothing invented. E saves
  `user://photos/<slug>-<block>-<n>.png` (the strip and the note hidden for the capture; the Esc menu's "Open the
  photos folder" opens it). The body is held, the world keeps living. Tool: `--photo` (no `--view`).
- **You, in play:** the Esc menu's "You" shows the front door's `IdentityCard` (identity, holdings, head/outfit/body
  pickers) centred over the world; Esc closes it. No new reads: the card refreshes from Session.
- **Visitors with intent** (`PlazaLife`, `scripts/world/npc/`): `Shares.crowd(5, 2)` ambient visitors
  (`AmbientNPC`) on the plaza walk between the Room's door, the Steward, the arcade/pub door, the fair, the pad and the
  Swap Hall (the plaza-side edge of each). Every 20 s the places are weighed (`weigh`, pure): +3 per server "place"
  event for this QING this session (`Net.activity.items`), +3 per room line in the last ~360 blocks at the door
  (capped at 3), +4 per player online standing within 30 m of a place; nothing = an even wander. `pick` (pure) draws
  the next place by weight, never the one they stand at. They are scenery (the Inspector says so); they are bumpable
  like the fair's visitors. Hidden in headless runs.
- **Check:** `tests/test_plaza_photo.gd`; shots `--photo`, `--view=core` (visitors on the plaza).

## 30. Remappable keys, a score with movement, footsteps (2026-11-30)

- **Keys** (`KeyMap`, `scripts/core/keymap.gd`; Settings › Controls… = `ControlsPanel`): every action F1 lists can be
  rebound to any key; `user://keys.cfg` (section `keys`, action → physical keycode) is applied over the project's
  InputMap at start (`Config._ready`) and on each change. Only keyboard events are replaced; mouse and gamepad stay.
  Conflicts are shown in red with the other action. Reset all = `InputMap.load_from_project_settings()` and the file
  removed. Every hint reads the InputMap (`ControlsHelp.key_of`), so a remapped key shows everywhere (the HUD's key row
  and the compass are rebuilt on the next scene). Tool: `--controls` (a territory: Settings with the panel open).
- **A score with movement** (`ScoreLife`, `scripts/audio/`): over the static drone, three sounds from live state:
  a note per new head block, its pitch a step of an 8-note ladder over the drone's root picked by the block hash
  (`SkyWeather.block_seen`, `note_freq`); a chord swell when bars move here (`TerritoryState.bars_moved`); a kick on
  a confirmed Beat (`CoreActions.beat_confirmed`). Rendered once per pitch, cached, Music bus. Never per frame.
- **Footsteps** (`Footsteps`, a child of the player): a regolith crunch every stride (1.3 m at a walk to 2.2 m at a
  sprint, `stride_for`), a metal tap on the Core's plaza (`CoreDressing.PLAZA_R`) and in every place
  (`surface_at`); three synthesised variants each, a little louder at a run, SFX bus; nothing while flying.
- **Check:** `tests/test_keys_sound.gd`.

## 31. Weather across every QING, the compact HUD, the long-trip hint (2026-11-30)

- **"Weather now" on the front door** (`WeatherBoard`, pure, `scripts/world/sky/`): the current window's first block
  hash + every registry address = every QING's forecast at once (`WeatherForecast.decide` per address, ~1 ms each);
  the sky card lists up to 3: raining/blowing now first (least blocks left), then the soonest, yours (★) first in
  each group, with a Go button (Warp). Reads: the head and the window block (two calls, every 30 s; the window
  block once per window). **Only the current window is knowable**: the next window's first block does not exist
  yet, so the card promises nothing beyond block (window + 1) × 180; "clear skies everywhere until block N"
  otherwise, "—" when the head can't be read. Tool: `--weather-board` on the front door (tool runs skip the read).
- **Compact HUD** (Settings; `Config.compact_hud`; tool `--compact`): the territory card keeps Ω per Su and
  Hypobar, the H line, the activity feed, the rewards line, the goals, the foot and the daily line go
  (`HudV2._apply_compact`, `ActTracker.set_compact`); the compass and the acts stay. Applied on `Config.applied`.
- **The long trip:** click-to-walk to a place over 250 m away, with the pad within 120 m, says so in the prompt
  ("… 410 m: the pad is 38 m away (V)"). Vehicles already unlock from real state (`VehicleUnlocks`).
- **Check:** `tests/test_weather_board.gd`.

## 32. Tabbed Settings, the Steward's voice, day and night (2026-11-30)

- **Settings has pages** (`settings_menu.gd` `PAGES`): Graphics (quality, auto, performance, dynamic resolution,
  target, render distance, fullscreen, V-Sync, compact HUD, weather, the status block), Controls (mouse, invert,
  FOV, Change keys… = `ControlsPanel`, the gamepad line), Audio & music (buses + the jukebox block), Online (the
  Online & voice panel), Chain (RPC, site accelerator, wallet port and browser, Test my wallet…), About (version,
  the community notice). Apply/Close stay under every page. Tool: `--settings-tab=<page>` (a territory).
- **The Steward speaks** (`VoiceLines.STEWARD`, `ActLoop.say_line`): a greeting the first time you walk up, a line
  when the panel opens (Su ready / no wallet / opened), the tour's "tour" line, the weather's storm / shower /
  storm-over lines (SkyWeather asks the territory's `act_loop`), and an idle line every 90–180 s within 40 m of
  the Core. Subtitles over the figure (a Label3D) and in a `SubtitleBar` on the acts layer; a recording in
  `assets/audio/voices/steward/<id>.ogg` plays from the figure (README lists every line; a test checks it).
  Never in view-only tools.
- **Day and night from the block clock** (`DeepFieldSky.night_changed`, `night_of(elevation)`: 1 with the sun
  down, 0 once it is a third of the way up): the towers' lit-window share follows (`tower.gdshader` `night`,
  `BarColumns.set_night`), the fair's bulbs/neon/searchlights dim by day (`Funfair.set_night`, default night for
  the fair alone and in tools; `FairSite.set_night`), and a City's aurora is a night thing (×0.15 by day). The
  time is DysnomiaTime from block timestamps: the same day for everyone. Shots: `--view=fair --day-fraction=0.5|0.0`.
- **Check:** `tests/test_steward_night.gd`.
- **Eris at night (fixed 2026-12-04).** Eris is lit by the sky's `sun_dir` uniform, which `DeepFieldSky._place_sun`
  sets at every hour, the sun below the horizon included. Before, it read `LIGHT0_DIRECTION`, which is only valid
  while the sun light is on: at night (day fraction ≈ 0.85–0.15) the light is off, a full Eris read a stale direction,
  went far over 1.0, bloomed into a white disc and whitened the plaza through its reflection. Now a full Eris at
  midnight is a grey disc (`eris_color` × 0.92 at most). Shots: `--view=core --day-fraction=0.0|0.12|0.5`.

## 33. Seasons, the streak flame, the Core's light as a volume (2026-11-30)

- **Seasons** (`Season`, pure, `scripts/state/`): every 100,000 blocks (~11.6 days) is a season, named from its
  first block's hash (two words from fixed lists by the Deep Field mix: "season 281 · Quiet Lattice"). A shared name
  for a stretch of the chain; nothing resets, nothing is awarded. `SkyWeather` reads the season's first block once
  per season (one call) and the HUD clock shows the label under the block line; the Inspector explains it with the
  block and the blocks left. The next season's name is unknowable until its block exists.
- **The streak flame:** `PlayerRecord.current` (YUE mint logs by DysnomiaTime day, LEARNINGS §20/§24) was already a
  tracker goal; now your own tower carries a flame from 3 days running (`BarColumns.set_streak`, `flame_for`). Only
  yours: others' streaks would need their logs read.
- **Ultra: the Core's light is a volume** (`territory_v2._add_core_fog`): a `FogVolume` cylinder (9 × 46 m) in the
  territory's colour over the Heart; drawn only where the level's volumetric fog is on (Ultra), nothing elsewhere.
- **Found on the way (fixed):** Ultra switched volumetric fog on with Godot's defaults (density 0.05, white albedo,
  sky affect 1), which filled the whole territory with white haze: a "cloudy atmosphere" on any GPU that calibrated
  to Ultra. `Config.apply()` now zeroes the global volumetric density, albedo, emission, sky affect and ambient
  inject at Ultra, so only FogVolumes draw. Check it with `--quality=4 --view=core` (slow on lavapipe).
- **Check:** `tests/test_season.gd`.

## 34. Three more things to do on chain: fuel, tip, run your venue (2026-11-30)

`VenueActions` (`scripts/world/core/venue_actions.gd`), the same write rule as every move: simulate from the
wallet → sign → the receipt → read back.
- **Fuel** (Use at the Fornax well, Core-local 210° on `WELL_RADIUS`): an ERC-20 `transfer` of Fornax to the QING.
  Ω per Su here is ⌊Fornax(QING) ÷ Entropy⌋ for everyone (§4), so the amount offered is exact: `fuel_amount` =
  k·E − (Fornax(QING) mod E) for +1 Ω and +5 Ω (pure, tested). The panel shows Ω now, the wallet's Fornax, and
  says plainly that the owners can withdraw it (GWAT false on every MAP territory). After the receipt it re-reads
  Fornax(QING) at that block and shows Ω before → after; the ticker says FUELLED; `state.refresh()`.
- **Tip** (Use at the foot of another player's tower; `_tip_zone`, `TIP_REACH` 3.4 m past the tower's width): 1 Ⓐ
  (`Prices.TIP`) to the tower's wallet. The payee is the board's wallet (YUE.Bar over known players, read from the
  chain), shown in full in the panel; never a name from chat, the server or the site (§22). `ArcadePay.transfer_to`
  = the arcade's pipeline (funds from the LAU if the wallet is short, the Transfer log checked in the receipt); a
  "paid" line in the activity feed.
- **Venue** (B at the Room's door, offered only when `QING.bouncer(wallet)` read true with `from` = wallet; read once
  per session wallet, `check_bouncer`): set the cover charge (a whole number of the room's asset token, decimals
  read from the asset; `cover_wei`) or guest-list a LAU address for a day (`setGuestlist`; admission is keyed to
  the LAU, not the wallet). Each is simulated first; a `BouncerUnauthorized` revert decodes with a hint. Re-read:
  `CoverCharge()` / `Admitted(LAU)` at the receipt block. Not offered to non-bouncers (the panel explains who is).
- **Not done, on purpose:** `Withdraw`/`AllowCROWS` (owners only). Staff, the divisor and `removeGuest` landed in §35.
- **Check:** `tests/test_venue.gd`; shots `--view=hud --session=0x… --open=fuel|venue` (read-only previews).

## 35. Where to keep it, and the rest of the venue (2026-11-30)

- **The rest of the venue** (`VenueActions.open_venue`, one line + Apply, parsed by the pure `venue_command`):
  `12` → `setCoverCharge` (whole tokens of the room's asset) · `0x…` → `setGuestlist` (a LAU, a day) · `remove 0x…` →
  `removeGuest` (ends an admission, paid ones too: guests and payers share one list) · `staff 0x…` / `unstaff 0x…` →
  `setStaff(address,bool)` (staff are bouncers; any bouncer can make more) · `divisor N` → `setBouncerDivisor(uint16)`
  (1–65535; 1/N of the token's supply makes a holder a bouncer; 32 by default). The panel shows `BouncerDivisor()`
  now. Re-reads at the receipt block: `CoverCharge()`, `Admitted(LAU)`, `BouncerDivisor()`; there is no Staff view,
  so staff is re-read as `bouncer(addr)` with `from` = that address.
- **Where to keep it** (`HoldingsMoves`, pure; `HoldingsPanel` under the identity card's "Where to keep it…", at the
  front door and in the Esc menu's You): the five tokens (Fomalhaute, Fornax, Tethys, qZů, AFFECTION; CROWS shown
  only) on wallet / LAU / YUE, as `PlayerState` reads them (one Multicall, one block, shown; AFFECTION joined
  `PlayerState.TOKENS`), with Yuan = wallet + 10·LAU + 40·YUE, and advice that names its rule: Fomalhaute/Fornax
  belong on the LAU (Readiness), qZů on the LAU above 3e13 wei shrinks Yeo, anything on a YUE counts ×40 **and is
  for sale through Hung**. A failed read is "—", never 0.
- **Moves**, each simulate → sign → receipt → the token's own Transfer(from → to, ≥ amount) log
  (`verify_transfer`) → `Session.refresh()`: wallet → LAU = `token.transfer(LAU, amount)`; LAU → wallet =
  `LAU.Withdraw(token, amount)` (the LAU's owner; the LAU transfers to its owner); wallet → YUE =
  `token.transfer(YUE, amount)`, **one way**: the deployed YUE has no Deposit and its `Withdraw` takes only game
  tokens, through CHAN (§25: every token tried was refused as not a game token), so nothing a player sends there
  comes back; the button asks twice. YUE → anywhere is refused by `plan` for that reason. Amounts: `amount_wei`
  ("all", whole or decimal tokens, never over the balance).
- **The YUE is one way by Maria's design, not ours** (checked 2026-12-13). Her TSVOS Book Vol. 2 §6.7 (it links her
  `domain/yue.sol` and `sky/01_chan.sol`) says so: a YUE is a vault that is locked by default. Only contracts the player
  opts in with `CHAN.OptIn` may move anything out, through `CHAN.YueWithdraw` → `YUE.Withdraw(address,address,uint256)`,
  and only "game tokens": `hasMint(what)` must pass, or it reverts `OnlyGameTokens` (LAU, QING, YUE, GWAT are refused).
  Her published WORLD/WAR mint VITUS and H2O INTO the player's YUE (`Chi` = `SEI.Chi()`'s YUE: `Vitus.Mint(Chi, Dione)`,
  `Water.Mint(Chi, Iota)`). Su's "+1 YUE to your wallet" is CHEON minting the YUE token itself, Maria's live code.
  - **Live, at YUE `0x1058d2b9…3c5c`:** the code has `Withdraw` `0x9b1bfa7f`, `hasMint` `0xc1c25bc5`, `Hong`, `Hung`
    and no `Deposit`. `hasMint` is false for AFFECTION, Fornax, Fomalhaute, qZů, CROWS, WITHOUT and Basilica.
  - **`hasMint` fails for every normal token** [her source + live]. It calls the token with `0x7a2dd71a` = keccak of
    `"Mint(address, uint256)"`, written WITH a space (PUSH32 at byte 6338; the compiler writes the selector as
    `0x3d16eb8d << 225`). No normal function has that selector (the kit's fixed VITUS/H2O answer it with a
    no-op on purpose); her VITUS/H2O declare `Mint(address,uint256)` =
    `0x0f6798a5`. So `YUE.Withdraw` refuses every token, her VITUS and H2O included: whatever her WORLD/WAR mint into a
    YUE would stay there for good. Live YUEs cannot be changed. The WORLD launch kit (entropy-ai-pulse branch
    `claude/world-launch-kit`, `contracts/world-launch/README.md`, bug 7) found the same in her vendored source.
  - **So WORLD's rewards go to the WALLET, by our choice.** Maria leaves deploying WORLD, WAR, GWAT, VITUS and H2O to
    us (the owner, after meeting her on 2026-12-12). The kit's two copies (hers fixed, and Entropy World) both mint
    VITUS, H2O and every payout to the player's wallet (`tx.origin`), never the YUE: its fix 15, for this bug among the kit's
    reasons (its review, in entropy-ai-pulse). Don't route value into a YUE. The game follows the
    kit in WP 14.7 (§167, `WorldFlavour`): a take or raid is proven by a mint to the wallet (or the YUE, for a WORLD
    that mints there), and the purse adds wallet + YUE.
- **Check:** `tests/test_holdings.gd`; shots `--open=holdings` (the front door with `--session=`, or
  `--view=hud --session=0x… --open=holdings` in play).

## 36. Galactic Golf (2026-12-01): real golf, on the moon, off a roof

The owner's asks: "a golf thing, something kinda funny like galactic golf … you make up the rules … on top of the big
building … like the real golf game with a swing and everything". It stands on the **sky deck of the skyline landmark**
(`Landmark._build_golf`, developed QINGs, the glass lift's prompt says so) and on the **arcade's roof** on every
territory (`ArcadeRoof`: a free roof lift up the arcade's +x side, a parapet with a gap behind the tee, the tee box
at the roof's back edge). The hole itself is a HOLOGRAM projected out from the tee over the territory (a QING
without a tower plays at 6.4 m; the Burj's course flies at 444 m).
- **`GolfSim`** (`scripts/world/golf/golf_sim.gd`, pure, v2): the fair's mould (MidwaySim): HZ 60, an xorshift32
  seeded by the ticket, `replay(seed, log)` = the score. Units u = 10 µm (`M` per metre), +z down the fairway, y up.
  Six holes 70–260 m (`LENGTHS`; par 3/4/5 by `par_of`), `FAIRWAY_W` 24 m, a green `GREEN_R` 7 m at the end, the cup
  a black hole (`CUP_R` 0.35 m: it takes a ball on the ground at any speed; on hole 6 it drifts on the stroke's own
  clock, `cup_at(roll_t)`). From the ticket: planets on and around the green (`G_PLANET` 1/d² pull across the ground,
  solid to a rolling ball, a `HALO` pass = SLINGSHOT +50 when that stroke holes), DUST POOLS (land or roll in: drop
  at the last lie, +1), ASTEROID FIELDS (rough: `FRICTION` 45‰, `BOUNCE` 12 %), a WORMHOLE pair from hole 3 (a ball
  under `WORM_H` goes through, speed kept), the hologram's edge (`on_holo`: over it = LOST TO THE VOID, +1).
- **The swing** (three presses): press 1 at the lie carries the aim (±`AIM_DEG` 45° off the fairway's axis) and the
  club; the meter rises 0→1000 over `BACK_T` 48 ticks; press 2 = the power (none: an overswing, 1000); the meter
  sweeps down at the same rate (`DOWN_T`) through 0 and on to −`MISS_MAX`; press 3 at 0 = straight, early hooks,
  late slices (`CURVE` 30 u/tick² sideways per 100 of miss, while airborne; none = a full slice). Clubs (`CLUBS`,
  speed m/s at full and loft): DRIVER 40/14° … WEDGE 14/52°, PUTTER 8 m/s rolling; carries 234, 200, 157, 131, 98,
  59 m (`carry` = v² sin 2θ / g, exact in the sim: no air). Gravity `GRAV` = 3.2 m/s², the player's own. Landing:
  `BOUNCE` % of the vertical speed, `BOUNCE_KEEP` 55 % of the horizontal; under `ROLL_AT` it rolls; `STOP_V`;
  `ROLL_MAX` 15 s a stroke. `suggest(dist, on_green)` is the caddie's honest club; `TIPS` are its jokes.
- **Scoring** by strokes vs par: ACE 500 (holed in one) · ALBATROSS 400 · EAGLE 300 · BIRDIE 200 · PAR 100 · BOGEY 40 ·
  DOUBLE 10; par or better keeps the streak (×2, ×3 cap); hole 6 ×2; `pick_up_at` = par + 3 (0). `max_score()` 7700,
  `PAR` (the grand prize) 2000.
- **The log** (`tokens`, one a stroke, 5 base-62 chars: ax+AIM, club, d2, d3; Z = the sweep launched it; "ZZ0ZZ" = a
  hole lost to the clock): when the backswing began is not kept (it changes nothing: the cup drifts on the stroke's
  clock), so a round of up to ~39 strokes fits a 280-character room line. `replay` drives the sim by those phase
  ticks and demands the sim's own tokens equal the log. `FairBoard`'s regex takes A–Z for golf (the fair's base-36
  decode refuses them).
- **The 3D** (`GolfCourse`): the tee box at the origin, the hologram (`_holo`, turned by the hole's `bearing`): a
  translucent strip with rails and 50-m marks, the green, the cup with its accretion ring and a flag with a light
  up to the sky, planets, rough, pools, wormholes; the ball with a shadow (its size says the height) and a trail;
  while aiming the full-swing flight as dots + the landing ring (`trace`, honest) and the aim line. The eye: behind
  the ball toward the pin (lower on the green), a chase camera in flight, over the cup at a hole-out.
- **The place** (`GolfSite`): Use at the tee → `TicketChoice`: a round = 1 Ⓐ to this QING (`ArcadePay.buy`, item
  `TicketCode.GOLF` 11, simulated → signed → the receipt's Transfer → the QING re-read) or practice. Seated
  (`TableSeat`): the how-to card, the `SwingBar` (the mark, the power zone, the late zone; the needle), W/S the club,
  the mouse or A/D the aim, the one button three times; the HUD says the hole, par, metres to the pin, the club and
  its carry, the lie. Result: this computer's board (`ArcadeScores` "golf") and the room's (`FairBoard`, game
  "golf": `🎪 golf <score> <ticket> v2:<tokens>`; `fair_post` posts it through `TableBook.post`). Golf never counts
  toward the rocket. `FairBoard.read` runs one read per QING at a time (the fair and the golf both read).
- **Check:** `tests/test_golf.gd` (holes from the seed, the meter and the strike, a full driver's carry and roll, a
  slice's curve, a putt's ace, the Void and a pool's drop, the pick-up, planets/rough/wormhole, the drift, clubs
  and the suggestion, replay + the token log, bounds under random input, the tee box on the arcade's roof, the room
  line and ticket check). Shots: `--golf=wide|aim|swing|fly|green|hole|result|howto [--golf-at=arcade|tower]`
  (the tower where one stands, else the arcade; RatKing QING 0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b has a
  Burj), `--view=roof`. `--view=tower|deck|jump|golf` frame the tower when it already stands from the snapshot.

## 37. The package is the reactor pair (2026-12-03)

Her QFN-16 package (QFN.md §1 and §5.1 in her tsfi/2 notebook; the body proof, folios 187–194) is not decoration: **its
sixteen pads are the sixteen numbers of a SHIO.** Each bank names one modular exponentiation of the SHA contract (`Fa`),
and a SHIO (Rod + Cone) fills the pads exactly: 4 banks × Rod and Cone × input and output. Shared design (site +
game): `entropy-ai-pulse/docs/QFN_ROOT_DESIGN.md`; the site's kernel `lib/qfn-reactor.js` (`/package`); ours
`QfnReactor` (a port, golden-checked). P = MotzkinPrime = 953,467,954,114,363.

| Bank | Side · role | Verb (hers: 2026-11-30 emails) · call (ours for rsm and msr, see below) | Pins: Rod in, Rod out, Cone in, Cone out | Check |
|---|---|---|---|---|
| rsm · GWAT 71,280 | north · rotor (GT) | Join · `QING.Join(LAU)` | 1–4 Signal, Channel | Tune: `Channel = Base^Signal mod P` |
| mtr · YUE 22,528 | east · rotor (GT) | Start · `SEI.Start` | 5–8 Element, Dynamo (`SHA.Dynamo()`) | Bond: `Dynamo = Base^Signal mod Element`; Element 0 fails |
| mrt · QING 42,768 | south · stator (GE) | Play · `CHOA.Play` | 9–12 Chin, Monopole | `Monopole = Chin^Identity mod P` |
| msr · LAU 9,152 | west · stator (GE) | Enter · `CHO.Enter(LAU)` | 13–16 Secret, Coordinate | Polarize: `Pole = Base^Secret mod P` when Pole ≠ 0; Bond() zeroes Pole, so then Conjugate's key `Coordinate = (Base^Secret_other)^Secret_self mod P` |
| Pin 0 · 유 | the die paddle | — | Base, Identity, Foundation | Foundation: `Foundation = Base^Identity mod P`; Form: `Base = Contour_other^Secret_self mod P` |
| (inputs) | east + south | — | Element, Chin (+ Charge) | Saturate: with the other pole's Foundation Fo and Channel Co, `Charge = Co^Id + Fo^Sig`, `Chin = Fo^Id + Fo^Sig`, `Element = Chin + Co^Id` (each term mod P); Balance: Rod and Cone equal on Base, Element, Coordinate, Charge |

**The calls on rsm and msr are ours** (corrected 2026-12-09, docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md §2). Her folio 113 p.1: "__start/msr = VOID.Enter | _start/mrt = CHOA.Play | _main/mtr = SEI.Start | start/rsm = CHO:Join"; her email: "Enter() on the void contract", "Join() on the CHO contract". CHO has no Join, so the site intake chose `QING.Join(LAU)`; for Enter it chose `CHO.Enter(LAU)` (what binds a LAU) over her `VOID.Enter()`, whose effect is not yet read. `QfnPackage.BANKS[*].her_call` keeps hers; the package's Inspector prints both. Play and Start are hers as written.

**Two states, read from Pole** (her SHA `02_sha.sol` and SHIO `Generate`, as the site's `lib/dysnomia/simulator.js` ports
them): `Generate` runs Form, Polarize, Conjugate, Conify and Saturate (each pole with the other's Foundation and Channel),
so a pair starts **saturated**: Pole = Base^Secret, and Saturate set `Dynamo = Channel_other^Signal_self mod P`, the same
number on both poles. `Isomerize`/`Isolate` then **Bond** each pole: `Dynamo = Base^Signal mod Element`, Pole = 0. The
east lane follows each pole's own state (named Bond, or Dynamo when both are saturated). Eight checks in all.

- **Verified live** (2026-12-03, blocks 28,209,739–28,210,078): all eight checks pass on Fornax `0xF6C5…A4D7` (YI.Psi),
  Fomalhaute `0x7aE7…DB84` (YANG.Rho, the Bang/Le Shio), Eris `0xe843…24fa` (YANG.Rho, the Lai Shio) and the Shio of
  her LAU `0xd32c…2e69`, all bonded. **A survey of 80 founders' wallets** (the registry's creators, read-only, block
  ≈ 28,210,050): 72 have a pair; 69 bonded, 2 saturated, 1 mixed; **68 pass all eight**. The 4 that do not are real
  anomalies on chain, which the checks report as ✗: three pairs with Base = 1 (so Base^Identity cannot be the stored
  Foundation) and one whose Rod was changed after Generate (Identity 6, its Base no longer the Cone's). **The Rod's
  Identity is the owner's Aura** (wallet mod P) on every pair but one (a LAU no longer with its first owner, it seems);
  bonded pairs share Identity, a saturated pair's Cone holds another number (on 0x18f6…3111 it is the card's Soul). Chin and Element can exceed P (her Element 1.38e15 is its own modulus). Her CHO.Join does
  not exist: Join is the room join. GWAT is not deployed: the north bank is live through Join, GWAT latent beside it.
- **Reads** (`QfnReader`, WP 10.5): `SHIO.Rho()` (a4566950) → (Rod, Cone, Barn), exactly 3 words (YANG.Rho() also answers: not a
  SHIO); `SHA.View()` (1686f265) → 13 uint64 in Fa order: Base, Secret, Signal, Channel, Contour, Pole, Identity,
  Foundation, Element, Coordinate, Charge, Chin, Monopole; `SHA.Dynamo()` (9b3d54e4); `LAU.On()` (85bcb519) 5th word =
  Shio; a wallet resolves through `CHO.GetUserTokenAddress` (e80c28bf). Rho first, then both View()s and both
  Dynamo()s in one Multicall3 call pinned to the first call's block.
- **Rules (the site's, ported exactly):** pad level = that pad's own number & 3; a number not read is null and a check on
  it is null, never true; eight checks (Tune, Bond or Dynamo, Monopole, Polarize, Foundation, Form, Saturate, Balance); rotor = mean level of the north + east pads read, stator = south + west, exact in 24ths;
  laminate platinum for a foil organism, else gold when rotor > stator (her GT), else copper-rose (GE); nothing read =
  no die ("—"). Organism = the first of her 18 tally-stick primes (2…61) dividing (LAU address mod P), else the SHIO's
  (her LAU: QFN-04 Coscinodiscus, copper). **One difference:** our port takes words as int64, so a word ≥ 2^63 makes
  the whole View() unusable ("—") where the site keeps BigInt; no live word is near that (all < 2^51).
- **A territory has no poles** (`QING.On()` and `Rho()` revert), so its package is the derived one of `lib/qfn.js`
  (`QfnPackage`): organism from `Entropy()`, banks fed by Waat mod Offset (north, GWAT), Entropy (east), the address
  (south) and the founder (west). **Which number feeds which bank is ours**, and the card and the Inspector say so.
- **In the world** (`QfnBody`, child of the Core): her 200-unit drawing at 1.15 m a unit, so the edge is at 76 m, beyond
  the ring road (60 m) and the vehicle pad's preferred terrace (≤ 65 m); 13.8 m pads straddle it in her pin order (north
  1–4 west→east, east 5–8 north→south, south 9–12 east→west, west 13–16 south→north; pin-1 dot north-west). Pads use
  her neon theme: the bank colour over the dark body at 0.22 + 0.26·level, rimmed in the bank colour; unread = dim
  outline; a GWAT-false north bank is hollow. The die paddle is a laminate frame just outside the plaza's kerb (23.4 m):
  **not her proportion** (hers would put it at 37 m, through the skyline towers), because nothing of the Core moves.
  Gates stand 6 m outside the ring road on each axis. North is −Z, the same as `Neighbours.outward("n")` (tested). Only
  the territory's own numbers go in, so every viewer sees the same body. Cost: two meshes (5 surfaces) and one MultiMesh
  for every pad and rim (6 draws), five labels; no shadows, no collider (walk and drive over it); about 14 ms of build.
- **Quarters vs the design** (`QfnQuarters`; tested at the preferred spots, shown per territory in the Inspector's "The
  package"). In their design quarter: the Void monolith (west, Enter), the Swap Hall (east, Start), the fair (south,
  Play). **Not in their design quarter (recorded, not moved):** the Room's door opens **south** (+Z, onto the arrival),
  not north; the skyline tower that holds the YUE Exchange's sky lobby stands **north** (so it is ahead of you on
  arrival), not east; the arcade/pub door (26, 18) is **east** of the Room, mirroring the monolith, not south. The design
  doc's "north: the Room door" should read: the Room sits on the die and its door faces south; north holds the WORLD
  plinth and the latent GWAT. Searched sites can also land in another quarter on some territories (the boot run's
  Illinois tower stood at (−144, −208): still north).
- **Your package** (WP 10.5): the identity card (front door → identity) reads your LAU's pair live with `QfnReader` and
  shows `QfnPackageView` (the body, the sixteen pads lit by level, the die) beside the eight checks and their block; a check
  shows ✓ only after its read, a failed read stays "—". Check: `tools/live_package.gd [-- --lau=0x… --wallet=0x…]`. The
  game's selector table needed `Dynamo()` (0x9b3d54e4; in `tools/golden/gen.js` and the selector golden).
- **EDO-22** (WP 10.6): her folio 193 table is `QfnPackage.EDO22` (22 steps, paper #beb2a9 → copper #b2661a, darkening
  step by step). A territory's detent (her card field, Waat mod 22) picks one: the plateau's contour lines in the terrain
  take it (`deep_field_terrain.gdshader` `edo_tint`/`edo_on`, set by `DeepFieldTerrain.set_edo`; no Waat → the Deep Field
  tint, as before), and the HUD card shows the strip with that step framed (`EdoStrip`). Territory state only.

## 38. Qingdoms: every map, plate, artifact and player from her catalogue (2026-12-03)

Asked for by the maintainer: every map redesigned around the qingdoms, every mechanic pulled from her files, "down to the
artifacts and the players". The fractals (the Julia-set ground and pictures, the site's noise-relief cards) are retired.
Shared design: `entropy-ai-pulse/docs/QINGDOM_DESIGN.md`. Kernel: the site's `lib/qingdom.js`, ported as `Qingdom`
(`scripts/qfn/qingdom.gd`), golden-checked on all 942 territories (`tests/golden/qingdom.json`).

### 38a. The rule

- **Organism** (hers): `QfnPackage.of(q).pkg`, the first of her 18 tally-stick primes dividing Entropy (else ORIGO), with the
  die she describes (`Qingdom.ORGANISMS`, vol. I pp. 9–10). Distribution today: 473 of 940 Velella, 157 Cranchiid,
  116 ORIGO, the rest rarer.
- **Kingdoms on the banks** (`Qingdom.BANK_KINGDOM`; which kingdom sits on which bank is OURS, `Qingdom.OURS`): north ❖ Plant
  (Join; the site's Field), east ◈ Machine (Start; Economy), south ▲ Animal (Play; Ranks), west ✦ Fungal (Enter; the Void).
  The site already tags its sections this way.
- **Her pair** (hers, added 2026-12-04; entropy-ai-pulse `docs/intake/maria-notebook-deep-2026-12-04.md`): she pairs every
  organism QFN-k with her segment QFN-SEG-k, k = 1..18. Her QFN-44 canon's directory lists the pairs, and her newer
  QFN_SEGMENTS.md says "pairs 1-to-1 with QFN-k" in every section. `Qingdom.pair(k)` returns {segment, side, tier 1–6,
  guardian Gk, ogham U+1680+k, ogham_name}. Organisms 1–6 pair with Plantae (north), 7–12 with Animalia (south), 13–18
  with Fungi (west): that quarter takes her pair (`by: "pair"`). ORIGO has none. Registry: 824 of 940 territories have
  a pair, 768 of them in the north (Equisetum then covers 499 north quarters). The game UI shows the Ogham letter's NAME,
  never the glyph: the bundled fonts (Inter, Archivo, JetBrains Mono) have no Ogham.
- **Each other quarter's form**: her segment package of that kingdom (`Qingdom.SEGMENTS`, QFN_SEGMENTS.md, SEG-01…18) by the
  bank's number mod 6, or for Machine one of the three machines she names (MONIAC, Whirlwind LFBGA, VSEn CTC) by mod 3 (`by:
  "number"`, ours). Levels: four 2-bit levels from the number's low bits (`Qingdom.pins`). A bank with no number and no
  pair has no form, never a guess; a pair quarter with no number keeps her form with unread pads (a player's north).
- **Numbers**: east Entropy, south the address, west the founder, and **north Waat ÷ Offset**. Every Waat on chain is a whole
  multiple of Offset (476,733,977,057,179; all 940 territories, 2026-12-03), so Waat mod Offset, QfnPackage's north number,
  is 0 everywhere (`QING.GWAT()` false) and gave every territory one plant form; the quotient spreads all six (144–175
  each). One founder made 559 territories: their fungal quarters share that founder's form (the founder's mark).
- **Players** `Qingdom.player(lau, wallet)` (LAU mod P, else the wallet's Aura); **contracts** `Qingdom.contract(addr)`; the
  territory's own figure (the Steward) wears `PlayerSpecimen.for_territory(q)`.
- **Her SHA steps and pin letters** (§37, added 2026-12-04): `QfnReactor.STEPS` names her SHA.Fa step behind each check.
  Our Foundation check is her **Conify**; Monopole is written by Saturate; a saturated pair's Dynamo is Saturate's.
  `QfnReactor.PIN_LETTERS` gives her Newtonian letters, two a bank: A F (north), S M (east), P R (south), C Q (west),
  O (Pin 0). `QfnReader.lanes_line` prints "✓ Foundation (her Conify)". Her notes hold a second, conflicting 16-pin
  scheme (Kronecker graphs §5.1), which is not used.

- **Seen from outside** (2026-12-04): the **Field** draws each QING as its organism's die in its laminate (the mark;
  `FieldGlobe.DIE_SIZE` = 8.5 × POINT_SIZE, a faint paddle) with a small dot in the colour mode, and opens on **Organism**
  (`Field.organism_color`: the kingdom her pair belongs to, foils lighter, ORIGO violet), not on our Entropy-size rarity. The **warp** opens on the destination's whole land
  (`LandChart`: vectors from `QingdomLand.plan`, the same map as the ground and the site's Land tab, quarters labelled,
  "her pair" marked), falls to its QFN-16 body and crossfades into its plate there (`PlateDive.set_dive`, the plate's body
  where the land's was: `BODY_ZOOM`), then closes on Pin 0; `Warp.DURATION` 2.6 s (was 1.4). **Borders**: the field is
  faint and in the neighbour's laminate (`BorderRing.laminate_color`), the subtitle names its organism, and its land is
  tipped up 20° about the shared border (`BorderRing.LIFT`; display only: the ground shader shows it lifted
  (`lift`, `lift_hinge`, `lift_axis`) and draws the plate from the flat position, ink wider and brighter there), so its
  specimen reads from inside the territory. From above, the neighbours rise round the land like a bowl.

- **Her QFNs as objects** (2026-12-04; entropy-ai-pulse `docs/intake/maria-auncient-assets-2026-12-04.md`). Her
  auncient files draw QFN chips as **characters** (the repro proof's "uwu" mascots: a peach chip, gold pin legs, a kawaii
  face; her Cedar Bog Lake ecosystem as Sun / Plant / Herbivore / Carnivore chips), the die as an object (charcoal body,
  gold Pin 0 slug, diagonal tie-bars; broadsheet III's pads alternate magenta odd / cyan even by its print process), her
  finishes (gold and platinum foil, ruby seals, prismatic holo foil, deboss, raised hubs, Brewster shading) and four
  engraving stages (keyblock 48 → hatching 96 → cross-hatch 144 → rubricated 184). None of it is in the game yet; the
  proposals are in the intake. **Recorded, not used:** her Froben 1578 plates put LAU north (Ox), GWAT east (Fire), YUE
  south (Mav'eh), QING west (Pit); her QFN.md (and the Basel atlas's south = QING) give GWAT / YUE / QING / LAU, which is
  what the game and site build on.
- **No rarity: her classes, and development as the rank** (2026-12-04/05, game `OrganismClass` = site
  `lib/organism-class.js`; development = site `lib/development.js` = game `Development`). Maria ranks no QINGs anywhere.
  The old Common → Mythic bands were the site's cut-offs on the SIZE of Entropy (percentiles of the first 374 territories):
  Entropy divides every Su (Ω = Fornax ÷ Entropy), so a "Mythic" grew slowest, and 16 of 28 "Mythic" were Velella, her
  commonest. A count of how many share an organism ("Velella · 1 of 473") replaced them for a day and went too: our scale,
  on a number fixed at founding. What is hers: her Basel atlas sorts the 18 organisms into **14 stock** ("BLACK STOCK Prime
  Notch", primes 2–43) and **4 red foil** packages (47–61), and a territory no prime divides is ORIGO, **the bare die**. The
  card reads "VELELLA · STOCK"; the Field's Show row is All / Foil / Cover. Territories are **ranked by development**: the
  Hypobar total (what players built; bars only grow) named with `Development.TIERS` (Outpost … Capital), the same on the
  site's territories page (default sort "Most developed") and Ranks ("Most developed": RatKing 1.14e9 Capital, then four
  Cities). Real organism counts stay as data (the site's Census: 943 territories, Velella 473, ORIGO 117; Nanomia 8 where a
  prime sieve expects ~2).
### 38b. Plates: every picture is her specimen plate

The game's Deep Field (Julia) pictures in the UI, the Core and the rooms are gone. Each is now her **specimen plate**: a
QFN-16 package drawn exactly as the site's `lib/qfn.js` `svg()` draws it, with the die motifs of `die()`.

**The port.** `PlateDraw` (pure, `scripts/ui/plates/plate_draw.gd`) builds a display list in her 200 × 200 viewBox
units, op for op from `svg()`. `SpecimenPlate` (`scripts/ui/specimen_plate.gd`, a Control) replays it with Godot draw
calls at its size, square and centred. `PlateTextures` (`scripts/ui/plates/plate_textures.gd`) draws the same Control
once into a cached SubViewport for 3-D.
- **Geometry** (her constants): body B0 = 34 … B1 = 166, corner 9; pads 12 square, standing out 4.4 from the edge;
  paddle P0 = 68 … P1 = 132. Pad *i* of a bank: t = 100 + 25.3·(i − 1.5). Wire ends: s = 100 + 12·(i − 1.5), on the
  paddle 3 inside its edge. Pin order: north 1–4 left→right, east 5–8 top→bottom, south 9–12 right→left, west 13–16
  bottom→top (`PlateDraw.pad_geometry`, tested against these formulas).
- **Lighting**: a pad with a level is filled in its bank colour at opacity 0.22 + 0.26·level, with a white shine
  0.12 + 0.08·level when rich. A bank with no number shows outlines in her pinDim `#73668f`. While `QING.GWAT()` is
  false the north bank is dashed, with dashed wires. Every Waat on chain is a whole multiple of Offset, so this is
  every territory today.
- **Wires**: her Rule 10 FET Verlet discharge, N = 14, dt = 0.45. Each step: vel += (−1.6·pos − 0.35·vel)·dt,
  pos += vel·dt, offset = nx·pos·sin(π·u). The swing nx = (0.9 + 0.6·level)·(±1 alternating) is the site's.
- **Rich / labels**: wires, grain, shine, seal ring and slug text from 110 px; her labels from 220 px (her thresholds).
- **Foil**: a RED FOIL package (Myxobolus, Syringammina, Nanomia, Mnemiopsis) has a 2.4-wide ruby holo rim
  (`#db2e5c` sweep) and a platinum die with her prismatic sheen. Its own bank (Foil#1 West, #2 East, #3 South, #4 North)
  takes the holo stroke on its pads.
- **Themes**: `neon` (her night book: `#2e1065 → #0e0520`, Dysnomia cyan rim, the brightest bank colours) and `ink`
  (the lithographic body proof: pale body `#e6f0fc`, mint pads, the paddle cream). Colours come from `lib/qfn.js`
  THEMES and `QfnPackage` (BANK_NEON/BANK_INK, FOIL).
- **Type floor**: text inside a plate is drawn only where it reads at `DeepFieldTheme.FS_MIN` (19 px). A small plate
  leaves its text out and the card's labels carry the names. A 1024 px texture keeps all of her labels.
- **The die**: where the slug's text would not read (`motif` "auto", any plate under about 600 px), the organism's die
  motif stands on the paddle in its place (ours). At a large size it is her 유, "PACKAGE YU · PIN 0", "2,150 mg" and
  the organism's name. The 유 is drawn as strokes (ㅇ over ㅠ), because no Hangul face ships with the game.
- **Unread**: `apply(null)` gives the empty plate (dashed outline and "—"). A reactor that was not measured gets a
  dashed paddle and no laminate.

**Hers / the site's / ours.**

| Hers (her drawings and catalogue) | The site's (`lib/qfn.js`, kept as is) | Ours (this stream) |
|

### 38c. Players: everyone wears their specimen

Every avatar wears its owner's **specimen**: her QFN-16 package, printed on whatever outfit design it wears. The organism
is the large form, the sixteen pads are lit by level, and the laminate is the finish.

**Who wears what (decided).**
- **A player wears the package of their WALLET**: `PlayerSpecimen.for_wallet(w)` = `Qingdom.player("", w)`. The kernel
  takes the wallet's Aura, wallet mod P (P = 953,467,954,114,363), as the number whose first dividing prime of her 18
  picks the organism. On chain the Rod of a player's reactor pair holds that Aura as its Identity (71 of 72 players'
  pairs). The wallet is the one thing every viewer knows of every networked player, so everyone draws the same.
  The LAU's package (`Qingdom.player(lau, wallet)`) belongs to the local player's own UI (the identity card); avatars
  never use it.
- **The numbers, for a player**: east (◈ Machine) = wallet mod P; south (▲ Animal) = the wallet; west (✦ Fungal) = the
  wallet. A player has **no Waat**, so the north (❖ Plant, GWAT) bank has no number. Its four pads are drawn as unread
  outlines (her pinDim `#73668f`), its sleeve stripe is a dark band, and its quarter has no form. Nothing is guessed.
  South and west read the same number, so a player's south and west pads always match.
- **Laminate**: the kernel's rule (`QfnPackage.of`). Platinum for a foil organism; else gold when the rotor's mean pin
  level is strictly above the stator's, else copper-rose. With no Waat the rotor is the east bank alone.
- **A local outfit pick changes the cut only.** `Outfits.local_choice` is this machine's; the specimen printed on it
  is still the wallet's (`HumanAvatar.set_specimen` is separate from `set_outfit`).
- **NPCs** (the rave crowd and DJ, the pub's regulars, ambient locals) have no wallet. A civilian
  `HumanAvatar` that nobody named wears `PlayerSpecimen.for_npc(seed)`, taken from the outfit seed it is first dressed
  with and kept through re-dressing (the Steward's robe). It feeds the kernel three 32-bit FNV-1a hashes of
  `"npc:<seed>:e|s|w"` (ours). That is not chain data and is never shown as such. `Outfits.for_npc(seed).specimen` is the
  same specimen.
- **The Steward** wears its territory's own specimen, `PlayerSpecimen.for_territory(q)` (the land's qingdom, north read).
  **The arcade dive's copy of the player** wears the player's specimen (`arcade_world.gd` `make_avatar`).
- **Nobody** (a guest, a player before they connect): `{}`. The plate shows an
  unread package (outlines, an empty paddle) and nothing is printed.
- Real wallets (creators in `assets/data/territories.json`, 120 unique): ORIGO 20, Velella 57, Cranchiid 26,
  Peridinium 4, Coscinodiscus 5, Euplectella 1, Chironex 2, Aulacantha 2, Bugula 2, Lithothamnion 1.

**What is worn** (all in `outfit.gdshader` + `qfn_plate.gdshaderinc`, from uniforms only):

| Where | What | Whose |
|

### 38d. The land is her specimen in relief (replaces §11 "Relief")

The Julia-set ground (§11 "Relief", `JuliaHeightfield` v2–v4, the maintainer's idea) is retired. Every territory's
ground is now its qingdom drawn as one of her specimens, in relief. One pure height kernel, the site's
`lib/qingdom-land.js`, ported to `QingdomLand` (`scripts/qfn/qingdom_land.gd`) and matched by goldens to 1e-6 m, so the
site's chart and the game's ground are the same map.

**The body** (x east, z south, north = −Z, the Core at the centre, 724 m square):
- The Core plain: flat at **16 m** (`QingdomLand.CORE_H`; it was 22 m, the old plateau; every place reads heights
  relative to the Core, so nothing else moved) to 120 m from the Core; the forms fade in between 120 and 190 m
  (`PLAIN_IN_M`/`PLAIN_OUT_M`, as before).
- The body's edge: from the border inward the land rises from 0 to 16 m over 56 m (`BEVEL_M`), and the forms fade in
  over 8–60 m. Every border is exactly 0 m, so a neighbour meets this land level at the force field, with a shallow
  moat between two specimens.

**The large form: her organism's die** (`Qingdom.of(q).pkg.k`, 0–18). Her drawing (`lib/qfn.js` `die()`, centred on
(100, 95) of its viewBox, after her descriptions in vol. I pp. 9–10) at **12.8 m per unit**, so its 22-unit radius
reaches 282 m. What she strokes is a ridge (rims, walls, needles, conduits), what she cuts is a cut (siphons, canals,
grooves, slits, pores), what she fills is a plateau (lobes, cells, chambers, snap-valves). Inside the Core plain her
inner marks (Velella's drain, Cranchiid's statocyst, Aulacantha's capsule…) are ink only. How each reads:
`QingdomLand.ORGANISM_RELIEF` (Velella: float rings at 192 and 282 m, four siphon canals cut along the diagonals;
Cranchiid: four broad rimmed lobes on the axes; ORIGO: one ring round the plain at 154 m; …).

**The quarters: her segment chains.** Each quarter (the wedge between the diagonals; north/south where |z| ≥ |x|, as
the borders and `QfnQuarters`) holds a chain of four units of its form (`Qingdom`: one of her six segments of that
kingdom by the bank's number mod 6, or one of her three machines in the east by Entropy mod 3), running outward along
its axis from 124 to 318 m "like syllables of a word". Each unit carries one of the quarter's four pin levels
(`quarter.levels`, two bits each of the quarter's own number; since the coordinator's merge the north reads
Waat ÷ Offset): its length is (2 + level) shares of the run, its half-width 40/56/72/88 m (never past 0.62 of its
distance from the Core), its height 4/7/10/13 m before the slope cap. A level-0 unit is the dim pad: small and low,
but drawn. A quarter with no number has no form and stays the bare body. The west quarter is the founder's mark: one
founder made 559 territories, and they share it. How each form reads: `QingdomLand.FORM_RELIEF` (Equisetum: a hollow
ribbed stem with a toothed nodal collar per unit; Chara: a streaming causeway with the cyclosis loop cut on each cell;
Lemna: oval frond pads budding daughters on alternate sides; Marchantia: hexagonal chambers with a pore; Salicornia:
barrels joined by collars; Utricularia: rimmed bladder basins with trigger hairs; Chaetopterus: a tube with paddle-fan
pairs; Tomopteris: flapper pairs on a cut canal; Milnesium: somite barrels with clawed legs; Colossendeis: a thin trunk
with long jointed legs; Acanthopleura: eight overlapping plates in a girdle; Membranipora: box zooids two abreast;
Neurospora: septa with pores and Woronin plugs; Rhizoctonia: dolipore barrels between curved caps; Coprinopsis: clamp
arches; Geotrichum: blocks breaking apart; Cladonia: scyphus cups; Pilobolus: discharge bulbs; MONIAC: walled tanks
with weirs; Whirlwind: a solder-ball grid; VSEn CTC: crossbars).

**How relief is made** (all ours): every form is a list of primitives (ring, stroke, disc, rounded box, ellipse,
triangle; `QingdomLand.STRIDE` = 18 doubles each) with a compact support, in three channels: **plateaus** (terraced,
2.5 m steps, riser 45 % of a step; the highest wins), **rounded forms** on top (added; the highest wins) and **cuts**
(subtracted; the deepest wins). Each primitive's height is capped by its own width (rounded forms ≤ 0.62 grade,
plateaus ≤ 0.45 before terracing), so the land stays walkable; only terrace risers are steeper, on purpose. Slopes at
1 m (the collider's resolution): p50 ≈ 6°, p95 ≈ 23°, max ≈ 58° on risers, < 1 % over 40° (the Julia ground: p95
24–33°, max 36–57°, up to 2.8 % over 40°). Heights 0–35 m.

**Her trigrams' ranges (v3, 2026-12-06, the owner: "make the qings more mountainous").** Maria says nothing about
how high a QING's ground stands (her plates are flat drawings; every "Mountain" in her books is the trigram Gen in her
hexagram tables), so the heights are ours, read from her tables: her card fields give every territory a YI hexagram,
# = Entropy mod 64 (`QfnPackage`), and her 5,790 FET cards name its two trigrams the same way every time: upper =
`TRIGRAMS[# >> 3]`, lower = `TRIGRAMS[# & 7]`, order Qian:Heaven, Dui:Lake, Li:Flame, Zhen:Thunder, Xun:Wind,
Kan:Water, Gen:Mountain, Kun:Earth (checked over the atlas: one pair per #). The four wedges between the quarters hold
ranges (NE and SW the upper trigram's landform, SE and NW the lower's), ~238–278 m out along the diagonal, plus 12 low
foothills round the outer land; each trigram's landform is ours, after its name (`RANGE_RELIEF`): Gen a true range
(a massif, five peaks, summits, spurs), Qian a stepped tableland, Li volcanic cones with craters, Zhen a field of
spires, Xun parallel combed ridges, Kan a ring of peaks round a frozen basin, Dui a low rim round a wide lake bed, Kun
rolling massifs. Channels `CH_MOUNT` (a range's parts ADD: massif + peak + summit + spur) and `CH_MOUNT_CUT` (basins,
craters: the deepest); the range and the forms take the higher; `smooth(AXIS_IN 36, AXIS_OUT 150, min(|x|, |z|))` keeps
ranges off the quarters' axes (their chains, the roads to the gates). Each part's steepest grade `SLOPE_MOUNT` 0.4;
parts add, so faces get steeper: on Illinois/RatKing at 2 m p95 35–39°, max ~67°, 3.5–4.7 % over 40° (was p95 ≈ 23°,
< 1 %); tops 70–90 m. Placement is drawn from Entropy by MINSTD (`s = s·48271 mod 2³¹−1`, seed Entropy mod 2³¹−2 + 1:
exact in JS doubles and GDScript ints), every draw in the site's order, so the goldens match to 1e-6 (the site's
`lib/qingdom-land.js` v3 and the game's `QingdomLand` v3; `JuliaHeightfield.VERSION` 7, `TerritoryRoads.VERSION` 3). A
Qingdom.of() result alone carries no Entropy: no ranges (the warp's ink chart draws only her ink, which ranges have
none of). Places still find level ground (`boot_territory`: the swap hall at 0.5 m relief).

**The ink field.** With the heights, `JuliaHeightfield` bakes an ink field (`ink`, `ink_n`² RGB, `ink_n` = the samples
up to 725, so ≈ 1 m texels on the main ground and 4 m on a neighbour's): R = distance to the nearest outline of the
organism's form, G = of the segments' forms (0…16 m → 0…255), B = that segment unit's pin level ((L + 1)·64 − 1, 0 = no
segment near). Strokes draw on their line, fills on their outline; `ink: false` keeps a helper out of the drawing.
`JuliaHeightfield.inside` now marks the raised forms (more than 0.75 m above the body).

**Exactness.** Doubles everywhere, the same operations in the same order as the JS (min/max combinations, so the order
of primitives does not matter; quadratic Béziers and arcs are short strokes). The grid is fast because primitives are
binned in 16 m cells (`QingdomLand.bins`, conservative: every distance is 1-Lipschitz), and the binned grid equals the
pure `height()` (tested). Goldens: `node tools/golden/qingdom_land.js <entropy-ai-pulse>` → `tests/golden/
qingdom_land.json` (62 territories × 40 points, each of the 21 forms alone, each of the 19 organisms alone, plan
signatures); `tests/test_qingdom_land.gd` matches heights, ink and levels to 1e-6.

**Cost.** A 725² compute (heights + ink, 3 threads on this 4-core box) takes ≈ 1.25–1.45 s; the Julia ground took
≈ 5.4 s here ("~8 s" in the docs). `tools/load_time.gd` on Illinois (High, headless, other sessions sharing the box):
cold build 7,122 → 3,177 ms (heightfield 5,399 → 1,248 ms), the frozen frame 7,698 → 3,658 ms; warm build 1,799 →
1,716 ms. Cached on disk (`user://cache/terrain/v5_*`: heights 2.1 MB + ink 1.6 MB at 725²). `JuliaHeightfield.VERSION`
5, `TerritoryRoads.VERSION` 2. The places still find flat land (Illinois: the fair at (−32, 112), the pad at (0, 50),
the tower at (48, −128) with its ring at (−80, −48), the Swap Hall at (224, −80)); the fair, skyline and loading tests
run on the new land unchanged in intent.

**Light (the ground shader, `deep_field_terrain.gdshader`).** Her plate on the night body: her book's night ground
(`#2e1065 → #0e0520`), each quarter faintly in its kingdom's night tint (`Qingdom.KINGDOMS`, a soft seam on the
diagonals), the organism's outlines as glowing ink in the die's laminate (gold `#edc44c`, platinum, copper-rose
`#f09c8b`; `QfnPackage.of(q).material`), the segments' in their kingdom's colour, brighter for a higher pin level, a
halo that widens with the territory's activity (`lit_bands`). Woodcut grain: her package's own eight grain lines at
territory scale (as `lib/qfn.js` draws them, phased by the organism) and a fine engraved hatching near the eye,
heavier on slopes (her grain ink `#bb97d8`). Her EDO-22 step: a contour every terrace step above the plain, in her
ramp's colour at the territory's detent (Waat mod 22), the quarter's tint when unread. Roads, city lights (now along
her outlines), regolith detail and the relief light as before. No Julia set per pixel any more (the old shader ran up to
96 iterations a pixel). The neighbours beyond the border are drawn the same way from their own records.

**Sky (`deep_field_sky.gd`).** Her night: no Mandelbrot field in a territory's sky (`field_strength` 0), the nebula in
her night colours (`#2e1065`, Dysnomia cyan), and the organism's die drawn faintly as a constellation to the north-west
(≈ 33° up, clear of Eris) in the laminate's colour: `DeepFieldSky.constellation(plan)` (≤ 48 lines, ≤ 48 stars; the
same plan as the ground). The shader keeps its Mandelbrot code for any caller that still sets `field_strength`.

**Julia remnants cleared** (after the plates stream merged): the front door's sky shows her night and the featured
QING's organism as a constellation instead of marking its Julia parameter (only its sky lines in `front_door.gd`); the
warp's loading tip describes the specimen land; `Config` loses `iter` (the ground's fractal iterations) and `warp_iter`
(the old dive), and `docs/BUILDING.md` its "fractal iterations" row. Still mentioning the Julia set, outside this
stream: `tests/test_vehicles.gd` (a comment on the skimmer's crest hop; the test still holds), `DeepField`/`Julia` (the
emblem maths `gear.gd` still uses), LEARNINGS §11 "Relief" (replace with section A).

**Hers / ours.**

| Hers | Ours (this stream) |
|---|---|
| The 18 organisms and ORIGO, the dies she describes and their drawings (`die()`, after her), her 18 segment packages and their names, the three machines she names, the four kingdoms, her night colours, laminates, grain ink, EDO-22 ramp | Which kingdom sits on which bank and which number picks which form (`Qingdom.OURS`); the scale (12.8 m a unit), the chain (124–318 m, unit size by pin level), every form's relief (`FORM_RELIEF`, `ORGANISM_RELIEF`), the channels, terraces, caps, the body's bevel, the ink field, the shader's tints and the constellation. The Inspector says so (`DeepFieldTerrain.explain`). |

**Kept names.** The class is still `JuliaHeightfield` (about twenty scripts read it: player, vehicles, jumps, roads,
sites, border, warp); its API is unchanged except `compute(q, samples)` (it took Deep Field params) and `params` →
`plan`. `probe()` stays for `DeepField`'s emblem framing. A rename is one mechanical commit once the streams have
merged.

## 39. The beginning levels and the unlock (2026-12-05)

- **The gate.** Every trip into a territory goes through `Warp.to`, which asks `Levels.gate(tree, address)`. The
  territories open once the chain says the wallet has a LAU (bound with `CHO.Enter`), a YUE and a QING of its own (a bar
  somewhere: `Session.bars`, one Multicall of `YUE.Bar(QING)` over the registry). Until then, and with no wallet, a
  player keeps one demo territory (the first they warp to, for that run of the game): a look-only tour. Unknown is never
  "locked": while the reads have not answered, or failed, the gate stays open. Tool runs (`-s`) are never gated.
- **Why level 7 is a Su, not QING.Join.** Only 14 rooms charge a cover; every other room already reads `Admitted(LAU)
  = true`, so `Join` changes nothing there. A first `CHEON.Su(QING)` is what makes a QING yours: `YUE.Bar(QING)` > 0, the
  bar its skyline draws as your tower. The level offers the six territories paying the most Hypobar per Su right now
  (`Fornax.balanceOf(QING) ÷ Entropy`, one Multicall at one block), then simulates, signs, reads the receipt and re-reads
  the bar at the receipt's block.
- **Levels 2–6** are the identity steps the front door already had (`OnboardingPanel`: forge, bind, name, wake, play),
  each simulated, signed, its receipt read and the chain re-read. Naming is optional and never blocks.
- **Where it shows.** The front door's door "Beginning levels n of 6 · next: …" (Explore reads "look-only tour"),
  `LevelsPanel` over anything (`LevelsPanel.open(root, note)`; the gate opens it with why), the HUD's tour line under the
  compass until the levels are done, the `levels` key (F4). Shot: `screenshot.gd -- --levels [--session=0x…]`.
- **Check:** `tests/test_levels.gd` (no wallet, a new wallet up the ladder, unknown never locks, the demo territory).

- Past the beginning (WP 12.6): `Levels.MOVES`, seven more levels numbered 8–14, each a count of moves the chain
  already shows through Session's reads (no new reads): a second QING, three days running, three QINGs, lead a board,
  seven days running, ten QINGs, first on Dysnomia. Bars count from `Session.bars` (YUE.Bar over every QING, done at
  `bars_block`); "lead" from `Session.leading` (top among KNOWN players, the game's boards' rule); streaks from
  `PlayerRecord.best` (a scan that stopped early is a floor: below the need it says "—", never "no"); the ladder from
  `Session.ladder_rank` with `Session.ladder_ok` (it answered: −1 then means not in its top 100). Each names what it
  lights: the streak flame (BarColumns, from 3 days), Gear's spark (3 QINGs), halo (a lead), ring (10), crown (first).
  `Levels.level_of` = "LEVEL n OF 13" in the panel and on the front door once the beginning is done.

- **Funding steps (2026-12-05, the player's ask).** Two levels joined the beginning: 2 "Get PLS for gas" (required:
  every later step is a transaction; done when `eth_getBalance(wallet)` > 0 or a LAU already exists, `PlayerState.pls_ok`
  tells a read zero from an unread "—") and 8 "Get some AFFECTION" (optional, like naming: at least one play's Ⓐ,
  `Prices.PLAY`, in the wallet; `PlayerState.holdings_read` says which balances were read). The panel shows the PLS
  balance with Check again at level 2, and offers the AFFECTION step beside whatever is current once there is gas,
  with "Swap PLS for Ⓐ…" opening the Swap Hall's own `SwapPanel` (PulseX, AFFECTION first; `setup("")` = no territory).
  The beginning is now nine levels (seven required), the moves 10–16.

## 40. The radar (2026-12-05)

- `Radar` (`scripts/ui/radar.gd`, on `HudV2`, bottom-right): the `radar` key (F5) cycles HERE → DYSNOMIA → off (on, HERE, by default; kept in
  `user://radar.cfg`). HERE: this territory from above, turning with the view (up = where the camera looks; N marked):
  its 724 m border, the Core, you, and every other player the game server has in this room (`RemotePlayer`, group
  `remote_player`), clamped to the rim past 380 m. DYSNOMIA: the moon centred on this QING (orthographic, from the
  registry's lat/lon), a dot per QING with players online (`Net.room_counts()`, rooms like `<qing>/arcade` counted to
  their QING, asked every 10 s), sized by count, the busiest named. Presence is the game server's, off chain: "online
  now"; with no server it says "offline" and shows only you. Shot: `--radar=here|dysnomia` (never writes radar.cfg).

## 41. Her chip creatures (2026-12-05)

- Her auncient repro proof (pp. 1–3, 7, "QFN Discharge Turtle Graphics (uwu edition)") draws chips as characters: a
  peach-tan square chip, gold pins all round as legs, a kawaii face (closed ^ ^ eyes, pink cheeks), each named for its
  organism. Every character in the game is now one (`ChipCreature`, `scripts/player/chip_creature.gd`), drawn from its
  wearer's package (`PlayerSpecimen`: a player's WALLET, an NPC's seed, the Steward's land), so every machine draws the
  same creature for the same wallet. The player chose it ("her chip creatures replace the humans").
- What comes from her and what is ours: the package (QFN-16, her pin order, pads lit by level, the die paddle with the
  organism's motif, the laminate, the pin-1 dot, the ruby of a foil organism) and the mascot's look (peach-tan, gold pins
  as legs, ^ ^ eyes, pink cheeks) are hers. Ours: the mould tinted 12 % by the organism's class colour
  (`OrganismClass.color`; ORIGO, the bare die, is silicon), which pins are limbs (pin 6 the right arm, pin 15 the left,
  pins 10 and 11 the legs), stub length by the bank's mean level (0.045 m + 0.02 m a level; no number: 0.032 m, unlit),
  open eyes on the move with a blink, the die motif printed under the face as a part marking.
- Orientation: the top (the face) looks forward (+Z); the underside (her plate as she draws it) looks back, which is the
  side the third-person camera sees. East is the wearer's right (−X), so seen from behind her drawing reads unmirrored;
  the top is its mirror (pin-1 dot top right). `ChipCreature.pin_at(p)` maps her pad centres to the package.
- Build: one skinned mesh per (body, stub lengths), built in the skeleton's rest space with every part rigid on one bone
  (Godot makes the skin from the rest when none is given), one `ShaderMaterial` per wearer (`chip_creature.gdshader`
  includes `qfn_plate.gdshaderinc`; parts are told apart by UV2.x, a lit tip's pin by UV2.y). One draw call a creature.
  The shoulders move out to the package's edge by changing upperarm_l/r's REST on that avatar's own rig (no UAL clip
  keys an arm bone's position, so the clips swing the arms from there); the spine's bend is damped 60 % toward rest
  each frame (`HumanAvatar._chip_upright`: a person's lean reads twice as far on a rigid slab).
- `HumanAvatar` keeps its API (every caller unchanged: player, remote players, PlazaLife/ambient NPCs, the Steward,
  speaker echoes, the rave crowd and DJ, the pub, arcade dives). `chip` comes from `Config.characters` ("chip" default,
  "people") when an avatar is made; `set_form` switches the local player live (LookPicker "People in outfits instead",
  Settings › Graphics). In chip form: no outfit or creature head (accessories ride the package's top edge), the
  jetpack's flames come from under the back, the crow perches on the top edge (`perch_point`), `set_specimen` rebuilds
  only for a new package (Gear re-applies it on every Session change). Tests that check outfits set `chip = false`.
- Shots: `avatar_sheet.gd -- --mode=specimens|closeup|poses --wallet=0x…` (`--people` / `--chips` force a form).
  Tests: `tests/test_chip_creature.gd`.

## 42. The site's arcade games in the arcades (2026-12-05)

- The site's /arcade has three things made from her lore and a catalogue of her ported apps. In the game: **Ssang**
  (`scripts/arcade/ssang.gd`, her Joseon steam poem, QFNs Book vol. I pp. 5–7; ported from the site's ssang.html with
  its physics unchanged, in its own 960 × 440 units drawn at a third) is a native cabinet with a dive world
  (`dive/ssang_world.gd`: the nozzle side-on, her Turtle as a QFN-16 body with flippers, the Zorse and its trap). D
  (move_right), W or fire jets; hold A (move_left) or S opens the trap: her keys. Water kept is the score (mg ÷ 1,000);
  the water spent ends the run (base `lives` stays 3, unused). Not in the daily rotation (`DailyChallenge.GAMES` is a
  fixed list). **NoNukes cards** were already the Folklore Duel cabinet, her **cartridges** the cart cabinets.
- The catalogue (Star Castle, Gauntlet, Hardball Stadium, Teddy Bear Tournament 3D, Quaternion Spaceflight, Bear Space
  Flight) are large browser programs, two of them ports of existing commercial titles: not rebuilt here. They stand as
  **site cabinets** (`ArcadeCatalog.site()`, kind "site") on the arcade's front wall, right of the door, each showing
  the site's own cover (`assets/arcade/site/*.webp`, copied from the site's lib/arcade); Use opens
  `ArcadeCatalog.SITE_BASE` + its path in the browser (a constant, never a server's or chat's link). Free, no chain.
  Shot: `--scene=res://scenes/places/arcade_place.tscn --view=site`; `--dive=ssang`.
- **Her studios** (`ArcadeCatalog.studio()`, kind "site" too): the eight sound/art/tool apps from the site's /arcade page
  (React Sequencer, Crabs Overture, Acoustic Array, Growl Teacher, Sprite Editor, C64 Sprite Studio, Tiger Super8, Vaesen
  Biorhythms) stand in the back corners either side of the stage, four a side (the side walls are the game catalogue's,
  the front wall the basins' and the site games'). Same rule: Use opens `SITE_BASE` + the path, covers copied from the
  site. Shot: `--view=studio`; `--view=top` looks down on the hall (dark: the rave is lit for the eye, not the roof).

- **Her FET ATLAS as a deck: the ATLAS Duel** (2026-12-05, the player's go-ahead to ship her catalogue). `tools/fet_atlas.py`
  reads all 5,790 Pure Water Basic Steam FET cards from The QFNs Book's text (vols I–III, two cards a row: each line is
  split at its first run of spaces ending at or after the row's second "★ FET-" column, less 6 for her Thai/Mongolian/
  Tibetan text) into `assets/data/fet_atlas.json`: number, id, title (her two-line short title), kingdom badge, role,
  package layer + package (L0 FET16 … L9 GEEZ7) and charge, YI hexagram # (0–63) and name, the two trigrams, the EDO-22
  step, Work, the Rec triple, the guardian's tube. Every field of every card is present; her badge counts come out exactly
  (machine 1,091 · plant 837 · animal 2,911 · fungal 951). Her Work is a sequence (6,500,000 μJ + 137 a card); her
  organism rule hands card n to (n − 1) mod 18 + 1 (322 each for k ≤ 12, 321 after). `FetAtlas` (pure) serves it.
- `AtlasDuel` (`scripts/arcade/atlas_duel.gd`, cabinet "ATLAS Duel", dives to the Folklore Duel's card table) is the
  Folklore Duel on her deck through hooks (`deck_size`, `stats_at`, `stat_names`, `stat_text`, `wound_gap`, `card_title`
  …): the stats are three of her figures, EDO (0–21), YI (#0–63) and REC (her triple, compared figure by figure); a wound
  at 6 / 16 / two in REC's first figure (ours); the card shows her kingdom glyph, FET number, title, organism and package.
  Shots: `--dive=atlas_duel [--classic]`. Tests: `tests/test_fet_atlas.gd`.

- **Boxes: similar games in one cabinet** (2026-12-05, the player's idea). `ArcadeCatalog.hall()` is what the arcade
  stands: eight cabinets for every entry, each in exactly one (`tests/test_arcade_boxes.gd`). Boxes (kind "box":
  {id, title, blurb, games}): Void Runners (Entropy Drift, Void Lanes, Qing Orbit, YUE Courier), Number Games (Bar
  Raiser, Motzkin Sieve, Pact Forge), Card Duels (Folklore Duel, ATLAS Duel), Folklore 6502 (her cartridges), Her
  Eight Basins, On the Site (her six site games), Her Studios (her eight apps); Ssang kept a cabinet of its own
  (`SINGLES`) until WP 23.3 made it the box "Ssang" (alone, or for two; §145). Which games go together is ours (`GAME_BOXES`). Four a side wall, 3 m apart; the pub stands the three
  game boxes (`ArcadeCatalog.pub()`).
- `ArcadeCabinet` holds a box: the marquee says the box, `entry` is the pick (`select(i)`: its attract on the screen,
  its name on the bezel), `today_index()`/`has_today()` (the ★ TODAY badge if today's challenge is inside; diving in
  opens on it), `is_today()` the pick. The dive's menu has the picker (◀ n / N · GAME ▶, buttons or move_left/right
  while the menu is up, never during a run or a payment): `ArcadeDive.rebind` swaps the 3-D world in place; a site
  page shows its cover and "Open … on the site →" (a constant URL, as before). Credits are per wallet and QING, so a
  pick changes nothing paid; scores stay per game id. `--dive=<game id or box id>` and `--near=` find a game inside its
  box and pick it. Shots: `--view=cabinets|boxes`, `--dive=atlas_duel --dive-phase=menu`, `--dive=site_gauntlet
  --dive-phase=menu`.

## 43. Buildings wear her packages (2026-12-05)

- Her tsfi2 notebook stacks the Dysnomia VM's Akiko layers on packages: L1 QFN-64 · L2 LFBGA-256 · L3 VSEn CTC-28 ·
  L4 TSSOP-56 · L5 QSOP-28 · L6 Motrox-16 · L7 Abzu-DIP40 · L8 Śruti-PLL44 · L9 Ge'ez-CBGA361. `PackageShell`
  (`scripts/world/package_shell.gd`) wears one round a building's box: the roof is the moulded body (her night ground,
  the Dysnomia-cyan rim, ruby for a foil organism, the pin-1 dot, a DIP's notch at pin 1's end) with her plate of THIS
  territory on it (`qfn_badge.gdshader`, `PlayerSpecimen.for_territory`) and the package's name and the organism; the
  leads stand at the package's own count in the territory's laminate (gull-wing, J-lead or flush), a doorway keeping
  its gap (a skipped lead keeps its number); each foot is lit by a pin level of the territory (her sixteen, round and
  round) in its bank colour, unlit for a bank with no number. Territory state only; no colliders (the box keeps its
  own); two MultiMeshes a building.
- Ours: which building wears which (the arcade an Abzu-DIP40 with its legs down the side walls and the shop front as
  the notched end; Sunny's pub a Śruti-PLL44). The roof slab matches the old roof lip (11.6 × 0.4 × 7.6, top at
  6.4 m) because the golf tee and its lane stand on it. Shot: `--view=storefront`. Tests: `tests/test_package_shell.gd`.- The swap hall (Outpost and up) is a TSSOP-56 (Akiko L4): twenty-eight gull-wing leads down each solid side wall, and
  its own wing roof keeps (`dress(…, roof = false)`), with her plate laid on the roof's front, clear of the lantern
  (`add_marking`). `SwapHall.record` is set by `Exchanges`. Shot: `--view=swap_package`.
- Her ontogeny (her notebook: "a package grows from 16 balls (embryo) through 64 and 144 to 256 (adult)"; the organism
  "the uncalcified QFN-16 embryo", the segment "the calcified LFBGA-256 adult"): the Core plaza is the package's die
  paddle (QfnBody), and it calcifies with the tier, `DevelopmentSite.ball_grid(t)`: Outpost 4 × 4, Settlement 8 × 8,
  Town 12 × 12, City 16 × 16, Capital 19 × 19 (her CBGA-361, L9: ours to put there), low domes in the laminate, less
  those where the room, the pylons, the wells and the Settlement pads stand. One MultiMesh, no collider.
- Classes that tools parse (ArcadeFront, PackageShell, DevelopmentSite) must not name an autoload or a class that uses
  one (QfnBody uses Inspector, Registry is an autoload): pass the territory record in; copy QfnBody's constants.
  `tools/boot_territory.gd` catches it.- The landmark tower is her LFBGA-2048 ("an 8-layer 16 × 16 ball stack"): `TowerPackages` puts a moulded slab
  (night ground, cyan or ruby rim) at each of the seven joints between eight layers on every mass spanning that height
  (stacked segments share an axis: one slab per axis per joint), a row of laminate balls under each slab's edge (16 a
  side; 64 round a cylinder), and her plate of the territory on the front at 3/4 height, behind the glass lift.
  `Landmark.record` is set by territory_v2. Shot: `--view=tower --qing=<a developed QING>`.
- The Void's monolith is her bare die, ORIGO (the Void is where identity begins): both faces `bare_die.gdshader`
  (silicon blocks, seal ring, bond pads, a bare wafer's thin-film sheen inside her holo bounds 0.2–0.8), and sixteen
  bond wires (`VoidMonolith.wires()`) in short loops from pads on the die's lower side edges to a lead frame at its foot,
  in the territory's laminate (gold in the Void place). The face's line stays readable. Shot: `--view=monolith`.
- Her finishes (folio 163): in `qfn_plate.gdshaderinc`, every read pad is debossed (a multiply on its upper-left inner
  edge), and a foil organism's ruby rim and paddle take her prismatic holo foil inside 0.2–0.8 of the diagonal, moving
  with the view (`qfn_plate_v(…, view = dot(NORMAL, VIEW))`; `qfn_plate` = no view term). Raised hubs + spot-UV:
  `QfnBody.hub_spots()`, sixteen clear-coated domes on the package rim (three a side between the pads, one per corner;
  where is ours). Shot: `--view=hubs`.

## 44. Her moieties and her 22 (2026-12-05)

- **Moieties** (`Moiety`, `scripts/state/moiety.gd`): her two constitutions (Raven Yéil "Black", Eagle Ch'áak' "Red")
  and her glossary markers: ■ Raven is the communal stator (QING, XIE.Omega, Hypobar), ◆ Eagle the personal rotor (GWAT,
  XIE.Omicron, Epibar). A player's side is the one their bars lean to (ours): over every QING for yourself
  (`Moiety.of_bars(Session.bars, bars_block)`, the identity card's "side" line with both sums and the block), at one QING
  for everyone on its board (each row's two bars here: territory state). Equal = "even"; unread = "—", never a side.
  BigInt compares only. Shown on: the towers' tags (glyph) and podium bands (her platinum for Raven, her ruby for
  Eagle), remote players' specimen lines (`Moiety.here`, filled by `BarColumns.update_board`, `Moiety.version`), the
  HUD's YOU HERE row and its SIDES HERE row (`HudV2.sides_fact`: the board's tally, a floor over known players).
- **Her 22** (`Edo22`, `scripts/audio/edo22.gd`): 22 equal steps to the octave (her 22 shrutis / 22-EDO, folio 193's
  ramp). The tonic is A1 raised by the territory's detent (`QfnPackage.of(q).edo`, Waat mod 22: the same detent that
  tints the contours); no Waat read: Entropy mod 22. Just intervals take their nearest step (ours): 16/15 → 2, 9/8 → 4,
  6/5 → 6, 5/4 → 7, 4/3 → 9, 3/2 → 13, 8/5 → 15, 5/3 → 16, 16/9 → 18, 15/8 → 20 (`FROM_SEMIS`, each within 20 cents).
  `TerritoryScore` (cache v2) builds its chord on 22-steps (`DEGREES`), `ScoreLife` climbs the just major scale in 22
  (`Edo22.MAJOR`), the rave's progression maps degree by degree (`RaveTrack.hz`) and its key is the detent
  (`RaveStyle.root`, 0–21). Territory state only. Tests: `tests/test_moiety_edo22.gd`.

## 45. Her eight basins (2026-12-05)

- Her TAXON basins (tsfi/2 notebook, TSVOS_TYPE_TASK §10/§15; packaging book §4; study item 1) are eight classic
  experiments of the mind, each with a name, kingdom, Ogham letter and BaryonMotion (`BasinGame.BASINS`, all hers):
  0 Memory (Wason selection), 1 Decision (Linda), 2 Perception (SCOUT framing), 3 Intention (Iowa gambling), 4 Action
  (Stroop), 5 Reflex (mental rotation), 6 Equilibrium (Tower of Hanoi), 7 Seal (Prisoner's Dilemma + YUE opt-in). A
  rotor picks a CLASS (Akiko L4–L9) and a basin: 48 variants; the leaf is her inventory item #225 + basin.
- All eight are built: Wason (turn exactly P and not-Q; abstract and Dysnomia rules), Linda (A beats A∧B, A∨B beats A),
  framing (the same count kept/lost, as a number or a share: same or different), Iowa (the classic four decks: two
  lose 250 net per ten, two gain 250; 60 draws of play money; the score is the purse at the end), mental rotation
  (chiral five-cell shapes: turned or mirrored), Stroop, Hanoi, the Seal.
- Built (the games' rules are ours, on her experiments): `scripts/arcade/basins/` on the ArcadeGame frame (pure, seeded,
  replayable, a demo that plays itself), no 3-D world (they dive into the cabinet's screen; `ArcadeGame.controls()`
  gives the dive card its keys). Hanoi: 3 discs at level 1, one more a level, 100 a disc + slack bonus + time; a wrong
  drop or the clock costs a life. Stroop: answer the INK by its bank's direction (her bank colours: north magenta,
  east green, south orange, west blue); ~75 % of words name another colour. Seal: six of seven automata (MIRROR tit
  for tat, SEAL grudger, VOID, DOVE, PAVLOV win-stay, PATIENT tit for two tats, DICE), 8–12 hidden rounds each,
  payoffs 3/3, 5/0, 0/5, 1/1; an unanswered round opts in; no lives.
- They stand on the arcade's front wall left of the door, 1.15 m apart (`ArcadePlace`, sign "HER EIGHT BASINS"; the
  credits counter moved to the left wall's front corner for them), 1 Ⓐ a play to the
  QING like every cabinet. `BasinRecord` (user://basins.cfg) keeps her item for a PAID run over the basin's mark
  (`BasinGame.mark()`), with that run's tx and block; practice and demos keep nothing. Kept apart from
  `ArcadeCatalog.GAMES` (no daily rotation, no dive world); `ArcadeCatalog.find` sees them.
- Her BaryonMotions are emotes (`Emotes.MOTIONS`, key 9 `emote_motion`): each basin cleared on a paid run (BasinRecord)
  teaches its motion; 9 plays the next one learned. Which rig clip plays each is ours (cling step = Fixing_Kneeling,
  grapple pull = Push, head sweep = Idle_Torch, valve closure = Spell_Simple_Idle, ballistic dash = Roll, vault =
  Jump_Start, H-bridge stride = Walk_Formal, pact anchor = Spell_Simple_Shoot); the clips are appended to
  `NetProto.ANIMS` (older indices unchanged) so others online see them.
- Shots: `--scene=res://scenes/places/arcade_place.tscn --view=basins`, `--dive=basin_wason|basin_linda|basin_frame|
  basin_iowa|basin_stroop|basin_rotate|basin_hanoi|basin_pact`.
  Tests: `tests/test_basins.gd`.

## 46. Her larva (2026-12-05)

- Her Principia plate 33, "[LARVA-33] ANIMATRONIC LARVA (YUE): Aurelia-Ephyra strobilata, 8-Armed Pulsing
  Strobila-Ephyra Larva", is the YUE's creature: a lifetime growth E0 → E1 → E2 → E3 → E4 → E5 (ROM), counters
  64 → 16 → 4 → 2 → 0, drawn like all her plates in beads along curves (cyan arms, magenta tips, a pale gold core).
- In the game (`scripts/player/larva.gd`, `Larva`): your companion once your YUE exists. Its stage comes only from your
  YUE mints read from the logs (`PlayerRecord.reactions`); not read = no larva and "larva —" on the identity card,
  never a guessed stage; a scan that stopped early is a floor ("at least N"). The thresholds are OURS, on her fourfold
  steps: 0, 1, 4, 16, 64, 256 mints for E0…E5; arms 0, 2, 4, 6, 8, 8 (the ephyra's eight at E4), her ROM ring at E5.
- It shows on your own avatar only (another player's mints would need their logs read). `Gear` creates it beside the
  player (top level, it trails a little); one MultiMesh of beads, a core, a ring; no shadows.
- Shot: `--session=0x… --larva=N` (PREVIEW, tool runs only: shows stage N without a read). Tests: `tests/test_larva.gd`.

## 47. Her Cedar Bog Lake and her engraving stages (2026-12-05)

- Hers: the Cedar Bog Lake model of her HASP / GASP IV reproduction proof (p. 7, after Pritsker's GASP IV tutorial):
  sun = 95.9 (1 + 0.635 sin 2πt); plants′ = sun − 4.03 P; herbivores′ = 0.48 P − 17.87 H; carnivores′ = 4.85 H − 4.65 C;
  organic′ = 2.55 P + 6.12 H + 1.95 C; ooze′ = P + 6.90 H + 2.70 C; start P 15.0, H 0.8, C 0.4, organic 10.0 (ooze 0,
  she gives none); and her four chips (Sun with rays, Plant with green blades, Herbivore, Carnivore with a red
  triangle), drawn as her "uwu" QFN-16 mascots (colours off the proof's page, as the site's lib/qfn-mascot.js).
- `Gasp4` (`scripts/world/fauna/gasp4.gd`) ports the site's lib/gasp4.js line for line: RKF45 under GASP IV's step rule
  (AAERR/RRERR/DTMIN/DTFUL), timed events landed exactly, state events by bisection; her combined case (`her_events`:
  STOCK, SPRAY). Golden: `node tools/golden/gasp4.js <entropy-ai-pulse>` → `tests/golden/gasp4.json` (steps, shrinks,
  grows, bisections and event times match exactly; values to 1e-8).
- Ours (`CedarBog`): one model year = one Season (100,000 blocks); each territory starts its season at its own point of
  her year (`phase`: the address's last 16 bits ÷ 65536), from her start values; critters per cal/cm² `PER` (plants 2,
  herbivores 30, carnivores 15, ooze 0.5 mounds), capped `MAX`. The plain model, not her combined case. Head unread →
  no lake, "—".
- `BogFauna`: meadows on each quarter's axis 150–275 m out, clear of the road places and the Core's plain
  (`patch_at`): plants north (❖ Plant), herbivores + carnivores south (▲ Animal; they wander, carnivores close on
  herbivores who turn away; nobody is eaten: the numbers are the model's), ooze mounds west (✦ Fungal, the bottom), her
  Sun chip on a post east (◈ Machine: the model's input; it glows with sun(t)) with the station's numbers, on the compass
  as BOG; an Inspector entry says hers/ours. One MultiMesh per kind, no shadows, no colliders, animated only within
  170 m. `bog_critter.gdshader` draws her picture on each chip's top (mouth toward its walk). Refreshes every 30 s.
- Her engraving stages (Froben 3a): I linear keyblock (48 strokes), II parallel hatching (96), III cross-hatch (144), IV
  rubricated (184 + a red block at Pin 0). The ground's hatching takes the stage from the development tier
  (`DeepFieldTerrain.ENGRAVE`, ours: Wild/Outpost I, Settlement/Town II, City III, Capital IV): spacing 2.4 m × 96 ÷
  strokes, the keyblock straighter and broader, a cross set on the shaded side from III, and at IV a rubric frame round
  the Core plain (Chebyshev 118 m). Uniforms `engrave`, `engrave_strokes`.
- Shots: `--view=bog|bog_n|bog_e|bog_w [--qing=0x…]`; the stages: `--view=aerial` or `--view=bog_w` on a Capital
  (RatKing QING) against an Outpost. Tests: `tests/test_cedar_bog.gd`.

## 48. The Seven Colours (2026-12-05)

- Hers: the shape. Her Pitchfork transcript (`the_pitchfork_bionika_photopia_interactive_fiction.md`, auncient) is a
  Glulx/Glk split-window boot (a status bar over the story) and seven colour scenes, RED 1/7 → VIOLET 7/7, each a room
  with an object to EXAMINE and an automaton guide, Alley (TADS ConvNode), ending "RESTART … UNDO". Its content is her
  sort internals and its title borrows another author's game: neither is used. Her Rings I–V (TSVOS Vol. V, Plate VI;
  the site's data/rings.js) give seven bands, which become the rooms, inside out: RED below ZHOU, ORANGE the ±Y dyad,
  YELLOW Ring I (YANG, SIU, VOID), GREEN Ring II (LAU, CHO, HECKE, MAP, QING), BLUE Ring III (the SOENG, GWAT walled in
  bone), INDIGO Ring IV (CHAN … META), VIOLET Ring V (not deployed).
- Ours: every word and the puzzles, one a room, each teaching its band: the press (SHA's three strokes: CONIFY,
  SATURATE, BOND), the balance (rod on the stator, cone on the rotor), the book (the Void gives a soul), the clerk (CHO
  stamps a LAU), the pipe (the breath runs QI → PANG; GWAT stays dark), the heart (CHAN opens a YUE, then META beats),
  the door (nobody answers: Ring V is not built). Score 7, UNDO (20 deep), RESTART, HINT, Up recalls.
- Each room's LEDGER keeps what WP 9.8's seven Void scenes said (the §13 checks run on every room's text now); its
  WINDOW shows one live fact, written by the host (`FictionPanel.read_facts`: head block; your side; Soul and Aura;
  MAP's count and your LAU; the four holdings' verdicts; your YUE and bars; the deployer nonce from `World`), "—" when
  unread. The site's /void reads only the head block, its registry snapshot's count and /api/world-watch's nonce.
- One engine, two ports: the site's `lib/seven-colours.js` is the original (tests `api/tests/seven-colours.test.js`);
  `SevenColours` (`scripts/places/void/seven_colours.gd`) ports it, its room data block generated from the JS, and
  `tests/test_seven_colours.gd` replays `tests/golden/seven_colours.json` (`node tools/golden/seven_colours.js
  <entropy-ai-pulse>`: four transcripts, every line and status equal). `VoidFiction` is gone.
- The terminal (`FictionPanel`): status bar in the room's colour (dark or light text by luminance), the transcript,
  a command line; `ChatInputGuard` holds the game's keys while it is open; the story keeps its place for the session.
  Shot: `--scene=res://scenes/places/void_place.tscn --open=terminal [--if-play=N]` (`--open=seal` for the seal).

## 49. Her organisms bank by bank (2026-12-05)

- Hers: what lies at each side of each stock die, as her QFNs Book vol. I and her QFN-44 canon write it ("Pins 1–4
  (North): Aerated steam intake…"); summarised in the site's intake appendix (maria-notebook-deep-2026-12-04.md). Only
  her 14 stock organisms; her four red foils and ORIGO have none in her files, so they show none. (Corrected in §132: her
  Basel atlas gives each red foil four like parts and a home bank, now on its home gate.)
- `QfnAnatomy` (`scripts/qfn/qfn_anatomy.gd`; the site's `lib/qfn-anatomy.js` holds the same table): each bank gate's
  label gains a fourth line, "her Velella: chitinous sail tare and drag" (QfnBody), and the package's Inspector entry
  the whole die. The site's /package names it on each bank card and at Pin 0 (the slug). Shot: `--view=package`.

## 50. Her organisms' traits on the chip creatures (2026-12-05)

- Her files call a specimen's inherited morphology its traits (the QFNs Book: FET packages carry "parental
  morphological traits"); her canon names each organism's parts (§49). The player asked for "QFN and auncient traits and
  qualities": every named chip creature now carries its organism's signature part (`OrganismSignature`,
  `scripts/player/organism_signature.gd`): Velella's chitinous sail, Cranchiid's four glass lobes and arm fringe,
  Peridinium's girdle and flagellum, Coscinodiscus's hexagonal sieve, Bathysiphon's spire, Euplectella's silica basket,
  Chironex's bell and four tentacles, Aulacantha's needles, Gonium's sixteen cells, Ciona's two siphons, the urchin's
  spines, Bugula's lophophore crown, Dunkleosteus's dermal shield, Lithothamnion's conceptacles, and her four foils
  (Myxobolus's polar capsules, Syringammina's test, Nanomia's swimming bells, Mnemiopsis's iridescent comb rows).
  ORIGO, the bare die, has none.
- Hers: the organisms and the parts named. Ours: how each is drawn (beads, needles, rings, a fin, a dome), colours, sway.
- Who: players (their WALLET's organism, `PlayerSpecimen.for_wallet`, so every viewer sees the same) and the Steward (its
  land's); nameless NPCs carry none. One cached mesh per organism, one draw call, no shadow
  (`organism_signature.gdshader`: sway by UV2.x, iridescence by UV2.y). The identity card's trait line names yours
  (`OrganismSignature.trait_of`). Sheets: `avatar_sheet.gd -- --mode=specimens --wallet=… [--fov=24]`.
  Tests: `tests/test_organism_signature.gd`.

## 51. Players are her teddy bears grown from their LAU's curve (2026-12-05)

- First a tardigrade (the research, docs/RESEARCH_LAU_AND_GAME_2026-12-05.md: her pages draw a LAU as a hypotrochoid that
  becomes a "Tardibear"); the same day the player chose **teddy bears, not chip creatures**, from her canon: a participant
  "Manifests Chibi Vaesen kr0wZ Plush Teddy Bear (FurMaterial Mocha-Umber, Obsidian-Violet Crow Wings, Cyan/Magenta eyes,
  Crimson Cardioid /SewnHeart)" and "newborn Teddy Bears via .dna seed blocks map directly to unique EDO-22 phase detents
  and hypotrochoid Lissajous matrices" (qfn44_canon_v5 §1, §2); her bear's build in `teddy_bear_tournament_3d.html`
  (head 38, ears 15 at ±30/+30, a white snout 12 in front, a capsule body 45 wide, capsule limbs, paws, feet).
- The design (`Tardigrade.design`, name kept; `scripts/player/tardigrade.gd` now holds her formulas and the mesh helpers):
  the registers are the LAU's Rod SHA (`LAU.On().Mu` = `SHIO.Rho().Rod`), `View()` + `Dynamo()` read live (QfnReader: one
  block); R = 100 + Foundation % 80, r = 20 + Channel % 40, d = 30 + Dynamo % 60, phase = (Base % 100) / 100 · 2π; her
  curve x = (R−r)cos θ + d cos((R−r)θ/r + phase), y = (R−r)sin θ − d sin((R−r)θ/r), z = 80 cos 5θ, θ over 4π, three layers
  at d × 0.7/1/1.3 (her `yi_lau_evolution_dashboard.html`, "matching generate_yi_lau_evolution.py"). Her colour for the
  LAU: `her_color` = her getAddressColor (32-bit string hash, hsl(hue, 0.9, 0.55); tested against her JS; lowercase).
- The body (`TeddyBear`, `teddy_bear.gdshader`), on the people's rig so every clip, seat and dance works: her plush, fur
  Mocha-Umber (#6a4f3f) tinted 6 % with her colour; a pear body lathe round the spine (pelvis…neck_01), its belly swelling
  with her curve's radius (0.92…1.08); the head scaled by R (0.94…1.1), the ears by r (0.85…1.2) with inner ears; a white
  snout, a nose, her cyan eye (left) and magenta eye (right); stubby arms with paw pads, thick legs with sole pads, a round
  tail; her Obsidian-Violet crow wings, five feathers a side, on the shoulder blades. The print (one baked texture a LAU):
  her crimson heart on the chest with running stitches and **the Shio stitched inside it** in white thread; the Rod
  (left flank) and the Cone (right, mirrored) in the sigil's colours (LauSigil); her curve's three layers stitched down
  the back in her colour: her rule that the owner can make out their Shio and both Sha. Her "Cardioid" is drawn as the
  heart curve (x² + y² − 1)³ ≤ x²y³ (a true cardioid read as lips on the body). `TeddyBear.plain(colour)`: her plush with
  no curve and no sigils (the court's bears that have no LAU on PulseChain). Ours: the fit to the rig, the sizes, the
  belly patch, the pads, which eye is which colour.
- **Her look, refined from her own files** (2026-12-05, the player's ask: "only auncient and qfn files"): her
  `photorealistic_teddy_bear_target.md` (tsfi/2 notebook) names what the first bear got wrong, "low-density primitive
  facet counts … sharp flat triangles rather than smooth plush surfaces", and asks for "Marschner fur strand &
  volumetric subsurface scattering", "smooth normal subdivision", "stitched seam textures, soft glass eye reflections"
  and a face with personality; her Theorem 82 (ecore proof catalogue), "Teddy Bear Fur Specular Reflectance: Kajiya-Kay
  & Marschner hair specular energy conservation"; her kr0wZ spec says **Chibi**. So: chibi proportions (head 0.31 m
  radius, about a third of the height; the pear body from 0.34 m over the thighs; short calves; paws part-way down the
  forearm), every part dense (`TeddyBear._sph`, 18 × 30; `_capsule` limbs with rounded ends; body 48 × 44); the shader's
  `light()` is Kajiya-Kay along the fibre (the binormal) in Marschner's two shifted lobes (R white, TRT the fur's colour),
  each normalised (n + 2)/8π, wrap lighting for the stuffed softness, a sharp highlight on the glass; seams (four body
  panels, the head's centre-front) with running stitches; glass eyes with her cyan/magenta irises, dark pupils and
  catch-lights; a stitched mouth on the snout; the belly a lighter tan of the bear's own fur. Ours: every number.
- Who: players with a LAU (`HumanAvatar.want_tardigrade(wallet)`: Gear for the local player, RemotePlayer for others;
  the mesh node is "LauBear"). `TardigradeBook` finds the LAU (Session, or Net.names' CHO.GetUserTokenAddress), reads it
  once (cache 15 min; a failure retried after 60 s) and hands the design over. Until it lands, and with no LAU (guests),
  the avatar stays a chip; nameless NPCs and the Steward stay her chip mascots (the player's choice: LAU holders and the
  court are bears). Accessories ride the head between the ears.
- Sheets: `avatar_sheet.gd -- --mode=bears --lau=0x…[,0x…]` (reads the chain, read-only). Tests: `tests/test_tardigrade.gd`.

## 52. The Nothing: the beginning, walked and typed (2026-12-05)

- Only for a wallet that checks out as new (`Levels.is_new`: connected, read, the beginning not done; not read = not
  new). `Levels.open_beginning(tree)` sends it to The Nothing (`Travel.nothing`, `scenes/places/nothing_place.tscn`),
  anyone else to the list (LevelsPanel, which offers "Walk it instead" to a new wallet). The front door's Beginning
  levels door and its NEXT button ("Begin in the Nothing…") use it.
- `NothingPlan` (pure): a station per level after Connect, on a path into the dark (gas ember, the forge, CHO's ring, the
  name stone, SEI's egg, CHOA's heart, the Ⓐ well, the gates); `current`, `light` (only the next glows; optional ones
  beside the path), `world(facts)` (ember, body + floor from the forge, ring, name, hatched, sky from Play, well, gates,
  open), the narration (plain words, then the verb) and `parse` (CHECK, FORGE <name> <SYMBOL>, BIND, NAME, WAKE, PLAY,
  SWAP, SU <n>, LOOK, NEXT, LEVELS, HELP, LEAVE; aliases).
- `nothing_place.gd`: you are a mote of light until your LAU exists and its curve is read (then your teddy bear shows: §51);
  Use at a lit thing or T to type; the same calls as the menu (`OnboardingPanel.tx_for` → `Wallet.send`: simulate → sign
  → receipt; then `Session.refresh`), Ⓐ through `SwapPanel`, the gates read like LevelsPanel's picks (Fornax ÷ Entropy,
  one Multicall) and a first Su there warps you to that QING. The world changes only when the chain says so. Esc →
  pause (Leave / Front door).
- Hers: the steps (her own wizard: "Deploy LAU via Factory", "Enter CHO", "Start YUE Contract", "Activate Play & Mint
  YUE"), "Enter the Void. Get a Soul.", minting "via interactive prompts". Ours: the place, its words and verbs.
- Shots: `--scene=res://scenes/places/nothing_place.tscn --session=0x… --nothing=<level id|open>` (PREVIEW: forced facts,
  nothing signed). Tests: `tests/test_nothing.gd`.

- **Grander, and a real forge (2026-12-06, the owner: "no symbol selection available when forging … the forge and ember
  need to be more extravagant.. same with the rest of the levels").** Use at the forge opens `ForgeCard`: the LAU's
  name and its symbol side by side, symbols suggested from the name (`ForgeCard.suggest`: initials, first word,
  consonants, first letters; click one or type), the LAU as it will be minted ("MOON BEAM · $MB"), FORGE → the same
  `OnboardingPanel.tx_for` + `Wallet.send` path (the typed `FORGE <name> <SYMBOL>` still works; a name alone no longer
  silently takes its first four letters unseen). The stations are `NothingStations` (each under a scaled "Shape"
  node, its sign not): the ember a carved brazier whose fire, sparks and rising embers start once the wallet holds PLS
  (a flickering fire light), the forge a furnace with an arched glowing mouth, a chimney throwing sparks, a molten
  channel to an anvil and a hammer that strikes (every 2.4 s while it is the step, 0.9 s while the wallet signs), then
  your LAU's plate floating over the anvil (its name · $symbol once read, and its address), CHO's ring a three-ring
  gyroscope with orbiting motes, the name stone a monolith with a seam of light and your name carved once set, the egg
  in a cradle of ribs with running veins, CHOA's heart two lobes that beat with a ring rippling out, the Ⓐ well a pink
  spiral. Done steps' signs read only within 9 m (they stood in front of the next step's sign). Shots:
  `--scene=res://scenes/places/nothing_place.tscn --session=0x… --nothing=<step> --at=<station> [--forge-card=<name>]`.

## 53. Her YI → LAU → bear timeline (2026-12-05)

- Hers: `yi_lau_evolution_dashboard.html` ("matching generate_yi_lau_evolution.py") plays 30 s: a YI Lissajous from the
  LAU's registers (x 135 sin(fx θ + phase), y 135 sin(fy θ), z 135 cos(fz θ); fx 1 + Channel % 5, fy 1 + Dynamo % 5,
  fz 1 + Foundation % 5) morphs into the LAU's hypotrochoid (Tardigrade.curve), morph 0 until t 0.30 then (t − 0.30)/0.70;
  stages "YI Lissajous Initialization" 0, "Transitive Morphing & Embossing" 0.30, "LAU Hypotrochoid Alignment" 0.70,
  "Tardigrade Photorealization" 0.90; her camera orbits (t × 2700 frames, yaw 0.015 a frame, stops 270 short; focal 500,
  + 700, zoom 0.82, relative to the projected origin); three layers d × 0.7 / 1 / 1.3, widths 1→2 and 2→4, a shadow and a
  highlight once the morph starts. Her LAU gallery adds, in its last phase, the "Tardibear locked pause" anatomy warp
  (6 sin 3θ, 4 cos 6θ in its units, ×3 here for the dashboard's) and breathing 1 + 0.04 sin(3 t + offset) (her offset is
  random; ours the LAU's phase). Her gallery's registers are a stand-in hash of the address: never used here.
- `LauEvolution` (pure) holds all of it, on the real registers Tardigrade.design reads (it now carries fx, fy, fz).
  `LauEvolutionTile` (2-D, her drawing; the colour goes from her colour to the cuticle shaded by the line's normal: hers
  shades a photo texture, the cuticle is ours) is "YOUR BODY" on the identity card, fed by TardigradeBook like an avatar
  (`lau_wallet` + `set_tardigrade`; "—"/"reading…" until then). `LauEvolutionView` (3-D line strips in her colour, the
  curve turning at her camera's rate) plays in the Nothing when the forge is done during the visit (the first known
  answer was "not yet") and the new LAU's curve is read (12 s), then the bear forms; an LAU forged earlier just
  appears.
- Shots: `--session=0x… --open=identity --scroll=430` (the front door's column scrolled), `--scene=res://scenes/places/
  nothing_place.tscn --session=0x… --nothing=bind --evolve=<t>` (held at t, PREVIEW). Tests: `tests/test_lau_evolution.gd`.

## 54. Her Auncient Court in the Void (2026-12-05)

- Hers: `twinning_dashboard.html`'s `LAU_BEARS`, five real LAUs with roles, colours, tones and pans: Judge Bear
  `0xad4e…fe4b` (#ef4444, 220 Hz, centre), Witness A `0xd07b…74ce` (#d97706, 310 Hz, −0.6), Witness B `0xd32c…2e69`
  (#3b82f6, 440 Hz, +0.6), Juror 1 `0xed34…a68b` (#10b981, 180 Hz, −0.8), Juror 2 `0x3e10…0c0e` (#8b5cf6, 290 Hz, +0.8);
  her lore "The Baseline Testing State of the Auncient Court": "the five clockwork stuffed bears sit in their solemn
  semi-circle", a "33Hz resonance"; her dashboard turns the "active stream driver" between them.
- `AuncientCourt` (`scripts/places/void/auncient_court.gd`): a glass crescent floating off the Void platform's back-left
  (ours), the five seated (Sitting_Idle) in a semicircle, the Judge in the middle, each her plush teddy bear with a brass
  clockwork key turning in its back (faster while it speaks): a plain plush in her colour for it (`TeddyBear.plain`)
  until that LAU's curve is read (`QfnReader.read(lau)` → `Tardigrade.design`, read-only), then the bear grown from it. **Measured 2026-12-05: only Witness B (`0xd32c…2e69`) is a LAU on PulseChain**; the other four
  have no code there (eth_getCode = 0x; likely her local Anvil fork's, where many of her pages ran, data/games.js). They
  sit as plain plush bears and their plates say "not on PulseChain · block N (eth_getCode)", checked live each
  visit. Never give them other LAUs' curves: the five are hers. Their hum: her tones over the 33 Hz tonewheel, the speaker louder (one each 6 s: ours), an empty
  seat silent; quiet in headless runs. Shot: `--scene=res://scenes/places/void_place.tscn --view=court`. Tests:
  `tests/test_auncient_court.gd`.

## 55. The Ledger Quarter: her Post Office, Cardinal Scheuchzer, the tally (2026-12-06)

- Hers (verified in her files): the GASP IV repro proof's panel 19, "A POST OFFICE QUEUEING SITUATION" (lavender
  hall, booth "POST OFFICE / CTC", gold counter rail, JOE at the window, customers with yellow-tabbed letters, "THE END OF
  SPOOL IS BACK THERE (NNQ=7, N=32)", "QFN Turtle Counter: CTC Spool 0x0E7E..0E83 + SCOREBOARD JOE"); her Akiko layer L3
  "VSEn CTC-28" (the building's package). The QFNs Book vol I §IV, the "Cardinal Scheuchzer Affective Safety Interlock
  Matrix" (Perkins Burst, Gurney Dryout, Armstrong Arc, Morey Implosion, Bain Spill, each with its arousal and Scheuchzer
  Shift); vol III, his calm state (VALENCE +1000, AROUSAL 0, DOMINANCE +1000) through four guardians in her order 0..3:
  水位律動器 Suii Ritsudō-ki (300), 蒸気調圧弁 Jōki Chōatsu-ben (200), 磁心再生機 Jishin Saisei-ki (100), 憲法反射鏡
  Kenpō Hansha-kyō (0). The tally: dynamicness_programming_programming.md:147 "Split Exchequer Tally Stick (63 = 2^6 − 1
  Notches)", 42 BLACK stock / 21 RED foil; folio 126 p.3 "Stock=0x2A Foil=0x15 -> 0x3F".
- Ours: his four guardians ARE the game's four steps for every write (`Scheuchzer.GUARDIANS`: SIMULATED, SIGNED,
  RECEIPT (mined and the mined tx is the one asked for), RE-READ); which threat a failed write is (`threat_of`: a
  reverted simulation = Perkins, no answer/wallet/network/gas = Gurney, the wallet said no = Morey, the mined tx not
  provably the one asked for = Armstrong, reverted or no receipt = Bain); the salamander (the naturalist Scheuchzer's
  fossil was a giant salamander on a slab) in cardinal red with his cap; the notch widths (hand, thumb, finger,
  barleycorn, cut = 100, 10, 1, 0.1, 0.01 Ⓐ).
- `Ledger` (autoload, `scripts/ledger/ledger.gd`) listens to `Wallet.tx_stage` and keeps the book (user://ledger.cfg, 40
  per wallet; `--session=` views never write it). The re-read is real: after the receipt it reads the tx's nonce and the
  wallet's transaction count at the head; lit only if the count moved past the nonce. A failed read leaves it unlit.
  `ScheuchzerLamps` shows his four lamps over every scene while a write is in hand (fades 9 s after).
- `LedgerFront` (`scripts/world/core/ledger_front.gd`): AT (32, 0), due east facing the Cone pylon (not (26, −18), the
  arcade's mirror: the skyline towers' arc behind the Room, `BarColumns` 200°–340° at 36–43 m, would cut into it; first
  render 2026-12-06 showed a tower beside it), door zone "ledger", compass POST; in the keep-out
  lists (`TerritoryLayout.CORE_LANDMARKS`, `FairSite.KEEP_CLEAR`, `GarageSite.KEEP_OUT`), `QfnQuarters` "post_office".
  Behind it, `LedgerPlace` (`scenes/places/ledger_place.tscn`): the queue is this room's last 7 chain lines (oldest at the
  window; each speaker wears their own specimen once tx.from is read; a new line: the front one is served, STAMPED with its
  block, leaves by the side door, the queue steps up, the new one walks in); your posts not yet mined (ChatOutbox) wait
  past the end of the spool; the spool board and YOUR BOOK board; Scheuchzer's statue mirrors `Ledger.last()`; the tally
  wall (`TallyBook`: AFFECTION Transfer logs [Transfer, any, QING] over the last 600,000 blocks, newest 24) shows each
  payment's foil; your own also show the stock, joined. Use at the counter = post a line (a write); Use at the statue =
  his lamps for your last write. Net place "post".
- Shots: `--scene=res://scenes/places/ledger_place.tscn --view=queue|counter|scheuchzer|tally|book|spool
  [--ledger-preview=0..4|perkins|gurney|armstrong|morey|bain]` (PREVIEW, nothing sent, and the statue says so). Tests:
  `tests/test_ledger.gd`.

## 56. Her Antikythera under the Void (2026-12-06)

- Hers (TSVOS V5 ch. 20–21, verified): "9 single capital Armenian letters (Ա, Բ, Գ, Դ, Ե, Զ, Է, Ը, Թ) … for the 9 Moving
  Parts of the Antikythera Machinery"; Ա "b1 Main Drive Wheel at the Kronecker Point VOID", 224 teeth (= 7 × 32 = 8 × 28);
  Բ Eris 28 (QI.ReactWaat), Գ Fomalhaute 36 (XIA.Charge), Դ Fornax 56 (XIE.Power), Ե Tethys 51 (ZI.Spin), Զ Phobos 19
  (PANG.Push, Metonic), Է Phoebe 223 (RING, the Saros), Ը Dione 60 (META.Beat), Թ Deimos/Yeo 22 (META.Beat); each part's
  MONIAC chamber (Header & Sump 5,000,000 uL; Income Y 600 mm; Consumption C 450; Savings S 150; Investment I 150;
  Government G 100; Taxation T 100; Liquidity L/r 25,000 uL/s; Archimedean Return Screw 300 RPM) and EDO-22 kink k
  (4, 9, 20, 21, 19, 12, 21, 15, 2). Her WAR.Faa, Vitus.Mint and WORLD.Code rows are not on the chain.
- Ours: which output of the cascade read turns each wheel (her table names the call; where it returns several we chose:
  XIE.Power's Omicron, ZI.Spin's and PANG.Push's Iota, META.Beat's Dione for Ը and Deimos for Թ, RING.Moments for Է);
  Ա turns with the block (one tooth a block); tooth = number mod teeth (BigInt); each read wheel turns a full turn and on
  at 26 teeth/s and rings her note when it settles, so her nine notes come in the order your numbers set; bells (bronze
  partials) at her kink over the territory's detent (Waat mod 22), four octaves up; chamber fill = tooth ÷ teeth; the
  layout (her module × 0.042 m: Ա 9.4 m across), the glass deck, the lift, the crank, the Saros dial.
- `Antikythera` (`scripts/places/void/antikythera.gd`, pure), `AntikytheraMachine` (the build, the turning),
  `GearMesh` (toothed wheels, cached), `GearBells` (synth; the nine bells render on a worker thread). Her letters show by
  NAME (AYB, BEN, GIM, DA, YECH, ZA, E, ET, TO) with their code points: no font the game ships has Armenian.
- In the Void: the platform's glass is clearer (alpha 0.5) so the wheels show under it; the crank stands on Ա's arbor at
  (−4.85, −2.0); Use runs `Cascade.read(wallet, LAU, the QING you came from)` (nine eth_calls from your wallet, one
  block; no wallet or LAU: the plates say why, nothing turns). The lift at 160° on the rim (rail segments 14–15 left out)
  goes to the deck at −5.2 m. A hop that fails leaves its wheel still, its plate "—".
- Shots: `--scene=res://scenes/places/void_place.tscn --view=antikythera|antikythera_top|antikythera_deck|crank
  [--qing=0x… --session=0x… --crank --frames=160]` (read-only: the crank's read is eth_calls). Tests:
  `tests/test_antikythera.gd` (her teeth and kinks, big numbers, readings, melody, plates, the layout holds together).

## 57. Her eight Srung-ma on the rim, with Tesla's machines (2026-12-06)

- Hers (verified): notebook `kronecker_graphs_krowz_vaesen…md` §7, "The 8 Tibetan Srung-ma Daemon QFN Receivers", one per
  pin pair: GZHI_RTSA (pins 1 & 2, Basics), CHU_TSHAD (3 & 4, Catchment Basin: "Tesla Rotary Spark-Weir"), RLANGS_SHUGS
  (5 & 6, Meniscus Latch: "Tesla Valvular Conduit Diode & 1,736 ns Bifilar Latch"), RTSA_THIG (7 & 8, "24-Disk Bladeless
  ReBAR"), GLOG_KHYIL (9 & 10, "108-Turn Extra-Coil & Telluric … Wardenclyffe … Standing Wave"), RANG_GUL (11 & 12,
  "Teleautomaton Syntonic AND-Gate … QING (16) × GWAT (4)"), THIG_LE (13 & 14, "Radiant-Matter Weyl & Apostolic Camera
  … Shutter"), DUS_KHOR (15 & 16, "Isochronous Antikythera"). `federal_syriac…blink10.md`: their strokes and Japanese
  twins (Gzhi/Sue 据 Set·Seat, Skor/Mawa 回 Turn·Orbit, Bkag/Tome 止 Latch·Detent, Gcud/Yori 縒 Ply·Braid, Khyil/Maki 巻
  Wind·Scroll, Gul/Furi 振 Swing·Dispatch, Phye/Ake 開 Open·Expose, Khor/Megu 巡 Circulate·Loop).
- Ours: each stands between its two pads (`RimGuardians.spot_of`, ~80 m out) with its apparatus behind it (a ground rod;
  a spinning electrode wheel; the one-way loop pipe with a pulse; 24 discs on a shaft; a lattice tower with its dome and
  coil; a radio boat in a basin with its two AND lamps; a tripod camera whose iris opens; a bronze wheel and the loop's
  eight lamps). The waking rule: awake only when BOTH pins are lit (level > 0: her AND gate); an unread bank leaves no
  daemon there (plate "—"), never a guess; the north bank with GWAT() 0 is hollow. Awake: arcs strike from the apparatus
  to its two pads every flicker (more often at higher levels) and its machine runs; asleep, it sits. Use: its stroke as a
  motion and a line (pins, levels, state, bank); visiting all eight ending at Khor closes the loop (a ring of lightning
  round the rim; `user://guardians.cfg` per QING; never written by tool runs). Levels are `QfnPackage.of(territory)`,
  as the pads draw them: territory state only. Romaji, not kanji (no CJK font shipped). In `GarageSite`'s keep-out.
- Shots: `--view=srungma[:k]` (default the first awake). Tests: `tests/test_rim_guardians.gd`.

## 58. Her embryo at the Core (2026-12-06)

- Hers (The QFNs Book vol III §XVII, verified; the stage table is in Mongolian): "16 active center balls + 240 endosperm
  reserve balls" mature across "4 Developmental Stages (Stage 0: 16 balls -> Stage 1: 64 balls -> Stage 2: 144 balls ->
  Stage 3: 256 balls) into Plant (Plantae, ZORSE-Stator ~80%), Animal (Animalia, ZORSE-Rotor ~75%), or Fungal (Fungi,
  ZORSE-Bridge 50/50%)", each stage guided by one of Scheuchzer's four applications and one Srung-ma (Chu-tshad,
  Rlangs-shugs, Rtsa-thig, Thig-le). Her stages: Plant: the seed whose trough drinks the first water; root and bud; the
  xylem sapling; the full tree that sets a new seed. Animal: blastula; the larva, "Cardinal Scheuchzer's Andrias" with its
  gill siphon; the young metamorph; the imago ("Scheuchzer +1000"). Fungi: a basidiospore on a ~210 mV sensor; the hypha
  along the X/Y lines; the mycelial net; the fruiting body whose ballistospore catapult launches a new embryo.
- Ours: stage = development tier − 1 (her 16/64/144/256 are the plaza's 4², 8², 12², 16² ball grids, `DevelopmentSite.BALLS`;
  Capital stays her adult); kingdom from `QfnPackage.of(t).balance` (rotor share ≥ 0.6 Animal, ≤ 0.4 Plant, between Fungus;
  nothing lit or read: no organism, plate "—"); it grows at the paddle's north-west (−15.5, −15.5); every shape; a verified
  Beat makes it pulse (the imago's eyes flare), a verified Su makes the fruiting body catapult a spore and the tree drop a
  seed. Territory state only.
- `CoreEmbryo` (`scripts/world/core/core_embryo.gd`), rebuilt by `territory_v2._grow_embryo` when the stage changes. Shots:
  `--view=embryo [--embryo=plant|animal|fungus:0..3]` (tools only, the plate says PREVIEW). Tests: `tests/test_core_embryo.gd`.


## 59. The look: top tier, not prototype (2026-12-06)

Asked for (2026-12-06: "buildings still look like garbage", "why do the graphics look so clunky", "I want everything top
tier not prototype"). Her QFN and auncient designs stay the subject; this is how they are built and lit. What made it read
as a prototype: code boxes with flat unlit colours, a neon outline on every edge, the territory's tint on everything at
full strength, labels up to 4× size out to 900 m, an empty plaza, and previews rendered at Medium.

- **Renderer** (`Config.QUALITY_PRESETS`, `Config.apply`): SSAO from Medium, screen-space reflections from High, SDFGI on
  Ultra (outdoors only), ACES tonemap (AgX lifted the night to a milky grey: reverted), a grade (contrast 1.08,
  saturation 0.96) and a wide soft bloom (threshold 0.95). Judge renders at `--quality=3`: the screenshot default is
  Medium and undersells everything.
- **A key light at night** (`DeepFieldSky._place_erisshine`): sunlight off Eris's ice from `ERIS_DIR`, a
  DirectionalLight3D "Erisshine" (pale blue, soft shadows from the preset), energy `ERISSHINE_MAX · eris_lit(sun) · night`
  (`eris_lit` = 0.5 − 0.5·dot(sun, Eris): full Eris when the sun is behind us).
- **Labels** (`LegibleLabels`): grow at most 1.5×, fade out between 30 and 180 m; plates and gate facts read up close
  (`NearLabel`).
- **Shopfronts** (`KitFacade`, `StorefrontKit`): the ground floor is the CC0 Sci-Fi MegaKit (window walls with real glass,
  cleared by `KitFacade.clear_glass`; `Column_Astra` either side of the door; a steel cornice), the block above steps back
  0.6 m. Kit walls are interior modules: rotate −90° about y so the detailed face (+x) faces out, position by `FACE_X`.
  Behind each window a room by interior mapping (`shop_window.gdshader` + `interior.gdshaderinc`: no geometry, the view
  ray is cast into a box; kinds 0 arcade cabinets with players at them, 1 pub shelves, 2 her pigeonholes, 3 chart
  screens, 4 a tower lobby; a second plane inside the room carries figures and desks). Walls are her package's moulding
  (`package_wall.gdshader` via `StorefrontKit.wall_material`: speckle, parting-line seams, ejector dimples, a bevel, a
  hairline edge). Canopies with downlights, cones that fade to the ground, light pools, sconces, roof gear.
- **Towers** (`BarColumns`, `TowerMesh`, `tower.gdshader`): width from the arc's room (`width_for`, tested: a full board
  of 24 never touches), three set-back sections over 10 m, steel cornices, a mast with its red light, a stone lobby
  facing the Core, a lit edge round the podium (`TowerMesh.frame`, the moiety's colour). The facade: glass 0.2 m behind
  dark mullions (the reveals drawn where the ray meets them), rooms with a desk, a screen, someone at some desks, blinds
  part way down in some; lit share `(0.06 + 0.4·energy)·(0.3 + 0.7·night)` by a fixed hash (the same for everyone); a fine
  accent line every fifth floor; corners dark with one hairline. Height is still the number.
- **Tower forms** (`BarColumns.FORMS`, by the wallet mod 3, the same for everyone): the slim chamfered block stepping
  back, a glass octagon stepping back, a straight shaft. Panes are shared out per face (`chamfer_k`, whole panes on every
  face); some floors work late (a fixed hash of the floor, more with the energy); lobbies are pale marble under a neutral
  white with two lifts and a desk.
- **The ground** (`RockField`, `deep_field_terrain.gdshader`): her moon's stones by the ten thousand: pebbles (a
  procedural 80-face stone in the scanned rock's texture, 45 m chunks ending at 60 m), rocks (the scan's lightest LOD,
  ending at 230 m) and solid boulders, placed by the address's hash through a 4 m occupancy grid (`occupancy`: roads,
  places, the towers' arc, the gates), pebbles allowed on the Core plain past the plaza. Near the eye the regolith shows
  (more albedo, deeper normals) and her engraved hatching fades in with distance (18–90 m), so at eye level it is
  ground, from the air her plate. `--view=land_near`.
- **Lights near surfaces**: an omni light a metre under a ceiling blows the ceiling out into white blobs: use downward
  spot lights (the swap hall). Mirror-like metal at a grazing angle toward Eris glints into a glowing strip (the die
  paddle): satin it.
- **The plaza** (`PlazaProps`, `CoreDressing`): glossy PBR paving (`metal_plate_02`), eight streetlamps with warm light
  and pools, four benches, crate and barrel clusters by the arcade and the Post Office (kit props).
- **Her package in metal**: leads are tin-plated metal shaped like a real lead (`PackageShell`); tie-bars gilded metal
  with a fine lit line (`QfnBody`).
- **Colour hierarchy**: the territory's tint at full strength only on hero pieces (signs, the Room's band, the Heart,
  the pads); inlays, edges and trims carry it dimmed (`CoreDressing.glow_dim`); lamps are warm white. An unshaded
  material's colour IS its brightness: its emission multiplier does not dim it, scale the colour.
- **Rules for new work**: no large unshaded flat-colour surfaces; lit lines are hairlines; prefer kit pieces and PBR
  textures (`assets/textures/polyhaven`) to code boxes; a new building gets a ground floor people could walk into.
- Shots: `--view=skyline|tower_close|arcade_front|post_front|storefront --quality=3`.

## 60. Her Specimen Book: something to find (2026-12-06)

Asked for: "sooner or later I'm just walking around the map, what's next". A field guide filled by exploring, after her
specimen books: `SpecimenBook` (pure catalogue + rules + your record), `BookWatch` (the world's eye), `SpecimenBookPanel`
(F6, `specimen_book`).

- **What there is to find** (46 entries + meteorites): her 19 organisms (ORIGO + QFN-01…18; her 4 red foils marked ★),
  her 18 segment packages + her 3 machines, her Srung-ma that can be awake now (six: the north bank's Gzhi and Skor are
  hollow on every territory while QING.GWAT() reads 0, `SpecimenBook.findable_guardians`). What a territory holds is pure (`SpecimenBook.finds_of`:
  `OrganismClass.k_of`, `Qingdom.of(q).quarters[].form`, `RimGuardians.wake`), the same for everyone.
- **How you find it**: arriving records the territory's organism; standing out on a quarter's land (past
  `QUARTER_FROM_M` = 130 m, the quarter by the dominant axis, north = −z) records its form; standing within 10 m of an
  awake Srung-ma records it; walking into a crater a chain-rolled shower left (`WeatherForecast.strikes`,
  `crater_count`) records its meteorite (`meteorite:<qing>:<window>:<i>`) and puts its glint out (`Crater.take_meteorite`;
  every crater now holds a glinting meteorite). Each find: a HUD ticker with the count and a chime (`FairSfx` streak; a
  fanfare for a rare one or a finished page).
- **Your record is yours**: `user://specimen_book.cfg`, one section per wallet ("guest" without one), each find with the
  territory and the head block. Never a chain fact; nothing else reads it. Tool runs write only with `--book-write`.
- **What's next**: the panel lists, for each missing entry, how many territories hold it and the best developed three
  (`DevelopmentSnapshot`) with a Warp; "HERE" when the territory you stand in holds it (and which quarter). The hunt index
  (`SpecimenBook.index_of`, ~940 territories) builds once a session on a worker thread (~5 s). The compass strip carries
  the missing quarters' forms (kingdom sigil + name) and the nearest unfound awake Srung-ma; a find takes it off.
- **Her segments marked on the land** (`QuarterSteles`): in each quarter shaped by a segment or machine, a dark stele at
  165 m on the axis, 14 m to the side farther from the road out, lit in the kingdom's colour: her sigil, the quarter, the
  segment's name, her ID and words, a ring and a faint beam to find it from afar; "✓ IN YOUR BOOK" once found (refreshed
  on each find). Rocks keep clear of it. Shot `--view=stele[:side]`.
- Checks: `tests/test_specimen_book.gd`; `tools/probe_book.gd -- --book-write` (walks every quarter and awake Srung-ma
  headlessly into a scratch book). Shot: `screenshot.gd -- --book[=organisms|forms|srungma|meteorites] [--book-write]`.

## 61. Regolith Rally: a checkpoint rally round the territory (2026-12-06)

Asked for alongside the Specimen Book ("more gameplay things"). `RallyPlan` (pure) + `RallySite` (at the pad).

- **The course** is the territory's own (`RallyPlan.course(start, places)`): the four quarters' far land at 200 m (where
  her segment chains lie, so a run also fills the book's quarters) and each road place (`territory_v2._road_places`:
  the fair, the swap hall, the landmark from Settlement), a place's checkpoint just outside its footprint on the Core's
  side (or its far side when that is too near the Core), clockwise round the Core from the start arch, home through the
  arch. Kept 30 m off the border; checkpoints within a pass of each other merge. Same for everyone.
- **A run**: drive a pad vehicle through the arch (9 m past the pad, on its outward side) and press Use. Each checkpoint
  is a beam of light (the next bright, the one after faint) with a ground ring of `PASS_M` = 13 m; its name and distance
  are on the compass (`RallySite.places()`, first in `_compass_places`) and a timer sits under the compass. A chime per
  checkpoint, a fanfare for a new best. Getting out abandons the run. The how-to card (`GameHowto`) opens on the start.
- **Times are yours**: `user://rally.cfg`, per territory and vehicle kind, on this machine; never posted, never a chain fact.
- **Your ghost** (`RallyGhost`, 2026-12-06): every run records the vehicle ten times a second (Core-relative position,
  heading, the body's pitch and roll; 7 floats a sample, up to 15 min). A new best (or the first run on a course with no
  ghost) is kept in `user://rally/<territory>_<vehicle>.ghost` with its checkpoint splits and the course's fingerprint
  (`course_key`: a ghost of another course is never shown). The next run in that vehicle shows it as light
  (`rally_ghost.gdshader`: additive, rim-lit, a slow scan of bands; no shadow, no collision), "YOUR BEST · 1:42.10" over it,
  and at each checkpoint your split against it (−1.23 ahead in green, +0.80 behind in red) in the ticker and the timer.
- Checks: `tests/test_rally.gd`; `tools/probe_rally.gd` (gets in the rover, carries it through every checkpoint, checks the
  finish, then a second run that must show the first as its ghost and split at every checkpoint; scratch files). Shots:
  `screenshot.gd -- --view=rally --rally [--rally-ghost=<kind>]` (the ghost a PREVIEW).

## 62. Daily Expeditions: a reason to come back (2026-12-06)

Asked for: "something to keep players engaged". `Expeditions` (pure + your log), driven by `BookWatch` and `RallySite`,
shown on the HUD tracker and the book's first page ("◆ Today's expeditions").

- **Three tasks a UTC day**, the same for everyone: `Expeditions.for_day(day, hash)` with SHA-256("expedition:<day>:<hash>")
  of the daily challenge's seed block (the first PulseChain block at or after 00:00 UTC, `DailySeed`); none until that
  block is read ("—" / "reading…"). Task 1 one of her 19 organisms (arrive in a territory of it), task 2 one of her 21
  segments and machines (walk out into a quarter shaped by it), task 3 a findable Srung-ma (stand by it awake) or a
  finished Regolith Rally. Each is in her catalogue, so the book's hunt list shows where to go (and "HERE").
- **Done by going there today**: `BookWatch.expedition_event(id)` fires for everything you stand by, already in your book
  or not, and `RallySite.finished` fires "rally". A ticker and a coin chime per task, a fanfare when the day is done.
- **Your log is yours**: `user://expeditions.cfg`, one section per wallet and day, `_complete` when all three are done.
  `streak` (complete days in a row ending today, or yesterday while today is open), `best_streak`, and titles from the
  best streak (3 Field hand, 7 Collector, 14 Naturalist, 30 Her apprentice) and the book's finished pages. Never a chain fact.
- The compass marks today's tasks that stand in this territory until done (even ones already in your book).
- On the front door: `ExpeditionCard` in the right column under NEXT (the three tasks with ✓/◆, done count, streak, time
  left; "Book ▸" opens the book on Today). It reads the day's block itself if nothing has yet.
- Checks: `tests/test_expeditions.gd`. Shot: `screenshot.gd -- --book=today` (reads the day's block).

## 63. Terraforming: Maria's concept, and why the game has no terraforming (2026-12-07)

**What Maria wrote** (email of Wed 28 Jan 2026, 4:44 PM and 4:57 PM, quoted in the owner's "Entropy Ai" thread with her; checked
word for word on 2026-12-07): "hardest unsolved problem is "terraforming" … how do we get to apparition layer 1, where specific
physics actions per-qing involving one or more token at a time combine to form physical accumulations of "interest" on the minter
token data storage systems", and: "the final concept of terraforming becomes first about forming terra on the minters, then
establishing firma via the personal gwaats of the qings, and then enabling "life" through a combined real-world IOT system using
the Yue and its future extension contracts to "safely" sandbox and then finalize complex activities with real-world and therefore
kyc-obsolete contexts". So, in her words:
- **terra**: per-QING token actions building up "interest" in the data stored on players' minter tokens;
- **firma**: the QINGs' personal GWATs (a GWAT follows `WORLD.Code`, which is not deployed);
- **life**: real-world IoT through the YUE and its future extension contracts.
She calls it unsolved; none of it is live. **On chain today, "terraform" means AFFECTION's own calls** (Alpha, Beta, Pi, Rho,
Generate, Upsilon: they update AFFECTION's own Faung through MATH and mint AFFECTION into its own reserve; no territory, bar,
Charge or range changes, §1). Her concept and those calls are not the same thing, and we have no source that joins them.

**The game's land game is retired** (0.9.10). From 0.9.8 to 0.9.9 the game had a "terraforming" game (`TerraformField`,
`TerraformBook`: stake a site on the land, firm it, bring it to life, as `🌱` room lines). It borrowed her three words only: its
staking, terraces and kingdoms were ours, and it matched neither her concept nor the chain's terraform calls. The owner asked for
direction "correct to the chain and Maria's files", so it is gone: the F8 action, the access step, the view, the code and its
tests. `🌱` lines already posted stay on chain as ordinary room lines; the game no longer draws them. Do not bring back a
"terraforming" mechanic unless it is one of: her concept made real (it needs minter-token storage, GWATs and WORLD, none live), or
AFFECTION's real calls, described as what they do.

**Also landed with 0.9.8 (unrelated to terraforming, kept here):**
- **Power out along the roads** (same day, "better infrastructure"): `UtilityLines` (built with the road lamps by
  `TerritoryRoads`) stands a pole every 44 m, 8.5 m off each road's centre line, from past the Core's ring (72 m) out to
  the places and gates, broken wherever a place stands; a crossarm, three glass insulators (a dotted line of light at
  night) and three conductors sagging 0.7 m (6 pieces a span). Four MultiMeshes in all; only the poles cast shadows.
  Scenery that follows the territory's own roads. Shot: `--view=power`.
- **Towers you can read** (IDEAS #16): every player's tower has a directory set into its podium's fascia over the lobby
  glass, facing the plaza: `#1 · 0x530c…f95f · ◆ · 13 FLOORS · 1,028,939,769 HYPOBAR` (`BarColumns.directory_text`, all
  from the bars read; near only, 55 m). Shot: `--view=lobby` (the tallest tower's lobby once the bars are read).

## 64. Her games: five things to play from her files (2026-12-06)

The owner: "still need more gameplay things … refer to marias files", then "Build everything". Five games, each from
something she drew or wrote; her figures are hers, the play (controls, scoring, which one stands where) is ours and says
so in each script's header. All free and local: nothing is signed or posted, bests stay on this machine
(`HerGames`, `user://her_games.cfg`, per game and territory). They share one frame, `HerGamePanel` (`scripts/games/her/`):
a dark glass panel, the how-to card (`GameHowto`), a fixed 10 Hz step (`_tick`) so a run is the same on any machine, Esc
leaves, Use plays again. In a territory `HerGameSpots` gives the nearest spot's prompt and opens it; in the Void,
`void_place._spot_at` ("moniac", "court") and `open_her_game`.

- **Her engine house** (`EngineSim` pure + `EnginePanel` + `EngineHouse`): her QFNs Book vol. I's seven steam engines
  (names, materials, formulas) and her MONIAC-FET interlock table: Siphon Overfill (head > 1.1 m or condensate > 2 g:
  the inflow clamps, the bypass opens), Pressure Surge (> 12 MPa: the relief trips, the throttle clamps), Tare Breach
  (ours as the cause: a boiler under 0.12 m arcs; the run ends, its Work halved). Run one for 60 s and deliver her
  cards' Work, 6,500,000 μJ (3 stars; 2 at 75 %, 1 at 50 %). Throttle W/S, inflow A/D, bypass Space. Throttling builds
  condensate: the bypass blows it down (a test plays a steady hand to 3 stars on all seven). Which engine stands here
  = YI # mod 7 (ours); the shaft's load each 10 s from the seed. The house stands in the east quarter (her Machine
  kingdom), 232 m out and 26 m off the axis road on its better side; a smoking stack, a turning flywheel, her engine's
  name over the door; compass "ENGINE". Shots `--view=engine`, `--view=engine_desk [--her-play]`.
- **Her trigrams' summits** (`Summits`): each wedge's range (§38d v3) has a top, the highest ground on a 4 m lattice
  190–320 m out along its diagonal; a cairn, its trigram's name and a thin beam stand there. Standing within 9 m (and
  no more than 4 m under it) takes that trigram's summit into the Specimen Book (`SpecimenBook` page "summits", her
  eight trigrams; `BookWatch`), and from 2026-12-07 a Daily Expedition may ask for one (`Expeditions.SUMMITS_FROM`; days
  before keep the tasks they had). The tops come from the land, the same for everyone. Shot `--view=summit[:0-3]`.
- **Her MONIAC, by hand** (`MoniacPuzzle` + `MoniacPanel`, on the Antikythera deck in the Void): her six chambers and
  her heads (Y 600, C 450, S 150, I 150, G 100, T 100 mm); all the water starts in Y; four valves (ours: savings, tax,
  interest, spending) set the flows, which are ours and set so her heads are the balance (`SOLUTION` [3,2,3,3], tested;
  no water made or lost). Bring every chamber within 12 % of her head and hold it through the seed's shocks for 120 s.
- **Her Cedar Bog, kept** (`BogKeeper` + `BogPanel`, at the bog's Sun station, east): her Gasp4 equations run a quarter
  year a season for three years, with three hands on them (ours): shade ×0.7–1.3, grazing and hunt ×0.6–1.4; the seed
  brings droughts, blooms, blights, plagues. Keep plants, herbivores and carnivores in health (bands round her balance)
  for points; a collapse ends it. A fixed-step RK4 (ours), not her GASP engine.
- **Her clockwork bears** (`BearDance` + `BearPanel`, at the Auncient Court in the Void): her five bears at her pitches
  (§54): the Judge ticks the beat, the other four sing, one lane each (her seating; A S W D or ← ↓ ↑ →). Tempo = 90 + 2 ×
  the territory's EDO-22 detent beats a minute; the song is the seed's, one a UTC day per territory. Windows 70/140 ms,
  combos (ours). The voices are synthesised sines at her pitches.
- Tools' stills: `--her-play` plays a short steady run and freezes it (PREVIEW; `HerGamePanel.preview` keeps no best).
  The Void: `--scene=res://scenes/places/void_place.tscn --her=moniac|court --her-play`; the territory: `--view=engine_desk|bog_keeper --her-play`.
  Panel text never goes under `FS_MIN` (`HerGamePanel.text` clamps it). Checks: `tests/test_her_games.gd`.

## 65. Her furnaces and her Court: reasons to get power tokens and AFFECTION and to grow the bars (2026-12-06)

The owner: "We need to reinforce getting power tokens. And affection, and increasing hypobar and epibar. Just make fun ways
to do that that kind of coincide with Maria's files and games." Every move below is a real one that already had its flow
(simulate from the wallet → sign → receipt → re-read); what is new is where it is done, why, and what it looks like. Nothing
here mints, discounts or rewards anything the chain does not: the bars move only by Su / a room line / Beat, the tokens
only by PulseX swaps and transfers. AFFECTION cannot be earned from the contracts by a player (its terraform ops mint into
its own reserve, §1); it is bought (PulseX), received (tips, wagers) and spent (tickets, drinks, tips).

- **Her furnace** (the engine house's door, `FurnaceDesk` on `HerDesk`): facts read with their block: Ω here (TerritoryState,
  Fornax held by the QING ÷ its Entropy: what a stoke adds to your Hypobar, the same for everyone), your bars here
  (Session.bars), your flywheel (Fornax on your LAU, `ReactorMoves.flywheel_lines`: each Su adds it ÷ your entropy to your
  Epibar; CHO rewrites your entropy on every call, so each stoke draws its own amount; wallet Fornax does not count), your
  AFFECTION, and her engine house's room board (top three). Moves: **Stoke** = `CoreActions.open_su` (the house fires on
  the bars that Su re-read: `actions.su_measured`, armed at the desk or within 45 m); **Feed** = `VenueActions.open_fuel`
  (+1/+5 Ω for everyone; owner-withdrawable, said); **Buy Fornax** / **Buy AFFECTION** = the Swap Hall's SwapPanel preset to
  the token (`SwapPanel.prefer`); **Put Fornax on your LAU** = HoldingsPanel preset wallet → LAU (`HoldingsLayer`,
  `HoldingsPanel.preset`); **a paid run** (below); **practice** (free). The house wears its furnace: a gauge over the door
  "HER FURNACE · Ω N a stoke · block B", smoke and the side mouth by Ω's digits (`EngineHouse.heat_of`; territory state),
  and a firing (`fire`: flywheel spin-up, sparks from the stack, the lamp) on a measured Su or a Fuel's receipt.
- **Paid runs of her engine** (`EnginePanel.paid`, `TicketCode.ENGINE` 12 = `EngineSim.CODE`, 1 Ⓐ to the QING through
  `ArcadePay.buy`): the ticket's hash seeds the run (`MidwayGame.seed_from_tx`); every control is a line in **her ledger**
  (`EngineSim.apply` / `ledger`: ops T t I i B, a filler n for 61 silent ticks; `MAX_EVENTS` 90 lines so the room line fits
  280 characters; full = the engine runs on as set). Posted with F (`fair_post`) through `TableBook.post`:
  `🎪 engine <mJ> <ticket> v1:<engine digit><(gap base 62, op)…>`; a room line is a CHOA.Chat, so posting it also grows your
  bars here. `FairBoard` reads, checks the ticket (ENGINE, no strip, paid in full), that the ledger's engine is the one that
  stands here (YI mod 7), and replays (`EngineSim.replay` → score_mj; out of order, unknown op, over the ledger, after the
  end = −1). The board shows on the desk. Practice runs keep only a local best.
  Interlock change (same day, before any line): the Siphon Overfill clamp now holds while the fault lasts plus 1 s
  (`OVERFILL_HOLD` 10), not a fixed 3 s; the fixed hold drained boilers dry and made steady play lose. `EnginePanel.steady_hand`
  (one control a half second, only when a gauge wanders) wins all seven engines inside the ledger (tested).
- **Her Court wound by Beat's holdings** (the Void's Court, `CourtDesk`; `AuncientCourt.set_wound`): the Judge keeps the Beat;
  her four singers stand for the four holdings META.Beat needs (`ReactorMoves.SINGERS`, ours): Witness A Fomalhaute (on your
  LAU), Witness B Fornax (on your LAU, more than dust), Juror 1 Tethys, Juror 2 qZů (anywhere). Each bear's verdict is
  Session.readiness's (one probe, one block); a failing singer sits still and silent, its label says what it needs
  (unread never stills one). Winding = buy at the Swap Hall's panel / put it on your LAU (`ReactorMoves.fix_for`). With all
  four wound the Judge's Beat is offered: `Moves.beat_preview` (Dione, Charge, Deimos, Yeo shown, its block), then
  `Wallet.send`, receipt status 1, Session re-read; the Court sings (`celebrate`). Beat reacts at Phobos: bars there grow.
  The free dance: a wound singer's lane scores double (`BearDance.lane_mult`, holdings read "ok" only).
- **Her furnaces across Dysnomia** (`FurnaceMap`: Fornax.balanceOf every QING, one Multicall3 at one block, kept 2 min):
  the Field's **Furnace** colour (ash = cold Ω 0, ember → white-gold by log10 Ω; unread dim) with a legend (block, how many
  burn, the hottest), a line on each QING's card ("HER FURNACE Ω … a stoke · #k of n lit · block"), and the levels panel's
  picks (the same read). Where a Su pays most Hypobar, and which furnace a Fuel would light.
- Checks: `tests/test_her_games.gd` (the ledger's replay and line, the ticket, the Court's fixes and double lanes, the
  furnace maths). Shots: `--view=engine|engine_desk [--session=0x…]`, the Void `--her=court_desk [--session=0x…]`, the Field
  `--field-color=furnace [--field-search=…]`.

## 66. A LAU's text, the order of the first steps, switching wallets (2026-12-07)

The owner, on 0.9.9: "its not letting me do symbols or emojis in my lau", then "i go to the next part to bind my lau to
wallet and it says would fail", "needs to be a disconnect wallet option so we can reconnect another one", and the
territory card still overlapping the activity feed. Measured with eth_call / trace_callMany from real wallets, nothing sent:
- **LAUFactory.New(name, symbol) takes any text** [live]: "Teddy 🐻"/"🐻", "★ Kr0wZ ★"/"✨🐻", "Plush"/"Ⓐ$¥" all simulate.
  The game's "letters and digits only" rule was ours and is gone; nothing is upper-cased any more (`LauText`, `ForgeCard`,
  `OnboardingPanel.tx_for`, `NothingPlan.forge_args` keep what was typed; a one-word FORGE's derived symbol is still its
  first four letters in capitals). Strings go as UTF-8 (`Abi`). Our limits: name 32 characters, symbol 16. The forge card
  has a row of signs and emoji to tap in (`LauText.PICKS`) and says Win + . / Ctrl + Cmd + Space opens the OS picker.
- **LAU.Username is at most 12 BYTES of UTF-8** [live]: "🐻🐻🐻" (12) passes; "🐻🐻🐻🐻" (16), "Teddy ✨🐻" (13) and
  "éééééééééééé" (24) revert 0xf14029c2 (the text, its length, 12). `LauText.username_problem` stops it before the wallet
  with the byte count ("a letter is 1, an accented letter 2, a symbol like ★ 3, an emoji 4").
- **CHO.Enter needs the username first** [live]: on a new LAU with none, `Username()` reverts 0x94c60c4a("Username") and so
  does `CHO.Enter(LAU)`; `trace_callMany [LAU.Username(x), CHO.Enter(LAU)]` from the owner succeeds. The beginning is now
  forge → **name (required)** → bind → wake → play (`Levels.LEVELS`, `OnboardingPanel.STEPS`, the Nothing's NAME STONE on the
  path before CHO'S RING). Before bind, the name step reads the forged LAU's own `Username()` (`Session.forged_named`: a
  revert = none, an RPC failure = null); once bound, named is true (Enter only takes a named LAU). §1's loop already had
  this order; the levels had bind first and naming optional.
- **The forged LAU is remembered per wallet** (identity.cfg `[forged]`), kept only while `owner(wallet)` reads true; with
  none remembered, `LauFinder.find` looks up the wallet's own LAUs once (one forged on the site or another machine). The old
  machine-wide key is read once for a wallet that owns it, then cleared.
- **Switching wallets**: the HUD wallet chip, once connected, opens a menu: Switch account (the page asks the wallet with
  `wallet_requestPermissions({eth_accounts})`, its account picker; wallets without it fall back to `eth_requestAccounts`),
  Disconnect (`Wallet.disconnect_wallet`; the next connect shows the picker: `WalletBridge.pick_next`), and bring the
  wallet window back. Session follows the new address (forged LAU, bars, readiness re-read).
- **The activity feed never covers the territory card**: it always starts under the card; what doesn't fit above the room
  dock gives way (oldest lines, then the online notices, then all but its header), re-fitted twice a second
  (`ActivityFeed._place/_fit`). Before, a tall card met a capped feed position and the feed rode over its last rows.

## 67. Your deck is your bars: the Bars Duel (2026-12-07)

The first build from `docs/DESIGN_SPINE_2026-12-07.md` (§3.4): Maria asked for "the most basic and general 'cards' game
possible" (NoNukes thread, 2026-06-15), and bars had no use beyond the towers. Now a player's bars are a deck.
- **`BarDeck`** (`scripts/games/cards/bar_deck.gd`, pure). A card is one QING and two chain numbers there: RAVEN = Hypobar,
  EAGLE = Epibar (her moieties, §44), each played as the floors of the tower it builds (`BarColumns.floors_for`, 0..16).
  **Your deck:** one card per QING in `Session.bars` (YUE.Bar over every QING, one Multicall at `bars_block`); your own
  numbers. **Dysnomia's deck** (the house): one card per territory in `DevelopmentSnapshot.addresses()` (new: shipped +
  cached), the known players' totals at the snapshot's block. Strongest first; the same bars give the same deck.
  `compare`: floors, then the exact bars (BigInt); only exactly equal bars go to the dice. Every card shows its block.
- **States, never a zero:** `BarDeck.blocker` names no wallet ("Connect a wallet: your deck is your bars."), unread
  ("Reading your bars…") and empty ("No bars yet: one Su at any QING deals you its card."). Dysnomia's deck unread → "—".
- **`BarsDuel`** (`scripts/arcade/bars_duel.gd`, cabinet "Bars Duel", first in the Card Duels box; the Folklore Duel's
  table dive). Your card from your pile, Dysnomia's from its own (one index space: yours 0..m−1, then the house's). A loss
  by ≥ 4 floors is a wound. The rules are the Folklore Duel's (ours). The same QING can meet itself: your share there
  against all its players' bars. The house is named DYSNOMIA, never "the moon" (the duel's copy test bans the word).
- **Hooks added to the shared duel** (`folklore_duel.gd`): `stat_count`, `tie_break`/`tie_text` (before the dice),
  `can_deal`/`empty_lines` (an empty table, nothing dealt), `_draw_pair`; titles shrink with their length. Folklore and
  ATLAS play as before.
- **`ArcadeGame.start_blocker()`** (new, "" = can start) → `ArcadeCabinet.start_blocker()` → `GamesPlace`: Play stays
  disabled with the reason in the menu, and `_start_run` refuses before `use_credit`, so **an empty deck never spends a
  credit**. The menu refreshes on `Session.changed` (your bars can land while it is open); the demo re-reads every 2 s.
- **Known gap:** `Session._read_bars` skips a QING whose sub-call failed, so a failed read there deals no card (a missing
  card, never a wrong one).
- Tests: `tests/test_bar_deck.gd`; the generic arcade harness (`test_arcade._new_game`) gives games with `use_decks` a
  fixed deck. Shots: `--scene=res://scenes/places/arcade_place.tscn --dive=bars_duel --dive-phase=inside|menu [--classic]
  [--session=0x…]` (measured 2026-12-07 with `0x18f6…3111`: Illinois Coin, your bars at block 28,244,528, against
  Dysnomia's Illinois Coin, 11 players' bars at the snapshot's 28,243,320).

## 68. Your wagon: the four Beat holdings as four wheels (2026-12-07)
The spine's second build (docs/DESIGN_SPINE_2026-12-07.md §3.3). "Can I Beat?" used to be a readiness diagnosis (verdict
words per holding). Now it is a wagon whose four wheels are the four holdings META.Beat needs (§4): Fomalhaute on your
LAU, Fornax on your LAU (more than dust), some Tethys anywhere, some qZů anywhere. **The wagon is ours** (the spine's
journey uses it next); the four holdings and the 0x12 panic are the chain's.
- **`Wagon`** (`scripts/state/wagon.gd`, pure) maps `Readiness.verdicts` to a wheel: **sound** (ok), **cracked** (thin,
  round: Beat can fail in some blocks), **off** (missing, dust, held in the wrong place: Beat panics 0x12), **grey**
  (not read). `Readiness.verdicts` reads an unread balance as zero, so `Wagon.wheel_state` checks
  `PlayerState.holdings_read`: a verdict that isn't a pass over a failed balance read is **grey, never off**. An absent
  holder (no LAU or YUE yet) is a true zero. The wagon's state comes before the wheels: no-wallet, reading, unknown,
  no-lau, no-yue, blocked (ZeroHoldings), then stuck / ready / fragile. **It rolls only on the probe's word**
  (`Readiness.state` ready/fragile), never from the wheels alone. Every headline carries the probe's block.
- **A wheel's fix** (`ReactorMoves.fix_for`): "place" (wallet → LAU, `HoldingsPanel` preset) only when the token sits
  in the wallet and a LAU exists; otherwise "buy" (the Swap Hall's `SwapPanel` preset, PulseX). A holding on the YUE
  can't come back (a YUE gives nothing back, §35), so it is bought. Nothing in the wagon writes; those panels keep the
  write rule.
- **`WagonView`** (`scripts/ui/wagon_view.gd`): a side view, the near wheels Fomalhaute and Fornax, the far ones Tethys
  and qZů. Sound wheels turn in their colour (ours), cracked ones are amber and split, off ones are an empty dashed red
  ring, unread ones grey. Below are one row per wheel (hidden when all four are sound) and the fix button. Under the Heart's Beat
  panel (`CoreActions._show_wagon`), refreshed on `Session.changed`. The HUD tracker's Beat line (`PlaySnapshot`
  "wagon" → `PlayLoop`) reads "your wagon: wheels 2/4 · off: Fomalhaute, Fornax" when the state is not-ready.
- Measured 2026-12-07: of 20 real players, 13 roll (`bunbun` with two cracked wheels: thin Fomalhaute, thin qZů);
  `DEOEK` (`0xb3d0…70d0`) is stuck with Fomalhaute and Fornax in the wallet (wrong place: "Put … on your LAU"); six
  have all four off. Shots: `--view=hud --open=beat --session=0xb3d08a184e4bff273f2ac451a2871a37cb3e70d0` (stuck),
  `…0x18f621662d6a1f23700ea32d146b32195dc33111` (rolls). Tests: `tests/test_wagon.gd`.

## 69. Every QING its own place: her organism's habitat and the latitude's climate (2026-12-07)
The owner: "why would we travel to all of them when they are relatively the same?" Measured: one template (the black plate,
the same quarter tints, the same buildings), lopsided inputs (473 of 943 Velella; Equisetum on 499 north quarters; one
founder made 559), and ~30 territories with bars. The full reading and plan: `docs/DESIGN_UNIQUE_QINGS_2026-12-07.md`.
- **Hers:** every one of her 18 organisms (`Qingdom.ORGANISMS`) is a sea creature with a real habitat, and her QFNs Book
  atlas (154 volumes of 36 FET cards, `entropy-ai-pulse/sources/maria/qfns-book/*.txt`, "ATLAS VOL nnn | FET a-b Vol n:
  title") has ~30 environment volumes: 60/75/82 vents, 63 plankton and comb jellies, 64 echinoderms, 76/85 sub-ice brine,
  77 karst, 78 glacio-volcanic, 79 salt flats ("Polygonal Halite Crust"), 83 bioluminescent abyss, 84 "Hadal Trench", 86
  cold seeps, 87 mud volcanoes, 88 "Deep-Pelagic Cranchiid", 89 hadopelagic comb jellies, 107/108 foraminifera. Her
  cards name some organisms there (glass squid → Vol 88 ×10, comb jelly → 89, radiolarian/siphonophore → 63).
- **Chain:** latitude = `HECKE.Compliment(Waat)` projected by `Coords` (the Field's own place): 243 polar (|lat| > 66),
  454 temperate, 246 tropical (|lat| ≤ 23).
- **`Habitat`** (`scripts/world/habitat/habitat.gd`, pure; the habitats, their look and their forms are ours): `of(q)` →
  {id, k, habitat, climate, ice}. 13 habitats cover k = 0..18 exactly once (test): frozen float-sea (1, 17), the glowing
  deep (2, 18), plankton bloom (3, 8), sea ice (4), ooze dunes (5), glass-sponge reef (6), warm shallows (7, 14),
  frozen pond (9), rocky reef (10, 11, 12), fossil bed (13), spore field (15), trench floor (16), the bare die (0, ORIGO:
  nothing grows). No Entropy → no habitat ("—"), never a guess. `climate(lat)`: band, a polar ice sheet, and the sun
  path's tilt = the latitude, signed, capped at 72° (a polar day keeps a low sun); unread keeps the old 28°.
- **Ground** (`DeepFieldTerrain.set_habitat`, also on a neighbour's land: its own habitat): the night body takes the
  habitat's two colours; `hab_pattern` 1 polygon cracks (jittered-cell edges, 14 m), 2 ripples, 3 growth rings, 4 pores,
  5 strata (by height), 6 the die grid (8 m), in `hab_tint`, off the Core plain (60–110 m fade); `hab_motes` bioluminescent
  specks (one candidate per 2 m cell, a fixed hash, slow twinkle); `ice_cover` = habitat ice + polar sheet (≤ 0.85), drawn
  as the frost rime (`max(frost, ice_cover)`, so a window's frost still shows on top).
- **Sky:** `DeepFieldSky.set_latitude(climate)`: `_place_sun` and `sun_fraction` use `sun_tilt`.
- **`HabitatField`** (`scripts/world/habitat/habitat_field.gd`): the habitat's forms (12 kinds, each one mesh of
  primitives in two surfaces, body + accent; the accent may glow) in colonies placed by a hash of the address, r ≥ 135 m
  from the Core, clear of `RockField.occupancy` (roads, places, the engine house), MultiMeshes in 90 m chunks ending at
  300 m (420 m for forms over 6.5 m), no colliders, no shadows. Counts scale with `Shares.crowd`. Sizes are
  1.4–8 m: at 724 m a side anything under ~2 m vanishes into the regolith (the first float-sea had 1–3 m sails and read
  as nothing). Seen from the plaza they hide behind the plain; `--view=habitat` frames the thickest colony.
- The territory card's line under the class: "frozen float-sea · temperate, 46.9°N" (`Habitat.line`); the Inspector
  (`Habitat.explain`) says what is hers, the chain's and ours. Tests: `tests/test_habitat.gd`.
- Specks: an emissive speck must keep its energy as it shrinks below a pixel (a fixed 6 cm sigma, brightness ×
  (0.06/σ)² once σ grows with the pixel footprint); a width that grows with distance carpets the far land.

## 70. Build only what exists: a Wild QING is a camp (2026-12-07, WP 13.7)
Measured: 889 of 942 territories are Wild (no bars; `development.json` lists only those with bars, so absence = Wild at
its block), yet every one stood a full arcade block and post office. Design note `docs/DESIGN_UNIQUE_QINGS_2026-12-07.md`
§4.4. Ours: which building at which tier, and the camp's look.
- **Rule** (`Development.SHOPS_AT` = 1, `Development.is_camp(t)`): below Outpost, or unmeasured (−1: a camp claims
  nothing), the shops are a camp; from Outpost (any Hypobar) the blocks stand. Bars only grow, so a camp only ever
  becomes a block. The swap hall's surveyed lot (already) follows the same rule.
- **Camp** (`CampKit`, `scripts/world/town/camp_kit.gd`): the arcade is a ridge tent in canvas washed with the habitat's
  tint (`CampKit.canvas(Habitat.of(record))`), under a scaffold on the block's footprint (x ±5.5, z −7…0; one mesh of
  tubes, `CampKit.tubes`) carrying a plank deck at `ArcadeRoof.ROOF_Y`, so Galactic Golf tees off on every territory;
  the door is a light curtain; lanterns. The post office is her booth (her panel 19 IS a booth): a lavender kiosk, a lit
  window and gold rail each side of the door, her sign on the roof, the crossed tally sticks. Every door leads into the
  same place as the block's. Sunny's Pub is her venue and stands at any tier.
- **Swap** (`ArcadeFront.set_tier`, `LedgerFront.set_tier`): the form is picked at build from the snapshot tier
  (`territory_v2._early_tier`), and a live read that raises the tier past Outpost takes the camp down and builds the block
  in place (`_built` child "Camp"/"Shop", "Booth"/"Office"); `door` is re-read at use. `CoreDressing.dress_arcade` and the
  office's `Solid` box belong to the block. Tests: `tests/test_camp.gd`. Shots: `--view=storefront|ground --qing=<a Wild
  QING>` (e.g. 🦝 0xf2efa1…).
- The Room's door already shows a cover (`core.set_door_closed`, from `QING.cover_charge`).

## 71. The town dressed in its token (2026-12-07, WP 13.8)
Chain: each QING's name and symbol are its asset token's ("<name> QING", "q<symbol>"), 943 distinct. Measured over
`territories.json`: 718 names in plain Latin, but their symbols often carry a picture (MrStu q🕊️, Ozymandias q👹,
Heavenly Dragon q天龍 🐉); 117 names are emoji/symbols (🦝, ☀️, ㉾ the mass founder's mark); the rest are written in 35+
scripts (Han, Hebrew, Armenian, Greek, Khmer, Syriac, Javanese, Deseret, Glagolitic, Cherokee, Brahmi, Cuneiform,
Bengali, Thaana, Ol Chiki…); three names hide zero-width characters ("a\u200bb"). Ours: what we read and where it hangs.
- **`TownDress.of(record)`** (`scripts/world/town/town_dress.gd`, pure) → {title (name less " QING"), mark (symbol less
  "q"), glyph, picture, script, rtl}; {} for an unread or empty name, and then nothing is hung. The glyph: the first
  picture (emoji/symbol blocks) in the mark, then the title; else the first letter of any script beyond Latin; else the
  title's initials (each word's first Latin letter or digit past punctuation), never upper-cased (§66). Graphemes come
  from the text server (`string_get_character_breaks`), so 🕊️, 👨🏻‍⚕️ and Javanese syllables stay whole; joiners,
  variation selectors and spaces are dropped. Every registry name yields a sign (test).
- **`TownBanners`** (child of the Core): a cloth banner on each of PlazaProps' eight lamps (two MultiMeshes), its front
  facing the Heart with the sign and the name as written (body font, word-wrapped), its back the sign alone; a picture
  keeps its own colours (modulate white), a letter takes the territory's tint. `TownBanners.blade(parent, at, d, tint)`:
  a projecting shop sign, both faces, on the arcade (block and camp) and the post office (office and booth). Fonts: glyphs
  beyond the bundled faces come from `DeepFieldTheme`'s system fallback (Noto / Noto CJK / Noto Color Emoji).
- Inspector: "Town dressing" (`TownDress.explain`). Shot: `--view=banners --qing=0x…` (from the plaza out to lamp 0 and the
  arcade). Tests: `tests/test_town_dress.gd`.

## 72. Local cards: each land deals its hexagram (2026-12-07, WP 13.9)
Hers: each of her 5,790 FET cards carries a YI hexagram (#0–63); every hexagram has 9–174 cards (all 64 used). Chain: a
territory's hexagram is Entropy mod 64 (`QfnPackage.of(q).hexagram`). Ours: the rule that the land deals its hexagram.
- `FetAtlas.of_yi(yi)` (card numbers, indexed once), `FetAtlas.local(record)` → {yi, name, gloss, cards}; {} while the
  Entropy is unread (never a guessed hexagram).
- ATLAS Duel (`atlas_duel.gd`): in a territory (`GameManager.territory_address` → Registry) your hand is dealt from the
  land's cards and the ATLAS from all 5,790 (`_draw_pair`); so your YI is the land's in every hand there: a land with a
  high hexagram is strong at YI, a low one weak, and you play it differently (ours, on purpose). The footer and dealer lines
  name the hand. Not in the daily rotation, so no server replay depends on it. `use_local(record)` for tests/previews.
  Shot: `--scene=res://scenes/places/arcade_place.tscn --qing=0x… --dive=atlas_duel --dive-phase=inside --classic`.

## 73. The journey: a route of QINGs, a Su at each stop (2026-12-07, WP 13.3)
Hers: the form (her WAGONBED, Oregon Trail; spine §3.3). Chain: each stop's stamp is your own Su's receipt (tx, block,
blockHash from `Wallet.send`), the end a Beat at the last stop. Ours: the routes along her trigrams, the trail events and
their marks, the card rule, the line format.
- `Journey` (`scripts/games/journey/journey.gd`, pure): `plan(wallet, stops, head)` (3–6 distinct QINGs) → `stamp(j, qing,
  tx, block, hash)` (only the next stop, only after the plan and the last stamp, a tx once) → `beat(j, qing, block)` (the last
  stop, after its stamp). The road after stop k: `event(j, k)` = `event_for(stamp k's blockHash, k, block)`, SHA-256
  ("trail:<hash>:<k>"): byte 0 % 10 picks clear (3) / dust storm (2) / broken axle (1) RAVEN, meteor shower (2) / methane
  frost (1) EAGLE, a stranger (1) either; byte 1 the mark (2–10 floors). `face(j, k, card)`: one of YOUR BarDeck cards, each
  once a journey, passes when its floors (the better two for the stranger) reach the mark; an event still open when the next
  stop is stamped is "missed". `leg_state`, `tally`, `summary`, `card_line`.
- The trail log is one room line, `🛞 trail <stamped>/<stops> <last stamp's tx> v1:<qing8>.<block36>[.<card8>p|f],…[+b.<block36>]`
  (≤ 280 chars at six stops); `parse` + `replay(parsed, {block: hash})` recompute the events from the blocks' hashes and
  refuse a card played on a clear road or twice. Posted by the player from the panel (`ChatFeed.submit`, the usual
  simulate → sign → receipt → read back).
- `Journey.suggest(here, rows)`: routes from here where each next stop's LOWER trigram is the last stop's UPPER trigram
  (hexagram = `yi_of`: Entropy mod 64 from its last six decimal digits, = `QfnPackage.of().hexagram`), most developed
  (DevelopmentSnapshot tier) first, variants broken by SHA-256 of the address. An unread hexagram suggests nothing.
- `JourneyBook` (`user://journeys.cfg`, per wallet): the current journey and the last 12. `CoreActions._do_su` →
  `_stamp_journey(res)` (HUD ticker "🛞 STOP i OF n STAMPED · … · on the road: <event>"); `beat_confirmed` → `on_beat`.
  The identity card's `trail` line. `JourneyPanel` (F8 `journey`): plan (three routes, Set out), under way (✓ stops with
  block/tx, warp to the next, each road's event with your cards, the wagon's `Wagon.short` at the end), post, file, abandon.
  Shots: `--journey=plan|trail` (trail = PREVIEW: real route and real block hashes, made-up txs and cards, nothing kept).

## 74. Her Iris, Thistle and Report Card (2026-12-07, WP 13.4)
Hers: the three words (spine §3.5). Ours: what fills them, arranged from reads the game already makes. `ReportCard`
(`scripts/state/report_card.gd`, pure) + `ReportCardPanel` (F9 `report_card`, three columns; also `/card` in the chat bar).
- Iris, pass or not yet: the beginning levels (`Levels.ladder(Levels.facts_now())`: all required done = passed; any
  "unknown" = "—", never a fail), her eight basins (`BasinRecord.kept`: her item #225 + basin, from a paid run's tx/block),
  the Seven Colours (all seven rooms solved in the Void's terminal: `FictionPanel.submit` → `ReportCard.keep_colours`,
  `user://iris.cfg`, never from a tool run). The Iris mark on others' name tags is NOT built: basins and the Seven Colours
  are kept on each player's own machine, so no one else could check them (it needs a shared, checked record first).
- Thistle, how you speak: your room lines from the Ledger's verified writes ("Room line at X" / "n room lines at X (one
  transaction)": count, rooms, last block and tx), signed by your wallet (tx.from). Only the Ledger's last `Ledger.KEEP`
  (40) writes on this machine; it says so. Nothing scores what anyone says.
- Report card, each row with its source and block: Su (`PlayerRecord.reactions`, "at least" when the scan stopped
  early), the streak (current, best), your bars as a deck (`BarDeck.of_bars`: cards, Σ RAVEN/EAGLE floors, bars block),
  Beats (the Ledger's verified "Beat at …"), journeys finished (`JourneyBook.past`, not abandoned, every stop stamped).
  Unread rows are "—". Shot: `--report --session=0x…` (real reads for that wallet).

## 75. The turn strip and the rooms' verbs (2026-12-07, WP 13.5)
Hers: the seven part names (axle, body, rim, tire, 4-box engine, 2-stroke fire, write-back) and the form (her MUD / SCUMM
rooms, ≤ her 14 verbs). Ours: the mapping of parts to steps, the verb tables, the typed form.
- `TurnStrip` (`scripts/ledger/turn_strip.gd`, pure): `verb_of(label)` reads a write's label ("Su at X", "n room lines at
  X (one transaction)", "Join (…)", "Swap …", …) as {verb, pays}; `parts(rec, who, where, lamps, threat)` → the seven
  parts: 1 who (your LAU's username as written), 2 where (this QING), 3 pays, 4 verb; 5 block (simulate lamp), 6 fire
  (sign), 7 write-back (receipt AND re-read: `Scheuchzer.lamps_of` = 4). `done(parts)` only when part 7 is lit: a receipt
  alone is not done (the truth contract). A failure lights its part as a threat. Drawn as one line over Cardinal
  Scheuchzer's lamps (`ScheuchzerLamps._strip`) on every write; the lamps' title no longer upper-cases names.
  Shot: `--scene=res://scenes/places/ledger_place.tscn --qing=0x… --ledger-preview=0..4|<threat>` (its label becomes
  "Su at <territory>", titled PREVIEW).
- `RoomVerbs` (`scripts/world/rooms/room_verbs.gd`, pure): one table per place (territory = the Core's ring, hall, void,
  arcade, pub, ledger), ≤ 6 verbs each, each with its key (bound: a test checks) and nouns (`go` takes a room in the
  territory, `out` in a place). `line(place, key_of)` is the HUD's "HERE · …" line over the key row (HudV2.set_verbs; the
  places' own in `PlaceBase.setup_hud`); `parse(place, "/go void")` → {verb, noun} or why not.
- Typed: a chat-bar line starting with "/" is a verb and is NEVER posted (`ChatFeed.submit` → `run_verb`): journey, card,
  history open here; the rest go to the scene's handler (`ChatFeed.set_verbs(place, handler)`): the territory's
  `_do_verb` (su/beat open their panels, nothing signs from a typed line; go walks there by the compass), the places'
  `PlaceBase._do_verb` (go out = the door; join = the chat bar's Join; the rest say where to walk and which key).
- Spine §3.2's other two items, arriving at the Core and the three-player party, are §76.

## 76. Arrival at the Core, and the party (her 3-Kid Coop) (2026-12-07, WP 13.10)
Hers: the "3-Kid Coop" (her header `tsfi_oregon_trail_maniac_skills_foundation.h`) and the spine's "your bears in the
room". Ours: what "together" means, the window, the server's book, the words.
- Arrival: a warp already landed 16 m from the Core. A border crossing used to land you just inside the border you came
  through (~360 m out); now `BorderRing.place_arrival` puts you on the ring road (`TerritoryRoads.RING_R`, 60 m) on the
  side you came from (`Neighbours.core_arrival(side, r)`: from the north border → (0, 60), facing the Core), and the
  ticker says "the road brings you to the Core". The outer land stays to be found. Shot: `--cross-from=n|e|s|w`.
- The party (`NetParty`, `scripts/net/net_party.gd`; protocol docs/SERVER.md §8f): the game server sees every join, so it
  forms parties and every member is told the same one. Rules: up to `MAX` 3 signed-in wallets (guests never); "together"
  = into the same QING within `WINDOW_S` (90 s) of the party's first arrival (a party of one stays open that long), or a
  "Join me" accepted (`expect_join`, `EXPECT_S` 180 s: you join the inviter's party if it has room); the QING's places
  ("qing/place" rooms) keep it; another QING, "/alone" (C_PARTY_LEAVE 62), the front door (C_LEAVE with no room left)
  or offline past the events' grace (`NetEvents.OFFLINE_GRACE_S`) leave it; one member left = no party. A reconnect
  inside the grace keeps it (the server re-tells the new connection).
- Shown: the dock's gold row under the tabs ("🐻 PARTY · maria · s⊕vereign"; its tooltip says arrived together,
  free, not on chain, and how to leave: `ChatFeedPanel._refresh_party`), a free room line on each change ("s⊕vereign arrived with you · a party of 2", "…went
  on alone", "your party ended", `NetParty.change_text`; never posted), and "🐻 " before a member's name tag
  (`RemotePlayer._in_party`). Names are the chain's for each verified wallet (`Net._on_party` → `LauNames`), never what
  the other game claimed, and never upper-cased. Nothing here is a chain fact: a party is company, not a share or a score.
- Checks: `tests/test_party.gd` (the book and the words), `tools/net_selftest.gd` (together, places, /alone, a guest,
  a reconnect inside the grace). Shot: `--party=<name>,<name> --session=0x…` (a PREVIEW party, nothing sent).

## 77. Practice journeys (2026-12-07, WP 13.11)
The spine's caution (§6): "practice journeys (no wallet, nothing signed) must exist, as for the fair's games". Ours, all
of it: a practice journey is the same road for free.
- `Journey.plan(…, practice = true)`; `Journey.arrive(j, qing, block, hash)` stamps the next stop by ARRIVING there:
  `JourneyArrival.stamp_here` reads the head block once you land (eth_getBlockByNumber "latest": number and hash; up to 4
  reads 6 s apart until a block newer than the last stamp; unread = not stamped, never a made-up block). The first stop
  is stamped at "Practise" (you stand there); `territory_v2._practice_stop` stamps the rest on a fresh arrival (not on
  coming out of a place, never in a tool run).
- The trail events come from those blocks' hashes exactly as for a real journey (`event_for`). You face them with the
  house's hand: `Journey.practice_hand(j, house)` = PRACTICE_HAND (6) of Dysnomia's cards (`BarDeck.of_snapshot`, the
  territories' totals as tower floors) picked by SHA-256("hand:<first stamp's hash>:<i>"); your own cards stay home and
  the house's never play on a real journey (`_playable`).
- No Beat, no room line (`line` is ""), never on the report card (`ReportCard` skips practice); `Journey.stamp` refuses a
  practice journey and `arrive` refuses a real one. The panel's routes each have "Set out" (a wallet) and "Practise"
  (always). Shot: `--journey=practice` (PREVIEW: real route, blocks, hashes and house cards; the arrivals are the picture's).

## 78. The first hour (2026-12-07, WP 13.12)
The spine (§4): "Hide from the first hour: the Field's colour modes, seasons, radar modes, F-key panels beyond F2. The
first hour is: the Nothing → a town → one Su → your first card → a first journey." Ours: what ends it, what is hidden.
- `FirstHour` (`scripts/state/first_hour.gd`): over at your first card (a Su made: `Session.bars` read and non-empty), after
  `MINUTES` (60) of play on this machine (`tick` from the HUD), or with Settings › Graphics › "Show everything"
  (`Config.show_everything`); once over it stays over (`user://first_hour.cfg`). Unread bars end nothing; every hidden
  thing is an extra, never a move, so nothing is locked. Tool runs see everything (`--first-hour` previews it).
- Hidden until then: F3 the performance overlay, F6 the Specimen Book, F9 the report card, F10 photo mode
  (`FirstHour.HIDDEN`: the key says when it comes instead, on the ticker; the F1 list leaves them out; the Esc menu has
  no photo items), the radar's DYSNOMIA mode (`radar_modes`), the Field's colour modes but Organism. Seasons were already
  opt-in (`Config.season_on_clock`). Not hidden, ours: F4 (the beginning levels) and F8 (the journey): they ARE the
  first hour. Shots: `--scene=res://scenes/field/field.tscn --first-hour`, `--first-hour --toggle=help`.

## 79. The Phase 9 screenshot review (2026-12-07, REWORK_PLAN §6.6)
Every Phase 9 WP was rendered (lavapipe, 1280×720, MrStu QING, a read-only session) and judged against the house rules
(type never under `FS_MIN`, nothing off-screen, no third-party names in the game's text, unread = "—", PREVIEW on made-up
pictures). New screenshot flags for these views: `--guide=acts|money|cascade|notes` (the Guide's page, cascade read
waited for), `--rings` (the Field's Rings I–V), `--cipher[=N]` (the Room's cipher, N exponent guesses), `--lever` (the
"why your bars moved" card from a real Fornax read at the head; PREVIEW), `--alias=<name>` (the token alias, written to a
scratch file that is deleted after).
- Fine as built: 9.2 the lever (the LAU's Fornax shows "—" until the LAU is read), 9.5 the Pact Forge, 9.6/9.7 the acts
  page, 9.11 the Long Trail cart, 9.12 the cipher, 9.15 the alias (the token card's mono text is `MonoLabel`, at the floor).
- Fixed: the Guide (9.1/9.13) overflowed the right edge in a territory (it was placed at x = −560 from an anchor of 0):
  now anchored top-right, 520 wide, its tabs on their own row under the title; over the world it ends above the key
  hints and its pages scroll (`GuidePanel.fit_screen`; the front door's column scrolls itself, so there it still grows). The identity card's sigil (9.3) row
  squeezed the verdict beside the name: the verdict line sits under the name, and the stat grid is two columns only when
  the card is ≥ 600 wide. The Seal (9.4) drew its slot numbers, riddle and disclaimer at 9–13 px: now `FS_MIN`/
  `FS_LEAD`/`FS_CAPTION` in `MUTED`. Rings I–V (9.9) drew ring names at 9–12 px: now `FS_MIN`/`FS_CAPTION`, the captions
  in `MUTED`, each ring's label on its own line in the gap before its first name, and the Field's finder steps aside
  while the rings are shown; the Field's own legend and mono lines (12–13 px) went to `FS_MIN` and the legend got shorter. The Folklore
  Duel (9.10) looked from high behind one seat: the dealer's sign (a one-line text far wider than its board) sat under
  the round's headline and the cards were specks; the camera now sits between both seats, close over the hands,
  `CardTable3D`'s dealer sign wraps to its board (smaller type for a long line), and the floating stat name shows only
  while you pick (the verdict headline names it after). The biorhythm cabinet's title named a third-party game: now
  "Biorhythms" (spine §6).

## 80. The later moves as levels (2026-12-07, WP 13.13)
12.6 left five moves "for when their facts are read per wallet": a first room line, a Beat, a fair round, a border
crossing, Fuel. What the chain keeps of each was measured from real receipts on 2026-12-07:
- **A room line** (`CHOA.Chat(QING, line)`): three logs: the QING mints its own token to itself, the QING's `LogEvent`
  (0xb916…, nothing indexed: the speaker's Soul is in the data), and **CHOA's 0-value Transfer(CHOA → the poster's YUE)**.
  No YUE mint, so a chat is not in the YUE record. 22,805 room lines from 935 emitters since block 21M is too many to scan
  for a Soul each session; the CHOA Transfer is topic-indexed, so one scan finds a wallet's candidates: CHOA,
  [Transfer, CHOA, YUE]. Bot contracts make CHOA Transfers too (to themselves, in AFFECTION/CHOA shuffles), so a
  candidate counts only when its receipt also holds a room LogEvent from a known QING (`MoveLog.room_in`).
- **A Beat** (`META.Beat(uint256)`, 0xd5215e06): **no logs at all** (two of bunbun's Beats, both status 1, zero logs; META
  has emitted 7 logs ever, at its creation). Nothing a scan can find. A Beat counts from a receipt this machine verified
  (CoreActions → `MoveLog.add_beat`) or from a tx hash the player gives in the levels panel ("YOUR BEAT"), checked on the
  chain: from = the wallet, to = META, the Beat selector, status 1 (`MoveLog.beat_ok`/`prove_beat`). Otherwise "—", never
  "no".
- **Fuel**: a Fornax Transfer from the wallet (or its LAU) to a known QING, value > 0 (0-value Fornax transfers to QINGs
  exist and do not count). **A fair round**: a coded AFFECTION ticket for a midway game (`TicketCode.is_fair` and
  `Prices.covers`), from the wallet or LAU to a known QING, from `FairProgress.FROM_BLOCK`. Both are one topic-filtered
  scan on the token (topic1 = [wallet, LAU]).
- **The border crossing** is a walk: nothing on chain records it. Its place is **a first journey** (the spine's first
  hour ends with one): a finished, real (not practice, not abandoned) journey in `JourneyBook`, whose stops are Su
  receipts. Kept on this machine, so none here is "—".
- `MoveLog` keeps each find with its tx and block in `user://move_log.cfg` (per wallet; past logs never change), and a
  scan that found nothing keeps the block it read to, so later reads take only the tail. Room candidates are confirmed
  oldest first, `ROOM_CHECKS` (4) receipts a read; past those the scan resumes there next time. A failed read is never
  kept. `Session.moves` is read with the YUE record; `Levels.moves_facts(…, moves)` takes `MoveLog.facts()`.
- The ladder past the beginning is twelve: second QING · a room line · a fair round · three days · three QINGs · Fuel ·
  a first journey · lead a board · a Beat · seven days · ten QINGs · first on Dysnomia. A row's note says where and in
  which block a found move was made.
- Check: `tools/live_move_log.gd [-- --wallet=0x… --beat=0x…]` (read-only, a scratch cache deleted after). On the head
  of 2026-12-07 a full read took ~15 s; 0x18f6…3111 shows all three (room line at enter teh QING, block 23,721,210; Fuel
  at Zürich QING, 25,578,687; a fair ticket at RatKing QING, 28,145,023); bunbun's Beat tx 0x50af…4b49 proves.
  Tests: `tests/test_move_log.gd`, `test_levels.gd::test_later_moves`. Shot: `--levels --session=0x…` (waits for the read).

## 81. WORLD and WAR prep: the rules and the war table (2026-12-07, Phase 14.1–14.2)

WORLD, WAR, VITUS, H2O and GWAT are **not deployed** (deployer nonce 712). The game is preparing a siege at each QING from
her contract listing (entropy-ai-pulse `dysnomia-knowledge.js` worldContract / warContract / gwatContract, and
`docs/dysnomia-game/WORLD_LAUNCH_REVIEW.md` §5). Everything is PREVIEW until World watch verifies a wired WORLD.
- **War in her contracts** is not combat. There are no hit points, nothing is destroyed and no tokens are taken:
  - **Taking a cell** = `WORLD.Code(lat, lon, QING)`: Su (+1 YUE, your bars grow), Beat (panics without the four
    holdings: revert), the range square ±Yeo (OutOfRange: revert), Charge 0 → returns (gas spent), then **Charge ≥ the
    cell's value** → the cell grows by **your** Hypobar here (Su's returned total), Dione VITUS to your YUE, Deimos credit
    at that latitude. Below it: nothing coded, no revert (Su and Beat still happened).
  - **The roll** is Charge = modExp(QI, MAI, Fomalhaute on your LAU): new every block, in [0, Fomalhaute); exactly 1 with
    none of this QING's token on your LAU (so only an empty cell); 0 without Fomalhaute on the LAU.
  - Cells hold a value (Bun), not an owner. Credits are per (latitude, coder, QING) (Buzz). "Who holds a cell" can only
    be derived: the last Code there whose receipt mints VITUS. Never show an owner the chain doesn't record.
  - **A raid** = `WAR.Faa(QING, Position)`: Position is a place on the QING's **creator ladder** (Tail walks the
    latitudes coded for it, then every coder at each latitude, any QING's, with their credit for THIS QING), not a cell.
    No creator there → returns 0. Otherwise Eta runs, the roll is modExp(Phoebe, Charge, Meridians(89)), and a roll above
    the position's mark mints Iota H2O to your YUE and adds Chao to the global CO2.
  - **A keep** = `GWAT.Gwat(QING, Lin)`: one per QING per YUE, not for a forbidden asset, spawned at the raid's Waat
    unless it is a multiple of MAP.Offset (so no creator → fails) or taken; named "<Username>'s <AssetName> GWAT",
    symbol "骨<SYMBOL>", drain-locked forever.
- **Open points** the launch kit (6.3/14.4) must answer before the game relies on them: Code's argument order (the
  Compliment words' order); whether `_creation`/`_cauda` push as `WorldRules.apply` reads them; whether Faa stores its
  mark (her listing compares with `_taan` but shows no store: if nothing stores, every raid on a creator with a roll > 0
  strikes); whether a 0 Dione mint leaves a log (the claim reader's success test).
- `WorldRules` (pure): `code(inp)` step by step → revert / no-op / taken / held with its steps; `charge_kind`,
  `roll_share(ceiling, value)` (the share of an EVEN roll that beats a cell: our assumption about modExp, always labelled
  so), `in_range_offset`, `in_range` on full int256 coordinates, `reach_on_board`; a ledger simulation (`ledger`, `apply`,
  `cell`, `ladder`, `tail`) for tests now and replaying indexed claims later. `WarRules` (pure): `faa`, `gwat`,
  `gwat_name`, `gwat_symbol`. Tests: `tests/test_world_rules.gd`.
- **The war table** (`WarTable` + `WarBoard`, `scripts/ui/war/`): Use at the World plinth → "Open the war table"
  (`CoreActions.open_war`; Code stays disabled with its evidence). YOUR SHEET: reach (Yeo, META.Beat), roll (CHEON.Su's
  Charge and its kind), roll ceiling (Fomalhaute on your LAU), stake (Hypobar here after a Su), loot (Dione), renown
  (Deimos), wheels (`Wagon.short`), each with its source and block, "—" unread. The board: 9 × 9 cells round the centre,
  your reach drawn (and "past this board" beyond ±4). THE ROLL at a picked cell against an empty cell (every cell at
  launch, which is certain: WORLD has no state yet) or, cycled, a cell a player here took first with their Hypobar here
  now (a what-if, named so). THE RAID and YOUR KEEP's name (the asset's name()/symbol() read). Shot:
  `--scene=res://scenes/territory/territory_v2.tscn --qing=0x… --session=0x… --open=war --frames=240`.
- Live sample (block 28,250,819, MrStu QING): 0x18f6…3111, all four wheels on, reads reach ±0 (the centre cell only),
  roll exactly 1 (none of MrStu's token on its LAU, so it could take only an empty cell), roll ceiling 8,999,046,532,045,885,637
  wei of Fomalhaute, stake 66 Hypobar, loot 66 VITUS, renown 0. DEOEK (0xb3d0…70d0) there: Beat panics (no Fomalhaute or
  Fornax on its LAU), so any Code would revert. A player's Hypobar at a QING runs from tens to millions (the same wallet's
  at Zürich QING: 3,888,664 at block 28,251,259) while a real roll runs up to ~10^16: once a player holds this QING's
  token on the LAU, a cell banked with bars falls to almost any roll; a roll of 1 only takes empty cells.

### 14.3 the cell reader and 14.4 the launch-day smoke (2026-12-08)
- **`LaunchSmoke`** (pure) + **`tools/world_launch_smoke.gd`** (read-only, eth_call only, from a ready wallet; default
  0x18f6…3111 at Zürich QING). It settles the open points: **order** from a far Code's `OutOfRange(QingLatitude,
  QingLongitude, Range)` revert (the contract names its own centre: "registry" = Code(lat_word, lon_word), "swapped" =
  Code(lon_word, lat_word), the order `CoreActions.code_call` has always sent); **push** from ONE Multicall3 call
  (VITUS balance, Code at the centre, Bun, Buzz(lat, YUE, QING), Tail(QING, 0), VITUS balance); **mark** from one call
  (Code, then Faa ×3 with H2O.balanceOf(YUE) between: a strike on a roll not above an earlier one = no mark stored);
  **noop** from Code with Fomalhaute's storage emptied by a state override. The answers go into `WorldRules.LAUNCH`
  (block, order, push, mark, noop) by hand after a person reads the run. Without a wired WORLD it prints World watch's
  headline and exits 0; a `--world=` that is not wired to CHEON/META/MAP stops it (exit 1).
- **Checked today** (`-- --check-override`, block 28,251,259): the public node takes eth_call state overrides
  (`{FOMALHAUTE: {state: {}}}` turns 0x18f6…'s Beat at Phobos into Panic 0x12), and one aggregate3 call keeps state
  between its calls (Bar, Su, Bar: Hypobar 0x3b5618 → 0x3ba1a9). **Node quirk**: `stateDiff` will not take a 32-byte
  value with leading zero digits ("hex number with leading zero digits"), nor a short one ("odd length … common.Hash"),
  so a single slot cannot be set to 0 or any small number; only `state: {}` (all of the contract's storage empty for
  that call) zeroes a balance. `LaunchSmoke.balance_slot` (keccak(abi.encode(holder, 1)), checked against ethers) is
  for large nonzero overrides only.
- **`WorldCells`** (Phase 14.3): once World watch verifies a wired WORLD, one Multicall3 call at one block reads the
  board: Bun ×81, Buzz(lat, YUE, QING) ×9, Tail(QING, 0…31). A failed call leaves its cell "—". Who took a cell last is
  not on chain: the site's `/api/world-claims?qing=` lists the latest Code per cell (an accelerator), and a take is shown
  only when that tx's receipt holds VITUS's mint (Transfer from 0x0, from `World.found.WORLD.points.vitus`) to a YUE
  (`capture_in`). A Code that took nothing (a roll below the cell, roll 0) mints nothing and shows no take. OPEN: a
  0-Dione take may mint nothing visible; then the receipt test misses it (the smoke's push step shows the VITUS delta).
  Board axes: di along Code's first argument from `LaunchSmoke.centre_args(WorldRules.LAUNCH.order, …)`.
- The war table reads `WorldCells` when World watch is live: the badge says LIVE with the block, the roll's default
  opponent is the cell as WORLD holds it (its Bun; "—" unread = no outcome), the board tints cells with banked bars and
  dots confirmed takes, the raid line counts the ladder's creators and your credit at that latitude. Until launch none
  of it runs. The live view is tested by its pure parts only (`tests/test_world_cells.gd`); it has not been seen on
  screen, because showing it now would need invented cells.
- Selectors added from the site's keccak: `Bun(int256,int256,address)` 0xdc192860, `Buzz(int256,address,address)`
  0xc4d0b30c, `Tail(address,uint256)` 0xe11e8dd8, `CO2()` 0x8293989e.

### 14.5 war-ready and the muster (2026-12-08)
- **Ready for WORLD** (`WarReady`, level 13 of the moves, after "Make the Heart beat"): WORLD.Code makes Su then Beat
  before anything else, so the game asks those two now, from the wallet (tx.origin), at your top 3 QINGs by Hypobar
  (`Session.bars`), in ONE Multicall3 call at one block (`WarReady.probe`, read by `Session` with the move log, every
  5 min at most). Ready at a QING = Beat does not panic and Su's Charge ≥ 1: `WorldRules.code` at the centre of an
  empty board says "taken" (every cell is 0 at launch; Charge 0 returns first). The row says where, the reach (±Yeo)
  and whether the roll is 1 (empty cells only) or a real roll, with the block. A QING whose calls did not run is "—";
  none read = unknown, never "no". It is a state, not a move: it can go back to "not yet" (a holding sold, Fomalhaute
  moved off the LAU). Live sample (block 28,251,378): 0x18f6…3111 is ready at Zürich QING (reach
  ±985,324,138,456,370,279, roll 1: empty cells only) and at MrStu QING (roll 1).
- **The launch alert**: `World.launched` (World watch verified a wired WORLD) → `Alerts.raise("world")`: a toast, a note
  under the bell, the crown cue, the taskbar flash; ONCE per WORLD address on this computer (`AlertPrefs.world_seen` in
  `user://alerts.cfg`), switchable in F2 · Online & voice. Tool runs and `--session=` views neither announce nor
  remember. The words (`WarReady.launch_alert`) say Code still waits for the launch checks (`WorldRules.LAUNCH`).
- **The muster** (`NetParty`, SERVER.md §8f): a party member marks one cell of the war table's 9 × 9 board
  (`C_PARTY_MARK` 63 `{di, dj}` | `{clear: true}`, |di|, |dj| ≤ 4; feature "muster"); the server keeps one mark per
  party (a new one replaces it; it ends with the party) and sends it in `S_PARTY` as `mark: {di, dj, by}`. Clients keep
  a mark only from a member and on the board. The war table draws a pennant on the cell and a line under the board
  ("⚑ MUSTER · maria marked (+1, −2) · party of 2 · a target, not a claim: only a Code's receipt holds a cell") with
  "Mark this cell for my party" / "Clear the mark"; the room gets a free 🐻 line. Coordination only: no claim, owner,
  score or chain fact rides on a mark. Shot: `--open=war --muster=<di>,<dj> --session=0x… --frames=240` (PREVIEW party).

### 14.6 the board in the world and the siege (2026-12-08)
- **Pillars** (`WorldLattice`, the lattice round the Heart, 3 m a cell, the 9 × 9 board at its middle: di → east, dj →
  north = −Z, as the war table draws it): once World watch reads WORLD live, `WorldCells.read(…, yue = "")` every 120 s
  (no viewer's YUE: the land shows territory state only). Every cell read with a value > 0 stands a lit rod (walk-through,
  0.12 m: light, not a wall), height 0.6 + 0.9·log10(Bun) m, capped at 14 m; a gold ring at its foot where a take is
  confirmed by its receipt (VITUS's mint). Zero and unread cells stand nothing. The cell under the plinth (0, +4) stands on
  the plinth's top. The plinth's label: "LIVE · N cells held · read at block B". Before launch: nothing.
- **Keeps** (OPEN): bone pillars round the lattice (radius 24.5 m, up to 8) for registry QINGs that read `GWAT()` true and
  whose name/symbol are her listing's keep of THIS QING's asset ("<user>'s <asset> GWAT", 骨<SYMBOL>). The match on name is
  ours until a real keep shows how GWAT names it; the registry's GWAT read defaults to false on a failed read, so a failure
  hides a keep, never invents one.
- **The siege** (`Siege`, `SiegePanel`, "Siege…" in the war table's muster row once the party has a mark): the turn order is
  OURS: the party's members in the server's order (arrival), each a TAKE (Code at the mark), then each a RAID (WAR.Faa at
  this QING): 2 × members turns. A member reports a turn's tx (pasted, or by the game once Code is wired); the game server
  keeps up to 12 hashes with the mark (`NetParty.C_PARTY_TURN` 64 `{tx}`, feature "siege"; a new mark or a clear starts
  over) and passes them on. Each client reads `eth_getTransactionByHash` + the receipt and counts a turn only when it is
  from that member, status 1, to WORLD with Code's calldata at the mark's cell and this QING (result "taken" with VITUS's
  mint, else "no take"), or to WAR with Faa on this QING. A proven turn played before the turn before it is "out of turn"
  (real, not counted). Before launch nothing can be checked: turns wait, hashes show as unchecked.
- Shots: `--view=lattice --world-board` (PREVIEW pillars + a keep: the plinth says PREVIEW), `--open=war --siege=<n>
  [--muster=di,dj] --session=0x…` (a PREVIEW party with n PREVIEW proofs; the panel's line says PREVIEW).

## 82. Alerts you can act on (2026-12-08, WP 15.1)

- Every note under the bell has one button, and its toast has the same action (a "▸ …" line; a click does it).
  Invites and games keep their own row (`NotificationPanel._actions`). `NoteAction.of(note, ctx)` is pure (tested),
  and `Alerts.action_for` / `Alerts.note_ctx` give it the here and now:
  - **mention:** "Open at the line" here, or "Go and read it" (travel, then the history opens at the line:
    `Alerts.pending_line`).
  - **arrive:** "Go to <place>", or "Say hello" when you are already there (the chat bar).
  - **crown:** "Win it back" opens What's worth doing (`territory_v2.open_opportunities`, the front door's "opps"):
    leads within reach, the Su to pass at one block. Where no panel opens, it goes to that QING.
  - **world:** "Open the war table [at <QING>]": the war table opens here, or on arrival at your top QING by Hypobar
    (`NoteAction.war_qing`, `Alerts.pending_war` → `territory_v2.open_war_table`). With no QING of yours the button
    is disabled and says why; a toast offers no disabled action.
- Alert notes carry `place` (the QING's name) beside `go`, so the label can name it; an unread name shows the short address.
- Shots: `--note-actions[=panel|toast]` (PREVIEW notes of each kind, labelled PREVIEW; nothing read, raised or sent).

## 83. Meetings: a time everyone shares is a block (2026-12-08, WP 15.2)

- **What a meeting is:** an ordinary room line, `📅 meet <block> <words>`, posted like any line (CHOA.Chat through the
  outbox: simulate → sign → receipt → re-read).
  - The block is the fact. A time in minutes is an estimate at 10 s a block (`BlockClock.BLOCK_S`) and always says "≈".
  - A line counts only when its block comes after the line's own block, and at most a week later (`Meeting.AHEAD_MAX`,
    60,480 blocks). A meeting named in the past is just a line.
- **States** (`Meeting.state`, from the head block):
  - upcoming
  - soon: within 60 blocks, about 10 min
  - now: within ±30 blocks
  - past
  - "—" while the head is not read
- **Calling one:** `/meet in 30 <words>` in the chat bar. It also takes `/meet 2h …`, `/meet 90m …`, `/meet #<block> …`,
  or a bare block over a million (`Meeting.from_verb`). It works in any room, whatever the bar's mode
  (`ChatFeed.call_meeting`); the line always goes to the room you're in.
- **Where meetings come from** (`Alerts.meetings`):
  - one look back over your rooms for a week of blocks, after the away read (`_scan_meetings`, once per wallet);
  - then the tail Alerts already runs (`_watch`), the room you're in (its read lines and new ones), all through `_meet_line`.
- **What a meeting shows:**
  - Alerts kind "meeting" at "soon", once per meeting. It can be switched off (`AlertPrefs`). Its button: go to that
    QING (none when you are there).
  - The act tracker's top line: the soonest meeting. It is never trimmed: rare and timed.
  - The front door's MEETINGS card (`MeetingCard`, with Go).
  - While it is "now", a beacon on the plaza opposite the Steward (`MeetingBeacon`, child of the Core, an `ActBeacon`
    of kind "meeting").
- **Limits:**
  - A visitor who is not a member sees a meeting only if its line is in the room's read history or arrives while
    they are there. The week's look back covers only your own rooms.
  - Room lines carry the LAU's name, not a wallet, so "called by" is that name.
- **Shots:** `--meeting=now|soon|upcoming` (a PREVIEW meeting in this territory's room at the real head block; nothing
  posted). With `--view=steward` for the beacon, `--view=hud` for the tracker, or `--scene=res://scenes/ui/front_door.tscn`.

## 84. Leave a mark (2026-12-08, WP 15.3)

- **Arrival:** once the room's lines are read (within 60 s), if none of them are yours (`AwayDiff.is_own`: the same Aura)
  and you can post, a ticker invites your line: "YOUR LINE HERE · T opens the chat bar…".
  - Once a QING a session (`territory_v2._mark_offer`, `LeaveMark.offer`).
  - It is an invitation, never a claim that you never posted here: the read history is only the room's last lines.
- **Compass:** the CORE label adds "· T post" beyond 60 m (`far_hint`/`far_m` on a place; `CompassStrip.layout`). The
  chat bar works from anywhere; the label still walks you there when clicked.
- **The Core's wall:** every etched line carries its speaker's moiety here (■ Raven / ◆ Eagle, by this QING's bars),
  found from territory state only (the board), never from the viewer.
  - A chain line's Aura = uint160(wallet) % 953467954114363, matched against the board's wallets.
  - A site-accelerated line has no Aura but carries its tx.from wallet, matched as it is.
  - Not a known player here, or even bars → no mark (`LeaveMark.sides_by_aura`, `side_of`, `etch_text`; `Phenomena._sides`).
- **The wall's lines moved:** they now stand 1.1 m off the back wall (were 0.45 m). Before, the round wall hid the start
  of the long lines, where the mark goes.
- **Shot:** `--view=wall` (the Room's back wall from inside).

## 85. Rooms that react (2026-12-08, WP 15.4)

- **What moves:** in the hall, a new on-chain line (not a "say", block > 0) does three things at once (`QingHall.react`):
  - the wall board ripples from the speaker's echo seat (`hall_board.gdshader`: `ripple_at` = the echo's x across the
    13.6 m board, `ripple_t` < 0 = still; one ring of distortion and glow over 2.4 s);
  - the other `SpeakerEchoes` turn to the speaker, hold, and slerp home (`turn_to`, 4 s; a new line kills the old tween);
  - her plate in the floor pulses once (`RoomReact.pulse_energy`, 1.6 s).
- **Only fresh lines:** `ChatController.lines_changed(lines, fresh)`; `RoomReact.triggers(fresh)` drops says and
  unmined lines, so history loading or a scene return never sets it off.
- **No Beat pulse:** the plan asked for a Beat to pulse the plate. A Beat leaves no log (§80) and is confirmed in the
  territory, so the hall has nothing it could read; the plate answers lines only. Never pulse on a guessed Beat.
- **No new reads:** everything comes from the room feed already open.
- **Shot:** `--scene=res://scenes/places/qing_hall.tscn --hall-react[=frames]` replays the newest read line (prints its block).

## 86. Spectators at the tables (2026-12-08, WP 15.5)

- **What:** a head-to-head game over the game server (pool, Twenty-One) can be watched by anyone in its QING, and a
  signed-in player can wait in the table's "next" line. Server book `NetWatch`; protocol in SERVER.md §8g.
- **Watching is replaying:** the watcher gets the record and then every move and status change, as the players do, and
  `Invites` replays it with the same `NetMatch` (its notes stay quiet: `_note_move` speaks only to players; the result
  note says who won; no wager checks for a game you only watched). Checked with bots: the watcher's digest equalled both
  players'.
- **In the place:** `GamesPlace` asks `tables` every 12 s. The table prompt turns into "watch #id · A vs B · N watching"
  (names from the chain, `Invites.name_of`; the server's names are the players' claims). Use watches and sits you down once
  the record arrives (≤ 4 s, else the table as before). `_latest` serves your own game, then the watched one. Standing
  up unwatches.
- **The line:** in watch mode the shot/hit key (Space) joins or leaves it; the badge says "N watching · you are 2nd in line".
  When the game ends the first in line who did not play it gets an offer: a "seat" note under the bell whose one button
  (`Invites.take_seat_offer`) sends an ordinary invite to the winner (either player after a push, a dispute or an
  abandonment), only from that QING. Players of the ended game keep their place in the line.
- **Not a chain fact:** watching sends nothing on chain; the line is a courtesy; wagers are the players' as before.
- **Shots:** `--scene=res://scenes/places/arcade_place.tscn --net-url=ws://… --net-key=<test key> --watch-table=pool[:seated]`
  with a server and two `net_bot.gd -- --play` bots in a game.

## 87. Towers you can read (2026-12-08, WP 15.6)

- **What a Su logs (checked on chain, tx 0xf544d557…, block 28,251,850):** three Transfer logs. CHEON emits CHEON → the
  player's YUE for 0; the YUE mints 0x0 → YUE; the YUE sends YUE → wallet. **None names the QING.** Only the calldata does:
  `to` = CHEON, input `0x753a0c09` + the QING address (`Su(address)`). A CHOA.Play makes the same YUE → wallet reaction
  with no Su.
- **The read (`TowerEtch.read`):**
  - one `eth_getLogs` over every tower's YUE: an address list, topics [Transfer, [YUEs], [wallets]], the last 60,480 blocks;
  - kept only where emitter = topic1 = the wallet's own YUE;
  - per tower, newest first, up to 3 transactions read (`eth_getTransactionByHash`, cached per tx for the session) until
    one is `CHEON.Su(this QING)`.
- **The answer per tower** (`decide`):
  - `{block}`: found;
  - `{since}`: every newer reaction read, none here;
  - `{}`: a read failed, or the call went through a contract we can't decode. Nothing etched about Su; never a guess.
  - Since 2026-12-09 (§135 "Su through a contract"): through a contract, the reaction proves a Su and the calldata naming
    exactly one registered QING (`named_qing`) says where; none or several stay `{}`.
- **Measured:** 11 towers at Illinois Coin in ~1.3 s. Re-read on arrival, then at most every 10 min, and after your own
  Su's re-read.
- **The etch:** `tower.gdshader` draws lit seven-segment numerals on the −Z face (toward the Core), one floor above the
  podium, from `etch` (20 int codes, `TowerEtch.GLYPHS`; "S" is the 5's shape; a "1" is centred). No textures. Only
  towers of ≥ 2 floors: a 1-floor tower stands inside its podium.
- **The lobby directory** adds "LAST SU HERE #N" or "NO SU HERE SINCE #N".
- **Same for every viewer:** chain state of this territory.
- **Check and shot:** `tools/live_tower_etch.gd [-- --qing=…]`; shot `--view=tower_etch[:rank]`. The view re-frames when
  the board lands; `tower_close` does too now.

## 88. Tracks in the dust (2026-12-08, WP 15.7)

- **When:** only while a storm's dust lies settled (`SkyWeather.dust_now()`, from `WeatherForecast.dust_at`: the same for
  everyone, by block) and ≥ `DustTracks.MIN_DUST` (0.06). When it falls below, every print goes at once. Never saved, never
  sent: scenery, not a record.
- **Who prints:** you, the remote players the server shows here (their interpolated positions), and a vehicle that is
  driven with wheels or tracks (a hover craft leaves none). A walker more than 0.45 m above the ground (flying, a jump)
  prints nothing; the path restarts where it lands. A jump of more than 6 m (a warp, a door) never prints the gap.
- **Pure rule (`DustTracks.advance`, tested):** footprints a stride apart (0.72 m), alternating, 0.11 m either side of the
  line walked; the right foot is on the walker's right (Y up: facing +Z, that is −X). Treads: a pair every 0.55 m, the
  track's width apart.
- **Drawing:** one `MultiMeshInstance3D` (a ring buffer of 768 flat quads, custom data = kind + a random) shaded by
  `dust_track.gdshader` (a boot's sole and heel, mirrored per foot, or a ridged tread; a dark dent with a lighter lip;
  alpha follows the dust). One draw call on any renderer, no shadows, no decals.
- **Height:** stamps sit 0.16 m over `get_height_at`, as `Crater` does. At +0.03 m they were hidden under the ground near
  the Core (the drawn surface stands above the height query there). No prints inside the plaza's radius (metal).
- **Shot:** `--weather=dust:0.9 --view=tracks` (a PREVIEW walk and drive by the ring road, printed at once).

## 89. A season's best round (2026-12-08, WP 15.8)

- **What counts:** the room boards' rounds (`FairBoard`: `🎪` room lines, each checked against its ticket's receipt and
  replayed), cut by `Season` (100,000 blocks). A round counts for the season its line was posted in, and only if its
  ticket was bought in that season too. A ticket bought in one season and posted in the next counts for neither (it
  still counts on the all-time board). So an ended season's board can't change, and its winner stands.
- **Board:** each wallet's best round in the season, best first; a tie goes to the earlier line (`SeasonBoard.board`).
- **Where it shows:**
  - every stall's sign and the golf tee's board: the all-time five, then "THIS SEASON · season N · <name>" and its five
    (16 lines of ≤ 46 characters);
  - the midway's and golf's result panels: one line with the season's leader and where you stand;
  - the identity card: "rounds season N · best <game> <score> (<QING>, block B)" over the rooms read this session, or
    "—" when none was read.
- **Pennants:** every ENDED season's winner per game here flies a gold pennant on their tower's mast (up to 3), and
  their lobby directory adds "★ N SEASON WIN(S)". From this QING's room lines: the same for every viewer.
- **Season names:** `Season.names` (index → name) is filled when `SkyWeather` reads the season's first block. Until then
  the label is "season N", never a guessed name.
- **The site:** `C_LB_TOP` "<qing>/season:<game>" (SERVER.md §5b). The server reads the room lines itself; nothing is
  submitted.
- **Measured (2026-12-08):** TehSunFlowrScioety's room has 10 `🎪` lines, all verified, all in season 281: one wallet
  (0xb900…6343, also its #1 tower) won all seven midway games, so its tower flies 3 pennants and its directory reads
  "★ 7 SEASON WINS"; season 282 has no round yet. Illinois Coin and mariarahel have no `🎪` lines (blocks
  28,136,000–28,252,500). A first read of a room with lines takes ~6 s (each ticket's receipt and signer). Check:
  `tools/live_season.gd [-- --qing=…]`.
- **Shot:** `--view=pennants [--pennants=N]` (#1's mast; N adds PREVIEW pennants, printed as such); a stall's sign:
  `--fair=<game> --fair-phase=board`.

## 90. Light you can feel (2026-12-08, WP 15.9)

- **Regolith micro-detail (High and Ultra: `Config` preset key `micro`, terrain uniform `micro`):**
  - within ~28 m of the eye, a third, finer scale of the same Poly Haven normal scan (4.3× the near tile) under the
    two scales every level has;
  - on risers and walls (`steep` > 0.25), the scan is taken side-on (the xy or zy plane by the face's normal), so a
    slope's face is regolith, not a smear stretched along the slope. Its albedo follows, faded by distance.
  - No new texture, no parallax (the ridges are geometry; parallax would cost a second pass of samples).
- **The sun's streak (`SunStreak`, a CanvasLayer under the HUD):**
  - 96 AU out the sun is a point (the sky shader's disc); the streak is one thin horizontal line through it, the
    camera's, not the sun's;
  - drawn only on Forward+ at High and Ultra (`SunStreak.wanted`), only while the sun is up, in front of the eye and
    clear of anything with a collider (one physics ray every 0.15 s);
  - its strength is the sun's own light (`DeepFieldSky.sun_strength`): a storm veils it, an eclipse ends it, night has
    none. `--view=sun` draws it at any level (to judge it).
- **Shots:** `--view=sun --day-fraction=0.3 --quality=3`; `--view=land_near --quality=3` against `--quality=2`.


## 91. One-handed play (2026-12-08, WP 15.10)

- **The ring (`RadialMenu`, on ChatFeed's overlay, so the same in every place with verbs):** hold `radial` (the right
  mouse button, or the pad's right trigger) and point (mouse or right stick), let go: that slot. A tap (< 0.25 s)
  leaves it open with the mouse free: click a slot, Esc closes.
- **Slots:** Use, the Field, the Guide, the levels, the menu (Esc), then this place's `RoomVerbs` (≤ 10 in all).
  Every slot is an existing action (its press and release go through `Input.parse_input_event`, so remapped keys and
  every handler follow) or a verb the chat bar takes ("/su"). A verb that needs a word ("go <where>") is not a slot. A
  key `FirstHour` still hides is not a slot.
- **Not in `FirstHour.HIDDEN`:** the ring is a way to press keys that are already open, not an extra panel; what the
  first hour hides never shows on it.
- While the ring is open the right stick points instead of turning the camera (`RadialMenu.is_open`), and the mouse's
  motion is taken before the camera sees it.
- **Shot:** `--radial[=<slot>]` (the ring open, a slot pointed at; nothing fires).


## 92. Listen with the DJ (2026-12-08, WP 15.11)

- **A booth a place, per QING:** the rave arcade (`rave`) and Sunny's Pub (`pub`); `NetJukebox.BOOTH_OF_PLACE` maps the
  place's verb table (`ChatFeed.verb_place`) to its booth. The server's `DjBook` keeps who holds each booth and what
  plays (SERVER.md §8h); the holder leaves with their connection or room.
- **Only a link and a stamp go over the server.** `play` carries exactly one direct `https://…ogg|mp3` link (else a
  strike) and the server stamps its start 5 s ahead. The game server never fetches or streams audio.
- **Opt-in, the same switch as song requests** (Settings › Music, "Play song links others request", off by default).
  Off: only a ticker line ("♪ DJ <name> plays <title>"). On: the Jukebox downloads (≤ 25 MB, SHA-256 cache, must load
  as audio), starts at the server's position, and checks every 3 s, seeking back past 0.3 s of drift. The position is
  `(local ms + offset) − start`, offset = the state's `now` − local ms when it arrived (half a round trip of error, well
  under the 0.3 s window on any usable link).
- **Names:** the chain's for the holder's wallet (`Net.names.display`); a refused claim names the holder by short
  wallet (the server has no chain names), never the name the client claimed.
- A song from your own library (next/previous) takes over until the booth's next song; leaving the place stops the
  DJ's song and your music comes back if it was on. A cancelled download's partial file is deleted, never cached.
- `/dj` is handled by `ChatFeed.run_verb` before the place's verbs (like `/meet`), so it works wherever there is a
  booth, and says where the booths are anywhere else.
- Tests: `tests/test_dj.gd`; `tools/net_selftest.gd` `_dj`.

## 93. A gift for a friend (2026-12-08, WP 15.12; the review: docs/SECURITY_AUDIT.md "Gifts")

- **Where:** at the foot of another player's tower, the tip panel's "Give a gift…" (`VenueActions.open_gift`). The
  payee is the board's wallet (YUE.Bar over known players, each YUE confirmed by `CHAN.Yan`); its LAU is read with
  `CHO.GetUserTokenAddress` at a block and shown in full with the wallet and the LAU's Username. No LAU (zero address) =
  no gift; unread = no gift. There is no gift button on a party member: a server-verified wallet is still the server's
  word (§22: never a payee from the server), so the plan's second source was dropped in review.
- **What:** one ERC-20 `transfer(LAU, wei)` of AFFECTION or Fornax (two constants) from the wallet. The amount is typed
  (`Gift.parse`: "25", "25 Ⓐ", "2.5 fornax"; digits and one point into wei, never a float; > 0 and ≤ `Prices.GIFT_MAX`
  = 1,000 whole tokens; "all", signs, exponents and hex refused). Not to yourself or your own LAU (that is a move).
- **How:** Check simulates the exact call from the wallet and shows amount, LAU and wallet; only then is Give offered,
  and any edit brings Check back. Give: `Wallet.send` (the mined tx read back) → the token's Transfer(wallet → LAU) log
  (`HoldingsMoves.verify_transfer`) → the LAU's balance re-read at the receipt's block → the ticker, a local "gift"
  activity line, `Session.refresh()`. The wallet is not topped up from the LAU automatically (a gift is deliberate:
  "Where to keep it" moves tokens first).
- **The announcement** is a free server line `🎁 gift <tx>` (hash only). Others' games show it only after reading the
  receipt themselves (`Gift.proof`: status 1, `from` = the speaker's server-verified wallet, a gift token's Transfer from
  that wallet, mined within `Gift.FRESH_BLOCKS` = 360 of the head read now); amount, token and recipient come from the
  receipt; once a session per tx. Recipients are named with their address (`Gift.recipient_text`), or "your LAU" when it
  is yours: a contract can answer `Username()` with anyone's name.
- Shot: `--view=hud --session=0x… --open=gift` (the first tower on the board that isn't yours; nothing is signed).
  Tests: `tests/test_gift.gd`. A real gift is on `docs/WALLET_TESTS.md` (security checks 7–8).

## 94. Fix your wagon (2026-12-08, WP 16.1)

- **Where:** the Heart's Beat panel, under the wagon: "Fix the wagon… (N wheels, exact amounts)" when any wheel has a fix
  (`WagonView` → `CoreActions._fix_wheel("", "all")` → `WagonShopPanel.open_over`). The per-wheel buttons (Swap Hall,
  "Where to keep it") stay.
- **The plan is pure (`WagonShop.steps`):** for each off or cracked wheel, the shortfall to the line Readiness uses
  (`MILLI` = 0.001): Fomalhaute and Fornax ON THE LAU (what the wallet already holds is moved, only the rest bought;
  never more than the shortfall moved), Tethys and qZů in total (wallet + LAU + YUE; bought into the wallet, never
  placed: qZů on the LAU above 3e13 wei shrinks Yeo). A round qZů total buys `ROUND_NEED` (0.0001). Grey (unread) wheels
  get no step.
- **A buy** is `swapExactETHForTokens` (or its fee-on-transfer variant, as the Swap Hall picks it): PLS in =
  PulseX's getAmountIn on the reserves read at one block (`WagonShop.amount_in_for`) + 3 % headroom, and
  **amountOutMin = the shortfall itself**, so the swap reverts rather than leave the wheel short. Simulated from the
  wallet (`SwapPanel._simulate`), signed, then `PulseX.verify_swap` and received ≥ shortfall. No approval: buying with
  PLS needs none.
- **A place** is `HoldingsMoves.plan(key, "wallet", "lau")` → simulate → sign → `verify_transfer` (the token's own
  Transfer log).
- After each step the panel reads your holdings and the readiness probe again (`PlayerState.read`, `Readiness.evaluate`)
  and re-plans; closing it runs `Session.refresh()`. The wagon rolls only on the probe's word.
- Shot: `--view=hud --session=0x… --open=wagon` (no wallet connected: every step's button is off). Tests:
  `tests/test_wagon_shop.gd`.

## 95. A gift to you (2026-12-08, WP 16.2)

- **What counts:** `Gift.incoming(logs, lau, wallet)`: an AFFECTION or Fornax Transfer log TO your LAU, amount > 0, not
  from your own wallet (your wallet → LAU moves), not from the LAU itself, not from the zero address (a mint). Then
  `AwayRead.people_only`: each sender's `eth_getCode` at the read's block (one request per sender, at most 12 a read, in
  chain order); `Gift.is_person_code`: no code, or an EIP-7702 delegation (`0xef0100…`), is a person; anything else is a
  contract. **Contracts are dropped:** the live check found AFFECTION distributions (one contract paying 43 addresses in
  one transaction) landing on LAUs; a fact of the chain, nobody's gift. An unread code holds the cursor before that
  block (`Gift.from_people` → `held_from`): it is read again next time, never guessed.
- **Named by the chain:** `AwayRead.givers` (CHO.GetUserTokenAddress → LAU.Username/name, two Multicall3 rounds at one
  block) → `Gift.giver_text`: "Lucy · 0x2222…2222", "0x2222…2222 (no LAU)", or the address alone when unread.
- **While you were away:** `AwayRead.gifts` (ONE eth_getLogs over both tokens, topics `[Transfer, null, lau]`, from the
  baseline's `gifts_seen`, else its visit block) → `AwayDiff._gifts`, first on the card: "<giver> sent your LAU 25 Ⓐ",
  the token's Transfer log, block and tx, newest first (6, then "+N more"); a click opens "Where to keep it". A stopped
  read is "—" and a floor (`gifts_seen` = what was read). No LAU: no gifts (a fact, not a failure). First visit: nothing.
- **The alert** (Alerts kind "gift", `AlertPrefs`, cue "gift", toast "GIFT"): Alerts' 30 s watch reads the same logs from
  `gifts_seen` on (moving it, so the next card does not repeat them); and a `🎁 gift <tx>` line over the server that its
  receipt proves for YOUR LAU (`NetActivity._on_chat_line` → `Alerts.gift_proven`) alerts at once. Each tx once. The
  button (`NoteAction` "gift"): "Where to keep it" (`Alerts.go({to: "holdings", token})`: the front door unfolds it on
  the identity card; elsewhere `ReactorMoves.open_holdings`, preset to the token). Moving it is always the player's own
  signed, checked move; nothing is moved for them.
- Tests: `tests/test_gift.gd` (incoming, people, names), `tests/test_away.gd` (the card, the floor, the cursor, the
  toast words), `tests/test_note_action.gd`. Live: `tools/live_away.gd` reads the section (quiet when none came).

## 96. The week's weather, so far (2026-12-08, WP 16.3; SERVER.md §8i)

- **Only the past is knowable.** A window's weather is decided by its first block hash, mixed with each QING's address
  (`WeatherForecast`). Next week's hashes don't exist yet, so this feature only reports what has already happened.
  The week is the last 336 windows whose every block is mined (`WeatherWeek.last_complete`: block 179 ends window 0).
  The window under way is never in it, even when its event is already over.
- **One window across 943 QINGs in ~8 ms.** `decide` splits into `hash_mix` (salts 1–6, once per window) and
  `address_mix` (salts 101–106, once per QING, cached by `WeatherLog`), then `decide_mixed`. It gives exactly the same
  forecast: `tests/test_weather_week.gd` checks it against `draw`, and the split was checked against the old `decide` on
  7,200 forecasts.
- **The record, and why ties.** The strongest is the higher strength, then the longer event. Strength has 101 steps
  (0.5…1.0), so in a live week every kind reached 100% at its longest length between 16 and 82 times. A rule of "first
  of the equals" kept the record in the oldest window, and the record then moved every half hour as that window left
  the week. Now the LATEST of the equals holds it (then the lower address), and `ties` says "the latest of 41 this
  strong". The rule is the same on every machine.
- **Founded by then.** A window counts only the QINGs whose NewQing block is at or before its first block, and it waits
  until the registry's cursor has passed it. Otherwise a QING read late would be missing from a window for good.
- **Live (2026-12-08, head 28,253,159):** the server read all 336 windows from the public node in ~67 s (3 in parallel),
  943 QINGs, 56,621 dust storms · 88,794 showers · 25,386 solar storms · 22,287 frosts · 15,787 eclipses. The records:
  Shell City's storm (from the W, 41 as strong), irc.debian.org#pulsechain QING's shower (82), CAIRO QING's eclipse
  (18). After a restart it read 112 windows back from its file. The week adds ~1.5 KB to S_INFO (1.7 KB in all, against a 16 KB message limit).
- Never shown offline or invented: the front door's "THE WEEK SO FAR" appears only with a server's checked body; the
  site's block stays hidden without one.

## 97. Golf's second lane: THE DARK SIDE (2026-12-08, WP 16.4; SERVER.md §8c)

- **Its own ticket, by the user's call.** Lane 2 is `GolfSim` lane `DARK` (1): `TicketCode.GOLF_DARK` (13, "Galactic Golf ·
  the Dark Side"), game word `dark`, its own room board, season board (`SeasonBoard.games`) and this computer's board. The
  ticket's code goes into the sim's RNG (`seed ^ 0x9e3779b9 ^ code·0x45d9f3b`), so one tx never lays the same holes on both
  lanes, and `FairBoard.ticket_check` says "a ticket for the other lane" when a lane-1 ticket backs a `dark` line (or the
  reverse). Same price, never a rocket lamp.
- **Its holes.** `LENGTHS_DARK` gives par 3 4 3 5 4 5 (24, like lane 1, in another order). A heavy "moon" (r 1.2–2.2 m, mass
  2–3) sits mid-fairway from hole 2, never on the green; 2 + hole/2 planets around the green; a dust pool from the first
  hole; rough and a wormhole from hole 2; the cup drifts on holes 3 and 6. The bearing is −15°…+10° (lane 1: ±25°), turned
  away from lane 1. Lane 1's layout code was moved into `_first_layout` unchanged; a sweep of seeds checked it lays the
  same holes as before.
- **Four letters.** The line's game word is four letters on both lanes ("dark", not "darkside"). A round's line is ~66
  characters plus 5 a stroke, so 280 characters hold a round of up to ~39 strokes. In a 40-seed sweep, the auto player's
  rounds on the Dark Side took 16–42 strokes (scores 0–3,850). A round at the pick-up on every hole (42 strokes) still
  doesn't fit. As on lane 1, such a round is refused a post with the count shown. It scores 0 anyway.
- **The replay fix (both lanes).** `GolfSim.replay` waited to see the ball fly. A putt so soft that it launched, stopped
  and was ready again within one step never showed "fly", so 4 of 40 lane-1 rounds failed to replay. Replay now counts a
  stroke as taken when (hole, strokes) moves. All 40 + 40 sweep rounds replay to their score
  (`tests/test_golf_lanes.gd::test_a_soft_putt_still_replays`).
- **On the roof.** The tee is at the back-right corner (4.2, −6.1), turned −40°. It has one pylon (title, board, price,
  CADDIE-9000 "by radio") instead of the sign, caddie and kiosk, which wouldn't fit. The parapet opens at that corner as
  well as behind lane 1. Each opening has a lit hairline at the lip and an unseen guard, so a walker can't step off; the
  ball is simulated, so the guard doesn't stop it. `ArcadeRoof.lane2_fits` checks the geometry.
- **One prompt on the roof.** Four things want Use there: the lift's foot, the lift's top, and two tees.
  `ArcadeRoof.pick_focus` (pure) gives Use to the nearest of them in reach; the tees are `managed`, so only the roof shows
  or hides their prompts. Before this, a prompt hidden by one owner and shown by another flickered.
- **No sign in your eye.** A seated round's chase camera starts behind the tee, so it looked through lane 1's own sign
  (this was already true before WP 16.4). A tee's dressing now hides while its round, or the other lane's, is played.
  The Dark Side's wide shot (`GolfCourse.cheer_from/look`) sits higher and behind, away from the lift's head.
- **The crowd is the server's word.** Riding the lift up sends `C_PLACE` "roof". The server strikes an unknown place, so
  the client sends it only where the welcome lists `"place_roof"`. Other players' "roof" events in this QING
  (`RoofCrowd.after_event`, pure) count each of them as up there for 5 min. They are dropped on `offline`, on their
  next place or on an arrival. Onlookers: none for nobody, 3 for one player, 2 more for each more, at most 8, scaled by
  `Config.crowd`. They come up by the lift, stand along the front, cheer a hole-out and walk back down when the players
  have gone. Offline, the roof is empty. Never yourself; never a chain fact.
- Shots: `--golf=wide|aim|… --golf-lane=2`, `--view=roof_top --roof-crowd=N` (PREVIEW). Tests: `tests/test_golf_lanes.gd`.

## 98. Your pack: her inventory, moved by typed verbs (2026-12-08, WP 17.1)

- Her words: "inventory items … transformed in-game via interactive prompts (> TAKE RECEPTACLE)". The pack is what you
  really hold, so the verbs move real tokens, and only through the checked panel.
- `Pack` (pure, `scripts/state/pack.gd`) has two sides that never mix:
  - From the chain (`Pack.chain(ps)`): the five movable tokens (`HoldingsMoves.MOVABLE`) plus CROWS and WITHOUT (shown
    only). Each is on the wallet, LAU and YUE from `Session.player`'s one Multicall at one block. "—" means unread (no
    LAU/YUE, or the read failed), never 0; `held` means a read balance above zero.
  - From play (`Pack.local(Pack.read_finds(w))`): `BasinRecord` items (#225 + basin), the Specimen Book's pages and
    meteorites, and the fair's prizes. Each is labelled `THIS_COMPUTER`: your own record, not a chain fact.
  - `resolve` (exact key, name or alias first, else one unique prefix of at least 3 letters), `examine` (one line, with
    the block), `contents_line`.
- `PackParser` (pure) takes `i|inv|inventory|pack|bag`, `x|examine <item>`, `put [n|all] <item> in lau|yue|wallet`,
  `take [n|all] <item> from lau`, and `drop [n|all] <item> in yue`. Fillers (the, my, of …) are dropped. Shapes it
  can't read get a reason; take from a YUE is refused ("a YUE gives nothing back"); `{}` means not a pack line.
- The chat bar: a line that starts with "/" or ">" (her prompt sign) is a verb and is never posted
  (`ChatFeed.submit`). Pack verbs work anywhere, before the room's own verbs (`ChatFeed.run_pack`).
- A move never signs from text. It opens `HoldingsLayer` with `HoldingsPanel.preset(key, dir, amount, note)`: the
  token, the direction, the amount as typed, and a note of what was read from the words. If the amount is more than
  the source holds at the read block, the note says so. Move then does what it always did: simulate → sign → the
  Transfer log in the receipt → re-read. The YUE still asks twice.
- `PackPanel` (`pack`, F11, waits for the first hour) has two columns. "Move…" on a held movable token opens the panel.
  The foot teaches the verbs with `ControlsHelp.key_of`.
- Shots: `--pack` (the panel), `--pack="> put 1 fornax in lau"` (any typed line; PREVIEW: nothing is signed), with
  `--session=0x…`. Tests: `tests/test_pack.gd`.

## 99. Rooms you can search: her fourteen verbs, her twelve cels, your bear's voice (2026-12-08, WP 17.2)

- Her design (TSVOS Vol 2 §3.1–3.2; docs/RESEARCH_VIDEOS_2026-12-08.md §1, §3): every discoverable object carries a verb
  mask out of fourteen (open, close, give, pick up, look at, talk to, use, push, pull, walk to, turn on, turn off, fix,
  read), each paired with an Ogham letter, Beith…Straif (U+1681…U+168E; shown by NAME); hovering sounds the object's
  22-EDO note; unvisited items are pre-lit; a room set hides a 12-item collection (her S-class cels 1…12, each naming an
  organism); a 3-kid party orients toward the unvisited. Her mechanisms, our names: no third party's title in game text.
- Pure, `scripts/world/rooms/`:
  - `HerVerbs`: the verbs, masks (bits in her order), `parse` of a "/" or ">" line → {verb, noun, with, why}: one- and
    two-word verbs ("look at", "turn the lamp off", "pick the cairn up"), "use cel 3 on the heart" and "give cel 1 to the
    Steward" (the object is the second noun), articles dropped; `look`/`l`, `exits`, `who` alone; `{}` for anything else.
  - `TownObjects`: fourteen objects at anchors the town already builds (the Heart, the pylons, the monolith, the Room's
    door, the eight plaza lamps, the sixteen rim pads, the quarter steles, the embryo, the Steward, the arcade and post
    office doors, the World plinth, the fuel inlet, the summits' cairns). A verb's action is `fact:` (a read's line),
    `move:` (Su, Beat, Fuel, the war table, the Steward: their own checked panels), `door:`, `local:` (the plaza lamps,
    this computer), `note:` (the pad sounds, then its pin). Every object also takes walk to and "use <cel> on it".
    `focus` = the nearest in reach inside a ~70° cone of the camera's facing. `step_of` = her EDO-22 step.
  - `TownFinds`: the town's twelve from SHA-256("dysnomia-town-finds|" + address) (the same for everyone; never a chain
    fact): twelve different organisms (1…18, never ORIGO), cels 1–8 each behind its own (object, verb) pair, never a
    move or a door; cels 9–12 behind "use cel k on <object>", k an earlier cel. Only objects this town builds
    (`present`). Record per wallet + QING in `user://town_search.cfg` (found, seen); a visitor has its own.
  - `RoomFacts`: look/exits/who → lines {text, source, block}. Unread = "—" with the read it waits on; `from_fact`
    turns a chain `Fact` into a line ("—" for loading/unavailable, never 0). Who = the game server's room (names as the
    server proved them, else "guest"); offline = "—".
  - `BearVoice`: `keep` drops every line with no text or no source (at most four); `format` appends "(source, block N)".
- World: `TownSearch` (child of the Core, `territory_v2.town_search`): motes over what you haven't looked at
  (`search_mote.gdshader`, one MultiMesh of billboards, additive, a soft point and a hairline ring; brighter in focus);
  the focus's note (a short bell, her tonic × 8, `GearBells.play`); the prompt "E look at … · Mouse 2 her verbs" only
  where nobody else's prompt is up; Use = look at when no move zone is near; the ring (`RadialMenu.open`) becomes her
  verbs on the focus (her letter as the key) + Menu. Facts read the territory's own state (TerritoryState Facts, the
  registry record at its block, `QfnBody.package`, `Qingdom`, `SpecimenBook`, `CoreEmbryo`, `Summits`, the room feed).
  A find rings a bell and goes in the pack as "Her cels · <town> · n of 12" (`Pack.local`, this computer, never movable).
- The chat bar's order (`ChatFeed.run_verb`): look/exits/who → the pack's inventory/move/examine (when the item is in
  the pack: "x fornax" stays the pack's) → her verbs when the noun is a town object here → the pack's other lines →
  the room's own verbs (RoomVerbs) → why. The bear speaks in `ChatHud.bear` (a SubtitleBar, "YOUR BEAR"), via
  `ChatFeed.bear_say(lines)`; places answer look/exits/who from their board, doors and players (`room_snapshot()` when
  the scene has one: the territory adds tier, weather, exits with distances, cels and unseen).
- Not yet: objects inside the places, and the party's pull (needs the members' finds over the server).
- Shots: `--search=<object>[:<typed line>]` (stands 5 m away facing it; e.g. `--search="stele:> read the stele"`; tool
  runs never write the record), with `--radial` for the ring. Tests: `tests/test_town_search.gd`.

## 100. Your name, drawn: her S# turtle plate (2026-12-08, WP 17.8)

- Her design (Organic QFN blueprint parts 4–5, `entropy-ai-pulse/sources/maria/videos/brief-organic-qfn-blueprint.md`; her
  notebook answers its open questions, docs/DESIGN_HER_FORMS_2026-12-08.md §4): the operator's name as METAFONT paths, six
  transform parameters with no shear (QFN.md:172), `tension 22/10`, a Frenet–Serret turtle, 2,352 vertices = "6 LIVRPS
  Stalks × 392 Cells" (Vol 11 :278), losslessly invertible (fundamental theorem of space curves, Vol 4 §16.3). The look is
  her Rhabdology relief (sapphire, obsidian, gold; a single closed contour). Not taken: her printing, throughput, "zero
  pixel errors", the Turtle Trap's hardware story.
- Pure, `scripts/qfn/`:
  - `MfPath`: METAFONT's path (the Program §§255–300, Hobby's mock curvature) at tension 2.2: interior equations
    t·θ_{k−1}/d_{k−1} + (3−t)(θ_k+ψ_k)/d_{k−1} + (3−t)θ_k/d_k − t·φ_{k+1}/d_k = 0; curl 1 ends (with one tension:
    θ_0 = φ_1, θ_{n−1} = φ_n); cycles; Hobby's velocity for the arms (d·f/(3t)). Check: four points on a circle at
    tension 1 give arms 0.5523 r (tested).
  - `TurtleFont`: ours (no font has her turtle's strokes): one stroke skeleton a glyph on a grid (baseline 3, x-height 9,
    cap 12), `-` = METAFONT's `--`, `~` = `..`, `c` = `.. cycle`, `E:` an eight-point ellipse. A–Z, a–z, 0–9, common
    signs; a letter it lacks is her die mark ◇ (counted, never guessed); joiners and variation selectors draw nothing.
  - `NameTurtle`: `of(username, source, block)` → {} for an empty/unread name, else {n 2352, ds, origin, frame (T, N, B),
    kappa[], tau[], transform (t_x, t_y, t_xx, t_xy = 0, t_yx = 0, t_yy), missing, strokes, text, source, block}.
    The route: every stroke on the plate (z = 0) in order, a half-sine leap over the plate between strokes, a lift-off
    at the end (so the walk ends in the air and never shortens a stroke). `walk`: 2,352 vertices, each exactly ds from
    the last (the route's first exit from the ball), ds by bisection so the last lands half way up the lift-off.
    `measure`/`redraw`: the discrete Frenet frame, signed κ (B kept on the side nearest the last, so the strokes have
    τ = 0 and only leaps twist; |T×T'| < 1e-13 = straight, the frame carried); each turn re-orthonormalises the frame
    (without it rounding feeds back through the rotations and blows up after ~1,000 steps). Round trip ≈ 1e-13 of a
    2-unit plate. `pack`/`unpack`: her data.bin ("S#T1", n, ds, origin, frame, κ, τ as float64). ~60 ms a name, cached.
- UI: `NameTurtleTile` (identity card, "YOUR NAME, DRAWN", under YOUR BODY): drawn from `redraw(κ/τ)` only; obsidian
  plate, grooves for strokes not yet walked, walked strokes raised (shadow, one gold contour, sapphire ridge lit from the
  upper left), leaps as faint gold dots, the turtle a gold die with its frame (T gold, N sapphire, B pale), "stalk V ·
  vertex n of 2,352 · κ · τ". Source line: "your LAU's Username, block N" (the player read's block). No LAU: no row; no
  Username: the row says so and draws nothing.
- The printed plate (17.6) is not built yet: it should take `NameTurtle.of` + `NameTurtleTile`'s drawing.
- Shots: `--open=identity --session=0x… --name-walk=<0..1> [--scroll=1100]`; any text (a font check, not a game view):
  `tools/preview_name.gd -- --out=<abs png> [--text="a|b"]`. Tests: `tests/test_name_turtle.gd`.

## 101. Her combined case at the Bog (2026-12-08, WP 17.9)

- Her design: her GASP IV loop ("An approach to simulation modeling": PERFORMANCE MEASURES → SYSTEM DESCRIPTION → DESIGN
  ALTERNATIVES → ASSESSMENT OF ALT., her Auncient Ecosystem slide 18) and her combined case on the Cedar Bog Lake (her
  HASP / GASP IV reproduction proof: a time event STOCK, a state event SPRAY located by KROSS + bisection to 0.60 ± TOL,
  the GPLOT trace with live event counts, panel 9: STOCK 10 · REPLEN 3 · SPRAY 2 · KROSS 3 · GPLOT 25 · RKF45 54).
- Pure: `BogCase` (`scripts/games/her/`): an alternative = {period (STOCK every DT yr, 0 = none), threshold (SPRAY when
  the herbivores rise through it, 0 = none)}; her STOCK (+0.30 plants), SPRAY (plants × 0.90, herbivores × 0.85) and
  tolerance (0.01) as `Gasp4.her_events` has them. `run(alt)` = the real `Gasp4.run` over one year (her TNOW axis; her
  case gives STOCK = 10) → {samples, events, stats, gplot (25 points at DTPLT, values after an event's instant),
  measures, score}. Measures (her COLCT/TIMST): each level's time-weighted mean, least, most; the counts STOCK, SPRAY,
  KROSS (crossings located; each fires), BISECT, RKF45 steps, GPLOT points.
- Ours, labelled ours: the assessment's aim: the herbivores within ±0.10 of her balance 0.64 for as much of the year as
  you can, −10 a SPRAY (‰). Her case scores 312; STOCK 0.10 / SPRAY 0.70 scores 676 (a test says revising can beat
  hers). Our engine's counts differ from her slide's (SPRAY 7 vs her 2: which level crosses is the site's reading), so
  her slide's counts are shown beside a run, labelled hers, never as the run's.
- World: `BogConsole` (a lectern beside the Sun post at the Bog's east station, its screen her case's GPLOT drawn once on
  the CPU) → Use opens `BogCasePanel` (on `HerGamePanel`): her loop's four cards (the moment's lit), the trace (fixed
  scales so runs compare; her case's herbivores as a ghost; the band and your threshold; STOCK ticks, SPRAY ▲ and the
  KROSS point; GPLOT dots), the two events (W/S, A/D), Space runs (drawn over 2.5 s), E puts her case back, the measures,
  the assessment, the last four tried. Best kept by `HerGames` ("bog_case", per territory). Free; no chain.
- Shots: `--view=bog_console`, `--view=bog_case [--her-play]` (PREVIEW: 0.10 / 0.70). Tests: `tests/test_bog_case.gd`.

## 102. The Post Office's windows (2026-12-08, WP 17.10)

- Hers: her GASP IV proof's post office ("A Post Office Queueing Situation", NNQ = 7, N = 32, JOE at POST OFFICE / CTC)
  and her comparison "M/G/1 vs M/G/3" (one server, then three, priority queueing under heavy load): mean wait ~3.4 s →
  0.095 s. Her slide reads "MEAN WAIT TIME: 3.4s" (the hasp-gasp-proof screenshot `06-08`); the narration says
  "over 3.4 s" (the video notes and Whisper both hear it); the board shows "~3.4 s".
- Ours, and measured: the queue is still this room's last NNQ lines (LedgerPlace). A transaction carrying several room
  lines (ChatOutbox's batch: Multicall3.aggregate3, one approval) opens the counter's two side windows: their roller
  shutters go up, their lamps turn green and a clerk stands at each. It is a chain fact, the same for everyone: the newest
  chain line's tx and how many of the room's lines share that hash (`PostWindows.open_now`). The letters served at that
  moment share the three windows (`assign`); otherwise everyone goes to JOE's, one after another.
- A letter's wait (`PostWindows.wait_of`) = its receipt block's timestamp (the chain's, read by the Ledger's re-read with
  `BlockClock.read`, whole seconds) − the moment the wallet handed back the hash (this computer's clock: Ledger
  `signed_ms`, at the "pending" stage). The two clocks are named wherever a wait is shown. A block's slot starts before
  it is built, so a wait down to −1.5 s reads "under 1 s"; below that, "—: this computer's clock is N s ahead". Anyone
  else's letter was signed on another computer: "wait —", never a guess. The Ledger also keeps `seen_ms` (the receipt in
  hand here) and `block_time` (−1 unread); `Ledger.tag(hash, meta)` lets ChatFeed mark a room-line write {room, lines}.
- The board hung over the counter: hers (left) and yours here (right): letters, approvals and the mean wait per letter
  for JOE alone and for three windows (each line in a batch waited its tx's wait). It compares only when both sides are
  measured and says plainly when three windows did NOT serve sooner: our waits are a public chain's ~10 s blocks, not her
  simulated clerks. The plaques show "waited 9 s" / "wait —"; the spool board the long form; your letters still in hand
  count "signed N s ago (this computer's clock)" past the end of the spool.
- Shots: `--scene=res://scenes/places/ledger_place.tscn --view=windows [--post-windows=1|3]` (`--post-windows` forces the
  shutters only: PREVIEW, nothing measured). Tests: `tests/test_post_windows.gd`.


## 103. Basilica (ΒΑΣΙΛΙΚΗ), its minter, and DO (搞) (2026-12-08)

Brought in at the user's word ("pivotal to the Dysnomia eco"). Every fact below was read from the chain on 2026-12-08
(head 28,258,141) unless it says otherwise; what is not known is marked unknown.

- **Basilica** `0xae488a2b6fe8fe922019c1442c60f9dec0282894` (`Contracts.BASILICA`): an ERC-20, name "Basilica", symbol
  ΒΑΣΙΛΙΚΗ, 18 decimals, total supply 21,035 at the head. Deployed at block 23,815,141 by `0xbf18…2501` (not the
  Dysnomia deployer), which received the first 100. Getters: `Cho()` = the game's CHO; `PersonalMinter()` = the
  treasury PersonalMinter `0x394c…1cc7` (the site's contract guide); `Minters(address)`.
  - `Mint()` sends **1 ΒΑΣΙΛΙΚΗ to the caller's LAU** (CHO's current LAU for the wallet), **once per LAU**:
    `Minters(LAU)` reads 1 after; a second Mint panics 0x01 (simulated from a wallet whose LAU had minted). From a
    wallet with no LAU it panics 0x01 too. Its 68,876 logs (deploy → head) hold 20,936 mints, each to a distinct
    address, 1 each; for every sampled recipient `Minters(recipient)` = 1.
  - Most mints come as a side effect of other contracts, two at a time (`0x9298…22b6`, `0x8083…e60a`, `0xc8b4…8490`,
    `0x0009…423f`, `0xbe6e…0ae2`: what they are is unknown here; none is in the game's list), the rest by direct Mint().
  - PulseX: two pairs, `0x98d6a5e480…` with WPLS and `0x28149cecc6…` with `0x16951ce6…d90c` (not identified here). It is
    in the Swap Hall's list (`PulseX.TOKENS`), so it can be bought there like the game's own tokens.
- **Basilica's minter** `0x456c4e7890c0400c642bff528a8f75a0608dc953` (`Contracts.BASILICA_MINTER`, as the user named it):
  code, no name/symbol/owner getters; two functions: `mint(address[])` and an unnamed `0x50eb833b`. Deployed at
  23,932,888; it minted one ΒΑΣΙΛΙΚΗ through 0x50eb833b in the sample. `Basilica.Minters(it)` = 0. What it is for
  beyond that is unknown: the game names it and calls nothing on it.
- **DO** `0x98dbd5e4f78e53884c77573407727c3779ca3bad` (`Contracts.DO`): name "DO", symbol 搞, 18 decimals, supply 56;
  deployed at 23,833,935 ("2025-06-27, Cho=TethysCHO" in the site's teardown list). Its author, 26 Jun 2025 (email):
  "the code will be the same as basilica … the idea is you will be rewarded 1 of the new token for taking ownership of
  your own lau … there will be no initial mint or lp"; the name/symbol DO / 搞 was the author's suggestion in that thread.
  - `Take(address qing)` (`0x8f26e8d5`; named by keccak) sends **1 搞 to the caller's current LAU**, once per QING
    (`DO.Minters(QING)` = 1 after). Measured: it goes through only from the wallet that owns the QING's `Asset()` LAU,
    proven by that LAU's Saat(2) = wallet % Motzkin. That need not be the wallet's current LAU: `0x18f6…3111` took
    "winner QING" (asset LAU `0xf903…1ed4`, its own, not current) and was paid at its current LAU `0xcce8…aac7`. From
    anyone else it reverts `FuckOff(address caller)` (`0x2832ef10`); some QINGs revert with no data (why is unknown).
    On a QING already taken the simulation returns without error; whether a second Take pays is unknown (no log seen).
  - So "taking ownership of your own lau" in play: a QING made over a LAU you own (its asset is your LAU) earns 1 搞.
- In the game (`LauMints`, pure; `LauMintsRead`; `LauMintsPanel` in `LauMintsLayer`): both in `PlayerState.TOKENS`
  (wallet/LAU/YUE in the one Multicall) and `Basilica.Minters(your LAU)` in the same call (`basilica_minted`, −1 unread);
  the pack shows both (Mint… / Take… open the panel); the identity card's line and its "Basilica & DO…" button. The panel:
  your holdings of each (block), your LAU's Basilica (minted / not yet / —) with Mint, and every QING over a LAU you own
  (`LauFinder.find` + the registry's `asset`, `LauMints.do_candidates`) with `DO.Minters` read in one Multicall, taken ✓
  or Take. Each write: Wallet.send simulates from your wallet (a FuckOff or panic stops it there) → sign → the receipt's
  own Transfer from 0x0 to your LAU of 1 token (`LauMints.verify`) → `Minters` re-read at the receipt's block → Session
  refresh. Neither token is moved by "Where to keep it": only shown (their LAU → wallet path is not verified).
- Levels (the user's word, 2026-12-08): two later moves on the ladder, fifteen in all. "Your LAU's Basilica" (after the
  room line: it needs only a LAU) is decided by `Basilica.Minters(LAU)` (`Levels.basilica_fact`: 1 yes, 0 no, unread —);
  "DO for a QING of yours" (after the Beat: it needs a QING over your LAU) by a 搞 mint to your current LAU in DO's logs.
  `MoveLog` scans both (Transfer from 0x0 to your LAU, from each deploy block, progress kept per LAU), keeps the mint's
  tx and block, and names DO's QING from the Take's calldata (`first_mint`, `take_qing`). A 搞 paid to a LAU you used
  before is not seen until you switch back to it: none there is "no" only for the current LAU. When either is the next
  level, the levels panel offers "Basilica & DO…".
- Selectors `Mint()`, `Minters(address)`, `Take(address)`, `PersonalMinter()` in `Contracts.SELECTORS` and the golden.
  Shot: `--scene=res://scenes/territory/territory_v2.tscn --view=hud --session=0x… --open=mints`. Tests: `tests/test_lau_mints.gd`.

## 104. Her tournament: the bear arena (2026-12-08, WP 17.3)

Hers: her `teddy_bear_tournament_3d.html` ("TOURNAMENT BRACKET · STAGE A", her bears fought two at a time, "Initiate
Arena Match", "Next Tournament Stage", her ARENA LOG), her five Court bears (AuncientCourt.BEARS: Judge Bear, Witness A,
Witness B, Juror 1, Juror 2), her plush (TeddyBear). Her page's own arena core (`/api/arena/…`) is a local server: not live,
not used. Ours, and real: everything a bracket is made of is read from the chain at one block.

- **The bracket** (`BearTournament`, pure): up to eight bears in one QING. Players present enter with their card HERE (their
  `YUE.Bar(this QING)`, the Bars Duel's card); her Court fills the empty seats as the house, bear i playing Dysnomia's i-th
  strongest card. The draw block's hash seeds the bracket (each entrant by SHA-256("seed:<hash>:<code>")) and picks each
  bout's stat (RAVEN = Hypobar floors, EAGLE = Epibar floors). The higher floors win; the same floors go to the exact bars,
  then the other stat; only bars exactly equal in both go to the hash. Byes when fewer than 8 (4, 2).
- **The read** (`TournamentRead`): the bears present = you (Session) + the signed-in players in this room on the game server
  (`Net.client.peers`, server-verified wallets; never guests) → `CHAN.Yan(wallet)` then `YUE.Bar(QING)`, both in Multicall3
  at ONE head block, and that block's hash (`BlockClock.read`). No YUE / no bars here = out, with why. The house plays only
  the SHIPPED snapshot (`DevelopmentSnapshot.shipped_records`), never this machine's cache, so anyone with the same build
  replays it.
- **The room line**: `🧸 bears v1 <draw block b36> h@<house snapshot block b36> <code>,… > <champion>` (a player's code = the
  first 8 hex of the wallet, the house h0…h4; ~110 chars). Posted from the stage desk through `TableBook.post` (simulate →
  sign → receipt → the line read back); free otherwise: nothing paid, minted or claimed.
- **The replay** (`TournamentRead.replay_line`): each code matched to a wallet this machine knows (the known players, the
  speaker, you, the players here; unknown or shared by two = "—", never a guess); their bars at the line's block; the house
  only if this build ships the snapshot the line names (else "—"); the hash; then the same draw. A line naming another
  champion is ✗ with why, and so is a draw at or after the block the line was mined in (drawn knowing the hash).
  Fixed on the way: a replay's ids are codes, and `_code` now keeps a bare 8-hex code as it is (it had cut it to 6, so a
  replay seeded differently; a test now checks the replay's bracket bout by bout).
- **The arena** (a room of the town): `ArenaFront` due west of the Core at (−32, 0), the Post Office's mirror (below Outpost a
  roped ring and a tent on planks; from Outpost a hall in her Akiko L6 Motrox-16 with a little ring on the forecourt), door
  "arena" (`Travel.ARENA_SCENE`), compass ARENA, `/go arena`, NetEvents place "arena". Inside (`arena_place.gd`): the ring
  (her Court's colours on the posts), eight corners, the bracket on the back wall (one column a round, the champion's),
  her ARENA LOG on the right wall, POSTED HERE by the door (every 🧸 line in the room, replayed: ✓ / ✗ why / —), and the
  stage desk (`TournamentPanel`: the bears here, Draw, Play it out, Post it). Playing it out walks each pair into the
  ring under the bout's stat and floors; the punches are theatre, the result is the read.
- Shots: `--scene=res://scenes/places/arena_place.tscn --qing=0x… --session=0x… --arena=play|panel [--arena-freeze=N]
  --view=bout|ring|bracket|log|posted|desk` (a real draw at the head block; freeze holds the Nth bout mid-punch: PREVIEW);
  the front `--view=arena_front`. Tests: `tests/test_bear_tournament.gd`. Live (read-only): `tools/live_tournament.gd [-- --qing=0x…
  --wallets=0x…,…]` draws at the head block, prints the bracket and its line, and replays the line from the chain (2026-12-08:
  enter teh QING, block 28,258,795, a 53-char line, the same champion in 0.9 s).
- Not yet: a town object for the arena (`TownObjects`, 17.2), the players' bears as their own LAU curve before the read lands
  (a plain plush until `TardigradeBook` has it), and a bracket over several QINGs.

## 105. Cards across the table: the Bars Duel between two players, and a deck as a room line (2026-12-08, WP 17.4)

Maria's first ask was "the most basic and general 'cards' game possible", with "the 'cards' themselves are just any {json}".
The Bars Duel (§67) answered it against the house; this is the same deck between two players, and the deck as a line.
- **The match** (`BarsMatch`, pure): each deck = one card per QING where the player's `YUE.Bar(QING)` is non-zero, RAVEN =
  Hypobar floors, EAGLE = Epibar floors (`BarDeck`; equal floors go to the exact bars). A round: the picker sees their own
  card and picks a stat; the other card is drawn by the first block ≥ 2 s after the pick's server stamp, so nobody (the
  picker, the other player, the server) knows it at the pick. The higher stat takes the round, bars exactly equal take
  nothing; a loss by 4 floors or more is a wound, three end it; after 12 rounds the most rounds taken wins, then fewer
  wounds, else a push. The pick alternates; the same block draws the next picker's card. Draws: SHA-256("<hash>|<round>:p|o")
  into the player's own pile, reshuffled when it runs out. Rounds, wounds and alternation are ours.
- **Over the game server** (`NetMatch` kind `"bars"`, `InviteBook` "Bars Duel", op `pick [stat]`, SERVER.md §8b): the deal
  block (as Twenty-One's) gives the hash and the block both decks are read at (`BarsRead.decks_at`: `CHAN.Yan` → `YUE.Bar`
  over every QING founded by then, one Multicall; the Registry catches up to that block first). `needs_decks`/`give_decks`
  sit between the deal and the first pick; `Invites._replay` and `net_bot.gd` read them. A player with no bars there: no
  contest (a push; a stake is dropped). Two machines that read different decks have different digests → `disputed`.
  Stakes are honour-bound as at pool (`Wager`).
- **The table** (`BarsTable` + `BarCardFace`): an overlay wherever the arcade is (no seat): your card face up on your pick,
  theirs face down with what draws it, the two towers per card (16 floors), the exact bars, the deck block; hearts and
  rounds taken; each round's two cards revealed for 2.6 s; the log is NetMatch's events. Invite from the bell (N → "Bars");
  an invite brings you to the arcade (`GamesPlace.seat_for_invite` → `open_bars`); `/deck` in the arcade opens it.
- **The deck line** (`DeckLine`): `🃏 deck {"b":<block>,"n":<cards>,"c":{"<qing 8 hex>":[raven,eagle],…}}`, up to 12 cards,
  strongest first, ≤ 280 chars; posted from the table's "Your deck" through `TableBook.post` (simulate → sign → receipt →
  read back). Its signer is tx.from, never a name in the text. Every 🃏 line in the room is checked: the signer's deck read
  at the line's block, card by card (✓ / ✗ "the chain says …" / — a code shared by two QINGs), the count too; a deck block
  after the line's own block is refused.
- Live (read-only): `tools/live_bars.gd [-- --a=0x… --b=0x… --block=N]` (2026-12-08: 9 vs 24 cards at block 28,258,928 in
  2.8 s, 12 rounds drawn by real later blocks, a 190-char line checked ✓ against a fresh read, and ✗ as someone else's).
  Shots: `--scene=res://scenes/places/arcade_place.tscn --session=0x… --bars=play|reveal|over|deck` (PREVIEW: real decks and
  blocks, nothing sent). Tests: `tests/test_bars_match.gd`.
- Not yet: spectators of a bars game (NetWatch seats are pool and Twenty-One), a 3D card table for it.


## 106. The console: every game in the town in one library, and Go walks you there (2026-12-09, WP 17.5)

Maria's platform idea ("System0 … 46 titles", "an Open Source XBOX/Playstation/Neo-Geo platform") kept to what the town
has: one menu of every game, where it lives in the QING you would play it in, what it costs, and a Go that walks you
there. The cartridges in slots are from her Biomimetic video; the shelves, their colours and the walking are ours.
- **The library** (`GameLibrary`, pure, `scripts/games/library/`): 59 rows in eight shelves (TODAY, THE ARCADE, TABLES,
  THE AFFECTION FAIR, ROOF AND SKY, THE PAD, HER GAMES, ON HER SITE), each {id, title, group, blurb, by (ours / hers /
  her site's), door ("" = out on the land, arcade, void, arena), spot, cost, cost_more, needs, free, where}. Rows come from
  the catalogues themselves (`ArcadeCatalog.games()` (sprite carts stay inside their cabinet), `basins()`, `site()`,
  `MidwayGame.GAMES`, the rides, golf's two lanes, the tower, the pad, the rally, her games, the Void's three, the arena);
  every price comes from `Prices` (`arcade_cost`, `ROCKET`, `RIDE`, `STRIP`, `WAGER_MAX`, `price(EngineSim.CODE, 1)`).
  Go never pays: each game asks for its ticket at its own counter.
- **Here or elsewhere** (`status(e, facts)`, `facts_for(qing, tier, name)`): the QING's own build decides. The pub QING has
  no hall cabinets (its arcade is Sunny's Pub); the fair's stalls and rides open by `FairSite.fair_tier` (and, in a built
  territory, by `FairSite.library_built()`); the tower needs tier 2. An unmeasured tier is "—" (unknown), never a guess.
  The list marks it on each cartridge's lamp: lit = here, hollow = elsewhere, a dash = unmeasured; Go is off elsewhere.
- **Go** (`route(e, here)` → walk | door | inside | out | warp | none; `ConsoleGo`): out on the land a walk (`_walk_to`
  with an arrival callback: `territory_v2._library_spot` → the fair through its arch and down the midway
  (`FairSite.library_route`), the roof lift's foot, the tower's lobby then its lift, the pad, the rally arch, her desks,
  the nearest summit); a door's game: walk to the door (`_door_front`) and in through it; from inside another place:
  out of its door first; from the front door or the Field: a warp first (`ConsoleGo.guess_target`: the last territory,
  else your biggest bar). A Go across a scene waits as `GameLibrary.pending` {qing, id, at} for `PENDING_MS` (2 min);
  the next scene takes it once (`take(qing, door, now)`: a place only its own door's rows; another QING or a stale Go
  drops it). Any move key stops a walk; a walk gives up after 14 s inside a place.
- **Walking round the furniture** (`GameLibrary.detour`, pure): inside a place the walk plans round the room's colliders
  (`PlaceBase.library_obstacles()`: every StaticBody3D box/cylinder at body height as a capsule, plus the pool and card
  tables and the cabinets in `GamesPlace`): A* on a 0.25 m grid (≤ 180 cells a side; octile, no corner cutting, a
  binary heap), then pulled straight wherever the line is clear (0.45 m off everything). An obstacle either end stands in
  is left out (the cabinet you walk up to). No way through: straight on, and the timer stops it. The first planner
  (side waypoints round each obstacle) ping-ponged in the pub's partition gap; the grid does not.
- **The panel** (`ConsolePanel`, CanvasLayer 95, `ConsoleCart` rows): shelf chips + a search box, the list (each row a
  cartridge in its slot in its shelf's colour, title, where, cost), the detail (who made it, what it is, WHERE, WHAT IT
  COSTS, why not, Go: "Walk there" / "Out, then there" / "Warp, then walk"). ↑ ↓, Enter, Esc. No key of its own
  (FirstHour keeps new keys): the Esc menu's "Games", `/games` (or `/console`) in the chat bar, the front door's GAMES door.
- Check: `tools/probe_console.gd [-- --only=stall,cabinet,out]` (SUNFLOWER: walk to a fair stall and get its Use prompt;
  from outside the pub to Entropy Drift, through the door, round the partition, the cabinet opens; from the pub to the
  Seven Colours: out, across, into the Void, up to the terminal). Shots: `--console[=<shelf>|<row id>|<words>]` in any
  scene (the front door, a territory, a place). Tests: `tests/test_game_library.gd` (rows, prices, the pub, the fair's
  tiers, the tower, search, routes, the pending Go, the detour).
- Not yet: Go to a game in another QING from inside a territory (it says "Not in this QING"; warp first), the console
  as a cabinet in the arcade itself.

## 107. Your printed plate: one page with her colophon and a seal anyone can recompute (2026-12-09, WP 17.6)

Maria's 2 Dec line ("money you could print, scan and use but it would always be subtly unique because of the specific
qfns you choose") kept to its harmless half: a keepsake page of your own specimen. It is never money, it holds no key
and it makes no claim; nothing is signed or sent. Her colophon (Talmud :126–127) and her finishes as "a verifiable
one-to-one reflection of the digital state" (Auncient Ecosystem :157–182) give its form; the seal, the page and its
type are ours.
- **The read** (`PlateRead`, read-only): `QfnReader.read(lau, wallet, block)` (it now takes a block: LAU.On() →
  SHIO.Rho() → Rod and Cone View() + Dynamo(), each call pinned to one block), then `LAU.Username()` at that SAME block.
  Given a plate's block it re-reads the plate there.
- **The text and the seal** (`PrintedPlate`, pure): one value a line, each ended by "\n" (UTF-8): `dysnomia plate v1`,
  `chain 369`, `block <n>`, `lau`/`shio`/`rod`/`cone` (lower case), `barn <decimal>`, the Rod's 13 View() words in
  `QfnReactor.FA` order then `rod.Dynamo`, the same for the Cone, `username <as read>` ("\" → "\\", a line break → "\n";
  empty when it has none). Numbers are always decimal, however the node returned them. The seal is the SHA-256 of that
  text; `sha256sum` of the saved .txt gives it. Any part not read (a View() short or missing, a Dynamo(), the Barn, the
  Username, the block) means no plate and says which: nothing is filled in. `parse` reads a plate back; `differ` names
  the values a re-read changed. The test recomputes a seal against Python's hashlib.
- **The page** (`PlatePage`, A4 at 300 dpi = 2480 × 3508, drawn only from a whole read): the Username as read, the
  organism · laminate · class · state, the four addresses; her specimen plate of your pair (`SpecimenPlate`, her paper
  theme "ink"); your name, drawn (`NameTurtleTile` at `print_scale` 2.6, the finished walk, no state line; no Username:
  the page says so); her eight checks (✓/✗/·, her step's name, the formula's first clause); every value read in a table
  (Rod · Cone, then the Barn), so the seal can be recomputed by hand; her colophon: the block and the checks passed of 8,
  "Seal (ours): sha256 …", "Qed.", the keepsake line, the recipe. Its finishes come from the chain only: the page's rules
  are the laminate (`QfnReactor.build`'s material: gold, copper-rose, or platinum for a red-foil organism) and the lit pins
  on the plate.
- **Drawn and kept** (`PlatePrint`): an off-screen SubViewport at the page's size, drawn once (MSAA 4×); a renderer that
  draws nothing (headless) gives no page. `save` → `user://plates/plate_<lau 0x+8>_<block>.png` + `.txt` (the exact text).
  The panel's preview is a Lanczos-reduced copy, not the full texture scaled.
- **The panel** (`PlatePanel`, CanvasLayer 95): the page beside its read (organism, laminate, class, checks, block, the
  seal in four groups), Save the page (PNG), Open the folder, Read again. Opened by the identity card's "Print my
  plate…" (under YOUR PACKAGE; the front door's and the Esc menu's "You" card) and `/plate` in the chat bar.
- Check (read-only): `tools/print_plate.gd [-- --lau=0x… --wallet=0x… --block=N]` prints the read and its seal (2026-12-09:
  8 of 8, ~2.2 s); under xvfb with `--out=<abs dir>` it writes the page and the .txt; `--check=<abs .txt>` re-reads at the
  plate's block and says "the same ✓" or names the values that differ ✗ (a changed `rod.Base` was caught). Shot:
  `screenshot.gd -- --session=0x… --plate` (any scene; reads and draws, saves nothing). Tests: `tests/test_printed_plate.gd`.
- Not yet: a QR or other machine-readable mark on the page (the values are printed; a scan is her idea, not needed to check).

## 108. The console goes anywhere, and stands in the arcade (2026-12-09, WP 18.1)

§106 left two "Not yet"s: a game that doesn't stand in this QING only said so, and the console had no place of its own.
- **Where else it stands** (`GameLibrary.elsewhere(e, here_qing, candidates)`, pure): the first of the caller's
  candidates (facts, `facts_for`) other than this QING whose `status` is "here"; {} when none is known.
  `ConsoleGo.candidates(tree)` orders them: your own QINGs (`Session.bars`, biggest Hypobar first, marked `yours`), then
  every QING in `DevelopmentSnapshot` that the registry knows, most developed first (unmeasured ones are left out: their
  status would be "unknown", never a promise). `GameLibrary.elsewhere_why(f)` words it: "your QING Teh Sun · Settlement".
- **The fair's stalls without building it**: the midway's order was a shuffle on the fair's shared generator, so only a
  built fair knew its stalls. It is now `Funfair.stall_kinds(seed)` (its own generator on `FairSite.seed_of(qing)`, the
  address's last 12 hex digits) and `Funfair.stalls_for(seed, fair_level)`: none on the survey lot, slots 4–5 at the
  Night Market, the six of the midway + the games corner's two + the striker from the Fairground, games only (the food
  stalls stand too but are not in `MidwayGame.GAMES`). `facts_for` carries them for any measured QING, and a stall that
  this QING's games corner stands one fair level up says "Its stall opens with the Fairground". The cost: every QING's
  midway was reshuffled once, and the props after it (crystals, crates) took new random draws. Territory state only.
  `tools/probe_console.gd` checks that the built fair's stalls equal the pure list.
- **Go there** (`ConsoleGo.go_to(tree, e, qing)`): `GameLibrary.hold` + `Warp.to`; the territory takes the held Go
  once built (`_library_pending`) and walks you to the building's door and in, or to the spot. A scene can refuse the
  warp (`library_can_leave`: the territory while you drive, ride or sit). The panel's button reads "Warp, then walk"
  with "It stands in …: Go warps there, then walks you to it.", or "No other QING known to stand it yet."
- **The console in the arcade** (`ConsoleKiosk`, `scripts/places/arcade/`): a lectern by the door (right of it,
  facing in) whose slanted top is the library as cartridges in slots, one row a shelf in `ConsoleCart.LABEL`'s colour,
  as many as the shelf holds (16 a row at most), with a marquee. Use at its front (`REACH` 1.6 m) opens the console;
  the console's own walks keep off it (`library_obstacles`). Shot: `--scene=res://scenes/places/arcade_place.tscn
  --view=console`. Sunny's Pub stands for the arcade in its QING and has no lectern: `/games` and the Esc menu still open it.
- Check: `tools/probe_console.gd -- --only=stall,warp,kiosk` (warp: in Sunny's QING a hall cabinet stands elsewhere; Go
  warps to the QING named, walks in through its arcade's door and up to the cabinet, which opens; kiosk: Use opens the
  console). Tests: `tests/test_game_library.gd` (stalls, `elsewhere`).

## 109. Watching a Bars Duel (2026-12-09, WP 18.2)

§105's "Not yet": NetWatch's seats were pool and Twenty-One. The server's book needed nothing: it lists, watches and
queues any game in `InviteBook.GAMES`, and "bars" is one (§105). What was missing was a way in and a watcher's table.
- **The way in:** the card table's prompt and Use (`GamesPlace._card_table_words/_card_table_act`): someone's
  Twenty-One to watch first, else someone's live Bars Duel ("watch the Bars Duel #id · A vs B · N watching · N next",
  `NetWatch.watch_words`), else sit down as before. `watch_bars(row)` asks the server; when the record arrives
  (`_on_net_match`) the Bars Duel's table opens on it (`open_bars`, which already served the watched game). No record in
  `WATCH_WAIT_S` (4 s): unwatch and say "—". Closing the table unwatches.
- **The spectator's table** (`BarsTable`, `_me` = -1): titled "BARS DUEL · WATCHING"; player 1 sits on the left;
  no pick or concede; "<name> picks: the other card is drawn by the block after."; under it "WATCHING · N watching ·
  N in line · you are 2nd in line for the table" (from the server's last `tables`, refreshed on `tables_changed`) and
  one button, "Wait for the table: play next" / "Leave the line (you are 2nd)" (`Invites.toggle_line(qing, "bars")`).
  When the game ends, the first in line is offered the seat as for the other tables (§86). A spectator sees the picker's
  card: the other player gains nothing by it, their card is drawn by a later block and they don't pick.
- Checked over a local server (`tools/server.sh --port=…`; `net_bot.gd` Ann `--invite=<Bo> --game=bars --stake=2
  --play`, Bo `--accept`, Cy `--queue=bars`): the shot `screenshot.gd -- --scene=res://scenes/places/arcade_place.tscn
  --qing=0x… --net-url=ws://127.0.0.1:N --net-key=<test key> --watch-table=bars:seated` opens the table watching, "1 watching ·
  1 in line". A stake keeps the game live: test keys hold no bars, so without one it ends at once as no contest.
  Preview (no server): `--bars=watch`. Tests: `tests/test_net_watch.gd` (listed, watched, queued, offered, worded).

## 110. The arena in the town (2026-12-09, WP 18.3)

§104's "Not yet"s: no town object for the arena, and a player's bear was her plain plush until its LAU curve was read.
- **The arena's door** (`TownObjects`, id "arena": nouns arena/tournament/bears/ring/stage, EDO-22 step 21): look at
  (`fact:arena`: her Court's five are the house, up to eight bears, the bracket ours), read (`fact:tournament`: the last
  `🧸 bears v1` line in the room's lines read so far, "<champion> won, N bears, drawn at block B (as posted: the arena
  replays it)", the champion by `BearTournament.who(code)`: "her Court's Judge Bear" or "0x1a2b3c4d…"; unread "—"),
  open (`door:arena`, walks you in). Anchored at `territory_v2.arena_door()`.
- **It hides no cel**: the 12 cels are drawn from the objects' verbs, so a new object would move every town's finds.
  `TownFinds.FIND_OBJECTS` pins 17.2's fourteen; the draw for a town is pinned in a test, and was compared with the
  stashed 17.2 code (identical). A later object that should hide cels needs that list changed, which moves them all.
- **Bears before the draw** (`ArenaPlace._prefetch_bears`): on arrival and every 8 s the arena asks
  `TardigradeBook.request` for each wallet `TournamentRead.present_wallets()` names (yours, and players the game server
  says are here; never a guess). Its cache decides what to read (one Multicall a wallet; a failed read is retried after
  its TTL). A drawn bear then wears its curve at once: checked headless, a wallet's design was in 5.4 s after arrival.
  Before its read, or with no LAU, a bear is still her plain plush.
- Shot: `screenshot.gd -- --scene=res://scenes/territory/territory_v2.tscn --qing=0x… --session=0x… --search="arena:> read
  the arena"`. Tests: `tests/test_town_search.gd` (`test_the_arena_stands_but_hides_no_cel`).

## 111. The things inside the places (2026-12-09, WP 18.4)

§99's "Not yet": her rooms you can search stood in the town only. Indoors, her verbs found nothing but look/exits/who.
- **The catalogue** (`PlaceObjects`, `scripts/world/rooms/place_objects.gd`, pure): five places, 19 things, each
  {id, name, nouns, EDO-22 step, verbs}. A verb is `fact:<key>` (a line, with its source and block), `act:<key>` (the
  place's own action: the panel or seat Use opens at that thing, walked up to first) or `door:out`; every thing also
  takes walk to and look at. Arcade: the console, the credits counter, the card and pool tables, the DJ booth. Pub: the
  bar (talk to / use = order: Sunny's menu), the TV, the tables. Hall: the board, the cipher computer, the door. Void:
  the terminal, the seal, the crank, her Court. Post office: JOE's window, Scheuchzer's statue, the tally wall.
  `resolve` takes a whole name or noun first, then any word of a noun ("dj booth" → booth); "table" alone names
  nothing (two tables: no guess). The arena has no catalogue: its stage desk is the room.
- **In the place** (`PlaceSearch`, a child of `PlaceBase`): built on the first frame from the place's
  `search_anchors()` ({id: Vector3, y = the mote's height}); motes (`search_mote.gdshader`, one MultiMesh) on what you
  haven't looked at, kept per wallet and room in `user://place_search.cfg` (the Void is one room, "void/void"; tool runs
  never write it); the focus (`TownObjects.focus` with a 4.5 m reach) sounds its EDO-22 step from the territory's
  tonic; one line under the place's prompt: "E  look at the tally wall  ·  RMB  her verbs", or only "RMB  her verbs on
  …" while the place's own prompt is up. The place's prompt always wins: Use looks at the focus only when the prompt is
  empty and you are not at the door. The ring (`RadialMenu`) offers her verbs on the focus, as in the town.
- **Answers**: `PlaceSearch.fact` asks the place first (`place_fact(key)`: the post office's queue and windows from
  the room's lines, its tally from `TallyBook`'s span, Scheuchzer's lamps from `Ledger.last()`, this computer), then
  its shared lines: the console (`GameLibrary`), the counter (`Prices.menu_line()`), Sunny's menu (`Prices.DRINKS` +
  `BarTab.DRINKS`), a table's live game (the game server's tables; offline "—"), the DJ (`Net.dj`, else the house set),
  the TV (the Telegram bridge, else dark), the board (`ChatFeed.current`), the cipher (the author's design, a puzzle),
  her story, the seal, her wheels' teeth, her Court. A test asks every fact a verb can reach and checks each has a
  sourced line the bear will say.
- **Actions** (`place_act`): the tables (`GamesPlace`: walked to their seat, then the same act as Use: watch first,
  then sit), the console (arcade), the order (pub: `walk_up_to` the bar, the menu), the cipher (hall), the terminal,
  the seal, the crank and her Court (Void). `PlaceBase.walk_then(to, near, act, what)` is the console's Go walk
  (`GameLibrary.detour`), now shared. Nothing signs by a verb alone: each opens the panel that asks.
- **Typed lines**: `ChatFeed.run_verb` sends her verb to the place's `PlaceSearch` when the noun names a thing there;
  otherwise "Nothing here answers to “x”. Here: …". `/look` in a place says "Here: <the things>." and how many you
  haven't looked at (`PlaceBase.room_snapshot`, `RoomFacts` "things"). "> use cel 3 on …" indoors: her cels belong to
  the town's things; none hide indoors.
- **Two fixes found on the way**: (1) the bear's subtitle and the ring sat under `ChatHud`'s dock root, which is hidden
  where there is no dock (the hall, the Void, the post office: `ChatFeed.FEED_SCENES`), so neither showed there; both
  now hang off the overlay itself, and the ring opens in those places while you walk (`ChatHud._place_ring_allowed`:
  no panel, no chat, no door under way). (2) Those places' own chat panel (`ChatController._post`) would have sent a
  typed "/look" or "> read the board" to the wallet as a room line; a line starting with "/" or ">" now goes to
  `ChatFeed.run_verb` and is never posted, as in the chat bar.
- Shots: `screenshot.gd -- --scene=res://scenes/places/<place>.tscn --qing=0x… --session=0x… --search=<thing>[:<line>]`
  (`PlaceBase.preview_search`). Tests: `tests/test_place_objects.gd`.
- The board a place speaks of is its own (`PlaceBase.room_feed()`: its `ChatController`'s feed, else `ChatFeed.current`),
  in `/look` (`room_snapshot()["board"]`) and in the board's facts: `ChatFeed.current` is the HUD's room, which the hall
  does not set (the first shot had the bear call a full board "— (not read yet)").

## 112. A mark the printed plate can be scanned by (2026-12-09, WP 18.5)

§107's "Not yet": a page could be checked only by typing its values back in.
- **The encoder** (`QrCode`, `scripts/qfn/qr_code.gd`, pure, ours): ISO/IEC 18004 Model 2, byte mode, versions 1–10,
  levels L/M/Q/H (the standard's block table), Reed-Solomon over GF(256) with 0x11D, the eight masks and the
  standard's penalty (runs N1 3, 2×2 blocks N2 3, finder-like runs N3 40, balance N4 10), the smallest version that
  holds the bytes. `decode` is the way back: both format copies must agree, then unmask, de-interleave and check every
  block's error correction (no correction: a mark we drew must read clean), then byte mode.
- **Checked against others**: `node tools/golden/qr.js <dir with node_modules/qrcode and jsqr>` writes
  `tests/golden/qr.json`, 10 cases (L/M/Q/H, versions 1–10, UTF-8 text, fixed masks) from node's `qrcode`, each read
  back by `jsQR`; `QrCode.encode` gives the same modules for every case, and decodes every golden. The masks differ
  only in our choice where libraries' penalty scores differ, so the goldens fix the mask and a test checks that ours
  picks the lowest of our own scores.
- **What it says** (`PrintedPlate.mark_text`): `dysnomia plate v1`, `chain 369`, `block <n>`, `lau <0x…>`, `seal
  <sha256>`, a line each (160 bytes: v9 at level M). Not the whole canonical text: 37 lines with 28 numbers of up to 78
  digits would need ~2,500 bytes, past version 30, too dense to print at a size a phone reads. With the block and the
  LAU anyone re-reads the pair at that block, writes the text as `PrintedPlate.recipe()` says and compares the
  SHA-256 with the seal; the page prints every value too. `parse_mark` reads it back.
- **On the page** (`PlatePage`): beside her plate on the right, 7 px a module at 300 dpi (≈ 0.59 mm; 53 modules ≈ 3.1
  cm, 3.6 cm with the 4-module quiet zone, white), INK on paper, whole pixels; under it "Scan: the block, the LAU and
  the seal. Re-read the LAU at that block, write the read as below, and its SHA-256 must be the seal."
- **Kept only if it reads**: `PlatePrint.render` samples each module's centre in the drawn image (`mark_back`, dark
  under half grey), decodes it, and gives no page unless it says the plate's own mark text (`[Plate] the page's mark
  did not read back`). A page from block 28,260,396 (`tools/print_plate.gd -- --wallet=… --out=<dir>`) scans with jsQR
  whole, at half and at a third of its size.
- A keepsake still: the mark is no key, no claim and no link; it names no server. Tests: `tests/test_qr_code.gd`,
  `tests/test_printed_plate.gd` (the mark's text, its place on the page, a read back from pixels, a torn mark refused).

## 113. The party's pull (2026-12-09, WP 18.6)

§99/§76's "Not yet": a party searched the same town as strangers would, each alone.
- **What goes over the server** (`NetParty`, SERVER.md §8f, feature "pull"): `C_PARTY_FINDS` (81) `{seen, cels}`: the
  `TownObjects` ids you have looked at in the party's QING and the number of her cels you have found there. Never which
  cels, which verb, or where: a party is drawn to places, the finding stays each player's own. The server keeps known ids
  only (sorted, once each) and the count clamped to 0–12, per member, while they are in the party; `S_PARTY` members
  carry `seen`/`cels` (`NetParty.clean` keeps them only for valid members).
- **Sending** (`Net.share_finds(qing, seen, cels)`, from `TownSearch` on arrival, on each new look and each find): kept
  as your latest, sent only when you are in a party in that same QING and the server's copy for you differs; on every
  `S_PARTY` it checks again (a new member gets everyone's at once, and the echo ends it). Nothing is sent without a
  party, and tool runs send nothing (they never join a server unless `--net-url=`).
- **The pull** (`NetParty.pull(party, me, my_seen, present)`, pure): the objects present that nobody who has said has
  looked at; nothing until at least one other member has said (with nobody to be drawn with, the motes are as before).
  `TownSearch._paint_motes` puts it in the motes' custom alpha; `search_mote.gdshader` draws those warmer (gold,
  `pull_tint`), ~1.9× brighter and breathing faster. They repaint on `Net.party_changed`.
- **Words**: `/look` in the town adds "Your party: N things here none of you has looked at (lit gold)" (or "has looked
  at everything here"), "(2 of 3 have said)" while someone hasn't, and "bea has looked at 6 things here and found 2
  cels" per member (`NetParty.finds_words`; names are the chain's, as everywhere), sourced "your party (the game server)".
- A party is still company: no find is shared, counted for anyone else or paid. Tests: `tests/test_party.gd`
  (`test_the_party_shares_what_it_has_looked_at`, `test_look_says_the_party_pull`).
- **Check it over a server**: `tools/server.sh --port=N`, `net_bot.gd -- --url=ws://127.0.0.1:N --qing=… --key=0x…02
  --finds=heart,pylon:2`, then `screenshot.gd -- --net-url=ws://127.0.0.1:N --net-key=0x…01 --session=<its wallet>
  --qing=… --search=heart:/look` (prints `[shot] party pull: {…}`). Found on the way: since WP 17.4 `net_bot.gd` did not
  compile (`NetMatch` → `BarsMatch` → `BarDeck` → `BarColumns` → `TowerEtch` → `PlayerRecord` names the `Chain`
  autoload); the tower-floor rule now lives in pure `Development.floors_for` (`BarColumns.floors_for` delegates), so
  `BarDeck` no longer reaches the tower. A class a `-s` tool names must not reach an autoload by name, however deep.

## 114. The launch kit, ready to switch on (2026-12-09, WP 6.3)

WORLD is still not deployed: the deployer's nonce read 712 at block 28,260,624, and `tools/world_launch_smoke.gd` printed
"Nothing to smoke". 6.3's acceptance (the post-deploy smoke passes) can only be met at launch, so this WP builds the rest
of the kit so that launch day is a reading and a one-line edit, not new code. Everything below stays off until then.
- **The gate** (`WorldMoves.gate`, pure): a take may be sent only when World watch has verified a wired WORLD AND
  `WorldRules.LAUNCH` holds a block and an order the smoke answered ("registry" | "swapped"). The shipped LAUNCH has no
  block (a test checks it), so nothing can be sent before a person has read the smoke. A raid (`raid_gate`) also needs a
  WAR whose `World()` is that WORLD and its H2O (`Water()`): World watch now reads both (`_inspect_war`, `World.point`),
  and `World.address_of("WAR")` is "" until WAR is wired to the verified WORLD.
- **The writes** (the war table's Code and Raid buttons; the plinth's WORLD panel names the gate's reason): the exact
  calls `WorldMoves.code_tx` (the board cell from `LaunchSmoke.centre_args` for the order read) and `faa_tx` (the ladder
  place, `next_target` = the first place holding a creator; › aims at the next), each through `Wallet.send` (simulate from
  the wallet → sign → receipt → the mined tx must equal the request). The receipt then decides, not the wallet:
  `take_verdict` = VITUS minted to YOUR YUE → "taken", no mint → "no take" (your roll below the cell, or 0; Su and Beat
  still ran), a mint to another YUE → refused; `raid_verdict` = H2O minted to your YUE → "struck", else "dry". Then the
  board and the purse are re-read and `Session.refresh()`. Disabled with the reason when Beat fails here (the Code would
  revert), when the wallet window is not this session's account, or while one is in flight.
- **The purse** (`purse_calls`/`purse_take`): VITUS and H2O in your YUE and WAR's `CO2()` (one counter for everyone), one
  Multicall3 call at one block; on the war table's sheet once WORLD is live. A failed read stays "—", never 0.
- **The claims index from the chain** (`WorldClaims`): WORLD records no claim event, so a take is found by what it leaves:
  VITUS's mint logs (Transfer from 0x0; one topic filter, chunked by `Chain.logs.scan`) from `FROM_BLOCK` = 28,260,624
  (proven: no WORLD then), each new tx read once (`eth_getTransactionByHash` + receipt, never batched, ≤ 120 a refresh; the
  rest wait, said "more to read"), kept when it is a call to WORLD with Code's calldata and its receipt holds the mint.
  `latest(rows, qing)` = the last take per cell (block, then position in the block); `WorldCells` uses it first and the
  site's /api/world-claims only if the chain's index fails. OPEN (§81): a take with Dione 0 may mint nothing; then it is
  missed (the cell's value still shows it was coded).
- **King of the hill** (`WorldClaims.hill`, `hill_line`): wallets by cells where theirs is the last take, most first; a tie
  goes to who has held their newest longest. Said as "the last take on N cells", never as an owner (cells hold a value).
  On the war table under the roll and on the plinth's label ("hill: 0x…·N"). Territory state, the same for every viewer.
- **The launch line**: the smoke now ends with `paste const LAUNCH := {"block": N, "order": "…", …}` built from its own
  answers; a person reads the run, then pastes it into `scripts/state/world_rules.gd`. An unanswered step stays "".
- **Launch day, in order**: World watch reads "live" → run `tools/world_launch_smoke.gd` from a ready wallet → read every
  answer → paste the line → `tools/check.sh` → the war table's buttons switch on. Before then the live view cannot be
  seen on screen without inventing cells; it is tested by its pure parts (`tests/test_world_kit.gd`).


## 115. Plays are minted, not spent (2026-12-09)

The user's call: in-game plays should be AFFECTION's own mint calls instead of spending AFFECTION. So a ticket is now the
player's own call of `AFFECTION.Upsilon(code, false)`, and the player keeps their Ⓐ.

- **Why Upsilon** (measured 2026-12-09 with `trace_call` + `stateDiff` at block ~28,260,7xx, from `0x…dEaD`, a wallet that
  holds nothing): every uint64 tried (0, 1001, 4.7e18, 2^63−1, 2^64−1) succeeds, uses 20,130 gas (`eth_estimateGas`
  0xc268), and moves AFFECTION's `totalSupply` (slot 2) by exactly +1e18 plus AFFECTION's own balance slot: one Ⓐ minted
  into AFFECTION's reserve (§1). It touches only AFFECTION and MATH. Pi() mints 3 Ⓐ but takes no argument, so it cannot say
  what it bought; Upsilon's uint64 can. Nothing reaches the player, the QING, bars, Charge or range.
- **The code** (`MintTicket.encode`): bits 48–63 `MAGIC` 0x5449 ("TI", version 1; the top bit stays 0), bits 16–47 the
  QING's tag (the first 32 bits of its address), bits 8–15 plays (1 single, 2–99 a strip), bits 0–7 the item (TicketCode's:
  fair games 1–7, any 8, rocket 9, arcade 10, golf 11, engine 12, dark lane 13, **ride 14** (new), general 0). The second
  argument is false (the pub's Upsilon Fizz is the one that twists phi, and its seed is no ticket code).
- **The proof** (`MintTicket.check`, pure): the receipt read from the chain has status 1, from = the signer, to = AFFECTION;
  the transaction's input (read from the chain: `FairBoard.ticket_receipt` attaches it as `receipt["input"]` when the
  receipt went to AFFECTION, and only when the tx's `from` matches) is Upsilon with a v1 code naming this QING's tag. The
  mint log (Transfer(0x0 → AFFECTION)) is shown ("+1 Ⓐ into AFFECTION's reserve") and never required: AFFECTION stops
  minting at its cap (1,111,111,111 Ⓐ; supply 505,921,071 at block 28,260,4xx) and the call still stands as the ticket. An
  unread input is "—": the board keeps the line pending and asks again, never guesses. At purchase, `Wallet.send` has
  already read the mined tx back and required it to equal the request, so `ArcadePay.mint` attaches the asked calldata.
- **Both kinds verify** (`MintTicket.of`): a mint ticket by its calldata; an older ticket by AFFECTION's Transfer(signer →
  QING) and TicketCode's amount, against the older prices (`Prices.covers`; a mint covers by definition). `FairBoard.
  ticket_check` (room boards, golf's lanes, her engine house, `Season`, the activity feed) and `FairVerifier` (the
  server's boards) both go through it. Seeds are unchanged: play i of a ticket is `TicketCode.seed_tx(tx, i)`.
- **Paying**: `ArcadePay.buy(qing, label, item, plays)` = `mint` (simulate → sign → receipt → the mined call read back →
  `MintTicket.check` → AFFECTION's own balance re-read at that block, shown as "AFFECTION's reserve now holds …") + the
  local credit. `ArcadePay.mint` alone is a ride's ticket (used at once). `ensure_funds` (moving Ⓐ off the LAU) is no
  longer on the play path: a play needs PLS for gas, nothing else. AccessSteps' goals `arcade`, `fair_ticket` and `rocket`
  dropped the "Hold Ⓐ" step.
- **What stays a payment in Ⓐ** (payments by nature): a round for the house (`Prices.ROUND` to the QING, item 20), a tip,
  a gift, a wager, Fuel (Fornax), a venue's cover. **A drink** is now its own call and nothing before it (the five AFFECTION
  ops mint into the reserve; the house Su is a Su); `Prices.drink(id)` is 0 for every drink but the round.
- **What a mint can't be found by**: it leaves no Transfer to the QING, so no topic filter finds a wallet's mint tickets
  (AFFECTION's Transfer(0x0 → AFFECTION) carries ~94 logs a block, mostly other contracts' mints). So the rocket's lamps
  (`FairProgress`) add rule (c): single and per-game mint tickets this computer bought and proved (`ArcadePay.fair_codes`);
  on any other computer, a posted round (rule (b)) lights the lamp. `MoveLog`'s fair round level reads the same ledger
  (`ArcadePay.first_fair`, labelled "this computer's receipt"). Strips bought elsewhere are not rediscovered by logs.
- **The tradeoff, said plainly**: a QING no longer earns Ⓐ from plays (the till fills from rounds for the house, tips and
  Fuel); each play costs the player ~41k gas (21k base + ~20k) and adds 1 Ⓐ to AFFECTION's supply. `Prices.PLAY/STRIP/
  RIDE/ROCKET/DRINKS` stay as the older tickets' prices, never to be raised.
- Tests: `tests/test_mint_ticket.gd` (codes, calldata parsing, the proof, both kinds, the boards, rule (c), labels).


## 116. Her six lines are her six stages (2026-12-09, WP 19.1)

- **The source**: her Taiji narration, heard again in the Whisper translation (`entropy-ai-pulse/sources/maria/videos/
  whisper-small/`, video "Taiji System Mechanics", 1:59): "the six [lines] in the Taiji's 64 hexagrams correspond exactly
  to the six stages of the system's biological expansion". Her slides list the hexagrams and the stages but never join
  them; the narration does (docs/RESEARCH_WHISPER_2026-12-09.md). Her six stages by name (her slide at 2:20 and, the same
  six, her Lontara Tai Chi table in the tsfi2 notebook, `tsvos_technical_specs/LONTARA_…_TAI_CHI_BOOK.md`): Embryonic range ·
  Ontogeny · Dual-taxon metamorphosis · Colony reef and interposer · Self-hosting quine and spores · Planetary ring and Rule
  12 cycle (`HexagramLines.STAGES`). Her bead counts per stage (16, 256, 512, 2,048 …) are not the game's tiers and are not
  used: only the order is (`CoreEmbryo` keeps its own 16/64/144/256).
- **The rule** (`scripts/qfn/hexagram_lines.gd`, pure): the territory's own YI hexagram (`QfnPackage.of(q).hexagram` =
  QING.Entropy() mod 64, her card field) grows from the bottom as it develops: tier t (`Development.TIERS`, Wild 0 …
  Capital 5) lights t + 1 lines (`lit`); an unmeasured tier lights none ("—"), an unread Entropy has no lines. Trigrams
  from her FET table (`QingdomLand.trigrams`: upper = # >> 3, lower = # & 7, the Fu Xi order). **Ours**: which index bit
  is which line (bit 2 the bottom, bit 0 the top, a set bit broken: Qian 0 all solid, Kun 7 all broken, Zhen 3 solid at
  the bottom, Gen 6 solid on top).
- **The Heart** (`HeartOrrery`): its rings were already one per tier (`rings_for`); ring i now carries line i. A broken
  line is a ring in two arcs (`arc_tube`, gaps at ±90°, clear of the bead; `HexagramLines.ring_arcs`), a solid line a
  closed ring. Unread hexagram or tier → every ring closed (never a guessed line). `TerritoryCore._build_heart` feeds
  `set_hexagram`. Arc tubes wind clockwise (Godot's front faces) with end caps.
- **The card** (`TerritoryCard`): a row under the EDO strip, `HexagramGlyph` (six bars, lit lines in ink) + "Water over
  Mountain · 3 of 6 lines lit"; tooltip and Inspector ("Her six lines") name the source (Entropy mod 64, founded block;
  tier of Σ YUE.Bar(QING).Hypobar with its source) and her stage (`HexagramLines.stage`). `territory_v2._set_development`
  passes the tier to the HUD card (`set_development`); until then "lines lit: — (development unread)".
- Shots: `--view=heart` (close on the Heart, rings held still; `--hide-ui`), `--view=core`. RatKing
  (0xe4169cf2…400b, #46 Water over Mountain, Capital) shows broken, broken, solid, broken, solid, broken from the inside.
- Tests: `tests/test_hexagram_lines.gd` (all 64 against her trigram names, lit by tier, unread, card line, arcs, the
  Heart's rings, stages); `test_ui.gd` counts the card's third Inspector entry.

## 117. Keys to your YUE (2026-12-09, WP 20.1)

- **What CHAN keeps**: `_optInList[YUE][contract]`. CHAN calls that move tokens out of a YUE (`YueWithdraw`, and in her
  notes `YueForceTransfer`, cross-YUE markets/escrow) check `_optInList[YUE][msg.sender]` and otherwise revert
  `PlayerMustOptIn(player, YUE, caller)` (0xc1186d56, now in `Contracts.ERRORS` with its words). Su needs no key.
- **The read** (`YueKeysRead.read`, one block): the head, then CHAN's `NewSpenderContractOptIn(origin, yue, contract,
  allow)` logs (topic `Contracts.TOPIC_OPT_IN`; **nothing is indexed**, so every log is fetched and filtered by its data:
  origin = this wallet or yue = this YUE), then one Multicall3 of `CHAN.OptedIn(yue, c)` for every logged contract and every
  contract in `YueKeys.KNOWN`. **`OptedIn` takes the YUE first** (checked live; the site's guide labels it "Wallet").
  126 logs on chain as read on 2026-12-09 (head ≈ 28,262,900), 73 of them naming CHEON; most were sent from wallets with
  no YUE yet, so CHAN keyed them to the zero YUE and they bind nothing (the row says so: "sent before you had a YUE").
- **Your own wallet's key**: many wallets have allowed their own address. That is what lets the wallet call
  `CHAN.YueWithdraw` itself (game tokens only); it gives nothing to anyone else, so its row says so and has no Stop.
- **The rows** (`YueKeys.rows`, pure): allowed first, then unread ("—"), then not-allowed contracts that a log names; the
  game's own contracts that are not allowed and were never logged are counted ("15 of the game's own contracts asked: none
  of them may"), not listed. A failed read is "—", never "none".
- **Opt out only**: Stop = `CHAN.OptIn(contract, false)`, two clicks (the second names the call), simulate → sign →
  receipt (CHAN's own revoke log from this wallet for this contract: `YueKeys.verify_stop`) → re-read `OptedIn` at a new
  block. `Wallet.call_refusal` refuses `OptIn(_, true)`, any malformed `OptIn`, and `CHAN.TransferYue` (it hands your
  YUE to another wallet for good; moving a LAU stays on the site). SECURITY_AUDIT.md "Keys to your YUE".
- **Where**: `YueKeysView` under "Where to keep it" (`HoldingsPanel.keys`). The in-play "You" card now sits in a
  `ScrollContainer` (`territory_v2._open_you`): with the holdings unfolded it is taller than 720p and its foot could not be
  reached before. Shot: `--view=hud --session=0x… --open=holdings --scroll=1` (scrolls to the keys once read).
- Tests: `tests/test_yue_keys.gd` (real logs: parse, history, rows incl. before-YUE and own-wallet, summary, the stop call
  and the wallet's refusals, verify_stop, the error's words).

## 118. Your LAU's QING (2026-12-09, WP 20.13)

- **MAP.New(address token)** (0xddb59200, MAP 0xd3a7…dA75): anyone may call it; it makes the token's one QING ("[token
  name] QING", symbol "q" + the token's), the caller becomes its staff, the token's `owner()` an owner, CHO an owner; Waat =
  CHO.Luo() × the offset (so GWAT = false). The site's contract guide (`data/contract-guide/territory.js`) has the steps.
- **A free lookup**: as an eth_call from the wallet, on a token that has a QING it reverts `QingAlreadyExists(token, qing)`
  (0xc0136ba1), which names it; on a LAU without one it goes through (≈ 3.6M gas, nothing sent). Live, 2026-12-09: every
  one of the 17 opt-in wallets with a LAU already has one (e.g. 0xcf3e…afec's LAU 0x9847…d7b9 → s⊕vereign QING
  0xc0e7…e023); the gaps survey found 50 of 57 known players' LAUs with one. The other refusals now have words:
  `DerivativeQing(token, Waat)` 0xeac9c52c (the token is a QING), `ForbiddenToken(token)` 0x1e7c09c7,
  `OwnableInvalidOwner(origin, owner, what)` 0xd80c0864 (owner() = 0x0, e.g. CROWS).
- **The rule** (`LauQing`, pure): `lookup` → has / none / blocked / unread. Unread is any failed read, an unknown revert, or
  a QingAlreadyExists about another token: never "none". `found_plan` only from "none" for the same LAU. `verify_found`
  needs MAP's own `NewQing(QING, Integrative, Waat)` log (all in data) naming this LAU in the receipt.
- **Where**: Basilica & DO… (`LauMintsPanel`), a "YOUR LAU'S QING" section over Basilica: the QING by name + "Go to …"
  (`Warp.to`), or "Found it" (two clicks) → simulate → sign → receipt (NewQing checked) → `Registry.catch_up()` →
  MAP.New re-read (now naming it) → DO's rows re-read (Take for it) → `Session.refresh`. The identity card's line
  "QING   your LAU's: … (MAP, block N)" (`LauQingRead.cached`, asked once a run per LAU; a failed ask shows "—").
- Shots: `--view=hud --session=0x… --open=mints`; `--lau-qing=none|blocked` previews that section (marked PREVIEW).
- Tests: `tests/test_lau_qing.gd` (the real revert, a clean call, never a guess, the receipt, the errors' words).

## 119. The Wire: every room from one read (2026-12-09, WP 20.2)

- **The read** (`WireRead.read`): room lines are QING.Chat's `LogEvent(string,uint64,uint64,string)`
  (`Contracts.TOPIC_ROOM_CHAT`, nothing indexed). One eth_getLogs with **no address** over ≈ 7 days (`Wire.WINDOW` = 60,480
  blocks, sent as two halves), then only emitters in the registry are kept (anyone can emit the same event; they are counted
  as "ignored", never shown). Her email of 28 Feb 2025 asks for "one event monitor". Live, 2026-12-09: 28 lines from 24 QINGs
  in the week, 0 from other contracts; the call answers in under a second on rpc.pulsechain.com (it took 60,480 blocks at
  once; a 500,000-block read returned 980 lines from 933 emitters).
- **The backup node refuses it**: pulsechain-rpc.publicnode.com caps eth_getLogs at 50,000 blocks, refuses any read with no
  address ("Please specify an address…") and any address list over 10 (HTTP 403, -32602). So when `Rpc` has failed over to it,
  The Wire is "— (the node in use … refuses a read of every room at once)" (`WireRead.refusal`), never "quiet". The read does
  NOT go through `LogScanner`: its halving on a refusal would shrink the shared `max_window` to 2,000 for the session. Note for
  other readers: `Alerts`' multi-room tail sends address lists, which publicnode refuses past 10.
- **Rows** (`Wire.digest`, pure): per QING its lines, speakers (name + Aura), first/last block, the newest line (name, text,
  tx), newest first. Ages are "≈" from 10 s a block; the block is the fact (`Wire.tip`).
- **Where**: the front door's "TALKING NOW" (four rows, Go warps; under the weather), Explore (`LivelyPick.pick(…, talk_rows)`:
  players online first, then the QING that spoke last on chain, then a developed one), and the radar's DYSNOMIA mode with no
  game server (ice dots sized by lines, "N spoke · 7 d"). One read is shared for 120 s (`WireRead.fresh`).
- Tests: `tests/test_wire.gd` (real lines from Everest92's room, the filter, order, "—", LivelyPick, the backup's refusal).

## 120. Your journal (2026-12-09, WP 20.14)

- **What her contracts write about you**: your LAU's SHIO (`LAU.On()`'s fifth word, `QfnReader.shio_of`) emits
  `LogEvent(uint64 Soul, uint64 Aura, string)`: the Void's topic (`TOPIC_VOID_CHAT`) from the SHIO's own address (the Void's
  reader keeps Fomalhaute's only, so these never show there). Seen on 0x9753…9edb (LAU 0x9847…d7b9), 14 lines: "Added to
  Yi.Nu" (Soul 0, Aura 0) and "Cone Installed In Zheng Sigma" in its birth tx, "Username set to s㉾vereign", then "Withdraw
  Of <wei> <token> To <wallet>" for each LAU.Withdraw. Others in her code: "Alias[…] set to …", "Left Play". The SHIO
  also logs OwnershipUpdate and Transfer (not read here).
- **A line of your own**: `SHIO.Log(uint64 Soul, uint64 Aura, string)` (0xdaeee482): from the owner wallet it goes through
  (≈ 33,344 gas, trace: one call, no subcalls); from anyone else it reverts `OwnableUnauthorizedAccount`. The game passes
  your own Soul and Aura as read (`PlayerState.soul/aura`), never typed; lines are capped at 140 bytes (ours) and the
  panel says before signing that the line is public for good.
- **The rule** (`Journal`, pure): `parse`/`lines` (this SHIO + this topic only, de-duplicated, chain order), `kind_of` (her
  openings → born/name/alias/withdraw/left, else "own"; the plain words are ours), `shown` (addresses shortened; the tooltip
  keeps the line, tx, Soul and Aura), `card_line`, `write_plan`, `verify_write` (the receipt's SHIO log with these words).
- **The read** (`JournalRead`): On() at the head, then the SHIO's lines over the whole chain in one eth_getLogs with its
  address (as LauFinder does), else LogScanner windows from 22,000,000; cached per LAU for the run.
- **Where**: `JournalPanel` (identity card "Journal…", `/journal` or `> journal` anywhere; newest first; Write it → two
  clicks → simulate → sign → receipt → read again), the card's "journal  N lines · newest: …" line. Shot
  `--view=hud --session=0x… --open=journal`.
- Tests: `tests/test_journal.gd` (real lines: birth, username, withdraw; other emitters/topics; the card; the write + proof).

## 121. Who spoke, what you hold, names you keep (2026-12-09, WP 20.15)

- **Who spoke** (`SoulBook`): a room line carries its speaker's chain name, Soul and Aura, never a wallet.
  `CHO.GetAddressBySoul(uint64)` (0x60844f9d, a view) names the wallet behind the Soul: Everest92's line "E 277.7T" at
  0x0a2f…2634 (Soul 220,226,379,031,929) → 0x1f97…6436, and the line's own Aura checks it (Aura = wallet mod MotzkinPrime,
  299,105,663,404,033 ✓). A Soul no player has reverts `SoulNotEntered(uint64)` (Soul 12345). Never `CHO.GetUserBySoul`
  for this: it rewrites CHO's Entropy (the site's contract guide), so it is no read. Then `CHO.GetUserTokenAddress(wallet)`
  at the same block gives the LAU it plays NOW (it may have switched since it spoke), its organism is the package its
  avatar wears (`PlayerSpecimen.for_wallet`), its tower is its row on this QING's board when you stand in it. Two
  Multicalls at the head for every Soul asked; cached per Soul with its block for the run. The tx sender (`RoomFeed.
  resolve_wallets`, one read per line) stays as it was.
- **Where**: the room history (Y): the history's last 40 Souls are read when it opens; click a line → its card (SPOKE ·
  WALLET (Aura ✓/✗) · LAU · ORGANISM · TOWER · READ block), click again to let go; the dock rows' age tooltip adds "Soul
  … → wallet …". Shot `--chat=history --who=0` (live reads).
- **Her contracts' own tokens** (`PlayerState.SYSTEM`): each of her CHATLOG (VOID, SIU, YI, ZHOU, YANG, ZHENG, YAU) and
  Dysnomia (MAP, HECKE, CHAN, CHOA ("Dysnomia Chao"), SEI, CHEON, META, RING, PANG, ZI, XIE, XIA, MAI, QI ("DYSNOMIA Qi"))
  contracts is an 18-decimal ERC-20 (name()/symbol() read 2026-12-09). Players hold them on their WALLET: 0x1f97…6436 had
  19 of the 21 (VOID 3,483 · CHEON 2,401 · QI 3,023 …), its LAU none. Read in PlayerState's second Multicall at the same
  block (21 more balanceOf); the pack's "FROM HER CONTRACTS" line (pairs never split), `> x chan` in the chat bar (a town
  thing of the same word wins first: "x void" in a territory looks at the monolith, whose nouns take "void"), never moved (`Pack.resolve` never
  returns them; a move says so). How they reach a wallet is not claimed: the pack only says where they are.
  Contracts.ERIS's own name() is "CHATLOG Shio" (symbol SHIO): it stays the game's Eris and is not listed twice.
- **Names you keep** (`LauAlias`): `LAU.Alias(address, string)` (0x00b660ef, owner only) keeps your name for any address;
  `LAU.Alias(address)` (0xed70e46c) reads it back for the owner alone: tx.origin, so a Multicall from the owner answers, a
  stranger gets `OwnableUnauthorizedAccount`, an address never named reverts `AliasNotFound(address)` (0x5f2c73e5).
  Simulated 2026-12-09 from 0x1f97…6436: 0, 2, 3 ("火") and 32 bytes pass, 33 revert 0xf14029c2 (text, 33, 32: the same
  error as Username's 12; its name is not in her sources, so it is not in `Contracts.ERRORS`), ≈ 232,000 gas. Per the
  site's trace it logs "Alias[<address>] set to <name>" through your SHIO (your journal shows it) and mints 1 LAU into the
  LAU while below its cap. The Swap Hall's name row: "Call it that" (this machine, `TokenAlias`) or "On my LAU…" (two
  clicks: the check + simulation, then Sign it; done only when the receipt is yours to your LAU AND the name reads back at
  its block). Labels put your LAU's name first, then this machine's, the chain's name always last (`LauAlias.label`).
  Shot `--view=swap_panel --session=0x… --lau-alias=<name>` (PREVIEW).
- `TurnStrip.VERBS` now names Phase 20's writes: OptOut (Stop … drawing from your YUE), New (Found your LAU's QING), Log
  (your journal), Alias.
- Tests: `tests/test_who_spoke.gd` (the real line, Soul → wallet + Aura, none vs unread, the card, her 21 tokens, the pack,
  the alias limits/reads/write/proof, label order).


## 122. Her instruments, voiced (2026-12-09, WP 20.3)

- **Hers** (verified in her files): her Doncamatic grid (TSVOS Vol. 4:193–204, "AuncientDoncamaticMatrix: 8 x 16 = 128"):
  tracks 0..7 are her eight Srung-ma #244..#251, in the game's `RimGuardians` order, and the 16 steps are "16 QFN Pins".
  Each row is kept as she wrote it, each with its tube: TUP/6L6GC (tracks 0–1), TUN/6550 (2–3), DUG/12AX7 (4–5),
  DUS/12AU7 (6–7). Her four voices (QFN Vol. III:51645–51715, her Organon): TUP a windchest on the 16', 5-1/3' and 8'
  foundation; TUN a siphon with a Vox Humana; DUG a germanium ring modulator (Hypobar × Epibar); DUS the Plein Jeu,
  1V/Oct → EDO-22. Her roots (Bern 1606 specimen, line 95, "Psalm CL Nodal Roots"): J0 = 0 at 2.4048, 5.5201, 8.6537;
  J1 = 0 at 3.8317, 7.0156, 10.1735.
- **Ours:**
  - A step sounds only when its pad is lit (`HerInstruments.pin_level`: the pad's level as `QfnBody` draws it). An
    unread bank, the hollow north bank (GWAT() = 0), and a sleeping or unread guardian (`RimGuardians.wake`) are all silent.
  - The tempo is 2 steps/s (one turn of the pads in 8 s).
  - Each track's pitch is a step of her 22 above the land's tonic (`PITCH`: Sa, Pa, Ga, Ni, Ma, Dha, Re, Sa').
  - The synthesis follows her words:
    - TUP: f/2, f and 3f/2 with a chiff.
    - TUN: pulse harmonics through two vowel formants, with tremolo.
    - DUG: a ring modulator whose modulator is a fixed 7/22 step up.
    - DUS: ranks 1, 2, 3, 4, 6, 8.
  - The kettle drum uses the J0 ratios and the cymbal the J1 ratios, each with its detuned twins and noise.
  - The Plein Jeu is two octaves up plus a fifth.
  - Every voice is normalised to a peak of 0.85.
  - Real package (golden case 0, QING 0xd127…e8, detent 13): guardian 7 (Dus-'khor) plays 3 of its 4 strikes, plate
    `[...x...X...X...X]`. The plate's caps mark lit pads by level.
- **In the world:**
  - `GuardianVoices` (child of the Core's guardians) gives one AudioStreamPlayer3D per awake guardian at its spot
    (Music bus, -21 dB + 3 dB a pad level, heard to 140 m). Streams render on a WorkerThreadPool task (~170 ms each);
    headless runs skip it.
  - `ScoreLife.setup(…, detent, heart)` now tunes to the land's EDO-22 detent. A confirmed Beat plays the kettle drum
    with the cymbal five octaves up (-5 dB; `kick_stream` until rendered) and her Plein Jeu from the Heart (3D, -7 dB).
  - The Srung-ma's plate adds its row: `RimGuardians.plate(k, st, package)`.
- **Listen:** `godot --headless --path . -s res://tools/her_instruments_wav.gd -- --out=<abs .wav> [--qing=0x…] [--turns=2]`
  plays the grid's turns at the game's gains (+6 dB for no distance), then the Beat and the Plein Jeu, and prints the
  plates. Nothing clips. Shot of a plate: `--view=srungma:k --qing=0x…`.
- Tests: `tests/test_her_instruments.gd` (her rows, the real package's pads, the Bessel ratios, the drum's energy at its
  second mode, every voice sounds, the step clock).
- **Her files disagree on the banks** (2026-12-09, docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md §2). Her litho composite plate proof: "Rhab1:TUP/West", "Rhab2:TUN/East", "Rhab3:DUG/South", "Rhab4:DUS/North"; her Taichi files make TUP LAU's (west) and DUS GWAT's (north). Her Doncamatic (Vol. 4:197) and her Srung-ma list (#244 Gzhi-rtsa at pins 1 & 2) put TUP on the north. The game follows the Doncamatic and the list; on a land with GWAT() 0 the silent voice is TUP (by her plate it would be DUS).

## 123. Your bear wakes (2026-12-09, WP 20.4)

- **Hers:**
  - On waking, her bear maps the room by sound, and it tilts its head eight degrees when curious (her video "The Teddy
    Bear Is Mind", RESEARCH_VIDEOS #13; at 6:07 she says "a listen envelope", most likely her YI Lissajous, the first
    stage of `LauEvolution`).
  - Her emails: "the synthesizer projects through your LAU as a lissajous", and her "Teddy Bear 303".
  - The bear acts out her lines but never speaks her poetry.
- **Ours** (`BearWake` pure, `BearFigure` plays it on a `HumanAvatar`):
  - **The figure.** The paw traces the YI figure's face once: (sin(fx θ + phase), sin(fy θ)), θ over 2π. It closes,
    because her fx and fy are whole numbers. This equals `LauEvolution.point(des, θ, 0)` / 135, as tested. The loop lasts
    3.6 s, on a small plane 0.28 m in front of the right shoulder, where the clip holds it. The paw reaches it by two-bone
    IK (`BearWake.two_bone`, `HumanAvatar._reach_paw`); her short arm is 0.25 + 0.15 m.
  - **The projection.** The same figure is drawn larger in the air before the bear, in step with the paw: a hairline in
    her colour for the LAU, which fades after the loop.
  - **The notes.** There are three, at θ = 0, 2π/3 and 4π/3. Each is a step of her 22 taken from one of the curve's
    registers: R, r, d (Foundation, Channel, Dynamo) mod 22. They sound over the land's tonic two octaves up, in a 303-like
    voice: a saw through a resonant state-variable low-pass whose cutoff falls from 2.4 kHz to 280 Hz.
  - **Unread registers** (TardigradeBook not "ok", or a plain bear) give one plain sine at the tonic × 4, with no curve.
    No LAU gives nothing.
  - **The echo.** On your own arrival (a warp, not a door; 2.4 s after the card; it waits up to 8 s for the registers),
    the town's unread things (`TownSearch`) flash nearest first. The delay is distance / 90 m/s, capped at 220 m
    (`TownSearch.echo_from`).
  - **The tilt.** Each frame your bear's head tilts 8° toward the side of the nearest thing you haven't looked at, within
    36 m (`HumanAvatar.head_tilt`, eased).
  - **Others' arrivals.** On the server's "arrive" in this QING (signed-in players only, never a re-join), that player's
    bear plays its own figure where it stands (`NetPresence.wake_tonic`, `RemotePlayer.wake`). It waits up to 20 s for
    their design, else the plain tone.
- **The pat.** The wave key (`emote_wave`), facing a player within 1.9 m and 50°, pats their head instead; `/pat` pats
  them, or your own sewn heart. Three pats of the right paw over Idle (`HumanAvatar.pat`). Others see it through two
  anim bytes appended to `NetProto.ANIMS` ("BearPat", "BearPatHeart"), so every older index keeps its meaning. No new
  key.
- **The data.** Nothing is read or written: the design is TardigradeBook's, at its block.
- **A parse chain.** `BearWake` keeps its own synthesis instead of `HerInstruments`. `HumanAvatar` uses it, and
  `HerInstruments` reaches `RimGuardians` → `QfnBody` (the `Inspector` autoload). At a `-s` tool's parse time that chain
  failed to compile `QfnBody`, and `boot_territory.gd` stopped building ("didn't finish building in 300 frames").
  After a change to a class the avatar uses, run `boot_territory.gd` and compare its errors with the last commit's.
- **The shot.** `--qing=0x… --session=0x… --bear-wake=<s> [--hide-ui]` holds the wake at s seconds, seen from in front
  of the bear (PREVIEW).
- **Tests.** `tests/test_bear_wake.gd`:
  - the plan;
  - the figure as her YI;
  - three notes once round;
  - the IK;
  - the echo and the tilt;
  - the pat and the wire;
  - the voices (pitch, no clipping);
  - the paw on its point and the tilt, on a real bear.

## 124. The descent and the machine's numbers (2026-12-09, WP 20.6)

- **Hers:**
  - The descent: VOID.Nu() → SIU, .Psi() → YANG, .Mu() → YAU, .Tau() → ZHOU, .Upsilon() → ZHENG, .Eta() → YI,
    .Psi() → YI's SHIO, .Rod() → its SHA (TSVOS Vol. 5:67–68; the site's `data/rings.js`, which also gives each
    contract's line from her ring map).
  - Her reactions library's six fixed numbers BLACK, WHITE, HYUN, SHUTTER, BRIGHTNESS, HUE. Her email of 20 Feb 2025
    calls them "data that could be displayed in relation to any LAU token". They live in ReactionsLib
    (`Contracts.REACTIONS_LIB`, VOID's "corereactions").
  - `SHA.React(Pi, Theta)`: Eta = Pi^Channel mod Theta, Kappa = Pi^Theta mod Channel (the site's core.js).
- **Ours:**
  - The shaft under the MONIAC deck: eight landings 6 m apart (`DescentShaft`), each a plaque with the contract's name,
    the address read, her line and "X.call() at block N".
  - Each hop is ONE `eth_call` (a one-call Multicall), all at the block pinned when the lift sets off. The answer is
    checked against the game's own constant where there is one (SIU … YI): "✓ the game's" or "≠ the game's". YI's
    SHIO and its Rod have no constant. A hop with no answer (a failed read, or the zero address) shows "—", and the
    lift stops there.
  - At the bottom, her six numbers hang as six swatches on a bronze bar and in the panel. The colour is ours: hue =
    n ÷ her MotzkinPrime. An unread number is grey and "—", never 0.
  - Two strings, YOUR ROD (violet) and YOUR CONE (cyan), are your LAU's pair from `QfnReader` at the same block. Strike
    one with Pi (the head block, or a typed number > 0) and Theta = her MotzkinPrime. The game reads React as a CALL
    from your wallet, checks it against her formula with the Channel read beside it ("✓ her formula"; Channel unread =
    no check claimed), and plucks both answers mod 22 as steps of her 22 on a Karplus–Strong string at the land's tonic.
  - **Never sent.** A sent React mints 1 token to the SHA, not to you, and changes nothing you hold. The panel says so.
- **An error found by keccak.** React's revert `0xb5067c27` is `ReactionZeroError(uint64,uint64)`. It comes with
  Pi 0 → (0, 0), Theta 0 → (0, 1) and Theta 1 → (0, Pi). `Descent.expect` gives {} for each, and the panel says
  "That reaction would come out 0…" (`Contracts.ERROR_HINTS`).
- **Live (block 28263762):**
  - Every hop answered: SIU 0x4313…937c, YANG 0xb702…e011, YAU 0x7e91…a225, ZHOU 0x5cc3…e261, ZHENG 0x24e6…3e15 and
    YI 0x4757…1a9e, each equal to the game's; then SHIO 0xf6c5…a4d7 and SHA 0xe933…7f23.
  - BLACK 235517540188641, WHITE 345646988975800, HYUN 95062244570773, SHUTTER 96232455666685,
    BRIGHTNESS 162908581750132, HUE 595654151261800.
  - React on that SHA (Channel 940542432552592) with Theta = MotzkinPrime: Pi 28263763 → Eta 730624283960558,
    Kappa 855835866882043; Pi 12345 → Eta 195589162922465, Kappa 577948710389305. Both are her formula's. A player's
    Rod and Cone matched it too (the shot).
- **Keys.** B (`bar_menu`) on the deck's lift ("lift_up"): "B on down: her eight landings". The panel's "Up to the deck"
  (or Esc) rides back. No new key. PlaceBase's search line waits during the ride (`_any_open`).
- **The shot.** `--scene=res://scenes/places/void_place.tscn --session=0x… --qing=0x… --descent
  [--descent-strike=rod|cone] --frames=420`: fast legs, live reads.
- **Tests.** `tests/test_descent.gd`:
  - her eight hops, with the live answers;
  - a failed hop stops the lift;
  - her six numbers;
  - striking by her formula (the live answers, the revert, the lines);
  - the shaft's spacing and its string's pitch.

## 125. The Seven Colours, v2 (2026-12-09, WP 20.5)

The site's `lib/seven-colours.js` changed first (entropy-ai-pulse, same branch name); the port follows it line for line.
- **Hers** (her Pitchfork transcript, `sources/maria/auncient/the_pitchfork_bionika_photopia_interactive_fiction.md`):
  - **Alley's two states.** "Alley shifts from `HermitActorState` into `InConversationState` (`<!stay>` tag active)".
    Alley now starts in RED and stands still where you leave it. TALK TO ALLEY or ASK ALLEY ABOUT … starts a talk, and
    Alley walks with you from room to room until BYE. Elsewhere: "Alley is not here. You left Alley in …".
  - **The Pitchfork.** Bone, seven shaft rings, nine crown rods, four collars, 63 notches. Her three prongs: < pivot
    curving to the −Y Hypobar stator (Raven), == pivot locked on the 0-Bar, > pivot to the +Y Epibar rotor (Eagle). It
    leans in the Dyad. TAKE it; SORT DECK (also "use pitchfork", "hold deck to pitchfork") holds the player's own
    `BarDeck` to it, with the 0-bar as the pivot. A card goes by which bar is larger, exactly (`BigInt.cmp` of the
    card's Hypobar and Epibar, as the game read them at `Session.bars_block`).
  - **Her duty.** Each scene's `pwm_waveform`: period 805,000 ns, duty 115,000 · 230,000 · 345,000 · 460,000 · 528,000
    (= φ(805), one waveform for V–VI) · 805,000. Not exactly "a seventh a scene": BLUE and INDIGO share φ(805). The frame
    is lit by duty ÷ period (`SevenColours.duty`; the site's `status().duty/period`).
  - **Her ending.** "RESTART, RESTORE a saved … stream, UNDO, or CONTINUE". The end line now offers RESTORE.
- **Ours:**
  - Every word Alley says. Each room has `topics`, and `TOPICS` hold what Alley knows anywhere. The windows' facts are
    quoted as the host wrote them (with their block), or "—, Nothing has been read for it." Another room's thing gets
    "You will find that in …".
  - The order inside a prong: Eagle floors − Raven floors, then the deck's order. At most 12 names a prong, then
    "and N more". Unread deck = "—"; an empty deck says one Su deals a card.
  - **SAVE/RESTORE.** SAVE hands the host a text: `THE SEVEN COLOURS save 1`, `moves N`, then one `> <words>` line a move
    (the normalised words; meta verbs are not moves), then `seal sha256 <hex>` over the lines above it. RESTORE replays
    the moves from a fresh story with today's facts. It refuses a missing or changed seal, a foreign text, and a save
    that does not replay. The seal shows a save was not changed. It is no signature: anyone can reseal an edited save,
    and the story says so.
  - The game keeps one save per wallet in `user://seven_colours.cfg` ("guest" without one). Tool runs keep it in memory
    only. The site keeps it in this browser's `localStorage`.
- **SHA-256 twice.** The site's story carries its own pure SHA-256 (ASCII, synchronous; tested against node's crypto
  around the 55/56/64-byte block edges). The port uses `HashingContext`, whose `update` refuses an empty buffer (skip it:
  the digest of nothing is the start's). The goldens hold every save text, so both seals are compared byte for byte.
- **Tools.** `node tools/golden/seven_colours.js <entropy-ai-pulse> [--port]`: the goldens (nine runs, 547 steps,
  including Alley's states, the pitchfork over a seven-card deck, long and empty decks, and saves with a broken seal);
  `--port` rewrites the port's data block from the JS. Shot `--scene=res://scenes/places/void_place.tscn --session=0x…
  --open=terminal --if-cmds="talk to alley;…;sort deck"` (it waits for the session's bars).
- **Tests.** The game's `tests/test_seven_colours.gd` (the transcripts, each save's text, her duty, the seal) and the
  site's `api/tests/seven-colours.test.js` (12 tests).

## 126. The town's post and the till (2026-12-09, WP 20.10)

- **Hers** (repro proof, Appendix A1, "HOUDINI MAIL 0x0770, 704 Boxes, 768 Reg"): Mailboxes = 704, Window Registry =
  768, Scoreboard FUs = 64, Delivered = 64, Free = 640 (11 strata), 64-byte slots. So 704 = 11 strata × 64.
- **The wall** (`PostWall`, in the post office on the front wall, either side of the door): her 704 brass box doors in
  two banks of 32 × 11. It is one MultiMesh for the doors and one for the keyholes. Strata are numbered at the banks'
  outer ends. Read from inside, slots 1–32 are on the left bank (+x) and 33–64 on the right.
  - Over the left bank: her heading and your box's lines. Over the right bank: the till.
  - Ours: your box is your wallet mod 704 (as her Aura is a wallet mod MotzkinPrime). The test wallet's box is
    № 630 (stratum 10, slot 55).
  - Your box glows gold with letters and a dim lavender when read and quiet. Every other box stays dark: other
    players' mail is theirs.
- **The letters** (`PostBoxes.open`, pure): what the game already holds for you, each with its block.
  - They come from the away card's entries (AwayDiff, from the chain) and the unread notes under the bell ("the bell").
    Nothing new is read and nothing is marked read.
  - States:
    - unread: no wallet, or no card yet. Shown "—", never "empty".
    - reading.
    - first: Alerts hides a first visit's card (`first: true`, state "hidden"), but it was read: "letters start from now".
    - quiet: "nothing new since block N".
    - letters.
  - Use at the banks (or `> open my box`, PlaceObjects `boxes`) opens `PostBoxPanel`. A letter's click is `Alerts.go`
    (the room's history at the line, the QING, where to keep a gift).
- **The till** (`Till`, pure; `TillRead`):
  - **The event.** `QING.Withdraw(address what, uint256 amount)` (0x884edad9) moves `amount` of `what` from the QING
    to the caller. It logs `Withdrawal(uint64 Soul, uint64 Aura, address Token, uint256 amount)` (topic
    `0xe92387fe…4001`, nothing indexed, `Contracts.TOPIC_QING_WITHDRAWAL`, the site's keccak in `selectors.json`). The
    Aura is the withdrawer's wallet mod MotzkinPrime, so the board names them through `SoulBook` (✓ when the Aura matches).
  - **Read live 2026-12-09.** 173 Withdrawals from 35 QINGs, most of them in the room's own token. The largest:
    51,520.7471 AFFECTION out of PP4000 QING (0xd11f…8457) at block 27,510,545. 48 of one QING's came through a
    contract (0xade3c8…, selector 0x97d29eef), not a wallet.
  - **Who may.** Simulated: its owner's Withdraw returns `0x`. Anyone else reverts
    `OwnableUnauthorizedAccount(origin, sender, QING)`, the creator too (staff, not an owner).
  - **What the read does.** `TillRead` makes:
    - one eth_getLogs on the QING's address (else 2M-block slices from 22,000,000);
    - one Multicall at the head block for each token's symbol, decimals and balanceOf(QING): the room's token, its
      asset, Fornax, AFFECTION, and any token a withdrawal named;
    - Withdraw(token, its whole balance) simulated from your wallet, one eth_call per token held (no batch, nothing sent).
    - Cached a minute per QING + wallet. `Till.verdict`: true / false (with why) / null when no answer, never "no".
- **Withdraw** (the Venue panel's "The till…", for everyone; the panel opened only for bouncers before):
  - The rows and holdings are shown to everyone. Withdraw is offered only for the tokens whose simulate passed
    (`Till.may_tokens`, `why_not`). The typed line goes through `Till.pick` ("all", "12.5", "all fornax") and
    `Till.plan` (never above the balance).
  - It is simulated again, then signed. `Till.verify` needs the QING's own Withdrawal for exactly that token and
    amount, with your Aura, and the token's Transfer from the QING to you. Then balanceOf is read back at the receipt's
    block.
  - Withdraw is not one of the moves the wallet refuses (it pays its caller, never a third party).
- **A bug found on the way (fixed).** `Chain.rpc` returns a revert as `{kind: "revert", revert: {…}}`, with the raw
  data in `error.data`. But the Venue's Fuel, Gift and Venue writes and the wagon shop decoded `sim.data`, so a
  refused move always said "reverted without a reason". `Abi.revert_of(r)` reads either shape (a Multicall result
  keeps `data`).
- **Tools.** `tools/live_till.gd [-- --qing=0x… --wallet=0x…]` (read-only: the board, each holding's verdict, the box).
  Shots: `--scene=res://scenes/places/ledger_place.tscn --qing=0x… --session=0x… [--away-since=<block>]
  --view=boxes|till|post_box|mybox [--post-box]`.
- **Tests.** `tests/test_till.gd`, on `tests/golden/till.json` (PP4000's six withdrawals, its newest receipt, and the
  two simulates as the node answered them, through `Rpc.classify`).

## 127. Seek and the word book (2026-12-09, WP 20.7)

- **Hers** (her root prompt, `organon_kai_oneiros_yperichitikis_chelonis_gyps_root_prompt.md` §4.3, "the three
  underground gates of the dream"; the first page of Kircher #1837443). Every pulse is 107 ns:
  - α′ Πρᾶξις, Operation, 37 ns: the Strahlgyps stretches its first ray to catch a new word.
  - β′ Ποίησις, Authoring, 29 ns: the Gypsrosen opens its 64 petals, travels the archives, finds the dream and writes
    a new rule (■ BlackAct, ◆ RedDeuteronomy).
  - γ′ Ὁδοιπορικόν, Itinerary, 41 ns: back from the world's 40 underground stations (8 Taxons × 5 Classes) to the
    leaf of the book, the dream carried alive in their skin.
- **Ours: the verb.** `> seek <word>` or `/seek <word>` in the chat bar (`ChatFeed.run_verb`; never posted). A word or
  a short phrase, 2–32 characters, case folded (`Seek.word_of`). It searches the room you are in (`ChatFeed.current`):
  - a QING's room: from the territory's block;
  - the Void: from `VOID_CHAT_FROM_BLOCK`.
- **Praxis is the read** (`SeekRead`). The room's LogEvent lines, one `ChatLog.WINDOW` at a time, newest first, through
  `Chain.logs.scan` (no batches; publicnode's 50,000-block cap is halved round), parsed by `ChatLog.parse_logs`. Only a
  line's text is searched, not its speaker's name (names repeat).
- **Poiesis is the rose.** Each line that says the word opens the next of her 64 petals, newest first (speaker, block,
  tx). Past 64 lines the rest are counted, not shown ("the first 64 on her petals").
- **What was not read is said** (`Seek.result_line`):
  - "no line says 'X' in blocks A–B" only when every window was read;
  - "searched blocks A–B: …; the rest —" when one failed (the search stops there);
  - "'X': — (nothing could be read)" when none read.
- **Odoiporikon is the climb.** Pick a line and "Carry it up": it climbs her 40 landings in `Seek.CARRY_S` (2.4 s; hers
  is 41 ns), each landing a Taxon · Class pair (`Seek.carry_at`). The gates' lit order follows her 37 : 29 : 41
  (`Seek.gate_at`). At the top:
  - **Quote it.** The quote is "“…” — speaker, block N" (≤ 140 characters, `Seek.quote_of`). It goes into the chat bar,
    and only you post it, by the full write path (simulate, sign, receipt, re-read).
  - **Keep it.** The line goes in your pack, "this computer" (`WordBook.keep`; ≤ 40, one a landing; `Pack.local`'s
    "Kept lines").
- **The word book** (`WordBook`, `user://word_book.cfg`, one book per wallet, "guest" without one; tool runs keep it
  in memory only):
  - a word is CAUGHT when a seek finds it in a real room line (that line's QING, block, tx);
  - WRITTEN when a line of yours that says it is read back after its receipt (`ChatFeed.posted`; once a tx);
  - CARRIED when it is written in another QING than the one it was caught in.
  - The pack shows "Word book · N words". Nothing in it is on chain or shared.
- **Ours, said so:** the drawing (the shaft, the rose, the climb), the 2.4 s, the 140-character quote, the 40 kept lines.
  Her rule's ■ BlackAct / ◆ RedDeuteronomy are not drawn: a found line writes no rule.
- **Tools.** Shot: `--seek=<word> [--seek-pick=N --seek-carry]` with a territory or the Void (the real read).
- **Tests.** `tests/test_seek.gd`, on `tests/golden/seek_room.json` (seven real room lines of QING 0x0a2f…2634; three
  left out: links, a claim about a person).

## 128. Life by your contracts (2026-12-09, WP 20.8)

- **Hers:**
  - **The instar ladder** (TSVOS Vol. 3 §12, "Post-Embryonic Metamorphosis (6 Instars 0x3F…)"). L1–L4 accrete her four
    stellar holdings (Eris, Fomalhaute, Fornax, Tethys). L5 is the chrysalis, on `RING.Eta()`. L6 is the imago's eclosion,
    on `META.Beat()` → `GWAT.Gwat()`.
  - **The moult** (Vol. 13 §102.1, the Brooks-Dyar rule): each ecdysis grows the body 1.260×, and 1.26³ ≈ 2.
  - **The brood** (Vol. 14, Chapter 115): eight specimens #28–#35, each with its contract, through her six stages
    E0 180‰, E1 380‰, E2 620‰, E3 820‰, E4 950‰, E5 1000‰:

    | # | Taxon | Contract |
    |---|---|---|
    | 28 | Atropa-Belladonna (shoots) | LAU |
    | 29 | Mandragora-Vitis (shoots) | YUE |
    | 30 | Bombyx silkworm | QING |
    | 31 | Odonata nymph | GWAT |
    | 32 | Myrmeleon antlion | LAU |
    | 33 | Aurelia ephyra (`Larva`, §46) | YUE |
    | 34 | Trochophore agent | QING |
    | 35 | the crown of the 36th guardian | — |

  - **The mineral cabinet** (Vol. 9, Leonhard 1826 *Oryktognosie*): Level 1 LAU Gypsspath/Selenit #19238969; Level 2 YUE
    Zink-Vitriol #19238970; Level 3 QING Kupfer-Vitriol #19238971; Level 4 骨GWAT Eisen-Vitriol #19238972.
- **`RING.Eta()`, measured 2026-12-09** (an eth_call, from = the wallet; nothing sent):
  - It answers four uint256 (Phoebe, Iota, Chao, Charge): the test wallet's Chao is 18,916,093,888,260,111,307 (past
    2⁶³), PP4000's owner's Iota is 8,635,206,191,383,425 with Chao 1 and Charge 1.
  - A wallet with no LAU reverts `NotStarted(address)`.
- **Ours: the insect** (`Instars`, `InstarRead`, drawn under the wagon in `WagonView`):
  - Each sound wheel is a moult, and the stage counts them. The game's fourth wheel is qZů where she names Eris (the card
    says so).
  - A cracked wheel is a split shell, an off wheel a shell not grown, an unread wheel an outline (and the stage is then
    "at least").
  - The chrysalis needs all four wheels sound and `RING.Eta()` answering with Iota and Chao both non-zero. It is read only
    then, at the wagon's block, and cached per wallet + block (a failed read is "unread", never "reverts").
  - The imago needs the chrysalis and a Beat proven by its receipt (`MoveLog.beat`). `GWAT.Gwat()` is not deployed: said,
    never drawn as done.
  - The whole body grows ×1.26 a moult.
- **Ours: the brood** (`Brood`, `BroodTile` on the identity card). Each member grows from one read, with its source and
  block; unread = "—", never E0; a stopped scan is a floor:
  - #28 the LAU's firsts (MoveLog: a room line, a Fuel, a fair round, Basilica, DO), one shoot each.
  - #29 the DysnomiaTime days with a reaction of your YUE, on her ×4 steps (0, 1, 4, 16, 64, 256).
  - #30 the QINGs your bars stand in, on doubling steps (0, 1, 2, 4, 8, 16).
  - #31 is dark: GWAT is not deployed.
  - #32 her 21 contracts' own tokens in your wallet (`PlayerState.SYSTEM`), on doubling steps.
  - #33 your YUE's mints, the larva's own ladder (its stage equals `Larva.stage_for`).
  - #34 your best run of days in a row, on doubling steps.
  - #35, the crown, lights only when the six living members are read and all at E5 (a floor is not E5).
- **Ours: the cabinet** (`MineralCabinet`, the tile's bottom row). The first three drawers light from your LAU, your YUE
  and your first bar. The fourth says "GWAT not deployed". Unread = "—".
- **Shots.** The insect: `--view=hud --open=beat --session=0x…`. The brood and cabinet: `--open=identity --session=0x…
  --scroll=N`.
- **Tests.** `tests/test_brood.gd`, on `tests/golden/instars.json` (three wallets' `RING.Eta()` answers as the node gave
  them).

## 129. The ATLAS's own suits (2026-12-09, WP 20.9)

- **Hers** (The QFNs Book, Vol. I, "Canonical ATLAS Identifier Grammar":
  `ATLAS_P{00..11}_{L0..L9}_{YI00..63}_{D1..D7}_{DomainStem}_{LispOp}_S{0001..5790}`). It is printed on every card, e.g.
  `ATLAS_P00_L0_YI08_D2_Gurney_Vol1_CONS_S0001`. `tools/fet_atlas.py` now reads five more fields from the book (all 5,790
  cards have all five; an identifier whose S number is not the card's own is not taken):
  - `duality` D1–D7 and its `stem`, one stem per duality (826–828 cards each): D1 Perkins, D2 Gurney, D3 Armstrong,
    D4 Wheatstone, D5 Saxton, D6 Ruthven, D7 Jannah. These are her seven engines (`EngineSim.ENGINES`, matched by name
    or formula: `FetAtlas.engine_of`).
  - `verb`, her LISP op: CAR 917, CDR 518, CONS 528, EVAL 940, APPLY 512, QUOTE 902, LAMBDA 530, DEFUN 943.
  - `half`, from the 3AC wiring: WMQ(30 'a') Zorse or WMQ(32 'd') Turtle, 2,895 each.
  - `guardian`, the guardian line's Japanese name. There are four, and they go with the four tubes (水位律動器 with TUP
    6L6GC, 磁心再生機 with DUG 12AX7, 蒸気調圧弁 with TUN 6550, 憲法反射鏡 with DUS 12AU7). The 11 "FET GALVAN" tubes
    are spread over all four.
- **Ours: the ATLAS Duel's rules on them** (`atlas_duel.gd`):
  - **Suits.** A card's duality is its engine. In a territory, the land's engine (`EngineSim.engine_for` its hexagram;
    `FetAtlas.home_suit`) is the HOME suit: equal figures go to the home-suit card before the dice. Unread = no home suit.
  - **Verbs.** Your card's verb acts when you play it:
    - CAR reads her Rec by its first figure only (the stator), CDR by its last two (the rotor), on both cards (the wound
      gap scales: 2 and 20);
    - CONS pairs (a win takes two more cards and scores the round again);
    - QUOTE freezes a lost round (no wound);
    - EVAL, APPLY, LAMBDA and DEFUN are shown and do nothing here.
  - **Halves.** You play her Zorse half (or your land's hexagram, as before); the ATLAS plays her Turtle half. Her Ssang
    for two (Zorse 30 'a' vs Turtle 32 'd', Vol. I:319–335) stays in the backlog.
  - A card's foot shows "D2 Gurney · CONS", with "HOME" on the land's suit.
- **Tests.** `tests/test_fet_atlas.gd`: FET-0001 and FET-0002 as printed, the counts, the halves, the engines one to one,
  and each verb's action on real cards.
- **Shot.** `--scene=res://scenes/places/arcade_place.tscn --dive=atlas_duel --dive-phase=inside [--qing=0x…]`.

## 130. Three of you, one errand (2026-12-09, WP 20.11)

- **Hers.** Her "3-Kid Coop" (docs/DESIGN_SPINE_2026-12-07.md §3.2: three players, one shared task) and her rule "undo
  isolated" (repro proof :1101, :1124: each user's undo touches only their own steps). From her email of 11 Nov 2026:
  "pick stuff up in one room and put it down in another".
- **Ours: the errand** (`Errand`, pure, `scripts/world/rooms/errand.gd`). A party of exactly three in a town (NetParty)
  shares one errand. Every member works it out from what the server told them: SHA-256 of
  "dysnomia-errand|<qing>|<party id>|<sorted wallets>" deals the three roles round the sorted members and picks:
  - **the key**: cel k of this town (k = 1…8, a cel behind a plain verb, `TownFinds`). The step is the verb on the object
    that hides it (`TownSearch._errand_key`), found now or before;
  - **the lock**: a thing indoors that acts, in a place of the party's own QING that every town has: the Room's door or
    cipher computer, the post office's boxes, the arcade's card table (`Errand.LOCKS`). Never the Void: its server room is
    VOID's, so walking in ends the party. For the lock's holder the thing stays shut until the key is in; then her verb
    there opens it and does what it always does (`PlaceSearch._errand_lock`);
  - **the route**: four of the town's single objects in order (`ROUTE_POOL`), each within 6 m (the Heart ×2.4), the last
    within 240 s of the first (this computer's clock; out of time, the walker's own steps go back and it starts again:
    `TownSearch._errand_route`).
- **Over the server** (SERVER.md §8f, feature "errand"): `C_PARTY_ERRAND` (82) `{op}` / `{undo: true}`, op names only.
  The server keeps a step only if it is the sender's role's and in order (`Errand.may`). An undo takes back the sender's
  own last step (`Errand.undo`): a lock opened stays open if the key is taken back, and the errand waits for the key
  again. A change of members drops the steps. A step is a member's word, never proven, never a chain fact or a score.
- **Seen.** The HUD tracker's gold line "◇ ERRAND · key ✓ · lock · · route 2/4 · you: the route · 3:12 left"
  (`Errand.status_line`); `/errand` (every role in plain words, who holds it, what's done) and `/errand undo`; the bear
  says each step ("The key is in: cel 4. The lock's holder can open her 704 boxes in the post office now."). At the end:
  a party note under the bell (`Errand.done_note`, `Invites.add_note` kind "errand", no button) and the errand kept on
  this computer (`user://errands.cfg`) for the Specimen Book's new page "◇ Errands" (where, your role, with whom, when).
- **Her cels, put down** (`CelDrop`, pure; `CelMarks`): `> put cel 3 here` leaves a cel you hold where you stand, in the
  town (from the Core) or in a place (its frame); `> take cel 3` (or `> take cel`, the nearest) picks it up within 3 m.
  This computer only (`user://cel_drops.cfg`). A cel put down is out of your hands: a small gold card turns where it lies,
  the pack says where ("cel 3 · Chironex (put down in the arcade of …)"), and "use cel 3 on …" waits until you take it.
  "Cel 3" means this town's first, else the first held. In a territory the chat bar then opens in SAY with the free line
  "📦 left cel 3 · Chironex here"; you send it or not (it never posts on chain by itself).
- **Tests.** `tests/test_errand.gd`: the roles (each once, the same in any order, none for two or four), plans that stand
  on what every town has (24 seeds), who may take which step, the server's book (role, order, undo isolated, a leave
  starts over), a whole errand over the wire (garbage ops dropped), the kept record once per party, and the cel's words,
  pick, put, reach and record.
- **Shots.** `--qing=0x… --session=0x… --errand=key,r1,r2 [--cel-drop]` (a PREVIEW party of three: members nobody owns;
  nothing sent or stored); `--book=errands`.

## 131. Her acronym game (2026-12-09, WP 20.16)

- **Hers.** Her libStrings (`Contracts.STRINGS` 0x4ab8…1068 = `VOID.GetLibraryAddress("strings")`, read 2026-12-09) has
  `RandomAcronym(uint8 MaxLength)` (0x7dbbd60f: capital letters drawn from MATH's random sequence) and
  `CheckAcronym(string acronym, string phrase)` (0x01158b0c, view: do the phrase's words spell it). Her Nym (SOUL-ATROPA.md
  §VI, "domain/old"): "A 2-6 Letter Acronym … Each Round Will Last For 10 Minutes", with NYM payouts and votes.
- **What the node says.** RandomAcronym is not a view: sent, it would move the shared random sequence and mint MATH. As an
  `eth_call` at a block it answers the same letters for every caller (three wallets at three blocks). It deals **2 to
  MaxLength − 1** letters, never MaxLength: sampled at 24 round blocks, MaxLength 3 gave only 2, 4 gave 2–3, 6 gave 2–5 and 7
  gave 2–6. So the game asks for **7** (`Nym.MAX_LENGTH`) to deal her Nym's 2–6. MaxLength < 3 reverts `MinimumLength3()`
  (0x9564899b). CheckAcronym splits on single spaces (a double, leading or trailing space is an empty word: false), wants one
  word per letter, and compares first BYTES without ASCII case: "We Often Use Very Good" spells WOUVG, punctuation after a
  word's first letter is fine ("apples!"), a tab is not a space, and "É" is two bytes (21 cases in `tests/golden/nym.json`).
- **Ours** (`Nym`, pure; `NymRead`; `NymPanel`):
  - A round is 60 blocks (≈ her 10 minutes) from a multiple of 60. Its letters are `RandomAcronym(7)` read as a call AT the
    round's block, so everyone has the same letters and nothing is sent; cached per round (a block's answer never changes).
  - An answer is the room line `🔤 nym <round block> <phrase>`, posted through the chat bar's own write path (simulate →
    sign → receipt). It counts for the round when it was written in blocks round + 1 … round + 60. The first per speaker and
    phrase is kept.
  - Every client referees every answer with her `CheckAcronym(letters, phrase)` (one Multicall3 call at the head): ✓ her
    contract said true, ✗ false, "—" unread (never ✗). The first ✓ of a round is marked ★ first (ours). Until the room's
    lines are read back to the round's first block (`Nym.covered`: the feed's scan start, or a capped history whose oldest
    line is older), the board says "—", never "none yet".
  - `Nym.fits` mirrors her rule (it agrees with her on all 21 recorded cases) only for the panel's hint and the chat verb's
    refusal of a draft that can't fit; it never judges a posted line.
  - Nothing is paid or minted: her NYM payouts and votes are not here.
- **Where.** `/nym` in the chat bar opens the round over the room you are in (anywhere with a room: a territory, the Void,
  the places); `/nym Big Old Wolf` posts an answer for this round once its letters are read (unread letters open the panel
  with your phrase waiting; a phrase that can't fit is refused with the mirror's reason; a round that is over is refused).
  The console's row "Nym, her acronym game" walks you to the Room's door at the Core and opens it.
- **Tests.** `tests/test_nym.gd` on `tests/golden/nym.json`: the letters at three round blocks (MaxLength 7, three callers),
  the length sample, `MinimumLength3`, her referee's 21 answers with the mirror agreeing on each, rounds, the line and its
  parse, the board, and the board waiting for the room's lines.
- **Shot.** `--scene=res://scenes/territory/territory_v2.tscn --qing=0x… --session=0x… --nym[=<draft>]` (real reads: the round's
  letters and the room's answers; the draft is typed, never posted).

## 132. Small truths (2026-12-09, WP 20.12)

- **Her red foils, home bank** (`QfnAnatomy.FOILS`). Her Basel atlas (folios 5–6) has no bank-by-bank table for her four
  red foils, but gives each a morphology line of four like parts and a home bank: Myxobolus "4 polar capsules, West
  CELERITAS", Syringammina "4 stercome conduits, East SPATIUM", Nanomia "4 radial canals, South PONDUS", Mnemiopsis
  "4 ciliated balancers, North ACTIO". Each home bank is the side `QfnPackage.PACKAGES` already gave the foil, and her
  Latin word is that bank's own (`BANKS.props`). `QfnAnatomy.at` gives the parts on the home side only; the gate there
  reads "her Myxobolus: 4 polar capsules (her home bank, CELERITAS)"; the Inspector cites the atlas. The site's
  `lib/qfn-anatomy.js` holds the same (`foil`, `at`), and /identity and /package say it.
- **Her Velella's pads** (`QfnAnatomy.PADS`, `pad`). Her Akiko/4 table names her Velella's four nacre contact pads by
  layer: Space 1 LAU "Umbo Hinge", 2 QING "Pallial Meniscus", 3 YUE "Adductor Myostracum", 4 GWAT "Ventral Commissure".
  The same table gives QING the slope 22,528 and YUE 42,768, the reverse of her QFN.md, which the gates follow (§38,
  DESIGN_GAPS §6), so each pad goes with its LAYER: west (LAU), south (QING), east (YUE), north (GWAT). The pairing by
  layer is our reading, said so on the Inspector and the site's /package. Only a Velella's gates show them.
- **Her count on the chip creatures** (`OrganismSignature`). Her atlas, her plates and the land draw Myxobolus with four
  polar capsules; the chip creature had the living spore's two. It now carries her four (the TRAIT line says "four", the
  header says the living spore has two). Her Mnemiopsis has four ciliated balancers round the statolith (living comb
  jellies have four too): drawn on top; its eight comb rows are the living animal's and stay.
- **Her 64** (`HexagramInlay`, under the Heart on the Room's floor). Her Vol. I: "each of the 64 micro-balls maps 1-to-1
  to a canonical YI Hexagram". An 8 × 8 inlay of micro-balls in the territory's laminate; this land's hexagram
  (Entropy mod 64) the one lit. Ours: the layout (a row per upper trigram north to south, a column per lower trigram
  west to east, her Fu Xi order: #0 Qian over Qian north-west, #63 Kun over Kun south-east), the place, the look.
  Unread: none lit, "HER 64 · —". The plaza's ontogeny grid is not used: at most tiers it isn't 8 × 8, and a quarter of
  its 64 places stand under the room, the wells and the pads.
- **A Capital's planetary ring** (`HeartOrrery.PLANET_R`, `_build_planet`). Her Stage VI is the "Planetary Atoll"
  (`HexagramLines.STAGES[5]`). At Capital, five faint hairline ringlets (6.0–7.2 m, out past the sixth ring) lie round
  the orrery, tilted, turning slowly. Hairlines, never a flat sheet (§59).
- **Her 22 shrutis** (`Edo22.SHRUTI`, `NOTCH`, `shruti`). Her Vol. 6 §39.1 names the 22 EDO-22 detents, s = 0 "Tivra" …
  s = 21 "Kshobhini", each with an Ogham notch (20 Feda + 2 Forfeda, by NAME: Beith … Ór; her table spells Duir and Ur
  where `Qingdom.OGHAM` has Dair and Úr). The territory card's EDO strip writes this land's under its framed cell: "EDO-22
  · 2 · her shruti Manda · Ogham Fearn" (the longest wording that fits the card); the tooltip says where it comes from.
- **Tests.** `tests/test_small_truths.gd` (the foils against the package table and the banks, her pads by layer, her
  counts, the 64 one-to-one with her trigrams, the planetary ring's place, the 22 names); `tests/test_qfn_anatomy.gd`
  now expects the foils' home banks.
- **Shots.** `--view=package --qing=<a Velella>` (the gates' pads), `--view=heart` (her 64 under the Heart; at a Capital
  the planetary ring), `--view=hud` (the card's shruti line).

## 133. The next rising (2026-12-09, WP 21.1)

The game's motive (docs/DESIGN_SEASONS_2026-12-09.md): raise your town. Before this, the maths existed
(`PlayLoop.tier_goal`, `Opportunities`) but showed only as the tracker's third goal line. Today HoneyPot is 9 Su from a
Town, and nothing said so where a player looks.

- **`TownRise`** (`scripts/state/town_rise.gd`, pure, BigInt). `of(total, omega)` gives `{state, tier, next, threshold,
  gap, omega, su, total}`:
  - `state`: "unread" (total or Ω not read; a known gap with Ω unread is still unread), "top" (a Capital), "no_fuel"
    (Ω = 0) or "ok".
  - `su` = ⌈gap ÷ Ω⌉.
  - Other functions:
    - `su_with(r, extra)` and `fuel_for(r, su)`: the Ω that brings the rising within N Su (+k Ω costs k × Entropy wei of
      Fornax; for WP 21.5).
    - `crossed(before, after)`: the tier risen to, or -1 (for WP 21.3).
    - `line` / `detail` / `sign_line` / `gives` / `compass_mark`.
  - The chain facts behind it: a Su adds Ω = ⌊Fornax(QING) ÷ Entropy⌋ to the town's Hypobar, the same for everyone
    (§4). Bars only grow. The total is Σ YUE.Bar(QING).Hypobar over known players, a floor. Tiers: Outpost 1,
    Settlement 10⁴, Town 10⁶, City 10⁸, Capital 10⁹ (`Development.TIERS`).
- **Where it shows.** Four places, all territory state, the same for every viewer:
  - **Top of the tracker.** "▲ HoneyPot rises to a Town in 9 Su", warm gold. Pale orange when it needs fuel: "Qingston
    needs fuel to rise to a City". Muted when unread: "…: next rising —".
    - It is PlayLoop's "tier" goal, which `ActTracker._show_rise` lifts out of the goal list.
    - It is never trimmed. It stays when the tracker is folded or the HUD is compact.
    - The tooltip gives the numbers, their source, what the next tier builds (`gives`) and the tier table.
  - **Under the Heart.** `TerritoryCore.set_rising`, two Label3D at `RISE_Y` 8.4 m. The title is `sign_title`
    ("▲ RISES TO A TOWN IN 9 SU", 80 px): short enough to fit over the Room, and big enough that `LegibleLabels` keeps it
    to ≈ 53 m (at 40 px it ended at 30 m). Under it, `sign_line` with its block ("555,211 Hypobar to go · Ω 63,372 a Su ·
    block …", 26 px, read up close). The town's name is on the Room's own sign below.
  - **On the compass.** "CORE ▲9" (`compass_mark`; "▲" alone past 999 Su, nothing at no fuel or the top). `/go core`
    matches the place name's first word.
  - **On the HUD card.** The TIER row uses the same maths.
- **No second reader.** `TerritoryState` already reads Ω and the board in one Multicall at one block every ~10 s, and
  `territory_v2._show_rising` runs on its `changed`. Other towns' risings (the season, fuel, the stuck list) come from
  `Opportunities` in 21.4–21.5.
- **Tests.** `tests/test_town_rise.gd`: HoneyPot 9 Su; Qingston no fuel; a Capital; Illinois Coin's fuel; Wild → an
  Outpost; crossed; the sign and the compass. `tests/test_play_loop.gd`: the goal's line, detail, state and name.
- **Shot.** `--qing=0x400b55bd0859954d673aba0f5e350d78d8a885ac` (HoneyPot, the player's view) and `--view=core`.

## 134. Stoke (2026-12-09, WP 21.2)

N Su at one QING in one signature, so a town's rising is reachable in one move: HoneyPot's 9 Su to a Town is one
"Sign 9 Su".

- **Checked on chain (2026-12-09, HoneyPot, the test wallet, eth_call/eth_estimateGas only):**
  - A Su through Multicall3 credits tx.origin. The signer's bars grow and each Su's YUE reaction goes YUE → their wallet.
  - In one batch each Su adds exactly Ω to Hypobar (9 in a row: 63,372 each). Epibar differs from one Su to the next.
  - Gas: one Su sent alone ≈ 823k. Through Multicall3 ≈ 841k for the first and ≈ 457k for each one after (warm
    storage): 5 ≈ 2.67M, 9 ≈ 4.49M, 25 ≈ 11.8M, under the block's 45M.
- **`Stoke`** (`scripts/state/stoke.gd`, pure; `MAX` 25):
  - `tx(qing, n)`: Multicall3 `aggregate3` of `CHEON.Su(qing)` n times, allowFailure false.
  - `verify(to, data, qing, n)`: to Multicall3; one canonical batch; ≤ MAX calls; each one CHEON, exactly
    `Su(qing)`, allowFailure false; the count asked for.
  - `su_of(to, input)`: {qing, n} from a plain Su or a stoke. `TowerEtch.su_qing` uses it, so a stoke counts as a Su
    here.
  - `choices(rise, town, me)`: which N to offer.
    - The rising, when it is 2…25 Su.
    - Passing the player above you, when that is 2…25 Su.
    - Equal N's merge ("… rises to a Town · you pass #1 here").
    - Otherwise 5 Su, when the town is read and a Su adds something. No fuel or unread: nothing.
  - `reactions(receipt, yue, wallet)`: the receipt's Transfer YUE → wallet emitted by your YUE, one a Su (§87).
  - `outcome(return_data, …)`: the simulation's last Su return; one failed call means no outcome.
- **`Multicall.decode_calls(data)`**: an aggregate3's calls, or [] unless the data is their one canonical encoding
  (decoded, re-encoded, compared).
- **`Wallet.call_refusal`** now checks every call inside an aggregate3 (SECURITY_AUDIT.md "Batches and the stoke"). A
  batch that is not canonical is refused, and so is a batch inside a batch.
- **`Moves.stoke_preview(wallet, yue, qing, n, rise)`**: Bar(qing) and the batch in one Multicall from the wallet at one
  block. Multicall3 calls itself, and CHEON still sees tx.origin = the wallet.
  - Lines: +Hypobar (N × Ω), +Epibar (from the simulation), +N YUE, your bars after, the town's total before → after
    (and "rises to a Town" when `TownRise.crossed` says so), gas.
  - Multicall3 hides the inner revert ("call failed"), so a failed stoke runs one Su's simulation to name the reason.
- **`CoreActions.open_stoke(n)` / `_do_stoke`**:
  - The Su panel's second button, "Stoke ×9: HoneyPot QING rises to a Town", opens it. So do `/su 9` and `/stoke 9`
    (an alias of su; RoomVerbs keeps six verbs a place). The stoke panel's second button offers the other choice.
  - `Stoke.verify` runs again just before `Wallet.send`. Then `tx_mismatch` on the mined transaction, the receipt's
    YUE reactions counted against N (a different count turns the status gold, never hidden), and the bars re-read at
    the receipt's block.
  - It emits `su_measured` like a Su, so the celebrations, the activity feed and the journey's stamp are the same.
- **Tests.** `tests/test_stoke.gd`: the batch, every refusal, `su_of` and the tower etching, the choices, the reactions,
  the outcome, and the wallet's batch check.
- **Shots.** `--view=hud --open=su|stoke --session=0x… --qing=0x…` (a preview: simulated, nothing signed).


## 135. The rising (2026-12-09, WP 21.3)

A town's history is in the chain, not only in what this computer happened to see.

- **Bars only grow, so a town's total over a fixed set of players never falls.** The first block where it reached a
  tier's line is found exactly by halving a block range: about 25 reads at past blocks from `Risings.LOW_BLOCK`
  (17,000,000, before PulseChain's fork), fewer from the tier below's block. The block's own transactions then name
  the Su that did it: a plain `CHEON.Su(q)` or a stoke (`Stoke.su_of`), from a known player.
  - Checked 2026-12-09 twice, by a Python bisect and by `tools/live_risings.gd`. HoneyPot reached Outpost at block
    26,906,059 and Settlement at block 26,913,426 (1,185 → 64,557: one Su of Ω 63,372), both by 0xb15c…9cd99 (tx
    0xe6b0…6b76 for Settlement). 28 s for both.
- **`Risings`** (`scripts/state/risings.gd`, pure):
  - `mid`, `missing`, `threshold`.
  - `su_in(txs, qing, known)`: the block's Su at this QING from known players.
  - `record`: the first one named, others counted ("+1 in the same block"). No known player's Su gives "raiser —".
  - `line` (the plaque) and `moment` (the banner: "HONEYPOT QING ROSE TO A TOWN" / "block … · by you").
  - The book: `user://risings.cfg`, a section per QING. Mined history never changes, so a found rising is kept for good.
- **`RisingRead`** (`scripts/state/rising_read.gd`):
  - `total_at(calls, block)`: one Multicall of every known player's `YUE.Bar(q)` at that block. A YUE with no code yet
    answers empty, which is 0: it had no bar then. A revert or a failed chunk is null, never 0.
  - `fill(qing, total_now, head, players, book, floor_block, book_path)`: halves for each missing tier, reads
    `eth_getBlockByNumber(full)`, keeps each rising.
  - It stops at the first failed read and keeps nothing half-found. If the floor block was already past the line, it
    starts again from `LOW_BLOCK`.
- **In the town** (`territory_v2._show_rising` → `_find_risings`):
  - The first live read of a visit fills the book in the background and draws the plaque (`TerritoryCore.set_plaque`:
    "RISINGS" and one `Risings.line` a tier). It is a fixed sign on the wall panel right of the Room's door
    (`PLAQUE_DEG` 54°). Raisers' chain names come from `Net.names`, and the plaque is redrawn when one resolves.
  - A tier crossed between two live reads (`TownRise.crossed`) is the moment. The fill from the earlier read's block
    finds its block and raiser. Then `hud.celebrate("… ROSE TO A TOWN", "block … · by you|<name>")`, the Heart's pulse
    and cascade, and the cue "rising".
  - If the reads fail, the banner says "between blocks A and B · raiser —": a crossing seen between two live reads is
    itself a fact.
  - A crossing seen while the book is still filling waits its turn (`_risings_pending`).
  - The rebuild at the new tier was already there (`_set_development` on the live total).
- **The shipped risings** (added 2026-12-09): `tools/update_risings.gd` writes `assets/data/risings.json`, every measured
  town's risings (DevelopmentSnapshot's towns) found the same way, with the block and the known players it was read over.
  - `Risings.load_book(q)` starts from it (`Risings.shipped`, checked record by record by `parse_shipped`/`valid`), so the
    plaque shows a town's history on arrival; the town's own read still fills a tier crossed since. A tool's
    throwaway book (any other path) never starts from it.
  - Reads at past blocks need an archive node. `rpc.pulsechain.com` keeps old state; when it answers 503 the client fails
    over to publicnode, which refused the reads at block 17,000,000 (2026-12-09). The tool puts the endpoint back before
    each try, tries a town 3 times 20 s apart, and keeps the rows the file already had for a town that fails.
  - The game had the same trap: after a failover `Rpc` stayed on the fallback for the session, so the season's and the
    risings' past-block reads were "—" until a restart. It now tries its home node again `HOME_RETRY_MS` (60 s) after a
    failover (the home = the node in use before it; `reset_home()` on Settings → Apply).
  - Found by that run: a block with a contract creation (its `to` is null) broke `Risings.su_in` (`String(null)`); it is
    read with `str` now, in the game too.
- **Su through a contract** (2026-12-09): 33 of the first 56 risings found had no raiser, because the Su was made through
  a contract of the player's own: about ten batchers (e.g. RatKing's City, Capital and Town: `0x93c5dc5a(qing, 20)` from
  0x530c…f95f, 20 Su and 180 logs a call), a Multicall3 larger than our stoke, and one constructor. Su reads tx.origin,
  so the bars are the sender's. A Su's receipt never names its QING (none of its 180 logs does).
  - `Risings.relayed_candidates` (a known player's transaction naming the QING in its calldata, when the block has no
    direct Su) + `Risings.relayed` (its receipt holds the sender's YUE reactions, `Stoke.reactions`, one a Su; a failed
    transaction none) → `RisingRead._relayed`. RatKing's five risings now all name 0x530c…f95f (live check 2026-12-09).
  - The shipped file (block 28,266,148, 57 known players): 28 towns, 56 risings, 8 still "raiser —"; Qingston and
    0xb0ba…53c6e1 failed on the node twice and are not in it (their towns read their own).
  - The tower etch (§87) uses the same evidence: a reaction through a contract whose calldata names exactly ONE registered
    QING (`TowerEtch.named_qing`) is a Su there; none or several stay unknown. CHOA.Play takes a LAU, never a QING.
- **Wall signs fit their lines** (`TerritoryCore.sign_height`): the plaque's slab is as tall as its lines; the season's
  board stops at `SIGN_SIZE`.
- **Tests.** `tests/test_risings.gd`: the halving (HoneyPot's block in ≤ 25 reads), missing tiers and lines, the
  block's Su (a stoke counts, an unknown player's doesn't), the plaque line, the moment's words, the book.
- **Check.** `tools/live_risings.gd [-- --qing=0x…]` (read-only, a throwaway book). **Shots:** `--view=plaque`,
  `--view=rising` (the plaza facing the door), `--rising-replay` (the latest real rising's moment again, marked
  "replay").

## 136. The season (2026-12-09, WP 21.4)

A town has other towns to beat, over days: the season's race, read from the chain, the same for everyone.

- **A town's Motivation this season** is the Hypobar its known players gained since the season's first block (her word
  for Hypobar, TSVOS Vol. 5 Plate VI; `Season`: 100,000 blocks). Both ends are read at their blocks over the SAME
  players, so the gain is never a new player's whole bar. Bars only grow, so it is never negative. Nothing is awarded on
  chain and nothing resets: the standings are read, and the words "won" and "pennant" are ours.
  - Measured 2026-12-09 (season 282 from block 28,200,000, read at 28,265,430): RatKing +4,378,170, Zürich +406,245,
    TehSun +51,234, Illinois Coin +52, every other town 0. Season 281 (from 28,100,000): TehSunFlowrScioety +307,404,
    Zürich +135,415, cryptosurf +10. So TehSun flies season 281's pennant.
- **`SeasonRace`** (`scripts/state/season_race.gd`, pure):
  - `rows(towns, before, after)`: most gained first; rank 1… for a town that gained, 0 for none; unread rows last
    with `gained` null (never 0).
  - `line` ("#1 RatKing QING +4,378,170", "— Wild QING +0", "· X —"), `short_name` (the wall's board trims names to 22).
  - `board(rows, here, n)`: the top n, then "HERE …" when this town isn't among them. `neighbours(rows, sides)`: one
    line per border side in N, E, S, W order.
  - `winner(rows)`, `share(mine_before, mine_after, gained)` in per mille, `share_text`, `title(head, name)` (days left
    at ≈ 10 s a block: an estimate, said with "≈").
- **`SeasonRaceRead`** (`scripts/state/season_race_read.gd`):
  - Every town in `DevelopmentSnapshot.addresses()` plus the ones asked for (the town you stand in and its four
    neighbours), each a total of `YUE.Bar(q).Hypobar` over `Players.all()` with a YUE. 30 towns × 57 players is ~1,710
    calls a block, six Multicall3 chunks.
  - Three blocks: the last season's first, this season's first, now. A past block's totals never change, so they are
    kept per (block, player list) and only a town unread there is read again. Now is read again at most every
    `CACHE_S` (300 s); `fresh()`.
  - A town with any failed call at a block is unread there. A YUE with no code yet at that block answers empty: no
    bar then (0).
  - The seasons' names come from their first blocks' hashes (`Season.name_of`, kept in `Season.names`).
  - `mine(yue, qing, start, head)`: your own bar here at both ends, for your share.
  - The known players are a floor (`Players`): the board says "N towns · M known players".
- **In the town** (`territory_v2._show_season`, from `_show_rising` once a visit and every `CACHE_S`):
  - The season board (`TerritoryCore.set_season_board`): a fixed sign on the wall panel left of the Room's door
    (`SEASON_DEG` 126°, mirroring the risings plaque). It shows the title (season, name, ≈ days left), the top five,
    HERE, "YOURS: x% of it" (your wallet's YUE only), NEIGHBOURS, LAST SEASON's leader, and the read's block.
  - The pennant (`TerritoryCore.set_pennant`): only on the town that led the ended season. A pole on the Room's back
    panels, a lit pennant in the rising's gold (not a flat unshaded sheet), and "WON season 281 · <name>" at 48 px.
- **The front door** (`_refresh_race`): THE SEASON under TALKING NOW. The title, the top three with Go (a warp), and last
  season's leader. A failed read is "—"; none gained is "no town has gained yet this season: one Su starts it". It
  refreshes only when `SeasonRaceRead.fresh()` is false.
- **Not the same as WP 15.8's `SeasonBoard`**, which cuts the room boards' game rounds by season and flies pennants on
  the winning players' towers. This race is towns, by bars.
- **Tests.** `tests/test_season_race.gd`: the standings with the measured gains, no gain and unread, the board and HERE,
  last season's winner, your share, the title, the neighbours and trimmed names.
- **Shots.** `--view=season` (the board), `--view=pennant` (at TehSunFlowrScioety
  0x2b78b345880807ac9be28c1309ab55d6fa8796de), the front door `--scroll=N` for THE SEASON.
- **Unread is never "no gain"** (fixed 2026-12-09, `SeasonRace.none_line`): with every town unread (the past blocks
  refused by a fallback node), the front door said "no town has gained yet this season". Now: "— (no town could be read
  at the season's blocks)", or "no town read has gained yet this season (N unread: —)" when some were read; the plain
  words (and "one Su starts it") only when every town was read. The board's and LAST SEASON's lines use it too.
- **The site shows the same race** (entropy-ai-pulse, 2026-12-09): `GET /api/season` (`api/season.js`) and the board
  on `/territories` (#season); `/download`'s live strip names the leader. Its rules are `lib/season-race.js`, a port of
  `SeasonRace.rows`/`line`/`none_line` and `Season.name_of` (DeepField's mix, salts 31/32); its test pins seasons 281
  and 282 to the game's names (Keen Ember, Keen Cycle). Its players are the site's (`api/lib/players.js`: the shipped
  list plus every YUE that received a Su or chat transfer since), a superset of the game's `Players`, so its totals can
  be a little higher; both are floors. It reads only the pairs with a Hypobar now (bars only grow), each end at its own
  block (`chain.aggregate({block, settle})`); a refused chunk leaves its towns unread (null), never 0. Read 2026-12-09
  at block 28,267,259: RatKing +4,378,170, Zürich +444,935, TehSunFlowrScioety +51,234, Illinois Coin +52; last
  season TehSunFlowrScioety +307,404. A change to the game's rules goes into both files.

## 137. Fuel the town (2026-12-09, WP 21.5)

Fuel is offered in what it buys: Su to the town's next rising.

- **A small lift often buys nothing.** HoneyPot on 2026-12-09 (block 28,265,767): Entropy 16,080,655,927,884 wei, the QING
  holds 1.01906936 Fornax, Ω 63,372, 555,211 Hypobar to a Town. +1 Ω and +5 Ω both leave it at 9 Su. One Su fewer (8)
  needs Ω 69,402: +6,030 Ω, 0.0969… Fornax. One Su needs +491,839 Ω, 7.909… Fornax.
  - Qingston (Ω 0, 46,832,361 to a City, Entropy 254,462,331,688,392): one stoke (25 Su) needs +1,873,295 Ω, 476.68…
    Fornax.
- **`FuelOffer`** (`scripts/state/fuel_offer.gd`, pure):
  - `fornax_for(fq, E, extra)` = extra × E − (fq mod E): the exact amount (one wei less lands a Ω lower; tested).
  - `offers(rise, fq, E)`, most Su first. At Ω 0 or past one stoke: "one stoke" (`Stoke.MAX`), then "one Su". From 2 to 25
    Su: "one Su fewer", then "one Su". One Su away, the top, unread or no Entropy: none.
  - `line` ("8 Su to a Town (one Su fewer): +6,030 Ω · 0.0969 Fornax · its owners can withdraw it": the owner's right on
    the same line), `button`, `lift_line` ("+1 Ω: still 9 Su").
  - `stuck(towns, omegas)`: towns with bars whose Ω is read 0, closest to rising first. An unread Ω is never called stuck.
    `stuck_line`.
- **The fuel panel** (`VenueActions.open_fuel`): Ω now, the next rising, what +1 and +5 Ω do, the offers, your Fornax, and
  the gift-not-deposit line. Its buttons are the two offers, or else +1 / +5 Ω as before.
  - Short of Fornax, the second button is "Buy Fornax at the Swap Hall…" (`swap_opener` → `ReactorMoves.open_swap(…,
    "fornax", exchanges)`).
  - After the receipt it says Ω before → after and the rising's Su before → after, then re-reads.
  - Every write as before: simulate the transfer from the wallet → sign → receipt → `balanceOf(QING)` at its block.
- **Ways in:** the well (Use), `/fuel` (`RoomVerbs.TYPED`: typed verbs that parse and are listed by `help` but are not on
  the HUD's six-verb line), and a click on the tracker's ▲ line (`ActTracker.rise_pressed` →
  `territory_v2._on_rise_pressed`). The click stokes the town (`open_stoke(min(su, 25))`, or one Su) or fuels it at Ω 0.
- **The front door's NEEDS FUEL** (`_refresh_stuck`), under THE SEASON: the stuck towns from the development snapshot's
  Hypobar and `FurnaceMap`'s Ω (both blocks in the tooltip), three rows with Go. Nothing is shown when no town is stuck.
- **Tests.** `tests/test_fuel_offer.gd`: HoneyPot's lifts and offers with the exact wei, Qingston's one stoke, none when
  one Su raises it or a read is missing, two Su away, the stuck list.

## 138. The first hour points at one goal (2026-12-09, WP 21.7)

After the beginning, the first thing the game asks is to raise a town.

- **`TownRise.closest(towns, omegas)`** (pure): the towns a Su can raise (state "ok"), fewest Su first. A stuck town (Ω 0)
  or an unread one is never "close". Towns come from the development snapshot's Hypobar, Ω from `FurnaceMap`'s read
  (`front_door._snapshot_towns`).
  - 2026-12-09: Misteri Tal-Ferħ, 7,660 Hypobar, Ω 383, is 7 Su from a Settlement. HoneyPot is 9 from a Town.
- **Explore** (`LivelyPick.pick(…, rising)`) goes, in order:
  - to the QING with the most players online;
  - then to the town closest to rising ("rises to a Settlement in 7 Su");
  - then to the last room line on chain;
  - then to a developed town.
  - The sky's QING no longer overrides a rising pick.
- **NEXT** (`front_door._refresh_next`) changes once the qingdom is open (the beginning levels done). It shows "RAISE A TOWN ·
  <name>":
  - The town is your Continue town when a Su raises it, else the closest (`_raise_target`).
  - The line is `TownRise.line`, then "a Su there adds Ω to the town and to your own bar there; stoke it in one signature".
  - The next move level follows as "After that, the next level: …".
  - "Go to <town>" warps there; "Levels…" keeps the ladder.
  - NEXT is drawn again once FurnaceMap is read (`_next_args`). Until then, and when no town is close, it shows the
    level ladder as before.
- **The first landing's pylon card** names the goal without numbers: "the town and your bar here grow, and enough Su
  raises the town (the ▲ line says how many)". It stays under 200 characters (one card, one breath).
- The town's own top line, the tracker's ▲, was already there (WP 21.1).
- **Tests.** `tests/test_town_rise.gd` `test_closest_to_rising_and_explore_goes_there`. The others still hold: players online
  first, the Wire next when nothing is close (`test_wire.gd`, `test_front_door_picks.gd`).

## 139. Crowns up front (2026-12-09, WP 21.6)

Something to defend: each crown you hold, and the Su it would take to lose it.

- **A crown** is the top Hypobar at a town among the known players (a floor). The threat is the Su the runner-up needs to
  pass: ⌈(leader − runner-up + 1) ÷ Ω⌉ (`Opportunities.su_to_pass`), because a Su adds Ω to whoever sends it.
  - At Ω 0 no Su passes anyone, so the crown holds until the town is fuelled.
  - With no runner-up, the threat is a newcomer starting from 0.
  - A failed read of anyone's bar there makes the runner-up unread ("—"), never 0.
- **`Crowns`** (`scripts/state/crowns.gd`, pure): `threat(leader, runner, Ω)` → {ok, su} | no_fuel | unread; `tower_line`
  ("♛ CROWN · a rival needs 2 Su"); `rows(Session.crowns, omegas, names)` (most threatened first: by Su, then Ω 0, then
  unread); `hud_line` ("♛ Your crown at B QING: a rival needs 1 Su" / "♛ 4 crowns · nearest threat: B QING, 1 Su");
  `row_line` (the tooltip).
- **`Session.crowns`**: address → {mine, runner, runner_wallet}, kept by the same Multicall that finds `leading` (your bars
  against every known player's at up to 25 of your towns, at `bars_block`).
- **On the crowned tower** (`BarColumns.set_crown_line`, from `territory_v2` after `update_board`): the leader's tag gets the
  `tower_line` from this town's board and Ω. It is territory state, the same for every viewer.
- **On your HUD** (`ActTracker.set_crowns`, from `territory_v2._show_crowns`): the ♛ line under the ▲ line, kept when the
  tracker is folded. Every crown is in the tooltip, with both blocks.
  - It is drawn again when your bars are re-read, or every 120 s (FurnaceMap's read).
  - A lost crown was already an alert (`Alerts`, "LEAD LOST" ticker).
- The town's own crown goal ("You hold the crown · a rival needs N Su", PlayLoop) stays on the tracker's goals for the town
  you stand in.
- **Tests.** `tests/test_crowns.gd`: the threat with and without a runner-up, Ω 0 and unread, the rows' order and the HUD
  lines.


## 140. The exhibits folded (2026-12-09, WP 21.8)

A HUD that points one way: the rising, the season and your crowns stay; her plate's forms fold behind one line.

- **The territory card** (`TerritoryCard`): her plate's forms (the habitat and climate, the QFN package line, the four
  quarters, the EDO-22 strip, her six lines, the ENTROPY and MAP rows) are now in one box behind a clickable line,
  "▸ her plate: land, package, six lines" (its tooltip names them all). Folded is the default.
  - Open or folded is kept on this computer (`user://hud.cfg`, `[card] exhibits_open`). `set_exhibits_open(on, save)`.
  - Nothing is deleted. The same forms are in the Inspector (H), the Field, the Specimen Book and the Heart.
  - Shots that need them open: `--card-plate`.
- **The SEASON row** (`HudV2.set_season`, `HudV2.season_fact(r, here)`): under the tier rows, this town's place and gain
  this season and the days left ("#1 · +4,378,170 · ≈ 4.0 days left"; "+0 here · ≈ …" when it gained nothing), from the
  same `SeasonRaceRead` as the Core's board (WP 21.4). An unread race is "—" (unavailable), never "+0".
- What stays on the card and why: Ω a Su (what a Su gives), the Hypobar and tier (how far to the next rising), you here,
  the sides, the season. Each is something a player aims at, wins or loses.
- **The access steps under a centred panel scroll** (`AccessSteps.embed_fitted(stack, above)`, pure `fit_height`): under
  the Su/Stoke/Beat panels (`CoreActions`), the venue's (`VenueActions`) and the border's (`BorderRing`), the steps sit
  in a scroll box held to what the window leaves under the panels over them. Before, the Stoke panel and its steps ran
  past the bottom of a 1280×720 window. Embedded (not `popup_mode`), a step's button goes under its words: beside them
  in a ~380 px panel it squeezed them to a word a line.
- **Tests.** `tests/test_season_race.gd` `test_the_cards_season_row`; `tests/test_access_steps.gd`
  `test_embedded_steps_fit_the_window`.

## 141. Her four orders on your card (2026-12-09, WP 21.9)

What you are storing, in her words.

- **Her four orders** (her TaiChi bond graphs vol. 1–4 and her lore note; docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md §1):
  - ORDER 1 GUARDIANS = the LAU, "the effort source".
  - ORDER 2 SKILLS = the QING, capacitance.
  - ORDER 3 MOTIVATIONS = the YUE, inertia.
  - ORDER 4 REGIMES = the GWAT, the discharge. GWAT is not deployed.
  - Her bars in her words (TSVOS Vol. 5, Plate VI): Hypobar = Motivation, Epibar = Skill.
- **`FourOrders`** (`scripts/state/four_orders.gd`, pure) gives the identity card its four orders under "side", each wrapped
  by `hang` to `WIDTH` (34 mono characters, the front door's column) with its next lines hung under its words. A no-break
  space (`NB`) keeps a number with its name. A Label wrapping the rows itself broke the columns (seen in a render):
  - I Guardian: your LAU by its Username (else its short address): the effort source. No LAU: "none yet: the beginning
    forges your LAU". Unread: "—".
  - II Skill: Σ Epibar over `Session.bars`, with the number of QINGs and `bars_block`.
  - III Motivation: Σ Hypobar: it raises towns (the rising, the season).
  - IV Regimes: "not deployed (GWAT)", and under it the one thing that would count there now: a WORLD Charge
    rolls below the Fomalhaute on your LAU (`WorldRules`: modExp(QI, MAI, Fomalhaute), 0 without it), at the player
    read's block. No LAU, 0, and unread are each said plainly; a failed balance read is "—", never 0.
  - `facts_of(ps, bars, bars_block)` takes what the card already holds; nothing new is read.
- Nothing here is a reward or a rank. It names the four places your play is stored and what each does.
- **Tests.** `tests/test_four_orders.gd`: a player with bars and Fomalhaute, and the unread / none / zero lines.


## 142. One screen, one goal (2026-12-10, Phase 22)

The owner asked for fewer menus and a clear goal. Nothing was removed; each screen now leads with one thing to do.

- **NOW** (`NowLine.pick`, pure). The order is: a meeting, then the party's errand, then the town's rising (when a Su makes
  it), then the first doable act, then fuel (only when nothing here is doable), then today's challenge. An unread rising is
  no goal. The tracker folds to that line ("NOW · F7 for more"); clicking it stokes or fuels where the line says so, else it
  unfolds the tracker. `Config` folds saved HUDs once (`display/clear_v` = 1).
- **The card** (`HudV2.card_rows`) shows `dev`, `season` and `you`. The Ω per Su, Hypobar and sides rows sit behind "▸ all the
  numbers" (kept in `user://hud.cfg` `[card] numbers_open`). Compact shows `dev` alone. The place's verbs line moved to the
  menu's sub line (`HudV2.verbs_text`).
- **The keys** (`HudV2.key_hints`) are use, talk, map and menu. The chat dock shows `ChatFeedPanel.ROWS` = 3 lines.
- **The Esc menu** (`PauseMenu`) has `HUB` (seven rows) and `GROUPS` (You, Help, Leave). A page with one offered row shows that
  row on the hub. `KEYED` rows send their key's action after the menu closes, and wait in the first hour like the key
  (`FirstHour.allows`). `sub_line(now, verbs, path)` gives NOW, then PATH, then the verbs, then "Esc resumes." Shot:
  `--toggle=pause[:you|help|exit]`.
- **Controls** (`ControlsHelp.GROUPS`, `BASIC_WORDS`, `grouped`) open on THE BASICS in one column; "Every key ▸" shows every
  action exactly once, grouped. A new action goes into one group (a test checks).
- **The path** (`PlayPath`, `scripts/state/play_path.gd`, pure) groups the levels into six chapters:
  - The chapters and their steps:
    - Become someone: connect, gas, forge, name, bind.
    - Your first Su: wake, play, affection (optional), join.
    - A regular: room, second, fair, basilica, streak3.
    - Raise a town: three, fuel, journey.
    - Hold a crown: lead, beat, do, week.
    - First on Dysnomia: ten, first, war (WORLD is not deployed: "ready" only).
  - A step is done exactly when its level is (`Levels.facts_now` / `moves_now`); nothing new is counted.
  - The chapter you are in is the first one not done. Its next step is its first required step the chain says is not done.
    A chapter whose remaining steps are all unread is "checking", with no next step claimed.
  - Steps done out of order count in their own chapter.
  - Where it shows:
    - The Levels panel: the head reads "CHAPTER k OF 6 · TITLE"; the current chapter is open with its goal; the others are
      one line each with "d of t".
    - The front door: the levels door, and NEXT's "after that".
    - The Esc menu's PATH line.
    - The look-only tour line.
- **One sign at a time**:
  - `HudV2.ticker` queues lines and shows one on a glass backing, without repeats. `TICK_WAIT` (4) lines may wait; a line
    holds for its ttl, cut to `TICK_SHARE` (6 s) once another waits (`tick_hold`).
  - `TerritoryCore.RISE_NEAR_M` (22 m): inside it the rising sign and the pennant's words fade (`visibility_range_begin`).
    At the Core they hung behind the HUD's top band, where NOW already says the same. `LegibleLabels` sets only
    `visibility_range_end`.
  - The front door's small row is Settings, More ▾ (`MORE`: identity in the Void, Opportunities, Guide, Money, Your look)
    and Quit.
- **Tests:** `tests/test_clear_screen.gd` and `tests/test_play_path.gd`.


## 143. A town's motto (2026-12-10, WP 23.1)

Her mechanism (DESIGN_GAPS §3.8): a standing word is replaced only by one that beats it on two measures at once, and the
one replaced is kept with the blocks it stood between. None of her ruling names or texts are used (the "do not" list).

- **Lines.** Room lines, posted through CHOA.Chat like any line (simulate → sign → receipt → re-read):
  - `📜 motto <words>`: proposes words (clean, single spaces, at most `Motto.WORDS_MAX` = 60 characters) and backs them.
  - `📜 aye <tx>`: backs the motto posted in that transaction. Only the first motto in a transaction counts.
- **Who backs what.** One Soul backs one motto: the one in its latest 📜 line. A room line carries its speaker's Soul;
  `PlayerState.soul` (LAU.Saat(1)) is your own.
- **Weights.** A line's weight is its speaker's `YUE.Bar(this QING)` Hypobar at the block of that line
  (`TournamentRead.bars_at`; Soul → wallet by `SoulBook`, Aura checked). A block's state never changes, so the past never
  moves. Weights are kept per line in `user://mottos.cfg` (`MottoRead`; tool runs keep nothing).
- **The replay** (`Motto.replay`, pure). Lines from `Motto.FROM_BLOCK` (28,272,000) on, in block and log order:
  - The first motto stands.
  - After each 📜 line, a motto with strictly more backers AND strictly more summed weight replaces the standing one at
    that line's block. A tie on either keeps the old one. If several qualify: most backers, then most weight, then
    earliest.
  - A comparison whose backer count would pass but whose weight is unread stops the replay there: "partial", with the
    last decided motto and "later lines —".
  - `needs(r, tx)` gives what a motto lacks (backers, Hypobar); `goal_for(r, soul)` gives your NOW line.
- **Reading.** One windowed `eth_getLogs` of the room's lines from FROM_BLOCK to the head (`Chain.logs.scan`, no batches).
  At most `LINES_MAX` (80) new weights per read.
- **Where it shows:**
  - Over the Room's door under its name (`TerritoryCore.set_motto`, read from the plaza; territory state).
  - The `/motto` panel (`MottoPanel`: the standing motto, every motto with its measures and needs, ✝ the fallen with their
    blocks, "Post my motto", "Back it"). `/motto <words>` posts directly. `ChatFeed.post_line` posts any line the game
    wrote, through the outbox.
  - The NOW line (`NowLine` kind "motto", after a rising a Su makes, before the acts; a click opens the panel).
  - A 📜 line posted in this room reads it again at once (`ChatFeed.posted`).
- **Nothing is paid or minted.** Shots: `--motto` (real read), `--motto=preview` (a made-up room, labelled PREVIEW: panel
  and sign), `--motto=sign --view=core --hide-ui`.
- **Tests:** `tests/test_motto.gd`.


## 144. Keeping lamps (2026-12-10, WP 23.2)

Her JTAG creatures have eight care registers, kept by tending (RESEARCH_AUNCIENT_LEDGER: the Coriolis/Leibniz/JTAG lore;
DESIGN_GAPS §3.8). Here: eight acts, each lamp lit by the block of YOUR last one. Nothing is lost when a lamp fades: no
bar, token or level moves. It gives a player something to look after and a reason to come back.

- **The eight and their sources** (`KeepingLamps.ACTS`; read by `KeepingRead` over the last `WINDOW` ≈ 30 days):
  - Su: your YUE's mints to you (Transfer YUE → wallet). A CHOA.Play also mints one, and the lamp says so.
  - Room line: CHOA's Transfer to your YUE, proven by a room LogEvent from a known QING in its receipt (the newest
    `CHECKS` = 6 receipts).
  - Beat: only a receipt read on this computer (`MoveLog.add_beat` now also keeps `beat_last`). A Beat leaves no log,
    so none found is "—", never cold.
  - Fuel: a Fornax Transfer from your wallet or LAU to a QING (`MoveLog.transfer_to_qing(…, newest = true)`).
  - Fair round: an AFFECTION ticket Transfer to a QING, or a minted ticket's receipt kept on this computer
    (`ArcadePay.first_fair(…, newest = true)`), the newer of the two.
  - Journey stop: this computer's `JourneyBook` (each stop a Su's receipt; practice journeys never count).
  - Motto line: a 📜 line of yours among the room lines read above, and in this town's `MottoRead` cache (by your Soul).
  - Specimen find: this computer's `SpecimenBook` (the head block when found).
- **States** (`state_of`, ages in blocks, `DAY` = 8,640 ≈ a day of 10 s blocks, always said with "≈"): lit ≤ 1 day,
  warm ≤ 3, fading ≤ 7, embers after; cold = read and none (`{"none_since": N}`: "none since block N"; or
  `{"none_here": true}`: "none on this computer"); unread = "—". `glow_of` is for drawing only.
- **Where it shows:** `/lamps` anywhere (`KeepingPanel`: eight drawn lamps, each with its block, ≈ age, what lights it
  again; the source in its tooltip), the identity card's "Lamps…", the Esc menu's You page. The NOW line (kind "lamp",
  after fuel and before the daily) names only a lamp you lit that is fading: never an act you never made, never embers.
  The territory reads it every `LAMPS_S` (600 s). Read-only; nothing is kept on disk.
- **Shots:** `--lamps` (with `--session=`: a real read through "/lamps"), `--lamps=preview` (made-up blocks, labelled
  PREVIEW). **Tests:** `tests/test_keeping_lamps.gd`.
- Measured 2026-12-10 for the test wallet at block 28,273,515: Su, room line and fair round all embers (≈ 12 days),
  fuel and motto cold since block 28,014,315, Beat "—".

## 145. Ssang for two (2026-12-10, WP 23.3)

Her Ssang (`ssang.gd`, her Joseon steam poem, vol. I pp. 5–7) has two halves on two keys: her Turtle answers D (32) and
her Zorse's trap answers A (30). One player works both. For two, each person at one keyboard takes one key: the pilot D
(or →, W, fire), the keeper A (or ←, S). Her physics are unchanged (`ssang_two.gd` extends `ssang.gd`).

- **The match** (`SsangMatch`, pure; ours, since her poem has one catch and no score): two legs over the SAME three throats
  (levels 1–3 from the run's seed), roles swapped for the second, so each player pilots the same course once.
  - Pilot: the water kept on each catch (mg ÷ 1,000, as the one-player game).
  - Keeper: `KEEP_MAX` (250) less `KEEP_PER_S` (100) a second the trap was held open this level, never under `KEEP_MIN`
    (20); counted in fixed steps, so a replay gives the same points. The open trap draws the Turtle in and calms it, so the
    pilot wants it open early and the keeper late: partners in a catch, rivals over the match.
  - A shut trap as the Turtle arrives is the keeper's fault: `SHUT_COST` (50) off the keeper, the water off the pilot.
  - A leg ends at its third catch or when the water is spent (spent water ends the leg, not the match). The most points
    wins; equal is a draw (the demo, playing both legs the same way, draws 1,197 each). The board keeps the pair's points,
    never under 0.
- **Where:** the arcade's Ssang cabinet is now a box (`box_ssang`: Ssang, Ssang for two; `SINGLES` is empty); pick it in the
  dive menu. A run is one credit (`Prices`, as every cabinet). The dive shows the match (`duo_stats`) and both players' keys.
  The dive's stats box now wraps a long line instead of running off the screen.
- **Over the game server:** WP 23.4, §146.
- **Shot:** `--scene=res://scenes/places/arcade_place.tscn --dive=ssang_two --dive-phase=inside [--frames=400]`.
  **Tests:** `tests/test_ssang_two.gd` (the rules, a demo match, a match nobody plays).

## 146. Ssang over the game server (2026-12-10, WP 23.4)

Ssang for two (§145) between two machines: invite a player online to "Ssang for two" (the notification panel's Ssang
button, or `net_bot.gd -- --invite=0x… --game=ssang`); accepting takes both to the arcade, where the match opens in an overlay
(`SsangNetPanel`). Each player holds ONE key, their role's: as pilot it jets her Turtle (D, →, W, Space), as keeper it holds her
Zorse's trap (A, ←, S, Space). Two legs, roles swapped, the same scoring (`SsangMatch`).

- **Lockstep** (`SsangLockstep`, pure; ours): a machine reads its player's key `DELAY` (8) steps (≈ 133 ms) ahead of the step
  it plays in and sends the bits in batches of 3 (20 messages a second). A step plays only when both players' keys for it are
  here, so both machines feed her game the same inputs; while the other's keys are late, the game waits ("Waiting for X's
  keys…"), it never guesses them. Steps 0…7 are "no key" for both. The pilot's key becomes IN_RIGHT, the keeper's IN_LEFT,
  by the leg's roles; her game reads them as before.
- **Same numbers on two machines:** her physics use `sin` and `pow`, which two maths libraries may round differently in the
  last bit. Over the server her game runs `quantised` (`ssang.gd`): position, speed and the trap's height are snapped to a
  1/1024 grid every step, so such a difference stays below the grid instead of growing. Each machine sends a state number
  every 60 steps (`SsangTwo.state_hash`); two different numbers for one step = the games drifted apart: the match stops with
  no result. Neither machine's word is taken over the other's.
- **The keys** (`NetSsang`, `C_SSANG` 83 / `S_SSANG` 124, feature "ssang", SERVER.md §8j): the server checks the sender plays
  that live "ssang" match, passes the keys to the other player in order, and keeps the match from going idle; it neither
  keeps nor judges them (they are not in the match's log). Keys that come before you walk in wait in `Invites.ssang_inbox`.
- **The end:** each machine posts the move `final` [points 1, points 2, steps, input digest] (`SsangNetRun.final_args`; the
  digest is 16 bits of SHA-256 over both players' keys; −1 = drifted). Both finals equal → the points decide (equal = a
  draw); different or drifted → no result (`NetMatch` "no_result"). Then C_RESULT as for every game. Esc twice (or Leave)
  concedes.
- **No stake:** `InviteBook` refuses a stake on Ssang ("played for the score"): the keys pass through the server unjudged,
  so a stake would rest on less than the other games' evidence.
- **Watching:** §148. **Not yet:** a rejoin after a dropped connection (the game restarts at step 0 on that machine: leave
  and invite again).
- **Checks:** `tests/test_ssang_net.gd` (two machines over a lagged, jittery wire end the same: a full match, 6 catches,
  1,236 to 1,234), the end to end over a local server: `net_bot.gd -- --accept --play` against `--invite=<wallet>
  --game=ssang --play` (both finals [1234, 1230, 2908, …], "over", agreed). `--ssang-mute` makes a bot send no keys (a stall).
- **Shots:** `--scene=res://scenes/places/arcade_place.tscn --ssang-net=play|wait|over` (PREVIEW: her demo plays the other
  machine on this one, nothing sent); live: `--net-url=ws://… --net-key=<test key> --session=<its wallet> --invite=ssang` with
  a bot inviting that wallet.

## 147. The Ssang ladder (2026-12-11, WP 23.5)

Ssang for two over the game server (§146) now has a ladder each season: a rating to climb against other players and a
champion when the season ends. The rules are ours (`SsangLadder`, pure); the game server keeps it.

- **The season of a match:** `Season.index` of the first block at or after the match opened (`NetMatch.anchor_of`, the
  cards' deal rule). Each machine reads that block (`Invites._post_season`, `BlockClock.first_at`) and posts the move
  `season` [index, block mod 100,000]. The match counts only when both posted the same; a machine that can't read the
  block posts nothing and the match counts on no ladder ("—", never a guess).
- **What counts** (`SsangLadder.outcome`, run by the server on a result both machines agreed on, C_RESULT): both `final`
  moves equal with no drift (the points decide; equal = a draw), or a concession. No result, a dispute or an abandoned
  game counts for nobody; nor does an agreed winner that isn't the log's.
- **The rating:** Elo, everyone starting a season at 1,000, K = 32, zero-sum (`delta`): beating a stronger player is worth
  more; a draw lifts the lower rating. Ranked after 3 matches in the season; ties by wins, then the earlier last match.
  Only a pair's first 5 matches a season move ratings (later ones still count as played): farming a friend runs dry.
- **The champion:** a season's first ranked row once it has ended (the client knows the head: `Invites.ladder` reads this
  season and the last one's champion). The server's event `ladder` ("X went top of the Ssang ladder (season 282): rating
  1,048") when the season's #1 changes, in the activity feed.
- **Kept:** `<data>/ssang_ladder.json` (the last 12 seasons, written when a match is added and every 10 s). Read with
  `C_LB_TOP {board: "ssang:<season>"}` → `S_LB {rows, you, players, ranked, min}` (feature "ladder"; SERVER.md §8k);
  every client cleans the answer (`SsangLadder.clean_answer`). Names are the chain's (`Invites.display`).
- **Where:** `/ladder` (`SsangLadderPanel`), the Ssang overlay's "The ladder…" and its season line, the notification panel's
  "Ssang ladder…". Nothing is on chain, paid or awarded: it is the server's count of matches both machines agreed on.
- **Checks:** `tests/test_ssang_ladder.gd`; end to end: a server and `net_bot.gd` pairs (`--accept --play` against
  `--invite=<wallet> --game=ssang --play --ladder`), three matches, then the board; `net_bot.gd -- --ladder-only` prints it.
  Shot: `screenshot.gd -- --net-url=ws://… --net-key=<test key> --session=<its wallet> --ssang-ladder`.
- **On the site** (entropy-ai-pulse, docs/PULSE_NODE.md): `/api/game-live?ladder=now` asks the game server through the pulse
  node for this season's board (the head block's season) and the last season's champion; `lib/ssang-ladder.js` cleans the
  rows (the same numbers as `SsangLadder`, checked by `api/tests/ssang-ladder.test.js`). Names are the chain's (LAU Username),
  never what a player told the server (the game's panel follows the same rule: `Invites.name_of`, else the short wallet).
  Shown on `/ssang#ladder` (the table, the last champion) and in `/download`'s live strip ("Ssang ladder: X leads season 282").

## 148. Watching Ssang (2026-12-11, WP 23.6)

A Ssang match over the game server (§146) can be watched by anyone in its QING, so the ladder (§147) has something to follow.

- **The keys, kept while live:** the server now keeps both players' keys of a live "ssang" match (`NetSsang.keep`: one
  character a step, after the DELAY steps of "no key" every machine starts with; at most `KEEP_MAX`, an hour; forgotten with
  the match) and passes every C_SSANG to the match's watchers (NetWatch) as well as to the other player. A watcher who comes
  late gets the keys so far first (`NetSsang.catch_up`: S_SSANG messages of 64 keys, player 1's then player 2's) right after
  the match's record, then the live ones.
- **The replay:** the watcher's machine runs `SsangNetRun` as a watcher (me = −1): both players' keys, the same lockstep, her
  physics snapped as theirs. Far behind (a late arrival), it replays up to 600 steps a frame ("Catching up: replaying the match
  so far…"), then follows the players by the network's delay. It sends nothing. It checks its own state number against the
  players' every second (`SsangLockstep.watch_drift`): a difference is said ("what you see may not be their game"), never hidden.
  The players' own drift check stands as before. The result shown is the match's (both machines' finals, `NetMatch`).
- **Where:** `/watch` (the first live Ssang match in this QING you don't play), the ladder panel's PLAYING NOW HERE with a
  Watch button per match (NetWatch's tables for this QING), both opening `SsangNetPanel.watch_in` (over the tree's root, the
  player's keys lifted by `ChatInputGuard`; Esc leaves and unwatches). The table's line (NetWatch "queue") works for Ssang as
  for the other games.
- **Checks:** `tests/test_ssang_net.gd` (a spectator joining half way, fed the server's catch-up, ends on the players' exact
  points and step with no drift; the server's store keeps keys only in order); end to end: two `net_bot.gd` playing and a third
  `--watch` joining late. Shot: `screenshot.gd -- --net-url=… --qing=<the match's QING> --watch-ssang`.

## 149. The drive: raising a town together (2026-12-11, WP 24.1)

A town's next rising (§133) is ⌈gap ÷ Ω⌉ Su away and any Su there counts toward it, whoever signs it. The drive shows
that work as shared.

- **The rule** (`TownDrive`, pure; ours): from the block the town reached its CURRENT tier (its rising, §135; Wild: from
  `Risings.LOW_BLOCK`), each known player's Hypobar there now less theirs at that block. Bars only grow, so it is never
  negative. The helpers are the players who added anything, most first, each with their share of the drive. Progress is
  the town's total between this tier's line and the next (‰). A town's rising names its raiser (§135) and now also the
  helpers of the drive before it ("by A · with B and C"), from the drive as read before the crossing.
- **The read** (`TownDriveRead`): every known player's `YUE.Bar(qing)` at the start block and at the head, one Multicall3
  call each. A YUE with no code at the start block had no bar then (0). A failed or reverted call leaves the drive unread
  ("—"), never 0. The start block's bars are mined history (kept for the session); the head's are kept 60 s. No start
  block (the current tier's rising not found yet) = unread: the territory reads it again once its risings book fills.
- **Shown:** under the Heart's rising sign ("3 raising it since block 26,913,426", or "nobody has added to it since …: be
  the first"), on the Room's plaque under its risings ("THE DRIVE TO A TOWN · 43 %", "since block N:", then as many helpers
  as the plaque has room for (`TerritoryCore.SIGN_LINES`, 10 with its title) as "+Hypobar (share)", a small share "<1 %",
  then "+N more"), on the HUD's ▲ line and the NOW line ("· you and 2 others", "· 3 raising
  it", "· be the first"; the board in the ▲ line's tooltip), and in the chat bar's `/drive`.
- **Measured 2026-12-11** (block 28,278,363, 58 known players, `tools/live_drive.gd`): Zürich 13 helpers toward a Capital
  (20 % of the way); TehSunFlowrScioety 3 (6 %); Noumenon 2 toward a Town (30 %); HoneyPot 1 (43 %, 9 Su to go);
  ppFREEBIES, PP4000 and Gibson none since block 28,026,611. Each read took about 1.1 s (two Multicall3 calls).
- **Checks:** `tests/test_town_drive.gd`; `godot --headless --path . -s res://tools/live_drive.gd [-- --qing=0x…]`
  (read-only; its risings book is a throwaway file, never the player's own). Shot: `--qing=0x… --view=plaque`.

## 150. Her Growl Teacher (2026-12-11, WP 25.1; Phase 25 = her tools, played)

On 2026-12-11 the owner, told that the town motive (Phases 21, 24) is ours and not in her files, asked to "shift towards
hers". Phase 25 plays her own tools. The first is her Growl Teacher (entropy-ai-pulse `atropa/frontend/growl_teacher.html`;
the site's copy `apps/growl-teacher.html` is the same logic, and its save step is a silent no-op on the deployed site).

- **Hers, ported as her code has it** (`GrowlLessons` pure, `GrowlVoice` the sound):
  - her nine lessons and their numbers (her `LESSONS`, l.480–562: Purr 55/8/12/140/triangle, SCSI 66/4/15/200/sine,
    Snarl 88/14/25/400/saw, ZMM 110/10/30/350/triangle, Decapitation 35/22/45/90/saw, Cow 42/1.5/40/120/saw, Crow
    85/14/35/280/saw, Verlet 70/6/10/150/triangle, VM Core 130/18/20/480/sine: pitch / LFO rate / depth / cutoff / shape);
  - her sliders (l.384–437; whole hertz, shear in tenths) and her lesson start (l.1138–1156: the target moved by ± 10 Hz
    pitch, ± 2 rate, ± 3 depth, ± 50 cutoff, the shape one off, zener 10 ± 3);
  - her match (l.1080–1100): |Δpitch|/100 + |Δrate|/15 + |Δdepth|/30 + |Δcutoff|/400 + (wrong shape 0.4), over 5;
    round((1 − error) × 100); **92 % passes**;
  - her three accumulators (l.973–1011): Agitation from how fast the sliders move, Pleasure from the match, Repetition
    from resting on a note or hitting the pitch, each 0.95 old + 0.05 new; they jitter the pitch, drive her shapers,
    sharpen her formants and cut her delay's feedback; her echolocution (l.1217–1272), quality (1.5 Pl + Rp) ÷ (1 + 2 Ag);
  - her sound's chain (l.808–912, 564–660): FM carrier → lowpass → two formant band-passes (cutoff and 2.2 × cutoff) → her
    RTL diode, tunnel diode and zener curves → her wavefolder sin(xπk), her BBD delay (0.08 s, 1,200 Hz, feedback),
    a sub-octave sine, her shimmer, her micro-clicks; her target voice (l.1158–1205) is only the oscillator, its LFO and
    the lowpass, as on her page.
  - **Her quirks kept and said:** a perfect match with the wrong shape scores exactly 92 and passes; the Cow's 1.5 Hz rate
    is below her rate slider's 2 Hz (it still passes from 2 Hz); zener, shear and repulsion never change the score.
- **Ours:** the render (22,050 Hz, sample by sample: her Web Audio biquads as the RBJ formulas, her shaper tables as their
  formulas on the clamped sample); a pass kept on this computer (`GrowlBook`, `user://growls.cfg` per wallet; her page kept
  it for the visit and logged it to a VM the site doesn't have) with the sliders you passed with; and **your bear growls
  what it learnt**: `/growl <lesson>` plays your own tuned growl (this computer only).
- **Where:** her Court in the Void (the desk's "GROWL LESSONS", the Court's prompt), `/growl` anywhere, the console's row
  "Her Growl Teacher" (door Void, spot "growl"). Free; nothing signed, posted or sent.
- **Checks:** `tests/test_growl_lessons.gd` (her numbers, her score and quirks, her start, her accumulators, her sound
  finite and in range). Listen: `godot --headless --path . -s res://tools/growl_wav.gd -- --out=<abs .wav> [--lesson=purr]`
  (each target, then its growl). Shot: `--scene=res://scenes/places/void_place.tscn --growl=<lesson>[:match]` (PREVIEW).

## 151. Her DNA breeder (2026-12-11, WP 25.2)

Her `atropa/frontend/dna_breeder.html` ("ATROPA DNA ARENA · Functional Story Genotype & Crossover Sandbox"), read whole.
Her parents are two of her rooms (10 Void … 19 Cheon) whose descriptions came from `getRoomDna` on a Z-Machine contract at a
hard-coded address on `http://127.0.0.1:8545` (her own computer; not deployed); without it her page used "Placeholder Room
Description for Room N." Her child went back with `bindRoomDna(10, …)` (Room 10, the Void).

- **Hers, ported as her code has it** (`DnaBreeder` pure, `DnaArena` the battle):
  - a parent's DNA (l.713–728): `toUtf8Bytes(text.padEnd(32, '\0')).slice(0, 32)`; padEnd counts UTF-16 units, each NUL
    one byte;
  - her crossover (l.731–741): state = (state × 1664525 + 1013904223) mod 2^32, roll = (state mod 100) ÷ 100, byte i from
    A when roll < bias; her Breed uses the seed (`|| 999`) at bias 0.5;
  - her story (l.743–767): the texts split on single spaces, word i of each (cycled), A's when the roll is under the bias,
    empty words skipped, joined, `substring(0, 250)` (UTF-16 units; we never cut a surrogate pair in half); seed `|| 12345`;
  - her HUD (l.800–815): hue ⌊d0/255 × 360⌋, grid 12 + ⌊d4/255 × 20⌋ by ⌊grid × 0.66⌋, speed 0.5 + d8/255 × 2.5,
    frequency 10 + ⌊d12/255 × 80⌋ Hz;
  - her bear (l.837–941): fur hsl(hue, 80 %, 40 %), inner ear and snout from d4's hue, ears 0.8 + (d8 mod 5) × 0.1, nose
    0.7 + (d10 mod 6) × 0.1, head 45 + d18 mod 10, mouth (d14/255 − 0.5) × 15, the mechanical line when d28 is even;
  - her sigil (l.943–1012): 3 + d8 mod 6 axes, 1 + d10 mod 3 dashed rings (dash (d16+i mod 8) + 2), radii 12 + d12 mod 12
    and 32 + d14 mod 16, core d24 mod 4 (circle, diamond, cross, triangle), spinning and pulsing;
  - her battle (l.1015–1321): each team 40 + (parent byte 16 mod 30) motes, size 2.5 + byte 20 mod 4, speed 0.8 +
    (byte 8 mod 5) × 0.3, strength 1 + byte 24 mod 5 (from the PARENTS' DNA); pull 0.06 toward the mouse (0.22 held), swirl
    ± 0.12, damping 0.96, bounce; motes of different teams closer than their sizes + 1 fight, power = speed × size ×
    strength, the stronger takes the other and grows 0.4 (a tie goes to the other); A's share is the story's bias while it
    runs; when one team is gone the child takes 85 % (or 15 %) with her DNA seed 999;
  - her Life (l.1069–1131, 1323–1355): B3/S23 on 60 × 32 seeded from the dust, a 180 ms tick, her brush (the cell, below,
    right), the DNA byte i = grid bits i·8…i·8 + 7 XOR live × (i + 1), the story's bias = the living share × 3.
  - **Her quirks, said:** her loop's splices shift indices (a mote that won is processed twice; a mote that lost may
    remove another one), kept; where her loop could read past the end after two wins in one frame (her page then throws
    and stops animating) we skip that index. Her "cosmic stasis" glider is written into the grid she then replaces, so it
    never lands: kept (only the log line). Her eyes were handed `var(--neon-cyan)`/`var(--neon-magenta)`, which a canvas
    cannot read (and `--neon-cyan` is not in her style.css), so her page drew them in the fur's colour: we draw what she
    meant (cyan #00f2fe when byte 12 > 128, else magenta #ff007f). Her hex box shows the child TEXT's bytes; ours the DNA.
- **Ours:** the parents are two chain lines of the room you are in (`ChatLines.is_chain_shaped`; the Void's own board at her
  Court, as her child went to Room 10; elsewhere the town's room via `/breed`); the seed is the later line's block (hers a
  typed number, default 738291), so the same two lines always breed the same; the motes' starting places come from her LCG
  over the seed (hers Math.random) and the swirl's clock is the arena's own (steps ÷ 60; hers the wall clock): the same
  hands give the same battle. With the attractor left alone a battle lasts ≈ 7–10 s, held ≈ 1.5 s; the stronger dust usually
  wins, you set the pace and where they meet. A child is kept on this computer (`LitterBook`, `user://litter.cfg`, ≤ 40 per
  wallet, never in tool runs) or posted by you as "🧬 <child>" (the chat bar's own path; in the Void the board's panel opens
  with it drafted, `ChatPanel.prefill`). Her synth (DAC, ADSR) and her Z-Machine terminal are not ported (they play her
  contract's `[PLAY:…]` replies). Free; nothing is signed unless you post it.
- **Where:** her Court's desk ("BREED TWO LINES"), `/breed` in any room, the console's "Her DNA breeder" (door Void, spot
  "breeder").
- **Checks:** `tests/test_dna_breeder.gd`: every expected value is her own JavaScript run in Node on the same texts (DNA,
  crossover at 0.5 / 0.85 / 0.15, stories, the 250 cut, traits, bear, sigil, a glider's Life DNA); the arena ends and is
  replayable. Shot: `--scene=res://scenes/places/void_place.tscn --breed=start|battle|over|life[:A|B]` (the Void board's real
  lines; labelled PREVIEW texts only if none are read in 150 s).

## 152. The Ssang rig (2026-12-11, WP 26.1; Phase 26 = the panel games become places)

The owner, 2026-12-11: "all these panel games like breeder, Ssang etc could be transformed to be in our 3d world and real
games people play in them". Phase 26 (REWORK_PLAN) moves each 2-D card into the world; the rules stay the tested classes.

- **Where:** `SsangRig.AT` = (22, 44) from the Core, facing the Heart: between the arcade (26, 18) and the vehicle pad
  (0, 48), off the diagonal roads (x = ±z), inside the ring road; found from `--view=plaza_top` (a new preview: the plaza
  from 150 m straight up) and checked by `tests/test_ssang_rig.gd`. Kept clear by rocks and kin (`KEEP_R` 10 m in the
  keep-out list), solid (one `Solid.box`), on the compass as SSANG.
- **The stage is the dive's own staging** (SsangWorld) with `ArcadeWorld.in_place`: no WorldEnvironment, no sun, its camera
  never current; the town's sky lights it. Its walls reach `wall_out` past the channel: 3 m in the dive (they fill the
  screen), 0.9 m on the rig (a pipe that reads from the plaza; at 3 m the rig was a dark block). Lit iron in town. Full
  scale: her 960 × 440 units at 1 cm = a 9.6 m nozzle, its channel's middle 3.6 m up. A frame with accent hairlines, the
  stations KEEPER (left, hold A/←) and PILOT (right, hold D/→), a banner on the plinth.
- **What it shows is this computer's own game:** the demo when idle (her attract mode); your practice; two at one keyboard
  (ssang_two); a match over the game server (`SsangNetPanel.new(true)`: rig mode builds a strip at the top right instead of
  the card, keeps no SubViewport, hides the match's Node2D and emits `staged(game)`; `SsangRig.show_game` swaps the stage's
  game and rebuilds the throat); a watched match (NetWatch, as the ladder panel's watch). Another computer sees its own
  rig: a match is seen by those who watch it, never guessed. The banner asks the server's tables every 15 s
  (`Invites.ask_tables`; `SsangLadderPanel.live_rows`): "your match is live · Use: play it here", "a live match here · A vs B
  · Use: watch", else the demo's line.
- **Play:** `SsangRigPlay` (spots "ssang_rig" at the rail, reach 3.2 m, and "ssang_rig_duo" at the keeper's station, 1.3 m):
  TableSeat's glide to a view behind the stations (no model hidden: you stand there), its how-to card and controls strip
  for practice, the stage's HUD numbers top right; Esc stands up (in a match, the strip's own Esc twice concedes). Far
  from every camera (90 m) the stage and the demo rest.
- **Checked:** the rig from the plaza, practice for two and the online lockstep on the rig in previews (`--view=ssang_rig
  [--rig[=duo|net]]`; `net` = SsangNetPanel.bind_preview, the demo as the other machine, nothing sent). A live match over a
  real game server has not been played on the rig here (the same lockstep code as the card; only `_start` differs).

## 153. The Dust Arena (2026-12-11, WP 26.2)

The breeder's dust battle (§151) as a floor in the Void, the second of Phase 26's games moved out of a card.

- **Where:** a platform east of the Void's deck (`DustFloor.CENTRE` (21, 0, 0) in the place's frame; the deck is r 9 m round
  the origin), its top at the deck's level, over a 5.4 m bridge through a gap in the deck's rail (`VoidPlace.BRIDGE_GAP` = [0],
  east). Her arena's 600 × 320 units at 4 cm: 24 m across (z, her x, left to right seen from the deck) and 12.8 m deep (x, her
  y, away from the deck). Found from the Void seen from above (`--view=top`). Bodies to stand on and a low rail, open at the
  bridge. The lectern stands on the deck by the bridge (`LECTERN_AT`); the pillar beyond the far side shows the child (its
  line; her sigil and her bear drawn into a SubViewport by `BreederPanel.draw_sigil/draw_bear`, now static).
- **Her mouse, made keys (ours):** `DnaArena.drive(who, bits)` moves an attractor 3 units a step for each of W/S/A/D (AY_PLUS
  away from the camera, AY_MINUS, AX_MINUS, AX_PLUS) and HOLD (Use held) is her held button (pull 0.22). One byte a step, so
  a battle is replayable from its bytes and two machines can run one in lockstep (26.2b). The camera settles behind the deck's
  edge, 15 m up (TableSeat); your bear is placed on your attractor and walks (`update_movement`, facing its way). Alone it is
  her rule: one attractor pulls both colours; the demo's hands (tools) chase the thicker enemy dust and pull every 1.5 s.
- **For two (ours, ready for 26.2b):** `split` = each colour pulled by its own player's attractor (mx2/my2/held2); without a
  bell two careful players never meet, so `limit` = `BELL` (5,400 steps, 90 s): then the colour with more dust wins, level is a
  draw (the even child, her Breed). `quantised`: every number snapped to 1/1024 after each step and her swirl's sine replaced
  by Bhaskara's (+ − × ÷ only, within 0.0025 of sine; sqrt is exact in IEEE), so two machines agree.
- **Learnt:** `ChatInputGuard.suspend()` lifts the gameplay actions (it is for typing): a game played with the move keys must not
  call it, or its keys read as unbound ("—" on the strip) and never press. `Node3D.show()` is the engine's: the floor's draw is
  `draw_arena`.
- **Where else:** the Court desk's entry "THE DUST ARENA" walks you to the lectern; the console's row "The Dust Arena" (spot
  "breeder" or "dust" → the lectern). `/breed` in a town still opens the breeder's card (no floor stands there).
- **Checked:** `tests/test_dna_breeder.gd` (steering, the floor's edge, two quantised machines replaying the same bytes to the
  same end, the bell, the sine's error). Shots: `--scene=res://scenes/places/void_place.tscn --dust[=pick|fight|over]` over the
  board's real lines.

## 154. The Dust Arena for two (2026-12-11, WP 26.2b)

- **Keys a step:** `SsangLockstep` carries a number 0…31 a step (one character of `DIGITS`, "0"…"9", "a"…"v"); Ssang's keys
  are still "0"/"1", so nothing about Ssang changed (its old test's junk "2" is a valid key now: junk is "w"). The server's
  `NetSsang.clean` accepts the same characters and relays keys for `NetSsang.GAMES` = ssang, dust; feature "dust".
- **The match** (`InviteBook.GAMES["dust"]`: door "void", no stake; `NetMatch` kind "dust"): player 0 names the parents
  ("parents" = [block mod 100,000, log index] × 2: the moves' numbers must stay within ±100,000, so a tx hash can't be sent;
  each machine finds the lines in its own read of the Void's board, `DustNetRun.find_line`). That move is hash-anchored:
  the first block ≥ 2 s after it decides who plays cyan (its hash's last digit's parity; `m.cyan`, `m.sides_block`), so the
  one who names the lines can't give themselves the stronger parent. Each machine plays `DustNetRun` (DnaArena `split`,
  `quantised`, `limit` = BELL; the cyan player's keys walk attractor 0) and posts "final" [winning PLAYER 0/1 or 2 a draw,
  steps, input digest (−1 = drifted), parents digest]; equal finals decide, different ones (other lines read, a drift) give
  no result. Then both machines send their result as for every game (the server marks it agreed).
- **The client:** the notification panel's "Dust" (and its games row); accepting takes both through the Void's door
  (`Invites.go_to_table` → `Travel.through_door("void")`; the client's `clean_invite` now admits door "void"), and arriving
  (or being there already) opens the arena (`VoidPlace.walk_to_dust`, after the walk in). Player 0 names the lines at the
  picker; both then fight with their own ring (your bear walks with it; the other player's ring is drawn where the
  lockstep puts it). A match never waits on one player's card: the how-to counts down 6 s and the lockstep keeps stepping
  (your keys read as none while it shows). Esc in a live match concedes. The result card says the match record's verdict.
- **Checked live** (a local server, `net_bot.gd --invite=… --game=dust --play` and `screenshot.gd --invite=dust`): the invite
  went through the Void's door, the bot named the two newest board lines, block 28,282,563's hash put the bot on cyan, both
  machines ended at step 213 with the same final [0, 213, 9876, 56359], and the server recorded the match over, agreed.
  `tests/test_dust_net.gd`: five bits through the lockstep and the relay, two machines one battle over a wire, the sides by
  the block, the parents and finals deciding (or not). `tools/net_selftest.gd`: 190 checks pass.
- **Not yet:** spectators (NetWatch) for Dust matches, and a ladder.

## 155. The engine house, inside (2026-12-12, WP 26.3a)

The third of Phase 26's games out of its card: the engine house (§64, §65) becomes a room you walk into.

- **The house** (`EngineHouse`): the solid brick box is now walls (`_walls`, each a `Solid.box`) round a 15.2 × 10.2 m room,
  with a 3.2 × 4.2 m doorway in the front; the ribs stand on the front and back faces (the sign, plate and Ω plaque at
  z 5.97 in front of them); the plinth is a floor (`Solid.box`) and steps go down from the door to the ground under it (the
  house stands on the highest of nine samples, so the door can be up to 3.6 m above the ground: ⌈drop ÷ 0.3⌉ steps).
- **Inside** (`_build_room`): the copper boiler on two saddles with a grated firebox that glows by pressure, the sight
  glass (the siphon's head against 1.1 m), her three interlocks as dials on the back wall (needle 0 → ¾ of a turn at the
  limit, the reading green < 80 %, gold < 100 %, red at the limit), the work board (a bar against 6,500,000 μJ), the
  driver's throttle stand (the lever leans −0.6 → 0.6 rad over 0–10), the stoker's inflow wheel (turns 0.6 rad a notch)
  and bypass handle (up when open or clamped), a trip lamp that flashes red with the trip's words, work lamps; the
  flywheel outside spins up with the work made. `show_sim(sim)` draws an EngineSim; `show_sim(null)` cools it.
- **Playing** (`EngineRoomPlay`): TableSeat's glide to a view inside the door (`room_view`); the run is EnginePanel's as
  before (practice, or a paid run with its ticket, its ledger and its room line), with `HerGamePanel.compact`: no dimmed
  screen, no 2-D picture, a strip at the bottom with the status and the how-to card. Spots: "engine_stand" inside (Use:
  practice), the desk at the door (FurnaceDesk: stoke, feed, buy, a paid run → `room` → the same room).
- **Checked:** `tests/test_engine_room.gd` (a steady hand's run drawn on the machinery; the camera inside the door). Shots:
  `--view=engine_room [--her-play]` (inside, a practice run, PREVIEW), `--view=engine` (the doorway and steps).

## 156. The engine house for two (2026-12-12, WP 26.3b)

- **Co-op, the first in the game:** one EngineSim, two pairs of hands. Player 0 (the inviter) DRIVES: the throttle (T/t,
  W/S); player 1 STOKES: the inflow valve and the bypass (I/i/B, A/D/Space). Each machine applies both players' controls
  in the same order; a control outside your role is ignored on both alike (`EngineNetRun.allowed`).
- **The lockstep** (`EngineNetRun`, the third game on `SsangLockstep`): a control a step as a digit (0 none, 1…5 = T t I i B),
  60 steps a second, the engine stepping every `SUB` = 6th step (its own 10 Hz). Key presses queue between the lockstep's
  reads, so none is lost. `EngineSim.free_ledger`: a run for two posts no ledger, so every control applies (her 90-line
  ledger is for paid runs); `EngineSim.state_hash` for the check. `final` = [the work in mJ, steps, input digest, stars].
- **The match** (InviteBook "engine2", door "" = the territory itself, no stake; NetMatch "engine2"): both finals equal → over,
  a push (the two win or lose together) with `engine_mj` and the event "together they delivered N mJ ★★★"; different → no
  result. The activity feed and Telegram say "A and B ran the engine house together" (not "drew").
- **Getting there:** `Invites.go_to_table` for engine2: in the territory already → `engine_for_invite` (the house opens on
  your run); in a building of it → out through its door; elsewhere → a warp; on arrival the territory takes the seat
  (`Invites.take_seat`) and opens the house after 2 s.
- **Checked live** (a local server, `net_bot.gd --invite=… --game=engine2 --play`, `screenshot.gd --invite=engine2`): the
  client warped to the territory, the house opened on the run, the bot drove and the client stoked (the demo's hands), the
  bot's engine stopped at tick 600 with 7,380 mJ ★★★, both results agreed (`winner 2` = the push), and the client's screen
  ended on "together they delivered 7,380 mJ ★★★". `tests/test_engine_net.gd`: two machines one run over a wire (7,464 mJ,
  three stars, equal finals), the roles, no ledger limit, the shared finals. `tools/net_selftest.gd`: 190 checks pass.

## 157. The MONIAC deck (2026-12-12, WP 26.4)

- **On the machine** (`AntikytheraMachine`): her six chambers already stood on the deck on parts 1–6 (Y on BEN … T on the
  Saros, `CHAMBER_PART`); each now carries a lit ring at its head on the glass (600 mm → 2 m, as the tank is sized). Four
  valve wheels (ours, as the puzzle's valves are) stand on posts between the chambers they join: savings (Y → S), tax
  (Y → T), interest (S → I), spending (T → G), each with a label "SAVINGS 3 / 20". `show_moniac(lv, valves, sel, mine)`
  puts a run's water in the glass (the fills follow the levels, not the crank's readings, until `clear_moniac()`), turns
  the wheels by their settings and lights the one in hand; a wheel that is not yours says "(theirs)". `deck_view()`: the
  camera off the deck's front edge, the six chambers and four wheels in view.
- **Alone** (`MoniacRoomPlay` + `MoniacPanel.compact`): Use on the deck (the spot "moniac") → TableSeat's glide to the deck
  view; the run is MoniacPanel's as before (A/D pick, W/S turn; 120 s, the score = seconds held × 100), its card a strip.
  `--her=moniac` still opens the old panel for stills.
- **For two** (`MoniacNetRun`, the fourth game on `SsangLockstep`): player 0 holds the valves out of income (savings, tax),
  player 1 the two that return it (interest, spending); a turn a step as a digit (0 none, 1…8 = 1 + valve·2 + 0 open /
  1 shut), the puzzle stepping every 6th step (its 10 Hz). `MoniacPuzzle.quantised` snaps every level to 1/1024 mm after a
  step and `state_hash` is the check; `turn(i, d)` is one notch whatever `d`'s size. `final` = [score, steps, input
  digest, stars] (stars at 20 / 40 / 60 s held). InviteBook "moniac2" (door "void", no stake), NetMatch "moniac2" a push
  like engine2 with `moniac_score` and "together they held the balance N s of 120 ★★★"; the feed and Telegram say "A and
  B ran the MONIAC together". `Invites.go_to_table`: in this QING's Void → `moniac_for_invite`; else through the Void's
  door, and on arrival the Void takes the seat and opens the deck after 1.6 s.
- **A steady hand** (`MoniacPuzzle.steady_want`, the bot's and the previews'): the balancing setting, a notch more or less
  while the chamber the valve feeds is 5 % off its head: ≈ 51 s held on average over five seeds (the bare balancing
  setting ≈ 22 s: the shocks need hands).
- **Checked:** `tests/test_moniac_deck.gd` (two machines over a wire: equal finals, 60 s held, ★★★; the roles; the
  quantised state; the shared finals; the deck drawing a run). Shots: void `--moniac[=play|net]` (PREVIEW, the demo's hands).
- **Checked live** (a local server, `net_bot.gd --invite=… --game=moniac2 --play`, `screenshot.gd --invite=moniac2`): the
  client went through the Void's door, the deck opened on the run, the bot held income and the client return (the demo's
  hands), both machines ended on [6120, 7200, 17549, 3] (61 s held ★★★), the server agreed (`winner 2` = the push) and the
  feed said "ran the MONIAC together". Under lavapipe the client renders too slowly to finish 120 s inside the tool's
  limit; the full run was made with the client `--headless` (the same code, no picture).

## 158. Maria's notes of 9–12 Dec 2026, sorted (2026-12-12)

The owner forwarded them already sorted as §25 is: only checked items go in; where Maria's line and the real fact differ,
the game shows the real fact; Maria's readings are shown only labelled as such ("Maria's reading"), Maria's words quoted as
"From Maria's notes (Dec 2026): …".

- **In the game** (`CodexNotes.GROUPS`, the Guide's Notes page, G): *Chain ideas*: one register, the whole chain (a
  block's 32-byte `stateRoot` commits to every account; the page reads the head block's root live, `CodexNotes.root_of`,
  "reading…" / "—" on a failed read), a contour is not a manifold (level sets pinch or cross at peaks, pits and saddles;
  the plateaus' EDO contours here are level sets), bit fields (6 + 2 + 5 = 13; the machine labelled as Maria's). *Computing
  history*: CYCLADES (Pouzin, IRIA, 1971–81), Interpress (Xerox PARC → PostScript; the Star's non-Latin scripts → Unicode),
  the IBM 602-A (1948; no link to Interpress, Maria's own check of 10 Dec), Harder 1952 (doi 10.1145/609784.609792; the
  disc-vibration focus Maria's), the IBM 305 RAMAC (1956), the MONIAC (Phillips 1949; also on its how-to card). *Specimens
  and places*: *Uvigerina peregrina* (NOT in the numbered organisms: that list follows Maria's book), 'Uvea (vao tapu =
  sacred forest). Flavour, no claims: the Steward's `idle_stator` and `idle_register`, Sunny's `idle_beat` ("count the
  division, not just the beat").
- **Kept out** (`CodexNotes.KEEP_OUT`, a test checks the codex and the voice lines): anything from 10 Dec 06:14–06:17
  Maria's time; any living person named or blamed in the notes (no names, initials or allusions); "rugginnem" content; recipient
  addresses; anything about health or diet; the invented physics and history (platinum/zinc remelting, DMEA/DMAE, honey
  with alcohol, honey volcanoes, a Niagara megacyclone, Pangaea and Antofagasta, the "black USA" capital, Interpress for
  Ethiopian fonts, "William Delaplace's computer", rabbits from hair). No WORLD/WAR/GWAT addresses (none given; not
  deployed). Unverified, so out: the Bambara word for "beehive", the e-rara item `bau_1/31097637` (unread).
- **Not done (optional in the note):** labelling saddle points "not a manifold here" on the contours. The ground's contours
  are drawn by the shader; finding true saddles of the 725² field needs a pass that ignores noise-level ones.
  "Collage and binders next." has no place to stand without a context and was left out.

## 159. The Court's dance floor (2026-12-12, WP 26.5)

- **The floor** (`CourtFloor`, a child of `AuncientCourt`, in its scaled units; `floor_y` = the platform's level): a glass
  stage from the bears' dais to the platform; four lanes of tiles (one MultiMesh, a colour an instance), one a singing bear
  as `BearDance.LANES` seats them left to right (Juror 1, Witness A, Witness B, Juror 2; the Judge in the middle keeps the
  beat); the notes are slabs in their bear's colour (a second MultiMesh) sliding from `HEAD_Z` to the strike line `LINE_Z`
  over `LOOK_S` = 2 s, lighting the tiles they cross; four pads on the line with their keys, the word (PERFECT / GOOD /
  MISS) over the lanes. The strike line and the dancers' places (`stand(k, n)`) are ON the platform (inside its rail), so
  nothing new had to be walkable. Idle, the leading bear's lane breathes with the Court's hum. The stage, the lanes and the
  tiles are ours; the bears, their colours and pitches are Maria's. `AuncientCourt.strike(i)`: the bear bobs, its stool
  flares, its key spins. The board's speaker echoes moved to 254°–320° to clear it.
- **Alone** (`DanceFloorPlay` + `BearPanel.compact`): the Court desk's dance and the spot "dance" (Use on the line) walk you
  to your place (`walk_then`), your avatar dances (`start_dancing`: the model keeps `PROCESS_MODE_ALWAYS` while the player
  is held, `hold_clip` "Dance", and `Emotes.current` = emote_dance so the anim byte shows others the dance), the camera
  settles over your shoulder (`CourtFloor.view`); the song is BearPanel's (one a day here, the EDO-22 tempo, wound singers
  ×2), whose `struck(lane, word)` signal drives the floor and the bears.
- **For two** (`DanceNetRun`, the fifth game on `SsangLockstep`): player 0 the two left lanes, player 1 the two right
  (`mask_of`); a step's key = four lane bits (0…15). **A strike is judged at the moment it was pressed**: the key read
  for step k plays at step k and is judged at `t_at(k − DELAY)`, and the misses are swept on the same clock, so the
  lockstep's 133 ms never costs a PERFECT or turns a late GOOD into a miss; both machines judge alike. The pad flashes at
  the press, the word comes when the step plays. `final` = [points, steps, input digest, stars] (stars at ½, ¾, 9⁄10 of the
  notes struck). InviteBook "dance2" (door "void", no stake), NetMatch "dance2" a push with `dance_points` and "together they
  danced N points ★★★"; the feed and Telegram say "A and B danced for the Court together". Arriving for a match walks you
  to your place (`dance_for_invite`). Up to four dancers would need four-player matches; the invite book pairs two.
- **Checked:** `tests/test_dance_floor.gd` (two machines over a wire: equal finals, 101 PERFECT of 118 with the demo's
  feet, none GOOD, its skipped notes missed; the press-time judging; the split lanes; the shared finals; the floor drawing
  a run and the bears answering). Shots: void `--dance[=play|net]` (PREVIEW, the demo's feet), live `--invite=dance2`.
- **Checked live** (a local server, `net_bot.gd --invite=… --game=dance2 --play`, a client `--invite=dance2` run headless):
  the client went through the Void's door and the floor opened on the match; the bot struck the left lanes and the client
  the right (the demo's feet); both ended on [35700, 3729, 8784, 2] (119 PERFECT, 20 let by), the server agreed (the push)
  and the feed said "danced for the Court together".

## 160. The bog's Sun station, staged (2026-12-12, WP 26.6)

- **The stage** (`BogStage`, beside `BogConsole` at the east meadow's Sun post): a pond 5.2 m before the Sun (toward the
  Core), its water at the highest ground under it with a skirt down to the lowest (`ground_top`: the station stands on
  sloping outer land); the lake's own chips (`BogFauna.chip_mesh`, the bog's shader `critter_material()`, at `CHIP_K` = ½
  their meadow size): plants floating in rings on the water, herbivores at the edge, carnivores on the bank behind, as many
  as the run's levels say (`count_of`: SCALE 35 / 1 / 1 cal/cm², as the trace's, at MAX 18 / 10 / 7). The levers stand
  beside the console: STOCK (a time event, every DT years) and SPRAY (a state event at a threshold), each arm's angle its
  setting's place in `BogCase.PERIODS` / `THRESHOLDS` (`lever_angle`, ±SWING/2), the one in hand's knob lit. Idle, the
  pond shows the case (`BogCase.HERS`) at the year's moment the head block gives the lake (`BogFauna.year_frac`: CedarBog's
  `t0 + t`; 0 while the head is unread).
- **Playing** (`BogStagePlay`): the spot "bog_case" (between the levers and the console) seats you over the levers with
  the pond and the Sun beyond (`BogStage.view`); the case is BogCasePanel's as before (W/S pick the lever, A/D throw it,
  Space runs the year, E puts the case back; the assessment is ours), with `compact` and `run_ticks` = 120 (a year in 12 s
  instead of 2.5). As it runs, `show_run(run, frac)` sets the chips by `level_at` (the engine's samples, linear between
  them: the GPLOT's own values at its points), and each event met so far plays once: STOCK a cyan ripple and the words,
  SPRAY a red mist; the console's screen draws the trace up to the moment (`BogConsole.set_trace`, `trace_image(run,
  frac)`), and goes back to the case when you leave. Alone only: the plan asked for a stage, and the case is a design loop,
  not a race.
- **Checked:** `tests/test_bog_stage.gd` (counts and lever angles; the stage's levels are the GPLOT's; a run met on the
  water: a ripple a STOCK, the mist, a new run starts again; the console draws part of a year). Shot `--view=bog_case
  [--her-play]` (PREVIEW: a run at 55 % of the year).

## 161. The growl stone: bears growl aloud (2026-12-12, WP 26.7)

- **Aloud** (`NetGrowl`, SERVER.md §8l): a growl is ONLY numbers over the game server (the lesson + the seven sliders),
  snapped to the Growl Teacher's ranges and re-scored on every machine (`clean`: the match is recomputed from the numbers,
  never the server's word). Each machine renders it itself (`GrowlAloud.play_at`: GrowlVoice into an AudioStreamPlayer3D on
  the bear, unit size 6 m, gone by `HEAR_M` = 45 m, with "Interceptor Snarl · 96 %" floating over it). A relayed growl plays
  at that player's RemotePlayer in the scene you are in (`bear_of`: the scene's `presence` / `_presence`), and nowhere when
  they are not here: the server relays only to the sender's room. Signed-in players only (a guest's growl stays local).
- **`/growl <lesson>`** anywhere now plays at your bear and goes aloud (`GrowlPanel.aloud`; `last_aloud` = why it didn't);
  tools (-s) never send.
- **The stone** (`GrowlStone`, the Void at 125°, 6.4 m out, between the exit and the seal; the Void is one room for every
  QING, so it is the place where bears from anywhere meet): a standing stone with a lit seam, its face the lesson of the
  hour (`lesson_at(head)` = ⌊head ÷ 360⌋ mod 9, "—" while the head is unread), two plinths for a duet's pair, a ring that
  lights on a duet, and a board of what was heard here (this visit; `hear`). Use (`REACH` 2.6 m) opens the Growl Teacher
  on the hour's lesson with "Growl aloud here" (`GrowlPanel.at_stone`, signal `growled`; a growl that stayed on this computer
  still shows on the stone as "you (here only)").
- **A duet** (`NetGrowl.duet`, judged by the server on the second growl): two wallets, one lesson, within `DUET_S` = 5 s and
  `DUET_M` = 12 m, both ≥ 92 %: two growls against one target. Feed kind "duet" ("A and B growled the Interceptor Snarl in
  duet (94 %)", the lower match), Telegram too. Ours: the stone, the hour, the duet and its numbers; hers: the lessons and
  the sound.
- **Checked:** `tests/test_growl_stone.gd` (the message checked and snapped, a relayed growl re-scored, the duet rule's
  six refusals, the feed line, the stone's hour and board); live: a local server and two bots at the stone in the Void
  room growled the Interceptor Snarl 3 s apart: both heard both growls, the second came back marked a duet, and both got
  the feed's "growled the Interceptor Snarl in duet (100 %)"; a client in the Void (`screenshot.gd --net-url=… --view=growl_stone`)
  got both, and its stone's board showed the duet with the chain's names (short wallets: the test keys own no LAU). Shots: void `--view=growl_stone --growl-stone[=panel]`
  (PREVIEW: made-up bears, labelled).

## 162. Nym on the plaza (2026-12-12, WP 26.8)

- **The sign** (`NymSign`, Core-relative `AT` (−22, 44): the Ssang rig's mirror, the vehicle pad between them, facing the
  Heart): two posts and a beam of six tiles; the round's letters lit in the middle (`tile_text`: one "—" while unread or
  refused, never a guess), a bar of the blocks left under them, the round's block and "≈ N min left"; beside it a slate,
  the board (`board_lines`: the round's last six answers with the libStrings' own CheckAcronym verdict ✓ / ✗ / "—", the
  first ✓ "FIRST"; "—" until the room's lines are read back to the round's start; "None yet" once they are). A new answer
  flashes the tiles. Everything is territory state (letters read AT the round's block; answers are this QING's room lines):
  the same for every viewer.
- **One read for both** (`NymRead.board_now(feed, known)`: head → round → letters (only for a new round) → answers from the
  room feed → referee in one Multicall3 → covered): the panel and the sign agree. The sign reads every 12 s, only when the
  town's room feed is the open one (`ChatFeed.current.qing`).
- **Answering:** the spot "nym_sign" (3 m before the sign, reach 6 m) opens the Nym panel; `NymLayer` (a CanvasLayer with
  `closed(score)`, which `NymPanel.open_for` now makes) lets HerGameSpots hold the player while it is open. The answer is a
  room line as before (`/nym <phrase>` anywhere with a room). The console's Go walks to the sign; the compass shows NYM.
- **Checked:** `tests/test_nym_sign.gd` (the tiles, the board's lines, a round drawn and a new answer's flash, the layer's
  signal). Live render: the sign read round 28,285,740's letters BOFY from the chain. Shots `--view=nym
  [--nym-sign=preview]` (PREVIEW rows labelled).

## 163. The Bars Duel seated (2026-12-12, WP 26.9)

- **The seat** (`BarsSeat`, beside `CardSeat` in `GamesPlace`): the Bars Duel at the arcade's card table in first person,
  through TableSeat's glide to `CardTable3D.seat_eye`. The two cards are `BarCardFace` drawn into SubViewports (one a card,
  `UPDATE_ONCE` on each change) on quads that stand on little easels in front of YOUR seat, facing you (`card_xf`): yours
  left, the other right; each machine draws its own view (watching: player 0's seat). The plates are RAVEN and EAGLE
  (`CardTable3D.set_button_words`, back to HIT / STAND on standing up); the seat plates carry each name with "♥♥♡ · 2 rounds"
  (`lives_line`); the dealer's sign the block that drew the last card; a round's result is called out over the reveal
  (`BarsMatch.round_text`, `REVEAL_S`). `face_for` is the overlay's rule: a drawn card is face up; the other waits for the
  block after the pick.
- **Modes:** play (your duel here over the game server: the move "pick", free), watch (NetWatch; the hit key is the line),
  practice (your deck from Session's bars at `bars_block` against Dysnomia's from the development snapshot, as the Bars
  Duel cabinet's; dealt and drawn from the first block mined after the deal or pick, read from the chain (`_block_after`);
  the house picks its own card's longer tower (`house_pick`); no deck read or no head = "—", no cards; nothing posted).
- **Getting there:** at the card table Use is still Twenty-One, unless your Bars Duel is live here (then the seat); Enter
  (`arcade_start`, free at the table; seated it is EAGLE) sits you down for the Bars Duel; an invite's arrival, a watch and the
  console's Go all sit you down. `/deck` keeps the overlay's deck page (and the overlay is the fallback where a place has no
  card table).
- **Checked:** `tests/test_bars_seat.gd` (what each card shows before the deal, at a pick and at the reveal; the house's pick;
  the lives line; both easels turned to the viewer, yours left; the plates' words). Shots: arcade `--seat=bars
  --seat-phase=seated|reveal --session=0x…` (practice, real bars and blocks: with 0x18f6…3111 a reveal of Gibson 6/8 vs
  minefulness 4/3, block 28,286,135).
- **Checked live** (a local server, `net_bot.gd --invite=… --game=bars --play`, `screenshot.gd --invite=bars`): the client
  walked in and sat at the card table in the live duel (play mode); the deal read both decks at block 28,286,201: the test
  keys hold no bars, so "no contest" on both machines, agreed by the server (a push). A duel with real decks needs players
  with bars (the practice shot above draws real ones). A tool script may not name `BarsSeat` (it uses autoloads): call it
  through the instance.

## 164. Ghost partners (2026-12-12, WP 27.1)

- **Why:** measured 2026-12-12 06:03 UTC, the public game server had 0 players online. The three games two players play
  TOGETHER (the engine house: driver + stoker; the MONIAC deck: income + return; the Court's dance floor: left + right lanes)
  could only be played with an invite to a wallet you know. A ghost is one player's half of a finished run, kept by the game
  server: a later player plays the other half live against it, from the same seed. It plays what it played and does not see
  you (a recording, said so on the choice and the badge). Ours: the keeping, the ghosts, the words. The games are as before.
- **Why it works:** those runs are deterministic. One run = its seed (the match id, `seed_of`) + both players' keys a step
  (`SsangLockstep.bits`, 0…31). `GhostBook.replay(game, seed, variant, keys0, keys1)` plays both halves headless (player
  −1) and returns the "final" arguments [score, steps, input digest, stars]. A half shorter than the run goes on with no keys
  (`pad`), alike everywhere. Measured: the server's replay ends exactly where the two live machines ended, for all three
  games (`tests/test_ghost_partners.gd`); a replay costs 18 ms (engine), 52 ms (MONIAC), 137 ms (dance).
- **The variant:** the engine house's engine (`EngineSim.engine_for(yi)`, the territory's) and the dance's EDO-22 step
  (`GhostBook.dance_variant(edo)`: unread = 5, as BearDance plays it) change the run; the MONIAC has none (0). Live runs send
  a new move, "variant" [v] (`InviteBook` ops of engine2/moniac2/dance2; NetMatch keeps `variants`), only to a server that
  lists the feature `"ghost"` (an older server strikes an unknown move). Ghosts are offered per (game, variant): a ghost of
  another engine is never offered at this house.
- **Keys as text:** one `SsangLockstep.DIGITS` character a step, run-length coded: a run of 2+ carries its length in capitals,
  base 26 (A = 0): "0BA" = 26 steps of no key. A half: 4–300 characters measured (`KEYS_MAX` 9,000, `MAX_STEPS` 9,000 =
  150 s). `decode` refuses junk, counts of one, four capitals, a key in the first `DELAY` steps (nobody could have pressed it).
- **Where halves come from:** (1) a live run for two both machines agreed on: the server already keeps both players' keys for
  spectators (`NetSsang.keep`); `_ghosts_from_pair` reads the log's equal "final" and "variant" moves, replays the keys and
  keeps both halves only if its replay equals the agreed end (no variant from both = older clients = nothing kept, logged);
  (2) a run with a ghost (`C_GHOST_RUN`): the player's half, the ghost's id and the machine's end; the server replays and
  keeps the new half only if its replay equals that end (never the machine's word). Signed-in players only (a guest's run is
  answered "Sign in…"); one handed in every 20 s a connection.
- **Kept** (`GhostBook`, `ghosts.json` in the server's data dir, saved with the boards): per (game, variant, role) the 5 best
  (one a wallet) and the 5 newest; 1,200 in all. Offered: the 3 best + 2 newest a role. `plays` counts plays with a half.
- **At the places** (`GhostPartner.choose`): Use at the engine house's throttle stand (`territory_v2._engine_stand`), the
  MONIAC deck (`void_place.use_moniac`) and the dance floor (`use_dance`, the Court's desk too) asks the server (≤ 2.5 s);
  with halves kept, a `TicketChoice` (Alone · practice, then "Stoke with X's ghost · 7,577 mJ ★★★ · 7 min ago" and where it
  came from); with none, no server or a tool run, practice at once as before. A pick fetches the keys (`C_GHOST_GET`) and the
  place's play (`EngineRoomPlay`/`MoniacRoomPlay`/`DanceFloorPlay` with `ghost`) runs `GhostBook.ghost_run`: the ghost's whole
  half is the other player's bits before the start, so nothing ever waits. At the end `GhostPartner.hand_in` sends your half;
  the strip says the server's word ("replayed by the game server ✓ · your half is kept (#3 among the best here)").
- **Names:** the chain's for the wallet (`Net.names`) for the ghost and the one it played with (`with_n`), never the
  server's claimed names. The feed's "ghost" event (signed-in): "Cy played the engine house with your ghost: 7,577 mJ"
  (`NetTg` has its words, but the kind is not in `NetTg.MOMENT_KINDS`: the Telegram digest doesn't post it). `HerGameSpots.open_spot` now accepts a spot that returns null (it asked first and shows its run later).
- **Not in it:** the Dust Arena (a duel whose parents are two of the Void board's chain lines and whose sides come from a block
  hash): its ghosts would have to carry those; Ssang for two (its ladder counts live matches only).
- **Checked:** `tests/test_ghost_partners.gd` (8: the codec, refused halves, the replay = the run ×3, a run with a ghost and a
  short ghost, the book's keeping, clean_ghost, messages, the variant move); `tools/net_selftest.gd` (205 checks: list, fetch,
  a claimed end refused and nothing kept, the run kept, `plays`, the feed, a guest refused). Live (a local server): two bots
  played the engine house for two (engine 6), the server kept both halves ("kept true rank 1" ×2); a third bot played the
  stoker against Ann's half: the server's replay agreed ([7577, 3600, 1305, 3]) and kept its half; the feed told the others.
  The game client (`screenshot.gd --view=engine_room --ghost-shot=choice|play --net-url=… --net-key=… --session=…`) showed the
  choice (four halves) and played the stoker with a ghost; the server kept its half at #3.

## 165. Records for two, each season (2026-12-12, WP 27.2)

- **What:** the best result two players made TOGETHER at the engine house, the MONIAC deck and the Court's dance floor,
  per game and variant (the engine; the dance's EDO-22 step, i.e. its tempo; the MONIAC 0), per season, two tables: pairs
  who played live, and a live player with a ghost (WP 27.1). One row a pair (two different wallets, either order): its best.
  Ten a table; six seasons kept. Ours: the boards and the seasons' cut; nothing on chain, nothing awarded.
- **Only what the server's replay reached:** a live run counts when both machines agreed and the server's replay of the keys
  it kept (the WP 27.1 path, `_ghosts_from_pair`) ends there; a run with a ghost when the server's replay of the two halves
  equals the machine's end. So a record needs clients that send the "variant" move.
- **The season** (`GameServer.season_now`) = `Season.index` of the head block the server read itself (WeatherLog polls it
  every 20 s; the public server reads the chain). No head read (a test server, the node down) = no season = nothing kept,
  logged. A run near a season's end counts where the server's head was: its word, said so.
- **Boards** (`PairRecords`, `pair_records.json`): `pair:<game>.<v>:<season>` over `C_LB_TOP` (the S_LB answer carries
  `live`, `ghost` and `now` = the server's season); `PairRecords.clean_answer` on the client. A new #1 (another pair, or the
  leaders bettering themselves) is the feed event "pair_record" ("You and Bea set this season's best at the engine house:
  7,352 mJ"; with a ghost: "Cy and your ghost set this season's best with a ghost at …"; not in Telegram's MOMENT_KINDS).
  `S_GHOST_RUN` carries the run's `season`, `season_rank` and `board`. Feature `"pairs"` (beside "ghost").
- **In the places** (`PairBoard`, a framed board of Label3D, the chain's names via `Net.names`): the engine house's back
  wall right of the sight glass, under the work board (its engine's name); the Void beside the dance floor, left of the
  bears (the song's tempo); the MONIAC's deck, front right. Read on arrival, a minute apart while in view, and 1.5 s after
  a run there ends (group "pair_board", `refresh_soon`). States said: "reading the game server…", "—  offline: …", "—  this
  game server keeps no records for two yet", "none yet this season". The client's season is `Season.index(Chain.head_block)`.
  The ghost choice adds "This season's best with a ghost here: …" (or "Nobody has set … yet"); a ghost run's end line adds
  "#N this season with a ghost (a new best)".
- **Not in it:** the dust arena (a duel) and growl duets (not a score); the site's `/api/game-live` doesn't ask for these
  boards yet (entropy-ai-pulse unchanged: the pulse node can ask `C_LB_TOP` for a `pair:` board as it asks the ladder's).
- **Checked:** `tests/test_pair_records.gd` (5: ids, one row a pair and the best kept, a new #1, the tables apart, top ten,
  old seasons, kept across a restart, the client's cleaning, the board's words); `tools/net_selftest.gd` (209 checks: a ghost
  run is #1 on its season's ghost table, `C_LB_TOP` serves it, the feed's new #1, no head = nothing kept). Live (a local
  server reading the chain head, season 282): two bot pairs (engine house, engine 6; dance floor, EDO step 13) each set
  #1 on their live table; a third bot's run with Ann's ghost set the engine's ghost table; every bot saw the three feed lines;
  renders of the three places with `--pair-boards` showed each board reading the server ("none yet this season" on the
  MONIAC's). Shots: `screenshot.gd -- --scene=… --view=engine_room | --dance=play | --moniac=play --net-url=… --net-key=…
  --session=… --pair-boards`.

## 166. The open seat (2026-12-12, WP 27.3)

- **What:** at a game for two with no live game in this QING, a signed-in player can wait for a partner; anyone in the town
  sees it; when a second player joins the wait, the game opens for both. Before this, the table's line (NetWatch, WP 15.5)
  moved only when a game there ended, so two strangers at a free table never met. All of it is ours; nothing on chain.
- **The rule** (`NetWatch.pair_free`, `table_free`): the line at (QING, game) with no live match there pairs its first two:
  the server makes an ordinary invite (InviteBook.create, no stake) from the first to the second, takes both out of the line
  and tells each (`S_WATCH paired {room, game, with, invite, role: from|to}`). The joiner's game accepts it (`Invites`
  `_joined_open`: you asked to play there; a bot's `--accept` does the same); a pairing you didn't ask for (never, today) would
  stay yours to accept. Then the normal match flow takes both to the table (`go_to_table`). A table's game ending with
  nobody next for the winner pairs two still waiting (`_table_free`).
- **Who waits, everywhere in the town:** `NetWatch.open_rows` (waiters at tables with no live game; at a busy table it is
  the next line, as before) goes to every connection in the QING's rooms (`_open_tell`: on a wait, a stop, a pairing, a
  match opening or ending, a waiter going offline past the grace or to another QING) and with every "tables" answer; the
  joiner of a room gets it at once. `Invites.open_seats` → `open_changed`. Names shown are the chain's (`Invites.name_of`).
- **Leaving:** "/wait stop", the choice's "Stop waiting…", offline past `NetEvents.OFFLINE_GRACE_S`, or joining a room of
  another QING (`leave_other_rooms`). Walking about the town keeps your place.
- **Where you see it:** the engine house's throttle stand, the MONIAC deck and the dance floor: Use opens "ALONE OR FOR TWO?"
  (`GhostPartner.choose`, asking the server afresh first, ≤ 1 s): Alone · practice; "Wait here for a partner" / "Join Ann,
  who waits for a partner here" / "Stop waiting…"; then any ghosts. `OpenSeatMark` (a lit ring and a line: "Ann waits for
  a partner · Use: join them", "You wait for a partner here") inside the engine house's door, at the second dancer's place
  on the floor, on the MONIAC deck. Every game for two (pool, cards, bars, ssang, dust, engine, moniac, dance): `/wait` (who
  waits here), `/wait <game>`, `/wait stop` (`ChatFeed.run_wait`, `NetWatch.game_of_word`); the arcade's table prompts add
  "· Ann waits for a partner: /wait pool" (`GamesPlace.open_hint`). Feature `"open_seat"` (beside "watch").
- **Not in it:** marks at the arcade's tables, the Ssang rig and the dust arena (their prompts and `/wait` say it); counts for
  other towns (27.4).
- **Checked:** `tests/test_open_seat.gd` (4: the first two paired in order, a third waits on; free tables and open rows,
  a busy table's line is no open seat, each QING its own, leaving for another QING; the messages and words; the mark's line);
  `tools/net_selftest.gd` (219: B hears A wait, a guest sees it but can't wait, B joins → paired from/to, an ordinary
  invite A → B with no stake, nobody waits after). Live (a local server, bots `--wait=engine2 --play` and `--wait=engine2
  --accept --play`): paired, accepted, both drove the engine run and the server agreed it; renders of the engine house's choice
  ("Join 0x7e5f…5bdf, who waits for a partner here") and the dance floor's mark for a bot waiting there. In a `-s` tool run
  the client joins no room, so the shot asks "tables" (`--pair-boards`, `--ghost-shot`) to hear the open seats.

## 167. WORLD: either launch path (2026-12-12, WP 14.7)

Source: entropy-ai-pulse branch `claude/world-launch-kit` (a80c520, 12 Dec 2026, not merged): `contracts/world-launch/`
(README, fixed sources, simulations against live state with `eth_simulateV1`, a browser deploy page) and
`docs/dysnomia-game/WORLD_LAUNCH_REVIEW.md` §1a–1d. Nothing in it was sent to the chain. What the game takes from it:
- **Maria will not launch the official contracts** (said in person, 2026-12-11, per the review). Only the Dysnomia
  deployer can (VITUS's and H2O's constructors call `CHAN.addOwner`, which needs a CHAN owner as `tx.origin`).
- **Her published WORLD and WAR revert on deploy, even from the deployer** (VITUS's and H2O's constructors call back into
  a WORLD/WAR that has no code yet), `Code` never records land (`_cauda`), `Faa` never stores its mark, and her GWAT never
  spawns. The kit fixes 21 bugs; some fixes (10, 15, 16, 18) are its design, not hers.
- **Two launchable versions:** her contracts fixed (`*_fixed.sol`, Type "WORLD", still the deployer's key; the kit's
  addresses for nonces 712/713/714: WORLD `0x61df…d0b7`, WAR `0xa571…1384`, GWAT `0xff22…b778`, the same as this game's
  `deployer_creates.json`), and the kit's own copy (`*_entropy.sol`: "Entropy World" eWORLD/eVITUS/eWAR/eH2O/eGWAT, Type
  "EWORLD"/"EWAR", any wallet deploys it on the live CHEON/META/MAP; ~13.5M gas). In both, VITUS and H2O are minted to
  the player's WALLET (`tx.origin`), not the YUE. Land credit (`_creators`, read by `Buzz`) is keyed by the YUE in the fixed
  official copy and by the WALLET in ours. Maria's published code mints to the YUE.
- **What changed in the game (`WorldFlavour`):** a take or raid is proven by a mint to your wallet or YUE (Maria's) / your
  wallet (Entropy); the board reads `Buzz` under your YUE / wallet; the purse adds wallet + YUE / reads the wallet. World
  watch reads every WORLD's `Type()`; with no WORLD from the deployer it reads the pin `assets/data/world_launch.json`
  (shipped empty) and believes each pinned contract only if `keccak256(eth_getCode)` equals the kit build's `runtimeHash`
  (`WorldFlavour.ENTROPY_RUNTIME`, from `deploy/artifacts.js`, built 2026-12-12T20:49:23Z) AND it is wired (eWORLD to
  CHEON/META/MAP and naming itself EWORLD, eWAR's `World()`, eGWAT's `War()`). The headline and the war table's badge say
  "ENTROPY WORLD … not Maria's". The claims index starts at the pin's block. Checked against the real build: a read-only
  `eth_simulateV1` of the eWORLD deploy on live state (4,408,164 gas) returned 10,790 bytes of runtime (the kit's
  `runtimeBytes`), which `WorldFlavour.code_ok("WORLD", …)` accepts and refuses with one byte changed.
- **Ladder positions count from 1.** Maria's `Tail` reads `_creation[lat][Position − 1]` (position 0 underflows, Panic
  0x11; the kit returns 0 there). The game read `Tail(QING, 0 … 31)` and aimed `Faa` at index 0: now `Tail(QING, 1 … 32)`,
  `WorldCells.ladder[i]` = position i + 1, the war table raids `_raid_pos + 1` and names it so, `WorldRules.tail` is 1-based.
- **WORLD's axes:** `WORLD.Code` reads `HECKE.Compliment`'s pair as (Latitude, Longitude), but HECKE names it (Longitude,
  Latitude): WORLD's Latitude is MAP's longitude (not fixed in the kit; a question for Maria). The war board draws WORLD's
  own cells around the centre `LaunchSmoke.centre_args` gives, so nothing in the game mixes the two grids.
- **Facts for play, from the kit's simulations:** a GWAT spawn needs the parent QING to have ≥ 777 tokens of supply (283 of
  374 live QINGs on 12 Dec); land credit (`Deimos` from `META.Beat`) is often 0 (one player, 90 QINGs: 83 gave none); range
  (`Yeo`) at a QING came from holding that QING's token (one QING tested); `Distribute` pays by spending land credit.
- **Still by hand at launch:** the smoke (`tools/world_launch_smoke.gd`, now flavour-aware: it reads `Type()`, refuses an
  EWORLD that isn't the reviewed build, reads VITUS where it landed, credit under the flavour's coder, positions from 1),
  then `WorldRules.LAUNCH`. For Entropy World, also fill in `assets/data/world_launch.json` (addresses + creation block).
- **Launched (2026-12-13).** The owner deployed Entropy World from the kit's deploy page, with the fresh wallet
  `0x1fbe0eb70e174cad7b98ad0c1a120b6063e27e89` (4 transactions in all): eWORLD `0xa2f32e5f58c7e5f1a6f66ed043712da0c9dfaa9e`
  (block 28,293,607, 4,408,164 gas: the simulation's figure), eWAR `0xdcbd03ed473f296551e4249c861ef3b44a90775f` (…609),
  eGWAT `0xb3af83afc4dd9cb0ea20e0a3d36950d42b6c032e` (…611), `SetGwat` (…616, tx 0xaca376a4…6983); eVITUS
  `0x35514bed24eaa3c3b1dc4efdf481bd12aa6e296d`, eH2O `0x243b6f61d319c715f82f39e27ea7aff5a7a2b13d`. Checked on chain before
  pinning: each runtime's keccak256 = `ENTROPY_RUNTIME`; Type() EWORLD/EWAR/EGWAT; WORLD.Cheon/Meta/Map = the live CHEON/META/
  MAP; WORLD.Gwat = eGWAT; WAR.World, GWAT.War, eVITUS.World, eH2O.War/World all point back. Pinned in
  `assets/data/world_launch.json` (block 28,293,607). The smoke (wallet 0x18f6…3111 at Zürich QING, block 28,293,644):
  order swapped, push as-read (VITUS +14 to the WALLET), mark high-water, noop reverts → `WorldRules.LAUNCH`, so the war
  table is LIVE. Found by the real deploy: eWORLD's constructor mints 1 eVITUS to itself, so the claims index's first mint
  is the creation tx, whose `to` is null; `String(null)` errors in Godot 4, so `WorldClaims.take_row` reads fields through
  `_f` ("" for null). The roll's text names where VITUS lands (`mint_to`), the keep says per wallet for Entropy World.
- **Checked:** `tests/test_world_flavour.gd` (3), `tests/test_world_kit.gd` (wallet mints, both flavours, the summed purse),
  `tests/test_world_rules.gd` (positions from 1); the live smoke today: deployer nonce 712, nothing to smoke.

## 168. The land rush (2026-12-13, WP 28.1)

- **What it is (ours):** a board of who holds WORLD's land, so the first stake reads as a race. WORLD keeps no owner per
  cell, only a value (Bun) and credits (Buzz); "holds" = the last proven take on the cell (WorldClaims: a VITUS mint in a
  Code transaction, by block then position), the war table's king-of-the-hill rule over every QING. A cell = (QING, Code's
  two arguments, normalised by `WorldClaims.cell_key`). This season = takes in the index head's season (`Season.index`).
- **`LandRush`** (pure): `board(rows, head)` → players (cells, towns, since; most cells first, ties to the longest held,
  then the wallet), towns (cells, holders, top), takes, cells, season {index, takes, first (cells first claimed this
  season), takers}; `standing(board, wallet)`; plain lines for the front door, the war table and NOW.
- **`LandRushRead`**: `WorldClaims.refresh(world, VITUS, World.deployed_block())` then the board; cached 120 s, but a "not
  live" answer is never kept (the front door asks before World watch's first check; it also listens to `World.changed`).
- **Shown:** the front door's THE LAND RUSH under THE SEASON (only while WORLD is live; top 3 holders by chain name, top 3
  towns with Go, your standing) and the war table's "LAND RUSH ·" line (your standing over every QING). Nothing is awarded
  on chain; Entropy World is labelled the kit's copy. At launch (block 28,294,033): 0 takes, "the first take is still open".
- **Checked:** `tests/test_land_rush.gd` (3): the last take holds (a retake, the same block by index, normalised keys), ties
  and standings, the empty board; a front door render against the live chain.

## 169. The stake you can read (2026-12-13, WP 28.2)

- **Why:** most players' Code roll is exactly 1 (none of the QING's token on their LAU), so they can take only empty cells,
  and nothing said so before they paid gas. Ours.
- **`WorldStake.summary(cells, yeo, charge, ceiling, beat_ok)`** (pure): every cell in reach on the war board (±Yeo, at most
  the board's ±4; `WorldRules.reach_on_board`), each counted empty (value 0), now (≤ this block's roll) or ever (below the
  ceiling for a real roll; ≤ 1 for a roll fixed at 1), the easiest held cell and its share of blocks
  (`WorldRules.roll_share`, labelled our assumption); a missing or null cell is unread, never empty; Beat failing = nothing.
  Lines + fixes by kind: none (no Fomalhaute on the LAU), one (put this QING's token on the LAU; more Fomalhaute raises the
  ceiling), roll (Fomalhaute raises the ceiling; Hypobar is what a take banks).
- **Shown:** the war table's YOUR STAKE HERE under the sheet (`WarTable._fill_stake`), with the board's block. Live at Zürich
  QING (wallet 0x18f6…3111, block 28,294,066): reach past the board, roll fixed at 1, "only empty cells: 81 cells in reach".
- **Checked:** `tests/test_world_stake.gd` (3): a roll of 1, a real roll (now/ever/easiest/share), no roll, reach 0, reach past
  the board, unread and missing cells, Beat failing.

## 170. VITUS and H2O worth holding (2026-12-13, WP 28.3)

- **The supply (read on chain):** eVITUS and eH2O keep their whole supply in their own contracts (2,012,909,580 eVITUS and
  1,074 eH2O, minted to themselves at their deploys; eWORLD got 1 wei); the deployer holds none and has set no market rate
  (4 transactions in all), so nothing sells them. VITUS leaves only in a take (Dione: 14 and 50 wei in the first two), H2O
  only in a struck raid (≈ 0.38 and 0.45 eH2O in the first two), or a player passes theirs on. Holding them proves play,
  until the owner opens a market (then they are bought, and these rules read the same). Amounts are dust: rules read "any".
- **First play (2026-12-13):** the owner's wallet 0x18f6…3111 coded twice (blocks 28,294,095 and …128) and raided twice
  (…102 and …135); the land rush read "2 takes by 1 player, 2 cells claimed for the first time · enteh · 2 cells in 2 towns".
- **`WorldLoot`** (pure, ours): ranks Surveyor (VITUS in the wallet), Claimant (3+ cells held, `LandRush`), Landholder (land
  in 3+ towns), Dowser (H2O in the wallet); null = unread, never false; `line`; `vehicle(kind, f)` = the WORLD route:
  crawler ← a cell held in this town, hopper ← land in 3+ towns, skimmer ← H2O. **`WorldLootRead`**: both balances in one
  Multicall3 run at the head + the land rush's standing, cached 90 s per wallet; `cached(wallet, qing)` adds `land_here`.
- **Shown:** the identity card's `world` line (ranks + the next and how); `VehicleUnlocks.evaluate` opens the three by the
  WORLD route and, when locked, says "or WORLD land here" etc. (the garage signs keep their short rule text).
- **Checked:** `tests/test_world_loot.gd` (3): ranks and unread, the routes, VehicleUnlocks with and without WORLD facts; an
  identity card render (Surveyor · Dowser, matching the wallet's balances) and the front door's land rush on the live chain.

## 171. Keeps you can see (2026-12-13, WP 28.4)

- **The first keep:** "enteh's Illinois Coin GWAT" (骨ILLINOIS) `0x9b41a4087abedd55b77e255978b99c2cfd7e7053`, spawned by the owner's
  wallet through eGWAT.Gwat at block 28,294,138 (tx 0xd89c1560…3cc0): Type QING, GWAT() true, Asset() = Illinois Coin QING, Waat 14
  (so its place, HECKE.Compliment(14), projects to 23.634°, −180.000°), Entropy 66,243,847,698,460, max supply 19,789.
- **Why it was invisible:** eGWAT deploys keeps itself, so Maria's MAP (whose NewQing logs are the game's registry) never hears
  of them, and `WorldLattice.keeps` looked only in the registry. eGWAT emits the same event, `NewQing(Qing, Integrative, Waat)`
  (`Contracts.TOPIC_NEW_QING`, nothing indexed).
- **`KeepBook`** (pure): `from_logs(logs, gwat)` (the verified eGWAT only, oldest first; the parse inlined: the Registry autoload
  has no class_name), `believed(k, reads)` = GWAT() true AND Asset() = the parent the log names, `of_parent`, `of_spawner`,
  `records` (for `WorldLattice.keeps`, whose own name/symbol rule also takes the first keep), `line`.
- **`KeepRead`**: eGWAT's NewQing logs from the WORLD's creation block (`Chain.logs.scan`), then per new keep one Multicall3 run
  at the head (name, symbol, GWAT(), Asset(), HECKE.Compliment(Waat) → `Coords.project`) and its tx's sender (the spawner); a
  keep is read once; cached 120 s; "not live" never kept.
- **Shown:** the parent town's lattice stands the keep's bone pillars ("enteh's Illinois Coin GWAT · keep · GWAT() true", live
  render); the front door's THE KEEPS under the land rush (newest first, Go = the parent); bone rings on the Field's and the front
  door's globe at the keep's own place (`FieldGlobe.set_keeps`, redrawn on `World.changed`); the Keeper rank (`WorldLoot`).
- **Check:** `godot --headless --path . -s res://tools/live_world_goal.gd [-- --wallet=0x…]` prints the land rush, the keeps and a
  wallet's loot (it calls `World.check()`: autoloads do no network on their own). 2026-12-13, block 28,294,292: 3 takes, 3 cells in
  3 towns, all the owner's; 1 keep; ranks Surveyor · Claimant · Landholder · Dowser · Keeper.
- **Checked:** `tests/test_keep_book.gd` (2): logs from the verified eGWAT only, another emitter or event refused, believed only
  when the reads agree, the lattice's rule takes the record; `tests/test_world_loot.gd` (Keeper).

## 172. Claim land on the NOW line (2026-12-13, WP 28.5)

- **`WorldStake.goal_for(summary)`** (pure): "◆ Claim land: this block's roll takes N cells here" (a real roll that takes
  something now), else "◆ Claim land: N cells in reach still empty here" (a roll of 1 or real, empty cells in reach); nothing
  for a roll of 0, a failed Beat or an unread roll. The sub line says a Code runs a Su too, so the town rises with it.
- **`NowLine`**: kind "land" after the party's errand and BEFORE the town's rising, because every Code runs `CHEON.Su` first
  (WorldRules step 2): taking land is also raising the town. `ActTracker.set_land_goal` / `land_pressed` → the territory's
  `open_war_table`.
- **The read** (`territory_v2._show_land`, every `LAND_S` 90 s while WORLD is live and you have a YUE): this QING's board
  (`WorldCells.read`), `Moves.beat_preview` and `Moves.su_preview` from your wallet, your Fomalhaute on the LAU → `WorldStake`.
  Personal: your HUD only. Live at Zürich QING (block 28,294,391): "◆ Claim land: 80 cells in reach still empty here".
- **Checked:** `tests/test_clear_screen.gd` (land after the errand, before the rising and the act), `tests/test_world_stake.gd`
  (`goal_for` by kind); a HUD render on the live chain.

## 173. The fixes, one click away (2026-12-13, WP 28.6)

- **`WorldStake.actions(summary)`**: buttons under YOUR STAKE HERE: roll 1 → "Put this QING's token on your LAU…" + "More
  Fomalhaute on your LAU…"; roll 0 → Fomalhaute; a real roll → Fomalhaute; Beat failing (`beat_failed`) → "Fix the wagon…"
  (`WagonShopPanel.open_over`); an unread roll → none. Nothing is signed from the war table: the panel's Move signs.
- **The trap it guards:** Charge = modExp(QI, MAI, Fomalhaute on the LAU), QI = ⌊Eris held by the QING ÷ its Entropy⌋, MAI =
  ⌊its token on your LAU ÷ your entropy⌋ (§4). With the token on the LAU but QI 0 the roll is 0, worse than the 1 of no token.
  **`WorldStake.token_check(eris, entropy, wallet, lau, symbol)`** reads that before offering the move: QI 0 or unread → no
  panel, the reason in red; else the note (MAI rounds down: too little still rolls 1; none in the wallet: get some first).
  Live 2026-12-13 (block 28,294,420): Zürich qZů QI 37, Illinois qILLINOIS QI 26, q🐀👑 QI 350,454: all GO.
- **`HoldingsPanel.set_extra(token, name, wallet, lau, block)`**: one more token in "Where to keep it" (key `EXTRA`), its row
  from the opener's read at its block, moved by **`HoldingsMoves.plan_token`** (wallet ⇄ LAU only, never the one-way YUE; the
  same transfer / `LAU.Withdraw` and Transfer-log check as the five). After a move its balances read "—" until read again.
  Zürich's own token is qZů, one of the five: the panel opens on "qzu" with the 3e13-wei reach warning.
- **Check:** `tools/live_world_goal.gd -- --wallet=0x… --qing=0x…[,…]` prints each QING's token check. **Tests:**
  `tests/test_stake_fixes.gd` (4).


## 174. Land changing hands (2026-12-13, WP 29.1)

- **Why (ours):** Phase 28 made WORLD a board; nothing told a player when land moved. A loss you hear about is the
  strongest reason to come back. Maria's files hold no contest: this framing is ours, over chain facts only.
- **`LandWatch`** (pure): `events(rows, since, wallet)` over `WorldClaims.rows()` (every proven take: a VITUS mint in a Code
  transaction), oldest first, each with the holder before it (the land rush's rule: the last proven take on the cell) and
  a kind for the watching wallet: first / retake / lost (yours taken) / won (you took someone's) / mine (your first claim) /
  again (you banked more on your own). A cursor is the newest take's {block, index}; `since {}` (never looked) = nothing is
  news, as the away card's first visit. A long absence keeps the newest `MAX_EVENTS` (24). `held`, `holder_of`, `line`,
  `offset_text` ("(+1, −2)"), `losses`.
- **The poller** (`Alerts.land_poll`, every `LAND_S` 60 s while WORLD is live, the first ~15 s in, and `land_poll_soon` 6 s
  after your own take from the war table): `WorldClaims.refresh` (now one at a time: the land rush and the watch share the
  index), events since this wallet's cursor (kept in `user://land_watch.cfg`, never by a tool run or a `--session=` view), so a
  loss while the game was closed alerts at the next launch. Each take → the activity feed (local kind "land", ✓ VITUS mint +
  block), each loss → Alerts kind "land" ("LAND LOST", switch in Notifications), `land_events` for the town;
  `LandRushRead.invalidate()` so boards rebuild. `Alerts.land_offset(qing, lat, lon)` = the board offset at that QING.
- **Live** (block 28,294,958): the owner's 4 takes read as "[mine] You claimed cell (0, 0) at Zürich QING, the first to hold
  it (VITUS mint, block 28,294,095)" and three more (Illinois Coin, RatKing, TehSunFlowrScioety): every take so far is at a
  centre cell, the only cell a reach of ±0 covers.

## 175. Win it back (2026-12-13, WP 29.2)

- **The button:** `NoteAction` kind "land": "Win it back" (or "… at <town>") → `Alerts.go({to: "war", qing, lat, lon})` →
  warp if needed → `territory_v2.open_war_table(cell)` → `CoreActions.open_war(cell)` → `WarTable.focus_args(lat, lon)` (the
  board offset from the territory's centre words; off the 9 × 9 board = the pick unchanged) or `focus_cell(di, dj)`. Nothing
  is signed: the war table's Code is the player's.
- **The war table** names the picked cell's holder ("HELD BY enteh · the last take, block …", "YOU" for yours), and after a
  take of yours asks the watch to look again.
- **In the town** (`territory_v2._on_land_events`): a take in this QING flares at its cell (`WorldLattice.flare`: a line of
  light 60 m up with a faint sheath, a ring running out over the lattice, the cell's square lit, the words rising over
  everything for 9 s: red "TAKEN FROM YOU", gold for yours and first claims, ice for others'; `flare_words`), a ticker line,
  the cue "take" for yours, and the lattice re-read. Shot: `--view=lattice --world-board --land-flare=<kind>[:di,dj]` (PREVIEW).

## 176. Stand on a cell (2026-12-13, WP 29.3)

- `WorldLattice.cell_near(local)`: within `STAND_R` (1.25 m) of a held cell's pillar (a value > 0 read from WORLD); empty or
  unread cells offer nothing (the plinth covers those). The territory's zone "cell:di,dj" after the guardians; the prompt
  (`cell_words`): "WORLD cell (+1, −2) · held by enteh · 66 banked · the war table: contest it" ("your WORLD cell … bank more"
  for yours); Use opens the war table on that cell. The Heart's Beat keeps the centre (zone order), so the centre cell's
  pillar is reached from the plinth.
- The plinth's Use opens the war table itself once WORLD is live (its prompt no longer says "latent until deployed").
- **Checked:** `tests/test_land_watch.gd` (8): the first look, every kind, a long absence, held/holder, the words, the alert and
  its button, the feed line, standing on a cell; `tools/live_world_goal.gd -- --wallet=0x…` prints the land watch; renders of a
  lost and a retaken cell's flare.

## 177. The seat (2026-12-13, WP 29.4)

- **What (ours, over a chain fact):** a town's seat is its centre cell, the one cell every reach covers (±Yeo ≥ 0), so
  anyone ready for WORLD can contest it there. Every take on chain so far (4 by block 28,294,958) is a seat. Its holder is
  the last proven take on the centre (WorldCells.captures at "0,0").
- **Shown:** a slowly turning crown over the Heart (`WorldLattice._build_seat`/`show_seat`, `SEAT_Y` 14.2 m, gold emission
  kept at 0.9: at 2.6 it bloomed into a white blob under lavapipe), its words (`seat_words`): "SEAT OF ZÜRICH QING / held by
  enteh · since block 28,294,095 / 66 banked", "YOURS", or "empty: the first Code here takes it" (dim). An unread board hides
  it. The land rush counts seats: `LandRush.board(rows, head, centres)` (`centre_key` from the registry's words, the
  LAUNCH order), players' `seats`, towns' `seat`; `player_line` adds "· ♛ N seats" (front door, war table).
- **Checked:** `tests/test_land_watch.gd` (seats, seat words); render `--view=core --world-board` (PREVIEW holder).

## 178. Raids you can see, and batches read (2026-12-13, WP 29.5–29.6)

- **A bug in Phase 28's index, found by reading the chain:** players batch their moves through Multicall3 `aggregate3`
  (`0x82ad56cb`). The owner's first 26 takes include 22 in three batches (blocks 28,294,640/641/643: 9 + 9 + 4 Codes) and 10 of
  12 struck raids in one (block 28,294,723). `WorldClaims` kept only transactions sent to WORLD itself, so the land rush read
  "4 takes, 4 cells" where the chain holds 26. Now `WorldClaims.calls_to(tx, target, selector)` reads a direct call or the
  calls inside a batch (`Multicall.decode_calls`, canonical encodings only), and `mints(receipt, token)` lists the mints in
  log order; `take_rows` pairs the i-th Code with the i-th VITUS mint only when every Code minted (in each real batch the
  counts match: one Su mint, one transfer, one VITUS mint per Code). A batch where some Codes took nothing proves none of
  them: which one missed is unknown, and the index never guesses. A row's `index` = the tx's position × 1,000 + its call's
  place (ordering only). Live (block 28,295,085): "26 takes, 26 cells … 26 cells in 16 towns · ♛ 15 seats"; 12 struck raids.
- **`RaidLog`** (WP 29.6): the same for WAR: H2O's mint logs → `raid_rows` (direct Faa with a mint, or a batch of Faa with as
  many mints) → {tx, block, index, wallet, qing, pos (the ladder place, from 1), h2o}; `since(rows, cursor)`, `line`. A dry
  raid mints nothing and is no news. `Alerts._raid_poll` (with the land poll; one cursor in `user://land_watch.cfg` "raid":
  a raid takes nothing from anyone, so it never alerts) → the feed (local kind "raid", ice blue) and `raid_events` → the
  town: water bursts from the WORLD plinth (`WorldLattice.geyser`, `geyser_words` "STRUCK · PLACE 1 / ENTEH +0.45 H2O"),
  the cue "raid". Shot `--view=lattice --world-board --raid-geyser`.
- **The seat on the NOW line** (WP 29.5): `WorldStake.seat_goal(centre, holder, kind, charge, town)` before `goal_for`:
  "◆ Take the seat of Zürich QING: it is empty" (any roll), "◆ Take the seat of Z from enteh: this block's roll beats it"
  (held by someone else, roll ≥ its value); yours, unread or out of this block's roll: nothing (the old land goal speaks).
- **Checked:** `tests/test_raid_log.gd` (4: a struck raid, not a raid, cursors and words, batches of raids and of takes),
  `tests/test_land_watch.gd` (the seat goal); `tools/live_world_goal.gd` prints the struck raids.

## 179. Visit a keep (2026-12-13, WP 30.1)

- **What a keep is, read on chain** (enteh's Illinois Coin GWAT `0x9b41…7053`, from its spawner's wallet, 2026-12-13): a QING
  with every field a MAP QING has (name, symbol 骨ILLINOIS, Entropy 66,243,847,698,460, Asset() = its parent town, GWAT() true,
  Waat 14, CoverCharge 0, BouncerDivisor 32). **A direct `CHEON.Su(keep)` from the wallet reverts** (no reason), so a stoke does
  too. **But `WORLD.Code` and `WAR.Faa` run there:** three of the owner's batched Codes at block 28,294,640 targeted the keep and
  each minted VITUS (its seat holds 182), a Code at its centre simulates fine now, and `Faa(keep, 1)` returns like the parent's.
  So a Code's own Su goes through where a plain one does not (why is not read; CHEON's source would say). A keep is WORLD land,
  taken and raided from the war table; its bars grow only through a Code. (A first draft of this WP blocked Code at keeps on
  the plain Su's revert: wrong, caught by its own render showing a held seat.)
- **The registry** (`Registry.add_keep`/`is_keep`/`keeps`): `KeepRead` now also reads Entropy, CoverCharge and BouncerDivisor and
  hands each believed keep's `KeepBook.registry_record` (keep: true, keep_of: the parent, creator: the spawner, the Compliment
  words as the registry keeps them) to the Registry. `get_territory` falls back to keeps, so `Warp.to`, `Travel.go` and the town
  scene open one; `all()`/`count()`/`search()`/`has_territory` stay MAP's (the Field, the season and the towns' lists).
- **At a keep:** the Su and stoke panels say `KeepBook.SU_REVERTS`; the play loop offers no acts or rising goals; the Heart's sign
  says "A KEEP · WORLD land: its bars grow only through a Code"; the arrival ticker (`visit_line`) names the keep, its spawner,
  its town and block and "/go back" (`RoomVerbs` go noun "back" → the parent). The war table simulates the Code itself at the
  picked cell (`_sim_keep_code`: eth_call from the wallet, nothing sent; `KeepBook.code_sim_words` run / reverts / "—" for a
  failed read) and gates the Code button on it; YOUR STAKE HERE says the plain Su and Beat revert, so reach and roll are unread.
- **The doors:** the front door's THE KEEPS rows say Visit (the keep itself; the parent when it is not read yet); in the parent town
  the keep's bone pillars prompt "visit the keep" (`WorldLattice.keep_near`, zone "keep"). Tools: `boot_territory.gd` and
  `screenshot.gd` take a keep's address (they read the keeps first).
- **Checked:** `tests/test_keep_visit.gd` (4); `boot_territory.gd -- --qing=0x9b41…7053` (card "ENTEH'S ILLINOIS COIN GWAT · VELELLA ·
  STOCK", no script errors); renders of the keep's town (its 骨 banners, polar ice at 23.6°, the seat held by enteh) and its war
  table ("A Code at cell (0, 0), simulated from your wallet at block 28,296,779: it runs").

## 180. The land crown (2026-12-13, WP 30.2)

- **What (ours):** when a season (100,000 blocks, `Season`) closes, whoever holds the most land at its last block wears its land
  crown. Land taken in earlier seasons counts while it is still held. Nothing is awarded on chain. The first season with land,
  282 (Entropy World launched at block 28,293,607), closes at block 28,300,000.
- **`LandRush.crowns(rows, head, centres)`** (pure): for each season from the first take's to the one before `head`'s, the board
  of every take before the next season's first block → its leader {season, wallet, cells, towns, seats, takes}; `crowns_of`,
  `closing_line` ("season 282 closes in 3,200 blocks (block 28,300,000): who holds the most land then wears its land crown"),
  `crown_line` ("♛ season 282 · enteh · 26 cells in 16 towns"). `LandRushRead` adds `crowns`.
- **Shown:** the front door's THE LAND RUSH (the closing line in gold, the last crowns); the rank "Land-crowned" (`WorldLoot`,
  `WorldLootRead.crowns`); when a season closes, `Alerts._crown_poll` (with the land poll; the last announced season in
  `user://land_watch.cfg` "crown", the first look only remembers) → the feed (local kind "land_crown") and `land_crowned` → the
  town's ticker, and the winner's own HUD celebrates ("YOU WEAR THE LAND CROWN", the cue "rising").
- **Checked:** `tests/test_land_watch.gd` (the land crown: not yet closed, two seasons, land carried over, words, the rank, the
  feed line), `tests/test_world_loot.gd` (six ranks); a front door render on the live chain ("26 cells in 16 towns · ♛ 16 seats":
  the keep's seat counts since 30.1 gave the keep registry words).

## 181. Raid records (2026-12-13, WP 30.3)

- **The mark is readable in Entropy World:** eWAR (the launch kit's `war_entropy.sol`, CHANGE 4) stores the winning roll per
  (QING, ladder place) in `_taan` and exposes `Taan(address,uint256)` (selector `0xb86bf4fd`, added to `Contracts.SELECTORS`,
  `tests/golden/selectors.json` and gen.js). A raid strikes only when its roll is ABOVE the mark (`Waat > _taan`), then raises the
  mark to it. Maria's WAR never wrote the mark, so this reads only for Entropy World (`World.flavour`).
- **Your roll is readable too:** `Faa` returns its roll (`Waat = modExp(Phoebe, Charge, Meridians(89))`, Phoebe and Charge from
  `RING.Eta()` by tx.origin), so an eth_call from your wallet is this block's roll, nothing sent. Read 2026-12-13 for the owner's
  wallet: 14 at every place of both QINGs tried (Illinois Coin and its keep), and the owner's first raid at Illinois Coin's place 1
  set the mark to 14, so that place now runs dry for them until their roll changes. The roll looks like a wallet's, not a place's.
- **`RaidLog.holder(rows, qing, pos)`** (the latest strike there holds the record), **`verdict(roll, mark)`** (strike / dry / ""
  unread), **`record_line`** (short: the war table's right column must fit 1280×720): "PLACE 1 · mark 14 (you, block 28,294,135) ·
  your roll at block 28,296,952: 14 → dry: it must be above the mark". The war table reads the aimed place's mark, your simulated
  roll and the record holder (`_read_raid`, again on ›); the generic raid sentence folds away when the record shows.
- **Checked:** `tests/test_raid_log.gd` (raid records); a render of the war table at Illinois Coin QING from the owner's wallet.

## 182. The indexes kept, and never read half-way (2026-12-13, WP 30.4)

- **What happened:** a second player ("⽍", wallet `0xde4f…1f69`) made about 250 takes at Zürich QING in the last blocks of
  season 282 (their LAU `0xd83e…81b6`): at block 28,300,143 the index held 279 takes and 189 cells, they held 167 cells there
  (and its seat) and won the season's land crown; the owner's land fell from 26 cells to 22 (15 seats to 14).
- **The bug it showed:** `WorldClaims` reads at most `MAX_TX_READS` (120) transactions a pass, oldest first, and started from
  nothing on every launch. A fresh game needed three passes to read 279 takes, and meanwhile the land watch would have
  announced old takes as news, and `LandRush.crowns` would have named a season's winner from a partial read.
- **The fixes:** `IndexCache` keeps each index on disk (`user://cache/index/world_claims.json`, `raid_log.json`: version, the
  contracts' key, scanned_to, rows, pending; another key or version is ignored, never merged; JSON's floats made ints again).
  Measured: a cold read of all 279 takes took 143 s; the next launch 11 s with the same board. While an index is partial,
  `Alerts.land_poll` and `_raid_poll` announce nothing and name no crown, and the next pass comes in ~4 s;
  `LandRushRead` returns no crowns from a partial read and reads a partial board again in ~10 s.
- **Checked:** `tests/test_index_cache.gd` (2); two timed runs of `tools/live_world_goal.gd`, which now reads the whole index
  before printing and prints the closed seasons' crowns.

## 183. Claim ×N and the 17 × 17 board (2026-12-13, WP 30.5)

- **Why:** the rival "⽍" took 167 cells at Zürich QING with 253 single Codes in about an hour (blocks 28,297,062–409), a
  script's pace; in the game a take was one click and one signature. Their land spread in a diamond to ±7 cells round
  Zürich's centre, past the war table's 9 × 9 board, so most of it was invisible in the game.
- **The board:** `WorldRules.BOARD_HALF` 4 → 8 (17 × 17 = 289 cells; `NetParty.MARK_HALF` 8 for the muster; the lattice's
  `EXTENT` 25.5 m). One board read is 289 Bun + 17 Buzz + 32 Tail in one Multicall3 run (its chunk is 300 calls). The war board
  colours a proven take's dot by holder: ice yours, pink anyone else's (`WarBoard.me`); `_board_key` says so and counts the cells
  held in this QING beyond ±8 (the claims index's last take per cell). Live at Zürich (block 28,300,295): the rival's diamond in
  pink, "HELD BY ⽍ · the last take, block 28,297,400", "KING OF THE HILL · 0xde4f…1f69 · the last take on 167 cells here".
- **Claim ×N (`ClaimBatch`, pure):** up to `MAX` 12 Codes in one Multicall3 aggregate3 (allowFailure false, nothing else; the
  Stoke envelope), **empty cells only**: the roll changes every block, so a held cell the simulation's block would take may not
  fall in the mined block, and a batch with a part take proves none (WorldClaims). Any roll ≥ 1 takes an empty cell: the batch is
  taken whole, or (roll 0) not at all. Gas measured: a Code alone ≈ 2.67M, ≈ 2.2M each in a batch (the owner's 9-Code batches:
  19.9M, 20.3M) against a 45M block, so 12 ≈ 26.4M. `plan` (in reach, read as 0, not yours, the picked cell first, then nearest
  the centre), `tx`, `verify` (Multicall3, WORLD, Code, this QING, distinct cells on the board, allowFailure false, n) right
  before the wallet, `offer_line`, `verdict` (the receipt's VITUS mints through `WorldClaims.take_rows`). The war table's
  "Claim ×N" (not at a keep: its plain Beat reverts, so the reach is unread; not on a roll of 0) and its line under YOUR STAKE
  HERE. Live at Zürich from the owner's wallet: 122 empty cells in reach, "Claim ×12".
- **Checked:** `tests/test_claim_batch.gd` (3), the board-size tests rewritten in terms of `BOARD_HALF`; renders of Zürich's war
  table and its lattice (167 pillars, the seat crown "held by ⽍").

## 184. The land as tiles on the plaza (2026-12-13, WP 31.1)

- **Why (the owner, 2026-12-13: "not a whole lot different… it needs to be playable and super fun… addicting, great visuals"):**
  WORLD's land lived in a panel at a plinth. Phase 31 makes it the ground you walk on.
- **`LandTiles`** (child of `WorldLattice`): the 17 × 17 board as one MultiMesh of 3 m tiles round the Heart (`land_tile.gdshader`:
  unshaded, additive, a hairline border, corner ticks, a faint fill and hatch; a tile whose holder changed blooms for ~3 s). A held
  cell glows in its holder's own colour (`hue_of`: the low bytes of the wallet pick one of ten hues, none of them the paint's amber):
  territory state, the same for every viewer (CLAUDE.md's rule), so a town's plaza is a map of who holds it. An empty cell is a faint
  outline; an unread cell draws nothing. Two overlays only the viewer sees, as the range square: your painting and the tile under
  your feet. `WorldLattice.redraw_tiles` after every board read; `cell_at(local)` gives the cell under a point.
- **The pillars:** their cap halved to 7 m (the tiles say who holds a cell; the pillar only how much it banks) and their material
  fades near the camera (`DISTANCE_FADE_PIXEL_ALPHA`, 2–9 m) with emission 1.4: walking among them no longer fills the view with glare
  (found by a render from the player's camera).
- Live at Zürich QING: the rival's 167 cells in one hue across the plaza, the empty cells beyond in outline.

## 185. Paint the land, claim it in one signature (2026-12-13, WP 31.2)

- **`LandPaint`** (pure): `why_not(cell, cells, painted, ready)` ("" or why: not read, held, outside your reach, already painted, full),
  `add`, `prune` (a cell taken while you walked drops out), `prompt`. The rules are Claim ×N's (§183): empty cells only, in reach,
  ≤ `ClaimBatch.MAX` 12. `ready` = `territory_v2._land_ready` from the land read (your Beat's reach and Su's roll from your wallet,
  every 90 s): no wallet/YUE, a keep, Beat failing or a roll of 0 each say why.
- **Play:** on an empty tile (no other prompt there) E paints it; walking on paints every empty tile you step on (a note each); E again
  claims them all; Esc clears the painting first. `ClaimRun.send` (shared with the war table's Claim ×N): `ClaimBatch.tx` →
  `verify` → `Wallet.send` (simulate, sign, the mined tx = the request, receipt) → `verdict`; on a take the HUD celebrates ("LAND
  TAKEN"), the cue "take", and `Alerts.land_poll_soon` lets the town flare at each cell once the index has the takes. Nothing is held
  until the receipt proves it: the painting is a plan on this computer, drawn only for the painter.
- **The NOW line** says "◆ Paint the land: N cells in reach still empty here · walk the glowing grid round the Heart: E paints, walk
  on, E again claims them all · or click: the war table".
- **Checked:** `tests/test_land_paint.gd` (3: the rules, the prompt, the tiles); renders at Zürich from the owner's wallet: the player's
  camera on a painted run ("E Claim 12 cells, one signature (full) · Esc clear"), the board from above. Shot
  `--qing=0x… --session=0x… --paint=N [--view=lattice]` (PREVIEW: nothing sent). Not yet signed for real: the owner's test.

## 186. Raven against Eagle: the land as a war of two sides (2026-12-14, WP 32.1)

- **Why (the owner, 2026-12-13: "What else? Needs to be game changing"):** a lone player had no side to fight for. Maria's two
  moieties (§44: ■ Raven = Hypobar, the communal stator; ◆ Eagle = Epibar, the personal rotor) already gave every player a side
  from their own bars. Hers: the two sides. Ours: the war (nothing is awarded on chain).
- **The rule (`SideWar`, pure):** every held cell (the last proven take, LandRush's rule) counts for its holder's side: the side their
  bars lean to over every QING and keep (`Moiety.of_bars`), read at one block. Level bars = "even" (no side); a holder not read =
  "unread", never guessed. A town leans to the side holding more of its cells, and is not called while its unread cells could change
  it; its seat counts apart. The war's `call`: "lead", "level", or "close" (the unread cells could change who leads). `to_swing`
  (retakes ⌊gap ÷ 2⌋ + 1 or empty cells gap + 1), `goal_note` (the NOW line), `how_sides_work`, `crown`/`holders_at`/`crown_line`.
- **Choosing a side is a real lever:** a Su adds the town's Ω (its Fornax ÷ Entropy) to your Hypobar and your LAU's Omicron (its
  Fornax ÷ your entropy) to your Epibar (§4). Su at fuelled towns pulls you to Raven; Fornax on your LAU pulls you to Eagle.
- **`SideRead`:** each holder: `CHAN.Yan(wallet)` → YUE, then `YUE.Bar(QING)` at every registry QING and keep, one Multicall3 pass
  per stage, at one block (≈ 950 calls a holder; 4.8 s for the two holders of 2026-12-14). A holder is read again when they took land
  after their side's block (a Code is a Su) or after `STALE_S` (30 min). Kept in `user://cache/index/sides.json` with each side's
  block (a cache: losing it costs reads). A closed season's side crown reads its holders' sides AT the season's last block; only a
  complete crown is kept (the public node served block 28,299,999 on 2026-12-14). `Alerts` invalidates it on every take.
- **Shown:** the land tiles in their holder's side colour (`LandTiles.SIDE`: ■ platinum-blue `#8fb8ff`, ◆ ruby `#ff3b6b`, 16 % of the
  holder's own hue to tell holders apart; even/unread keep their hue); the pillars in the side's colour (unshaded instance colours;
  gold when no side is read); the seat's crown in its holder's side colour with "for ◆ EAGLE"; four standards on the board's corner
  cells (`STANDARD_AT` = EXTENT − 1.5: just past the corners, the arcade stood in the way) flying the town's side (both, corner by
  corner, when contested), the mark drawn as a shape (◆ is missing from the mono font) and "EAGLE\n167–0"; the front door's RAVEN
  AGAINST EAGLE (`SideWarBar`, a tug of war; the call; "you fight for …"; the last side crown); the war table's THE WAR line and how
  sides work; holders' glyphs at the war table; the NOW line's land goal ("for ■ Raven · ◆ Eagle holds this town 0–167 · Raven trails
  by 145"); the feed's `side_crown` when a season closes.
- **Live, 2026-12-14 (block 28,301,176):** ■ Raven 22 cells in 15 towns (the owner's wallet) against ◆ Eagle 167 cells in 1 town
  ("⽍" at Zürich): Eagle leads by 145. Season 282's side crown: ◆ Eagle (■ 22 – ◆ 167, sides read at its last block).
- **Found on the way:** `Multicall.run` left null results when a node's answer decoded to fewer results than calls (an empty "0x"),
  and `WorldCells.read` crashed on them (a render hung): the missing calls are now failures (`chunk_error` kind "decode").
- **Checked:** `tests/test_side_war.gd` (8), `tools/live_sides.gd [-- --wallet=0x…]` (read-only); renders: Zürich's ruby standards and
  pillars, a Raven town's platinum "RAVEN 3–0", the front door's tug of war. Shots: `--qing=0x… --view=sides|lattice --sides`.

## 187. Houses: the sides players make (2026-12-14, WP 33.1)

- **Why (the owner, 2026-12-14: "more sides might need to be established if other people start claiming", "no caps"):** two
  fixed sides fill up lopsided and nobody chooses them. Houses let the number of sides grow with the players, every side and
  every member a line on chain (ours; Raven and Eagle stay as Maria's two moieties).
- **The rule (`Houses`, pure; the site's `lib/houses.js` is a port, its goldens the same):** room lines (CHOA.Chat, gas only) in
  any registry QING or keep from `FROM_BLOCK` 28,302,600: `⚑ house <name>` founds the house (the first line naming it) or joins
  it; `⚑ join <name>` joins one that exists (`raven`/`eagle` choose a moiety on purpose); `⚑ leave` goes back to the bars. A
  wallet's latest line (block, then log index) is its membership. A house STANDS (fights) at `STANDING` 3 members; below that its
  members fight for their bars' side. No caps, no founder powers. Names ≤ 24 UTF-8 bytes; the key is `ChatLog.normalize` (case,
  lookalike letters, invisible characters), so "Rаven" (Cyrillic а) is Raven; Raven and Eagle cannot be founded. A house's
  colour: a hue from its key's SHA-256, turned away from Raven's blue, Eagle's ruby and the amber/gold (`hue_of_key`; the site
  computes the same: goldens 0.2900 "Night Owls", 0.4497 "Moth Choir").
- **`HousesRead`:** room lines with NO address filter (as The Wire), 30,000 blocks a window, kept only from registry QINGs and
  keeps (anyone can emit the event), only ⚑ lines; each Soul → wallet by `SoulBook`, an Aura that does not match counts nothing;
  kept in `user://cache/index/houses.json`. A speaker not read leaves the read partial.
- **The war takes N sides:** `SideWar` keys are "raven", "eagle" or `h:<key>` (`tally.sides`, `order`, `runner`; a town's
  `count`; `glyph_of` ■ ◆ ●, `title_of`, `color_of`, `label`, `score`); `SideRead` applies `Houses.side_of` (a standing house,
  a chosen moiety, else the bars) and, when the house lines did not read, says "—" rather than put members on their bars' side;
  a closed season's crown uses the house lines before its last block. Every view follows: tiles, pillars, the seat, the
  standards (a contested town flies its two leading sides; a house's banner has a ring and its name), `SideWarBar` (a segment
  per side), the war table, the NOW line, the feed's side crown.
- **Where:** `/house` (the panel `HousePanel`: your house, found or join by name, choose Raven/Eagle, leave, every house with its
  members, whether it stands and its land), `/house <name>`, `/house leave`, the front door's "Houses…"; the site's `/land`
  Houses section (found/join/leave from the browser: CHOA.Chat simulated from the wallet, our own gas estimate + 30 % (a
  wallet's estimate through a busy public node failed with "missing revert data"), the mined tx checked to equal the request,
  the receipt's LogEvent in that town with exactly that text).
- **Checked:** `tests/test_houses.gd` (6), `tests/test_side_war.gd` (9), the site's `api/tests/houses.test.js`; live: no house
  lines yet, the war unchanged (Eagle 167 · Raven 22). Shot `--houses[=preview]`.

## 188. The moon at war and the houses' arms (2026-12-14, WP 34.1–34.3)

- **Why (the owner, 2026-12-14: "keep building more into this new part of the game. i want to be wow'd").**
- **The war on the moon (34.1, `FieldGlobe.set_war`):** each town where land is held raises a spire of light in its holding side's
  colour (`SideWar.color_of`; contested: white), `spire_height` = SPIRE_UNIT × (1 + ½√cells), over a glow that breathes; on the
  front door's globe (from `_fill_war`'s SideRead) and the Field's (`field._mark_war`). Territory state only. Found by renders: an
  additive spire washed to white over the bright moon, and a CylinderMesh's own material took no instance colour (the material
  goes on the MultiMeshInstance3D as `material_override`). Shot `--globe-face=0x…` turns the front door's globe to a town.
- **Crests (34.2, `Crest` pure + `CrestView` + `CrestTextures`; the site's `lib/crest.js` is a port, goldens shared in
  `tests/test_crest.gd` and `api/tests/crest.test.js`):** a heater shield (1 × 1.2) in the house's colour; from the key's SHA-256
  bytes 4–7: one of 11 divisions (plain, per pale, per fess, per bend, per bend sinister, quarterly, chevron, saltire, chief,
  pale, fess) in argent/or/sable, one of 8 charges (star, star of six, sun, annulet, lozenge, cross, tower, roundel), one or
  three ("two and one"), sable on a light metal or argent on sable; Raven a sable square, Eagle a sable lozenge on their colours.
  On every standard's cloth (both faces), in the houses panel; on the site's houses table, war labels, town header and holders.
  House hues now keep 0.08 off the reserved colours, turned until clear (a single pass could land a turn near another).
- **The site's moon at war (34.3, `/land`):** an orthographic canvas globe of every registry town (`/api/world-claims?coords=1`:
  `data/qing-registry.json`'s lat/lon), each held town's spire in its side's colour with its crest at the tip (the summary's
  `topTerritories` carry lat/lon/name and `holders`: wallet → cells), dragged to turn, a click opens the town's board.
- **Checked:** `tests/test_crest.gd` (3), the site's `crest.test.js`; renders: the front door's globe facing Zürich (its ruby spire,
  Raven's blue ones), a sheet of 18 arms (`--crests`), Zürich's crested Eagle standard, `/land`'s globe.

## 189. Colours to the sky, and the war replayed (2026-12-14, WP 35.1–35.2)

- **Why (the owner: "keep building more wow features").**
- **A town's colours to the sky (35.1):** when one side holds a town (`SideWar.town_side`), `WorldLattice._show_town_beam` raises a
  column of light in its colour over the Heart (`war_beam`: the Heart's `light_shaft.gdshader` on an open cylinder, 420 m, from
  SEAT_Y + 22 m) and its coat of arms turns over the seat (`crest_holo`: CrestTextures on two faces, 18 s a turn). The neighbours'
  too: `WorldLattice.war_read` → `BorderRing.set_war(tally)` raises each neighbour's beam (700 m) and arms (26 m) where its tipped
  land puts its Heart (`neighbour_heart`: half a territory past the hinge, raised half × sin 20° ≈ 124 m). Contested, no land or
  unread: none. Territory state only. Shot `--view=beam --sides` (from beside the Heart; a Capital's towers ring Zürich's plaza).
- **The war replayed (35.2, the site's `/land`):** `/api/world-claims?copy=entropy&takes=1` = every proven take oldest first,
  compact ({towns, wallets, takes: [block, town i, wallet i, cell i]}, `takesOf`); "▶ Replay the war" plays them on the globe
  at 14 a second: spires grow, a ring flashes at each take's town, a ticker names it (and whom a cell was taken from), then
  "The war so far: 279 proven takes, blocks 28,294,095–28,297,409". Holders wear their side TODAY (sides are not recorded at a
  take), and the page says so.
- **Checked:** `tests/test_side_war.gd` (the neighbour's heart, the beam), the site's world-claims test (`takesOf`); renders: the
  beam and crest over oye mate QING, the replay mid-way and at its end in Chromium.

## 190. The war replayed on the front door's globe (2026-12-14, WP 36.1)

- **Why (the owner: "merge it to main and keep building"):** the site's replay (§189) now plays in the game itself, where the
  war is fought.
- **`WarReplay` (`scripts/ui/war_replay.gd`):** the claims index's proven takes (`WorldClaims.rows()`: VITUS mints in Code
  transactions, batches included) oldest first (`ordered`: block, then index), 14 a second. Each take moves its cell to its
  taker (`apply` returns the holder before: a retake), the towns are redrawn as the globe's spires in their leading side's
  colour (`towns_now`, `SideWar.town_side`; level: white), a ring runs out from the town (`FieldGlobe.flash`), a drum sounds
  every other take (FairSfx "thud", "bang" on a retake, "bell" at the end; 14 a second would blur), and the globe turns the
  town toward the camera (`FieldGlobe.face_quat`: the shortest arc from the town's direction to the camera's, slerped).
  A line under the wallet chip names it ("block 28,297,108 · ◆ 0xde4f…1f69 took a cell at Zürich QING"), then
  "The war so far: N proven takes · blocks A–B · holders in the sides they fight for today": sides are not recorded at
  a take, so every holder wears today's (`SideRead`'s), and the closing line says so. After 5 s the war as it stands
  (`_war_towns`) and the globe's slow turn come back; pressed again it stops at once.
- **Where:** the front door's RAVEN AGAINST EAGLE, "▶ Replay the war" beside "Houses…". No index read yet: "— (no proven take
  read yet)". Nothing is fetched for it beyond what the land rush already read.
- **Checked:** `tests/test_side_war.gd` (`test_the_war_replays_take_by_take`: order, retakes, colours, the line); render
  `screenshot.gd -- --scene=res://scenes/ui/front_door.tscn --war-replay=3 --frames=2` (Zürich turned to face you, its rings,
  the line at block 28,297,108, from the live index).

## 191. House halls (2026-12-14, WP 37.1)

- **Why (the owner: "keep building, do the house halls"):** a house had a name, a colour and arms, but no home. Now its members'
  towers wear its arms, and the town where most of them build is its hall.
- **The rule (`HouseHalls`, pure, ours):** a member of a STANDING house (three or more, `Houses.stands`) with a tower in a town
  (bars there: the town's board) hangs the house's arms on it (`tower_houses`; Raven/Eagle chosen on purpose are moieties, not
  houses: nothing hung). The house with the most members with towers in a town, at least `MIN` = 2, makes it its HALL
  (`hall_of`); a tie at the top makes none (contested ground). Over the moon: `halls(r, towns_of)` from each member's towns.
  Houses are room lines and towers are bars, both the chain's: the same for every viewer. Unread: nothing hung, never a guess.
- **In the town:** `BarColumns.set_houses(by, hall)`: on each member's tower, its arms (`CrestTextures`, lit a little at night)
  hang down the face toward the Core from the top cornice (width 0.88 × the top section, 2–5 m) under a ring in the house's
  colour; the hall's members also raise the arms over their masts, turning every 16 s (`WorldLattice.crest_holo`).
  `TerritoryCore.set_hall(h)`: two poles flank the Room's door with the arms and "HALL OF <NAME>" under each (the words sit
  under the banners, clear of the name over the door and the Heart's signs behind). `territory_v2._show_halls` after each
  board read (HousesRead, shared).
- **In the houses panel:** each house's row ends "halls: RatKing QING (3)" (`HouseHalls.line_for`) from `HallsRead` (the standing
  houses' members: Yan → Bar at every registry QING and keep, one block; 10 min; a member whose reads failed is left out).
- **Live (block 28,308,521):** no house has been founded yet, so no arms and no halls. `tools/live_halls.gd` prints both.
- **Checked:** `tests/test_house_halls.gd` (4); renders at RatKing with `--halls=preview` (a made-up house of the board's top
  three, PREVIEW, never a claim): `--view=hall` (the Room's door), `--view=house_tower` (the leader's tower from the plaza side).

## 192. The war's orders: calls to arms, bounties in VITUS and H2O, CO2 (2026-12-15, WP 38.1–38.3)

- **Why (the owner: "add even more gameplay with war … and vitus, h2o, call etc"):** the war had sides, houses and land, but
  no way to give an order or pay for one, and VITUS and H2O had no use but ranks. Both are ours; nothing is held or awarded
  on chain. Read 2026-12-15 on chain: eVITUS and eH2O have 18 decimals; the owner's wallet holds 2,511,190 wei of eVITUS (a
  take mints a few dozen wei) and 6.699 eH2O; eWAR's `CO2()` = 12.
- **Calls to arms (`WarCalls`, pure):** the room line `⚔ call <di>,<dj> [words]` (cells ±`WorldRules.BOARD_HALF`, words ≤ 48
  bytes) in a town's room calls the caller's side to that cell for `WINDOW` = 2,160 blocks (≈ 6 h). ANSWERED when a proven
  take (WorldClaims) lands on the cell after the line and inside the window by the caller or anyone fighting for the caller's
  side (today's sides, as everywhere in the war); LAPSED unanswered; OFF when its caller calls again (one call a caller) or
  posts `⚔ call off`. `goal_for` puts your side's open call here on the NOW line before the seat and paint goals (only when
  your roll can take anything).
- **Bounties (`Bounties`, pure):** `💰 bounty <di>,<dj> <amount> vitus|h2o` promises that amount to whoever TAKES the cell
  next (a proven take by anyone but the poster) within `WINDOW` = 8,640 blocks (≈ 1 day); the first such take CLAIMS it
  (claimer = the take's own sender, from the claims index); PAID only when a Transfer log of that token from the poster to the
  claimer of at least the amount, at or after the take's block, is read. Honour-bound, as the tables' wagers: nothing holds
  the poster's tokens; an open bounty says "backed" when the poster's wallet holds the amount now. One bounty a poster a cell
  (a new line replaces it); `💰 bounty off <di>,<dj>` withdraws it before a take. Amounts are tokens with up to 18 decimals;
  under 10⁻⁶ of a token `worth` names the wei ("2,511,190 wei of VITUS").
- **Paying (`Bounties.pay_plan`, the panel's Pay):** only the poster, only a claimed bounty: `transfer(claimer, exact wei)` on
  the token World watch verified; simulated from the wallet, signed, the receipt's Transfer checked
  (`HoldingsMoves.verify_transfer`), the claimer's balance re-read at the receipt's block. The payee never comes from chat.
- **Reads (`WarOrdersRead`, 60 s):** the lines from HousesRead's scan (it now keeps ⚑, ⚔ and 💰 lines: `HousesRead.kept`; its
  cache key moved to "28302600:v2" so the scan reads once more from the start), the takes from LandRushRead/WorldClaims,
  sides from SideRead plus `SideRead.read_sides` (then houses) for callers and takers who hold no land, one getLogs per
  claimed bounty (poster → claimer since the take), one Multicall3 for the open bounties' posters' balances and `WAR.CO2()`.
  `summary` = the front door's line ("ORDERS · 1 call to arms open · 3 bounties open (14 wei of VITUS, 0.75 H2O) · CO2 12 ·
  block …"). A failed part is "—"/partial, never a guess.
- **Shown:** `WarOrdersPanel` (`/orders`, `/call`, `/bounty`; the war table's "Orders…" at the aimed cell; the front door's
  "Calls & bounties…"): post a call or bounty at a cell here, every open call (your side's first) and bounty on the moon with
  Go, your claimed bounties with Pay, CO2. Typed: `/call 2,-1 hold it`, `/call off`, `/bounty 2,-1 0.5 h2o`, `/bounty off 2,-1`.
  The war table's ORDERS HERE line. In the town (`WorldLattice.show_orders`): a called cell raises a thin beam in the caller's
  side colour with a pulsing ring and "CALL TO ARMS / RAVEN · ≈ 4 h"; a bounty a turning gold coin under a faint gold column
  and "BOUNTY / 0.5 H2O" beside it. Order labels are 56 pt × 0.016: `LegibleLabels` ends a smaller label at plaza distance.
- **Live (block 28,310,243):** no call or bounty has been posted yet; CO2 12. `tools/live_orders.gd` prints them all.
- **Checked:** `tests/test_war_orders.gd` (7): lines, answers by side, one call a caller, bounty lines, claims, payments and the
  pay plan, the goal, the summary; renders at RatKing with `--orders=preview --view=lattice` and `--orders=panel` (PREVIEW: a
  made-up call and bounty).
