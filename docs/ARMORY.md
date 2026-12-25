# Loadouts and armory

[Skydive](../README.md) / Equipment

## Starter builds

Press **Tab** and change each row independently. You can switch roles during a run. Changing a skill does not reset its cooldown.

| Job + trait + skill | Try it when… |
| --- | --- |
| Gunner + Quickdraw + Sentry | You want to hold a gate. Deploy the sentry before reloading. |
| Medic + Runner + Ward | You need to reach a downed teammate. Use Ward, close the distance, then hold E. |
| Grower + Hunter + Mend | You are provisioning the squad. Harvest extra food and heal nearby survivors between fights. |
| Mystic + Steady + Blizzard | You have an elemental weapon. Slow the crowd and line up shots. |
| Duelist + Siphon + Nova | Ammunition is scarce. Finish isolated zombies with melee and save Nova for a crowd. |

### Save a loadout

![Two saved loadouts and an empty one below the job, trait and skill](images/saved-loadouts.png)

The three boxes on the same page each hold a job, trait and skill, your gun and everything you wear.

| Input | Switch to it | Save over it |
| --- | --- | --- |
| Keyboard | Enter, or **1**, **2** and **3** during play | X, twice |
| Mouse | Click | Right-click, twice |
| Controller | A | X, twice |
| Touch | Tap | Hold, twice |

Choosing an empty box fills it with what you have on. Switching works like doing it by hand: a new gun has to be loaded, its old rounds return to your pack and your skill keeps its cooldown.

Gear in a loadout [cannot be scrapped](#keep-and-clear-out). If you tune or upgrade it, the loadout follows. If a piece is gone, that slot stays as it is and a message tells you how many are missing.

## Character choices

Pick one entry from each column. Entries on the same row have no special dependency. Eight jobs, eight traits and six skills allow **384 combinations**.

| Job | Passive trait |
| --- | --- |
| Ranger increases movement speed by 15%. | Packer adds four magazine slots. |
| Gunner shortens the firing interval by 20%. | Runner cuts sprint drain from 31 to 15 stamina per second. |
| Medic doubles revive progress. | Steady increases ranged damage by 18%. |
| Vanguard reduces incoming damage by 30% before armor. | Quickdraw reduces reload time from 1.15 to 0.58 seconds. |
| Tinker saves one scrap on recipes costing at least two scrap. | Hunter doubles meat from hunted animals. |
| Grower doubles the produce from a harvest. | Forager doubles the material quantity in resource caches. |
| Duelist raises base melee damage from two to four. | Siphon heals three HP per credited zombie kill. |
| Mystic adds 25% to non-Lead weapon damage. | Thorns deals one damage to biting zombies. |

| Active skill | Effect on pressing F |
| --- | --- |
| Nova | Damage nearby zombies and raiders |
| Mend | Recover up to 50 HP for nearby standing players, including yourself |
| Haste | Move and shoot faster for six seconds |
| Ward | Ignore damage for five seconds |
| Blizzard | Stagger nearby zombies for up to three seconds and slow them for six |
| Sentry | Deploy an automated gun for 15 seconds. The crafted version lasts 45 seconds. |

Skills share an 18-second cooldown. XP comes from actions including looting, crafting, harvesting and kills. At level *L*, the next level costs `25 + 5 × L` XP. Each level grants two scrap and one medkit. Level 20 is the cap. New guns roll at your current level.

## Equipped gear

Press **K** to see your weapon, chest piece, helmet, pack and boots. The large model shows the front and the smaller model shows the back. Press **I** to compare stored items. Hovering a stack previews it on your character without spending materials or changing the equipped item.

![Equipped armor, weapon and elemental links on a survivor](images/equipment.png)

### Find and wear a piece

- Open a purple cache with **E** to receive a weapon and one random wearable. Cinderhorn victories award both at Relic tier, or Mythic on every third win.
- Craft Armor, Helmet, Pack or Boots with **C**. The first wearable in an empty slot goes straight onto your character. Further pieces and new weapons enter the Armory. A short pickup preview displays the roll and where it went.
- Equip a stored item with **I** and a left click. The previous item returns to storage. Press **K**, select a wearable and press **X** to remove it. **X in the Armory scraps a stored copy immediately.**
- The helmet and pack cover the matching cosmetic choices, marked with a # symbol in **P**. Remove the items to see those cosmetics again. Wardrobe favorites remember cosmetic choices only. **F10** in the Wardrobe exports the equipped look.

| Slot | Available shapes | Benefit |
| --- | --- | --- |
| Chest | Vest, Cuirass, Coat | Reduces incoming damage before armor points absorb it |
| Helmet | Helm, Sallet, Visor | Increases stamina regeneration |
| Pack | Radio, Tanks, Rig | Shortens reload time |
| Boots | Treads, Greaves, Runners | Increases walking and sprint speed |

Each wearable provides a percentage bonus of **4 + twice its rarity index + one per five item levels**, starting at index zero for Worn. A level 10 Relic chest piece reduces incoming damage by 12%. The armor point pool still caps at 100. Damage can exhaust those points while the chest piece remains equipped. Taking it off and putting it back on cannot refill armor.

### Match the elements

Each wearable matching the equipped weapon's element adds **2% gun damage**. Three Frost pieces with a Frost Scout add 6%. Four matches reach the 8% maximum. The matching pieces light up as the character moves. The weapon determines the hit effect. For example, Leech armor paired with an Ember gun does not drain health.

Select a slot on the Gear page with a click or the arrow keys. Use the buttons below the item or the following shortcuts. Each operation applies immediately to the selected item. A Tinker pays one less scrap.

| Key | Action | Base cost |
| --- | --- | --- |
| T | Tune to the next element | 2 scrap and 1 herb |
| Y | Cycle a weapon mod or change the wearable fitting | 2 scrap |
| U | Upgrade one tier, up to Mythic | 5 scrap and 1 crop |

Each button shows the next step before you pay: what the item becomes, what that does, and the change to your gun in green or red. **DPS** is damage per second if every shot hits, and **MAG** is magazine size. It counts your job, trait and matching elements, but not lucky effects such as Siphon and Echo, or damage over time.

Wearable fittings change appearance. Choose Rivets, Vents, Studs, Plates, Coils, Fins, Straps or Spikes without changing the slot perk. Weapon mods change both appearance and behavior. The Workbench's original Tune, Swap Mod and Upgrade recipes still target the gun.

### Read the artwork

![Eight example weapon builds with front and back views and matching equipment](images/loadouts.png)

Frame and shell shape determine the silhouette. The maker supplies the metal finish. Rarity changes the trim and inlays. Element colors appear in the weapon core, armor details, shots and impacts. **L** toggles extra visual effects, including ice shards, fire sparks, arcs, returning Leech particles and blast rings.

In overhead view the gun follows your aim. In spatial views it appears in hand from the front or side and slung from the back. First person shows the weapon, hands and equipped armor cuff. A red pouch indicates available medkits. Brass cartridges indicate reserve ammunition. Supplies and crafting materials stay in inventory. Consumables and placed objects do not occupy equipment slots.

![A scoped Frost weapon in first-person view](images/first-person-gear.png)

## Search and compare

![The Armory with two kept items marked by locks, and buttons to let go of one or clear out the worn tier](images/armory.png)

1. Press **I**, then **/** or click the search field. Type `RELIC FROST`, `FOX SMG`, `DRUM` or `L5` and press **Enter**. A stack must match every term. The search checks the maker, frame or shape, slot, element, mod or fitting, rarity and level using partial text.
2. Use the wheel or left/right arrows to flip through eight stacks per page. Press **Delete** outside the text field to clear a filter. A newly found gun may be hidden by the current filter.
3. Hover or select a row to compare with the item in the same slot. **Burst DPS** is damage per projectile × projectiles per shot ÷ firing interval. The signed comparison excludes reload downtime, lost pellets, on-hit effects and chance-based bonus shots.
4. **Click or press Enter** to equip the selected item. The previous item in that slot goes into storage. Switching guns returns loaded ammunition to reserve.
5. **Right-click or press X** to scrap one stored copy immediately. You get 2, 3, 4, 5 or 6 scrap for Worn through Mythic respectively. There is no undo.

Identical six-part rolls share a stack. A stored stack holds a count, while the equipped gun is separate. There is no programmed slot cap. Memory, save size and integer ranges are practical limits. [Persistence differs between solo and co-op](MULTIPLAYER.md#what-the-squad-shares).

### Keep and clear out

Stored gear piles up quickly. Mark what matters, then scrap the rest together.

| Input | Keep, or let go | Clear out |
| --- | --- | --- |
| Keyboard | F | G |
| Mouse | Click the lock on the row | Click **SCRAP … TIER** |
| Controller | Y | RT |
| Touch | Tap **KEEP** | Tap **SCRAP … TIER** |

**Kept items cannot be scrapped.** A closed lock marks them and everything in a [loadout](#save-a-loadout), and it covers every identical copy. The mark stays when you wear the item, tune it, upgrade it or save the run. Search for **KEPT** to list them. You can keep up to 60.

**Clearing out** scraps every spare item of the lowest quality you have, for the usual price. The button shows the tier and how many there are. Press it twice, because there is no undo. Kept, equipped, Relic and Mythic items are never included. While you search, it only counts what the search found. With large text on, clear the search first.

## Weapon tables

Values below are the base frame values before maker, rarity, level, job, trait and attachment modifiers. Range is measured in world pixels. One map tile is 32 pixels.

| Frame | Damage per projectile | Projectiles | Seconds per shot | Magazine | Range |
| --- | ---: | ---: | ---: | ---: | ---: |
| Carbine | 1.00 | 1 | 0.160 | 16 | 350 |
| SMG | 0.65 | 1 | 0.085 | 28 | 215 |
| Scattergun | 0.95 | 6 | 0.680 | 6 | 164 |
| Cannon | 3.60 | 1 | 0.620 | 5 | 300 |
| Scout | 3.00 | 1 | 0.480 | 9 | 490 |
| Revolver | 1.85 | 1 | 0.290 | 6 | 280 |
| Twinfang | 1.05 | 2 | 0.280 | 18 | 265 |
| Belt Gun | 0.83 | 1 | 0.110 | 40 | 295 |

| Maker | Damage multiplier | Interval multiplier | Magazine multiplier |
| --- | ---: | ---: | ---: |
| Pine | 1.00 | 1.00 | 1.00 |
| Fox | 0.90 | 0.77 | 0.90 |
| Luna | 1.24 | 1.12 | 0.80 |
| Bison | 0.92 | 1.05 | 1.65 |
| Onyx | 1.35 | 1.25 | 1.15 |
| Asp | 1.08 | 0.95 | 0.95 |

A lower interval fires faster. For example, a Fox SMG has an interval of `0.085 × 0.77 = 0.06545` seconds before other bonuses. A larger magazine can make a slower weapon more effective during a long defense.

**Elements** cycle in this order at the workbench.

| Element | Effect |
| --- | --- |
| Lead | 20% more direct damage |
| Frost | Slows a struck zombie |
| Ember | Applies a short burn |
| Arc | Chains to another nearby zombie for 66% damage |
| Leech | Recovers one HP on a zombie hit |
| Blast | Deals 66% damage to other zombies close to the impact |

**Mods** also cycle in order. Sight extends range 15%. Drum adds eight rounds. Hair Trigger reduces the firing interval 20%. Magnum adds 25% damage. Siphon gives a 20% chance to conserve a round. Choke tightens spread. Rifling adds 20% damage and range. Echo gives a 25% chance of one extra projectile. The Siphon attachment is separate from the healing trait.

**Rarity and level** multiply base damage by `1 + 0.14 × tier + 0.045 × (level − 1)`, with Worn at tier zero. Ordinary rolls have the following distribution.

| Worn | Field | Rare | Relic | Mythic |
| ---: | ---: | ---: | ---: | ---: |
| 32% | 38% | 20% | 7.5% | 2.5% |

Together the tables allow 8 × 6 × 6 × 8 × 5 × 20 = **230,400 weapon configurations**. Multiple rolls can share a silhouette. See [crafting costs](FIELDCRAFT.md#workbench-recipes) for upgrades.
