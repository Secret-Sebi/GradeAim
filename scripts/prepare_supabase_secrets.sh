#!/bin/sh
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/Config/Secrets.xcconfig"
EXAMPLE="$ROOT/Config/Secrets.xcconfig.example"

if [ -f "$DEST" ]; then
  echo "Config/Secrets.xcconfig existiert bereits."
  exit 0
fi

cp "$EXAMPLE" "$DEST"
echo "Erstellt: Config/Secrets.xcconfig"
echo "Bitte eintragen: GRADEAIM_SUPABASE_URL und GRADEAIM_SUPABASE_ANON_KEY aus dem Supabase-Dashboard."
echo "Danach in Xcode: Product → Clean Build Folder, App neu starten."
