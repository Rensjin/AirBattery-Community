#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
if [[ "$(uname -m)" != arm64 ]]; then
    echo 'This isolated experiment is currently validated only on Apple Silicon.' >&2
    exit 1
fi
version="${AIRBATTERY_VERSION:-1.7.10}"
build_number="${AIRBATTERY_BUILD_NUMBER:-1793}"
mode="${AIRBATTERY_WIDGET_MODE:-blur}"
conditions="AIRBATTERY_LOCAL_BUILD AIRBATTERY_TRANSPARENT_WIDGET_KIND"
extra_args=("SWIFT_INCLUDE_PATHS=")
mkdir -p build
if [[ "$mode" == blur ]]; then
    conditions+=" AIRBATTERY_PRIVATE_BACKGROUND"
    extra_args=("SWIFT_INCLUDE_PATHS=$PWD/build/experimental-widgetkit")
    mkdir -p build/experimental-widgetkit/WidgetKit.swiftmodule
sdk_path="$(xcrun --show-sdk-path)"
python3 - "$sdk_path" <<'PY'
from pathlib import Path
import sys
sdk = Path(sys.argv[1])
source = sdk / 'System/Library/Frameworks/WidgetKit.framework/Modules/WidgetKit.swiftmodule/arm64e-apple-macos.swiftinterface'
interface = source.read_text()
# Imported declarations resolve to existing system framework symbols. No
# implementation, system file, entitlement or Apple bundle is replaced.
interface += '''
@available(macOS 27.2, *)
public enum WidgetBackgroundStyle : Swift.Int {
    case opaque
    case transparent
    case blur
    public init?(rawValue: Swift.Int)
    public var rawValue: Swift.Int { get }
}
@available(macOS 27.2, *)
extension SwiftUI.WidgetConfiguration {
    @_Concurrency.MainActor @preconcurrency public func preferredBackgroundStyle(_ style: WidgetKit.WidgetBackgroundStyle) -> some SwiftUI.WidgetConfiguration
}
'''
Path('build/experimental-widgetkit/WidgetKit.swiftmodule/arm64-apple-macos.swiftinterface').write_text(interface)
PY
xcrun swift-frontend -compile-module-from-interface \
    build/experimental-widgetkit/WidgetKit.swiftmodule/arm64-apple-macos.swiftinterface \
    -o build/experimental-widgetkit/WidgetKit.swiftmodule/arm64-apple-macos.swiftmodule \
    -module-name WidgetKit -target arm64-apple-macos27.2 -sdk "$sdk_path" \
    -module-cache-path "$PWD/build/experimental-widgetkit/cache"

elif [[ "$mode" != standard ]]; then
    echo "Unknown widget mode: $mode" >&2; exit 1
fi

xcodebuild -project AirBattery.xcodeproj -scheme AirBattery -configuration Release \
    -destination 'platform=macOS,arch=arm64' \
    -derivedDataPath "$PWD/build/Widget-$mode.noindex" \
    -clonedSourcePackagesDirPath "$PWD/build/SourcePackages" \
    -onlyUsePackageVersionsFromResolvedFile \
    ARCHS=arm64 MACOSX_DEPLOYMENT_TARGET=27.2 \
    CURRENT_PROJECT_VERSION="$build_number" MARKETING_VERSION="$version" \
    "${extra_args[@]}" \
    SWIFT_ACTIVE_COMPILATION_CONDITIONS="$conditions" \
    SWIFT_ENABLE_EXPLICIT_MODULES=NO CLANG_ENABLE_EXPLICIT_MODULES=NO \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
    ENABLE_HARDENED_RUNTIME=NO \
    build 2>&1 | tee build/blur-experiment.log

app="$PWD/build/Widget-$mode.noindex/Build/Products/Release/AirBattery.app"
# This macOS 27 build uses SMAppService.mainApp; the legacy login helper is
# unnecessary and would otherwise appear as a separate searchable application.
if [[ -d "$app/Contents/Library/LoginItems/AirBatteryHelper.app" ]]; then
    rm -rf "$app/Contents/Library/LoginItems/AirBatteryHelper.app"
    codesign --force --sign - --entitlements AirBattery/AirBattery.entitlements "$app"
fi
codesign --verify --deep --strict --verbose=2 "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" "$PWD/build/AirBattery-$version-$mode.zip"
echo "Experiment: $PWD/build/AirBattery-$version-$mode.zip"

# Keep developer products out of the user-facing app search registry.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" >/dev/null 2>&1 || true
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$(dirname "$app")/AirBatteryHelper.app" >/dev/null 2>&1 || true
