# Wardrobe and sprite sheets

[Skydive](../README.md) / Character art

Press **P** in a run or choose **5 · Wardrobe** in the field kit. Changes appear immediately. The preview shows the front, right and back in motion. Your job, health, armor and carrying capacity stay the same. Solo pauses while you dress. In co-op, find cover first.

![The Wardrobe showing Nightshade in three directions, with editable colors and equipment](images/wardrobe.png)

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
| F10 | Write a transparent PNG with all 24 cels of the current look |
| P, Tab or Esc | Return to play |

Outfits travel with the solo save. An older save without appearance data gets the default outfit for its player slot. Co-op guests can bring a favorite into a new session by recalling it. Only the nine appearance choices are shared. Other players cannot access your favorites or exported files.

![Twelve survivor combinations, three NPC factions and three infected types](images/roster.png)

## How the parts fit

The nine rows offer 6 skin tones, 8 hairstyles, 8 hair dyes, 10 headwear settings, 6 outfits, 12 fabrics, 6 face or neck details, 8 accents and 6 pack settings. This gives **79,626,240 combinations of settings**. Some look alike. A helmet can hide hair, Auto can match a manually selected hat and the pack is easiest to see from behind.

The selected skin, fabric and accent also color the first-person hands and sleeves. The overhead view draws the aimed weapon separately. [Equipped gear](ARMORY.md#equipped-gear) layers over clothing. The spatial views show a carried gun and the complete wearable set. The first-person view includes the equipped armor cuff. NPC clothing uses faction palettes and variations tied to each resident. Cinderhorn, animals and sentries retain their own art.

## Export and reuse

**F10** saves a new `look-*.png` inside `user://`. In the Godot editor choose **Project → Open User Data Folder**. Favorites are stored beside the exports as `wardrobe1.cfg` through `wardrobe3.cfg`. Copy these files with your [save backups](SETUP.md#saves-and-backups) if you want to keep them.

Each PNG is **120 × 320** with no margins. Set a Sprite2D to three horizontal frames and eight vertical frames. Use nearest filtering. The three columns are front, right and back. Flip the right column horizontally for left. The standing foot anchor is (20, 37) in each 40 × 40 cell.

| Row, starting at zero | Pose | Frame numbers |
| --- | --- | --- |
| 0 | Standing | 0–2 |
| 1 | Breathing | 3–5 |
| 2 | Blink on visible faces | 6–8 |
| 3–6 | Four walking steps | 9–20 |
| 7 | Downed, lower the anchor to about y = 31 | 21–23 |

For a right-facing walk, loop frames 10, 13, 16 and 19 at nine frames per second. The in-game export includes the weapon, worn items, medkit pouch and ammunition indicators when present. To generate clean sheets for all twelve presets, three factions and three zombie types, run the [batch exporter](../tools/export_sheets.gd) after importing the project. This example uses an existing Godot executable in your path and writes to a sibling folder.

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

The [encounter exporter](../tools/export_encounters.gd) uses the same actor renderer and loot rolls as gameplay. It writes seven transparent 120 × 320 sheets, the comparison board and `manifest.json` with every item's name, slot, maker, element, mod or fitting, rarity, level and six-value record. Choose a separate output directory. Running it again replaces matching files.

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
