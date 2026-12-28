# Skydive

A pixel-art zombie survival game for **1–4 players** in **Godot 4.4.1**. Search six cabins for three fuses, restore the radio and survive the 45-second rescue countdown. Or find an old truck, get fuel from the camps and drive out. If the squad wants better gear first, light a campfire beacon and take on Cinderhorn.

**[Play in your browser](https://skydive.jca2016satx.workers.dev)** · **[itch.io](https://cptnope.itch.io/skydive)** · [Donate](https://cptnope.itch.io/skydive/donate) · [Search the handbook](https://cptnope.github.io/Skydive/) · [Player guide](docs/PLAYING.md) · [Co-op setup](docs/MULTIPLAYER.md) · [Roadmap](ROADMAP.md) · [Changes](CHANGELOG.md)

![Skydive’s radio lookout at sunset, with the solo and co-op menus](docs/images/title.png)

## Beat today's map

The [daily challenge](docs/PLAYING.md#daily-challenge) gives everyone the same district until midnight UTC. Escape faster than the others and post your time under a preset name.

![The daily challenge page with the day's ten best results](docs/images/daily.png)

## Download it

**[Get Skydive for Windows, Linux or macOS on itch.io](https://cptnope.itch.io/skydive)**. Unzip it and run it. Nothing to install. The downloads are not signed, so [Windows and macOS ask you to confirm the first time](docs/SETUP.md#download-and-play). Play with friends in the browser version through the same room codes.

**Playing on a phone?** Hold it sideways. In **Settings**, leave **Graphics** on **Auto** or pick **Fast** for a steadier first-person view. Turn on **Show FPS** to see the active mode. [Touch controls and performance](docs/PLAYING.md#phones-and-tablets)

## Play from source

1. [Get the source ZIP](https://github.com/CptNope/Skydive/archive/refs/heads/main.zip) and extract it, or clone [CptNope/Skydive](https://github.com/CptNope/Skydive).
2. In the Godot 4.4.1 Project Manager, import `project.godot` from the extracted folder. Wait for the textures and sound files to finish importing.
3. Press **F5 in the editor** to run the main scene, then choose **Play Solo**. For a second player on this computer, follow the [loopback instructions](docs/MULTIPLAYER.md#same-computer).

The project uses GDScript and the Compatibility renderer. It needs no game plugins. The Windows launcher `Play Skydive.cmd` can use an existing Godot executable. See [setup and troubleshooting](docs/SETUP.md) for paths and commands. GitHub Pages hosts the handbook. The [browser version](docs/ONLINE.md) runs on Cloudflare.

## The first three decisions

- **What should I carry?** Open the purple case near the tower with **E**. Press **I** to preview weapons and wearables. Right-clicking a stored item scraps one copy immediately.
- **How should I fight?** Press **Tab** and combine a job, a passive trait and an active skill. Try Gunner, Quickdraw and Sentry. Press **F** to deploy the turret.
- **Should we leave or stay?** The gold markers lead to the fuses. Before activating the radio you can hunt, farm, trade or [defend a campfire](docs/PLAYING.md#campfire-defense). One living teammate inside the extraction ring after the countdown wins for everyone.

> **Solo runs autosave** every two minutes and when you leave. Press **F5 in the solo game window** to save to one of three named slots. Press **F9 on the title screen** to pick a run and resume. The host can save a co-op world and [reopen it with the same squad](docs/ONLINE.md#come-back-another-night). Opening a menu in co-op leaves the simulation running.

## Watch a settlement grow

Press **M** and click a faction or press **V** to watch its crew at work. Switch camps with the arrow keys and zoom with **Z**. Your survivor stays vulnerable. Press **Esc** to return.

![The Wardens reinforcing their cabin with a smithy, supplies and stone battlements](docs/images/fort.png)

[How settlements grow](docs/FIELDCRAFT.md#faction-settlements) covers harvesting, workshop recipes, equipment and rebuilding after a raid.

## Choose your friends

Trade with the Wardens and help at their camp, and they will run to your next beacon defense. Keep killing Raiders and a war party comes looking for you. Every faction [remembers how the squad treats it](docs/FIELDCRAFT.md#earn-or-lose-trust) and [posts jobs](docs/FIELDCRAFT.md#take-a-job) that pay in gear and trust. When a camp is robbed, [find out who did it](docs/FIELDCRAFT.md#solve-a-camp-attack) and decide who gets to know.

![Trust meters, moods and current prices on the District page](docs/images/standing.png)

## Watch NPCs gear up

A Warden can take a Brute's gun, put on its armor and leave the old pieces in the bag. Look for **SEARCHING**, then watch the gear change as each item name flashes above the character. [See which bags each faction searches](docs/FIELDCRAFT.md#npc-scavenging).

![A Warden equipping a Luna Sallet from a Brute's bag beside the radio](docs/images/scavenging.png)

## Loot their gear

See a Raider carrying a rare rifle? Once they fall, move to the bag and press **E** to take it all. Or press **Z**, compare the very same rifle with yours, then take it with **Enter** or leave it for a teammate. Infected carry recoverable equipment too. [How field loot works](docs/PLAYING.md#search-the-fallen).

![A Runner's four remaining items and a preview of the recovered Pine SMG](docs/images/field-loot.png)

## Wear your loot

Press **K** to see all five equipment slots. Open a purple cache or craft a helmet, chest piece, pack or boots at the workbench. Match each piece to your weapon's element for up to 8% extra gun damage. See [equipped gear and refitting](docs/ARMORY.md#equipped-gear).

![Front and back views of eight Skydive equipment sets with matching gun profiles](docs/images/loadouts.png)

## Design your survivor

Press **P** for the [Wardrobe](docs/SPRITES.md). Select **Outfit → Job Uniform** to dress for your role, or choose one of nine illustrated costumes. For a custom survivor, press **R** to browse twelve modular looks and edit hair, clothing and dyes. Save three favorites with **Shift + F1–F3** or export a transparent sprite sheet with **F10**. The squad sees your selections in co-op.

Press **V** inside the Wardrobe to preview walking, running, shooting, reloading, melee, falling and idle poses. **Shift + F10** exports your entire equipped [action sheet](docs/SPRITES.md#action-sheets) with 144 frames. Use the same game revision for everyone in co-op.

![Six examples from the action sheets](docs/images/motion.png)

### Wildlife and fieldwork

Watch for a raised hoof before a deer bolts. A boar can turn and charge. Crews swing axes and picks, carry supplies and hammer out upgrades. Growers water their plots and lift the harvest. The tools follow your hands in first person, too.

Press **P** then **V** to cycle through combat and work. **Ctrl + F10** exports your outfit in all nine [work animations](docs/SPRITES.md#wildlife-and-fieldwork), including both crew hauling poses.

![Deer and boar alongside nine crew activities](docs/images/fieldwork.png)

![Dawn lineup with nine survivor costumes, three factions, three infected and Cinderhorn](docs/images/dawn.png)

## Rivers and irrigation

Press **B**, select **7** and drag a channel beside a garden. Release, then tap an existing channel with **7** to start a spring. The next tap switches to flood flow and another shuts it off. Place **8** across the channel for a dam or **3** for a sluice. Use **3** on the sluice to open or close it.

![A spring feeding three garden beds upstream of a closed sluice](docs/images/river.png)

A blue drop means **50% faster growth**. Orange means the roots are waterlogged and growth is halved. Read [rivers, dams and irrigation](docs/FIELDCRAFT.md#rivers-dams-and-irrigation) for bridges, drainage and flood control. Use the same revision for everyone in co-op.

## The living district

Gusts sweep through three kinds of fir and the grass beneath them. Rain hits connected ponds, sparks lift from campfires and corn and sage grow through twelve stages. Buildings, scenery and supplies scatter into pieces when destroyed. **L** switches off ambient motion, glow and flying debris. You can still see when a crop is ready.

![Animated scenery preview with firs, a pond, fire, crops and collapsing structures](docs/images/environment.png)

See the [environment sheets and animation guide](docs/SPRITES.md#environment-animation) for timing and regeneration.

## Four views of one district

Press **V** to change your camera without affecting teammates. All views share the same horizontal combat and collision rules. Construction temporarily uses overhead placement.

| Overhead | Isometric |
| --- | --- |
| ![Overhead view of the tower and nearby zombies](docs/images/overhead.png) | ![Isometric view of the tower in the autumn forest](docs/images/isometric.png) |
| **First person** | **Third person** |
| ![First-person view of the infected at sunrise](docs/images/first-person.png) | ![Third-person view facing a group of armed infected](docs/images/third-person.png) |

Press **V** until **FIRST PERSON** appears. Watch the pine tips bend as a storm arrives, follow the current around your dam or walk up to a cabin to inspect the shutters and shingle work. The [scenery guide](docs/SPRITES.md#first-person-scenery) covers the art and animation.

![Campfire and a channel outside a timber cabin](docs/images/valley.png)

Press **F4** during play for a closer overhead, isometric or third-person view. Press it again to return to the wide frame. The [camera and sprite guide](docs/SPRITES.md#survivors-and-scenery) explains how outfits, weapons and movement fit together.

| Overhead | Isometric |
| --- | --- |
| ![Close overhead combat at a forest crossing](docs/images/vista-overhead.png) | ![Isometric view of the settlement](docs/images/vista-iso.png) |

![Third-person survivor carrying a carbine by the spring](docs/images/vista-trail.png)

## Keep your boat afloat

![Fire and spray on a damaged skiff alongside a hostile raft](docs/images/deck-fire.png)

Watch hull strength and water aboard. Open **J**, then press **D** to douse and bail or **R** to patch with wood. Close alongside a hostile craft and use **G** in the panel to board. Hit an attacker with melee to repel them. When the hull goes under, return with **J** then **S** for the cargo and finally the frame. [Deck combat and salvage](docs/PLAYING.md#damage-control-and-boarding) covers the risks.

## Take the helm

![A player carrying a Warden and a crate across a flooded valley](docs/images/player-skiff.png)

Press **J** for the boatyard and a bearing to water. At the bank, build a log raft for three wood or a skiff for six wood and two scrap. Close the panel and steer with **WASD**. Cast with **Y** and press it again on the bite.

Carry loot, bring a downed teammate ashore or fight hostile factions from the deck. Player duels require both captains to raise the red flag. See [boat controls](docs/PLAYING.md#take-the-helm) and [equipment and cargo](docs/FIELDCRAFT.md#outfitting-your-boat).

## Rescue on the floodplain

![Two Wardens returning to shore in a rescue boat](docs/images/boat-rescue.png)

A surge can carry survivors, infected, animals and loot downstream. Fast water can knock out a timber wall or tear down a cabin. Watch a camp with **M**, then **V**. If a pilot can reach the bank, the crew can [build a boat or raft](docs/FIELDCRAFT.md#boats-and-rafts) to bring people and supplies ashore.

## When a dam breaks

![A Warden reaches a stranded teammate as a surge enters the outpost](docs/images/breach.png)

A sustained difference in water level can crack a dam. When it fails, the stored water rushes toward the low side. Press **M**, then **V** to follow the evacuation. Watch a rescuer reach a stranded teammate, then see the crew [rebuild the dam and reinforce the bank](docs/FIELDCRAFT.md#dam-failure-and-levees).

## Saving water for a dry day

![A Warden outpost releasing stored water through one sluice while the river gate stays closed](docs/images/sluices.png)

Watch a settlement with **M**, then **V**. After a harvest, workers can dig a [side reservoir](docs/FIELDCRAFT.md#dams-and-reservoirs), build a dam and fit sluices. When the river rises, a crew member heads for the inlet. During a drought, watch the pond level fall as stored water reaches the field. You can take the controls yourself for 30 seconds.

## From river to field

![A Warden canal bends around a dam, runs under a road bridge and reaches the farm](docs/images/canals.png)

Press **M**, then **V** to watch a faction work. At an outpost, crews can build a well and rain barrel, plant a field and [dig a canal](docs/FIELDCRAFT.md#faction-irrigation) to a river or lake. The same water that speeds up crops can fill buckets in a fire. Try closing a sluice and watch the field supply change.

## Water for the fire line

![Wardens passing water from a well to the fire](docs/images/waterline.png)

Wardens, Growers and Raiders draw from streams, lakes, wells and rain barrels. A lone worker carries the water. A team passes buckets along the route and can have two or more moving at once. Open **B**, then choose **-** for a well or **=** for a rain barrel. See [water supplies](docs/FIELDCRAFT.md#water-supplies).

## The bucket brigade

![A Warden throws water onto a burning wall](docs/images/brigade.png)

Watch deer and boar bolt from the flames. Wardens, Growers and Raiders drop their work, divide up the fires and defend their camps. Afterward you can watch crews haul fresh materials, put the walls back up and replant burned beds. Read [how fire crews work](docs/PLAYING.md#the-bucket-brigade).

## Hold the fire line

![Wildfire spreading into a timber cabin at dusk](docs/images/wildfire.png)

Watch the wind before firing Ember rounds near your settlement. A grass fire can reach the trees and then the roof. Dig a trench, put up a stone wall or use Frost to put the flames out. See the [wildfire guide](docs/PLAYING.md#wildfire).

## Survive the storm

![Winter settling over the riverside camp](docs/images/winter.png)

Use fog to slip past infected, catch rain in dug channels and lay plank floors to cross deep snow. When lightning marks the ground, move out of the ring before the countdown ends. See the [weather guide](docs/PLAYING.md#weather-and-lightning).

## Find your way home after dark

![Firelight on the riverbank in isometric view](docs/images/firelight.png)

At sunset, watch the shadows stretch across the valley. In a storm, follow the pools of light from cabin windows and campfires. Your shoulder torch comes on at dusk in all four cameras. Press **H** to switch it yourself or **Shift+H** to return to automatic lighting. Use **L** for reduced effects.

## Come back to your settlement

Each slot shows the run's name, seed, play time, level and objective before you load it. Every save is checked before it replaces the last one, and the previous copy stays beside it. [How saves and recovery work](docs/SETUP.md#saves-and-backups).

![The Load Run screen with an autosave and three slots](docs/images/saves.png)

## Find an answer

| I want to… | Start here |
| --- | --- |
| Launch, restore a save or diagnose a problem | [Setup and troubleshooting](docs/SETUP.md) |
| Look up a key, revive a teammate or beat Cinderhorn | [Player guide and controls](docs/PLAYING.md) |
| Compare classes, weapon parts or damage | [Loadouts and armory](docs/ARMORY.md) |
| Find materials, build a shelter or grow food | [Fieldcraft and trading](docs/FIELDCRAFT.md) |
| Play online with a room code | [Play online](docs/ONLINE.md) |
| Host a session or reconnect | [Multiplayer](docs/MULTIPLAYER.md) |
| Understand weather, sound effects or asset sources | [Sound and art](docs/MEDIA.md) |
| Trace simulation, networking and save data | [Developer guide](docs/ARCHITECTURE.md) |
| Reproduce a bug or check a change | [Test plan](docs/TESTING.md) · [Contributing](CONTRIBUTING.md) |
| See what works today and what might come next | [Changelog](CHANGELOG.md) · [Proposed roadmap](ROADMAP.md) |

## Support the game

Skydive is free. If you enjoy it, [a small donation on itch.io](https://cptnope.itch.io/skydive/donate) helps fund more games. Comments on [the itch.io page](https://cptnope.itch.io/skydive) and [bug reports](https://github.com/CptNope/Skydive/issues/new) help too. Made by [Jeremy Anderson](https://jeremyanderson.tech).

## Project status

This is a playable cooperative prototype. The host supports three clients over direct ENet connections. Four instances have been tested together on loopback for appearance sync. Online rooms have been tested with four instances through a local relay and with two browsers. Long sessions between distant players have not been verified. Boat duels are opt-in. There is no account service, public matchmaking or persistent multiplayer world.
