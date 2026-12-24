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

## Search and compare

![Armory filtered by Frost with several weapon stacks and the selected weapon’s stats](images/armory.png)

1. Press **I**, then **/** or click the search field. Type `RELIC FROST`, `FOX SMG`, `DRUM` or `L5` and press **Enter**. A stack must match every term. The search checks the maker, frame, element, mod, rarity and level using partial text.
2. Use the wheel or left/right arrows to flip through eight stacks per page. Press **Delete** outside the text field to clear a filter. A newly found gun may be hidden by the current filter.
3. Hover or select a row to compare with the equipped gun. **Burst DPS** is damage per projectile × projectiles per shot ÷ firing interval. The signed comparison excludes reload downtime, lost pellets, on-hit effects and chance-based bonus shots.
4. **Click or press Enter** to equip the selected gun. Your previous weapon goes into storage and its loaded ammunition returns to reserve.
5. **Right-click or press X** to scrap one stored copy immediately. You get 2, 3, 4, 5 or 6 scrap for Worn through Mythic respectively. There is no undo.

Identical six-part rolls share a stack. A stored stack holds a count, while the equipped gun is separate. There is no programmed slot cap. Memory, save size and integer ranges are practical limits. [Persistence differs between solo and co-op](MULTIPLAYER.md#what-the-squad-shares).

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
