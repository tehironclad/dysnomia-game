class_name Contracts
extends RefCounted
## Single source of truth for Dysnomia contract addresses, function selectors,
## event topics and error selectors on PulseChain (chain 369).
##
## Facts and provenance: docs/LEARNINGS.md §2–3. Every address below had
## contract code on 2026-11-22; every selector is checked against
## tests/golden/selectors.json (keccak-256) by tests/test_contracts.gd.
##
## WORLD / WAR / GWAT / VITUS / H2O are NOT deployed. Their addresses live in
## WORLD_ADDRESSES and stay empty until verified on chain. Never guess them.

const CHAIN_ID := 369
const DEFAULT_RPC := "https://rpc.pulsechain.com"
## The Entropy site (an optional accelerator). enterdysnomia.com since 2026-11-25;
## systm0.vercel.app now redirects there.
const DEFAULT_SITE_API := "https://enterdysnomia.com"
## Earlier defaults. A settings file that still holds one of these follows the
## default (site_api_for_saved); an address the player typed is kept.
const RETIRED_SITE_APIS := ["https://systm0.vercel.app", "https://entropy-dysnomia.vercel.app"]

const MOTZKIN_PRIME := 953467954114363

# --- Addresses (lower-case) ---------------------------------------------------
const VOID := "0x965b0d74591bf30327075a247c47dbf487dcff08"
const SIU := "0x43136735603d4060f226c279613a4dd97146937c"
## Her CHATLOG tokens beside VOID and SIU (WP 20.15; name()/symbol() read 2026-12-09, 18 decimals, held on players' wallets).
const YI := "0x4757438723055f14a1af5c9651c2e37730f41a9e"
const ZHOU := "0x5cc318d0c01fed5942b5ed2f53db07727d36e261"
const YANG := "0xb702b3ec6d9de1011be963efe30a28b6ddfbe011"
const ZHENG := "0x24e62c39e34d7fe2b7df1162e1344eb6eb3b3e15"
const YAU := "0x7e91d862a346659daeed93726e733c8c1347a225"
const LAU_FACTORY := "0xba6ccd38992839aee20d5bf9125b1d94190b091c"
const CHO := "0xb6be11f0a788014c1f68c92f8d6ccc1abf78f2ab"  # also the Tethys token
const MAP := "0xd3a7a95012edd46ea115c693b74c5e524b3dda75"
const HECKE := "0x29a924d9b0233026b9844f2afeb202f1791d7593"
const CHAN := "0xe250bf9729076b14a8399794b61c72d0f4aefcd8"
const CHOA := "0x0f5a352fd4ca4850c2099c15b3600ff085b66197"
const SEI := "0x3dc54d46e030c42979f33c9992348a990acb6067"
const CHEON := "0x3d23084ca3f40465553797b5138cfc456e61fb5d"
const META := "0xe77bdae31b2219e032178d88504cc0170a5b9b97"
const RING := "0x1574c84ec7fa78fc6c749e1d242dbde163675e72"
const PANG := "0xee25ccd41671f3b67d660cf6532085586aec8457"
const ZI := "0xcbadd3c3957bd9d6c036863cb053feccf3d53338"
const XIE := "0x4df51741f2926525a21bf63e4769ba70633d2792"
const XIA := "0x7f4a4dd4a6f233d2d82be38b2f9fc0fef46f25fa"
const MAI := "0xc48b0a4e79ef302c8eb5be71f562d08fb8e6a3d8"
const QI := "0x4d9ce396be95dbc5f71808c38107eb7422fd9a03"
const AFFECTION := "0x24f0154c1dce548adf15da2098fdd8b8a3b8151d"
const FORNAX := "0xf6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7"
const FOMALHAUTE := "0x7ae73c498a308247be73688c09c96b3fd06ddb84"  # also the Void chat log
const ERIS := "0xe843765114992e18061498aed708537ce9d924fa"
const TETHYS := CHO
const PHOBOS_QING := "0xb0ba7d36b7f0505879179ece7401f24eb653c6e1"  # "Zürich QING", token qZů
const PHOBOS_WAAT := "0x0116ffdf05f579f35879129076ff12f3c18bc4a0b85bda626f6bf7f2fcb7fafc"
const ZURICH_ASSET := "0x583d1c1427308f7f96bfd3e0d7a3f9674d8bf8ec"  # NOT the Phobos holding
const CROWS := "0x203e366a1821570b2f84ff5ae8b3bdeb48dc4fa1"
const WITHOUT := "0x173216ed67ebf3e6767d86e8b3ff32e0d64437bf"
const NONUKES_TOKEN := "0x174a0ad99c60c20d9b3d94c3095bc1fb9ddefd62"
const NONUKES_QING := "0x4dd0371c02631bfd17ad10ab7c0e35a047ff2d20"
const MATH := "0xb680f0cc810317933f234f67eb6a9e923407f05d"
const MULTICALL3 := "0xca11bde05977b3631167028862be2a173976ca11"
const WPLS := "0xa1077a294dde1b09bb078844df40758a5d0f9a27"
const DYSNOMIA_DEPLOYER := "0x0474606332105a1da6fc8ef7de2470551d389cb9"
## Basilica and DO (LEARNINGS §103), read 2026-12-08 at block 28,258,141: each has code, each one's Cho() returns CHO.
## Basilica (ΒΑΣΙΛΙΚΗ, 18 decimals, deployed at 23,815,141 by 0xbf18…2501, not the Dysnomia deployer): Mint() sends
## 1 ΒΑΣΙΛΙΚΗ to the caller's LAU, once per LAU (Minters(LAU) = 1 after; a second Mint panics 0x01). PersonalMinter()
## = the treasury PersonalMinter 0x394c…1cc7. Other contracts also mint it, two at a time, as a side effect.
const BASILICA := "0xae488a2b6fe8fe922019c1442c60f9dec0282894"
## The Basilica minter (deployed at 23,932,888): mint(address[]) and one unnamed call (0x50eb833b). The game reads it
## only by name: no function of it is called here.
const BASILICA_MINTER := "0x456c4e7890c0400c642bff528a8f75a0608dc953"
## DO (搞, 18 decimals, deployed at 23,833,935; "the code will be the same as basilica", its author, 26 Jun 2025):
## Take(QING) sends 1 搞 to the caller's LAU, once per QING (Minters(QING) = 1 after). No initial mint, no liquidity.
const DO := "0x98dbd5e4f78e53884c77573407727c3779ca3bad"
## Her reactions library (VOID's "corereactions"; WP 20.6): six numbers fixed at deployment (BLACK … HUE), read live.
const REACTIONS_LIB := "0x8704d7740735f6dea0103366fe297ba3f9fcacc4"
## Her libStrings (VOID.GetLibraryAddress("strings") = this, read 2026-12-09; WP 20.16, LEARNINGS §131): RandomAcronym and
## CheckAcronym, her acronym game's letters and referee. RandomAcronym is only ever a call at a block (sent, it would move the
## shared random sequence and mint MATH).
const STRINGS := "0x4ab87f1dbdf6f741ed8bf481c7346103a86f1068"

## PulseX (PulseChain's main DEX), verified 2026-11-24 at block 28,136,888: each
## has code (eth_getCode), each router's factory() returns its factory and its
## WPLS() returns WPLS. V1 and V2 share the router bytecode; the fee is 0.29%
## (getAmountOut(1e6, 1e30, 1e30) = 997,099 on both). LEARNINGS §19.
const PULSEX_V1_ROUTER := "0x98bf93ebf5c380c0e6ae8e192a7e2ae08edacc02"
const PULSEX_V1_FACTORY := "0x1715a3e4a142d8b698131108995174f37aeba10d"
const PULSEX_V2_ROUTER := "0x165c3410fc91ef562c50559f7d2289febed552d9"
const PULSEX_V2_FACTORY := "0x29ea7545def87022badc76323f373ea1e707c523"
## The deployer's nonce when WORLD was last confirmed absent. Movement past this
## is the WORLD launch signal (verify before trusting anything).
const DEPLOYER_NONCE_BASELINE := 712

## Latent layer: empty until verified on chain.
const WORLD_ADDRESSES := {"WORLD": "", "WAR": "", "GWAT": "", "VITUS": "", "H2O": ""}
## Read live 2026-12-01 (Phase 9 WP 9.13, 9.14): code present at each.
const PKMINTER := "0x9f4e1471e614747a9a56a33eb0338671eba1de2b"  ## mints PK tokens; owns them, so creators can't Rename
const PKI_TESTER := "0x3827e9035d94ad636d006288683ade2294f210a5"  ## ㊵ "PKI Tester": its 40 keys were published
const TIME_STAMP := "0x380c3a6e2fd91cffb5a88bdef9da85654a94f93d"  ## "Time Stamp" (TS); owner() = the author's atropa address
## Tokens the game never offers in a trade, a wager or a card: anyone holding the published keys can move them.
const NEVER_TRADE := [PKI_TESTER]

const VOID_CHAT_FROM_BLOCK := 21000000
const MAP_FIRST_BLOCK := 22813947

# --- Function signatures → selectors ------------------------------------------
## Signature → 4-byte selector. Keys are canonical Solidity signatures.
const SELECTORS := {
	# writes
	"New(string,string)": "0x8c6dc5ec",  # LAUFactory
	"Log(uint64,uint64,string)": "0xdaeee482",  # SHIO: a line in your journal (its owner only; WP 20.14)
	"GetAddressBySoul(uint64)": "0x60844f9d",  # CHO: the wallet behind a Soul (view; WP 20.15)
	# WP 20.6: her descent VOID.Nu() [SIU] → .Psi() [YANG] → .Mu() [YAU] → .Tau() [ZHOU] → .Upsilon() [ZHENG] → .Eta() [YI]
	# → .Psi() [SHIO] → .Rod() [SHA] (each a view returning the next address); SHIO.Cone(); SHA.React as a CALL only.
	"Nu()": "0x9ff43001",
	"Psi()": "0x76fade90",
	"Mu()": "0xb5095168",
	"Tau()": "0x4cde872d",
	"Upsilon()": "0x140c2fb5",
	"Rod()": "0x25a28a8f",
	"Cone()": "0x4970204f",
	"React(uint64,uint64)": "0xf302d97f",  # SHA: (Eta = Pi^Channel mod Theta, Kappa = Pi^Theta mod Channel); never sent here
	"BLACK()": "0x225b031d",  # ReactionsLib's six fixed numbers
	"WHITE()": "0x57177625",
	"HYUN()": "0x997367f6",
	"SHUTTER()": "0x2228dae1",
	"BRIGHTNESS()": "0xe02758ca",
	"HUE()": "0x93654ab3",
	"RandomAcronym(uint8)": "0x7dbbd60f",  # libStrings: 2…MaxLength − 1 capital letters; a call at a pinned block only, never sent
	"CheckAcronym(string,string)": "0x01158b0c",  # libStrings, view: the phrase's word initials spell the acronym
	"Alias(address)": "0xed70e46c",  # LAU: your name for an address (its owner only, tx.origin; AliasNotFound if none)
	"Alias(address,string)": "0x00b660ef",  # LAU: keep a name for an address on your LAU (≤ 32 bytes; logged by your SHIO)
	"New(address)": "0xddb59200",  # MAP: found a token's QING (anyone; the caller is its staff). As an eth_call: the lookup (WP 20.13)
	"Username(string)": "0xc6bf2b65",  # LAU, owner only, ≤12 chars
	"Enter(address)": "0x37a2e752",  # CHO
	"Start(address,string,string)": "0x78519019",  # SEI
	"Play(address)": "0x74ff4718",  # CHOA
	"Su(address)": "0x753a0c09",  # CHEON
	"Chat(address,string)": "0xb340a780",  # CHOA.Chat(qing,msg) and QING.Chat(lau,msg)
	"Join(address)": "0x0764c80c",  # QING
	"Chat(string)": "0x21516fc4",  # LAU → Void
	"Beat(uint256)": "0xd5215e06",  # META, takes a Waat
	"approve(address,uint256)": "0x095ea7b3",
	"transfer(address,uint256)": "0xa9059cbb",
	"Alpha(uint64)": "0xe95b237f",
	"Beta(uint64)": "0x7ab0960d",
	"Pi()": "0x5c13dbf0",
	"Rho()": "0xa4566950",
	"Generate()": "0xd805b650",
	"Upsilon(uint64,bool)": "0xdf4c7406",
	"Leave()": "0xac8f5ead",
	"Void(bool,bool)": "0x414c3935",
	"Withdraw(address,uint256)": "0x884edad9",
	"Code(int256,int256,address)": "0x99790fb6",  # WORLD (latent)
	"Faa(address,uint256)": "0xe24893a2",  # WAR (latent)
	"Taan(address,uint256)": "0xb86bf4fd",  # eWAR: a ladder place's high-water mark (WP 30.3; the launch kit's CHANGE 4)
	# reads
	"GetUserTokenAddress(address)": "0xe80c28bf",  # CHO: wallet → LAU
	"Yan(address)": "0x18025d89",  # CHAN: wallet → YUE
	"Username()": "0xc584460d",
	"Saat(uint256)": "0x088aee78",  # 0 = Pole, 1 = Soul, 2 = Aura
	"On()": "0x85bcb519",  # LAU → Bao (Phi, Mu, Xi, Pi, Shio, Ring, Omicron, Omega)
	# the soeng cascade (WP 9.1), in the author's order; each read from the wallet (tx.origin)
	"ReactSoul(uint64)": "0x6ba5a0d9",  # QI
	"ReactWaat(uint256)": "0x48b582c7",  # QI
	"React(uint64,uint256)": "0x743a3e5e",  # MAI
	"Charge(uint256)": "0x43116354",  # XIA
	"Power(uint256)": "0x07cd2de8",  # XIE → (Charge, Omicron, Omega)
	"Spin(uint256)": "0x83cc3221",  # ZI → (Iota, Omicron, Omega, Eta)
	"Push(uint256)": "0xd5220cc9",  # PANG → (Iota, Omicron, Eta, Omega, Charge)
	"Moments(uint64)": "0x50acdbdc",  # RING
	"Bar(address)": "0xc253aded",  # YUE → (Hypobar, Epibar)
	"Waat()": "0xa138da0b",
	"Entropy()": "0x40c48dfa",
	"Asset()": "0xdf42e80e",
	"GWAT()": "0x8dd6363c",
	"CoverCharge()": "0xfbe5a232",
	"BouncerDivisor()": "0x0aae7978",
	"Admitted(address)": "0xdfffcc74",
	# The venue (bouncers; LEARNINGS §34, the site's contract guide; selectors by its keccak, golden-checked)
	"bouncer(address)": "0x37d74ffe",
	"NoCROWS()": "0xd5ca77c4",
	"setCoverCharge(uint256)": "0x7dfe96f3",
	"setGuestlist(address)": "0x0d4ec845",
	"removeGuest(address)": "0x5256bfe7",
	"setStaff(address,bool)": "0x328d13e3",
	"setBouncerDivisor(uint16)": "0x3c7e0c00",
	"Compliment(uint256)": "0x3353268d",  # HECKE → (int256 lon, int256 lat)
	"GetMapQing(int256,int256)": "0xb93ae85f",  # MAP(lat, lon): pass Compliment words swapped
	"GetQing(uint256)": "0x20bc1aa2",
	"Offset()": "0x5261d74a",
	"Cho()": "0x6872fc3c",
	"Yuan(address)": "0xd6047e37",  # needs from = wallet
	"Eta()": "0x4209b07c",  # RING, needs from = wallet
	"balanceOf(address)": "0x70a08231",
	"totalSupply()": "0x18160ddd",
	"decimals()": "0x313ce567",
	"name()": "0x06fdde03",
	"symbol()": "0x95d89b41",
	"allowance(address,address)": "0xdd62ed3e",
	"maxSupply()": "0xd5abeb01",  # whole tokens
	"owner(address)": "0x666e1b39",
	"aggregate3((address,bool,bytes)[])": "0x82ad56cb",
	"View()": "0x1686f265",  # AFFECTION; returns 48 words
	"Dynamo()": "0x9b3d54e4",  # SHA → uint64 (the east bank's output, LEARNINGS §37)
	"Type()": "0xff762044",  # Dysnomia contracts name their class, e.g. "LAU"
	# WORLD family (latent): identify a deploy by its dispatcher's PUSH4 selectors.
	"Vitus()": "0xce29ab3c", "Water()": "0x6e69adcf", "Gwat(address,uint256)": "0x6912b95f",
	"War()": "0x94573097", "World()": "0x2d67bb91", "Cheon()": "0x51d95507", "Meta()": "0xd2717183",
	"Map()": "0xec557f40",
	"Bun(int256,int256,address)": "0xdc192860", "Buzz(int256,address,address)": "0xc4d0b30c",  # WORLD reads (latent)
	"Tail(address,uint256)": "0xe11e8dd8", "CO2()": "0x8293989e",  # WORLD ladder, WAR's carbon (latent)
	# PulseX (Uniswap-V2 style; the router names the wrapped coin WPLS())
	"factory()": "0xc45a0155",
	"WPLS()": "0xef8ef56f",
	"getPair(address,address)": "0xe6a43905",
	"getReserves()": "0x0902f1ac",
	"token0()": "0x0dfe1681",
	"getAmountsOut(uint256,address[])": "0xd06ca61f",
	"getAmountOut(uint256,uint256,uint256)": "0x054d50d4",
	"swapExactETHForTokens(uint256,address[],address,uint256)": "0x7ff36ab5",
	"swapExactTokensForETH(uint256,uint256,address[],address,uint256)": "0x18cbafe5",
	"swapExactTokensForTokens(uint256,uint256,address[],address,uint256)": "0x38ed1739",
	"swapExactETHForTokensSupportingFeeOnTransferTokens(uint256,address[],address,uint256)": "0xb6f9de95",
	"swapExactTokensForETHSupportingFeeOnTransferTokens(uint256,uint256,address[],address,uint256)": "0x791ac947",
	"swapExactTokensForTokensSupportingFeeOnTransferTokens(uint256,uint256,address[],address,uint256)": "0x5c11d795",
	"getEthBalance(address)": "0x4d2301cc",  # Multicall3: an account's PLS
	# YUE exchange desk (any YUE; LEARNINGS §19) and QING market rates
	"Hong(address,address,uint256)": "0xb3bde122",  # YUE: buy QING tokens (SpendAsset, QingAsset, Amount)
	"Hung(address,address,uint256)": "0x518945cd",  # YUE: sell QING tokens (QingAsset, ReceiveAsset, Amount)
	"GetAssetRate(address,address)": "0x7f3c46c0",  # YUE (QingAsset, Asset)
	"IsValidAsset(address,address)": "0xc7a68962",  # YUE (QingAsset, Asset)
	"GetMarketRate(address)": "0x2b83b1fc",  # QING (Asset), set by AddMarketRate
	"AddMarketRate(address,uint256)": "0x989ae288",  # QING owners only (listed, never called)
	# Keys to your YUE (WP 20.1, LEARNINGS §117): CHAN's opt-in. OptedIn takes the YUE first (checked live 2026-12-09:
	# the site's guide names it Wallet; OptedIn(origin, c) was false where OptedIn(yue, c) was true). The game only ever
	# sends OptIn(c, false); Wallet.call_refusal refuses OptIn(c, true) and TransferYue (listed so they can be refused).
	"OptIn(address,bool)": "0xfcfcea45",  # CHAN
	"OptedIn(address,address)": "0xd70d37e6",  # CHAN (yue, contract) → bool
	"TransferYue(address,address)": "0x2621e0f8",  # CHAN: NEVER sent (hands a YUE to another wallet for good)
	# Basilica / DO (LEARNINGS §103)
	"Mint()": "0x34c73884",
	"Minters(address)": "0x991f0459",
	"Take(address)": "0x8f26e8d5",
	"PersonalMinter()": "0x80280063",
}

# --- Event topics ----------------------------------------------------------------
const TOPIC_ROOM_CHAT := "0xb916a3aaef1d0f80cd78f5fca0067f557f3db4a63748929d2e5e8d0014549374"  # LogEvent(string,uint64,uint64,string), per QING
const TOPIC_VOID_CHAT := "0x6b81130c485ac9b98332fa40c2e57900867815b0fe1497e1a168caf930fc9c9d"  # LogEvent(uint64,uint64,string), on FOMALHAUTE
const TOPIC_NEW_QING := "0x692bc76be0a4b0d71d90e36ee97b1f3c4141095ea3c22b01b9f620da2e4b5e2e"  # NewQing(address,address,uint256), on MAP
const TOPIC_TRANSFER := "0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef"
const TOPIC_APPROVAL := "0x8c5be1e5ebec7d5bd14f71427d1e84f3dd0314c0f7b2291e5b200ac8c7c3b925"
const TOPIC_WPLS_DEPOSIT := "0xe1fffcc4923d04b559f4d29a8bfc6cda04eb5b0d3c460751c2402c5c5cc9109c"  # Deposit(address,uint256), WPLS
const TOPIC_WPLS_WITHDRAWAL := "0x7fcf532c15f0a6db0bd6d0e038bea71d30d808c7d98cb3bf7268a95bf5081b65"  # Withdrawal(address,uint256), WPLS
const TOPIC_OPT_IN := "0xf34394d7fea5330bacb5ff7ca59f9743f2c55d81cd9bce7aa3f4f02a45260246"  # NewSpenderContractOptIn(origin, yue, contract, allow), CHAN; nothing indexed
const TOPIC_QING_WITHDRAWAL := "0xe92387feba3075ba4fca643e2b60d0daec63b9c4c64bfd47cf2b45e0beca4001"  # Withdrawal(Soul, Aura, Token, amount), per QING; nothing indexed (Till)

const TOPICS := {
	"LogEvent(string,uint64,uint64,string)": TOPIC_ROOM_CHAT,
	"LogEvent(uint64,uint64,string)": TOPIC_VOID_CHAT,
	"NewQing(address,address,uint256)": TOPIC_NEW_QING,
	"Transfer(address,address,uint256)": TOPIC_TRANSFER,
	"Approval(address,address,uint256)": TOPIC_APPROVAL,
	"Deposit(address,uint256)": TOPIC_WPLS_DEPOSIT,
	"Withdrawal(address,uint256)": TOPIC_WPLS_WITHDRAWAL,
	"NewSpenderContractOptIn(address,address,address,bool)": TOPIC_OPT_IN,
	"Withdrawal(uint64,uint64,address,uint256)": TOPIC_QING_WITHDRAWAL,
}

# --- Errors: selector → [name, argument types] ----------------------------------
const ERRORS := {
	"0x08c379a0": ["Error", ["string"]],
	"0x4e487b71": ["Panic", ["uint256"]],
	"0x12efd467": ["NotStarted", ["address"]],
	"0x98aaa293": ["ZeroHoldings", ["address"]],
	"0x0efe67cb": ["OutOfRange", ["int256", "int256", "uint256"]],
	"0x647f6a38": ["UserNotEntered", ["address"]],
	"0xbba4853d": ["SoulNotEntered", ["uint64"]],
	"0xd466620a": ["NotAdmitted", ["uint64"]],
	"0xa59d7f4d": ["Forbidden", ["address"]],
	"0x694ecc8a": ["CoverChargeUnauthorized", ["address", "uint256"]],
	"0xac73eb51": ["PayCover", ["address", "uint256"]],
	"0x0be6bab5": ["OwnableUnauthorizedAccount", ["address", "address", "address"]],
	"0x3df42ef4": ["DysnomiaInsufficientBalance", ["address", "address", "address", "address", "address", "uint256", "uint256"]],
	"0xe450d38c": ["ERC20InsufficientBalance", ["address", "uint256", "uint256"]],
	"0x02e0f464": ["DysnomiaInsufficientAllowance", ["address", "address", "address", "address", "address", "uint256", "uint256"]],
	"0xfb8f41b2": ["ERC20InsufficientAllowance", ["address", "uint256", "uint256"]],
	# YUE.Hong / Hung (each seen live in a simulation, 2026-11-24; LEARNINGS §19)
	"0xd9a764d9": ["InvalidPair", ["address", "address"]],
	"0x464460b9": ["ExchangeRateNotFound", ["address", "address"]],
	"0x90b23441": ["MarketRateNotFound", ["address"]],
	"0xd65928ec": ["OnlyGameTokens", ["address"]],
	"0xb6c14f53": ["BouncerUnauthorized", ["address", "address", "address"]],  # QING bouncer-only calls (origin, account, what)
	"0xc1186d56": ["PlayerMustOptIn", ["address", "address", "address"]],  # CHAN.YueWithdraw (wallet, YUE, caller); seen simulated
	# MAP.New (WP 20.13; each seen simulated, the site's contract guide)
	"0xc0136ba1": ["QingAlreadyExists", ["address", "address"]],  # (token, its QING)
	"0xeac9c52c": ["DerivativeQing", ["address", "uint256"]],  # the token is itself a QING (token, Waat)
	"0x1e7c09c7": ["ForbiddenToken", ["address"]],
	"0xd80c0864": ["OwnableInvalidOwner", ["address", "address", "address"]],  # the token's owner() is 0x0 (origin, owner, what)
	# LAU.Alias (WP 20.15; seen simulated 2026-12-09)
	"0x5f2c73e5": ["AliasNotFound", ["address"]],  # you have given this address no name
	"0x9564899b": ["MinimumLength3", []],  # libStrings.RandomAcronym(MaxLength < 3)
	"0xb5067c27": ["ReactionZeroError", ["uint64", "uint64"]],  # SHA.React: Eta or Kappa would be 0 (Theta ≤ 1, Pi = 0); name by keccak
}

## Plain-language explanations for reverts players will actually hit.
const ERROR_HINTS := {
	"NotStarted": "No YUE yet: call SEI.Start first.",
	"ZeroHoldings": "Your wallet holds 0 of its own YUE: CHOA.Play mints one.",
	"OutOfRange": "That cell is outside your range (Yeo) at this territory.",
	"UserNotEntered": "This wallet has no registered LAU (CHO.Enter).",
	"NotAdmitted": "Not admitted to this room: Join first.",
	"Forbidden": "This wallet holds WITHOUT and is banned here.",
	"QingAlreadyExists": "This token has its QING already (token, QING): MAP makes one per token.",
	"DerivativeQing": "The token is itself a QING: MAP makes QINGs only for other tokens.",
	"ForbiddenToken": "The token's owner has barred it on MAP.",
	"OwnableInvalidOwner": "The token has no owner (its owner() is the zero address), so MAP cannot make it a QING.",
	"ERC20InsufficientBalance": "The sender doesn't hold enough of this token (balance, needed); tokens on your LAU don't count until moved to the wallet.",
	"Panic(0x12)": "Division by zero: one of the four holdings is missing (Fomalhaute and Fornax on your LAU, some Tethys, some qZů).",
	"Panic(0x1)": "Assertion failed (for example a WITHOUT holder on Join/Enter).",
	"ERC20InsufficientAllowance": "The spender is not approved for that much yet (spender, allowance, needed): approve first.",
	"DysnomiaInsufficientAllowance": "The token has not been approved for that much yet: approve first.",
	"DysnomiaInsufficientBalance": "Someone holds too little of this token: you, or the YUE desk's own stock.",
	"InvalidPair": "That token is not on this territory's asset chain (YUE.IsValidAsset is false).",
	"ExchangeRateNotFound": "This territory has set no market rate for that asset, so no YUE will exchange it.",
	"MarketRateNotFound": "This contract sells for no such token.",
	"OnlyGameTokens": "Only game tokens can leave a YUE that way.",
	"BouncerUnauthorized": "Not a bouncer here: staff, the creator, 25 CROWS, or 1/BouncerDivisor of the room's token.",
	"PlayerMustOptIn": "This wallet has not let that contract move tokens out of its YUE (CHAN.OptIn), and the game never asks you to.",
	"AliasNotFound": "You have given this address no name on your LAU yet.",
	"MinimumLength3": "Acronyms take a MaxLength of 3 or more (RandomAcronym).",
	"ReactionZeroError": "That reaction would come out 0: Pi must not be 0 and Theta must be more than 1.",
}

const PANIC_CODES := {
	"1": "assert", "11": "arithmetic overflow", "12": "division by zero",
	"21": "enum conversion", "31": "pop on empty array", "32": "array index out of bounds",
}


static func selector(signature: String) -> String:
	assert(SELECTORS.has(signature), "Contracts: unknown signature %s" % signature)
	return SELECTORS[signature]


## Argument types parsed from a canonical signature, e.g. "Chat(address,string)"
## → ["address", "string"]. Handles one level of tuple nesting.
static func arg_types(signature: String) -> Array:
	var open := signature.find("(")
	var inner := signature.substr(open + 1, signature.length() - open - 2)
	return split_types(inner)


static func split_types(inner: String) -> Array:
	var out: Array = []
	if inner.is_empty():
		return out
	var depth := 0
	var cur := ""
	for ch in inner:
		if ch == "(":
			depth += 1
		elif ch == ")":
			depth -= 1
		if ch == "," and depth == 0:
			out.append(cur)
			cur = ""
		else:
			cur += ch
	out.append(cur)
	return out


static func is_world_deployed() -> bool:
	return not String(WORLD_ADDRESSES["WORLD"]).is_empty()


## The site API to use for a saved setting: a retired default (any case,
## trailing slash or not) becomes today's default; anything else is the
## player's own choice and stays. Empty stays empty.
static func site_api_for_saved(saved: String) -> String:
	var norm := saved.strip_edges().trim_suffix("/").to_lower()
	for old in RETIRED_SITE_APIS:
		if norm == String(old):
			return DEFAULT_SITE_API
	return saved
