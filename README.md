<p align="center">
  <img src="./AirBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="72" height="72" alt="AirBattery">
</p>
<h1 align="center">AirBattery Community</h1>
<p align="center">Battery levels for your Mac, phone, watch and peripherals — in the menu bar and on your desktop.</p>
<p align="center"><a href="https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.dmg"><b>Download 1.7.11 DMG</b></a> · <a href="https://rensjin.github.io/AirBattery-Community/">Project homepage</a> · <a href="./README_zh.md">简体中文</a></p>
<p align="center">Apple Silicon · macOS 27.2+ · AGPL-3.0</p>

> **New in 1.7.11**　Fixes duplicate iPhones discovered over both a paired connection and Bluetooth, and keeps each Apple Watch row unique.

## See the community edition

<table>
<tr><th>Device menu</th><th>Desktop widget</th></tr>
<tr><td valign="top"><img src="./img/screenshots/menu.png" width="350" alt="Community device menu, personal names blurred"></td><td valign="top"><img src="./img/screenshots/widget.png" width="350" alt="Community desktop widget, personal names blurred"></td></tr>
</table>

Screen-region captures of the installed 1.7.9 build include the real desktop behind the glass. Personal names are blurred. System glass appearance varies with the desktop and system state.

<details>
<summary>See the macOS widget gallery</summary>

<p align="center">
  <img src="./img/screenshots/widget-gallery.png" width="840" alt="AirBattery in the macOS widget gallery, showing small, medium, and large previews">
</p>

Search for AirBattery in the macOS widget gallery and choose a size.

</details>

## What changed

| Improvement | What you see |
| --- | --- |
| Glass device menu | Aligned names, charging status and battery readings; per-device action menus |
| Desktop widgets | Added through the system widget gallery; lists, rings and device filters; 6–8 adaptive rows in the large list |
| Shared snapshots | Loopback-only synchronization avoids failed writes into the widget sandbox |
| Peripheral readings | Additional macOS keyboard/mouse power data alongside existing BLE and device-specific paths |
| Apple Watch reliability | Independent polling, bounded retries, USB preference and deduplication; timestamped cached readings while disconnected |
| Duo icon | A closed-device silhouette based on the official front view |

## Download and get started

**[Download DMG](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.dmg)** · [ZIP](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.zip) · [tar.gz](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.tar.gz) · [Standard-background DMG](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11-standard.dmg) · [Release notes and source](https://github.com/Rensjin/AirBattery-Community/releases/tag/v1.7.11-community)

Each format contains the full app; choose one. Move AirBattery to Applications and open it. Allow Bluetooth access when needed, then add the battery widget through the system widget gallery. For more devices, use the large list or add a widget filtered to a specific device.

Validated only on **Apple Silicon with macOS 27.2+**. Packages are ad-hoc signed and not notarized. Widget transparency uses an internal system API and may need adaptation after OS updates. The project homepage is hosted on GitHub Pages and does not require ChatGPT sign-in.

## When Apple Watch readings stop updating

Watch readings come through the paired iPhone’s companion service. The phone must trust this Mac, have been paired over USB at least once, and be reachable over USB or Wi-Fi. Bluetooth-only phone discovery does not provide Watch readings.

1. Connect and unlock the paired iPhone; keep the powered-on Watch nearby.
2. Open the device menu and click Refresh.
3. During disconnection, the app keeps the **last-known reading**, with its original timestamp. After two minutes, the menu marks it as an older reading. Cache retention is six hours, while longer user-configured offline retention remains respected.

Version 1.7.9 separates Watch polling from the phone battery refresh gate and adds timeouts and retries. New battery data still requires a reachable iPhone. Reading from the paired Watch was verified again after reconnecting locally.

## Compatibility and building

| Device | Requirement |
| --- | --- |
| Mac battery | System power information |
| AirPods | Available broadcasts and existing device adapters |
| Third-party keyboards and mice | Battery data exposed to macOS or a supported service; brand-wide support is not guaranteed |
| iPhone / iPad | Trusted Mac and a reachable USB/network connection |
| Apple Watch | A reachable paired iPhone; not independent scanning of nearby watches |

[Compatibility notes](./docs/device-compatibility.md) · [Watch reliability changes](./docs/watch-reliability-1.7.9.md) · [Change notes](./docs)

```bash
# Full Xcode is required; builds the current transparent-widget test version.
bash scripts/build-blur-experiment.sh

# Widget type checks and device-data regressions.
bash scripts/check-widget.sh --data
```

## Support community maintenance

自愿支持社区修改版维护，补一补 token 钱。
Voluntarily support maintenance of this community edition and help cover token costs.

收款人为社区修改版维护者，非原作者；支持完全自愿，不影响免费下载和使用。
Payments go to the community maintainer, not the original author. Support is optional; downloads and use remain free.

<table>
<tr><th>微信支付 / WeChat Pay</th><th>支付宝 / Alipay</th></tr>
<tr><td><img src="./img/support/wechat-support.png" width="200" alt="微信收款码 / WeChat Pay"></td><td><img src="./img/support/alipay-support.png" width="200" alt="支付宝收款码 / Alipay"></td></tr>
</table>

## Attribution and development credit

Based on [lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery). This is an independent community edition, with no official affiliation to the original author. Upstream copyright, commit history and the [AGPL-3.0 license](./LICENSE) are retained. Community modifications: November 28 – December 2, 2026.

此修改版项目由 Codex 完成，使用模型为 GPT6.1 Sol。<br>
This modified project was completed with Codex using GPT6.1 Sol.

The development credit above is supplied by the community maintainer. Credit for the original project and dependencies remains with their authors.

Thanks to [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice), [comptest / Nikias Bassen](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088), [MultipeerKit](https://github.com/insidegui/MultipeerKit), and the upstream contributors. Dependency licenses and attribution remain in the repository.
