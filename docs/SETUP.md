# Setup and troubleshooting

[Skydive](../README.md) / Setup

## What you need

Use the standard Godot **4.4.1** editor, a keyboard and a mouse. The tested setup uses Windows and the Compatibility renderer. There are no external game packages to install. Other engine versions and operating systems have not been verified here.

Extract the entire repository before opening `project.godot`. Keep `Main.tscn`, `scripts/`, `art/` and `audio/` together. Godot creates the local `.godot/` cache on import. The first launch takes longer than subsequent launches.

## Start in the editor

1. Import `project.godot` in Godot's Project Manager.
2. Open the project and wait for the first import to finish.
3. Press **F5** in the editor to run `Main.tscn`. The title screen should offer Play Solo, Host Co-op, Join Co-op, Field Guide and Quit.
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

**One solo slot** is stored at `user://skydive.sav`. In this project the usual Windows location is `%APPDATA%\Godot\app_userdata\Skydive\skydive.sav`. In the Godot editor, **Project → Open User Data Folder** locates the active folder.

- In solo play, close the field kit or placement mode. Press **F5** during play or at the pause menu. Resume if necessary to see the save notification. Each save replaces the prior slot.
- Press **F9** from the title screen to resume. Play Solo starts a fresh district. It does not load the slot.
- Before updating the engine or game, exit Skydive and copy `skydive.sav` to a separate folder. Restore only a backup you trust, with the game closed. Two copies of this project under the same user can share the same slot.
- The save includes the district, structures, crops, inventory stacks, active encounters and simulation state. Camera and volume preferences reset. No autosave, cloud sync or co-op restore is provided.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The launcher asks for Godot | Use the editor route or point `GODOT_EXE` at the actual executable. |
| Blank screen or missing textures | Confirm you extracted the ZIP, then open the project in the editor. Check the first error in Output after import finishes. |
| I cannot find the cursor | First- and third-person views capture it. Press Esc for the menu or V to return to a cursor-based camera. |
| F5 starts the game again | Focus the running game window. The editor also uses F5. |
| F9 reports no save | Check the title screen, active user folder, filename and game revision. Preserve the file before starting another save. |
| The world stops when I open the inventory | Solo pauses in the field kit. Co-op remains live. |
| The radio does nothing | Clear nearby pickups or gates, check all three fuses, finish any active defense and check for a repair prompt. |
| A teammate cannot join | See [connection checks](MULTIPLAYER.md#connection-checks). |
| Silence or an unchanging mix | See [audio checks](MEDIA.md#audio-checks). |
| A change broke a previously working run | Record the revision, seed, mode and first error using the [bug report outline](../CONTRIBUTING.md#report-a-bug). |
