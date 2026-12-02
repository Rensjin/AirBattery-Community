#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
if [[ ! -x "$DEVELOPER_DIR/usr/bin/xcodebuild" ]]; then
    echo 'Full Xcode is required. Finish its App Store installation first.' >&2
    exit 1
fi

mkdir -p build
# Ad-hoc signing is for local testing on this Mac; no upstream developer
# certificate or Apple developer account is required.
xcodebuild -project AirBattery.xcodeproj -scheme AirBattery \
    -configuration Release -destination 'platform=macOS' \
    -derivedDataPath "$PWD/build/DerivedData.noindex" \
    -clonedSourcePackagesDirPath "$PWD/build/SourcePackages" \
    -onlyUsePackageVersionsFromResolvedFile \
    MACOSX_DEPLOYMENT_TARGET="${AIRBATTERY_DEPLOYMENT_TARGET:-12.0}" \
    SWIFT_ACTIVE_COMPILATION_CONDITIONS=AIRBATTERY_LOCAL_BUILD \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
    ENABLE_HARDENED_RUNTIME=NO \
    build 2>&1 | tee build/xcodebuild.log

app="$PWD/build/DerivedData.noindex/Build/Products/Release/AirBattery.app"
codesign --verify --deep --strict --verbose=2 "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" "$PWD/build/AirBattery-local.zip"
echo "Local test package: $PWD/build/AirBattery-local.zip"

# Keep developer products out of the user-facing app search registry.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" >/dev/null 2>&1 || true
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$(dirname "$app")/AirBatteryHelper.app" >/dev/null 2>&1 || true
