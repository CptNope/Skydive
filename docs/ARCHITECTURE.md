# Developer guide

[Skydive](../README.md) / Engineering

## Player vessels

[Helm](../scripts/helm.gd) resolves an order number against the sending player's record on the host. Movement uses the regular steering command. [Fleet](../scripts/fleet.gd) supplies shared depth and gate rules. The pilot and any passenger skip independent flood drift while the hull samples the current. Occupied player craft share [layered hull art](../scripts/boat_art.gd) with faction craft.

Each boat lives in its owner's survivor record. A load is either a loose supply number or the original drop ID, source, packed kit and release time. Loading removes the world copy. Landing a delivery restores it. Temporary rescue links use the actor group and ID. Only a host carrying an NPC can resume a rescue after loading a save. Connection-specific links and duel flags are cleared.

## Hulls, boarding and wrecks

[Hull](../scripts/hull.gd) tracks damage, water and flame time. Missing fields on older boats mean zero damage. Boarding links use positive peer IDs and negative camp references. The pilot moves to the defending deck while the original hull remains at its anchor. Release on disconnect or reload clears the temporary link and restores the attacker to the original hull.

[Wreck](../scripts/wreck.gd) transfers cargo from the hold, a faction crate or the world drop being towed. A gear bag keeps its original ID and packed kit. Salvage removes an item from the wreck only after placing it. Faction trips carry the recovered load back to the dock and can sink again before delivery. The save validator rejects duplicate submerged gear IDs.

## Runtime map

Start at [project.godot](../project.godot) and [Main.tscn](../Main.tscn). The main scene is a single Node2D. Its controller inherits the display script and creates the mixer and spatial viewport at runtime. Most of the game is built in code, so the editor scene tree is intentionally small.

| Module | Owns | Useful entry points |
| --- | --- | --- |
| [main.gd](../scripts/main.gd) | Screen transitions, input, co-op transport, launch options | `_ready`, `command`, `_physics_process`, `broadcast`, `sync` |
| [run.gd](../scripts/run.gd) | Authoritative world, combat, crafting, construction and run state for saving | `tick`, `fight`, `interact`, `action`, `build`, `pack`, `unpack` |
| [vault.gd](../scripts/vault.gd) | Save slots, file format, verification and recovery | `write`, `recover`, `read`, `valid` |
| [room.gd](../scripts/room.gd) | Online transport. Sends the same RPCs through a [Cloudflare relay](ONLINE.md) | `open`, `flush`, `unpack` |
| [forest.gd](../scripts/forest.gd) | Seeded terrain, solid cells, navigation and map revisions | `_init`, `slide`, `trace`, `apply_changes` |
| [forge.gd](../scripts/forge.gd) | Weapon profiles, armor silhouettes and first-person artwork | `gun_image`, `overlays`, `dress`, `first_person` |
| [gear.gd](../scripts/gear.gd) | Balance tables, gun rolls, stats and weapon stacks | `roll`, `stats`, `refresh`, `take` |
| [settlement.gd](../scripts/settlement.gd) | Worker tasks, stock, workshop production and upgrades | `choose`, `work`, `finish`, `place`, `craft` |
| [bigmenu.gd](../scripts/bigmenu.gd) | Every other menu at double text size, with the same buttons in the same order | `draw` |
| [bighud.gd](../scripts/bighud.gd) | Panels around the screen during a run with large text | `draw`, `status`, `note`, `build` |
| [bigkit.gd](../scripts/bigkit.gd) | The field kit at double text size, with a button for every action | `draw`, `HINTS`, `hot` areas |
| [settings.gd](../scripts/settings.gd) | Volume, display choices, key and button bindings, kept on each player's device | `change`, `bind`, `bind_button`, `translate`, `down`, `say` |
| [controls.gd](../scripts/controls.gd) | Controllers and touch, turned into the same commands and menu keys a keyboard produces. Wording in `{braces}` follows the player's own buttons | `handle`, `action`, `fill`, `command`, `tick`, `line` |
| [guide.gd](../scripts/guide.gd) | New-player tips, kept on each player's own computer and never sent to others | `TIPS`, `wants`, `watch`, `tick` |
| [cases.gd](../scripts/cases.gd) | Camp attacks: motives, clues, who gets told and who hits back | `motives`, `open`, `examine`, `talk`, `strike` |
| [contracts.gd](../scripts/contracts.gd) | Faction jobs: posting, progress, deliveries and squad pay | `post`, `deliver`, `progress`, `finish` |
| [standing.gd](../scripts/standing.gd) | Trust, prices, who shoots at whom, allied help and war parties | `change`, `foes`, `rally`, `update` |
| [camp_art.gd](../scripts/camp_art.gd) | Faction flags, workshop, stores, barricade and tower sprites | `setup` |
| [scavenge.gd](../scripts/scavenge.gd) | Enemy bag selection, routes, combat ratings and single-item exchanges | `act`, `choose`, `value`, `exchange` |
| [salvage.gd](../scripts/salvage.gd) | Actor equipment, bags and shared pickup validation | `roll`, `drop`, `snapshot`, `collect` |
| [life.gd](../scripts/life.gd) | NPC decisions, animal movement, faction events | `populate`, `update`, `hit` |
| [beacon.gd](../scripts/beacon.gd) | Siege state, waves, boss and rewards | `start`, `wave`, `update`, `finish` |
| [truck.gd](../scripts/truck.gd) | The second escape: placement, fuel, repairs, warming up and leaving | `init`, `use`, `prompt`, `tick`, `words` |
| [records.gd](../scripts/records.gd) | The last screen and personal bests, kept on each player's device | `report`, `finish`, `summary` |
| [daily.gd](../scripts/daily.gd) | The daily district: date, seed, time left and the text to share | `today`, `seed_of`, `of`, `share` |
| [board.gd](../scripts/board.gd) | The daily leaderboard page: start times, the result that can be posted, preset names and answers from [the service](ONLINE.md#the-daily-leaderboard) | `start`, `finished`, `items`, `press`, `post`, `take` |
| [looks.gd](../scripts/looks.gd) and [sprites.gd](../scripts/sprites.gd) | Cosmetic choices, dye ramps and the [sprite compositor](SPRITES.md) | `valid`, `change`, `compose`, `fetch` |
| [display.gd](../scripts/display.gd) | World sprites, field kit, menus, HUD and placement | `_draw`, `ground`, `hud`, `book`, `build_mode` |
| [perspective.gd](../scripts/perspective.gd) | Spatial cameras, terrain mesh and sprite pools | `setup`, `set_view`, `refresh` |
| [effects.gd](../scripts/effects.gd) | Weather overlay, attack warnings, lighting and hit feedback | `sky`, `action`, `status` |
| [sound.gd](../scripts/sound.gd) | Audio streams, listener projection and weather timing | `weather`, `emit`, `event`, `update` |

## One simulation tick

1. The controller translates local input and the current camera into a world-space direction, aim and bit flags. It consumes buffered presses so quick taps survive between frames.
2. Solo and host instances own a `Run`. The host resets stale remote input after 0.35 seconds. Clients send commands to peer 1 and render received state.
3. `Run.tick` advances simulation time, processes players, updates the beacon and ecology, handles normal spawning, advances zombie AI and checks defeat or extraction. The field kit and pause menu suspend solo ticks.
4. The host broadcasts snapshots to peers that completed the join handshake. Rendering smooths positions separately. The local mixer consumes recent events and derives ambience from simulation time.

Keep a new gameplay rule in the simulation. Add the corresponding drawing and sound after the state transition. Otherwise the host and client can disagree about whether an action succeeded.

## World and navigation

The district is a 49 × 49 grid with 32 world pixels per cell. The starting tower is at cell `(24, 24)`, centered at pixel `(784, 784)`. `Forest.pos` returns a cell center and `Forest.cell` converts pixels back to a cell. Fractional positions matter for collision.

The seed drives terrain noise, six radial cabin sites, connecting roads, supply placement and isolated props. Alternating sites carry fuses. The seed recreates the starting map. The run also stores changes made after generation.

`blocked` and `AStarGrid2D` must agree. A hut has multiple occupied cells that share an owner. Destruction clears its footprint. The structure layer handles placed solids separately. When editing terrain, check `version`, `broken`, `build_rev` and `builds` together. After a save restore or client join, `apply_changes` must reconstruct the same geometry. Test both walking and enemy routes around a closed and reopened gate.

## Network protocol

Godot ENet listens on UDP 24771 with a maximum of three clients. The host remains a player. Loopback explicitly binds to 127.0.0.1. LAN mode uses the default bind address. See [session setup](MULTIPLAYER.md).

Online rooms replace ENet with [room.gd](../scripts/room.gd), a `MultiplayerPeerExtension` over one WebSocket. RPCs are unchanged. All packets become reliable and ordered. Commands and world updates run every 0.066 seconds, a guest may have four unacknowledged frames, and each flush combines queued packets because the relay's free allowance counts messages. Raise `PROTOCOL` in both room.gd and [worker.js](../online/worker.js) when old and new builds must not meet.

| Path | Delivery | Payload and behavior |
| --- | --- | --- |
| `hello` then `begin` | Reliable, default for hello and channel 1 for begin | Guest sends a private random ID. Host creates a player or restores the one parked under that ID, then sends initial state. Client rebuilds the seeded district and applies changes. |
| `steer` | Unreliable ordered, channel 2 | Motion, aim and ten action bits at a target interval of 0.032 seconds. Host limits motion and checks finite vectors. |
| `request_action`, `search_inventory`, `request_build` | Reliable, channel 3 | Discrete kit, inventory and building actions. The host checks the sender. Equipping and scrapping also compare the expected weapon with the current row. |
| `request_drop` | Reliable, channel 3 | Host checks sender, range, health, bag ID, selection and the exact remaining records before granting a pickup. |
| `sync` and `ack_snapshot` | Reliable, channel 1 | Compressed world snapshots at a target interval of 0.049 seconds. Each guest confirms its frame ID. |

`broadcast` serializes the state using `var_to_bytes`, compresses it with Zstandard and sends it as one reliable RPC per guest. ENet handles fragmentation. Each guest can have at most two unacknowledged frames. The host skips updates for a guest at that limit and sends fresh state once space returns. Other guests continue receiving frames. The limits are 70,400 compressed bytes and 131,072 decoded bytes. The receiver checks frame order, seed and simulation time. A large world can exceed them. Check serialized size before expanding replicated state.

Each sound event has a monotonically increasing ID, time, cue, position and parameter. The host retains up to 40 events for about 0.36 seconds. The listener drops previously played IDs. Sound samples stay local. Online rooms compare a protocol number. Direct sessions have no version handshake. There are no player accounts.

### Returning guests

`Run.park` removes a player and returns their record with the full inventory. The run stores it under a hash of the guest's private ID, outside the replicated state. `Run.unpark` restores it into a free slot. The record is erased as it is used, so items cannot be duplicated. An ID that is already playing starts a fresh survivor unless that connection has been silent for two seconds.

## Inventory and balance

An item is an ordered six-value array. The fields are frame or shell, maker, element, mod or fitting, rarity and level. IDs 0–7 identify guns. IDs 8–19 identify three designs each for chest, helmet, pack and boots. Equipped wearables live in `p.worn`. For saves without that field the reader initializes four empty slots. The first five fields index tables, starting at zero. Level starts at one. The host keeps full stack counts and ordering in `Run.bags`. Each replicated player record includes only the visible page, count and search metadata for the stored inventory. Avoid mutating an array used as a dictionary key. Equip a copy before changing it.

To add a weapon frame, update the frame table and random index range, review frame-specific rendering in both cameras and add the matching sound mapping. Roll, equip, search, upgrade, save, reload and scrap the new frame. Existing numeric IDs are part of the save format. Reordering them requires a migration.

## Actor equipment and field loot

`Salvage.issue` uses a separate generator seeded by world seed, signed actor ID and source. NPC IDs are negative and infected IDs positive. Each living `kit` packs six bytes per item, with a weapon first, chest second and up to three optional wearables. `FRAMES` and `ODDS` in salvage.gd control each source. Only equipped kits have guaranteed ordering. A searched bag may contain any subset.

Death copies the kit into `state.drops[id]` with position and source. This dictionary is independent of tile supplies. The host removes claimed rows before crediting the player. A request carries the last displayed contents so a stale selection cannot claim the next row after another player acts. Solo saves retain every bag. Older worlds start with no bags and receive equipment for living actors.

When the bag count exceeds 32 times the player count, the host sends the union of each player's nearest 32 bags within 700 pixels. All others stay in the simulation. The pickup distance is 46 pixels. Both the join and snapshot paths use the same filter.

### NPC equipment changes

The ecology tick gives combat priority. Idle faction members periodically check reachable enemy bags within 200 pixels. A route lives in the saved NPC mind. Building or terrain changes cancel it. The actor must be within 24 pixels with a clear trace to start the 0.7-second search. The optional fourth bag field is the first time NPCs can take an item. Older bags are immediately eligible.

`Scavenge.exchange` checks the live contents at the end of the search and accepts only a strict improvement. The old piece replaces that row or the row disappears if the slot was empty. Rebuilding the actor's packed kit in slot order keeps existing texture cache keys immutable. Search timing and the last upgrade travel with the actor, so peers can draw progress, glints and item names without simulating the pickup. No extra RPC is needed.

### Settlement simulation

The host places three camp records at cabin sites 1, 3 and 5. Each stores a layout, wood/stone/scrap vector, stage, timers and counters. The ecology mind holds a worker's route and job. The visible actor carries cargo and timed work progress. Existing solo saves initialize empty camps around the original cabins.

The worker walks to an adjacent tile. Completion rechecks resources or the building footprint before committing changes. Existing terrain destruction and structure revisions drive collision and replication. A faction structure appends owner and role to the standard type and durability pair. After removing one, recompute the stage. Timber walls test neighbor connectivity before placement.

The workshop charges the camp and calls the same equip path as scavenging. Replaced pieces use a new positive drop ID from the shared serial. The watch screen changes the local camera and sends idle input. Damage exits the view. It does not suspend host ticks or teleport the player.

### Faction standing

`state.standing` holds one number per faction and travels in every snapshot. Only the host changes it, through `Standing.change`. `strike_cell` and `hit_build` take a culprit apart from the worker who receives materials, so the infected and NPC crews are never mistaken for a player. Read values through `Standing.of`, which supplies the starting values when a host or save has none.

### Faction jobs

`state.jobs` holds one dictionary per faction, or an empty one between jobs. Only the host changes it. Kills, thefts and deliveries call `Contracts` where they already happen, so progress needs no extra messages. Read jobs through `Contracts.of`, which copes with a host that has none.

### Camp attacks

`state.case` holds the open case, or an empty dictionary. `Cases.motives` lists only reasons that are true at that moment, from camp stores, food and standing. An attack waits until every player is at least 430 pixels away. That is off screen in the overhead view. In first person a sharp eye could still catch a distant wall falling. `state.strikes` queues the revenge that follows. Read cases through `Cases.of`, which copes with a host that has none.

### Cinderhorn

`Beacon.prepare` picks an attack and stores its shape in `state.event`. `Beacon.danger` decides who is inside it, both for the damage on the host and for the warning on each screen, so the two always agree. `Beacon.busy` holds him still from the warning until the attack ends.

## Save format

[vault.gd](../scripts/vault.gd) owns the files. `Run.pack` returns a 14-element array and `Run.unpack` restores it. A version-two file wraps that array in a checked container. All numbers are little endian.

| Bytes | Contents |
| --- | --- |
| 0–3 | `SKYD` |
| 4–15 | Container version, header size and body size as 32-bit integers |
| 16–47 | SHA-256 of the header and body |
| 48 onward | Encoded header dictionary, then the encoded run array |

The header holds the name, run ID, slot, save time, seed, play time and objective fields, so the slot list does not decode a whole world. Version-one files contain the array written by `FileAccess.store_var`. They still load, and the next save upgrades them. Objects are never decoded.

| Array offsets | Contents |
| --- | --- |
| 0–1 | Version marker and simulation state dictionary |
| 2–6 | Random generator state, spawn timer, mob serial, path records and partially damaged props |
| 7–8 | Solo item order and stack counts |
| 9–13 | Ecology minds, next entity ID, update clock, population timer and raid timer |

Player dictionaries include `style`, an array of nine validated indices. The reader supplies slot defaults for older or invalid styles. Local favorites are separate from run state. `keep` holds the player's kept items, one packed integer per roll from `Gear.code`, because it travels with every update. `spare` is the lowest quality that can be cleared out and its count, worked out by the host. `sets` holds three loadouts, each empty or eight integers: job, trait, skill, then the gun and four wearables as `Gear.code` values, with −1 for an empty slot.

`Vault.write` validates the array, writes `<slot>.tmp`, reads it back, renames the current slot to `.bak` and renames the side file into place. A damaged slot never replaces a good backup. `Vault.recover` tries the slot, then `.tmp`, then `.bak`. A verified `.tmp` can only exist when a write stopped before the last rename, so it is the newest copy. A file from a later container version is reported and left alone.

`Vault.valid` checks the fields every revision has written. Integers and floats are interchangeable there because some timers reset to whole numbers. Keep new fields optional and give them a default in `Run.unpack`. Add a fixture before changing the meaning of an existing field.

A co-op save adds a fifteenth value, a dictionary from hashed player ID to `[player, order, stacks]`, and marks the container as version three. Solo saves stay on version two. `state.players` holds only the host on disk. `Run.unpack` places the squad in `Run.parked`, where `hello` finds returning guests. The header also stores the room code.

The random run ID links an autosave to its slot. F5 writes without asking only while the slot holds the same run. On load, the game rebuilds the forest, applies revisions, refreshes the visible Armory page, resets controls and restores ecology timers. Beacon and sound fields receive defaults where needed.

## Presentation and assets

Godot scales a 640 × 360 viewport. The overhead renderer draws directly to the canvas. A SubViewport builds the other three cameras over the same plane. Adding new world content usually requires matching changes in `display.gd` and `perspective.gd`. Confirm that markers remain visible, camera rotation moves directional audio correctly and placement still restores the previous view.

For a new effect, add the WAV and lookup entry, emit a named cue from the simulation and map it in the local mixer. For new weather, keep the common phase calculation in `sound.gd` aligned with visual timing and HUD labels. See the [media inventory](MEDIA.md) and [test plan](TESTING.md).
