#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="${HOME}/flutter"

if [ ! -d "${FLUTTER_DIR}" ]; then
  echo ">>> Installing Flutter SDK (stable)..."
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"

echo ">>> Configuring Flutter Web..."
flutter --version
flutter config --enable-web --no-analytics

echo ">>> Installing pub dependencies..."
flutter pub get

echo ">>> Building Bee2Bix SalesRep iOS PWA (Web Release)..."
flutter build web --release --base-href "/" --no-wasm-dry-run

echo ">>> Build complete! Output in build/web"
