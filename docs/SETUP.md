# Setup and troubleshooting

[Skydive](../README.md) / Setup

## Download and play

The [itch.io page](https://cptnope.itch.io/skydive) has a download for each system. You do not need Godot. Press **F11** or **Alt + Enter** for full screen.

| System | Start it | The first time |
| --- | --- | --- |
| Windows 10 or 11, 64-bit | Unzip, then run `Skydive.exe` | If SmartScreen appears, choose **More info → Run anyway** |
| Linux, 64-bit Intel or AMD | Unzip, then run `./Skydive.x86_64` | If it does not start, run `chmod +x Skydive.x86_64` |
| macOS 10.12 or later, Intel or Apple silicon | Unzip, then open `Skydive.app` | Open it once, then choose **System Settings → Privacy & Security → Open Anyway** |

The warnings appear because the files are not signed with a paid certificate. Only download Skydive from its itch.io page.

Saves stay on your computer and are separate from browser saves. Everyone in an online room needs the same version, so download the new one after an update.

### Build the downloads

On Linux with Node installed, [the build script](../tools/build_desktop.sh) puts three ZIP files in `build/desktop`. It fetches Godot 4.4.1 and the export templates it needs. [The desktop workflow](../.github/workflows/desktop.yml) runs it for pull requests that change the export, then starts each download on its own system.

```sh
tools/build_desktop.sh
```

## What you need

Use the standard Godot **4.4.1** editor, a keyboard and a mouse. The tested setup uses Windows and the Compatibility renderer. There are no external game packages to install. Other engine versions and operating systems have not been verified here.

Extract the entire repository before opening `project.godot`. Keep `Main.tscn`, `scripts/`, `art/` and `audio/` together. Godot creates the local `.godot/` cache on import. The first launch takes longer than subsequent launches.

## Start in the editor

1. Import `project.godot` in Godot's Project Manager.
2. Open the project and wait for the first import to finish.
3. Press **F5** in the editor to run `Main.tscn`. The title screen should offer Play Solo, Load Run, Host Co-op, Join Co-op, Field Guide and Quit.
4. Click the game window. Choose **Play Solo** and check for the radio tower, an orange survivor and a minimap in the upper right.

## Windows launcher

`Play Skydive.cmd` looks for `GODOT_EXE` first. If it is unset, it tries the portable Godot 4.4.1 executable under the user's OneDrive Desktop. The launcher has no installer. To point it at an existing editor for this PowerShell session, run these commands from the project root, substituting your actual executable path.

```powershell
$env:GODOT_EXE = 'D:\Games\Godot\Godot_v4.4.1-stable_win64.exe'
& '.\Play Skydive.cmd'
```

The launcher uses the imported survivor sprite sheet as its first-run check. If you update the project and files look stale, open the editor and let it reimport the changed assets.

## Reproduce a layout

These examples assume `godot` resolves to your existing editor executable. Otherwise replace it with the path to that executable. Run them from the directory containing `project.godot`.

```sh
godot --headless --path . --import
godot --path . -- --solo --seed=47310
```

The first command imports assets. The second starts a solo game. Arguments after the standalone `--` go to Skydive. Use a positive integer seed. The same code and seed reproduce the starting layout. Movement, combat and subsequent decisions change what happens in it. A seed cannot recover a lost character or inventory.

## Saves and backups

**Three slots and an autosave** live in the `user://` folder. In this project the usual Windows location is `%APPDATA%\Godot\app_userdata\Skydive`. In the Godot editor, **Project → Open User Data Folder** locates the active folder.

![The Load Run screen lists the autosave and three slots with their seed, play time, level and objective](images/saves.png)

| File | Contents |
| --- | --- |
| `skydive.sav` | Slot 1. A save from an earlier revision appears here |
| `skydive-2.sav`, `skydive-3.sav` | Slots 2 and 3 |
| `skydive-auto.sav` | The latest autosave |
| The same name plus `.bak` | The previous good copy of that file |

- **Save.** Press **F5** during solo play or choose Save Run from the pause menu. The first F5 in a new run asks for a slot. After that F5 updates the same slot. Press **N** on the save screen to name the run.
- **Replace.** Choosing a slot that holds a different run needs a second press to confirm.
- **Load.** Press **F9** or choose Load Run on the title screen. The newest run is selected. Play Solo always starts a fresh district.
- **Autosave.** Solo runs and co-op worlds you host save every two minutes of play, when you return to the main menu and when you close the window. There is one autosave for all runs. A new run first replaces it after two minutes, so give a settlement you care about its own slot.
- **Recover.** A new save has to read back correctly before it replaces the old one. If a slot is missing or damaged, the game offers the backup and labels it Recovered Copy.

Before updating the engine or game, exit Skydive and copy the `.sav` files to a separate folder. This revision reads earlier saves. Earlier revisions cannot read files saved by this one. Two copies of this project under the same user share the same slots.

The save includes the district, structures, crops, inventory stacks, active encounters and simulation state. Camera and volume preferences reset. [Co-op worlds](ONLINE.md#come-back-another-night) also keep the squad. No cloud sync is provided.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The launcher asks for Godot | Use the editor route or point `GODOT_EXE` at the actual executable. |
| Blank screen or missing textures | Confirm you extracted the ZIP, then open the project in the editor. Check the first error in Output after import finishes. |
| I cannot find the cursor | First- and third-person views capture it. Press Esc for the menu or V to return to a cursor-based camera. |
| F5 starts the game again | Focus the running game window. The editor also uses F5. |
| A slot is empty or reads Damaged File | Check the active user folder and filename. Copy the `.sav`, `.bak` and any `.tmp` files somewhere safe before saving to that slot again. |
| A slot needs a newer game version | Update the project. The file was written by a later revision and has not been changed. |
| The world stops when I open the inventory | Solo pauses in the field kit. Co-op remains live. |
| The radio does nothing | Clear nearby pickups or gates, check all three fuses, finish any active defense and check for a repair prompt. |
| A teammate cannot join | See [connection checks](MULTIPLAYER.md#connection-checks). |
| Silence or an unchanging mix | See [audio checks](MEDIA.md#audio-checks). |
| A change broke a previously working run | Record the revision, seed, mode and first error using the [bug report outline](../CONTRIBUTING.md#report-a-bug). |
