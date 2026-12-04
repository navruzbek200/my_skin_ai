#!/bin/sh
set -eu

: "${CI_PRIMARY_REPOSITORY_PATH:?Xcode Cloud must provide the repository path}"
: "${CI_BUILD_NUMBER:?Xcode Cloud must provide the build number}"
: "${SKIN_API_BASE_URL:?Set SKIN_API_BASE_URL in the Xcode Cloud workflow}"

cd "$CI_PRIMARY_REPOSITORY_PATH"

flutter_version=3.47.5
flutter_sdk=$(mktemp -d "${TMPDIR:-/tmp}/my-skin-ai-flutter.XXXXXXXX")
# Xcode's build phases use this SDK path when archiving.
git clone --depth 1 --branch "$flutter_version" https://github.com/flutter/flutter.git "$flutter_sdk"
export PATH="$flutter_sdk/bin:$PATH"

flutter precache --ios
flutter pub get --enforce-lockfile
flutter build ios --config-only --release --no-codesign --no-pub \
  --build-number="$CI_BUILD_NUMBER" \
  --dart-define="SKIN_API_BASE_URL=$SKIN_API_BASE_URL"
