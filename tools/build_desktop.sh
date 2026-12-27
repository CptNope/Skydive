#!/usr/bin/env bash
# Build the Windows, Linux and macOS downloads into build/desktop.
# Runs on Linux and needs Node for the Windows icon. Set GODOT to an installed
# Godot 4.4.1, otherwise it is downloaded. Missing export templates are fetched.
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.4.1
godot="${GODOT:-}"
mkdir -p .cache/godot build
touch .cache/.gdignore build/.gdignore
if [ -z "$godot" ]; then
	godot="$PWD/.cache/godot/Godot_v${version}-stable_linux.x86_64"
	if [ ! -x "$godot" ]; then
		curl -fsSL --retry 3 -o .cache/godot.zip "https://github.com/godotengine/godot/releases/download/${version}-stable/Godot_v${version}-stable_linux.x86_64.zip"
		python3 -m zipfile -e .cache/godot.zip .cache/godot
		chmod +x "$godot"
	fi
fi
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${version}.stable"
for name in windows_release_x86_64.exe linux_release.x86_64 macos.zip; do
	[ -f "$templates/$name" ] || python3 tools/fetch_templates.py "$version" "$templates" "$name"
done
# Godot can only set a Windows icon on Windows, so the template gets it first.
# The game data is added afterwards and is never touched by the icon tool.
branded=".cache/skydive-windows-${version}.exe"
if [ ! -f "$branded" ] || [ tools/skydive.ico -nt "$branded" ]; then
	npx --yes resedit-cli@3.1.1 --in "$templates/windows_release_x86_64.exe" --out "$branded" \
		--delete 14,GODOT_ICON --icon 1,tools/skydive.ico --product-name Skydive --file-description Skydive \
		--company-name "Jeremy Anderson Tech" --original-filename Skydive.exe \
		--file-version 1.0.0.0 --product-version 1.0.0.0
fi
presets="$(mktemp)"
cp export_presets.cfg "$presets"
trap 'cp "$presets" export_presets.cfg; rm -f "$presets"' EXIT
python3 - "$branded" <<'PY'
import pathlib, sys
path = pathlib.Path("export_presets.cfg")
head, tail = path.read_text().split("[preset.1.options]", 1)
path.write_text(head + "[preset.1.options]" + tail.replace('custom_template/release=""', f'custom_template/release="{sys.argv[1]}"', 1))
PY
rm -rf build/windows build/linux build/macos build/desktop
mkdir -p build/windows build/linux build/macos build/desktop
"$godot" --headless --path . --import >/dev/null 2>&1 || true
"$godot" --headless --path . --export-release Windows build/windows/Skydive.exe
"$godot" --headless --path . --export-release Linux build/linux/Skydive.x86_64
"$godot" --headless --path . --export-release macOS build/macos/Skydive.zip
python3 - <<'PY'
import pathlib, shutil, zipfile
out = pathlib.Path("build/desktop")
for system, name in [("windows", "Skydive.exe"), ("linux", "Skydive.x86_64")]:
    info = zipfile.ZipInfo("Skydive/" + name, (2026, 1, 1, 0, 0, 0))
    info.compress_type = zipfile.ZIP_DEFLATED
    info.create_system = 3
    info.external_attr = 0o100755 << 16  # Linux needs the run permission.
    with zipfile.ZipFile(out / f"skydive-{system}.zip", "w", compresslevel=9) as archive:
        archive.writestr(info, pathlib.Path("build", system, name).read_bytes())
shutil.copy("build/macos/Skydive.zip", out / "skydive-macos.zip")
for item in sorted(out.iterdir()):
    print(f"{item.stat().st_size / 1048576:7.2f} MiB  {item.name}")
PY
