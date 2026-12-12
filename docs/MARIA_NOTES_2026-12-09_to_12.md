# Maria's notes, 9–12 Dec 2026: what can go in the game

Sorted the same way as LEARNINGS §25. Only the items below are usable. Every fact here was checked against
an outside source. Where his line and the real fact differ, the game shows **the real fact**.

Tags:
- **[fact]**: checked; safe to show as true.
- **[his idea]**: his reading or framing; may only be shown labelled as his.
- **[flavour]**: wording or mood only; not a claim.

---

## 1. Codex: computing history (new "History" group, or the glossary)

| Title | Text for the game | Tag | Source |
|---|---|---|---|
| CYCLADES | French packet-switching network (IRIA, Louis Pouzin, 1971–81). It introduced datagrams and the end-to-end principle that TCP/IP later adopted. | [fact] | Pouzin's papers; standard network histories |
| Interpress | Xerox PARC's page-description language of the early 1980s, the direct forerunner of PostScript. The Xerox Star (1981) could already show non-Latin scripts; Xerox's multilingual work later fed into Unicode. | [fact] | Xerox PARC history; Unicode history |
| IBM 602-A | A 1948 electromechanical punched-card calculator. It has no link to Interpress; Maria confirmed that on 10 Dec. | [fact] | IBM product history |
| Engineering by machine, 1952 | E. L. Harder (Westinghouse), "Some engineering problems requiring automatic computation", ACM national meeting, Pittsburgh, 1952, pp. 85–90. Problems such as turbine-disc vibration were among the first given to automatic calculators. | [fact] (citation) / [his idea] (the disc-vibration focus) | Crossref DOI 10.1145/609784.609792 |
| IBM 305 RAMAC | 1956: the first computer sold with a moving-head hard disk (fifty 24-inch platters, about 5 MB). | [fact] | IBM history |
| MONIAC | Bill Phillips' 1949 hydraulic computer of the UK economy: water stands for money. *(Already on the site's kingdoms page; add only if the game has no entry.)* | [fact] | Reserve Bank of NZ / LSE |

## 2. Codex: chain concepts (beside the contract notes)

| Title | Text for the game | Tag |
|---|---|---|
| One register, whole chain | You can't *hold* a blockchain in one register. You can *commit* to all of it in one: Ethereum's 32-byte `stateRoot` is a Merkle root that fixes every account at that block. Maria: "the fallacy is … to build the entire blockchain in a single register." | [fact], with his quote |
| Contour ≠ manifold | A contour line (a level set f = c) is a smooth curve only where the slope isn't zero. At peaks, pits and saddles it pinches or crosses. Maria: "the forceful assumption that a contouring and a manifold are the same property" is the mistake. | [fact], with his quote |
| Bit fields | A machine word is cut into fixed-width fields, e.g. 6 + 2 + 5 = 13 bits, such as opcode, mode and register. Maria described a machine with "a 6-bit arm, a 2-bit arm, and a 5-bit arm". | [fact] (the concept) / [his idea] (the machine) |

**Terrain hook (optional):** if contour lines are ever drawn on the Julia-heightfield map, label saddle points
as "not a manifold here". That would be a quiet, accurate nod to his point. `tools/preview_terrain.gd` already
prints slope stats per territory.

## 3. Specimens and places (kingdom / Field flavour)

| Item | Text | Tag |
|---|---|---|
| *Uvigerina peregrina* | A real deep-sea foraminifer: a single cell with a chambered limy shell. Ocean scientists use it to read past oxygen levels. *Don't* give it a slot in the numbered organism list (`kingdoms` ORG 0–18) unless he assigns it a number; that list follows his book. | [fact] |
| 'Uvea (Wallis Island) | A volcanic Pacific island with crater lakes. *Vao tapu* means "sacred forest" there. | [fact] |

## 4. Small flavour lines (Steward or NPC chatter; no claims)

- "Wanna call it stationary?": the stator is the part that stands still, and paper is stationery. [flavour]
- "Collage and binders next." [flavour]
- Rave/rhythm: the "division of the beat" counting method is real band teaching. `RaveMusic.beats()` already counts
  beats and their divisions, so this needs no code; at most a DJ line, e.g. "count the division, not just the beat". [flavour]

## 5. Keep out of the game

- **Nothing from 10 Dec 06:14–06:17 his time**, and no living person he named or blamed (9–10 Dec): no names,
  initials or allusions.
- No "rugginnem" content, no recipient addresses, and nothing about his health or diet.
- None of the invented physics or history: the platinum/zinc "remelting", the DMEA/DMAE process, honey with alcohol,
  "honey volcanoes", a Niagara "megacyclone", Pangaea and Antofagasta, the "black USA" capital, Interpress "for Ethiopian
  fonts", "William Delaplace's computer", and rabbits from hair.
- No WORLD/WAR/GWAT addresses (none were given; still not deployed).
- Unverified: the Bambara word for "beehive" and the e-rara item `bau_1/31097637` (it was behind a browser check; not
  read).
