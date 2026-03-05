#!/usr/bin/env bash
set -euo pipefail

# Render Static Site build script for Flutter web.
# Installs Flutter SDK locally (in repo workspace) and builds to build/web.

FLUTTER_DIR="${FLUTTER_DIR:-$PWD/.flutter}"
FLUTTER_CHANNEL="${FLUTTER_CHANNEL:-stable}"

if [ ! -d "$FLUTTER_DIR" ]; then
  echo "==> Installing Flutter ($FLUTTER_CHANNEL) into $FLUTTER_DIR ..."
  git clone https://github.com/flutter/flutter.git --depth 1 -b "$FLUTTER_CHANNEL" "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

echo "==> Flutter version"
flutter --version

echo "==> Disabling analytics"
flutter config --no-analytics >/dev/null 2>&1 || true

echo "==> Enabling web"
flutter config --enable-web >/dev/null 2>&1 || true

echo "==> Fetching packages"
flutter pub get

API_BASE_URL_VALUE="${API_BASE_URL:-https://vivian-cosmetic-backend.onrender.com}"
echo "==> Building web (API_BASE_URL=$API_BASE_URL_VALUE)"
flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL_VALUE"

echo "==> Build complete: build/web"