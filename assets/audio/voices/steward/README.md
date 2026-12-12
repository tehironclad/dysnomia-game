# The Steward's voice

The Steward stands at every Core and speaks these lines. They show as subtitles (a line over the
figure and the bar at the bottom of the screen). Drop a recording in this folder, named after its
line id, and the game plays it from the Steward whenever that line is said. The subtitle still
shows. There is no synthesised voice: a line without a file stays silent.

The game looks for `<line id>.ogg`, then `.wav`, then `.mp3`, in this folder
(`res://assets/audio/voices/steward/`). `scripts/audio/voice_lines.gd` (`VoiceLines.STEWARD`) holds
the same list, and a test checks that this file names every line.

## The lines to record

| File | Say | When |
| --- | --- | --- |
| `greeting.ogg` | Welcome. This land computes itself from its numbers; I keep the ledger of what it asks. | You first walk up to the Steward |
| `opened.ogg` | Here is what this land asks of you. Every line is read from the chain, with its block. | You open the Steward's panel (Use) |
| `tour.ogg` | The pylons, the Room, the Heart. Act at any of them and the chain remembers it. | The first landing tour reaches the Steward |
| `su_ready.ogg` | A pylon is waiting. Su there, and your bar here grows. | The panel opens and a Su is doable |
| `no_wallet.ogg` | Looking is free. To act, connect a wallet; I will show you the steps. | The panel opens without a wallet |
| `storm.ogg` | A dust storm. The block hash rolled it; it passes when the blocks say. | A dust storm starts |
| `shower.ogg` | Meteors tonight. Mind the craters; they are the same for everyone. | A meteor shower starts |
| `storm_over.ogg` | The storm is over. The dust settles until the window ends. | A storm ends |
| `idle_numbers.ogg` | Every number here names its source. Press H and it tells you. | Now and then, to the plaza |
| `idle_towers.ogg` | Each tower is a player's bar. The tallest leads. | Now and then, to the plaza |
| `idle_block.ogg` | Another block. The towers felt it. | Now and then, to the plaza |
| `idle_stator.ogg` | The stator is the part that stands still. Stationery is the paper. Mind the letter. | Now and then, to the plaza |
| `idle_register.ogg` | No register holds the whole chain, but one root commits to all of it. The Guide's notes show this block's. | Now and then, to the plaza |

Tips: a calm, even voice; one breath per line; 44.1 kHz mono OGG at a modest bitrate is plenty.
