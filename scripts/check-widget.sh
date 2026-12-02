#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# A project-local VFS overlay hides a stale CLT module map without changing
# system files. Xcode's toolchain does not need this workaround.
mkdir -p build/toolchain
python3 - <<'PY'
import json
import pathlib
import subprocess

root = pathlib.Path('build/toolchain').resolve()
toolchain = pathlib.Path(subprocess.check_output(['xcrun', '--find', 'swiftc'], text=True).strip()).parent.parent
old = toolchain / 'include/swift/module.modulemap'
new = toolchain / 'include/swift/bridging.modulemap'
roots = []
if old.exists() and new.exists() and 'module SwiftBridging' in old.read_text() and 'module SwiftBridging' in new.read_text():
    empty = root / 'empty.modulemap'
    empty.write_text('')
    roots.append({'type': 'file', 'name': str(old), 'external-contents': str(empty)})
(root / 'overlay.json').write_text(json.dumps({'version': 0, 'roots': roots}))
# actool normally generates these accessors during an Xcode build. Generate
# only the color accessors for this standalone source type check.
colors = ['import SwiftUI', 'extension Color {']
for asset in sorted(pathlib.Path('AirBattery/Assets.xcassets').rglob('*.colorset')):
    words = asset.stem.split('_')
    name = words[0] + ''.join(w[:1].upper() + w[1:] for w in words[1:])
    colors.append(f'    static var {name}: Color {{ Color("{asset.stem}") }}')
colors.append('}')
(root / 'AssetColors.swift').write_text('\n'.join(colors))
PY

xcrun swiftc -typecheck -swift-version 5 -target "$(uname -m)-apple-macosx11.0" \
    -vfsoverlay "$PWD/build/toolchain/overlay.json" \
    -module-cache-path "$PWD/build/toolchain/ModuleCache" \
    build/toolchain/AssetColors.swift widget/*.swift AirBattery/BatteryInfo/AirBatteryModel.swift \
    AirBattery/BatteryInfo/InternalBattery.swift AirBattery/Supports/Supports.swift
echo 'Widget type check passed.'

if [[ "${1:-}" == "--data" ]]; then
    python3 - <<'PY'
from pathlib import Path
helpers = Path('widget/widgetBundle.swift').read_text().split('@main')[0]
Path('build/toolchain/WidgetHelpers.swift').write_text(helpers)
PY
    xcrun swiftc -swift-version 5 -parse-as-library \
        -vfsoverlay "$PWD/build/toolchain/overlay.json" \
        -module-cache-path "$PWD/build/toolchain/ModuleCache" \
        build/toolchain/WidgetHelpers.swift widget/BatteryWidget.swift widget/AppIntent.swift \
        AirBattery/BatteryInfo/AirBatteryModel.swift AirBattery/BatteryInfo/InternalBattery.swift \
        AirBattery/Supports/Supports.swift AirBattery/BatteryInfo/IDeviceBattery.swift scripts/verify-widget-data.swift \
        -o build/toolchain/data-smoke
    build/toolchain/data-smoke
fi
