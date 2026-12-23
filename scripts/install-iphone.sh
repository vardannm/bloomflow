#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help ]]; then
  echo 'Usage: scripts/install-iphone.sh [--build-only]'
  echo 'Set BLOOMFLOW_DEVICE_ID or BLOOMFLOW_TEAM_ID to override the defaults.'
  echo 'Set BLOOMFLOW_PLAYTEST=true to install with all levels open and unlimited coins.'
  exit 0
fi
if [[ $# -gt 1 || ( $# -eq 1 && $1 != --build-only ) ]]; then
  echo 'Usage: scripts/install-iphone.sh [--build-only]' >&2
  exit 2
fi

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
device_id="${BLOOMFLOW_DEVICE_ID:-00008110-001A119601F9801E}"
team_id="${BLOOMFLOW_TEAM_ID:-WXQR9NX4JT}"
derived_data="$PWD/build/iphone-install"
app="$derived_data/Build/Products/Release-iphoneos/Runner.app"

command -v flutter >/dev/null || { echo 'Flutter needs to be on your PATH.' >&2; exit 1; }
command -v xcodebuild >/dev/null || { echo 'Xcode is required.' >&2; exit 1; }

echo 'Preparing Flutter for iOS…'
flutter build ios --release --no-codesign --config-only --target lib/main.dart \
  --dart-define=BLOOMFLOW_PLAYTEST="${BLOOMFLOW_PLAYTEST:-false}"

echo 'Building and signing Bloom Flow…'
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$derived_data" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$team_id" CODE_SIGN_STYLE=Automatic build

if [[ ! -f "$app/embedded.mobileprovision" ]]; then
  echo 'The build is missing its iOS provisioning profile.' >&2
  exit 1
fi
codesign --verify --deep --strict "$app"

if [[ ${1:-} != --build-only ]]; then
  echo 'Installing on your iPhone…'
  if ! xcrun devicectl device install app --device "$device_id" --timeout 120 "$app"; then
    echo 'Unlock your iPhone, connect it to this Mac, and check that it is paired with Xcode.' >&2
    exit 1
  fi
  echo 'Bloom Flow is installed. Open it from your Home Screen.'
fi
