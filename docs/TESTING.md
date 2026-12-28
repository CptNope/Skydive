# Test plan

[Skydive](../README.md) / Verification

Back up any valued solo save before manual checks. Copies using the same Godot user directory share the same slots. The automated suites use temporary files and never open player saves. [The checks workflow](../.github/workflows/checks.yml) runs them on Linux and Windows for each pull request and each push to `main`.

## Mobile performance

After import, run `godot --headless --path . --script res://tools/check_performance.gd`. It checks Auto transitions, manual overrides, scene and light map sizes, first-person aim and incremental tree removal.

Serve an extracted web ZIP on loopback. Compare the same seed in landscape at 800 × 400 CSS pixels with device pixel ratio 2.5. The canvas should be 800 × 400. Start solo, tap VIEW twice, then walk and turn simultaneously. Compare median and 95th percentile frame times after startup. Test on hardware as well since software WebGL timing does not predict phone FPS.

Turn on **Show FPS**. Cycle through Graphics and check aim, markers, water and touch targets. The 3D world uses 640 × 360, 512 × 288 and 384 × 216 for High, Balanced and Fast. The light maps use 784, 392 and 245 pixels per side. Auto steps down after two one-second samples below 44 FPS and recovers after ten at 57 FPS or more. Confirm that pausing does not count as a slow sample and settings persist on reload.

For a second pass, repeat a turn near the bank of a lake and watch the shore, flow arrows and reflections. The water surface uses one instanced mesh for the local tiles. Dig and drain a channel and check that its tiles appear and disappear. Start a second seed to verify that the road layer on the minimap changes. Fire, loot and player markers should still update during a run.

The [motion check](../tools/check_motion.gd) compares all 2,304 frames with the original sheets and checks cached weapon placement. See [sprite maintenance](SPRITES.md) for the repacking commands.

## Shipwreck checks

Run `godot --headless --path . --script res://tools/check_wreck.gd` after import. The [wreck suite](../tools/check_wreck.gd) exercises dry and rainy fires, lightning, leaks, repair costs, cooldowns, passenger release, recovery of an intact gear bag, mutual consent, repelling a boarder, disconnection, crew repairs, rival interceptions, a captured tow sinking again and rejection of duplicate wreck loot.

For a loopback check, place both hulls on the same channel. Use the guest helm to douse, patch, raise the flag and board the consenting host. Compare the two holds after the timer expires. Sink the loaded host hull and salvage its cargo from the guest, then strip the frame. Both clients should agree on the final material counts and the removal of the wreck.

## Player boat checks

Run `godot --headless --path . --script res://tools/check_helm.gd` after import. The [helm checks](../tools/check_helm.gd) cover a generated lake and a fixed-depth course, material charges, dam collisions, channel passage, reboarding, fishing windows, cargo identity, save validation, both passenger types, reconnects, mutual PvP consent and hostile NPC damage.

For a manual loopback check, host and join on 127.0.0.1. Build on opposite banks, paint the guest hull and change its rig. Confirm both displays agree. Fire with just the host flag raised, then with both raised. Only the second volley should hurt the guest. Lower both flags and ferry a bag to shore. Save and reload to check the restored hold and lowered flags.

## Rescue craft and current tests

Run `godot --headless --path . --script res://tools/check_fleet.gd` after import. The [fleet checks](../tools/check_fleet.gd) use still water as a control, then test drift, a fuse, a gear bag, building impacts, blocked movement, both craft budgets, boarding, save recovery, invalid routes, declining pickup and loss of a pilot. The fixed-depth drill isolates the cargo count. A separate live spring test pushes the passenger away and floods the launch point.

On loopback compare stock, pilot, passenger, craft position, crate type, bag ID and the recovered count. Check the same trip in camp watch, overhead, isometric, first person and third person.

## Dam failure and evacuation

Run `godot --headless --path . --script res://tools/check_flood.gd` after import. The [flood regression](../tools/check_flood.gd) compares balanced and sustained loads, measures water volume, blocks a surge with a bank, checks construction costs and tracks actual workers through an evacuation. It saves an active wave and a rescue, removes an escort in a separate run, then tests a second breach against crew-built levees.

On loopback compare the dam tile, wave direction and reach, depth grid, rescue partner IDs, camp stock, levee coordinates and repair state. The guest should see the same actors reach shelter as the host.

## Reservoir operations

Run `godot --headless --path . --script res://tools/check_reservoir.gd` after import. The [reservoir checks](../tools/check_reservoir.gd) follow workers through wet and dry cycles, check construction bills, save a gate operator mid-task, reject malformed pond coordinates and confirm a player override. A second district tests inland rain collection, an empty spring in drought and conservation on release.

On loopback compare gate positions, pond depths, water grid, harvests, stock and weather at both ends. Confirm a closing gate leaves the farm side below flood level and a drought release reduces the reserve.

## Faction canals

Run `godot --headless --path . --script res://tools/check_irrigation.gd` after import. The [irrigation regression](../tools/check_irrigation.gd) runs workers in a river district and a dry one. It checks stock use, a road crossing, a protected plot and dam, save recovery, malformed routes, harvests, reserve policy and firefighting. The flow check empties the grid and runs only the hydraulic solver so rain and buckets cannot hide a broken connection.

For loopback, compare the host and guest water grids, well and barrel levels, worker actions, route length and harvest count while the camp develops.

## Water relay

Run `godot --headless --path . --script res://tools/check_relay.gd` after import. The [relay checks](../tools/check_relay.gd) cover finite draws, a solo trip, a three-person pass, two simultaneous buckets, a mid-transfer reload, worker loss, destroyed supplies, rain capture, construction costs and natural water. The channel tests use a dry district to isolate their water budget.

On loopback, track the source count, carrier, next receiver, splash and wall health. Stock should fall once when filling completes. It should stay constant through both passes. Cover the source, drain the channel or dismantle the well before the scoop and check that the crew cannot throw a free bucket.

## The bucket brigade

Run `godot --headless --path . --script res://tools/check_brigade.gd` after import. The [response checks](../tools/check_brigade.gd) cover animal flight around a barrier, coordinated throws, interruption and cargo, all factions, save and reload, material gathering, replacement of four sites, client collision and occupied foundations.

1. In a local session, ignite timber near a crew. Check approach, **DOUSING**, arc and impact in each camera. Repeat with effects reduced.
2. Let an unattended structure burn through. Put a bag on the foundation and verify the crew leaves it alone. A faction can move its own blocked site after 20 seconds.
3. Connect a guest on loopback. Compare crew targets, splash, stock, wall health and collision on both peers. Reload a save taken during a throw and another after a collapse.

## Wildfire

Run `godot --headless --path . --script res://tools/check_fire.gd` for wind direction, ignition, rain, suppression, damage, firebreaks, collapsed structures, old and new state handling and the fire budget.

1. Shoot a fir with Ember. Cycle the four views. Verify the flames lean with the wind, orange minimap dots follow the fire and burned ground stays dark.
2. Check fire against a timber wall, a stone wall and a bridge. After the bridge burns, verify that water still moves through the trench.
3. Put a fire out with a melee sweep or a Frost round. During a storm, watch fire shrink while the contained campfire stays lit. Toggle **L** and check that active fire remains visible.
4. On loopback compare the host and guest fire positions, health, ash and collapsed structures. Save during a burn and reload. Verify that damaged buildings retain their health and remaining fire duration.

## Weather and lightning

Run `godot --headless --path . --script res://tools/check_weather.gd` to exercise weather timing, snow traction, fog range, precipitation, saved warnings, network snapshots and single-hit damage.

1. In each camera, watch the minimap label and look for drifting fog, rain rings on water, a warning circle before lightning and a snowy landscape at dawn.
2. Walk across snow, switch cameras and check that the prints stay on the ground and fade. Compare speed on planks. Watch a channel collect water during thaw.
3. On loopback, compare the host and guest strike center. Leave one survivor inside the ring and move the other clear. Check the damaged survivor on both screens. Repeat with reduced effects and verify the countdown stays visible without a flash.

## Light and shadow

Run `godot --headless --path . --script res://tools/check_lighting.gd` for the light budget, weather, terrain blockers, flame frames and shot decay. Use a graphical build to check the shaders.

1. Stand between a cabin and a campfire at dusk. Cycle all four cameras with **V** and watch for the same warm pool on the ground. During rain, check the water and the softer shadows.
2. Walk behind a wall, open a gate, then destroy and replace the fire. Confirm that light stops at the wall, passes through the opening and disappears with the fire.
3. Equip an elemental weapon and fire. Check the color near your hands, the brief muzzle light and the fading impact. Use **L** twice to check reduced effects and recovery.
4. On loopback, switch the guest torch twice with **H**. Check the host view, then use **Shift+H** on the guest and verify the automatic schedule resumes without changing the host torch.

## World cameras

Run `godot --headless --path . --script res://tools/check_vista.gd` after import. It checks 360 survivor poses, wardrobe variations, live equipment changes, region sizes and the pose cache.

In a graphical run press **V** to visit all four views and **F4** to compare wide and close shots. Check the aim point, feet and map markers. Open the Wardrobe and switch between work and combat. Open Build and the camp observer to check their own scales. Test a dry channel, flood, bridge and reduced effects in overhead view. On loopback, change one player's camera and verify the other player's framing stays put while gear changes appear on both.

## First-person scenery

Run `godot --headless --path . --script res://tools/check_valley.gd` after import. The [scenery test](../tools/check_valley.gd) checks 459 sprite cells for empty frames, clipping and variation across rows. It also checks static materials, reduced motion, storm changes and the final sage stage.

Use a graphical build to check the shaders. Walk around a cabin, switch between cameras, remove a wall and revisit its footprint. Dig a channel, toggle a spring, place a bridge, dam the channel and drain it. Watch the exposed banks, flow direction and plot growth. Check **L** during a storm. On loopback, compare tree, crop and fire frames at the same simulation time and check that both machines agree on current direction.

## Close-up actors

After import, run `godot --headless --path . --script res://tools/check_near.gd`. The [close-up check](../tools/check_near.gd) covers the nine resources, 2,328 poses, image boundaries, changed equipment, frame reuse, the cache limit and the regular sprites.

In first person, approach from the front, side and rear. Watch a faction member harvest, fight and pick up a better item. Check the feet while backing away past eight tiles. On loopback, compare the same kit and action frame from the same direction. Verify the drops after the fall.

## First-person art

Run `godot --headless --path . --script res://tools/check_first_person.gd` after import. The [first-person checks](../tools/check_first_person.gd) compare all 64 frame and mod pairings, sample crosshair clearance, step through 120 action cells, change equipment, switch the infected detail layer and check both grass grids.

In a run, press **V** until first person appears. Check that the rear display clears the compact controls. Fire, reload, swing the blade, chop a tree and switch cameras while walking. Check frontal and side views of the infected, then switch back to overhead.

## Rivers and flood control

Run `godot --headless --path . --script res://tools/check_water.gd`. The [water checks](../tools/check_water.gd) exercise dry trenches, supply control, a breach, a blocked sluice, bridges, filling, crop rates, flooding, drainage, restoring an older pond, save continuation and snapshot size.

On loopback, have the guest start a spring and operate a sluice in a channel dug by the host. Compare depth, direction and crop state on both machines. Save mid-flood and resume. Verify that a drag onto an existing channel does not cycle its spring. Repeat with screen effects disabled. Confirm that the simulated levels still change.

## Scenery and destruction

Run [the environment suite](../tools/check_environment.gd) after import. It checks nonempty frames, wind and storm changes, crop deadlines, shore adjacency, break timing, old saves and the debris limit. Water is checked in four quadrants, giving 1,820 sampled cells across 1,724 full frames.

In each camera, dig three connected tiles, start a spring and bridge the center. Check that water flows across the join, foam stays along the outside and removing the bridge uncovers water. Place a fire beside a planted garden. Toggle **L** and verify that the plots continue to ripen. Break a wall, fir and cabin during a loopback session. Compare the original sprite and fragment frame at matching host timestamps. Check that a partial hit leaves the object intact and that a save made during a collapse contains no flying debris.

## Wildlife and fieldwork

Run `godot --headless --path . --script res://tools/check_fieldwork.gd`. The [suite](../tools/check_fieldwork.gd) checks accepted and rejected actions, crew jobs and hauling, animal reactions, death without equipment bags, all 384 animal frames and the equipped and first-person rendering paths. Use the [sheet exporter](SPRITES.md#wildlife-and-fieldwork) to check all 26 looks.

On loopback compare the visible action, frame and facing at the same host timestamp. Include a crew search, loaded return trip, deer escape and boar charge. In solo, open the Workbench, preview a seed recipe, plant, close the menu and check that the world animation completes. Inspect tool contact at each camera angle.

## Character motion

[The motion checks](../tools/check_motion.gd) verify the 16 body atlases, all eight weapons with all eight attachments, player actions, revival, loot timing and the bounded fall queue. Run the [full exporter](SPRITES.md#export-all-28-looks) to check every equipped action sheet for empty cells, repeated poses within a clip and art touching the edge.

On loopback, compare the same action at the same simulation time. Test walk, sprint, firing, reload, a swing, a downed teammate and a defeated infected. Check the weapon, hand position, equipment and ground contact in each camera.

## Baseline

Record the commit, Godot version, OS, seed, camera, solo or multiplayer mode and expected result. Start with Godot 4.4.1 and seed `47310`. Repeat gameplay checks on a fresh seed before treating a layout-specific result as general.

```sh
godot --headless --path . --import
godot --path . -- --solo --seed=47310
```

Expect the central radio, one standing survivor, a three-fuse objective and a responsive HUD. Watch Godot Output for script errors, missing resources or failures to load sounds. Use the game's Quit option when checking audio teardown.

## Run every suite

```sh
GODOT=/path/to/godot bash tools/run_checks.sh
```

[The script](../tools/run_checks.sh) imports the project, runs all registered suites and fails on a script error even if Godot exits normally. On Windows use Git Bash and the console executable.

## Save regression

```sh
godot --headless --path . --script res://tools/check_saves.gd
```

[The save checks](../tools/check_saves.gd) load two files written by [the first public prototype and the faction construction revision](../tools/fixtures), both during a Cinderhorn fight. They compare supplies, stored guns, structures and collision, then upgrade each file and confirm that the reloaded copy plays on identically. They cut a write short at more than 200 points, stop between the two renames, flip bits in a finished slot and reject invalid data. They save a squad with one guest present and one away, play on alone and return a guest. They also save 15,000 guns, validate every tick of two five-minute runs and drive the menus with key events.

## District regression

```sh
godot --headless --path . --script res://tools/check_runs.gd -- 200 10000
```

[The district checks](../tools/check_runs.gd) generate seed 47310 and 200 more, starting at 10000. Any district with a missing or unreachable fuse is reported with its seed. A shielded test survivor then walks three districts with normal controls, collects the fuses, starts the radio, waits outside the ring and returns to be extracted.

## Faction regression

```sh
godot --headless --path . --script res://tools/check_factions.gd
```

[The faction checks](../tools/check_factions.gd) cover prices at each mood, theft, vandalism, false blame and forgiveness. They confirm who shoots at whom at peace and at war, wait for allied Wardens to reach a beacon and time a war party across the map.

## Contract regression

```sh
godot --headless --path . --script res://tools/check_contracts.gd
```

[The contract checks](../tools/check_contracts.gd) cover posting, deliveries by two players, what counts as a kill or a theft, squad pay at each level of trust, saves from before jobs existed and twenty minutes in a working district.

## Case regression

```sh
godot --headless --path . --script res://tools/check_cases.gd
```

[The case checks](../tools/check_cases.gd) confirm that motives match the state of the camps, stolen goods change hands and clues can be reached. They play out telling, silence and a cold trail, then run thirty minutes of feuds to see that no camp is ground down.

## Tip regression

```sh
godot --headless --path . --script res://tools/check_guide.gd
```

[The tip checks](../tools/check_guide.gd) play the opening of a run and confirm that each tip appears when it matters, leaves when followed and stays hidden in menus, while downed and when turned off.

## Control regression

```sh
godot --headless --path . --script res://tools/check_controls.gd
```

[The control checks](../tools/check_controls.gd) press every controller button and touch control on the real game, in play, building and menus. They also confirm that switching devices releases whatever was held, and that every prompt has wording for each device. They change buttons through the settings screen, play with the new layout and check every prompt with the longest button names.

## Settings regression

```sh
godot --headless --path . --script res://tools/check_settings.gd
```

[The settings checks](../tools/check_settings.gd) change every option from the title, a paused run, a controller and touch. They swap keys, confirm that typing a room code is never remapped and reject a damaged settings file, judging keys and controller buttons separately.

## Large kit regression

```sh
godot --headless --path . --script res://tools/check_kit.gd
```

[The kit checks](../tools/check_kit.gd) press every button of the large field kit with a mouse and by touch, and confirm that the longest names fit.

## Menu regression

```sh
godot --headless --path . --script res://tools/check_menus.gd
```

[The menu checks](../tools/check_menus.gd) open more than 600 large screens across the menus and the field kit, with every input device, long names, full bags and each error message. Nothing may overlap or run off the screen, and each large menu must offer the same buttons as the normal one.

## Boss regression

```sh
godot --headless --path . --script res://tools/check_boss.gd
```

[The boss checks](../tools/check_boss.gd) confirm that each attack lands when promised, can be walked out of or dodged, stops at walls and hits each survivor once. They save in the middle of an attack and play six whole fights.

## Large play screen regression

```sh
godot --headless --path . --script res://tools/check_hud.gd
```

[The play screen checks](../tools/check_hud.gd) draw more than 400 large screens during a run, on every input device: extreme numbers, stacked announcements, every tip, a siege with the boss, all building tools and the longest key and button names. No text may overlap or leave the screen.

## Truck regression

```sh
godot --headless --path . --script res://tools/check_truck.gd
```

[The truck checks](../tools/check_truck.gd) place trucks and fuel in 200 districts and confirm that everything can be reached. They walk three whole escapes, try each way to get fuel, break the engine down, leave with squads near and far, and load saves from before there were trucks.

## Records regression

```sh
godot --headless --path . --script res://tools/check_records.gd
```

[The records checks](../tools/check_records.gd) compare results with earlier bests, finish the same run twice, reject damaged files and end real runs through the game, including one loaded from its autosave.

## Daily regression

```sh
godot --headless --path . --script res://tools/check_daily.gd
```

[The daily checks](../tools/check_daily.gd) build 420 days of maps and confirm that each can be finished and none repeats. They compare two players' starting worlds, results within a day, streaks, damaged files and the text to share, then play a daily through the menus. After changing `skydiveCopy` in `online/head.html`, try **Copy result** in a browser as well.

## Leaderboard regression

```sh
godot --headless --path . --script res://tools/check_board.gd
```

[The leaderboard checks](../tools/check_board.gd) build every preset name, keep the right try, feed the page damaged and late answers and press every button. They use no network. [The board checks](../online/check_board.mjs) and [the online checks](../tools/check_online.gd) cover [the service](ONLINE.md#test-it-locally).

## Opening regression

```sh
godot --headless --path . --script res://tools/check_start.gd
```

[The opening checks](../tools/check_start.gd) time every arrival in the first two minutes of 12 districts. They confirm that Raiders and boars hold back for a minute, fight back when attacked and call on neighbors, and count how often the fallen leave rounds for an empty gun, a full pack and a later run.

## Online regression

The [online guide](ONLINE.md#test-it-locally) lists the commands. The checks workflow builds the browser version and runs both online suites against a local Worker.

## Equipment regression

Run [the equipment checks](../tools/check_gear.gd) from the imported project root.

```sh
godot --headless --path . --script res://tools/check_gear.gd
```

The checks use a temporary save and exercise kept items, clearing out 15,000 guns, loadouts through 1,500 random swaps without losing an item, 1,200 upgrade previews against the real result, crafting, loot, storage, upgrades, legacy saves, damage links and 500 rendering cases. The pixel checks vary one item field at a time across the front, side and back strip. They do not exhaustively compare all possible combinations.

## Field loot regression

Run [the field loot checks](../tools/check_drops.gd) after importing the project.

```sh
godot --headless --path . --script res://tools/check_drops.gd
```

The test compares living equipment with dropped records, changes weapon and armor pixels, overlaps six bags with a fuse, saves a partly emptied bag, loads a legacy state and checks Cinderhorn's reward. It also simulates 500 bags, four players, stale claims and attempts from beyond reach.

For a live test, start a loopback host and guests at the same spot. Compare a living actor across windows. Search its bag on two guests and take the same row at once. Confirm only one inventory gains the item. Take the rest on the other guest and verify that the bag disappears for everyone. Check that **E** still handles ordinary supplies after leaving Field Loot.

## NPC scavenging regression

```sh
godot --headless --path . --script res://tools/check_scavenge.gd
```

[The test](../tools/check_scavenge.gd) gives a Brute five upgrades and sends each faction to the bag. It compares sprite pixels after every exchange, verifies the old gear stays behind and checks the upgraded death drop. It also covers two NPCs competing with a player, outdated requests, blocked paths, combat interruption, mid-search saves and older three-field bags.

In a four-instance loopback check, each window saw five changes to one Warden. One guest took the replaced gear. All four instances confirmed the Warden subsequently dropped the upgraded kit. To check presentation, approach a fresh bag with an idle friendly NPC nearby and cycle **V** while they search. Inspect the item name and glint in each camera.

## Settlement regression

```sh
godot --headless --path . --script res://tools/check_settlements.gd
```

[The settlement test](../tools/check_settlements.gd) simulates four minutes on seed 47310 with a protected test survivor. It checks delivery and construction progress, collision, routes to fuses, stock costs, all five equipment slots, active job saves, legacy camp defaults and rebuilding after workshop loss.

In the live game press **M**, choose a row, cycle through three camps, zoom, return to the map and exit to the previous camera. Verify the clock runs while watching and damage interrupts viewing. A four-instance accelerated loopback run checked all four stages on each peer, including collision and matching craft counts.

## Solo regression checklist

| Test | Actions | Pass condition |
| --- | --- | --- |
| Launch | Start from a clean source tree and enter solo play | All textures load, the survivor moves and the opening objective is visible. |
| Cameras | Press V through four modes, turn and fire. Enter and exit B from each. | Aim follows the chosen view. Construction uses overhead and restores the selected camera. |
| Loadout | Change all three character rows and use F. Switch skills during cooldown. | The selected effects apply. Switching skills does not grant another immediate activation. |
| Wardrobe | Press P, cycle each row, use R, shuffle, save and recall F1, then press F10. | Skin, colors and pack match in every angle. The exported transparent PNG measures 120 × 320. The job is unchanged. |
| Armory | Craft weapons, search by two terms, compare the selected gun, equip and scrap a spare. | Filtered rows match both terms. The old gun is stored and only one selected copy is scrapped. |
| Economy | Harvest a tree and a rock using tools. Place a bed, sow corn and collect it. | Direct yield is five wood and five stone. The bed halves the 25-second timer and harvesting returns seeds. |
| Terrain | Dig a channel, tap it to start a spring, bridge it, remove the bridge and fill the channel. Build and toggle a gate. | Collision changes in that order. The gate cannot close on an occupant. |
| Repair | Break a fuse with the tool and destroy the tower. Clear its footprint and use E nearby. | Tower and lost fuse can be repaired. The three-fuse route remains completable. |
| Rescue | Collect three fuses, start the radio, wait outside the ring and return after zero. | Timer reaching zero alone does not end the run. Entering the ring triggers Extracted. |
| Defeat | Let all survivors fall. Start another run. | Signal Lost appears. Restart clears the previous state. |

## Beacon and persistence

1. Place a fire. Press G beside it. Break the fire before victory. Confirm the event ends, the rescue remains available and a new defense is blocked for 40 seconds.
2. Start a second defense. Wait for wave three. Save with F5 while the boss is active. Return to the title screen, press F9, choose the run and confirm the same seed, structures, inventory, fire and boss return.
3. On separate attempts, take a shockwave without protection and dodge the same attack with Ctrl. A full unarmored hit costs 28 HP. A timed dodge avoids it.
4. Defeat the boss and compare inventory, ammo and scrap before and after. Repeat for three wins in a single run. The third reward should be Mythic.
5. For a large inventory regression, use a development fixture with many distinct rolls plus duplicate stacks. Check the last page, a zero-result search and a two-term search before and after save/load. Confirm the equipped weapon and count remain consistent.

## Two-instance loopback

Use [the loopback launch commands](MULTIPLAYER.md#command-line-method). Keep both instances on the same computer. No LAN listener is needed for these checks.

- [ ] Join and verify the seed, player markers and shared objectives.
- [ ] Move and shoot from the client. Switch its camera and mute audio. The host should see movement and shots while retaining its own view and mix.
- [ ] Craft a wearable on the guest. Tune it on the Gear page. Check the host sees the new color and that another player's gear is unchanged.
- [ ] Collect a single fuse. Both windows should show one counter increment and the case should disappear.
- [ ] Plant, destroy a hut and place a wall from different windows. Compare collision and the visible changes.
- [ ] Down one survivor and hold E with the other. Confirm revival, then verify that simultaneous defeat ends the run.
- [ ] Start a defense from the client, check both boss warnings and verify each connected player receives a reward.
- [ ] Complete extraction, restart as host and check both windows return to the same district. Disconnect the guest and confirm the host can continue.

## Audio and performance

Check each weapon frame, reload, melee, wildlife flight and zombie attack. Walk away from a fire and listen through a weather change. Compare each camera. Toggle F6, F7, F8 and L independently. Listen for repeated reports from one shot and abrupt loop seams.

For a stress check, record mob count, number of structures, frame time, encoded snapshot bytes and decoded bytes. Incomplete or oversized snapshots can leave a client behind. Compare against [the protocol limits](ARCHITECTURE.md#network-protocol).

## Coverage and open checks

Six suites run on every pull request. They do not cover rendering, sound or a live network session.

Development checks on the initial Windows build exercised 100 generated layouts for fuse reachability, three automated extractions, two-instance loopback, a save with more than 15,000 weapons, boss rewards and a captured game mix. These were development runs outside this repository. Fuse reachability, extraction and the large save now have repeatable versions above.

A later four-instance loopback exercise used four distinct outfits and a wave with more than 40 zombies. All instances received the same four appearances. The two-instance regression also checked extraction and restart.

A four-instance loopback check with 45 zombies verified that all three guests saw the same test actor's equipment before death. Each guest sent two take-all requests. All four instances agreed on a single recipient for the exact gun and wearables.

Still to verify systematically are full four-player missions, separate-machine LAN behavior, long sessions with dense building, power loss during a save on real hardware, other platforms and packaged exports. Report failures with the [reproduction outline](../CONTRIBUTING.md#report-a-bug).
