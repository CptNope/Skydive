# Changelog

[Skydive](README.md) / Project history

Entries describe the public source tree. The project has no numbered release associated with these entries.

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
