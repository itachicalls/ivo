#!/usr/bin/env bash
# Turn the Godot project into the static site Vercel serves.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

GODOT_VERSION="4.7"
GODOT_RELEASE="stable"
TEMPLATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION}.${GODOT_RELEASE}"
GODOT_BIN="$HOME/.local/bin/godot"
BASE="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}-${GODOT_RELEASE}"

install_libs() {
	if command -v apt-get >/dev/null 2>&1; then
		local run=""
		if [ "$(id -u)" -ne 0 ]; then
			run="sudo"
		fi
		$run apt-get update
		$run apt-get install -y --no-install-recommends \
			unzip curl ca-certificates \
			libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 libxext6 libxrender1 libxkbcommon0 \
			libgl1 libfontconfig1
		$run apt-get install -y --no-install-recommends libasound2 \
			|| $run apt-get install -y --no-install-recommends libasound2t64 \
			|| true
	elif command -v dnf >/dev/null 2>&1; then
		local run=""
		if [ "$(id -u)" -ne 0 ]; then
			run="sudo"
		fi
		$run dnf install -y \
			unzip ca-certificates \
			libX11 libXcursor libXinerama libXrandr libXi libXext libXrender libxkbcommon \
			mesa-libGL fontconfig alsa-lib
	elif command -v yum >/dev/null 2>&1; then
		local run=""
		if [ "$(id -u)" -ne 0 ]; then
			run="sudo"
		fi
		$run yum install -y \
			unzip ca-certificates \
			libX11 libXcursor libXinerama libXrandr libXi libXext libXrender libxkbcommon \
			mesa-libGL fontconfig alsa-lib
	fi
}

if [ ! -x "$GODOT_BIN" ] || [ ! -f "$TEMPLATE_DIR/web_nothreads_release.zip" ]; then
	# Vercel already has curl (as curl-minimal) and the libraries. Installing the
	# curl package conflicts with curl-minimal and fails the whole build.
	if ! command -v curl >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; then
		install_libs
	fi
	mkdir -p "$(dirname "$GODOT_BIN")" "$TEMPLATE_DIR"
	tmp="$(mktemp -d)"
	echo "Downloading Godot ${GODOT_VERSION} and the web export templates"
	curl -fL --retry 3 --retry-delay 2 -o "$tmp/godot.zip" "$BASE/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64.zip"
	curl -fL --retry 3 --retry-delay 2 -o "$tmp/templates.tpz" "$BASE/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_export_templates.tpz"
	unzip -q "$tmp/godot.zip" -d "$tmp/editor"
	install -m 755 "$tmp/editor/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64" "$GODOT_BIN"
	unzip -q "$tmp/templates.tpz" -d "$tmp/tpl"
	cp -a "$tmp/tpl/templates/." "$TEMPLATE_DIR/"
	rm -rf "$tmp"
fi

mkdir -p "$ROOT/build/web"
echo "Importing the orchard"
"$GODOT_BIN" --headless --path "$ROOT" --import --quit || true
echo "Exporting the web build"
"$GODOT_BIN" --headless --path "$ROOT" --export-release "Web" "$ROOT/build/web/index.html"
test -s "$ROOT/build/web/index.html"
test -s "$ROOT/build/web/index.wasm"
test -s "$ROOT/build/web/index.pck"
echo "Web export ready"
ls -lh "$ROOT/build/web"
