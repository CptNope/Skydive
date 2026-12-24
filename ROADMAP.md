# Roadmap

[Skydive](README.md) / Project direction

Skydive has a playable rescue mission and an optional boss fight. The next priority is making a long run worth keeping. These milestones are proposals, in suggested order. There are no assigned release dates. See the [changelog](CHANGELOG.md) for what has shipped in source.

## Playable today

| Area | Available | Current limit |
| --- | --- | --- |
| Survival | Seeded districts, six cabins, rescue, campfire waves and Cinderhorn | One district and one main escape route |
| Characters | Mix a job, trait and skill, switch equipment and search stacked weapons | Limited progression across runs |
| Settlement | Harvest, destroy, repair, dig, fill, build, plant and trade | Discrete terrain cells and preset building pieces |
| World | NPC supply runs, workshops, fort upgrades, wildlife, changing weather, time and spatial sound | No continuing simulation after closing the game |
| Co-op | Direct host plus up to three guests, shared objectives and revives | Four instances verified appearance sync on loopback. A disconnected guest loses their character |
| Persistence | Manual solo save and resume | One slot, direct overwrite, no fallback |
| View | Overhead, isometric, first person and third person | Movement and attacks share a horizontal plane |

## 1. Protect long runs

**Goal.** A player can try a new build or recover from an interrupted save without losing a settlement.

- Write a temporary save, validate it and keep the last good file. Add named slots and show the seed, play time and objective before loading.
- Preserve a version-one fixture and test migration, invalid data and interruption during a write.
- Move the seed, extraction and inventory checks into a repeatable Godot test suite. Track a representative large inventory and a boss fight in progress.

**Ready when** an interrupted write preserves the previous run, a version-one save restores the same inventory and structures, and the tests report the failing seed on an unreachable objective.

## 2. Keep the squad together

**Goal.** A guest who drops during a siege can return to the same character.

1. Measure snapshot sizes during construction, population spikes and four-player combat. Warn about incompatible revisions before spawning a player.
2. Split persistent world changes from rapidly changing combat state. Exercise late joins and recovery from dropped updates.
3. Define host-owned session saves and a way to reclaim the right survivor. Build on the save validation from milestone one.

**Ready when** four loopback instances complete a defense and rescue, a rejoining player recovers exactly one inventory, and the host can reload the settlement with matching terrain and objectives. Verify separate machines independently before claiming LAN coverage.

## 3. Give settlements a future

**Goal.** Make staying after the first successful defense an interesting choice.

- Turn existing stock levels and rebuilding work into faction contracts and reactions to trade and rescue. Let players discover who attacked an outpost and why.
- Link harvests, grazing, population recovery and weather. Add storage access rules and repair priorities for a shared base.
- Add favorites and scrap protection, saved character kits and a preview of weapon changes before spending scarce materials.

**Ready when** two squads can pursue different faction outcomes on the same seed, a farm survives a save cycle, and a protected weapon cannot be lost to bulk salvage. Recheck the network budget with the extra world state.

## 4. Make the game easier to share

**Goal.** A new player can launch a tested build, adjust controls and join a friend without opening the editor.

- Add remapping, readable interface scaling, distinct boss warnings and separate effects and ambience levels.
- Prepare a versioned desktop export, release notes and a compatibility matrix. Test on a clean machine, including a full rescue with the exported build.
- Review art, sound and code distribution terms before publishing packages.

**Ready when** a new player can start from the release archive, complete the tutorial route, restore a save and play a matching build with a second player.

## Open design questions

Should competitive play live in a separate ruleset? How much of an abandoned settlement should persist? Would more districts or deeper faction stories make a second run more interesting? PvP, public servers, an endless map and a browser game remain exploratory.

To propose a change, describe a specific moment in a run, the choice the player would gain and a way to [test the result](docs/TESTING.md).
