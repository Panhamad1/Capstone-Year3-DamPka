#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_root"

flutter_version="3.47.6"
flutter_revision="5fc346839b5d0eef006ed8404392afb4dfae428d"
sdk_path="${DAMPKA_FLUTTER_SDK:-$project_root/.netlify/flutter}"

if [[ ! -d "$sdk_path/.git" ]]; then
  git clone --depth 1 --branch "$flutter_version" \
    https://github.com/flutter/flutter.git "$sdk_path"
fi

if [[ "$(git -C "$sdk_path" rev-parse HEAD)" != "$flutter_revision" ]]; then
  echo "Flutter SDK revision does not match the pinned release." >&2
  exit 1
fi

export PATH="$sdk_path/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
export CI=true

flutter --version
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
node --experimental-strip-types --test supabase/tests/security.test.mjs
flutter build web --release --no-pub

mkdir -p build/web/font-licenses
cp assets/fonts/Inter-OFL.txt assets/fonts/KantumruyPro-OFL.txt \
  build/web/font-licenses/

# A public revision marker makes deployment verification straightforward.
commit_ref="${COMMIT_REF:-$(git rev-parse HEAD)}"
if [[ ! "$commit_ref" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Invalid deployment commit reference." >&2
  exit 1
fi
printf '{"commit":"%s","flutter_version":"%s"}\n' \
  "$commit_ref" "$flutter_version" > build/web/deployment.json

test -s build/web/index.html
test -s build/web/main.dart.js
