#!/usr/bin/env bash
# Build the browser version into build/web. Works on Linux and on Cloudflare's builder.
# Set GODOT to use an installed Godot 4.4.1. Otherwise it is downloaded.
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.4.1
godot="${GODOT:-}"
if [ -z "$godot" ]; then
	mkdir -p .cache/godot
	touch .cache/.gdignore
	godot="$PWD/.cache/godot/Godot_v${version}-stable_linux.x86_64"
	if [ ! -x "$godot" ]; then
		curl -fsSL --retry 3 -o .cache/godot.zip "https://github.com/godotengine/godot/releases/download/${version}-stable/Godot_v${version}-stable_linux.x86_64.zip"
		python3 -m zipfile -e .cache/godot.zip .cache/godot
		chmod +x "$godot"
	fi
fi
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${version}.stable"
[ -f "$templates/web_nothreads_release.zip" ] || python3 tools/fetch_templates.py "$version" "$templates"
rm -rf build/web
mkdir -p build/web
touch build/.gdignore
"$godot" --headless --path . --import >/dev/null 2>&1 || true
"$godot" --headless --path . --export-release Web build/web/index.html
python3 - <<'PY'
import gzip, os, pathlib
out = pathlib.Path("build/web")
page = out / "index.html"
text = page.read_text()
assert "<head>" in text
# Keep the intact pack outside the public directory for check_loader.mjs.
pck = out / "index.pck"
sizes = []
with pck.open("rb") as src:
    while block := src.read(12 * 1048576):
        (out / f"index.pck.{len(sizes)}").write_bytes(block)
        sizes.append(len(block))
assert sizes
pck.replace(out.parent / "index.pck")
header = pathlib.Path("online/head.html").read_text()
assert "/*SKYDIVE_PARTS*/[]" in header
header = header.replace("/*SKYDIVE_PARTS*/[]", str(sizes))
page.write_text(text.replace("<head>", "<head>\n" + header, 1))
wasm = out / "index.wasm"
(out / "index.wasm.pack").write_bytes(gzip.compress(wasm.read_bytes(), 9, mtime=0))
wasm.unlink()
for item in sorted(out.iterdir()):
    size = item.stat().st_size
    print(f"{size / 1048576:7.2f} MiB  {item.name}")
    assert size < 25 * 1048576, f"{item.name} is over Cloudflare's file limit"
PY
