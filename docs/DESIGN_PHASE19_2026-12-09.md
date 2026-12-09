# Phase 19 — the research behind it (2026-12-09)

The user's review: the bear tournament is watched, not played; buildings can't be walked up through; no water; little
of the author's music, none of the author's type; too much is blocky. This note records what the game had, what the
author's material holds, and where each piece comes from, so every work package in Phase 19 (REWORK_PLAN.md) can cite
its source. `EP` = the research repo `tehironclad/entropy-ai-pulse`; `NB` = `EP/sources/maria/tsfi2-notebook/sources`.
The author's mail is paraphrased here, never quoted (it is private and went to a list).

## 1. What the game had (audit, 2026-12-09)

- **Floors.** Every place is one level at `floor_y = 0` (`PlaceBase`); the Void's Antikythera deck is the only second
  level, reached by a scripted lift. Territory buildings are shells: their doors change scene. The skyline towers'
  floors (1–16, 3 m) and the landmark's nominal floors are painted by shaders. The landmark's glass lift, the arcade's
  roof lift and the Void's lift all freeze the player's physics and set its position: rides, not platforms.
- **Stairs.** None anywhere. The player (capsule r 0.3, h 1.8, `floor_snap_length` 0.4, Godot's 45° floor angle) has
  no step-up: a 0.45 m stage or the arena's 0.62 m ring needs a jump. MegaKit's `Platform_Stairs_2.gltf` is in
  `assets/buildings/scifi/` and unused.
- **Blocky.** No CSG; 237 raw primitive constructors, and box helpers called hundreds of times: `funfair.gd` 182 call
  sites (99 `FairKit.box`), `avatar_heads` 93, `vehicle_models` 75, `landmark` 42, `swap_hall` 40, `ledger_place` 38,
  `pub_room` 36, `rocket_ride` 34, `golf_course` 31, `antikythera_machine` 31.
- **Water.** No surface, no shader; the bog says "there is no lake"; the MONIAC's chambers are tinted cylinders.
- **Sound.** All synthesised (drone, block notes, rave loop, fair one-shots, bells); no audio file in the repo.
- **Type.** Archivo, Inter, JetBrains Mono (OFL); our stroke font `TurtleFont`; Ogham and Armenian shown by name.
- **The tournament.** Draw, play out, post: three buttons. The bout is decided by RAVEN/EAGLE floors and the hash; the
  punches are theatre. No input during a bout.

## 2. The author's material, by package

### 19.3 Bears that fight (hers)
- `EP/games/teddy_bear_tournament_3d.html`: four named fighters with HP, spike, phase and sickness; damage
  `12 + spike×10 − defender.sickness×4`; each hit warps one of eight joints (ears, head, snout, paws, feet) for 450 ms;
  genome sliders (head, torso, ears, muzzle, arms, legs, fur) and ADSR timbre voices; A/D change the pace; a fight card
  saved as an object; a bracket.
- `EP/atropa/frontend/ballet_choreography_studio.html`: nine positions (Plié … Chassé), the graph of legal flips
  between them (her `ASSOCIAHEDRON_FLIPS`), 96 BPM, five styles, typed commands ("dance plie").
- `EP/atropa/frontend/growl_teacher.html`: nine growl lessons, each a pitch and an LFO rate, scored by a match index.
- Video note 13 (`EP/sources/maria/videos/linghui-notes/13-the-teddy-bear-is-mind.md`): the bear tilts its head 8°
  when curious and maps the room by sound on waking.
- The author's mail: the PROPHECY synth's first voices are "808 drums" and a "Teddy Bear 303" (19.6).
- Ours: that the chain stats set the bears and the player's timing plays the bout; the deterministic opponent; the
  room line carrying both input logs.

### 19.4 Water (hers, and the rule that is not yet live)
- Principia plates (`EP/sources/maria/principia/`): 11 *Navis kircheri*, a water-organ ship of 36 crossbars and 360
  nozzles; 16 *Mimosa-Navis hydromantica*, a turgor-organ vessel with an H2O/VITUS water-brush nib; 06 *Gerris
  lacustris* and 14 *Dynastes-Gerris*, water striders.
- The Cedar Bog GASP PDFs: a 999-day timeline, the basin's morph, a six-state trophic pyramid (the game's `Gasp4`).
- The QFNs Book vol. 2, environment volumes 60–89: subglacial lakes, a polje that floods suddenly, a playa lake with
  wind seiche, karst siphons. `NB/miscellaneous/` (a Thai-titled note): a fossil plankton siphon network (intake gate,
  knife-edge weir, tare well, plenum).
- The author's mail: WAR.Faa keeps a high-water mark per position; a new peak is locked in and mints H2O to the YUE
  (matches LEARNINGS §81/§114). WAR and H2O are not deployed: PREVIEW only.

### 19.5 Type (hers)
- `EP/sources/maria/auncient/110_…_cp437_vs_linux_legibility_specimen.pdf`, `111_…_pan_codepage_latin_greek_cyrillic_specimen`,
  `112_…_colored_relief_concept_specimen` (each with a `_v2`), `113_auncient_gasp5_deuteronomy_52qfn_folio.pdf`, 119/120:
  Type 3 fonts in plain PDF streams. F_RELIEF and F_DORADO: 95 glyphs (ASCII 32–126), FontBBox −4 −32 76 104, widths
  28–68 units, each glyph a set of bevelled pixel polygons drawn three times (shadow offset 3,−3; mid 1.5,−1.5; face),
  the author's "3D-LFO relief"; F_LFO (diamond welds, slashed zero), F_GRK/F_CYR/F_BOX code pages, the 52-QFN family.
- The author's mail (2026-11-30): the codepage fonts with zero anti-aliasing; weight and optical size from slicing one
  relief block.
- `EP/lib/fonts/terminus/` (OFL) is already on the site.

### 19.6 Instruments (hers; no recording exists)
- The author sent no audio file (mail searched for every audio type, 2026-12-09) and no music link.
- `NB/tsvos_volume_series/TSVOS_BOOK_VOL5_…md` §22.2: the Doncamatic, 8 tracks × 16 steps, one track per Antikythera
  wheel.
- `NB/unfiled/qfn44_canon_v5_roundtrip.pdf.md` (~lines 5835–5891): the seven engines D1–D7, each a tube, a Latin verb
  and an instrument, 432 Hz to 1080 Hz (D1 TENERE whistle 432 Hz … D7 SIGNARE plush larynx 1080 Hz).
- `NB/tsvos_volume_series/TSVOS_BOOK_VOL6_…md` §39.1: names for the 22 EDO steps (Tivra … Kshobhini), each with an
  Ogham letter.
- `EP/sources/maria/auncient/19_…22_bern1606_*.pdf`: a 36-pipe organ, a 4-stop organ, EDO-22 with 5:4 meantone, a
  seven-instrument consort, Chladni drum modes (Bessel roots J0: 2.4048, 5.5201, 8.6537), bell modes. Instruments and
  modes only, never the hymn texts.
- The author's mail (June): an audio-biopic script with timed cues (a cosmic hum, a glass harmonica from one note to a
  chord, digital static, a sine bursting into white noise) — a brief for an opening, realised by us.
- Not to use: `EP/atropa/frontend/crabs_overture.html` carries others' melodies. Note: its major scale
  [0,4,8,10,14,18,21] differs from `Edo22.MAJOR` [0,4,7,9,13,16,20]; check before using either as hers.

### 19.8–19.10 Places (hers)
- Print shop: `EP/sources/maria/auncient/02_quantel528_movable_type_…_specimen.pdf`, `04_master_comparative_printing_technologies_atlas.pdf`
  (chase, quoins, an Orotone galley, sorts with set widths M 18u, E 14, T 13 and kerns T-A −0.5u, F-O −1u; four print
  regimes).
- Under the basin: `NB/miscellaneous/organon_kai_oneiros_…_root_prompt.md` (Mundus Subterraneus: 4 fire chambers,
  64 water chambers, a 220-pipe voice organ).
- Workshop: `NB/periodicals_and_reviews/the_model_engineer_issue_11_review.md`, `…_12_review.md` (eight machines, each
  with a named interlock failure).
- Later candidates: the Tlingit clan house (17 pin nouns round a Raven centre, `NB/philosophical_classics/TAO_TE_CHING_…`),
  the associahedron temple (lore index excerpt only), the Hammond organ hall (`EP/atropa/frontend/hammond_h111_dashboard.html`).
