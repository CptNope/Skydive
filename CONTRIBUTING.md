# Contributing

[Skydive](README.md) / Development

Start with the [setup guide](docs/SETUP.md) and run the current version once before making a change. The [developer guide](docs/ARCHITECTURE.md) maps features to files. Check the [roadmap](ROADMAP.md) for larger design questions.

## Report a bug

[Open an issue](https://github.com/CptNope/Skydive/issues/new) with a short description of the first unexpected behavior. Copy this outline and omit unrelated lines.

```text
Revision and Godot version
Operating system and camera
Seed and mode (solo, host or guest)
Number of players and time since joining
Starting conditions and exact inputs
Expected result
Observed result and first error
Frequency and smallest repeatable example
```

For a save problem, mention the last successful load. For an out-of-sync world, compare the same object in both windows. Crop screenshots and remove account names, addresses and personal paths from logs before posting.

## Change the game

1. Work from a current copy of `main` on a topic branch. Keep unrelated changes separate.
2. Reproduce the problem or record the baseline with a fixed seed. Change authoritative rules in the simulation and keep each player's presentation local.
3. Preserve existing table IDs and save compatibility or include a migration and recovery test. Check the snapshot limit if you change replicated data.
4. Run the relevant [regression checks](docs/TESTING.md). Use loopback for local multiplayer testing. Mention which checks you ran and which remain open.
5. Update the relevant guide. Include screenshots for camera or interface changes and describe how a reviewer can reproduce the result.

Commit Godot source resources and their needed import metadata. Leave out the `.godot/` cache, personal saves, credentials, generated site and local editor files. For contributed media, document its provenance and rights. No project-wide reuse license has been specified.

## Edit the handbook

The root Markdown files and `docs/` are the source for both GitHub and Pages. Use one level-one heading per page and level-two headings for searchable sections. Use relative links to source files or guides. Keep screenshots in `docs/images/` as PNG files. To add a chapter, register its path, label and group in `tools/build-docs.ps1`.

From the repository root, use PowerShell 7 to build a local copy.

```powershell
pwsh -NoProfile -File ./tools/build-docs.ps1 -OutDir ../Skydive-handbook
```

Open `../Skydive-handbook/index.html` in a browser. The text, screenshots, styles and search are embedded. Try searching for “Cinderhorn”, opening a result, using Back and following a section link in a narrow window. External source links require connectivity.

## Publish documentation

[The Pages workflow](https://github.com/CptNope/Skydive/actions/workflows/pages.yml) runs on relevant changes to `main` or a manual run from `main`. The repository's Pages source is GitHub Actions. The build checks local file paths and fragment targets. Only the generated site directory goes into the Pages artifact.

If a build fails, check the first error for a missing file, incorrect capitalization or renamed heading. If the build succeeds but deployment fails, inspect the deploy job and the `github-pages` environment. Verify the published revision against the run on `main`. A successful deploy updates the [public handbook](https://cptnope.github.io/Skydive/).
