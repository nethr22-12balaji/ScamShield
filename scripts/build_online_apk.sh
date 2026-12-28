#!/usr/bin/env bash
# Builds the arm64 release APK with the online features pointed at your Supabase project.
# Needs config/supabase.json (copy config/supabase.example.json and fill it in).
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -f config/supabase.json ]; then
  echo "Missing config/supabase.json. Copy config/supabase.example.json and fill in your project URL and key." >&2
  exit 1
fi
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=config/supabase.json
cp build/app/outputs/flutter-apk/app-release.apk "$HOME/Desktop/ScamShield-online.apk"
echo "Built: $HOME/Desktop/ScamShield-online.apk"
