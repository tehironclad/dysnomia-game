# The free game server (on your own laptop)

Online play (seeing other players, free text chat, push-to-talk voice, shared leaderboards) runs on
**your own laptop**. Nobody pays for hosting. A free **tunnel** gives the server a public `https://`
address and hides your laptop's IP: players connect to the tunnel, and the tunnel forwards to your
laptop.

Nothing here touches the chain. The server never signs anything and never holds keys. Players sign in
with a **free signature** (`personal_sign`, not a transaction), so the server knows which wallet they are.
With no server reachable, the game is single-player as before.

```
player's game ──wss://──▶ tunnel (Tailscale / Cloudflare) ──▶ your laptop: 127.0.0.1:8787 (game server)
```

## 1. Run the server (Windows)

1. Godot must be where `play.bat` expects it (`Downloads\Godot_v4.6.1-stable_win64.exe\`). If it is
   somewhere else, edit the `DIR` line at the top of `server.bat`.
2. Double-click **`server.bat`** in the game folder. A console window opens and shows:
   `Dysnomia game server 'dysnomia' listening on ws://127.0.0.1:8787`.
3. Leave the window open. If the server ever stops, the script restarts it after 5 seconds.

Options go after the file name, for example `server.bat --port=8787 --name=Sunny`:

| Option | Default | Meaning |
|---|---|---|
| `--port=N` | 8787 | local port (the tunnel points here) |
| `--name=…` | dysnomia | shown to players in the sign-in text |
| `--max-players=N` | 200 | connections in total |
| `--room-cap=N` | 64 | players in one territory |
| `--voice-radius=M` | 40 | metres within which voice is heard |
| `--public-host=…` | (none) | only if your tunnel rewrites the `Host` header: the public name(s) players use, comma-separated. A sign-in signed for any other host is refused |
| `--proxy-ip-param=…` | (none) | only behind a proxy that **sets** that URL query parameter to the player's address (the pBank box: Caddy sets `xip` from Cloudflare's `CF-Connecting-IP`, overwriting any value a client sent). Trusted only on a loopback connection. Turns on the per-address limits below for tunnelled players |

**Firewall.** The server listens on `127.0.0.1` only, so nothing on your network can reach it directly. If
Windows asks whether Godot may use the network, you can click *Cancel*: the tunnel connects from
inside your laptop.

**Files** (Windows): `%APPDATA%\Godot\app_userdata\Dysnomia\server\`
- `server.log`: connections, sign-ins, chat lines, scores, and a stats line every 5 minutes. It rotates
  at 5 MB (`server.log.1`).
- `leaderboards.json`: the boards. Back it up if you care about them.
- `tokens.json`: sign-in sessions (valid 24 h), so players don't sign again on every reconnect. Only the
  SHA-256 of each token is stored, so a copy of this file can't sign anyone in.
- With the Telegram bridge (§5c): `telegram_history.json` (the last 50 lines, for players who join later),
  `telegram_prefs.json` (wallets that opted out of moments), `telegram_mute.txt` (yours to write: muted Telegram ids).
  The bot token is never written to any of them, nor to the log.

On Linux or macOS: `GODOT=/path/to/godot tools/server.sh --port=8787`.

### On a Linux box (the pBank box, or WSL2 on a Windows PC)

On the pBank box (pls-portfolio `deploy/box/`, including its Windows/WSL2 version), the server runs as
a systemd service:

```bash
sudo bash tools/install-server-linux.sh            # NAME=<server name> to set --name
```

It creates a `dysnomia-server` service account (never a login) and prints a **read-only deploy key** to add in GitHub (this repo is
private). It clones the repo to `/opt/dysnomia/game` and installs Godot 4.6.1, checked against the
release's `SHA512-SUMS.txt`. It imports the project and starts `dysnomia-server.service` on
`127.0.0.1:8787`, with its files in `/var/lib/dysnomia-server`. Extra options from the table above
go in `/etc/dysnomia-server/env` (`SERVER_ARGS=--name=… --room-cap=…`). If the Entropy pulse node
runs on the same box, it is pointed at this server. Running it again updates the checkout,
re-imports when something changed, and restarts the server.

The box publishes it: give pBank's `install.sh` stage g a `--game-host` name, and the URL is
`wss://<that name>`. On a Windows PC that goes through the box's Cloudflare Tunnel, so you skip
section 2 below. The box's nightly backup copies `/var/lib/dysnomia-server` (the leaderboards).

## 2. Make it reachable: pick a tunnel

### Option A (recommended): Tailscale Funnel

Free, and you get a **fixed** address `https://<machine>.<tailnet>.ts.net`. You don't need a domain,
and your IP stays hidden.

1. Install Tailscale for Windows from https://tailscale.com/download and sign in.
2. In the admin console (https://login.tailscale.com/admin), under **DNS**, turn on **MagicDNS** and
   **HTTPS Certificates**. The first `funnel` command also offers a link to enable Funnel for your tailnet.
3. Open **PowerShell** and run:
   ```powershell
   tailscale funnel --bg 8787
   ```
   It prints the public address, for example `https://my-laptop.tail1234.ts.net/`. `--bg` keeps it
   running in the background, and Tailscale remembers it across reboots.
4. Check it: `tailscale funnel status`. To stop: `tailscale funnel --https=443 off`.

The game's server URL is the same address with `wss://`: **`wss://my-laptop.tail1234.ts.net`**.

Funnel traffic goes through Tailscale's relays, which may limit bandwidth. Presence, chat and a few voices
fit easily.

### Option B: Cloudflare Tunnel

1. Install `cloudflared`: `winget install --id Cloudflare.cloudflared`.
2. **Quick tunnel** (no account): `cloudflared tunnel --url http://localhost:8787`. It prints
   `https://<random-words>.trycloudflare.com`. **The address changes every time you start it**, so you
   have to update it each time.
3. **Named tunnel** (a fixed address; needs a domain on Cloudflare):
   ```powershell
   cloudflared tunnel login
   cloudflared tunnel create dysnomia
   cloudflared tunnel route dns dysnomia game.yourdomain.com
   ```
   Then write `%USERPROFILE%\.cloudflared\config.yml`:
   ```yaml
   tunnel: dysnomia
   credentials-file: C:\Users\<you>\.cloudflared\<tunnel-id>.json
   ingress:
     - hostname: game.yourdomain.com
       service: http://localhost:8787
     - service: http_status:404
   ```
   Start it with `cloudflared tunnel run dysnomia`, or install it as a Windows service:
   `cloudflared service install`. The URL is `wss://game.yourdomain.com`.

WebSockets pass through both tunnels with no extra settings.

## 3. Tell the game where the server is

Either:
- **for everyone:** the site's `https://enterdysnomia.com/api/game-server` returns `{"url": "wss://…"}`.
  The game asks it when a player arrives in a territory. Set it to your tunnel address.
- **per player:** **F2 → Online & voice… → Game server**: paste `wss://…` and click Apply. Leave it blank
  to use the site's address.

## 4. Keep it running for hours

- Plug the laptop in. In **Settings → System → Power**, set *When plugged in, put my device to
  sleep after* to **Never**. Sleep stops the server and the tunnel.
- To start the server at log-on, open **Task Scheduler** and choose *Create Basic Task*. Set the
  trigger to *When I log on*, the action to *Start a program*, and the program to `server.bat`.
  Tailscale's `--bg` funnel and an installed `cloudflared` service come back by themselves.
- The server is built for long unattended runs. Every connection has bounded buffers, idle
  connections close after 75 s, sessions expire after 24 h, and the log rotates. The whole
  process restarts if it ever exits.
- To see what is happening, look at the log. Every 5 minutes it writes a `stats:` line with
  connections, rooms, chats, voice frames, bytes in and out, and how many messages were throttled or
  refused.

## 5. What players get

- **Presence.** Everyone in the same territory (QING) sees everyone else in real time. Name tags
  show the wallet's LAU Username **as each player's own game reads it from the chain** (`CHO.GetUserTokenAddress`
  → `LAU.Username()`, else the LAU's `name()`, read-only, Multicall3, cached; `LauNames`, `NetNames`) and always
  the short wallet the signature proved: "enteh · 0x18f6…3111". The name a player's game sends is only a
  claim and is never shown. No LAU, or the read failed: the short wallet alone. Guests show as "guest"
  (nobody can carry a name without signing). A LAU switch re-sends the profile; the others re-read the chain.
- **Inside places.** The arcade, Sunny's Pub and the QING room each have their own room, `<qing>/arcade`,
  `<qing>/pub`, `<qing>/hall` (the place's own coordinates); the Void is one room for everyone, `<VOID>/void`.
  Players in the same place see and hear each other, and "say" chat reaches that place. Leaving a place is not
  a new arrival in the territory.
- **Guests** (not signed in) can see and hear everyone, but can't chat or talk.
- **Sign-in** is automatic once a wallet is connected: the game first shows one line ("Sign in to the game
  server so others see your name: one free signature, not a transaction"), then the wallet asks for a free
  signature of a text that names your server, the host name the
  player connected to, a one-time code and a 10-minute expiry, and says it is not a transaction. If the
  player says no, they stay a guest and are not asked again (a *Sign in* button stays in F2 · Online and in
  the notification panel; the activity feed's header says so). A saved session token (24 h, kept per server
  URL and wallet in `user://net.cfg`) signs in on the next launch with no signature. Another wallet signs in
  again on a new connection. The
  **game builds that text itself** (the server only supplies the code and its time) and signs nothing else,
  so no server can get a player's signature on another text. The server checks it with `ecrecover`, and
  only for its own host name (the WebSocket's `Host`, or `--public-host`): a signature a malicious server
  collected for itself can't be replayed here. After that, a 24-hour session token means no more prompts;
  the game sends it back only to the server address that issued it.
- **Chat**: in the chat bar (T), press Tab to switch to **say**. It is free and not on chain. It shows in
  the chat feed and as a bubble over the speaker.
  You can mute players (F2 → Online & voice), and mutes are kept on that player's computer only.
- **Voice** (hold X): off until the player turns the mic on in F2 → Online & voice. It is
  positional: you hear people within 40 m, from where they stand.
- **Leaderboards**: `Net.top(board, n)` / `Net.submit(board, entry)`. Rows always come from signed-in
  wallets, and each row says how it was checked. Arcade rows are "unverified" (the game reported the
  score). Fair rows are checked against their ticket's receipt, and replayed once the fair games
  expose a replay hook. When the server is unreachable, boards show "—".

- **Game invites and wagers** (§8b): press **N** (or click the bell beside the wallet chip) for the
  notification panel. It lists who is signed in now, so you can invite them to pool or Twenty-One at the arcade of
  the territory you are in, with an optional stake in Ⓐ. The invitee sees the invite there (and a toast) and can
  accept or decline it; it expires after 90 s. Accepting walks both players through the arcade door and sits them
  down at the table. Both confirm the stake at the table (or play without it). Moves go through this server, not
  the chain, and both players' games replay them. A stake is honour-bound: the loser pays the winner with an
  AFFECTION transfer from their own wallet, and the game shows it ✓ paid only when the chain has that Transfer.
  With no server, the panel says that invites need it.
- **"Join me"**: the same list has *Pool*, *21* and *Join me* on every name. *Join me* asks that player to
  come to where you are (your territory, its QING room or its arcade/pub). Same book, limits and 90 s expiry
  as game invites. Accepting opens no game: their own game takes them there through the normal ways in (a
  warp to the QING, then that building's door; never a teleport).
- **The activity feed** (§8c): a few fading lines under the territory card, "enteh came online", "Bob entered
  the arcade", "enteh beat Bob at pool (2 Ⓐ stake, honour-bound)", with each player's face. Its header says who
  is online to invite ("2 others online · 2 to invite (N)"). K folds it; the notification panel keeps the history.

## 5b. Sharing with the site: the pulse node

The website has a companion server, the **pulse node** (entropy-ai-pulse: `pulse-node/`, `docs/PULSE_NODE.md`).
It runs the site's API on a spare laptop with its chain indexes warm, chat history and storage on disk,
and Vercel relaying to it. It reads this server's live numbers for the site:

- Same laptop: start it with `pulse-node.bat --game=ws://127.0.0.1:8787` and give it a second Funnel port:
  `tailscale funnel --bg --https=8443 8788`.
- Separate laptop: `--game=wss://<this laptop>.<tailnet>.ts.net`.

It connects as a guest (it never joins a room, so nobody sees it), sends `C_INFO` every 20 s and
`C_LB_TOP` when the site asks, and pings every 15 s. The site then shows `/api/game-live`: players and
signed-in counts per territory, and the boards. That is one extra connection. Players' game settings
(F2 → Chain → Site API) can point at the node's address as well as at the site.

**Season boards (WP 15.8).** `C_LB_TOP` with the board id `<qing>/season:<game>` (game: `golf`, `engine` or one of the
midway's seven) answers this season's best round per wallet at that QING. Nothing is submitted for it: the server reads
the QING's room lines from the chain and replays each `🎪` line from its ticket (`FairBoard.read`, as every client does),
then cuts them by season (`SeasonBoard`: a round counts for the season it was posted in, only if its ticket was bought
in it too). Rows have the shape of the other boards; `check` says "verified: room line replayed from its ticket (season
N, to block B)". A failed read answers `ok: false` with the reason, never an empty board in its place.

**The week's weather (WP 16.3, §8i).** `S_INFO` also carries the past week's weather (the strongest storm, shower, solar
storm, frost and eclipse across every QING, each with its QING and deciding block), which the node serves on
`/api/game-live` as `weatherWeek` and the site's download page shows. Start the server with `--no-weather` to leave it out.

## 5c. Telegram: bridge Sunny's Pub to the game

The game server can bridge **one Telegram group** (Sunny's Pub) both ways: the group's lines show in the game
(the chat dock's Telegram tab, 0; the TV in Sunny's Pub), signed-in players can write to the group from the chat
bar (T, then Tab to **TG**), and a short digest of real game moments (wins, #1 records, arrivals) goes to the group
at most every 2 minutes, with the download link. Only the server talks to Telegram; players never see the bot's
token. Nothing in it is on chain. With no token set, the bridge is off and the server says nothing about it.

**The token is a password.** Anyone who has it can post as your bot and read your group. Put it only in the
server's environment file below. Never paste it into a chat (not even with Claude), an issue, a commit or a
screenshot. If it ever leaks: @BotFather → `/revoke`, then put the new one in the file.

1. **Make the bot.** In Telegram, open **@BotFather** (the blue tick one) → `/newbot` → a name (e.g. "Sunny's Pub
   game") → a username ending in `bot`. BotFather answers with the token (`123456789:AA…`). Keep that message to
   yourself.
2. **Let it read the group.** Still in @BotFather: `/setprivacy` → pick your bot → **Disable**. (With privacy on, a
   bot only sees commands, so nothing would reach the game.)
3. **Add it to the group.** In Sunny's Pub: group info → Add members → your bot's username. It needs no admin
   rights to read and post. If the group restricts who may post, allow the bot to send messages.
4. **Put the token on the server.** On the box (the Linux service, §1 "On a Linux box"), edit the environment file
   the service reads. It is root-only (mode 600) and outside git; the installer creates and keeps it:
   ```bash
   sudo nano /etc/dysnomia-server/env
   ```
   Find the `# TELEGRAM_BOT_TOKEN=` line the installer added, remove the `# ` and paste the token after `=` (no
   quotes, no spaces). Leave `TELEGRAM_CHAT_ID` empty for now. Save, then rerun the installer, which restarts the
   server and says which state the bridge is in:
   ```bash
   sudo bash /opt/dysnomia/game/tools/install-server-linux.sh
   ```
5. **Find the group's chat id.** Write any line in Sunny's Pub. With a token and no chat id the server relays
   nothing; it only writes the chat ids its bot sees into its log:
   ```bash
   journalctl -u dysnomia-server -n 200 -o cat | grep "sees chat"
   ```
   It prints e.g. `this bot sees chat -1001234567890 (supergroup "Sunny's Pub")`. That number (with its minus sign)
   is the chat id. The token never appears in the log.
6. **Turn it on.** Back in `/etc/dysnomia-server/env`: `TELEGRAM_CHAT_ID=-1001234567890` (yours), save, and run
   the installer again. It prints `Telegram bridge: on`. From now on only that chat is bridged; any other chat the
   bot is added to is ignored.
7. **Moderation.** `TELEGRAM_MUTE_IDS=111,222` in the same file (Telegram user ids) keeps those people's lines out
   of the game; a restart applies it. Without a restart: one id per line in `/var/lib/dysnomia-server/telegram_mute.txt`
   (re-read every minute). Other bots' messages never reach the game. In the game each player can also mute people
   in F2 → Online & voice as before.

Windows laptop (`server.bat`): put `set TELEGRAM_BOT_TOKEN=…` and `set TELEGRAM_CHAT_ID=…` lines in a file
`server.local.bat` next to `server.bat` (git ignores it); `tools/server.sh` reads `server.local.env` the same way
(`TELEGRAM_BOT_TOKEN=…` lines; `chmod 600` it). Steps 1–3 and 5–7 are the same.

**What players get:**
- **Read** (everyone, guests too): the chat dock's **Telegram** tab (press **0**), with each line as
  "<name> · Telegram": a Telegram name is whatever its owner typed, never a LAU, and never gets a ✓. Players who
  wrote from the game show as "<their chain name> (in game)". Photos, stickers and so on show as "[photo]",
  "[sticker 🌻]"; an edit in Telegram replaces the line. The TV on the right wall of Sunny's Pub shows the latest lines.
  Players who join later get the last 50.
- **Write** (signed-in players only): in the chat bar, Tab cycles say → TG → post. The bot posts "<chain name> (in
  game): text" as plain text: links are defanged (`scam[.]com`, `[://]`), `@mentions` and `/commands` are broken
  up, markup is stripped. Limits: one line every 10 s and 30 an hour per wallet, 18 a minute for the whole group.
  A guest who picks TG sees the steps to sign in (one free signature), not a refusal.
- **Moments** (the digest): "enteh beat Bob at pool (2 Ⓐ stake, honour-bound)", "… set a new #1 on Void Lanes:
  4,200 ✓", "… walked into Sunny's Pub at …", one bot post at most every 2 minutes, each arrival at most once per 3 h,
  with "Open the game: https://enterdysnomia.com/download". Never about guests. A player can opt out in F2 →
  Online & voice ("Post my game moments to Sunny's Pub on Telegram", on by default); the server keeps the choice
  per wallet. A wager says "✓ paid" only when an event carries a verified payment; the server itself never does.

## 6. Limits (what protects your laptop)

| Limit | Value |
|---|---|
| connections | 200 total; 32 still handshaking; 8 per address (not behind a tunnel, or behind one with `--proxy-ip-param`) |
| message size | presence exactly 19 B, ping 5 B, voice ≤ one real frame (ADPCM 167 B, µ-law 324 B), chat ≤ 1 KiB, score ≤ 16 KiB; anything else is a strike |
| voice | 60 frames/s per talker (burst 75); at most 8 people talking at once in a room (the 9th is told to wait for a gap): each frame is copied to every listener in range |
| leaderboards | only `daily:<day>`, `<qing>/fair:<a midway game>` and `<qing>/arcade:<an arcade game>`, for a QING in the registry; a fair score must be for its board's own game; at most 300 arcade (unverified) boards, so they can never crowd out fair and daily ones |
| sessions | a wallet keeps its 8 newest tokens; 20,000 in all (the soonest to expire go first) |
| bumps | not relayed from a player placed or warped (> 250 m/s) in the last second: positions are the client's word |
| log | client text in a log line can't break it: line breaks and control characters are written as `\n`, `\u001b` |
| message content | every JSON field is read by type (`NetProto.str_of`/`int_of`): a wrong type is ignored or refused, never a script error |
| per connection | 120 messages/s, 48 KB/s (bursts to 96 KB), presence 15/s, voice 60 frames/s, chat 1/s (burst 4), scores 1 every 2 s |
| abuse | 20 malformed messages, or 400 throttled ones in 20 s, closes the connection |
| invites | signed-in wallets only; 1 every 5 s (bursts of 3, answers included); 3 waiting per wallet; 90 s to answer; 2 live games per wallet |
| game moves | signed-in players of that game only; 3/s (burst 8); known moves only (an unknown one is a strike); integer arguments within ±100,000; 600 moves a game; a game with no move for 30 min is abandoned |
| sign-in | 5 tries per connection; 4 signature checks a second for the whole server (each takes ~0.1 s, on a worker thread), and 1 a second (burst 4) per address the proxy named, so one address can't take the whole budget; more wait their turn (18 at once: all signed in within 3.2 s) |
| timeouts | handshake 15 s, idle 75 s (clients ping every 15 s) |
| Telegram (§5c) | writing: signed-in wallets only, 1 line / 10 s and 30 / hour per wallet, 18 / minute (1 / s) for the group, 8 waiting at most; the digest: 1 post / 2 min |

Behind a tunnel, every connection arrives from `127.0.0.1`, so per-IP caps can't tell players apart,
and the per-connection token buckets do that work instead. A proxy that names the player (the pBank box:
Caddy writes Cloudflare's `CF-Connecting-IP` into the `xip` query parameter, pls-portfolio
`deploy/box/install.sh` stage g) plus `--proxy-ip-param=xip` in `/etc/dysnomia-server/env` brings the
per-address caps back. Without that flag the parameter is ignored.

## 7. Capacity and bandwidth (laptop on home internet)

These numbers were measured in `tools/net_selftest.gd`. Payload is what the game sends. Add about 90 bytes
of overhead per packet for WebSocket, TLS, TCP/IP and the tunnel.

| Stream | Payload | With overhead |
|---|---|---|
| presence, one player up (10 Hz × 19 B) | ~180 B/s | ~1.1 KB/s ≈ 9 kbit/s |
| presence, down to one player, per other moving player | 200 B/s | +0.9 KB/s per tick header ≈ 10 kbit/s for the first, +1.6 kbit/s each after |
| voice, one talker up (IMA-ADPCM 16 kHz, 50 × 167 B) | 8.3 KB/s | ~13 KB/s ≈ 105 kbit/s |
| voice, to each listener in range | 8.4 KB/s | ~13 KB/s ≈ 105 kbit/s |

Your laptop's **upload** is the limit (home upload is often 10–40 Mbit/s). Some examples:
- 10 players in one territory: each receives about 2.8 KB/s of presence, so the laptop sends
  ≈ 28 KB/s ≈ **0.25 Mbit/s**.
- 30 players in one territory: ≈ 6.7 KB/s each, so ≈ **1.6 Mbit/s**. Presence grows with the
  square of the room size.
- Voice: each talker costs ≈ 0.1 Mbit/s per listener in range. 5 people talking with 6 listeners
  each come to ≈ **3 Mbit/s**.
- CPU: the relay is light. A sign-in costs ~0.1 s on a worker thread.

Measured with `tools/net_load.gd` (2026-11-26, 20 players walking in one territory at 10 Hz, 2 talking): one
listener receives ≈ 20 KB/s (presence 3.3 KB/s, voice 16.9 KB/s), sends 0.2 KB/s; the server sends 386 KB/s
(≈ 3.1 Mbit/s of payload) in all, at ~5–15 % of one core, memory flat (≈ 350 MB, most of it the project's
autoloads); a reconnect storm (all 20 drop and return, three times) leaves no ghost connections.

A typical laptop on 20 Mbit/s upload handles about **50–100 players** spread over territories, with a
handful talking at once. Lower `--voice-radius` or `--room-cap` if the upload saturates.

## 8. Protocol (for developers)

One WebSocket **binary** message is `[type u8][body]`, little-endian. The code is `scripts/net/net_proto.gd`.
- Presence: the client sends `C_STATE` = t u16 (sender ms) + x, y, z int32 cm + yaw u16 + flags u8 + anim u8 (19 B).
  Every 100 ms the server sends `S_STATES` = n u8 + n × (id u16 + the 18 bytes), changed players only.
  Receivers interpolate 150 ms in the past on the sender's clock (`NetInterp`).
- Voice: `C_VOICE` = seq u16 + codec u8 + frame. The server relays `S_VOICE` (id u16 first) to players in the
  same room within the radius. A frame is 20 ms at 16 kHz: IMA-ADPCM, 3-byte header + 160 B
  (`VoiceCodec`).
- Everything else is a small JSON body:
  - `S_WELCOME {id, nonce, issued, server, login, boot, voice_radius, features}` (`login` only for clients older than
    sign-in v2; `boot` is random per server run: a client that sees another one knows the server lost its invites
    and games, which live in memory only)
  - `C_AUTH {wallet, sig, host}` or `{token}`, answered by `S_AUTH {ok, wallet, token}` or `{ok: false,
    reason, nonce, issued}`
  - `C_JOIN {room, name, head, acc, body}`, which brings `S_PEER` / `S_PEER_LEAVE`. A room is a QING address, or
    `<qing>/<place>` (arcade, pub, hall; `<VOID>/void`). A client with a session token sends `C_AUTH {token}` before its
    `C_JOIN`, so the room meets it signed in.
  - `C_CHAT {text}`, relayed as `S_CHAT {id, wallet, name, text, pos}`
  - `C_LB_TOP` / `C_LB_SUBMIT`, answered by `S_LB`
  - `C_INFO {req}`, answered by `S_INFO {req, server, v, uptime_s, connections, players, signed_in, guests,
    rooms: [{room, players}], boards: [{board, rows}], weather_week?}`. Guests may ask. It returns counts only (and
    the past week's weather, from block hashes: §8i). The welcome lists `"features": ["info"]`.
  - `S_NOTICE {code, text}`
  - The activity feed (§8c, its own message numbers like bumps; the welcome lists `"events"`): `C_PLACE` (41)
    `{place, room}`, `C_CLAIM` (42) `{claim, room}`, and `S_EVENT` (105) `{ev: {k, w, n, …}}`.
  - Ssang's keys (§8j, its own numbers; the welcome lists `"ssang"`): `C_SSANG` (83) `{match, from, bits, h}` →
    `S_SSANG` (124) `{match, by, from, bits, h}` to the other player of that live "ssang" match.
  - Song requests (§8e, its own numbers; the welcome lists `"jukebox"`): `C_SONG` (60) `{text, room}`, relayed to
    that QING's room as `S_SONG` (120) `{w, n, text, room, t}`.
  - The Telegram bridge (§8d, its own numbers; the welcome lists `"telegram"` only when it is configured): `C_TG` (50)
    `{text}`, `C_TG_PREFS` (51) `{moments}`, `S_TG` (110) `{line}`, `S_TG_HISTORY` (111) `{lines}`, `S_TG_STATUS` (112).
  - Invites and head-to-head games (the welcome lists `"invites"` in `features`; §8b): `C_ONLINE {req}` →
    `S_ONLINE {req, ok, players: [{wallet, name, room, busy}]}`; `C_INVITE {to, game, stake, room, door}`;
    `C_ANSWER {id, answer: accept|decline|cancel}`; each change → `S_INVITE {invite}` to both wallets; an accept
    → `S_MATCH {match}` (the full record, log included); `C_MOVE {match, op, a}` → `S_MOVE {match, move: {seq, by,
    op, a, t}}` to both; `C_RESULT {match, winner, digest}`; anything refused → `S_REFUSED {what, error}`.
- Sign-in text: `NetProto.login_message(server, host, nonce, issued)` ("Dysnomia game server sign-in",
  server, host, nonce, issued and expiry in UTC, "not a transaction"), built by the client
  (`NetClient.login_for`) and rebuilt by the server. The nonce is new for each attempt and lives 10 minutes.
  `Wallet.sign_message` signs only texts that start with that title or the wallet test's.
- Run the checks: `godot --headless --path . -s res://tools/net_selftest.gd` (its own server; `-- --port=N` if 18787
  is taken), or add `-- --url=ws://127.0.0.1:8787` to test a running server. `tools/net_bot.gd` is a scripted remote
  player (`--wander=R`, `--talk=tone:440|wav:FILE`, `--record=FILE.wav` for voice measurements, `--stats`);
  `tools/net_load.gd -- --url=… --n=20 --talkers=2 --storm=3` is the load check.

## 8b. Invites and head-to-head games (for developers)

**What runs where.** The server keeps the invites (`InviteBook`, pure: `pending → accepted | declined | cancelled |
expired`) and, for each accepted invite, a match record: `{id ("n" + 7 hex), game, players [inviter, invitee],
names, stake, room (the QING), door ("arcade"), created, log, status, result}`. The inviter is player 0 (breaks,
acts first), as in TableBook. The server **only orders and stamps moves** (`seq`, `by` = the player index of the
signed-in wallet that sent it, `op`, integer `a`, `t` = its clock in ms). It checks who may move and which moves a
game takes, but never judges a move and never sees a wallet's money. On sign-in (also by token after a reconnect) it
sends the wallet its invites and games again, so the panel and the table resume.

**Replay on both machines** (`NetMatch`, pure). The same rules the room-line games use:
- pool: `shot [dx, dy, power]` into `EightBall`/`PoolSim` (integer physics), so both tables match to the micrometre;
- Twenty-One: `Duel21`, each card from a block hash. The block is **the first block whose timestamp is at least
  `NetMatch.CARD_MARGIN_S` (2 s) after the server stamped the move** that asks for it: the deal is the move that
  started the game, and a hit is the hit itself. Nobody can know that hash when the move is made, not even the server.
  Both machines read that block from the chain (`BlockClock.first_at`, read-only). This is fair as long as the
  server's clock is right. A clock running more than 2 s slow would let a hitter see the block first;
- the Bars Duel (WP 17.4, `"bars"`, `BarsMatch`): the deal block (as Twenty-One's) gives its hash **and** the block both
  decks are read at: each machine reads `CHAN.Yan` → `YUE.Bar` for both players over every QING founded by then
  (`BarsRead`, one Multicall, after the territory list catches up to that block). `pick [stat]` (0 RAVEN, 1 EAGLE) is
  hash-anchored like a hit: the first block ≥ 2 s after its stamp draws the other player's card, so the picker never
  sees it first. A player with no bars there: no contest (a push, the stake dropped). Two machines that read different
  decks have different digests, so the game is `disputed`;
- common moves: `sit` (the other player gets "X sat down at your table"), `stake_ok` / `stake_no` (the stake is
  "confirm" until both confirm; `stake_no` from either plays it without the stake), `concede`, `claim` (the waiting
  player, after `NetMatch.IDLE_CLAIM_MS` = 10 min without a move).
When the replay ends a game, each machine sends `C_RESULT` with the winner and a fingerprint of its table
(`NetMatch.digest`). If both match, the server marks the game `over` and agreed. If they differ, it marks it
`disputed`, and nobody owes anything.
**A server restart** loses every invite and game (memory only). A client that reconnects and sees another `boot` in the
welcome (or, from an older server, "No such game." for its move) marks its live games abandoned, says so in the panel,
and the table lets the players go; nobody owes anything on them.

**Wagers** (`Wager`, pure; the `Invites` autoload does the reads). There is no escrow. The loser pays with
`TableBook.pay_debt` (`AFFECTION.transfer(winner, stake)` through the write pipeline: simulate, sign, then the
receipt's Transfer log is checked). A wager shows **✓ paid** only once `eth_getLogs` finds an AFFECTION
`Transfer(loser → winner)` at or after the game's end block (the first block at or after the final move's stamp),
allocated oldest debt first (`TableBook.allocate`). With no such log it shows **⚠ unpaid**, and when the read fails it
shows "—". The check repeats every 30 s for 10 minutes, then every 2 minutes, and again after a payment.

**Client side.** The `Invites` autoload holds this session's notifications (in memory, across scene changes),
mirrors invites, replays games and checks wagers. `NotificationPanel` (scripts/ui/notify/) is the bell and the
panel. The HUD and every place add it with one line. `GamesPlace._latest` gives your live game over the server
first, so `PoolSeat`/`CardSeat` draw it like a room-line game; their moves go to `Invites.send_move` instead of
`TableBook.post`.

**Adding a game** (arcade or fair head-to-heads): add its id (e.g. `"fair:striker"`) with its moves to
`InviteBook.GAMES`, its rules to `NetMatch.apply` (e.g. a `score` move checked by `MidwaySim.replay`), and a place
to sit. The server needs nothing else.

**Check it.** `tools/net_selftest.gd` (the invite, move, result and limit cases); `tools/net_bot.gd -- --invite=0x…
--game=pool|cards --stake=N --play` or `--accept --play` (two bots play a whole game; Twenty-One reads real blocks);
`tests/test_invites.gd`. Screenshots with a bot: `screenshot.gd -- --net-url=ws://127.0.0.1:N --net-key=<test key>
--session=<its wallet> --invite=panel|seated|play|result`. The test key only signs the free sign-in, and
`--net-key` works only in debug (editor) builds: a release build ignores it with a warning.

## 8c. The activity feed (for developers)

`scripts/net/net_events.gd` (`NetEvents`, pure: wire, cleaning, lines, the client's gate), `net_activity.gd`
(`NetActivity`, `Net.activity`: the session's lines and history), `scripts/ui/activity_feed.gd` (`ActivityFeed`, the
HUD's stack; HudLayout slot `"activity"`, top-left under the territory card), `lau_names.gd`/`net_names.gd` (names).

**What the server sends** (only facts it knows itself; never anything about the chain):

| `k` | when | to whom |
|---|---|---|
| `online` | a wallet's first connection signs in (not after a drop shorter than 20 s) | signed-in players |
| `offline` | its last connection has been gone 20 s | signed-in players |
| `arrive` | a signed-in player joins a QING room (not again for the same QING within 10 min) | signed-in players |
| `guest` | a guest joins a QING room (no wallet named) | that room |
| `place` | a signed-in player says they walked into `arcade`/`pub`/`hall`/`void`/`post`/`roof` of a QING (`C_PLACE`, once per 2 min each; `roof` = rode the arcade's roof lift up, sent only to a server whose welcome lists `"place_roof"`, WP 16.4) | that QING's room |
| `match` | an invite to a game was accepted | signed-in players |
| `join` | a "Join me" was accepted (`place` = where) | signed-in players |
| `result` | both machines' replays agreed on a game (never a disputed one); `push` for a draw | signed-in players |
| `record` | a board row took #1 (`verified` as the board checked it) | signed-in players |
| `claim` | a player claims a chain fact (`rocket`: every fair game paid at that QING), once an hour | signed-in players |
| `daily_record` | a replayed daily-challenge run took #1 on today's board `daily:<day>` (§8d; `game`, `score`, `verified`) | signed-in players |

Fields: `w`/`n` (the player's wallet and their game's claimed name), `w2`/`n2` (the other player), `room` (a QING),
`place`, `game`, `stake`, `board`, `score`, `verified`, `push`, `claim`, `t` (server unix time).
**Limits:** per subject (wallet, or "guest|room") 1 event / 5 s after a burst of 4 for the comings and goings
(games, results, records and joins have their own limits upstream); 5 / s for the whole server (burst 20); a
connection may send `C_PLACE`/`C_CLAIM` once every 5 s (burst 4); an unknown place or claim is a strike (which is why a
new place comes with a feature: a client sends `roof` only where the welcome lists `"place_roof"`). Other players' `roof`
events in your QING stand onlookers on the arcade's roof (`RoofCrowd`, ~5 min each, gone on `offline` or their next place):
scenery from the server's word, never a chain fact.

**What a client shows** (`NetActivity`): server events (cleaned again: the server is somebody's laptop), minus
your own comings and goings and places/guests of other QINGs (`NetEvents.relevant`). A `claim` is shown only once
this machine's chain read agrees (`FairProgress.refresh` + `played` for the rocket), else dropped. Plus this
machine's own chain reads (`add_local`, this player only): a 🎪 fair score line arriving in this QING's room once its
ticket receipt and replay check out (`FairBoard.verify`), a player's Hypobar here rising between two reads of the
territory (both blocks), a wager's AFFECTION Transfer log (✓ paid), and your invites sent/accepted. Names are the
chain's (`Net.names`); a line re-renders when a name is read. The gate drops a line repeated within 30 s and keeps the
feed to about one line a second (burst 6); lines fade after 8 s, at most 5 on screen, newest on top; the last 100 stay
for the notification panel's ONLINE ACTIVITY.

**Check it:** `tools/net_selftest.gd` (the events section, the result/record/join checks, the reconnect grace),
`tests/test_net_events.gd`, `tools/net_bot.gd -- --guest | --place=arcade | --claim=rocket | --join-me=0x… | --accept-join
| --start-delay=S --after-peer` (prints every event in the feed's words and each peer's tag as the game draws it).
Screenshot: a local server, bots, then `screenshot.gd -- --net-url=ws://127.0.0.1:N --net-key=<test key>
--session=<its wallet> --activity=4` (waits for 4 lines; debug builds: `--net-lau-of=<bot wallet>=<real wallet>` draws
a bot with a real wallet's LAU name, marked "(test)").

## 8d. The daily challenge (for developers)

One arcade game a UTC day, the same run for everyone (`DailyChallenge`, LEARNINGS §23). Its own message numbers
(`scripts/net/net_daily.gd`, `NetDaily`: C 55–59, S 115–119; 58, 59, 118, 119 are free for it). A client sends them only
when the welcome's `features` lists `"daily"`. The server side is `scripts/net/server/daily_server.gd` (`DailyServer`).

- `C_DAILY_START` (55) `{req, day}` → `S_DAILY_START` (115) `{req, ok, day, game, attempt, left, seed: {state, block,
  hash}, error}`. Signed-in wallets only, `day` must be today (UTC). The server must have read the day's seed block
  itself (`DailySeed`: the first block with timestamp ≥ 00:00 UTC, found by a search on block timestamps); if it can't,
  no scored tries (practice only). **The try is spent here**, not when a score arrives: 3 a day (`DailyBook`), so a
  player can't play many runs and send only the best one.
- `C_DAILY_SUBMIT` (56) `{req, day, attempt, score, log}` → `S_DAILY_RESULT` (116) `{req, ok, day, score, rank, best,
  verified, check, kept, error}`. `log` is the run's input log (`DailyChallenge.encode_log`: one byte of IN_* bits per
  60 Hz step, run-length + base64, ≤ 12,000 characters). The server **replays it** on the day's seed
  (`DailyReplay`, 1,500 steps a frame so a long run never stalls it; ≤ 72,000 steps; a queue of 16, one per wallet) and
  the replay's score is the score. Refused: a claimed score the replay doesn't give ("forged"), a log that runs on past
  the game's end, a try never started or already scored, a run longer than the time since its try started (+3 s), a
  day other than today (yesterday's runs are taken for 10 minutes after midnight). A good run goes on the board
  `daily:<day>` (Leaderboards rows: one per wallet, its best; tie → the earlier run), `verified: true`, `check:
  "verified: replayed on the day's seed (block N, S steps)"`. Taking #1 sends the event `daily_record` (§8c) to every
  signed-in player (the Telegram bridge can forward this kind).
- `C_DAILY_BOARD` (57) `{req, day, n}` → `S_DAILY_BOARD` (117) `{req, ok, day, game, seed, rows (top n ≤ 50), me:
  {signed, rank, score, used, streak, best_streak}, yesterday: {day, game, winner}, left_s}`. Guests may ask.
  `C_LB_TOP` reads `daily:<day>` too; a plain `C_LB_SUBMIT` to a daily board is refused (a verifier).
- **Reset:** the board is keyed by the UTC day, so 00:00 UTC starts a new one (and new tries). Boards older than 7
  days and tries older than 3 are dropped. The book (tries, each wallet's streak of days played) is `daily.json` in the
  server's data folder.
- **Limits:** `C_DAILY_*` one every 2 s per connection (burst 5; over it: "slow down", not a strike); a malformed day is
  a strike.
- **Trust:** the replay proves the score follows from the game's rules on the day's seed and that input log. It can't
  prove a person played it: the seed is public at 00:00 UTC, so a modified client could rehearse it offline or search
  for an input log. The 3-try limit binds honest clients.
- **Check it:** `tools/net_selftest.gd` (the daily block: the welcome, a guest refused, a try, a too-early run, a
  forged score refused by the replay, the true one verified #1, the event, the 4th try refused, a plain score refused,
  `C_LB_TOP`, the rate limit, the reset to tomorrow with yesterday's winner and streak 2; its seed block is a fixture
  so the test needs no network), `tests/test_daily.gd`, `tools/live_daily.gd` (finds today's block on the chain).

### Bumps (players running into each other)

Kept apart from the core types (`scripts/net/net_bump.gd`, numbers chosen away from the sequential ones):
- `C_BUMP` (40) = target id u16 + direction u8 (the push's yaw, 256 steps) + level u8 (5 B). A client sends it
  only when the welcome's `features` lists `"bump"` (the server adds `NetBump.FEATURES`), at most once a second
  per target.
- The server relays `S_BUMP` (104) = from u16 + target u16 + direction u8 + level u8 (7 B) to the room, except the
  sender, after checking both players are in the same room with positions, within 3.5 m of each other (their last
  `C_STATE`), the sender's bucket (1 a second, burst 3; over it is throttling, not a strike) and the target's 1.5 s
  cooldown. The level is capped at a stumble: nobody is knocked down over the network.
- Receivers: the bumped avatar stumbles; the bumped player staggers for at most 0.6 s (`BumpMath.STAGGER_MAX_S`).

## 8d. The Telegram bridge (for developers)

`scripts/net/telegram/`: `net_tg.gd` (`NetTg`, pure: wire, Telegram → game cleaning, labels, game → Telegram
neutralising, token masking, moment lines), `tg_rate.gd` (`TgRate`, sliding windows), `tg_digest.gd` (`TgDigest`,
the batch), `telegram_bridge.gd` (`TelegramBridge`, the server's Node: HTTPRequest long poll + send queue). The
server wires it in `game_server.gd` (`_start_telegram`, `_tg_*`); clients: `NetClient` (`tg_line`, `tg_history`,
`tg_status`, `send_tg`, `send_tg_prefs`), `Net` (`tg_lines`, `telegram_available`, `can_telegram`, `send_telegram`,
`tg_speaker`, `set_tg_moments`, `telegram_changed`), `ChatFeed` (mode `telegram`), `ChatBar`, `ChatFeedPanel` (the
Telegram tab), `PubTgScreen` (the pub's TV), `AccessGates` goal `telegram`.

**Messages** (its own numbers, like bumps and events; the welcome lists `"telegram"` only when the bridge is configured):
- `C_TG` (50) `{text}`: a signed-in player's line. Answered by `S_TG_STATUS` `{what: "send", ok, error, retry_s, code}`
  (`code: "guest"` for a guest) when refused; when Telegram took it, every client gets it back as an `S_TG` line.
- `C_TG_PREFS` (51) `{moments: bool}`: post my moments or not (signed-in only; kept in `<data>/telegram_prefs.json`);
  answered by `S_TG_STATUS {what: "prefs", ok, moments}`. Clients send it after each sign-in.
- `S_TG` (110) `{line}`, `S_TG_HISTORY` (111) `{lines}` (the last 50, right after the welcome), with a line
  `{id (Telegram message_id), src: tg|game|bot, from, text (≤ 280), ts, edited, wallet (game lines)}`. An edit
  re-sends the same `id`; clients replace it (`NetTg.merge`). Codes 52–54 and 113–114 are free for the bridge.

**Server side:** `getUpdates` (POST JSON `{offset, timeout: 25, allowed_updates: [message, edited_message]}`), one
at a time on its own HTTPRequest (never blocks a frame; back-off 5 s → 5 min on errors, 409/401 explained once in the
log); `sendMessage` `{chat_id, text, disable_web_page_preview, link_preview_options}` (no `parse_mode`), one at a time,
paced by the group's limit (18 / 60 s, 1 / s) and Telegram's own 429 `retry_after`. `max_redirects = 0`, and the base
URL and the token are shape-checked before any request (a malformed URL would make the engine print it, token and
all). Every log line goes through `NetTg.mask`. Config: environment only (`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`,
`TELEGRAM_API_BASE`, `TELEGRAM_MUTE_IDS`); `GameServer.tg_env` overrides it in tests. A player's line waits up to 4 s
for the chain's name of its wallet (a server-side `LauNames`, read-only); then the short wallet. Moments: `_event`
hands every event that went out to `TelegramBridge.moment` (kinds `result`, `record`, `daily_record`, `join`, `arrive`,
`place`; never one with a guest or an opted-out wallet); `TgDigest` batches them (gather 15 s, gap 2 min, 6 lines,
arrive/place once per 3 h per player, stale after 30 min) and formats them only when it posts (names are read by then).

**Check it:** `godot --headless --path . -s res://tools/tg_selftest.gd` (its own servers and a mock Bot API,
`tools/tg_mock_api.gd`, on 127.0.0.1; ~75 checks: off when unset, discovery, the wrong chat, edits, placeholders,
cleaning, mutes and bots, guests refused, names, neutralising, plain text, per-wallet / group / 429 limits, opt-out,
the digest, history for late joiners, malformed input, and the token in no log line, message or Telegram text);
`tests/test_telegram.gd` (the pure rules). By hand / screenshots: `tools/tg_mock.gd` (a made-up group on
127.0.0.1:18790 with a test token), a server started with `TELEGRAM_BOT_TOKEN=<that test token>
TELEGRAM_CHAT_ID=-1001234567890 TELEGRAM_API_BASE=http://127.0.0.1:18790`, `tools/net_bot.gd -- --tg-say="…"`,
then `screenshot.gd -- --net-url=… [--net-key=<test key>] --tg=dock|history|bar|tv` (the pub: `--scene=res://scenes/places/sunny_pub.tscn --view=tv`).

## 8e. Music and song requests (for developers)

Every player can play their own music: `.ogg` / `.mp3` / `.wav` files in the game's music folder (Settings › Music ›
Open folder, `user://music`) or one folder of their choice, on the Music bus; the territory's score sinks under it
(`TerritoryScore.duck`). Keys: `music_prev` (,), `music_toggle` (;), `music_next` (.). The autoload is `Jukebox`
(`scripts/audio/jukebox.gd`); it plays nothing in headless runs.

**Song requests** go over the game server, modelled on the activity feed (`scripts/net/net_jukebox.gd`, `NetJukebox`):
- `C_SONG` (60) `{text, room}`: a signed-in player asks the players in QING `room` for a song. The text is words only
  (≤ 160 printable characters after cleaning): a title, an artist, or a direct link. The welcome lists `"jukebox"`.
- The server checks the sender is signed in, the room is a QING, takes the sender's bucket (one request per 30 s, no
  burst; over it is throttling, not a strike) and the server's (2 a second, burst 6), then relays
  `S_SONG` (120) `{w, n, text, room, t}` to everyone in that room (sender included). A malformed request is a strike.
- Receivers (`NetClient` → `Net.song_requested` → `Jukebox`): the name shown is the chain's for the verified wallet
  (`LauNames`), never the claimed `n`; the line "♪ <name> requests: <text>" goes to the HUD ticker and the activity
  feed (kind `song`, local), and the last 10 stay in Settings › Music. Muted wallets are dropped.
- **Nothing is fetched unless the player opted in** ("Play song links others request", off by default). Then only the
  first `https://` link whose path ends in `.ogg` or `.mp3` (`NetJukebox.link_of`) is downloaded (HTTPRequest, ≤ 25 MB,
  2 redirects, cached under its SHA-256 in `user://cache/jukebox`), checked to load as audio, and queued as the next
  track. Anything else in a request is text and stays text.

## 8f. Parties (for developers)

Her "3-Kid Coop" (LEARNINGS §76): up to three signed-in players who arrive in a QING together share a party. The server
forms it (it sees every join), so every member is told the same party. `scripts/net/net_party.gd` (`NetParty`); the welcome
lists `"party"`.
- Formed on `C_JOIN` (and on signing in while already in a room): a wallet joining a QING (`"<qing>"` or `"<qing>/<place>"`)
  joins, in order: the party of the inviter whose "Join me" it accepted in the last 180 s (if it has room and is in that
  QING), else the oldest party in that QING still open (formed ≤ 90 s ago) with fewer than 3, else a new party of one
  (open 90 s). Moving between the QING's own places changes nothing.
- Left: joining another QING; `C_PARTY_LEAVE` (62) `{}` ("/alone" in the chat bar); `C_LEAVE` when none of the wallet's
  connections is in a room (the front door); offline past `NetEvents.OFFLINE_GRACE_S` (a reconnect inside the grace keeps
  it and is re-told). One member left = the party ends.
- `S_PARTY` (122) `{party: {id, qing, members: [{w, n, seen?, cels?, ops?}]}}` goes to every member on each change, and to the one who left;
  `members: []` = no party. Clients keep only a party they are in (`NetParty.clean`: valid wallets, ≤ 3, ≥ 2) and show
  the chain's name for each wallet, never `n`.
- Guests are never in a party. A party is company: no score, share or chain fact rides on it.
- The muster (WP 14.5, feature `"muster"`): `C_PARTY_MARK` (63) `{di, dj}` (integers, |di|, |dj| ≤ 4: the war table's
  9 × 9 board round the party's QING) or `{clear: true}`; signed-in members only, throttled like `C_PARTY_LEAVE`. The
  server keeps one mark per party (a new one replaces it, the same one again changes nothing, it ends with the party)
  and re-sends `S_PARTY` with `mark: {di, dj, by}` to every member. Clients keep a mark only from a member. A mark is a
  word between friends: never a claim or a chain fact (a cell's only holder is a Code's receipt).
- The siege (WP 14.6, feature `"siege"`): `C_PARTY_TURN` (64) `{tx}` (0x + 64 hex) from a member of a party with a mark;
  the server keeps up to 12 distinct hashes with the mark (a new mark or a clear drops them) and re-sends `S_PARTY` with
  `turns: [{w, tx}]`. It checks the shape only: whether a hash is a turn is decided by each client from the chain
  (`Siege.prove`: the transaction and its receipt).
- The pull (WP 18.6, feature `"pull"`): `C_PARTY_FINDS` (81) `{seen: [object id], cels}` from a signed-in member: which
  of the town's objects (`TownObjects` ids) the member has looked at in the party's QING, and how many of her cels it has
  found there (a count, 0–12: never which, never where). The server keeps only known ids, once each, sorted, and the
  count clamped (`NetParty.finds_of`), per member while they are in the party (gone when they leave it; never stored past
  it), and re-sends `S_PARTY` with `members: [{w, n, seen, cels}]` when they change (the same finds again: nothing). Sent
  by `Net.share_finds` only when you are in a party in that QING and the server's copy differs (no echo loop). Clients
  light the motes nobody in the party has looked at (`NetParty.pull`) once another member has said.
- The errand (WP 20.11, LEARNINGS §130, feature `"errand"`): `C_PARTY_ERRAND` (82) `{op}` (one of `key`, `lock`, `r1`…`r4`)
  or `{undo: true}`, from a signed-in member of a party of exactly three, throttled like `C_PARTY_LEAVE`. The server works
  out the roles from the QING, the party id and the members (`Errand.roles`, SHA-256) and keeps a step only if it is the
  sender's role's and in order (`Errand.may`: the lock after the key, the route r1 → r4 by the same member); an undo takes
  back the sender's own last step, never another's (her "undo isolated"). Steps are kept per member while the party lasts
  and dropped when its members change (new members, new roles); `S_PARTY` carries `members: [{…, ops: [op]}]`. A step is
  a member's word: the server proves nothing and nothing rides on it (no score, no chain fact).


## 8g. Spectators and the table's line (for developers)

WP 15.5 (LEARNINGS §86): anyone in a QING can watch a live head-to-head game at its tables (pool, Twenty-One), and a
signed-in player can wait in the table's line. `scripts/net/net_watch.gd` (`NetWatch`); the welcome lists `"watch"`.
- `C_WATCH` (65), throttled like `C_PARTY_LEAVE`, `{op, …}`:
  - `tables {room}`: answered `S_WATCH {tables: {room, rows: [{id, game, names, players, moves, watchers, next, waiting}]}}`,
    the live games whose room is that QING (guests may ask);
  - `watch {match}`: one game at a time per connection (≤ 24 watchers a game); answered `S_WATCH {watching: id}` and the
    game's whole record (`S_MATCH`, log included). From then on the watcher gets every `S_MOVE` and every `S_MATCH` status
    change, exactly as the players do, and replays them with the same `NetMatch` (the bots' digest matched both players').
    `{watching: "", error}` for a game that is gone or full. A watcher's `C_RESULT` is ignored (only players report);
  - `unwatch`; dropping the connection unwatches;
  - `queue {room, game}` / `unqueue {room, game}`: signed-in only, ≤ 8 a table. Everyone in that line is sent
    `S_WATCH {queue: {room, game, names, you}}` (`you` = 1-based place, 0 = out) on every change.
- When a game at the table ends (agreed or disputed result, or abandoned after 30 idle minutes), the first in its line
  who was not one of the two players gets `S_WATCH {offer: {room, game, door, against: [{w, n}], match}}` and leaves the
  line: `against` is the winner, or both players after a push, a dispute or an abandoned game. The offer is only that:
  the client's button sends an ordinary `C_INVITE`. A player of the game who waits keeps their place.
- Lines are left at offline past the grace (like a party). Names in `S_WATCH` are the players' claims: clients show the
  chain's name for each wallet (`Invites.name_of`), never `n`/`names`. Nothing here is a chain fact or a payment.

## 8h. Listen with the DJ (for developers)

WP 15.11 (LEARNINGS §92): the rave arcade and Sunny's Pub each have a DJ booth per QING. One signed-in player holds a
booth and plays a direct song link; everyone at that booth who opted in hears it in step. The welcome lists `"dj"`.
- `C_DJ` (61) `{op, room, booth, link?, title?}` (≤ 400 bytes; the peer's bucket 0.5 a second, burst 4; over it is
  throttling, not a strike). `booth` is `rave` or `pub`; `room` must be the QING the sender is in (sub-rooms refused).
  - `ask` (guests too): answered to the asker only with the booth's state;
  - `claim`: the booth is the sender's if free (a second claimant gets `S_NOTICE {code: "dj"}` naming the holder by
    SHORT WALLET, never a claimed name, and the state);
  - `play {link, title}`: the holder only. `link` must be exactly one `https://` link to an `.ogg`/`.mp3`
    (`NetJukebox.link_of(link) == link`; anything else is a strike). The server stamps `start = now + 5 s`
    (`DJ_LEAD_MS`, time to fetch the file);
  - `stop` / `release`: the holder only. Leaving the room or the server frees the holder's booths.
- `S_DJ` (121) `{room, booth, w, n, link, title, start, now}` to everyone in the room on every change; `w` "" = free,
  `link` "" = nothing playing, `start`/`now` are the server's unix ms. The server only relays a link: it never fetches
  or streams a byte of audio.
- Clients (`NetClient.dj_state` → `Net.dj`, `Net.dj_changed`): the name is the chain's for `w` (`LauNames`), never `n`;
  the clock offset is `now − local ms`. The Jukebox follows the booth of the place you are in (`ChatFeed.set_verbs` →
  `Jukebox.dj_here`, which also asks). **Nothing downloads unless "Play song links others request" is on**; then the
  file (≤ 25 MB, cached by its SHA-256, checked to load as audio) plays from `(server now − start)`, waits out the lead,
  and every 3 s seeks back if it is more than 0.3 s out of step (`NetJukebox.drift_seek`). Off: a ticker line says who
  plays what. Leaving the place stops it; your own music comes back if it was on.
- The chat bar: `/dj` (take the booth), `/dj <link> [title]`, `/dj stop`, `/dj off`, only in a place with a booth.

## 8i. The week's weather, so far (for developers)

WP 16.3 (LEARNINGS §96): each 180-block window's weather is decided by its first block hash (`WeatherForecast`). The
server keeps the past week of them; nobody can keep next week's, because those blocks are not mined yet.
- `WeatherLog` (`scripts/net/server/weather_log.gd`, on by default in `server_main`; `--no-weather` turns it off; test
  servers never read the chain). Once a window's last block is mined it reads the window's first block
  (`eth_getBlockByNumber`, number and hash checked), and summarizes it across every QING founded by then
  (`WeatherWeek.summarize`: per kind, the count and the strongest). It only summarizes a window once the registry's
  NewQing cursor has passed it (`Registry.cursor_block`), so no QING of that window is left out.
- It keeps 336 windows (7 days at ~10 s blocks) in `<data>/weather_week.json`, written atomically every minute and on
  stop. After a restart or an outage, the missing windows are read back from the chain, newest first, three requests at a
  time (separate requests, never a JSON-RPC batch); the whole week takes about a minute. An unread window counts as
  unread, never as clear: the body says "290 of 336".
- `S_INFO.weather_week` = `WeatherWeek.to_wire`: `{v: 1, head, from, to, windows, expected, qings, counts: {kind: n},
  best: {kind: {qing, name, strength (500–1000 thousandths), blocks, at, deciding, hash, azimuth, ties}}, source,
  note?}`. `name` is the registry's (≤ 48 chars, cut with "…"); `note` says why windows are missing. The week has only
  windows whose every block is mined. **The record:** the higher strength, then the longer event; strength has 101
  steps, so full strength at full length comes round dozens of times a week. Among equals the LATEST wins (then the
  lower address), and `ties` counts how many were as strong. The record moves forward, and never jumps back when the
  oldest window leaves the week.
- Every reader checks the body (`WeatherWeek.from_wire`; the node's `cleanWeatherWeek`): typed fields, a known kind,
  a well-formed address and hash, a deciding block that starts a window inside the week, the event inside its window,
  and ties no more than the count. A bad record is dropped; the rest stays.
- Clients: `Net.weather_week()` → the front door's "THE WEEK SO FAR" under "Weather now" (one row per kind; the
  tooltip has the deciding block and hash; Go warps there). Offline, or a server without the week: nothing is shown.
- The node (entropy-ai-pulse `pulse-node/game-bridge.js`): `snapshot().weatherWeek` on `/api/game-live`. It is kept 2 h
  after the last `S_INFO`: it is about mined blocks, so it doesn't go stale like the counts. The download page's
  Weather section shows it ("This week on Dysnomia, so far").
- Checks: `tests/test_weather_week.gd`, `tools/net_selftest.gd` (the welcome feature, S_INFO end to end, the size),
  `api/tests/pulse-node.test.js`.

## 8j. Ssang over the game server (for developers)

WP 23.4 (LEARNINGS §146): "Ssang for two" is an ordinary invite game (`InviteBook.GAMES["ssang"]`, door "arcade", ops
COMMON_OPS + `final`, no stake) and an ordinary match record; only its keys go round the log.
- `C_SSANG` (83, ≤ 600 bytes) `{match, from, bits, h}`: the sender's keys for steps `from` … `from + len(bits) − 1` ("0"/"1",
  ≤ 64 a message) and up to four `[step, number]` state checks. The server (`GameServer._ssang`) drops it unless the sender
  is signed in and plays that match, the game is "ssang" and the match is live; then it sets the match's idle clock and
  sends `S_SSANG` (124) `{match, by: 0|1, from, bits, h}` to the other player's connections, in the order they came, and to
  the match's watchers (NetWatch). While the match is live it keeps both players' keys (`NetSsang.keep`, at most an hour;
  forgotten with the match) so a watcher who comes late gets them all right after the match's record (`NetSsang.catch_up`,
  WP 23.6), then the live ones. `stats.ssang` counts them. Rate: `NetSsang.SENDER_RATE` 30 a second, burst 60, per connection.
- Each machine plays a step only with both players' keys (`SsangLockstep`), and posts `C_MOVE {op: "final", a: [points 1,
  points 2, steps, input digest]}` when its game ends; `NetMatch` decides from the two finals (equal: the points; not:
  no result). `C_RESULT` as for every game.
- Checks: `tests/test_ssang_net.gd`; end to end: a server, then `net_bot.gd -- --url=ws://… --key=<k2> --accept --play` and
  `net_bot.gd -- --url=ws://… --key=<k1> --invite=<wallet of k2> --game=ssang --play` (each prints its leg changes, its
  final and the agreed result).

## 8k. The Ssang ladder (for developers)

WP 23.5 (LEARNINGS §147): the server keeps each season's Ssang ratings (`SsangLadder`, `<data>/ssang_ladder.json`, the
last 12 seasons). The welcome lists `"ladder"`.
- **In:** when a "ssang" match's result is agreed (C_RESULT from both), `GameServer._ladder_add` runs `SsangLadder.outcome`
  over its log: both machines' `season` moves equal ([index, block mod 100,000], the first block at or after the match
  opened), and both `final` moves equal without drift, or a concession. Anything else is logged ("ladder: match … not
  counted: …") and changes nothing. A new #1 sends the event `ladder` {w, n, board: "ssang:<season>", score: rating}.
- **Out:** `C_LB_TOP {req, board: "ssang:<season>", n}` → `S_LB {req, ok, board, season, rows: [{rank (0 = unranked),
  wallet, name, rating, w, d, l, matches}], you (the asker's row, or {}), players, ranked, min}`. Guests may ask.
- **Rules:** Elo from 1,000, K 32, zero-sum; ranked after 3 matches; only a pair's first 5 matches a season move ratings.
- Checks: `tests/test_ssang_ladder.gd`; `net_bot.gd -- --url=… --key=… --ladder-only` prints this season's board.
- The site reads it through the pulse node as a guest (`/api/game-live?ladder=now`, entropy-ai-pulse docs/PULSE_NODE.md):
  `/ssang#ladder` and the download page's live strip.

## 8l. Growls aloud and the growl stone (for developers)

`NetGrowl` (WP 26.7, LEARNINGS §161), feature `"growl"`. `C_GROWL` [84] json `{lesson, p: {pitch, lfo, depth, cutoff,
shape, zener, shear}}` from a signed-in player with a room and a position; the server snaps every number to the Growl
Teacher's slider ranges (`clean_params`), scores it against the lesson (`GrowlLessons.accuracy`) and relays `S_GROWL` [125]
`{id, w, n, lesson, p, acc, t, duet}` to everyone in the sender's room (the sender too). Each machine renders the sound
itself at that player's bear (`GrowlAloud`); only numbers travel. One growl every 3 s a connection (a burst of 2).
A duet (`NetGrowl.duet`): the room's last growl and this one are by two different wallets, the same lesson, within 5 s and
12 m, both ≥ 92 %: the second's `duet` names the first, the room's last growl is cleared, and a room event `{"k": "duet",
w, w2, game: lesson, score: the lower match}` goes to the feed (not to Telegram's digest: "duet" is not in `NetTg.MOMENT_KINDS`). Clients re-score from the numbers
and never take the server's `acc`. Bots: `net_bot.gd -- --qing=<VOID>/void --growl=snarl --growl-at=S --at=x,y,z`.

## 8m. Ghost partners (for developers)

`NetGhost` + `GhostBook` (WP 27.1, LEARNINGS §164), feature `"ghost"`. The server keeps halves of the runs for two that
two players play together (engine2, moniac2, dance2) in `<data dir>/ghosts.json`.

- `C_GHOST_LIST` [85] `{game, v}` → `S_GHOST_LIST` [126] `{game, v, rows}`: the 3 best and 2 newest halves of each role
  for that game and variant (the engine / the EDO-22 step / 0), without their keys. Anyone connected may ask.
- `C_GHOST_GET` [86] `{id}` → `S_GHOST` [127] `{ghost}` with its keys (run-length coded), or `{id, error}`.
- `C_GHOST_RUN` [87] `{id, keys, final: [score, steps, digest, stars]}` → `S_GHOST_RUN` [128] `{id, ok, final, why, kept,
  rank, ghost}`. Signed-in only. The server replays the ghost's half and the sender's (`GhostBook.replay`, 18–137 ms on the
  main thread) and counts the run, keeps the new half and sends the feed event `{"k": "ghost", w, w2: the ghost's wallet,
  game, score}` only when its replay equals `final`. One run every 20 s a connection; lists and fetches 1 a second (burst 4).
- Runs for two leave both halves: when both machines' results agree on an engine2/moniac2/dance2 match, the server replays
  the keys it kept for spectators with the match's "variant" move (each client sends it to a server that lists "ghost")
  and keeps each half if the replay ends where the log's "final" moves do.

Bots: `net_bot.gd -- --ghost=engine2 --ghost-v=6` (list, fetch the first, play the other half, hand it in); runs for two
(`--game=engine2|moniac2|dance2 --play`) send the variant. Shots: `screenshot.gd -- --scene=res://scenes/territory/
territory_v2.tscn --view=engine_room --net-url=ws://… --net-key=<test key> --session=<its wallet> --ghost-shot=choice|play`.

## 8n. Records for two (for developers)

`PairRecords` (WP 27.2, LEARNINGS §165), feature `"pairs"`, kept in `<data dir>/pair_records.json`. Each result the server's
own replay reached (an agreed engine2/moniac2/dance2 run, or a run handed in with a ghost) goes onto the board of its
season: `Season.index` of the chain head the server read itself (WeatherLog); with no head read nothing is kept. Ask with
`C_LB_TOP {board: "pair:<game>.<v>:<season>", n}` → `S_LB {req, ok, board, season, game, v, live: rows, ghost: rows, now}`,
rows `{rank, a, b, score, stars, at, ghost_of}` (a plays role 0, b role 1; `ghost_of` = the role a ghost played). One row a
pair, ten a table, six seasons. A new #1 is a signed-in event `{"k": "pair_record", w, w2, game, score, board, check: "live" |
"ghost"}`. `S_GHOST_RUN` adds `season`, `season_rank`, `board`.

## 8o. The open seat (for developers)

`NetWatch` (WP 27.3, LEARNINGS §166), feature `"open_seat"`. `C_WATCH {op: "queue", room, game}` at a table with no live
match is waiting for a partner. When a second wallet queues there the server pairs the first two: an ordinary `S_INVITE`
from the first to the second (no stake), both out of the line (`S_WATCH queue` with `you: 0`), and `S_WATCH paired {room, game,
with: {w, n}, invite, role: "from" | "to"}` to each. `S_WATCH open {room, rows: [{game, w, n, age_s}]}` (who waits at a free
table) goes to every connection in that QING's rooms whenever it changes, to a joiner of one of its rooms, and with every
`tables` answer. Waiters leave on `unqueue`, offline past the grace, or joining a room of another QING. Bots:
`net_bot.gd -- --wait=engine2 [--accept] [--play]`.

