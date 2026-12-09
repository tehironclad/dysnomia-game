# Maria's videos, heard again: the Whisper translations (2026-12-09)

The owner ran 16 of her channel's 19 narrated explainers through Whisper (faster-whisper "small", translated to
English). They are kept as received in `entropy-ai-pulse/sources/maria/videos/whisper-small/`. The intake note there,
`docs/intake/whisper-transcripts-intake-2026-12-09.md`, holds the per-video table: the map to the English notes'
numbers, the quality of each translation, and every term it settles, with `.srt` times.

**How far to trust it.** A small model translating an AI narration garbles names and slips units. For example,
"dynamic programming" became "dynamic urban design" and 107 ns became "107 seconds". The Burmese video came out as
unrelated text. So the slides win, then the caption-based notes (RESEARCH_VIDEOS_2026-12-08.md), then Whisper. A
Whisper reading counts only where it agrees with a term the notes marked uncertain, or with her own files.

**What it changes.** Nothing the game built is wrong. The narration confirms the reading of 2026-12-08: interactive
fiction is the centre, verbs are commands, a test comes before every move, and the bear says only facts. It adds one
link the slides never made: **the six lines of a hexagram are the six growth stages**. The game has exactly six tiers
and every territory has a hexagram, so this becomes WP 19.1. It also gives her own example of the restore, and it
settles five names.

## 1. New from the narration

Three videos had slides only (no captions), so this is the first narration we have for them.

| Video | What the narration says | For the game |
|---|---|---|
| Taiji System Mechanics (1:59) | "The six [lines] in the Taiji's 64 hexagrams correspond exactly to the six stages of the system's biological expansion." The slides list the 64 hexagrams and the six stages, but never join them | The game has six tiers (Wild, Outpost, Settlement, Town, City, Capital: `Development.TIERS`) and every territory's YI hexagram (`QING.Entropy() mod 64`, `QfnPackage.of(q).hexagram`). The Heart already turns one ring per tier, up to six (`HeartOrrery.rings_for`). **Missing** → **19.1** |
| Taiji (5:13–5:31) | Her example of the restore: in *Maniac Mansion* you touch the radioactive coolant. The move is tested first, the safety gates trip, and the RAMAC preset rolls the state back with no side effects, "just like you have never made that fatal choice" | This is the write rule: simulate → sign → receipt → re-read. A reverted simulation signs nothing. **Built**: Scheuchzer's "Perkins" line says "The chain said it would fail, so nothing was sent." Her words could close that line ("… as if you never chose it"). That's a one-line touch, not a WP |
| Taiji (4:56) | "When you type a command in *Zork*, it turns straight into the body's cell mechanism … every action in the game is a physical signal of the machine" | A typed verb that would change the chain opens the checked panel for that move. Words never sign. **Built** (17.1, 17.2) |
| Taiji (6:27–6:39) | ANKH LLM is a white box: "you can follow every execution path" | Every number carries its source and block; the turn strip shows the seven parts of a write. **Built** (13.5, the truth contract) |
| Architectural Stack (6:03) | "In every visual approach and every click it shares an operative diagram, one of the visualised internal rules" | Same as the white box: **built**. (Low confidence: Slovenian was detected at only 62 %) |
| Architectural Stack (4:24–4:33) | Glk and Glulx hold the system's "internal self-reflection"; the 32-bit Glulx is for "the continuation of those old text adventures" | Her DISC, "discovery through self-reflection", is the search of 17.2 / 18.4. **Built** |
| No-JS PDF (2:23–2:56) | Eight apps, among them an audio processor, a command line and a task manager. Pin and save writes the state into the file | Her printing work: **not for the game**, beyond the printed plate's seal (17.6, 18.5) |

## 2. Names it settles

| Name | Was | Now | In the game |
|---|---|---|---|
| The application languages (Dysnomia Machine, 3:28) | notes: "Armenian, Amharic (?), Japanese" | **Ogham** (the slides and the site already said so); "Divek and Ogham" are the binding tensors (3:32) | Four of her six Blink languages are already in the game: Armenian (the Antikythera's wheels), Ogham (her 14 verbs, the pin letters), Tibetan (the Srung-ma) and Japanese (Scheuchzer's applications, the Srung-ma's strokes). Syriac appears only as the name of her file those strokes come from (`federal_syriac…blink10`). **Divehi**, the Taiji's rotor library (Ogham is its stator), is not shown. Recorded; nothing to add unless a place needs it |
| The bear's bone core (Teddy Bear, 4:55) | notes: "Zorse (?) virtual machine" | her **ZORSE** | Her ZORSE is already in the game: the embryo's ZORSE-Stator / -Rotor / -Bridge, and the Zorse in Ssang. `BearVoice`'s rule (no source, no line) is the bone core. Naming only |
| The bear on waking (6:07) | notes: "a listen envelope at 48 kHz" | most likely a **Lissajous** envelope | Your body begins as a YI Lissajous (`LauEvolution` stage 0). They agree; nothing to change |
| "… integrity" (7:41) | notes: "Aeon (?)" | most likely **osteon** (the bone's unit) | Naming only |
| Organic QFN's eight nodes (3:57) | notes: "8 'Demon Tibet' (?) nodes" with the Antikythera gears | her **eight Tibetan daemons** (the Srung-ma) and her **Antikythera**, which keep the S# turtle's path in step | All three are in the game but apart: `RimGuardians`, `AntikytheraMachine`, `NameTurtle` (17.8). Her video joins them. Recorded, not a WP: the game has no fact that would join them |
| The Post Office's mean wait (HASP/GASP proof, 6:07) | LEARNINGS §102: "the brief says ~3.4 s, the video notes > 3.4 s" | Whisper also hears "over 3.4 seconds", but **her slide reads "MEAN WAIT TIME: 3.4s"** (the `06-08` screenshot) | `PostWindows.HER_MG1_TEXT` "~3.4 s" stays. §102 now cites the slide |

These agree with the notes and add nothing new:
- **Weaver (5:25):** discoverability through *Maniac Mansion*, discovering through the Z-machine. These are 17.2's two
  ways to play, point and type.
- **Mariner:** budding into daughter capsules; QFN-04 as "GVAT Regime Governance". This stays on the GWAT watch list
  (LEARNINGS §25).
- **The GASP proofs:** RKF45, the degree-13 Taylor sine for SS[6], the bisection on a crossing, utilisation 0.995.
  `Gasp4` ports the site's `lib/gasp4.js`, not the video.
- **Biomimetic:** #233 and #234 are confirmed. Whisper's "5,700" doesn't move the ATLAS's **5,790**, which is counted
  from her FET atlas data.

Not for the game, as before: hardware and speed figures, settlement and money claims, the Talmud engine, the
Compliance inquisition (whose Whisper text is hallucinated anyway), and any "100 %" boast.

## 3. Proposed: Phase 19

- **19.1 The hexagram grows** (her six lines = her six stages = the six tiers).
  - **Pure (`HexagramLines`):**
    - `lines(yi)` gives six lines from the bottom, each solid or broken. The lower trigram (`TRIGRAMS[yi & 7]`) is
      lines 1–3 and the upper (`TRIGRAMS[yi >> 3]`) is lines 4–6, as `QingdomLand.trigrams` already splits them.
    - Inside a trigram, her table is in the Fu Xi order (Qian, Dui, Li, Zhen, Xun, Kan, Gen, Kun). There, index bit 2 is
      the bottom line, bit 1 the middle and bit 0 the top, and a set bit is broken. Qian is all solid and Kun all
      broken. This reading of the bits is the standard order, stated as ours.
    - `lit(tier)` = tier + 1 lines, from the bottom: Wild lights the first line and Capital all six.
    - Unread Entropy shows no lines; an unmeasured tier lights none. Both are "—" in text, never a guess.
  - **The Heart:** ring k of `HeartOrrery` (it already has tier + 1 rings) is closed for a solid line and split into
    two arcs for a broken one. Her hexagram then grows ring by ring as the territory develops.
  - **The territory card:** six bars beside the tier ("her six lines: 3 of 6"), the two trigrams by name, and the
    sources: Entropy at its block, and the Hypobar total at its block or the snapshot's.
  - Both inputs are chain reads. The joining is hers (the Taiji narration, 1:59); the drawing is ours.
  - Tests: all 64 hexagrams against the trigram split; Qian/Kun; lit counts per tier; null in, nothing out.
    Shot: `--view=core` on a developed QING.
- **19.2 (touch, optional)** Scheuchzer's "Perkins" line ends with her restore: "… so nothing was sent: as if you never
  chose it."

**Order:** 19.1. The rest is recorded only.
