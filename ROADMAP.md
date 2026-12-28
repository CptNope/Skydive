# Roadmap

[Skydive](README.md) / Project direction

Skydive has a playable rescue mission and an optional boss fight. Solo runs and co-op worlds are now protected by verified saves, and guests keep their survivors. The next priority is giving settlements a future. These milestones are proposals, in suggested order. There are no assigned release dates. See the [changelog](CHANGELOG.md) for what has shipped in source.

## Playable today

| Area | Available | Current limit |
| --- | --- | --- |
| Survival | Seeded districts, six cabins, rescue, campfire waves and Cinderhorn | One district. Two ways out, by [radio](docs/PLAYING.md#your-first-goals) or [truck](docs/PLAYING.md#escape-by-truck) |
| Water travel | [Pilot a raft or skiff](docs/PLAYING.md#take-the-helm), fish, salvage, rescue and duel | One hull per survivor and one rescue seat. [Deck raids](docs/PLAYING.md#damage-control-and-boarding) can take cargo or damage the hull. Ownership stays with the pilot |
| Characters | Mix a job, trait and skill, switch equipment and search stacked weapons | Limited progression across runs |
| Settlement | Harvest, destroy, repair, dig, fill, build, plant and trade | Discrete terrain cells and preset building pieces |
| Water | Dig channels, feed springs, dam rivers, operate sluices and irrigate crops | Tile-based depth and current. Water does not transport loose items |
| World | NPC supply runs, workshops, fort upgrades, wildlife, changing weather, time and spatial sound | No continuing simulation after closing the game |
| Co-op | Rejoin as the same survivor, online rooms, LAN and loopback for a host and up to three guests, shared objectives and revives | The world lives in the host's game and only the host can save it |
| Persistence | Three named slots for solo runs and co-op worlds, autosave, verified writes and automatic backup recovery | Saves stay on the host's computer or browser |
| View | Overhead, isometric, first person and third person | Movement and attacks share a horizontal plane |

## 1. Protect long runs

**Shipped in source.** Saves are staged, verified and swapped in with the last good copy kept. Three named slots and an autosave show the seed, play time and objective before loading. Automated checks cover files from two earlier revisions, interrupted writes, invalid data, a 15,000-gun inventory, a boss fight in progress, 201 districts and three complete extractions. See [saves and backups](docs/SETUP.md#saves-and-backups) and the [test plan](docs/TESTING.md#save-regression).

## 2. Keep the squad together

**Goal.** A guest who drops during a siege can return to the same character.

1. Measure snapshot sizes during construction, population spikes and four-player combat. Warn about incompatible revisions before spawning a player.
2. Split persistent world changes from rapidly changing combat state. Exercise late joins and recovery from dropped updates.
3. Shipped: [host-owned saves](docs/ONLINE.md#come-back-another-night) and returning to the right survivor, in the same run or another night. Build on the save validation from milestone one.

**Ready when** four loopback instances complete a defense and rescue, a rejoining player recovers exactly one inventory, and the host can reload the settlement with matching terrain and objectives. Verify separate machines independently before claiming LAN coverage.

## 3. Give settlements a future

**Goal.** Make staying after the first successful defense an interesting choice.

- Shipped: [factions remember](docs/FIELDCRAFT.md#earn-or-lose-trust) trade, theft, attacks and help. Shipped: [jobs](docs/FIELDCRAFT.md#take-a-job) based on what each camp needs. Shipped: [camp attacks](docs/FIELDCRAFT.md#solve-a-camp-attack) that players can investigate.
- Link harvests, grazing, population recovery and weather. Add storage access rules and repair priorities for a shared base.
- Shipped: [kept items](docs/ARMORY.md#keep-and-clear-out) that cannot be scrapped, and clearing out the rest.
- Shipped: [three saved loadouts](docs/ARMORY.md#save-a-loadout).
- Shipped: [a preview](docs/ARMORY.md#match-the-elements) of every tune, refit and upgrade before spending materials.

**Ready when** two squads can pursue different faction outcomes on the same seed, a farm survives a save cycle, and a protected weapon cannot be lost to bulk salvage. Recheck the network budget with the extra world state.

## 4. Make the game easier to share

**Goal.** A new player can launch a tested build, adjust controls and join a friend without opening the editor.

- Shipped: [tips during the first run](docs/PLAYING.md#tips-while-you-play).
- Shipped: [a gentler first minute](docs/PLAYING.md#the-first-minute).
- Shipped: [controller](docs/PLAYING.md#controller) and [touch](docs/PLAYING.md#phones-and-tablets) support.
- Shipped: [settings](docs/PLAYING.md#settings) with key and [controller button](docs/PLAYING.md#change-buttons) remapping, large text and separate effects and ambience levels.
- Shipped: [three boss attacks](docs/PLAYING.md#cinderhorn), each with its own warning.
- Prepare a versioned desktop export, release notes and a compatibility matrix. Test on a clean machine, including a full rescue with the exported build.
- Review art, sound and code distribution terms before publishing packages.

**Ready when** a new player can start from the release archive, complete the tutorial route, restore a save and play a matching build with a second player.

## Open design questions

Should competitive play live in a separate ruleset? How much of an abandoned settlement should persist? Would more districts or deeper faction stories make a second run more interesting? Competitive modes beyond boat duels, public servers and an endless map remain exploratory.

To propose a change, describe a specific moment in a run, the choice the player would gain and a way to [test the result](docs/TESTING.md).
