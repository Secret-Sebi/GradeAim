#!/bin/bash
# Xcode schwarzer Bildschirm: Simulator zuruecksetzen und App neu starten
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SIMULATOR_NAME="${1:-iPhone 17 Pro}"

echo "Setze Simulator '$SIMULATOR_NAME' zurueck..."
xcrun simctl shutdown "$SIMULATOR_NAME" 2>/dev/null || true
xcrun simctl erase "$SIMULATOR_NAME"

echo "Starte App neu..."
"$ROOT/scripts/run-iphone17.sh" "$SIMULATOR_NAME"
