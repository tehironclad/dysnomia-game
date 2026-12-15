extends Node3D
## The v2 territory scene (WP 2.2+): ground computed from the territory's
## numbers. Picks the territory from GameManager (if a chain territory was
## loaded) or --qing=0x…, falling back to Illinois Coin QING for previews.
## --view=aerial|ground frames the preview camera.

@onready var terrain: DeepFieldTerrain = $Terrain
@onready var camera: Camera3D = $PreviewCamera
@onready var sky: DeepFieldSky = $Sky
@onready var core: TerritoryCore = $Core
@onready var player: CharacterBody3D = $Player
@onready var hud: HudV2 = $Hud

var territory: Dictionary = {}
var state: TerritoryState
var columns: BarColumns
var development: DevelopmentSite
var dev_tier := 0
var dev_snapshot := {}   # the earlier measurement in use until the live read lands
var dev_source := "—"
var monolith: VoidMonolith
var arcade: ArcadeFront
var ledger: LedgerFront    # the Post Office (the Ledger Quarter): her booth, Scheuchzer, the tally
var arena: ArenaFront      # her bear arena (WP 17.3): her tournament, settled by the bars here
var ssang_rig: SsangRig    # WP 26.1: Ssang's nozzle at full size on the plaza, played and watched where it stands
var fair: FairSite
var garage: GarageSite
var landmark: Landmark      # skyline landmark + base jumping (scripts/world/skyline/)
var base_jump: BaseJump
var exchanges: Exchanges    # the Swap Hall and the YUE Exchange (scripts/world/exchange/)
var qfn_body: QfnBody       # the territory as her QFN-16 package round the Core (LEARNINGS §37)
var embryo: CoreEmbryo     # her embryo at the Core: kingdom from the pins, stage from the tier (LEARNINGS §58)
var guardians: RimGuardians # her eight Srung-ma on the package's rim, each between its two pads (LEARNINGS §57)
var phenomena: Phenomena
var weather: SkyWeather  # dust storms and meteor showers the chain's block hashes roll (scripts/world/sky/)
var dust_tracks: DustTracks  # prints in the settled dust after a storm (WP 15.7)
var actions: CoreActions
var venue: VenueActions   # fuel the land, tip a builder, run the venue (scripts/world/core/venue_actions.gd)
var _tip_wallet := ""
var _tip_name := ""
var lattice: WorldLattice
var help: ControlsHelp
var pause: PauseMenu  # Esc with nothing open (scripts/ui/pause_menu.gd)
var tour: FirstLanding  # the first landing: a walk to the spots that matter (scripts/world/play/)
var photo: PhotoMode    # F10: a free camera and a framed PNG (scripts/ui/photo_mode.gd)
var plaza: PlazaLife    # ambient visitors who walk to where the activity is (scripts/world/npc/)
var bog: BogFauna       # her Cedar Bog Lake's chips in the quarters (scripts/world/fauna/)
var nym_sign: NymSign  # WP 26.8: Nym on the plaza
var bog_stage: BogStage  # WP 26.6: the case staged at the Sun station (the pond, STOCK and SPRAY as levers)
var bog_console: BogConsole  # her GASP IV console at the Sun station (WP 17.9: her combined case)
var _you: IdentityCard  # the Esc menu's "You": identity, holdings, look
var _presence: NetPresence
var guide: GuidePanel
var opportunities: OpportunitiesPanel
var score: TerritoryScore
var border: BorderRing
var roads: TerritoryRoads  # the Core's ring road and roads to every place (scripts/world/roads/)
var rocks: RockField
## Her organism's kin over the outer land (HabitatField, LEARNINGS §69).
var habitat_field: HabitatField
var chat_life: ChatLife  # room chat in the world: bubbles, echoes, glow, tower markers
var steles: QuarterSteles  # her segments marked on the land, one stele per quarter (scripts/world/book/)
var engine_house: EngineHouse  # her engine house in the east quarter (scripts/games/her/)
var town_search: TownSearch  # WP 17.2: her rooms you can search (scripts/world/rooms/): objects, her verbs, her twelve cels
var plaza_props: PlazaProps  # the plaza's lamps (TownSearch turns them on and off, this computer only)
var _town_focus := -2
var _town_prompting := false
var summits: Summits  # her trigrams' summits: a cairn on each range's top (scripts/games/her/)
var her_spots: HerGameSpots  # where her mini-games are played from (the engine house, the bog's Sun station)
var rally: RallySite  # Regolith Rally: a checkpoint rally round the territory from the pad (scripts/world/rally/)
var book: BookWatch  # her Specimen Book's eye in the world: what you stand by goes in your book (scripts/world/book/)
var act_loop: ActLoop  # the diegetic loop: act markers, the Steward, the HUD tracker (scripts/world/play/)
var _settings: PanelContainer
var _monitor: Control
## F1/F2/G/O panels sit on their own layer above the chat dock (11) and the wallet chip (12):
## on the HUD's own layer (10) those drew over them (audit 2026-11-25).
var _panels: CanvasLayer
const PANELS_LAYER := 26
var _near := ""
var view_mode := ""  # su | room | beat | void | ""

## Loading (2026-11-25): the world is built in stages, a few per frame, behind the warp's card
## (or a cover of its own when no warp brought us here), so the window never freezes for the
## whole build. Tools and headless runs build in one go unless `force_staged` / `--staged`.
signal build_progress(fraction: float, text: String)
signal built
static var force_staged := false
const BUILD_STAGES := 18
const FRAME_BUDGET_US := 40000  ## build work per frame before yielding one
var is_built := false
var _staged := false
var _stage_i := 0
var _frame_t0 := 0
var _back_door := ""
var _state_dirty := false

const MONOLITH_AT := Vector2(-26.0, 18.0)
const PROMPTS := {
	"su": "Su: react with this territory (your bars grow, +1 YUE)",
	"room": "enter the hall: this QING's room",
	"beat": "Beat at the Heart",
	"void": "step into the Void: one board for everyone",
	"world": "WORLD: the war table (take land, raid, your keep)",
	"arcade": "go into the arcade: cabinets, pool and cards",
	"pub": "go into Sunny's Pub: the bar, the arcade, pool and cards",
	"ledger": "go into the Post Office: the room's letters, Scheuchzer's lamps, the tally",
	"arena": "go into the arena: the bear tournament, settled by the bars here",
	"fuel": "Fuel: Fornax to this QING raises Ω per Su for everyone",
	"tip": "Tip 1 Ⓐ to this tower's builder",
}
const TIP_REACH := 3.4
var _land_ready := {}  ## WP 31.2: {ok, reach, why} from the land read (your Beat and Su here, from your wallet)
var _claiming := false  ## WP 31.2: a painted claim is with the wallet
var _keep_here := {}  ## WP 30.1: the keep pillar you stand by (WorldLattice.keep_near)
var _cell_here := {}  ## WP 29.3: the held WORLD cell under you (WorldLattice.cell_near)


## The Fornax well's spot (Core-local): TerritoryCore.WELLS "fornax" at 210° on WELL_RADIUS.
static func fuel_at() -> Vector2:
	return Vector2(cos(deg_to_rad(210.0)) * TerritoryCore.WELL_RADIUS, sin(deg_to_rad(210.0)) * TerritoryCore.WELL_RADIUS)


func _ready() -> void:
	LoadProfile.begin()
	_staged = force_staged or OS.get_cmdline_user_args().has("--staged") or Config.is_interactive()
	var addr := ""
	var view := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			addr = a.substr(7)
		elif a.begins_with("--golf="):
			golf_preview = a.substr(7)
			view = "golf"
		elif a.begins_with("--golf-at="):
			golf_at = a.substr(10)  # arcade | tower (default: the tower where one stands, else the arcade)
		elif a.begins_with("--golf-lane="):
			golf_lane = clampi(int(a.substr(12)) - 1, 0, GolfSim.DARK)  # 1 | 2: the arcade roof's lane (2 = THE DARK SIDE)
			golf_at = "arcade" if golf_lane == GolfSim.DARK else golf_at
		elif a.begins_with("--roof-crowd="):
			roof_crowd_preview = maxi(0, int(a.substr(13)))  # PREVIEW: onlookers on the arcade's roof though nobody went up
		elif a.begins_with("--view="):
			view = a.substr(7)
	if addr == "" and GameManager.is_chain_sourced:
		addr = GameManager.territory_address
	if addr == "":
		addr = "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
	territory = Registry.get_territory(addr)
	if territory.is_empty():
		push_error("[TerritoryV2] unknown territory %s" % addr)
		return
	Config.register_scene($WorldEnvironment.environment, $Sun, true)
	player.process_mode = Node.PROCESS_MODE_DISABLED  # until the world is built
	if _staged:
		_cover()
		# Nothing 3D is drawn while the world builds (the warp's card or a cover hides it anyway):
		# every frame between stages would otherwise render the half-built scene, ~a full frame each.
		get_viewport().disable_3d = true
		await get_tree().process_frame  # the scene change's frame ends here; building starts on the next
		_frame_t0 = Time.get_ticks_usec()
	terrain.build(territory)
	Config.register_terrain(terrain.material)
	await _step("ground", "Raising the Core…")
	sky.setup(terrain.params, String(territory["address"]), territory)
	sky.set_latitude(terrain.habitat.get("climate", {}))  # the sun's path tilts with the latitude (Habitat)
	Config.register_sky(sky.material)
	var streak := SunStreak.new()  # the sun's one streak (WP 15.9: Forward+ at High and Ultra)
	streak.name = "SunStreak"
	add_child(streak)
	streak.setup(sky)
	LoadProfile.mark("sky")
	Config.auto_changed.connect(func(t): hud.ticker(t, DeepFieldTheme.ICE, 14.0))
	core.build(terrain.params, territory, terrain.heightfield.core_height)
	# The package (WP 10.3): body, sixteen pads, die paddle and bank gates, from the territory's numbers only.
	qfn_body = QfnBody.new()
	qfn_body.name = "QfnBody"
	core.add_child(qfn_body)
	qfn_body.build(territory, func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - terrain.heightfield.core_height)
	guardians = RimGuardians.new()
	core.add_child(guardians)
	guardians.build(territory, func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - terrain.heightfield.core_height)
	guardians.stroke_done.connect(func(_k, text): hud.ticker(text, Color("#c9b6ff"), 9.0))
	guardians.loop_closed.connect(func(): hud.ticker("THE LOOP IS CLOSED · Gzhi → Skor → Bkag → Gcud → Khyil → Gul → Phye → Khor: the eight Srung-ma, all visited", Color("#ffd36b"), 12.0))
	await _step("core", "Reading the territory…")
	state = TerritoryState.new()
	state.name = "State"
	add_child(state)
	state.changed.connect(_on_state_changed)
	state.setup(territory)
	hud.bind(String(territory["address"]), state, sky)
	if OS.get_cmdline_user_args().has("--card-plate") and hud.card:  # a shot of her plate's forms on the card (WP 21.8)
		hud.card.set_exhibits_open(true, false)
	await _step("state+hud", "The skyline…")
	columns = BarColumns.new()
	columns.name = "BarColumns"
	var core_y := terrain.heightfield.core_height
	columns.setup(DeepField.to_color(terrain.params["color"]), func(x, z): return terrain.get_height_at(x, z) - core_y)
	core.add_child(columns)
	development = DevelopmentSite.new()
	development.name = "Development"
	development.setup(DeepField.to_color(terrain.params["color"]), territory)
	core.add_child(development)
	await _step("skyline", "The Void monolith…")
	monolith = VoidMonolith.new()
	monolith.name = "VoidMonolith"
	add_child(monolith)
	monolith.build(territory)
	monolith.position = Vector3(MONOLITH_AT.x, terrain.get_height_at(MONOLITH_AT.x, MONOLITH_AT.y) - 0.2, MONOLITH_AT.y)
	monolith.look_at(Vector3(0.0, monolith.position.y, 0.0), Vector3.UP, true)
	CoreDressing.base_under(monolith, 2.4, 0.5, DeepFieldTheme.ICE)
	phenomena = Phenomena.new()
	phenomena.name = "Phenomena"
	add_child(phenomena)
	phenomena.setup(String(territory["address"]), core, hud, monolith, state, terrain.heightfield.core_height)
	weather = SkyWeather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(sky, $WorldEnvironment.environment, hud, terrain.get_height_at, String(territory["address"]), terrain.material)
	weather.season_changed.connect(func(t): hud.season = t)
	# Tracks in the dust (WP 15.7): while a storm's dust lies, you, the players the server shows here and driven vehicles print.
	dust_tracks = DustTracks.new()
	dust_tracks.name = "DustTracks"
	add_child(dust_tracks)
	dust_tracks.setup(terrain.get_height_at, Vector2(core.global_position.x, core.global_position.z), CoreDressing.PLAZA_R,
		func() -> Array:
			var out: Array = get_tree().get_nodes_in_group("remote_player")
			if player:
				out.append(player)
			if garage:
				out.append_array(garage.vehicles.values())
			return out,
		weather.dust_now)
	_add_core_fog(DeepField.to_color(terrain.params["color"]), terrain.heightfield.core_height)
	actions = CoreActions.new()
	actions.name = "Actions"
	add_child(actions)
	actions.setup(territory, state, core, hud, phenomena, monolith)
	actions.beat_confirmed.connect(func(_b): if embryo: embryo.on_beat())
	actions.su_measured.connect(func(_a, _b, _c, _d): if embryo: embryo.on_su())
	venue = VenueActions.new()
	venue.name = "Venue"
	add_child(venue)
	venue.setup(territory, state, hud)
	venue.swap_opener = func(): ReactorMoves.open_swap(self, "fornax", exchanges)  # WP 21.5: short of Fornax
	if hud.tracker:
		hud.tracker.rise_pressed.connect(_on_rise_pressed)
		hud.tracker.land_pressed.connect(open_war_table)  # WP 28.5: the NOW line's land goal
	venue.opened.connect(func(): player.process_mode = Node.PROCESS_MODE_DISABLED)
	venue.closed.connect(func(): if view_mode == "": player.process_mode = Node.PROCESS_MODE_INHERIT)
	await _step("monolith+actions", "The arcade…")
	arcade = ArcadeFront.new()
	arcade.name = "Arcade"
	core.add_child(arcade)
	var tier0 := _early_tier()  # build only what exists (WP 13.7): the measured tier picks camp or block at once
	arcade.build(String(territory["address"]), DeepField.to_color(terrain.params["color"]), territory, tier0)
	arcade.position = Vector3(ArcadeFront.AT.x, terrain.get_height_at(core.global_position.x + ArcadeFront.AT.x, core.global_position.z + ArcadeFront.AT.y) - core_y - 0.3, ArcadeFront.AT.y)
	arcade.look_at(core.global_position + Vector3(0.0, arcade.global_position.y - core.global_position.y, 0.0), Vector3.UP, true)
	ledger = LedgerFront.new()  # the Post Office (the Ledger Quarter), due east of the Core
	ledger.name = "PostOffice"
	core.add_child(ledger)
	ledger.build(territory, tier0, DeepField.to_color(terrain.params["color"]))
	ledger.position = Vector3(LedgerFront.AT.x, terrain.get_height_at(core.global_position.x + LedgerFront.AT.x, core.global_position.z + LedgerFront.AT.y) - core_y - 0.3, LedgerFront.AT.y)
	ledger.look_at(core.global_position + Vector3(0.0, ledger.global_position.y - core.global_position.y, 0.0), Vector3.UP, true)
	arena = ArenaFront.new()  # her bear arena (WP 17.3), due west of the Core: the Post Office's mirror
	arena.name = "Arena"
	core.add_child(arena)
	arena.build(territory, tier0, DeepField.to_color(terrain.params["color"]))
	arena.position = Vector3(ArenaFront.AT.x, terrain.get_height_at(core.global_position.x + ArenaFront.AT.x, core.global_position.z + ArenaFront.AT.y) - core_y - 0.3, ArenaFront.AT.y)
	arena.look_at(core.global_position + Vector3(0.0, arena.global_position.y - core.global_position.y, 0.0), Vector3.UP, true)
	ssang_rig = SsangRig.new()  # WP 26.1: between the arcade and the vehicle pad, facing the Heart
	core.add_child(ssang_rig)
	ssang_rig.build(DeepField.to_color(terrain.params["color"]))
	ssang_rig.qing = String(territory["address"]).to_lower()
	ssang_rig.position = Vector3(SsangRig.AT.x, terrain.get_height_at(core.global_position.x + SsangRig.AT.x, core.global_position.z + SsangRig.AT.y) - core_y, SsangRig.AT.y)
	ssang_rig.look_at(core.global_position + Vector3(0.0, ssang_rig.global_position.y - core.global_position.y, 0.0), Vector3.UP, true)
	nym_sign = NymSign.new()  # WP 26.8: the acronym game's round on the plaza, the Ssang rig's mirror
	core.add_child(nym_sign)
	nym_sign.qing = String(territory["address"]).to_lower()
	nym_sign.position = Vector3(NymSign.AT.x, terrain.get_height_at(core.global_position.x + NymSign.AT.x, core.global_position.z + NymSign.AT.y) - core_y, NymSign.AT.y)
	nym_sign.build(0.0)
	nym_sign.look_at(core.global_position + Vector3(0.0, nym_sign.global_position.y - core.global_position.y, 0.0), Vector3.UP, true)
	var props := PlazaProps.new()  # the plaza furnished: streetlamps round the kerb, benches facing the Heart
	plaza_props = props
	core.add_child(props)
	props.build(DeepField.to_color(terrain.params["color"]))
	var dress := TownDress.of(territory)  # the town dressed in its token (WP 13.8): banners on the plaza's lamps
	var banners := TownBanners.new()
	core.add_child(banners)
	banners.build(dress, DeepField.to_color(terrain.params["color"]))
	Inspector.register(banners, "Town dressing", TownDress.explain(dress))
	PlazaProps.cluster(arcade, Vector3(6.4, 0.0, 0.9), -0.3)
	PlazaProps.cluster(ledger, Vector3(-6.0, 0.0, 0.9), 0.4)
	PlazaProps.cluster(arena, Vector3(-6.2, 0.0, 1.0), 0.3)
	arcade_roof = ArcadeRoof.new()  # Galactic Golf on the arcade's roof (every territory; LEARNINGS §36)
	arcade_roof.name = "ArcadeRoof"
	arcade.add_child(arcade_roof)
	arcade_roof.setup(String(territory["address"]), hud, player, DeepField.to_color(terrain.params["color"]))
	if roof_crowd_preview >= 0:
		arcade_roof.onlookers.show_preview(roof_crowd_preview)
	await _step("arcade", "The Affection Fair…")
	# The Affection Fair: rides paid in Ⓐ to this QING, sized by Development
	fair = FairSite.new()
	fair.name = "AffectionFair"
	core.add_child(fair)
	fair.setup(String(territory["address"]), hud, player,
		func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core_y,
		DeepField.to_color(terrain.params["color"]), terrain.material)
	fair.set_dev_tier(0)
	await _step("fair", "The vehicle pad…")
	# The vehicle pad near arrival (unlocks from the viewer's own chain state)
	garage = GarageSite.new()
	garage.name = "Garage"
	core.add_child(garage)
	garage.setup(String(territory["address"]), hud, player, state,
		func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core_y,
		func(x, z): return terrain.get_height_at(x, z), DeepField.to_color(terrain.params["color"]), terrain.material,
		[[Vector2(fair.position.x, fair.position.z), FairSite.RADIUS + 10.0]])
	await _step("garage", "The skyline landmark…")
	_add_landmark(core_y)
	await _step("landmark", "The exchanges…")
	# --- Exchanges: the Swap Hall (PulseX) and the YUE Exchange (the tower's sky lobby)
	exchanges = Exchanges.new()
	exchanges.name = "Exchanges"
	core.add_child(exchanges)
	exchanges.setup(territory, hud, player, func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core_y,
		DeepField.to_color(terrain.params["color"]), terrain.material,
		[[Vector2(fair.position.x, fair.position.z), FairSite.RADIUS], [Vector2(garage.position.x, garage.position.z), GarageSite.RADIUS]], landmark)
	# --- end Exchanges
	qfn_body.set_quarters(QfnQuarters.audit(_qfn_sites()))
	await _step("exchanges", "Development…")
	chat_life = ChatLife.new()
	chat_life.name = "ChatLife"
	core.add_child(chat_life)
	chat_life.setup(core, columns, state, player, DeepField.to_color(terrain.params["color"]))
	await _apply_development_snapshot()
	await _step("development", "Panels and the score…")
	lattice = WorldLattice.new()
	lattice.name = "WorldLattice"
	lattice.territory = territory
	core.add_child(lattice)
	lattice.build(DeepField.to_color(terrain.params["color"]))
	actions.lattice = lattice
	Alerts.land_events.connect(_on_land_events)  # WP 29.2: a take here flares at its cell
	Alerts.raid_events.connect(_on_raid_events)  # WP 29.6: a struck raid here bursts from the plinth
	Alerts.land_crowned.connect(_on_land_crowned)  # WP 30.2: a season's land crown decided
	if bool(territory.get("keep", false)):  # WP 30.1: whose keep this is, and why nothing rises here
		var parent := String(Registry.get_territory(String(territory.get("keep_of", ""))).get("name", ""))
		hud.ticker(KeepBook.visit_line(territory, parent, _holder_words({"wallet": String(territory.get("creator", ""))})), Color("#e8dcc0"), 40.0)
	if Config.last_note != "":
		hud.ticker(Config.last_note, DeepFieldTheme.ICE, 14.0)
		Config.last_note = ""
	World.launched.connect(func(_a): hud.ticker("WORLD DEPLOYED · verified on-chain · block %d" % World.block, Color("#ffd27a"), 120.0))
	World.start()
	score = TerritoryScore.new()
	score.name = "Score"
	add_child(score)
	if view == "" or OS.get_cmdline_user_args().has("--score"):
		score.play_for(String(territory["address"]), terrain.params, String(territory.get("entropy", "1")), QfnPackage.of(territory).get("edo"))
		var detent = QfnPackage.of(territory).get("edo")
		var life := ScoreLife.new()  # a note per block, a swell when bars move, her drum, cymbal and Plein Jeu on a Beat
		life.name = "ScoreLife"
		add_child(life)
		life.setup(terrain.params, String(territory.get("entropy", "1")), weather, state, actions, detent, core.heart)
		if guardians:  # WP 20.3: her Doncamatic grid on the awake Srung-ma
			var gv := GuardianVoices.new()
			guardians.add_child(gv)
			gv.setup(guardians, Edo22.tonic(detent) if detent != null else life.root * 0.5)
	var steps := player.get_node_or_null("Footsteps")
	if steps:
		steps.surface_fn = func() -> String:
			var d := Vector2(player.global_position.x - core.global_position.x, player.global_position.z - core.global_position.z).length()
			return Footsteps.surface_at(d, CoreDressing.PLAZA_R, false)
	_panels = CanvasLayer.new()
	_panels.name = "Panels"
	_panels.layer = PANELS_LAYER
	add_child(_panels)
	help = ControlsHelp.new()
	help.position = Vector2(20, 240)
	_panels.add_child(help)
	opportunities = OpportunitiesPanel.new()
	opportunities.set_anchors_preset(Control.PRESET_CENTER)
	opportunities.position = Vector2(-310, -320)
	_panels.add_child(opportunities)
	Session.lead_changed.connect(func(lost, gained, block):
		for a in lost:
			hud.ticker("LEAD LOST · %s · someone passed you · block %d" % [String(Registry.get_territory(a).get("name", a)), block], Color("#ff8fa0"), 60.0)
		for a in gained:
			hud.ticker("LEAD TAKEN · %s · block %d" % [String(Registry.get_territory(a).get("name", a)), block], Color("#ffd27a"), 60.0))
	guide = GuidePanel.new()
	guide.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	guide.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # the right edge stays on screen however wide a page is
	guide.offset_right = -16
	guide.offset_left = -16 - 520
	guide.offset_top = 130
	guide.anchor_bottom = 1.0
	guide.offset_bottom = -110  # above the HERE line and the key hints
	guide.fit_screen()
	_panels.add_child(guide)
	pause = PauseMenu.new()
	_panels.add_child(pause)
	pause.build(["resume", "games", "you", "pack", "levels", "lamps", "journey", "report", "book", "opps", "notes", "controls", "guide", "tour",
		"inspect"] + (["photo", "photos"] if FirstHour.over() else []) + ["settings", "field", "front_door", "quit"])
	pause.resumed.connect(_resume)
	pause.picked.connect(_on_pause_pick)
	if view == "":
		Acts.set_flag("", "arrived")
	actions.opened.connect(func(): player.process_mode = Node.PROCESS_MODE_DISABLED)
	actions.closed.connect(func(): if view_mode == "": player.process_mode = Node.PROCESS_MODE_INHERIT)
	Session.changed.connect(_on_state_changed)
	GameManager.territory_address = String(territory["address"])
	GameManager.territory_name = String(territory.get("name", ""))
	await _step("panels", "The borders and the neighbours…")
	# The player arrives in front of the Room's door.
	var core_h := terrain.heightfield.core_height
	player.position = Vector3(0.0, core_h + 1.0, 16.0)
	player.rotation.y = 0.0
	if player.has_method("set_terrain_generator"):
		player.set_terrain_generator(terrain)
	# --- Borders (BorderRing): neighbouring QINGs beyond force fields; a border crossing lands here.
	border = BorderRing.new()
	border.name = "Borders"
	add_child(border)
	border.setup(territory, terrain, player if view == "" else null, hud if view == "" else null)
	if lattice:  # WP 35.1: the neighbours' colours rise over the border once the sides are read
		lattice.war_read.connect(func(r): if is_instance_valid(border): border.set_war(r.get("tally", {})))
		if not (lattice.war as Dictionary).is_empty():
			border.set_war(lattice.war)
	weather.polled.connect(border.weather_from)  # their weather, named over the field (IDEAS #10)
	if view == "":
		border.place_arrival()
	# --- end Borders
	await _step("borders", "Roads…")
	if view == "":
		_back_door = Travel.take_door(false)  # back out of a place: out of the same building's door (once built)
	roads = TerritoryRoads.new()
	roads.name = "Roads"
	add_child(roads)
	_build_roads()
	# Her segments marked on the land (LEARNINGS §60): a stele in each quarter shaped by one, off the road out.
	steles = QuarterSteles.new()
	add_child(steles)
	var cxz := Vector2(core.global_position.x, core.global_position.z)
	steles.build(SpecimenBook.finds_of(territory), core,
		func(x, z): return terrain.get_height_at(cxz.x + x, cxz.y + z) - core.global_position.y,
		func(x, z): return RockField.road_distance(roads.field, cxz.x + x, cxz.y + z))
	steles.refresh(SpecimenBook.found(Session.wallet))
	_build_rocks()
	# Her engine house (east, her Machine kingdom) and her trigrams' summits (LEARNINGS §64).
	var rel_h := func(x, z): return terrain.get_height_at(cxz.x + x, cxz.y + z) - core.global_position.y
	engine_house = EngineHouse.new()
	add_child(engine_house)
	engine_house.build(territory, core, rel_h, func(x, z): return RockField.road_distance(roads.field, cxz.x + x, cxz.y + z))
	engine_house.set_omega(state.omega)
	state.changed.connect(func(): if engine_house: engine_house.set_omega(state.omega))
	# WP 27.2: this season's best pairs at this engine, on the back wall under the work board, right of the sight glass.
	PairBoard.hang(engine_house, "engine2", engine_house.engine_i, String(EngineSim.ENGINES[engine_house.engine_i].name),
		Vector3(6.35, 3.05, -5.04), Vector3(6.35, 3.05, 0.0), Vector2(2.4, 2.6))
	OpenSeatMark.place(engine_house, "engine2", Vector3(0.0, 0.0, 3.6))  # WP 27.3: who waits for a partner here
	# Her furnace fires on what was measured: a Su's re-read bars (near the house, or started at its desk), a Fuel's receipt.
	actions.su_measured.connect(func(_a, _b, _c, _d): _read_etch.call_deferred(true))  # your tower's "SU <block>" (TowerEtch)
	actions.su_measured.connect(func(_a, _b, _c, _d):
		if engine_house and (engine_house.armed or (player and Vector2(player.global_position.x, player.global_position.z).distance_to(engine_house.door) < 45.0)):
			engine_house.armed = false
			engine_house.fire(1.0))
	venue.fuelled.connect(func(_b):
		if engine_house and engine_house.armed:
			engine_house.armed = false
			engine_house.fire(0.7))
	summits = Summits.new()
	add_child(summits)
	summits.build(core, rel_h, QingdomLand.trigrams(QfnPackage.of(territory).get("hexagram")))
	her_spots = HerGameSpots.new()
	add_child(her_spots)
	her_spots.setup(hud if view == "" else null, player)
	# Her furnace (LEARNINGS §65): the door's desk: stoke (Su), feed (Fuel), your flywheel (Fornax on your LAU), practice.
	her_spots.add("engine", engine_house.door, 7.0, "the furnace: stoke it, feed it, run the %s" % String(EngineSim.ENGINES[engine_house.engine_i].name),
		func():
			var d := FurnaceDesk.new()
			d.territory = territory
			d.state = state
			d.actions = actions
			d.venue = venue
			d.exchanges = exchanges
			d.spots = her_spots
			d.house = engine_house
			d.room = engine_room
			return d)
	her_spots.add("engine_practice", engine_house.door, 0.0, "",
		func():
			var p := EnginePanel.new()
			p.title = "ENGINE HOUSE"
			p.accent = Color("#ffb347")
			p.engine_i = engine_house.engine_i
			p.seed = (String(territory["address"]) + str(Time.get_ticks_msec())).hash()
			p.best_key = String(territory["address"]).to_lower()
			p.qing = String(territory["address"]).to_lower()
			return engine_room(p))
	# WP 26.3: inside the house, between the throttle stand and the inflow wheel: run the engine (practice).
	her_spots.add("engine_stand", engine_house.stand_spot(), 2.2, "run the %s (practice; a paid run at the desk by the door)" % String(EngineSim.ENGINES[engine_house.engine_i].name),
		func(): return _engine_stand())
	if Invites.take_seat(String(territory["address"])) == "engine2":  # WP 26.3b: arrived for a run for two
		get_tree().create_timer(2.0).timeout.connect(engine_for_invite)
	# Nym on the plaza (WP 26.8): Use before the sign answers the round (the Nym panel; the line goes through the chat bar).
	if nym_sign:
		var ns := nym_sign.global_transform * Vector3(0, 0, 3.0)
		her_spots.add("nym_sign", Vector2(ns.x, ns.z), NymSign.REACH, "answer the round: one word for each letter (a room line, judged by the contract)",
			func(): return NymLayer.new())
	# The Ssang rig (WP 26.1): Use at its rail plays (your match, a match to watch, or practice); at the keeper's station, two at one keyboard.
	if ssang_rig:
		her_spots.add("ssang_rig", ssang_rig.spot(SsangRig.PLAY_SPOT), 3.2, "Ssang on the rig: your match, a match to watch, or practise",
			func(): return _rig_play("auto"))
		her_spots.add("ssang_rig_duo", ssang_rig.spot(SsangRig.DUO_SPOT), 1.3, "Ssang: two players at this keyboard",
			func(): return _rig_play("duo"))
		her_spots.add("ssang_rig_net", ssang_rig.spot(SsangRig.PLAY_SPOT), 0.0, "", func(): return _rig_play("net_preview"))  # tools only
	# Regolith Rally (LEARNINGS §61): the start arch at the pad, checkpoints out to every quarter and place.
	if garage and (view == "" or OS.get_cmdline_user_args().has("--rally")):
		rally = RallySite.new()
		add_child(rally)
		var rp: Array = []
		for p in _road_places():
			if String(p["name"]) != "vehicle pad" and String(p["name"]) != "landing ring":
				rp.append({"name": String(p["name"]), "at": p["at"], "r": float(p.get("r", 0.0))})
		rally.setup(String(territory["address"]), garage, core, hud, player,
			func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core.global_position.y, rp)
		rally.changed.connect(func(): hud.compass.set_places(_compass_places()))
	await _step("roads", "Markers and the Steward…")
	# --- Online (Net): other players here, free chat and voice; nothing when offline.
	if view == "":
		var presence := NetPresence.new()
		_presence = presence
		presence.name = "NetPresence"
		presence.wake_tonic = Edo22.tonic(QfnPackage.of(territory).get("edo"))  # WP 20.4: arrivals' bears wake here
		add_child(presence)
		presence.setup(String(territory["address"]), player, hud)
		presence.watch_chain(state)  # the activity feed's chain facts here (Hypobar rises, fair scores)
	# --- end Online
	# --- Acts (scripts/world/play/): markers at the buildings, the Steward, the tracker.
	var meet := MeetingBeacon.new()  # WP 15.2: a meeting called in this room, while it is on
	meet.name = "MeetingBeacon"
	core.add_child(meet)
	meet.setup(String(territory["address"]))
	act_loop = ActLoop.new()
	act_loop.name = "ActLoop"
	core.add_child(act_loop)
	act_loop.setup(territory, state, core, hud, actions, border, columns, player,
		func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core_y, view != "")
	# --- end Acts
	# Her Specimen Book (LEARNINGS §60): what you find walking here goes in your book (F6).
	if view == "" or OS.get_cmdline_user_args().has("--book-write"):
		book = BookWatch.new()
		add_child(book)
		book.setup(territory, player, core, hud, guardians, weather)
		book.found.connect(func(_id):
			hud.compass.set_places(_compass_places())  # a find leaves the compass
			if steles:
				steles.refresh(SpecimenBook.found(Session.wallet)))
		book.expedition_done.connect(func(_id): hud.compass.set_places(_compass_places()))
		if rally:
			rally.finished.connect(func(_ms, _kind): book.expedition_event("rally"))  # Daily Expeditions (LEARNINGS §62)
		book.summits = summits  # standing on a range's top: her trigram's summit
	_add_town_search(core_y)
	await _step("acts", "Detail and labels…")
	# Props end where they'd cover a few pixels (the fair, garage, halls from afar); state-sized
	# geometry (the skyline towers, development) is never culled by size.
	var cull := DetailCull.new()
	cull.name = "DetailCull"
	add_child(cull)
	cull.skip(columns)
	cull.skip(development)
	cull.watch(core)
	var legible := LegibleLabels.new()  # billboard labels keep a readable size from afar
	legible.name = "LegibleLabels"
	add_child(legible)
	legible.watch(core)
	LoadProfile.mark("cull")
	await _ground_ready()
	_add_bog()
	view_mode = view
	if view == "":
		player.process_mode = Node.PROCESS_MODE_INHERIT
		# Play: the player's camera. (With no current camera, Godot would pick
		# the first in tree order: the preview camera, under the ground.)
		camera.queue_free()
		var pc: Camera3D = player.get_node_or_null("CameraRig/SpringArm3D/Camera3D")
		if pc:
			pc.current = true
	else:
		_frame(view)  # screenshot/preview: fixed camera, no player
		camera.current = true
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.visible = false
		hud.visible = view == "hud"
	hud.compass.set_places(_compass_places())
	hud.compass.place_clicked.connect(_walk_to)
	hud.set_verbs("territory")
	ChatFeed.set_verbs("territory", _do_verb)
	ChatFeed.posted.connect(_on_motto_posted)  # WP 23.1: a 📜 line posted here reads the motto again
	_add_plaza_life()
	# Day and night (the block clock): the towers' windows, the fair's lights and the aurora follow.
	sky.night_changed.connect(_on_night)
	_on_night(sky.night())
	LoadProfile.report(String(territory.get("name", "")))
	is_built = true
	get_viewport().disable_3d = false
	build_progress.emit(1.0, "Entering…")
	built.emit()
	if _state_dirty:
		_on_state_changed()
	if _back_door != "":
		_arrive_from(_back_door)
	elif view == "":
		_first_landing()
		_bear_wakes()
		if not Levels.tool_run():
			_practice_stop()
	if view == "" and OS.get_cmdline_user_args().has("--photo"):  # tools: photo mode's frame and strip
		_toggle_photo()
	if OS.get_cmdline_user_args().has("--controls"):  # tools: Settings › Controls… (the key remapper)
		_toggle_settings()
		_settings._open_controls()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--settings-tab="):  # tools: Settings open on that page
			_toggle_settings()
			_settings.show_tab(a.substr(15))


## A practice journey (WP 13.11): arriving here stamps its next stop when this QING is it (JourneyArrival).
func _practice_stop() -> void:
	var r := await JourneyArrival.stamp_here(self, String(Session.wallet), String(territory.get("address", "")))
	if not r["stamped"] or not is_inside_tree():
		return
	var j: Dictionary = r["journey"]
	var i: int = r["index"]
	var msg := "🛞 PRACTICE · STOP %d OF %d REACHED · block %d" % [i + 1, (j["stops"] as Array).size(), int(r["block"])]
	if Journey.done(j):
		msg += " · the end of the trail (%s files it)" % ControlsHelp.key_of("journey")
	else:
		var e := Journey.event(j, i)
		if not e.is_empty():
			msg += " · on the road: %s (%s)" % [e["title"], ControlsHelp.key_of("journey")]
	hud.ticker(msg, Color("#ffd27a"))


# --- WP 20.4: your bear wakes (BearWake, BearFigure) -----------------------------------------------------------------

const WAKE_AFTER_S := 2.4  ## after the warp's card has gone: the arrival settles first
const WAKE_WAIT_S := 8.0   ## how long it waits for its registers (TardigradeBook) before the plain tone


func _player_model() -> HumanAvatar:
	return player.get_node_or_null("PlayerModel") as HumanAvatar if player else null


func _me_core() -> Vector2:
	return Vector2(player.global_position.x - core.global_position.x, player.global_position.z - core.global_position.z)


## On arrival (a warp, not a door): your bear traces its YI figure with its three notes while the town's unread things
## flash nearest first; unread registers: one plain tone; no LAU: nothing. Tools: --bear-wake=<s> holds it at s seconds.
func _bear_wakes() -> void:
	var at_s := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bear-wake="):
			at_s = float(a.substr(12))
	var args := OS.get_cmdline_args()
	if at_s < 0.0 and (args.has("-s") or args.has("--script")):  # a tool run (Levels.tool_run, which a tool can't compile)
		return
	var model := _player_model()
	if model == null or Session.wallet == "":
		return
	if at_s < 0.0:
		await get_tree().create_timer(WAKE_AFTER_S).timeout
	var waited := 0.0
	while is_inside_tree() and waited < WAKE_WAIT_S and model.tardigrade.is_empty() \
			and not TardigradeBook.state_of(Session.wallet) in ["none", "failed"]:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	if not is_inside_tree() or not is_instance_valid(model):
		return
	var plan := BearWake.plan(model.tardigrade, "ok" if not model.tardigrade.is_empty() else TardigradeBook.state_of(Session.wallet))
	if plan.is_empty():
		return
	BearFigure.start(model, plan, Edo22.tonic(QfnPackage.of(territory).get("edo")), at_s)
	if town_search:
		town_search.echo_from(_me_core(), maxf(at_s, 0.0))
	if at_s >= 0.0:  # tools: a still, from in front of the bear and a little to its right
		var cam := Camera3D.new()
		cam.name = "BearWakeCamera"
		add_child(cam)
		cam.global_position = model.to_global(Vector3(-0.9, 1.75, 3.0))
		cam.look_at(model.to_global(Vector3(-0.1, 1.3, 0.5)))
		cam.fov = 50.0
		cam.current = true


## Each frame: your bear tilts its head (her eight degrees) toward the nearest thing here you haven't looked at.
func _bear_tilt() -> void:
	var model := _player_model()
	if model == null:
		return
	var i := town_search.nearest_unread(_me_core()) if town_search and not model.tardigrade.is_empty() else -1
	if i < 0:
		model.head_tilt = 0.0
		return
	var f := model.global_basis.z
	model.head_tilt = BearWake.tilt(_me_core(), Vector2(f.x, f.z), town_search.spots[i]["at"])


## The first ever arrival (this machine): the tour, after the warp's card has gone.
## Tools: --tour=N stands at step N with its card.
func _first_landing() -> void:
	var n := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tour="):
			n = int(a.substr(7))
	if n < 0 and (FirstLanding.toured() or not Config.is_interactive()):
		return
	tour = FirstLanding.new()
	tour.name = "FirstLanding"
	add_child(tour)
	tour.setup(player, core, hud)
	if n >= 0:
		tour.preview(n)
		return
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and not DoorSequence.active_in(self) and player.process_mode == Node.PROCESS_MODE_INHERIT:
		tour.start()


func _start_tour() -> void:
	if tour == null:
		tour = FirstLanding.new()
		tour.name = "FirstLanding"
		add_child(tour)
		tour.setup(player, core, hud)
	tour.start()


## One stage done: timed (LoadProfile), reported (build_progress), and in a staged build
## a frame is yielded once this frame's build budget is spent.
func _step(stage: String, next_text: String) -> void:
	LoadProfile.mark(stage)
	_stage_i += 1
	build_progress.emit(minf(1.0, float(_stage_i) / float(BUILD_STAGES)), next_text)
	if not _staged:
		return
	var fade := get_tree().root.get_node_or_null("ScreenFade")
	if fade and fade.has_method("alpha") and fade.alpha() > 0.0:
		fade.set_alpha(fade.alpha())  # a door's fade to black holds until the world is built
	if Time.get_ticks_usec() - _frame_t0 > FRAME_BUDGET_US:
		await get_tree().process_frame
		_frame_t0 = Time.get_ticks_usec()


## The ground's mesh is built on a worker thread (DeepFieldTerrain): wait for it.
func _ground_ready() -> void:
	while not terrain.mesh_ready():
		if not _staged:
			terrain.finish_mesh()
			return
		await get_tree().process_frame


## A loading cover when no warp brought us here (back from the Field, out of a door): the
## world isn't seen half-built. The warp shows its own card instead.
func _cover() -> void:
	if get_tree().root.get_node_or_null("Warp") != null:
		return
	var c := LoadingCover.new()
	c.name = "LoadingCover"
	get_tree().root.add_child(c)
	c.follow(self, String(territory.get("name", "")))


func _exit_tree() -> void:
	if _staged and not is_built and get_viewport():
		get_viewport().disable_3d = false  # left mid-build: the next scene draws


func _frame(view: String) -> void:
	var core_h := terrain.heightfield.core_height
	if view == "hud":
		camera.position = Vector3(0.0, core_h + 2.5, 34.0)
		camera.look_at(Vector3(0.0, core_h + 6.0, 0.0))
		camera.fov = 65.0
	elif view == "plaza_top":  # the plaza from straight above, out to the ring road (sites for new things)
		camera.position = Vector3(0.0, core_h + 150.0, 0.001)
		camera.look_at(Vector3(0.0, core_h, 0.0), Vector3(0, 0, -1))
		camera.fov = 50.0
	elif view == "ground":
		camera.position = Vector3(0.0, core_h + 2.0, 40.0)
		camera.look_at(Vector3(0.0, core_h + 40.0, -170.0))
		camera.fov = 70.0
	elif view.begins_with("stele") and steles:
		# Her segment's stele in a quarter (LEARNINGS §60): --view=stele[:north|east|south|west]
		var all: Dictionary = steles.get("_steles")
		var side := view.substr(6) if view.length() > 6 else ("west" if all.has("west") else String(all.keys()[0]) if not all.is_empty() else "")
		if all.has(side):
			var r: Node3D = all[side].root
			var fwd := r.global_transform.basis.z
			var eye := r.global_position + fwd * 9.0 + r.global_transform.basis.x * 3.0
			eye.y = terrain.get_height_at(eye.x, eye.z) + 2.2
			camera.position = eye
			camera.look_at(r.global_position + Vector3(0, 3.2, 0))
			camera.fov = 58.0
	elif view == "rally" and rally:
		# Regolith Rally (LEARNINGS §61): behind the start arch, looking out along the course at the first beams
		rally.preview()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--rally-ghost"):
				rally.preview_ghost(a.get_slice("=", 1) if a.contains("=") else "rover")
		var st := core.global_position + Vector3(rally._start.x, 0, rally._start.y)
		var first: Vector2 = rally.cps[0]["at"]
		var dir := (Vector2(first.x, first.y) - rally._start).normalized()
		var perp := Vector3(-dir.y, 0, dir.x)
		var eye := st + perp * 15.0 - Vector3(dir.x, 0, dir.y) * 8.0
		eye.y = terrain.get_height_at(eye.x, eye.z) + 3.0
		camera.position = eye
		var tgt := st + Vector3(dir.x, 0, dir.y) * 50.0
		tgt.y = terrain.get_height_at(tgt.x, tgt.z) + 6.0
		camera.look_at(tgt)
		camera.fov = 66.0
	elif view == "power" and roads and not roads.roads.is_empty():
		# Power out along the roads (UtilityLines): beside the first road where it is ~150 m out, looking along it
		var c2 := Vector2(core.global_position.x, core.global_position.z)
		var best := Vector2.ZERO
		var nxt := Vector2.ZERO
		for l in roads.roads:
			for i in (l as PackedVector2Array).size() - 1:
				if absf((l[i] - c2).length() - 150.0) < absf((best - c2).length() - 150.0):
					best = l[i]
					nxt = l[i + 1]
		var d := (nxt - best).normalized()
		var eye2 := best - d * 30.0 + Vector2(-d.y, d.x) * 14.0
		camera.position = Vector3(eye2.x, terrain.get_height_at(eye2.x, eye2.y) + 4.0, eye2.y)
		var tg := best + d * 40.0
		camera.look_at(Vector3(tg.x, terrain.get_height_at(tg.x, tg.y) + 4.0, tg.y))
		camera.fov = 62.0
	elif view == "lobby" and columns:
		# A tower's lobby and its directory (IDEAS #16): in front of the tallest player's podium, once the bars are read
		var aim := func() -> void:
			var best: Dictionary = {}
			for w in columns.get("_cols"):
				var cc: Dictionary = columns.get("_cols")[w]
				if best.is_empty() or float(cc.get("h", 0.0)) > float(best.get("h", 0.0)):
					best = cc
			if best.is_empty():
				return
			var r: Node3D = best.root
			var f := -r.global_transform.basis.z
			camera.global_position = r.global_position + f * (float(best.get("w", 6.0)) * 0.5 + 8.0) + Vector3(0, 2.6, 0)
			camera.look_at(r.global_position + Vector3(0, 2.6, 0))
			camera.fov = 55.0
		for i in 12:
			get_tree().create_timer(1.0 + i).timeout.connect(aim)
	elif (view == "engine" or view == "engine_desk") and engine_house:
		# Her engine house (LEARNINGS §64): before its door, or (engine_desk) its control desk open (PREVIEW: nothing kept)
		var dr := Vector3(engine_house.door.x, 0.0, engine_house.door.y)
		var away := (dr - engine_house.global_position).normalized()
		var eye := dr + away * 24.0 + Vector3(away.z, 0, -away.x) * 12.0
		eye.y = maxf(terrain.get_height_at(eye.x, eye.z), engine_house.global_position.y) + 4.0
		camera.position = eye
		camera.look_at(engine_house.global_position + Vector3(0, 5.0, 0))
		camera.fov = 62.0
		if view == "engine_desk":  # her furnace's desk; with --her-play, her engine's practice run (PREVIEW)
			her_spots.open_spot.call_deferred("engine_practice" if OS.get_cmdline_user_args().has("--her-play") else "engine")
	elif view == "nym" and nym_sign:  # WP 26.8: the sign and its board from the plaza (read live; --nym-sign=preview: PREVIEW rows)
		var f := nym_sign.global_transform * Vector3(1.6, 2.6, 12.0)
		camera.position = f
		camera.look_at(nym_sign.global_transform * Vector3(1.6, 3.2, 0.0))
		camera.fov = 58.0
		if OS.get_cmdline_user_args().has("--nym-sign=preview"):
			nym_sign.preview = true
			nym_sign.show_now({"head": 28285470, "rnd": 28285440, "covered": true, "letters": {"state": "read", "letters": "BOW"},
				"rows": [{"mark": "✓", "first": true, "phrase": "Big Old Wolf", "who": "PREVIEW · bear A"},
					{"mark": "✗", "first": false, "phrase": "Bears on a wire", "who": "PREVIEW · bear B"},
					{"mark": "—", "first": false, "phrase": "Blue Owl Wings", "who": "PREVIEW · bear C"}]})
	elif view.begins_with("ssang_rig") and ssang_rig:  # WP 26.1: the rig from the plaza; --rig[=solo|duo] plays it (PREVIEW)
		var eye := ssang_rig.global_transform * Vector3(-7.0, 4.5, 22.0)
		camera.global_position = eye
		camera.look_at(ssang_rig.global_transform * Vector3(0.0, 4.0, 0.0))
		camera.fov = 55.0
		for a in OS.get_cmdline_user_args():
			if a == "--rig" or a.begins_with("--rig="):
				her_spots.open_spot.call_deferred({"--rig=duo": "ssang_rig_duo", "--rig=net": "ssang_rig_net"}.get(a, "ssang_rig"))
	elif view == "engine_room" and engine_house:  # WP 26.3: inside the house; with --her-play a practice run in it (PREVIEW)
		camera.global_transform = engine_house.room_view()
		camera.fov = 62.0
		if OS.get_cmdline_user_args().has("--her-play"):
			her_spots.open_spot.call_deferred("engine_practice")
	elif view == "bog_keeper" and her_spots:
		her_spots.open_spot.call_deferred("bog")
	elif view == "bog_case" and her_spots:  # WP 17.9: her combined case at the console (with --her-play: a run, PREVIEW)
		her_spots.open_spot.call_deferred("bog_case")
	elif view.begins_with("summit") and summits and not summits.tops.is_empty():
		# Her trigrams' summits: a cairn on a range's top, seen from below it
		var si := clampi(int(view.substr(7)) if view.length() > 7 else 0, 0, summits.tops.size() - 1)
		var top: Dictionary = summits.tops[si]
		var c3 := core.global_position + Vector3(top.at.x, float(top.h), top.at.y)
		var back := (Vector2(top.at) * -1.0).normalized()
		var eye2 := c3 + Vector3(back.x, 0, back.y) * 26.0
		eye2.y = maxf(terrain.get_height_at(eye2.x, eye2.z), c3.y) + 5.0
		camera.position = eye2
		camera.look_at(c3 + Vector3(0, 2, 0))
		camera.fov = 60.0
	elif view == "horizon" or view == "sun":
		# The weather's sky (WeatherForecast; LEARNINGS §26): out on the land at eye height, looking along the horizon
		# (curtains, storms) or, with "sun", straight at the sun (an eclipse's corona).
		var at := Vector3(0.0, 0.0, 150.0)
		at.y = terrain.get_height_at(at.x, at.z) + 1.7
		camera.position = at
		var sun_l := sky.get("_sun") as DirectionalLight3D
		if view == "sun" and float(sky.get("_fraction_override")) >= 0.0:
			sky._place_sun(float(sky.get("_fraction_override")))  # place it now (the sky's clock moves it next frame)
		if view == "sun" and sun_l:
			camera.look_at(at + sun_l.global_transform.basis.z * 100.0)  # a light shines along its −Z: the sun is behind it
		else:
			camera.look_at(at + Vector3(0.0, 22.0, -100.0))
		camera.fov = 70.0
	elif view == "land_near":
		# The ground just past the plaza at eye level: the Core plain, a tie-bar, the ring road, the rim (LEARNINGS §59)
		camera.position = Vector3(26.0, core_h + 1.7, 30.0)
		camera.look_at(Vector3(70.0, core_h + 0.5, 64.0))
		camera.fov = 65.0
	elif view == "wall":  # the Room's back wall: the last lines etched, each with its speaker's moiety (WP 15.3)
		camera.position = Vector3(0.0, core_h + 1.9, 1.6)
		camera.look_at(Vector3(0.0, core_h + 1.7, -TerritoryCore.ROOM_RADIUS))
		camera.fov = 62.0
	elif view == "plaque":  # the Room's risings plaque, right of the door (WP 21.3)
		var pd := Vector3(cos(deg_to_rad(TerritoryCore.PLAQUE_DEG)), 0.0, sin(deg_to_rad(TerritoryCore.PLAQUE_DEG)))
		camera.position = pd * (TerritoryCore.ROOM_RADIUS + 4.6) + Vector3(0.0, core_h + 2.0, 0.0)
		camera.look_at(pd * TerritoryCore.ROOM_RADIUS + Vector3(0.0, core_h + 2.0, 0.0))
		camera.fov = 60.0
	elif view == "season":  # the Room's season board, left of the door (WP 21.4)
		var sd := Vector3(cos(deg_to_rad(TerritoryCore.SEASON_DEG)), 0.0, sin(deg_to_rad(TerritoryCore.SEASON_DEG)))
		camera.position = sd * (TerritoryCore.ROOM_RADIUS + 4.6) + Vector3(0.0, core_h + 2.0, 0.0)
		camera.look_at(sd * TerritoryCore.ROOM_RADIUS + Vector3(0.0, core_h + 2.0, 0.0))
		camera.fov = 60.0
	elif view == "pennant":  # the ended season's winner's pennant over the Room (WP 21.4)
		camera.position = Vector3(15.0, core_h + 3.0, 19.0)
		camera.look_at(Vector3(6.0, core_h + 7.0, 2.0))
		camera.fov = 55.0
	elif view == "rising":  # from the plaza, facing the Room's door: the rising sign under the Heart, the plaque (WP 21.1/21.3)
		camera.position = Vector3(4.0, core_h + 2.0, 30.0)
		camera.look_at(Vector3(0.0, core_h + 6.5, 0.0))
		camera.fov = 60.0
	elif view == "heart":  # the Heart close: its rings carry her six lines, broken or solid (WP 19.1)
		var hp := core.heart.global_position if core.heart else Vector3(0.0, core_h + 11.0, 0.0)
		camera.global_position = hp + Vector3(3.2, 2.4, 7.6)
		camera.look_at(hp)
		camera.fov = 55.0
		if core.heart:  # held still so the lines read: the spin turns the gaps away from the lens
			core.heart.set_process(false)
	elif view == "her64":  # her 64 under the Heart, this land's ball lit (WP 20.12, HexagramInlay)
		camera.global_position = core.global_position + Vector3(0.0, 3.4, 3.2)
		camera.look_at(core.global_position + Vector3(0.0, 0.0, 0.2))
		camera.fov = 50.0
	elif view == "core":
		camera.position = Vector3(6.0, core_h + 4.0, 34.0)
		camera.look_at(Vector3(0.0, core_h + 8.0, 0.0))
		camera.fov = 60.0
	elif view == "lattice":
		# The WORLD lattice round the Heart from above: its cells' pillars and the keeps (WorldLattice, WP 14.6)
		camera.position = Vector3(24.0, core_h + 16.0, 28.0)
		camera.look_at(Vector3(0.0, core_h + 2.0, -3.0))
		camera.fov = 60.0
	elif view == "beam":
		# WP 35.1: the town's side to the sky: its beam over the Heart and its turning arms, from the plaza's edge
		camera.position = Vector3(-14.0, core_h + 3.0, 22.0)
		camera.look_at(Vector3(0.0, core_h + 26.0, 0.0))
		camera.fov = 74.0
	elif view == "sides":
		# WP 32.1: Raven against Eagle: a corner's standard in front, the board's tiles in their sides' colours, the seat beyond
		camera.position = Vector3(11.0, core_h + 9.0, 13.0)
		camera.look_at(Vector3(WorldLattice.STANDARD_AT, core_h + 4.5, WorldLattice.STANDARD_AT))
		camera.fov = 60.0
	elif view == "package":
		# The QFN-16 package (QfnBody): the south bank's gate, its lamps and pads, the rim beyond
		camera.position = Vector3(16.0, core_h + 9.0, 34.0)
		camera.look_at(Vector3(0.0, core_h + 5.0, 70.0))
		camera.fov = 60.0
	elif view == "monolith" and monolith:
		# The Void's monolith: her bare die, its bond wires to the lead frame (VoidMonolith)
		camera.global_position = monolith.to_global(Vector3(4.2, 2.6, 6.0))
		camera.look_at(monolith.to_global(Vector3(0.0, 2.4, 0.0)))
		camera.fov = 55.0
	elif view == "hubs":
		# The package's rim from above: its raised hubs (QfnBody.hub_spots) and pads
		camera.position = Vector3(-40.0, core_h + 38.0, 40.0)
		camera.look_at(Vector3(-70.0, core_h, 74.0))
		camera.fov = 60.0
	elif view == "skyline":
		# The skyline's tower names from mid range (LabelDeclutter keeps them apart)
		camera.position = Vector3(8.0, core_h + 6.0, 24.0)
		camera.look_at(Vector3(0.0, core_h + 15.0, -38.0))
		camera.fov = 60.0
	elif view == "fair_near" and fair:
		# Inside the fair's edge: near rides in full, the far side as FarProxy stand-ins
		var f2 := fair.global_position
		camera.position = f2 + Vector3(4.0, 7.0, -42.0)
		camera.look_at(f2 + Vector3(0.0, 6.0, 0.0))
		camera.fov = 65.0
	elif view == "fair" and fair:
		# Looking at the Affection Fair from its arrival side
		var f := fair.global_position
		camera.position = f + Vector3(0.0, 28.0, -95.0)
		camera.look_at(f + Vector3(0.0, 8.0, 0.0))
		camera.fov = 60.0
	elif view == "garage" and garage:
		camera.global_transform = garage.preview_transform()
		camera.fov = 62.0
	elif view.begins_with("border") and border:  # --view=border_n|e|s|w: across a force field
		border.frame_camera(camera, view.substr(7) if view.length() > 7 else "n")
	elif view == "steward" and act_loop:  # the Steward and the act markers at the Core
		camera.position = Vector3(10.5, core_h + 2.2, 19.5)
		camera.look_at(Vector3(1.0, core_h + 2.6, 6.0))
		camera.fov = 62.0
	elif view == "chat" and chat_life:  # the Room's front: echoes, bubbles, glow
		chat_life.frame(camera)
	elif view == "bog_console" and bog_console:  # WP 17.9: her GASP IV console beside the Sun
		var cp := bog_console.global_position
		var fwd := bog_console.global_transform.basis.z  # her model front (+Z) faces the Core
		camera.position = cp + fwd * 3.2 + Vector3(1.2, 1.9, 0.0)
		camera.look_at(cp + Vector3(0, 1.1, 0))
		camera.fov = 55.0
	elif view.begins_with("bog") and bog:  # --view=bog|bog_n|bog_e|bog_w: her Cedar Bog chips (south meadow by default)
		var side := view.substr(4) if view.length() > 4 else "s"
		var c: Vector2 = bog.patches.get(side, Vector2.ZERO)
		var out := c.normalized()
		var y := terrain.get_height_at(c.x, c.y)
		var eye := c - out * (13.0 if side == "e" else 9.0) + Vector2(out.y, -out.x) * 2.0
		camera.position = Vector3(eye.x, terrain.get_height_at(eye.x, eye.y) + 2.6, eye.y)
		camera.look_at(Vector3(c.x, y + (2.0 if side == "e" else 0.2), c.y))
		camera.fov = 55.0
	elif view == "banners":  # the town's banners (TownBanners, WP 13.8): from the plaza, out to a lamp and the arcade
		var la := deg_to_rad(PlazaProps.LAMP_ANGLES[0])
		var lamp := Vector3(cos(la), 0.0, sin(la)) * PlazaProps.LAMP_R
		camera.position = core.global_position + lamp * 0.45 + Vector3(-3.0, 2.2, -2.0)
		camera.look_at(core.global_position + lamp + Vector3(0.0, 2.9, 0.0))
		camera.fov = 62.0
	elif view == "habitat" and habitat_field and not habitat_field.spots.is_empty():  # her organism's kin (HabitatField)
		habitat_field.frame(camera, terrain.get_height_at)
	elif view == "relief":  # from the highest ground, back over the terraces
		terrain.frame_relief(camera)
	elif (view.begins_with("swap") or view.begins_with("yue")) and exchanges:
		exchanges.frame(view, camera)
	elif view == "golf" and arcade_roof and (golf_at == "arcade" or landmark == null or not landmark.has_tower()):
		_frame_arcade_golf.call_deferred()
	elif view == "storefront" and arcade:  # the arcade's front: her package round the block (PackageShell)
		camera.global_position = arcade.to_global(Vector3(-13.0, 11.0, 12.0))
		camera.look_at(arcade.to_global(Vector3(0.0, 3.5, -3.0)))
		camera.fov = 60.0
	elif view.begins_with("srungma") and guardians:  # --view=srungma[:k]: her guardian k (default: the first awake), its arcs to its pads
		var k := int(view.substr(8)) if view.length() > 8 else 4
		if view.length() <= 8:
			for i in RimGuardians.GUARDIANS.size():
				if String(guardians.states[i]["state"]) == "awake":
					k = i
					break
		var at: Vector2 = guardians.spots[k]
		var inward := -QfnBody.outward(RimGuardians.side_of(k))
		var eye := at + inward * 20.0 + Vector2(inward.y, -inward.x) * 7.0
		camera.global_position = core.to_global(Vector3(eye.x, terrain.get_height_at(core.global_position.x + eye.x, core.global_position.z + eye.y) - core.global_position.y + 6.0, eye.y))
		camera.look_at(core.to_global(Vector3(at.x, guardians._y(at) + 6.0, at.y) - Vector3(inward.x, 0, inward.y) * 6.0))
		camera.fov = 62.0
	elif view == "embryo" and embryo:  # her embryo at the paddle's north-west
		var e := core.to_global(Vector3(CoreEmbryo.AT.x, 0.0, CoreEmbryo.AT.y))
		var sz: float = [3.0, 5.0, 9.0, 18.0][maxi(embryo.stage, 0)]
		var away := CoreEmbryo.AT.normalized()  # from the plaza's west side: clear of the Heart and the towers' arc
		var side := Vector2(away.y, -away.x)
		camera.global_position = e + Vector3(side.x * sz * 1.0 - away.x * sz * 0.15, sz * 0.45 + 1.5, side.y * sz * 1.0 - away.y * sz * 0.15)
		camera.look_at(e + Vector3(0, sz * 0.32, 0))
		camera.fov = 58.0
	elif view == "skyline" and columns:  # the players' towers on their arc behind the Room, from the plaza
		camera.global_position = core.to_global(Vector3(9.0, 5.5, 16.0))
		camera.look_at(core.to_global(Vector3(-2.0, 13.0, -38.0)))
		camera.fov = 66.0
	elif view == "hall" and core:  # the Room's door from the plaza: a house's hall banners and name (WP 37.1; --halls=preview)
		camera.global_position = core.to_global(Vector3(4.5, 3.2, TerritoryCore.ROOM_RADIUS + 13.0))
		camera.look_at(core.to_global(Vector3(0.0, 4.2, TerritoryCore.ROOM_RADIUS)))
		camera.fov = 58.0
	elif view == "house_tower" and columns:  # the leader's tower from the plaza side: a house's arms hang toward the Core (WP 37.1)
		var t := columns.tower_of(String(state.board[0]["wallet"])) if state and not state.board.is_empty() else {}
		if not t.is_empty():
			var root: Node3D = t["root"]
			var th: float = t["height"]
			camera.global_position = root.to_global(Vector3(6.0, th * 0.62, -(16.0 + th * 0.35)))
			camera.look_at(root.to_global(Vector3(0.0, th * 0.8, 0.0)))
			camera.fov = 58.0
	elif view == "tower_close" and columns:  # the leader's tower (straight behind the Room), close
		var t := columns.tower_of(String(state.board[0]["wallet"])) if state and not state.board.is_empty() else {}
		var at := (t["root"] as Node3D).global_position if not t.is_empty() else core.to_global(Vector3(0, 0, -36))
		var th: float = t.get("height", 12.0) if not t.is_empty() else 12.0
		camera.global_position = at + Vector3(10.0, th * 0.35 + 2.0, 13.0)
		camera.look_at(at + Vector3(0, th * 0.5, 0))
		camera.fov = 60.0
	elif view == "pennants" and columns:  # the leader's mast top: its season pennants (WP 15.8; --pennants=N previews them)
		var t := columns.tower_of(String(state.board[0]["wallet"])) if state and not state.board.is_empty() else {}
		var at := (t["root"] as Node3D).global_position if not t.is_empty() else core.to_global(Vector3(0, 0, -36))
		var th: float = t.get("height", 12.0) if not t.is_empty() else 12.0
		camera.global_position = at + Vector3(7.0, th + 3.5, 8.0)
		camera.look_at(at + Vector3(0, th + 1.8, 0))
		camera.fov = 55.0
	elif view == "tracks" and dust_tracks:  # prints in the settled dust (WP 15.7; with --weather=dust:0.9, a PREVIEW walk + drive)
		var c := Vector3(core.global_position.x, 0.0, core.global_position.z)
		var at := Vector2(c.x + 4.0, c.z + CoreDressing.PLAZA_R + 14.0)
		var gy := terrain.get_height_at(at.x, at.y)
		camera.global_position = Vector3(at.x - 2.5, gy + 2.6, at.y + 4.5)
		camera.look_at(Vector3(at.x + 0.5, gy, at.y - 1.5))
		camera.fov = 58.0
		_tracks_preview.call_deferred(at)
	elif view.begins_with("tower_etch") and columns:  # a tower's face toward the Core: its etched floors and Su (WP 15.6)
		var rank := clampi(int(view.get_slice(":", 1)) - 1, 0, BarColumns.MAX_COLUMNS - 1) if view.contains(":") else 0  # tower_etch:9
		var t := columns.tower_of(String(state.board[rank]["wallet"])) if state and state.board.size() > rank else {}
		if not t.is_empty():
			var root: Node3D = t["root"]
			var hw: float = float(t["width"]) * 0.5
			camera.global_position = root.to_global(Vector3(1.2, 3.6, -hw - 6.5))
			camera.look_at(root.to_global(Vector3(0, 4.3, -hw)))
			camera.fov = 52.0
	elif view == "arcade_front" and arcade:  # the arcade's storefront at eye level
		camera.global_position = arcade.to_global(Vector3(4.5, 2.0, 10.5))
		camera.look_at(arcade.to_global(Vector3(0.0, 2.6, -0.5)))
		camera.fov = 60.0
	elif view == "post_front" and ledger:  # the Post Office's storefront at eye level
		camera.global_position = ledger.to_global(Vector3(-4.5, 2.0, 10.0))
		camera.look_at(ledger.to_global(Vector3(0.0, 2.6, -0.5)))
		camera.fov = 60.0
	elif view == "arena_front" and arena:  # her bear arena's front (WP 17.3): the Motrox-16 hall, or the roped ring and tent
		camera.global_position = arena.to_global(Vector3(5.5, 3.2, 13.0))
		camera.look_at(arena.to_global(Vector3(0.5, 2.2, -1.5)))
	elif view == "post" and ledger:  # the Post Office's front (the Ledger Quarter): her CTC-28 block, the booth, the sticks
		camera.global_position = ledger.to_global(Vector3(-9.0, 4.2, 13.0))
		camera.look_at(ledger.to_global(Vector3(0.0, 2.8, -2.0)))
	elif view == "roof" and arcade:  # the arcade from its lift side: the roof lift, the parapet, the lanes
		camera.global_position = arcade.to_global(Vector3(15.0, 5.5, 7.0))
		camera.look_at(arcade.to_global(Vector3(0.0, 6.2, -3.5)))
		camera.fov = 58.0
	elif view == "roof_top" and arcade:  # the roof from above its front: both tees, the parapet's openings, the onlookers
		camera.global_position = arcade.to_global(Vector3(-2.0, 14.0, 7.5))
		camera.look_at(arcade.to_global(Vector3(1.2, 6.4, -4.2)))
		camera.fov = 60.0
	elif view in ["tower", "deck", "jump", "golf"] and landmark:
		_frame_landmark(view)
	elif view == "sky":
		camera.position = Vector3(0.0, core_h + 2.0, 0.0)
		camera.look_at(camera.position + Vector3(-0.55, 0.62, 0.55))
		camera.fov = 80.0
	else:
		var d := 330.0 * TerritoryLayout.SCALE  # the whole territory in frame
		camera.position = Vector3(0.0, d, d)
		camera.look_at(Vector3(0.0, 0.0, 10.0))
		camera.fov = 55.0


var _ticked_block := -1
var _rise_mark := ""  ## WP 21.1: the compass's mark at the Core ("▲9"), TownRise.compass_mark
var _rise_prev = null  ## WP 21.3: the last live total (BigInt) and its block: a tier crossed since is the moment
var _rise_prev_block := -1
var _risings_busy := false
var _risings_tried := false
var _drive := {}           ## WP 24.1: the drive toward the next tier (TownDrive), the last read
var _drive_at := -1.0e9
var _drive_busy := false
const DRIVE_S := 60.0
var _risings_pending: Array = []
var _season_busy := false  ## WP 21.4: the season's race is being read
var _motto_at := -1.0e9  ## WP 23.1: when the town's motto was last read (seconds)
var _motto_busy := false
const LAMPS_S := 600.0  ## WP 23.2: your keeping lamps are read again this often (they change over days)
var _lamps_at := -1.0e9
var _lamps_busy := false
const LAND_S := 90.0  ## WP 28.5: the land goal (the board, your Beat and Su previews here) is read again this often
var _land_at := -1.0e9
var _land_busy := false
var _season_at := -1.0e9  ## when it was last shown (seconds)
var _crowns_busy := false  ## WP 21.6: your crowns' line is being drawn
var _crowns_for := -2  ## the Session.bars_block it was drawn for
var _crowns_at := -1.0e9
const BOARD_NAME := 18  ## the season board's names are trimmed to this (TerritoryCore.SIGN_SIZE: ≈ 41 characters a line)


## Shared territory state → the world (same for every viewer).
func _on_state_changed() -> void:
	if not is_built:
		_state_dirty = true  # a read landed mid-build: applied once the world is built
		return
	if state.block > 0 and state.block != _ticked_block:
		_ticked_block = state.block
		core.block_tick()  # the Heart ticks with each new block read here
	core.set_well("fornax", state.fornax)
	core.set_well("eris", state.eris)
	core.set_well("tethys", state.tethys)
	if state.cover_charge.has_value():
		core.set_door_closed(not BigInt.is_zero(BigInt.coerce(state.cover_charge.value)))
	_show_rising()
	var reactors: int = int(state.reactors.value) if state.reactors.has_value() else 0
	terrain.set_activity(0.85 + 0.15 * minf(1.0, reactors / 8.0), state.lit_bands())
	if state.total_hypobar.has_value():
		columns.update_board(state.board, state.block, Session.wallet)
		# The crown's line (WP 21.6): the runner-up here against the leader, at this town's Ω.
		var bd: Array = state.board
		columns.set_crown_line(Crowns.tower_line(Crowns.threat(bd[0]["hypobar"], bd[1]["hypobar"] if bd.size() > 1 else PackedInt64Array(),
			BigInt.coerce(state.omega.value) if state.omega.has_value() else null)) if not bd.is_empty() else "")
		_read_etch()
		_read_pennants()
		_show_halls()
		if view_mode.begins_with("tower_etch") or view_mode in ["tower_close", "pennants", "house_tower"]:
			_frame(view_mode)  # the towers stand only once the board is read: frame the leader's now
	if Session.wallet != "":  # your streak (PlayerRecord, YUE mint logs): a flame on your tower from 3 days
		columns.set_streak(Session.wallet, Session.record.current if Session.record != null and Session.record.ok else 0)
		# Development: tier from the Hypobar total, energy from the Epibar total.
		var hypo := BigInt.coerce(state.total_hypobar.value)
		var epi := BigInt.coerce(state.total_epibar.value) if state.total_epibar.has_value() else PackedInt64Array()
		var energy := Development.energy_of(epi)
		# Bars never shrink: a live total below the earlier measurement means some
		# reads came back short, so the earlier (higher) block-labelled total stands.
		if not dev_snapshot.is_empty() and BigInt.cmp(hypo, dev_snapshot["hypo"]) < 0:
			print("[Development] live total at block %d is below the snapshot at block %d; keeping the snapshot" % [state.block, dev_snapshot["block"]])
		else:
			dev_snapshot = {}
			dev_source = "live · block %d" % state.block
			if state.block > 0 and not BigInt.is_zero(hypo):
				DevelopmentSnapshot.remember(String(territory["address"]), BigInt.to_decimal(hypo), BigInt.to_decimal(epi),
					int(state.reactors.value) if state.reactors.has_value() else 0, state.block)
			_set_development(Development.tier_of(hypo), hypo, energy, state.board, state.block)
	var model := player.get_node_or_null("PlayerModel")
	if model and model.has_method("set_territory_power"):
		model.set_territory_power(clampf(state.lit_bands() / 10.0, 0.0, 1.0))
	Inspector.register(state, "Territory state (block %d)" % state.block,
		"Development: %s (from the Hypobar total, a floor over known players; bars never shrink, so neither does the city).\nΩ, Hypobar per Su here: %s\nHypobar total %s · Epibar total %s\nReactors: %s\nLit bands on the ground: %d (one per power of ten of the Hypobar total).\nWells: Fornax %s · Eris %s · Tethys %s" % [
			Development.describe(dev_tier) + " (" + dev_source + ")", state.omega.display(), state.total_hypobar.display(_dec), state.total_epibar.display(_dec), state.reactors.display(),
			int(state.lit_bands()), state.fornax.display(_tok), state.eris.display(_tok), state.tethys.display(_tok)])


## The tier the town is built at before any read lands (WP 13.7): the measured snapshot's, else −1 (unmeasured: the camp).
func _early_tier() -> int:
	var rec := DevelopmentSnapshot.lookup(String(territory["address"]))
	return int(DevelopmentSnapshot.apply(rec)["tier"]) if not rec.is_empty() else -1


## Build the world at this territory's last measured development right away
## (shipped snapshot or this machine's last live read, labelled with its block);
## the live read replaces it when it lands. Same for every viewer, wallet or not.
func _apply_development_snapshot() -> void:
	var rec := DevelopmentSnapshot.lookup(String(territory["address"]))
	if rec.is_empty():
		return
	var d := DevelopmentSnapshot.apply(rec)
	dev_snapshot = d
	dev_source = "measured at block %d, live read pending" % d["block"]
	print("[Development] %s · tier %d (%s) from block %d (%s)" % [territory.get("name", ""), d["tier"],
		Development.tier_name(d["tier"]), d["block"], rec.get("source", "")])
	await _set_development(d["tier"], d["hypo"], d["energy"], [], d["block"])


func _set_development(tier: int, hypo: PackedInt64Array, energy: float, board: Array, block: int) -> void:
	dev_tier = tier
	columns.set_energy(energy)
	development.set_tier(dev_tier, energy)
	_grow_embryo()
	core.set_development(dev_tier, energy)  # the Heart's rings (HeartOrrery)
	if hud and hud.card:
		hud.card.set_development(dev_tier, dev_source)  # her six lines lit to the tier (WP 19.1)
	var staging := _staged and not is_built  # the build's development stage: the grand fair alone was ~2.4 s
	if fair:
		fair.dev_facts = {"tier": tier, "total": TokenFormat.group(BigInt.to_decimal(hypo)), "block": block}
		fair.pace_budget_us = FRAME_BUDGET_US if staging else 0
		await fair.set_dev_tier(dev_tier)
		fair.pace_budget_us = 0
	if staging:
		await _step("dev fair", "The skyline at this development…")
	if landmark:
		landmark.set_development(dev_tier, hypo, energy, board, block)
	if staging:
		await _step("dev landmark", "Development…")
	if exchanges:
		exchanges.set_development(dev_tier)
	if arcade:
		arcade.set_tier(dev_tier)
	if ledger:
		ledger.set_tier(dev_tier)
	if arena:
		arena.set_tier(dev_tier)
	terrain.set_development(dev_tier, energy)
	sky.set_aurora(energy if dev_tier >= 4 else 0.0)
	if roads:
		_build_roads()


## Her embryo (CoreEmbryo) at the stage this tier has reached; rebuilt only when the stage changes.
func _grow_embryo() -> void:
	var st := CoreEmbryo.stage_of(dev_tier)
	var preview := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--embryo=") and Levels.tool_run():
			preview = a.substr(9)
	if embryo and (embryo.stage == st or preview != ""):
		return
	if embryo:
		embryo.queue_free()
	embryo = CoreEmbryo.new()
	core.add_child(embryo)
	embryo.build(territory, dev_tier, func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - terrain.heightfield.core_height, preview)


static func _dec(v) -> String:
	return TokenFormat.group(BigInt.to_decimal(BigInt.coerce(v)))


static func _tok(v) -> String:
	return TokenFormat.wei_to_tokens(BigInt.coerce(v))


# --- Roads (scripts/world/roads/) ------------------------------------------------

## The places a road reaches (Core-relative = world x, z: the Core stands at the
## origin). A new building adds itself here: {name, at, r[, from]}.
## Where each place stands now, for the package's quarters (QfnQuarters; recorded, never moved).
func _qfn_sites() -> Dictionary:
	var out := {
		"room_door": Vector2(0.0, TerritoryCore.ROOM_RADIUS),
		"void_monolith": MONOLITH_AT,
		"fair": Vector2(fair.position.x, fair.position.z),
		"arcade_door": ArcadeFront.AT,
		"garage": Vector2(garage.position.x, garage.position.z),
		"post_office": LedgerFront.AT,
		"arena": ArenaFront.AT,
	}
	if exchanges and exchanges.hall:
		var h := exchanges.position + exchanges.hall.position
		out["swap_hall"] = Vector2(h.x, h.z)
	if landmark:
		out["tower"] = Vector2(landmark.position.x, landmark.position.z)
	return out


func _road_places() -> Array:
	var out: Array = [
		{"name": "vehicle pad", "at": Vector2(garage.position.x, garage.position.z), "r": GarageSite.RADIUS},
		{"name": "Affection Fair", "at": Vector2(fair.position.x, fair.position.z), "r": FairSite.RADIUS},
	]
	if landmark and not LandmarkPlan.spec(dev_tier, 0.0).is_empty():  # the landmark stands from Settlement up
		var t := Vector2(landmark.position.x, landmark.position.z)
		var r := landmark.ring_local()
		out.append({"name": "skyline landmark", "at": t, "r": LandmarkPlan.PLAZA_R})
		out.append({"name": "landing ring", "at": Vector2(r.x, r.z), "r": LandmarkPlan.RING_R, "from": t})
	if exchanges and exchanges.hall:
		var h := exchanges.position + exchanges.hall.position
		out.append({"name": "Swap Hall", "at": Vector2(h.x, h.z), "r": SwapHall.RADIUS})
	return out


## Ambient visitors on the plaza who walk to where the activity is (PlazaLife).
func _add_plaza_life() -> void:
	var n := Shares.crowd(5, 2)
	var pl: Array = []
	var h := func(x: float, z: float) -> Vector3: return Vector3(x, terrain.get_height_at(x, z), z)
	pl.append({"name": "the Room", "key": "hall", "at": h.call(0.0, TerritoryCore.ROOM_RADIUS + 3.0)})
	pl.append({"name": "the Steward", "key": "steward", "at": h.call(ActLoop.STEWARD_AT.x + 2.5, ActLoop.STEWARD_AT.z + 1.0)})
	if arcade:
		var d := arcade_door()
		pl.append({"name": "the pub" if arcade.is_pub else "the arcade", "key": "pub" if arcade.is_pub else "arcade", "at": h.call(d.x, d.y)})
	if ledger:
		var ld := ledger_door()
		pl.append({"name": "the Post Office", "key": "post", "at": h.call(ld.x, ld.y)})
	if arena:
		var ad := arena_door()
		pl.append({"name": "the arena", "key": "arena", "at": h.call(ad.x, ad.y)})
	for p in _road_places():
		var key: String = {"vehicle pad": "pad", "Affection Fair": "fair", "Swap Hall": "swap"}.get(String(p["name"]), "")
		if key != "":
			var at: Vector2 = p["at"]
			var edge := at - at.normalized() * (float(p["r"]) + 3.0)  # on the plaza side of the place
			pl.append({"name": String(p["name"]), "key": key, "at": h.call(edge.x, edge.y)})
	plaza = PlazaLife.new()
	plaza.name = "PlazaLife"
	add_child(plaza)
	var feed: RoomFeed = ChatFeed.feed_for(String(territory["address"]), territory)
	plaza.setup(String(territory["address"]), pl, n, func(): return feed.lines if feed else [],
		func(): return _presence.remotes.values() if _presence else [], func(): return Chain.head_block)


## Her Cedar Bog Lake (BogFauna): her chips in the quarters, in the numbers her model gives at the head block.
func _add_bog() -> void:
	var c0 := Vector2(core.global_position.x, core.global_position.z)
	var avoid: Array = []
	for p in _road_places():
		avoid.append({"at": c0 + Vector2(p["at"]), "r": float(p["r"])})
	bog = BogFauna.new()
	bog.name = "BogFauna"
	add_child(bog)
	bog.setup(String(territory["address"]), func(x, z): return terrain.get_height_at(x, z), avoid, func(): return Chain.head_block)
	if her_spots and bog.patches.has("e"):  # her Sun station: keep her bog yourself (BogKeeper)
		her_spots.add("bog", bog.patches["e"], 8.0, "keep the Cedar Bog (the model, by hand)", func():
			var p := BogPanel.new()
			p.title = "CEDAR BOG"
			p.accent = Color("#10b981")
			p.seed = (String(territory["address"]) + str(Time.get_ticks_msec())).hash()
			p.best_key = String(territory["address"]).to_lower()
			return p)
		# her GASP IV console beside the Sun (WP 17.9): her combined case (BogCase), the real Gasp4 on her model
		var sc: Vector2 = bog.patches["e"]
		var out := sc.normalized() if sc.length() > 0.01 else Vector2.RIGHT
		var at := sc + Vector2(-out.y, out.x) * 3.4
		bog_console = BogConsole.new()
		add_child(bog_console)
		bog_console.build(Vector3(at.x, terrain.get_height_at(at.x, at.y), at.y), Vector3(0.0, 0.0, 0.0) + Vector3(core.global_position.x, 0.0, core.global_position.z))
		# WP 26.6: the case staged: a pond of the lake's chips before the Sun, STOCK and SPRAY as levers by the console.
		bog_stage = BogStage.new()
		add_child(bog_stage)
		bog_stage.build(Vector3(sc.x, terrain.get_height_at(sc.x, sc.y), sc.y), core.global_position, bog_console.global_position,
			func(x, z): return terrain.get_height_at(x, z), bog.critter_material())
		bog_stage.idle(BogCase.run(BogCase.HERS), bog.year_frac())
		var lv := Vector2(bog_stage.lever_at.x, bog_stage.lever_at.z)
		her_spots.add("bog_case", lv.lerp(at, 0.5), 3.4, "throw STOCK and SPRAY: run the combined case on the lake", func():
			var p := BogCasePanel.new()
			p.title = "COMBINED CASE · GASP IV"
			p.accent = Color("#67e8f9")
			p.best_key = String(territory["address"]).to_lower()
			var sp := BogStagePlay.new()
			sp.stage = bog_stage
			sp.console = bog_console
			sp.panel = p
			sp.hide_layers = [hud] if hud is CanvasLayer else []
			return sp)


## The town's next rising (WP 21.1, TownRise) from this territory's state: the sign under the Heart and the compass's
## mark at the Core. The same for every viewer; unread shows "—", never a guess.
func _show_rising() -> void:
	if bool(territory.get("keep", false)):  # WP 30.1: a keep's bars grow only through a Code (a plain Su reverts)
		core.set_rising("A KEEP", "WORLD land: its bars grow only through a Code (a plain Su reverts)", Color("#e8dcc0"))
		return
	var r := TownRise.of(BigInt.coerce(state.total_hypobar.value) if state.total_hypobar.has_value() else null,
		BigInt.coerce(state.omega.value) if state.omega.has_value() else null)
	var st := String(r["state"])
	_rising_sign(r)
	_read_drive()
	var mark := TownRise.compass_mark(r)
	if mark != _rise_mark:
		_rise_mark = mark
		if hud and hud.compass:
			hud.compass.set_places(_compass_places())
	# The risings (WP 21.3): the plaque from this computer's book (and the shipped one), filled from the chain once a
	# visit; a tier crossed between two live reads is the moment, found to its block and celebrated.
	if state.total_hypobar.has_value() and state.block > 0:
		var now := BigInt.coerce(state.total_hypobar.value)
		if _rise_prev_block > 0 and TownRise.crossed(_rise_prev, now) >= 0:
			_find_risings(_rise_prev_block, _rise_prev, now)
		elif not _risings_tried:
			_find_risings(Risings.LOW_BLOCK, null, now)
		_rise_prev = now
		_rise_prev_block = state.block
	if Time.get_ticks_msec() / 1000.0 - _season_at >= SeasonRaceRead.CACHE_S:
		_show_season()
	if Time.get_ticks_msec() / 1000.0 - _motto_at >= MottoRead.CACHE_S:
		_show_motto()
	if Session.wallet != "" and Time.get_ticks_msec() / 1000.0 - _lamps_at >= LAMPS_S:
		_show_lamps()
	if Session.wallet != "" and World.is_live() and Time.get_ticks_msec() / 1000.0 - _land_at >= LAND_S:
		_show_land()
	if Session.bars_block != _crowns_for or Time.get_ticks_msec() / 1000.0 - _crowns_at >= 120.0:
		_show_crowns()


## Your crowns across the qingdom (WP 21.6): the tracker's ♛ line, the most threatened first, from Session.crowns (your
## bars against every known player's, at bars_block) and each town's Ω (FurnaceMap's read). Personal: your own HUD only.
func _show_crowns() -> void:
	if _crowns_busy or hud == null or hud.tracker == null:
		return
	_crowns_busy = true
	_crowns_for = Session.bars_block
	_crowns_at = Time.get_ticks_msec() / 1000.0
	if Session.wallet == "" or Session.crowns.is_empty():
		hud.tracker.set_crowns("", "")
		_crowns_busy = false
		return
	await FurnaceMap.read()
	_crowns_busy = false
	if not is_inside_tree():
		return
	var omegas := {}
	var names := {}
	for a in Session.crowns:
		omegas[a] = FurnaceMap.omega_at(String(a))
		names[a] = String(Registry.get_territory(String(a)).get("name", String(a).left(10)))
	var rws := Crowns.rows(Session.crowns, omegas, names)
	var tip: PackedStringArray = ["Your crowns: the top Hypobar among the known players (a floor) at bars read at block %s. What a rival needs is the Su the runner-up must send to pass you, at each town's Ω (read at block %s)." % [
		TokenFormat.group(str(Session.bars_block)), TokenFormat.group(str(FurnaceMap.cached().get("block", "—")))]]
	for r in rws:
		tip.append(Crowns.row_line(r))
	hud.tracker.set_crowns(Crowns.hud_line(rws), "\n".join(tip))


## House halls (WP 37.1, HouseHalls): the members of standing houses among this town's towers hang their arms; the house
## with the most members here (at least two, no tie) makes it its hall. Houses from HousesRead (room lines over the moon).
## Tools: --halls=preview makes up a house of the board's top three (PREVIEW, never a claim).
var _halls_busy := false


func _show_halls() -> void:
	if _halls_busy or columns == null or state == null or state.board.is_empty():
		return
	_halls_busy = true
	var hr: Dictionary = await HousesRead.read()
	_halls_busy = false
	if not is_inside_tree() or columns == null:
		return
	var wallets: Array = state.board.map(func(r): return String(r["wallet"]).to_lower())
	var res: Dictionary = hr.get("result", {}) if bool(hr.get("ok", false)) else {}
	if Levels.tool_run() and "--halls=preview" in OS.get_cmdline_user_args() and wallets.size() >= 2:
		var lines: Array = [{"wallet": wallets[0], "block": 1, "log_index": 0, "text": "⚑ house Night Owls"}]
		for i in range(1, mini(3, wallets.size())):
			lines.append({"wallet": wallets[i], "block": 1 + i, "log_index": 0, "text": "⚑ join Night Owls"})
		if wallets.size() < 3:
			lines.append({"wallet": "0x00000000000000000000000000000000000000a1", "block": 9, "log_index": 0, "text": "⚑ join Night Owls"})
		res = Houses.replay(lines)
		print("[Halls] PREVIEW: a made-up house of the board's top %d (not a real house)" % mini(3, wallets.size()))
	if res.is_empty():
		print("[Halls] — (%s): no arms hung" % String(hr.get("error", "the houses' lines could not be read")))
		return
	var hall := HouseHalls.hall_of(res, wallets)
	columns.set_houses(HouseHalls.tower_houses(res, wallets), hall)
	if core:
		core.set_hall(hall)
	print("[Halls] %d tower(s) of standing houses here · hall: %s" % [HouseHalls.tower_houses(res, wallets).size(),
		String(hall.get("name", "none"))])


## The town's motto (WP 23.1): read from the room's own 📜 lines (MottoRead), hung over the Room's door. A 📜 line
## posted here reads it again at once (ChatFeed.posted).
func _show_motto(force := false) -> void:
	if _motto_busy or core == null:
		return
	_motto_busy = true
	_motto_at = Time.get_ticks_msec() / 1000.0
	var q := String(territory["address"]).to_lower()
	var r: Dictionary = await MottoRead.read(q, force)
	_motto_busy = false
	if not is_inside_tree() or core == null:
		return
	var t := Motto.sign_text(r.get("result", {}), bool(r.get("ok", false)))
	core.set_motto(String(t[0]), String(t[1]))
	if hud and hud.tracker:
		var ps: PlayerState = Session.player
		hud.tracker.set_motto_goal(Motto.goal_for(r.get("result", {}), ps.soul if ps != null and ps.ok else ""))


## WP 28.5: the land WORLD lets you take here, on the NOW line: this QING's board (WorldCells) against your roll (Su) and
## reach (Beat), both simulated from your wallet, with your Fomalhaute on the LAU as the ceiling (WorldStake.goal_for).
## Personal: your HUD only. Nothing when WORLD is not live, you have no YUE, or a read fails (no goal is made up).
func _show_land() -> void:
	if _land_busy:
		return
	_land_busy = true
	_land_at = Time.get_ticks_msec() / 1000.0
	var g := await _land_goal()
	_land_busy = false
	if is_inside_tree() and hud and hud.tracker:
		hud.tracker.set_land_goal(g)


func _land_goal() -> Dictionary:
	var ps: PlayerState = Session.player
	var w := String(Session.wallet)
	if w == "" or ps == null or not ps.ok or not ps.has_yue() or not World.is_live():
		_land_ready = {"ok": false, "why": "connect a wallet with a YUE to paint land" if World.is_live() else "WORLD is not read as live"}
		return {}
	if bool(territory.get("keep", false)):
		_land_ready = {"ok": false, "why": "at a keep, claim one cell at a time at the war table (its plain Beat reverts, so your reach is unread)"}
	var q := String(territory.get("address", "")).to_lower()
	var vitus := World.point("WORLD", "vitus")
	var c: WorldCells = await WorldCells.read(World.address_of("WORLD"), vitus, q,
		BigInt.word_to_signed_hex(String(territory.get("lat_word", ""))), BigInt.word_to_signed_hex(String(territory.get("lon_word", ""))), "")
	if not is_inside_tree() or not c.ok:
		return {}
	var bt: Dictionary = await Moves.beat_preview(w, String(territory.get("waat", "0")))
	var su: Dictionary = await Moves.su_preview(w, ps.yue, q)
	if not is_inside_tree() or not bool(bt.get("ok", false)) or not bool(su.get("ok", false)):
		if is_inside_tree() and not bool(territory.get("keep", false)):
			_land_ready = {"ok": false, "why": "your Beat fails here: fix your wagon first" if not bool(bt.get("ok", false)) else "your Su here does not simulate (—)"}
		return {}
	if not bool(territory.get("keep", false)):
		var kind := WorldRules.charge_kind(su["values"]["charge"])
		_land_ready = {"ok": kind != "none", "why": "your roll here is 0 this block: a Code would take nothing (Fomalhaute on your LAU)" if kind == "none" else "",
			"reach": int(WorldRules.reach_on_board(BigInt.from_hex(String(bt["values"]["yeo"])))["cells"]), "block": c.block}
	var fomal = ps.balance("fomalhaute", "lau") if ps.has_lau() else null
	var st := WorldStake.summary(c.cells, BigInt.from_hex(String(bt["values"]["yeo"])), su["values"]["charge"], fomal, true)
	var k0 := WorldCells.key(0, 0)  # WP 29.5: the town's seat first
	var seat := WorldStake.seat_goal(c.cells.get(k0), _holder_words(c.captures.get(k0, {})), String(st.get("kind", "")),
		su["values"]["charge"], String(territory.get("name", "this town")))
	var g: Dictionary = seat if not seat.is_empty() else WorldStake.goal_for(st)
	# WP 38.1: your side's call to arms here comes first, while your roll can take anything at all
	var orr: Dictionary = await WarOrdersRead.read()
	if is_inside_tree() and bool(orr.get("ok", false)) and String(st.get("kind", "")) != "none":
		var cg := WarCalls.goal_for(orr["calls"], String(SideRead.side_known(w, Moiety.of_bars(Session.bars, Session.bars_block)).get("side", "")), q, int(orr["block"]))
		if not cg.is_empty():
			g = cg
	# WP 32.1: which side your claims count for, and how it stands
	var sw: Dictionary = await SideRead.read()
	if not g.is_empty() and is_inside_tree() and bool(sw.get("ok", false)):
		var note := SideWar.goal_note(sw["tally"], String(SideRead.side_known(w, Moiety.of_bars(Session.bars, Session.bars_block)).get("side", "")), q)
		if note != "":
			g["sub"] = note + " · " + String(g.get("sub", ""))
	return g


## Your keeping lamps (WP 23.2): read now and then (KeepingRead), a fading one on the NOW line. Personal: your HUD only.
func _show_lamps() -> void:
	if _lamps_busy:
		return
	_lamps_busy = true
	_lamps_at = Time.get_ticks_msec() / 1000.0
	var r: Dictionary = await KeepingRead.read(String(territory["address"]).to_lower())
	_lamps_busy = false
	if is_inside_tree() and hud and hud.tracker and bool(r.get("ok", false)):
		hud.tracker.set_lamp_goal(KeepingLamps.goal_for(r["lamps"]))


func _on_motto_posted(lines: Array, _res: Dictionary) -> void:
	for l in lines:
		if String(l.get("qing", "")).to_lower() == String(territory.get("address", "")).to_lower() \
				and not Motto.parse(String(l.get("text", ""))).is_empty():
			_show_motto(true)
			return


## The season's race (WP 21.4): the Core's board (the towns' Motivation this season, this town's line, your share of
## it) and, on the town that won the season before, its pennant. Read at their blocks; the same for every viewer but
## your own share line.
func _show_season() -> void:
	if _season_busy:
		return
	_season_busy = true
	_season_at = Time.get_ticks_msec() / 1000.0
	var q := String(territory["address"]).to_lower()
	if SeasonRaceRead.cached().is_empty():
		core.set_season_board(SeasonRace.title(maxi(state.block, 0), ""), ["reading every town…"])
	var sides := {}  # the neighbours across the borders (BorderRing), read with this town
	if border:
		for side in border.sides:
			sides[side] = String(border.sides[side]["address"]).to_lower()
	var r: Dictionary = await SeasonRaceRead.read([q] + sides.values())
	if not is_inside_tree():
		_season_busy = false
		return
	if not bool(r.get("ok", false)):
		_season_busy = false
		core.set_season_board("THE SEASON", ["— (%s)" % String(r.get("error", "the towns could not be read"))])
		hud.set_season(HudV2.season_fact(r, q))
		return
	hud.set_season(HudV2.season_fact(r, q))  # WP 21.8: the season on the card, beside the tier
	var lines := SeasonRace.board(r["now"], q, 3, BOARD_NAME)
	var here := SeasonRace.of_town(r["now"], q)
	var yue := String(Session.player.yue) if Session.player else ""
	if yue != "" and not here.is_empty():
		var m: Array = await SeasonRaceRead.mine(yue, q, int(r["start"]), int(r["head"]))
		if not is_inside_tree():
			_season_busy = false
			return
		var pm := SeasonRace.share(m[0], m[1], here["gained"])
		if pm >= 0:
			lines.append("YOURS: %s of it" % SeasonRace.share_text(pm))
	if not sides.is_empty():
		var nb := SeasonRace.neighbours(r["now"], sides, BOARD_NAME)
		nb[0] = "ACROSS THE BORDERS: " + String(nb[0]) if nb.size() == 1 else String(nb[0])
		if nb.size() > 1:
			lines.append("ACROSS THE BORDERS")
		lines.append_array(nb)
	var w := SeasonRace.winner(r["last"])
	var last_season := Season.index(int(r["prev_start"]))
	lines.append("LAST SEASON %d%s" % [last_season, (" · " + String(r["last_name"])) if String(r["last_name"]) != "" else ""])
	lines.append("  " + (SeasonRace.line(w, BOARD_NAME) if not w.is_empty() else SeasonRace.none_line(r["last"], "last season")))
	lines.append("%d towns · %d players · block %s" % [(r["towns"] as Array).size(), int(r["players"]), TokenFormat.group(str(r["head"]))])
	core.set_season_board(SeasonRace.title(int(r["head"]), String(r["name"])).replace(" · ≈ ", "\n≈ "), lines)
	core.set_pennant(("WON season %d%s" % [last_season, (" · " + String(r["last_name"])) if String(r["last_name"]) != "" else ""])
		if not w.is_empty() and String(w["address"]) == q else "")
	_season_busy = false


## WP 21.5: the tracker's rising line was clicked: stoke the town (its Su, up to Stoke.MAX), or fuel it where Ω is 0.
func _on_rise_pressed() -> void:
	if not is_built or actions == null or venue == null or not _can_use_doors():
		return
	var r := TownRise.of(BigInt.coerce(state.total_hypobar.value) if state.total_hypobar.has_value() else null,
		BigInt.coerce(state.omega.value) if state.omega.has_value() else null)
	match String(r["state"]):
		"no_fuel":
			venue.open_fuel()
		"ok":
			if int(r["su"]) >= 2:
				actions.open_stoke(mini(int(r["su"]), Stoke.MAX))
			else:
				actions.open_su()


## Fills the town's risings from the chain (RisingRead) and redraws the plaque. `seen_from` (a total read at `floor`)
## non-null: the town was seen to cross a tier since that read: the moment, celebrated once found (or, when the reads
## fail, as "between blocks A and B": a crossing seen between two live reads is itself a fact).
func _find_risings(floor_block: int, seen_from, now: PackedInt64Array) -> void:
	if _risings_busy:
		if seen_from != null:
			_risings_pending = [floor_block, seen_from, now]  # a crossing while the book fills: its moment comes after
		return
	_risings_busy = true
	var q := String(territory["address"]).to_lower()
	if not _risings_tried:
		var net := get_node_or_null("/root/Net")
		if net and net.get("names") and net.names.has_signal("resolved"):  # a raiser's chain name arrives later
			net.names.resolved.connect(func(_w): if is_inside_tree(): _show_plaque(Risings.load_book(q)))
	_risings_tried = true
	var drive_before := _drive  # the drive as read before this crossing: its helpers share the rising (WP 24.1)
	var book := Risings.load_book(q)
	_show_plaque(book)
	var head := state.block
	var res: Dictionary = await RisingRead.fill(q, now, head, Players.all(), book, floor_block)
	_risings_busy = false
	if not is_inside_tree():
		return
	_show_plaque(book)
	if seen_from == null:
		_read_drive(true)  # the book now has the current tier's rising: the drive's first block is known
	if seen_from == null and OS.get_cmdline_user_args().has("--rising-replay") and not book.is_empty():
		_replay_rising(book)  # a shot: the latest real rising's moment again, marked as a replay
	if not _risings_pending.is_empty():
		var p: Array = _risings_pending
		_risings_pending = []
		_find_risings.call_deferred(p[0], p[1], p[2])
	if seen_from == null:
		return
	var up := TownRise.crossed(seen_from, now)
	var rec := {}
	for f in res.get("found", []):
		if int(f["tier"]) == up:
			rec = f
	var town := String(territory.get("name", ""))
	if rec.is_empty():
		hud.celebrate("%s ROSE TO %s" % [(town if town != "" else "THE TOWN").to_upper(), TownRise.a_tier(up).to_upper()],
			"between blocks %s and %s · raiser —" % [TokenFormat.group(str(floor_block)), TokenFormat.group(str(head))], ActTracker.RISE_COLOR)
	else:
		var words := Risings.moment(town, rec, Session.wallet, _shown_name)
		var helpers := TownDrive.helpers_line(drive_before, String(rec.get("by", "")), _shown_name, Session.wallet)
		hud.celebrate(words[0], words[1] + (" · " + helpers if helpers != "" else ""), ActTracker.RISE_COLOR)
	_read_drive(true)  # a new tier: a new drive, from this rising's block
	core.pulse()
	core.cascade(1.0)
	Cues.play(self, "rising")


## The sign under the Heart: the next rising and, under its numbers, the drive (WP 24.1: "3 raising it since block N").
func _rising_sign(r: Dictionary) -> void:
	var st := String(r["state"])
	var dl := TownDrive.sign_line(_drive)
	core.set_rising(TownRise.sign_title(r), TownRise.sign_line(r, state.block) + ("\n" + dl if dl != "" else ""),
		ActTracker.RISE_COLOR if st == "ok" or st == "top" else (ActTracker.FUEL_COLOR if st == "no_fuel" else DeepFieldTheme.MUTED))


## The drive (WP 24.1, TownDriveRead): every known player's Hypobar here since the town reached its tier, read at most
## once a DRIVE_S (or `force`, after the risings book changed). The sign, the plaque and the ▲/NOW lines show it.
func _read_drive(force: bool = false) -> void:
	if _drive_busy or not state.total_hypobar.has_value() or state.block <= 0:
		return
	var now_s := Time.get_ticks_msec() / 1000.0
	if not force and now_s - _drive_at < DRIVE_S:
		return
	_drive_busy = true
	_drive_at = now_s
	var q := String(territory["address"]).to_lower()
	var r := TownRise.of(BigInt.coerce(state.total_hypobar.value), BigInt.coerce(state.omega.value) if state.omega.has_value() else null)
	var d: Dictionary = await TownDriveRead.read(q, r, Risings.load_book(q), state.block)
	_drive_busy = false
	if not is_inside_tree():
		return
	_drive = d
	_rising_sign(r)
	_show_plaque(Risings.load_book(q))
	if hud and hud.tracker:
		hud.tracker.set_drive(TownDrive.now_suffix(d, Session.wallet), "\n".join(TownDrive.board(d, _shown_name, Session.wallet)))


## WP 26.3b: your engine house run for two (Invites.engine_match) opens in the house: the driver's or the stoker's hands.
func engine_for_invite() -> void:
	if engine_house == null or her_spots == null or her_spots.is_open():
		return
	var r := EngineRoomPlay.new()
	r.house = engine_house
	r.match_id = String(Invites.engine_match(String(territory["address"]))["id"]) if not Invites.engine_match(String(territory["address"])).is_empty() else ""
	if r.match_id == "":
		return
	r.hide_layers = [hud] if hud is CanvasLayer else []
	print("[Engine] your run for two: the engine house opens")
	her_spots.show_panel(r)


## WP 26.3 / 27.1: Use at the throttle stand: practice, or (with ghosts kept by the game server for this engine) a choice
## of practice or a run with a ghost partner. null = the choice is open (it shows the run itself).
func _engine_stand() -> CanvasLayer:
	var practice := func() -> CanvasLayer: return her_spots.spots.filter(func(sp): return sp.id == "engine_practice")[0].open.call()
	if not Net.ghosts_here() and not Invites.open_seat_here():
		return practice.call()
	GhostPartner.choose(self, "engine2", engine_house.engine_i, "The engine house",
		func(): her_spots.show_panel(practice.call()),
		func(g: Dictionary):
			var r := EngineRoomPlay.new()
			r.house = engine_house
			r.ghost = g
			r.hide_layers = [hud] if hud is CanvasLayer else []
			her_spots.show_panel(r))
	return null


## WP 26.3: a run of the engine (practice or paid, an EnginePanel) played inside its house, the camera within.
func engine_room(p: EnginePanel) -> EngineRoomPlay:
	var r := EngineRoomPlay.new()
	r.house = engine_house
	r.panel = p
	r.hide_layers = [hud] if hud is CanvasLayer else []
	return r


## WP 26.1: Ssang on the rig. Tools (-s) play it on the demo's hands (PREVIEW: nothing kept, nothing sent).
func _rig_play(want: String) -> SsangRigPlay:
	var p := SsangRigPlay.new()
	p.rig = ssang_rig
	p.qing = String(territory["address"]).to_lower()
	p.want = want
	p.preview = Levels.tool_run()
	p.hide_layers = [hud] if hud is CanvasLayer else []
	return p


## Pure-ish: the drive's board as text, for `/drive` ("—" lines when unread).
func drive_lines() -> Array:
	var b := TownDrive.board(_drive, _shown_name, Session.wallet)
	return b if not b.is_empty() else ["The drive here: — (%s)" % ("a Capital: the top" if String(_drive.get("state", "")) == "top" else "not read yet")]


## The town's latest recorded rising, celebrated again (its real block and raiser; the line says "replay").
func _replay_rising(book: Dictionary) -> void:
	var tiers := book.keys()
	tiers.sort()
	var words := Risings.moment(String(territory.get("name", "")), book[tiers[-1]], Session.wallet, _shown_name)
	while is_inside_tree():  # a shot can't time its frame to the read: the banner comes back every 5 s
		hud.celebrate(words[0], words[1] + " · replay", ActTracker.RISE_COLOR)
		core.pulse()
		core.cascade(1.0)
		await get_tree().create_timer(5.0).timeout


func _shown_name(wallet: String) -> String:
	var net := get_node_or_null("/root/Net")
	if net and net.get("names"):
		return String(net.names.display(wallet))
	return NetProto.short_wallet(wallet)


func _show_plaque(book: Dictionary) -> void:
	var lines: Array = []
	var tiers := book.keys()
	tiers.sort()
	for t in tiers:
		lines.append(Risings.line(book[t], _shown_name))
	# WP 24.1: who is raising it now, under its past, in the room the plaque has left (the title is its first line; the
	# drive's two header lines and a "+N more" line take theirs). The whole board is /drive's and the ▲ line's tooltip.
	var room := TerritoryCore.SIGN_LINES - 1 - lines.size() - 3
	var drive := TownDrive.board(_drive, _shown_name, Session.wallet, room)
	if not drive.is_empty() and room >= 1:
		lines += drive
	core.set_plaque(lines)


## The compass strip's places (world x, z): the Core and every door and building.
func _compass_places() -> Array:
	var out: Array = [{"name": ("CORE " + _rise_mark) if _rise_mark != "" else "CORE", "at": Vector2(core.global_position.x, core.global_position.z),
		"far_hint": "%s post" % ControlsHelp.key_of("chat"), "far_m": LeaveMark.FAR_M}]  # WP 15.3
	if monolith:
		out.append({"name": "VOID", "at": Vector2(monolith.global_position.x, monolith.global_position.z)})
	if arcade:
		out.append({"name": "PUB" if arcade.is_pub else "ARCADE", "at": Vector2(arcade.global_position.x, arcade.global_position.z)})
	if ledger:
		out.append({"name": "POST", "at": Vector2(ledger.global_position.x, ledger.global_position.z)})
	if arena:
		out.append({"name": "ARENA", "at": Vector2(arena.global_position.x, arena.global_position.z)})
	for p in _road_places():
		var nm := String(p["name"])
		if nm == "landing ring":
			continue
		out.append({"name": {"vehicle pad": "PAD", "Affection Fair": "FAIR", "skyline landmark": "TOWER", "Swap Hall": "SWAP"}.get(nm, nm.to_upper()),
			"at": Vector2(core.global_position.x, core.global_position.z) + p["at"]})
	if bog and bog.patches.has("e"):  # her Cedar Bog's station (BogFauna): her Sun and the model's numbers
		out.append({"name": "BOG", "at": bog.patches["e"]})
	if engine_house:
		out.append({"name": "ENGINE", "at": engine_house.door})
	if ssang_rig:
		out.append({"name": "SSANG", "at": ssang_rig.spot(SsangRig.PLAY_SPOT)})
	if nym_sign:  # WP 26.8
		out.append({"name": "NYM", "at": Vector2(nym_sign.global_position.x, nym_sign.global_position.z)})
	out.append_array(_book_places())
	if rally:
		out = rally.places() + out  # a running rally's next checkpoint comes first
	return out


## What's next, on the compass (her Specimen Book, LEARNINGS §60): each quarter whose form is not in your book yet, out
## on its land, and the nearest awake Srung-ma you have not stood by. Gone once found.
func _book_places() -> Array:
	var out: Array = []
	if book == null:
		return out
	var mine := SpecimenBook.found(Session.wallet)
	var c := Vector2(core.global_position.x, core.global_position.z)
	var f: Dictionary = book.get("_finds")
	var dirs := {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}
	for side in f.get("quarters", {}):
		var id := String(f.quarters[side])
		if id == "" or mine.has(id):
			continue
		var e := SpecimenBook.entry(id)
		var kd: Dictionary = Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]]
		out.append({"name": "%s %s" % [kd.sigil, String(e.get("name", "")).to_upper()], "at": c + dirs[side] * (SpecimenBook.QUARTER_FROM_M + 40.0)})
	var ex := Expeditions.today(Session.wallet)
	# Her trigrams' summits here (LEARNINGS §64) not yet in your book, or asked for by today's expeditions.
	if summits:
		for s in summits.tops:
			var sid := "summit:" + String(s.trigram)
			var asked := (ex.get("tasks", []) as Array).any(func(t): return String(t.id) == sid) and not (ex.done as Dictionary).has(sid)
			if asked or not mine.has(sid):
				out.append({"name": "%s%s SUMMIT" % ["◆ " if asked else "▲ ", String(s.trigram).get_slice(":", 1).to_upper()], "at": c + s.at})
	# Today's expeditions (LEARNINGS §62) that stand in this territory, until done today (in your book or not).
	for t in ex.get("tasks", []):
		var tid := String(t.id)
		if (ex.done as Dictionary).has(tid):
			continue
		for side in f.get("quarters", {}):
			if String(f.quarters[side]) == tid and mine.has(tid):  # (a missing find is marked above already)
				out.append({"name": "◆ " + String(SpecimenBook.entry(tid).get("name", "")).to_upper(), "at": c + dirs[side] * (SpecimenBook.QUARTER_FROM_M + 40.0)})
		for g in f.get("awake", []):
			if tid == "srungma:" + String(RimGuardians.GUARDIANS[g].stroke) and guardians and g < guardians.spots.size():
				out.append({"name": "◆ SRUNG-MA " + String(RimGuardians.GUARDIANS[g].stroke).to_upper(), "at": c + guardians.spots[g]})
	if guardians:
		var best := -1
		var best_d := INF
		var me := Vector2(player.global_position.x, player.global_position.z) - c if player else Vector2.ZERO
		for g in f.get("awake", []):
			if mine.has("srungma:" + String(RimGuardians.GUARDIANS[g].stroke)) or g >= guardians.spots.size():
				continue
			var d := me.distance_to(guardians.spots[g])
			if d < best_d:
				best_d = d
				best = g
		if best >= 0:
			out.append({"name": "SRUNG-MA " + String(RimGuardians.GUARDIANS[best].stroke).to_upper(), "at": c + guardians.spots[best]})
	return out


## Her moon's stones over the land (RockField, LEARNINGS §59): clear of the roads, every place (the landmark's site
## too, before its tier raises it) and the Core's package.
func _build_rocks() -> void:
	var places: Array = []
	for p in _road_places():
		places.append({"at": p["at"], "r": float(p["r"])})
	if landmark:
		var r := landmark.ring_local()
		places.append({"at": Vector2(landmark.position.x, landmark.position.z), "r": LandmarkPlan.PLAZA_R})
		places.append({"at": Vector2(r.x, r.z), "r": LandmarkPlan.RING_R})
	# The Core's own things on its plain (pebbles may lie there): the shops, the monolith, the towers' arc, the gates.
	var c := Vector2(core.global_position.x, core.global_position.z)
	for b in [[ArcadeFront.AT, 10.0], [LedgerFront.AT, 9.0], [ArenaFront.AT, 9.0], [MONOLITH_AT, 7.0], [SsangRig.AT, SsangRig.KEEP_R]]:
		places.append({"at": c + Vector2(b[0].x, b[0].y), "r": float(b[1])})
	places.append({"arc": [BarColumns.RINGS[0] - 6.0, BarColumns.RINGS[1] + 6.0, BarColumns.ARC_FROM - 8.0, BarColumns.ARC_TO + 8.0]})
	for g in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		places.append({"at": c + g * (TerritoryRoads.RING_R + QfnBody.GATE_OUT), "r": 9.0})
	if steles:
		for st in steles.get("_steles").values():
			var r: Node3D = st.root
			places.append({"at": Vector2(r.global_position.x, r.global_position.z), "r": 7.0})
	rocks = RockField.new()
	add_child(rocks)
	rocks.build(String(territory["address"]), func(x, z): return terrain.get_height_at(x, z), roads.field, places,
		Shares.crowd(1000) / 1000.0, c)
	# Her engine house stands off the east road (built after the stones): her kin keep clear of it too.
	for side in [1.0, -1.0]:
		places.append({"at": c + Vector2(EngineHouse.AT_M, EngineHouse.OFF_ROAD_M * side), "r": 18.0})
	habitat_field = HabitatField.new()
	add_child(habitat_field)
	habitat_field.build(String(territory["address"]), terrain.habitat, func(x, z): return terrain.get_height_at(x, z),
		roads.field, places, Shares.crowd(1000) / 1000.0, c)
	Inspector.register(habitat_field, "Habitat", Habitat.explain(terrain.habitat))


func _build_roads() -> void:
	var gates: Array = []
	for side in Neighbours.SIDES:
		if border and border.sides.has(side):  # a road to every border with a QING beyond it
			gates.append(Neighbours.outward(side) * (JuliaHeightfield.SIZE_M * 0.5))
	roads.build(func(x, z): return terrain.get_height_at(x, z), terrain.material, _road_places(), gates,
		dev_tier, DeepField.to_color(terrain.params["color"]), String(territory["address"]))


# --- Skyline landmark + base jumping (scripts/world/skyline/) ------------------

func _add_landmark(core_y: float) -> void:
	var tint := DeepField.to_color(terrain.params["color"])
	landmark = Landmark.new()
	landmark.name = "Landmark"
	landmark.record = territory  # its package dresses the tower (TowerPackages)
	core.add_child(landmark)
	landmark.setup(String(territory["address"]), String(territory.get("name", "")), hud, player,
		func(x, z): return terrain.get_height_at(core.global_position.x + x, core.global_position.z + z) - core_y,
		tint, terrain.material, [[Vector2(fair.position.x, fair.position.z), FairSite.RADIUS],
			[Vector2(garage.position.x, garage.position.z), GarageSite.RADIUS]])
	base_jump = BaseJump.new()
	base_jump.name = "BaseJump"
	add_child(base_jump)
	base_jump.setup(player, hud, landmark, columns, String(territory["address"]),
		func(x, z): return terrain.get_height_at(x, z), core, tint)


var golf_preview := ""  ## tools: --golf=<phase>, run on the deck once the tower is built (or the arcade's roof)
var golf_at := ""       ## tools: --golf-at=arcade|tower
var golf_lane := 0      ## tools: --golf-lane=1|2 (the arcade roof's lane; 2 = THE DARK SIDE, WP 16.4)
var roof_crowd_preview := -1  ## tools: --roof-crowd=N (PREVIEW onlookers on the arcade's roof)
var arcade_roof: ArcadeRoof

## --view=golf on the arcade's roof (no tower here, or --golf-at=arcade): the lane from the side, then the preview.
func _frame_arcade_golf() -> void:
	var g := arcade_roof.site(golf_lane)
	camera.global_transform = g.course.global_transform * g.course.cheer_eye()
	camera.fov = 62.0
	if golf_preview != "":
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.global_position = g.tee_global() + Vector3(0, 0.1, 0)
		g.preview(golf_preview)


## --view=tower|deck|jump|golf: framed once the tower is built (it needs the chain read, or the
## development snapshot: then it already stands when the view is placed).
func _frame_landmark(view: String) -> void:
	camera.position = Vector3(0.0, 330.0, 330.0)
	camera.look_at(Vector3(0.0, 0.0, 10.0))
	if landmark.has_tower():
		_landmark_view.call_deferred(view)
	else:
		landmark.built.connect(_landmark_view.bind(view), CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _landmark_view(view: String) -> void:
	landmark.frame(view, camera)
	if view == "golf" and golf_preview != "" and landmark.golf:
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.global_position = landmark.golf.tee_global() + Vector3(0, 0.1, 0)
		landmark.golf.preview(golf_preview)
	if view == "jump":
		var d := landmark.plank_dir()
		var p := landmark.jump_preview_at()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.set_physics_process(false)
		base_jump.preview(p, d, "wingsuit")


## WP 17.2: the town's searchable objects at its own anchors (TownObjects), Core-relative.
func _add_town_search(core_y: float) -> void:
	var anchors := {"heart": Vector2.ZERO, "pylons": [Vector2(-TerritoryCore.PYLON_GAP, 0.0), Vector2(TerritoryCore.PYLON_GAP, 0.0)],
		"room": Vector2(0.0, TerritoryCore.ROOM_RADIUS), "embryo": CoreEmbryo.AT, "steward": Vector2(ActLoop.STEWARD_AT.x, ActLoop.STEWARD_AT.z),
		"arcade": arcade_door(), "post": ledger_door(), "plinth": Vector2(WorldLattice.PLINTH_AT.x, WorldLattice.PLINTH_AT.z), "fuel": fuel_at()}
	if arena:
		anchors["arena"] = arena_door()  # WP 18.3
	var c := Vector2(core.global_position.x, core.global_position.z)
	if monolith:
		anchors["monolith"] = Vector2(monolith.global_position.x, monolith.global_position.z) - c
	var lamps: Array = []
	for a_deg in PlazaProps.LAMP_ANGLES:
		var a := deg_to_rad(float(a_deg))
		lamps.append(Vector2(cos(a), sin(a)) * PlazaProps.LAMP_R)
	anchors["lamps"] = lamps
	if qfn_body:
		var pads: Array = []
		for side in ["north", "east", "south", "west"]:
			pads.append_array(QfnBody.pad_centres(side))
		anchors["pads"] = pads
	if steles:
		var st: Array = []
		var sides: Array = []
		var by: Dictionary = steles.get("_steles")
		for side in by:
			var r: Node3D = by[side]["root"]
			st.append(Vector2(r.global_position.x, r.global_position.z) - c)
			sides.append(String(side))
		anchors["steles"] = st
		anchors["stele_sides"] = sides
	if summits:
		anchors["cairns"] = summits.tops.map(func(t): return t.at)
	town_search = TownSearch.new()
	core.add_child(town_search)
	town_search.setup(self, territory, anchors,
		func(x, z): return terrain.get_height_at(c.x + x, c.y + z) - core_y)
	var marks := CelMarks.new()  # WP 20.11: your cels put down in this town (this computer)
	core.add_child(marks)
	marks.setup(String(territory.get("address", "")), "town")


func _town_focus_step() -> int:
	if town_search == null or player == null:
		return -1
	var cam := get_viewport().get_camera_3d()
	var f := -cam.global_basis.z if cam else -player.global_basis.z
	var me := Vector2(player.global_position.x - core.global_position.x, player.global_position.z - core.global_position.z)
	return town_search.update_focus(me, Vector2(f.x, f.z))


## The focus's prompt, only where nobody else's prompt is up (the Steward, a stall, a ride keep theirs).
func _town_prompt(fresh: bool) -> void:
	if _town_focus >= 0 and (_town_prompting or fresh or not hud.prompt_box.visible):
		hud.show_prompt(town_search.prompt_text())
		_town_prompting = true
	elif _town_prompting:
		hud.hide_prompt()
		_town_prompting = false


## Tools (--search=<object>[:<typed line>]): stand 5 m from the first <object> of the town, facing it, so it is in
## focus (its mote, the prompt); a typed line then runs as the chat bar would. Nothing is written (a tool run).
func preview_search(id: String, line: String = "") -> String:
	if town_search == null or player == null:
		return "no town here"
	var sp: Dictionary = {}
	for s in town_search.spots:
		if String(s["id"]) == id:
			sp = s
			break
	if sp.is_empty():
		return "no %s in this town" % id
	var at: Vector2 = sp["at"]
	var away := -at.normalized() if at.length() > 1.0 else Vector2(0.7071, 0.7071)  # from the Core's side (the Heart: from the south-east, clear of the Room's door)
	if id == "monolith" or id == "cairn" or id == "stele":
		away = (Vector2.ZERO - at).normalized()
	var stand := at + away * (5.0 if id != "heart" else 7.0)
	var c := Vector2(core.global_position.x, core.global_position.z)
	var w := c + stand
	player.global_position = Vector3(w.x, terrain.get_height_at(w.x, w.y) + 0.2, w.y)
	var look := (at - stand).normalized()
	player.rotation.y = atan2(-look.x, -look.y)
	var rig = player.get_node_or_null("CameraRig")
	if rig:
		rig.set("_yaw", player.rotation.y)
		rig.set("_pitch", -0.12)
	for i in 6:
		await get_tree().process_frame
	_town_focus = -2
	if line != "":
		return ChatFeed.run_verb(line)
	return ""


## look / exits / who here (RoomFacts' snapshot; ChatFeed asks).
func room_snapshot() -> Dictionary:
	var s := {"place": "territory", "name": String(territory.get("name", ""))}
	if state and state.total_hypobar.has_value():
		var t := Development.tier_of(BigInt.coerce(state.total_hypobar.value))
		var at_least := "at least " if state.total_hypobar.state == Fact.State.FLOOR else ""  # a floor: known players only
		s["tier"] = {"text": "%stier %d · %s" % [at_least, t, Development.tier_name(t)], "source": state.total_hypobar.source, "block": state.total_hypobar.block}
	if weather:
		if not (weather.forecast as Dictionary).is_empty() and weather.head >= 0:
			s["weather"] = {"text": weather.describe(), "source": "the window's first block hash (WeatherForecast)",
				"block": WeatherForecast.window_start(weather.head)}
	if town_search:
		s["cels"] = {"found": (town_search.rec["found"] as Dictionary).size(), "total": town_search.finds.size()}
		s["unseen"] = town_search.unseen()
		var pl: Dictionary = town_search.pull()  # WP 18.6: what none of your party has looked at
		var net := get_node_or_null("/root/Net")
		if int(pl["told"]) >= 2 and net:
			s["party"] = {"unseen": (pl["ids"] as Array).size(), "told": int(pl["told"]), "of": int(pl["of"]),
				"words": NetParty.finds_words(net.party, String(net.client.wallet) if net.client else String(Session.wallet))}
	var ex: Array = []
	var here := Vector2(player.global_position.x, player.global_position.z) if player else Vector2.ZERO
	for p in _compass_places():
		var at: Vector2 = p["at"]
		ex.append({"name": String(p["name"]), "m": here.distance_to(at)})
	ex.sort_custom(func(a, b): return float(a["m"]) < float(b["m"]))
	s["exits"] = ex.slice(0, 8)
	return s


## Which live move is in reach of the player (positions relative to the Core).
static func zone_at(local: Vector3, monolith_local: Vector3) -> String:
	var xz := Vector2(local.x, local.z)
	if xz.distance_to(Vector2(-TerritoryCore.PYLON_GAP, 0.0)) < 4.0 or xz.distance_to(Vector2(TerritoryCore.PYLON_GAP, 0.0)) < 4.0:
		return "su"
	if xz.length() < 3.0:
		return "beat"
	if xz.distance_to(Vector2(0.0, TerritoryCore.ROOM_RADIUS)) < 3.0:
		return "room"
	if xz.distance_to(Vector2(monolith_local.x, monolith_local.z)) < 4.5:
		return "void"
	if xz.distance_to(Vector2(WorldLattice.PLINTH_AT.x, WorldLattice.PLINTH_AT.z)) < 2.5:
		return "world"
	if xz.distance_to(arcade_door()) < ArcadeFront.DOOR_REACH:
		return "arcade"
	if xz.distance_to(ledger_door()) < LedgerFront.DOOR_REACH:
		return "ledger"
	if xz.distance_to(arena_door()) < ArenaFront.DOOR_REACH:
		return "arena"
	if xz.distance_to(fuel_at()) < 3.2:
		return "fuel"
	return ""


# --- Doors: walking in and out of the Room, the Void and the arcade (DoorSequence) ---

## Not while driving, riding or seated (the body is held by something else).
func _can_use_doors() -> bool:
	return player.is_physics_processing() and player.process_mode != Node.PROCESS_MODE_DISABLED \
		and (garage == null or garage.driving == null) and not DoorSequence.active_in(self)


## A territory door: `at` the middle of its threshold (world, on the ground),
## `out` the horizontal way out of the building, `depth` how far in a walk
## can go (0 = a solid face), `door` its PassDoor (or a light curtain made for
## this pass: `owns`).
func _door_spot(kind: String) -> Dictionary:
	var at := Vector3.ZERO
	var out := Vector3.BACK
	var depth := 0.0
	var d: PassDoor = null
	var owns := true
	match kind:
		"room":
			at = core.to_global(Vector3(0.0, 0.0, TerritoryCore.ROOM_RADIUS))
			out = core.global_transform.basis.z
			depth = 1.2
			d = PassDoor.make("curtain", 3.3, 2.8, DeepField.to_color(terrain.params["color"]).lerp(DeepFieldTheme.ICE, 0.5))
			d.reach = 0.0
			core.add_child(d)
			d.position = Vector3(0.0, 0.0, TerritoryCore.ROOM_RADIUS * cos(deg_to_rad(16.0)) + 0.05)
		"void":
			at = monolith.to_global(Vector3(0.0, 0.2, 0.3))
			out = monolith.global_transform.basis.z
			d = PassDoor.make("curtain", 2.2, 5.6, DeepFieldTheme.ICE)
			d.reach = 0.0
			monolith.add_child(d)
			d.position = Vector3(0.0, 0.2, 0.3)
		"arcade":
			at = arcade.to_global(Vector3(0.0, 0.3, 0.12))
			out = arcade.global_transform.basis.z
			d = arcade.door
			owns = false
		"ledger":
			at = ledger.to_global(Vector3(0.0, 0.3, 0.12))
			out = ledger.global_transform.basis.z
			d = ledger.door
			owns = false
		"arena":
			at = arena.to_global(Vector3(0.0, 0.3, 0.12))
			out = arena.global_transform.basis.z
			d = arena.door
			owns = false
	out = Vector3(out.x, 0.0, out.z).normalized()
	at.y = terrain.get_height_at(at.x, at.z)
	return {"at": at, "out": out, "depth": depth, "door": d, "owns": owns}


func _enter_door(kind: String) -> void:
	var s := _door_spot(kind)
	var to: Vector3 = s["at"] - s["out"] * float(s["depth"]) + s["out"] * (0.35 if float(s["depth"]) == 0.0 else 0.0)
	DoorSequence.enter(self, player, to, s["door"], func(): Travel.through_door(get_tree(), kind), bool(s["owns"]))


## Back from a place: start on its threshold, walk out facing away from it.
func _arrive_from(kind: String) -> void:
	var s := _door_spot(kind)
	var at: Vector3 = s["at"]
	var out: Vector3 = s["out"]
	var from := at + out * (0.7 if float(s["depth"]) == 0.0 else -0.6)
	var to := at + out * 4.0
	from.y = terrain.get_height_at(from.x, from.z) + 0.15
	to.y = terrain.get_height_at(to.x, to.z)
	if s["door"]:
		(s["door"] as PassDoor).open = 1.0
	# The camera starts off to the side, looking at the doorway, and swings in behind.
	DoorSequence.arrive(self, player, from, to, s["door"], bool(s["owns"]), 2.2)


## The arcade's door (relative to the Core): its front faces the Core.
static func arcade_door() -> Vector2:
	return ArcadeFront.AT - ArcadeFront.AT.normalized() * 4.2


## The Post Office's door (relative to the Core): its front faces the Core, as the arcade's.
static func ledger_door() -> Vector2:
	return LedgerFront.AT - LedgerFront.AT.normalized() * 4.2


## Her arena's door (relative to the Core): its front faces the Core (WP 17.3).
static func arena_door() -> Vector2:
	return ArenaFront.AT - ArenaFront.AT.normalized() * 4.2


var _last_head := -1
var _mark_t := 0.0                ## WP 15.3: seconds since arrival, while the "your line here" offer may still come
static var _mark_offered := {}     ## QINGs offered this session (once each)
var _walk_name := ""   ## click-to-walk (the compass strip): the place walked to, "" = none
var _walk_at := Vector2.ZERO
var _walk_then := Callable()  ## what an arrival does next (the console's Go: a door, the lift), never on a stopped walk
var _walk_near := 4.0         ## how near counts as arrived
var _walk_t := 0.0
const WALK_SPEED := 4.6
const WALK_TIMEOUT_S := 90.0
const LONG_TRIP_M := 250.0  ## farther than this: the prompt offers the pad (a vehicle) when it is near


## A new block (Chain.head_block, read by the pollers): a band of light climbs every tower.
func _chain_life() -> void:
	if Chain.head_block != _last_head:
		if _last_head > 0 and columns:
			columns.pulse()
		_last_head = Chain.head_block


## The compass strip: click a place (with the mouse free: the Esc menu) and walk there.
## The Core's verbs typed in the chat bar (RoomVerbs "territory"; WP 13.5): "" when done, else why not. Su and Beat open
## their panels (nothing signs from a typed line); go walks you to a room by the compass.
## WP 15.1 (an alert's button, Alerts.go "opps"): What's worth doing, open.
func open_opportunities() -> void:
	if not is_built or opportunities == null:
		return
	_close_panels(opportunities)
	if not opportunities.is_open():
		opportunities.toggle()
	player.process_mode = Node.PROCESS_MODE_DISABLED


## WP 15.1 (the WORLD launch alert's button, Alerts.go "war"): the war table here.
## WP 29.2: proven takes (Alerts' land watch): those in this QING flare at their cell, a line on the ticker, the board re-read.
func _on_land_events(evs: Array) -> void:
	if not is_built or lattice == null:
		return
	var q := String(territory.get("address", "")).to_lower()
	var any := false
	for e in evs:
		var r: Dictionary = e["row"]
		if String(r["qing"]) != q:
			continue
		any = true
		var off: Dictionary = e.get("off", {})
		var kind := String(e["kind"])
		var col := WorldLattice.LOST if kind == "lost" else (Color("#ffd27a") if kind in ["mine", "won", "again", "first"] else DeepFieldTheme.ICE)
		if not off.is_empty():
			lattice.flare(int(off["di"]), int(off["dj"]), WorldLattice.flare_words(kind, int(off["di"]), int(off["dj"]),
				_holder_words({"wallet": String(r["wallet"])})), kind)
		hud.ticker(String(e.get("text", "")), col, 18.0)
		if kind in ["mine", "won", "again"]:
			Cues.play(self, "take")
	if any:
		lattice.refresh()


## WP 29.6: struck raids (Alerts' watch): those at this QING burst from the plinth, a line on the ticker.
func _on_raid_events(raids: Array) -> void:
	if not is_built or lattice == null:
		return
	var q := String(territory.get("address", "")).to_lower()
	for r in raids:
		if String(r["qing"]) != q:
			continue
		lattice.geyser(WorldLattice.geyser_words(_holder_words({"wallet": String(r["wallet"])}), int(r["pos"]),
			TokenFormat.wei_to_tokens(BigInt.from_hex(String(r["h2o"])))))
		hud.ticker(String(r.get("text", "")), Color("#7fd4ff"), 16.0)
		Cues.play(self, "raid")


## WP 30.2: a season closed: the land crown's winner celebrated on their own HUD, everyone else told on the ticker.
func _on_land_crowned(c: Dictionary) -> void:
	if not is_built or hud == null:
		return
	var mine := String(c["wallet"]) == String(Session.wallet).to_lower()
	var line := LandRush.crown_line(c, "you" if mine else _holder_words({"wallet": String(c["wallet"])}))
	if mine:
		hud.celebrate("YOU WEAR THE LAND CROWN", "season %d · %d cells in %d towns when it closed" % [int(c["season"]), int(c["cells"]), int(c["towns"])], Color("#ffd27a"))
		Cues.play(self, "rising")
	hud.ticker(line, Color("#ffd27a"), 30.0)


## WP 31.2: the tile under you (Vector2i or null): the hover overlay, and while painting, each empty tile you walk onto is
## painted (LandPaint.add: in reach, not yours, ≤ ClaimBatch.MAX) with a rising note.
func _paint_step():
	if lattice == null or lattice.cells == null or not lattice.cells.ok:
		return null
	var c = WorldLattice.cell_at(player.global_position - lattice.global_position)
	var changed := false
	if c != lattice.hover:
		lattice.hover = c
		changed = true
	if c != null and not (lattice.painted as Array).is_empty() and not _claiming:
		var n := (lattice.painted as Array).size()
		lattice.painted = LandPaint.add(lattice.painted, c, lattice.cells.cells, _land_ready)
		if (lattice.painted as Array).size() > n:
			changed = true
			Cues.play(self, "line")
			_near = ""  # the prompt's count changed
	if changed:
		lattice.redraw_tiles()
	return c


## WP 31.2: claim the painted cells in one signature (ClaimRun: built, checked, signed, proven by the receipt).
func _claim_painted() -> void:
	if _claiming or lattice == null:
		return
	var cells_now: Array = LandPaint.prune(lattice.painted, lattice.cells.cells, _land_ready)
	if cells_now.is_empty():
		hud.ticker("Nothing left to claim: %s" % String(_land_ready.get("why", "the painted cells were taken")), WorldLattice.LOST, 10.0)
		lattice.painted = []
		lattice.redraw_tiles()
		return
	_claiming = true
	hud.show_prompt("claiming %d cells… your wallet asks you to sign once" % cells_now.size())
	var r: Dictionary = await ClaimRun.send(territory, cells_now)
	_claiming = false
	if not is_inside_tree():
		return
	hud.hide_prompt()
	_near = ""
	if bool(r["ok"]):
		lattice.painted = []
		lattice.redraw_tiles()
		hud.ticker(String(r["words"]), Color("#ffd27a") if int(r["taken"]) > 0 else DeepFieldTheme.ICE, 16.0)
		if int(r["taken"]) > 0:
			hud.celebrate("LAND TAKEN", "%d cell%s of %s, each proven by its receipt" % [int(r["taken"]), "" if int(r["taken"]) == 1 else "s",
				String(territory.get("name", "this town"))], Color("#ffd27a"))
			Cues.play(self, "take")
		Alerts.land_poll_soon(4.0)  # the town flares at each cell once the chain's index has the takes
		Session.refresh()
	else:
		hud.ticker("Not claimed: " + String(r["words"]), WorldLattice.LOST, 16.0)


## A take's taker by the chain's name ("you" for yours; "" when unknown).
func _holder_words(cap: Dictionary) -> String:
	var w := String(cap.get("wallet", "")).to_lower()
	if w == "":
		return ""
	if w == String(Session.wallet).to_lower():
		return "you"
	var net := get_node_or_null("/root/Net")
	var n := String(net.names.display(w)) if net and net.names else ""
	return n if n != "" else NetProto.short_wallet(w)


func open_war_table(cell: Dictionary = {}) -> void:
	if not is_built or actions == null:
		return
	_close_panels()
	actions.open_war(cell)


func _do_verb(verb: String, noun: String) -> String:
	if not is_built or actions == null:
		return "Still arriving: —"
	match verb:
		"su":
			if noun.is_valid_int() and int(noun) >= 2:  # "/su 9" or "/stoke 9": nine Su in one signature (WP 21.2)
				actions.open_stoke(mini(int(noun), Stoke.MAX))
			else:
				actions.open_su()
			return ""
		"beat":
			actions.open_beat()
			return ""
		"fuel":  # WP 21.5: Fornax to the QING, offered in Su
			venue.open_fuel()
			return ""
		"go":
			if noun in ["back", "home", "parent"] and bool(territory.get("keep", false)):  # WP 30.1: from a keep to its town
				var par := String(territory.get("keep_of", ""))
				if Registry.get_territory(par).is_empty():
					return "This keep's town is not in the registry here (—)."
				Warp.to(get_tree(), par)
				return ""
			var want: String = {"core": "CORE", "room": "CORE", "void": "VOID", "arcade": "ARCADE", "pub": "PUB", "post": "POST",
				"arena": "ARENA", "swap": "SWAP", "fair": "FAIR", "pad": "PAD", "tower": "TOWER"}.get(noun, noun.to_upper())
			for p in _compass_places():
				if String(p["name"]).get_slice(" ", 0) == want:  # "CORE ▲9" is the Core (WP 21.1)
					_walk_to(String(p["name"]), p["at"])
					return ""
			return "No %s in this territory." % noun
	return "Not a verb here."


# --- The console (WP 17.5, GameLibrary): where a game stands here, and Go walks you to it ---

## What the console needs from here: where you are, and what this QING stands (its tier, the fair's stalls and rides).
func library_here() -> Dictionary:
	var q := String(territory.get("address", "")).to_lower()
	var f := GameLibrary.facts_for(q, dev_tier if is_built else -1, String(territory.get("name", "")))
	if fair:
		f.merge(fair.library_built(), true)
	return {"here": {"territory": true, "door": "", "qing": q}, "facts": f}


## Whether the console may warp you away from here now (WP 18.1): "" yes, else why not.
func library_can_leave() -> String:
	if player != null and not _can_use_doors():
		return "Not while driving, riding or seated: get down first."
	return ""


## The console's Go: walk to the row's spot here, or to its building's door and in ("" when on the way, else why not).
func library_go(e: Dictionary) -> String:
	if not is_built or view_mode != "" or player == null:
		return "Still arriving: —"
	if not _can_use_doors():
		return "Not while driving, riding or seated: get down first."
	var st := GameLibrary.status(e, library_here()["facts"])
	if st["state"] == "elsewhere":
		return String(st["why"])
	var q := String(territory.get("address", "")).to_lower()
	var door := String(e["door"])
	var title := String(e["title"])
	if door != "":
		var at := _door_front(door)
		if at == Vector2.INF:
			return "No %s door in this territory." % door
		var id := String(e["id"])
		var in_door := func() -> void:
			GameLibrary.hold(q, id, Time.get_ticks_msec())  # the place walks you on to it once you are in
			if _can_use_doors():
				_enter_door(door)
		_walk_to(title, at, in_door, 2.0)
		return ""
	var sp := _library_spot(String(e["spot"]))
	if sp.is_empty():
		return "%s does not stand in this territory." % title
	if sp.has("legs"):
		_walk_legs(title, sp["legs"], float(sp["near"]))
	else:
		_walk_to(title, sp["at"], sp.get("then", Callable()), float(sp.get("near", 4.0)))
	return ""


## A walk in straight legs (world points), each ending where the next begins; the last one `near_last` m from its end.
func _walk_legs(title: String, legs: Array, near_last: float) -> void:
	var p: Vector3 = legs[0]
	if legs.size() == 1:
		_walk_to(title, Vector2(p.x, p.z), Callable(), near_last)
		return
	var rest := legs.slice(1)
	_walk_to(title, Vector2(p.x, p.z), func() -> void: _walk_legs(title, rest, near_last), 1.5)


## Just outside a building's door (world x, z), on its way out; INF when it has none.
func _door_front(kind: String) -> Vector2:
	var n: Node3D = {"arcade": arcade, "void": monolith, "arena": arena}.get(kind, null)
	if n == null:
		return Vector2.INF
	var p := n.to_global(Vector3(0.0, 0.0, 0.3))
	var out := n.global_transform.basis.z
	out = Vector3(out.x, 0.0, out.z).normalized()
	return Vector2(p.x + out.x * 3.0, p.z + out.z * 3.0)


## A row's spot out in the territory: {at (world x, z), near (m), then}; {} when it doesn't stand here.
func _library_spot(spot: String) -> Dictionary:
	var c := Vector2(core.global_position.x, core.global_position.z)
	if spot.begins_with("stall:") or spot.begins_with("ride:"):
		var legs: Array = fair.library_route(spot, player.global_position) if fair else []
		return {} if legs.is_empty() else {"legs": legs, "near": 1.6}
	match spot:
		"roof:1", "roof:2":
			if arcade_roof == null:
				return {}
			var v := arcade_roof.lift_foot()
			return {"at": Vector2(v.x, v.z), "near": 1.2}
		"tower":
			if landmark == null or not landmark.has_tower():
				return {}
			var lift := landmark.lift_foot()
			var front := landmark.lobby_front()
			var on_in := func() -> void: _walk_to("the glass lift", Vector2(lift.x, lift.z), Callable(), 1.4)
			return {"at": Vector2(front.x, front.z), "near": 2.0, "then": on_in}
		"nym":  # WP 26.8: the acronym game's sign on the plaza (its room is this QING's); the Room's door if there is none
			var d := nym_sign.global_transform * Vector3(0, 0, 3.0) if nym_sign else core.to_global(Vector3(0.0, 0.0, TerritoryCore.ROOM_RADIUS + 3.0))
			return {"at": Vector2(d.x, d.z), "near": 2.0, "then": func() -> void: NymPanel.open_for(get_tree())}
		"pad":
			return {} if garage == null else {"at": c + Vector2(garage.position.x, garage.position.z), "near": 8.0}
		"rally":
			return {} if rally == null else {"at": c + rally.start_at(), "near": 6.0}
		"engine", "bog", "bog_case", "ssang_rig":
			if her_spots:
				for s0 in her_spots.spots:
					if String(s0.id) == spot:
						return {"at": s0.at, "near": clampf(float(s0.reach) - 1.0, 1.2, 4.0)}
			return {}
		"summits":
			if summits == null or summits.tops.is_empty():
				return {}
			var here := Vector2(player.global_position.x, player.global_position.z)
			var best: Vector2 = c + Vector2(summits.tops[0].at)
			for t in summits.tops:
				var a: Vector2 = c + Vector2(t.at)
				if a.distance_to(here) < best.distance_to(here):
					best = a
			return {"at": best, "near": 5.0}
	return {}


## A Go that came here through a warp or out of a place's door: walked on once the arrival has settled.
var _lib_settle := 0.0


func _library_pending(delta: float) -> void:
	if GameLibrary.pending.is_empty() or DoorSequence.active_in(self) or _walk_name != "" or not _can_use_doors() \
			or get_tree().root.get_node_or_null("Warp") != null:
		_lib_settle = 0.0
		return
	_lib_settle += delta
	if _lib_settle < 1.2:
		return
	_lib_settle = 0.0
	var e := GameLibrary.take(String(territory.get("address", "")), "", Time.get_ticks_msec())
	if e.is_empty():
		return
	var why := library_go(e)
	if why != "":
		hud.ticker("%s: %s" % [String(e["title"]), why], DeepFieldTheme.ICE, 10.0)


func _walk_to(place: String, at: Vector2, then: Callable = Callable(), near_m: float = 4.0) -> void:
	if view_mode != "" or player == null or not player.has_method("auto_walk_to"):
		return
	_close_panels()
	_resume()
	_walk_name = place
	_walk_at = at
	_walk_t = 0.0
	_walk_then = then
	_walk_near = near_m
	player.auto_walk_to(Vector3(at.x, player.global_position.y, at.y), WALK_SPEED)
	var here := Vector2(player.global_position.x, player.global_position.z)
	var far := here.distance_to(at) > LONG_TRIP_M
	var pad_d := Vector2(garage.position.x, garage.position.z).distance_to(here) if garage else 1e9
	var tip := (" · %s m: the pad is %d m away (%s)" % [int(here.distance_to(at)), int(pad_d), ControlsHelp.key_of("vehicle_enter")]) if far and pad_d < 120.0 else ""
	hud.show_prompt("%s  walking to %s · any move key stops%s" % [ControlsHelp.key_of("move_forward"), place, tip])


func _walk_stop() -> void:
	_walk_then = Callable()
	if _walk_name == "":
		return
	_walk_name = ""
	if player.has_method("auto_walk_stop"):
		player.auto_walk_stop()
	hud.hide_prompt()


func _walk_step(delta: float) -> void:
	if _walk_name == "":
		return
	_walk_t += delta
	var d := Vector2(player.global_position.x, player.global_position.z).distance_to(_walk_at)
	if d < _walk_near or _walk_t > WALK_TIMEOUT_S or not player.is_physics_processing():
		var then := _walk_then if d < _walk_near else Callable()  # only on arriving: a stopped walk does nothing more
		_walk_stop()
		if then.is_valid():
			then.call()


## WP 15.3: once the room's lines are read, invite your first line here (LeaveMark.offer), once a QING a session.
func _mark_offer(delta: float) -> void:
	var q := String(territory.get("address", "")).to_lower()
	if q == "" or _mark_offered.has(q) or _mark_t > LeaveMark.ARRIVE_WAIT_S:
		return
	_mark_t += delta
	if fmod(_mark_t, 2.0) > delta:
		return  # look every 2 s
	var f: RoomFeed = ChatFeed.current
	if f == null or f.qing != q or not f.is_loaded():
		return
	var me := AwayDiff.me_of(Session.player, Session.wallet)
	var can := Session.wallet != "" and Session.player != null and String(Session.player.username) != "" and ChatFeed.bar_allowed()
	if not can:
		return  # not able to post yet (no wallet, no name, a tool run): keep looking until the wait is over
	_mark_offered[q] = true
	if LeaveMark.offer(f.lines, true, me, can):
		hud.ticker(LeaveMark.offer_text(String(territory.get("name", NetProto.short_wallet(q))), ControlsHelp.key_of("chat")), Color("#64e3a8"), 20.0)


func _process(delta: float) -> void:
	if is_built and view_mode == "":
		_chain_life()
		_bear_tilt()
		_walk_step(delta)
		_mark_offer(delta)
		_library_pending(delta)
	if not is_built or view_mode != "" or actions == null or actions.is_open() or (venue and venue.is_open()) or not _can_use_doors():
		_near = ""  # re-offered (and re-shown) once the player is free again
		_town_focus = -2
		return
	var here = _paint_step()
	var z := zone_at(player.global_position - core.global_position, monolith.global_position - core.global_position)
	if z == "":
		z = _tip_zone()
	if z == "" and guardians:
		var gk := guardians.near(player.global_position - core.global_position)
		if gk >= 0:
			z = "guardian:%d" % gk
	if z == "" and lattice:  # WP 30.1: by a keep's bone pillars
		var kn := lattice.keep_near(player.global_position - lattice.global_position)
		if not kn.is_empty() and Registry.is_keep(String(kn["address"])):
			z = "keep"
			_keep_here = kn
	if z == "" and lattice:  # WP 29.3: standing on a held WORLD cell
		var lc := lattice.cell_near(player.global_position - lattice.global_position)
		if not lc.is_empty():
			z = "cell:%d,%d" % [int(lc["di"]), int(lc["dj"])]
			_cell_here = lc
	if z == "" and lattice and not _claiming:  # WP 31.2: painting the land
		var painted: Array = lattice.painted
		if not painted.is_empty() or (here != null and LandPaint.why_not(here, lattice.cells.cells if lattice.cells else {}, painted, _land_ready) == ""):
			z = "paint:%d" % painted.size()
	var tf := _town_focus_step()
	if z == "" and tf != _town_focus:
		_town_focus = tf
		_town_prompt(z != _near)
	if z != _near:
		_near = z
		if z == "":
			_town_prompting = false
			hud.hide_prompt()
			_town_prompt(true)
		else:
			_town_prompting = false
			var key := "pub" if z == "arcade" and arcade and arcade.is_pub else z
			var extra := ""
			if z == "room" and venue and venue.is_bouncer:
				extra = "  ·  %s  venue: cover and guest list (you are a bouncer)" % ControlsHelp.key_of("bar_menu")
			if z == "tip":
				hud.show_prompt("%s  Tip 1 Ⓐ to %s, who built this tower" % [ControlsHelp.key_of("interact"), _tip_name])
			elif z.begins_with("guardian:"):
				hud.show_prompt(guardians.prompt(int(z.substr(9))))
			elif z == "keep":
				hud.show_prompt("%s  visit the keep: %s (WORLD land of its own)" % [ControlsHelp.key_of("interact"), String(_keep_here["name"])])
			elif z.begins_with("paint:"):
				hud.show_prompt(LandPaint.prompt(lattice.painted, LandPaint.why_not(here, lattice.cells.cells, lattice.painted, _land_ready) if here != null else null,
					ControlsHelp.key_of("interact"), ControlsHelp.key_of("ui_cancel")))
			elif z.begins_with("cell:"):
				hud.show_prompt("%s  %s" % [ControlsHelp.key_of("interact"), WorldLattice.cell_words(_cell_here, _holder_words(_cell_here.get("cap", {})))])
			else:
				hud.show_prompt("%s  %s%s" % [ControlsHelp.key_of("interact"), PROMPTS[key], extra])


## Near a tower's foot: "tip:<wallet>" (the board's wallet, read from the chain).
func _tip_zone() -> String:
	if columns == null or state == null:
		return ""
	var p := Vector2(player.global_position.x, player.global_position.z)
	for row in state.board:
		var w := String(row.get("wallet", "")).to_lower()
		if w == "" or w == Session.wallet:
			continue
		var t := columns.tower_of(w)
		if t.is_empty():
			continue
		var root: Node3D = t["root"]
		var d := p.distance_to(Vector2(root.global_position.x, root.global_position.z))
		if d < float(t["width"]) * 0.5 + TIP_REACH:
			_tip_wallet = w
			_tip_name = BarColumns.short(w)
			return "tip"
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if not is_built:
		return
	if actions != null and actions.is_open():
		return
	if venue != null and venue.is_open():
		return
	if DoorSequence.active_in(self):
		return
	if _walk_name != "" and (event.is_action_pressed("move_forward") or event.is_action_pressed("move_back")
			or event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("jump")):
		_walk_stop()  # the key then moves the body as usual (not handled here)
		return
	if event.is_action_pressed("interact") and _near != "" and _can_use_doors():
		get_viewport().set_input_as_handled()
		hud.hide_prompt()
		if _near.begins_with("guardian:"):
			guardians.do_stroke(int(_near.substr(9)))
			_near = ""
			return
		if _near == "keep":
			Warp.to(get_tree(), String(_keep_here["address"]))
			_near = ""
			return
		if _near.begins_with("paint:"):
			if (lattice.painted as Array).is_empty():
				var c0 = WorldLattice.cell_at(player.global_position - lattice.global_position)
				if c0 != null:
					lattice.painted = LandPaint.add(lattice.painted, c0, lattice.cells.cells, _land_ready)
					lattice.redraw_tiles()
					Cues.play(self, "line")
			else:
				_claim_painted()
			_near = ""
			return
		if _near.begins_with("cell:"):
			open_war_table({"di": int(_cell_here["di"]), "dj": int(_cell_here["dj"])})
			_near = ""
			return
		match _near:
			"su": actions.open_su()
			"room", "void", "arcade", "ledger", "arena": _enter_door(_near)
			"beat": actions.open_beat()
			"world":
				if World.is_live():
					open_war_table()  # WP 29.3: WORLD is live: the plinth opens the war table itself
				else:
					actions.open_world()
			"fuel": venue.open_fuel()
			"tip": venue.open_tip(_tip_wallet, _tip_name)
		_near = ""
		return
	if event.is_action_pressed("interact") and _near == "" and _town_focus >= 0 and town_search and _can_use_doors():
		get_viewport().set_input_as_handled()  # WP 17.2: Use on what you face = look at it (nothing else took the key)
		if _town_prompting:
			hud.hide_prompt()
			_town_prompting = false
		town_search.do_verb("look_at", _town_focus)
		return
	if event.is_action_pressed("bar_menu") and _near == "room" and venue and venue.is_bouncer and _can_use_doors():
		get_viewport().set_input_as_handled()
		hud.hide_prompt()
		venue.open_venue()
		_near = ""
		return
	if photo != null and photo.active:
		return  # photo mode has the keys
	if event.is_action_pressed("photo_mode") and view_mode == "" and not FirstHour.allows("photo_mode"):
		get_viewport().set_input_as_handled()
		hud.ticker(FirstHour.hint("photo_mode", ControlsHelp.key_of("photo_mode")), DeepFieldTheme.ICE, 10.0)
	elif event.is_action_pressed("photo_mode") and view_mode == "":
		get_viewport().set_input_as_handled()
		_toggle_photo()
	elif event.is_action_pressed("open_field"):
		get_viewport().set_input_as_handled()
		Travel.field(get_tree())
	elif event.is_action_pressed("ui_cancel") and lattice != null and not (lattice.painted as Array).is_empty() and not _claiming:
		get_viewport().set_input_as_handled()  # WP 31.2: Esc clears the painting before anything else
		lattice.painted = []
		lattice.redraw_tiles()
		_near = ""
	elif event.is_action_pressed("ui_cancel") and _close_panels():
		get_viewport().set_input_as_handled()
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("ui_cancel") and view_mode == "":
		# Nothing was open: the menu (Esc again, or Resume, goes back to play).
		get_viewport().set_input_as_handled()
		_open_pause()
	elif event.is_action_pressed("controls_help"):
		_close_panels(help)
		help.toggle()
	elif event.is_action_pressed("guide"):
		_close_panels(guide)
		guide.cycle()  # the acts → Money → closed
	elif event.is_action_pressed("opportunities"):
		_close_panels(opportunities)
		opportunities.toggle()
		player.process_mode = Node.PROCESS_MODE_DISABLED if opportunities.is_open() else Node.PROCESS_MODE_INHERIT
		if not opportunities.is_open():
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("settings"):
		_close_panels(_settings)
		_toggle_settings()
	elif event.is_action_pressed("toggle_debug"):
		if FirstHour.allows("toggle_debug"):
			_toggle_monitor()
		else:
			hud.ticker(FirstHour.hint("toggle_debug", ControlsHelp.key_of("toggle_debug")), DeepFieldTheme.ICE, 10.0)


## Closes the open F1/F2/G/O panels (but `keep`): one panel at a time, and Esc closes them.
## True if one was open.
func _close_panels(keep: Control = null) -> bool:
	var closed := false
	for p: Control in [help, guide, opportunities]:
		if p != null and p != keep and p.visible:
			p.toggle()
			closed = true
	if pause != null and pause != keep and pause.is_open():
		pause.close()
		closed = true
	if _you != null and _you != keep and _you.visible:
		_you.visible = false
		closed = true
	if _settings != null and _settings != keep and _settings.visible:
		_settings.hide_menu()
		closed = true
	if closed:
		player.process_mode = Node.PROCESS_MODE_INHERIT
	return closed


func _open_pause() -> void:
	_walk_stop()
	pause.open(String(territory.get("name", "")), PauseMenu.sub_line(hud.tracker.now_text() if hud and hud.tracker else "", hud.verbs_text if hud else "",
		PlayPath.line(PlayPath.now()) if Session.wallet != "" else ""))
	player.process_mode = Node.PROCESS_MODE_DISABLED


func _resume() -> void:
	if view_mode == "":
		player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_pause_pick(what: String) -> void:
	match what:
		"controls":
			help.toggle()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		"guide":
			guide.cycle()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		"settings":
			_toggle_settings()
		"field":
			Travel.field(get_tree())
		"tour":
			_resume()
			_start_tour()
		"you":
			_open_you()
		"lamps":
			_resume()
			KeepingPanel.open_for(get_tree())
		"photo":
			_resume()
			_toggle_photo()
		"photos":
			DirAccess.make_dir_recursive_absolute(PhotoMode.DIR)
			OS.shell_open(ProjectSettings.globalize_path(PhotoMode.DIR))
			_resume()
		"front_door":
			get_tree().change_scene_to_file(FRONT_DOOR)
		"games":
			_resume()
			ConsoleGo.open(get_tree())


const FRONT_DOOR := "res://scenes/ui/front_door.tscn"


## The Esc menu's "You": the identity card (the front door's), here.
func _open_you() -> void:
	if _you == null:
		# The card with its holdings and keys is taller than a 720p screen: it scrolls, centred while it fits.
		var sc := ScrollContainer.new()
		sc.name = "YouScroll"
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		sc.offset_top = 12
		sc.offset_bottom = -12
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.visible = false
		_panels.add_child(sc)
		var mid := CenterContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.add_child(mid)
		_you = IdentityCard.new()
		_you.visible = false
		_you.visibility_changed.connect(func(): sc.visible = _you.visible)
		mid.add_child(_you)
	_you.refresh()
	_you.visible = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


## F10: photo mode (the HUD hidden, a free camera, E saves a framed PNG).
func _toggle_photo() -> void:
	if photo == null:
		photo = PhotoMode.new()
		photo.name = "PhotoMode"
		add_child(photo)
		photo.left.connect(func(): if view_mode == "": player.process_mode = Node.PROCESS_MODE_INHERIT)
		photo.saved.connect(func(path): hud.ticker("PHOTO · saved %s" % path.get_file(), DeepFieldTheme.ICE, 10.0))
	if photo.active:
		photo.exit()
		return
	_close_panels()
	_walk_stop()
	photo.enter(self, player, {"name": String(territory.get("name", "")), "c": terrain.params["c"],
		"block_fn": func(): return Chain.head_block, "time_fn": func(): return DysnomiaTime.format(sky.now_unix()) if sky.now_unix() >= 0 else ""})


func _toggle_settings() -> void:
	if _settings == null:
		_settings = PanelContainer.new()
		_settings.set_script(load("res://scripts/ui/settings_menu.gd"))
		_settings.visible = false
		_panels.add_child(_settings)
		_settings.settings_closed.connect(func():
			_settings.hide_menu()
			player.process_mode = Node.PROCESS_MODE_INHERIT
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED))
	if _settings.visible:
		_settings.hide_menu()
		player.process_mode = Node.PROCESS_MODE_INHERIT
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		_settings.show_menu()
		player.process_mode = Node.PROCESS_MODE_DISABLED


## F3: the performance overlay. First the status line (level, render scale, fps, frame and
## GPU time), again for the graphs (FPS, process time, draw calls, memory…), again to hide.
func _toggle_monitor() -> void:
	if _monitor == null:
		_monitor = VBoxContainer.new()
		_monitor.set_script(load("res://scripts/debug/monitor_overlay.gd"))
		_monitor.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_monitor.position = Vector2(-300, -420)
		_monitor.visible = false
		hud.add_child(_monitor)
	_monitor.cycle()


## Ultra: the Core's light becomes a volume (FogVolume in the territory's colour; drawn only where
## the level's volumetric fog is on, nothing otherwise). Detail only.
func _add_core_fog(tint: Color, core_y: float) -> void:
	var fv := FogVolume.new()
	fv.name = "CoreLightVolume"
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
	fv.size = Vector3(9.0, 46.0, 9.0)
	var m := FogMaterial.new()
	m.density = 0.06
	m.albedo = tint.lerp(Color.WHITE, 0.3)
	m.emission = tint * 0.35
	m.edge_fade = 0.25
	fv.material = m
	add_child(fv)
	fv.position = Vector3(0.0, core_y + 23.0, 0.0)


## Day and night (DeepFieldSky.night_changed, from the block clock): what follows it.
func _on_night(n: float) -> void:
	if columns:
		columns.set_night(n)
	if fair and fair.has_method("set_night"):
		fair.set_night(n)


# --- Towers you can read (WP 15.6, TowerEtch) ------------------------------------------------------------------------

const ETCH_EVERY_S := 600.0  ## the towers' "latest Su here" is read on arrival, then at most this often (and after your Su)
var _etch_at := -1e9
var _etch_busy := false


func _read_etch(force: bool = false) -> void:
	if _etch_busy or state == null or state.board.is_empty() or columns == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not force and now - _etch_at < ETCH_EVERY_S:
		return
	_etch_busy = true
	_etch_at = now
	var r: Dictionary = await TowerEtch.read(String(territory.get("address", "")), state.board.slice(0, BarColumns.MAX_COLUMNS))
	_etch_busy = false
	if not is_inside_tree() or columns == null:
		return
	if r.get("ok", false):
		columns.set_su_here(r["by"], int(r["head"]))
	else:
		print("[TowerEtch] — (%s): the towers etch their floors only" % r.get("error", "unread"))


var _pennants_at := -1e9
var _pennants_busy := false


## A season's best round (WP 15.8): past seasons' winners here (this QING's room lines, replayed: FairBoard) fly a
## pennant per win on their towers. Read on arrival, then at most every ETCH_EVERY_S (FairBoard reads only newer lines).
func _read_pennants() -> void:
	if _pennants_busy or columns == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _pennants_at < ETCH_EVERY_S:
		return
	_pennants_busy = true
	_pennants_at = now
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pennants=") and Levels.tool_run():
			_preview_pennants = clampi(int(a.substr(11)), 0, BarColumns.PENNANTS_SHOWN)
	var st: Dictionary = await FairBoard.read(String(territory.get("address", "")))
	_pennants_busy = false
	if not is_inside_tree() or columns == null:
		return
	if st.get("ok", false) or not st.get("rows", []).is_empty():
		var by := SeasonBoard.pennants(st.get("rows", []), SeasonBoard.games(), int(st.get("scanned_to", 0)))
		if _preview_pennants > 0 and state and not state.board.is_empty():  # tools: --pennants=N (PREVIEW, never a claim)
			var w := String(state.board[0]["wallet"]).to_lower()
			by[w] = (by.get(w, []) as Array).duplicate()  # PREVIEW ones after any real wins
			for k in _preview_pennants:
				by[w].append({"season": Season.index(int(st.get("scanned_to", 0))) - 1 - k, "game": "golf"})
			print("[SeasonBoard] PREVIEW: %d pennant(s) on #1's tower (not a real win)" % _preview_pennants)
		columns.set_pennants(by)
		print("[SeasonBoard] season winners here: %d wallet(s) · blocks to %d" % [by.size(), int(st.get("scanned_to", 0))])
	else:
		print("[SeasonBoard] — (%s): no pennants" % String(st.get("error", "the room's lines could not be read")))


var _preview_pennants := 0


## Tools (WP 15.7): once a previewed storm's dust lies (--weather=dust:…), print a PREVIEW walk and drive near `at`.
func _tracks_preview(at: Vector2) -> void:
	var t0 := Time.get_ticks_msec()
	while is_inside_tree() and weather and weather.dust_now() < DustTracks.MIN_DUST and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	if dust_tracks and weather and weather.dust_now() >= DustTracks.MIN_DUST:
		dust_tracks.preview(at)
		print("[DustTracks] PREVIEW: %d prints near (%.0f, %.0f), dust %.2f" % [dust_tracks.count, at.x, at.y, weather.dust_now()])
	else:
		print("[DustTracks] no dust lies here now: nothing prints (preview with --weather=dust:0.9)")
