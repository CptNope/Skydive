# Changelog

[Skydive](README.md) / Project history

Entries describe the public source tree. The project has no numbered release associated with these entries.

## First-person frame timing and downloads

- Packed the standard character poses in small groups so a new encounter can load its animation without reading back a full sprite sheet. Exports omit the numbered source PNGs.
- Reused the minimap background, touch lettering and rotated gear. Kept markers live and invalidated scenery visibility after terrain changes.
- Combined nearby water tiles in one draw while preserving separate depth, current, shoreline and spring data.

## Mobile web performance

- Kept the browser canvas at layout resolution on high-density displays.
- Added Auto, High, Balanced and Fast graphics modes and an optional frame counter. Reduced the cost of lighting, scenery, weather and animated gear.
- Kept first-person sights and prompts aligned when the 3D resolution changes. Harvesting a tree now updates its own scenery without rebuilding the forest.

## Deck fights and shipwrecks

- Added separate raft and skiff durability, leaks, water weight, deck fires, rain cooling and sinking.
- Added patching and bailing, timed boarding, melee defense and theft of a single load. Player duels still require two red flags.
- Added persistent wrecks, cargo recovery, salvage crews, resource-funded NPC repairs and raids on rival boats.
- Added animated damage and wreck sprites, first-person bow effects and [simulation checks](tools/check_wreck.gd).

## At the helm

- Built a player boatyard with two hulls, five paint choices, five rigs and pixel art for all four views.
- Added timed fishing, transferable deck cargo, water rescues, faction firefights and mutual red-flag duels.
- Expanded the natural pool in new districts where the terrain permits. Existing saves retain their own riverbeds.
- Added host validation, persistent boats and a [boating regression](tools/check_helm.gd).

## Flood currents and rescue craft

- Moving water pushes players, faction members, wildlife, zombies, gear bags and loose supplies. A breach can destroy structures in its path. Prolonged inundation damages buildings along the bank.
- NPCs can build and reuse rafts or boats, take passengers to shore and recover cargo. A rising river can force the pilot to change landings.
- Camp watch follows the boat and shows supplies recovered. Hand-drawn pixel layers put the crew between the sides of the hull in all four camera views.
- Active trips, passengers and cargo travel in saves and host snapshots.

## Flash floods and rescues

- Dams and levees take pressure damage. A breach releases existing water in a directional surge. Damage bars and spray show the failure in the world.
- Nearby factions can patch banks, rebuild breached dams and spend stone on up to three levee sections. Roads and escape routes stay clear.
- Residents evacuate flooded camps. A reachable teammate can escort a stranded survivor to shelter. Camp watch counts successful rescues, levees and pending repairs.
- Saves keep active surges, emergency duties and construction plans.

## Dams and droughts

- Established farms can excavate side ponds, build banks and fit working sluices. Operators walk to gates and recheck levels before acting.
- Storms raise natural headwaters. Droughts pause their recharge and increase evaporation. Dams help retain stored water.
- Camp watch shows the reserve in usable pails and both gate positions. A player can override automatic control for 30 seconds.
- World saves retain the pond layout, gate ownership and unfinished work. Older fields can expand after loading.

## Faction irrigation

- Wardens, Growers and Raiders can spend their stores on a field well, rain barrel, stone-lined basin and canal. Workers travel to each job, bridge roads and harvest their crop.
- Camps without a waterway can draw surplus buckets for crops. They reserve the last two in each field store for fires.
- The live camp view reports moisture, water, canal length and harvests. Saves keep the unfinished route. Older camps can survey a field after loading.

## Water for the fire line

- Added finite water supplies, spring-fed streams and pools in new districts, and two destructible construction tools.
- Fire crews find a reachable bank, fill real buckets and pass them between adjacent workers. Saved games retain the water, the route and the person holding each bucket.
- Added separate scoop, carry, pass and receive poses, reserve indicators and multiplayer checks for firefighting.

## The bucket brigade

- Added wind-aware escape routes for deer and boar, including boar in mid-charge.
- Added coordinated firefighting for all three factions, with an eight-frame throw, falling water and impact spray in all four cameras.
- Crews repair damaged structures, replace burned buildings and replant lost crops using camp stock. Saved games retain unfinished work.
- Restored cabins update guest collision and navigation. Blocked camp sites can move to spare ground without consuming dropped gear.

## Wildfire

- Added wind-driven fire across grass, crops, trees, cabins and wooden structures. Burning structures lose health. Their collapse changes paths and can reopen waterways.
- Dry lightning, Ember, Blast and electrical sparks on wood can ignite fuel. Storms, floods, Frost shots and close melee swings can put fires out.
- Added 96 flame and smoke frames, firelight, crackling, map markers and scorched terrain across all four views. Active fire and spent fuel persist in saves and multiplayer snapshots.

## Weather and lightning

- Added drifting fog, showers, thunderstorms, snow accumulation and thaw to all four cameras. Trees, rocks, brush, roofs and ground now change with the weather. Footprints fade in fresh snow.
- Rain and meltwater replenish dug channels and help dry crops grow. Dense fog limits ordinary infected pursuit. Deep snow slows players and infected on exposed terrain.
- The host marks lightning strikes before impact. Thunder follows the flash, with a longer delay farther away. Reduced effects keep the danger ring and countdown visible.

## Light and shadow

- Added moving sun and moon shadows, rain-softened contrast, warm windows and reflections on water across all four cameras.
- Campfires, gate torches and carried flames light nearby ground, structures and characters. Shots briefly illuminate the muzzle and impact, matching the weapon element.
- Added automatic shoulder torches with multiplayer controls. Use **H** to switch yours and **Shift+H** to restore automatic mode.

## Survivors and scenery

- Overhead, isometric and third-person play now share the detailed actor art, weapon fittings, vegetation and water animation. Press **F4** to toggle close framing in these three cameras.
- The playable survivor has front, profile and back poses for combat, movement and work. The Wardrobe and workbench use the same detailed poses.
- Overhead cabins, towers, workshops and supplies have dedicated sprites. Faction flags move with the wind. The shared current shader reads the simulation in every view.

## First-person scenery

- Pines, wildflowers, corn, sage and campfires respond to the existing weather and growth clocks. Look for mushrooms and moss near the roots.
- Cabins have pitched roofs and textured walls. The lookout, truck, construction pieces, rubble, supply pickups and dropped packs have new art.
- Ground tiles use 128 pixels per map cell in first person. Foam, moving streaks and spring rings follow the water simulation. Camera changes preserve the map, saved games and network state.

## Close encounters

- Wardens, Growers, Raiders, Walkers, Runners, Brutes, Cinderhorn, deer and boars have new close-up art in first person. All nine have front, profile and rear poses.
- Live equipment follows the shoulders, hands and boots. Facial expressions, claws, jaws, scarves, ears and tails animate with the existing action clock.
- The [close-up sprite guide](docs/SPRITES.md#close-encounters) explains how to rebuild the art and export all 2,040 poses.

## First-person sprites

- All eight weapon families have new first-person pixel art. Your maker, mod, element and rarity change the hardware. The support glove and cuff reflect your character and chest piece.
- Reloads move a separate hand, shells or a magazine. Firing adds recoil, muzzle flashes and ejected brass on supported weapons. Melee and fieldwork use the new glove.
- Infected have sharper eyes and attack expressions in first person. Wind bends finer grass below the sightline. The compact control hint moves clear of the receiver.
- See [first-person sprites](docs/SPRITES.md#first-person-sprites) for the exporter and frame layout.

## Daily leaderboard

- **Daily challenge** now opens a page with the day's top ten, your place and yesterday's board. The last screen of a daily leads there too.
- Results are only posted when you choose **Post My Result**. You appear under a preset name such as Frosty Owl. Nobody can type one.
- The board refuses results that could not have happened, but it trusts players' own games and cannot catch every cheat. See [how it works](docs/ONLINE.md#the-daily-leaderboard).
- The daily still works offline. A run that starts offline cannot be posted.

## Windows, Linux and macOS downloads

- [Downloads for all three systems](https://cptnope.itch.io/skydive) sit beside the browser version on itch.io. No Godot install is needed. Desktop and browser players can share online rooms.
- Press **F11** or **Alt + Enter** for full screen. The game remembers your choice.
- [One script](tools/build_desktop.sh) builds all three from Linux. [A workflow](.github/workflows/desktop.yml) starts each download on its own system before it ships. See [setup](docs/SETUP.md#download-and-play).

## Rivers and irrigation

- Water travels between tiles, backs up at barriers, spreads over low ground and recedes after shutoff. The host saves and shares depth, flow, springs and the channels under dams.
- Tool 7 digs channels and cycles the spring setting. Tool 8 builds a bank on land or a dam in a channel. Tool 3 adds a working sluice.
- Shallow water and nearby channels help crops grow. Deep floodwater slows growth and movement. The district map and farm indicators show conditions.
- Existing ponds start with standing water. Activate a steady spring to keep a pond supplied. See [fieldcraft](docs/FIELDCRAFT.md#rivers-dams-and-irrigation).

## Environment animation

- [Eight new animation sheets](docs/SPRITES.md#environment-animation) bring wind, grass, flowing pond surfaces, shorelines, flames and growth to all four cameras.
- Destruction has 46 one-shot clips. The host shares the original object, position and time, so guests can see the same pieces after the object disappears.
- The screen effects toggle also controls ambient movement and debris. Crops keep their growth stage. Existing saves retain their original harvest times.

## Wildlife and fieldwork

- Deer and boar forage between routes, react to danger and fall when killed. Wildlife drops and rewards still resolve immediately.
- Players and faction members use animated tools to gather materials, plant, harvest, build, craft and search. Crews carry logs and stone back to camp.
- The Workbench previews the selected recipe's action during a solo pause. The Wardrobe previews nine new clips and exports them with **Ctrl + F10**.
- The [fieldwork exporter](docs/SPRITES.md#wildlife-and-fieldwork) checks 5,568 frames across 24 human outfits and both animals.

## Character animation

- [Action sheets](docs/SPRITES.md#action-sheets) add seven clips for every survivor outfit, faction member, infected type and Cinderhorn. Equipment follows the poses in all views.
- The Wardrobe can preview each action with **V** and export all three angles with **Shift + F10**. **F10** retains the compact export.
- Host timestamps synchronize combat. A brief fall animation keeps the final equipment visible after loot drops. First-person attacks and reloads have separate hand frames.
- The optional [armed infected rule](docs/SPRITES.md#optional-armed-infected) enables ranged attacks for ordinary infected in new non-daily worlds.

## Dawn artwork

- Choose a job uniform or nine illustrated costumes in the [Wardrobe](docs/SPRITES.md). Older modular looks and favorites keep their original IDs.
- New direction sheets cover all three factions, walkers, runners, brutes and Cinderhorn. Larger previews and spatial views use 80-pixel cells for illustrated actors.
- The new art covers all eight guns and twelve wearable forms, wildlife, loot, crops, the truck, faction camps, construction, terrain, the title screen and the mountain skyline.
- Export clean sheets in both sizes with [the Dawn exporter](tools/export_dawn.gd). Update all co-op peers before using the new outfit IDs.

## The daily challenge

- [Daily challenge](docs/PLAYING.md#daily-challenge) on the title screen: one map a day, the same for everyone. Try it as often as you like and keep your best result and your streak.
- **Copy result** on the last screen puts a short summary of any run on the clipboard, ready to paste.
- **Copy invite link** now works on itch.io, which blocks the usual way of copying.

## How did it go?

- The [last screen](docs/PLAYING.md#after-a-run) now shows how you got out, your time, kills, jobs, Cinderhorn wins, level and gun, with your personal best beside each.
- Records are kept on your device for solo and co-op runs. The title screen shows your runs, escapes and fastest time.
- A shot or key held as the run ends no longer presses a button.

## A second way out

- An old truck stands somewhere in the outer forest. [Fix it, fuel it and drive out](docs/PLAYING.md#escape-by-truck) instead of calling the radio rescue.
- Each camp holds one of the three fuel cans. Friends give theirs away, others sell it, and anyone can be robbed at the cost of trust.
- The engine needs 30 seconds and draws every zombie nearby. Stay with it and patch it with scrap.
- Runs saved earlier get a truck too.

## See an upgrade before you pay for it

- Tune, refit and upgrade now show [what you will get](docs/ARMORY.md#match-the-elements) before you spend anything: the next element, mod or tier, what it does and the change in damage and magazine size.
- The same preview appears for the three matching recipes at the Workbench.

## Saved loadouts

- Save up to three [loadouts](docs/ARMORY.md#save-a-loadout) on the first page of the field kit: job, trait, skill, gun and wearables. Switch between them in one press, or with **1**, **2** and **3** during play.
- Gear in a loadout cannot be scrapped, and stays part of it when you tune or upgrade it.
- They are saved with the run and work for guests in co-op.

## Keep your favorites, clear out the rest

- [Keep](docs/ARMORY.md#keep-and-clear-out) any stored item with **F**, or by clicking its lock. Kept items cannot be scrapped, and the mark stays through tuning, upgrades and saves.
- **G** scraps every spare item of your lowest quality at once. It asks first, and never touches kept, Relic or Mythic items.
- Both work with a mouse, controller and touch, and for guests in co-op.

## Large text while you play

- [Large text](docs/PLAYING.md#large-text-while-you-play) now covers the screen during a run: health, ammo, skill, goal, jobs, finds, campfire defense, building and the touch buttons.
- It shows what you need in the moment. The rest stays in the field kit and the pause menu.
- Two announcements at once are stacked instead of drawn over each other.

## Your own controller buttons

- [Change any controller button](docs/PLAYING.md#change-buttons), triggers included, from the settings screen and without touching the keyboard.
- Prompts, tips and the Field Guide show the buttons you chose.
- A trigger held while a page opens or closes must be pulled again, the same as every other button.

## A gentler first minute

- The [first minute](docs/PLAYING.md#the-first-minute) gives new players time to learn the controls. The first zombie appears after ten seconds and the others follow slowly, reaching the usual pace after a minute.
- Runners now wait 40 seconds and brutes wait 70.
- Raiders and boars leave you alone for the first minute unless you attack them.
- For the first three minutes, zombies you kill are likelier to leave rounds when you are running low.

## Cinderhorn learns to charge

- [Cinderhorn](docs/PLAYING.md#cinderhorn) has two new attacks: a charge down a marked lane and a cone of fire. Each has its own shape on the ground, sound and advice on screen.
- He now stands still while he winds up, attacks more often and has nearly twice the health.
- Dodge prompts show your own key after remapping.
- Leaving the page after a run has ended no longer asks for confirmation.

## Menus and a field kit you can read

- **Large text** now covers every menu, from the title and pause screens to saves, room codes and settings.
- It also covers the whole [field kit](docs/PLAYING.md#large-field-kit), with big buttons to equip, scrap, craft, tune and take. Phones and tablets start with it on.
- In the large kit, tapping a recipe or gun shows its cost and stats first instead of crafting or equipping at once.

## Settings

- A [settings screen](docs/PLAYING.md#settings) on the title and pause menus: volume, screen effects, aiming help and larger text. It works with every kind of input.
- Change the key for any action. Prompts and the Field Guide show your own keys.
- Volume and screen effects are now remembered between visits.

## Controllers and touch screens

- Play with [a controller](docs/PLAYING.md#controller): twin-stick aiming, building, menus and room codes, with matching prompts.
- Play on [a phone or tablet](docs/PLAYING.md#phones-and-tablets) in the browser with on-screen sticks and buttons.
- Prompts, tips and the Field Guide follow whichever device you used last. Keyboard and mouse are unchanged.

## Who hit the camp?

- Factions now rob each other when nobody is watching, for reasons that are true at the time: shortages, hunger, jealousy of your friends or greed.
- Examine clues around the camp to learn [who did it and why](docs/FIELDCRAFT.md#solve-a-camp-attack). Tell the victim for pay and trust, or let the attacker buy your silence.
- Victims hit back. Without the truth, they hit the wrong camp.

## Easier looting, safer rejoining

- **E** now takes everything from a dropped bag, and holding it sweeps up several. **Z** still opens one to pick single items. A new tip explains both.
- A brief network hiccup can no longer hand your survivor to a second copy of the game that joins with the same ID.

## Faction jobs

- Friendly and neutral factions [post jobs](docs/FIELDCRAFT.md#take-a-job): bring building materials, defend their camp, hunt, or steal for the Raiders. The District page lists them, and jobs in progress show during play.
- Everyone in the squad is paid in gear or supplies, and trust rises. Better trust means better gear.
- Wood and stone you deliver goes into the camp's stores and gets built with.
- The District page is tighter to make room. The radio log shows three lines.

## A guided first run

- New players get one tip at a time, when it matters: how to fire as the first zombie closes in, how to heal when badly hurt, where to take the fuses. Following a tip retires it.
- **Field Guide** on the title screen can hide the tips or replay them.
- The relay checks wait for each event instead of a fixed pause, so a slow build machine no longer fails them.

## Factions remember

- Wardens, Growers and Raiders now keep track of [how the squad treats them](docs/FIELDCRAFT.md#earn-or-lose-trust). Trades, camp defense, theft and attacks all count. The District page shows trust, mood and current prices.
- Allies give better prices and run to your beacon defense and the rescue. A vendetta sends war parties after you, with a warning.
- Raiders can be won over. At peace they stop shooting and sell guns.
- Taking a Grower's crop now costs trust, and the prompt says so.
- Worlds from earlier saves start with the usual moods.

## Saved co-op worlds

- The host can save a co-op world with F5 or from the squad menu. It keeps every survivor who joined, with their gear and level, including friends who already left.
- **Host a Saved World** reopens it online. The same invite code is used again when it is free, and returning friends continue as the same survivors.
- Solo runs can be opened to friends at any time with **Invite Friends**. If the online service is unavailable, the run carries on.
- Co-op worlds autosave like solo runs. A lost room keeps the squad's survivors for the next one.
- Saves that contain a squad do not open in earlier revisions. Solo saves are unchanged.

## itch.io release

- Skydive is on [itch.io](https://cptnope.itch.io/skydive), free with optional donations. Online rooms work between itch.io, the website and desktop copies.
- The browser build now starts on hosts that unpack the compressed engine file themselves.
- Added a [press kit](https://github.com/CptNope/Skydive/tree/main/docs/press).

## Return to the squad

- A guest who drops keeps their survivor. Rejoining the same run on the same computer or browser restores the character, inventory, level and equipment. [How it works](docs/ONLINE.md#drop-and-rejoin).
- The room code stays filled in after a lost connection, so one press reconnects.
- Added a Skydive loading screen. Update all players together.

## Online play

- Skydive runs [in the browser](https://skydive.jca2016satx.workers.dev). Solo, saves and all four cameras work there.
- Added [online rooms](docs/ONLINE.md) with five-letter codes and invite links for browser and desktop. LAN and loopback are unchanged.
- **T** now dodges as well as Ctrl. The browser uses T alone because Ctrl + W closes a tab.
- If an online room drops, the host keeps the run and continues solo. Quick taps from guests are no longer lost when two commands arrive together.
- Added [relay checks](online/check_relay.mjs) and a [four-game online test](tools/check_online.gd).

## Protected saves

- Added three named solo slots and an autosave. The [Load Run screen](docs/SETUP.md#saves-and-backups) shows the seed, play time, level and objective. Existing saves appear in slot 1.
- A save is written beside the slot, read back and only then swapped in. The previous copy stays as a backup and loads by itself if the slot is missing or damaged.
- The first F5 in a new run asks for a slot. Replacing a different run needs a second press. Leaving a solo run autosaves it.
- Added [save checks](tools/check_saves.gd) with files from two earlier revisions, [district checks](tools/check_runs.gd) and a workflow that runs all six suites on Linux and Windows. Saves from this revision do not open in earlier ones.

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
