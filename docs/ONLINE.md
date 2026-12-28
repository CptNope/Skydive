# Play online

[Skydive](../README.md) / Online

Play in a browser at **[skydive.jca2016satx.workers.dev](https://skydive.jca2016satx.workers.dev)** or on **[itch.io](https://cptnope.itch.io/skydive)**. Players on either site can share a room. The first visit downloads about 24 MB. You need a browser with WebGL 2, and a keyboard and mouse, [a controller](PLAYING.md#controller) or [a touch screen](PLAYING.md#phones-and-tablets).

## Invite a squad

1. Choose **Host Co-op → Host Online**. The room code appears in the lower right corner.
2. Press **Esc** and choose **Copy Invite Link**, or read out the five letters.
3. A friend opens the link and presses **Connect**, or chooses **Join Co-op** and types the code. Up to three can join.

Browser and [desktop](SETUP.md#download-and-play) players can share a room when both run the same version. Room codes are not listed anywhere, but anyone who has the code can join.

- **Keep the host's window in view.** The host's game runs the world. Browsers pause hidden tabs, so everyone freezes while the host's tab is hidden. After about 40 seconds the room closes.
- **Losing the room keeps the run.** If the connection drops, the host carries on solo and can save. Guests return to the join screen.
- **Dodge is T in the browser.** Ctrl + W closes a browser tab, so Ctrl does nothing there. T also works on desktop.
- **Saves stay in that browser.** Clearing site data deletes them. Desktop and browser saves are separate.

## Come back another night

Only the host can save. Press **F5** or choose **Save World** in the squad menu. Co-op worlds use the same [three slots and autosave](SETUP.md#saves-and-backups) as solo runs. The save list shows the size of the squad.

1. Choose **Host Co-op → Host a Saved World** and pick the slot.
2. The room opens with its earlier code when nobody else is using it, so an old invite link usually works again. Check the code in the lower right corner.
3. Friends join from the same computer and browser as before and continue as the same survivors, with their gear, level and look.

A saved co-op world also opens from **Load Run** if the host wants to play alone. The squad stays in the save. To invite people into a solo run, pause and choose **Invite Friends**.

A world remembers up to twelve absent survivors. After that the one away the longest is dropped. The save stores a one-way hash of each guest's player ID, not the ID itself. An invite link can keep working for later sessions, so share it only with people you want back.

## Drop and rejoin

If a guest loses the connection, the host sets their survivor aside with everything they carry. Press **Connect** on the join screen, or open the invite link again, to continue as the same survivor. The world keeps moving in the meantime.

- The host keeps departed survivors until the run ends, and in the save.
- Use the same computer and browser. The game recognizes you by a random ID stored with your saves. The host sees it, other guests do not.
- Someone else joining takes a fresh survivor and cannot claim yours. If the squad fills up first, wait for a free place.

## How it is hosted

One Cloudflare Worker, described by [wrangler.jsonc](../wrangler.jsonc), does three jobs.

| Part | What it does | Free allowance |
| --- | --- | --- |
| Static files | Serve the browser build | Free and unlimited |
| [Rooms](../online/worker.js) | Pass messages between a host and guests with one Durable Object per code | 100,000 requests a day for the account. Twenty incoming messages count as one |
| [Boards](../online/board.js) | Keep each day's [leaderboard](#the-daily-leaderboard) in its own Durable Object | The same 100,000 requests, plus 100,000 stored rows a day |

A full room sends about 60 messages a second, which is roughly nine hours of four-player play a day, or eighteen hours for pairs. Other Workers in the same account share the allowance. When it runs out, new rooms fail until midnight UTC and solo play keeps working. The relay stores nothing. It limits rooms to four players, refuses other websites, caps message size and rate, and never lets guests contact each other directly.

## The daily leaderboard

The [daily challenge](PLAYING.md#daily-challenge) has a board for each day. An escape beats any loss, then the faster escape or the longer survival wins, and the first to post wins a tie. A board keeps its best 1,000 results.

**What is sent.** Opening the page sends an ID made from the date and a random number on your device. It changes every day, so results cannot be linked from one day to the next. Starting a daily asks for a signed start time and sends nothing about you. Choosing **Post My Result** sends the ID, a preset name's number, how the run ended, its time and its kills. The board stores those and never shows the ID to anyone. It uses network addresses in memory to slow down floods and does not store them. A board can be read for a week, then it erases itself.

**What is checked.** A result needs the signed start time from the beginning of its run, and it cannot be longer than the time that has really passed since. Escapes faster than anyone could walk the map are refused, and so are impossible kill counts, names outside the list and other websites.

**What is not.** The game runs on the player's own device, so a determined cheat can still post a believable result. Treat the board as friendly competition.

| Request | Answer |
| --- | --- |
| `GET /api/daily/2026-12-27?me=ID` | The top ten, totals and your row |
| `POST /api/daily/2026-12-27/start` | A signed start time |
| `POST /api/daily/2026-12-27` | Stores a result and answers like the first |

Names travel as numbers. The words are in [board.gd](../scripts/board.gd). Changing how many there are also means changing `NAMES` in [board.js](../online/board.js).

## Deploy

Cloudflare builds and deploys each push to `main` using these settings.

| Setting | Value |
| --- | --- |
| Build command | `bash tools/build_web.sh` |
| Deploy command | `npx wrangler deploy` |
| Root directory | `/` |

[The build script](../tools/build_web.sh) downloads Godot 4.4.1 and only the web part of its export templates. The engine file is over Cloudflare's 25 MiB limit, so it is shipped compressed and unpacked by [a small script in the page](../online/head.html). The same build works on itch.io, which unpacks that file itself. The game data ships in numbered 12 MiB parts. The page reassembles the parts in order and rejects incomplete transfers. Run `node online/check_loader.mjs` after building to compare the result with `build/index.pck`. Zip only the contents of `build/web` for an upload, including every numbered part.

The web preset uses CSS pixels for the canvas so a high device pixel ratio does not multiply the final rendering cost. For an itch.io update, upload the ZIP as an HTML game playable in the browser with `index.html` at the archive root. Check the [phone controls](PLAYING.md#phones-and-tablets) in landscape after switching to full screen.

For another account, change `RELAY` in [main.gd](../scripts/main.gd) so desktop copies find your Worker. To let a copy on another website open rooms, add its origin to `ALLOWED_ORIGINS` in [wrangler.jsonc](../wrangler.jsonc).

## Test it locally

```sh
bash tools/build_web.sh
npx wrangler dev --port 8787
node online/check_loader.mjs
node online/check_relay.mjs
node online/check_board.mjs
godot --headless --path . --script res://tools/check_online.gd
```

Open `http://127.0.0.1:8787` to play. [The relay checks](../online/check_relay.mjs) cover room limits, delivery order, bad data and flooding. [The board checks](../online/check_board.mjs) take about a minute, because an escape has to wait for its start time to be old enough. [The online checks](../tools/check_online.gd) run four complete games through the relay, then post a daily result.
