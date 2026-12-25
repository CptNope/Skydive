# Multiplayer

[Skydive](../README.md) / Co-op

A host plays alongside up to three clients. Every player runs a separate game instance. To play over the internet, [host an online room](ONLINE.md). This page covers direct sessions, which use Godot ENet over **UDP 24771**. Use the same project revision on every machine. A four-instance Windows loopback test verified character appearance updates during a zombie wave. Two instances were tested through extraction and restart. Separate-machine LAN and a full four-player run still need validation. The Wardrobe update changes the network protocol. Update all players together.

## Same computer

1. Launch Skydive twice. On Windows you can open the launcher twice. If you use the editor, the [command-line method](#command-line-method) is convenient for the second instance.
2. In the first window choose **Host Co-op → Host Loopback**. The host enters the district immediately. This listener binds only to `127.0.0.1`.
3. In the second window choose **Join Co-op**. Leave `127.0.0.1` in the address field and select **Connect**.
4. Check for P1 and P2 and the same seed in both windows. Move in the second window and verify the host sees the movement. Collect a fuse to check that both objective counters advance.

Only the focused window takes keyboard and mouse input. This is useful for testing. There is no split-screen or shared-keyboard mode.

## Trusted local network

Choose **Host LAN** only when you intend other machines on a trusted network to connect. This listener is not restricted to loopback. Share the host's local IPv4 address with your squad.

The joining player chooses **Join Co-op**, presses **Delete** to clear the default, types the host's IPv4 address and selects **Connect**. Enter the address alone. The port is fixed. On another computer, `127.0.0.1` points to that computer itself.

LAN sessions need direct connectivity. The game provides no accounts, password, matchmaking, host migration or public server browser. If local policy prevents a LAN session, use loopback for testing. These instructions require no changes to system settings.

## Command-line method

After [importing the project](SETUP.md#reproduce-a-layout), open two terminals in the project root. Launch the host first.

```sh
godot --path . -- --host-local --seed=47310
```

Then launch the joining player.

```sh
godot --path . -- --join-local
```

The host chooses the layout. A seed supplied to a joining client cannot change the host's map. These switches start loopback sessions.

## What the squad shares

| Shared world | Individual player | Local preferences |
| --- | --- | --- |
| District, enemies, NPCs, buildings, crops, ground loot, fuse count, beacon and rescue | Health, armor, inventory, level, equipment, ability cooldowns and character choices | Camera, input focus, visual effects, mute and volume |

One player collecting a cache removes it from the district. Team fuses help everyone. Awards for a successful beacon go to each connected survivor. Standing teammates can revive a fallen player by holding E. There is no direct player-versus-player damage, but structures and supplies can be destroyed.

[Field loot](PLAYING.md#search-the-fallen) is shared. Take individual items with **Enter** and leave the rest for teammates. [Scavenging NPCs](FIELDCRAFT.md#npc-scavenging) can claim upgrades too. When a bag changes, requests for the previous list expire. Check the refreshed list before trying again.

Faction buildings, materials and equipment are shared. Each player can [watch a different camp](FIELDCRAFT.md#faction-settlements). The host runs all three crews. Use matching project revisions.

**Co-op does not pause.** Cover a teammate who is using the workbench. A host leaving ends the session. A guest who disconnects can [rejoin as the same survivor](ONLINE.md#drop-and-rejoin) while the host is still in that run. Two copies on one computer share a player ID, so only the first to join can reclaim it. The host can [save the world with its squad](ONLINE.md#come-back-another-night). After a result, the host can start a new run for connected players.

## Connection checks

| Symptom | Check |
| --- | --- |
| Port 24771 unavailable | Look for an existing Skydive host on this machine. Only one host needs the port. |
| A second PC cannot join | Verify that the host chose LAN and the client used the host's local address. Loopback accepts clients on the host computer only. |
| Host unavailable or disconnected | Confirm the host is still in its run, that fewer than four people are connected and both copies are the same revision. The join screen times out after about eight seconds. |
| Character will not move | Focus the correct window and return from the kit or menu to play. |
| One view looks different | Compare seed, fuse count and structures. Camera, weather visibility and audio settings are intentionally independent. |
| Persistent desynchronization | Note both revisions, seed, approximate run time and recent actions. Preserve any output before reconnecting. Reconnecting restores the survivor while the host stays in the run. |

See [the network protocol](ARCHITECTURE.md#network-protocol) and [loopback test plan](TESTING.md#two-instance-loopback) for implementation and verification details.
