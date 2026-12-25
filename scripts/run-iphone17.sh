#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA="$ROOT/build/DerivedData"
APP_PATH="$DERIVED_DATA/Build/Products/Debug-iphonesimulator/SchulNoten.app"
SIMULATOR_NAME="${1:-iPhone 17 Pro}"
BUNDLE_ID="de.schulnoten.app"

cd "$ROOT"

echo "Building SchulNoten for $SIMULATOR_NAME..."
xcodebuild \
  -scheme SchulNoten \
  -destination "platform=iOS Simulator,name=$SIMULATOR_NAME" \
  -derivedDataPath "$DERIVED_DATA" \
  build

echo "Booting simulator..."
xcrun simctl boot "$SIMULATOR_NAME" 2>/dev/null || true
open -a Simulator

echo "Installing app..."
xcrun simctl install booted "$APP_PATH"

echo "Launching app..."
xcrun simctl launch booted "$BUNDLE_ID"

echo ""
echo "Fertig. Schau in die Simulator.app (eigenes Fenster), nicht in Xcode."
echo "Falls Xcode schwarz zeigt: oben iPhone-Simulator waehlen, dann Product > Clean Build Folder, dann Run."
