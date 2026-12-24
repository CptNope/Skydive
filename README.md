# SKYDIVE

A four-camera pixel-art survival game for one to four players, made in Godot 4.4.1. Runs are cooperative, with no player-versus-player damage. All graphics are original pixel art. The game features spatial effects and weather-dependent forest ambience.

## Start a game

Open project.godot with Godot 4.4.1, wait for the initial asset import, then press F5 in the editor. Windows users can also run Play Skydive.cmd. The launcher checks GODOT_EXE and the default portable editor folder on the OneDrive Desktop. It never installs software.

**Solo** starts a fresh district. During play press F5 in the game window to write the single solo save slot. Press F9 on the title screen to restore it. Press Esc for the menu. The field kit pauses solo play.

**Same computer** — Launch twice. In the first window choose Host Co-op then Host Loopback. In the second choose Join Co-op and connect to 127.0.0.1. Only the focused window reads movement and combat input.

**Trusted LAN** — Choose Host LAN to listen on UDP 24771. Other players use Join Co-op, press Delete to clear the default address and type the host's IPv4 address. This mode is for a trusted network with direct connectivity. There is no matchmaking, relay, authentication or automatic network configuration. The host runs the simulation. Co-op menus stay live. The host can restart a completed run for the connected team. Leaving a session drops your character and its inventory. Solo saves are separate.

## Cameras

Press V during play to cycle overhead, isometric, first person and third person. Each player controls their own view. Overhead and isometric use cursor aiming. In first and third person, move the mouse horizontally or use the left and right arrows to turn. WASD moves relative to your heading. The dots under the objective show the direction of the fuses or radio.

The 3D cameras show pixel sprites and block geometry. Combat, farming and terrain use the same horizontal grid in all views. Aiming is horizontal with a fixed camera pitch. B temporarily returns to overhead placement. Press B again to restore your camera. Esc releases the mouse.

## Your first night

1. Collect the purple gun case near the radio. Press I to inspect your spare guns. Click a row to equip it, or right-click to turn it into scrap.
2. Press Tab to select a job, trait and skill independently. Try a Gunner with Quickdraw and Sentry, or a Grower with Hunter and Mend. Press F to use the active skill.
3. Gather supplies, build a shelter or farm, and hunt for better gear. The radio stays idle until you start it. There is no exploration deadline.
4. Follow gold arrows to three fuses. Press E at each case. Return to the central radio and press E to call rescue. Survive 45 seconds. One standing teammate inside the ring secures the team victory. If the whole team falls, the run ends.

## Campfire defense

Before calling the rescue, press B, select 5 and left-click a nearby clear tile to place a campfire. It costs two wood and two stone. Press B to return to combat, stand beside the fire and press G. Anyone on the team can light the beacon. Build walls, leave yourself an escape route and reload first.

Defend the fire through three waves. In the last wave, kill Cinderhorn before the timer expires. Its red circle marks a shockwave. Move out or press Ctrl just before the inner ring reaches the edge. A dodge costs 25 stamina, lasts 0.21 seconds and has a 1.25-second cooldown. It follows movement input, or your aim when stationary.

Each victory gives every player 48 rounds, five scrap, experience and a Relic weapon. Every third victory in the same run gives a Mythic instead. The weapon goes to your armory. After a win or loss, wait 40 seconds before trying again. The event is optional. Losing the fire ends the defense and leaves the rescue available if a survivor remains.

## Finding gear

Press I, then / or click the search bar. Enter one or more terms such as `RELIC FROST`, `LUNA` or `SIPHON`. Press Enter to apply them. Delete clears the filter outside text entry. Browse with the mouse wheel or left and right arrows. Burst DPS compares projectile damage times pellet count and fire rate with the equipped gun. Reload time, extra projectiles from chance effects and secondary elemental damage are excluded.

The district cycles through daylight, dusk, night and dawn. L switches atmospheric lights and weather on or off locally. Combat warnings remain visible.

## Sound

Press **F6** for effects volume, **F7** for ambience volume and **F8** to mute or restore the game. Each volume control cycles through 0%, 25%, 50%, 75% and 100%. Both start at 75%. These are local controls and reset when you quit. The pause menu shows the current levels. L toggles visual effects only.

Weapon frames have different firing sounds and pitches. Reloads, melee strikes, building, zombie attacks, Cinderhorn, wild boars and fleeing deer have distinct cues. Nearby sounds pan with the camera and fade with distance. In co-op the host sends event IDs and positions, and each player hears a mix from their own location.

Birdsong is strongest at dawn. Wind rises at dusk, insects take over at night, and rain and thunder follow storms and beacon battles. Walk toward a lit campfire to hear its crackle. The game crossfades the six ambience layers as conditions change.

The 24 PCM WAV assets in the audio folder are edits of original recordings generated with OpenAI Sound. The project contains no music.

## Controls

| Input | Action |
| --- | --- |
| WASD, Shift, Ctrl | Move, sprint, dodge |
| G | Light the campfire beacon |
| V, L | Switch cameras, toggle weather and lighting |
| / in armory | Search stored weapons |
| Mouse, left button | Aim, fire |
| Right button or Space | Melee sweep |
| R, Q, F | Reload, use medkit, activate skill |
| E | Pick up, trade, toggle gate, harvest, repair or use radio |
| Hold E | Revive a nearby teammate |
| X | Break or harvest the adjacent tile in the aim direction |
| Tab, I, C, M | Character, armory, workbench, district map |
| 1–4 in field kit | Switch tabs |
| Click, arrows, Enter | Select a row or perform its action |
| Armory wheel, left/right | Turn inventory pages |
| B | Enter or exit construction mode |
| F5 in solo, F9 at title | Save, load |
| Esc | Close panel or open session menu |

## Construction and farming

With B active, use the number keys or wheel to choose a tool. Use the left button to place, the right button to harvest or dismantle. Hold to repeat. The circle marks your reach. Materials display as owned/required. Watch the bottom message if a tile cannot be used.

| Key | Tool | Use |
| --- | --- | --- |
| 1, 2 | Timber or stone wall | Block movement. Trapped zombies can break defenses. |
| 3 | Gate | Open or close with E. Leave clearance for the gate. |
| 4 | Plank floor | Lay a walkable floor. |
| 5 | Campfire | Heals nearby survivors. |
| 6 | Garden bed | Halves growth time for seeds planted here. |
| 7 | Dig pond | Create an impassable water tile. |
| 8 | Raise bank | Build a breakable earthen barrier. |
| 9 | Fill ground | Level a bank or reclaim a pond. |
| 0 | Bridge | Make water passable. Dismantling exposes the pond again. |

Harvest trees for timber, rocks for stone and huts for both. Broken props can drop salvage. Bullets and melee also damage obstacles. Construction tools can clear crops, loot and NPCs. The map boundary stays fixed. A broken fuse or radio can be rebuilt with E near the radio foundation. Step off the foundation before repairing it.

Stand on a clear tile or garden bed and use C to sow corn or sage. Return after the crop matures and press E. Corn gives food, sage gives herbs and both return seeds. Wardens defend the area and trade ammunition for crops. Growers raise food and trade it for scrap. Raiders seize supplies and attack. Deer flee and boars can charge. The district map shows movement and reports activity outside your view.

## Equipment and storage

Eight frames, six makers, six elements, eight attachments, five rarities and twenty levels yield 230,400 possible weapon configurations. Appearance is assembled from shared parts, so level and stat differences can share a silhouette. Inspect a gun to see its damage per projectile, rate, magazine and effects. Modify the equipped gun at the workbench. Wild game provides meat for stew and armor. Experience comes from combat, harvesting, loot and crafting. Leveling awards scrap and a medkit.

There is no fixed inventory slot limit. Equal weapons stack and resources use integer counters. The host sends only the current page of weapon stacks for each character. Available memory, disk space and numeric ranges are practical limits.

## Project layout

- scripts/sound.gd handles spatial playback, loop mixing and local volume controls.
- scripts/beacon.gd runs campfire defense and rewards.
- scripts/effects.gd draws the boss, weather, alerts and hit feedback.
- scripts/perspective.gd renders the three spatial camera modes.
- scripts/main.gd handles input, menus, hosting and synchronization.
- scripts/run.gd owns combat, loot, building, farming and solo saves.
- scripts/gear.gd defines the modular loot tables, recipes and inventory.
- scripts/forest.gd generates the district and updates pathfinding.
- scripts/life.gd drives the factions and wildlife.
- scripts/display.gd draws the world, composite characters, weapons and interface.
- art contains the original pixel textures and bitmap alphabet.

To replay a layout, append `-- --solo --seed=47310` to a Godot game command. Local networking also supports `-- --host-local` and `-- --join-local`. The seed reproduces the initial layout. Encounters depend on play.



