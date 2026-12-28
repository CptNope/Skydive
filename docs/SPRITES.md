# Wardrobe and sprite sheets

[Skydive](../README.md) / Character art

Press **P** in a run or choose **5 · Wardrobe** in the field kit. Changes appear immediately. The preview shows the front, right and back in motion. Your job, health, armor and carrying capacity stay the same. Solo pauses while you dress. In co-op, find cover first.

![Job Uniform showing the Ranger in three directions](images/wardrobe.png)

## Bucket throw

The tenth work row covers the crouch, backswing, lift, pour and recovery. Frames 120–127 use the [two-handed pose and bucket](../scripts/fieldwork.gd). The [relay](../scripts/relay.gd) drives carrying at 128–135, scooping at 136–143, passing at 144–147 and receiving at 148–151. The [well and barrel art](../scripts/supply_art.gd) uses one blue mark for each bucket. The three resident banks store 152 poses per facing. Rebuild them with `godot --headless --path . --script res://tools/bake_near.gd -- 0 1 2` after changing the pose. The [water arc](../scripts/response_art.gd) projects the throw between the actor and the actual target. The host resolves the splash even when effects are reduced.

## Wildfire

Run `godot --headless --path . --script res://tools/bake_wildfire.gd` to repaint `art/weather/wildfire.png` and reimport the PNG. The sheet uses eight columns of 128 × 176 pixel cells. Each group contains 24 frames.

| Rows from zero | Flame |
|---|---|
| 0–2 | Low, upright |
| 3–5 | Low, windblown |
| 6–8 | Tall, upright |
| 9–11 | Tall, windblown |

`scripts/fire_art.gd` anchors the frames to grass, tree crowns and cabin faces. It mirrors the sheet to match the wind projected into the current view. The burn mask in `scripts/char.gdshaderinc` keeps scorch marks in world coordinates beneath water and snow. The shared light map ranks fire alongside other light sources.

The host advances fire four times per second in `scripts/wildfire.gd`. A new ignition starts with a limited spread distance. Going across or against the wind costs more of that distance. At most 48 cells burn at once in one district. Active tiles and a byte grid of spent fuel travel with the world state. Older saves initialize both on first ignition.

## Winter scenery

The offline Godot painter in `tools/bake_frost.gd` follows the highlights and exposed edges in each original branch and rock frame. Rebuild with `godot --headless --path . --script res://tools/bake_frost.gd`, then reimport the PNG files. Frost atlases in `art/valley` and `art/overlook` share the original cell dimensions and pivots. Trees change at different snow depths.

The ground, water and roof shaders use `scripts/deposition.gdshaderinc` for wet soil, drop rings and snow cover in world coordinates. The light map holds up to 160 temporary boot prints. These are local visual details and disappear on load. `scripts/atmosphere.gd` draws the fog banks, falling particles and lightning. The host owns strike positions, impact timing and damage. Each camera computes the remaining weather from the world clock, seed and siege state.

## Light and shadow

The four cameras share a light map in world coordinates. Each tile spans 16 light samples per axis. The field shader traces through a height mask for trees, rocks, cabins, walls, gates and the truck. Terrain and building revisions invalidate this mask. Animated characters cast silhouettes from their current sprite frames onto the ground. These are projected 2D shadows, so raised surfaces do not receive full 3D character shadows.

The renderer ranks up to 12 nearby lights per view, giving short muzzle flashes and player torches priority over distant windows. The map normally updates at 30 Hz with extra updates for shots and map changes. Each peer computes the result locally from shared game time, equipment, torch choices and weather. Only the torch choice needs additional network input.

To change flame shapes, edit `scripts/torch_ink.gd`. The painter caches 16 calm and 16 windblown frames on demand. To tune light reach and source priority, see `scripts/lighting.gd`. Keep ground sampling in `scripts/illumination.gdshaderinc` aligned with the projection in `scripts/light_field.gdshader`.

## Survivors and scenery

Press **V** during play to cycle cameras. **F4** switches overhead, isometric and third person between wide and close. This keyboard toggle is local to your session. The first-person camera keeps its original framing. Building uses the standard grid and the camp observer has its own **Z** zoom.

![An equipped survivor walking beside a channel](images/vista-trail.png)

The [survivor drawing code](../scripts/survivor_ink.gd) uses the same 256 × 224 grid as detailed residents and infected. Each facing has 48 movement and combat frames and 104 work frames, including the bucket animations available in preview. The game draws them on demand, keyed by facing, pose, wardrobe, equipment and carried supplies. The weapon follows the wrist in profile and rests across the pack from behind. Equipping a pack takes priority over the cosmetic one. The Wardrobe shows these poses. Existing F10 exports keep their original sheet sizes.

The [overhead renderer](../scripts/canopy.gd) uses smaller optical sizes for foliage and props, full tree art at double zoom, and its own roof, wall and truck silhouettes. [Terrain and water](../scripts/overlook.gdshader) sit below the sorted sprites. Both renderers use [the same current and bank calculations](../scripts/current.gdshaderinc). Isometric and third person share the same textured buildings, foliage and river meshes as first person. Perspective cameras use compact actor sheets beyond eight cells.

### Overhead sheets

The 17 PNGs in [art/overlook](../art/overlook) ship with the game. After importing the project and rebuilding any modified Valley source art, regenerate this set in a working copy with the following commands.

```sh
godot --headless --path . --script res://tools/bake_overlook.gd
godot --headless --path . --import
godot --headless --path . --script res://tools/check_vista.gd
```

| Sheet | Cell size | Order |
| --- | --- | --- |
| camps | 160 × 256 | Workshop, depot, wall and watchtower across. Warden, Grower and Raider rows |
| flags | 96 × 80 | Eight wind frames per faction, same row order as camps |
| walls | 64 × 96 | Timber, stone, gate, dam, open gate |
| pine0, pine1, pine2 | 72 × 96 | Four columns, twelve calm and twelve storm frames |
| brush, stone | 40 × 20, 40 × 32 | Same order as the Valley sheets |
| garden, hearth, finds | 36 × 36, 40 × 48, 24 × 24 | Same order as the Valley sheets |
| banner0–2, cabin, pickup, mast | One image each | Faction crests, roof and front, truck and radio |

## First-person scenery

Press **V** to cycle into first person. Look along a river to see the short streaks pointing downstream. Cyan rings mark a steady spring and amber rings mark a flood spring. A dry channel shows exposed mud. Press **L** to toggle environmental motion.

![Pine bark, mushrooms and boulders at eye level](images/valley-forest.png)

The [scenery renderer](../scripts/valley.gd) reads the same terrain, buildings, time, weather, plot ages and water state as the other cameras. Cabins have textured faces and sloping roof panels. Trees, rocks, plants, fire and items use camera-facing sprites. Their visible edges do not change collisions.

### Sheet layout

Read each sheet left to right, then top to bottom. Each entry gives the size of a single cell in pixels. The PNGs are in [art/valley](../art/valley).

| Sheet | Cell | Layout |
| --- | --- | --- |
| pine0, pine1, pine2 | 288 × 384 | Four columns. Twelve regular poses followed by twelve storm poses per tree |
| brush | 160 × 80 | Twelve frames across. Six plant varieties, then the same six in strong wind |
| stone | 160 × 128 | Four boulder groups selected by map position |
| garden | 144 × 144 | Eight sway frames per row. Twelve growth stages of corn, then twelve of sage |
| hearth | 160 × 192 | Eight columns. Sixteen frames per fire, calm then storm |
| finds | 96 × 96 | Five columns. Fuse, ammo, medkit, cache, salvage, herbs, meat, seeds, fuel, sentry and five pack tiers |
| earth | 256 × 256 | Three columns and two rows of ground samples. Each covers two by two map cells |

The [ground shader](../scripts/meadow.gdshader) reads a one-byte terrain index per cell and roughens the boundaries. The [water shader](../scripts/stream.gdshader) uses the four exposed banks, depth, flow, spring setting and shared animation clock. Neither shader changes the simulation.

### Rebuild the scenery

The artwork ships with the project. To redraw it, run these commands from the imported project in a working copy. The first command replaces all 26 scenery PNGs. To draw a subset, append `-- trees`, `-- village`, `-- field` or `-- extra` to that command.

```sh
godot --headless --path . --script res://tools/bake_valley.gd
godot --headless --path . --import
godot --headless --path . --script res://tools/check_valley.gd
```

The [baker](../tools/bake_valley.gd) uses the same pixel drawing routines as the first-person hands and character sheets. Each sheet has its own drawing seed, independent of the district seed.

## Close encounters

Press **V** until **FIRST PERSON** appears. Move within eight tiles of a character or animal to see the detailed poses. At greater distances the game uses the regular sheets. Foot placement, collision, attack timing, damage and loot stay the same.

![Walker, Runner and Brute in first person](images/close-infected.png)

The new sprites use 256 × 224 cells. Each character has a front view, a right-facing profile that can be mirrored, and a rear view. The game draws the near sprites at half the pixel scale of the regular 128 × 112 cells. The foot anchor is (128, 164) for characters and (128, 188) for wildlife.

| Subjects | Cells per direction | Poses across all views |
| --- | --- | --- |
| Warden, Grower, Raider | 152 | 1,368 |
| Walker, Runner, Brute, Cinderhorn | 48 | 576 |
| Deer and boar | 64 | 384 |

![Three factions using tools in first person](images/close-field.png)

The [body](../scripts/near_body.gd) and [face](../scripts/near_faces.gd) painters use the same joints as the regular action sheets. A foreground layer lets arms overlap chest armor. The [equipment renderer](../scripts/near_cast.gd) reads the current kit, including anything an NPC has just scavenged. It caches up to 128 finished frames and 160 rotated weapon images. [Wildlife](../scripts/near_fauna.gd) has its own leg, ear, snout and tail motion.

![A boar turns toward the player as the deer raises its head](images/close-wild.png)

### Export all nine subjects

Import the project with Godot 4.4.1. Run the [exporter](../tools/export_near.gd) from the project folder to make 27 transparent PNG sheets with sample equipment. Choose a folder by appending `-- "C:/path/to/folder"`. The default is `user://closeups`.

```sh
godot --headless --path . --script res://tools/export_near.gd
```

Slice each sheet into eight columns. Read left to right, then top to bottom, starting at zero. Characters use idle 0–3, walk 4–11, run 12–19, fire 20–25, reload 26–33, melee 34–39 and fall 40–47. NPCs continue with thirteen fieldwork clips, each eight frames, from 48 to 151. Infected firearm poses follow the armed infected rules. Animals have eight frames each for idle, forage, walk, flee, alert, rush, hurt and fall.

After changing the drawing code, rebuild the nine [compressed resources](../art/near/) with `godot --headless --path . --script res://tools/bake_near.gd`. To rebuild just the animals, append `-- 7 8`. Each resource stores independently compressed RGBA frames so the game can read a single pose at a time.

## First-person sprites

Press **V** until **FIRST PERSON** appears. Equip gear with **K**. Try changing a mod or element at the workbench. The barrels, sights, receiver, lit element symbol and rarity pips come from the equipped item. The armor cuff follows the chest slot. The glove uses your skin, fabric and accent palettes.

![Carbine firing in first person](images/first-person.png)

The [arsenal](../scripts/first_arsenal.gd) draws the weapon from the muzzle back to the stock. The [pixel drawing code](../scripts/first_pixels.gd) supplies the glove, materials and shapes. The [animation code](../scripts/action_hands.gd) places these layers on a 320 × 180 grid at twice their size in the game. It keeps the current loadout in memory and builds each pose when needed. The same action timestamps drive all four cameras.

### Export the first-person sheets

After importing the project, run `godot --headless --path . --script res://tools/export_first_person.gd`. This writes eight transparent PNGs with example loadouts in `user://first_person`. To choose a directory, append `-- "C:/path/to/folder"`. Set the sample equipment in [the exporter](../tools/export_first_person.gd) to capture another combination.

Each sheet is 2560 × 2700 pixels. Slice it into eight columns and fifteen rows of 320 × 180. Number the cells from zero, left to right, then top to bottom. The last two downed cells intentionally clear the weapon.

| Frames | Action |
| --- | --- |
| 0–3 | Idle |
| 4–11 | Walk |
| 12–19 | Run |
| 20–25 | Fire |
| 26–33 | Reload |
| 34–39 | Blade swing |
| 40–47 | Downed |
| 48–119 | Eight frames each for chopping, mining, forging, planting, harvesting, building, looting, carrying timber and carrying stone |

For first-person grass, run `godot --headless --path . --script res://tools/bake_meadow.gd` and reimport. The sheet has 16 wind phases for each of 18 combinations of terrain, plant type and storm strength.

## Environment animation

![Firs, water, campfire, crops, breaking cabin and faction walls](images/environment.png)

The [scenery renderer](../scripts/season.gd) uses the same storm clock as the soundscape. Wind travels between cells. Rain introduces ripples and changes how the flames lean. **L** or **Settings → Screen effects** freezes the decorative loops locally and hides fragments. The state of the world keeps advancing.

The [nine PNG atlases](../art/weather/) contain 1,724 frames. Read frames left to right and start row numbers at zero. Use nearest filtering.

| Sheet | Frame size | Layout |
|---|---|---|
| pines | 80 × 92 | Three fir varieties in calm weather, then the same three in wind. 16 frames each |
| grass | 36 × 20 | Three palettes across three heights, then nine storm rows. 16 frames each |
| meadow | 96 × 48 | First-person grass. Three palettes and three plant types in calm and storm conditions. 16 frames each |
| water | 64 × 64 | 16 clear frames, 16 rainy frames. Use cell parity to select a 32 × 32 quadrant |
| banks | 32 × 32 | Four foam frames per shoreline. Add north 1, east 2, south 4 and west 8 for exposed edges and subtract one for the row. Omit the overlay for no edges |
| fire | 48 × 64 | 16 frames each for calm and wind. The stone ring stays fixed |
| crops | 40 × 36 | Corn rows 0–11, sage 12–23. Eight sway frames for each growth stage |
| collapse | 192 × 144 | Three firs, cabin and radio. Anchor at (96, 114) |
| debris | 96 × 96 | 41 smaller objects. Anchor at (48, 72) |

Growth follows the actual planting interval. A garden bed halves the time. Grower crops take 16 seconds. The last stage appears at the harvest deadline. Older saves use their existing deadlines and an estimated planting interval.

The [break event list](../scripts/breaks.gd) defines both destruction row orders. The baker cuts the object's art into irregular pieces and calculates spin, gravity, rebound and material particles. These 16-frame effects last one second. Removing a bridge exposes the water below. Connecting water tiles removes internal banks. The [water simulation](FIELDCRAFT.md#rivers-dams-and-irrigation) controls depth and flow. The renderer adds directional foam, spring markers and wet edges. Items stay in place.

To regenerate the sheets from the game art, run the following in a working copy of the imported project. This replaces the eight shared atlas PNGs. Use the first-person grass command above to regenerate the ninth.

```sh
godot --headless --path . --script res://tools/bake_environment.gd
godot --headless --path . --import
godot --headless --path . --script res://tools/check_environment.gd
```

## Wildlife and fieldwork

![Three wildlife poses and the first nine work sequences](images/fieldwork.png)

Press **P** and cycle with **V**. **Ctrl + F10** saves the current outfit and armor as `field-*.png` in Godot’s user data folder. Tools replace the weapon during work. The carrying poses are available to preview and export for any outfit. In play, faction crews carry the supplies.

| Sheet row per view | Player and crew | Deer and boar |
|---|---|---|
| 0 | Chop wood | Idle |
| 1 | Mine stone | Graze or root |
| 2 | Forge at an anvil | Walk |
| 3 | Water a new planting | Flee |
| 4 | Gather crops | Alert |
| 5 | Hammer at a bench | Bound or charge |
| 6 | Search and lift loot | Flinch |
| 7 | Carry logs | Fall |
| 8 | Carry a stone basket | |
| 9 | Throw water | |
| 10 | Carry a bucket | |
| 11 | Scoop water | |
| 12 | Pass and receive | |

Each row runs left to right in eight frames. Use 128 × 112 cells, three bands in front, right, back order and horizontal mirroring for left. The foot anchor is (64, 82) for people and (64, 94) for wildlife. Each human band contains thirteen rows, each animal band eight. The human work sheet is separate from the 144-frame action sheet.

The host marks accepted work with the start time, duration and direction. The [work poses](../scripts/fieldwork.gd) also follow the existing camp labor timer, bag search and cargo. The Workbench previews either forging or planting while solo time is paused. The world action plays when time resumes. Rejected requests give no new work cue. Rewards and construction still apply at the existing game events.

The [wildlife renderer](../scripts/wildlife.gd) selects frames from the animal’s gait and the host’s alarm, injury and death times. The [baker](../tools/bake_wildlife.gd) articulates the head, legs and body from the fauna and turns atlases. Trade contains work props. To regenerate the animal sheets after changing the art, run the baker on a working copy, then import the results again.

```sh
godot --headless --path . --script res://tools/bake_wildlife.gd
godot --headless --path . --import
```

Run [the fieldwork exporter](../tools/export_fieldwork.gd) on an imported project. Use a dedicated destination because matching files are replaced.

```sh
godot --headless --path . --script res://tools/export_fieldwork.gd -- ../Field-Sheets
```

The output includes 26 transparent PNGs and `field.json`. Each actor record gives the anchor, sample gear, view stride and clip ranges. The exporter checks every frame for empty artwork, edge contact and duplicates within each clip.

## Action sheets

Press **P** and use **V** to cycle the current outfit through seven combat and movement clips plus thirteen work clips. The preview shows the front, right and back together. Press **Shift + F10** to save a transparent `motion-*.png` with the current weapon and armor to `user://`. In the Godot editor choose **Project → Open User Data Folder**. The original **F10** saves the compact 24-cell format.

![A survivor walking, a scout running, a medic firing, a duelist reloading, a vanguard striking and a fallen walker](images/motion.png)

Each action sheet is **1024 × 2016**. Set horizontal frames to 8, vertical frames to 18 and filtering to nearest. Each cell is 128 × 112 pixels. The ground anchor is (64, 82). Read left to right in six-row bands. Add 0 for front, 48 for right or 96 for back to the zero-based frame numbers below. Mirror the right band for left.

| Clip | Local frames | Preview fps | In play |
| --- | --- | --- | --- |
| Idle | 0–3 | 3 | Breathing |
| Walk | 4–11 | 11 | Alternating contact, weight shift and passing steps |
| Run | 12–19 | 16 | Lean, longer strides and airborne poses |
| Shoot | 20–25 | 24 | Muzzle flash, recoil, ejected casing and recovery |
| Reload | 26–33 | 8 | Support hand removes and seats a magazine |
| Melee | 34–39 | 14 | Windup, blade sweep or claw swipe, follow-through |
| Death | 40–47 | 11 | Stagger, buckle, impact and rest |

Loop the first three clips. Play the others once. The host timestamps combat actions. Playback adjusts to fire rate, reload bonuses and attack duration. Survivors can still revive a downed teammate. Loot appears immediately while the defeated actor finishes falling. Up to 16 falls can overlap. A first-person player sees separate [weapon and hand frames](../scripts/action_hands.gd).

![First-person blade swing](images/blade.png)

Faction crews fire at range, strike up close, and show a reload between attacks after every third shot. This animation uses their existing cooldown. Harvesting shows repeated strikes. Runners sprint and Cinderhorn keeps its special boss attacks.

### Optional armed infected

Ordinary infected use melee by default. To give walkers, runners and brutes a ranged attack in a new non-daily world, start the host or solo game with the extra argument below. On Windows you can run `"Play Skydive.cmd" --armed-infected` from Command Prompt. The flag is stored in that world's save. A guest follows the host's rule.

```sh
godot --path . -- --solo --armed-infected
```

An infected shooter needs a clear line of sight to a survivor between 54 and 138 world pixels away. After a short initial delay it can shoot once every 2.4 seconds for 4 base damage. It reloads after three shots. The daily challenge and Cinderhorn's special attacks are unchanged.

### Export all 28 looks

Run [the action exporter](../tools/export_motion.gd) from an imported project. Choose a dedicated destination because matching files are replaced.

```sh
godot --headless --path . --script res://tools/export_motion.gd -- ../Motion-Sheets
```

The exporter builds 4,032 equipped frames for nine Dawn costumes, three faction members, three infected, Cinderhorn and twelve modular presets. It writes `motion.json` with the clip ranges, anchors, sample item records and filenames. Choose custom gear in the Wardrobe to export a different loadout.

The [pose tables](../scripts/poses.gd) set joint positions, hand grips and head angles. The [pixel renderer](../scripts/motion_art.gd) uses the Dawn faces and clothing and draws articulated limbs. The [baker](../tools/bake_motion.gd) writes 16 transparent body atlases to [art/motion](../art/motion/). Custom outfits use the same drawing code with their modular parts. The [runtime compositor](../scripts/motion.gd) attaches the current equipment and caches the most recent 640 frames. To rebuild the body PNGs after editing the source artwork or poses, run these steps on a working copy.

```sh
godot --headless --path . --script res://tools/bake_motion.gd
godot --headless --path . --import
godot --headless --path . --script res://tools/check_motion.gd
```

The baker also writes [bodies.res](../art/motion/bodies.res). The game reads a compressed row of eight poses at a time, then attaches the current gear. This keeps the full-size source sheets out of game memory and the exported downloads. Custom outfits still use the live compositor. If you edit an existing numbered PNG directly, repack the sheets without drawing over your edits.

```sh
godot --headless --path . --script res://tools/bake_motion.gd -- --pack-only
godot --headless --path . --script res://tools/check_motion.gd
```

Commit the updated bank with the edited source sheets. The motion check compares every decoded pose with its source pixels.

## Choose an illustrated uniform

On **Outfit**, choose **Job Uniform** to follow your current job. The Ranger wears Pilot. The other seven jobs have matching costumes. To keep one look when you switch jobs, choose a named costume from Pilot through Night Scout. These choices change appearance only.

An illustrated costume includes its own hair, clothing and accessories. Selecting **Customize** on another row returns to modular clothing and applies that edit. Your stored dyes stay available. Worn armor and equipped weapons remain visible on either style. Use the same game revision on every co-op peer.

![Nine illustrated costumes, three faction members, three infected and Cinderhorn](images/dawn.png)

## Find a look

Press **R** to browse twelve outfits. For example, start with Nightshade, switch Headwear to Bare to reveal the silver ponytail, then change the accent to Gold. Or start with Orchard and pair the overalls with a visor and radio pack. Choosing Auto under Headwear follows your job when you switch roles.

| Control | Result |
| --- | --- |
| Up/down or W/S | Select a row |
| Left/right or right/left click on a row | Cycle backward or forward |
| Enter | Advance the selected choice |
| Shuffle | Generate a new combination. Right-click the row to restore your player slot's original appearance. |
| R | Apply the next preset |
| Shift + F1, F2 or F3 | Store this look in that local favorite slot, replacing its previous selection |
| F1, F2 or F3 | Recall the corresponding favorite |
| V | Cycle preview action while the Wardrobe is open |
| Shift + F10 | Export the full equipped action sheet |
| F10 | Write a transparent PNG with all 24 cels of the current look |
| P, Tab or Esc | Return to play |

Outfits travel with the solo save. An older save without appearance data gets the default outfit for its player slot. Co-op guests can bring a favorite into a new session by recalling it. Only the nine appearance choices are shared. Other players cannot access your favorites or exported files.

![Twelve survivor combinations, three NPC factions and three infected types](images/roster.png)

## How the parts fit

In modular mode the nine rows offer 6 skin tones, 8 hairstyles, 8 hair dyes, 10 headwear settings, 6 outfits, 12 fabrics, 6 face or neck details, 8 accents and 6 pack settings. This gives **79,626,240 combinations of settings**. Some look alike. A helmet can hide hair, Auto can match a manually selected hat and the pack is easiest to see from behind.

The selected skin, fabric and accent also color the first-person hands and sleeves. The overhead view shows the equipped gun in the animation and draws aim markers separately. [Equipped gear](ARMORY.md#equipped-gear) layers over clothing. The spatial views show a carried gun and the complete wearable set. The first-person view includes the equipped armor cuff. NPC clothing uses faction palettes and variations tied to each resident. Cinderhorn, animals and sentries retain their own art.

## Export the Dawn collection

These compact sheets remain available for projects using the original 3 × 8 layout. Use [action sheets](#action-sheets) for all seven animations.

After importing the project in Godot, run [the exporter](../tools/export_dawn.gd) from the project root with a dedicated output directory. Matching files will be replaced.

```sh
godot --headless --path . --script res://tools/export_dawn.gd -- ../Dawn-sheets
```

Each of the 16 actors gets a 120 × 320 sheet under `40px` and a 240 × 640 sheet under `80px`. The exporter checks every cell and writes `roster.png` and `frames.json`. The larger grid doubles the anchor to (40, 74). Both grids share the pose order below. Dawn derives breathing, alternating footfalls and the downed pose from the three painted views. Its blink slot repeats the standing pose.

The [Dawn atlases](../art/dawn/) use 96 × 96 transparent cells. For character art, keep front, right and back in one row. The [compositor](../scripts/dawn.gd) aligns the feet and resolves the job order. The [equipment renderer](../scripts/forge.gd) combines the gun and armor art with maker colors, elemental marks, fittings and rarity details. The existing modular source atlas remains separate.

## Export and reuse

**F10** saves a new `look-*.png` inside `user://`. In the Godot editor choose **Project → Open User Data Folder**. Favorites are stored beside the exports as `wardrobe1.cfg` through `wardrobe3.cfg`. Copy these files with your [save backups](SETUP.md#saves-and-backups) if you want to keep them.

Each PNG is **120 × 320** with no margins. Set a Sprite2D to three horizontal frames and eight vertical frames. Use nearest filtering. The three columns are front, right and back. Flip the right column horizontally for left. The standing foot anchor is (20, 37) in each 40 × 40 cell.

| Row, starting at zero | Pose | Frame numbers |
| --- | --- | --- |
| 0 | Standing | 0–2 |
| 1 | Breathing | 3–5 |
| 2 | Blink on modular faces, idle on Dawn costumes | 6–8 |
| 3–6 | Four walking steps | 9–20 |
| 7 | Downed, lower the anchor to about y = 31 | 21–23 |

For a right-facing walk, loop frames 10, 13, 16 and 19 at nine frames per second. The in-game export includes the weapon, worn items, medkit pouch and ammunition indicators when present. To generate clean sheets for all twelve presets and the original modular versions of three factions and three zombie types, run the [batch exporter](../tools/export_sheets.gd) after importing the project. This example uses an existing Godot executable in your path and writes to a sibling folder.

```sh
godot --headless --path . --script res://tools/export_sheets.gd -- ../Skydive-sheets
```

The exporter replaces like-named PNGs in the destination. Use a separate folder for custom artwork.

### Export equipped characters

Run this command to build eight sample character sheets, a four-column weapon atlas with 38 × 19 cells and a comparison image. Use an output folder separate from the unarmed presets. Existing files of the same names will be replaced.

```sh
godot --headless --path . --script res://tools/export_loadouts.gd -- ../Skydive-loadouts
```

Each wearable is painted at runtime by [forge.gd](../scripts/forge.gd). Change `helmet`, `chest`, `pack` or `boots` to add new hardware. Use the [exporter](../tools/export_loadouts.gd) to compare your designs on the same survivors.

### Export faction and infected equipment

![Three faction members, three infected and Cinderhorn with their weapons and equipment slots](images/encounters.png)

The [encounter exporter](../tools/export_encounters.gd) uses the compact sheet layout and gameplay loot rolls. It writes seven transparent 120 × 320 sheets, the comparison board and `manifest.json` with every item's name, slot, maker, element, mod or fitting, rarity, level and six-value record. Choose a separate output directory. Running it again replaces matching files.

```sh
godot --headless --path . --script res://tools/export_encounters.gd -- ../Skydive-encounters
```

Change `IDS` or `SEED` in the exporter for another set. Front, right and back views share a row. Cinderhorn uses its own skull and antlers beneath the equipment layers.

## Add your own parts

1. Inspect [the 480 × 480 source atlas](../art/survivors.png) and [the cell map](../scripts/cels.gd). Each part starts at its listed pixel origin and spans three 40 × 40 views. Leave the rest transparent.
2. For a replacement, paint over an existing strip at the same coordinates. Use exact source colors for dyeable pixels. The twenty entries in `DYES` form five four-color ramps for skin, hair, coat, trim and pack. Other colors remain fixed. Keep hard edges and avoid smoothing.
3. For a permanent addition, edit [the pattern generator](../tools/paint.mjs). Append a new part or extend the appropriate loop. With Node.js 24, `node tools/paint.mjs` rebuilds both the PNG and the map. Regeneration overwrites direct edits to either file. Playing the game and exporting sheets require only Godot.
4. Append the label to [looks.gd](../scripts/looks.gd), preserve existing numeric IDs, then check the layer order in [sprites.gd](../scripts/sprites.gd). Review the idle, blink, stride and downed rows before shipping. Reimport in Godot after changing the PNG.
5. Test a mix of hair, hats and packs in all cameras, save and reload the look, then verify a second player sees the same selection over [loopback](MULTIPLAYER.md#same-computer).

The renderer caches up to 80 player sheets and 128 equipped actor sheets. Each local game builds its own textures from its installed artwork. Use the same project revision on all peers so that cosmetic IDs and art agree.
