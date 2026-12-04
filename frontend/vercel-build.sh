#!/bin/bash
# Vercel has no Flutter, so this script installs it and builds the web app.
set -e
git config --global --add safe.directory '*'
if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi
export PATH="$PATH:$(pwd)/flutter/bin"
flutter config --enable-web
[ -d web ] || flutter create . --platforms web
flutter pub get
flutter build web --release --dart-define=API_URL="$API_URL"
