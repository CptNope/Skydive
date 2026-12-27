# Sound and art

[Skydive](../README.md) / Media

## Listening controls

| Key | Function |
| --- | --- |
| F6 | Cycle weapon, creature and other effects volume |
| F7 | Cycle ambient volume |
| F8 | Mute or restore all in-game audio |
| L | Toggle atmospheric visuals during play. Audio keeps following the weather. |

Both volume controls start at 75% and cycle through 100%, 0%, 25%, 50% and back to 75%. Check the pause menu for the active levels. Controls affect the local game only and reset on launch.

## What changes with time

A cycle lasts **190 seconds of simulation time**. The HUD shows day, dusk, night and dawn. The mix fades between phases. Birdsong rises toward dawn and recedes at dusk. Wind grows stronger in the evening. Insects and distant owl calls take over at night. The rain layer rises around the 66-second mark and subsides by 121 seconds. Beacon defense brings storm conditions regardless of the clock.

Move toward a campfire to hear its crackle. Turn in first person to hear nearby weapons and wildlife pan relative to your heading. Ambient beds surround the listener, while local effects become quieter with distance. A boss roar, radio cue or thunderclap can be audible across the squad.

## Audio checks

1. Enter a district. The title screen does not start the forest loops. Use F8 to check mute, then confirm both levels in the pause menu.
2. If gunfire is audible but birds are absent, check F7, the time of day and whether a siege is active.
3. If music is absent, that is expected. The game uses ambience and sound effects.
4. If files fail to load, check that the [audio directory](../audio/) contains 25 WAV files. Reopen the project in the editor and check Output for `Missing game sound`.
5. On loopback, each instance has its own mix. Mute one with F8 when listening for duplicates.

## Asset inventory

| Family | Files in `audio/` without the WAV suffix |
| --- | --- |
| Six looping beds | `birds`, `day`, `night`, `wind`, `rain`, `fire` |
| Weapons and handling | `rifle`, `shotgun`, `heavy`, `swing`, `reload`, `click`, `metal` |
| Undead | `moan`, `snarl`, `bite`, `death`, `roar` |
| Wildlife | `boar`, `grunt`, `deer`, `flee` |
| World events | `radio`, `thunder`, `engine` |

[A script](../tools/truck_art.py) synthesizes `engine` and draws the original truck and fuel can. The other WAVs are edited from original effects and ambient recordings generated with OpenAI Sound. The project uses 24 kHz, 16-bit PCM. Loops are stereo and one-shots are mono. The game reuses gunshot samples at different pitches across eight frames. Playback and mixing run locally. No sound service or account is needed to play.

## Art and cameras

The [art directory](../art/) contains the original pixel textures, bitmap alphabet, terrain, character frames and title artwork. The game draws at 640 × 360 and scales the viewport with nearest-neighbor filtering. The overhead renderer composites sprites and equipment. The spatial views place camera-facing sprites among simple solid shapes on a textured ground plane. The [Dawn collection](../art/dawn/) uses original artwork generated with OpenAI ImageGen and aligned to Godot sprite grids. It includes the sunrise, lookout, costumes, Cinderhorn, equipment, wildlife, ground, structures and pickups. The [sprite guide](SPRITES.md) describes the export format and how illustrated and modular outfits work together. Spatial cabins and trucks retain their 3D geometry. The first-person weapon and weather effects are drawn by game code.

The handbook screenshots are Godot captures of the project, including staged combat and equipment examples. They illustrate individual mechanics. Exact enemy positions and inventory differ by playthrough.

## Editing assets

Update the paths in [sound.gd](../scripts/sound.gd) or [display.gd](../scripts/display.gd) when renaming a resource. Check the full loop seam, first attack, final decay and stereo positioning after replacing a sound. For sprite changes, check feet, shadows, left/right flips, overhead drawing order and close-camera visibility. Include source attribution and usage terms with any third-party contribution.
