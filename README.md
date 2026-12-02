#
<p align="center">
<img src="./AirBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="200" height="200" />
<h1 align="center">AirBattery Community</h1>
<h3 align="center">Get battery usage of all devices on Mac and show them on the Dock / StatusBar / Widgets!<br><a href="./README_zh.md">[中文版本]</a><br><a href="https://lihaoyun6.github.io/airbattery/">[Upstream Homepage]</a></h3>
</p>

## About this community edition

An independent community edition based on [lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery), distributed under [AGPL-3.0](./LICENSE). Upstream copyright and commit history are retained. This edition is not officially affiliated with the original author.

Community modifications: **2026-11-28 – 2026-12-02**.

Current version: **1.7.8**. Changes include transparent desktop widgets, a glass device menu, shared device snapshots, additional system keyboard/mouse battery readings, and a dedicated Duo icon. Apple Watch readings require access to its paired iPhone.

This package is validated only on **Apple Silicon with macOS 27.2+**, is ad-hoc signed, and is not notarized by Apple. Widget transparency uses an internal WidgetKit API and may require adaptation after system updates. See the [build script](./scripts/build-blur-experiment.sh) and [change notes](./docs).

## Upstream feature screenshots
<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./img/preview_dark.png">
  <source media="(prefers-color-scheme: light)" srcset="./img/preview.png">
  <img alt="AirBattery Screenshots" src="./img/preview.png" width="840"/>
</picture>
</p>

## Installation and Usage
### System Requirements:
- This community test package: Apple Silicon, macOS 27.2 or later

### Installation:
Download a DMG, ZIP, or tar.gz from this repository’s [Releases](../../releases/latest). Each format contains the complete application; choose one. Corresponding source archives are available through GitHub’s Source code downloads.

### Usage:
- After AirBattery is started, it will be displayed on both the Dock and the status bar by default, or only one of them (can be configured)

- AirBattery will automatically search for all devices supported by the **"Nearbility Engine"** without manual configuration.
- Click the Dock icon / status bar icon, or add a widget to view the battery usage of your devices.
- You can also use the **"Nearcast"** feature to check the battery usage of other Macs and their peripherals in the LAN at any time.
- You can also change the status bar icon to a real-time battery icon in preferences, just like the one that comes with the system.
- If necessary, you can hide certain devices in the Dock menu or status bar menu, and unhide them at any time.

## Q&A
**1. Why is my iPhone / iPad / Apple Watch not showing up?**
> Please make sure the iPhone / iPad has trusted this Mac ***(and connected the Mac with a data cable at least once while AirBattery is running to pair)***. Then just make sure it is on the same LAN as the Mac.

**2. Does my Apple Watch need to be pre-connected?**
> No, when AirBattery detects a paired iPhone via WiFi or USB, it will automatically read the battery data of the Apple Watch paired with it **(iPhone discovered via Bluetooth does not support reading the watch battery!)**

**3. Why do some device name have a ⚠️ symbol?**
> If this symbol appears, it means that the device has not updated its battery information for more than ten minutes, and may be offline or turned off.

**4. My iPhone is not connected to WiFi, can I get the battery info?**
> Please install AirBattery v1.1.2 or higher, enable the **`iPhone / iPad(Cellular) over BT`** in the preferences, and keep the device's Bluetooth turned on ***(Only supports iPhone or cellular iPad!)***

**5. Why does AirBattery need Bluetooth permission?**
> AirBattery needs Bluetooth to capture packets from peripheral devices in order to parse their battery information.

## Support this community edition / 支持社区修改版

<p>自愿支持社区修改版维护，补一补 token 钱。<br>
Voluntarily support maintenance of this community edition and help cover token costs.</p>
<p>收款人为社区修改版维护者，非原作者；支持完全自愿，不影响免费下载和使用。<br>
Payments go to the community-edition maintainer, not the original author. Support is optional; downloading and using the software remain free.</p>
<table>
  <tr><th>微信支付 / WeChat Pay</th><th>支付宝 / Alipay</th></tr>
  <tr>
    <td><img src="./img/support/wechat.png" alt="微信收款码 / WeChat Pay support QR code" width="240"></td>
    <td><img src="./img/support/alipay.png" alt="支付宝收款码 / Alipay support QR code" width="240"></td>
  </tr>
</table>

## 开发备注 / Development credit

此修改版项目由 Codex 完成，使用模型为 GPT6.1 Sol。<br>
This modified project was completed with Codex using GPT6.1 Sol.

以上开发备注由社区修改版维护者提供；原作版权及贡献归原作者和各贡献者所有。<br>
This development credit is provided by the community-edition maintainer. Copyright and credit for the original project remain with its author and contributors.

原作者项目 / Original upstream project: [lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery).<br>
本仓库为独立社区修改版，与原作者无官方关联。<br>
This repository is an independent community edition and is not officially affiliated with the original author.



## Thanks
[libimobiledevice](https://github.com/libimobiledevice/libimobiledevice) @libimobiledevice
> AirBattery uses executable files and runtime libraries compiled from libimobiledevice based on version `73b6fd1`. Feel free to compile and replace them if in doubt.

[comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) @nikias
> AirBattery uses executable files compiled based on this source code. Feel free to compile and replace them if in doubt.

[MultipeerKit](https://github.com/insidegui/MultipeerKit) @insidegui
> AirBattery uses MultipeerKit for symmetric multi-end communication within the LAN

[ChatGPT](https://chat.openai.com) @OpenAI
> Some of the code in this project is generated or refactored by ChatGPT.
