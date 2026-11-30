#!/bin/bash
# Builds the Flutter web app on Vercel (Vercel has no Flutter preinstalled).
set -e
if [ ! -d "_flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 _flutter
fi
export PATH="$PWD/_flutter/bin:$PATH"
flutter config --no-analytics >/dev/null 2>&1 || true
flutter config --enable-web
flutter pub get
flutter build web --release
