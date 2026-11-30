#!/usr/bin/env bash
# Small, minified release builds.
#  - Dart is compiled ahead of time, tree-shaken (unused code removed) and,
#    with --obfuscate, has its names shortened. --split-debug-info keeps the
#    symbol files out of the app so crash reports can still be decoded.
#  - Unused Material icons are dropped (--tree-shake-icons is on by default).
#  - Android: R8 minifies Java/Kotlin and removes unused resources.
#  - Web: dart2js minifies JavaScript in release mode.
set -euo pipefail
SYMBOLS=build/debug-info

flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info="$SYMBOLS/android"
flutter build appbundle --release \
  --obfuscate --split-debug-info="$SYMBOLS/android-bundle"
flutter build web --release

# Windows only builds on Windows:
#   flutter build windows --release --obfuscate --split-debug-info=build/debug-info/windows
echo "APKs: build/app/outputs/flutter-apk/  (keep $SYMBOLS for crash reports)"
