# Changelog

[Skydive](README.md) / Project history

Entries describe the public source tree. The project has no numbered release associated with these entries.

## Faction construction

- Wardens, Growers and Raiders now harvest trees and rocks, haul supplies, build workshops and depots, and replace timber defenses with stone.
- Workers spend faction supplies to make equipment upgrades. Replaced pieces stay in searchable bags. A lost workshop stops crafting until the crew rebuilds it.
- Added [live camp views](docs/FIELDCRAFT.md#faction-settlements), district stock reports, local save support and [simulation checks](tools/check_settlements.gd).

## NPC scavenging

- Added [scavenging](docs/FIELDCRAFT.md#npc-scavenging) for Wardens, Growers and Raiders. NPCs approach enemy bags, stop to fight and equip upgrades one at a time.
- The wearer changes appearance on every peer. A search bar, colored item name and brief glint mark the swap. Replaced items stay in the bag.
- Added [checks for NPC upgrades](tools/check_scavenge.gd), including interrupted searches, older bags, visual changes and competing claims.

## Field loot

- Wardens, Growers, Raiders, Walkers, Runners, Brutes and Cinderhorn now wear randomized, recoverable equipment. Faction weapons affect combat. Infected still attack up close.
- Press **Z** to [search a bag](docs/PLAYING.md#search-the-fallen), try on an item, take it or share the remainder. Raider guns now stay in their bags. Ordinary supplies and beacon rewards remain separate.
- Added solo persistence for partially searched bags, host validation for shared pickups, [regression checks](tools/check_drops.gd) and an [encounter sheet exporter](tools/export_encounters.gd). Update all peers together.

## Visible equipment

- Added the [Gear screen](docs/ARMORY.md#equipped-gear) on K, Armory previews, pickup previews, visible ammo and medkits, and equipped sprite exports.
- Added 12 wearable shapes across chest, helmet, pack and boot slots. Craft them or earn them from purple caches and Cinderhorn. Matching weapon and wearable elements increase damage.
- Reworked gun profiles, first-person weapons, wearable fittings, rarity trim and elemental impacts. Use the same revision on every co-op peer.
- Kept earlier solo saves compatible. Existing armor points are retained and wearable slots begin empty.

## Survivor wardrobe

- Added a [modular sprite sheet](docs/SPRITES.md) with nine appearance choices, twelve outfits, three local favorites and transparent PNG export. Press **P** in a run.
- Added front, side and back poses, an animated wardrobe preview, faction outfits, infected variants and matching colors in first person.
- Added an optional batch exporter for the 18 catalog sheets and a source pattern generator for artists.
- Stored appearances in solo saves with a fallback for older characters. Co-op uses a revised protocol for bounded reliable updates. All players should run this revision together.

## Handbook update

- Added a quick start with screenshots of all four cameras and a [searchable handbook](https://cptnope.github.io/Skydive/).
- Documented character combinations, weapon rolls, recipes, harvesting, faction behavior, farming, objective recovery, co-op, saves and audio.
- Added an implementation guide, regression checklist, contribution notes and [proposed milestones](ROADMAP.md).
- Added a GitHub Actions workflow that builds a self-contained HTML handbook and publishes it to GitHub Pages.

This update leaves gameplay, networking and the save format unchanged.

## Initial public prototype

[Source at a1f6e6b](https://github.com/CptNope/Skydive/tree/a1f6e6b8ad72220c1013aa33c38ca086bc19d157)

- Seeded zombie survival with six cabins, three fuses, repairable objectives, a timed extraction and an optional Cinderhorn encounter.
- Solo play with one save slot and direct co-op with a host and up to three guests.
- Modular character choices and weapon rolls, searchable stacks, crafting and upgrades.
- Destructible props, terrain changes, construction, farming, wildlife, NPC factions and trade.
- Four camera modes, pixel art, combat effects, directional sound, weather and time-dependent ambience.

For limits and test coverage, see [multiplayer](docs/MULTIPLAYER.md) and the [test plan](docs/TESTING.md#coverage-and-open-checks).
